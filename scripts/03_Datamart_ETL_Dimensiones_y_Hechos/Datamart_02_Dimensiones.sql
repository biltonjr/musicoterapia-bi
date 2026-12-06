USE [Datamart_Musicoterapia_Alzheimer];
GO

-- DimTiempo
CREATE OR ALTER VIEW dbo.v_fechasOltp AS
SELECT fecha = CAST(fecha_hora_inicio_sesion AS date) FROM [BD_Musicoterapia_Alzheimer].dbo.sesion_musical
UNION ALL
SELECT CAST(fecha_hora_evaluacion AS date) FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente
UNION ALL
SELECT fecha_turno FROM [BD_Musicoterapia_Alzheimer].dbo.agitacion_turno
UNION ALL
SELECT fecha_visita FROM [BD_Musicoterapia_Alzheimer].dbo.visita_clinica;
GO

CREATE OR ALTER VIEW dbo.v_rangoDimTiempo AS
SELECT Inicio = DATETRUNC(iso_week, MIN(fecha)),
       Dias = DATEDIFF(day, DATETRUNC(iso_week, MIN(fecha)), MAX(fecha))
FROM dbo.v_fechasOltp;
GO

CREATE OR ALTER VIEW dbo.v_diasDimTiempo AS
SELECT idTiempo = DATEADD(day, serie.value, r.Inicio),
       AnioIso = YEAR(DATEADD(day, 3, DATETRUNC(iso_week, DATEADD(day, serie.value, r.Inicio)))),
       DiaIso = DATEDIFF(day, DATETRUNC(iso_week, DATEADD(day, serie.value, r.Inicio)), DATEADD(day, serie.value, r.Inicio)) + 1
FROM dbo.v_rangoDimTiempo AS r
JOIN GENERATE_SERIES(0, 36500) AS serie ON serie.value <= r.Dias;
GO

CREATE OR ALTER VIEW dbo.v_datosTiempo AS
SELECT idTiempo,
       Anio = YEAR(idTiempo),
       Trimestre = CONCAT(YEAR(idTiempo), '-T', DATEPART(quarter, idTiempo)),
       Mes = CONVERT(char(7), idTiempo, 126),
       NombreMes = CHOOSE(MONTH(idTiempo), 'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio',
                          'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'),
       SemanaIso = CONCAT(AnioIso, '-S', RIGHT('0' + CONVERT(varchar(2), DATEPART(iso_week, idTiempo)), 2)),
       AnioIso,
       DiaSemana = CHOOSE(DiaIso, 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo')
FROM dbo.v_diasDimTiempo;
GO

MERGE dbo.DimTiempo AS dim
USING dbo.v_datosTiempo AS oltp
ON oltp.idTiempo = dim.idTiempo
WHEN MATCHED AND (dim.Anio IS DISTINCT FROM oltp.Anio OR dim.Trimestre IS DISTINCT FROM oltp.Trimestre
               OR dim.Mes IS DISTINCT FROM oltp.Mes OR dim.NombreMes IS DISTINCT FROM oltp.NombreMes
               OR dim.SemanaIso IS DISTINCT FROM oltp.SemanaIso OR dim.AnioIso IS DISTINCT FROM oltp.AnioIso
               OR dim.DiaSemana IS DISTINCT FROM oltp.DiaSemana) THEN
    UPDATE SET Anio = oltp.Anio, Trimestre = oltp.Trimestre, Mes = oltp.Mes, NombreMes = oltp.NombreMes,
               SemanaIso = oltp.SemanaIso, AnioIso = oltp.AnioIso, DiaSemana = oltp.DiaSemana
WHEN NOT MATCHED THEN
    INSERT (idTiempo, Anio, Trimestre, Mes, NombreMes, SemanaIso, AnioIso, DiaSemana)
    VALUES (oltp.idTiempo, oltp.Anio, oltp.Trimestre, oltp.Mes, oltp.NombreMes, oltp.SemanaIso, oltp.AnioIso, oltp.DiaSemana);
GO

-- DimPaciente
CREATE OR ALTER VIEW dbo.v_visitasExtremasPaciente AS
SELECT id_paciente, PrimeraVisita = MIN(numero_visita), UltimaVisita = MAX(numero_visita)
FROM [BD_Musicoterapia_Alzheimer].dbo.visita_clinica
GROUP BY id_paciente;
GO

CREATE OR ALTER VIEW dbo.v_diagnosticosPaciente AS
SELECT id_paciente, estado_cognitivo, nombre_diagnostico,
       orden = ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY fecha_diagnostico DESC, id_diagnostico_paciente DESC)
