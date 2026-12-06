/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 01 · Definición de tablas
   ----------------------------------------------------------------------------
   Crea la base del datamart (o la vuelve a definir si ya existe) con las
   dimensiones y los hechos de los cinco análisis dimensionales de la hoja
   maestra (sección 3.7).

   Convenciones
   · Dimensiones: prefijo Dim. Clave autogenerada INT con prefijo Key (KeyTiempo).
     Cada dimensión guarda el id de su tabla de origen en el OLTP; DimTiempo usa
     idTiempo (DATE).
   · Hechos: prefijo Hecho, uno por análisis dimensional, con clave primaria
     concatenada de las claves de todas sus dimensiones. Las medidas son columnas
     del hecho.
   · Las dimensiones que se vinculan por reglas y no por clave (sección 3.6.2) se
     resuelven en el grano del hecho: cada evaluación o turno se reparte entre las
     combinaciones de dimensiones de las sesiones vinculadas, y sus medidas se
     multiplican por el peso de la combinación (suma 1 por evaluación o turno).
     No hay tablas puente.
   · Nombres en CamelCase.

   ATENCIÓN: este script BORRA y vuelve a crear las tablas del datamart
   (6 dimensiones, 5 hechos dimensionales y 3 hechos de apoyo para consultas
   por rango dinámico en la aplicación web). Después hay que ejecutar los
   scripts de migración (02 a 07b). Los de migración sí se pueden ejecutar n
   veces de forma idempotente.
   ============================================================================ */
USE [master];
GO
IF DB_ID(N'Datamart_Musicoterapia_Alzheimer') IS NULL
    CREATE DATABASE [Datamart_Musicoterapia_Alzheimer];
GO
ALTER DATABASE [Datamart_Musicoterapia_Alzheimer] SET RECOVERY SIMPLE;
GO
USE [Datamart_Musicoterapia_Alzheimer];
GO

/* ---------- Se eliminan las tablas (primero hechos, luego dimensiones) ---------- */
-- Las seis primeras ya no existen en el modelo (versión con puentes); se eliminan por si la base las conserva.
DROP TABLE IF EXISTS dbo.PuenteAgitacionPorTurnoIntervencion;
DROP TABLE IF EXISTS dbo.PuenteAgitacionPorTurnoMusica;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCognitivaIntervencion;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCmaiCsddCuidador;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCmaiCsddIntervencion;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCmaiCsddMusica;
-- Tabla obsoleta de la migración 004 y hechos de apoyo para filtros dinámicos (integrados desde 005).
DROP TABLE IF EXISTS dbo.HechoComposicionExperiencia;
DROP TABLE IF EXISTS dbo.HechoPuntajeValido;
DROP TABLE IF EXISTS dbo.HechoTurnoDiario;
DROP TABLE IF EXISTS dbo.HechoRespuestaDiaria;
DROP TABLE IF EXISTS dbo.HechoAgitacionPorTurno;
DROP TABLE IF EXISTS dbo.HechoEvaluacionCognitiva;
DROP TABLE IF EXISTS dbo.HechoEvaluacionCmaiCsdd;
DROP TABLE IF EXISTS dbo.HechoAdherencia;
DROP TABLE IF EXISTS dbo.HechoSesiones;
DROP TABLE IF EXISTS dbo.DimTurno;
DROP TABLE IF EXISTS dbo.DimCuidador;
DROP TABLE IF EXISTS dbo.DimIntervencion;
DROP TABLE IF EXISTS dbo.DimMusica;
DROP TABLE IF EXISTS dbo.DimPaciente;
DROP TABLE IF EXISTS dbo.DimTiempo;
GO

/* ============================ DIMENSIONES ============================ */

