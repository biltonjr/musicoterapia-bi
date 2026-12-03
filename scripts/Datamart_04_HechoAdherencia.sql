/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 04 · Migración de HechoAdherencia
   Análisis dimensional 2 · Adherencia (medidas M07 a M10; indicador K4).
   ----------------------------------------------------------------------------
   Grano: un paciente en intervención por semana. «En intervención» = semanas ISO
   comprendidas entre la de su primera sesión y la de su última sesión (ambas
   incluidas); una semana sin sesiones cuenta como «no cumple». KeyTiempo es el
   lunes de la semana. Cumple la dosis: al menos 3 sesiones y 1 800 segundos
   (30 minutos efectivos) acumulados en la semana.
   Intervención y cuidador son los de la sesión más reciente del paciente hasta
   esa semana (regla de la sección 3.6.2; el OLTP no guarda programa ni asignación).
   Solo cuentan las participaciones realizadas (no ausentes).
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

CREATE OR ALTER VIEW dbo.v_datosHechoAdherencia AS
WITH ses AS (    -- participaciones realizadas; 'clave' ordena por fecha y, a igualdad, por sesión
    SELECT p.id_paciente,
           s.id_sesion_musical,
           lunes    = DATEADD(day, -(DATEDIFF(day, '19000101', CAST(s.fecha_hora_inicio_sesion AS date)) % 7), CAST(s.fecha_hora_inicio_sesion AS date)),
           segundos = COALESCE(DATEDIFF(second, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion),
                                                ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)), 0),
           clave    = CAST(DATEDIFF(day, '19000101', CAST(s.fecha_hora_inicio_sesion AS date)) AS bigint) * 10000000000 + s.id_sesion_musical
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[participacion_sesion] p
    JOIN [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] s ON s.id_sesion_musical = p.id_sesion_musical
    WHERE p.estado_participacion IN ('COMPLETA', 'INTERRUMPIDA')
),
sem AS (         -- sesiones y segundos efectivos por paciente y semana
    SELECT id_paciente, lunes, sesiones = COUNT(*), segundos = SUM(segundos), clave_ult = MAX(clave)
    FROM ses GROUP BY id_paciente, lunes
),
lim AS (SELECT id_paciente, primera = MIN(lunes), ultima = MAX(lunes) FROM sem GROUP BY id_paciente),
cal AS (         -- todas las semanas entre la primera y la última, también las que no tuvieron sesión
    SELECT l.id_paciente, lunes = DATEADD(day, 7 * g.value, l.primera)
    FROM lim l CROSS APPLY GENERATE_SERIES(0, DATEDIFF(day, l.primera, l.ultima) / 7) g
),
acum AS (        -- sesión más reciente del paciente hasta cada semana (se arrastra la última conocida)
    SELECT c.id_paciente, c.lunes,
           sesiones = ISNULL(s.sesiones, 0),
           segundos = ISNULL(s.segundos, 0),
           clave    = MAX(s.clave_ult) OVER (PARTITION BY c.id_paciente ORDER BY c.lunes ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
    FROM cal c LEFT JOIN sem s ON s.id_paciente = c.id_paciente AND s.lunes = c.lunes
)
SELECT
    idPaciente       = a.id_paciente,
    idTiempo         = a.lunes,
    idActividad      = sm.tipo_actividad,
    idModalidad      = sm.modalidad_sesion,
    idUsuarioSistema = sm.id_responsable,
    SesionesPorSemana        = a.sesiones,
    MinutosPorSemana         = a.segundos / 60,
    PacientesEnIntervencion  = 1,
    PacientesQueCumplenDosis = CASE WHEN a.sesiones >= 3 AND a.segundos >= 1800 THEN 1 ELSE 0 END
FROM acum a
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] sm ON sm.id_sesion_musical = a.clave % 10000000000;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoAdherencia] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, di.KeyIntervencion, dc.KeyCuidador,
        v.SesionesPorSemana, v.MinutosPorSemana, v.PacientesEnIntervencion, v.PacientesQueCumplenDosis
 FROM v_datosHechoAdherencia v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador]     dc ON dc.idUsuarioSistema = v.idUsuarioSistema) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo
AND oltp.KeyIntervencion = hecho.KeyIntervencion AND oltp.KeyCuidador = hecho.KeyCuidador
WHEN MATCHED AND (
    hecho.SesionesPorSemana <> oltp.SesionesPorSemana
    OR hecho.MinutosPorSemana <> oltp.MinutosPorSemana
    OR hecho.PacientesQueCumplenDosis <> oltp.PacientesQueCumplenDosis
) THEN
    UPDATE SET
        SesionesPorSemana        = oltp.SesionesPorSemana,
        MinutosPorSemana         = oltp.MinutosPorSemana,
        PacientesQueCumplenDosis = oltp.PacientesQueCumplenDosis
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador,
            SesionesPorSemana, MinutosPorSemana, PacientesEnIntervencion, PacientesQueCumplenDosis)
    VALUES (KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador,
            SesionesPorSemana, MinutosPorSemana, PacientesEnIntervencion, PacientesQueCumplenDosis);
GO
SELECT 'HechoAdherencia' AS tabla, COUNT(*) AS filas, SUM(PacientesQueCumplenDosis) AS cumplen FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoAdherencia];
