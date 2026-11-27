/* ============================================================================
   Cobertura de las relaciones «Parcial» de la matriz 4.5 (KPI × dimensión):
   K2 y K3 × Música y Cuidador · K5 × Intervención · K7 × Música.
   Mide, con los datos del OLTP, cuántos registros se pueden enlazar con sesiones
   según distintas reglas de vínculo. Solo lectura.
     sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -W -s "|" -i cobertura_relaciones_parciales.sql
   ============================================================================ */
SET NOCOUNT ON;
SET DATEFIRST 7;

IF OBJECT_ID('tempdb..#ses') IS NOT NULL DROP TABLE #ses;
SELECT p.id_paciente, CAST(s.fecha_hora_inicio_sesion AS date) fecha, s.id_sesion_musical, s.id_responsable, s.tipo_actividad
INTO #ses FROM participacion_sesion p JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical WHERE p.estado_participacion<>'AUSENTE';
CREATE CLUSTERED INDEX ix_ses ON #ses(id_paciente, fecha);

/* ---------- K2 y K3 × Música y Cuidador: ventana basal → último seguimiento ---------- */
IF OBJECT_ID('tempdb..#pares') IS NOT NULL DROP TABLE #pares;
WITH c AS (SELECT e.id_paciente, r.puntuacion_obtenida p, e.momento_evaluacion m, CAST(e.fecha_hora_evaluacion AS date) f
           FROM resultado_evaluacion r JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
           JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
           WHERE i.codigo_instrumento='CMAI' AND r.estado_puntaje='VALIDO'),
     b AS (SELECT id_paciente, f fb FROM c WHERE m='INICIAL'),
     l AS (SELECT id_paciente, f fl, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY f DESC) rn FROM c WHERE m='SEGUIMIENTO')
SELECT b.id_paciente, b.fb, l.fl INTO #pares FROM b JOIN l ON l.id_paciente=b.id_paciente AND l.rn=1;

SELECT 'K2/K3 pares con par válido' corte, COUNT(*) n FROM #pares;
SELECT 'K2/K3 ventana basal→seguimiento: pares con al menos 1 sesión' corte, COUNT(*) pares, SUM(x.hay) con_sesion, SUM(x.hay)*100.0/COUNT(*) pct
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=p.id_paciente AND s.fecha BETWEEN p.fb AND p.fl) THEN 1 ELSE 0 END hay FROM #pares p) x;
-- Cuidador: ¿hay un responsable claramente dominante en la ventana?
IF OBJECT_ID('tempdb..#cuid') IS NOT NULL DROP TABLE #cuid;
SELECT p.id_paciente, s.id_responsable, COUNT(*) ses, SUM(COUNT(*)) OVER (PARTITION BY p.id_paciente) total, COUNT(*) OVER (PARTITION BY p.id_paciente) distintos
INTO #cuid FROM #pares p JOIN #ses s ON s.id_paciente=p.id_paciente AND s.fecha BETWEEN p.fb AND p.fl GROUP BY p.id_paciente, s.id_responsable;
SELECT 'Cuidador: responsables distintos por ventana' corte, AVG(distintos*1.0) promedio, MIN(distintos) mn, MAX(distintos) mx FROM (SELECT DISTINCT id_paciente, distintos FROM #cuid) z;
SELECT 'Cuidador: pacientes cuyo responsable principal tiene >50 % de las sesiones' corte, COUNT(*) pacientes_con_principal,
       (SELECT COUNT(DISTINCT id_paciente) FROM #cuid) pacientes FROM (SELECT id_paciente FROM #cuid GROUP BY id_paciente HAVING MAX(ses*1.0/total)>0.5) z;
-- Música: variedad de géneros dentro de la ventana (para saber si «género dominante» es claro)
SELECT 'Música: pacientes cuyo género principal tiene >50 % de las pistas de la ventana' corte, COUNT(*) pacientes_con_principal, (SELECT COUNT(*) FROM #pares) pares
FROM (SELECT t.id_paciente FROM (SELECT p.id_paciente, em.nombre_etiqueta g, COUNT(*) n, SUM(COUNT(*)) OVER (PARTITION BY p.id_paciente) tot
        FROM #pares p JOIN participacion_sesion ps ON ps.id_paciente=p.id_paciente
        JOIN sesion_musical sm ON sm.id_sesion_musical=ps.id_sesion_musical AND CAST(sm.fecha_hora_inicio_sesion AS date) BETWEEN p.fb AND p.fl
        JOIN exposicion_musical e ON e.id_participacion_sesion=ps.id_participacion_sesion
        JOIN cancion_etiqueta ce ON ce.id_cancion=e.id_cancion JOIN etiqueta_musical em ON em.id_etiqueta_musical=ce.id_etiqueta_musical AND em.tipo_etiqueta='GENERO'
        GROUP BY p.id_paciente, em.nombre_etiqueta) t GROUP BY t.id_paciente HAVING MAX(t.n*1.0/t.tot)>0.5) z;
-- Cada seguimiento trimestral (no solo basal→último): ¿tiene sesiones en los 90 días previos?
SELECT 'CMAI seguimientos: con ≥1 sesión en los 90 días previos' corte, COUNT(*) seguimientos, SUM(x.hay90) con_sesion_90d, SUM(x.hay90)*100.0/COUNT(*) pct_90d, SUM(x.hayAny) con_sesion_previa_cualquiera, SUM(x.hayAny)*100.0/COUNT(*) pct_acumulada
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=e.id_paciente AND s.fecha BETWEEN DATEADD(day,-90,CAST(e.fecha_hora_evaluacion AS date)) AND CAST(e.fecha_hora_evaluacion AS date)) THEN 1 ELSE 0 END hay90,
             CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=e.id_paciente AND s.fecha<=CAST(e.fecha_hora_evaluacion AS date)) THEN 1 ELSE 0 END hayAny
      FROM evaluacion_paciente e WHERE e.condicion_evaluada='INTERVENCION' AND e.momento_evaluacion='SEGUIMIENTO') x;