FROM [BD_Musicoterapia_Alzheimer].dbo.diagnostico_paciente;
GO

CREATE OR ALTER VIEW dbo.v_cdrPaciente AS
SELECT e.id_paciente, r.puntuacion_obtenida,
       orden = ROW_NUMBER() OVER (PARTITION BY e.id_paciente ORDER BY e.fecha_hora_evaluacion, e.id_evaluacion_paciente)
FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente AS e
JOIN [BD_Musicoterapia_Alzheimer].dbo.resultado_evaluacion AS r ON r.id_evaluacion_paciente = e.id_evaluacion_paciente
JOIN [BD_Musicoterapia_Alzheimer].dbo.instrumento_evaluacion AS i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion
WHERE i.codigo_instrumento = 'CDR' AND r.estado_puntaje = 'VALIDO';
GO

CREATE OR ALTER VIEW dbo.v_visitasConMedicacion AS
SELECT DISTINCT id_visita_clinica
FROM [BD_Musicoterapia_Alzheimer].dbo.medicamento_paciente_visita;
GO

CREATE OR ALTER VIEW dbo.v_pacientesConAlzheimer AS
SELECT DISTINCT id_paciente
FROM [BD_Musicoterapia_Alzheimer].dbo.diagnostico_paciente
WHERE tiene_diagnostico_alzheimer = 1;
GO

CREATE OR ALTER VIEW dbo.v_datosPaciente AS
SELECT idPaciente = p.id_paciente,
       CodigoPaciente = p.codigo_paciente,
       Sexo = CASE p.sexo WHEN 'FEMENINO' THEN N'Femenino' WHEN 'MASCULINO' THEN N'Masculino' ELSE N'No especificado' END,
       EdadPrimeraVisita = v1.edad_paciente_en_visita,
       GrupoEdad = CASE WHEN v1.edad_paciente_en_visita IS NULL THEN N'Sin dato'
                        WHEN v1.edad_paciente_en_visita < 60 THEN N'Menos de 60'
                        WHEN v1.edad_paciente_en_visita < 70 THEN N'60-69'
                        WHEN v1.edad_paciente_en_visita < 80 THEN N'70-79'
                        ELSE N'80 o más' END,
       EtapaCognitiva = CASE d.estado_cognitivo WHEN 'DETERIORO_LEVE' THEN N'Deterioro leve'
                                                WHEN 'DEMENCIA' THEN N'Demencia' ELSE N'Sin dato' END,
       CdrInicial = cdr.puntuacion_obtenida,
       Diagnostico = d.nombre_diagnostico,
       TomaMedicacion = CASE WHEN m.id_visita_clinica IS NULL THEN N'No' ELSE N'Sí' END,
       CentroAtencion = ISNULL(c.nombre_centro_atencion, N'Sin dato'),
       Escenario = p.escenario,
       Inclusion = CASE WHEN v1.edad_paciente_en_visita >= 60 AND cdr.puntuacion_obtenida BETWEEN 0.5 AND 2
                         AND a.id_paciente IS NOT NULL THEN N'Incluido' ELSE N'Excluido' END
