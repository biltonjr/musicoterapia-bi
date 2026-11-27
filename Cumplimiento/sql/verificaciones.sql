/* ============================================================================
   Verificaciones de cumplimiento: Hoja Maestra vs OLTP BD_Musicoterapia_Alzheimer
   Solo lectura (SELECT). Ejecutar contra localhost con autenticación de Windows:
     sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -i verificaciones.sql
   Cada bloque lleva el ID del ítem del checklist (01_Checklist_Cumplimiento.md).
   ============================================================================ */
SET NOCOUNT ON;

-- [Q01] Periodo 2022-2024
SELECT 'sesion' t, MIN(fecha_hora_inicio_sesion) mn, MAX(fecha_hora_inicio_sesion) mx FROM sesion_musical
UNION ALL SELECT 'evaluacion', MIN(fecha_hora_evaluacion), MAX(fecha_hora_evaluacion) FROM evaluacion_paciente
UNION ALL SELECT 'visita', MIN(fecha_visita), MAX(fecha_visita) FROM visita_clinica
UNION ALL SELECT 'agitacion', MIN(fecha_turno), MAX(fecha_turno) FROM agitacion_turno;

-- [P01, T03] Código de paciente anonimizado: patrones de código
SELECT LEFT(codigo_paciente,4) prefijo, LEN(codigo_paciente) largo, COUNT(*) n FROM paciente GROUP BY LEFT(codigo_paciente,4), LEN(codigo_paciente);

-- [P09, D-20] Último diagnóstico por paciente y población
WITH d AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY fecha_diagnostico DESC, id_diagnostico_paciente DESC) rn FROM diagnostico_paciente)
SELECT nombre_diagnostico, estado_cognitivo, tiene_diagnostico_alzheimer, COUNT(*) n FROM d WHERE rn=1 GROUP BY nombre_diagnostico, estado_cognitivo, tiene_diagnostico_alzheimer;
SELECT r.puntuacion_obtenida cdr, COUNT(*) n FROM resultado_evaluacion r JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion WHERE i.codigo_instrumento='CDR' GROUP BY r.puntuacion_obtenida ORDER BY 1;
SELECT MIN(edad_paciente_en_visita) mn, MAX(edad_paciente_en_visita) mx, SUM(CASE WHEN edad_paciente_en_visita<60 THEN 1 ELSE 0 END) visitas_menores_60, SUM(CASE WHEN edad_paciente_en_visita IS NULL THEN 1 ELSE 0 END) nulos FROM visita_clinica;

-- [P11] Medicación: visitas sin ninguna fila de medicamento
SELECT COUNT(*) visitas_sin_medicamento FROM visita_clinica v LEFT JOIN (SELECT DISTINCT id_visita_clinica FROM medicamento_paciente_visita) m ON m.id_visita_clinica=v.id_visita_clinica WHERE m.id_visita_clinica IS NULL;

-- [S09, S12, S13] Inicio de música, latencia y estado de respuesta
SELECT estado_respuesta_positiva est, COUNT(*) n,
       SUM(CASE WHEN minutos_hasta_primera_respuesta IS NULL THEN 1 ELSE 0 END) min_null,
       SUM(CASE WHEN minutos_hasta_primera_respuesta=0 THEN 1 ELSE 0 END) min_cero,
       MIN(minutos_hasta_primera_respuesta) mn, AVG(minutos_hasta_primera_respuesta) prom, MAX(minutos_hasta_primera_respuesta) mx
FROM participacion_sesion GROUP BY estado_respuesta_positiva;
SELECT COUNT(*) n,
       SUM(CASE WHEN ABS(DATEDIFF(second, s.fecha_hora_inicio_musica, p.fecha_hora_primera_respuesta)/60.0 - p.minutos_hasta_primera_respuesta) > 0.05 THEN 1 ELSE 0 END) inconsistentes
