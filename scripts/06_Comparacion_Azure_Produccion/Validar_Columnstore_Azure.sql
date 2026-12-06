-- Valida que el datamart use los índices columnstore con las mismas consultas del tablero
-- (escenario HIBRIDO, pacientes elegibles, 2022-2024). Solo lee: no cambia datos ni índices.
SET NOCOUNT ON;
DROP TABLE IF EXISTS #uso_antes;
SELECT s.index_id, s.object_id, s.user_scans INTO #uso_antes
FROM sys.dm_db_index_usage_stats AS s
WHERE s.database_id = DB_ID();
DROP TABLE IF EXISTS #tiempos;
CREATE TABLE #tiempos (consulta varchar(60), segundos decimal(9,2));
DECLARE @t datetime2;

SET @t = SYSDATETIME();
EXEC sp_executesql N'
SELECT t.Mes AS mes,
       CAST(ROUND(SUM(h.ParticipacionesPositivas),0) AS bigint) AS positivas,
       CAST(ROUND(SUM(h.ParticipacionesValoradas-h.ParticipacionesPositivas),0) AS bigint) AS no_positivas,
       CAST(ROUND(SUM(h.MinutosHastaPrimeraRespuesta),2) AS decimal(19,2)) AS minutos_respuesta,
       CAST(ROUND(SUM(h.SesionesConRespuesta),0) AS bigint) AS con_respuesta,
       CAST(ROUND(SUM(h.SesionesConRespuesta),0) AS bigint) AS respuestas_observadas,
       CAST(ROUND(SUM(h.SesionesSinRespuesta),0) AS bigint) AS sin_respuesta
FROM dbo.HechoSesiones h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
WHERE p.Escenario=@P1 AND (@P2=0 OR p.Inclusion=N''Incluido'')
  AND t.idTiempo BETWEEN @P3 AND @P4 AND (@P5 = N''ALL'' OR (@P6 = N''NULL'' AND p.CdrInicial IS NULL) OR p.CdrInicial = @P7) AND (@P8=0 OR c.idUsuarioSistema=@P9)
GROUP BY t.Mes
ORDER BY t.Mes
OPTION (MAXDOP 1)
',
     N'@P1 nvarchar(4000), @P2 bit, @P3 date, @P4 date, @P5 nvarchar(4000), @P6 nvarchar(4000), @P7 nvarchar(4000), @P8 int, @P9 int', @P1=N'HIBRIDO', @P2=1, @P3='2022-01-01', @P4='2024-12-31', @P5=N'ALL', @P6=N'ALL', @P7=NULL, @P8=0, @P9=0;
INSERT #tiempos VALUES ('K1/K6 respuesta (HechoSesiones)', DATEDIFF(millisecond, @t, SYSDATETIME()) / 1000.0);

