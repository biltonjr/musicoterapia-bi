# Cambios en la hoja maestra por la adaptación al OLTP

**Fecha:** 2026-11-26 · **Archivo modificado:** `BASE_Informe_Inteligencia_de_Negocios_Alzheimer/BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md` · **OLTP:** `BD_Musicoterapia_Alzheimer` (sin cambios hasta la tercera tanda; modificado después por D-22 a D-25, ver la cuarta tanda y [`Cambios_OLTP_D18_D25.md`](Cambios_OLTP_D18_D25.md)).

> **Nota sobre la numeración.** Este documento usa la numeración anterior de la hoja maestra (4.1 a 4.8). El 26/11/2026 la hoja se reestructuró al estándar del docente; las equivalencias están en [`Reestructuracion_Hoja_Maestra_Estandar.md`](Reestructuracion_Hoja_Maestra_Estandar.md).

## Decisión que originó los cambios

Hasta la revisión de cumplimiento (`Cumplimiento/`), la hoja maestra mandaba y el OLTP debía ajustarse a ella. El 2026-11-26 se invirtió la prioridad para los formularios: **prevalece lo que dicta el OLTP**, la base no se toca y los formularios de la hoja maestra se adaptan a ella. Antes de adaptar se verificó que los KPI se obtienen con la base actual ([`Verificacion_KPIs_OLTP.md`](Verificacion_KPIs_OLTP.md)).

Regla aplicada a cada campo de un formulario: **si el OLTP tiene una columna para él, se registra; si no la tiene, se retira.** Lo que el OLTP guarda y el formulario no pedía, se agrega.

## Qué se cambió en el documento

| Ubicación | Cambio |
|---|---|
| Sección 4.2 (inicio) | Nota de adaptación: las tablas 4.2.1–4.2.7 conservan los requerimientos de origen; donde difieren de los formularios, prevalecen los de 4.7. |
| Sección 4.7 (inicio) | Nota «Adaptación al OLTP» y, en la segunda tanda, nota «Decisiones sobre K4 y K2». |
| Sección 4.7, tabla de fichas | Filas FR01, FR02, FR03, FR07 y FR08 reescritas. Frase final: «conserva la trazabilidad del registro» pasa a «identifica al responsable que la registra». |
| FR01, FR02, FR03, FR05, FR06, FR07, FR08 | Formularios adaptados; cada uno lleva su nota «Adaptado al OLTP». |
| FR04 | **Segunda tanda (K4, opción C):** pasa de ficha manual a resumen calculado de FR03; fila de la tabla de 4.7 reescrita. |
| 4.3, KPI 4 (tabla resumen y ficha del KPI) | **Segunda tanda:** «en intervención» definido como las semanas entre la primera y la última sesión del paciente; filas nuevas «En intervención» y «Limitación». |
| 4.3, KPI 2 (tabla resumen y ficha del KPI) | **Segunda tanda:** se quita «por grupo de conductas» de los campos. |
| 4.6, grano «Adherencia» | **Segunda tanda:** «Un paciente en intervención por semana (de su primera a su última sesión)». |
| Figura 2 | **Segunda tanda:** la imagen no cambia; se agrega una nota que traduce «Programa» y «Asignado» a lo que guarda el OLTP. |
| 4.8, RP03 | **Segunda tanda:** filtros sin «programa» ni «responsable asignado»; se retira «Cobertura insuficiente» y la mención a casos indeterminados. |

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

### FR04 Control semanal de adherencia (segunda tanda)

| Se retira | Se agrega / cambia | Origen en el OLTP |
|---|---|---|
| Ficha llenada a mano por paciente y semana | Resumen calculado a partir de FR03 | `participacion_sesion`, `sesion_musical` |
| Programa y responsable de la ficha | — (no existen en el OLTP) | — |
| Vigencia en la semana (en / fuera de intervención) marcada por una persona | Vigencia deducida: semanas entre la primera y la última sesión del paciente | fechas de `sesion_musical` |
| Cobertura del registro (completa, insuficiente, cero sesiones confirmado) | — | — |
| Clasificación «indeterminada» | Solo «Cumple» / «No cumple»; una semana en intervención sin sesiones es «No cumple» | — |
| Minutos realizados escritos | Minutos desde el ingreso hasta la salida del paciente | `participacion_sesion.fecha_hora_ingreso_paciente`, `fecha_hora_salida_paciente` |