FROM participacion_sesion p JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical WHERE p.minutos_hasta_primera_respuesta IS NOT NULL;
SELECT COUNT(*) sesiones, SUM(CASE WHEN fecha_hora_inicio_musica IS NULL THEN 1 ELSE 0 END) sin_inicio_musica, SUM(CASE WHEN id_lista_reproduccion IS NULL THEN 1 ELSE 0 END) sin_lista FROM sesion_musical;

-- [S04, S06, S07, D-22] Distribución de estados en participacion_sesion y correlación perfecta
SELECT estado_participacion, experiencia_sesion, estado_respuesta_positiva, efecto_resto_dia, COUNT(*) n
FROM participacion_sesion GROUP BY estado_participacion, experiencia_sesion, estado_respuesta_positiva, efecto_resto_dia ORDER BY n DESC;

-- [S14, S15] Puntaje breve de agitación
SELECT MIN(puntaje_agitacion_antes) mn_antes, MAX(puntaje_agitacion_antes) mx_antes, AVG(puntaje_agitacion_antes*1.0) prom_antes, AVG(puntaje_agitacion_despues*1.0) prom_despues FROM participacion_sesion;

-- [S17, S18, S16] Observaciones directas
SELECT tipo_observacion, COUNT(*) n FROM observacion_paciente GROUP BY tipo_observacion;
SELECT nombre_respuesta_observada, COUNT(*) n FROM clasificacion_observacion GROUP BY nombre_respuesta_observada;
SELECT u.cargo_operativo, COUNT(*) n FROM observacion_paciente o JOIN usuario_sistema u ON u.id_usuario_sistema=o.id_observador GROUP BY u.cargo_operativo;

-- [M03, D-24] Géneros duplicados y listas
SELECT nombre_etiqueta FROM etiqueta_musical WHERE nombre_etiqueta LIKE 'CHILDREN%' OR nombre_etiqueta LIKE 'CHANSON%' OR nombre_etiqueta LIKE 'INSTRUMENTAL%' OR nombre_etiqueta LIKE 'NATURE%';
SELECT id_lista_reproduccion, id_cancion, COUNT(*) n FROM lista_reproduccion_cancion GROUP BY id_lista_reproduccion, id_cancion HAVING COUNT(*)>1;
SELECT COUNT(*) exposiciones_fuera_de_lista FROM exposicion_musical e JOIN participacion_sesion p ON p.id_participacion_sesion=e.id_participacion_sesion JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical
WHERE NOT EXISTS (SELECT 1 FROM lista_reproduccion_cancion l WHERE l.id_lista_reproduccion=s.id_lista_reproduccion AND l.id_cancion=e.id_cancion);

-- [E03, E06, E08] Rangos por instrumento
SELECT i.codigo_instrumento inst, e.condicion_evaluada cond, e.momento_evaluacion mom, COUNT(*) n, COUNT(DISTINCT e.id_paciente) pacientes,
       MIN(r.puntuacion_obtenida) mn, MAX(r.puntuacion_obtenida) mx,
       SUM(CASE WHEN r.puntuacion_obtenida < i.puntuacion_minima_valida OR r.puntuacion_obtenida > i.puntuacion_maxima_valida THEN 1 ELSE 0 END) fuera_rango
FROM resultado_evaluacion r
JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
GROUP BY i.codigo_instrumento, e.condicion_evaluada, e.momento_evaluacion ORDER BY 1,2,3;

-- [E04, R03] Ventana de observación (CMAI/CSDD)
SELECT DATEDIFF(day, ventana_inicio_fecha, ventana_fin_fecha) dif_dias, COUNT(*) n FROM evaluacion_paciente WHERE ventana_inicio_fecha IS NOT NULL GROUP BY DATEDIFF(day, ventana_inicio_fecha, ventana_fin_fecha);

-- [E20, E21, E22, R04] Periodicidad entre evaluaciones consecutivas
WITH x AS (
  SELECT e.id_paciente, i.codigo_instrumento inst, e.fecha_hora_evaluacion f,
         LAG(e.fecha_hora_evaluacion) OVER (PARTITION BY e.id_paciente, i.codigo_instrumento ORDER BY e.fecha_hora_evaluacion) fa
  FROM resultado_evaluacion r
  JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
  JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
  WHERE i.codigo_instrumento IN ('MMSE','CMAI','CSDD'))
