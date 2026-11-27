# Comparación: lo que dice la Hoja Maestra vs lo implementado en el OLTP

**Hoja maestra:** `BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md` · **OLTP:** `BD_Musicoterapia_Alzheimer` (SQL Server 2025, `localhost`) · **Revisión:** 2026-11-26.
Esquema completo en `Esquema_OLTP.md`. La columna **Ítem** remite al checklist (`01_Checklist_Cumplimiento.md`). Estados: ☑ cumple · ◐ parcial · ☐ no cumple.
Los datamarts, sus medidas y dimensiones no se comparan: se esperan en otra base de datos.

---

## 1. Inventario: de la hoja maestra a las tablas del OLTP

| Concepto de la hoja maestra | Tablas del OLTP | Observación |
|---|---|---|
| Paciente (FR01, 4.2.1) | `paciente`, `visita_clinica`, `diagnostico_paciente`, `medicamento_paciente_visita` + `medicamento` | Los datos clínicos cuelgan de la visita. Faltan preferencias musicales, antecedentes, tabaquismo y Gold-MSI. |
| Música y estímulo (FR02, 4.2.2) | `cancion`, `artista_musical`, `cancion_artista`, `etiqueta_musical`, `cancion_etiqueta`, `lista_reproduccion`, `lista_reproduccion_cancion`, `exposicion_musical` | Cubre el catálogo y el uso por participante. |
| Sesión por participante (FR03, 4.2.3) | `sesion_musical`, `participacion_sesion`, `observacion_paciente`, `clasificacion_observacion` | Una fila de `participacion_sesion` = el grano de la hoja maestra. |
| Control semanal (FR04) | **ninguna** | No hay tabla. |
| Evaluaciones periódicas (FR05–FR07, 4.2.4) | `evaluacion_paciente`, `resultado_evaluacion`, `instrumento_evaluacion` | Solo MMSE, CMAI, CSDD, GDS y CDR de los instrumentos de 4.2.4 (más MoCA, no previsto). |
| Agitación por turno (FR08) | `agitacion_turno` | Solo total por turno; sin episodios. |
| Cuidador / evaluador / observador / responsable | `usuario_sistema`, `rol_sistema`, `permiso`, `rol_permiso` | Seguridad a nivel de aplicación; no hay roles de base de datos. |
| No previsto en la hoja maestra | `perfil_genetico_paciente`, `centro_atencion`, `sintoma_visita`, `caracteristica_musical`, `valor_caracteristica_cancion` | Ver sección 8. |

## 2. FR01 · Perfil y preferencias musicales

| Campo de la hoja maestra | Valores o escala | OLTP | Estado | Ítem |
|---|---|---|---|---|
| Código de paciente / fecha de registro | Código anonimizado | `paciente.codigo_paciente`; la fecha de registro se aproxima con `fecha_ingreso_programa` | ◐ | P01, P17 |
| Edad / sexo registrado | Número / categoría | `visita_clinica.edad_paciente_en_visita`; `paciente.sexo` | ☑ | P02, P03 |
| Diagnóstico registrado / código CIE-10 | Texto / código CIE-10 | `diagnostico_paciente.nombre_diagnostico`; **sin CIE-10** | ◐ | P04, P05 |
| Etapa registrada / fuente | Leve · Moderada · Otra · No consta + fuente | `diagnostico_paciente.estado_cognitivo` = `DETERIORO_LEVE` \| `DEMENCIA`; sin fuente | ◐ | P09 |
| Etapa o gravedad (4.2.1) | CDR; MMSE; BIMS | CDR ☑, MMSE ☑, BIMS ☐ | ◐ | P06–P08 |
| Medicación, si consta | Antipsicóticos · antidepresivos · ansiolíticos · ninguna · no consta | `medicamento_paciente_visita` → `medicamento.nombre_medicamento`; sin clase terapéutica; «ninguna» ≠ «no consta» no distinguible | ◐ | P11 |
| Educación | Categorías | `visita_clinica.anios_educacion_completados` (años) | ◐ | P10 |
| Tabaquismo | Texto o categorías | — | ☐ | P13 |
| Antecedentes / enfermedades previas | Texto o categorías | — | ☐ | P12 |
| Gold-MSI | Puntaje | — | ☐ | P14 |
| Fuente de las preferencias | Paciente · Familiar · Cuidador · Otra | — | ☐ | P16 |
| Antecedentes musicales (lugar de nacimiento, dónde vivió, instrumento o coro) | Texto | — | ☐ | P15 |
| Géneros, artistas o canciones preferidos | Texto | — | ☐ | P16 |
| Música que prefiere evitar | Texto | — | ☐ | P16 |
| Observaciones / código del responsable | Texto / código | `paciente.id_usuario_registro` (responsable); observaciones — | ◐ | P17, P18 |

