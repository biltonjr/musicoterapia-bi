# Verificación de los KPI de la hoja maestra contra el OLTP actual

**Fecha:** 2026-11-26 · **OLTP:** `BD_Musicoterapia_Alzheimer` · **Script:** [`Cumplimiento/sql/verificacion_kpis.sql`](../Cumplimiento/sql/verificacion_kpis.sql) (solo lectura; se ejecuta sin errores, unos 40 s).

> **Los valores de esta página son los del OLTP tras D-22 a D-25** (datos regenerados con estados y respuestas variados; ver [`Cambios_OLTP_D18_D25.md`](Cambios_OLTP_D18_D25.md)). La primera verificación, hecha sobre los datos originales, se conserva abajo para comparar y está marcada «antes de D-22». Los resultados son de prueba: los datos son sintéticos.

**Criterio.** Un KPI «se puede obtener» si su fórmula global (4.3) y sus cortes por dimensión (matriz de 4.5, todas «Sí») se calculan solo con datos del OLTP, sin suponer información que la base no guarda. Los cálculos del datamart no se hicieron; solo se comprobó que el dato alcanza.

## Resultado

| KPI | ¿Se obtiene? | Valor de prueba (tras D-22) | Antes de D-22 | Cortes verificados | Salvedad |
|---|---|---|---|---|---|
| K1 Tasa de respuesta emocional positiva | **Sí** | 60,3 % (147 005 / 243 940) | 60,3 % (159 908 / 265 346) | Sexo, año-trimestre, actividad, modalidad, cargo del cuidador, género, lista, época | La experiencia «no sabe» y las vacías no entran en el denominador. |
| K2 Reducción promedio de agitación (CMAI) | **Sí** (sin «por grupo de conductas») | 6,77 puntos; 44,9 % respondedores (21 443 pares válidos) | 6,78 puntos (22 651 pares) | Sexo, año, actividad predominante, dosis (sesiones recibidas) | El OLTP guarda solo el CMAI total. 1 208 pares dejan de ser válidos por evaluaciones «no evaluable» o «no consta». |
| K3 Reducción promedio de síntomas depresivos (CSDD) | **Sí** | 4,81 puntos; 10 901 de 21 443 cruzan el corte (50,8 %) | 4,81 puntos; 50,9 % | Año; mismas fechas que el CMAI en los 21 443 pares | — |
| K4 Tasa de adherencia a la intervención | **Sí** (opción C) | **9,07 %** (64 433 de 710 378 paciente-semanas; regla unificada en ≥ 1 800 s efectivos; antes con `DATEDIFF(minute)`: 9,06 %, 64 366) | 9,2 % (68 527 de 747 483) | Año-trimestre, sexo, actividad, modalidad, cargo del cuidador | Depende de la definición de «en intervención» adoptada el 2026-11-26. |
| K5 Puntaje cognitivo promedio (MMSE) | **Sí** | Promedio del último MMSE 20,0 (17 727 pacientes); variación −1,23 (16 969) | 20,0 (18 570); −1,22 (17 852) | Sexo, etapa (estado cognitivo), año | 4 924 pacientes sin ningún MMSE válido (21,7 %; antes 18 %). |
| K6 Tiempo promedio de respuesta emocional | **Sí** | 2,66 min; 31,7 % sin respuesta (138 569 con latencia) | 2,76 min; 26,5 % | Actividad, cargo del cuidador, género, año | El 31,7 % sale de las participaciones sin respuesta observada entre las que no faltaron. |
| K7 Reducción promedio de episodios de agitación | **Sí** | 1,33 episodios por turno (20 192 pacientes) | 1,33 (22 651) | Sexo, tipo de turno, cargo del responsable | Solo cuentan los turnos con cobertura «observado». Los turnos «no observado» (18 012) y «observación parcial» (31 901) no entran. |

## Efecto de los criterios de inclusión (D-20)

Cada KPI se calculó con todos los pacientes y solo con los incluidos (19 295 de 22 651; criterios en 4.1 de la hoja maestra):

| KPI | Todos | Incluidos | Base (incluidos) |
|---|---:|---:|---:|
| K1 (%) | 60,26 | 62,71 | 210 272 |
| K2 (puntos) | 6,77 | 7,38 | 18 305 |
| K3 (puntos) | 4,81 | 5,18 | 18 305 |
| K4 (%) | 9,07 | 9,35 | 605 216 |
| K5 (puntaje) | 20,01 | 19,65 | 16 034 |
| K6 (minutos) | 2,66 | 2,54 | 122 051 |
| K7 (episodios) | 1,33 | 1,49 | 17 214 |

Los criterios cambian los valores de forma visible; por eso se aplican como marca en el datamart y los informes usan por defecto a los incluidos.

## Vínculos de la matriz 4.5 (antes «Parcial»), con los datos actuales

Cobertura medida con [`Cumplimiento/sql/cobertura_relaciones_parciales.sql`](../Cumplimiento/sql/cobertura_relaciones_parciales.sql); detalle en [`Relaciones_Parciales_KPI_Dimensiones.md`](Relaciones_Parciales_KPI_Dimensiones.md).