-- Tiempo: Fecha → Mes → Trimestre → Año  y  Fecha → Semana ISO → Año ISO
CREATE TABLE dbo.DimTiempo (
    KeyTiempo   INT IDENTITY(1,1) NOT NULL,
    idTiempo    DATE         NOT NULL,           -- valor de la fecha
    Anio        INT          NOT NULL,
    Trimestre   VARCHAR(10)  NOT NULL,           -- 2024-T3
    Mes         VARCHAR(10)  NOT NULL,           -- 2024-07
    NombreMes   VARCHAR(12)  NOT NULL,
    SemanaIso   VARCHAR(10)  NOT NULL,           -- 2024-S30
    AnioIso     INT          NOT NULL,
    DiaSemana   VARCHAR(12)  NOT NULL,
    CONSTRAINT PK_DimTiempo PRIMARY KEY (KeyTiempo),
    CONSTRAINT UQ_DimTiempo_idTiempo UNIQUE (idTiempo)
);

-- Paciente (origen: paciente). Una fila por paciente con su situación más reciente.
CREATE TABLE dbo.DimPaciente (
    KeyPaciente        INT IDENTITY(1,1) NOT NULL,
    idPaciente         BIGINT        NOT NULL,   -- paciente.id_paciente
    CodigoPaciente     NVARCHAR(120) NOT NULL,
    Sexo               NVARCHAR(40)  NOT NULL,
    EdadPrimeraVisita  DECIMAL(5,1)  NULL,
    GrupoEdad          NVARCHAR(20)  NOT NULL,   -- Menos de 60, 60-69, 70-79, 80 o más
    EtapaCognitiva     NVARCHAR(100) NOT NULL,   -- estado cognitivo del último diagnóstico
    CdrInicial         DECIMAL(3,1)  NULL,       -- primer CDR válido
    Diagnostico        NVARCHAR(400) NULL,       -- último diagnóstico registrado
    TomaMedicacion     NVARCHAR(10)  NOT NULL,   -- en la última visita
    CentroAtencion     NVARCHAR(400) NOT NULL,
    Escenario          NVARCHAR(60)  NOT NULL,   -- HIBRIDO o SINTETICO_IA
    Inclusion          NVARCHAR(10)  NOT NULL,   -- Incluido / Excluido (criterios de la sección 3.1)
    CONSTRAINT PK_DimPaciente PRIMARY KEY (KeyPaciente),
    CONSTRAINT UQ_DimPaciente_idPaciente UNIQUE (idPaciente)
);

-- Música (origen: cancion). Una fila por pista dentro de una lista de reproducción.
-- Género y artista son los principales de la pista. El miembro 0/0 es «Sin exposición documentada».
CREATE TABLE dbo.DimMusica (
    KeyMusica            INT IDENTITY(1,1) NOT NULL,
    idCancion            BIGINT        NOT NULL,   -- cancion.id_cancion (0 = sin exposición)
    idListaReproduccion  BIGINT        NOT NULL,   -- lista_reproduccion.id_lista_reproduccion (0 = sin exposición)
    Pista                NVARCHAR(1000) NOT NULL,
    Album                NVARCHAR(1000) NULL,
    Artista              NVARCHAR(600) NOT NULL,
    Genero               NVARCHAR(240) NOT NULL,
    AnioPublicacion      SMALLINT      NULL,
    Decada               NVARCHAR(20)  NOT NULL,   -- 1960s
    ListaReproduccion    NVARCHAR(400) NOT NULL,
    EnLista              NVARCHAR(10)  NOT NULL,   -- Sí: la pista pertenece a la lista; No: música a petición
    CONSTRAINT PK_DimMusica PRIMARY KEY (KeyMusica),
    CONSTRAINT UQ_DimMusica_ids UNIQUE (idCancion, idListaReproduccion)
);

