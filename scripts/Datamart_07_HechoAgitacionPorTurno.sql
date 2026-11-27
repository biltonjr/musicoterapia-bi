/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 07 · Migración de HechoAgitacionPorTurno
   Análisis dimensional 5 · Agitación por turno (medidas M14 y M15; indicador K7).
   ----------------------------------------------------------------------------
   Grano: un paciente por turno asistencial, repartido entre las unidades de
   exposición de las sesiones del paciente en el mismo trimestre del turno
   (sección 3.6.2). Una unidad es una pista que sonó en una participación; una
   participación sin música es una unidad con la música «Sin exposición
   documentada»; sin sesiones en el trimestre hay una unidad con los miembros
   especiales. La música y la intervención de cada fila son las de esas
   unidades y el peso es unidades de la combinación ÷ unidades del trimestre
   (suma 1 por turno). El cuidador es el responsable del turno.
   Solo los turnos «observados» con conteo de episodios cuentan como válidos
   (M15); sus episodios son M14.
   Para K7 cada fila indica, si el paciente tiene al menos dos trimestres con
   turnos válidos, cuánto aporta al trimestre inicial (el primero) o al reciente
   (el último comparable). La tasa es episodios ÷ turnos y se calcula con sumas,
   de modo que se puede cortar por cualquier dimensión, también por turno:
       tasa inicial   = SUM(EpisodiosTrimestreInicial)  ÷ SUM(TurnosTrimestreInicial)
       tasa reciente  = SUM(EpisodiosTrimestreReciente) ÷ SUM(TurnosTrimestreReciente)
       reducción      = tasa inicial − tasa reciente
   Al nivel de paciente es la fórmula de la hoja maestra (K7 es el promedio de esa
   reducción entre los pacientes con ambos trimestres).
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

CREATE OR ALTER VIEW dbo.v_datosHechoAgitacionPorTurno AS
WITH t AS (
    SELECT a.id_paciente, a.fecha_turno, a.tipo_turno, a.id_responsable,
           v.valido,
           epi = CASE WHEN v.valido = 1 THEN a.total_episodios ELSE 0 END,
           qk  = YEAR(a.fecha_turno) * 10 + DATEPART(quarter, a.fecha_turno)
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno] a
    CROSS APPLY (SELECT valido = CASE WHEN a.cobertura_observacion = 'OBSERVADO' AND a.total_episodios IS NOT NULL THEN 1 ELSE 0 END) v
),
ext AS (   -- trimestre inicial y último trimestre con turnos válidos; solo comparables si son distintos
    SELECT id_paciente, qk_ini = MIN(qk), qk_fin = MAX(qk)
    FROM t WHERE valido = 1
    GROUP BY id_paciente HAVING MIN(qk) <> MAX(qk)
),
tur AS (   -- un paciente por turno, con el inicio de su trimestre
    SELECT t.id_paciente, t.fecha_turno, t.tipo_turno, t.id_responsable,
           qini = DATEFROMPARTS(YEAR(t.fecha_turno), (DATEPART(quarter, t.fecha_turno) - 1) * 3 + 1, 1),
           epis     = SUM(t.epi),
           turnos   = SUM(t.valido),
           epi_ini  = SUM(CASE WHEN t.qk = e.qk_ini THEN t.epi ELSE 0 END),
           tur_ini  = SUM(CASE WHEN t.qk = e.qk_ini THEN t.valido ELSE 0 END),
           epi_rec  = SUM(CASE WHEN t.qk = e.qk_fin THEN t.epi ELSE 0 END),
           tur_rec  = SUM(CASE WHEN t.qk = e.qk_fin THEN t.valido ELSE 0 END)
    FROM t
    LEFT JOIN ext e ON e.id_paciente = t.id_paciente
    GROUP BY t.id_paciente, t.fecha_turno, t.tipo_turno, t.id_responsable
),
pq AS (SELECT DISTINCT id_paciente, qini FROM tur),
unid AS (  -- unidades de exposición del paciente en el trimestre
    SELECT q.id_paciente, q.qini,
           id_cancion = ISNULL(u.id_cancion, 0),
           id_lista   = ISNULL(u.id_lista, 0),
           actividad  = ISNULL(u.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
           modalidad  = ISNULL(u.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA')
    FROM pq q
    LEFT JOIN dbo.v_aux_unidadesExposicion u
           ON u.id_paciente = q.id_paciente AND u.fecha >= q.qini AND u.fecha < DATEADD(month, 3, q.qini)
),
rep AS (
    SELECT id_paciente, qini, id_cancion, id_lista, actividad, modalidad,
           n     = COUNT(*),
           total = SUM(COUNT(*)) OVER (PARTITION BY id_paciente, qini)
    FROM unid
    GROUP BY id_paciente, qini, id_cancion, id_lista, actividad, modalidad
)
SELECT
    idPaciente          = tur.id_paciente,
    idTiempo            = tur.fecha_turno,
    idTipoTurno         = tur.tipo_turno,
    idUsuarioSistema    = tur.id_responsable,
    idCancion           = r.id_cancion,
    idListaReproduccion = r.id_lista,
    idActividad         = r.actividad,
    idModalidad         = r.modalidad,
    EpisodiosAgitacion         = w.peso * tur.epis,
    TurnosObservadosValidos    = w.peso * tur.turnos,
    EpisodiosTrimestreInicial  = w.peso * tur.epi_ini,
    TurnosTrimestreInicial     = w.peso * tur.tur_ini,
    EpisodiosTrimestreReciente = w.peso * tur.epi_rec,
    TurnosTrimestreReciente    = w.peso * tur.tur_rec
FROM tur
JOIN rep r ON r.id_paciente = tur.id_paciente AND r.qini = tur.qini
CROSS APPLY (SELECT peso = CAST(CAST(r.n AS decimal(18,12)) / r.total AS decimal(19,12))) w;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoAgitacionPorTurno] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, tu.KeyTurno, dc.KeyCuidador, dm.KeyMusica, di.KeyIntervencion,
        v.EpisodiosAgitacion, v.TurnosObservadosValidos,
        v.EpisodiosTrimestreInicial, v.TurnosTrimestreInicial, v.EpisodiosTrimestreReciente, v.TurnosTrimestreReciente
 FROM v_datosHechoAgitacionPorTurno v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]       dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTurno]        tu ON tu.idTipoTurno = v.idTipoTurno
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador]     dc ON dc.idUsuarioSistema = v.idUsuarioSistema
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica]       dm ON dm.idCancion = v.idCancion AND dm.idListaReproduccion = v.idListaReproduccion
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo
AND oltp.KeyTurno = hecho.KeyTurno AND oltp.KeyCuidador = hecho.KeyCuidador
AND oltp.KeyMusica = hecho.KeyMusica AND oltp.KeyIntervencion = hecho.KeyIntervencion
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion,
            EpisodiosAgitacion, TurnosObservadosValidos,
            EpisodiosTrimestreInicial, TurnosTrimestreInicial, EpisodiosTrimestreReciente, TurnosTrimestreReciente)
    VALUES (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion,
            EpisodiosAgitacion, TurnosObservadosValidos,
            EpisodiosTrimestreInicial, TurnosTrimestreInicial, EpisodiosTrimestreReciente, TurnosTrimestreReciente);
GO
SELECT 'HechoAgitacionPorTurno' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoAgitacionPorTurno];