SELECT inst, MIN(DATEDIFF(day,fa,f)) mn, AVG(DATEDIFF(day,fa,f)) prom, MAX(DATEDIFF(day,fa,f)) mx,
       SUM(CASE WHEN DATEDIFF(day,fa,f) BETWEEN 75 AND 105 THEN 1 ELSE 0 END) en_75_105, COUNT(*) n
FROM x WHERE fa IS NOT NULL GROUP BY inst;

-- [E19, D11] Duplicados por (evaluación, instrumento)
SELECT COUNT(*) grupos_duplicados FROM (SELECT id_evaluacion_paciente, id_instrumento_evaluacion FROM resultado_evaluacion GROUP BY id_evaluacion_paciente, id_instrumento_evaluacion HAVING COUNT(*)>1) d;

-- [E24] Columnas de vínculo evaluación-sesión sin poblar
SELECT SUM(CASE WHEN id_participacion_sesion IS NOT NULL THEN 1 ELSE 0 END) con_participacion, SUM(CASE WHEN id_exposicion_musical IS NOT NULL THEN 1 ELSE 0 END) con_exposicion FROM evaluacion_paciente;

-- [G03, G04, G07, G08] Agitación por turno
SELECT cobertura_observacion, tipo_turno, COUNT(*) n, SUM(CASE WHEN total_episodios IS NULL THEN 1 ELSE 0 END) total_null, SUM(CASE WHEN total_episodios=0 THEN 1 ELSE 0 END) con_cero, MAX(total_episodios) mx FROM agitacion_turno GROUP BY cobertura_observacion, tipo_turno;
SELECT MIN(c) mn, MAX(c) mx FROM (SELECT id_paciente, COUNT(*) c FROM agitacion_turno GROUP BY id_paciente) x;
SELECT nq, COUNT(*) pacientes FROM (SELECT id_paciente, COUNT(DISTINCT CONCAT(YEAR(fecha_turno),'-',DATEPART(quarter,fecha_turno))) nq FROM agitacion_turno GROUP BY id_paciente) x GROUP BY nq ORDER BY nq;

-- [A02, A04, A05, D-16] Vigencia vs sesiones; dosis semanal
SELECT MIN(DATEDIFF(day, fecha_ingreso_programa, fecha_salida_programa)) mn_prog, AVG(DATEDIFF(day, fecha_ingreso_programa, fecha_salida_programa)) prom_prog, MAX(DATEDIFF(day, fecha_ingreso_programa, fecha_salida_programa)) mx_prog, MIN(fecha_salida_programa) salida_mn, MAX(fecha_salida_programa) salida_mx FROM paciente;
SELECT estado_seguimiento, COUNT(*) n FROM paciente GROUP BY estado_seguimiento;
SELECT MIN(d) mn_dias, AVG(d) prom_dias, MAX(d) mx_dias, MIN(c) mn_sesiones, MAX(c) mx_sesiones
FROM (SELECT p.id_paciente, DATEDIFF(day, MIN(s.fecha_hora_inicio_sesion), MAX(s.fecha_hora_inicio_sesion)) d, COUNT(*) c FROM participacion_sesion p JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical GROUP BY p.id_paciente) x;
SELECT (SELECT COUNT(*) FROM paciente WHERE fecha_ingreso_programa<='2023-07-30' AND (fecha_salida_programa IS NULL OR fecha_salida_programa>='2023-07-24')) en_programa_sem_2023_07_24,
       (SELECT COUNT(DISTINCT p.id_paciente) FROM participacion_sesion p JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical WHERE s.fecha_hora_inicio_sesion>='2023-07-24' AND s.fecha_hora_inicio_sesion<'2023-07-31') con_sesion_esa_semana;
