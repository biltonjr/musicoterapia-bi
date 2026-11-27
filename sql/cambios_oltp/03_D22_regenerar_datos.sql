/* D-22 - Regenerar estados y respuestas (2026-11-26)
   Los datos eran uniformes (100 % COMPLETA / VALIDO / OBSERVADO; respuesta positiva atada a la experiencia).
   Esta carga los vuelve realistas de forma DETERMINISTA (semilla = id de la fila, via CHECKSUM), sin NEWID():
   - participacion_sesion: ~5 % AUSENTE, ~7 % INTERRUMPIDA (con motivo y salida anticipada), ~3 % experiencia vacia,
     ~4 % sin puntaje breve, ~6 % con comentarios, efecto del dia correlacionado con la experiencia (no identico).
   - respuesta positiva independiente de la experiencia: P(respuesta | experiencia) = 0.80 / 0.20 / 0.10 / 0.25 / 0.20
     (positiva / neutra / negativa / no sabe / vacia). Se crean u omiten observaciones y latencias.
   - resultado_evaluacion: ~3 % NO_EVALUABLE y ~2 % NO_CONSTA (sin puntaje, con motivo).
   - agitacion_turno: ~7 % OBSERVACION_PARCIAL (episodios x 0.6) y ~4 % NO_OBSERVADO (sin conteo).
   Las exposiciones y observaciones de las participaciones ausentes, o posteriores a la salida anticipada, se eliminan.
   Toda fila modificada recibe fecha_modificacion (columna de D-25).
   Respaldo previo: BD_Musicoterapia_Alzheimer_antes_D18-D25_20261126.bak
   Ejecutar con: sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -b -i <este archivo> */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @ahora datetime2 = SYSDATETIME();

/* 0) Primera exposicion de cada participacion */
SELECT x.id_participacion_sesion AS id, x.id_exposicion_musical AS id_expo, x.fecha_hora_inicio_cancion AS ini, x.fecha_hora_fin_cancion AS fin
INTO #e1
FROM (SELECT em.id_participacion_sesion, em.id_exposicion_musical, em.fecha_hora_inicio_cancion, em.fecha_hora_fin_cancion,
             ROW_NUMBER() OVER (PARTITION BY em.id_participacion_sesion ORDER BY em.orden_reproduccion) AS rn
      FROM exposicion_musical em) x
WHERE x.rn = 1;
CREATE UNIQUE CLUSTERED INDEX ix_e1 ON #e1(id);

/* 1) Base con numeros uniformes deterministas */
SELECT p.id_participacion_sesion AS id, s.id_responsable AS resp, s.fecha_hora_inicio_sesion AS si, s.fecha_hora_inicio_musica AS sm, s.fecha_hora_fin_sesion AS sf,
       p.experiencia_sesion AS exp0, p.estado_respuesta_positiva AS er0,
       o.id_observacion_paciente AS id_obs, o.fecha_hora_observacion AS t_obs, p.minutos_hasta_primera_respuesta AS min0,
       f.id_expo AS expo1, f.ini AS ini1, f.fin AS fin1,
       (CHECKSUM(p.id_participacion_sesion, N'est')  & 2147483647) % 100000 / 100000.0 AS u_est,
       (CHECKSUM(p.id_participacion_sesion, N'int')  & 2147483647) % 100000 / 100000.0 AS u_int,
       (CHECKSUM(p.id_participacion_sesion, N'frac') & 2147483647) % 100000 / 100000.0 AS u_frac,
       (CHECKSUM(p.id_participacion_sesion, N'exp')  & 2147483647) % 100000 / 100000.0 AS u_exp,
       (CHECKSUM(p.id_participacion_sesion, N'resp') & 2147483647) % 100000 / 100000.0 AS u_resp,
       (CHECKSUM(p.id_participacion_sesion, N'lat')  & 2147483647) % 100000 / 100000.0 AS u_lat,
       (CHECKSUM(p.id_participacion_sesion, N'efe')  & 2147483647) % 100000 / 100000.0 AS u_efe,
       (CHECKSUM(p.id_participacion_sesion, N'efe0') & 2147483647) % 100000 / 100000.0 AS u_efe0,
       (CHECKSUM(p.id_participacion_sesion, N'mot')  & 2147483647) % 100000 / 100000.0 AS u_mot,
       (CHECKSUM(p.id_participacion_sesion, N'ant')  & 2147483647) % 100000 / 100000.0 AS u_ant,
       (CHECKSUM(p.id_participacion_sesion, N'com')  & 2147483647) % 100000 / 100000.0 AS u_com,
       (CHECKSUM(p.id_participacion_sesion, N'com2') & 2147483647) % 100000 / 100000.0 AS u_com2,
       (CHECKSUM(p.id_participacion_sesion, N'er')   & 2147483647) % 100000 / 100000.0 AS u_er,
       (CHECKSUM(p.id_participacion_sesion, N'cla')  & 2147483647) % 100000 / 100000.0 AS u_cla