## 3. FR02 · Música utilizada en la sesión

| Campo de la hoja maestra | OLTP | Estado | Ítem |
|---|---|---|---|
| Código de paciente / código de sesión | `participacion_sesion` (`id_paciente`, `id_sesion_musical`) → `paciente.codigo_paciente`, `sesion_musical.codigo_sesion` | ☑ | M07 |
| Fecha / responsable | `sesion_musical.fecha_hora_inicio_sesion`, `id_responsable` | ☑ | M08 |
| Uso de música: pista identificada · lista identificada · música sin detalle · sesión sin música | Pista = `exposicion_musical`; lista = `sesion_musical.id_lista_reproduccion`; «sin detalle» y «sin música» no representables | ◐ | M11 |
| Código o título de pista / lista | `cancion.titulo_cancion`; `lista_reproduccion.nombre_lista_reproduccion` | ☑ | M01, M06 |
| Artista · álbum · género | `artista_musical` vía `cancion_artista`; `cancion.nombre_album`; `etiqueta_musical` (GENERO) vía `cancion_etiqueta` | ☑ | M01–M03 |
| Duración de pista · reproducciones | Derivadas de `exposicion_musical` (inicio y fin; conteo) | ☑ | M05 |
| Época (4.2.2) | `cancion.anio_publicacion` | ☑ | M04 |
| Tipo de actividad (4.2.2) | `sesion_musical.tipo_actividad` (`ESCUCHA`, `CANTO`, `ESTIMULACION_SENSORIAL`) | ◐ | M10 |

## 4. FR03 · Diario de sesión

| Campo de la hoja maestra | Valores en la hoja maestra | OLTP | Valores en el OLTP | Estado | Ítem |
|---|---|---|---|---|---|
| Código de sesión / paciente / cuidador | — | `codigo_sesion`, `id_paciente`, `sesion_musical.id_responsable` | — | ☑ | S01, S02 |
| Fecha / inicio / fin | Fecha; hora | `sesion_musical.fecha_hora_inicio_sesion/fin_sesion`; ingreso/salida por participante | datetime2 | ☑ | S03 |
| Asistencia | Asistió · No asistió | `participacion_sesion.estado_participacion` | `COMPLETA`, `INTERRUMPIDA`, `AUSENTE` | ☑ | S04 |
| Modalidad | Individual · Grupal | `sesion_musical.modalidad_sesion` | `INDIVIDUAL`, `GRUPAL` | ☑ | S05 |
| Tipo de actividad | Escucha · Canto · Estimulación sensorial · Otra o combinada | `sesion_musical.tipo_actividad` | sin «otra o combinada» | ◐ | M10 |
| Experiencia durante la sesión | Negativa · Neutra · Positiva · No sabe | `experiencia_sesion` | `NEGATIVA`, `NEUTRA`, `POSITIVA`, `NO_SABE` | ☑ | S06 |
| Efecto durante el resto del día | Negativo · Neutro · Positivo · No sabe | `efecto_resto_dia` | `NEGATIVO`, `NEUTRO`, `POSITIVO`, `NO_SABE` | ☑ | S07 |
| Comentarios | Texto libre | `comentarios` | nvarchar(500) | ☑ | S08 |
| Hora de inicio de la música / sin música / hora no registrada | Hora + 2 marcas | `sesion_musical.fecha_hora_inicio_musica`; marcas — | — | ◐ | S09, S10 |
| Primera respuesta positiva | Observada · Sin respuesta observada · No se observó | `estado_respuesta_positiva` | `OBSERVADA`, `SIN_RESPUESTA`, `NO_OBSERVADA` | ☑ | S11 |
| Hora de primera respuesta / minutos | Hora; minutos (vacío si no hay respuesta; 0 = inmediata) | `fecha_hora_primera_respuesta`, `minutos_hasta_primera_respuesta` | decimal(6,2), NULL sin respuesta | ☑ | S12, S13 |
| Puntaje breve de agitación | 4 grupos de 0–4; total 0–16, antes y después | `puntaje_agitacion_antes/despues` | solo total, 0–16 | ◐ | S14, S15 |
| Tipo de respuesta observada | Sonrisa, canto, movimiento, calma | `clasificacion_observacion.nombre_respuesta_observada` | 6 valores sin catálogo | ☑ | S16 |
| Observación directa ≤5 min | OERS, ABMI, MPES | `observacion_paciente.tipo_observacion` | solo `RESPUESTA_EMOCIONAL` | ☐ | S17 |
| Observador entrenado | Rol | `observacion_paciente.id_observador` | sin marca de entrenamiento | ◐ | S18 |

