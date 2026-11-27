# Evidencia de datos del OLTP

Resultados de `sql/verificaciones.sql` ejecutado el 2026-11-26 sobre `BD_Musicoterapia_Alzheimer` (solo lectura, 0 errores). Cada tabla indica el ítem del checklist al que respalda. Los valores de KPI son pruebas de que el dato alcanza; el cálculo oficial va en el datamart.

## Volumen

| Tabla | Filas | Tabla | Filas |
|---|---:|---|---:|
| `paciente` | 22 651 | `evaluacion_paciente` | 199 342 |
| `visita_clinica` | 108 738 | `resultado_evaluacion` | 530 141 |
| `diagnostico_paciente` | 108 738 | `agitacion_turno` | 453 020 |
| `medicamento_paciente_visita` | 264 004 | `sesion_musical` | 186 802 |
| `sintoma_visita` | 425 684 | `participacion_sesion` | 275 012 |
| `perfil_genetico_paciente` | 20 040 | `exposicion_musical` | 1 100 544 |
| `observacion_paciente` | 159 908 | `cancion` | 378 |
| `clasificacion_observacion` | 159 908 | `usuario_sistema` | 9 |

## Periodo y población (Q01, Q03, D-18, D-19, D-20)

| Medida | Resultado |
|---|---|
| Rango de fechas | Sesiones 2022-01-10 a 2024-11-01 · evaluaciones y visitas 2022-01-05 a 2024-12-31 · turnos 2022-01-05 a 2024-09-20 |
| Escenario del paciente | `HIBRIDO` 12 651 · `SINTETICO_IA` 10 000 |
| Códigos de paciente | `NACC` + 6 dígitos (12 651) · `SYN` + 5 dígitos (10 000) |
| Centros de atención | 36 en catálogo, 36 con visitas |
| Último diagnóstico | Alzheimer con demencia 14 722 · Alzheimer con deterioro leve 7 029 · «Deterioro cognitivo» sin Alzheimer 900 |
| CDR (todas las evaluaciones) | 0: 8 117 · 0,5: 45 566 · 1: 37 667 · 2: 13 477 · 3: 3 910 |
| Edad en visita | Mínimo 40, máximo 105; 2 772 visitas con edad <60; 36 sin edad |

## Sesión y respuesta (S01–S13, K01, K06)

| Medida | Resultado |
|---|---|
| Sesiones sin inicio de música / sin lista | 0 / 0 (de 186 802) |
| Estado de participación | `COMPLETA` 275 012 (100 %) |
| Experiencia durante la sesión | `POSITIVA` 159 908 · `NEUTRA` 75 283 · `NEGATIVA` 30 155 · `NO_SABE` 9 666 |
| Respuesta positiva | `OBSERVADA` 159 908 · `SIN_RESPUESTA` 57 768 · `NO_OBSERVADA` 57 336 |
| Coincidencia | Las 159 908 `POSITIVA` son las mismas `OBSERVADA` y las mismas con efecto `POSITIVO`; ninguna neutra o negativa tiene respuesta observada |
| Minutos hasta la primera respuesta | Mín. 0,33 · prom. 2,76 · máx. 8,00; 0 ceros; `SIN_RESPUESTA` y `NO_OBSERVADA` con minutos NULL |
| Coherencia de la latencia | 0 inconsistencias entre `minutos_hasta_primera_respuesta` y la diferencia de horas (159 908 filas) |
| Puntaje breve de agitación | Antes 4–13 (prom. 8,49) · después prom. 6,53; solo total |
| Observaciones directas | 159 908, todas `RESPUESTA_EMOCIONAL`; tipos: ALEGRIA 27 034 · MOVIMIENTO 26 707 · CANTO 26 677 · SONRISA 26 564 · PARTICIPACION 26 507 · CALMA 26 419 |
| Observador por cargo | Terapeuta 61 789 · cuidador asistencial 49 592 · enfermero 48 527 |
| K1 de prueba | 159 908 / 265 346 = **60,3 %** (9 666 «no sabe» excluidos) |
| K6 de prueba | **2,76 min**; sin respuesta 57 768 = **26,5 %** de (observada + sin respuesta) |

## Música (M01–M11, D-24)

