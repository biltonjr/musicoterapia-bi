# Verificación de los KPI de la hoja maestra contra el OLTP actual

**Fecha:** 2026-11-26 · **OLTP:** `BD_Musicoterapia_Alzheimer` (sin modificar) · **Script:** [`Cumplimiento/sql/verificacion_kpis.sql`](../Cumplimiento/sql/verificacion_kpis.sql) (solo lectura; se ejecutó sin errores).

**Criterio.** Un KPI «se puede obtener» si su fórmula global (4.3) y sus cortes por dimensión (matriz de 4.5, «Sí» y «Parcial») se calculan solo con datos del OLTP, sin suponer información que la base no guarda. Los cálculos del datamart no se hicieron; solo se comprobó que el dato alcanza.

## Resultado

| KPI | ¿Se obtiene? | Valor de prueba | Cortes verificados | Salvedad |
|---|---|---|---|---|
| K1 Tasa de respuesta emocional positiva | **Sí** | 60,3 % (159 908 / 265 346) | Sexo, año-trimestre, actividad, modalidad, cargo del cuidador, género, lista, época | — |
| K2 Reducción promedio de agitación (CMAI) | **Sí, la fórmula global.** **No «por grupo de conductas».** | 6,78 puntos; 44,9 % respondedores (22 651 pares) | Sexo, año, actividad predominante, dosis (sesiones recibidas) | Los «Campos» de K2 piden CMAI por grupo; el OLTP solo guarda el total (0 columnas de subpuntaje). **Afectado parcialmente.** |
| K3 Reducción promedio de síntomas depresivos (CSDD) | **Sí** | 4,81 puntos; 11 531 de 22 651 cruzan el corte (50,9 %) | Año; mismas fechas que el CMAI en los 22 651 pares | — |
| K4 Tasa de adherencia a la intervención | **No de forma fiable** | Entre 3,1 % y 60,5 % según el denominador | — | El OLTP no distingue «en intervención sin sesiones» de «fuera de intervención». **Afectado.** |
| K5 Puntaje cognitivo promedio (MMSE) | **Sí** | Promedio del último MMSE 20,0 (18 570 pacientes); variación −1,22 (17 852) | Sexo, etapa (estado cognitivo), año | 4 081 pacientes no tienen ningún MMSE válido (18 %). |
| K6 Tiempo promedio de respuesta emocional | **Sí** | 2,76 min; 26,5 % sin respuesta (159 908 con latencia) | Actividad, cargo del cuidador, género, año | — |
| K7 Reducción promedio de episodios de agitación | **Sí** | 1,33 episodios por turno (22 651 pacientes) | Sexo, tipo de turno, cargo del responsable | La relación con la música es «Parcial», como dice la matriz: 22 849 de 49 429 paciente-trimestres (46 %) tienen alguna sesión documentada y 52 704 de 453 020 turnos (11,6 %) coinciden con una sesión el mismo día. |

Los vínculos «Parcial» de la matriz 4.5 sí existen en el OLTP: las 22 651 evaluaciones con par válido (CMAI y CSDD) tienen sesiones registradas entre la basal y el último seguimiento (12,1 sesiones y 310 minutos en promedio), de modo que la exposición musical y el responsable se asocian «a través del historial de sesiones», tal como indica la hoja maestra.

## Afectados: detenidas las operaciones

### K4. Tasa de adherencia a la intervención

La fórmula pide «total de pacientes en intervención de esa semana» como denominador. El OLTP guarda sesiones y minutos (el numerador se calcula: **68 527** paciente-semanas cumplen más de 2 sesiones y 30 minutos), pero no guarda quién está «en intervención» cada semana. Según qué se tome como denominador, el resultado cambia por un factor de 20:

| Denominador posible | Paciente-semanas | K4 |
|---|---:|---:|
| A. Pacientes inscritos entre `fecha_ingreso_programa` y `fecha_salida_programa` | 2 229 053 | 3,1 % |
| B. Solo las semanas con al menos una sesión | 113 255 | 60,5 % |
| C. Semanas entre la primera y la última sesión de cada paciente | 747 483 | 9,2 % |

Por qué no es un caso de elegir y seguir:
- La inscripción (A) dura 681 días en promedio, pero las sesiones de cada paciente ocupan solo 224–228 días y son 5–15 en total. `estado_seguimiento` es `ACTIVO` en los 22 651 pacientes aunque todos tienen fecha de salida.
- B excluye justo a quienes no recibieron sesión, que son los casos que K4 debe detectar.
- Cada paciente tiene unas 12 sesiones repartidas en unas 32 semanas (una cada 2,7 semanas) y nunca más de 3 en una semana: la mayoría de las semanas tiene cero sesiones, y el criterio de dosis («más de 2 sesiones») solo puede cumplirse con exactamente 3.
- FR04 de la hoja maestra (vigencia, cobertura, «cero sesiones confirmado», «indeterminada») no tiene equivalente en el OLTP.

**Operaciones detenidas:** FR04 (formulario), KPI 4 en 4.3, fila de K4 en 4.5, grano «Adherencia» en 4.6, Figura 2, RP03 en 4.4 y 4.8. Quedan sin tocar.

**Decisión que necesito:** ¿qué denominador (A, B o C) o qué otra definición de «en intervención» se adopta? Sin cambiar la base, mi recomendación es **C**, porque aproxima la vigencia de la intervención con datos reales; el cambio de significado se anotaría en KPI 4 y en FR04. Si prefieres que el OLTP registre la vigencia semanal, eso exige modificarlo.

### K2. «Por grupo de conductas»

Solo la parte «CMAI por grupo de conductas» de los Campos de K2 no se puede obtener. La reducción global y los respondedores sí. FR05 nunca transcribió subpuntajes, de modo que la adaptación de FR05 no la toca; **no se modificó el texto de KPI 2.**

**Decisión que necesito:** ¿quitar «por grupo de conductas» de los Campos de KPI 2 (queda coherente con el OLTP), o se mantiene como requisito pendiente?

## KPI que siguen adelante

K1, K3, K5, K6, K7 y la fórmula global de K2 se obtienen con el OLTP actual. La adaptación de los formularios se hizo sobre esa base; ver [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md).
