# Cambios en la hoja maestra por la adaptación al OLTP

**Fecha:** 2026-11-26 · **Archivo modificado:** `BASE_Informe_Inteligencia_de_Negocios_Alzheimer/BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md` · **OLTP:** `BD_Musicoterapia_Alzheimer` (sin ningún cambio).

## Decisión que originó los cambios

Hasta la revisión de cumplimiento (`Cumplimiento/`), la hoja maestra mandaba y el OLTP debía ajustarse a ella. El 2026-11-26 se invirtió la prioridad para los formularios: **prevalece lo que dicta el OLTP**, la base no se toca y los formularios de la hoja maestra se adaptan a ella. Antes de adaptar se verificó que los KPI se obtienen con la base actual ([`Verificacion_KPIs_OLTP.md`](Verificacion_KPIs_OLTP.md)).

Regla aplicada a cada campo de un formulario: **si el OLTP tiene una columna para él, se registra; si no la tiene, se retira.** Lo que el OLTP guarda y el formulario no pedía, se agrega.

## Qué se cambió en el documento

| Ubicación | Cambio |
|---|---|
| Sección 4.2 (inicio) | Nota de adaptación: las tablas 4.2.1–4.2.7 conservan los requerimientos de origen; donde difieren de los formularios, prevalecen los de 4.7. |
| Sección 4.7 (inicio) | Nota «Adaptación al OLTP» y nota «Pendiente de decisión (sin modificar)». |
| Sección 4.7, tabla de fichas | Filas FR01, FR02, FR03, FR07 y FR08 reescritas. Frase final: «conserva la trazabilidad del registro» pasa a «identifica al responsable que la registra». |
| FR01, FR02, FR03, FR05, FR06, FR07, FR08 | Formularios adaptados; cada uno lleva su nota «Adaptado al OLTP». |
| FR04, KPI 4, RP03, Figura 2, 4.5 (fila K4), 4.6 (grano Adherencia) | **Sin cambios**, a la espera de decisión (ver al final). |

## Cambios por formulario

### FR01 «Perfil y preferencias musicales» → «Perfil clínico y de visita»

| Se retira (el OLTP no lo almacena) | Se agrega (el OLTP lo almacena) | Columna del OLTP |
|---|---|---|
| Código CIE-10 | Centro de atención | `visita_clinica.id_centro_atencion` |
| BIMS | Estado civil | `visita_clinica.estado_civil` |
| Enfermedades previas | Tipo de residencia | `visita_clinica.tipo_residencia` |
| Tabaquismo | Años de educación completados (reemplaza «educación» por categorías) | `visita_clinica.anios_educacion_completados` |
| Gold-MSI | Estado cognitivo: deterioro leve / demencia (reemplaza «etapa: leve, moderada, otra, no consta») | `diagnostico_paciente.estado_cognitivo` |
| Fuente de las preferencias | Diagnóstico de Alzheimer sí/no y papel (principal, contribuyente), fecha del diagnóstico | `diagnostico_paciente.tiene_diagnostico_alzheimer`, `papel_alzheimer_en_diagnostico`, `fecha_diagnostico` |
| Antecedentes musicales (lugar de nacimiento, dónde vivió, instrumento o coro) | Síntomas de la visita: agitación, apatía, ansiedad y depresión con severidad | `sintoma_visita` |
| Géneros, artistas y canciones preferidos | Medicación por visita (lista de fármacos del catálogo; sin clase terapéutica) | `medicamento_paciente_visita`, `medicamento` |
| Música que prefiere evitar | Perfil genético: código de genotipo APOE y cantidad de alelos e4 | `perfil_genetico_paciente` |
| Observaciones | Fecha de salida del programa; número de visita | `paciente.fecha_salida_programa`, `visita_clinica.numero_visita` |

La sección A (paciente) se registra una vez; las B a F, en cada visita. El título cambia porque el formulario ya no recoge preferencias musicales.

### FR02 «Música utilizada en la sesión»

