/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 05 · Migración de HechoEvaluacionCmaiCsdd
   Análisis dimensional 3 · Evaluación CMAI y CSDD (medidas M11 y M12; indicadores K2 y K3).
   ----------------------------------------------------------------------------
   Grano: una evaluación de intervención de un paciente (en cada una se aplican
   el CMAI y el CSDD). Solo cuentan los puntajes válidos.
   Par válido = puntaje basal (evaluación INICIAL) y puntaje del último
   seguimiento. Las medidas del par van en la fila de ese último seguimiento:
       K2 = SUM(ReduccionCmai) ÷ SUM(ParesValidosCmai)
       K3 = SUM(ReduccionCsdd) ÷ SUM(ParesValidosCsdd)
   Música, intervención y cuidador se vinculan con las sesiones del paciente entre
   la evaluación basal y la evaluación considerada (sección 3.6.2); el peso reparte
   la fila entre los miembros y suma 1. Sin sesiones en el periodo: miembros
   «Sin exposición documentada» / «Sin responsable documentado».
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

/* ------------------------------- Hecho ------------------------------- */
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
)
SELECT
    idPaciente = ev.id_paciente,
    idTiempo   = ev.fecha,
    PuntajeCmai = ev.cmai,
    PuntajeCsdd = ev.csdd,
    ParesValidosCmai  = ISNULL(p.par_cmai, 0),
    CmaiBasalPar      = CASE WHEN p.par_cmai = 1 THEN p.b_cmai ELSE 0 END,
    CmaiSeguimientoPar= CASE WHEN p.par_cmai = 1 THEN p.u_cmai ELSE 0 END,
    ReduccionCmai     = CASE WHEN p.par_cmai = 1 THEN p.b_cmai - p.u_cmai ELSE 0 END,
    RespondedoresCmai = CASE WHEN p.par_cmai = 1 AND p.b_cmai - p.u_cmai >= 6 THEN 1 ELSE 0 END,
    ParesValidosCsdd  = ISNULL(p.par_csdd, 0),
    CsddBasalPar      = CASE WHEN p.par_csdd = 1 THEN p.b_csdd ELSE 0 END,
    CsddSeguimientoPar= CASE WHEN p.par_csdd = 1 THEN p.u_csdd ELSE 0 END,
    ReduccionCsdd     = CASE WHEN p.par_csdd = 1 THEN p.b_csdd - p.u_csdd ELSE 0 END,
    PacientesBasalCsddMayor10 = CASE WHEN p.par_csdd = 1 AND p.b_csdd > 10 THEN 1 ELSE 0 END,
    PacientesCruzanCorteCsdd  = CASE WHEN p.par_csdd = 1 AND p.b_csdd > 10 AND p.u_csdd <= 10 THEN 1 ELSE 0 END
FROM ev
LEFT JOIN par p ON p.id_evaluacion_paciente = ev.id_evaluacion_paciente;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCmaiCsdd] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, v.PuntajeCmai, v.PuntajeCsdd,
        v.ParesValidosCmai, v.CmaiBasalPar, v.CmaiSeguimientoPar, v.ReduccionCmai, v.RespondedoresCmai,
        v.ParesValidosCsdd, v.CsddBasalPar, v.CsddSeguimientoPar, v.ReduccionCsdd,
        v.PacientesBasalCsddMayor10, v.PacientesCruzanCorteCsdd
 FROM v_datosHechoEvaluacionCmaiCsdd v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]   dt ON dt.idTiempo = v.idTiempo) AS oltp
ON oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, PuntajeCmai, PuntajeCsdd,
            ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
            ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
            PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd)
    VALUES (KeyPaciente, KeyTiempo, PuntajeCmai, PuntajeCsdd,
            ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
            ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
            PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd);
GO

/* --------------------- Puente con Música (peso = pistas) --------------------- */
CREATE OR ALTER VIEW dbo.v_datosPuenteEvaluacionCmaiCsddMusica AS
WITH g AS (
    SELECT ev.id_paciente, ev.fecha,
           id_cancion = ISNULL(x.id_cancion, 0),
           id_lista   = CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END,
           n          = COUNT(*)
    FROM v_aux_evaluacionesIntervencion ev
    LEFT JOIN v_aux_participaciones p ON p.id_paciente = ev.id_paciente AND p.fecha BETWEEN ev.fb AND ev.fecha
    LEFT JOIN [BD_Musicoterapia_Alzheimer].[dbo].[exposicion_musical] x ON x.id_participacion_sesion = p.id_participacion_sesion
    GROUP BY ev.id_paciente, ev.fecha, ISNULL(x.id_cancion, 0), CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END
)
SELECT idPaciente = id_paciente, idTiempo = fecha, idCancion = id_cancion, idListaReproduccion = id_lista,
       Peso = CAST(n AS decimal(18,12)) / SUM(n) OVER (PARTITION BY id_paciente, fecha)