-- Intervención (origen: sesion_musical.tipo_actividad y modalidad_sesion; no tiene tabla propia en el OLTP)
CREATE TABLE dbo.DimIntervencion (
    KeyIntervencion  INT IDENTITY(1,1) NOT NULL,
    idActividad      VARCHAR(40)  NOT NULL,        -- sesion_musical.tipo_actividad
    idModalidad      VARCHAR(40)  NOT NULL,        -- sesion_musical.modalidad_sesion
    Actividad        NVARCHAR(60) NOT NULL,
    Modalidad        NVARCHAR(40) NOT NULL,
    CONSTRAINT PK_DimIntervencion PRIMARY KEY (KeyIntervencion),
    CONSTRAINT UQ_DimIntervencion_ids UNIQUE (idActividad, idModalidad)
);

-- Cuidador (origen: usuario_sistema). Solo quienes figuran como responsables de sesión o turno.
CREATE TABLE dbo.DimCuidador (
    KeyCuidador        INT IDENTITY(1,1) NOT NULL,
    idUsuarioSistema   BIGINT        NOT NULL,     -- usuario_sistema.id_usuario_sistema (0 = sin responsable)
    CodigoResponsable  NVARCHAR(100) NOT NULL,
    Rol                NVARCHAR(60)  NOT NULL,     -- cargo operativo
    CONSTRAINT PK_DimCuidador PRIMARY KEY (KeyCuidador),
    CONSTRAINT UQ_DimCuidador_id UNIQUE (idUsuarioSistema)
);

-- Turno (origen: agitacion_turno.tipo_turno; no tiene tabla propia en el OLTP)
CREATE TABLE dbo.DimTurno (
    KeyTurno     INT IDENTITY(1,1) NOT NULL,
    idTipoTurno  VARCHAR(20)  NOT NULL,            -- agitacion_turno.tipo_turno
    TipoTurno    NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_DimTurno PRIMARY KEY (KeyTurno),
    CONSTRAINT UQ_DimTurno_id UNIQUE (idTipoTurno)
);
GO

/* ============================== HECHOS ============================== */

-- Análisis 1 · Sesiones. Grano: una participación de un paciente en una sesión, repartida entre las
-- pistas que sonaron (las medidas ya vienen multiplicadas por el peso de la pista; suman 1 por participación).
CREATE TABLE dbo.HechoSesiones (
    KeyPaciente      INT NOT NULL,
    KeyTiempo        INT NOT NULL,
    KeyMusica        INT NOT NULL,
    KeyIntervencion  INT NOT NULL,
    KeyCuidador      INT NOT NULL,
    ParticipacionesValoradas     DECIMAL(19,9) NOT NULL,  -- M01
    ParticipacionesPositivas     DECIMAL(19,9) NOT NULL,  -- M02
    MinutosSesion                DECIMAL(19,9) NOT NULL,  -- M03
    MinutosHastaPrimeraRespuesta DECIMAL(19,9) NOT NULL,  -- M04
    SesionesConRespuesta         DECIMAL(19,9) NOT NULL,  -- M05 (con respuesta registrada)
    SesionesSinRespuesta         DECIMAL(19,9) NOT NULL,  -- M05 (observadas sin respuesta)
    PuntajeAgitacionAntes        DECIMAL(19,9) NOT NULL,  -- M06 (0 a 16, suma)
    PuntajeAgitacionDespues      DECIMAL(19,9) NOT NULL,  -- M06 (0 a 16, suma)
    SesionesConPuntajeAgitacion  DECIMAL(19,9) NOT NULL,  -- M06 (denominador de los puntajes)
    CONSTRAINT PK_HechoSesiones PRIMARY KEY (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador),
    CONSTRAINT FK_HechoSesiones_Paciente     FOREIGN KEY (KeyPaciente)     REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoSesiones_Tiempo       FOREIGN KEY (KeyTiempo)       REFERENCES dbo.DimTiempo (KeyTiempo),
    CONSTRAINT FK_HechoSesiones_Musica       FOREIGN KEY (KeyMusica)       REFERENCES dbo.DimMusica (KeyMusica),
    CONSTRAINT FK_HechoSesiones_Intervencion FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion),
    CONSTRAINT FK_HechoSesiones_Cuidador     FOREIGN KEY (KeyCuidador)     REFERENCES dbo.DimCuidador (KeyCuidador)
);

