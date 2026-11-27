/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 03 · Migración de HechoSesiones
   Análisis dimensional 1 · Sesiones (medidas M01 a M06; indicadores K1 y K6).
   ----------------------------------------------------------------------------
   Grano: una participación de un paciente en una sesión (solo las realizadas:
   completas e interrumpidas; las ausentes no entran porque no tienen datos de
   la sesión). Cada participación se reparte entre las pistas que sonaron con el
   peso  reproducciones de la pista ÷ reproducciones de la participación;  así
   las medidas suman lo mismo que en el OLTP y se pueden cortar por género,
   artista, época o lista sin contar dos veces.
   La clave concatenada agrupa: si varias participaciones caen en la misma
   combinación de claves, sus medidas se suman.
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

CREATE OR ALTER VIEW dbo.v_datosHechoSesiones AS
WITH part AS (
    SELECT p.id_participacion_sesion,
           p.id_paciente,
           fecha        = CAST(s.fecha_hora_inicio_sesion AS date),
           s.tipo_actividad, s.modalidad_sesion, s.id_responsable,
           id_lista     = ISNULL(s.id_lista_reproduccion, 0),
           minutos      = DATEDIFF(minute, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion),
                                           ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)),
           p.experiencia_sesion, p.estado_respuesta_positiva, p.minutos_hasta_primera_respuesta,
           p.puntaje_agitacion_antes, p.puntaje_agitacion_despues
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[participacion_sesion] p
    JOIN [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] s ON s.id_sesion_musical = p.id_sesion_musical
    WHERE p.estado_participacion <> 'AUSENTE'
),
expo AS (   -- reproducciones por participación y pista, con el total de la participación
    SELECT e.id_participacion_sesion, e.id_cancion,
           n     = COUNT(*),
           total = SUM(COUNT(*)) OVER (PARTITION BY e.id_participacion_sesion)
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[exposicion_musical] e
    GROUP BY e.id_participacion_sesion, e.id_cancion
)
SELECT
    idPaciente          = p.id_paciente,
    idTiempo            = p.fecha,
    idCancion           = ISNULL(x.id_cancion, 0),              -- sin reproducciones: «Sin exposición documentada»
    idListaReproduccion = CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END,
    idActividad         = p.tipo_actividad,
    idModalidad         = p.modalidad_sesion,
    idUsuarioSistema    = p.id_responsable,
    ParticipacionesValoradas     = SUM(w.peso * CASE WHEN p.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') THEN 1 ELSE 0 END),
    ParticipacionesPositivas     = SUM(w.peso * CASE WHEN p.experiencia_sesion = 'POSITIVA' THEN 1 ELSE 0 END),
    MinutosSesion                = SUM(w.peso * p.minutos),
    MinutosHastaPrimeraRespuesta = SUM(w.peso * ISNULL(p.minutos_hasta_primera_respuesta, 0)),
    SesionesConRespuesta         = SUM(w.peso * CASE WHEN p.estado_respuesta_positiva = 'OBSERVADA' THEN 1 ELSE 0 END),
    SesionesSinRespuesta         = SUM(w.peso * CASE WHEN p.estado_respuesta_positiva = 'SIN_RESPUESTA' THEN 1 ELSE 0 END),
    PuntajeAgitacionAntes        = SUM(w.peso * CASE WHEN p.puntaje_agitacion_antes IS NOT NULL AND p.puntaje_agitacion_despues IS NOT NULL THEN p.puntaje_agitacion_antes ELSE 0 END),
    PuntajeAgitacionDespues      = SUM(w.peso * CASE WHEN p.puntaje_agitacion_antes IS NOT NULL AND p.puntaje_agitacion_despues IS NOT NULL THEN p.puntaje_agitacion_despues ELSE 0 END),
    SesionesConPuntajeAgitacion  = SUM(w.peso * CASE WHEN p.puntaje_agitacion_antes IS NOT NULL AND p.puntaje_agitacion_despues IS NOT NULL THEN 1 ELSE 0 END)
FROM part p
LEFT JOIN expo x ON x.id_participacion_sesion = p.id_participacion_sesion
CROSS APPLY (SELECT peso = CASE WHEN x.id_cancion IS NULL THEN CAST(1 AS decimal(19,9))
                                ELSE CAST(x.n AS decimal(19,9)) / x.total END) w
GROUP BY p.id_paciente, p.fecha, ISNULL(x.id_cancion, 0), CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END,
         p.tipo_actividad, p.modalidad_sesion, p.id_responsable;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoSesiones] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, dm.KeyMusica, di.KeyIntervencion, dc.KeyCuidador,
        v.ParticipacionesValoradas, v.ParticipacionesPositivas, v.MinutosSesion, v.MinutosHastaPrimeraRespuesta,
        v.SesionesConRespuesta, v.SesionesSinRespuesta,
        v.PuntajeAgitacionAntes, v.PuntajeAgitacionDespues, v.SesionesConPuntajeAgitacion
 FROM v_datosHechoSesiones v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica]       dm ON dm.idCancion = v.idCancion AND dm.idListaReproduccion = v.idListaReproduccion
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador]     dc ON dc.idUsuarioSistema = v.idUsuarioSistema) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo AND oltp.KeyMusica = hecho.KeyMusica
AND oltp.KeyIntervencion = hecho.KeyIntervencion AND oltp.KeyCuidador = hecho.KeyCuidador
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
            ParticipacionesValoradas, ParticipacionesPositivas, MinutosSesion, MinutosHastaPrimeraRespuesta,
            SesionesConRespuesta, SesionesSinRespuesta, PuntajeAgitacionAntes, PuntajeAgitacionDespues, SesionesConPuntajeAgitacion)
    VALUES (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
            ParticipacionesValoradas, ParticipacionesPositivas, MinutosSesion, MinutosHastaPrimeraRespuesta,
            SesionesConRespuesta, SesionesSinRespuesta, PuntajeAgitacionAntes, PuntajeAgitacionDespues, SesionesConPuntajeAgitacion);
GO
SELECT 'HechoSesiones' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoSesiones];
