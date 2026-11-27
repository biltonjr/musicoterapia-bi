# Checklist de cumplimiento: Hoja Maestra vs OLTP `BD_Musicoterapia_Alzheimer`

**Autoridad:** `BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md` (HOJA MAESTRA). Todo lo que ella diga manda; lo que el OLTP haga distinto se reporta, no se corrige.
**Alcance de la revisión:** solo el OLTP (formularios FR01–FR08, reglas de captura, campos fuente de los KPI y de las dimensiones). Datamart, ETL, medidas, dimensiones, reportes RP01–RP04 y visualización (secciones V–VII) **no se esperan en el OLTP** y se marcan ➖.
**Fecha de revisión:** 2026-11-26. Solo lectura sobre el OLTP; no se modificó nada.

**Leyenda:** ☑ Cumple · ◐ Cumple parcialmente · ☐ No cumple · ➖ Fuera del alcance del OLTP.
Detalle campo por campo en `02_Comparacion_HojaMaestra_vs_OLTP.md`; decisiones que necesito de ti en `03_Discrepancias_Pendientes_de_Decision.md`; cifras de respaldo en `04_Evidencia_Datos.md`.

---

## 1. Datos del paciente · FR01 (4.2.1)

| ID | Requisito de la hoja maestra | Cumple | Evidencia en el OLTP |
|---|---|---|---|
| P01 | Código de paciente anonimizado, sin nombre ni documento | ☑ | `paciente.codigo_paciente` (UNIQUE, NOT NULL; `NACC######` / `SYN#####`). La tabla no tiene columnas de nombre ni documento. |
| P02 | Edad | ☑ | `visita_clinica.edad_paciente_en_visita` decimal(5,2), una edad por visita (36 de 108 738 visitas en NULL; 5 pacientes sin ninguna edad). |
| P03 | Sexo | ☑ | `paciente.sexo` (FEMENINO 12 402 · MASCULINO 10 242 · NO_ESPECIFICADO 7). Sin CHECK de valores. |
| P04 | Diagnóstico registrado | ☑ | `diagnostico_paciente.nombre_diagnostico`, una fila por visita (108 738). |
| P05 | Código CIE-10 | ☐ | No existe columna. Solo hay nombre (`Enfermedad de Alzheimer`, `Deterioro cognitivo`). |
| P06 | Etapa o gravedad: CDR | ☑ | Instrumento `CDR` (0–3) en `instrumento_evaluacion`; resultados en `resultado_evaluacion` (22 651 basales). |
| P07 | Etapa o gravedad: puntaje MMSE | ☑ | Instrumento `MMSE` (0–30). |
| P08 | Etapa o gravedad: BIMS | ☐ | No hay instrumento `BIMS` ni columna equivalente. |
| P09 | FR01 «Etapa registrada» Leve / Moderada / Otra / No consta + fuente o evaluación | ◐ | `diagnostico_paciente.estado_cognitivo` solo admite `DETERIORO_LEVE` / `DEMENCIA`; no coincide con las categorías del formulario ni guarda la fuente. |
| P10 | Nivel educativo (categorías) | ◐ | `visita_clinica.anios_educacion_completados` (años 0–30; 279 NULL). Es numérico, no categórico. |
| P11 | Medicación: antipsicóticos / antidepresivos / ansiolíticos (sí o no por tipo; «ninguna» / «no consta») | ◐ | `medicamento_paciente_visita` + `medicamento.nombre_medicamento` (1 107 fármacos). No hay clase terapéutica, y «ninguna» no se distingue de «no consta» (3 090 visitas sin fila). |
| P12 | Enfermedades previas | ☐ | No existe tabla ni columna (`sintoma_visita` registra síntomas actuales, no antecedentes). |
| P13 | Tabaquismo | ☐ | No existe. |
| P14 | Habilidad musical autorreferida (Gold-MSI) | ☐ | No existe columna ni instrumento. |
| P15 | Historia musical: lugar de nacimiento, dónde vivió de adolescente y de joven, instrumento o coro | ☐ | No existe. |
| P16 | Géneros, artistas y canciones preferidos; música que prefiere evitar; fuente de las preferencias | ☐ | No existe tabla de preferencias. El permiso `REGISTRAR_FR01_PREF` existe (rol TERAPEUTA) pero no hay dónde registrar. |
| P17 | FR01: fecha de registro y código del responsable | ◐ | `paciente.fecha_ingreso_programa` + `paciente.id_usuario_registro`. No hay fecha/hora de captura del formulario. |
| P18 | FR01: observaciones | ☐ | No existe. |
| P19 | FR01 se actualiza cuando cambian preferencias o información clínica | ◐ | Diagnóstico, edad y educación se versionan por visita; las preferencias no existen (P16). |

