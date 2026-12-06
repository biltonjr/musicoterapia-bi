USE [Datamart_Musicoterapia_Alzheimer];
GO

-- HechoSesiones
CREATE OR ALTER VIEW dbo.v_participacionesSesion AS
SELECT p.id_participacion_sesion,
       p.id_paciente,
       fecha = CAST(s.fecha_hora_inicio_sesion AS date),
       s.tipo_actividad,
       s.modalidad_sesion,
       s.id_responsable,
       id_lista = ISNULL(s.id_lista_reproduccion, 0),
       minutos = DATEDIFF(minute, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion),
                                  ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)),
       p.experiencia_sesion,
       p.estado_respuesta_positiva,
       p.minutos_hasta_primera_respuesta,
       p.puntaje_agitacion_antes,
       p.puntaje_agitacion_despues
FROM [BD_Musicoterapia_Alzheimer].dbo.participacion_sesion AS p
JOIN [BD_Musicoterapia_Alzheimer].dbo.sesion_musical AS s
    ON s.id_sesion_musical = p.id_sesion_musical
WHERE p.estado_participacion <> 'AUSENTE';
GO

CREATE OR ALTER VIEW dbo.v_reproduccionesPista AS
SELECT id_participacion_sesion,
       id_cancion,
       n = COUNT(*),
       total = SUM(COUNT(*)) OVER (PARTITION BY id_participacion_sesion)
FROM [BD_Musicoterapia_Alzheimer].dbo.exposicion_musical
GROUP BY id_participacion_sesion, id_cancion;
GO

CREATE OR ALTER VIEW dbo.v_unidadesSesion AS
SELECT p.*,
       id_cancion = ISNULL(x.id_cancion, 0),
       id_lista_unidad = CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END,
       peso = CASE WHEN x.id_cancion IS NULL THEN CAST(1 AS decimal(19,9))
                   ELSE CAST(x.n AS decimal(19,9)) / x.total END,
       con_agitacion = CASE WHEN p.puntaje_agitacion_antes IS NOT NULL
                             AND p.puntaje_agitacion_despues IS NOT NULL THEN 1 ELSE 0 END
FROM dbo.v_participacionesSesion AS p
LEFT JOIN dbo.v_reproduccionesPista AS x
    ON x.id_participacion_sesion = p.id_participacion_sesion;
GO

CREATE OR ALTER VIEW dbo.v_HechoSesiones AS
SELECT dp.KeyPaciente, dt.KeyTiempo, dm.KeyMusica, di.KeyIntervencion, dc.KeyCuidador,
       ParticipacionesValoradas = SUM(u.peso * CASE WHEN u.experiencia_sesion IN ('POSITIVA', 'NEUTRA', 'NEGATIVA') THEN 1 ELSE 0 END),
       ParticipacionesPositivas = SUM(u.peso * CASE WHEN u.experiencia_sesion = 'POSITIVA' THEN 1 ELSE 0 END),
       MinutosSesion = SUM(u.peso * u.minutos),
       MinutosHastaPrimeraRespuesta = SUM(u.peso * ISNULL(u.minutos_hasta_primera_respuesta, 0)),
       SesionesConRespuesta = SUM(u.peso * CASE WHEN u.estado_respuesta_positiva = 'OBSERVADA' THEN 1 ELSE 0 END),
       SesionesSinRespuesta = SUM(u.peso * CASE WHEN u.estado_respuesta_positiva = 'SIN_RESPUESTA' THEN 1 ELSE 0 END),
       PuntajeAgitacionAntes = SUM(u.peso * CASE WHEN u.con_agitacion = 1 THEN u.puntaje_agitacion_antes ELSE 0 END),
       PuntajeAgitacionDespues = SUM(u.peso * CASE WHEN u.con_agitacion = 1 THEN u.puntaje_agitacion_despues ELSE 0 END),
       SesionesConPuntajeAgitacion = SUM(u.peso * u.con_agitacion)
FROM dbo.v_unidadesSesion AS u
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = u.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = u.fecha
JOIN dbo.DimMusica AS dm ON dm.idCancion = u.id_cancion AND dm.idListaReproduccion = u.id_lista_unidad
JOIN dbo.DimIntervencion AS di ON di.idActividad = u.tipo_actividad AND di.idModalidad = u.modalidad_sesion
JOIN dbo.DimCuidador AS dc ON dc.idUsuarioSistema = u.id_responsable
GROUP BY dp.KeyPaciente, dt.KeyTiempo, dm.KeyMusica, di.KeyIntervencion, dc.KeyCuidador;
GO

-- El índice columnstore se desactiva durante la carga y se reconstruye comprimido al final.
ALTER INDEX NCCI_HechoSesiones ON dbo.HechoSesiones DISABLE;
TRUNCATE TABLE dbo.HechoSesiones;
INSERT dbo.HechoSesiones (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
       ParticipacionesValoradas, ParticipacionesPositivas, MinutosSesion, MinutosHastaPrimeraRespuesta,
       SesionesConRespuesta, SesionesSinRespuesta, PuntajeAgitacionAntes, PuntajeAgitacionDespues,
       SesionesConPuntajeAgitacion)
SELECT KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
       ParticipacionesValoradas, ParticipacionesPositivas, MinutosSesion, MinutosHastaPrimeraRespuesta,
       SesionesConRespuesta, SesionesSinRespuesta, PuntajeAgitacionAntes, PuntajeAgitacionDespues,
       SesionesConPuntajeAgitacion
FROM dbo.v_HechoSesiones;
ALTER INDEX NCCI_HechoSesiones ON dbo.HechoSesiones REBUILD;
GO