Efecto en K4: con esta definición el valor de prueba era 9,2 % (68 527 de 747 483 paciente-semanas) y, tras regenerar los datos (D-22), es 9,06 % (64 366 de 710 378); ver [`Verificacion_KPIs_OLTP.md`](Verificacion_KPIs_OLTP.md). Las semanas sin sesión toman la actividad y el responsable de la sesión más reciente para conservar los cortes por Intervención y Cuidador.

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

- **K4 bajo por construcción.** Con la opción C y los datos actuales K4 es 9,06 % (9,2 % antes de D-22): cada paciente tiene unas 12 sesiones en unas 32 semanas y la dosis exige 3 en la misma semana.

- **Sin preferencias musicales.** Ya no hay dónde registrar la música preferida ni evitada de cada paciente. La hoja maestra señalaba como vacío de la literatura la falta de comparación entre música preferida y no preferida; con el OLTP actual esa comparación no podrá hacerse. Los KPI no la usan: K1 y K6 se segmentan por género, época, artista y lista, que sí existen.
- **Perfil genético en el formulario.** El OLTP guarda APOE de 20 040 pacientes y ahora FR01 lo recoge, marcado como dato sensible. Se puede retirar de FR01 si prefieres no recogerlo.
- **Marca «escenario»** (`HIBRIDO` / `SINTETICO_IA`) y 36 centros: el primero no se captura en formularios (es una marca interna del OLTP; documentada en 4.1 desde la cuarta tanda); el segundo se recoge en FR01 como «centro de atención».
- **Trazabilidad.** Cuando se hizo la primera adaptación el OLTP identificaba al responsable pero no guardaba la fecha y hora de captura ni la ficha de origen, y el texto de 4.7 se redujo a «identifica al responsable». Con D-25 esas columnas existen y el texto volvió a mencionarlas (cuarta tanda).
- **«Sesión realizada».** Con la nueva «participación», una sesión realizada es una participación completa o interrumpida; la ausente no cuenta. Aplica al calcular K4 y a FR04.

## Textos de otras secciones que diferían del OLTP

En las dos primeras tandas estas secciones quedaron como estaban y la nota de 4.2 avisaba de que prevalecían los formularios. **Se propagaron en la cuarta tanda** (ver abajo); la tabla queda como registro de lo que difería:

| Sección | Texto que difería | Estado |
|---|---|---|
| 4.2.1 | CIE-10, BIMS, enfermedades previas, tabaquismo, Gold-MSI, historia y preferencias musicales, educación por categorías, medicación por tipo | Propagado |
| 4.2.3 | Observación directa con OERS, ABMI y MPES; «cumplimiento del protocolo» | Propagado |
| 4.2.4 | NPI-Q, PAS, MDS, QoL-AD, MADRS y Lawton (el OLTP no tiene esas escalas) | Propagado |
| 4.2.7, reglas 3 y 4; texto previo a 4.2.5 | MMSE cada 3 meses; ventana de 1 semana (el OLTP usa 8 días calendario) | Propagado |
| 4.3, KPI 3 y KPI 5 («Limitación») | «En el proyecto, cada 3 meses» aplicado al MMSE | KPI 5 y la ventana del KPI 3 propagados; ver nota |
| 4.5 (dimensión Cuidador) | Atributo «Asignado» del cuidador | La fila de 4.5 ya no lo menciona; solo quedan las notas de las Figuras 2 a 4 |
| Título y 4.1 | «Un centro geriátrico» (el OLTP tiene 36) | Propagado («una red de centros geriátricos») |
| 4.8, RP01 | «Sesiones con y sin música» (todas las sesiones del OLTP tienen música) | Propagado |