INTO #p0
FROM participacion_sesion p
JOIN sesion_musical s ON s.id_sesion_musical = p.id_sesion_musical
LEFT JOIN observacion_paciente o ON o.id_participacion_sesion = p.id_participacion_sesion
LEFT JOIN #e1 f ON f.id = p.id_participacion_sesion;
CREATE UNIQUE CLUSTERED INDEX ix_p0 ON #p0(id);

/* 2) Estado, salida anticipada, experiencia final y respuesta deseada */
SELECT b.*, e.estado, n.nsal, x.exp1, rr.r
INTO #p1
FROM #p0 b
CROSS APPLY (SELECT CASE WHEN b.u_est < 0.05 THEN N'AUSENTE' WHEN b.u_int < 0.07 THEN N'INTERRUMPIDA' ELSE N'COMPLETA' END AS estado) e
CROSS APPLY (SELECT CASE WHEN e.estado = N'INTERRUMPIDA'
                         THEN DATEADD(SECOND, CAST(DATEDIFF(SECOND, b.si, b.sf) * (0.40 + 0.45 * b.u_frac) AS int), b.si) END AS nsal) n
CROSS APPLY (SELECT CASE WHEN e.estado = N'AUSENTE' OR b.u_exp < 0.03 THEN NULL ELSE b.exp0 END AS exp1) x
CROSS APPLY (SELECT CASE WHEN e.estado = N'AUSENTE' THEN 0
                         WHEN b.u_resp < CASE x.exp1 WHEN N'POSITIVA' THEN 0.80 WHEN N'NEUTRA' THEN 0.20 WHEN N'NEGATIVA' THEN 0.10 WHEN N'NO_SABE' THEN 0.25 ELSE 0.20 END
                         THEN 1 ELSE 0 END AS r) rr;
CREATE UNIQUE CLUSTERED INDEX ix_p1 ON #p1(id);

