/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 05 · Migración de HechoEvaluacionCmaiCsdd
   Análisis dimensional 3 · Evaluación CMAI y CSDD (medidas M11 y M12; indicadores K2 y K3).
   ----------------------------------------------------------------------------
   Grano: una evaluación de intervención de un paciente (en cada una se aplican
   el CMAI y el CSDD), repartida entre las unidades de exposición de las sesiones
   del paciente entre la evaluación basal y la evaluada (sección 3.6.2). Una
   unidad es una pista que sonó en una participación; una participación sin
   música es una unidad con la música «Sin exposición documentada»; sin sesiones
   en el periodo hay una unidad con los miembros especiales (música, intervención
   «Sin exposición documentada» y cuidador «Sin responsable documentado»).
   Cada fila de la evaluación se identifica por música, actividad y modalidad y
   responsable de esas unidades, y sus medidas se multiplican por el peso
   (unidades de la combinación ÷ unidades del periodo; suma 1 por evaluación).
   Solo cuentan los puntajes válidos. Par válido = puntaje basal (evaluación
   INICIAL) y puntaje del último seguimiento; sus medidas van en las filas de
   ese último seguimiento:
       K2 = SUM(ReduccionCmai) ÷ SUM(ParesValidosCmai)
       K3 = SUM(ReduccionCsdd) ÷ SUM(ParesValidosCsdd)
   Los puntajes promedio son SUM(PuntajeCmai) ÷ SUM(EvaluacionesConCmai) (y CSDD).
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