## 5. FR04 · Control semanal de adherencia

| Campo de la hoja maestra | OLTP | Estado | Ítem |
|---|---|---|---|
| Paciente / programa / responsable | — (no existe la tabla) | ☐ | A01, A07 |
| Semana ISO y fechas | Derivable de las fechas de sesión | ◐ | A01 |
| Vigencia en la semana (en / fuera de intervención) | Solo `paciente.fecha_ingreso/salida_programa` | ◐ | A02 |
| Cobertura del registro (completa · insuficiente · cero sesiones confirmado) | — | ☐ | A03 |
| Sesiones realizadas / minutos acumulados | Derivables de `participacion_sesion` + `sesion_musical` | ☑ | A04 |
| Clasificación semanal (cumple · no cumple · indeterminada) | No almacenada; «indeterminada» no derivable | ◐ | A06 |

## 6. FR05 CMAI · FR06 CSDD · FR07 MMSE

| Campo de la hoja maestra | OLTP | Estado | Ítem |
|---|---|---|---|
| Código del paciente / fecha | `evaluacion_paciente.id_paciente`, `fecha_hora_evaluacion` | ☑ | E01 |
| Evaluador | `evaluacion_paciente.id_evaluador` | ☑ | E01 |
| Etapa de evaluación: inicial · seguimiento | `momento_evaluacion` (CHECK `INICIAL` \| `SEGUIMIENTO`) | ☑ | E02 |
| Instrumento y versión o idioma | `resultado_evaluacion.id_instrumento_evaluacion`; versión/idioma — | ◐ | E16 |
| Ventana observada / informante (CMAI); informante / periodo (CSDD) | `ventana_inicio_fecha`, `ventana_fin_fecha` (8 días inclusivos); informante — | ◐ | E04, E07 |
| Puntaje total / rango (CMAI 29–203 · CSDD 0–38 · MMSE 0–30) | `resultado_evaluacion.puntuacion_obtenida`; rangos en `instrumento_evaluacion` | ☑ | E03, E06, E08 |
| Estado del puntaje: válido · no evaluable · no consta | `estado_puntaje` (CHECK) | ☑ | E15 |
| Código del formulario aplicado | — | ☐ | E17 |
| Observaciones | — | ☐ | E18 |
| CMAI por grupo de conductas (KPI 2) | — | ☐ | E05 |

### Instrumentos de 4.2.4 vs `instrumento_evaluacion`

| Instrumento (hoja maestra) | Escala en la hoja maestra | En el OLTP | Estado |
|---|---|---|---|
| CMAI | 29 ítems, 1–7, total 29–203, ventana de 1 semana | `CMAI` 29–203 | ☑ |
| CSDD | 19 ítems 0–2, total 0–38 | `CSDD` 0–38 | ☑ |
| MMSE | 0–30 | `MMSE` 0–30 | ☑ |
| CDR | Etapa | `CDR` 0–3 | ☑ |
| GDS (opcional) | Según escala | `GDS` 0–15 | ☑ |
| BIMS | Etapa | — | ☐ |
| NPI-Q | 12 dominios; gravedad 0–36; malestar 0–60 | — | ☐ |
| PAS | 4 grupos 0–4; total 0–16 | — | ☐ |
| Conducta agresiva del MDS | 4 ítems 0–3 | — | ☐ |
| QoL-AD | 13–52 | — | ☐ |
| MADRS, Lawton (opcionales) | Según escala | — | ☐ |
| Gold-MSI | Puntaje | — | ☐ |
| — (no está en la hoja maestra) | — | `MOCA` 0–30 | extra |

