SET NOCOUNT ON;

SELECT 'KPI' AS tipo, kpi AS nombre, CAST(valor AS decimal(20,6)) AS valor
FROM (
    SELECT 'K1' AS kpi, 100.0 * SUM(ParticipacionesPositivas) / NULLIF(SUM(ParticipacionesValoradas), 0) AS valor FROM dbo.HechoSesiones
    UNION ALL SELECT 'K2', SUM(ReduccionCmai) / NULLIF(SUM(ParesValidosCmai), 0) FROM dbo.HechoEvaluacionCmaiCsdd
    UNION ALL SELECT 'K3', SUM(ReduccionCsdd) / NULLIF(SUM(ParesValidosCsdd), 0) FROM dbo.HechoEvaluacionCmaiCsdd
    UNION ALL SELECT 'K4', 100.0 * SUM(PacientesQueCumplenDosis) / NULLIF(SUM(PacientesEnIntervencion), 0) FROM dbo.HechoAdherencia
    UNION ALL SELECT 'K5', SUM(PuntajeUltimoMmse) / NULLIF(SUM(PacientesUltimoMmse), 0) FROM dbo.HechoEvaluacionCognitiva
    UNION ALL SELECT 'K6', SUM(MinutosHastaPrimeraRespuesta) / NULLIF(SUM(SesionesConRespuesta), 0) FROM dbo.HechoSesiones
    UNION ALL
    SELECT 'K7', AVG(tasa_inicial - tasa_reciente)
    FROM (
        SELECT SUM(EpisodiosTrimestreInicial) / NULLIF(SUM(TurnosTrimestreInicial), 0) AS tasa_inicial,
               SUM(EpisodiosTrimestreReciente) / NULLIF(SUM(TurnosTrimestreReciente), 0) AS tasa_reciente
        FROM dbo.HechoAgitacionPorTurno
        GROUP BY KeyPaciente
        HAVING SUM(TurnosTrimestreInicial) > 0.5 AND SUM(TurnosTrimestreReciente) > 0.5
    ) AS t
) AS k
UNION ALL
SELECT 'FILAS', t.name, SUM(p.row_count)
FROM sys.tables AS t
JOIN sys.dm_db_partition_stats AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name
UNION ALL
SELECT 'PACIENTES', 'idPaciente minimo', MIN(idPaciente) FROM dbo.DimPaciente
UNION ALL
SELECT 'PACIENTES', 'idPaciente maximo', MAX(idPaciente) FROM dbo.DimPaciente;