FROM [BD_Musicoterapia_Alzheimer].dbo.paciente AS p
LEFT JOIN dbo.v_visitasExtremasPaciente AS v ON v.id_paciente = p.id_paciente
LEFT JOIN [BD_Musicoterapia_Alzheimer].dbo.visita_clinica AS v1 ON v1.id_paciente = p.id_paciente AND v1.numero_visita = v.PrimeraVisita
LEFT JOIN [BD_Musicoterapia_Alzheimer].dbo.visita_clinica AS vu ON vu.id_paciente = p.id_paciente AND vu.numero_visita = v.UltimaVisita
LEFT JOIN [BD_Musicoterapia_Alzheimer].dbo.centro_atencion AS c ON c.id_centro_atencion = vu.id_centro_atencion
LEFT JOIN dbo.v_visitasConMedicacion AS m ON m.id_visita_clinica = vu.id_visita_clinica
LEFT JOIN dbo.v_diagnosticosPaciente AS d ON d.id_paciente = p.id_paciente AND d.orden = 1
LEFT JOIN dbo.v_cdrPaciente AS cdr ON cdr.id_paciente = p.id_paciente AND cdr.orden = 1
LEFT JOIN dbo.v_pacientesConAlzheimer AS a ON a.id_paciente = p.id_paciente;
GO

MERGE dbo.DimPaciente AS dim
USING dbo.v_datosPaciente AS oltp
ON oltp.idPaciente = dim.idPaciente
WHEN MATCHED AND (dim.CodigoPaciente IS DISTINCT FROM oltp.CodigoPaciente OR dim.Sexo IS DISTINCT FROM oltp.Sexo
               OR dim.EdadPrimeraVisita IS DISTINCT FROM oltp.EdadPrimeraVisita OR dim.GrupoEdad IS DISTINCT FROM oltp.GrupoEdad
               OR dim.EtapaCognitiva IS DISTINCT FROM oltp.EtapaCognitiva OR dim.CdrInicial IS DISTINCT FROM oltp.CdrInicial
               OR dim.Diagnostico IS DISTINCT FROM oltp.Diagnostico OR dim.TomaMedicacion IS DISTINCT FROM oltp.TomaMedicacion
               OR dim.CentroAtencion IS DISTINCT FROM oltp.CentroAtencion OR dim.Escenario IS DISTINCT FROM oltp.Escenario
               OR dim.Inclusion IS DISTINCT FROM oltp.Inclusion) THEN
    UPDATE SET CodigoPaciente = oltp.CodigoPaciente, Sexo = oltp.Sexo, EdadPrimeraVisita = oltp.EdadPrimeraVisita,
               GrupoEdad = oltp.GrupoEdad, EtapaCognitiva = oltp.EtapaCognitiva, CdrInicial = oltp.CdrInicial,
               Diagnostico = oltp.Diagnostico, TomaMedicacion = oltp.TomaMedicacion,
               CentroAtencion = oltp.CentroAtencion, Escenario = oltp.Escenario, Inclusion = oltp.Inclusion
WHEN NOT MATCHED THEN
    INSERT (idPaciente, CodigoPaciente, Sexo, EdadPrimeraVisita, GrupoEdad, EtapaCognitiva, CdrInicial,
            Diagnostico, TomaMedicacion, CentroAtencion, Escenario, Inclusion)
    VALUES (oltp.idPaciente, oltp.CodigoPaciente, oltp.Sexo, oltp.EdadPrimeraVisita, oltp.GrupoEdad, oltp.EtapaCognitiva,
            oltp.CdrInicial, oltp.Diagnostico, oltp.TomaMedicacion, oltp.CentroAtencion, oltp.Escenario, oltp.Inclusion);
GO

-- DimMusica
CREATE OR ALTER VIEW dbo.v_artistasCancion AS
SELECT ca.id_cancion, a.nombre_artista,
       orden = ROW_NUMBER() OVER (PARTITION BY ca.id_cancion ORDER BY ISNULL(ca.orden_presentacion_artista, 999), ca.id_cancion_artista)
