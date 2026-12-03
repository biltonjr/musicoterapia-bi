/* ============================================================================
   BD_MUSICOTERAPIA_ALZHEIMER (OLTP) · 01 · Definición de la base de datos
   ----------------------------------------------------------------------------
   Crea las 30 tablas del esquema transaccional del proyecto con sus claves
   primarias, claves foráneas, valores por defecto, restricciones CHECK y
   UNIQUE e índices (incluye D-23 de restricciones/índices y D-25 de
   trazabilidad). No inserta datos.

   Compatibilidad: SQL Server local (2022/2025/Express) y Azure SQL Database.
   · No incluye USE ni CREATE DATABASE para poder ejecutarse sin cambios tanto
     en SQL Server local como en Azure SQL Database (donde USE entre bases no
     está permitido).
   · Protegido contra ejecución accidental en bases del sistema (master, model,
     msdb, tempdb): aborta con error y activa NOEXEC antes de crear tablas.
   · No borra nada. Si la base destino ya tiene el esquema (dbo.paciente
     existe), no ejecuta nada y lo avisa.
   · Las tablas están en orden de dependencia (las referenciadas primero).
   · Todas las claves primarias, salvo rol_permiso (clave compuesta), son
     IDENTITY: al cargar datos con ids propios usar IDENTITY_INSERT.
   · No incluye el diagrama de SSMS (tabla sysdiagrams y sus procedimientos).

   Ejecución en SQL Server local:
     1) Crear la base si aún no existe:
        sqlcmd -S localhost -E -C -b -Q "IF DB_ID(N'BD_Musicoterapia_Alzheimer') IS NULL BEGIN CREATE DATABASE [BD_Musicoterapia_Alzheimer] COLLATE Modern_Spanish_CI_AS; ALTER DATABASE [BD_Musicoterapia_Alzheimer] SET RECOVERY SIMPLE; END"
     2) Ejecutar el esquema sobre esa base:
        sqlcmd -S localhost -E -C -b -f 65001 -d BD_Musicoterapia_Alzheimer -i OLTP_01_Definicion.sql

   Ejecución en Azure SQL Database (con la base ya creada en Azure):
     sqlcmd -S <servidor>.database.windows.net -d <base_destino> -U <usuario> -P <clave> -N -b -f 65001 -i OLTP_01_Definicion.sql
   ============================================================================ */
DECLARE @db_actual sysname = DB_NAME();
IF @db_actual IN (N'master', N'model', N'msdb', N'tempdb')
BEGIN
    RAISERROR(
        N'No ejecutes OLTP_01_Definicion.sql sobre la base del sistema "%s". En SQL Server local selecciona la base destino (-d BD_Musicoterapia_Alzheimer); en Azure SQL conéctate directamente a la base destino.',
        16, 1, @db_actual
    );
    SET NOEXEC ON;
END
GO
IF OBJECT_ID(N'dbo.paciente', N'U') IS NOT NULL
BEGIN
    PRINT N'La base ya tiene las tablas del OLTP: no se ejecuta nada. Para redefinirla, elimina o recrea la base destino y vuelve a ejecutar este script.';
    SET NOEXEC ON;
END
GO

/* =============================== TABLAS =============================== */
/****** Object:  Table [dbo].[rol_sistema] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[rol_sistema](
	[id_rol_sistema] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_rol] [nvarchar](40) NOT NULL,
	[nombre_rol] [nvarchar](100) NOT NULL,
	[alcance_datos] [nvarchar](20) NOT NULL,
	[descripcion] [nvarchar](400) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_rol_sistema] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_rol] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

ALTER TABLE [dbo].[rol_sistema]  WITH CHECK ADD  CONSTRAINT [CHK_rol_alcance] CHECK  (([alcance_datos]='PROPIOS' OR [alcance_datos]='GLOBAL'))
ALTER TABLE [dbo].[rol_sistema] CHECK CONSTRAINT [CHK_rol_alcance]
GO

/****** Object:  Table [dbo].[usuario_sistema] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[usuario_sistema](
	[id_usuario_sistema] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_personal] [nvarchar](50) NOT NULL,
	[nombre_completo] [nvarchar](150) NOT NULL,
	[cargo_operativo] [nvarchar](60) NOT NULL,
	[username] [nvarchar](60) NOT NULL,
	[email] [nvarchar](150) NOT NULL,
	[password_hash] [nvarchar](255) NOT NULL,
	[id_rol_sistema] [bigint] NOT NULL,
	[activo] [bit] NOT NULL,
	[fecha_creacion] [datetime2](0) NOT NULL,
	[ultimo_acceso] [datetime2](0) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_usuario_sistema] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[email] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_personal] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[username] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_usuario_sistema_id_rol_sistema] ******/