-- Análisis 2 · Adherencia. Grano: un paciente en intervención por semana (de su primera a su última sesión).
-- KeyTiempo es el lunes de la semana ISO. Intervención y cuidador son los de la sesión más reciente del paciente.
CREATE TABLE dbo.HechoAdherencia (
    KeyPaciente      INT NOT NULL,
    KeyTiempo        INT NOT NULL,
    KeyIntervencion  INT NOT NULL,
    KeyCuidador      INT NOT NULL,
    SesionesPorSemana         INT NOT NULL,   -- M07
    MinutosPorSemana          INT NOT NULL,   -- M08
    PacientesEnIntervencion   INT NOT NULL,   -- M09
    PacientesQueCumplenDosis  INT NOT NULL,   -- M10
    CONSTRAINT PK_HechoAdherencia PRIMARY KEY (KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador),
    CONSTRAINT FK_HechoAdherencia_Paciente     FOREIGN KEY (KeyPaciente)     REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoAdherencia_Tiempo       FOREIGN KEY (KeyTiempo)       REFERENCES dbo.DimTiempo (KeyTiempo),
    CONSTRAINT FK_HechoAdherencia_Intervencion FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion),
    CONSTRAINT FK_HechoAdherencia_Cuidador     FOREIGN KEY (KeyCuidador)     REFERENCES dbo.DimCuidador (KeyCuidador)
);