WITH w AS (
  SELECT p.id_paciente, DATEPART(iso_week, s.fecha_hora_inicio_sesion) sem,
         YEAR(DATEADD(day, 26 - DATEPART(iso_week, s.fecha_hora_inicio_sesion), s.fecha_hora_inicio_sesion)) anio_iso,
         COUNT(*) ses, SUM(DATEDIFF(minute, ISNULL(p.fecha_hora_ingreso_paciente, s.fecha_hora_inicio_sesion), ISNULL(p.fecha_hora_salida_paciente, s.fecha_hora_fin_sesion))) mins
  FROM participacion_sesion p JOIN sesion_musical s ON s.id_sesion_musical=p.id_sesion_musical
  WHERE p.estado_participacion<>'AUSENTE'
  GROUP BY p.id_paciente, DATEPART(iso_week, s.fecha_hora_inicio_sesion), YEAR(DATEADD(day, 26 - DATEPART(iso_week, s.fecha_hora_inicio_sesion), s.fecha_hora_inicio_sesion)))
SELECT COUNT(*) paciente_semana_con_sesion, SUM(CASE WHEN ses>2 AND mins>=30 THEN 1 ELSE 0 END) cumplen, 100.0*SUM(CASE WHEN ses>2 AND mins>=30 THEN 1 ELSE 0 END)/COUNT(*) pct FROM w;

-- [K01] K1 de prueba
SELECT SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END) positivas,
       SUM(CASE WHEN experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') THEN 1 ELSE 0 END) denominador,
       100.0*SUM(CASE WHEN experiencia_sesion='POSITIVA' THEN 1 ELSE 0 END)/SUM(CASE WHEN experiencia_sesion IN ('POSITIVA','NEUTRA','NEGATIVA') THEN 1 ELSE 0 END) k1_pct,
       SUM(CASE WHEN experiencia_sesion='NO_SABE' THEN 1 ELSE 0 END) excluidos_no_sabe
FROM participacion_sesion;

-- [K02] K2 de prueba: último seguimiento vs basal por paciente
WITH c AS (SELECT e.id_paciente, r.puntuacion_obtenida p, e.momento_evaluacion m, e.fecha_hora_evaluacion f
           FROM resultado_evaluacion r JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
           JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
           WHERE i.codigo_instrumento='CMAI' AND r.estado_puntaje='VALIDO'),
     b AS (SELECT id_paciente, p pb FROM c WHERE m='INICIAL'),
     l AS (SELECT id_paciente, p pl, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY f DESC) rn FROM c WHERE m='SEGUIMIENTO')
SELECT COUNT(*) pares, AVG(b.pb-l.pl) reduccion_prom, 100.0*SUM(CASE WHEN b.pb-l.pl>=6 THEN 1 ELSE 0 END)/COUNT(*) pct_respondedores
FROM b JOIN l ON l.id_paciente=b.id_paciente AND l.rn=1;

-- [K03] K3 de prueba (CSDD, cruce del corte 10)
WITH c AS (SELECT e.id_paciente, r.puntuacion_obtenida p, e.momento_evaluacion m, e.fecha_hora_evaluacion f
           FROM resultado_evaluacion r JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
           JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
           WHERE i.codigo_instrumento='CSDD' AND r.estado_puntaje='VALIDO'),
     b AS (SELECT id_paciente, p pb FROM c WHERE m='INICIAL'),
     l AS (SELECT id_paciente, p pl, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY f DESC) rn FROM c WHERE m='SEGUIMIENTO')
SELECT COUNT(*) pares, AVG(b.pb-l.pl) reduccion_prom, SUM(CASE WHEN b.pb>10 THEN 1 ELSE 0 END) basal_mayor_10, SUM(CASE WHEN b.pb>10 AND l.pl<=10 THEN 1 ELSE 0 END) cruzan
FROM b JOIN l ON l.id_paciente=b.id_paciente AND l.rn=1;

