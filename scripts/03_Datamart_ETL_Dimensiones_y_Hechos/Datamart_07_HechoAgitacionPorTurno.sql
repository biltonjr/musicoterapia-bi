USE [Datamart_Musicoterapia_Alzheimer];
GO

-- HechoAgitacionPorTurno
CREATE OR ALTER VIEW dbo.v_turnosAgitacion AS
SELECT a.id_paciente, a.fecha_turno, a.tipo_turno, a.id_responsable,
       valido = CASE WHEN a.cobertura_observacion = 'OBSERVADO' AND a.total_episodios IS NOT NULL THEN 1 ELSE 0 END,
       epi = CASE WHEN a.cobertura_observacion = 'OBSERVADO' AND a.total_episodios IS NOT NULL THEN a.total_episodios ELSE 0 END,
       qk = YEAR(a.fecha_turno) * 10 + DATEPART(quarter, a.fecha_turno)
FROM [BD_Musicoterapia_Alzheimer].dbo.agitacion_turno AS a;
GO

CREATE OR ALTER VIEW dbo.v_trimestresComparables AS
SELECT id_paciente, qk_ini = MIN(qk), qk_fin = MAX(qk)
FROM dbo.v_turnosAgitacion
WHERE valido = 1
GROUP BY id_paciente
HAVING MIN(qk) <> MAX(qk);
GO

CREATE OR ALTER VIEW dbo.v_turnosPaciente AS
SELECT t.id_paciente, t.fecha_turno, t.tipo_turno, t.id_responsable,
       qini = DATEFROMPARTS(YEAR(t.fecha_turno), (DATEPART(quarter, t.fecha_turno) - 1) * 3 + 1, 1),
       epis = SUM(t.epi),
       turnos = SUM(t.valido),
       epi_ini = SUM(CASE WHEN t.qk = c.qk_ini THEN t.epi ELSE 0 END),
       tur_ini = SUM(CASE WHEN t.qk = c.qk_ini THEN t.valido ELSE 0 END),
       epi_rec = SUM(CASE WHEN t.qk = c.qk_fin THEN t.epi ELSE 0 END),
       tur_rec = SUM(CASE WHEN t.qk = c.qk_fin THEN t.valido ELSE 0 END)
FROM dbo.v_turnosAgitacion AS t
LEFT JOIN dbo.v_trimestresComparables AS c ON c.id_paciente = t.id_paciente
GROUP BY t.id_paciente, t.fecha_turno, t.tipo_turno, t.id_responsable;
GO

CREATE OR ALTER VIEW dbo.v_trimestresPaciente AS
SELECT DISTINCT id_paciente, qini
FROM dbo.v_turnosPaciente;
GO

CREATE OR ALTER VIEW dbo.v_repartoTrimestre AS
SELECT q.id_paciente, q.qini,
       id_cancion = ISNULL(u.id_cancion, 0),
       id_lista = ISNULL(u.id_lista, 0),
       actividad = ISNULL(u.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
       modalidad = ISNULL(u.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA'),
       peso = CAST(CAST(COUNT(*) AS decimal(18,12)) / SUM(COUNT(*)) OVER (PARTITION BY q.id_paciente, q.qini) AS decimal(19,12))
FROM dbo.v_trimestresPaciente AS q
LEFT JOIN dbo.v_aux_unidadesExposicion AS u
    ON u.id_paciente = q.id_paciente AND u.fecha >= q.qini AND u.fecha < DATEADD(month, 3, q.qini)
GROUP BY q.id_paciente, q.qini, ISNULL(u.id_cancion, 0), ISNULL(u.id_lista, 0),
         ISNULL(u.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
         ISNULL(u.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA');
GO

CREATE OR ALTER VIEW dbo.v_HechoAgitacionPorTurno AS
SELECT dp.KeyPaciente, dt.KeyTiempo, tu.KeyTurno, dc.KeyCuidador, dm.KeyMusica, di.KeyIntervencion,
       EpisodiosAgitacion = r.peso * t.epis,
       TurnosObservadosValidos = r.peso * t.turnos,
       EpisodiosTrimestreInicial = r.peso * t.epi_ini,
       TurnosTrimestreInicial = r.peso * t.tur_ini,
       EpisodiosTrimestreReciente = r.peso * t.epi_rec,
       TurnosTrimestreReciente = r.peso * t.tur_rec
FROM dbo.v_turnosPaciente AS t
JOIN dbo.v_repartoTrimestre AS r ON r.id_paciente = t.id_paciente AND r.qini = t.qini
JOIN dbo.DimPaciente AS dp ON dp.idPaciente = t.id_paciente
JOIN dbo.DimTiempo AS dt ON dt.idTiempo = t.fecha_turno
JOIN dbo.DimTurno AS tu ON tu.idTipoTurno = t.tipo_turno
JOIN dbo.DimCuidador AS dc ON dc.idUsuarioSistema = t.id_responsable
JOIN dbo.DimMusica AS dm ON dm.idCancion = r.id_cancion AND dm.idListaReproduccion = r.id_lista
JOIN dbo.DimIntervencion AS di ON di.idActividad = r.actividad AND di.idModalidad = r.modalidad;
GO

-- El índice columnstore se desactiva durante la carga y se reconstruye comprimido al final.
ALTER INDEX NCCI_HechoAgitacionPorTurno ON dbo.HechoAgitacionPorTurno DISABLE;
TRUNCATE TABLE dbo.HechoAgitacionPorTurno;
INSERT dbo.HechoAgitacionPorTurno (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion,
       EpisodiosAgitacion, TurnosObservadosValidos,
       EpisodiosTrimestreInicial, TurnosTrimestreInicial, EpisodiosTrimestreReciente, TurnosTrimestreReciente)
SELECT KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion,
       EpisodiosAgitacion, TurnosObservadosValidos,
       EpisodiosTrimestreInicial, TurnosTrimestreInicial, EpisodiosTrimestreReciente, TurnosTrimestreReciente
FROM dbo.v_HechoAgitacionPorTurno;
ALTER INDEX NCCI_HechoAgitacionPorTurno ON dbo.HechoAgitacionPorTurno REBUILD;
GO