SET @t = SYSDATETIME();
EXEC sp_executesql N'
WITH dias AS (
    SELECT h.KeyPaciente, t.idTiempo AS fecha,
           SUM(h.PuntajeCmai) pc, SUM(h.EvaluacionesConCmai) nc,
           SUM(h.PuntajeCsdd) ps, SUM(h.EvaluacionesConCsdd) ns,
           SUM(SUM(h.ParesValidosCmai)) OVER (PARTITION BY h.KeyPaciente) con_par_cmai,
           SUM(SUM(h.ParesValidosCsdd)) OVER (PARTITION BY h.KeyPaciente) con_par_csdd
    FROM dbo.HechoEvaluacionCmaiCsdd h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=@P1 AND (@P2=0 OR p.Inclusion=N''Incluido'') AND (@P3 = N''ALL'' OR (@P4 = N''NULL'' AND p.CdrInicial IS NULL) OR p.CdrInicial = @P5)
    GROUP BY h.KeyPaciente, t.idTiempo
), puntajes AS (
    SELECT KeyPaciente, fecha, ''CMAI'' AS Instrumento, ROUND(pc/nc,2) AS Puntaje FROM dias WHERE nc>0.5 AND con_par_cmai>0.5
    UNION ALL
    SELECT KeyPaciente, fecha, ''CSDD'', ROUND(ps/ns,2) FROM dias WHERE ns>0.5 AND con_par_csdd>0.5
), basales AS (
    SELECT *, FIRST_VALUE(Puntaje) OVER (PARTITION BY KeyPaciente,Instrumento ORDER BY fecha) basal,
              MIN(fecha) OVER (PARTITION BY KeyPaciente,Instrumento) fecha_basal
    FROM puntajes
), seguimientos AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY KeyPaciente,Instrumento ORDER BY fecha DESC) orden
    FROM basales
    WHERE fecha>fecha_basal AND fecha BETWEEN @P6 AND @P7
)
SELECT Instrumento AS instrumento, COUNT_BIG(*) AS pares, AVG(basal-Puntaje) AS reduccion,
       AVG(CAST(basal AS decimal(19,6))) AS promedio_basal,
       AVG(CAST(Puntaje AS decimal(19,6))) AS promedio_seguimiento,
       SUM(CAST(basal AS decimal(19,6))) AS suma_basal,
       SUM(CAST(Puntaje AS decimal(19,6))) AS suma_seguimiento,
       SUM(CAST(basal-Puntaje AS decimal(19,6))) AS suma_reduccion,
       SUM(CASE WHEN basal-Puntaje>=6 THEN 1 ELSE 0 END) AS respondedores,
       SUM(CASE WHEN basal>10 THEN 1 ELSE 0 END) AS basales_sobre_corte,
       SUM(CASE WHEN basal>10 AND Puntaje<=10 THEN 1 ELSE 0 END) AS cruces_corte
FROM seguimientos
WHERE orden=1
GROUP BY Instrumento
OPTION (MAXDOP 1)
',
     N'@P1 nvarchar(4000), @P2 bit, @P3 nvarchar(4000), @P4 nvarchar(4000), @P5 nvarchar(4000), @P6 date, @P7 date', @P1=N'HIBRIDO', @P2=1, @P3=N'ALL', @P4=N'ALL', @P5=NULL, @P6='2022-01-01', @P7='2024-12-31';
INSERT #tiempos VALUES ('K2/K3 pares (HechoEvaluacionCmaiCsdd)', DATEDIFF(millisecond, @t, SYSDATETIME()) / 1000.0);

SET @t = SYSDATETIME();
EXEC sp_executesql N'
SELECT COALESCE(SUM(h.PacientesEnIntervencion),0) AS paciente_semanas,
       COALESCE(SUM(h.PacientesQueCumplenDosis),0) AS cumplen
FROM dbo.HechoAdherencia h
JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
WHERE p.Escenario=@P1 AND (@P2=0 OR p.Inclusion=N''Incluido'')
  AND t.idTiempo BETWEEN @P3 AND @P4 AND (@P5 = N''ALL'' OR (@P6 = N''NULL'' AND p.CdrInicial IS NULL) OR p.CdrInicial = @P7)
OPTION (MAXDOP 1)
',
     N'@P1 nvarchar(4000), @P2 bit, @P3 date, @P4 date, @P5 nvarchar(4000), @P6 nvarchar(4000), @P7 nvarchar(4000)', @P1=N'HIBRIDO', @P2=1, @P3='2022-01-01', @P4='2024-12-31', @P5=N'ALL', @P6=N'ALL', @P7=NULL;
INSERT #tiempos VALUES ('K4 adherencia (HechoAdherencia)', DATEDIFF(millisecond, @t, SYSDATETIME()) / 1000.0);