FROM [BD_Musicoterapia_Alzheimer].dbo.cancion_artista AS ca
JOIN [BD_Musicoterapia_Alzheimer].dbo.artista_musical AS a ON a.id_artista_musical = ca.id_artista_musical;
GO

CREATE OR ALTER VIEW dbo.v_generosCancion AS
SELECT ce.id_cancion, g.nombre_etiqueta,
       orden = ROW_NUMBER() OVER (PARTITION BY ce.id_cancion ORDER BY ce.id_cancion_etiqueta)
FROM [BD_Musicoterapia_Alzheimer].dbo.cancion_etiqueta AS ce
JOIN [BD_Musicoterapia_Alzheimer].dbo.etiqueta_musical AS g ON g.id_etiqueta_musical = ce.id_etiqueta_musical
WHERE g.tipo_etiqueta = 'GENERO';
GO

CREATE OR ALTER VIEW dbo.v_cancionesExpuestas AS
SELECT DISTINCT e.id_cancion, id_lista = ISNULL(s.id_lista_reproduccion, 0)
FROM [BD_Musicoterapia_Alzheimer].dbo.exposicion_musical AS e
JOIN [BD_Musicoterapia_Alzheimer].dbo.participacion_sesion AS ps ON ps.id_participacion_sesion = e.id_participacion_sesion
JOIN [BD_Musicoterapia_Alzheimer].dbo.sesion_musical AS s ON s.id_sesion_musical = ps.id_sesion_musical;
GO

CREATE OR ALTER VIEW dbo.v_cancionesLista AS
SELECT id_cancion = ISNULL(x.id_cancion, lc.id_cancion),
       id_lista = ISNULL(x.id_lista, lc.id_lista_reproduccion),
       EnLista = CASE WHEN lc.id_cancion IS NULL THEN N'No' ELSE N'Sí' END
FROM dbo.v_cancionesExpuestas AS x
FULL JOIN [BD_Musicoterapia_Alzheimer].dbo.lista_reproduccion_cancion AS lc
    ON lc.id_cancion = x.id_cancion AND lc.id_lista_reproduccion = x.id_lista;
GO

CREATE OR ALTER VIEW dbo.v_datosMusica AS
SELECT idCancion = c.id_cancion,
       idListaReproduccion = cl.id_lista,
       Pista = c.titulo_cancion,
       Album = c.nombre_album,
       Artista = ISNULL(a.nombre_artista, N'Sin artista'),
       Genero = ISNULL(g.nombre_etiqueta, N'Sin género'),
       AnioPublicacion = c.anio_publicacion,
       Decada = CONCAT((c.anio_publicacion / 10) * 10, 's'),
       ListaReproduccion = ISNULL(l.nombre_lista_reproduccion, N'Sin lista'),
       cl.EnLista
FROM dbo.v_cancionesLista AS cl
JOIN [BD_Musicoterapia_Alzheimer].dbo.cancion AS c ON c.id_cancion = cl.id_cancion
LEFT JOIN [BD_Musicoterapia_Alzheimer].dbo.lista_reproduccion AS l ON l.id_lista_reproduccion = cl.id_lista
LEFT JOIN dbo.v_artistasCancion AS a ON a.id_cancion = c.id_cancion AND a.orden = 1
LEFT JOIN dbo.v_generosCancion AS g ON g.id_cancion = c.id_cancion AND g.orden = 1;
GO