-- Análisis 3 · Evaluación CMAI y CSDD. Grano: una evaluación de intervención de un paciente repartida entre
-- las unidades de exposición de sus sesiones entre la evaluación basal y la evaluada (sección 3.6.2):
-- cada pista que sonó en una participación es una unidad; una participación sin música es una unidad con
-- la música «Sin exposición documentada». Sin sesiones en el periodo hay una sola fila con los miembros
-- especiales. Todas las medidas vienen multiplicadas por el peso de la combinación (1 ÷ unidades del periodo,
-- sumado por combinación): al sumar las filas de una evaluación se recupera la evaluación sin repartir.
-- Las medidas del par (basal y último seguimiento) van solo en las filas del último seguimiento válido.
CREATE TABLE dbo.HechoEvaluacionCmaiCsdd (
    KeyPaciente      INT NOT NULL,
    KeyTiempo        INT NOT NULL,
    KeyMusica        INT NOT NULL,
    KeyIntervencion  INT NOT NULL,
    KeyCuidador      INT NOT NULL,
    PuntajeCmai                   DECIMAL(19,9) NOT NULL,  -- M11 (29 a 203), suma de puntajes
    EvaluacionesConCmai           DECIMAL(19,9) NOT NULL,  -- denominador de PuntajeCmai
    PuntajeCsdd                   DECIMAL(19,9) NOT NULL,  -- M12 (0 a 38), suma de puntajes
    EvaluacionesConCsdd           DECIMAL(19,9) NOT NULL,  -- denominador de PuntajeCsdd
    ParesValidosCmai              DECIMAL(19,9) NOT NULL,
    CmaiBasalPar                  DECIMAL(19,9) NOT NULL,
    CmaiSeguimientoPar            DECIMAL(19,9) NOT NULL,
    ReduccionCmai                 DECIMAL(19,9) NOT NULL,  -- basal − seguimiento
    RespondedoresCmai             DECIMAL(19,9) NOT NULL,  -- reducción de 6 o más puntos
    ParesValidosCsdd              DECIMAL(19,9) NOT NULL,
    CsddBasalPar                  DECIMAL(19,9) NOT NULL,
    CsddSeguimientoPar            DECIMAL(19,9) NOT NULL,
    ReduccionCsdd                 DECIMAL(19,9) NOT NULL,
    PacientesBasalCsddMayor10     DECIMAL(19,9) NOT NULL,
    PacientesCruzanCorteCsdd      DECIMAL(19,9) NOT NULL,  -- de más de 10 a 10 o menos
    CONSTRAINT PK_HechoEvaluacionCmaiCsdd PRIMARY KEY (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Paciente     FOREIGN KEY (KeyPaciente)     REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Tiempo       FOREIGN KEY (KeyTiempo)       REFERENCES dbo.DimTiempo (KeyTiempo),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Musica       FOREIGN KEY (KeyMusica)       REFERENCES dbo.DimMusica (KeyMusica),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Intervencion FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Cuidador     FOREIGN KEY (KeyCuidador)     REFERENCES dbo.DimCuidador (KeyCuidador)
);

-- Análisis 4 · Evaluación cognitiva (MMSE). Grano: un MMSE por paciente y visita clínica, repartido entre las
-- actividades y modalidades de las sesiones acumuladas hasta la fecha del MMSE (peso = participaciones de la
-- combinación ÷ participaciones acumuladas; sin sesiones previas: «Sin exposición previa»).
-- El MMSE no se analiza por música ni por cuidador (se toma en la visita clínica).
CREATE TABLE dbo.HechoEvaluacionCognitiva (
    KeyPaciente      INT NOT NULL,
    KeyTiempo        INT NOT NULL,
    KeyIntervencion  INT NOT NULL,
    PuntajeMmse                  DECIMAL(19,9) NOT NULL,  -- M13 (0 a 30), suma de puntajes
    EvaluacionesConMmse          DECIMAL(19,9) NOT NULL,  -- denominador de PuntajeMmse
    PacientesUltimoMmse          DECIMAL(19,9) NOT NULL,  -- 1 en el último MMSE válido del paciente
    PuntajeUltimoMmse            DECIMAL(19,9) NOT NULL,
    PacientesConVariacionMmse    DECIMAL(19,9) NOT NULL,  -- 1 en el último MMSE si hay dos evaluaciones distintas
    VariacionMmse                DECIMAL(19,9) NOT NULL,  -- último − primero
    CONSTRAINT PK_HechoEvaluacionCognitiva PRIMARY KEY (KeyPaciente, KeyTiempo, KeyIntervencion),
    CONSTRAINT FK_HechoEvaluacionCognitiva_Paciente     FOREIGN KEY (KeyPaciente)     REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoEvaluacionCognitiva_Tiempo       FOREIGN KEY (KeyTiempo)       REFERENCES dbo.DimTiempo (KeyTiempo),
    CONSTRAINT FK_HechoEvaluacionCognitiva_Intervencion FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion)
);

-- Análisis 5 · Agitación por turno. Grano: un paciente por turno asistencial, repartido entre las pistas y las
-- actividades de las sesiones del paciente en el mismo trimestre del turno (peso = unidades de la combinación
-- ÷ unidades del trimestre; sin sesiones: miembros «Sin exposición documentada»). El cuidador es el responsable
-- del turno. Las medidas del trimestre inicial y del reciente (el último comparable) permiten calcular la tasa
-- episodios ÷ turnos en cualquier corte, incluido el turno.
CREATE TABLE dbo.HechoAgitacionPorTurno (
    KeyPaciente      INT NOT NULL,
    KeyTiempo        INT NOT NULL,
    KeyTurno         INT NOT NULL,
    KeyCuidador      INT NOT NULL,
    KeyMusica        INT NOT NULL,
    KeyIntervencion  INT NOT NULL,
    EpisodiosAgitacion          DECIMAL(19,9) NOT NULL,   -- M14 (turnos observados con conteo válido)
    TurnosObservadosValidos     DECIMAL(19,9) NOT NULL,   -- M15
    EpisodiosTrimestreInicial   DECIMAL(19,9) NOT NULL,
    TurnosTrimestreInicial      DECIMAL(19,9) NOT NULL,
    EpisodiosTrimestreReciente  DECIMAL(19,9) NOT NULL,
    TurnosTrimestreReciente     DECIMAL(19,9) NOT NULL,
    CONSTRAINT PK_HechoAgitacionPorTurno PRIMARY KEY (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion),
    CONSTRAINT FK_HechoAgitacionPorTurno_Paciente     FOREIGN KEY (KeyPaciente)     REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoAgitacionPorTurno_Tiempo       FOREIGN KEY (KeyTiempo)       REFERENCES dbo.DimTiempo (KeyTiempo),
    CONSTRAINT FK_HechoAgitacionPorTurno_Turno        FOREIGN KEY (KeyTurno)        REFERENCES dbo.DimTurno (KeyTurno),
    CONSTRAINT FK_HechoAgitacionPorTurno_Cuidador     FOREIGN KEY (KeyCuidador)     REFERENCES dbo.DimCuidador (KeyCuidador),
    CONSTRAINT FK_HechoAgitacionPorTurno_Musica       FOREIGN KEY (KeyMusica)       REFERENCES dbo.DimMusica (KeyMusica),
    CONSTRAINT FK_HechoAgitacionPorTurno_Intervencion FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion)
);
GO

