# Discrepancias entre la Hoja Maestra y el OLTP: pendientes de tu decisión

> **Estado al 2026-11-26: las 25 discrepancias están resueltas.** El resto del archivo se conserva como estaba al redactarse la revisión (hoja maestra anterior, commit `b7bec70`, y OLTP sin modificar). Cómo se resolvió cada una:
>
> | # | Resolución | Dónde |
> |---|---|---|
> | D-01, D-03 a D-12, D-15 | Se prioriza el OLTP: se retiraron o adaptaron los campos de los formularios y los textos de 4.2 (también los de otras secciones) | [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](../docs/Cambios_Hoja_Maestra_Adaptacion_OLTP.md) |
> | D-02, D-16 | FR04 pasa a resumen calculado de FR03; K4 con la opción C (en intervención = de la primera a la última sesión) | ídem y [`Verificacion_KPIs_OLTP.md`](../docs/Verificacion_KPIs_OLTP.md) |
> | D-13, D-14 | Se acepta la cadencia de la visita clínica para el MMSE y la ventana de 8 días calendario del CMAI; la hoja maestra se ajustó | Cambios_Hoja_Maestra (4.2.4, 4.2.7) |
> | D-17, D-19, D-21 | Se aceptan y se documentan en la hoja maestra (perfil genético como dato sensible, red de 36 centros, campos adicionales) | Cambios_Hoja_Maestra |
> | D-18 | Se documenta la marca «escenario» en 4.1, 4.2.1, 4.2.7 y 4.5 | [`Cambios_OLTP_D18_D25.md`](../docs/Cambios_OLTP_D18_D25.md) |
> | D-20 | Criterios de inclusión definidos en 4.1 (Alzheimer, primer CDR válido entre 0,5 y 2, edad ≥ 60); se aplican como marca en el datamart. Incluidos: 19 295 de 22 651 | Cambios_OLTP_D18_D25 |
> | D-22 | Datos regenerados (ausencias, interrupciones, puntajes no evaluables, turnos parciales, respuesta independiente de la experiencia) | ídem; scripts en [`sql/cambios_oltp/`](../sql/cambios_oltp/) |
> | D-23 | 10 CHECK de dominio y de reglas, una restricción UNIQUE y 25 índices en claves foráneas | ídem |
> | D-24 | Géneros unidos (51 → 46) y 4 canciones repetidas de la lista 32 retiradas. Quedan sin tocar géneros parecidos fuera del hallazgo y 17 430 exposiciones fuera de la lista de la sesión (música a petición) | ídem |
> | D-25 | Columnas `fecha_registro`, `fecha_modificacion` y `ficha_origen` en ocho tablas | ídem |
>
> D-16 señalaba además que `estado_seguimiento` estaba en `ACTIVO` para todos los pacientes aunque todos tienen fecha de salida del programa. **Corregido** con el script `sql/cambios_oltp/05_estado_seguimiento_egresado.sql`: los 22 651 pasaron a `EGRESADO` (ver `docs/Cambios_OLTP_D18_D25.md`).

Todo lo de abajo difiere de la hoja maestra anterior (o ella no lo preveía). Para cada punto se proponía una acción. Prioridad: **Alta** = bloquea un KPI o contradice la hoja maestra de forma directa · **Media** = formulario o campo incompleto · **Baja** = limpieza.
Ítems del checklist entre paréntesis (`01_Checklist_Cumplimiento.md`); cifras en `04_Evidencia_Datos.md`.

## Resumen: lo que necesito que decidas primero

| # | Decisión | Prioridad |
|---|---|---|
| D-01 | FR01: no existen las preferencias e historia musical del paciente | Alta |
| D-02 | FR04: no existe el control semanal (bloquea el denominador de K4) | Alta |
| D-13 | MMSE no se aplica cada 3 meses, contra la regla 4 | Alta |
| D-16 | La vigencia del paciente (ingreso–salida) no refleja cuándo recibe la intervención | Alta |
| D-17 | `perfil_genetico_paciente` (APOE) no está en la hoja maestra | Alta |
| D-18 | 10 000 de 22 651 pacientes son `SINTETICO_IA`; la hoja maestra no define «escenario» | Alta |
| D-22 | Datos uniformes y con correlación perfecta que inflan K1, K4 y K6 | Alta |

