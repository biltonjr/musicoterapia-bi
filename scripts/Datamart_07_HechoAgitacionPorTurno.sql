/* ============================================================================
   DATAMART_MUSICOTERAPIA_ALZHEIMER · 07 · Migración de HechoAgitacionPorTurno
   Análisis dimensional 5 · Agitación por turno (medidas M14 y M15; indicador K7).
   ----------------------------------------------------------------------------
   Grano: un paciente por turno asistencial. Solo los turnos «observados» con
   conteo de episodios cuentan como válidos (M15); sus episodios son M14.
   Para K7 cada fila indica, si el paciente tiene al menos dos trimestres con
   turnos válidos, cuánto aporta al trimestre inicial (el primero) o al reciente
   (el último comparable). La tasa es episodios ÷ turnos y se calcula con sumas,
   de modo que se puede cortar por cualquier dimensión, también por turno:
       tasa inicial   = SUM(EpisodiosTrimestreInicial)  ÷ SUM(TurnosTrimestreInicial)
       tasa reciente  = SUM(EpisodiosTrimestreReciente) ÷ SUM(TurnosTrimestreReciente)
       reducción      = tasa inicial − tasa reciente
   Al nivel de paciente es la fórmula de la hoja maestra (K7 es el promedio de esa
   reducción entre los pacientes con ambos trimestres).
   Música e intervención se vinculan con las sesiones del paciente en el mismo
   trimestre del turno (sección 3.6.2); el cuidador es el responsable del turno.
   Requiere haber ejecutado 02_Dimensiones. Se puede ejecutar n veces.
   ============================================================================ */
USE [Datamart_Musicoterapia_Alzheimer];
GO

/* ------------------------------- Hecho ------------------------------- */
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
)
SELECT
    idPaciente       = t.id_paciente,
    idTiempo         = t.fecha_turno,
    idTipoTurno      = t.tipo_turno,
    idUsuarioSistema = t.id_responsable,
    EpisodiosAgitacion         = SUM(t.epi),
    TurnosObservadosValidos    = SUM(t.valido),
    EpisodiosTrimestreInicial  = SUM(CASE WHEN t.qk = e.qk_ini THEN t.epi ELSE 0 END),
    TurnosTrimestreInicial     = SUM(CASE WHEN t.qk = e.qk_ini THEN t.valido ELSE 0 END),
    EpisodiosTrimestreReciente = SUM(CASE WHEN t.qk = e.qk_fin THEN t.epi ELSE 0 END),
    TurnosTrimestreReciente    = SUM(CASE WHEN t.qk = e.qk_fin THEN t.valido ELSE 0 END)
FROM t
LEFT JOIN ext e ON e.id_paciente = t.id_paciente
GROUP BY t.id_paciente, t.fecha_turno, t.tipo_turno, t.id_responsable;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoAgitacionPorTurno] AS hecho USING
(SELECT dp.KeyPaciente, dt.KeyTiempo, tu.KeyTurno, dc.KeyCuidador,
        v.EpisodiosAgitacion, v.TurnosObservadosValidos,
        v.EpisodiosTrimestreInicial, v.TurnosTrimestreInicial, v.EpisodiosTrimestreReciente, v.TurnosTrimestreReciente
 FROM v_datosHechoAgitacionPorTurno v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTiempo]   dt ON dt.idTiempo = v.idTiempo
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimTurno]    tu ON tu.idTipoTurno = v.idTipoTurno
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimCuidador] dc ON dc.idUsuarioSistema = v.idUsuarioSistema) AS oltp
ON  oltp.KeyPaciente = hecho.KeyPaciente AND oltp.KeyTiempo = hecho.KeyTiempo
AND oltp.KeyTurno = hecho.KeyTurno AND oltp.KeyCuidador = hecho.KeyCuidador
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, EpisodiosAgitacion, TurnosObservadosValidos,
            EpisodiosTrimestreInicial, TurnosTrimestreInicial, EpisodiosTrimestreReciente, TurnosTrimestreReciente)
    VALUES (KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, EpisodiosAgitacion, TurnosObservadosValidos,
            EpisodiosTrimestreInicial, TurnosTrimestreInicial, EpisodiosTrimestreReciente, TurnosTrimestreReciente);
GO

