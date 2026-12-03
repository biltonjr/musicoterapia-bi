/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 08 · Verificación (solo lectura)
   ----------------------------------------------------------------------------
   1. Filas de cada tabla.
   2. Los 7 KPI calculados desde el datamart frente a los del OLTP
      (Cumplimiento/sql/verificacion_kpis.sql; valores tras D-22).
   3. K7 cortado por turno (la tasa se calcula con sumas).
   4. El reparto de cada evaluación o turno entre sus filas conserva el total
      (los pesos suman 1 por evaluación o turno).
   5. Cortes por las dimensiones vinculadas: la suma de las partes es el total.
   Ejecutar:  sqlcmd -S localhost -E -C -f 65001 -W -s "|" -i Datamart_08_Verificacion.sql
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
SET NOCOUNT ON;

PRINT '--- 1. Filas por tabla';
SELECT t.name AS tabla, SUM(p.rows) AS filas
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name ORDER BY CASE WHEN t.name LIKE 'Dim%' THEN 1 ELSE 2 END, t.name;

PRINT '--- 2. KPI desde el datamart frente al OLTP';
SELECT kpi, valor_datamart = CAST(valor AS decimal(12,4)), valor_oltp = CAST(esperado AS decimal(12,4)),
       coincide = CASE WHEN ABS(valor - esperado) < 0.0005 THEN 'Sí' ELSE 'NO' END, base
FROM (
    SELECT 'K1 Tasa de respuesta emocional positiva (%)' AS kpi, 100.0 * SUM(ParticipacionesPositivas) / SUM(ParticipacionesValoradas) AS valor, 60.262769 AS esperado,
           'participaciones valoradas: ' + CAST(CAST(ROUND(SUM(ParticipacionesValoradas), 0) AS int) AS varchar(20)) AS base
    FROM dbo.HechoSesiones
    UNION ALL SELECT 'K2 Reducción promedio de agitación CMAI (puntos)', SUM(ReduccionCmai) / SUM(ParesValidosCmai), 6.772932,
           'pares válidos: ' + CAST(CAST(ROUND(SUM(ParesValidosCmai), 0) AS int) AS varchar(20)) FROM dbo.HechoEvaluacionCmaiCsdd
    UNION ALL SELECT 'K3 Reducción promedio de síntomas depresivos CSDD (puntos)', SUM(ReduccionCsdd) / SUM(ParesValidosCsdd), 4.808981,
           'pares válidos: ' + CAST(CAST(ROUND(SUM(ParesValidosCsdd), 0) AS int) AS varchar(20)) FROM dbo.HechoEvaluacionCmaiCsdd
    UNION ALL SELECT 'K4 Tasa de adherencia a la intervención (%)', 100.0 * SUM(PacientesQueCumplenDosis) / SUM(PacientesEnIntervencion), 9.070241,
           'paciente-semanas en intervención: ' + CAST(SUM(PacientesEnIntervencion) AS varchar(20)) FROM dbo.HechoAdherencia
    UNION ALL SELECT 'K5 Puntaje cognitivo promedio MMSE (puntos)', SUM(PuntajeUltimoMmse) / SUM(PacientesUltimoMmse), 20.006148,
           'pacientes con MMSE válido: ' + CAST(CAST(ROUND(SUM(PacientesUltimoMmse), 0) AS int) AS varchar(20)) FROM dbo.HechoEvaluacionCognitiva
    UNION ALL SELECT 'K6 Tiempo promedio de respuesta emocional (min)', SUM(MinutosHastaPrimeraRespuesta) / SUM(SesionesConRespuesta), 2.664974,
           'sesiones con respuesta: ' + CAST(CAST(ROUND(SUM(SesionesConRespuesta), 0) AS int) AS varchar(20)) FROM dbo.HechoSesiones
) x
UNION ALL
SELECT 'K7 Reducción promedio de episodios de agitación (por turno)', CAST(AVG(ti - tf) AS decimal(12,4)), 1.3300, CASE WHEN ABS(AVG(ti - tf) - 1.330010648) < 0.0005 THEN 'Sí' ELSE 'NO' END,
       'pacientes con dos trimestres: ' + CAST(COUNT(*) AS varchar(20))
