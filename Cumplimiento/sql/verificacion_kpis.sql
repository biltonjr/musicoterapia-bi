/* ============================================================================
   Verificación de que los 7 KPI de la hoja maestra (4.3) se obtienen del OLTP,
   con los cortes por dimensión de la matriz 4.5.
   Solo lectura. Ejecutar:
     sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -W -s "|" -i verificacion_kpis.sql
   ============================================================================ */
SET NOCOUNT ON;
SET DATEFIRST 7; -- la semana se ancla en lunes con DATEPART(weekday); se fija para que no dependa del idioma de la sesión

/* ---------- Tablas auxiliares temporales (no tocan el esquema) ---------- */
IF OBJECT_ID('tempdb..#pares') IS NOT NULL DROP TABLE #pares;
-- Par basal / último seguimiento por paciente e instrumento (CMAI, CSDD)
WITH c AS (SELECT e.id_paciente, i.codigo_instrumento inst, r.puntuacion_obtenida p, e.momento_evaluacion m, CAST(e.fecha_hora_evaluacion AS date) f
           FROM resultado_evaluacion r
           JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
           JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
           WHERE i.codigo_instrumento IN ('CMAI','CSDD') AND r.estado_puntaje='VALIDO'),
     b AS (SELECT id_paciente, inst, p pb, f fb FROM c WHERE m='INICIAL'),
     l AS (SELECT id_paciente, inst, p pl, f fl, ROW_NUMBER() OVER (PARTITION BY id_paciente, inst ORDER BY f DESC) rn FROM c WHERE m='SEGUIMIENTO')
SELECT b.id_paciente, b.inst, b.pb, l.pl, b.fb, l.fl INTO #pares FROM b JOIN l ON l.id_paciente=b.id_paciente AND l.inst=b.inst AND l.rn=1;

IF OBJECT_ID('tempdb..#ses') IS NOT NULL DROP TABLE #ses;
-- Participaciones realizadas (no ausentes) con su sesión
SELECT p.id_participacion_sesion, p.id_paciente, s.id_sesion_musical, CAST(s.fecha_hora_inicio_sesion AS date) fecha,
       s.tipo_actividad, s.modalidad_sesion, s.id_responsable, s.id_lista_reproduccion,
       COALESCE(DATEDIFF(second, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion), ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)), 0) segundos,
       COALESCE(DATEDIFF(second, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion), ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion)), 0) / 60.0 minutos,
       p.experiencia_sesion, p.estado_respuesta_positiva, p.minutos_hasta_primera_respuesta
INTO #ses FROM participacion_sesion p JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical WHERE p.estado_participacion<>'AUSENTE';
CREATE CLUSTERED INDEX ix_ses ON #ses(id_paciente, fecha);

