/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 02 · Migración de las dimensiones
   ----------------------------------------------------------------------------
   Para cada dimensión: primero se crea la vista con los datos del OLTP
   (BD_Musicoterapia_Alzheimer) y luego se hace el MERGE en la tabla dimensión.
   Las vistas viven en el datamart y leen el OLTP por nombre de tres partes, de
   modo que el OLTP no se modifica.
   Se puede ejecutar n veces: WHEN NOT MATCHED solo agrega los miembros nuevos.
   Requiere haber ejecutado 01_Definicion.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

/* ------------------------------ DimTiempo ------------------------------
   Calendario continuo desde el lunes de la primera semana con datos hasta la última fecha con datos. */
CREATE OR ALTER VIEW dbo.v_datosTiempo AS
WITH fuentes AS (
    SELECT CAST(fecha_hora_inicio_sesion AS date) AS f FROM [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical]
    UNION ALL SELECT CAST(fecha_hora_evaluacion AS date) FROM [BD_Musicoterapia_Alzheimer].[dbo].[evaluacion_paciente]
    UNION ALL SELECT fecha_turno  FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno]
    UNION ALL SELECT fecha_visita FROM [BD_Musicoterapia_Alzheimer].[dbo].[visita_clinica]
),
rango AS (
    SELECT inicio = DATEADD(day, -(DATEDIFF(day, '19000101', MIN(f)) % 7), MIN(f)),  -- lunes de la primera semana (1900-01-01 fue lunes)
           fin    = MAX(f)
    FROM fuentes
),
dias AS (
    SELECT f = DATEADD(day, g.value, r.inicio)
    FROM rango r CROSS APPLY GENERATE_SERIES(0, DATEDIFF(day, r.inicio, r.fin)) g
)
SELECT
    idTiempo  = d.f,
    Anio      = YEAR(d.f),
    Trimestre = CONCAT(YEAR(d.f), '-T', DATEPART(quarter, d.f)),
    Mes       = CONCAT(YEAR(d.f), '-', RIGHT('0' + CAST(MONTH(d.f) AS varchar(2)), 2)),
    NombreMes = CHOOSE(MONTH(d.f), 'Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'),
    SemanaIso = CONCAT(iso.anio, '-S', RIGHT('0' + CAST(DATEPART(ISO_WEEK, d.f) AS varchar(2)), 2)),
    AnioIso   = iso.anio,
    DiaSemana = CHOOSE((DATEDIFF(day, '19000101', d.f) % 7) + 1, 'Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo')
FROM dias d
CROSS APPLY (SELECT anio = YEAR(DATEADD(day, 3 - (DATEDIFF(day, '19000101', d.f) % 7), d.f))) iso;   -- el año ISO es el del jueves de la semana
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo] AS dim USING
(SELECT v.idTiempo, v.Anio, v.Trimestre, v.Mes, v.NombreMes, v.SemanaIso, v.AnioIso, v.DiaSemana
 FROM v_datosTiempo v) AS oltp
ON oltp.idTiempo = dim.idTiempo
WHEN NOT MATCHED THEN
    INSERT (idTiempo, Anio, Trimestre, Mes, NombreMes, SemanaIso, AnioIso, DiaSemana)
    VALUES (idTiempo, Anio, Trimestre, Mes, NombreMes, SemanaIso, AnioIso, DiaSemana);
GO

/* ----------------------------- DimPaciente -----------------------------
   Situación más reciente de cada paciente. Inclusión = criterios de la sección 3.1
   (Alzheimer en alguna visita, primer CDR válido entre 0,5 y 2, edad ≥ 60 en la primera visita). */