SET @t = SYSDATETIME();
EXEC sp_executesql N'
WITH dias AS (
    SELECT h.KeyPaciente, t.idTiempo,
           CAST(ROUND(SUM(h.PuntajeMmse)/SUM(h.EvaluacionesConMmse),2) AS decimal(9,2)) AS Puntaje
    FROM dbo.HechoEvaluacionCognitiva h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    WHERE p.Escenario=@P1 AND (@P2=0 OR p.Inclusion=N''Incluido'') AND t.idTiempo BETWEEN @P3 AND @P4 AND (@P5 = N''ALL'' OR (@P6 = N''NULL'' AND p.CdrInicial IS NULL) OR p.CdrInicial = @P7)
    GROUP BY h.KeyPaciente, t.idTiempo
    HAVING SUM(h.EvaluacionesConMmse)>0.5
), puntajes AS (
    SELECT Puntaje,idTiempo,
           FIRST_VALUE(Puntaje) OVER (PARTITION BY KeyPaciente ORDER BY idTiempo) primero,
           MIN(idTiempo) OVER (PARTITION BY KeyPaciente) fecha_primera,
           ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY idTiempo DESC) orden
    FROM dias
)
SELECT COUNT_BIG(*) AS pacientes, AVG(Puntaje) AS promedio,
       SUM(CAST(Puntaje AS decimal(19,6))) AS suma_puntaje,
       AVG(CASE WHEN idTiempo>fecha_primera THEN Puntaje-primero END) AS variacion,
       SUM(CASE WHEN idTiempo>fecha_primera THEN CAST(Puntaje-primero AS decimal(19,6)) END) AS suma_variacion,
       AVG(CASE WHEN idTiempo>fecha_primera THEN CAST(primero AS decimal(19,6)) END) AS promedio_inicial,
       COUNT_BIG(CASE WHEN idTiempo>fecha_primera THEN 1 END) AS pacientes_con_variacion
FROM puntajes
WHERE orden=1
OPTION (MAXDOP 1)
',
     N'@P1 nvarchar(4000), @P2 bit, @P3 date, @P4 date, @P5 nvarchar(4000), @P6 nvarchar(4000), @P7 nvarchar(4000)', @P1=N'HIBRIDO', @P2=1, @P3='2022-01-01', @P4='2024-12-31', @P5=N'ALL', @P6=N'ALL', @P7=NULL;
INSERT #tiempos VALUES ('K5 MMSE (HechoEvaluacionCognitiva)', DATEDIFF(millisecond, @t, SYSDATETIME()) / 1000.0);

SET @t = SYSDATETIME();
EXEC sp_executesql N'
WITH sumas AS (
    SELECT h.KeyPaciente,DATETRUNC(quarter,t.idTiempo) trimestre,
           ROUND(SUM(h.EpisodiosAgitacion),0) episodios,
           ROUND(SUM(h.TurnosObservadosValidos),0) turnos
    FROM dbo.HechoAgitacionPorTurno h
    JOIN dbo.DimPaciente p ON p.KeyPaciente=h.KeyPaciente
    JOIN dbo.DimTiempo t ON t.KeyTiempo=h.KeyTiempo
    JOIN dbo.DimCuidador c ON c.KeyCuidador=h.KeyCuidador
    WHERE p.Escenario=@P1 AND (@P2=0 OR p.Inclusion=N''Incluido'')
      AND t.idTiempo BETWEEN @P3 AND @P4 AND (@P5 = N''ALL'' OR (@P6 = N''NULL'' AND p.CdrInicial IS NULL) OR p.CdrInicial = @P7) AND (@P8=0 OR c.idUsuarioSistema=@P9)
    GROUP BY h.KeyPaciente,DATETRUNC(quarter,t.idTiempo)
    HAVING ROUND(SUM(h.TurnosObservadosValidos),0)>0
), trimestres AS (
    SELECT *, CAST(episodios AS decimal(19,9))/turnos tasa FROM sumas
), extremos AS (
    SELECT *, MIN(trimestre) OVER (PARTITION BY KeyPaciente) primero,
              MAX(trimestre) OVER (PARTITION BY KeyPaciente) ultimo
    FROM trimestres
), tasas AS (
    SELECT KeyPaciente,
           MAX(CASE WHEN trimestre=primero THEN tasa END) inicial,
           MAX(CASE WHEN trimestre=ultimo THEN tasa END) reciente,
           MAX(CASE WHEN trimestre=primero THEN episodios END) ep_inicial,
           MAX(CASE WHEN trimestre=primero THEN turnos END) tur_inicial,
           MAX(CASE WHEN trimestre=ultimo THEN episodios END) ep_reciente,
           MAX(CASE WHEN trimestre=ultimo THEN turnos END) tur_reciente,
           SUM(turnos) turnos
    FROM extremos
    WHERE primero<>ultimo AND trimestre IN (primero,ultimo)
    GROUP BY KeyPaciente
)
SELECT COUNT_BIG(*) AS pacientes_comparables, AVG(inicial) AS tasa_inicial,
       AVG(reciente) AS tasa_reciente, SUM(inicial-reciente) AS suma_reduccion,
       AVG(inicial-reciente) AS reduccion,
       CAST(COALESCE(SUM(turnos),0) AS bigint) AS turnos_comparados,
       CAST(COALESCE(SUM(ep_inicial),0) AS bigint) AS episodios_inicial,
       CAST(COALESCE(SUM(tur_inicial),0) AS bigint) AS turnos_inicial,
       CAST(COALESCE(SUM(ep_reciente),0) AS bigint) AS episodios_reciente,
       CAST(COALESCE(SUM(tur_reciente),0) AS bigint) AS turnos_reciente