/* ======= ÍNDICES COLUMNSTORE DE LOS 5 HECHOS ======= */
-- Copia comprimida por columna de cada hecho para acelerar las sumas de la aplicación.
-- No cambian columnas ni filas; la clave primaria agrupada se mantiene.

CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoSesiones ON dbo.HechoSesiones
    (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
     ParticipacionesValoradas, ParticipacionesPositivas, MinutosSesion, MinutosHastaPrimeraRespuesta,
     SesionesConRespuesta, SesionesSinRespuesta, PuntajeAgitacionAntes, PuntajeAgitacionDespues, SesionesConPuntajeAgitacion);
CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoAdherencia ON dbo.HechoAdherencia
    (KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador,
     SesionesPorSemana, MinutosPorSemana, PacientesEnIntervencion, PacientesQueCumplenDosis);
CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoEvaluacionCmaiCsdd ON dbo.HechoEvaluacionCmaiCsdd
    (KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador,
     PuntajeCmai, EvaluacionesConCmai, PuntajeCsdd, EvaluacionesConCsdd,
     ParesValidosCmai, CmaiBasalPar, CmaiSeguimientoPar, ReduccionCmai, RespondedoresCmai,
     ParesValidosCsdd, CsddBasalPar, CsddSeguimientoPar, ReduccionCsdd,
     PacientesBasalCsddMayor10, PacientesCruzanCorteCsdd);
CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoEvaluacionCognitiva ON dbo.HechoEvaluacionCognitiva
    (KeyPaciente, KeyTiempo, KeyIntervencion,
     PuntajeMmse, EvaluacionesConMmse, PacientesUltimoMmse, PuntajeUltimoMmse, PacientesConVariacionMmse, VariacionMmse);
CREATE NONCLUSTERED COLUMNSTORE INDEX NCCI_HechoAgitacionPorTurno ON dbo.HechoAgitacionPorTurno
    (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion,
     EpisodiosAgitacion, TurnosObservadosValidos, EpisodiosTrimestreInicial, TurnosTrimestreInicial,
     EpisodiosTrimestreReciente, TurnosTrimestreReciente);
GO

/* ======= HECHOS DE APOYO PARA CONSULTAS POR PERIODO DINÁMICO (APP BI) ======= */

-- Agregado diario por paciente y responsable para K1 (positivas/neutras/negativas) y K6 (latencia y sin respuesta).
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

-- Agregado diario por paciente y responsable de turnos observados válidos para recalcular K7 en cualquier rango.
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

-- Puntajes clínicos válidos (CMAI, CSDD, MMSE) con fecha/hora y momento para recalcular K2, K3 y K5 en cualquier corte.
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
GO

SELECT name AS tabla_creada FROM sys.tables ORDER BY name;
