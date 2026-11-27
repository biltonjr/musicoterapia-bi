/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 01 · Definición de tablas
   ----------------------------------------------------------------------------
   Crea la base del datamart (o la vuelve a definir si ya existe) con las
   dimensiones, los hechos y las tablas puente de los cinco análisis
   dimensionales de la hoja maestra (sección 3.7).

   Convenciones
   · Dimensiones: prefijo Dim. Clave autogenerada INT con prefijo Key (KeyTiempo).
     Cada dimensión guarda el id de su tabla de origen en el OLTP; DimTiempo usa
     idTiempo (DATE).
   · Hechos: prefijo Hecho, uno por análisis dimensional, con clave primaria
     concatenada de las claves de sus dimensiones. Las medidas son columnas del hecho.
   · Puentes: prefijo Puente. Reparten con un peso (suma 1 por hecho) las
     dimensiones que se vinculan por reglas y no por clave (sección 3.6.2).
   · Nombres en CamelCase.

   ATENCIÓN: este script BORRA y vuelve a crear las tablas del datamart. Después
   hay que ejecutar los scripts de migración (02 a 07). Los de migración sí se
   pueden ejecutar n veces: solo agregan lo nuevo.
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

/* ---------- Se eliminan las tablas (primero puentes y hechos, luego dimensiones) ---------- */
DROP TABLE IF EXISTS dbo.PuenteAgitacionPorTurnoIntervencion;
DROP TABLE IF EXISTS dbo.PuenteAgitacionPorTurnoMusica;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCognitivaIntervencion;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCmaiCsddCuidador;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCmaiCsddIntervencion;
DROP TABLE IF EXISTS dbo.PuenteEvaluacionCmaiCsddMusica;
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

-- Análisis 3 · Evaluación CMAI y CSDD. Grano: una evaluación de intervención de un paciente (trae el CMAI y el CSDD).
-- Música, intervención y cuidador se vinculan con las tablas puente (peso).
-- Las medidas del par (basal y último seguimiento) van solo en la fila del último seguimiento válido.
CREATE TABLE dbo.HechoEvaluacionCmaiCsdd (
    KeyPaciente  INT NOT NULL,
    KeyTiempo    INT NOT NULL,
    PuntajeCmai                   DECIMAL(9,2) NULL,      -- M11 (29 a 203)
    PuntajeCsdd                   DECIMAL(9,2) NULL,      -- M12 (0 a 38)
    ParesValidosCmai              INT NOT NULL,
    CmaiBasalPar                  DECIMAL(9,2) NOT NULL,
    CmaiSeguimientoPar            DECIMAL(9,2) NOT NULL,
    ReduccionCmai                 DECIMAL(9,2) NOT NULL,  -- basal − seguimiento
    RespondedoresCmai             INT NOT NULL,           -- reducción de 6 o más puntos
    ParesValidosCsdd              INT NOT NULL,
    CsddBasalPar                  DECIMAL(9,2) NOT NULL,
    CsddSeguimientoPar            DECIMAL(9,2) NOT NULL,
    ReduccionCsdd                 DECIMAL(9,2) NOT NULL,
    PacientesBasalCsddMayor10     INT NOT NULL,
    PacientesCruzanCorteCsdd      INT NOT NULL,           -- de más de 10 a 10 o menos
    CONSTRAINT PK_HechoEvaluacionCmaiCsdd PRIMARY KEY (KeyPaciente, KeyTiempo),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoEvaluacionCmaiCsdd_Tiempo   FOREIGN KEY (KeyTiempo)   REFERENCES dbo.DimTiempo (KeyTiempo)
);