| Se retira | Se agrega / cambia | Columna del OLTP |
|---|---|---|
| «Uso de música»: pista identificada, lista identificada, música sin detalle, sesión sin música | Lista de reproducción de la sesión | `sesion_musical.id_lista_reproduccion`, `lista_reproduccion` |
| Duración de la pista como dato escrito | Hora de inicio y de fin de cada pista; la duración se calcula | `exposicion_musical.fecha_hora_inicio_cancion`, `fecha_hora_fin_cancion` |
| Reproducciones como dato escrito | Orden de reproducción; las reproducciones se cuentan | `exposicion_musical.orden_reproduccion` |
| Código o título de «pista / lista» | Título, artista, álbum, género y año de publicación (época) de la pista | `cancion`, `cancion_artista`, `cancion_etiqueta` |
| — | Valencia, activación y «tiene letra» como atributos del catálogo | `valor_caracteristica_cancion`, `cancion.tiene_letra` |

### FR03 «Diario de sesión»

| Se retira | Se agrega / cambia | Columna del OLTP |
|---|---|---|
| Asistió / No asistió | Participación: completa, interrumpida, ausente, con motivo de la interrupción | `participacion_sesion.estado_participacion`, `motivo_interrupcion` |
| — | Hora de ingreso y de salida del paciente | `participacion_sesion.fecha_hora_ingreso_paciente`, `fecha_hora_salida_paciente` |
| Tipo de actividad «otra o combinada» con texto | Solo escucha, canto y estimulación sensorial | `sesion_musical.tipo_actividad` |
| Marcas «sin música» y «hora no registrada» | Hora de inicio de la música; en blanco si no consta | `sesion_musical.fecha_hora_inicio_musica` |
| Puntaje breve con cuatro grupos de 0–4 | Puntaje total de 0 a 16, antes y después | `participacion_sesion.puntaje_agitacion_antes`, `puntaje_agitacion_despues` |
| — | Tipo de respuesta observada (sonrisa, alegría, canto, movimiento, participación, calma), pista en curso, observador y descripción | `observacion_paciente`, `clasificacion_observacion` |

### FR05 CMAI y FR06 CSDD

| Se retira | Se agrega / cambia | Columna del OLTP |
|---|---|---|
| Versión o idioma del instrumento | Hora de la evaluación | `evaluacion_paciente.fecha_hora_evaluacion` |
| Código del informante | Motivo si no hay puntaje | `resultado_evaluacion.motivo_sin_puntuacion` |
| Código del formulario aplicado | Forma de cálculo (puntuación directa) | `resultado_evaluacion.forma_calculo_puntuacion` |
| Observaciones | La ventana observada termina el día de la evaluación y empieza 7 días antes (8 días calendario) | `evaluacion_paciente.ventana_inicio_fecha`, `ventana_fin_fecha` |

La periodicidad de tres meses se conserva: los datos la cumplen para el CMAI y el CSDD (90 días exactos).

### FR07 MMSE

| Se retira | Se agrega / cambia | Columna del OLTP |
|---|---|---|
| Periodicidad de tres meses | Se registra en la visita clínica, con intervalo variable (promedio de 177 días) | `evaluacion_paciente.id_visita_clinica` |
| Versión o idioma, código del formulario, observaciones | Número de visita, hora, motivo, forma de cálculo | ídem FR05 |
| — | Otros instrumentos de la misma visita: MoCA (0–30), CDR (0; 0,5; 1; 2; 3) y GDS (0–15) | `instrumento_evaluacion`, `resultado_evaluacion` |

### FR08 Agitación por turno

| Se retira | Se agrega / cambia | Columna del OLTP |
|---|---|---|
| Detalle de cada episodio (inicio, fin o cese, descripción) | Solo el total de episodios del turno | `agitacion_turno.total_episodios` |
| Marca «dato incompleto» | La cobertura (observado, parcial, no observado) la reemplaza | `agitacion_turno.cobertura_observacion` |

## Consecuencias que conviene tener presentes