FROM (SELECT ti = SUM(EpisodiosTrimestreInicial) / SUM(TurnosTrimestreInicial), tf = SUM(EpisodiosTrimestreReciente) / SUM(TurnosTrimestreReciente)
      FROM dbo.HechoAgitacionPorTurno GROUP BY KeyPaciente
      HAVING SUM(TurnosTrimestreInicial) > 0.5 AND SUM(TurnosTrimestreReciente) > 0.5) p;

PRINT '--- 3. K7 por tipo de turno (episodios ÷ turnos, trimestre inicial menos reciente)';
SELECT t.TipoTurno,
       tasa_inicial  = CAST(SUM(h.EpisodiosTrimestreInicial)  / SUM(h.TurnosTrimestreInicial)  AS decimal(8,4)),
       tasa_reciente = CAST(SUM(h.EpisodiosTrimestreReciente) / SUM(h.TurnosTrimestreReciente) AS decimal(8,4)),
       reduccion     = CAST(SUM(h.EpisodiosTrimestreInicial) / SUM(h.TurnosTrimestreInicial)
                          - SUM(h.EpisodiosTrimestreReciente) / SUM(h.TurnosTrimestreReciente) AS decimal(8,4))
FROM dbo.HechoAgitacionPorTurno h JOIN dbo.DimTurno t ON t.KeyTurno = h.KeyTurno
GROUP BY t.TipoTurno ORDER BY t.TipoTurno;

PRINT '--- 4. Reparto: cada evaluación o turno suma lo mismo que antes de repartirse (desviación esperada < 0,000001)';
SELECT hecho, evaluaciones_o_turnos = COUNT(*), max_filas_por_evaluacion = MAX(filas), desviacion_maxima = CAST(MAX(dev) AS decimal(12,10)),
       con_desviacion = SUM(CASE WHEN dev > 0.000001 THEN 1 ELSE 0 END)
FROM (
    SELECT 'HechoEvaluacionCmaiCsdd' AS hecho, COUNT(*) AS filas,
           dev = (SELECT MAX(d) FROM (VALUES (ABS(SUM(EvaluacionesConCmai) - ROUND(SUM(EvaluacionesConCmai), 0))),
                                             (ABS(SUM(EvaluacionesConCsdd) - ROUND(SUM(EvaluacionesConCsdd), 0))),
                                             (ABS(SUM(ParesValidosCmai) - ROUND(SUM(ParesValidosCmai), 0))),
                                             (ABS(SUM(ParesValidosCsdd) - ROUND(SUM(ParesValidosCsdd), 0)))) v(d))
    FROM dbo.HechoEvaluacionCmaiCsdd GROUP BY KeyPaciente, KeyTiempo
    UNION ALL
    SELECT 'HechoEvaluacionCognitiva', COUNT(*),
           (SELECT MAX(d) FROM (VALUES (ABS(SUM(EvaluacionesConMmse) - ROUND(SUM(EvaluacionesConMmse), 0))),
                                       (ABS(SUM(PacientesUltimoMmse) - ROUND(SUM(PacientesUltimoMmse), 0)))) v(d))
    FROM dbo.HechoEvaluacionCognitiva GROUP BY KeyPaciente, KeyTiempo
    UNION ALL
    SELECT 'HechoAgitacionPorTurno', COUNT(*),
           (SELECT MAX(d) FROM (VALUES (ABS(SUM(TurnosObservadosValidos) - ROUND(SUM(TurnosObservadosValidos), 0))),
                                       (ABS(SUM(EpisodiosAgitacion) - ROUND(SUM(EpisodiosAgitacion), 0)))) v(d))
    FROM dbo.HechoAgitacionPorTurno GROUP BY KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador
) z
GROUP BY hecho;