MERGE dbo.DimMusica AS dim
USING dbo.v_datosMusica AS oltp
ON oltp.idCancion = dim.idCancion AND oltp.idListaReproduccion = dim.idListaReproduccion
WHEN MATCHED AND (dim.Pista IS DISTINCT FROM oltp.Pista OR dim.Album IS DISTINCT FROM oltp.Album
               OR dim.Artista IS DISTINCT FROM oltp.Artista OR dim.Genero IS DISTINCT FROM oltp.Genero
               OR dim.AnioPublicacion IS DISTINCT FROM oltp.AnioPublicacion OR dim.Decada IS DISTINCT FROM oltp.Decada
               OR dim.ListaReproduccion IS DISTINCT FROM oltp.ListaReproduccion OR dim.EnLista IS DISTINCT FROM oltp.EnLista) THEN
    UPDATE SET Pista = oltp.Pista, Album = oltp.Album, Artista = oltp.Artista, Genero = oltp.Genero,
               AnioPublicacion = oltp.AnioPublicacion, Decada = oltp.Decada,
               ListaReproduccion = oltp.ListaReproduccion, EnLista = oltp.EnLista
WHEN NOT MATCHED THEN
    INSERT (idCancion, idListaReproduccion, Pista, Album, Artista, Genero, AnioPublicacion, Decada, ListaReproduccion, EnLista)
    VALUES (oltp.idCancion, oltp.idListaReproduccion, oltp.Pista, oltp.Album, oltp.Artista, oltp.Genero,
            oltp.AnioPublicacion, oltp.Decada, oltp.ListaReproduccion, oltp.EnLista);
GO

-- Miembro para participaciones sin exposición musical
MERGE dbo.DimMusica AS dim
USING (VALUES (0, 0, N'Sin exposición documentada', N'Sin exposición documentada', N'Sin exposición documentada',
               N'Sin dato', N'Sin exposición documentada', N'No'))
      AS oltp (idCancion, idListaReproduccion, Pista, Artista, Genero, Decada, ListaReproduccion, EnLista)
ON oltp.idCancion = dim.idCancion AND oltp.idListaReproduccion = dim.idListaReproduccion
WHEN MATCHED AND (dim.Pista IS DISTINCT FROM oltp.Pista OR dim.Album IS NOT NULL OR dim.Artista IS DISTINCT FROM oltp.Artista
               OR dim.Genero IS DISTINCT FROM oltp.Genero OR dim.AnioPublicacion IS NOT NULL OR dim.Decada IS DISTINCT FROM oltp.Decada
               OR dim.ListaReproduccion IS DISTINCT FROM oltp.ListaReproduccion OR dim.EnLista IS DISTINCT FROM oltp.EnLista) THEN
    UPDATE SET Pista = oltp.Pista, Album = NULL, Artista = oltp.Artista, Genero = oltp.Genero, AnioPublicacion = NULL,
               Decada = oltp.Decada, ListaReproduccion = oltp.ListaReproduccion, EnLista = oltp.EnLista
WHEN NOT MATCHED THEN
    INSERT (idCancion, idListaReproduccion, Pista, Album, Artista, Genero, AnioPublicacion, Decada, ListaReproduccion, EnLista)
    VALUES (oltp.idCancion, oltp.idListaReproduccion, oltp.Pista, NULL, oltp.Artista, oltp.Genero,
            NULL, oltp.Decada, oltp.ListaReproduccion, oltp.EnLista);
GO

-- DimIntervencion
CREATE OR ALTER VIEW dbo.v_datosIntervencion AS
SELECT DISTINCT idActividad = tipo_actividad,
       idModalidad = modalidad_sesion,
       Actividad = CASE tipo_actividad WHEN 'ESCUCHA' THEN N'Escucha musical' WHEN 'CANTO' THEN N'Canto'
                                       WHEN 'ESTIMULACION_SENSORIAL' THEN N'Estimulación sensorial' ELSE tipo_actividad END,
       Modalidad = CASE modalidad_sesion WHEN 'INDIVIDUAL' THEN N'Individual' WHEN 'GRUPAL' THEN N'Grupal' ELSE modalidad_sesion END
FROM [BD_Musicoterapia_Alzheimer].dbo.sesion_musical;
GO