| Medida | Resultado |
|---|---|
| Canciones con álbum / artista / género | 378 / 378 / 378 |
| Años de publicación | 1950–2004 |
| Géneros duplicados | `CHILDREN'S` ×3 (`CHILDREN`S`, `CHILDREN'S`, `CHILDREN'S MUSIC`) · `CHANSON` ×2 · `INSTRUMENTAL` ×2 · `NATURE` ×2 |
| Pares duplicados lista-canción | 4 (lista 32, canciones 104, 105, 106, 200) |
| Exposiciones con canción fuera de la lista de la sesión | 19 617 de 1 100 544 (1,8 %) |
| Valencia y activación | 377 valores por cada característica (378 canciones) |

## Evaluaciones (E01–E25, K02, K03, K05)

| Instrumento | Basal (pacientes) | Seguimiento (evaluaciones) | Rango observado | Fuera de rango |
|---|---:|---:|---|---:|
| CMAI | 22 651 | 67 953 | 34–85 (catálogo 29–203) | 0 |
| CSDD | 22 651 | 67 953 | 0–19 (catálogo 0–38) | 0 |
| MMSE | 18 429 | 59 518 | 0–30 | 0 |
| MoCA | 13 729 | 50 551 | 0–30 | 0 |
| CDR | 22 651 | 86 086 | 0–3 | 0 |
| GDS | 22 165 | 75 804 | 0–15 | 0 |

| Medida | Resultado |
|---|---|
| Estado del puntaje | `VALIDO` 530 141 (100 %); `motivo_sin_puntuacion` siempre NULL |
| Evaluador | `EVALUADOR_CLINICO` en las 199 342 evaluaciones |
| Ventana CMAI/CSDD | 90 604 evaluaciones, todas con fin − inicio = 7 días y fin de ventana = fecha de evaluación |
| Intervalo CMAI | 90 días en 67 953 de 67 953 |
| Intervalo CSDD | 90 días en 67 953 de 67 953 |
| Intervalo MMSE | 5–1 084 días, prom. 177; 8 351 de 59 377 entre 75 y 105 |
| Intervalo entre visitas | 2–1 084 días, prom. 169 |
| Duplicados por (evaluación, instrumento) | 0 |
| Vínculos a sesión o exposición en `evaluacion_paciente` | 0 con participación · 0 con exposición |
| K2 de prueba | 22 651 pares; reducción **6,78**; respondedores (≥6) **44,9 %** |
| K3 de prueba | 22 651 pares; reducción **4,81**; basal >10: 22 651; cruzan a ≤10: 11 531 (**50,9 %**) |
| K5 de prueba | Promedio del último MMSE **20,0** (18 570 pacientes); variación **−1,22** |

## Agitación por turno (G01–G09, K07)

| Medida | Resultado |
|---|---|
| Cobertura | `OBSERVADO` 453 020 (100 %); tipo de turno: mañana 151 358 · tarde 150 769 · noche 150 893 |
| Total de episodios | 0 nulos; 50 109 ceros; máximo 5 |
| Turnos por paciente | 20 en los 22 651 pacientes |
| Pacientes por cantidad de trimestres con turnos | 2 trimestres: 19 965 · 3: 1 245 · 4: 1 441 |
| K7 de prueba | 22 651 pacientes; diferencia promedio **1,33** episodios por turno |

## Adherencia y vigencia (A01–A07, K04, D-16)

| Medida | Resultado |
|---|---|
| Estancia en el programa | 275–1 091 días, promedio 681 |
| Fecha de salida | Todas entre 2024-12-15 y 2024-12-31 |
| `estado_seguimiento` | `ACTIVO` en los 22 651 |
| Sesiones por paciente | 5–15, repartidas en 224–228 días |
| Semana 2023-07-24 a 2023-07-30 | 16 094 pacientes «en programa» · 1 013 con sesiones |
| Paciente-semana con sesión | 113 255; de ellas cumplen la dosis (>2 sesiones y ≥30 min) 68 527 = **60,5 %** |

## Seguridad y roles (T05–T07, D-17, D-23)

| Medida | Resultado |
|---|---|
| Roles / permisos / asignaciones | 4 / 16 / 25 |
| Usuarios | 9; contraseñas con `pbkdf2_` (118 caracteres) |
| Roles de base de datos distintos de `dbo` | Ninguno |
| Columnas FK sin índice | 26 (`agitacion_turno.id_responsable`, `cancion_artista.*`, `evaluacion_paciente.*`, `exposicion_musical.id_cancion`, `observacion_paciente.*`, `resultado_evaluacion.id_evaluacion_paciente`, `sesion_musical.*`, `visita_clinica.*`, entre otras) |
| Objetos programables propios | Ninguno (sin vistas, procedimientos, funciones ni triggers de negocio) |
| `perfil_genetico_paciente` | 20 040 filas (APOE) |
| `sintoma_visita` | AGITACION 106 517 · ANSIEDAD 106 418 · APATIA 106 419 · DEPRESION 106 330 |

## Fuentes consultadas en `Referencias/`

| Referencia | Para qué se usó |
|---|---|
| `Prot_SAP_000.pdf` (METRIcAL v3.0) | CMAI de 29 ítems en tres dominios con ventana de la semana previa; ABMI de 14 ítems; OERS de cinco dimensiones; ABS del MDS (4 ítems, 0–3); BIMS |
| `Cornell-Scale-for-Depression-in-Dementia-tool.pdf` | CSDD de 19 ítems con puntuación 0–2, «n/a» para no evaluable, cortes >10 y >18 |
| `ANEXO2.pdf` | MMSE con puntuación máxima de 30 |
| `main.pdf` (HOMESIDE) | Diario de cuidador, NPI-Q, MADRS, QoL-AD |
| `journal.pone.0270682.pdf` (ALMUTH) | Gold-MSI y calendario de evaluación |
| `WJP-2-26.pdf` (Gerdner 2012), `nihms-1778174.pdf` (McCreedy 2022) | Protocolo de música individualizada y resultados de METRIcAL |
| `Biological Psychiatry_20261126.zip` | Solo se listó el contenido (16 PDF de la revista); no se extrajo, no es necesario para este cruce |

No se accedió a ningún enlace externo.
