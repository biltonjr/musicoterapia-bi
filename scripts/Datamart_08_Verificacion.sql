/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 08 · Verificación (solo lectura)
   ----------------------------------------------------------------------------
   1. Filas de cada tabla.
   2. Los 7 KPI calculados desde el datamart frente a los del OLTP
      (Cumplimiento/sql/verificacion_kpis.sql; valores tras D-22).
   3. K7 cortado por turno (la tasa se calcula con sumas).
   4. Los pesos de cada tabla puente suman 1 por hecho; ningún hecho queda sin puente.
   Ejecutar:  sqlcmd -S localhost -E -C -f 65001 -W -s "|" -i Datamart_08_Verificacion.sql
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
SET NOCOUNT ON;

PRINT '--- 1. Filas por tabla';
SELECT t.name AS tabla, SUM(p.rows) AS filas
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name ORDER BY CASE WHEN t.name LIKE 'Dim%' THEN 1 WHEN t.name LIKE 'Hecho%' THEN 2 ELSE 3 END, t.name;

PRINT '--- 2. KPI desde el datamart frente al OLTP';
SELECT kpi, valor_datamart = CAST(valor AS decimal(12,4)), valor_oltp = CAST(esperado AS decimal(12,4)),
       coincide = CASE WHEN ABS(valor - esperado) < 0.0005 THEN 'Sí' ELSE 'NO' END, base
FROM (
    SELECT 'K1 Tasa de respuesta emocional positiva (%)' AS kpi, 100.0 * SUM(ParticipacionesPositivas) / SUM(ParticipacionesValoradas) AS valor, 60.262769 AS esperado,
           'participaciones valoradas: ' + CAST(CAST(SUM(ParticipacionesValoradas) AS int) AS varchar(20)) AS base
    FROM dbo.HechoSesiones
    UNION ALL SELECT 'K2 Reducción promedio de agitación CMAI (puntos)', 1.0 * SUM(ReduccionCmai) / SUM(ParesValidosCmai), 6.772932,
           'pares válidos: ' + CAST(SUM(ParesValidosCmai) AS varchar(20)) FROM dbo.HechoEvaluacionCmaiCsdd
    UNION ALL SELECT 'K3 Reducción promedio de síntomas depresivos CSDD (puntos)', 1.0 * SUM(ReduccionCsdd) / SUM(ParesValidosCsdd), 4.808981,
           'pares válidos: ' + CAST(SUM(ParesValidosCsdd) AS varchar(20)) FROM dbo.HechoEvaluacionCmaiCsdd
    UNION ALL SELECT 'K4 Tasa de adherencia a la intervención (%)', 100.0 * SUM(PacientesQueCumplenDosis) / SUM(PacientesEnIntervencion), 9.060810,
           'paciente-semanas en intervención: ' + CAST(SUM(PacientesEnIntervencion) AS varchar(20)) FROM dbo.HechoAdherencia
    UNION ALL SELECT 'K5 Puntaje cognitivo promedio MMSE (puntos)', 1.0 * SUM(PuntajeUltimoMmse) / SUM(PacientesUltimoMmse), 20.006148,
           'pacientes con MMSE válido: ' + CAST(SUM(PacientesUltimoMmse) AS varchar(20)) FROM dbo.HechoEvaluacionCognitiva
    UNION ALL SELECT 'K6 Tiempo promedio de respuesta emocional (min)', SUM(MinutosHastaPrimeraRespuesta) / SUM(SesionesConRespuesta), 2.664974,
           'sesiones con respuesta: ' + CAST(CAST(SUM(SesionesConRespuesta) AS int) AS varchar(20)) FROM dbo.HechoSesiones
) x
UNION ALL
SELECT 'K7 Reducción promedio de episodios de agitación (por turno)', CAST(AVG(ti - tf) AS decimal(12,4)), 1.3300, CASE WHEN ABS(AVG(ti - tf) - 1.330010648) < 0.0005 THEN 'Sí' ELSE 'NO' END,
       'pacientes con dos trimestres: ' + CAST(COUNT(*) AS varchar(20))
FROM (SELECT ti = SUM(EpisodiosTrimestreInicial) * 1.0 / SUM(TurnosTrimestreInicial), tf = SUM(EpisodiosTrimestreReciente) * 1.0 / SUM(TurnosTrimestreReciente)
      FROM dbo.HechoAgitacionPorTurno GROUP BY KeyPaciente
      HAVING SUM(TurnosTrimestreInicial) > 0 AND SUM(TurnosTrimestreReciente) > 0) p;

PRINT '--- 3. K7 por tipo de turno (episodios ÷ turnos, trimestre inicial menos reciente)';
SELECT t.TipoTurno,
       tasa_inicial  = CAST(1.0 * SUM(h.EpisodiosTrimestreInicial)  / SUM(h.TurnosTrimestreInicial)  AS decimal(8,4)),
       tasa_reciente = CAST(1.0 * SUM(h.EpisodiosTrimestreReciente) / SUM(h.TurnosTrimestreReciente) AS decimal(8,4)),
       reduccion     = CAST(1.0 * SUM(h.EpisodiosTrimestreInicial) / SUM(h.TurnosTrimestreInicial)
                          - 1.0 * SUM(h.EpisodiosTrimestreReciente) / SUM(h.TurnosTrimestreReciente) AS decimal(8,4))
