USE [Datamart_Musicoterapia_Alzheimer];
GO

-- HechoEvaluacionCognitiva
CREATE OR ALTER VIEW dbo.v_aux_evaluacionesMmse AS
SELECT e.id_evaluacion_paciente,
       e.id_paciente,
       fecha = CAST(e.fecha_hora_evaluacion AS date),
       p = MAX(CASE WHEN r.estado_puntaje = 'VALIDO' THEN r.puntuacion_obtenida END)
FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente AS e
JOIN [BD_Musicoterapia_Alzheimer].dbo.resultado_evaluacion AS r
    ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
JOIN [BD_Musicoterapia_Alzheimer].dbo.instrumento_evaluacion AS i
    ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
WHERE i.codigo_instrumento = 'MMSE'
GROUP BY e.id_evaluacion_paciente, e.id_paciente, CAST(e.fecha_hora_evaluacion AS date);
GO

CREATE OR ALTER VIEW dbo.v_mmseValidos AS
SELECT id_evaluacion_paciente, id_paciente, fecha, p,
       rn_ult = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY fecha DESC, id_evaluacion_paciente DESC),
       n = COUNT(*) OVER (PARTITION BY id_paciente),
       p_pri = FIRST_VALUE(p) OVER (PARTITION BY id_paciente ORDER BY fecha ASC, id_evaluacion_paciente ASC),
       f_pri = MIN(fecha) OVER (PARTITION BY id_paciente)
FROM dbo.v_aux_evaluacionesMmse
WHERE p IS NOT NULL;
GO

CREATE OR ALTER VIEW dbo.v_mmsePaciente AS
SELECT ev.id_paciente, ev.fecha, ev.p,
       ultimo = CASE WHEN v.rn_ult = 1 THEN 1 ELSE 0 END,
       p_ult = CASE WHEN v.rn_ult = 1 THEN v.p ELSE 0 END,
       con_var = CASE WHEN v.rn_ult = 1 AND v.n >= 2 AND v.fecha <> v.f_pri THEN 1 ELSE 0 END,
       variac = CASE WHEN v.rn_ult = 1 AND v.n >= 2 AND v.fecha <> v.f_pri THEN v.p - v.p_pri ELSE 0 END
FROM dbo.v_aux_evaluacionesMmse AS ev
LEFT JOIN dbo.v_mmseValidos AS v
    ON v.id_evaluacion_paciente = ev.id_evaluacion_paciente;
GO

CREATE OR ALTER VIEW dbo.v_repartoMmse AS
SELECT e.id_paciente, e.fecha,
       actividad = ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_PREVIA'),
       modalidad = ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_PREVIA'),
       peso = CAST(CAST(COUNT(*) AS decimal(18,12)) / SUM(COUNT(*)) OVER (PARTITION BY e.id_paciente, e.fecha) AS decimal(19,12))
FROM dbo.v_mmsePaciente AS e
LEFT JOIN dbo.v_aux_participaciones AS p
    ON p.id_paciente = e.id_paciente AND p.fecha <= e.fecha
GROUP BY e.id_paciente, e.fecha,
         ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_PREVIA'),
         ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_PREVIA');
GO

CREATE OR ALTER VIEW dbo.v_HechoEvaluacionCognitiva AS
SELECT dp.KeyPaciente, dt.KeyTiempo, di.KeyIntervencion,
       PuntajeMmse = r.peso * ISNULL(e.p, 0),
       EvaluacionesConMmse = CASE WHEN e.p IS NOT NULL THEN r.peso ELSE 0 END,
       PacientesUltimoMmse = r.peso * e.ultimo,
       PuntajeUltimoMmse = r.peso * e.p_ult,
       PacientesConVariacionMmse = r.peso * e.con_var,
       VariacionMmse = r.peso * e.variac
FROM dbo.v_mmsePaciente AS e
JOIN dbo.v_repartoMmse AS r ON r.id_paciente = e.id_paciente AND r.fecha = e.fecha
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = e.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = e.fecha
JOIN dbo.DimIntervencion AS di ON di.idActividad = r.actividad AND di.idModalidad = r.modalidad;
GO

-- El índice columnstore se desactiva durante la carga y se reconstruye comprimido al final.
ALTER INDEX NCCI_HechoEvaluacionCognitiva ON dbo.HechoEvaluacionCognitiva DISABLE;
TRUNCATE TABLE dbo.HechoEvaluacionCognitiva;
INSERT dbo.HechoEvaluacionCognitiva (KeyPaciente, KeyTiempo, KeyIntervencion, PuntajeMmse, EvaluacionesConMmse,
       PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse)
SELECT KeyPaciente, KeyTiempo, KeyIntervencion, PuntajeMmse, EvaluacionesConMmse,
       PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse
FROM dbo.v_HechoEvaluacionCognitiva;
ALTER INDEX NCCI_HechoEvaluacionCognitiva ON dbo.HechoEvaluacionCognitiva REBUILD;
GO
