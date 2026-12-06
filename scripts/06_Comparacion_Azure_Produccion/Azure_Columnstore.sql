-- Índices columnstore no agrupados en los 5 hechos del datamart de Azure.
-- No cambian columnas ni filas. Si un índice ya existe, no se vuelve a crear (se puede ejecutar varias veces).
SET NOCOUNT ON;

-- Los niveles Basic, S0, S1 y S2 de Azure SQL no admiten índices columnstore.
IF DATABASEPROPERTYEX(DB_NAME(), 'Edition') = 'Basic'
   OR CAST(DATABASEPROPERTYEX(DB_NAME(), 'ServiceObjective') AS varchar(20)) IN ('S0', 'S1', 'S2')
    RAISERROR('El nivel de servicio de esta base no admite índices columnstore (Basic, S0, S1 o S2).', 16, 1);
GO

SELECT DB_NAME() AS base,
       CAST(DATABASEPROPERTYEX(DB_NAME(), 'Edition') AS varchar(30)) AS edicion,
       CAST(DATABASEPROPERTYEX(DB_NAME(), 'ServiceObjective') AS varchar(30)) AS nivel;
GO

IF INDEXPROPERTY(OBJECT_ID('dbo.HechoSesiones'), 'NCCI_HechoSesiones', 'IndexID') IS NULL
    CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoSesiones ON dbo.HechoSesiones
        (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
         ParticipacionesValoradas, ParticipacionesPositivas, MinutosSesion, MinutosHastaPrimeraRespuesta,
         SesionesConRespuesta, SesionesSinRespuesta, PuntajeAgitacionAntes, PuntajeAgitacionDespues, SesionesConPuntajeAgitacion);
GO
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoAdherencia'), 'NCCI_HechoAdherencia', 'IndexID') IS NULL
    CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoAdherencia ON dbo.HechoAdherencia
        (KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador,
         SesionesPorSemana, MinutosPorSemana, PacientesEnIntervencion, PacientesQueCumplenDosis);
GO
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoEvaluacionCmaiCsdd'), 'NCCI_HechoEvaluacionCmaiCsdd', 'IndexID') IS NULL
    CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoEvaluacionCmaiCsdd ON dbo.HechoEvaluacionCmaiCsdd
        (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
         PuntajeCmai, EvaluacionesConCmai, PuntajeCsdd, EvaluacionesConCsdd,
         ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
         ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
         PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd);
GO
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoEvaluacionCognitiva'), 'NCCI_HechoEvaluacionCognitiva', 'IndexID') IS NULL
    CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoEvaluacionCognitiva ON dbo.HechoEvaluacionCognitiva
        (KeyPaciente, KeyTiempo, KeyIntervencion,
         PuntajeMmse, EvaluacionesConMmse, PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse);
GO
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoAgitacionPorTurno'), 'NCCI_HechoAgitacionPorTurno', 'IndexID') IS NULL
    CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoAgitacionPorTurno ON dbo.HechoAgitacionPorTurno
        (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion,
         EpisodiosAgitacion, TurnosObservadosValidos, EpisodiosTrimestreInicial, TurnosTrimestreInicial,
         EpisodiosTrimestreReciente, TurnosTrimestreReciente);
GO

-- Un índice desactivado (por una carga interrumpida) se reconstruye.
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoSesiones'), 'NCCI_HechoSesiones', 'IsDisabled') = 1
    ALTER INDEX NCCI_HechoSesiones ON dbo.HechoSesiones REBUILD;
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoAdherencia'), 'NCCI_HechoAdherencia', 'IsDisabled') = 1
    ALTER INDEX NCCI_HechoAdherencia ON dbo.HechoAdherencia REBUILD;
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoEvaluacionCmaiCsdd'), 'NCCI_HechoEvaluacionCmaiCsdd', 'IsDisabled') = 1
    ALTER INDEX NCCI_HechoEvaluacionCmaiCsdd ON dbo.HechoEvaluacionCmaiCsdd REBUILD;
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoEvaluacionCognitiva'), 'NCCI_HechoEvaluacionCognitiva', 'IsDisabled') = 1
    ALTER INDEX NCCI_HechoEvaluacionCognitiva ON dbo.HechoEvaluacionCognitiva REBUILD;
IF INDEXPROPERTY(OBJECT_ID('dbo.HechoAgitacionPorTurno'), 'NCCI_HechoAgitacionPorTurno', 'IsDisabled') = 1
    ALTER INDEX NCCI_HechoAgitacionPorTurno ON dbo.HechoAgitacionPorTurno REBUILD;
GO

-- Verificación: estado y tamaño de cada índice, y filas por estado de compresión.
SELECT OBJECT_NAME(i.object_id) AS hecho, i.name AS indice,
       CASE WHEN i.is_disabled = 1 THEN 'DESACTIVADO' ELSE 'ACTIVO' END AS estado,
       CAST(SUM(a.total_pages) * 8 / 1024.0 AS decimal(10,1)) AS mb
FROM sys.indexes AS i
JOIN sys.partitions AS p ON p.object_id = i.object_id AND p.index_id = i.index_id
JOIN sys.allocation_units AS a ON a.container_id = p.partition_id
WHERE i.type_desc = 'NONCLUSTERED COLUMNSTORE'
GROUP BY i.object_id, i.name, i.is_disabled
ORDER BY hecho;

SELECT OBJECT_NAME(object_id) AS hecho, state_desc AS estado_grupo, COUNT(*) AS grupos, SUM(total_rows) AS filas
FROM sys.dm_db_column_store_row_group_physical_stats
GROUP BY object_id, state_desc
ORDER BY hecho, estado_grupo;
GO
