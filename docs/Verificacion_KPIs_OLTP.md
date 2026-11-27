# Verificación de los KPI de la hoja maestra contra el OLTP actual

**Fecha:** 2026-11-26 · **OLTP:** `BD_Musicoterapia_Alzheimer` (sin modificar) · **Script:** [`Cumplimiento/sql/verificacion_kpis.sql`](../Cumplimiento/sql/verificacion_kpis.sql) (solo lectura; se ejecuta sin errores).

**Criterio.** Un KPI «se puede obtener» si su fórmula global (4.3) y sus cortes por dimensión (matriz de 4.5, «Sí» y «Parcial») se calculan solo con datos del OLTP, sin suponer información que la base no guarda. Los cálculos del datamart no se hicieron; solo se comprobó que el dato alcanza.

## Resultado

| KPI | ¿Se obtiene? | Valor de prueba | Cortes verificados | Salvedad |
|---|---|---|---|---|
| K1 Tasa de respuesta emocional positiva | **Sí** | 60,3 % (159 908 / 265 346) | Sexo, año-trimestre, actividad, modalidad, cargo del cuidador, género, lista, época | — |
| K2 Reducción promedio de agitación (CMAI) | **Sí** (tras quitar «por grupo de conductas») | 6,78 puntos; 44,9 % respondedores (22 651 pares) | Sexo, año, actividad predominante, dosis (sesiones recibidas) | El OLTP guarda solo el CMAI total; «por grupo» se retiró de los campos del KPI 2 (decisión del 2026-11-26). |
| K3 Reducción promedio de síntomas depresivos (CSDD) | **Sí** | 4,81 puntos; 11 531 de 22 651 cruzan el corte (50,9 %) | Año; mismas fechas que el CMAI en los 22 651 pares | — |
| K4 Tasa de adherencia a la intervención | **Sí** (con la opción C) | **9,2 %** (68 527 de 747 483 paciente-semanas) | Año-trimestre, sexo, actividad, modalidad, cargo del cuidador | Depende de la definición de «en intervención» adoptada el 2026-11-26 (ver abajo). |
| K5 Puntaje cognitivo promedio (MMSE) | **Sí** | Promedio del último MMSE 20,0 (18 570 pacientes); variación −1,22 (17 852) | Sexo, etapa (estado cognitivo), año | 4 081 pacientes no tienen ningún MMSE válido (18 %). |
| K6 Tiempo promedio de respuesta emocional | **Sí** | 2,76 min; 26,5 % sin respuesta (159 908 con latencia) | Actividad, cargo del cuidador, género, año | — |
| K7 Reducción promedio de episodios de agitación | **Sí** | 1,33 episodios por turno (22 651 pacientes) | Sexo, tipo de turno, cargo del responsable | La relación con la música se resuelve con las sesiones del mismo trimestre; desde el 2026-11-26 la matriz la marca «Sí» (ver `Relaciones_Parciales_KPI_Dimensiones.md`). |

Los vínculos que la matriz 4.5 marcaba «Parcial» (hoy «Sí», con reglas de vínculo) existen en el OLTP: las 22 651 evaluaciones con par válido (CMAI y CSDD) tienen sesiones registradas entre la basal y el último seguimiento (12,1 sesiones y 310 minutos en promedio), de modo que la exposición musical y el responsable se asocian a través del historial de sesiones.

## Primera verificación: K4 y K2 no se obtenían tal como estaban escritos

### K4. Tasa de adherencia a la intervención

La fórmula pide «total de pacientes en intervención de esa semana» como denominador. El OLTP guarda sesiones y minutos (el numerador se calcula: **68 527** paciente-semanas cumplen más de 2 sesiones y 30 minutos), pero no guarda quién está «en intervención» cada semana. Según el denominador, el resultado cambiaba por un factor de 20:

| Denominador posible | Paciente-semanas | K4 |
|---|---:|---:|
| A. Pacientes inscritos entre `fecha_ingreso_programa` y `fecha_salida_programa` | 2 229 053 | 3,1 % |
| B. Solo las semanas con al menos una sesión | 113 255 | 60,5 % |
| C. Semanas entre la primera y la última sesión de cada paciente | 747 483 | 9,2 % |

Motivos para no elegir A ni B: la inscripción dura 681 días en promedio pero las sesiones de cada paciente ocupan 224–228 días (5–15 sesiones); `estado_seguimiento` es `ACTIVO` en los 22 651 pacientes aunque todos tienen fecha de salida; B excluye justo a quienes no recibieron sesión; y cada paciente tiene unas 12 sesiones en unas 32 semanas (una cada 2,7 semanas) y nunca más de 3 en una semana.

### K2. «Por grupo de conductas»

El OLTP no tiene subpuntajes del CMAI (0 columnas); solo el total.

## Decisión del 2026-11-26

- **K4: se adopta la opción C.** Un paciente está en intervención en una semana ISO si esa semana queda entre la semana de su primera sesión y la de su última sesión registradas, ambas incluidas. Se modificaron la definición de KPI 4, el grano «Adherencia», FR04 (ahora un resumen calculado de FR03), la nota de la Figura 2 y RP03. Detalle en [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md).
- **K2: se quita «por grupo de conductas»** de los campos del KPI 2 (tabla resumen y ficha del KPI).

### K4 con la opción C (resultados de prueba)

| Medida | Resultado |
|---|---|
| K4 global | **9,17 %**: 68 527 cumplen de 747 483 paciente-semanas en intervención |
| Semanas en intervención sin sesión | 634 228 (84,8 %); cuentan como «no cumple» |
| Ejemplo semanal, semana del 2023-07-24 | 6 576 pacientes en intervención, 638 cumplen (9,7 %) |
| Por año-trimestre | Entre 8,6 % y 12,4 % (2022-T1 a 2024-T3); 2024-T4 tiene solo 1 683 paciente-semanas |
| Por sexo | Femenino 9,3 % · masculino 9,0 % |
| Por actividad de la sesión más reciente | Escucha 9,9 % · estimulación sensorial 9,2 % · canto 8,1 % |
| Por modalidad de la sesión más reciente | Individual 15,1 % · grupal 0,0 % |
| Por cargo del responsable de la sesión más reciente | Cuidador asistencial 11,2 % · enfermero 11,3 % · terapeuta 5,9 % |

Para que K4 conserve el «Sí» de la matriz 4.5 en Intervención y Cuidador, las semanas sin sesión toman la actividad y el responsable de **la sesión más reciente del paciente**. Con la opción C todas las paciente-semanas tienen una sesión previa, por lo que ninguna queda sin asignar (0 de 747 483).

El valor bajo es consecuencia de los datos y de la dosis: con una sesión cada 2,7 semanas, solo las semanas con 3 sesiones cumplen. El corte por modalidad (grupal 0,0 %) refleja que en toda semana que cumple la sesión más reciente es individual, mientras que todas las semanas con sesión incluyen al menos una grupal; conviene leerlo con cuidado.

## KPI que se obtienen con el OLTP actual

Los siete: K1 a K7. La adaptación de los formularios se hizo sobre esa base; ver [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md).
