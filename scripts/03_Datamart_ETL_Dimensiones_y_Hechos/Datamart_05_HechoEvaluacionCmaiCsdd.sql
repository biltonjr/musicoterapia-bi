USE [Datamart_Musicoterapia_Alzheimer];
GO

-- HechoEvaluacionCmaiCsdd
CREATE OR ALTER VIEW dbo.v_evaluacionesCmaiCsdd AS
SELECT e.id_evaluacion_paciente,
       e.id_paciente,
       fecha = CAST(e.fecha_hora_evaluacion AS date),
       momento = e.momento_evaluacion,
       cmai = MAX(CASE WHEN i.codigo_instrumento = 'CMAI' AND r.estado_puntaje = 'VALIDO' THEN r.puntuacion_obtenida END),
       csdd = MAX(CASE WHEN i.codigo_instrumento = 'CSDD' AND r.estado_puntaje = 'VALIDO' THEN r.puntuacion_obtenida END)
FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente AS e
JOIN [BD_Musicoterapia_Alzheimer].dbo.resultado_evaluacion AS r
    ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
JOIN [BD_Musicoterapia_Alzheimer].dbo.instrumento_evaluacion AS i
    ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
WHERE e.condicion_evaluada = 'INTERVENCION'
GROUP BY e.id_evaluacion_paciente, e.id_paciente, CAST(e.fecha_hora_evaluacion AS date), e.momento_evaluacion;
GO

CREATE OR ALTER VIEW dbo.v_seguimientosCmaiCsdd AS
SELECT id_evaluacion_paciente, id_paciente, cmai, csdd,
       rn_cmai = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY CASE WHEN cmai IS NULL THEN 1 ELSE 0 END, fecha DESC),
       rn_csdd = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY CASE WHEN csdd IS NULL THEN 1 ELSE 0 END, fecha DESC)
FROM dbo.v_evaluacionesCmaiCsdd
WHERE momento = 'SEGUIMIENTO';
GO

CREATE OR ALTER VIEW dbo.v_paresCmaiCsdd AS
SELECT u.id_evaluacion_paciente,
       par_cmai = CASE WHEN u.rn_cmai = 1 AND u.cmai IS NOT NULL AND b.cmai IS NOT NULL THEN 1 ELSE 0 END,
       par_csdd = CASE WHEN u.rn_csdd = 1 AND u.csdd IS NOT NULL AND b.csdd IS NOT NULL THEN 1 ELSE 0 END,
       b_cmai = b.cmai, u_cmai = u.cmai,
       b_csdd = b.csdd, u_csdd = u.csdd
FROM dbo.v_seguimientosCmaiCsdd AS u
JOIN dbo.v_evaluacionesCmaiCsdd AS b
    ON b.id_paciente = u.id_paciente AND b.momento = 'INICIAL';
GO

CREATE OR ALTER VIEW dbo.v_fechaBasalEvaluacion AS
SELECT id_paciente, fecha, fb = MIN(fb)
FROM dbo.v_aux_evaluacionesIntervencion
GROUP BY id_paciente, fecha;
GO

CREATE OR ALTER VIEW dbo.v_periodoCmaiCsdd AS
SELECT ev.id_paciente, ev.fecha, f.fb, ev.cmai, ev.csdd,
       par_cmai = ISNULL(p.par_cmai, 0), p.b_cmai, p.u_cmai,
       par_csdd = ISNULL(p.par_csdd, 0), p.b_csdd, p.u_csdd
FROM dbo.v_evaluacionesCmaiCsdd AS ev
JOIN dbo.v_fechaBasalEvaluacion AS f
    ON f.id_paciente = ev.id_paciente AND f.fecha = ev.fecha
LEFT JOIN dbo.v_paresCmaiCsdd AS p
    ON p.id_evaluacion_paciente = ev.id_evaluacion_paciente;
GO