CREATE NONCLUSTERED INDEX [IX_fk_usuario_sistema_id_rol_sistema] ON [dbo].[usuario_sistema]
(
	[id_rol_sistema] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[usuario_sistema] ADD  DEFAULT ((1)) FOR [activo]
ALTER TABLE [dbo].[usuario_sistema] ADD  DEFAULT (sysutcdatetime()) FOR [fecha_creacion]
ALTER TABLE [dbo].[usuario_sistema]  WITH CHECK ADD  CONSTRAINT [FK_usuario_rol] FOREIGN KEY([id_rol_sistema])
REFERENCES [dbo].[rol_sistema] ([id_rol_sistema])
ALTER TABLE [dbo].[usuario_sistema] CHECK CONSTRAINT [FK_usuario_rol]
ALTER TABLE [dbo].[usuario_sistema]  WITH CHECK ADD  CONSTRAINT [CHK_usuario_cargo] CHECK  (([cargo_operativo]='CUIDADOR_ASISTENCIAL' OR [cargo_operativo]='ENFERMERO' OR [cargo_operativo]='TERAPEUTA' OR [cargo_operativo]='EVALUADOR_CLINICO' OR [cargo_operativo]='DIRECTOR'))
ALTER TABLE [dbo].[usuario_sistema] CHECK CONSTRAINT [CHK_usuario_cargo]
GO

/****** Object:  Table [dbo].[paciente] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[paciente](
	[id_paciente] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_paciente] [nvarchar](60) NOT NULL,
	[sexo] [nvarchar](20) NULL,
	[estado_seguimiento] [nvarchar](30) NOT NULL,
	[fecha_ingreso_programa] [date] NOT NULL,
	[fecha_salida_programa] [date] NULL,
	[escenario] [nvarchar](30) NOT NULL,
	[id_usuario_registro] [bigint] NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_paciente_id_usuario_registro] ******/
CREATE NONCLUSTERED INDEX [IX_fk_paciente_id_usuario_registro] ON [dbo].[paciente]
(
	[id_usuario_registro] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
SET ANSI_PADDING ON

/****** Object:  Index [IX_paciente_escenario] ******/
CREATE NONCLUSTERED INDEX [IX_paciente_escenario] ON [dbo].[paciente]
(
	[escenario] ASC
)
INCLUDE([fecha_ingreso_programa],[fecha_salida_programa],[sexo]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[paciente] ADD  DEFAULT ('ACTIVO') FOR [estado_seguimiento]
ALTER TABLE [dbo].[paciente] ADD  DEFAULT ('HIBRIDO') FOR [escenario]
ALTER TABLE [dbo].[paciente] ADD  CONSTRAINT [DF_paciente_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[paciente] ADD  CONSTRAINT [DF_paciente_ficha_origen]  DEFAULT (N'FR01') FOR [ficha_origen]
ALTER TABLE [dbo].[paciente]  WITH CHECK ADD  CONSTRAINT [FK_paciente_usuario] FOREIGN KEY([id_usuario_registro])
REFERENCES [dbo].[usuario_sistema] ([id_usuario_sistema])
ALTER TABLE [dbo].[paciente] CHECK CONSTRAINT [FK_paciente_usuario]
ALTER TABLE [dbo].[paciente]  WITH CHECK ADD  CONSTRAINT [CHK_paciente_escenario] CHECK  (([escenario]='SINTETICO_IA' OR [escenario]='HIBRIDO'))
ALTER TABLE [dbo].[paciente] CHECK CONSTRAINT [CHK_paciente_escenario]
ALTER TABLE [dbo].[paciente]  WITH CHECK ADD  CONSTRAINT [CHK_paciente_estado_seguimiento] CHECK  (([estado_seguimiento]=N'FALLECIDO' OR [estado_seguimiento]=N'ABANDONO' OR [estado_seguimiento]=N'EGRESADO' OR [estado_seguimiento]=N'ACTIVO'))
ALTER TABLE [dbo].[paciente] CHECK CONSTRAINT [CHK_paciente_estado_seguimiento]
ALTER TABLE [dbo].[paciente]  WITH CHECK ADD  CONSTRAINT [CHK_paciente_fechas] CHECK  (([fecha_salida_programa] IS NULL OR [fecha_salida_programa]>=[fecha_ingreso_programa]))
ALTER TABLE [dbo].[paciente] CHECK CONSTRAINT [CHK_paciente_fechas]
ALTER TABLE [dbo].[paciente]  WITH CHECK ADD  CONSTRAINT [CHK_paciente_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[paciente] CHECK CONSTRAINT [CHK_paciente_ficha_origen]
ALTER TABLE [dbo].[paciente]  WITH CHECK ADD  CONSTRAINT [CHK_paciente_sexo] CHECK  (([sexo] IS NULL OR ([sexo]=N'NO_ESPECIFICADO' OR [sexo]=N'MASCULINO' OR [sexo]=N'FEMENINO')))
ALTER TABLE [dbo].[paciente] CHECK CONSTRAINT [CHK_paciente_sexo]
GO

/****** Object:  Table [dbo].[agitacion_turno] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[agitacion_turno](
	[id_agitacion_turno] [bigint] IDENTITY(1,1) NOT NULL,
	[id_paciente] [bigint] NOT NULL,
	[id_responsable] [bigint] NOT NULL,
	[fecha_turno] [date] NOT NULL,
	[tipo_turno] [nvarchar](20) NOT NULL,
	[hora_inicio_turno] [time](0) NULL,
	[hora_fin_turno] [time](0) NULL,
	[cobertura_observacion] [nvarchar](30) NOT NULL,
	[total_episodios] [int] NULL,
	[observaciones] [nvarchar](500) NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_agitacion_turno] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_agiturno_paciente_fecha_turno] UNIQUE NONCLUSTERED 
(
	[id_paciente] ASC,
	[fecha_turno] ASC,
	[tipo_turno] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_agiturno_paciente_fecha] ******/
CREATE NONCLUSTERED INDEX [IX_agiturno_paciente_fecha] ON [dbo].[agitacion_turno]
(
	[id_paciente] ASC,
	[fecha_turno] ASC
)
INCLUDE([tipo_turno],[cobertura_observacion],[total_episodios],[id_responsable]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_agitacion_turno_id_responsable] ******/
CREATE NONCLUSTERED INDEX [IX_fk_agitacion_turno_id_responsable] ON [dbo].[agitacion_turno]
(
	[id_responsable] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[agitacion_turno] ADD  CONSTRAINT [DF_agitacion_turno_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[agitacion_turno] ADD  CONSTRAINT [DF_agitacion_turno_ficha_origen]  DEFAULT (N'FR08') FOR [ficha_origen]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [FK_agiturno_paciente] FOREIGN KEY([id_paciente])
REFERENCES [dbo].[paciente] ([id_paciente])
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [FK_agiturno_paciente]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [FK_agiturno_responsable] FOREIGN KEY([id_responsable])
REFERENCES [dbo].[usuario_sistema] ([id_usuario_sistema])
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [FK_agiturno_responsable]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [CHK_agitacion_turno_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [CHK_agitacion_turno_ficha_origen]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [CHK_agiturno_cobertura] CHECK  (([cobertura_observacion]='NO_OBSERVADO' OR [cobertura_observacion]='OBSERVACION_PARCIAL' OR [cobertura_observacion]='OBSERVADO'))
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [CHK_agiturno_cobertura]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [CHK_agiturno_episodios] CHECK  (([total_episodios] IS NULL OR [total_episodios]>=(0)))
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [CHK_agiturno_episodios]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [CHK_agiturno_tipo] CHECK  (([tipo_turno]='NOCHE' OR [tipo_turno]='TARDE' OR [tipo_turno]='MANANA'))
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [CHK_agiturno_tipo]
ALTER TABLE [dbo].[agitacion_turno]  WITH CHECK ADD  CONSTRAINT [CHK_agiturno_total_cobertura] CHECK  (([cobertura_observacion]=N'NO_OBSERVADO' AND [total_episodios] IS NULL OR [cobertura_observacion]<>N'NO_OBSERVADO' AND [total_episodios] IS NOT NULL))
ALTER TABLE [dbo].[agitacion_turno] CHECK CONSTRAINT [CHK_agiturno_total_cobertura]
GO

/****** Object:  Table [dbo].[artista_musical] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[artista_musical](
	[id_artista_musical] [bigint] IDENTITY(1,1) NOT NULL,
	[nombre_artista] [nvarchar](300) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_artista_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

GO

/****** Object:  Table [dbo].[cancion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[cancion](
	[id_cancion] [bigint] IDENTITY(1,1) NOT NULL,
	[titulo_cancion] [nvarchar](500) NOT NULL,
	[nombre_album] [nvarchar](500) NULL,
	[tiene_letra] [bit] NULL,
	[anio_publicacion] [smallint] NOT NULL,
	[escenario] [nvarchar](30) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_cancion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

ALTER TABLE [dbo].[cancion] ADD  DEFAULT ('HIBRIDO') FOR [escenario]
GO

/****** Object:  Table [dbo].[cancion_artista] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[cancion_artista](
	[id_cancion_artista] [bigint] IDENTITY(1,1) NOT NULL,
	[id_cancion] [bigint] NOT NULL,
	[id_artista_musical] [bigint] NOT NULL,
	[funcion_artista] [nvarchar](30) NULL,
	[orden_presentacion_artista] [smallint] NULL,
PRIMARY KEY CLUSTERED 
(
	[id_cancion_artista] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_cancion_artista_id_artista_musical] ******/
CREATE NONCLUSTERED INDEX [IX_fk_cancion_artista_id_artista_musical] ON [dbo].[cancion_artista]
(
	[id_artista_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_cancion_artista_id_cancion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_cancion_artista_id_cancion] ON [dbo].[cancion_artista]
(
	[id_cancion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[cancion_artista]  WITH CHECK ADD  CONSTRAINT [FK_canart_artista] FOREIGN KEY([id_artista_musical])
REFERENCES [dbo].[artista_musical] ([id_artista_musical])
ALTER TABLE [dbo].[cancion_artista] CHECK CONSTRAINT [FK_canart_artista]
ALTER TABLE [dbo].[cancion_artista]  WITH CHECK ADD  CONSTRAINT [FK_canart_cancion] FOREIGN KEY([id_cancion])
REFERENCES [dbo].[cancion] ([id_cancion])
ALTER TABLE [dbo].[cancion_artista] CHECK CONSTRAINT [FK_canart_cancion]
GO

/****** Object:  Table [dbo].[etiqueta_musical] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[etiqueta_musical](
	[id_etiqueta_musical] [bigint] IDENTITY(1,1) NOT NULL,
	[tipo_etiqueta] [nvarchar](20) NOT NULL,
	[nombre_etiqueta] [nvarchar](120) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_etiqueta_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_etiqueta_tipo_nombre] UNIQUE NONCLUSTERED 
(
	[tipo_etiqueta] ASC,
	[nombre_etiqueta] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

GO

/****** Object:  Table [dbo].[cancion_etiqueta] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[cancion_etiqueta](
	[id_cancion_etiqueta] [bigint] IDENTITY(1,1) NOT NULL,
	[id_cancion] [bigint] NOT NULL,
	[id_etiqueta_musical] [bigint] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_cancion_etiqueta] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_cancion_etiqueta] UNIQUE NONCLUSTERED 
(
	[id_cancion] ASC,
	[id_etiqueta_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_cancion_etiqueta_id_etiqueta_musical] ******/
CREATE NONCLUSTERED INDEX [IX_fk_cancion_etiqueta_id_etiqueta_musical] ON [dbo].[cancion_etiqueta]
(
	[id_etiqueta_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[cancion_etiqueta]  WITH CHECK ADD  CONSTRAINT [FK_caneti_cancion] FOREIGN KEY([id_cancion])
REFERENCES [dbo].[cancion] ([id_cancion])
ALTER TABLE [dbo].[cancion_etiqueta] CHECK CONSTRAINT [FK_caneti_cancion]
ALTER TABLE [dbo].[cancion_etiqueta]  WITH CHECK ADD  CONSTRAINT [FK_caneti_etiqueta] FOREIGN KEY([id_etiqueta_musical])
REFERENCES [dbo].[etiqueta_musical] ([id_etiqueta_musical])
ALTER TABLE [dbo].[cancion_etiqueta] CHECK CONSTRAINT [FK_caneti_etiqueta]
GO

/****** Object:  Table [dbo].[caracteristica_musical] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[caracteristica_musical](
	[id_caracteristica_musical] [bigint] IDENTITY(1,1) NOT NULL,
	[nombre_caracteristica] [nvarchar](200) NOT NULL,
	[unidad_caracteristica] [nvarchar](50) NULL,
	[tipo_dato_caracteristica] [nvarchar](15) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_caracteristica_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

GO

/****** Object:  Table [dbo].[centro_atencion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[centro_atencion](
	[id_centro_atencion] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_centro_atencion] [nvarchar](20) NOT NULL,
	[nombre_centro_atencion] [nvarchar](200) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_centro_atencion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_centro_atencion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

GO

/****** Object:  Table [dbo].[lista_reproduccion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[lista_reproduccion](
	[id_lista_reproduccion] [bigint] IDENTITY(1,1) NOT NULL,
	[nombre_lista_reproduccion] [nvarchar](200) NOT NULL,
	[objetivo_intervencion] [nvarchar](300) NULL,
	[indicaciones_uso] [nvarchar](300) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_lista_reproduccion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

GO

/****** Object:  Table [dbo].[sesion_musical] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[sesion_musical](
	[id_sesion_musical] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_sesion] [nvarchar](100) NOT NULL,
	[modalidad_sesion] [nvarchar](30) NOT NULL,
	[tipo_actividad] [nvarchar](40) NOT NULL,
	[fecha_hora_inicio_sesion] [datetime2](0) NOT NULL,
	[fecha_hora_inicio_musica] [datetime2](0) NULL,
	[fecha_hora_fin_sesion] [datetime2](0) NOT NULL,
	[id_lista_reproduccion] [bigint] NULL,
	[id_responsable] [bigint] NOT NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_sesion_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_sesion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_sesion_musical_id_lista_reproduccion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_sesion_musical_id_lista_reproduccion] ON [dbo].[sesion_musical]
(
	[id_lista_reproduccion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_sesion_musical_id_responsable] ******/
CREATE NONCLUSTERED INDEX [IX_fk_sesion_musical_id_responsable] ON [dbo].[sesion_musical]
(
	[id_responsable] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_sesion_fecha_resp] ******/
CREATE NONCLUSTERED INDEX [IX_sesion_fecha_resp] ON [dbo].[sesion_musical]
(
	[fecha_hora_inicio_sesion] ASC,
	[id_responsable] ASC
)
INCLUDE([modalidad_sesion],[tipo_actividad],[id_lista_reproduccion]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[sesion_musical] ADD  DEFAULT ('ESCUCHA') FOR [tipo_actividad]
ALTER TABLE [dbo].[sesion_musical] ADD  CONSTRAINT [DF_sesion_musical_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[sesion_musical] ADD  CONSTRAINT [DF_sesion_musical_ficha_origen]  DEFAULT (N'FR03') FOR [ficha_origen]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [FK_sesion_lista] FOREIGN KEY([id_lista_reproduccion])
REFERENCES [dbo].[lista_reproduccion] ([id_lista_reproduccion])
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [FK_sesion_lista]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [FK_sesion_responsable] FOREIGN KEY([id_responsable])
REFERENCES [dbo].[usuario_sistema] ([id_usuario_sistema])
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [FK_sesion_responsable]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_sesion_horas] CHECK  (([fecha_hora_fin_sesion]>=[fecha_hora_inicio_sesion]))
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [CHK_sesion_horas]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_sesion_inicio_musica] CHECK  (([fecha_hora_inicio_musica] IS NULL OR [fecha_hora_inicio_musica]>=[fecha_hora_inicio_sesion] AND [fecha_hora_inicio_musica]<=[fecha_hora_fin_sesion]))
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [CHK_sesion_inicio_musica]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_sesion_modalidad] CHECK  (([modalidad_sesion]='GRUPAL' OR [modalidad_sesion]='INDIVIDUAL'))
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [CHK_sesion_modalidad]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_sesion_musical_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [CHK_sesion_musical_ficha_origen]
ALTER TABLE [dbo].[sesion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_sesion_tipo_actividad] CHECK  (([tipo_actividad]=N'ESTIMULACION_SENSORIAL' OR [tipo_actividad]=N'CANTO' OR [tipo_actividad]=N'ESCUCHA'))
ALTER TABLE [dbo].[sesion_musical] CHECK CONSTRAINT [CHK_sesion_tipo_actividad]
GO

/****** Object:  Table [dbo].[participacion_sesion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[participacion_sesion](
	[id_participacion_sesion] [bigint] IDENTITY(1,1) NOT NULL,
	[id_sesion_musical] [bigint] NOT NULL,
	[id_paciente] [bigint] NOT NULL,
	[fecha_hora_ingreso_paciente] [datetime2](0) NULL,
	[fecha_hora_salida_paciente] [datetime2](0) NULL,
	[estado_participacion] [nvarchar](30) NOT NULL,
	[motivo_interrupcion] [nvarchar](500) NULL,
	[experiencia_sesion] [nvarchar](20) NULL,
	[efecto_resto_dia] [nvarchar](20) NULL,
	[estado_respuesta_positiva] [nvarchar](30) NULL,
	[fecha_hora_primera_respuesta] [datetime2](0) NULL,
	[minutos_hasta_primera_respuesta] [decimal](6, 2) NULL,
	[puntaje_agitacion_antes] [tinyint] NULL,
	[puntaje_agitacion_despues] [tinyint] NULL,
	[comentarios] [nvarchar](500) NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_participacion_sesion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_sesion_paciente] UNIQUE NONCLUSTERED 
(
	[id_sesion_musical] ASC,
	[id_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_part_paciente_sesion] ******/
CREATE NONCLUSTERED INDEX [IX_part_paciente_sesion] ON [dbo].[participacion_sesion]
(
	[id_paciente] ASC,
	[id_sesion_musical] ASC
)
INCLUDE([estado_participacion],[experiencia_sesion],[estado_respuesta_positiva],[minutos_hasta_primera_respuesta]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[participacion_sesion] ADD  DEFAULT ('COMPLETA') FOR [estado_participacion]
ALTER TABLE [dbo].[participacion_sesion] ADD  CONSTRAINT [DF_participacion_sesion_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[participacion_sesion] ADD  CONSTRAINT [DF_participacion_sesion_ficha_origen]  DEFAULT (N'FR03') FOR [ficha_origen]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [FK_part_paciente] FOREIGN KEY([id_paciente])
REFERENCES [dbo].[paciente] ([id_paciente])
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [FK_part_paciente]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [FK_part_sesion] FOREIGN KEY([id_sesion_musical])
REFERENCES [dbo].[sesion_musical] ([id_sesion_musical])
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [FK_part_sesion]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_agit_antes] CHECK  (([puntaje_agitacion_antes] IS NULL OR [puntaje_agitacion_antes]>=(0) AND [puntaje_agitacion_antes]<=(16)))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_agit_antes]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_agit_desp] CHECK  (([puntaje_agitacion_despues] IS NULL OR [puntaje_agitacion_despues]>=(0) AND [puntaje_agitacion_despues]<=(16)))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_agit_desp]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_ausente] CHECK  (([estado_participacion]<>N'AUSENTE' OR [fecha_hora_ingreso_paciente] IS NULL AND [fecha_hora_salida_paciente] IS NULL AND [experiencia_sesion] IS NULL AND [efecto_resto_dia] IS NULL AND [estado_respuesta_positiva] IS NULL AND [fecha_hora_primera_respuesta] IS NULL AND [minutos_hasta_primera_respuesta] IS NULL AND [puntaje_agitacion_antes] IS NULL AND [puntaje_agitacion_despues] IS NULL))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_ausente]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_efecto] CHECK  (([efecto_resto_dia] IS NULL OR ([efecto_resto_dia]='NO_SABE' OR [efecto_resto_dia]='NEGATIVO' OR [efecto_resto_dia]='NEUTRO' OR [efecto_resto_dia]='POSITIVO')))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_efecto]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_estado] CHECK  (([estado_participacion]='AUSENTE' OR [estado_participacion]='INTERRUMPIDA' OR [estado_participacion]='COMPLETA'))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_estado]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_exp] CHECK  (([experiencia_sesion] IS NULL OR ([experiencia_sesion]='NO_SABE' OR [experiencia_sesion]='NEGATIVA' OR [experiencia_sesion]='NEUTRA' OR [experiencia_sesion]='POSITIVA')))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_exp]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_horas] CHECK  (([fecha_hora_ingreso_paciente] IS NULL OR [fecha_hora_salida_paciente] IS NULL OR [fecha_hora_salida_paciente]>=[fecha_hora_ingreso_paciente]))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_horas]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_latencia] CHECK  (([minutos_hasta_primera_respuesta] IS NULL OR [minutos_hasta_primera_respuesta]>=(0)))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_latencia]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_motivo] CHECK  (([estado_participacion]=N'INTERRUMPIDA' AND [motivo_interrupcion] IS NOT NULL OR [estado_participacion]<>N'INTERRUMPIDA' AND [motivo_interrupcion] IS NULL))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_motivo]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_resp] CHECK  (([estado_respuesta_positiva] IS NULL OR ([estado_respuesta_positiva]='NO_OBSERVADA' OR [estado_respuesta_positiva]='SIN_RESPUESTA' OR [estado_respuesta_positiva]='OBSERVADA')))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_resp]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_part_respuesta_latencia] CHECK  (([estado_respuesta_positiva]=N'OBSERVADA' AND [minutos_hasta_primera_respuesta] IS NOT NULL AND [fecha_hora_primera_respuesta] IS NOT NULL OR isnull([estado_respuesta_positiva],N'')<>N'OBSERVADA' AND [minutos_hasta_primera_respuesta] IS NULL AND [fecha_hora_primera_respuesta] IS NULL))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_part_respuesta_latencia]
ALTER TABLE [dbo].[participacion_sesion]  WITH CHECK ADD  CONSTRAINT [CHK_participacion_sesion_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[participacion_sesion] CHECK CONSTRAINT [CHK_participacion_sesion_ficha_origen]
GO

/****** Object:  Table [dbo].[exposicion_musical] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[exposicion_musical](
	[id_exposicion_musical] [bigint] IDENTITY(1,1) NOT NULL,
	[id_participacion_sesion] [bigint] NOT NULL,
	[id_cancion] [bigint] NOT NULL,
	[orden_reproduccion] [smallint] NOT NULL,
	[fecha_hora_inicio_cancion] [datetime2](0) NOT NULL,
	[fecha_hora_fin_cancion] [datetime2](0) NOT NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_exposicion_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_expo_participacion] ******/
CREATE NONCLUSTERED INDEX [IX_expo_participacion] ON [dbo].[exposicion_musical]
(
	[id_participacion_sesion] ASC
)
INCLUDE([id_cancion],[orden_reproduccion]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_exposicion_musical_id_cancion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_exposicion_musical_id_cancion] ON [dbo].[exposicion_musical]
(
	[id_cancion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[exposicion_musical] ADD  CONSTRAINT [DF_exposicion_musical_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[exposicion_musical] ADD  CONSTRAINT [DF_exposicion_musical_ficha_origen]  DEFAULT (N'FR02') FOR [ficha_origen]
ALTER TABLE [dbo].[exposicion_musical]  WITH CHECK ADD  CONSTRAINT [FK_expo_cancion] FOREIGN KEY([id_cancion])
REFERENCES [dbo].[cancion] ([id_cancion])
ALTER TABLE [dbo].[exposicion_musical] CHECK CONSTRAINT [FK_expo_cancion]
ALTER TABLE [dbo].[exposicion_musical]  WITH CHECK ADD  CONSTRAINT [FK_expo_participacion] FOREIGN KEY([id_participacion_sesion])
REFERENCES [dbo].[participacion_sesion] ([id_participacion_sesion])
ALTER TABLE [dbo].[exposicion_musical] CHECK CONSTRAINT [FK_expo_participacion]
ALTER TABLE [dbo].[exposicion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_expo_horas] CHECK  (([fecha_hora_fin_cancion]>=[fecha_hora_inicio_cancion]))
ALTER TABLE [dbo].[exposicion_musical] CHECK CONSTRAINT [CHK_expo_horas]
ALTER TABLE [dbo].[exposicion_musical]  WITH CHECK ADD  CONSTRAINT [CHK_exposicion_musical_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[exposicion_musical] CHECK CONSTRAINT [CHK_exposicion_musical_ficha_origen]
GO

/****** Object:  Table [dbo].[observacion_paciente] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[observacion_paciente](
	[id_observacion_paciente] [bigint] IDENTITY(1,1) NOT NULL,
	[id_participacion_sesion] [bigint] NOT NULL,
	[id_exposicion_musical] [bigint] NULL,
	[id_observador] [bigint] NULL,
	[fecha_hora_observacion] [datetime2](0) NOT NULL,
	[descripcion_observacion] [nvarchar](1000) NOT NULL,
	[tipo_observacion] [nvarchar](30) NOT NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_observacion_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_observacion_paciente_id_exposicion_musical] ******/
CREATE NONCLUSTERED INDEX [IX_fk_observacion_paciente_id_exposicion_musical] ON [dbo].[observacion_paciente]
(
	[id_exposicion_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_observacion_paciente_id_observador] ******/
CREATE NONCLUSTERED INDEX [IX_fk_observacion_paciente_id_observador] ON [dbo].[observacion_paciente]
(
	[id_observador] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_observacion_paciente_id_participacion_sesion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_observacion_paciente_id_participacion_sesion] ON [dbo].[observacion_paciente]
(
	[id_participacion_sesion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[observacion_paciente] ADD  CONSTRAINT [DF_observacion_paciente_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[observacion_paciente] ADD  CONSTRAINT [DF_observacion_paciente_ficha_origen]  DEFAULT (N'FR03') FOR [ficha_origen]
ALTER TABLE [dbo].[observacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_obs_exposicion] FOREIGN KEY([id_exposicion_musical])
REFERENCES [dbo].[exposicion_musical] ([id_exposicion_musical])
ALTER TABLE [dbo].[observacion_paciente] CHECK CONSTRAINT [FK_obs_exposicion]
ALTER TABLE [dbo].[observacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_obs_observador] FOREIGN KEY([id_observador])
REFERENCES [dbo].[usuario_sistema] ([id_usuario_sistema])
ALTER TABLE [dbo].[observacion_paciente] CHECK CONSTRAINT [FK_obs_observador]
ALTER TABLE [dbo].[observacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_obs_participacion] FOREIGN KEY([id_participacion_sesion])
REFERENCES [dbo].[participacion_sesion] ([id_participacion_sesion])
ALTER TABLE [dbo].[observacion_paciente] CHECK CONSTRAINT [FK_obs_participacion]
ALTER TABLE [dbo].[observacion_paciente]  WITH CHECK ADD  CONSTRAINT [CHK_observacion_paciente_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[observacion_paciente] CHECK CONSTRAINT [CHK_observacion_paciente_ficha_origen]
GO

/****** Object:  Table [dbo].[clasificacion_observacion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[clasificacion_observacion](
	[id_clasificacion_observacion] [bigint] IDENTITY(1,1) NOT NULL,
	[id_observacion_paciente] [bigint] NOT NULL,
	[nombre_respuesta_observada] [nvarchar](40) NOT NULL,
	[descripcion_conducta_clasificada] [nvarchar](500) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_clasificacion_observacion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_clasificacion_observacion_id_observacion_paciente] ******/
CREATE NONCLUSTERED INDEX [IX_fk_clasificacion_observacion_id_observacion_paciente] ON [dbo].[clasificacion_observacion]
(
	[id_observacion_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[clasificacion_observacion]  WITH CHECK ADD  CONSTRAINT [FK_clasobs_observacion] FOREIGN KEY([id_observacion_paciente])
REFERENCES [dbo].[observacion_paciente] ([id_observacion_paciente])
ALTER TABLE [dbo].[clasificacion_observacion] CHECK CONSTRAINT [FK_clasobs_observacion]
GO

/****** Object:  Table [dbo].[visita_clinica] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[visita_clinica](
	[id_visita_clinica] [bigint] IDENTITY(1,1) NOT NULL,
	[id_paciente] [bigint] NOT NULL,
	[id_centro_atencion] [bigint] NULL,
	[numero_visita] [int] NOT NULL,
	[fecha_visita] [date] NOT NULL,
	[edad_paciente_en_visita] [decimal](5, 2) NULL,
	[anios_educacion_completados] [smallint] NULL,
	[estado_civil] [nvarchar](20) NULL,
	[tipo_residencia] [nvarchar](30) NULL,
	[id_usuario_registro] [bigint] NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_visita_clinica] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_visita_paciente_numero] UNIQUE NONCLUSTERED 
(
	[id_paciente] ASC,
	[numero_visita] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_visita_clinica_id_centro_atencion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_visita_clinica_id_centro_atencion] ON [dbo].[visita_clinica]
(
	[id_centro_atencion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_visita_clinica_id_usuario_registro] ******/
CREATE NONCLUSTERED INDEX [IX_fk_visita_clinica_id_usuario_registro] ON [dbo].[visita_clinica]
(
	[id_usuario_registro] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_visita_paciente_fecha] ******/
CREATE NONCLUSTERED INDEX [IX_visita_paciente_fecha] ON [dbo].[visita_clinica]
(
	[id_paciente] ASC,
	[fecha_visita] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[visita_clinica] ADD  CONSTRAINT [DF_visita_clinica_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[visita_clinica] ADD  CONSTRAINT [DF_visita_clinica_ficha_origen]  DEFAULT (N'FR01') FOR [ficha_origen]
ALTER TABLE [dbo].[visita_clinica]  WITH CHECK ADD  CONSTRAINT [FK_visita_centro] FOREIGN KEY([id_centro_atencion])
REFERENCES [dbo].[centro_atencion] ([id_centro_atencion])
ALTER TABLE [dbo].[visita_clinica] CHECK CONSTRAINT [FK_visita_centro]
ALTER TABLE [dbo].[visita_clinica]  WITH CHECK ADD  CONSTRAINT [FK_visita_paciente] FOREIGN KEY([id_paciente])
REFERENCES [dbo].[paciente] ([id_paciente])
ALTER TABLE [dbo].[visita_clinica] CHECK CONSTRAINT [FK_visita_paciente]
ALTER TABLE [dbo].[visita_clinica]  WITH CHECK ADD  CONSTRAINT [FK_visita_usuario] FOREIGN KEY([id_usuario_registro])
REFERENCES [dbo].[usuario_sistema] ([id_usuario_sistema])
ALTER TABLE [dbo].[visita_clinica] CHECK CONSTRAINT [FK_visita_usuario]
ALTER TABLE [dbo].[visita_clinica]  WITH CHECK ADD  CONSTRAINT [CHK_visita_clinica_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[visita_clinica] CHECK CONSTRAINT [CHK_visita_clinica_ficha_origen]
GO

/****** Object:  Table [dbo].[diagnostico_paciente] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[diagnostico_paciente](
	[id_diagnostico_paciente] [bigint] IDENTITY(1,1) NOT NULL,
	[id_paciente] [bigint] NOT NULL,
	[id_visita_clinica] [bigint] NULL,
	[nombre_diagnostico] [nvarchar](200) NULL,
	[estado_cognitivo] [nvarchar](50) NULL,
	[tiene_diagnostico_alzheimer] [bit] NULL,
	[papel_alzheimer_en_diagnostico] [nvarchar](20) NULL,
	[fecha_diagnostico] [date] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_diagnostico_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_diagnostico_paciente_id_paciente] ******/
CREATE NONCLUSTERED INDEX [IX_fk_diagnostico_paciente_id_paciente] ON [dbo].[diagnostico_paciente]
(
	[id_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_diagnostico_paciente_id_visita_clinica] ******/
CREATE NONCLUSTERED INDEX [IX_fk_diagnostico_paciente_id_visita_clinica] ON [dbo].[diagnostico_paciente]
(
	[id_visita_clinica] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[diagnostico_paciente]  WITH CHECK ADD  CONSTRAINT [FK_diag_paciente] FOREIGN KEY([id_paciente])
REFERENCES [dbo].[paciente] ([id_paciente])
ALTER TABLE [dbo].[diagnostico_paciente] CHECK CONSTRAINT [FK_diag_paciente]
ALTER TABLE [dbo].[diagnostico_paciente]  WITH CHECK ADD  CONSTRAINT [FK_diag_visita] FOREIGN KEY([id_visita_clinica])
REFERENCES [dbo].[visita_clinica] ([id_visita_clinica])
ALTER TABLE [dbo].[diagnostico_paciente] CHECK CONSTRAINT [FK_diag_visita]
GO

/****** Object:  Table [dbo].[evaluacion_paciente] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[evaluacion_paciente](
	[id_evaluacion_paciente] [bigint] IDENTITY(1,1) NOT NULL,
	[id_paciente] [bigint] NOT NULL,
	[id_visita_clinica] [bigint] NULL,
	[id_participacion_sesion] [bigint] NULL,
	[id_exposicion_musical] [bigint] NULL,
	[id_evaluador] [bigint] NULL,
	[momento_evaluacion] [nvarchar](30) NOT NULL,
	[condicion_evaluada] [nvarchar](40) NOT NULL,
	[nivel_evaluacion] [nvarchar](30) NOT NULL,
	[fecha_hora_evaluacion] [datetime2](0) NOT NULL,
	[ventana_inicio_fecha] [date] NULL,
	[ventana_fin_fecha] [date] NULL,
PRIMARY KEY CLUSTERED 
(
	[id_evaluacion_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_eval_paciente_fecha] ******/
CREATE NONCLUSTERED INDEX [IX_eval_paciente_fecha] ON [dbo].[evaluacion_paciente]
(
	[id_paciente] ASC,
	[fecha_hora_evaluacion] ASC
)
INCLUDE([momento_evaluacion],[condicion_evaluada],[id_evaluador]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_evaluacion_paciente_id_evaluador] ******/
CREATE NONCLUSTERED INDEX [IX_fk_evaluacion_paciente_id_evaluador] ON [dbo].[evaluacion_paciente]
(
	[id_evaluador] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_evaluacion_paciente_id_exposicion_musical] ******/
CREATE NONCLUSTERED INDEX [IX_fk_evaluacion_paciente_id_exposicion_musical] ON [dbo].[evaluacion_paciente]
(
	[id_exposicion_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_evaluacion_paciente_id_participacion_sesion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_evaluacion_paciente_id_participacion_sesion] ON [dbo].[evaluacion_paciente]
(
	[id_participacion_sesion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]

/****** Object:  Index [IX_fk_evaluacion_paciente_id_visita_clinica] ******/
CREATE NONCLUSTERED INDEX [IX_fk_evaluacion_paciente_id_visita_clinica] ON [dbo].[evaluacion_paciente]
(
	[id_visita_clinica] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[evaluacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_eval_evaluador] FOREIGN KEY([id_evaluador])
REFERENCES [dbo].[usuario_sistema] ([id_usuario_sistema])
ALTER TABLE [dbo].[evaluacion_paciente] CHECK CONSTRAINT [FK_eval_evaluador]
ALTER TABLE [dbo].[evaluacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_eval_exposicion] FOREIGN KEY([id_exposicion_musical])
REFERENCES [dbo].[exposicion_musical] ([id_exposicion_musical])
ALTER TABLE [dbo].[evaluacion_paciente] CHECK CONSTRAINT [FK_eval_exposicion]
ALTER TABLE [dbo].[evaluacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_eval_paciente] FOREIGN KEY([id_paciente])
REFERENCES [dbo].[paciente] ([id_paciente])
ALTER TABLE [dbo].[evaluacion_paciente] CHECK CONSTRAINT [FK_eval_paciente]
ALTER TABLE [dbo].[evaluacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_eval_participacion] FOREIGN KEY([id_participacion_sesion])
REFERENCES [dbo].[participacion_sesion] ([id_participacion_sesion])
ALTER TABLE [dbo].[evaluacion_paciente] CHECK CONSTRAINT [FK_eval_participacion]
ALTER TABLE [dbo].[evaluacion_paciente]  WITH CHECK ADD  CONSTRAINT [FK_eval_visita] FOREIGN KEY([id_visita_clinica])
REFERENCES [dbo].[visita_clinica] ([id_visita_clinica])
ALTER TABLE [dbo].[evaluacion_paciente] CHECK CONSTRAINT [FK_eval_visita]
ALTER TABLE [dbo].[evaluacion_paciente]  WITH CHECK ADD  CONSTRAINT [CHK_eval_momento] CHECK  (([momento_evaluacion]='SEGUIMIENTO' OR [momento_evaluacion]='INICIAL'))
ALTER TABLE [dbo].[evaluacion_paciente] CHECK CONSTRAINT [CHK_eval_momento]
GO

/****** Object:  Table [dbo].[instrumento_evaluacion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[instrumento_evaluacion](
	[id_instrumento_evaluacion] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_instrumento] [nvarchar](50) NOT NULL,
	[nombre_instrumento] [nvarchar](200) NOT NULL,
	[tipo_instrumento] [nvarchar](30) NOT NULL,
	[unidad_puntuacion] [nvarchar](40) NULL,
	[puntuacion_minima_valida] [decimal](18, 6) NULL,
	[puntuacion_maxima_valida] [decimal](18, 6) NULL,
	[descripcion_escala] [nvarchar](1000) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_instrumento_evaluacion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_instrumento] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

ALTER TABLE [dbo].[instrumento_evaluacion]  WITH CHECK ADD  CONSTRAINT [CHK_instrumento_tipo] CHECK  (([tipo_instrumento]=N'OBSERVACIONAL' OR [tipo_instrumento]=N'CLINICO'))
ALTER TABLE [dbo].[instrumento_evaluacion] CHECK CONSTRAINT [CHK_instrumento_tipo]
GO

/****** Object:  Table [dbo].[lista_reproduccion_cancion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[lista_reproduccion_cancion](
	[id_lista_reproduccion_cancion] [bigint] IDENTITY(1,1) NOT NULL,
	[id_lista_reproduccion] [bigint] NOT NULL,
	[orden_cancion_en_lista] [smallint] NOT NULL,
	[id_cancion] [bigint] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_lista_reproduccion_cancion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_lista_orden] UNIQUE NONCLUSTERED 
(
	[id_lista_reproduccion] ASC,
	[orden_cancion_en_lista] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_lista_reproduccion_cancion_id_cancion] ******/
CREATE NONCLUSTERED INDEX [IX_fk_lista_reproduccion_cancion_id_cancion] ON [dbo].[lista_reproduccion_cancion]
(
	[id_cancion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[lista_reproduccion_cancion]  WITH CHECK ADD  CONSTRAINT [FK_listacan_cancion] FOREIGN KEY([id_cancion])
REFERENCES [dbo].[cancion] ([id_cancion])
ALTER TABLE [dbo].[lista_reproduccion_cancion] CHECK CONSTRAINT [FK_listacan_cancion]
ALTER TABLE [dbo].[lista_reproduccion_cancion]  WITH CHECK ADD  CONSTRAINT [FK_listacan_lista] FOREIGN KEY([id_lista_reproduccion])
REFERENCES [dbo].[lista_reproduccion] ([id_lista_reproduccion])
ALTER TABLE [dbo].[lista_reproduccion_cancion] CHECK CONSTRAINT [FK_listacan_lista]
GO

/****** Object:  Table [dbo].[medicamento] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[medicamento](
	[id_medicamento] [bigint] IDENTITY(1,1) NOT NULL,
	[nombre_medicamento] [nvarchar](250) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_medicamento] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

GO

/****** Object:  Table [dbo].[medicamento_paciente_visita] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[medicamento_paciente_visita](
	[id_medicamento_paciente_visita] [bigint] IDENTITY(1,1) NOT NULL,
	[id_visita_clinica] [bigint] NOT NULL,
	[id_medicamento] [bigint] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_medicamento_paciente_visita] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_visita_medicamento] UNIQUE NONCLUSTERED 
(
	[id_visita_clinica] ASC,
	[id_medicamento] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_medicamento_paciente_visita_id_medicamento] ******/
CREATE NONCLUSTERED INDEX [IX_fk_medicamento_paciente_visita_id_medicamento] ON [dbo].[medicamento_paciente_visita]
(
	[id_medicamento] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[medicamento_paciente_visita]  WITH CHECK ADD  CONSTRAINT [FK_medvis_medicamento] FOREIGN KEY([id_medicamento])
REFERENCES [dbo].[medicamento] ([id_medicamento])
ALTER TABLE [dbo].[medicamento_paciente_visita] CHECK CONSTRAINT [FK_medvis_medicamento]
ALTER TABLE [dbo].[medicamento_paciente_visita]  WITH CHECK ADD  CONSTRAINT [FK_medvis_visita] FOREIGN KEY([id_visita_clinica])
REFERENCES [dbo].[visita_clinica] ([id_visita_clinica])
ALTER TABLE [dbo].[medicamento_paciente_visita] CHECK CONSTRAINT [FK_medvis_visita]
GO

/****** Object:  Table [dbo].[perfil_genetico_paciente] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[perfil_genetico_paciente](
	[id_perfil_genetico_paciente] [bigint] IDENTITY(1,1) NOT NULL,
	[id_paciente] [bigint] NOT NULL,
	[genotipo_apoe] [nvarchar](20) NULL,
	[cantidad_alelos_apoe_e4] [tinyint] NULL,
PRIMARY KEY CLUSTERED 
(
	[id_perfil_genetico_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[id_paciente] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

ALTER TABLE [dbo].[perfil_genetico_paciente]  WITH CHECK ADD  CONSTRAINT [FK_genetica_paciente] FOREIGN KEY([id_paciente])
REFERENCES [dbo].[paciente] ([id_paciente])
ALTER TABLE [dbo].[perfil_genetico_paciente] CHECK CONSTRAINT [FK_genetica_paciente]
GO

/****** Object:  Table [dbo].[permiso] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[permiso](
	[id_permiso] [bigint] IDENTITY(1,1) NOT NULL,
	[codigo_permiso] [nvarchar](60) NOT NULL,
	[tipo_recurso] [nvarchar](20) NOT NULL,
	[codigo_recurso] [nvarchar](30) NOT NULL,
	[accion] [nvarchar](20) NOT NULL,
	[descripcion] [nvarchar](300) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_permiso] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[codigo_permiso] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

ALTER TABLE [dbo].[permiso]  WITH CHECK ADD  CONSTRAINT [CHK_permiso_accion] CHECK  (([accion]='GESTIONAR' OR [accion]='ESCRIBIR' OR [accion]='LEER'))
ALTER TABLE [dbo].[permiso] CHECK CONSTRAINT [CHK_permiso_accion]
ALTER TABLE [dbo].[permiso]  WITH CHECK ADD  CONSTRAINT [CHK_permiso_tipo] CHECK  (([tipo_recurso]='ADMIN' OR [tipo_recurso]='REPORTE' OR [tipo_recurso]='FICHA'))
ALTER TABLE [dbo].[permiso] CHECK CONSTRAINT [CHK_permiso_tipo]
GO

/****** Object:  Table [dbo].[resultado_evaluacion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[resultado_evaluacion](
	[id_resultado_evaluacion] [bigint] IDENTITY(1,1) NOT NULL,
	[id_evaluacion_paciente] [bigint] NOT NULL,
	[id_instrumento_evaluacion] [bigint] NOT NULL,
	[puntuacion_obtenida] [decimal](18, 6) NULL,
	[estado_puntaje] [nvarchar](20) NOT NULL,
	[motivo_sin_puntuacion] [nvarchar](100) NULL,
	[forma_calculo_puntuacion] [nvarchar](100) NULL,
	[fecha_registro] [datetime2](7) NOT NULL,
	[fecha_modificacion] [datetime2](7) NULL,
	[ficha_origen] [nvarchar](10) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[id_resultado_evaluacion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_reseval_evaluacion_instrumento] UNIQUE NONCLUSTERED 
(
	[id_evaluacion_paciente] ASC,
	[id_instrumento_evaluacion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_reseval_inst_eval] ******/
CREATE NONCLUSTERED INDEX [IX_reseval_inst_eval] ON [dbo].[resultado_evaluacion]
(
	[id_instrumento_evaluacion] ASC,
	[id_evaluacion_paciente] ASC
)
INCLUDE([puntuacion_obtenida],[estado_puntaje]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[resultado_evaluacion] ADD  DEFAULT ('VALIDO') FOR [estado_puntaje]
ALTER TABLE [dbo].[resultado_evaluacion] ADD  CONSTRAINT [DF_resultado_evaluacion_fecha_registro]  DEFAULT (sysdatetime()) FOR [fecha_registro]
ALTER TABLE [dbo].[resultado_evaluacion] ADD  CONSTRAINT [DF_resultado_evaluacion_ficha_origen]  DEFAULT (N'FR07') FOR [ficha_origen]
ALTER TABLE [dbo].[resultado_evaluacion]  WITH CHECK ADD  CONSTRAINT [FK_reseval_evaluacion] FOREIGN KEY([id_evaluacion_paciente])
REFERENCES [dbo].[evaluacion_paciente] ([id_evaluacion_paciente])
ALTER TABLE [dbo].[resultado_evaluacion] CHECK CONSTRAINT [FK_reseval_evaluacion]
ALTER TABLE [dbo].[resultado_evaluacion]  WITH CHECK ADD  CONSTRAINT [FK_reseval_instrumento] FOREIGN KEY([id_instrumento_evaluacion])
REFERENCES [dbo].[instrumento_evaluacion] ([id_instrumento_evaluacion])
ALTER TABLE [dbo].[resultado_evaluacion] CHECK CONSTRAINT [FK_reseval_instrumento]
ALTER TABLE [dbo].[resultado_evaluacion]  WITH CHECK ADD  CONSTRAINT [CHK_reseval_estado] CHECK  (([estado_puntaje]='NO_CONSTA' OR [estado_puntaje]='NO_EVALUABLE' OR [estado_puntaje]='VALIDO'))
ALTER TABLE [dbo].[resultado_evaluacion] CHECK CONSTRAINT [CHK_reseval_estado]
ALTER TABLE [dbo].[resultado_evaluacion]  WITH CHECK ADD  CONSTRAINT [CHK_reseval_puntaje_estado] CHECK  (([estado_puntaje]=N'VALIDO' AND [puntuacion_obtenida] IS NOT NULL OR [estado_puntaje]<>N'VALIDO' AND [puntuacion_obtenida] IS NULL))
ALTER TABLE [dbo].[resultado_evaluacion] CHECK CONSTRAINT [CHK_reseval_puntaje_estado]
ALTER TABLE [dbo].[resultado_evaluacion]  WITH CHECK ADD  CONSTRAINT [CHK_resultado_evaluacion_ficha_origen] CHECK  (([ficha_origen]=N'FR08' OR [ficha_origen]=N'FR07' OR [ficha_origen]=N'FR06' OR [ficha_origen]=N'FR05' OR [ficha_origen]=N'FR03' OR [ficha_origen]=N'FR02' OR [ficha_origen]=N'FR01'))
ALTER TABLE [dbo].[resultado_evaluacion] CHECK CONSTRAINT [CHK_resultado_evaluacion_ficha_origen]
GO

/****** Object:  Table [dbo].[rol_permiso] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[rol_permiso](
	[id_rol_sistema] [bigint] NOT NULL,
	[id_permiso] [bigint] NOT NULL,
 CONSTRAINT [PK_rol_permiso] PRIMARY KEY CLUSTERED 
(
	[id_rol_sistema] ASC,
	[id_permiso] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

/****** Object:  Index [IX_fk_rol_permiso_id_permiso] ******/
CREATE NONCLUSTERED INDEX [IX_fk_rol_permiso_id_permiso] ON [dbo].[rol_permiso]
(
	[id_permiso] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[rol_permiso]  WITH CHECK ADD  CONSTRAINT [FK_rolperm_permiso] FOREIGN KEY([id_permiso])
REFERENCES [dbo].[permiso] ([id_permiso])
ALTER TABLE [dbo].[rol_permiso] CHECK CONSTRAINT [FK_rolperm_permiso]
ALTER TABLE [dbo].[rol_permiso]  WITH CHECK ADD  CONSTRAINT [FK_rolperm_rol] FOREIGN KEY([id_rol_sistema])
REFERENCES [dbo].[rol_sistema] ([id_rol_sistema])
ALTER TABLE [dbo].[rol_permiso] CHECK CONSTRAINT [FK_rolperm_rol]
GO

/****** Object:  Table [dbo].[sintoma_visita] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[sintoma_visita](
	[id_sintoma_visita] [bigint] IDENTITY(1,1) NOT NULL,
	[id_visita_clinica] [bigint] NOT NULL,
	[nombre_sintoma] [nvarchar](60) NOT NULL,
	[presenta_sintoma] [bit] NULL,
	[severidad_sintoma] [nvarchar](20) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_sintoma_visita] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_visita_sintoma] UNIQUE NONCLUSTERED 
(
	[id_visita_clinica] ASC,
	[nombre_sintoma] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]

ALTER TABLE [dbo].[sintoma_visita]  WITH CHECK ADD  CONSTRAINT [FK_sintoma_visita] FOREIGN KEY([id_visita_clinica])
REFERENCES [dbo].[visita_clinica] ([id_visita_clinica])
ALTER TABLE [dbo].[sintoma_visita] CHECK CONSTRAINT [FK_sintoma_visita]
GO

/****** Object:  Table [dbo].[valor_caracteristica_cancion] ******/
SET ANSI_NULLS ON
SET QUOTED_IDENTIFIER ON
CREATE TABLE [dbo].[valor_caracteristica_cancion](
	[id_valor_caracteristica_cancion] [bigint] IDENTITY(1,1) NOT NULL,
	[id_cancion] [bigint] NOT NULL,
	[id_caracteristica_musical] [bigint] NOT NULL,
	[valor_numerico] [float] NULL,
	[valor_texto] [nvarchar](max) NULL,
PRIMARY KEY CLUSTERED 
(
	[id_valor_caracteristica_cancion] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_cancion_caracteristica] UNIQUE NONCLUSTERED 
(
	[id_cancion] ASC,
	[id_caracteristica_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]

/****** Object:  Index [IX_fk_valor_caracteristica_cancion_id_caracteristica_musical] ******/
CREATE NONCLUSTERED INDEX [IX_fk_valor_caracteristica_cancion_id_caracteristica_musical] ON [dbo].[valor_caracteristica_cancion]
(
	[id_caracteristica_musical] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
ALTER TABLE [dbo].[valor_caracteristica_cancion]  WITH CHECK ADD  CONSTRAINT [FK_valcar_cancion] FOREIGN KEY([id_cancion])
REFERENCES [dbo].[cancion] ([id_cancion])
ALTER TABLE [dbo].[valor_caracteristica_cancion] CHECK CONSTRAINT [FK_valcar_cancion]
ALTER TABLE [dbo].[valor_caracteristica_cancion]  WITH CHECK ADD  CONSTRAINT [FK_valcar_caracteristica] FOREIGN KEY([id_caracteristica_musical])
REFERENCES [dbo].[caracteristica_musical] ([id_caracteristica_musical])
ALTER TABLE [dbo].[valor_caracteristica_cancion] CHECK CONSTRAINT [FK_valcar_caracteristica]
GO
GO

SET NOEXEC OFF;
GO
SELECT name AS tabla_creada FROM sys.tables ORDER BY name;