| Vínculo | Cobertura tras D-22 | Antes de D-22 |
|---|---:|---:|
| K2 y K3 × Música y Cuidador (sesiones entre basal y último seguimiento) | 96,8 % de 21 443 pares (11,5 sesiones, 295 minutos en promedio) | 100 % |
| K5 × Intervención (sesiones acumuladas hasta el último MMSE) | 93,4 % de 17 727 pacientes | 96,6 % |
| K7 × Música (sesiones del mismo trimestre) | 93,5 % de 47 669 paciente-trimestres | 98,0 % |

Los pares sin sesiones (693 en K2 y K3) caen en los miembros «Sin exposición documentada» y «Sin responsable documentado», que la hoja maestra ya define.

## Primera verificación: K4 y K2 no se obtenían tal como estaban escritos (antes de D-22)

### K4. Tasa de adherencia a la intervención

La fórmula pide «total de pacientes en intervención de esa semana» como denominador. El OLTP guarda sesiones y minutos, pero no guarda quién está «en intervención» cada semana. Según el denominador, el resultado cambiaba por un factor de 20. Se muestran los valores originales y los de hoy:

| Denominador posible | Paciente-semanas (antes) | K4 (antes) | Paciente-semanas (hoy) | K4 (hoy) |
|---|---:|---:|---:|---:|
| A. Pacientes inscritos entre `fecha_ingreso_programa` y `fecha_salida_programa` | 2 229 053 | 3,1 % | 2 229 053 | 2,9 % |
| B. Solo las semanas con al menos una sesión | 113 255 | 60,5 % | 107 840 | 59,7 % |
| C. Semanas entre la primera y la última sesión de cada paciente | 747 483 | 9,2 % | 710 378 | 9,1 % |

Motivos para no elegir A ni B: la inscripción dura 681 días en promedio pero las sesiones de cada paciente ocupan unos 225 días; `estado_seguimiento` era `ACTIVO` en los 22 651 pacientes aunque todos tienen fecha de salida (hoy es `EGRESADO` para todos; ver `Cambios_OLTP_D18_D25.md`); B excluye justo a quienes no recibieron sesión; y cada paciente tiene unas 12 sesiones en unas 32 semanas (una cada 2,7 semanas) y nunca más de 3 en una semana.

### K2. «Por grupo de conductas»

El OLTP no tiene subpuntajes del CMAI (0 columnas); solo el total.

## Decisión del 2026-11-26

- **K4: se adopta la opción C.** Un paciente está en intervención en una semana ISO si esa semana queda entre la semana de su primera sesión y la de su última sesión registradas, ambas incluidas. Se modificaron la definición de KPI 4, el grano «Adherencia», FR04 (ahora un resumen calculado de FR03), la nota de la Figura 2 y RP03. Detalle en [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md).
- **K2: se quita «por grupo de conductas»** de los campos del KPI 2 (tabla resumen y ficha del KPI).
- **Una participación «ausente» no es sesión recibida.** Desde D-22 las ausencias no tienen exposiciones ni observaciones, y no cuentan para la primera y la última sesión de K4 ni para la dosis de K2.

### K4 con la opción C (tras D-22)

| Medida | Resultado |
|---|---|
| K4 global | **9,07 %**: 64 433 cumplen de 710 378 paciente-semanas en intervención (≥ 3 sesiones y ≥ 1 800 s efectivos) |
| Semanas en intervención sin sesión | 602 538 (84,8 %); cuentan como «no cumple» |
| Ejemplo semanal, semana del 2023-07-24 | 6 289 pacientes en intervención, 607 cumplen (9,7 %) |
| Por año-trimestre | Entre 8,5 % y 12,2 % (2022-T1 a 2024-T3); 2024-T4 tiene solo 1 551 paciente-semanas (25,0 %) |
| Por sexo | Femenino 9,2 % · masculino 8,9 % |
| Por actividad de la sesión más reciente | Escucha 9,8 % · estimulación sensorial 9,1 % · canto 8,0 % |
| Por modalidad de la sesión más reciente | Individual 15,0 % · grupal 0,0 % |
| Por cargo del responsable de la sesión más reciente | Cuidador asistencial 11,1 % · enfermero 11,1 % · terapeuta 5,8 % |

Para que K4 conserve el «Sí» de la matriz 4.5 en Intervención y Cuidador, las semanas sin sesión toman la actividad y el responsable de **la sesión más reciente del paciente**. Con la opción C todas las paciente-semanas tienen una sesión previa, por lo que ninguna queda sin asignar (0 de 710 378).

El valor bajo es consecuencia de los datos y de la dosis: con una sesión cada 2,7 semanas, solo las semanas con 3 sesiones cumplen. El corte por modalidad (grupal 0,0 %) refleja que en toda semana que cumple la sesión más reciente es individual, mientras que todas las semanas con sesión incluyen al menos una grupal; conviene leerlo con cuidado.

## KPI que se obtienen con el OLTP actual

Los siete: K1 a K7. La adaptación de los formularios se hizo sobre esa base; ver [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md).