## 7. FR08 · Episodios de agitación por turno

| Campo de la hoja maestra | OLTP | Estado | Ítem |
|---|---|---|---|
| Código del paciente / responsable | `agitacion_turno.id_paciente`, `id_responsable` | ☑ | G01 |
| Fecha / turno | `fecha_turno`; `tipo_turno` (`MANANA`, `TARDE`, `NOCHE`) | ☑ | G01 |
| Horario del turno | `hora_inicio_turno`, `hora_fin_turno` | ☑ | G02 |
| Cobertura: observado · parcial · no observado | `cobertura_observacion` (CHECK) | ☑ | G03 |
| Episodio n.º, inicio, fin o cese, descripción breve (hasta 6) | — (solo el total) | ☐ | G05 |
| Total de episodios (0 si observado sin episodios; vacío si no observado) | `total_episodios` NULL, CHECK ≥ 0 | ☑ | G04 |
| Observaciones | `observaciones` | ☑ | G06 |
| Una ficha por paciente y turno | UNIQUE(`id_paciente`,`fecha_turno`,`tipo_turno`) | ☑ | G07 |

## 8. KPI (4.3) vs campos clave disponibles

| KPI | Campos clave (hoja maestra) | Origen en el OLTP | ¿Alcanza? |
|---|---|---|---|
| K1 Tasa de respuesta emocional positiva | Experiencia durante la sesión | `participacion_sesion.experiencia_sesion` | ☑ |
| K2 Reducción promedio de agitación (CMAI) | CMAI total y por grupo; fechas; tipo de intervención; dosis | `resultado_evaluacion` (CMAI total), `fecha_hora_evaluacion`, `condicion_evaluada`; grupos —; dosis depende de FR04 | ◐ |
| K3 Reducción promedio de síntomas depresivos (CSDD) | CSDD total; fechas; tipo de intervención | `resultado_evaluacion` (CSDD), `fecha_hora_evaluacion` | ☑ |
| K4 Tasa de adherencia | Fecha, hora de inicio y de fin, tipo de actividad; pacientes en intervención esa semana | `sesion_musical` + `participacion_sesion`; denominador sin FR04 | ◐ |
| K5 Puntaje cognitivo promedio (MMSE) | MMSE total; fecha; evaluador | `resultado_evaluacion` (MMSE), `id_evaluador` | ☑ |
| K6 Tiempo promedio de respuesta emocional | Hora de inicio de la música; minutos hasta la primera respuesta | `sesion_musical.fecha_hora_inicio_musica`, `participacion_sesion.minutos_hasta_primera_respuesta` | ☑ |
| K7 Reducción promedio de episodios | Número de episodios por turno | `agitacion_turno.total_episodios` (+ cobertura para turnos válidos) | ☑ |

## 9. Matriz KPI × dimensión (4.5): ¿existe el vínculo en el OLTP?

| Dimensión | Origen en el OLTP | Vínculo directo | Observación |
|---|---|---|---|
| Paciente | `paciente`, `visita_clinica`, `diagnostico_paciente` | Sí, FK `id_paciente` en todas las fichas | Etapa y medicación parciales |
| Tiempo | Fechas de sesión, evaluación y turno | Sí | Año, trimestre, mes, fecha y semana ISO se derivan |
| Música | `exposicion_musical` → `cancion` | Sí en K1, K6 (sesión). «Parcial» en K2, K3, K7 | El vínculo evaluación ↔ exposición existe en el modelo (`evaluacion_paciente.id_exposicion_musical`) pero está sin poblar |
| Intervención | `sesion_musical.tipo_actividad`, `modalidad_sesion` | Sí en K1, K4, K6. «Parcial» en K2, K3, K5, K7 | `programa` (Figura 2) no existe |
| Cuidador | `sesion_musical.id_responsable`, `agitacion_turno.id_responsable`, `evaluacion_paciente.id_evaluador` | Sí en K1, K4, K6, K7. «Parcial» en K2, K3 | La hoja maestra pide «asignación y rol durante el periodo»; no hay tabla de asignación |

## 10. Quién registra: hoja maestra vs roles del OLTP