CREATE OR ALTER VIEW dbo.v_datosPaciente AS
SELECT
    idPaciente        = p.id_paciente,
    CodigoPaciente    = p.codigo_paciente,
    Sexo              = CASE p.sexo WHEN 'FEMENINO' THEN N'Femenino' WHEN 'MASCULINO' THEN N'Masculino' ELSE N'No especificado' END,
    EdadPrimeraVisita = v1.edad,
    GrupoEdad         = CASE WHEN v1.edad IS NULL THEN N'Sin dato' WHEN v1.edad < 60 THEN N'Menos de 60'
                             WHEN v1.edad < 70 THEN N'60-69' WHEN v1.edad < 80 THEN N'70-79' ELSE N'80 o más' END,
    EtapaCognitiva    = CASE dg.estado_cognitivo WHEN 'DETERIORO_LEVE' THEN N'Deterioro leve' WHEN 'DEMENCIA' THEN N'Demencia' ELSE N'Sin dato' END,
    CdrInicial        = cdr.valor,
    Diagnostico       = dg.nombre_diagnostico,
    TomaMedicacion    = CASE WHEN EXISTS (SELECT 1 FROM [BD_Musicoterapia_Alzheimer].[dbo].[medicamento_paciente_visita] m
                                          WHERE m.id_visita_clinica = vu.id_visita_clinica) THEN N'Sí' ELSE N'No' END,
    CentroAtencion    = ISNULL(ce.nombre_centro_atencion, N'Sin dato'),
    Escenario         = p.escenario,
    Inclusion         = CASE WHEN alz.tiene = 1 AND cdr.valor BETWEEN 0.5 AND 2 AND v1.edad >= 60 THEN N'Incluido' ELSE N'Excluido' END
FROM [BD_Musicoterapia_Alzheimer].[dbo].[paciente] p
OUTER APPLY (SELECT TOP 1 vc.edad_paciente_en_visita AS edad
             FROM [BD_Musicoterapia_Alzheimer].[dbo].[visita_clinica] vc
             WHERE vc.id_paciente = p.id_paciente ORDER BY vc.numero_visita) v1
OUTER APPLY (SELECT TOP 1 vc.id_visita_clinica, vc.id_centro_atencion
             FROM [BD_Musicoterapia_Alzheimer].[dbo].[visita_clinica] vc
             WHERE vc.id_paciente = p.id_paciente ORDER BY vc.numero_visita DESC) vu
LEFT JOIN [BD_Musicoterapia_Alzheimer].[dbo].[centro_atencion] ce ON ce.id_centro_atencion = vu.id_centro_atencion
OUTER APPLY (SELECT TOP 1 d.estado_cognitivo, d.nombre_diagnostico
             FROM [BD_Musicoterapia_Alzheimer].[dbo].[diagnostico_paciente] d
             WHERE d.id_paciente = p.id_paciente ORDER BY d.fecha_diagnostico DESC, d.id_diagnostico_paciente DESC) dg
OUTER APPLY (SELECT TOP 1 r.puntuacion_obtenida AS valor
             FROM [BD_Musicoterapia_Alzheimer].[dbo].[resultado_evaluacion] r
             JOIN [BD_Musicoterapia_Alzheimer].[dbo].[instrumento_evaluacion] i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
             JOIN [BD_Musicoterapia_Alzheimer].[dbo].[evaluacion_paciente] e ON e.id_evaluacion_paciente = r.id_evaluacion_paciente
             WHERE e.id_paciente = p.id_paciente AND i.codigo_instrumento = 'CDR' AND r.estado_puntaje = 'VALIDO'
             ORDER BY e.fecha_hora_evaluacion, e.id_evaluacion_paciente) cdr
OUTER APPLY (SELECT tiene = CASE WHEN EXISTS (SELECT 1 FROM [BD_Musicoterapia_Alzheimer].[dbo].[diagnostico_paciente] d
                                              WHERE d.id_paciente = p.id_paciente AND d.tiene_diagnostico_alzheimer = 1) THEN 1 ELSE 0 END) alz;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] AS dim USING
(SELECT v.idPaciente, v.CodigoPaciente, v.Sexo, v.EdadPrimeraVisita, v.GrupoEdad, v.EtapaCognitiva, v.CdrInicial,
        v.Diagnostico, v.TomaMedicacion, v.CentroAtencion, v.Escenario, v.Inclusion
 FROM v_datosPaciente v) AS oltp