- **Sin preferencias musicales.** Ya no hay dónde registrar la música preferida ni evitada de cada paciente. La hoja maestra señalaba como vacío de la literatura la falta de comparación entre música preferida y no preferida; con el OLTP actual esa comparación no podrá hacerse. Los KPI no la usan: K1 y K6 se segmentan por género, época, artista y lista, que sí existen.
- **Perfil genético en el formulario.** El OLTP guarda APOE de 20 040 pacientes y ahora FR01 lo recoge, marcado como dato sensible. Se puede retirar de FR01 si prefieres no recogerlo.
- **Marca «escenario»** (`HIBRIDO` / `SINTETICO_IA`) y 36 centros: el primero no se captura en formularios (es una marca interna del OLTP); el segundo se recoge en FR01 como «centro de atención».
- **Trazabilidad.** El OLTP identifica al responsable de cada registro pero no guarda la fecha y hora de captura ni la ficha de origen; por eso el texto de 4.7 se redujo a «identifica al responsable».
- **«Sesión realizada».** Con la nueva «participación», una sesión realizada es una participación completa o interrumpida; la ausente no cuenta. Aplica cuando se defina K4.

## Textos de otras secciones que difieren del OLTP y no se propagaron

La indicación fue adaptar los formularios, así que estas secciones quedan como estaban y la nota de 4.2 avisa de que prevalecen los formularios:

| Sección | Texto que difiere |
|---|---|
| 4.2.1 | CIE-10, BIMS, enfermedades previas, tabaquismo, Gold-MSI, historia y preferencias musicales, educación por categorías, medicación por tipo |
| 4.2.3 | Observación directa con OERS, ABMI y MPES; «cumplimiento del protocolo» |
| 4.2.4 | NPI-Q, PAS, MDS, QoL-AD, MADRS y Lawton (el OLTP no tiene esas escalas) |
| 4.2.7, reglas 3 y 4; texto previo a 4.2.5 | MMSE cada 3 meses; ventana de 1 semana (el OLTP usa 8 días calendario) |
| 4.3, KPI 3 y KPI 5 («Limitación») | «En el proyecto, cada 3 meses» aplicado al MMSE |
| 4.3, KPI 2 («Campos») | «CMAI total y por grupo de conductas» (el OLTP guarda solo el total) |
| 4.5 y Figura 3 | Atributo «Asignado» del cuidador (el OLTP no guarda asignación; el responsable sale de las sesiones) |
| Título y 4.1 | «Un centro geriátrico» (el OLTP tiene 36) |
| 4.8, RP01 | «Sesiones con y sin música» (todas las sesiones del OLTP tienen música) |

El archivo `BASE_Informe_Inteligencia_de_Negocios_Alzheimer.docx` **no se modificó**: queda con la versión anterior y ya no coincide con el `.md`.

## Pendiente de decisión (operaciones detenidas)

| Elemento | Motivo | Detalle |
|---|---|---|
| FR04, KPI 4, RP03, Figura 2, grano «Adherencia», fila K4 de 4.5 | El OLTP no distingue «en intervención sin sesiones» de «fuera de intervención»; K4 va de 3,1 % a 60,5 % según el denominador | [`Verificacion_KPIs_OLTP.md`](Verificacion_KPIs_OLTP.md) |
| «CMAI por grupo de conductas» en KPI 2 | El OLTP guarda solo el puntaje total | ídem |

## Efecto sobre la revisión de cumplimiento

Los archivos de `Cumplimiento/` se redactaron contra la hoja maestra anterior (commit `b7bec70`) y quedan como registro de ese momento. Varias discrepancias de `03_Discrepancias_Pendientes_de_Decision.md` quedan resueltas a nivel de formularios por esta decisión (D-01, D-03 a D-10, D-12 a D-15, D-17, D-19 y D-21; el texto de otras secciones sigue sin propagar, ver arriba). Siguen abiertas D-02 y D-16 (adherencia), D-11 (CMAI por grupo), D-18 (pacientes sintéticos), D-20 (población) y las de calidad de datos D-22 a D-25.