FROM dbo.HechoAgitacionPorTurno h JOIN dbo.DimTurno t ON t.KeyTurno = h.KeyTurno
GROUP BY t.TipoTurno ORDER BY t.TipoTurno;

PRINT '--- 4. Tablas puente: suma de pesos por hecho (debe ser 1) y hechos sin puente (debe ser 0)';
SELECT puente, hechos, suma_minima = CAST(min_s AS decimal(14,10)), suma_maxima = CAST(max_s AS decimal(14,10)), hechos_sin_puente
FROM (
    SELECT 'PuenteEvaluacionCmaiCsddMusica' AS puente, COUNT(*) AS hechos, MIN(s) AS min_s, MAX(s) AS max_s,
           (SELECT COUNT(*) FROM dbo.HechoEvaluacionCmaiCsdd h WHERE NOT EXISTS (SELECT 1 FROM dbo.PuenteEvaluacionCmaiCsddMusica b WHERE b.KeyPaciente = h.KeyPaciente AND b.KeyTiempo = h.KeyTiempo)) AS hechos_sin_puente
    FROM (SELECT SUM(Peso) s FROM dbo.PuenteEvaluacionCmaiCsddMusica GROUP BY KeyPaciente, KeyTiempo) a
    UNION ALL SELECT 'PuenteEvaluacionCmaiCsddIntervencion', COUNT(*), MIN(s), MAX(s),
           (SELECT COUNT(*) FROM dbo.HechoEvaluacionCmaiCsdd h WHERE NOT EXISTS (SELECT 1 FROM dbo.PuenteEvaluacionCmaiCsddIntervencion b WHERE b.KeyPaciente = h.KeyPaciente AND b.KeyTiempo = h.KeyTiempo))
    FROM (SELECT SUM(Peso) s FROM dbo.PuenteEvaluacionCmaiCsddIntervencion GROUP BY KeyPaciente, KeyTiempo) a
    UNION ALL SELECT 'PuenteEvaluacionCmaiCsddCuidador', COUNT(*), MIN(s), MAX(s),
           (SELECT COUNT(*) FROM dbo.HechoEvaluacionCmaiCsdd h WHERE NOT EXISTS (SELECT 1 FROM dbo.PuenteEvaluacionCmaiCsddCuidador b WHERE b.KeyPaciente = h.KeyPaciente AND b.KeyTiempo = h.KeyTiempo))
    FROM (SELECT SUM(Peso) s FROM dbo.PuenteEvaluacionCmaiCsddCuidador GROUP BY KeyPaciente, KeyTiempo) a
    UNION ALL SELECT 'PuenteEvaluacionCognitivaIntervencion', COUNT(*), MIN(s), MAX(s),
           (SELECT COUNT(*) FROM dbo.HechoEvaluacionCognitiva h WHERE NOT EXISTS (SELECT 1 FROM dbo.PuenteEvaluacionCognitivaIntervencion b WHERE b.KeyPaciente = h.KeyPaciente AND b.KeyTiempo = h.KeyTiempo))
    FROM (SELECT SUM(Peso) s FROM dbo.PuenteEvaluacionCognitivaIntervencion GROUP BY KeyPaciente, KeyTiempo) a
    UNION ALL SELECT 'PuenteAgitacionPorTurnoMusica', COUNT(*), MIN(s), MAX(s),
           (SELECT COUNT(*) FROM dbo.HechoAgitacionPorTurno h JOIN dbo.DimTiempo t ON t.KeyTiempo = h.KeyTiempo WHERE NOT EXISTS (SELECT 1 FROM dbo.PuenteAgitacionPorTurnoMusica b WHERE b.KeyPaciente = h.KeyPaciente AND b.Trimestre = t.Trimestre))
    FROM (SELECT SUM(Peso) s FROM dbo.PuenteAgitacionPorTurnoMusica GROUP BY KeyPaciente, Trimestre) a
    UNION ALL SELECT 'PuenteAgitacionPorTurnoIntervencion', COUNT(*), MIN(s), MAX(s),
           (SELECT COUNT(*) FROM dbo.HechoAgitacionPorTurno h JOIN dbo.DimTiempo t ON t.KeyTiempo = h.KeyTiempo WHERE NOT EXISTS (SELECT 1 FROM dbo.PuenteAgitacionPorTurnoIntervencion b WHERE b.KeyPaciente = h.KeyPaciente AND b.Trimestre = t.Trimestre))
    FROM (SELECT SUM(Peso) s FROM dbo.PuenteAgitacionPorTurnoIntervencion GROUP BY KeyPaciente, Trimestre) a
) z;