PRINT '--- 5. Cortes por las dimensiones vinculadas (la fila TOTAL es la suma de las partes)';
SELECT corte = 'K2 por actividad (CMAI, puntos)', miembro = ISNULL(di.Actividad, 'TOTAL'),
       pares = CAST(SUM(h.ParesValidosCmai) AS decimal(12,2)), valor = CAST(SUM(h.ReduccionCmai) / NULLIF(SUM(h.ParesValidosCmai), 0) AS decimal(10,4))
FROM dbo.HechoEvaluacionCmaiCsdd h JOIN dbo.DimIntervencion di ON di.KeyIntervencion = h.KeyIntervencion
GROUP BY ROLLUP (di.Actividad)
UNION ALL
SELECT 'K2 por rol del cuidador (CMAI, puntos)', ISNULL(dc.Rol, 'TOTAL'),
       CAST(SUM(h.ParesValidosCmai) AS decimal(12,2)), CAST(SUM(h.ReduccionCmai) / NULLIF(SUM(h.ParesValidosCmai), 0) AS decimal(10,4))
FROM dbo.HechoEvaluacionCmaiCsdd h JOIN dbo.DimCuidador dc ON dc.KeyCuidador = h.KeyCuidador
GROUP BY ROLLUP (dc.Rol)
UNION ALL
SELECT 'K2 por género musical (CMAI, puntos)', ISNULL(CASE WHEN dm.Genero IN (N'Sin exposición documentada') THEN dm.Genero ELSE 'Con música' END, 'TOTAL'),
       CAST(SUM(h.ParesValidosCmai) AS decimal(12,2)), CAST(SUM(h.ReduccionCmai) / NULLIF(SUM(h.ParesValidosCmai), 0) AS decimal(10,4))
FROM dbo.HechoEvaluacionCmaiCsdd h JOIN dbo.DimMusica dm ON dm.KeyMusica = h.KeyMusica
GROUP BY ROLLUP (CASE WHEN dm.Genero IN (N'Sin exposición documentada') THEN dm.Genero ELSE 'Con música' END)
UNION ALL
SELECT 'K5 por actividad (MMSE, puntos)', ISNULL(di.Actividad, 'TOTAL'),
       CAST(SUM(h.PacientesUltimoMmse) AS decimal(12,2)), CAST(SUM(h.PuntajeUltimoMmse) / NULLIF(SUM(h.PacientesUltimoMmse), 0) AS decimal(10,4))
FROM dbo.HechoEvaluacionCognitiva h JOIN dbo.DimIntervencion di ON di.KeyIntervencion = h.KeyIntervencion
GROUP BY ROLLUP (di.Actividad)
UNION ALL
SELECT 'K7 por modalidad (tasa inicial − reciente, con sumas)', ISNULL(di.Modalidad, 'TOTAL'),
       CAST(SUM(h.TurnosTrimestreInicial) AS decimal(12,2)),
       CAST(SUM(h.EpisodiosTrimestreInicial) / NULLIF(SUM(h.TurnosTrimestreInicial), 0) - SUM(h.EpisodiosTrimestreReciente) / NULLIF(SUM(h.TurnosTrimestreReciente), 0) AS decimal(10,4))
FROM dbo.HechoAgitacionPorTurno h JOIN dbo.DimIntervencion di ON di.KeyIntervencion = h.KeyIntervencion
GROUP BY ROLLUP (di.Modalidad);

PRINT '--- 6. Reconciliación de hechos de la aplicación web (07b) frente al Datamart oficial';
SELECT kpi, valor_app = CAST(valor AS decimal(12,4)), valor_esperado = CAST(esperado AS decimal(12,4)),
       coincide = CASE WHEN ABS(valor - esperado) < 0.0005 THEN 'Sí' ELSE 'NO' END