/* 3) Observaciones que se conservan o se crean, y campos finales */
SELECT q.*,
       CASE WHEN q.keep = 1 THEN q.t_obs WHEN q.es_nueva = 1 THEN q.t_new END AS t_resp,
       CASE WHEN q.keep = 1 THEN q.min0  WHEN q.es_nueva = 1 THEN CAST(ROUND(DATEDIFF(SECOND, q.sm, q.t_new) / 60.0, 2) AS decimal(6,2)) END AS min1,
       CASE WHEN q.estado = N'AUSENTE' THEN NULL
            WHEN q.keep = 1 OR q.es_nueva = 1 THEN N'OBSERVADA'
            WHEN q.er0 IN (N'SIN_RESPUESTA', N'NO_OBSERVADA') THEN q.er0
            WHEN q.u_er < 0.55 THEN N'SIN_RESPUESTA' ELSE N'NO_OBSERVADA' END AS er1,
       CASE WHEN q.estado = N'AUSENTE' OR q.u_efe0 < 0.03 THEN NULL
            ELSE CASE q.exp1
                   WHEN N'POSITIVA' THEN CASE WHEN q.u_efe < 0.70 THEN N'POSITIVO' WHEN q.u_efe < 0.88 THEN N'NEUTRO' WHEN q.u_efe < 0.90 THEN N'NEGATIVO' ELSE N'NO_SABE' END
                   WHEN N'NEUTRA'   THEN CASE WHEN q.u_efe < 0.20 THEN N'POSITIVO' WHEN q.u_efe < 0.75 THEN N'NEUTRO' WHEN q.u_efe < 0.85 THEN N'NEGATIVO' ELSE N'NO_SABE' END
                   WHEN N'NEGATIVA' THEN CASE WHEN q.u_efe < 0.03 THEN N'POSITIVO' WHEN q.u_efe < 0.25 THEN N'NEUTRO' WHEN q.u_efe < 0.85 THEN N'NEGATIVO' ELSE N'NO_SABE' END
                   ELSE                  CASE WHEN q.u_efe < 0.10 THEN N'POSITIVO' WHEN q.u_efe < 0.40 THEN N'NEUTRO' WHEN q.u_efe < 0.50 THEN N'NEGATIVO' ELSE N'NO_SABE' END
                 END END AS efecto1,
       CASE WHEN q.estado = N'INTERRUMPIDA'
            THEN CHOOSE(1 + CAST(q.u_mot * 6 AS int), N'Se agito y se retiro de la sala', N'Fatiga o somnolencia', N'Requirio atencion de enfermeria',
                        N'Visita familiar durante la sesion', N'Malestar fisico', N'Solicito terminar la sesion') END AS motivo,
       CASE WHEN q.estado = N'AUSENTE'
            THEN CHOOSE(1 + CAST(q.u_mot * 4 AS int), N'No asistio: consulta medica', N'No asistio: rechazo la sesion', N'No asistio: descanso indicado', N'No asistio: malestar')
            WHEN q.u_com < 0.06
            THEN CHOOSE(1 + CAST(q.u_com2 * 8 AS int), N'Se mostro inquieto al inicio', N'Canto algunas estrofas', N'Pidio otra cancion', N'Se durmio hacia el final',
                        N'Reconocio la melodia', N'Se emociono con una cancion', N'Prefirio estar sentado cerca de la ventana', N'Participo con palmas') END AS coment,
       CASE WHEN q.estado = N'AUSENTE' OR q.u_ant < 0.04 THEN 1 ELSE 0 END AS sin_punt
INTO #p2
FROM (
  SELECT z.*,
         CASE WHEN z.r = 1 AND z.tiene_obs_ok = 1 THEN 1 ELSE 0 END AS keep,
         CASE WHEN z.r = 1 AND z.tiene_obs_ok = 0 AND z.estado <> N'AUSENTE' AND z.expo1 IS NOT NULL AND z.hi >= 0.5 THEN 1 ELSE 0 END AS es_nueva,
         DATEADD(SECOND, CAST((0.33 + (z.hi - 0.33) * z.u_lat * z.u_lat) * 60 AS int), z.ini1) AS t_new
  FROM (
    SELECT a.*,
           CASE WHEN a.id_obs IS NOT NULL AND a.estado <> N'AUSENTE' AND (a.nsal IS NULL OR a.t_obs < a.nsal) THEN 1 ELSE 0 END AS tiene_obs_ok,
           (SELECT MIN(v) FROM (VALUES (8.0),
                                       (ISNULL(DATEDIFF(SECOND, a.ini1, a.fin1) / 60.0 - 0.05, 0.0)),
                                       (CASE WHEN a.nsal IS NULL THEN 99.0 ELSE DATEDIFF(SECOND, a.ini1, a.nsal) / 60.0 - 0.05 END)) t(v)) AS hi
    FROM #p1 a
  ) z
) q;
CREATE UNIQUE CLUSTERED INDEX ix_p2 ON #p2(id);

/* 4) Observaciones: eliminar las que no se conservan (clasificacion primero) */
DELETE c FROM clasificacion_observacion c JOIN #p2 p ON p.id_obs = c.id_observacion_paciente WHERE p.keep = 0;
DELETE o FROM observacion_paciente o JOIN #p2 p ON p.id_obs = o.id_observacion_paciente WHERE p.keep = 0;