ON oltp.idPaciente = dim.idPaciente
WHEN NOT MATCHED THEN
    INSERT (idPaciente, CodigoPaciente, Sexo, EdadPrimeraVisita, GrupoEdad, EtapaCognitiva, CdrInicial,
            Diagnostico, TomaMedicacion, CentroAtencion, Escenario, Inclusion)
    VALUES (idPaciente, CodigoPaciente, Sexo, EdadPrimeraVisita, GrupoEdad, EtapaCognitiva, CdrInicial,
            Diagnostico, TomaMedicacion, CentroAtencion, Escenario, Inclusion);
GO

/* ------------------------------ DimMusica ------------------------------
   Una fila por pista dentro de una lista de reproducción: las que suenan en las sesiones y las que
   pertenecen a alguna lista. Género y artista: el primero registrado de la pista.
   Miembro 0/0: «Sin exposición documentada». */
CREATE OR ALTER VIEW dbo.v_datosMusica AS
WITH pares AS (
    SELECT e.id_cancion, ISNULL(s.id_lista_reproduccion, 0) AS id_lista
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[exposicion_musical] e
    JOIN [BD_Musicoterapia_Alzheimer].[dbo].[participacion_sesion] p ON p.id_participacion_sesion = e.id_participacion_sesion
    JOIN [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] s ON s.id_sesion_musical = p.id_sesion_musical
    GROUP BY e.id_cancion, ISNULL(s.id_lista_reproduccion, 0)
    UNION
    SELECT lc.id_cancion, lc.id_lista_reproduccion
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[lista_reproduccion_cancion] lc
)
SELECT
    idCancion           = c.id_cancion,
    idListaReproduccion = pr.id_lista,
    Pista               = c.titulo_cancion,
    Album               = c.nombre_album,
    Artista             = ISNULL(art.nombre_artista, N'Sin artista'),
    Genero              = ISNULL(gen.nombre_etiqueta, N'Sin género'),
    AnioPublicacion     = c.anio_publicacion,
    Decada              = CONCAT((c.anio_publicacion / 10) * 10, 's'),
    ListaReproduccion   = ISNULL(l.nombre_lista_reproduccion, N'Sin lista'),
    EnLista             = CASE WHEN EXISTS (SELECT 1 FROM [BD_Musicoterapia_Alzheimer].[dbo].[lista_reproduccion_cancion] lc
                                            WHERE lc.id_cancion = pr.id_cancion AND lc.id_lista_reproduccion = pr.id_lista) THEN N'Sí' ELSE N'No' END
FROM pares pr
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[cancion] c ON c.id_cancion = pr.id_cancion
LEFT JOIN [BD_Musicoterapia_Alzheimer].[dbo].[lista_reproduccion] l ON l.id_lista_reproduccion = pr.id_lista
OUTER APPLY (SELECT TOP 1 a.nombre_artista
             FROM [BD_Musicoterapia_Alzheimer].[dbo].[cancion_artista] ca
             JOIN [BD_Musicoterapia_Alzheimer].[dbo].[artista_musical] a ON a.id_artista_musical = ca.id_artista_musical
             WHERE ca.id_cancion = c.id_cancion
             ORDER BY ISNULL(ca.orden_presentacion_artista, 999), ca.id_cancion_artista) art
OUTER APPLY (SELECT TOP 1 em.nombre_etiqueta
             FROM [BD_Musicoterapia_Alzheimer].[dbo].[cancion_etiqueta] ce
             JOIN [BD_Musicoterapia_Alzheimer].[dbo].[etiqueta_musical] em ON em.id_etiqueta_musical = ce.id_etiqueta_musical AND em.tipo_etiqueta = 'GENERO'
             WHERE ce.id_cancion = c.id_cancion
             ORDER BY ce.id_cancion_etiqueta) gen