-- [K05] K5 de prueba (MMSE)
WITH m AS (SELECT e.id_paciente, r.puntuacion_obtenida p, e.fecha_hora_evaluacion f,
                  ROW_NUMBER() OVER (PARTITION BY e.id_paciente ORDER BY e.fecha_hora_evaluacion DESC) rn_ult,
                  ROW_NUMBER() OVER (PARTITION BY e.id_paciente ORDER BY e.fecha_hora_evaluacion ASC) rn_pri,
                  COUNT(*) OVER (PARTITION BY e.id_paciente) n
           FROM resultado_evaluacion r JOIN evaluacion_paciente e ON e.id_evaluacion_paciente=r.id_evaluacion_paciente
           JOIN instrumento_evaluacion i ON i.id_instrumento_evaluacion=r.id_instrumento_evaluacion
           WHERE i.codigo_instrumento='MMSE' AND r.estado_puntaje='VALIDO')
SELECT (SELECT AVG(p) FROM m WHERE rn_ult=1) prom_ultimo, (SELECT COUNT(*) FROM m WHERE rn_ult=1) pacientes,
       (SELECT AVG(u.p - pr.p) FROM m u JOIN m pr ON pr.id_paciente=u.id_paciente AND pr.rn_pri=1 WHERE u.rn_ult=1 AND u.n>=2 AND u.f<>pr.f) variacion;

-- [K06] K6 de prueba
SELECT AVG(minutos_hasta_primera_respuesta) minutos_prom,
       SUM(CASE WHEN estado_respuesta_positiva='SIN_RESPUESTA' THEN 1 ELSE 0 END) sin_respuesta,
       100.0*SUM(CASE WHEN estado_respuesta_positiva='SIN_RESPUESTA' THEN 1 ELSE 0 END)/SUM(CASE WHEN estado_respuesta_positiva IN ('SIN_RESPUESTA','OBSERVADA') THEN 1 ELSE 0 END) pct_sin_respuesta
FROM participacion_sesion;

-- [K07] K7 de prueba: tasa del primer trimestre menos tasa del último trimestre por paciente
WITH q AS (SELECT id_paciente, YEAR(fecha_turno)*10+DATEPART(quarter,fecha_turno) qk, COUNT(*) turnos, SUM(total_episodios) epi
           FROM agitacion_turno WHERE total_episodios IS NOT NULL AND cobertura_observacion='OBSERVADO'
           GROUP BY id_paciente, YEAR(fecha_turno)*10+DATEPART(quarter,fecha_turno)),
     r AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY qk ASC) a, ROW_NUMBER() OVER (PARTITION BY id_paciente ORDER BY qk DESC) d FROM q)
SELECT COUNT(*) pacientes_con_ambos_trimestres, AVG(i.epi*1.0/i.turnos - f.epi*1.0/f.turnos) diferencia_prom
FROM r i JOIN r f ON f.id_paciente=i.id_paciente AND f.d=1 WHERE i.a=1 AND i.qk<>f.qk;

-- [Q02, D-19] Centros
SELECT COUNT(DISTINCT id_centro_atencion) centros_con_visitas, (SELECT COUNT(*) FROM centro_atencion) centros_catalogo FROM visita_clinica;

-- [D-17, D-18, D-21] Elementos no previstos
SELECT COUNT(*) filas_perfil_genetico FROM perfil_genetico_paciente;
SELECT escenario, COUNT(*) n FROM paciente GROUP BY escenario;
SELECT nombre_sintoma, COUNT(*) n FROM sintoma_visita GROUP BY nombre_sintoma;

-- [T04, T05, T06, T07] Roles y permisos
SELECT r.codigo_rol, p.codigo_permiso FROM rol_permiso rp JOIN rol_sistema r ON r.id_rol_sistema=rp.id_rol_sistema JOIN permiso p ON p.id_permiso=rp.id_permiso ORDER BY 1,2;

-- [D-23] Columnas FK sin índice que las encabece
SELECT t.name tabla, c.name columna FROM sys.foreign_key_columns fkc
JOIN sys.tables t ON t.object_id=fkc.parent_object_id
JOIN sys.columns c ON c.object_id=fkc.parent_object_id AND c.column_id=fkc.parent_column_id
WHERE NOT EXISTS (SELECT 1 FROM sys.index_columns ic WHERE ic.object_id=fkc.parent_object_id AND ic.column_id=fkc.parent_column_id AND ic.key_ordinal=1)
ORDER BY 1,2;