/* ======================= K1 · Tasa de respuesta emocional positiva ======================= */
PRINT '--- K1 global y cortes';
SELECT 'K1 global' corte, COUNT(*) denom, 100.0*SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct FROM #ses WHERE experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA');
SELECT 'Paciente: sexo' corte, pa.sexo valor, COUNT(*) denom, 100.0*SUM(CASE WHEN s.experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct FROM #ses s JOIN paciente pa ON pa.id_paciente=s.id_paciente WHERE s.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY pa.sexo;
SELECT 'Tiempo: año-trimestre' corte, CONCAT(YEAR(fecha),'-T',DATEPART(quarter,fecha)) valor, COUNT(*) denom, 100.0*SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct FROM #ses WHERE experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY YEAR(fecha), DATEPART(quarter,fecha) ORDER BY 2;
SELECT 'Intervención: actividad' corte, tipo_actividad valor, COUNT(*) denom, 100.0*SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct FROM #ses WHERE experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY tipo_actividad;
SELECT 'Intervención: modalidad' corte, modalidad_sesion valor, COUNT(*) denom, 100.0*SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct FROM #ses WHERE experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY modalidad_sesion;
SELECT 'Cuidador: cargo' corte, u.cargo_operativo valor, COUNT(*) denom, 100.0*SUM(CASE WHEN s.experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct FROM #ses s JOIN usuario_sistema u ON u.id_usuario_sistema=s.id_responsable WHERE s.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY u.cargo_operativo;
SELECT TOP 5 'Música: género (participaciones con ese género)' corte, em.nombre_etiqueta valor, COUNT(DISTINCT s.id_participacion_sesion) denom,
       100.0*COUNT(DISTINCT CASE WHEN s.experiencia_sesion='POSITIVA' THEN s.id_participacion_sesion END)/COUNT(DISTINCT s.id_participacion_sesion) k1_pct
FROM #ses s JOIN exposicion_musical e ON e.id_participacion_sesion=s.id_participacion_sesion
JOIN cancion_etiqueta ce ON ce.id_cancion=e.id_cancion JOIN etiqueta_musical em ON em.id_etiqueta_musical=ce.id_etiqueta_musical AND em.tipo_etiqueta='GENERO'
WHERE s.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY em.nombre_etiqueta ORDER BY 3 DESC;
SELECT TOP 5 'Música: lista de reproducción' corte, lr.nombre_lista_reproduccion valor, COUNT(*) denom, 100.0*SUM(CASE WHEN s.experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) k1_pct
FROM #ses s JOIN lista_reproduccion lr ON lr.id_lista_reproduccion=s.id_lista_reproduccion WHERE s.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY lr.nombre_lista_reproduccion ORDER BY 3 DESC;
SELECT 'Música: época (década de publicación, por participación)' corte, (c.anio_publicacion/10)*10 valor, COUNT(DISTINCT s.id_participacion_sesion) denom
FROM #ses s JOIN exposicion_musical e ON e.id_participacion_sesion=s.id_participacion_sesion JOIN cancion c ON c.id_cancion=e.id_cancion WHERE s.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') GROUP BY (c.anio_publicacion/10)*10 ORDER BY 2;

/* ======================= K2 · Reducción promedio de agitación (CMAI) ======================= */
PRINT '--- K2';
SELECT 'K2 global' corte, COUNT(*) pares, AVG(pb-pl) reduccion_prom, 100.0*SUM(CASE WHEN pb-pl>=6 THEN 1 ELSE 0 END)/COUNT(*) pct_respondedores FROM #pares WHERE inst='CMAI';
-- Vínculo evaluación ↔ historial de sesiones (dimensiones Música, Intervención y Cuidador «Parcial»)
SELECT 'K2 vínculo con sesiones en el periodo basal→seguimiento' corte, COUNT(*) pares,
       SUM(CASE WHEN x.ses>0 THEN 1 ELSE 0 END) con_sesiones, SUM(CASE WHEN x.ses>=3 THEN 1 ELSE 0 END) con_3_o_mas, SUM(CASE WHEN x.resp>0 THEN 1 ELSE 0 END) con_responsable,
       AVG(x.ses*1.0) ses_prom, AVG(x.min_total*1.0) minutos_prom
FROM #pares p CROSS APPLY (SELECT COUNT(*) ses, COUNT(DISTINCT s.id_responsable) resp, SUM(s.minutos) min_total FROM #ses s WHERE s.id_paciente=p.id_paciente AND s.fecha>=p.fb AND s.fecha<=p.fl) x WHERE p.inst='CMAI';
SELECT 'K2 por cantidad de sesiones recibidas (dosis)' corte, CASE WHEN x.ses=0 THEN '0' WHEN x.ses<=5 THEN '1-5' WHEN x.ses<=10 THEN '6-10' ELSE '11+' END valor, COUNT(*) pares, AVG(p.pb-p.pl) reduccion_prom
FROM #pares p CROSS APPLY (SELECT COUNT(*) ses FROM #ses s WHERE s.id_paciente=p.id_paciente AND s.fecha>=p.fb AND s.fecha<=p.fl) x WHERE p.inst='CMAI'
GROUP BY CASE WHEN x.ses=0 THEN '0' WHEN x.ses<=5 THEN '1-5' WHEN x.ses<=10 THEN '6-10' ELSE '11+' END ORDER BY 2;
SELECT 'K2 por actividad predominante en el periodo' corte, y.tipo_actividad valor, COUNT(*) pares, AVG(p.pb-p.pl) reduccion_prom
FROM #pares p CROSS APPLY (SELECT TOP 1 s.tipo_actividad FROM #ses s WHERE s.id_paciente=p.id_paciente AND s.fecha>=p.fb AND s.fecha<=p.fl GROUP BY s.tipo_actividad ORDER BY COUNT(*) DESC) y WHERE p.inst='CMAI' GROUP BY y.tipo_actividad;
SELECT 'K2 por año del seguimiento (Tiempo)' corte, YEAR(fl) valor, COUNT(*) pares, AVG(pb-pl) reduccion_prom FROM #pares WHERE inst='CMAI' GROUP BY YEAR(fl) ORDER BY 2;
SELECT 'K2 por sexo (Paciente)' corte, pa.sexo valor, COUNT(*) pares, AVG(p.pb-p.pl) reduccion_prom FROM #pares p JOIN paciente pa ON pa.id_paciente=p.id_paciente WHERE p.inst='CMAI' GROUP BY pa.sexo;
-- CMAI por grupo de conductas: no existe columna ni tabla de subpuntajes
SELECT 'K2 por grupo de conductas' corte, COUNT(*) columnas_de_subpuntaje_en_el_OLTP FROM sys.columns c JOIN sys.tables t ON t.object_id=c.object_id WHERE c.name LIKE '%grupo%' OR c.name LIKE '%subescala%' OR c.name LIKE '%dominio%';

/* ======================= K3 · Reducción promedio de síntomas depresivos (CSDD) ======================= */
PRINT '--- K3';
SELECT 'K3 global' corte, COUNT(*) pares, AVG(pb-pl) reduccion_prom, SUM(CASE WHEN pb>10 THEN 1 ELSE 0 END) basal_mayor_10, SUM(CASE WHEN pb>10 AND pl<=10 THEN 1 ELSE 0 END) cruzan, 100.0*SUM(CASE WHEN pb>10 AND pl<=10 THEN 1 ELSE 0 END)/NULLIF(SUM(CASE WHEN pb>10 THEN 1 ELSE 0 END),0) pct_cruce FROM #pares WHERE inst='CSDD';
SELECT 'K3: mismas fechas basal/seguimiento que el CMAI' corte, COUNT(*) pares_con_mismas_fechas FROM #pares a JOIN #pares b ON b.id_paciente=a.id_paciente AND b.inst='CSDD' AND b.fb=a.fb AND b.fl=a.fl WHERE a.inst='CMAI';
SELECT 'K3 por año del seguimiento (Tiempo)' corte, YEAR(fl) valor, COUNT(*) pares, AVG(pb-pl) reduccion_prom FROM #pares WHERE inst='CSDD' GROUP BY YEAR(fl) ORDER BY 2;

/* ======================= K4 · Tasa de adherencia a la intervención (definición adoptada: opción C) =======================
   «En intervención» en una semana = semana ISO comprendida entre la semana de la primera sesión y la de la última sesión del paciente.
   Dosis = al menos 3 sesiones y >=1800 segundos (30 minutos efectivos) acumulados en la semana.
   Intervención y Cuidador de una semana sin sesión = los de la sesión más reciente del paciente. */
PRINT '--- K4 (opción C)';
IF OBJECT_ID('tempdb..#sem') IS NOT NULL DROP TABLE #sem;
SELECT id_paciente, DATEADD(day, -(DATEPART(weekday, fecha)+5)%7, fecha) lunes, COUNT(*) ses, SUM(segundos) segs
INTO #sem FROM #ses GROUP BY id_paciente, DATEADD(day, -(DATEPART(weekday, fecha)+5)%7, fecha);
IF OBJECT_ID('tempdb..#k4') IS NOT NULL DROP TABLE #k4;
WITH lim AS (SELECT id_paciente, MIN(lunes) mn, MAX(lunes) mx FROM #sem GROUP BY id_paciente),
     n AS (SELECT TOP (160) ROW_NUMBER() OVER (ORDER BY (SELECT 1))-1 k FROM sys.all_objects),
     c AS (SELECT l.id_paciente, DATEADD(week, n.k, l.mn) lunes FROM lim l JOIN n ON DATEADD(week, n.k, l.mn) <= l.mx)
SELECT c.id_paciente, c.lunes, ISNULL(s.ses,0) ses, ISNULL(s.segs,0) segs,
       CASE WHEN ISNULL(s.ses,0)>=3 AND ISNULL(s.segs,0)>=1800 THEN 1 ELSE 0 END cumple
INTO #k4 FROM c LEFT JOIN #sem s ON s.id_paciente=c.id_paciente AND s.lunes=c.lunes;
CREATE CLUSTERED INDEX ix_k4 ON #k4(id_paciente, lunes);

SELECT 'K4 global (opción C)' corte, COUNT(*) paciente_semana_en_intervencion, SUM(cumple) cumplen, 100.0*SUM(cumple)/COUNT(*) k4_pct,
       SUM(CASE WHEN ses=0 THEN 1 ELSE 0 END) semanas_sin_sesion FROM #k4;
SELECT 'K4 semanal: semana del 2023-07-24' corte, COUNT(*) pacientes_en_intervencion, SUM(cumple) cumplen, 100.0*SUM(cumple)/COUNT(*) k4_pct FROM #k4 WHERE lunes='2023-07-24';
SELECT 'K4 por año-trimestre (Tiempo)' corte, CONCAT(YEAR(lunes),'-T',DATEPART(quarter,lunes)) valor, COUNT(*) paciente_semana, 100.0*SUM(cumple)/COUNT(*) k4_pct FROM #k4 GROUP BY YEAR(lunes), DATEPART(quarter,lunes) ORDER BY 2;
SELECT 'K4 por sexo (Paciente)' corte, pa.sexo valor, COUNT(*) paciente_semana, 100.0*SUM(k.cumple)/COUNT(*) k4_pct FROM #k4 k JOIN paciente pa ON pa.id_paciente=k.id_paciente GROUP BY pa.sexo;
IF OBJECT_ID('tempdb..#k4a') IS NOT NULL DROP TABLE #k4a;
SELECT k.id_paciente, k.lunes, k.ses, k.cumple, x.tipo_actividad, x.modalidad_sesion, x.id_responsable
INTO #k4a FROM #k4 k OUTER APPLY (SELECT TOP 1 s.tipo_actividad, s.modalidad_sesion, s.id_responsable FROM #ses s WHERE s.id_paciente=k.id_paciente AND s.fecha<DATEADD(day,7,k.lunes) ORDER BY s.fecha DESC, s.id_sesion_musical DESC) x;
SELECT 'K4: semanas sin actividad/responsable asignable por la sesión más reciente' corte, SUM(CASE WHEN tipo_actividad IS NULL THEN 1 ELSE 0 END) sin_asignar, COUNT(*) paciente_semana FROM #k4a;
SELECT 'K4 por actividad de la sesión más reciente (Intervención)' corte, tipo_actividad valor, COUNT(*) paciente_semana, 100.0*SUM(cumple)/COUNT(*) k4_pct FROM #k4a GROUP BY tipo_actividad;
SELECT 'K4 por modalidad de la sesión más reciente (Intervención)' corte, modalidad_sesion valor, COUNT(*) paciente_semana, 100.0*SUM(cumple)/COUNT(*) k4_pct FROM #k4a GROUP BY modalidad_sesion;
SELECT 'K4 por cargo del responsable de la sesión más reciente (Cuidador)' corte, u.cargo_operativo valor, COUNT(*) paciente_semana, 100.0*SUM(a.cumple)/COUNT(*) k4_pct FROM #k4a a JOIN usuario_sistema u ON u.id_usuario_sistema=a.id_responsable GROUP BY u.cargo_operativo;
-- Referencia: los otros denominadores que se descartaron
SELECT 'K4 denominador B (descartado): solo semanas con sesión' corte, COUNT(*) paciente_semana, SUM(CASE WHEN ses>=3 AND segs>=1800 THEN 1 ELSE 0 END) cumplen, 100.0*SUM(CASE WHEN ses>=3 AND segs>=1800 THEN 1 ELSE 0 END)/COUNT(*) k4_pct FROM #sem;

/* ======================= K5 · Puntaje cognitivo promedio (MMSE) ======================= */
PRINT '--- K5';
IF OBJECT_ID('tempdb..#mmse') IS NOT NULL DROP TABLE #mmse;
SELECT e.id_paciente, r.puntuacion_obtenida p, CAST(e.fecha_hora_evaluacion AS date) f,
       ROW_NUMBER() OVER (PARTITION BY e.id_paciente ORDER BY e.fecha_hora_evaluacion DESC) rn_ult,
       ROW_NUMBER() OVER (PARTITION BY e.id_paciente ORDER BY e.fecha_hora_evaluacion ASC) rn_pri,
       COUNT(*) OVER (PARTITION BY e.id_paciente) n
INTO #mmse FROM resultado_evaluacion r JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion WHERE i.codigo_instrumento='MMSE' AND r.estado_puntaje='VALIDO';
SELECT 'K5 global' corte, COUNT(*) pacientes, AVG(p) promedio_ultimo FROM #mmse WHERE rn_ult=1;
SELECT 'K5 variación (último − primero, dos evaluaciones distintas)' corte, COUNT(*) pacientes, AVG(u.p-pr.p) variacion FROM #mmse u JOIN #mmse pr ON pr.id_paciente=u.id_paciente AND pr.rn_pri=1 WHERE u.rn_ult=1 AND u.n>=2 AND u.f<>pr.f;
SELECT 'K5 por sexo (Paciente)' corte, pa.sexo valor, COUNT(*) pacientes, AVG(m.p) promedio_ultimo FROM #mmse m JOIN paciente pa ON pa.id_paciente=m.id_paciente WHERE m.rn_ult=1 GROUP BY pa.sexo;
SELECT 'K5 por etapa (último estado cognitivo, Paciente)' corte, d.estado_cognitivo valor, COUNT(*) pacientes, AVG(m.p) promedio_ultimo
FROM #mmse m CROSS APPLY (SELECT TOP 1 estado_cognitivo FROM diagnostico_paciente dp WHERE dp.id_paciente=m.id_paciente ORDER BY fecha_diagnostico DESC, id_diagnostico_paciente DESC) d WHERE m.rn_ult=1 GROUP BY d.estado_cognitivo;
SELECT 'K5 por año del último MMSE (Tiempo)' corte, YEAR(f) valor, COUNT(*) pacientes, AVG(p) promedio_ultimo FROM #mmse WHERE rn_ult=1 GROUP BY YEAR(f) ORDER BY 2;
SELECT 'K5 pacientes sin ningún MMSE válido' corte, COUNT(*) pacientes FROM paciente p WHERE NOT EXISTS (SELECT 1 FROM #mmse m WHERE m.id_paciente=p.id_paciente);

/* ======================= K6 · Tiempo promedio de respuesta emocional ======================= */
PRINT '--- K6';
SELECT 'K6 global' corte, AVG(minutos_hasta_primera_respuesta) minutos_prom, COUNT(minutos_hasta_primera_respuesta) con_latencia,
       100.0*SUM(CASE WHEN estado_respuesta_positiva='SIN_RESPUESTA' THEN 1 ELSE 0 END)/SUM(CASE WHEN estado_respuesta_positiva IN ('SIN_RESPUESTA','OBSERVADA') THEN 1 ELSE 0 END) pct_sin_respuesta FROM #ses;
SELECT 'K6 por actividad (Intervención)' corte, tipo_actividad valor, AVG(minutos_hasta_primera_respuesta) minutos_prom, COUNT(minutos_hasta_primera_respuesta) con_latencia FROM #ses GROUP BY tipo_actividad;
SELECT 'K6 por cargo del responsable (Cuidador)' corte, u.cargo_operativo valor, AVG(s.minutos_hasta_primera_respuesta) minutos_prom, COUNT(s.minutos_hasta_primera_respuesta) con_latencia FROM #ses s JOIN usuario_sistema u ON u.id_usuario_sistema=s.id_responsable GROUP BY u.cargo_operativo;
SELECT TOP 5 'K6 por género (Música)' corte, em.nombre_etiqueta valor, AVG(s.minutos_hasta_primera_respuesta) minutos_prom, COUNT(DISTINCT s.id_participacion_sesion) participaciones
FROM #ses s JOIN exposicion_musical e ON e.id_participacion_sesion=s.id_participacion_sesion JOIN cancion_etiqueta ce ON ce.id_cancion=e.id_cancion JOIN etiqueta_musical em ON em.id_etiqueta_musical=ce.id_etiqueta_musical AND em.tipo_etiqueta='GENERO'
WHERE s.minutos_hasta_primera_respuesta IS NOT NULL GROUP BY em.nombre_etiqueta ORDER BY 4 DESC;
SELECT 'K6 por año (Tiempo)' corte, YEAR(fecha) valor, AVG(minutos_hasta_primera_respuesta) minutos_prom FROM #ses GROUP BY YEAR(fecha) ORDER BY 2;

/* ======================= K7 · Reducción promedio de episodios de agitación ======================= */
PRINT '--- K7';
IF OBJECT_ID('tempdb..#q') IS NOT NULL DROP TABLE #q;
SELECT id_paciente, YEAR(fecha_turno)*10+DATEPART(quarter,fecha_turno) qk, MIN(fecha_turno) f_ini, MAX(fecha_turno) f_fin, COUNT(*) turnos, SUM(total_episodios) epi
INTO #q FROM agitacion_turno WHERE total_episodios IS NOT NULL AND cobertura_observacion='OBSERVADO' GROUP BY id_paciente, YEAR(fecha_turno)*10+DATEPART(quarter,fecha_turno);
IF OBJECT_ID('tempdb..#k7') IS NOT NULL DROP TABLE #k7;
WITH r AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY qk ASC) a, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY qk DESC) d FROM #q)
SELECT i.id_paciente, i.qk qk_ini, f.qk qk_fin, i.epi*1.0/i.turnos tasa_ini, f.epi*1.0/f.turnos tasa_fin, i.f_ini, f.f_fin INTO #k7 FROM r i JOIN r f ON f.id_paciente=i.id_paciente AND f.d=1 WHERE i.a=1 AND i.qk<>f.qk;
SELECT 'K7 global' corte, COUNT(*) pacientes, AVG(tasa_ini-tasa_fin) diferencia_prom FROM #k7;
SELECT 'K7 por sexo (Paciente)' corte, pa.sexo valor, COUNT(*) pacientes, AVG(k.tasa_ini-k.tasa_fin) diferencia_prom FROM #k7 k JOIN paciente pa ON pa.id_paciente=k.id_paciente GROUP BY pa.sexo;
SELECT 'K7 por tipo de turno (Tiempo/turno)' corte, a.tipo_turno valor, COUNT(*) turnos, AVG(a.total_episodios*1.0) episodios_por_turno FROM agitacion_turno a WHERE a.total_episodios IS NOT NULL AND a.cobertura_observacion='OBSERVADO' GROUP BY a.tipo_turno;
SELECT 'K7 por cargo del responsable (Cuidador)' corte, u.cargo_operativo valor, COUNT(*) turnos, AVG(a.total_episodios*1.0) episodios_por_turno FROM agitacion_turno a JOIN usuario_sistema u ON u.id_usuario_sistema=a.id_responsable WHERE a.total_episodios IS NOT NULL AND a.cobertura_observacion='OBSERVADO' GROUP BY u.cargo_operativo;
-- Vínculo trimestre ↔ exposición documentada (Música/Intervención «Parcial»)
SELECT 'K7 vínculo con sesiones en el trimestre' corte, COUNT(*) paciente_trimestre, SUM(x.hay) con_sesion_documentada
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=q.id_paciente AND s.fecha BETWEEN q.f_ini AND q.f_fin) THEN 1 ELSE 0 END hay FROM #q q) x;
SELECT 'K7 turnos con sesión del mismo paciente el mismo día' corte, COUNT(*) turnos, SUM(x.hay) con_sesion_ese_dia
FROM (SELECT CASE WHEN EXISTS (SELECT 1 FROM #ses s WHERE s.id_paciente=a.id_paciente AND s.fecha=a.fecha_turno) THEN 1 ELSE 0 END hay FROM agitacion_turno a) x;
SELECT 'K7 cobertura de los turnos' corte, cobertura_observacion valor, COUNT(*) turnos FROM agitacion_turno GROUP BY cobertura_observacion;

/* ======================= D-20 · Criterios de inclusión (hoja maestra 4.1) =======================
   Incluido = (1) diagnóstico de Alzheimer registrado en alguna visita, (2) primer CDR válido entre 0,5 y 2 y (3) edad ≥ 60 años en la primera visita.
   Sin CDR válido el paciente no cumple (no se puede verificar la gravedad). */
PRINT '--- D-20';
IF OBJECT_ID('tempdb..#pob') IS NOT NULL DROP TABLE #pob;
SELECT p.id_paciente, p.escenario, a.alz, c.cdr, v.edad1,
       CASE WHEN a.alz=1 AND c.cdr BETWEEN 0.5 AND 2 AND v.edad1>=60 THEN 1 ELSE 0 END cumple
INTO #pob FROM paciente p
CROSS APPLY (SELECT CASE WHEN EXISTS (SELECT 1 FROM diagnostico_paciente d WHERE d.id_paciente=p.id_paciente AND d.tiene_diagnostico_alzheimer=1) THEN 1 ELSE 0 END alz) a
OUTER APPLY (SELECT TOP 1 r.puntuacion_obtenida cdr FROM resultado_evaluacion r JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
             JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
             WHERE e.id_paciente=p.id_paciente AND i.codigo_instrumento='CDR' AND r.estado_puntaje='VALIDO' ORDER BY e.fecha_hora_evaluacion, e.id_evaluacion_paciente) c
OUTER APPLY (SELECT TOP 1 vc.edad_paciente_en_visita edad1 FROM visita_clinica vc WHERE vc.id_paciente=p.id_paciente ORDER BY vc.numero_visita) v;
SELECT 'D-20 población' corte, COUNT(*) pacientes, SUM(alz) con_alzheimer, SUM(CASE WHEN cdr IS NULL THEN 1 ELSE 0 END) sin_cdr_valido,
       SUM(CASE WHEN cdr=0 THEN 1 ELSE 0 END) cdr_0, SUM(CASE WHEN cdr=3 THEN 1 ELSE 0 END) cdr_3, SUM(CASE WHEN edad1<60 THEN 1 ELSE 0 END) edad_menor_60, SUM(cumple) incluidos FROM #pob;
SELECT 'D-20 por escenario' corte, escenario, COUNT(*) pacientes, SUM(cumple) incluidos FROM #pob GROUP BY escenario;
-- KPI con todos los pacientes y solo con los incluidos
SELECT 'K1' kpi, 'todos' poblacion, 100.0*SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*) valor, COUNT(*) base FROM #ses WHERE experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA')
UNION ALL SELECT 'K1','incluidos', 100.0*SUM(CASE WHEN s.experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/COUNT(*), COUNT(*) FROM #ses s JOIN #pob b ON b.id_paciente=s.id_paciente AND b.cumple=1 WHERE s.experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA')
UNION ALL SELECT 'K2','todos', AVG(pb-pl), COUNT(*) FROM #pares WHERE inst='CMAI'
UNION ALL SELECT 'K2','incluidos', AVG(p.pb-p.pl), COUNT(*) FROM #pares p JOIN #pob b ON b.id_paciente=p.id_paciente AND b.cumple=1 WHERE p.inst='CMAI'
UNION ALL SELECT 'K3','todos', AVG(pb-pl), COUNT(*) FROM #pares WHERE inst='CSDD'
UNION ALL SELECT 'K3','incluidos', AVG(p.pb-p.pl), COUNT(*) FROM #pares p JOIN #pob b ON b.id_paciente=p.id_paciente AND b.cumple=1 WHERE p.inst='CSDD'
UNION ALL SELECT 'K4','todos', 100.0*SUM(cumple)/COUNT(*), COUNT(*) FROM #k4
UNION ALL SELECT 'K4','incluidos', 100.0*SUM(k.cumple)/COUNT(*), COUNT(*) FROM #k4 k JOIN #pob b ON b.id_paciente=k.id_paciente AND b.cumple=1
UNION ALL SELECT 'K5','todos', AVG(p), COUNT(*) FROM #mmse WHERE rn_ult=1
UNION ALL SELECT 'K5','incluidos', AVG(m.p), COUNT(*) FROM #mmse m JOIN #pob b ON b.id_paciente=m.id_paciente AND b.cumple=1 WHERE m.rn_ult=1
UNION ALL SELECT 'K6','todos', AVG(minutos_hasta_primera_respuesta), COUNT(minutos_hasta_primera_respuesta) FROM #ses
UNION ALL SELECT 'K6','incluidos', AVG(s.minutos_hasta_primera_respuesta), COUNT(s.minutos_hasta_primera_respuesta) FROM #ses s JOIN #pob b ON b.id_paciente=s.id_paciente AND b.cumple=1
UNION ALL SELECT 'K7','todos', AVG(tasa_ini-tasa_fin), COUNT(*) FROM #k7
UNION ALL SELECT 'K7','incluidos', AVG(k.tasa_ini-k.tasa_fin), COUNT(*) FROM #k7 k JOIN #pob b ON b.id_paciente=k.id_paciente AND b.cumple=1;