/* 5) Exposiciones: ausentes, posteriores a la salida anticipada, y fin truncado */
DELETE em FROM exposicion_musical em JOIN #p2 p ON p.id = em.id_participacion_sesion
WHERE p.estado = N'AUSENTE' OR (p.estado = N'INTERRUMPIDA' AND em.fecha_hora_inicio_cancion >= p.nsal);
UPDATE em SET fecha_hora_fin_cancion = p.nsal, fecha_modificacion = @ahora
FROM exposicion_musical em JOIN #p2 p ON p.id = em.id_participacion_sesion
WHERE p.estado = N'INTERRUMPIDA' AND em.fecha_hora_fin_cancion > p.nsal;

/* 6) Observaciones nuevas */
INSERT observacion_paciente (id_participacion_sesion, id_exposicion_musical, id_observador, fecha_hora_observacion, descripcion_observacion, tipo_observacion)
SELECT p.id, p.expo1, p.resp, p.t_new, N'Muestra respuesta emocional positiva con la musica', N'RESPUESTA_EMOCIONAL' FROM #p2 p WHERE p.es_nueva = 1;
INSERT clasificacion_observacion (id_observacion_paciente, nombre_respuesta_observada, descripcion_conducta_clasificada)
SELECT o.id_observacion_paciente, CHOOSE(1 + CAST(p.u_cla * 6 AS int), N'ALEGRIA', N'MOVIMIENTO', N'CANTO', N'SONRISA', N'PARTICIPACION', N'CALMA'), N'Respuesta positiva observable'
FROM #p2 p JOIN observacion_paciente o ON o.id_participacion_sesion = p.id WHERE p.es_nueva = 1;

/* 7) Participaciones */
UPDATE ps SET
  estado_participacion = p.estado,
  motivo_interrupcion = p.motivo,
  fecha_hora_ingreso_paciente = CASE WHEN p.estado = N'AUSENTE' THEN NULL ELSE ps.fecha_hora_ingreso_paciente END,
  fecha_hora_salida_paciente = CASE p.estado WHEN N'AUSENTE' THEN NULL WHEN N'INTERRUMPIDA' THEN p.nsal ELSE ps.fecha_hora_salida_paciente END,
  experiencia_sesion = p.exp1,
  efecto_resto_dia = p.efecto1,
  estado_respuesta_positiva = p.er1,
  fecha_hora_primera_respuesta = p.t_resp,
  minutos_hasta_primera_respuesta = p.min1,
  puntaje_agitacion_antes = CASE WHEN p.sin_punt = 1 THEN NULL ELSE ps.puntaje_agitacion_antes END,
  puntaje_agitacion_despues = CASE WHEN p.sin_punt = 1 THEN NULL ELSE ps.puntaje_agitacion_despues END,
  comentarios = p.coment,
  fecha_modificacion = @ahora
FROM participacion_sesion ps JOIN #p2 p ON p.id = ps.id_participacion_sesion;

/* 8) Resultados de evaluacion */
UPDATE r SET
  estado_puntaje = x.estado,
  puntuacion_obtenida = NULL,
  forma_calculo_puntuacion = NULL,
  motivo_sin_puntuacion = CASE x.estado
     WHEN N'NO_EVALUABLE' THEN CHOOSE(1 + CAST(h2.u * 4 AS int), N'Paciente no colaboro', N'Paciente agitado durante la evaluacion', N'Paciente fatigado', N'Dificultad de comprension')
     ELSE CHOOSE(1 + CAST(h2.u * 2 AS int), N'Puntaje no transcrito en la ficha', N'Ficha no recuperada') END,
  fecha_modificacion = @ahora
FROM resultado_evaluacion r
CROSS APPLY (SELECT (CHECKSUM(r.id_resultado_evaluacion, N'res')  & 2147483647) % 100000 / 100000.0 AS u) h
CROSS APPLY (SELECT (CHECKSUM(r.id_resultado_evaluacion, N'res2') & 2147483647) % 100000 / 100000.0 AS u) h2
CROSS APPLY (SELECT CASE WHEN h.u < 0.03 THEN N'NO_EVALUABLE' WHEN h.u < 0.05 THEN N'NO_CONSTA' END AS estado) x
WHERE x.estado IS NOT NULL;