MERGE dbo.DimIntervencion AS dim
USING dbo.v_datosIntervencion AS oltp
ON oltp.idActividad = dim.idActividad AND oltp.idModalidad = dim.idModalidad
WHEN MATCHED AND (dim.Actividad IS DISTINCT FROM oltp.Actividad OR dim.Modalidad IS DISTINCT FROM oltp.Modalidad) THEN
    UPDATE SET Actividad = oltp.Actividad, Modalidad = oltp.Modalidad
WHEN NOT MATCHED THEN
    INSERT (idActividad, idModalidad, Actividad, Modalidad)
    VALUES (oltp.idActividad, oltp.idModalidad, oltp.Actividad, oltp.Modalidad);
GO

-- Miembros para evaluaciones sin exposición
MERGE dbo.DimIntervencion AS dim
USING (VALUES ('SIN_EXPOSICION_DOCUMENTADA', N'Sin exposición documentada'),
              ('SIN_EXPOSICION_PREVIA', N'Sin exposición previa')) AS oltp (idActividad, Actividad)
ON oltp.idActividad = dim.idActividad AND oltp.idActividad = dim.idModalidad
WHEN MATCHED AND (dim.Actividad IS DISTINCT FROM oltp.Actividad OR dim.Modalidad IS DISTINCT FROM oltp.Actividad) THEN
    UPDATE SET Actividad = oltp.Actividad, Modalidad = oltp.Actividad
WHEN NOT MATCHED THEN
    INSERT (idActividad, idModalidad, Actividad, Modalidad)
    VALUES (oltp.idActividad, oltp.idActividad, oltp.Actividad, oltp.Actividad);
GO

-- DimCuidador
CREATE OR ALTER VIEW dbo.v_responsablesSesion AS
SELECT DISTINCT id_responsable FROM [BD_Musicoterapia_Alzheimer].dbo.sesion_musical;
GO

CREATE OR ALTER VIEW dbo.v_responsablesTurno AS
SELECT DISTINCT id_responsable FROM [BD_Musicoterapia_Alzheimer].dbo.agitacion_turno;
GO

CREATE OR ALTER VIEW dbo.v_datosCuidador AS
SELECT idUsuarioSistema = u.id_usuario_sistema,
       CodigoResponsable = u.codigo_personal,
       Rol = CASE u.cargo_operativo WHEN 'CUIDADOR_ASISTENCIAL' THEN N'Cuidador asistencial' WHEN 'ENFERMERO' THEN N'Enfermero'
                                    WHEN 'TERAPEUTA' THEN N'Terapeuta' WHEN 'EVALUADOR_CLINICO' THEN N'Evaluador clínico'
                                    WHEN 'DIRECTOR' THEN N'Director' ELSE u.cargo_operativo END
FROM [BD_Musicoterapia_Alzheimer].dbo.usuario_sistema AS u
LEFT JOIN dbo.v_responsablesSesion AS rs ON rs.id_responsable = u.id_usuario_sistema
LEFT JOIN dbo.v_responsablesTurno AS rt ON rt.id_responsable = u.id_usuario_sistema
WHERE rs.id_responsable IS NOT NULL OR rt.id_responsable IS NOT NULL;
GO

MERGE dbo.DimCuidador AS dim
USING dbo.v_datosCuidador AS oltp
ON oltp.idUsuarioSistema = dim.idUsuarioSistema
WHEN MATCHED AND (dim.CodigoResponsable IS DISTINCT FROM oltp.CodigoResponsable OR dim.Rol IS DISTINCT FROM oltp.Rol) THEN
    UPDATE SET CodigoResponsable = oltp.CodigoResponsable, Rol = oltp.Rol
WHEN NOT MATCHED THEN
    INSERT (idUsuarioSistema, CodigoResponsable, Rol)
    VALUES (oltp.idUsuarioSistema, oltp.CodigoResponsable, oltp.Rol);
GO