-- Análisis 4 · Evaluación cognitiva (MMSE). Grano: un MMSE por paciente y visita clínica.
-- La intervención se vincula con la tabla puente (sesiones acumuladas hasta la fecha del MMSE).
CREATE TABLE dbo.HechoEvaluacionCognitiva (
    KeyPaciente  INT NOT NULL,
    KeyTiempo    INT NOT NULL,
    PuntajeMmse                  DECIMAL(9,2) NULL,       -- M13 (0 a 30)
    PacientesUltimoMmse          INT NOT NULL,            -- 1 en el último MMSE válido del paciente
    PuntajeUltimoMmse            DECIMAL(9,2) NOT NULL,
    PacientesConVariacionMmse    INT NOT NULL,            -- 1 en el último MMSE si hay dos evaluaciones distintas
    VariacionMmse                DECIMAL(9,2) NOT NULL,   -- último − primero
    CONSTRAINT PK_HechoEvaluacionCognitiva PRIMARY KEY (KeyPaciente, KeyTiempo),
    CONSTRAINT FK_HechoEvaluacionCognitiva_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoEvaluacionCognitiva_Tiempo   FOREIGN KEY (KeyTiempo)   REFERENCES dbo.DimTiempo (KeyTiempo)
);

-- Análisis 5 · Agitación por turno. Grano: un paciente por turno asistencial.
-- Las medidas del trimestre inicial y del reciente (el último comparable) permiten calcular la tasa
-- episodios ÷ turnos en cualquier corte, incluido el turno.
CREATE TABLE dbo.HechoAgitacionPorTurno (
    KeyPaciente  INT NOT NULL,
    KeyTiempo    INT NOT NULL,
    KeyTurno     INT NOT NULL,
    KeyCuidador  INT NOT NULL,
    EpisodiosAgitacion          INT NOT NULL,   -- M14 (turnos observados con conteo válido)
    TurnosObservadosValidos     INT NOT NULL,   -- M15
    EpisodiosTrimestreInicial   INT NOT NULL,
    TurnosTrimestreInicial      INT NOT NULL,
    EpisodiosTrimestreReciente  INT NOT NULL,
    TurnosTrimestreReciente     INT NOT NULL,
    CONSTRAINT PK_HechoAgitacionPorTurno PRIMARY KEY (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador),
    CONSTRAINT FK_HechoAgitacionPorTurno_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_HechoAgitacionPorTurno_Tiempo   FOREIGN KEY (KeyTiempo)   REFERENCES dbo.DimTiempo (KeyTiempo),
    CONSTRAINT FK_HechoAgitacionPorTurno_Turno    FOREIGN KEY (KeyTurno)    REFERENCES dbo.DimTurno (KeyTurno),
    CONSTRAINT FK_HechoAgitacionPorTurno_Cuidador FOREIGN KEY (KeyCuidador) REFERENCES dbo.DimCuidador (KeyCuidador)
);
GO

/* ========================== TABLAS PUENTE ==========================
   Peso: reparte la medida del hecho entre los miembros de la dimensión; suma 1 por hecho.
   Uso: SUM(medida * Peso) al cortar por la dimensión del puente.               */