---

## A. Lo que la hoja maestra pide y el OLTP no tiene

| # | Hoja maestra dice | OLTP tiene | Acción propuesta | Prioridad |
|---|---|---|---|---|
| D-01 | FR01: historia y preferencias musicales (lugar de nacimiento, dónde vivió de adolescente y de joven, instrumento o coro, géneros, artistas y canciones preferidos, música a evitar, fuente de las preferencias). Es la base de la «música personalizada» del título (P15, P16, T06). | Nada. El permiso `REGISTRAR_FR01_PREF` existe sin tabla que lo respalde. | Crear tablas `historia_musical_paciente` y `preferencia_musical_paciente` (N:M con `etiqueta_musical`, `artista_musical`, `cancion`, con indicador «preferida / evitar» y fuente). | Alta |
| D-02 | FR04: control semanal con programa, semana ISO, vigencia, cobertura (completa, insuficiente, cero sesiones confirmado) y clasificación (cumple, no cumple, indeterminada). K4 usa «pacientes en intervención de esa semana» como denominador (A01–A03, A06, A07). | Sin tabla. Solo se derivan sesiones y minutos por semana. | Crear `control_semanal_adherencia` (paciente, año ISO, semana, programa, vigencia, cobertura, clasificación, responsable) y un catálogo `programa`. | Alta |
| D-03 | 4.2.4 lista NPI-Q, PAS, conducta agresiva del MDS, QoL-AD, MADRS, escala de Lawton; 4.2.1 pide BIMS y Gold-MSI (E10–E14, P08, P14). Ninguno tiene ficha, KPI ni reporte. | Solo MMSE, CMAI, CSDD, GDS y CDR (más MoCA). | Decidir si son alcance. Si lo son: agregar los instrumentos a `instrumento_evaluacion` y registrar sus puntajes. Si no: dejar nota en la hoja maestra de que son solo antecedentes. | Media |
| D-04 | 4.2.3: observación directa en intervalos de hasta 5 min, con y sin música: OERS (5 dimensiones), ABMI (14 conductas), MPES; la registra un «observador entrenado» (S17, S18). | `observacion_paciente` solo guarda `RESPUESTA_EMOCIONAL` (159 908, todas con música). | Ampliar `tipo_observacion` y agregar tabla de ítems por intervalo; o declarar la observación directa fuera de alcance. | Media |
| D-05 | FR08: filas de episodio (inicio, fin o cese, descripción breve; hasta 6) (G05). | Solo `total_episodios`. | Crear `episodio_agitacion` (turno, orden, inicio, fin, descripción) y dejar `total_episodios` como total declarado. | Media |
| D-06 | FR03: puntaje breve con cuatro grupos de 0–4 (vocalización, motora, agresividad, resistencia al cuidado), antes y después (S15). | Solo el total 0–16. | Agregar 8 columnas o una tabla de detalle. | Media |
| D-07 | FR05–FR07: versión o idioma del instrumento, código del informante, código del formulario aplicado y observaciones (E07, E16–E18). | Ninguno. | Agregar esas columnas a `evaluacion_paciente` o `resultado_evaluacion`. | Media |
| D-08 | FR01: código CIE-10, enfermedades previas, tabaquismo, observaciones; medicación por tipo (antipsicótico, antidepresivo, ansiolítico) con «ninguna» y «no consta» (P05, P11–P13, P18). | Nombre de diagnóstico; nombre de fármaco sin clase. | Agregar `codigo_cie10`, tablas de antecedentes y tabaquismo, y `clase_terapeutica` en `medicamento`. | Media |
| D-09 | 4.2.3 dice «Asistencia y cumplimiento del protocolo: … registro complementario de cumplimiento del protocolo» sin definir qué se registra (S19). | Sin campo. | **Pregunta:** ¿qué es el registro de cumplimiento del protocolo? (¿lista de verificación de implementación de METRIcAL? ¿FR04?). Sin definición no puedo proponer el campo. | Media |
| D-10 | FR03: marcas «Sin música» y «Hora no registrada»; FR02: «música sin detalle» y «sesión sin música»; tipo de actividad «otra o combinada» con texto (S10, M10, M11). | `NULL` en `fecha_hora_inicio_musica` no distingue casos; todas las sesiones tienen música y lista. | Agregar `uso_musica` (pista / lista / sin detalle / sin música) y `motivo_sin_hora_musica`; agregar valor `OTRA_COMBINADA` y `actividad_otra_descripcion`. | Baja |
| D-11 | K2 pide «CMAI total y por grupo de conductas», pero FR05 solo transcribe el total (E05). METRIcAL define tres dominios (agresiva, física no agresiva, verbal). | Solo el total. | Confirmar si K2 por grupo es obligatorio. Si lo es, agregar subpuntajes a FR05 y al OLTP; si no, corregir la redacción de K2. | Media |
| D-12 | 4.5: el cuidador se identifica «por su asignación y rol durante el periodo»; las Figuras 2 y 3 incluyen «Asignado» (E25, D07). | No hay asignación cuidador-paciente por periodo. | Crear `asignacion_cuidador_paciente` (paciente, cuidador, rol, desde, hasta). | Media |