UNION ALL
SELECT CAST(0 AS bigint), CAST(0 AS bigint), N'Sin exposición documentada', NULL, N'Sin exposición documentada',
       N'Sin exposición documentada', CAST(NULL AS smallint), N'Sin dato', N'Sin exposición documentada', N'No';
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica] AS dim USING
(SELECT v.idCancion, v.idListaReproduccion, v.Pista, v.Album, v.Artista, v.Genero, v.AnioPublicacion, v.Decada, v.ListaReproduccion, v.EnLista
 FROM v_datosMusica v) AS oltp
ON oltp.idCancion = dim.idCancion AND oltp.idListaReproduccion = dim.idListaReproduccion
WHEN NOT MATCHED THEN
    INSERT (idCancion, idListaReproduccion, Pista, Album, Artista, Genero, AnioPublicacion, Decada, ListaReproduccion, EnLista)
    VALUES (idCancion, idListaReproduccion, Pista, Album, Artista, Genero, AnioPublicacion, Decada, ListaReproduccion, EnLista);
GO

/* --------------------------- DimIntervencion ---------------------------
   Actividad × modalidad de las sesiones, más los miembros sin vínculo (3.6.2). */
CREATE OR ALTER VIEW dbo.v_datosIntervencion AS
SELECT
    idActividad = x.tipo_actividad,
    idModalidad = x.modalidad_sesion,
    Actividad   = CASE x.tipo_actividad WHEN 'ESCUCHA' THEN N'Escucha musical' WHEN 'CANTO' THEN N'Canto'
                       WHEN 'ESTIMULACION_SENSORIAL' THEN N'Estimulación sensorial' ELSE x.tipo_actividad END,
    Modalidad   = CASE x.modalidad_sesion WHEN 'INDIVIDUAL' THEN N'Individual' WHEN 'GRUPAL' THEN N'Grupal' ELSE x.modalidad_sesion END
FROM (SELECT DISTINCT tipo_actividad, modalidad_sesion FROM [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical]) x
UNION ALL SELECT 'SIN_EXPOSICION_DOCUMENTADA', 'SIN_EXPOSICION_DOCUMENTADA', N'Sin exposición documentada', N'Sin exposición documentada'
UNION ALL SELECT 'SIN_EXPOSICION_PREVIA', 'SIN_EXPOSICION_PREVIA', N'Sin exposición previa', N'Sin exposición previa';
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] AS dim USING
(SELECT v.idActividad, v.idModalidad, v.Actividad, v.Modalidad FROM v_datosIntervencion v) AS oltp
ON oltp.idActividad = dim.idActividad AND oltp.idModalidad = dim.idModalidad
WHEN NOT MATCHED THEN
    INSERT (idActividad, idModalidad, Actividad, Modalidad)
    VALUES (idActividad, idModalidad, Actividad, Modalidad);
GO

/* ----------------------------- DimCuidador -----------------------------
   Personal que figura como responsable de sesiones o de turnos, más «Sin responsable documentado». */
CREATE OR ALTER VIEW dbo.v_datosCuidador AS
SELECT
    idUsuarioSistema  = u.id_usuario_sistema,
    CodigoResponsable = u.codigo_personal,
    Rol               = CASE u.cargo_operativo WHEN 'CUIDADOR_ASISTENCIAL' THEN N'Cuidador asistencial' WHEN 'ENFERMERO' THEN N'Enfermero'
                             WHEN 'TERAPEUTA' THEN N'Terapeuta' WHEN 'EVALUADOR_CLINICO' THEN N'Evaluador clínico'
                             WHEN 'DIRECTOR' THEN N'Director' ELSE u.cargo_operativo END
FROM [BD_Musicoterapia_Alzheimer].[dbo].[usuario_sistema] u
WHERE EXISTS (SELECT 1 FROM [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] s WHERE s.id_responsable = u.id_usuario_sistema)
   OR EXISTS (SELECT 1 FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno] a WHERE a.id_responsable = u.id_usuario_sistema)