| «Quién registra» en la hoja maestra | Rol del OLTP | Permiso(s) | Estado |
|---|---|---|---|
| Administración (código de paciente) | `DIRECTOR` | `REGISTRAR_FR01_ALTA` | ☑ |
| Personal clínico (diagnóstico, etapa, medicación) | `CLINICO_EVALUADOR` | `REGISTRAR_FR01_CLIN` | ☑ |
| Familia y personal (historia y preferencias) | `TERAPEUTA` | `REGISTRAR_FR01_PREF` | ☐ (permiso sin tabla) |
| Personal (música, actividad) | `TERAPEUTA` | `REGISTRAR_FR02` | ☑ |
| Cuidador o personal (diario de sesión) | `CUIDADOR_ENFERMERO`, `TERAPEUTA` | `REGISTRAR_FR03` | ☑ |
| Personal (control semanal) | `TERAPEUTA` | `REGISTRAR_FR04` | ☐ (permiso sin tabla) |
| Evaluador (CMAI, CSDD, MMSE) | `CLINICO_EVALUADOR` | `REGISTRAR_FR05`, `FR06`, `FR07` | ☑ |
| Cuidador del turno (episodios) | `CUIDADOR_ENFERMERO` | `REGISTRAR_FR08` | ☑ |
| Observador entrenado (OERS, ABMI, MPES) | — | — | ☐ |
| Consulta de RP01–RP04 | Todos según rol | `VER_RP01`–`VER_RP04` | ☑ |

El OLTP asigna a `CUIDADOR_ENFERMERO` el alcance de datos `PROPIOS` y a los demás `GLOBAL`. La hoja maestra no define alcance de datos por rol; es una decisión de implementación, no una discrepancia.

## 11. Elementos del OLTP que la hoja maestra no prevé

| Elemento del OLTP | Contenido | Filas | Relación con la hoja maestra |
|---|---|---:|---|
| `perfil_genetico_paciente` | Genotipo APOE y cantidad de alelos e4 | 20 040 | No aparece en 4.1 ni 4.2.1. Es dato genético sensible. |
| `paciente.escenario`, `cancion.escenario`, permiso `VER_ESCENARIOS` | `HIBRIDO` (12 651 pacientes) / `SINTETICO_IA` (10 000 pacientes) | — | La hoja maestra solo habla de «datos simulados» en los ejemplos de 4.8. |
| `centro_atencion` + `visita_clinica.id_centro_atencion` | 36 centros geriátricos | 36 | La hoja maestra y el título hablan de «un centro geriátrico». |
| `sintoma_visita` | AGITACION, APATIA, ANSIEDAD, DEPRESION con severidad | 425 684 | No está en 4.2. La agitación y la depresión se miden con CMAI y CSDD. |
| `visita_clinica.estado_civil`, `tipo_residencia` | Categorías | 108 738 | No están en 4.2.1. |
| `caracteristica_musical`, `valor_caracteristica_cancion` | VALENCIA y ACTIVACION (1–9) | 377 + 377 | No están en 4.2.2. |
| `instrumento_evaluacion` `MOCA` | MoCA 0–30 | 64 280 visitas | No está en 4.2.4. |
| `diagnostico_paciente.tiene_diagnostico_alzheimer`, `papel_alzheimer_en_diagnostico` | Indicadores | 108 738 | No están en 4.2.1. |
| `cancion.tiene_letra`, `cancion_artista.funcion_artista`, `lista_reproduccion.objetivo_intervencion`, `indicaciones_uso` | Atributos descriptivos | — | No están en 4.2.2. |
| `evaluacion_paciente.nivel_evaluacion`, `condicion_evaluada` | `VISITA`; `CLINICA` / `INTERVENCION` | 199 342 | La hoja maestra no distingue estas condiciones; sirven al OLTP para separar MMSE/MoCA/CDR/GDS (visita) de CMAI/CSDD (intervención). |
| `usuario_sistema`, `rol_sistema`, `permiso`, `rol_permiso` | Seguridad de aplicación | 9 · 4 · 16 · 25 | La hoja maestra no describe seguridad. Contraseñas con PBKDF2. |
| `paciente.estado_seguimiento` | `ACTIVO` en los 22 651 pacientes | 22 651 | No está en la hoja maestra. |