## B. Implementado, pero distinto de lo que fija la hoja maestra

| # | Hoja maestra dice | OLTP hace | Acción propuesta | Prioridad |
|---|---|---|---|---|
| D-13 | Regla 4: aplicar MMSE, CMAI y CSDD cada 3 meses (E22). | CMAI y CSDD: exactamente cada 90 días. MMSE: intervalos de 5 a 1 084 días (media 177); solo 14 % entre 75 y 105 días; 4 222 pacientes sin MMSE basal. | Decidir si se reprograman los MMSE a 90 días, si se acepta la desviación (y se documenta) o si el MMSE sigue la cadencia de la visita clínica. | Alta |
| D-14 | Ventana de observación del CMAI de 1 semana (E04, regla 3). | `ventana_fin − ventana_inicio = 7` días, es decir 8 días calendario inclusivos. Igual en CSDD. | Decidir si «1 semana» son 7 días inclusivos (corregir `ventana_inicio` a fin − 6) o si se acepta 8. | Media |
| D-15 | FR01: etapa Leve / Moderada / Otra / No consta; educación en categorías (P09, P10). | `estado_cognitivo` = `DETERIORO_LEVE` / `DEMENCIA`; educación en años. | Alinear `estado_cognitivo` a las categorías del formulario (la etapa puede derivarse del CDR) y definir categorías de educación derivadas de los años. | Media |
| D-16 | FR04: «paciente activo en el programa durante la semana» define el denominador de K4 (A02). | `fecha_ingreso/salida_programa` abarcan en promedio 681 días, pero las sesiones ocupan 224–228 días por paciente; `estado_seguimiento` es `ACTIVO` en los 22 651 aunque todos tienen fecha de salida (15–31 dic. 2024). En la semana 2023-07-24: 16 094 pacientes «en programa» y solo 1 013 con sesiones. | Definir vigencia de intervención (inicio y fin reales) y corregir `estado_seguimiento`. Con la regla actual K4 daría un valor mínimo; con solo las semanas con sesión da 60,5 %. | Alta |

## C. En el OLTP, pero la hoja maestra no lo prevé

| # | Elemento | Detalle | Acción propuesta | Prioridad |
|---|---|---|---|---|
| D-17 | `perfil_genetico_paciente` | Genotipo APOE y alelos e4 en 20 040 pacientes. Dato genético sensible fuera de 4.1 y 4.2.1. | Eliminarlo, o agregarlo a la hoja maestra con su justificación y control de acceso. | Alta |
| D-18 | `paciente.escenario` y `cancion.escenario`; permiso `VER_ESCENARIOS` | `HIBRIDO` 12 651 · `SINTETICO_IA` 10 000 (44,1 %). La hoja maestra solo menciona datos simulados en los ejemplos 4.8. | Decidir si se documenta «escenario» en la hoja maestra, o si se separan los pacientes sintéticos para que no entren en los KPI. | Alta |
| D-19 | `centro_atencion` | 36 centros, todos con visitas; la hoja maestra y el título dicen «un centro geriátrico». | Reducir a un centro, o ajustar la hoja maestra a una red de centros. | Media |
| D-20 | Población | 900 pacientes con «Deterioro cognitivo» sin Alzheimer; 3 910 evaluaciones con CDR 3 (grave); 2 772 visitas con edad <60 (mínimo 40). El título dice «Alzheimer leve a moderado», «adultos mayores». | Definir criterios de inclusión (diagnóstico, CDR máximo, edad mínima) y filtrar o marcar. | Media |
| D-21 | Otros extras | `sintoma_visita`, `estado_civil`, `tipo_residencia`, `caracteristica_musical`/`valor_caracteristica_cancion` (valencia y activación), instrumento `MOCA`, `tiene_diagnostico_alzheimer`, `papel_alzheimer_en_diagnostico`, `condicion_evaluada`, `nivel_evaluacion`. | Aceptarlos y registrarlos en la hoja maestra, o retirarlos. | Baja |