FROM tasas
OPTION (MAXDOP 1)
',
     N'@P1 nvarchar(4000), @P2 bit, @P3 date, @P4 date, @P5 nvarchar(4000), @P6 nvarchar(4000), @P7 nvarchar(4000), @P8 int, @P9 int', @P1=N'HIBRIDO', @P2=1, @P3='2022-01-01', @P4='2024-12-31', @P5=N'ALL', @P6=N'ALL', @P7=NULL, @P8=0, @P9=0;
INSERT #tiempos VALUES ('K7 agitacion (HechoAgitacionPorTurno)', DATEDIFF(millisecond, @t, SYSDATETIME()) / 1000.0);


SELECT consulta, segundos FROM #tiempos;

-- 1) Lecturas de cada índice columnstore durante esta validación.
SELECT OBJECT_NAME(i.object_id) AS hecho, i.name AS indice,
       ISNULL(s.user_scans, 0) - ISNULL(a.user_scans, 0) AS lecturas_en_esta_validacion,
       s.last_user_scan AS ultima_lectura_utc
FROM sys.indexes AS i
LEFT JOIN sys.dm_db_index_usage_stats AS s
    ON s.database_id = DB_ID() AND s.object_id = i.object_id AND s.index_id = i.index_id
LEFT JOIN #uso_antes AS a ON a.object_id = i.object_id AND a.index_id = i.index_id
WHERE i.type_desc = 'NONCLUSTERED COLUMNSTORE'
ORDER BY hecho;

-- 2) Planes en caché de consultas sobre los 5 hechos (incluye las de la app en Vercel):
--    si usan el índice columnstore y si se ejecutan en modo por lotes (Batch).
SELECT TOP (30)
       CASE WHEN CAST(p.query_plan AS nvarchar(max)) LIKE '%NCCI[_]%' THEN 'SI' ELSE 'NO' END AS usa_columnstore,
       CASE WHEN CAST(p.query_plan AS nvarchar(max)) LIKE '%ActualExecutionMode="Batch"%'
              OR CAST(p.query_plan AS nvarchar(max)) LIKE '%EstimatedExecutionMode="Batch"%' THEN 'SI' ELSE 'NO' END AS modo_lotes,
       q.execution_count AS ejecuciones,
       CAST(q.total_elapsed_time / q.execution_count / 1000000.0 AS decimal(9,2)) AS segundos_promedio,
       q.last_execution_time AS ultima_ejecucion_utc,
       LEFT(REPLACE(REPLACE(t.text, CHAR(10), ' '), CHAR(13), ' '), 90) AS consulta
FROM sys.dm_exec_query_stats AS q
CROSS APPLY sys.dm_exec_sql_text(q.sql_handle) AS t
CROSS APPLY sys.dm_exec_query_plan(q.plan_handle) AS p
WHERE (t.text LIKE '%HechoSesiones%' OR t.text LIKE '%HechoAdherencia%' OR t.text LIKE '%HechoEvaluacionCmaiCsdd%'
       OR t.text LIKE '%HechoEvaluacionCognitiva%' OR t.text LIKE '%HechoAgitacionPorTurno%')
  AND t.text NOT LIKE '%dm_exec_query_stats%'
ORDER BY q.last_execution_time DESC;