UNION ALL
SELECT CAST(0 AS bigint), N'Sin responsable documentado', N'Sin responsable documentado';
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador] AS dim USING
(SELECT v.idUsuarioSistema, v.CodigoResponsable, v.Rol FROM v_datosCuidador v) AS oltp
ON oltp.idUsuarioSistema = dim.idUsuarioSistema
WHEN NOT MATCHED THEN
    INSERT (idUsuarioSistema, CodigoResponsable, Rol)
    VALUES (idUsuarioSistema, CodigoResponsable, Rol);
GO

/* ------------------------------- DimTurno ------------------------------ */
CREATE OR ALTER VIEW dbo.v_datosTurno AS
SELECT
    idTipoTurno = t.tipo_turno,
    TipoTurno   = CASE t.tipo_turno WHEN 'MANANA' THEN N'Mañana' WHEN 'TARDE' THEN N'Tarde' WHEN 'NOCHE' THEN N'Noche' ELSE t.tipo_turno END
FROM (SELECT DISTINCT tipo_turno FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno]) t;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTurno] AS dim USING
(SELECT v.idTipoTurno, v.TipoTurno FROM v_datosTurno v) AS oltp
ON oltp.idTipoTurno = dim.idTipoTurno
WHEN NOT MATCHED THEN
    INSERT (idTipoTurno, TipoTurno)
    VALUES (idTipoTurno, TipoTurno);
GO

/* ------- Vistas auxiliares para repartir los hechos clínicos entre las sesiones vinculadas (05, 06 y 07) ------- */

-- Participaciones realizadas (no ausentes) con los datos de su sesión
CREATE OR ALTER VIEW dbo.v_aux_participaciones AS
SELECT p.id_participacion_sesion, p.id_paciente, s.id_sesion_musical,
       fecha = CAST(s.fecha_hora_inicio_sesion AS date),
       s.tipo_actividad, s.modalidad_sesion, s.id_responsable,
       id_lista = ISNULL(s.id_lista_reproduccion, 0)
FROM [BD_Musicoterapia_Alzheimer].[dbo].[participacion_sesion] p
JOIN [BD_Musicoterapia_Alzheimer].[dbo].[sesion_musical] s ON s.id_sesion_musical = p.id_sesion_musical
WHERE p.estado_participacion <> 'AUSENTE';
GO
-- Unidades de exposición: cada pista que sonó en una participación; una participación sin música es una
-- unidad con la música 0/0 («Sin exposición documentada»). Es la base del peso en los hechos 05 y 07.
CREATE OR ALTER VIEW dbo.v_aux_unidadesExposicion AS
SELECT p.id_participacion_sesion, p.id_paciente, p.fecha, p.tipo_actividad, p.modalidad_sesion, p.id_responsable,
       id_cancion = ISNULL(x.id_cancion, 0),
       id_lista   = CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END
FROM dbo.v_aux_participaciones p
LEFT JOIN [BD_Musicoterapia_Alzheimer].[dbo].[exposicion_musical] x ON x.id_participacion_sesion = p.id_participacion_sesion;
GO
-- Evaluaciones de intervención (CMAI y CSDD) con la fecha de la evaluación basal del paciente
CREATE OR ALTER VIEW dbo.v_aux_evaluacionesIntervencion AS
SELECT e.id_paciente,
       fecha = CAST(e.fecha_hora_evaluacion AS date),
       fb    = ISNULL(MIN(CASE WHEN e.momento_evaluacion = 'INICIAL' THEN CAST(e.fecha_hora_evaluacion AS date) END)
                          OVER (PARTITION BY e.id_paciente), CAST(e.fecha_hora_evaluacion AS date))
FROM [BD_Musicoterapia_Alzheimer].[dbo].[evaluacion_paciente] e
WHERE e.condicion_evaluada = 'INTERVENCION';
GO

SELECT 'DimTiempo' AS dimension, COUNT(*) AS miembros FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]
UNION ALL SELECT 'DimPaciente', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]
UNION ALL SELECT 'DimMusica', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica]
UNION ALL SELECT 'DimIntervencion', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion]
UNION ALL SELECT 'DimCuidador', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador]
UNION ALL SELECT 'DimTurno', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTurno];