FROM (
    SELECT 'K1 (HechoRespuestaDiaria)' AS kpi,
           100.0 * SUM(Positivas) / NULLIF(SUM(Positivas + Neutras + Negativas), 0) AS valor, 60.262769 AS esperado
    FROM dbo.HechoRespuestaDiaria
    UNION ALL
    SELECT 'K6 (HechoRespuestaDiaria)',
           SUM(MinutosRespuesta) / NULLIF(SUM(ConRespuesta), 0), 2.664974
    FROM dbo.HechoRespuestaDiaria
    UNION ALL
    SELECT 'K2 (HechoPuntajeValido)',
           AVG(b.Puntaje - s.Puntaje), 6.772932
    FROM (
        SELECT KeyPaciente, FechaHora, Puntaje,
               ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY FechaHora DESC, IdEvaluacion DESC) rn
        FROM dbo.HechoPuntajeValido WHERE Instrumento = 'CMAI' AND Momento = 'SEGUIMIENTO'
    ) s
    CROSS APPLY (
        SELECT TOP (1) Puntaje FROM dbo.HechoPuntajeValido h
        WHERE h.KeyPaciente = s.KeyPaciente AND h.Instrumento = 'CMAI' AND h.Momento = 'INICIAL' AND h.FechaHora < s.FechaHora
        ORDER BY h.FechaHora, h.IdEvaluacion
    ) b
    WHERE s.rn = 1
    UNION ALL
    SELECT 'K3 (HechoPuntajeValido)',
           AVG(b.Puntaje - s.Puntaje), 4.808981
    FROM (
        SELECT KeyPaciente, FechaHora, Puntaje,
               ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY FechaHora DESC, IdEvaluacion DESC) rn
        FROM dbo.HechoPuntajeValido WHERE Instrumento = 'CSDD' AND Momento = 'SEGUIMIENTO'
    ) s
    CROSS APPLY (
        SELECT TOP (1) Puntaje FROM dbo.HechoPuntajeValido h
        WHERE h.KeyPaciente = s.KeyPaciente AND h.Instrumento = 'CSDD' AND h.Momento = 'INICIAL' AND h.FechaHora < s.FechaHora
        ORDER BY h.FechaHora, h.IdEvaluacion
    ) b
    WHERE s.rn = 1
    UNION ALL
    SELECT 'K5 (HechoPuntajeValido)',
           AVG(Puntaje), 20.006148
    FROM (
        SELECT Puntaje, ROW_NUMBER() OVER (PARTITION BY KeyPaciente ORDER BY FechaHora DESC, IdEvaluacion DESC) rn
        FROM dbo.HechoPuntajeValido WHERE Instrumento = 'MMSE'
    ) m
    WHERE m.rn = 1
    UNION ALL
    SELECT 'K7 (HechoTurnoDiario)',
           AVG(inicial - reciente), 1.330011
    FROM (
        SELECT KeyPaciente,
               MAX(CASE WHEN trimestre = primero THEN tasa END) inicial,
               MAX(CASE WHEN trimestre = ultimo  THEN tasa END) reciente
        FROM (
            SELECT h.KeyPaciente,
                   DATETRUNC(quarter, t.idTiempo) trimestre,
                   CAST(SUM(h.Episodios) AS decimal(19,9)) / SUM(h.TurnosValidos) tasa,
                   MIN(DATETRUNC(quarter, t.idTiempo)) OVER (PARTITION BY h.KeyPaciente) primero,
                   MAX(DATETRUNC(quarter, t.idTiempo)) OVER (PARTITION BY h.KeyPaciente) ultimo
            FROM dbo.HechoTurnoDiario h JOIN dbo.DimTiempo t ON t.KeyTiempo = h.KeyTiempo
            GROUP BY h.KeyPaciente, DATETRUNC(quarter, t.idTiempo)
        ) e
        WHERE primero <> ultimo AND trimestre IN (primero, ultimo)
        GROUP BY KeyPaciente
    ) t
) app;