## 2. Música y estímulo · FR02 (4.2.2)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| M01 | Título y álbum | ☑ | `cancion.titulo_cancion`, `cancion.nombre_album` (378 canciones, todas con álbum). |
| M02 | Artista | ☑ | `artista_musical` + `cancion_artista` (N:M; las 378 canciones tienen artista). |
| M03 | Género | ☑ | `etiqueta_musical` (tipo `GENERO`) + `cancion_etiqueta`; 378/378 con género. El catálogo tiene variantes duplicadas (p. ej. `CHILDREN'S`, `CHILDREN`S`, `CHILDREN'S MUSIC`). |
| M04 | Época de la música (década o periodo) | ☑ | `cancion.anio_publicacion` (1950–2004); la década se deriva. |
| M05 | Duración y número de reproducciones | ☑ | Derivables de `exposicion_musical` (inicio y fin de cada reproducción; `COUNT` por canción). No hay duración nominal de la pista en `cancion`. |
| M06 | Pista o lista utilizada, ligada a sesión y paciente | ☑ | `exposicion_musical(id_participacion_sesion, id_cancion, orden_reproduccion)`; lista en `sesion_musical.id_lista_reproduccion` + `lista_reproduccion_cancion`. |
| M07 | Mismo código de sesión y de paciente que FR03 | ☑ | FK `exposicion_musical → participacion_sesion → sesion_musical / paciente`. |
| M08 | Fecha y responsable de la sesión | ☑ | `sesion_musical.fecha_hora_inicio_sesion`, `id_responsable`. |
| M09 | Tiempo de pista y de sesión por separado | ☑ | `exposicion_musical` (pista) vs `sesion_musical` (sesión). |
| M10 | Tipo de actividad: escucha / canto / estimulación sensorial / otra o combinada | ◐ | `sesion_musical.tipo_actividad` con `ESCUCHA` 100 179 · `CANTO` 58 870 · `ESTIMULACION_SENSORIAL` 27 753. Sin CHECK; no existe «otra o combinada» ni el texto que la acompaña. |
| M11 | «Uso de música»: pista identificada / lista identificada / música sin detalle / sesión sin música | ◐ | Pista y lista sí. «Sin detalle» y «sin música» no se pueden registrar: las 186 802 sesiones tienen lista e inicio de música. |

## 3. Diario de sesión · FR03 (4.2.3, 4.2.6)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| S01 | Código de sesión (común en sesión grupal) y código de paciente que distingue cada registro | ☑ | `sesion_musical.codigo_sesion` UNIQUE; `participacion_sesion` UNIQUE(`id_sesion_musical`,`id_paciente`). |
| S02 | Cuidador responsable | ☑ | `sesion_musical.id_responsable` → `usuario_sistema` (cuidador, enfermero o terapeuta). |
| S03 | Fecha, hora de inicio y de fin | ☑ | `sesion_musical.fecha_hora_inicio_sesion/fin_sesion` (CHECK fin ≥ inicio) y `participacion_sesion.fecha_hora_ingreso/salida_paciente`. |
| S04 | Asistencia (asistió / no asistió) | ☑ | `participacion_sesion.estado_participacion` CHECK `COMPLETA` / `INTERRUMPIDA` / `AUSENTE`. Los datos son 100 % `COMPLETA`. |
| S05 | Modalidad individual / grupal | ☑ | `sesion_musical.modalidad_sesion` CHECK. |
| S06 | Experiencia durante la sesión (negativa, neutra, positiva, no sabe) | ☑ | `participacion_sesion.experiencia_sesion` CHECK. |
| S07 | Efecto durante el resto del día (negativo, neutro, positivo, no sabe), separado de la sesión | ☑ | `participacion_sesion.efecto_resto_dia` CHECK. |
| S08 | Comentarios | ☑ | `participacion_sesion.comentarios` nvarchar(500) (todos NULL en los datos). |
| S09 | Hora de inicio de la música, distinta de la hora de inicio de la sesión | ☑ | `sesion_musical.fecha_hora_inicio_musica` con CHECK de que cae dentro de la sesión. Está a nivel sesión, no de participante. |
| S10 | Marcas «Sin música» y «Hora no registrada» | ☐ | No existen; `NULL` no distingue ambos casos. |
| S11 | Primera respuesta positiva: observada / sin respuesta observada / no se observó | ☑ | `participacion_sesion.estado_respuesta_positiva` CHECK `OBSERVADA` / `SIN_RESPUESTA` / `NO_OBSERVADA`. |
| S12 | Hora de la primera respuesta y minutos desde el inicio de la música | ☑ | `fecha_hora_primera_respuesta` y `minutos_hasta_primera_respuesta` decimal(6,2), CHECK ≥ 0. 159 908 de 159 908 coinciden con la diferencia de horas. |
| S13 | Regla: «sin respuesta» no es cero; cero = respuesta inmediata | ☑ | En datos: `SIN_RESPUESTA` y `NO_OBSERVADA` tienen minutos NULL (0 ceros). No hay CHECK que lo imponga. |
| S14 | Puntaje breve de agitación antes y después: total 0–16 | ☑ | `puntaje_agitacion_antes/despues` tinyint con CHECK 0–16. |
| S15 | Puntaje breve: cuatro grupos (vocalización, motora, agresividad, resistencia al cuidado), 0–4 cada uno | ◐ | Solo se guarda el total; los cuatro grupos no existen. |
| S16 | Tipo de respuesta observada (sonrisa, canto, movimiento, calma) | ☑ | `observacion_paciente` + `clasificacion_observacion.nombre_respuesta_observada` (`SONRISA`, `CANTO`, `MOVIMIENTO`, `CALMA`, `ALEGRIA`, `PARTICIPACION`). Sin catálogo ni CHECK. |
| S17 | Observación directa en intervalos de hasta 5 min, con y sin música: OERS, ABMI (14 conductas), MPES | ☐ | `observacion_paciente.tipo_observacion` solo vale `RESPUESTA_EMOCIONAL` (159 908, todas con música). No hay OERS, ABMI, MPES, intervalos ni observaciones sin música. |
| S18 | Observador entrenado | ◐ | `observacion_paciente.id_observador` → `usuario_sistema` (terapeuta, enfermero o cuidador); no hay rol ni marca de «entrenado». |
| S19 | Registro complementario de cumplimiento del protocolo | ☐ | Sin campo (solo `motivo_interrupcion`, nunca usado). La hoja maestra no define el contenido; ver discrepancia D-09. |

## 4. Control semanal de adherencia · FR04 (K4)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| A01 | Ficha semanal por paciente: programa, semana ISO y fechas, responsable | ☐ | No existe tabla para FR04. |
| A02 | Vigencia en la semana: en intervención / fuera de intervención | ◐ | Solo `paciente.fecha_ingreso/salida_programa` (22 651 pacientes con salida entre 2024-12-15 y 2024-12-31, `estado_seguimiento` 100 % `ACTIVO`). Las sesiones ocupan ~7,5 meses por paciente, así que la vigencia no coincide con la intervención real. |
| A03 | Cobertura del registro: completa / insuficiente / cero sesiones confirmado | ☐ | No existe. |
| A04 | Sesiones realizadas y minutos acumulados por semana | ☑ | Derivables de `participacion_sesion` + `sesion_musical` (1 a 3 sesiones por paciente-semana). |
| A05 | Dosis: más de 2 sesiones y ≥30 min acumulados | ☑ | Calculable: 68 527 de 113 255 paciente-semanas con sesión cumplen (60,5 %). |
| A06 | Clasificación semanal: cumple / no cumple / indeterminada | ◐ | No se almacena. «Cumple» y «no cumple» se derivan; «indeterminada» no (falta A03). |
| A07 | Programa (campo de FR04 y de la Figura 2) | ☐ | No existe columna de programa. |

## 5. Evaluaciones periódicas · FR05 CMAI, FR06 CSDD, FR07 MMSE (4.2.4)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| E01 | Fecha de evaluación y evaluador | ☑ | `evaluacion_paciente.fecha_hora_evaluacion`, `id_evaluador` (100 % `EVALUADOR_CLINICO`). |
| E02 | Etapa de evaluación: inicial / seguimiento | ☑ | `evaluacion_paciente.momento_evaluacion` CHECK. |
| E03 | CMAI: 29 ítems, total 29–203 | ☑ | `instrumento_evaluacion` CMAI mín. 29, máx. 203; datos 34–85, 0 fuera de rango. |
| E04 | CMAI: ventana de observación de una semana | ◐ | `ventana_inicio_fecha` / `ventana_fin_fecha` (90 604 evaluaciones CMAI/CSDD). Fin − inicio = 7 días, es decir 8 días calendario inclusivos. |
| E05 | CMAI total y por grupo de conductas (KPI 2) | ☐ | Solo se guarda el total. |
| E06 | CSDD: total 0–38 (corte >10) | ☑ | CSDD mín. 0, máx. 38; datos 0–19, 0 fuera de rango. |
| E07 | CSDD: informante y periodo evaluado | ◐ | El periodo existe (`ventana_*`); el código de informante no. |
| E08 | MMSE: 0–30 | ☑ | MMSE mín. 0, máx. 30; datos 0–30. |
| E09 | GDS (opcional) | ☑ | Instrumento `GDS` 0–15. |
| E10 | NPI-Q (12 dominios; gravedad 0–36; malestar 0–60) | ☐ | No existe. |
| E11 | PAS (4 grupos 0–4; total 0–16) | ☐ | No existe. |
| E12 | Conducta agresiva del MDS (4 ítems 0–3) | ☐ | No existe. |
| E13 | QoL-AD (13–52) | ☐ | No existe. |
| E14 | MADRS y escala de Lawton (opcionales) | ☐ | No existen. |
| E15 | Estado del puntaje: válido / no evaluable / no consta | ☑ | `resultado_evaluacion.estado_puntaje` CHECK. Datos 100 % `VALIDO`; no hay regla que ate el estado a la presencia del puntaje. |
| E16 | Instrumento y versión o idioma | ◐ | El instrumento está en `instrumento_evaluacion`; la versión o el idioma no se registran. |
| E17 | Código del formulario aplicado | ☐ | No existe. |
| E18 | Observaciones de la ficha | ☐ | No existe en `evaluacion_paciente` ni en `resultado_evaluacion`. |
| E19 | Un puntaje por paciente, instrumento y evaluación | ◐ | Sin UNIQUE(`id_evaluacion_paciente`,`id_instrumento_evaluacion`). Hoy hay 0 duplicados. |
| E20 | CMAI cada 3 meses | ☑ | 67 953 de 67 953 intervalos son exactamente 90 días. |
| E21 | CSDD cada 3 meses | ☑ | 67 953 de 67 953 intervalos son exactamente 90 días. |
| E22 | MMSE cada 3 meses | ☐ | Intervalos de 5 a 1 084 días (media 177); solo 8 351 de 59 377 (14 %) caen entre 75 y 105 días. Se aplica en visitas clínicas irregulares. |
| E23 | Par válido basal-seguimiento por paciente (K2, K3) | ☑ | 22 651 pacientes con par CMAI y 22 651 con par CSDD. |
| E24 | Vínculo evaluación ↔ exposición musical (dimensión Música «Parcial») | ◐ | `evaluacion_paciente.id_participacion_sesion` e `id_exposicion_musical` existen pero tienen 0 filas pobladas; el vínculo solo es posible por paciente y fecha. |
| E25 | Vínculo evaluación ↔ cuidador por asignación y rol en el periodo | ☐ | No existe tabla de asignación cuidador-paciente. |

## 6. Agitación por turno · FR08 (K7)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| G01 | Paciente, responsable, fecha y turno | ☑ | `agitacion_turno.id_paciente/id_responsable/fecha_turno/tipo_turno` (CHECK `MANANA` / `TARDE` / `NOCHE`). |
| G02 | Horario del turno (inicio y fin) | ☑ | `hora_inicio_turno`, `hora_fin_turno` (el turno noche termina a las 23:59). |
| G03 | Cobertura: observado / parcial / no observado | ☑ | `cobertura_observacion` CHECK. Datos 100 % `OBSERVADO`. |
| G04 | Total de episodios: 0 si se observó sin episodios, vacío si no se observó | ☑ | `total_episodios` NULL permitido, CHECK ≥ 0 (50 109 ceros, 0 nulos, máximo 5). |
| G05 | Detalle por episodio: inicio, fin o cese, descripción breve (hasta 6) | ☐ | No existe tabla de episodios; solo el total. |
| G06 | Observaciones | ☑ | `agitacion_turno.observaciones` nvarchar(500). |
| G07 | Una ficha por paciente y turno | ☑ | UNIQUE(`id_paciente`,`fecha_turno`,`tipo_turno`). |
| G08 | Comparar trimestre inicial con el último comparable (K7) | ☑ | 22 651 pacientes con al menos dos trimestres (20 turnos por paciente en 189 días). |
| G09 | Vínculo del turno con la intervención o la música (dimensiones «Parcial») | ◐ | Sin FK; solo derivable por paciente y fecha. |

## 7. Reglas de captura (4.2.7)

| ID | Regla | Cumple | Evidencia |
|---|---|---|---|
| R01 | Agregar «hora de inicio de la música» y «minutos hasta la primera respuesta positiva» | ☑ | S09, S12. |
| R02 | Agregar conteo de episodios por turno y puntaje breve antes y después | ◐ | Episodios sí (G04). El puntaje breve solo guarda el total (S15). |
| R03 | Usar la ventana de 1 semana en el CMAI | ◐ | Ventana registrada, pero de 8 días inclusivos (E04). |
| R04 | Aplicar MMSE, CMAI y CSDD cada 3 meses | ◐ | CMAI y CSDD sí; MMSE no (E22). |
| R05 | Puntajes en fichas de transcripción y registro breve de sesión como complemento | ☑ | `resultado_evaluacion` guarda el puntaje total; `participacion_sesion` guarda el registro breve. |

## 8. Campos fuente de los KPI (4.3) · el cálculo se hace en el datamart

| ID | KPI | Cumple | Evidencia (valor de prueba calculado sobre el OLTP, solo para verificar que el dato alcanza) |
|---|---|---|---|
| K01 | K1 Tasa de respuesta emocional positiva | ☑ | `experiencia_sesion`; 159 908 / 265 346 = 60,3 %; 9 666 «no sabe» excluidos. |
| K02 | K2 Reducción promedio de agitación (CMAI) | ◐ | CMAI total y fechas sí; reducción 6,78 puntos y 44,9 % de respondedores (22 651 pares). Falta CMAI por grupo (E05) y la dosis depende de FR04 (A01). |
| K03 | K3 Reducción promedio de síntomas depresivos (CSDD) | ☑ | Reducción 4,81 puntos; cruzan el corte 11 531 de 22 651 (50,9 %). |
| K04 | K4 Tasa de adherencia a la intervención | ◐ | Sesiones, horas y minutos sí (A04, A05). Sin FR04 no hay denominador «pacientes en intervención esa semana» (A02, A03). |
| K05 | K5 Puntaje cognitivo promedio (MMSE) | ☑ | Promedio del último MMSE 20,0 (18 570 pacientes); variación −1,22 en quienes tienen dos evaluaciones. |
| K06 | K6 Tiempo promedio de respuesta emocional | ☑ | 2,76 min (159 908 con latencia); 26,5 % sin respuesta (57 768). |
| K07 | K7 Reducción promedio de episodios de agitación | ☑ | Diferencia promedio de tasas 1,33 episodios por turno (22 651 pacientes). |

## 9. Atributos fuente de dimensiones y granos (4.5, 4.6)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| D01 | Tiempo: fecha, semana ISO, mes, trimestre, año | ☑ | Derivables de las fechas de sesión, evaluación y turno. La dimensión en sí va en el datamart ➖. |
| D02 | Paciente: edad, sexo, etapa, diagnóstico, medicación | ◐ | Edad, sexo y diagnóstico sí; etapa (P09) y medicación (P11) parciales. |
| D03 | Música: género, época, artista, pista o lista | ☑ | M02–M06. |
| D04 | Intervención: actividad y modalidad | ☑ | `tipo_actividad`, `modalidad_sesion` (M10 con la salvedad de «otra o combinada»). |
| D05 | Intervención: programa (Figura 2) | ☐ | No existe (A07). |
| D06 | Cuidador: rol, observador, responsable | ☑ | `usuario_sistema.cargo_operativo` más `id_responsable`, `id_observador`, `id_evaluador`. |
| D07 | Cuidador: «asignado» (Figuras 2 y 3) | ☐ | No existe asignación (E25). |
| D08 | Turno: tipo de turno (Figura 4) | ☑ | `agitacion_turno.tipo_turno`. |
| D09 | Grano Sesiones: una participación de un paciente en una sesión | ☑ | `participacion_sesion` (275 012 filas, UNIQUE sesión-paciente). |
| D10 | Grano Adherencia: un paciente inscrito por semana elegible | ◐ | Derivable de sesiones; la semana elegible requiere FR04 (A01–A03). |
| D11 | Grano Evaluaciones: un puntaje por paciente, instrumento y evaluación | ☑ | `resultado_evaluacion` (530 141 filas); ver E19 por la falta de UNIQUE. |
| D12 | Grano Agitación por turno: un paciente por turno observado | ☑ | `agitacion_turno` (453 020 filas, UNIQUE). |

## 10. Trazabilidad, roles y privacidad (4.2 «Quién registra», 4.7)

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| T01 | El código de paciente vincula los registros de todas las fichas | ☑ | `paciente.id_paciente` es FK en visita, diagnóstico, participación, evaluación, agitación y genética. |
| T02 | El código de sesión relaciona el diario con la música utilizada | ☑ | `participacion_sesion` ↔ `exposicion_musical`. |
| T03 | Identificación seudonimizada | ☑ | Sin nombre ni documento; `comentarios` y `observaciones` sin texto cargado. |
| T04 | Cada ficha identifica su fuente y conserva la trazabilidad del registro | ◐ | Hay responsable (`id_usuario_registro`, `id_responsable`, `id_evaluador`, `id_observador`). No hay fecha/hora de captura ni de modificación ni la ficha de origen (FRxx). |
| T05 | «Quién registra» por ficha (Administración, Personal clínico, Terapeuta, Cuidador, Evaluador) | ☑ | Roles `DIRECTOR`, `CLINICO_EVALUADOR`, `TERAPEUTA`, `CUIDADOR_ENFERMERO` con 16 permisos FRxx/RPxx coherentes con la hoja maestra. |
| T06 | Cada permiso de registro tiene datos que lo respalden | ☐ | `REGISTRAR_FR01_PREF` y `REGISTRAR_FR04` no tienen tabla (P16, A01). |
| T07 | Acceso a los reportes RP01–RP04 por rol | ☑ | Permisos `VER_RP01`–`VER_RP04` asignados a roles. |

## 11. Alcance declarado en el título y el resumen

| ID | Requisito | Cumple | Evidencia |
|---|---|---|---|
| Q01 | Periodo 2022–2024 | ☑ | Datos entre 2022-01-05 y 2024-12-31 en sesiones, evaluaciones, visitas y turnos. |
| Q02 | «Un centro geriátrico» | ☐ | `centro_atencion` tiene 36 centros y los 36 tienen visitas. |
| Q03 | Adultos mayores con Alzheimer leve a moderado | ◐ | 900 pacientes tienen «Deterioro cognitivo» sin Alzheimer como último diagnóstico; 3 910 evaluaciones CDR = 3 (grave); 2 772 visitas con edad <60 (mínimo 40). |

## 12. Fuera del alcance del OLTP (no se evalúan)

| ID | Elemento | Estado |
|---|---|---|
| X01 | Datamart, tablas de hechos y dimensiones (sección V) | ➖ En base aparte |
| X02 | Medidas calculadas de los KPI y reportes RP01–RP04 (4.4, 4.8) | ➖ En datamart / aplicación |
| X03 | ETL (sección V) | ➖ Por construir |
| X04 | Aplicación y visualización (sección VI), resultados (VII) | ➖ Por construir |

---

## Resumen de resultados

Los conteos se calculan sobre las tablas de este archivo (secciones 1 a 11).

| Sección | Ítems | ☑ Cumple | ◐ Parcial | ☐ No cumple |
|---|---:|---:|---:|---:|
| 1. Paciente · FR01 | 19 | 6 | 5 | 8 |
| 2. Música · FR02 | 11 | 9 | 2 | 0 |
| 3. Diario de sesión · FR03 | 19 | 14 | 2 | 3 |
| 4. Adherencia · FR04 | 7 | 2 | 2 | 3 |
| 5. Evaluaciones · FR05–FR07 | 25 | 10 | 5 | 10 |
| 6. Agitación por turno · FR08 | 9 | 7 | 1 | 1 |
| 7. Reglas de captura | 5 | 2 | 3 | 0 |
| 8. Campos fuente de KPI | 7 | 5 | 2 | 0 |
| 9. Dimensiones y granos | 12 | 8 | 2 | 2 |
| 10. Trazabilidad y roles | 7 | 5 | 1 | 1 |
| 11. Alcance | 3 | 1 | 1 | 1 |
| **Total** | **124** | **69 (55,6 %)** | **26 (21,0 %)** | **29 (23,4 %)** |

**Conclusión:** el OLTP **no cumple por completo** la hoja maestra. Lo que sí cumple: FR02, FR03 (núcleo), FR08 (núcleo), los campos fuente de K1, K3, K5, K6 y K7, los granos de sesión, evaluación y turno, y las reglas de privacidad. Lo que falta o es parcial se concentra en FR01 (perfil y preferencias musicales), FR04 (control semanal), las escalas adicionales de 4.2.4, el detalle de FR05–FR08 y la periodicidad trimestral del MMSE. Hay además contenido del OLTP que la hoja maestra no prevé (genética APOE, escenarios sintéticos, 36 centros). Las decisiones que necesito están en `03_Discrepancias_Pendientes_de_Decision.md`.
