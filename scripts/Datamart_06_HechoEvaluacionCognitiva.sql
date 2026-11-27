/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 06 · Migración de HechoEvaluacionCognitiva
   Análisis dimensional 4 · Evaluación cognitiva (medida M13; indicador K5).
   ----------------------------------------------------------------------------
   Grano: un MMSE por paciente y visita clínica (se incluyen también los que no
   tienen puntaje válido, con PuntajeMmse nulo).
   Las medidas del último MMSE válido de cada paciente van en esa fila:
       K5 = SUM(PuntajeUltimoMmse) ÷ SUM(PacientesUltimoMmse)
       Variación = SUM(VariacionMmse) ÷ SUM(PacientesConVariacionMmse)
   La intervención se vincula con las sesiones acumuladas del paciente hasta la
   fecha del MMSE (sección 3.6.2); el peso = sesiones de la actividad y modalidad
   ÷ sesiones acumuladas y suma 1. Sin sesiones previas: «Sin exposición previa».
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

/* Vista auxiliar: un MMSE por evaluación clínica con su puntaje válido (o nulo) */
CREATE OR ALTER VIEW dbo.v_aux_evaluacionesMmse AS
SELECT e.id_evaluacion_paciente, e.id_paciente,
       fecha = CAST(e.fecha_hora_evaluacion AS date),
       p     = MAX(CASE WHEN r.estado_puntaje = 'VALIDO' THEN r.puntuacion_obtenida END)
FROM [BD_Musicoterapia_Alzheimer].[dbo].[evaluacion_paciente] e
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[resultado_evaluacion] r ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[instrumento_evaluacion] i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
WHERE i.codigo_instrumento = 'MMSE'
GROUP BY e.id_evaluacion_paciente, e.id_paciente, CAST(e.fecha_hora_evaluacion AS date);
GO

/* ------------------------------- Hecho ------------------------------- */
CREATE OR ALTER VIEW dbo.v_datosHechoEvaluacionCognitiva AS
WITH val AS (   -- solo los MMSE con puntaje válido: último, primero y cantidad por paciente
    SELECT id_evaluacion_paciente, id_paciente, fecha, p,
           rn_ult = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY fecha DESC, id_evaluacion_paciente DESC),
           n      = COUNT(*) OVER (PARTITION BY id_paciente),
           p_pri  = FIRST_VALUE(p) OVER (PARTITION BY id_paciente ORDER BY fecha ASC, id_evaluacion_paciente ASC),
           f_pri  = MIN(fecha) OVER (PARTITION BY id_paciente)
    FROM dbo.v_aux_evaluacionesMmse
    WHERE p IS NOT NULL
)
SELECT
    idPaciente = ev.id_paciente,
    idTiempo   = ev.fecha,
    PuntajeMmse = ev.p,
    PacientesUltimoMmse       = CASE WHEN v.rn_ult = 1 THEN 1 ELSE 0 END,
    PuntajeUltimoMmse         = CASE WHEN v.rn_ult = 1 THEN v.p ELSE 0 END,
    PacientesConVariacionMmse = CASE WHEN v.rn_ult = 1 AND v.n >= 2 AND v.fecha <> v.f_pri THEN 1 ELSE 0 END,
    VariacionMmse             = CASE WHEN v.rn_ult = 1 AND v.n >= 2 AND v.fecha <> v.f_pri THEN v.p - v.p_pri ELSE 0 END
FROM dbo.v_aux_evaluacionesMmse ev
LEFT JOIN val v ON v.id_evaluacion_paciente = ev.id_evaluacion_paciente;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCognitiva] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, v.PuntajeMmse, v.PacientesUltimoMmse, v.PuntajeUltimoMmse,
        v.PacientesConVariacionMmse, v.VariacionMmse
 FROM v_datosHechoEvaluacionCognitiva v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]   dt ON dt.idTiempo = v.idTiempo) AS oltp
ON oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, PuntajeMmse, PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse)
    VALUES (KeyPaciente, KeyTiempo, PuntajeMmse, PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse);
GO

/* ----------------- Puente con Intervención (peso = sesiones) ----------------- */
CREATE OR ALTER VIEW dbo.v_datosPuenteEvaluacionCognitivaIntervencion AS
WITH g AS (
    SELECT ev.id_paciente, ev.fecha,
           actividad = ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_PREVIA'),
           modalidad = ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_PREVIA'),
           n         = COUNT(*)
    FROM dbo.v_aux_evaluacionesMmse ev
    LEFT JOIN v_aux_participaciones p ON p.id_paciente = ev.id_paciente AND p.fecha <= ev.fecha
    GROUP BY ev.id_paciente, ev.fecha, ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_PREVIA'), ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_PREVIA')
)
SELECT idPaciente = id_paciente, idTiempo = fecha, idActividad = actividad, idModalidad = modalidad,
       Peso = CAST(n AS decimal(18,12)) / SUM(n) OVER (PARTITION BY id_paciente, fecha)
FROM g;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCognitivaIntervencion] AS puente USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, di.KeyIntervencion, v.Peso
 FROM v_datosPuenteEvaluacionCognitivaIntervencion v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad) AS oltp
ON oltp.KeyPaciente = puente.KeyPaciente AND oltp.KeyTiempo = puente.KeyTiempo AND oltp.KeyIntervencion = puente.KeyIntervencion
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyIntervencion, Peso) VALUES (KeyPaciente, KeyTiempo, KeyIntervencion, Peso);
GO
SELECT 'HechoEvaluacionCognitiva' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCognitiva]
UNION ALL SELECT 'PuenteEvaluacionCognitivaIntervencion', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCognitivaIntervencion];