CREATE OR ALTER VIEW dbo.v_datosHechoEvaluacionCmaiCsdd AS
WITH ev AS (
    SELECT e.id_evaluacion_paciente, e.id_paciente,
           fecha   = CAST(e.fecha_hora_evaluacion AS date),
           momento = e.momento_evaluacion,
           cmai    = MAX(CASE WHEN i.codigo_instrumento = 'CMAI' AND r.estado_puntaje = 'VALIDO' THEN r.puntuacion_obtenida END),
           csdd    = MAX(CASE WHEN i.codigo_instrumento = 'CSDD' AND r.estado_puntaje = 'VALIDO' THEN r.puntuacion_obtenida END)
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[evaluacion_paciente] e
    JOIN [BD_Musicoterapia_Alzheimer].[dbo].[resultado_evaluacion] r ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
    JOIN [BD_Musicoterapia_Alzheimer].[dbo].[instrumento_evaluacion] i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
    WHERE e.condicion_evaluada = 'INTERVENCION'
    GROUP BY e.id_evaluacion_paciente, e.id_paciente, CAST(e.fecha_hora_evaluacion AS date), e.momento_evaluacion
),
basal AS (SELECT id_paciente, cmai, csdd FROM ev WHERE momento = 'INICIAL'),
ult AS (    -- último seguimiento por paciente (fecha más reciente) para cada instrumento con puntaje válido
    SELECT id_evaluacion_paciente, id_paciente, cmai, csdd,
           rn_cmai = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY CASE WHEN cmai IS NULL THEN 1 ELSE 0 END, fecha DESC),
           rn_csdd = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY CASE WHEN csdd IS NULL THEN 1 ELSE 0 END, fecha DESC)
    FROM ev WHERE momento = 'SEGUIMIENTO'
),
par AS (
    SELECT u.id_evaluacion_paciente,
           par_cmai = CASE WHEN u.rn_cmai = 1 AND u.cmai IS NOT NULL AND b.cmai IS NOT NULL THEN 1 ELSE 0 END,
           par_csdd = CASE WHEN u.rn_csdd = 1 AND u.csdd IS NOT NULL AND b.csdd IS NOT NULL THEN 1 ELSE 0 END,
           b_cmai = b.cmai, u_cmai = u.cmai, b_csdd = b.csdd, u_csdd = u.csdd
    FROM ult u JOIN basal b ON b.id_paciente = u.id_paciente
),
fb AS (     -- fecha de la evaluación basal de cada paciente (inicio de la ventana de sesiones)
    SELECT id_paciente, fecha, fb = MIN(fb) FROM dbo.v_aux_evaluacionesIntervencion GROUP BY id_paciente, fecha
),
eva AS (
    SELECT ev.id_paciente, ev.fecha, fb.fb, ev.cmai, ev.csdd,
           par_cmai = ISNULL(p.par_cmai, 0), p.b_cmai, p.u_cmai,
           par_csdd = ISNULL(p.par_csdd, 0), p.b_csdd, p.u_csdd
    FROM ev
    JOIN fb ON fb.id_paciente = ev.id_paciente AND fb.fecha = ev.fecha
    LEFT JOIN par p ON p.id_evaluacion_paciente = ev.id_evaluacion_paciente
),
unid AS (   -- unidades de exposición del periodo; sin sesiones, una unidad con los miembros especiales
    SELECT e.id_paciente, e.fecha,
           id_cancion     = ISNULL(u.id_cancion, 0),
           id_lista       = ISNULL(u.id_lista, 0),
           actividad      = ISNULL(u.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
           modalidad      = ISNULL(u.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA'),
           id_responsable = ISNULL(u.id_responsable, 0)
    FROM eva e
    LEFT JOIN dbo.v_aux_unidadesExposicion u ON u.id_paciente = e.id_paciente AND u.fecha BETWEEN e.fb AND e.fecha
),
rep AS (
    SELECT id_paciente, fecha, id_cancion, id_lista, actividad, modalidad, id_responsable,
           n     = COUNT(*),
           total = SUM(COUNT(*)) OVER (PARTITION BY id_paciente, fecha)
    FROM unid
    GROUP BY id_paciente, fecha, id_cancion, id_lista, actividad, modalidad, id_responsable
)
SELECT
    idPaciente          = e.id_paciente,
    idTiempo            = e.fecha,
    idCancion           = r.id_cancion,
    idListaReproduccion = r.id_lista,
    idActividad         = r.actividad,
    idModalidad         = r.modalidad,
    idUsuarioSistema    = r.id_responsable,
    PuntajeCmai         = w.peso * ISNULL(e.cmai, 0),
    EvaluacionesConCmai = CASE WHEN e.cmai IS NOT NULL THEN w.peso ELSE 0 END,
    PuntajeCsdd         = w.peso * ISNULL(e.csdd, 0),
    EvaluacionesConCsdd = CASE WHEN e.csdd IS NOT NULL THEN w.peso ELSE 0 END,
    ParesValidosCmai    = w.peso * e.par_cmai,
    CmaiBasalPar        = w.peso * CASE WHEN e.par_cmai = 1 THEN e.b_cmai ELSE 0 END,
    CmaiSeguimientoPar  = w.peso * CASE WHEN e.par_cmai = 1 THEN e.u_cmai ELSE 0 END,
    ReduccionCmai       = w.peso * CASE WHEN e.par_cmai = 1 THEN e.b_cmai - e.u_cmai ELSE 0 END,
    RespondedoresCmai   = w.peso * CASE WHEN e.par_cmai = 1 AND e.b_cmai - e.u_cmai >= 6 THEN 1 ELSE 0 END,
    ParesValidosCsdd    = w.peso * e.par_csdd,
    CsddBasalPar        = w.peso * CASE WHEN e.par_csdd = 1 THEN e.b_csdd ELSE 0 END,
    CsddSeguimientoPar  = w.peso * CASE WHEN e.par_csdd = 1 THEN e.u_csdd ELSE 0 END,
    ReduccionCsdd       = w.peso * CASE WHEN e.par_csdd = 1 THEN e.b_csdd - e.u_csdd ELSE 0 END,
    PacientesBasalCsddMayor10 = w.peso * CASE WHEN e.par_csdd = 1 AND e.b_csdd > 10 THEN 1 ELSE 0 END,
    PacientesCruzanCorteCsdd  = w.peso * CASE WHEN e.par_csdd = 1 AND e.b_csdd > 10 AND e.u_csdd <= 10 THEN 1 ELSE 0 END
FROM eva e
JOIN rep r ON r.id_paciente = e.id_paciente AND r.fecha = e.fecha
CROSS APPLY (SELECT peso = CAST(CAST(r.n AS decimal(18,12)) / r.total AS decimal(19,12))) w;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCmaiCsdd] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, dm.KeyMusica, di.KeyIntervencion, dc.KeyCuidador,
        v.PuntajeCmai, v.EvaluacionesConCmai, v.PuntajeCsdd, v.EvaluacionesConCsdd,
        v.ParesValidosCmai, v.CmaiBasalPar, v.CmaiSeguimientoPar, v.ReduccionCmai, v.RespondedoresCmai,
        v.ParesValidosCsdd, v.CsddBasalPar, v.CsddSeguimientoPar, v.ReduccionCsdd,
        v.PacientesBasalCsddMayor10, v.PacientesCruzanCorteCsdd
 FROM v_datosHechoEvaluacionCmaiCsdd v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica]       dm ON dm.idCancion = v.idCancion AND dm.idListaReproduccion = v.idListaReproduccion
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador]     dc ON dc.idUsuarioSistema = v.idUsuarioSistema) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo AND oltp.KeyMusica = hecho.KeyMusica
AND oltp.KeyIntervencion = hecho.KeyIntervencion AND oltp.KeyCuidador = hecho.KeyCuidador
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
            PuntajeCmai, EvaluacionesConCmai, PuntajeCsdd, EvaluacionesConCsdd,
            ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
            ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
            PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd)
    VALUES (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
            PuntajeCmai, EvaluacionesConCmai, PuntajeCsdd, EvaluacionesConCsdd,
            ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
            ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
            PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd);
GO
SELECT 'HechoEvaluacionCmaiCsdd' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCmaiCsdd];