-- Miembro para registros sin responsable
MERGE dbo.DimCuidador AS dim
USING (VALUES (0, N'Sin responsable documentado')) AS oltp (idUsuarioSistema, Nombre)
ON oltp.idUsuarioSistema = dim.idUsuarioSistema
WHEN MATCHED AND (dim.CodigoResponsable IS DISTINCT FROM oltp.Nombre OR dim.Rol IS DISTINCT FROM oltp.Nombre) THEN
    UPDATE SET CodigoResponsable = oltp.Nombre, Rol = oltp.Nombre
WHEN NOT MATCHED THEN
    INSERT (idUsuarioSistema, CodigoResponsable, Rol)
    VALUES (oltp.idUsuarioSistema, oltp.Nombre, oltp.Nombre);
GO

-- DimTurno
CREATE OR ALTER VIEW dbo.v_datosTurno AS
SELECT DISTINCT idTipoTurno = tipo_turno,
       TipoTurno = CASE tipo_turno WHEN 'MANANA' THEN N'Mañana' WHEN 'TARDE' THEN N'Tarde'
                                   WHEN 'NOCHE' THEN N'Noche' ELSE tipo_turno END
FROM [BD_Musicoterapia_Alzheimer].dbo.agitacion_turno;
GO

MERGE dbo.DimTurno AS dim
USING dbo.v_datosTurno AS oltp
ON oltp.idTipoTurno = dim.idTipoTurno
WHEN MATCHED AND dim.TipoTurno IS DISTINCT FROM oltp.TipoTurno THEN
    UPDATE SET TipoTurno = oltp.TipoTurno
WHEN NOT MATCHED THEN
    INSERT (idTipoTurno, TipoTurno)
    VALUES (oltp.idTipoTurno, oltp.TipoTurno);
GO

-- Vistas usadas por los hechos 05, 06 y 07
CREATE OR ALTER VIEW dbo.v_aux_participaciones AS
SELECT p.id_participacion_sesion, p.id_paciente, s.id_sesion_musical,
       fecha = CAST(s.fecha_hora_inicio_sesion AS date),
       s.tipo_actividad, s.modalidad_sesion, s.id_responsable,
       id_lista = ISNULL(s.id_lista_reproduccion, 0)
FROM [BD_Musicoterapia_Alzheimer].dbo.participacion_sesion AS p
JOIN [BD_Musicoterapia_Alzheimer].dbo.sesion_musical AS s ON s.id_sesion_musical = p.id_sesion_musical
WHERE p.estado_participacion <> 'AUSENTE';
GO

CREATE OR ALTER VIEW dbo.v_aux_unidadesExposicion AS
SELECT p.id_participacion_sesion, p.id_paciente, p.fecha, p.tipo_actividad,
       p.modalidad_sesion, p.id_responsable,
       id_cancion = ISNULL(x.id_cancion, 0),
       id_lista = CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END
FROM dbo.v_aux_participaciones AS p
LEFT JOIN [BD_Musicoterapia_Alzheimer].dbo.exposicion_musical AS x ON x.id_participacion_sesion = p.id_participacion_sesion;
GO

CREATE OR ALTER VIEW dbo.v_aux_fechaBasalIntervencion AS
SELECT id_paciente, FechaBasal = MIN(CAST(fecha_hora_evaluacion AS date))
FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente
WHERE condicion_evaluada = 'INTERVENCION' AND momento_evaluacion = 'INICIAL'
GROUP BY id_paciente;
GO

CREATE OR ALTER VIEW dbo.v_aux_evaluacionesIntervencion AS
SELECT e.id_paciente,
       fecha = CAST(e.fecha_hora_evaluacion AS date),
       fb = ISNULL(b.FechaBasal, CAST(e.fecha_hora_evaluacion AS date))
FROM [BD_Musicoterapia_Alzheimer].dbo.evaluacion_paciente AS e
LEFT JOIN dbo.v_aux_fechaBasalIntervencion AS b ON b.id_paciente = e.id_paciente
WHERE e.condicion_evaluada = 'INTERVENCION';
GO