## D. Calidad e integridad de datos

| # | Hallazgo | Impacto | Acción propuesta | Prioridad |
|---|---|---|---|---|
| D-22 | Estados uniformes: 100 % `COMPLETA` (nadie «no asistió»), 100 % `VALIDO`, 100 % `OBSERVADO`, `motivo_interrupcion` y comentarios vacíos. Además `POSITIVA` ⇔ `OBSERVADA` ⇔ efecto `POSITIVO` coinciden en las mismas 159 908 participaciones, y las neutras/negativas nunca tienen respuesta. | No se pueden ejercitar las reglas de exclusión de K1, la cobertura de K7 ni «indeterminada» de K4; K1 y K6 quedan atados entre sí. | Si son datos de prueba, regenerar con ausencias, puntajes no evaluables, turnos parciales y respuesta independiente de la experiencia. | Alta |
| D-23 | Restricciones faltantes: sin CHECK en `tipo_actividad`, `sexo`, `estado_seguimiento`, `tipo_instrumento`; sin UNIQUE(`id_evaluacion_paciente`,`id_instrumento_evaluacion`); sin regla que ate `estado_puntaje` con la presencia del puntaje ni `estado_respuesta_positiva` con los minutos; 26 columnas FK sin índice. | Riesgo de datos inválidos y consultas lentas. Hoy los datos cumplen. | Agregar los CHECK/UNIQUE y los índices. | Media |
| D-24 | Catálogos: géneros duplicados (`CHILDREN'S` ×3, `CHANSON` ×2, `INSTRUMENTAL` ×2, `NATURE` ×2); 4 pares duplicados en `lista_reproduccion_cancion` (lista 32); 19 617 exposiciones (1,8 %) con canciones que no están en la lista de la sesión. | Segmentación por género dispersa. | Normalizar géneros y duplicados. | Baja |
| D-25 | Trazabilidad: no hay fecha/hora de captura ni de modificación, ni la ficha de origen (FRxx) (T04). | La hoja maestra pide que cada ficha conserve la trazabilidad del registro. | Agregar `fecha_registro`, `fecha_modificacion`, `ficha_origen`. | Media |

## E. Observaciones sobre la propia hoja maestra (no requieren acción en el OLTP)

- El índice lista «2.1 Solución propuesta» y «2.2 La brecha», pero el cuerpo solo trae «2.1 La necesidad de un sistema de BI»; tampoco hay sección III.
- 4.2.4 enumera escalas (NPI-Q, PAS, MDS, QoL-AD, MADRS, Lawton) que ninguna ficha, KPI ni reporte usa.
- KPI 2 exige CMAI «por grupo» y FR05 solo transcribe el total (D-11).
- En `Referencias/` no está Rosen et al. (1994) para la PAS, y el protocolo METRIcAL v3.0 solo habla de «engagement outcomes»: no nombra la MPES que la hoja maestra le atribuye.
- Los cálculos de los ejemplos de 4.8 son aritméticamente correctos (K1 32/40, K6 36/12, K2 58−51, K3 13−10, K5 108/5, K4 15/20, K7 (0,8+0,6)/2).
- Contra las referencias: CMAI de 29 ítems con ventana de la semana previa (METRIcAL v3.0 sección 9.4.1), CSDD de 19 ítems 0–2 con total 0–38 y cortes >10 y >18 (formulario Cornell), MDS conducta agresiva de 4 ítems de 0 a 3, OERS de cinco dimensiones y ABMI de 14 ítems: todo coincide con lo que dice la hoja maestra.