/* 9) Agitacion por turno */
UPDATE a SET
  cobertura_observacion = x.cob,
  total_episodios = CASE x.cob WHEN N'NO_OBSERVADO' THEN NULL ELSE CAST(FLOOR(a.total_episodios * 0.6) AS int) END,
  observaciones = CASE x.cob WHEN N'NO_OBSERVADO' THEN N'Turno no observado por el cuidador' ELSE N'Observacion parcial del turno' END,
  fecha_modificacion = @ahora
FROM agitacion_turno a
CROSS APPLY (SELECT (CHECKSUM(a.id_agitacion_turno, N'agi') & 2147483647) % 100000 / 100000.0 AS u) h
CROSS APPLY (SELECT CASE WHEN h.u < 0.04 THEN N'NO_OBSERVADO' WHEN h.u < 0.11 THEN N'OBSERVACION_PARCIAL' END AS cob) x
WHERE x.cob IS NOT NULL;

/* 10) Comprobaciones de consistencia (si alguna falla, se revierte todo) */
DECLARE @n int;
SELECT @n = COUNT(*) FROM participacion_sesion ps WHERE ps.estado_participacion = N'AUSENTE'
  AND (EXISTS (SELECT 1 FROM exposicion_musical em WHERE em.id_participacion_sesion = ps.id_participacion_sesion)
    OR EXISTS (SELECT 1 FROM observacion_paciente o WHERE o.id_participacion_sesion = ps.id_participacion_sesion));
IF @n > 0 THROW 50001, 'Hay participaciones ausentes con exposiciones u observaciones.', 1;

SELECT @n = COUNT(*) FROM participacion_sesion ps
WHERE (CASE WHEN ps.estado_respuesta_positiva = N'OBSERVADA' THEN 1 ELSE 0 END)
   <> (CASE WHEN EXISTS (SELECT 1 FROM observacion_paciente o WHERE o.id_participacion_sesion = ps.id_participacion_sesion) THEN 1 ELSE 0 END)
   OR (CASE WHEN ps.estado_respuesta_positiva = N'OBSERVADA' THEN 1 ELSE 0 END)
   <> (CASE WHEN ps.minutos_hasta_primera_respuesta IS NOT NULL THEN 1 ELSE 0 END);
IF @n > 0 THROW 50002, 'La respuesta OBSERVADA no coincide con la observacion y la latencia.', 1;

SELECT @n = COUNT(*) FROM observacion_paciente o
JOIN exposicion_musical em ON em.id_exposicion_musical = o.id_exposicion_musical
WHERE em.id_participacion_sesion <> o.id_participacion_sesion
   OR o.fecha_hora_observacion < em.fecha_hora_inicio_cancion OR o.fecha_hora_observacion > em.fecha_hora_fin_cancion;
IF @n > 0 THROW 50003, 'Hay observaciones fuera de su exposicion o de su participacion.', 1;

SELECT @n = COUNT(*) FROM exposicion_musical em
JOIN participacion_sesion ps ON ps.id_participacion_sesion = em.id_participacion_sesion
WHERE ps.estado_participacion = N'INTERRUMPIDA' AND em.fecha_hora_fin_cancion > ps.fecha_hora_salida_paciente;
IF @n > 0 THROW 50004, 'Hay exposiciones posteriores a la salida anticipada.', 1;

SELECT @n = COUNT(*) FROM participacion_sesion ps
JOIN observacion_paciente o ON o.id_participacion_sesion = ps.id_participacion_sesion
WHERE o.fecha_hora_observacion > ps.fecha_hora_salida_paciente;
IF @n > 0 THROW 50005, 'Hay observaciones posteriores a la salida del paciente.', 1;

COMMIT;
PRINT 'D-22 aplicado.';
SELECT estado_participacion, COUNT(*) AS n FROM participacion_sesion GROUP BY estado_participacion ORDER BY n DESC;