CREATE TABLE dbo.PuenteEvaluacionCmaiCsddMusica (
    KeyPaciente INT NOT NULL, KeyTiempo INT NOT NULL, KeyMusica INT NOT NULL,
    Peso DECIMAL(18,12) NOT NULL,
    CONSTRAINT PK_PuenteEvaluacionCmaiCsddMusica PRIMARY KEY (KeyPaciente, KeyTiempo, KeyMusica),
    CONSTRAINT FK_PuenteEvaluacionCmaiCsddMusica_Hecho  FOREIGN KEY (KeyPaciente, KeyTiempo) REFERENCES dbo.HechoEvaluacionCmaiCsdd (KeyPaciente, KeyTiempo),
    CONSTRAINT FK_PuenteEvaluacionCmaiCsddMusica_Musica FOREIGN KEY (KeyMusica) REFERENCES dbo.DimMusica (KeyMusica)
);
CREATE TABLE dbo.PuenteEvaluacionCmaiCsddIntervencion (
    KeyPaciente INT NOT NULL, KeyTiempo INT NOT NULL, KeyIntervencion INT NOT NULL,
    Peso DECIMAL(18,12) NOT NULL,
    CONSTRAINT PK_PuenteEvaluacionCmaiCsddIntervencion PRIMARY KEY (KeyPaciente, KeyTiempo, KeyIntervencion),
    CONSTRAINT FK_PuenteEvaluacionCmaiCsddIntervencion_Hecho FOREIGN KEY (KeyPaciente, KeyTiempo) REFERENCES dbo.HechoEvaluacionCmaiCsdd (KeyPaciente, KeyTiempo),
    CONSTRAINT FK_PuenteEvaluacionCmaiCsddIntervencion_Dim   FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion)
);
CREATE TABLE dbo.PuenteEvaluacionCmaiCsddCuidador (
    KeyPaciente INT NOT NULL, KeyTiempo INT NOT NULL, KeyCuidador INT NOT NULL,
    Peso DECIMAL(18,12) NOT NULL,
    CONSTRAINT PK_PuenteEvaluacionCmaiCsddCuidador PRIMARY KEY (KeyPaciente, KeyTiempo, KeyCuidador),
    CONSTRAINT FK_PuenteEvaluacionCmaiCsddCuidador_Hecho FOREIGN KEY (KeyPaciente, KeyTiempo) REFERENCES dbo.HechoEvaluacionCmaiCsdd (KeyPaciente, KeyTiempo),
    CONSTRAINT FK_PuenteEvaluacionCmaiCsddCuidador_Dim   FOREIGN KEY (KeyCuidador) REFERENCES dbo.DimCuidador (KeyCuidador)
);
CREATE TABLE dbo.PuenteEvaluacionCognitivaIntervencion (
    KeyPaciente INT NOT NULL, KeyTiempo INT NOT NULL, KeyIntervencion INT NOT NULL,
    Peso DECIMAL(18,12) NOT NULL,
    CONSTRAINT PK_PuenteEvaluacionCognitivaIntervencion PRIMARY KEY (KeyPaciente, KeyTiempo, KeyIntervencion),
    CONSTRAINT FK_PuenteEvaluacionCognitivaIntervencion_Hecho FOREIGN KEY (KeyPaciente, KeyTiempo) REFERENCES dbo.HechoEvaluacionCognitiva (KeyPaciente, KeyTiempo),
    CONSTRAINT FK_PuenteEvaluacionCognitivaIntervencion_Dim   FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion)
);

-- Para la agitación el vínculo es por paciente y trimestre (no por turno): se une el hecho con
-- DimTiempo.Trimestre y con KeyPaciente.
CREATE TABLE dbo.PuenteAgitacionPorTurnoMusica (
    KeyPaciente INT NOT NULL, Trimestre VARCHAR(10) NOT NULL, KeyMusica INT NOT NULL,
    Peso DECIMAL(18,12) NOT NULL,
    CONSTRAINT PK_PuenteAgitacionPorTurnoMusica PRIMARY KEY (KeyPaciente, Trimestre, KeyMusica),
    CONSTRAINT FK_PuenteAgitacionPorTurnoMusica_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_PuenteAgitacionPorTurnoMusica_Musica   FOREIGN KEY (KeyMusica) REFERENCES dbo.DimMusica (KeyMusica)
);
CREATE TABLE dbo.PuenteAgitacionPorTurnoIntervencion (
    KeyPaciente INT NOT NULL, Trimestre VARCHAR(10) NOT NULL, KeyIntervencion INT NOT NULL,
    Peso DECIMAL(18,12) NOT NULL,
    CONSTRAINT PK_PuenteAgitacionPorTurnoIntervencion PRIMARY KEY (KeyPaciente, Trimestre, KeyIntervencion),
    CONSTRAINT FK_PuenteAgitacionPorTurnoIntervencion_Paciente FOREIGN KEY (KeyPaciente) REFERENCES dbo.DimPaciente (KeyPaciente),
    CONSTRAINT FK_PuenteAgitacionPorTurnoIntervencion_Dim      FOREIGN KEY (KeyIntervencion) REFERENCES dbo.DimIntervencion (KeyIntervencion)
);
GO
SELECT name AS tabla_creada FROM sys.tables ORDER BY name;
