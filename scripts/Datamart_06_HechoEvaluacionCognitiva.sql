/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 06 · Migración de HechoEvaluacionCognitiva
   Análisis dimensional 4 · Evaluación cognitiva (medida M13; indicador K5).
   ----------------------------------------------------------------------------
   Grano: un MMSE por paciente y visita clínica (se incluyen también los que no
   tienen puntaje válido, con puntaje 0 y sin contar en EvaluacionesConMmse),
   repartido entre las actividades y modalidades de las sesiones acumuladas del
   paciente hasta la fecha del MMSE (sección 3.6.2). Peso = participaciones de la
   combinación ÷ participaciones acumuladas; suma 1 por MMSE. Sin sesiones
   previas: miembro «Sin exposición previa».
   Las medidas del último MMSE válido de cada paciente van en esa evaluación:
       K5 = SUM(PuntajeUltimoMmse) ÷ SUM(PacientesUltimoMmse)
       Variación = SUM(VariacionMmse) ÷ SUM(PacientesConVariacionMmse)
       Puntaje promedio = SUM(PuntajeMmse) ÷ SUM(EvaluacionesConMmse)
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

CREATE OR ALTER VIEW dbo.v_datosHechoEvaluacionCognitiva AS
WITH val AS (   -- solo los MMSE con puntaje válido: último, primero y cantidad por paciente
    SELECT id_evaluacion_paciente, id_paciente, fecha, p,
           rn_ult = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY fecha DESC, id_evaluacion_paciente DESC),
           n      = COUNT(*) OVER (PARTITION BY id_paciente),
           p_pri  = FIRST_VALUE(p) OVER (PARTITION BY id_paciente ORDER BY fecha ASC, id_evaluacion_paciente ASC),
           f_pri  = MIN(fecha) OVER (PARTITION BY id_paciente)
    FROM dbo.v_aux_evaluacionesMmse
    WHERE p IS NOT NULL
),
eva AS (
    SELECT ev.id_paciente, ev.fecha, ev.p,
           ultimo  = CASE WHEN v.rn_ult = 1 THEN 1 ELSE 0 END,
           p_ult   = CASE WHEN v.rn_ult = 1 THEN v.p ELSE 0 END,
           con_var = CASE WHEN v.rn_ult = 1 AND v.n >= 2 AND v.fecha <> v.f_pri THEN 1 ELSE 0 END,
           variac  = CASE WHEN v.rn_ult = 1 AND v.n >= 2 AND v.fecha <> v.f_pri THEN v.p - v.p_pri ELSE 0 END
    FROM dbo.v_aux_evaluacionesMmse ev
    LEFT JOIN val v ON v.id_evaluacion_paciente = ev.id_evaluacion_paciente
),
unid AS (   -- participaciones acumuladas hasta la fecha del MMSE
    SELECT e.id_paciente, e.fecha,
           actividad = ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_PREVIA'),
           modalidad = ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_PREVIA')
    FROM eva e
    LEFT JOIN dbo.v_aux_participaciones p ON p.id_paciente = e.id_paciente AND p.fecha <= e.fecha
),
rep AS (
    SELECT id_paciente, fecha, actividad, modalidad,
           n     = COUNT(*),
           total = SUM(COUNT(*)) OVER (PARTITION BY id_paciente, fecha)
    FROM unid
    GROUP BY id_paciente, fecha, actividad, modalidad
)
SELECT
    idPaciente   = e.id_paciente,
    idTiempo     = e.fecha,
    idActividad  = r.actividad,
    idModalidad  = r.modalidad,
    PuntajeMmse               = w.peso * ISNULL(e.p, 0),
    EvaluacionesConMmse       = CASE WHEN e.p IS NOT NULL THEN w.peso ELSE 0 END,
    PacientesUltimoMmse       = w.peso * e.ultimo,
    PuntajeUltimoMmse         = w.peso * e.p_ult,
    PacientesConVariacionMmse = w.peso * e.con_var,
    VariacionMmse             = w.peso * e.variac
FROM eva e
JOIN rep r ON r.id_paciente = e.id_paciente AND r.fecha = e.fecha
CROSS APPLY (SELECT peso = CAST(CAST(r.n AS decimal(18,12)) / r.total AS decimal(19,12))) w;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCognitiva] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, di.KeyIntervencion, v.PuntajeMmse, v.EvaluacionesConMmse,
        v.PacientesUltimoMmse, v.PuntajeUltimoMmse, v.PacientesConVariacionMmse, v.VariacionMmse
 FROM v_datosHechoEvaluacionCognitiva v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad) AS oltp
ON oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo AND oltp.KeyIntervencion = hecho.KeyIntervencion
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyIntervencion, PuntajeMmse, EvaluacionesConMmse,
            PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse)
    VALUES (KeyPaciente, KeyTiempo, KeyIntervencion, PuntajeMmse, EvaluacionesConMmse,
            PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse);
GO
SELECT 'HechoEvaluacionCognitiva' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCognitiva];
