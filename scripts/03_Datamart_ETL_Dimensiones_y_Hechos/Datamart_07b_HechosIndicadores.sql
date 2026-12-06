USE [Datamart_Musicoterapia_Alzheimer];
GO
-- Hechos de apoyo de la aplicación web: HechoRespuestaDiaria, HechoTurnoDiario y HechoPuntajeValido

-- HechoRespuestaDiaria
CREATE OR ALTER VIEW dbo.v_respuestasParticipacion AS
SELECT ps.id_paciente,
       fecha = CAST(s.fecha_hora_inicio_sesion AS date),
       id_responsable = ISNULL(s.id_responsable, 0),
       ps.experiencia_sesion,
       ps.minutos_hasta_primera_respuesta,
       con_respuesta = CASE WHEN ps.estado_respuesta_positiva = 'OBSERVADA'
                             AND ps.fecha_hora_primera_respuesta >= s.fecha_hora_inicio_musica
                             AND ps.minutos_hasta_primera_respuesta >= 0 THEN 1 ELSE 0 END,
       observada = CASE WHEN ps.estado_respuesta_positiva = 'OBSERVADA' AND s.fecha_hora_inicio_musica IS NOT NULL THEN 1 ELSE 0 END,
       sin_respuesta = CASE WHEN ps.estado_respuesta_positiva = 'SIN_RESPUESTA' AND s.fecha_hora_inicio_musica IS NOT NULL THEN 1 ELSE 0 END
FROM [BD_Musicoterapia_Alzheimer].dbo.participacion_sesion AS ps
JOIN [BD_Musicoterapia_Alzheimer].dbo.sesion_musical AS s ON s.id_sesion_musical = ps.id_sesion_musical
WHERE ps.estado_participacion IN ('COMPLETA', 'INTERRUMPIDA');
GO

CREATE OR ALTER VIEW dbo.v_HechoRespuestaDiaria AS
SELECT dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador,
       Positivas = SUM(CASE WHEN r.experiencia_sesion = 'POSITIVA' THEN 1 ELSE 0 END),
       Neutras = SUM(CASE WHEN r.experiencia_sesion = 'NEUTRA' THEN 1 ELSE 0 END),
       Negativas = SUM(CASE WHEN r.experiencia_sesion = 'NEGATIVA' THEN 1 ELSE 0 END),
       MinutosRespuesta = CAST(SUM(CASE WHEN r.con_respuesta = 1 THEN r.minutos_hasta_primera_respuesta ELSE 0 END) AS decimal(19,2)),
       ConRespuesta = SUM(r.con_respuesta),
       RespuestasObservadas = SUM(r.observada),
       SinRespuesta = SUM(r.sin_respuesta)
FROM dbo.v_respuestasParticipacion AS r
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = r.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = r.fecha
JOIN dbo.DimCuidador AS dc ON dc.idUsuarioSistema = r.id_responsable
GROUP BY dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador;
GO

TRUNCATE TABLE dbo.HechoRespuestaDiaria;
INSERT dbo.HechoRespuestaDiaria (KeyPaciente, KeyTiempo, KeyCuidador, Positivas, Neutras, Negativas,
                                 MinutosRespuesta, ConRespuesta, RespuestasObservadas, SinRespuesta)
SELECT KeyPaciente, KeyTiempo, KeyCuidador, Positivas, Neutras, Negativas,
       MinutosRespuesta, ConRespuesta, RespuestasObservadas, SinRespuesta
FROM dbo.v_HechoRespuestaDiaria;
GO

-- HechoTurnoDiario
CREATE OR ALTER VIEW dbo.v_HechoTurnoDiario AS
SELECT dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador,
       Episodios = SUM(a.total_episodios),
       TurnosValidos = COUNT(*)
FROM [BD_Musicoterapia_Alzheimer].dbo.agitacion_turno AS a
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = a.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = a.fecha_turno
JOIN dbo.DimCuidador AS dc ON dc.idUsuarioSistema = ISNULL(a.id_responsable, 0)
WHERE a.cobertura_observacion = 'OBSERVADO' AND a.total_episodios IS NOT NULL
GROUP BY dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador;
GO

TRUNCATE TABLE dbo.HechoTurnoDiario;
INSERT dbo.HechoTurnoDiario (KeyPaciente, KeyTiempo, KeyCuidador, Episodios, TurnosValidos)
SELECT KeyPaciente, KeyTiempo, KeyCuidador, Episodios, TurnosValidos
FROM dbo.v_HechoTurnoDiario;
GO

-- HechoPuntajeValido
CREATE OR ALTER VIEW dbo.v_HechoPuntajeValido AS
SELECT dp.KeyPaciente, dt.KeyTiempo,
       Instrumento = CAST(i.codigo_instrumento AS varchar(4)),
       IdEvaluacion = e.id_evaluacion_paciente,
       FechaHora = e.fecha_hora_evaluacion,
       Momento = CAST(e.momento_evaluacion AS varchar(24)),
       Puntaje = CAST(r.puntuacion_obtenida AS decimal(9,2))
FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente AS e
JOIN [BD_Musicoterapia_Alzheimer].dbo.resultado_evaluacion AS r ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
JOIN [BD_Musicoterapia_Alzheimer].dbo.instrumento_evaluacion AS i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = e.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = CAST(e.fecha_hora_evaluacion AS date)
WHERE r.estado_puntaje = 'VALIDO'
  AND ((i.codigo_instrumento = 'MMSE' AND r.puntuacion_obtenida BETWEEN 0 AND 30)
    OR (e.condicion_evaluada = 'INTERVENCION' AND e.momento_evaluacion IN ('INICIAL', 'SEGUIMIENTO')
        AND ((i.codigo_instrumento = 'CMAI' AND r.puntuacion_obtenida BETWEEN 29 AND 203)
          OR (i.codigo_instrumento = 'CSDD' AND r.puntuacion_obtenida BETWEEN 0 AND 38))));
GO

TRUNCATE TABLE dbo.HechoPuntajeValido;
INSERT dbo.HechoPuntajeValido (KeyPaciente, KeyTiempo, Instrumento, IdEvaluacion, FechaHora, Momento, Puntaje)
SELECT KeyPaciente, KeyTiempo, Instrumento, IdEvaluacion, FechaHora, Momento, Puntaje
FROM dbo.v_HechoPuntajeValido;
GO

-- Vistas de la versión anterior
DROP VIEW IF EXISTS dbo.v_datosHechoRespuestaDiaria, dbo.v_datosHechoTurnoDiario, dbo.v_datosHechoPuntajeValido;
GO