El archivo `BASE_Informe_Inteligencia_de_Negocios_Alzheimer.docx` **no se modificó**: queda con la versión anterior y ya no coincide con el `.md`.

## Decisiones sobre K4 y K2 (segunda tanda, 2026-11-26)

Primero se detuvieron las operaciones sobre estos dos KPI porque no se obtenían del OLTP tal como estaban escritos. El usuario decidió:

| KPI | Problema | Decisión aplicada |
|---|---|---|
| K4 | El OLTP no distingue «en intervención sin sesiones» de «fuera de intervención»; el resultado iba de 3,1 % a 60,5 % según el denominador | **Opción C:** en intervención = semanas entre la primera y la última sesión del paciente. Se modificó la definición de K4 y se adaptaron FR04, el grano «Adherencia», la Figura 2 (nota) y RP03. La fila K4 de la matriz 4.5 no cambia: sigue en «Sí» para Intervención y Cuidador porque las semanas sin sesión toman los datos de la sesión más reciente. |
| K2 | «CMAI por grupo de conductas»: el OLTP guarda solo el total | Se quitó «por grupo de conductas» de los campos de KPI 2. |

Detalle de la verificación y resultados de prueba en [`Verificacion_KPIs_OLTP.md`](Verificacion_KPIs_OLTP.md).

## Eliminación de las relaciones «Parcial» (tercera tanda, 2026-11-26)

El usuario pidió aplicar la recomendación de [`Relaciones_Parciales_KPI_Dimensiones.md`](Relaciones_Parciales_KPI_Dimensiones.md): puentes con peso en el datamart (Ruta 1) y actualizar la hoja maestra (Ruta 2). El OLTP no cambia.

| Dónde | Antes | Ahora |
|---|---|---|
| Matriz de 4.5 | Seis celdas «Parcial»: K2 y K3 × Música, K2 y K3 × Cuidador, K5 × Intervención, K7 × Música | Las seis en «Sí». Ya no existe la categoría «Parcial» |
| Párrafo bajo la matriz | Definía «Parcial» como relación indirecta | Reglas de vínculo, con una tabla de regla, peso y registros sin vínculo, y una nota con la decisión |
| Texto previo a la matriz | «según la disponibilidad de un vínculo» | «según el vínculo definido entre los registros» |
| RP04 (4.4) | «Música como corte parcial» | Música entre los filtros normales |
| Figuras 3 y 4 (`images/image4.png` e `image5.png`) | Ejes de música, intervención y cuidador (y la música en la Figura 4) discontinuos | Todos continuos. Se quitó el pie «Ejes discontinuos: vínculos documentados» de la Figura 3 (queda «Música y cuidador aplican a CMAI y CSDD») y el de la Figura 4. Notas de adaptación bajo cada figura |

Reglas de vínculo adoptadas (se construyen en el datamart):

| KPI y dimensión | Regla | Peso | Sin vínculo |
|---|---|---|---|
| K2 y K3 × Música | Sesiones del paciente entre la evaluación basal y la evaluación considerada | Pistas del género, artista o época ÷ pistas de las sesiones | Ninguno (100 % de los 22 651 pares con los datos originales). **Tras D-22:** 3,2 % de los pares sin sesiones → «Sin exposición documentada» |
| K2 y K3 × Cuidador | Responsables de esas sesiones | Sesiones del responsable ÷ sesiones del periodo | Ninguno. **Tras D-22:** 3,2 % → «Sin responsable documentado» |
| K5 × Intervención | Sesiones acumuladas hasta la fecha del MMSE | Sesiones de la actividad ÷ sesiones acumuladas | 3,4 % del último MMSE de cada paciente → «Sin exposición previa» (tras D-22: 6,6 %) |
| K7 × Música | Sesiones del paciente en el mismo trimestre | Pistas del género, artista o época ÷ pistas del trimestre | 2,0 % de los paciente-trimestres → «Sin exposición documentada» (tras D-22: 6,5 %) |