FROM g;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCmaiCsddMusica] AS puente USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, dm.KeyMusica, v.Peso
 FROM v_datosPuenteEvaluacionCmaiCsddMusica v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]   dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica]   dm ON dm.idCancion = v.idCancion AND dm.idListaReproduccion = v.idListaReproduccion) AS oltp
ON oltp.KeyPaciente = puente.KeyPaciente AND oltp.KeyTiempo = puente.KeyTiempo AND oltp.KeyMusica = puente.KeyMusica
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyMusica, Peso) VALUES (KeyPaciente, KeyTiempo, KeyMusica, Peso);
GO

/* ----------------- Puente con Intervención (peso = sesiones) ----------------- */
CREATE OR ALTER VIEW dbo.v_datosPuenteEvaluacionCmaiCsddIntervencion AS
WITH g AS (
    SELECT ev.id_paciente, ev.fecha,
           actividad = ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
           modalidad = ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA'),
           n         = COUNT(*)
    FROM v_aux_evaluacionesIntervencion ev
    LEFT JOIN v_aux_participaciones p ON p.id_paciente = ev.id_paciente AND p.fecha BETWEEN ev.fb AND ev.fecha
    GROUP BY ev.id_paciente, ev.fecha, ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
             ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA')
)
SELECT idPaciente = id_paciente, idTiempo = fecha, idActividad = actividad, idModalidad = modalidad,
       Peso = CAST(n AS decimal(18,12)) / SUM(n) OVER (PARTITION BY id_paciente, fecha)
FROM g;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCmaiCsddIntervencion] AS puente USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, di.KeyIntervencion, v.Peso
 FROM v_datosPuenteEvaluacionCmaiCsddIntervencion v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad) AS oltp
ON oltp.KeyPaciente = puente.KeyPaciente AND oltp.KeyTiempo = puente.KeyTiempo AND oltp.KeyIntervencion = puente.KeyIntervencion
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyIntervencion, Peso) VALUES (KeyPaciente, KeyTiempo, KeyIntervencion, Peso);
GO

/* ------------------- Puente con Cuidador (peso = sesiones) ------------------- */
CREATE OR ALTER VIEW dbo.v_datosPuenteEvaluacionCmaiCsddCuidador AS
WITH g AS (
    SELECT ev.id_paciente, ev.fecha,
           id_responsable = ISNULL(p.id_responsable, 0),
           n              = COUNT(*)
    FROM v_aux_evaluacionesIntervencion ev
    LEFT JOIN v_aux_participaciones p ON p.id_paciente = ev.id_paciente AND p.fecha BETWEEN ev.fb AND ev.fecha
    GROUP BY ev.id_paciente, ev.fecha, ISNULL(p.id_responsable, 0)
)
SELECT idPaciente = id_paciente, idTiempo = fecha, idUsuarioSistema = id_responsable,
       Peso = CAST(n AS decimal(18,12)) / SUM(n) OVER (PARTITION BY id_paciente, fecha)
FROM g;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCmaiCsddCuidador] AS puente USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador, v.Peso
 FROM v_datosPuenteEvaluacionCmaiCsddCuidador v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]   dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador] dc ON dc.idUsuarioSistema = v.idUsuarioSistema) AS oltp
ON oltp.KeyPaciente = puente.KeyPaciente AND oltp.KeyTiempo = puente.KeyTiempo AND oltp.KeyCuidador = puente.KeyCuidador
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyCuidador, Peso) VALUES (KeyPaciente, KeyTiempo, KeyCuidador, Peso);
GO
SELECT 'HechoEvaluacionCmaiCsdd' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoEvaluacionCmaiCsdd]
UNION ALL SELECT 'PuenteEvaluacionCmaiCsddMusica', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCmaiCsddMusica]
UNION ALL SELECT 'PuenteEvaluacionCmaiCsddIntervencion', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCmaiCsddIntervencion]
UNION ALL SELECT 'PuenteEvaluacionCmaiCsddCuidador', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteEvaluacionCmaiCsddCuidador];
