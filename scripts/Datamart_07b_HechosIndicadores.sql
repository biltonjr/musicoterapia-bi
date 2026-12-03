/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 07b · Migración de hechos de indicadores
   ----------------------------------------------------------------------------
   Carga los tres hechos de apoyo que usa la aplicación web (software/) para
   recalcular K1, K2, K3, K5, K6 y K7 en cualquier rango de fechas y con control
   de alcance por responsable (GLOBAL / PROPIOS):
     · HechoRespuestaDiaria (K1 y K6 por paciente, día y responsable)
     · HechoTurnoDiario     (K7 por paciente, día y responsable)
     · HechoPuntajeValido   (K2, K3 y K5 por evaluación válida)

   Requiere haber ejecutado 01_Definicion (o crear las tablas previamente) y
   02_Dimensiones. Se puede ejecutar n veces de forma idempotente (MERGE).
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

/* ---------- 1. Vista y carga de HechoRespuestaDiaria ---------- */
CREATE OR ALTER VIEW dbo.v_datosHechoRespuestaDiaria AS
SELECT
    idPaciente           = ps.id_paciente,
    idTiempo             = CAST(s.fecha_hora_inicio_sesion AS date),
    idUsuarioSistema     = COALESCE(s.id_responsable, 0),
    Positivas            = SUM(CASE WHEN ps.experiencia_sesion = 'POSITIVA' THEN 1 ELSE 0 END),
    Neutras              = SUM(CASE WHEN ps.experiencia_sesion = 'NEUTRA'   THEN 1 ELSE 0 END),
    Negativas            = SUM(CASE WHEN ps.experiencia_sesion = 'NEGATIVA' THEN 1 ELSE 0 END),
    MinutosRespuesta     = CAST(SUM(CASE WHEN v.con_respuesta = 1 THEN ps.minutos_hasta_primera_respuesta ELSE 0 END) AS decimal(19,2)),
    ConRespuesta         = SUM(v.con_respuesta),
    RespuestasObservadas = SUM(CASE WHEN ps.estado_respuesta_positiva = 'OBSERVADA'     AND s.fecha_hora_inicio_musica IS NOT NULL THEN 1 ELSE 0 END),
    SinRespuesta         = SUM(CASE WHEN ps.estado_respuesta_positiva = 'SIN_RESPUESTA' AND s.fecha_hora_inicio_musica IS NOT NULL THEN 1 ELSE 0 END)
FROM [BD_Musicoterapia_Alzheimer].[dbo].[participacion_sesion] ps
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] s ON s.id_sesion_musical = ps.id_sesion_musical
CROSS APPLY (
    SELECT CASE WHEN ps.estado_respuesta_positiva = 'OBSERVADA'
                     AND ps.fecha_hora_primera_respuesta >= s.fecha_hora_inicio_musica
                     AND ps.minutos_hasta_primera_respuesta >= 0
                THEN 1 ELSE 0 END
) v(con_respuesta)
WHERE ps.estado_participacion IN ('COMPLETA', 'INTERRUMPIDA')
GROUP BY ps.id_paciente, CAST(s.fecha_hora_inicio_sesion AS date), COALESCE(s.id_responsable, 0);
GO

/* ---------- 2. Vista y carga de HechoTurnoDiario ---------- */
CREATE OR ALTER VIEW dbo.v_datosHechoTurnoDiario AS
SELECT
    idPaciente       = a.id_paciente,
    idTiempo         = a.fecha_turno,
    idUsuarioSistema = COALESCE(a.id_responsable, 0),
    Episodios        = SUM(a.total_episodios),
    TurnosValidos    = COUNT(*)
FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno] a
WHERE a.cobertura_observacion = 'OBSERVADO' AND a.total_episodios IS NOT NULL
GROUP BY a.id_paciente, a.fecha_turno, COALESCE(a.id_responsable, 0);
GO

/* ---------- 3. Vista y carga de HechoPuntajeValido ---------- */
CREATE OR ALTER VIEW dbo.v_datosHechoPuntajeValido AS
SELECT
    idPaciente   = e.id_paciente,
    idTiempo     = CAST(e.fecha_hora_evaluacion AS date),
    Instrumento  = CAST(i.codigo_instrumento AS varchar(4)),
    IdEvaluacion = e.id_evaluacion_paciente,
    FechaHora    = e.fecha_hora_evaluacion,
    Momento      = CAST(e.momento_evaluacion AS varchar(24)),
    Puntaje      = CAST(r.puntuacion_obtenida AS decimal(9,2))
FROM [BD_Musicoterapia_Alzheimer].[dbo].[evaluacion_paciente] e
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[resultado_evaluacion] r ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[instrumento_evaluacion] i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
WHERE r.estado_puntaje = 'VALIDO' AND (
    (i.codigo_instrumento = 'MMSE' AND r.puntuacion_obtenida BETWEEN 0 AND 30)
    OR (e.condicion_evaluada = 'INTERVENCION' AND e.momento_evaluacion IN ('INICIAL', 'SEGUIMIENTO')
        AND ((i.codigo_instrumento = 'CMAI' AND r.puntuacion_obtenida BETWEEN 29 AND 203)
             OR (i.codigo_instrumento = 'CSDD' AND r.puntuacion_obtenida BETWEEN 0 AND 38)))
);
GO

/* Asegura las tablas si este script se corre sobre un datamart creado antes de integrar 07b en 01_Definicion. */
IF OBJECT_ID(N'dbo.HechoRespuestaDiaria', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HechoRespuestaDiaria (
        KeyPaciente          INT           NOT NULL,
        KeyTiempo            INT           NOT NULL,
        KeyCuidador          INT           NOT NULL,
        Positivas            INT           NOT NULL,
        Neutras              INT           NOT NULL,
        Negativas            INT           NOT NULL,
        MinutosRespuesta     DECIMAL(19,2) NOT NULL,
        ConRespuesta         INT           NOT NULL,
        RespuestasObservadas INT           NOT NULL,
        SinRespuesta         INT           NOT NULL,
        CONSTRAINT PK_HechoRespuestaDiaria PRIMARY KEY (KeyPaciente, KeyTiempo, KeyCuidador),
        CONSTRAINT FK_HechoRespuestaDiaria_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
        CONSTRAINT FK_HechoRespuestaDiaria_Tiempo   FOREIGN KEY (KeyTiempo)   REFERENCES dbo.DimTiempo   (KeyTiempo),
        CONSTRAINT FK_HechoRespuestaDiaria_Cuidador FOREIGN KEY (KeyCuidador) REFERENCES dbo.DimCuidador (KeyCuidador)
    );
END;

IF COL_LENGTH(N'dbo.HechoRespuestaDiaria', N'RespuestasObservadas') IS NULL
    ALTER TABLE dbo.HechoRespuestaDiaria ADD RespuestasObservadas INT NOT NULL CONSTRAINT DF_HechoRespuestaDiaria_Obs DEFAULT (0);

IF OBJECT_ID(N'dbo.HechoTurnoDiario', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HechoTurnoDiario (
        KeyPaciente   INT NOT NULL,
        KeyTiempo     INT NOT NULL,
        KeyCuidador   INT NOT NULL,
        Episodios     INT NOT NULL,
        TurnosValidos INT NOT NULL,
        CONSTRAINT PK_HechoTurnoDiario PRIMARY KEY (KeyPaciente, KeyTiempo, KeyCuidador),
        CONSTRAINT FK_HechoTurnoDiario_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
        CONSTRAINT FK_HechoTurnoDiario_Tiempo   FOREIGN KEY (KeyTiempo)   REFERENCES dbo.DimTiempo   (KeyTiempo),
        CONSTRAINT FK_HechoTurnoDiario_Cuidador FOREIGN KEY (KeyCuidador) REFERENCES dbo.DimCuidador (KeyCuidador)
    );
END;

IF OBJECT_ID(N'dbo.HechoPuntajeValido', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HechoPuntajeValido (
        KeyPaciente  INT          NOT NULL,
        KeyTiempo    INT          NOT NULL,
        Instrumento  VARCHAR(4)   NOT NULL,
        IdEvaluacion BIGINT       NOT NULL,
        FechaHora    DATETIME2(0) NOT NULL,
        Momento      VARCHAR(24)  NOT NULL,
        Puntaje      DECIMAL(9,2) NOT NULL,
        CONSTRAINT PK_HechoPuntajeValido PRIMARY KEY (KeyPaciente, Instrumento, FechaHora, IdEvaluacion),
        CONSTRAINT FK_HechoPuntajeValido_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
        CONSTRAINT FK_HechoPuntajeValido_Tiempo   FOREIGN KEY (KeyTiempo)   REFERENCES dbo.DimTiempo   (KeyTiempo)
    );
END;
GO

BEGIN TRANSACTION;

MERGE dbo.HechoRespuestaDiaria AS hecho USING (
    SELECT dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador,
           v.Positivas, v.Neutras, v.Negativas, v.MinutosRespuesta,
           v.ConRespuesta, v.RespuestasObservadas, v.SinRespuesta
    FROM dbo.v_datosHechoRespuestaDiaria v
    JOIN dbo.DimPaciente dp ON dp.idPaciente       = v.idPaciente
    JOIN dbo.DimTiempo   dt ON dt.idTiempo         = v.idTiempo
    JOIN dbo.DimCuidador dc ON dc.idUsuarioSistema = v.idUsuarioSistema
) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente
AND oltp.KeyTiempo   = hecho.KeyTiempo
AND oltp.KeyCuidador = hecho.KeyCuidador
WHEN MATCHED AND (
    hecho.Positivas <> oltp.Positivas OR hecho.Neutras <> oltp.Neutras OR hecho.Negativas <> oltp.Negativas
    OR hecho.MinutosRespuesta <> oltp.MinutosRespuesta OR hecho.ConRespuesta <> oltp.ConRespuesta
    OR hecho.RespuestasObservadas <> oltp.RespuestasObservadas OR hecho.SinRespuesta <> oltp.SinRespuesta
) THEN
    UPDATE SET
        Positivas = oltp.Positivas, Neutras = oltp.Neutras, Negativas = oltp.Negativas,
        MinutosRespuesta = oltp.MinutosRespuesta, ConRespuesta = oltp.ConRespuesta,
        RespuestasObservadas = oltp.RespuestasObservadas, SinRespuesta = oltp.SinRespuesta
WHEN NOT MATCHED BY TARGET THEN
    INSERT (KeyPaciente, KeyTiempo, KeyCuidador, Positivas, Neutras, Negativas,
            MinutosRespuesta, ConRespuesta, RespuestasObservadas, SinRespuesta)
    VALUES (oltp.KeyPaciente, oltp.KeyTiempo, oltp.KeyCuidador, oltp.Positivas, oltp.Neutras, oltp.Negativas,
            oltp.MinutosRespuesta, oltp.ConRespuesta, oltp.RespuestasObservadas, oltp.SinRespuesta)
WHEN NOT MATCHED BY SOURCE THEN
    DELETE
OPTION (MAXDOP 1, MAX_GRANT_PERCENT = 1);

MERGE dbo.HechoTurnoDiario AS hecho USING (
    SELECT dp.KeyPaciente, dt.KeyTiempo, dc.KeyCuidador, v.Episodios, v.TurnosValidos
    FROM dbo.v_datosHechoTurnoDiario v
    JOIN dbo.DimPaciente dp ON dp.idPaciente       = v.idPaciente
    JOIN dbo.DimTiempo   dt ON dt.idTiempo         = v.idTiempo
    JOIN dbo.DimCuidador dc ON dc.idUsuarioSistema = v.idUsuarioSistema
) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente
AND oltp.KeyTiempo   = hecho.KeyTiempo
AND oltp.KeyCuidador = hecho.KeyCuidador
WHEN MATCHED AND (hecho.Episodios <> oltp.Episodios OR hecho.TurnosValidos <> oltp.TurnosValidos) THEN
    UPDATE SET Episodios = oltp.Episodios, TurnosValidos = oltp.TurnosValidos
WHEN NOT MATCHED BY TARGET THEN
    INSERT (KeyPaciente, KeyTiempo, KeyCuidador, Episodios, TurnosValidos)
    VALUES (oltp.KeyPaciente, oltp.KeyTiempo, oltp.KeyCuidador, oltp.Episodios, oltp.TurnosValidos)
WHEN NOT MATCHED BY SOURCE THEN
    DELETE
OPTION (MAXDOP 1, MAX_GRANT_PERCENT = 1);

MERGE dbo.HechoPuntajeValido AS hecho USING (
    SELECT dp.KeyPaciente, dt.KeyTiempo, v.Instrumento, v.IdEvaluacion, v.FechaHora, v.Momento, v.Puntaje
    FROM dbo.v_datosHechoPuntajeValido v
    JOIN dbo.DimPaciente dp ON dp.idPaciente = v.idPaciente
    JOIN dbo.DimTiempo   dt ON dt.idTiempo   = v.idTiempo
) AS oltp
ON  oltp.KeyPaciente  = hecho.KeyPaciente
AND oltp.Instrumento  = hecho.Instrumento
AND oltp.FechaHora    = hecho.FechaHora
AND oltp.IdEvaluacion = hecho.IdEvaluacion
WHEN MATCHED AND (hecho.KeyTiempo <> oltp.KeyTiempo OR hecho.Momento <> oltp.Momento OR hecho.Puntaje <> oltp.Puntaje) THEN
    UPDATE SET KeyTiempo = oltp.KeyTiempo, Momento = oltp.Momento, Puntaje = oltp.Puntaje
WHEN NOT MATCHED BY TARGET THEN
    INSERT (KeyPaciente, KeyTiempo, Instrumento, IdEvaluacion, FechaHora, Momento, Puntaje)
    VALUES (oltp.KeyPaciente, oltp.KeyTiempo, oltp.Instrumento, oltp.IdEvaluacion, oltp.FechaHora, oltp.Momento, oltp.Puntaje)
WHEN NOT MATCHED BY SOURCE THEN
    DELETE
OPTION (MAXDOP 1, MAX_GRANT_PERCENT = 1);

COMMIT TRANSACTION;

SELECT 'HechoRespuestaDiaria' AS tabla, COUNT(*) AS filas FROM dbo.HechoRespuestaDiaria
UNION ALL SELECT 'HechoTurnoDiario',   COUNT(*) FROM dbo.HechoTurnoDiario
UNION ALL SELECT 'HechoPuntajeValido', COUNT(*) FROM dbo.HechoPuntajeValido;