/* ---------- K5 × Intervención: cada MMSE y el último MMSE de cada paciente ---------- */
IF OBJECT_ID('tempdb..#mmse') IS NOT NULL DROP TABLE #mmse;
SELECT e.id_paciente, CAST(e.fecha_hora_evaluacion AS date) f, ROW_NUMBER() OVER (PARTITION BY e.id_paciente ORDER BY e.fecha_hora_evaluacion DESC) rn_ult
INTO #mmse FROM resultado_evaluacion r JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion WHERE i.codigo_instrumento='MMSE' AND r.estado_puntaje='VALIDO';
SELECT 'K5 todos los MMSE: sesión en los 90 días previos / sesión previa acumulada' corte, COUNT(*) mmse,
       SUM(x.hay90) con_sesion_90d, SUM(x.hay90)*100.0/COUNT(*) pct_90d, SUM(x.hayAny) con_sesion_previa, SUM(x.hayAny)*100.0/COUNT(*) pct_acumulada
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=m.id_paciente AND s.fecha BETWEEN DATEADD(day,-90,m.f) AND m.f) THEN 1 ELSE 0 END hay90,
             CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=m.id_paciente AND s.fecha<=m.f) THEN 1 ELSE 0 END hayAny FROM #mmse m) x;
SELECT 'K5 último MMSE por paciente: sesión en los 90 días previos / sesión previa acumulada' corte, COUNT(*) pacientes,
       SUM(x.hay90) con_sesion_90d, SUM(x.hay90)*100.0/COUNT(*) pct_90d, SUM(x.hayAny) con_sesion_previa, SUM(x.hayAny)*100.0/COUNT(*) pct_acumulada
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=m.id_paciente AND s.fecha BETWEEN DATEADD(day,-90,m.f) AND m.f) THEN 1 ELSE 0 END hay90,
             CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=m.id_paciente AND s.fecha<=m.f) THEN 1 ELSE 0 END hayAny FROM #mmse m WHERE m.rn_ult=1) x;

/* ---------- K7 × Música: turnos y trimestres de agitación ---------- */
SELECT 'K7 turnos con ≥1 sesión del paciente: mismo día / 7 días previos / 30 días previos / cualquier fecha previa' corte, COUNT(*) turnos,
       SUM(x.d0)*100.0/COUNT(*) pct_mismo_dia, SUM(x.d7)*100.0/COUNT(*) pct_7d, SUM(x.d30)*100.0/COUNT(*) pct_30d, SUM(x.dAny)*100.0/COUNT(*) pct_previa
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=a.id_paciente AND s.fecha=a.fecha_turno) THEN 1 ELSE 0 END d0,
             CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=a.id_paciente AND s.fecha BETWEEN DATEADD(day,-7,a.fecha_turno) AND a.fecha_turno) THEN 1 ELSE 0 END d7,
             CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=a.id_paciente AND s.fecha BETWEEN DATEADD(day,-30,a.fecha_turno) AND a.fecha_turno) THEN 1 ELSE 0 END d30,
             CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=a.id_paciente AND s.fecha<=a.fecha_turno) THEN 1 ELSE 0 END dAny
      FROM agitacion_turno a) x;
SELECT 'K7 paciente-trimestre con ≥1 sesión en el mismo trimestre' corte, COUNT(*) paciente_trimestre, SUM(x.hay) con_sesion, SUM(x.hay)*100.0/COUNT(*) pct
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=q.id_paciente AND YEAR(s.fecha)*10+DATEPART(quarter,s.fecha)=q.qk) THEN 1 ELSE 0 END hay
      FROM (SELECT DISTINCT id_paciente, YEAR(fecha_turno)*10+DATEPART(quarter,fecha_turno) qk FROM agitacion_turno WHERE total_episodios IS NOT NULL) q) x;