/* -------------- Puente con Música (peso = pistas del trimestre) -------------- */
CREATE OR ALTER VIEW dbo.v_datosPuenteAgitacionPorTurnoMusica AS
WITH pq AS (   -- paciente y trimestre de los turnos
    SELECT DISTINCT id_paciente, anio = YEAR(fecha_turno), trim = DATEPART(quarter, fecha_turno)
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno]
),
g AS (
    SELECT pq.id_paciente, pq.anio, pq.trim,
           id_cancion = ISNULL(x.id_cancion, 0),
           id_lista   = CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END,
           n          = COUNT(*)
    FROM pq
    LEFT JOIN v_aux_participaciones p ON p.id_paciente = pq.id_paciente AND YEAR(p.fecha) = pq.anio AND DATEPART(quarter, p.fecha) = pq.trim
    LEFT JOIN [BD_Musicoterapia_Alzheimer].[dbo].[exposicion_musical] x ON x.id_participacion_sesion = p.id_participacion_sesion
    GROUP BY pq.id_paciente, pq.anio, pq.trim, ISNULL(x.id_cancion, 0), CASE WHEN x.id_cancion IS NULL THEN 0 ELSE p.id_lista END
)
SELECT idPaciente = id_paciente, Trimestre = CONCAT(anio, '-T', trim), idCancion = id_cancion, idListaReproduccion = id_lista,
       Peso = CAST(n AS decimal(18,12)) / SUM(n) OVER (PARTITION BY id_paciente, anio, trim)
FROM g;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteAgitacionPorTurnoMusica] AS puente USING
(SELECT dp.KeyPaciente, v.Trimestre, dm.KeyMusica, v.Peso
 FROM v_datosPuenteAgitacionPorTurnoMusica v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente] dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimMusica]   dm ON dm.idCancion = v.idCancion AND dm.idListaReproduccion = v.idListaReproduccion) AS oltp
ON oltp.KeyPaciente = puente.KeyPaciente AND oltp.Trimestre = puente.Trimestre AND oltp.KeyMusica = puente.KeyMusica
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, Trimestre, KeyMusica, Peso) VALUES (KeyPaciente, Trimestre, KeyMusica, Peso);
GO

/* ------- Puente con Intervención (peso = sesiones del trimestre) ------- */
CREATE OR ALTER VIEW dbo.v_datosPuenteAgitacionPorTurnoIntervencion AS
WITH pq AS (
    SELECT DISTINCT id_paciente, anio = YEAR(fecha_turno), trim = DATEPART(quarter, fecha_turno)
    FROM [BD_Musicoterapia_Alzheimer].[dbo].[agitacion_turno]
),
g AS (
    SELECT pq.id_paciente, pq.anio, pq.trim,
           actividad = ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'),
           modalidad = ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA'),
           n         = COUNT(*)
    FROM pq
    LEFT JOIN v_aux_participaciones p ON p.id_paciente = pq.id_paciente AND YEAR(p.fecha) = pq.anio AND DATEPART(quarter, p.fecha) = pq.trim
    GROUP BY pq.id_paciente, pq.anio, pq.trim, ISNULL(p.tipo_actividad, 'SIN_EXPOSICION_DOCUMENTADA'), ISNULL(p.modalidad_sesion, 'SIN_EXPOSICION_DOCUMENTADA')
)
SELECT idPaciente = id_paciente, Trimestre = CONCAT(anio, '-T', trim), idActividad = actividad, idModalidad = modalidad,
       Peso = CAST(n AS decimal(18,12)) / SUM(n) OVER (PARTITION BY id_paciente, anio, trim)
FROM g;
GO
MERGE [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteAgitacionPorTurnoIntervencion] AS puente USING
(SELECT dp.KeyPaciente, v.Trimestre, di.KeyIntervencion, v.Peso
 FROM v_datosPuenteAgitacionPorTurnoIntervencion v
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimPaciente]     dp ON dp.idPaciente = v.idPaciente
 JOIN [Datamart_Musicoterapia_Alzheimer].[dbo].[DimIntervencion] di ON di.idActividad = v.idActividad AND di.idModalidad = v.idModalidad) AS oltp
ON oltp.KeyPaciente = puente.KeyPaciente AND oltp.Trimestre = puente.Trimestre AND oltp.KeyIntervencion = puente.KeyIntervencion
WHEN NOT MATCHED THEN
    INSERT (KeyPaciente, Trimestre, KeyIntervencion, Peso) VALUES (KeyPaciente, Trimestre, KeyIntervencion, Peso);
GO
SELECT 'HechoAgitacionPorTurno' AS tabla, COUNT(*) AS filas FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[HechoAgitacionPorTurno]
UNION ALL SELECT 'PuenteAgitacionPorTurnoMusica', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteAgitacionPorTurnoMusica]
UNION ALL SELECT 'PuenteAgitacionPorTurnoIntervencion', COUNT(*) FROM [Datamart_Musicoterapia_Alzheimer].[dbo].[PuenteAgitacionPorTurnoIntervencion];