CREATE OR ALTER VIEW dbo.v_repartoCmaiCsdd AS
SELECT e.id_paciente, e.fecha,
       id_cancion = ISNULL(u.id_cancion, 0),
       id_lista = ISNULL(u.id_lista, 0),
       actividad = ISNULL(u.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
       modalidad = ISNULL(u.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA'),
       id_responsable = ISNULL(u.id_responsable, 0),
       peso = CAST(CAST(COUNT(*) AS decimal(18,12)) / SUM(COUNT(*)) OVER (PARTITION BY e.id_paciente, e.fecha) AS decimal(19,12))
FROM dbo.v_periodoCmaiCsdd AS e
LEFT JOIN dbo.v_aux_unidadesExposicion AS u
    ON u.id_paciente = e.id_paciente AND u.fecha BETWEEN e.fb AND e.fecha
GROUP BY e.id_paciente, e.fecha, ISNULL(u.id_cancion, 0), ISNULL(u.id_lista, 0),
         ISNULL(u.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
         ISNULL(u.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA'), ISNULL(u.id_responsable, 0);
GO

CREATE OR ALTER VIEW dbo.v_HechoEvaluacionCmaiCsdd AS
SELECT dp.KeyPaciente, dt.KeyTiempo, dm.KeyMusica, di.KeyIntervencion, dc.KeyCuidador,
       PuntajeCmai = r.peso * ISNULL(e.cmai, 0),
       EvaluacionesConCmai = CASE WHEN e.cmai IS NOT NULL THEN r.peso ELSE 0 END,
       PuntajeCsdd = r.peso * ISNULL(e.csdd, 0),
       EvaluacionesConCsdd = CASE WHEN e.csdd IS NOT NULL THEN r.peso ELSE 0 END,
       ParesValidosCmai = r.peso * e.par_cmai,
       CmaiBasalPar = r.peso * CASE WHEN e.par_cmai = 1 THEN e.b_cmai ELSE 0 END,
       CmaiSeguimientoPar = r.peso * CASE WHEN e.par_cmai = 1 THEN e.u_cmai ELSE 0 END,
       ReduccionCmai = r.peso * CASE WHEN e.par_cmai = 1 THEN e.b_cmai - e.u_cmai ELSE 0 END,
       RespondedoresCmai = r.peso * CASE WHEN e.par_cmai = 1 AND e.b_cmai - e.u_cmai >= 6 THEN 1 ELSE 0 END,
       ParesValidosCsdd = r.peso * e.par_csdd,
       CsddBasalPar = r.peso * CASE WHEN e.par_csdd = 1 THEN e.b_csdd ELSE 0 END,
       CsddSeguimientoPar = r.peso * CASE WHEN e.par_csdd = 1 THEN e.u_csdd ELSE 0 END,
       ReduccionCsdd = r.peso * CASE WHEN e.par_csdd = 1 THEN e.b_csdd - e.u_csdd ELSE 0 END,
       PacientesBasalCsddMayor10 = r.peso * CASE WHEN e.par_csdd = 1 AND e.b_csdd > 10 THEN 1 ELSE 0 END,
       PacientesCruzanCorteCsdd = r.peso * CASE WHEN e.par_csdd = 1 AND e.b_csdd > 10 AND e.u_csdd <= 10 THEN 1 ELSE 0 END
FROM dbo.v_periodoCmaiCsdd AS e
JOIN dbo.v_repartoCmaiCsdd AS r ON r.id_paciente = e.id_paciente AND r.fecha = e.fecha
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = e.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = e.fecha
JOIN dbo.DimMusica AS dm ON dm.idCancion = r.id_cancion AND dm.idListaReproduccion = r.id_lista
JOIN dbo.DimIntervencion AS di ON di.idActividad = r.actividad AND di.idModalidad = r.modalidad
JOIN dbo.DimCuidador AS dc ON dc.idUsuarioSistema = r.id_responsable;
GO

-- El índice columnstore se desactiva durante la carga y se reconstruye comprimido al final.
ALTER INDEX NCCI_HechoEvaluacionCmaiCsdd ON dbo.HechoEvaluacionCmaiCsdd DISABLE;
TRUNCATE TABLE dbo.HechoEvaluacionCmaiCsdd;
INSERT dbo.HechoEvaluacionCmaiCsdd (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
       PuntajeCmai, EvaluacionesConCmai, PuntajeCsdd, EvaluacionesConCsdd,
       ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
       ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
       PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd)
SELECT KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
       PuntajeCmai, EvaluacionesConCmai, PuntajeCsdd, EvaluacionesConCsdd,
       ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
       ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
       PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd
FROM dbo.v_HechoEvaluacionCmaiCsdd;
ALTER INDEX NCCI_HechoEvaluacionCmaiCsdd ON dbo.HechoEvaluacionCmaiCsdd REBUILD;
GO