No se propagaron los porcentajes a la hoja maestra (son resultados de prueba, no parte de la especificación); lo que sí cambió en la hoja maestra fue la columna «Sin vínculo» de K2 y K3, que ya no dice «Ninguno». El `.docx` sigue sin actualizar y las imágenes originales de las Figuras 3 y 4 quedan solo en el historial de git. Las figuras se regeneraron sobre las originales (mismos ejes, etiquetas y colores); no se rehízo su diseño.

## Decisiones D-18 a D-25 y propagación del texto (cuarta tanda, 2026-11-26)

El usuario resolvió las discrepancias abiertas y pidió propagar el texto que faltaba. Esta tanda **sí cambia el OLTP** (con respaldo previo): detalle, scripts y cifras en [`Cambios_OLTP_D18_D25.md`](Cambios_OLTP_D18_D25.md).

| Dónde | Cambio |
|---|---|
| Título, 4.1 («Alcance») | «Una red de centros geriátricos» (36 centros); cada visita identifica su centro y los indicadores pueden cortarse por centro |
| 4.1 («Criterios de inclusión») | D-20: Alzheimer en alguna visita, primer CDR válido entre 0,5 y 2, edad ≥ 60 en la primera visita; el datamart marca «Incluido / Excluido» y los reportes muestran por defecto solo a los incluidos |
| 4.1 («Escenario del registro»), 4.2.1, 4.2.7 regla 7, 4.5 | D-18: marca `escenario` documentada como atributo interno del paciente |
| 4.2 (nota), 4.2.1 a 4.2.4 | Reescritas con los campos que guarda el OLTP: se retiran CIE-10, BIMS, enfermedades previas, tabaquismo, Gold-MSI, preferencias musicales, OERS, ABMI, MPES, NPI-Q, PAS, MDS, QoL-AD, MADRS y Lawton; se agregan centro, estado civil y residencia, síntomas, perfil genético, lista de reproducción, valencia y activación, participación, respuesta emocional observada, MoCA, CDR y GDS. La 4.2.5 queda como calendario de los estudios de origen |
| 4.2.2 | «Género de un catálogo normalizado, sin géneros duplicados» (D-24); las pistas pueden no pertenecer a la lista de la sesión (música a petición) |
| 4.2.4 (nota final) y 4.2.7 reglas 3 y 4 | CMAI y CSDD cada 90 días; MMSE, MoCA, CDR y GDS en las visitas clínicas; ventana del CMAI de 8 días calendario. Se agrega el estado del puntaje (válido, no evaluable, no consta) |
| 4.2.6 | Puntaje breve de agitación: un total de 0 a 16, antes y después, que puede quedar vacío |
| 4.2.7, reglas 6 a 9 | Nuevas: criterios de inclusión, marca de escenario, estado de cada dato (D-22) y trazabilidad automática (D-25) |
| 4.3, KPI 3 y KPI 5 | «Limitación»: ventana de una semana (8 días calendario) y MMSE en cada visita clínica con intervalo variable |
| 4.5, matriz y reglas | Dimensión Paciente con centro, escenario y marca de inclusión; Intervención con escucha, canto, estimulación sensorial y modalidad (antes «música personalizada… otra»); «Sin vínculo» de K2 y K3 pasa a los miembros «Sin exposición documentada» y «Sin responsable documentado» |
| 4.7 | Nota «Cambios en el OLTP» y frase final de trazabilidad con fecha y hora de captura, fecha de modificación y ficha de origen (D-25) |
| 4.8, RP01 | «Las 40 sesiones con experiencia registrada son sesiones con música» |

El `.docx` sigue sin actualizar.

## Efecto sobre la revisión de cumplimiento

Los archivos de `Cumplimiento/` se redactaron contra la hoja maestra anterior (commit `b7bec70`) y quedan como registro de ese momento; cada discrepancia de `03_Discrepancias_Pendientes_de_Decision.md` lleva ahora su estado. Con esta tanda las discrepancias D-01 a D-25 quedan resueltas.
