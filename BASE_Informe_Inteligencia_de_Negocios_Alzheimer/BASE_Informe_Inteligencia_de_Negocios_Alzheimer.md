**EXPERIENCIA CURRICULAR DE INTELIGENCIA DE NEGOCIOS**

**ESTIMULACIÓN MUSICAL Y SENSORIAL PERSONALIZADA PARA MEJORAR EL ESTADO DE ÁNIMO Y REDUCIR LA AGITACIÓN EN ADULTOS MAYORES CON ALZHEIMER LEVE A MODERADO: SISTEMA DE INTELIGENCIA DE NEGOCIOS PARA UNA RED DE CENTROS GERIÁTRICOS, 2022–2024**

**UNIVERSIDAD NACIONAL DE TRUJILLO**

Facultad de Ingeniería, Escuela de Ingeniería de Sistemas![](images/image1.png)

**ALUMNOS:**

- Gomez Rodriguez, Adrian Fernando
- Lucano Nieves, David Adrian
- Novoa Arce, Bilton Junior
- Pantoja Payajo, Fernando Olivert
- Quezada Rodríguez, Roberto Enrique
- Rojas Villegas, Geraldine Daniela
- Velasquez Díaz Takeshy Jesus

**DOCENTE:** Ing. Mendoza Rivera, Ricardo

Trujillo - Perú

2026

**ÍNDICE**

[**I. RESUMEN**](#i-resumen)

[**II. REALIDAD PROBLEMÁTICA**](#ii-realidad-problemática)

[2.1. Solución propuesta](#21-solución-propuesta)

[2.2. La brecha](#22-la-brecha)

[2.3. La necesidad de un sistema de BI](#23-la-necesidad-de-un-sistema-de-bi)

[**III. REQUERIMIENTOS**](#iii-requerimientos)

[3.1. Fuentes y levantamiento de requerimientos](#31-fuentes-y-levantamiento-de-requerimientos)

[3.2. Lista de requerimientos](#32-lista-de-requerimientos)

[3.3. Hoja de gestión e indicadores](#33-hoja-de-gestión-e-indicadores)

[3.4. Hoja de análisis](#34-hoja-de-análisis)

[3.5. Dimensiones vs. jerarquías](#35-dimensiones-vs-jerarquías)

[3.6. Dimensiones vs. medidas](#36-dimensiones-vs-medidas)

[3.7. Análisis dimensional final](#37-análisis-dimensional-final)

[**IV. ETL Y DATAMART**](#iv-etl-y-datamart)

[**V. APLICACIÓN (VISUALIZACIÓN)**](#v-aplicación-visualización)

[5.1. Reportes para la gestión del centro](#51-reportes-para-la-gestión-del-centro)

[5.2. Modelos de reportes para la hoja de gestión](#52-modelos-de-reportes-para-la-hoja-de-gestión)

[**VI. RESULTADOS Y DISCUSIÓN**](#vi-resultados-y-discusión)

[**VIII. REFERENCIAS**](#viii-referencias)

[**IX. ANEXOS**](#ix-anexos)

[Anexo 1. Perfil clínico y de visita (FR01)](#anexo-1-perfil-clínico-y-de-visita-fr01)

[Anexo 2. Música utilizada en la sesión (FR02)](#anexo-2-música-utilizada-en-la-sesión-fr02)

[Anexo 3. Diario de sesión (FR03)](#anexo-3-diario-de-sesión-fr03)

[Anexo 4. Control semanal de adherencia (FR04)](#anexo-4-control-semanal-de-adherencia-fr04)

[Anexo 5. Resultado de agitación CMAI (FR05)](#anexo-5-resultado-de-agitación-cmai-fr05)

[Anexo 6. Resultado de síntomas depresivos CSDD (FR06)](#anexo-6-resultado-de-síntomas-depresivos-csdd-fr06)

[Anexo 7. Resultado cognitivo MMSE (FR07)](#anexo-7-resultado-cognitivo-mmse-fr07)

[Anexo 8. Registro de episodios de agitación por turno (FR08)](#anexo-8-registro-de-episodios-de-agitación-por-turno-fr08)


# I. RESUMEN

*Pendiente de redacción.*

# II. REALIDAD PROBLEMÁTICA

La demencia es un problema creciente en la salud pública. En 2021 vivían con demencia unos 55 millones de personas en el mundo y estimaciones indican que se duplicará en 20 años, siendo el Alzheimer la forma más común de esta enfermedad, representando entre el 60 y 80 % de los casos (Flo et al., 2022). No tiene cura y los fármacos solo alivian síntomas de forma limitada, por lo que se buscan intervenciones no farmacológicas.

Además de la pérdida de memoria, el Alzheimer causa síntomas emocionales y conductuales: depresión, ansiedad y agitación. Estos síntomas deterioran la calidad de vida del paciente y sobrecargan al personal. Casi la mitad de los residentes con demencia moderada o grave presenta agitación clínicamente importante, y los antipsicóticos usados para controlarla aumentan el riesgo de caídas y de muerte (McCreedy et al., 2022). En el ensayo METRIcAL, entre el 26 % y el 30 % de los residentes usaba antipsicóticos.

## 2.1. Solución propuesta

Se propone la estimulación musical y sensorial personalizada: música elegida según la historia del paciente, ofrecida en sesiones de canto, escucha o combinada con otros estímulos (luz, aromas, tacto). La hipótesis es que la memoria musical se conserva parcialmente en la enfermedad y que evocar recuerdos positivos mejora el ánimo o distrae del dolor. Pero la conservación no es total: la memoria semántica musical parece mantenerse y la episódica se deteriora (Slattery et al., 2019).

La revisión Cochrane 2025 (30 ensayos, 1.720 pacientes) halló (van der Steen et al., 2025):

| **Resultado** | **Efecto** | **Certeza** |
| --- | --- | --- |
| **Depresión** | Mejora leve (SMD −0,23) | Moderada |
| **Agitación** | Sin efecto (−0,05) | Moderada |
| **Ansiedad** | Sin efecto (−0,15) | Baja a muy baja |
| **Calidad de vida y cognición** | Sin efecto significativo | Baja |

- Los ensayos grandes (METRIcAL: McCreedy et al., 2022; MIDDEL: Baker et al., 2022; HOMESIDE: Baker et al., 2023) no mostraron mejoras sostenidas.
- Los efectos dentro de la sesión son más consistentes que los de largo plazo, aunque el estudio de estrés de MIDDEL halló que ocurrían también leyendo un libro.
- La música activa con canto parece beneficiar más la depresión que solo escuchar (Ting et al., 2024), pero la comparación es indirecta.
- Los efectos sobre ansiedad son inconsistentes entre revisiones (Ting et al., 2023: −0,67; Cochrane: −0,15).

## 2.2. La brecha

A pesar de lo anterior, persisten vacíos importantes que limitan su aplicación en un centro geriátrico:

- Los promedios ocultan diferencias entre pacientes: Un efecto pequeño en promedio puede esconder pacientes que responden mucho y otros que no.
- La personalización no está probada: No hay ensayo abierto que compare música preferida con no preferida ni música de la época del paciente con la que no lo es. La idea de la época proviene de estudios en adultos sanos.
- Los autores atribuyen parte de los resultados nulos a la implementación: dificultad para identificar la música preferida y para registrar las sesiones.
- No hay datos por sesión disponibles: Los ensayos grandes no comparten datos individuales.

Como el efecto promedio es pequeño y la evidencia es mixta, el proyecto no asume que la intervención funciona. Pregunta en qué medida mejora el ánimo y reduce la agitación en adultos mayores con Alzheimer leve a moderado en una red de centros geriátricos (2022–2024), y qué tipo de intervención y de música produce la mayor respuesta en cada perfil de paciente.

## 2.3. La necesidad de un sistema de BI

Cada sesión produce información (paciente, tipo de intervención, música, ánimo y agitación antes y después) que rara vez se registra y analiza de forma sistemática. Un data mart permite medir el cambio por sesión y comparar qué intervención y qué música dan más respuesta según el perfil del paciente. Esto apoya a quien decide qué ofrecer a cada paciente. Esta necesidad es una propuesta nuestra: debe confirmarse en las entrevistas.

# III. REQUERIMIENTOS

## 3.1. Fuentes y levantamiento de requerimientos

El levantamiento de información se basa en la revisión documental de HOMESIDE, METRIcAL, ALMUTH y las referencias de las escalas CMAI, CSDD y MMSE. A partir de estas fuentes se identifican los datos necesarios para describir al paciente, registrar cada sesión y comparar evaluaciones y turnos.

El capítulo relaciona los datos de entrada con la hoja de gestión. Los formularios establecen qué se registra y quién lo registra. Los reportes presentan los indicadores, sus denominadores y los filtros que corresponden a cada consulta.

**Alcance.** El sistema atiende a una red de centros de atención geriátrica (36 en los datos actuales). Cada visita clínica identifica su centro, y los indicadores pueden segmentarse por centro además de por paciente, tiempo, música, intervención y cuidador.

**Criterios de inclusión.** Para que los indicadores describan a la población del título (adultos mayores con Alzheimer leve a moderado), un paciente se incluye en el análisis cuando cumple los tres criterios siguientes, evaluados con sus datos basales:

1. Tiene un diagnóstico de Alzheimer registrado en alguna visita.
2. Su primer CDR válido está entre 0,5 y 2 (0,5 dudoso o muy leve; 1 leve; 2 moderado). Un CDR de 0 (sin deterioro) o de 3 (grave) lo excluye. Si no tiene ningún CDR válido, no cumple, porque no puede verificarse la gravedad.
3. Tiene 60 años o más en su primera visita.

El incumplimiento no borra registros: el datamart marca a cada paciente como «Incluido» o «Excluido» (con el criterio que no cumple) y los reportes muestran por defecto solo a los incluidos, con un filtro para ver a todos. Un CDR de 3 en una evaluación posterior no excluye al paciente: refleja la progresión de la enfermedad.

**Escenario del registro.** Cada paciente del OLTP lleva la marca «escenario»: SINTETICO_IA (datos generados con inteligencia artificial) o HIBRIDO (el resto de los registros). Es una marca interna que no se captura en ningún formulario. Los indicadores incluyen ambos escenarios; el datamart la conserva como atributo de la dimensión Paciente para comparar un escenario con otro o para excluir uno. Los resultados deben leerse sabiendo que parte de los pacientes son sintéticos.

**Fuentes.** Las fuentes se agrupan en cinco tipos. Los números entre corchetes remiten a la lista numerada de la sección VIII.

| **Tipo de fuente** | **Fuentes** | **Qué aportan** |
| --- | --- | --- |
| Estudios de intervención con música | HOMESIDE [2, 4]; ALMUTH [6]; MIDDEL [3]; METRIcAL [10, 11] | Diario de sesión, datos del paciente, instrumentos aplicados, calendario de evaluación y metadatos de la música |
| Instrumentos de medición | CSDD [1]; CMAI [5]; MMSE [7] | Definición y puntuación de las escalas de síntomas depresivos, agitación y estado cognitivo |
| Evidencia y marco teórico | Gerdner [8]; Matziorinis et al. [9]; Slattery et al. [12]; Ting et al. [13, 14]; van der Steen et al. [15] | Resultados esperables de la intervención, memoria musical y cifras de referencia para los indicadores |
| Registro propio del proyecto | Campos de elaboración propia (3.2.6) | Hora de inicio de la música, latencia de respuesta, episodios de agitación por turno y puntaje breve de agitación |
| Datos operativos | OLTP `BD_Musicoterapia_Alzheimer` | Centro de atención, estado civil y residencia, síntomas, perfil genético, valencia y activación de la música, MoCA y estado de cada dato |

**Levantamiento.** El levantamiento se hizo por revisión documental. Las entrevistas con las personas que decidirán a partir de los indicadores están pendientes (ver 2.3); por eso los requerimientos y los umbrales de la hoja de gestión (3.3) deben confirmarse con ellas. Cada requerimiento se registra en un formulario, que se presenta como anexo (sección IX).

## 3.2. Lista de requerimientos

Cada fuente aporta indicadores, medidas y dimensiones (con sus niveles). El número entre corchetes remite a la lista de la sección VIII. La última columna indica el anexo (formulario) donde se registra la información: Anexo 1 = FR01, Anexo 2 = FR02, y así hasta el Anexo 8 = FR08. Las medidas se identifican como M01 a M15 en la hoja de análisis (3.4).

| **Fuente** | **Elemento** | **Medidas y dimensiones (niveles)** | **Anexo** |
| --- | --- | --- | --- |
| **HOMESIDE** (Baker et al., 2019 [2]; Baker et al., 2023 [4]) | Indicadores | K1 Tasa de respuesta emocional positiva; K4 Tasa de adherencia (dosis de la intervención) | 3, 4 |
| | Medidas | Experiencia durante la sesión (M01, M02); efecto durante el resto del día; hora de inicio y de fin de la sesión (M03); MMSE (M13) | 3, 7 |
| | Dimensiones | Paciente (código, sexo, edad, diagnóstico); Tiempo (fecha, mes, trimestre, año); Intervención (actividad) | 1, 3 |
| **ALMUTH** (Flo et al., 2022 [6]) | Indicadores | K5 Puntaje cognitivo promedio (MMSE) | 7 |
| | Medidas | MMSE (M13); GDS; asistencia a la sesión | 3, 7 |
| | Dimensiones | Paciente (código, sexo, edad, años de educación); Intervención (actividad: canto) | 1, 3 |
| **MIDDEL** (Baker et al., 2022 [3]) | Indicadores | K5 Puntaje cognitivo promedio (MMSE) | 7 |
| | Medidas | MMSE (M13); CDR; GDS | 7 |
| | Dimensiones | Paciente (código; etapa: CDR de 0 a 3); Tiempo (fecha de evaluación) | 1, 7 |
| **METRIcAL** (Mor, 2021 [11]; McCreedy et al., 2022 [10]) y **CMAI** (Cohen-Mansfield et al., 1989 [5]) | Indicadores | K2 Reducción promedio de agitación (CMAI); K6 Tiempo promedio de respuesta emocional; K7 Reducción promedio de episodios de agitación | 3, 5, 8 |
| | Medidas | Puntaje CMAI total, de 29 a 203, con ventana de observación de una semana (M11); respuesta emocional observada (M05); horas de inicio y de fin de cada pista | 2, 3, 5 |
| | Dimensiones | Música (pista, artista, género, lista de reproducción); Paciente (código, medicación); Tiempo (fecha de evaluación) | 1, 2 |
| **CSDD** (Alexopoulos et al., 1988 [1]) | Indicadores | K3 Reducción promedio de síntomas depresivos (CSDD) | 6 |
| | Medidas | Puntaje CSDD total, de 0 a 38, con puntos de corte en 10 y 18 (M12) | 6 |
| | Dimensiones | Paciente (código, etapa); Tiempo (fecha de evaluación) | 1, 6 |
| **MMSE** (Folstein et al., 1975 [7]; Matziorinis et al., 2024 [9]) | Indicadores | K5 Puntaje cognitivo promedio (MMSE) | 7 |
| | Medidas | Puntaje MMSE total, de 0 a 30 (M13); puntaje medio de referencia por estadio de deterioro | 7 |
| | Dimensiones | Paciente (código, etapa); Tiempo (fecha); Intervención (actividad, por sesiones acumuladas) | 1, 7 |
| **Evidencia clínica** (Gerdner, 2012 [8]; Slattery et al., 2019 [12]; Ting et al., 2023 [13]; Ting et al., 2024 [14]; van der Steen et al., 2025 [15]) | Indicadores | Marco de K1, K2, K3 y K5: resultados esperables en depresión, agitación, ansiedad y cognición | — |
| | Medidas | Ninguna: no se capturan datos de estas fuentes | — |
| | Dimensiones | Intervención (actividad: escucha, canto, estimulación sensorial); Música (género, época) | — |
| **Registro propio del proyecto** (3.2.6) | Indicadores | K6 Tiempo promedio de respuesta emocional; K7 Reducción promedio de episodios de agitación | 3, 8 |
| | Medidas | Hora de inicio de la música y minutos hasta la primera respuesta positiva (M04); puntaje breve de agitación antes y después (M06); episodios de agitación por turno y turnos observados válidos (M14, M15) | 3, 8 |
| | Dimensiones | Tiempo (fecha); Turno (tipo de turno); Cuidador (responsable, rol); Paciente (código) | 3, 8 |
| **OLTP** `BD_Musicoterapia_Alzheimer` | Indicadores | Todos: los datos de los indicadores se almacenan en esta base | 1 a 8 |
| | Medidas | Participación (completa, interrumpida o ausente) y minutos de sesión (M03); MoCA; valencia y activación de la pista; estado de cada dato | 2, 3, 7 |
| | Dimensiones | Paciente (centro de atención, escenario, estado civil, residencia, síntomas, perfil genético); Música (valencia, activación); Cuidador (responsable, rol) | 1, 2, 3 |

Las secciones 3.2.1 a 3.2.7 detallan cada campo, su origen y quién lo registra. Los formularios que los recogen están en la sección IX.

> **Nota de adaptación al OLTP (26/11/2026).** Las tablas 3.2.1 a 3.2.4, 3.2.6 y 3.2.7 se ajustaron a los datos que almacena el OLTP `BD_Musicoterapia_Alzheimer` y coinciden con los formularios de la sección IX (anexos). La tabla 3.2.5 describe los calendarios de los estudios de referencia y no cambia. Ver `docs/Cambios_Hoja_Maestra_Adaptacion_OLTP.md`.

### 3.2.1 Datos del paciente

| **Campo**                     | **Valores o escala**                                                                                         | **Origen**                    | **Quién registra** |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------ | ----------------------------- | ------------------ |
| Código del paciente           | Código anonimizado, sin nombre ni documento                                                                  | METRIcAL [11] (solo código de estudio) | Administración |
| Edad y sexo                   | Edad en cada visita; sexo (femenino, masculino, no especificado)                                             | ALMUTH [6], HOMESIDE [2]              | Personal           |
| Centro de atención            | Centro donde se atiende al paciente en la visita                                                             | OLTP                          | Administración     |
| Diagnóstico                   | Diagnóstico de Alzheimer (sí o no), su papel (principal o contribuyente) y fecha del diagnóstico             | HOMESIDE [2], METRIcAL [11] (MDS)      | Personal clínico   |
| Etapa o gravedad              | Estado cognitivo (deterioro leve o demencia); CDR (0; 0,5; 1; 2; 3); puntaje MMSE; MoCA (0 a 30); GDS (0 a 15) | MIDDEL [3]; ALMUTH [6] (GDS); OLTP (MoCA) | Personal clínico |
| Nivel educativo               | Años de educación completados                                                                                | ALMUTH [6]                        | Personal           |
| Estado civil y residencia     | Estado civil (casado, viudo, divorciado, separado, soltero); residencia (domicilio propio o residencia asistida) | OLTP                      | Personal           |
| Síntomas de la visita         | Agitación, apatía, ansiedad y depresión, con severidad (leve, moderada o grave)                              | OLTP                          | Personal clínico   |
| Medicación                    | Fármacos que toma en la visita (lista del catálogo, sin clase terapéutica)                                   | METRIcAL [11], ALMUTH [6]              | Personal clínico   |
| Perfil genético               | Genotipo APOE y cantidad de alelos e4 (dato sensible)                                                        | OLTP                          | Personal clínico   |
| Escenario del registro        | HIBRIDO o SINTETICO_IA; marca interna del OLTP que no se captura en formularios (ver 3.1)                    | OLTP                          | Sistema            |

### 3.2.2 Música y estímulo

| **Campo**                           | **Valores o escala**                                                                 | **Origen**                                      | **Quién registra**    |
| ----------------------------------- | ------------------------------------------------------------------------------------ | ----------------------------------------------- | --------------------- |
| Artista, álbum, título              | Texto                                                                                | METRIcAL [11] (metadatos del iPod)                   | Personal              |
| Hora de inicio y de fin de la pista | Fecha y hora; la duración y el número de reproducciones se calculan                  | METRIcAL [11]                                        | Automático o personal |
| Lista de reproducción               | Lista usada en la sesión y orden de las pistas. Las pistas reproducidas pueden no estar en la lista (música a petición) | METRIcAL [11] | Personal |
| Género                              | Categoría de un catálogo normalizado, sin géneros duplicados                         | METRIcAL [11]                                        | Personal              |
| Época de la música                  | Año de publicación; se agrupa por década                                             | Campo complementario del proyecto               | Personal              |
| Valencia, activación y letra        | Valencia y activación (valores numéricos del catálogo); si la pista tiene letra      | OLTP                                            | Personal              |
| Tipo de actividad o intervención    | Escucha musical, canto o estimulación sensorial                                      | HOMESIDE [2] ("tipos de actividad"); ALMUTH [6] (canto) | Personal              |

### 3.2.3 Registro de sesión por participante

| **Campo**                                | **Valores o escala**                                                                                                                  | **Origen**                | **Quién registra**  |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- | ------------------------- | ------------------- |
| Fecha, hora de inicio y hora de fin      | Fecha; hora                                                                                                                           | HOMESIDE [2]                  | Cuidador o personal |
| Participación                            | Completa, interrumpida o ausente; hora de ingreso y de salida del paciente; motivo si se interrumpió                                  | ALMUTH [6] (asistencia); OLTP | Cuidador o personal |
| Experiencia durante la sesión            | Negativa, neutra, positiva, no sabe; puede quedar vacía                                                                               | HOMESIDE [2]                  | Cuidador o personal |
| Efecto durante el resto del día          | Negativo, neutro, positivo, no sabe; puede quedar vacío                                                                               | HOMESIDE [2]                  | Cuidador o personal |
| Comentarios                              | Texto libre                                                                                                                           | HOMESIDE [2]                  | Cuidador o personal |
| Respuesta emocional observada            | Primera respuesta positiva durante la música: tipo (sonrisa, alegría, canto, movimiento, participación o calma), pista en curso y observador | METRIcAL [11] (observación directa, simplificada) | Cuidador u observador |

### 3.2.4 Evaluación periódica

| **Campo**                      | **Valores o escala**                                                                                                         | **Origen**                | **Quién registra**                 |
| ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------- | ------------------------- | ---------------------------------- |
| Fecha y hora de evaluación; evaluador | Fecha y hora; código del evaluador                                                                                    | Todos los estudios        | Evaluador                          |
| CMAI                           | 29 ítems con frecuencia de 1 a 7, total de 29 a 203 y ventana de observación de una semana (8 días calendario)                | METRIcAL [11]                  | Personal, por entrevista           |
| CSDD                           | 19 ítems de 0 a 2; total 0 a 38                                                                                              | Alexopoulos et al. (1988) [1] | Entrevista a cuidador y a paciente |
| MMSE                           | 0 a 30                                                                                                                       | HOMESIDE [2], ALMUTH [6], MIDDEL [3]  | Evaluador entrenado                |
| MoCA                           | 0 a 30                                                                                                                       | OLTP                      | Evaluador                          |
| CDR                            | 0; 0,5; 1; 2; 3                                                                                                              | MIDDEL [3]                    | Evaluador                          |
| GDS                            | 0 a 15                                                                                                                       | HOMESIDE [2], MIDDEL [3], ALMUTH [6]  | Evaluador                          |

Cuando no se obtiene el puntaje de un instrumento se registra su estado (válido, no evaluable o no consta) y el motivo; los indicadores usan solo los puntajes válidos.

**El seguimiento del proyecto contempla evaluaciones de CMAI y CSDD cada tres meses (90 días). El MMSE, el MoCA, el CDR y el GDS se registran en las visitas clínicas, con intervalo variable. Para el CMAI se emplea una ventana de observación de una semana (el día de la evaluación y los 7 anteriores), conforme al protocolo METRIcAL.**

### 3.2.5 Calendario de evaluación de los estudios

| **Estudio** | **Momentos de evaluación**                                                                                                                                                     | **Referencia**                          |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------- |
| HOMESIDE    | Línea base (día −1): MMSE, NPI-Q, MADRS y QoL-AD. Día 90: los mismos. Día 180 (seguimiento): NPI-Q, MADRS y QoL-AD. El diario figura en el calendario durante la intervención. | Baker et al. (2019) [2], protocolo HOMESIDE |
| ALMUTH      | Línea base (−1 día) y 12 meses: variables basales, GDS, MMSE, FCSRT, lista de palabras, SCD-Q, CWIT, Lawton y Gold-MSI.                                                        | Flo et al. (2022) [6], protocolo ALMUTH     |
| METRIcAL    | Observación directa en 2 visitas (máximo 4 observaciones de hasta 5 minutos por visita); entrevistas a informantes a los 4 y 8 meses.                                          | Mor (2021) [11], protocolo METRIcAL v3.0                 |

### 3.2.6 Campos de elaboración propia

**El equipo incorpora campos de observación directa para registrar la latencia de respuesta, los episodios de agitación por turno y la observación breve antes y después de la sesión.**

| **Campo agregado**                                      | **Definición**                                                                                                                                                                                                    | **KPI**                | **Alcance**                      |
| ------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------- | -------------------------------- |
| Hora de inicio de la música                             | Hora en que empieza la reproducción de la música. Es distinta de la hora de inicio de la sesión y es el punto de partida del tiempo de respuesta.                                                                 | KPI 6                  | Registro del proyecto            |
| Minutos hasta la primera respuesta observable positiva  | Minutos desde el inicio de la música hasta que el cuidador u observador registra la primera respuesta positiva. Si no hay respuesta durante la sesión se registra "sin respuesta", no un cero.                    | KPI 6                  | Registro del proyecto            |
| Número de episodios de agitación por turno              | Conteo, al cierre de cada turno, de los periodos continuos de conducta agitada (de cualquiera de los tipos del CMAI) que observó el cuidador del turno. Si la conducta cesa y reaparece, se cuenta otro episodio. Si el turno no se observó por completo se registra la cobertura (observado, observación parcial o no observado); un turno no observado no tiene conteo. | KPI 7                  | Registro del proyecto            |
| Puntaje breve de agitación antes y después de la sesión | Escala breve de elaboración propia con un puntaje total de 0 a 16. Se registra antes y después de la sesión (puede quedar vacío) y aporta contexto al análisis de agitación.                                       | Complemento de K2 y K7 | Registro complementario FR03     |
| Tipo de respuesta observada                             | Descripción de la primera respuesta positiva observable, como sonrisa, canto, movimiento o calma.                                                                                                                 | KPI 1 y 6              | Campo descriptivo complementario |

### 3.2.7 Reglas de captura

Estas reglas definen los criterios de registro y comparación de los indicadores.

| **N.º** | **Decisión**                                                                                                                                             | **Fecha**  | **Origen**                                                                          |
| ------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- | ----------------------------------------------------------------------------------- |
| 1       | Agregar los campos "hora de inicio de la música" y "minutos hasta la primera respuesta observable positiva" para medir el tiempo de respuesta emocional. | 19/11/2026 | Diseño del proyecto para el diario FR03.                                            |
| 2       | Agregar el conteo de episodios de agitación por turno y el puntaje breve de agitación antes y después de la sesión.                                      | 19/11/2026 | Diseño del proyecto para el diario FR03 y el registro FR08.                         |
| 3       | Usar la ventana de una semana en el CMAI (8 días calendario: el día de la evaluación y los 7 anteriores).                                                                                                                  | 19/11/2026 | Protocolo METRIcAL v3.0.                                                            |
| 4       | Aplicar el CMAI y el CSDD cada 3 meses; registrar el MMSE, el MoCA, el CDR y el GDS en las visitas clínicas (ajustada el 26/11/2026).                                                                                                         | 19/11/2026 | Periodicidad de seguimiento definida para el proyecto.                              |
| 5       | Registrar los puntajes en fichas de transcripción y emplear el registro breve de sesión como complemento.                                                | 19/11/2026 | Los indicadores clínicos se basan en los puntajes de las escalas CMAI, CSDD y MMSE. |
| 6       | Incluir en el análisis solo a los pacientes que cumplen los criterios de inclusión de la sección 3.1 (Alzheimer, CDR entre 0,5 y 2, edad de 60 años o más); los demás se marcan como excluidos en el datamart. | 26/11/2026 | Revisión de la población frente al OLTP (D-20). |
| 7       | Conservar la marca «escenario» (HIBRIDO o SINTETICO_IA) como atributo del paciente, sin capturarla en formularios; los reportes permiten comparar o filtrar. | 26/11/2026 | Revisión frente al OLTP (D-18). |
| 8       | Registrar el estado de cada dato: participación (completa, interrumpida, ausente), puntaje (válido, no evaluable, no consta), respuesta (observada, sin respuesta, no observada) y cobertura del turno (observado, observación parcial, no observado). Los KPI usan solo los datos válidos. | 26/11/2026 | Revisión frente al OLTP (D-22). |
| 9       | El sistema registra automáticamente la fecha y hora de captura, la fecha de modificación y la ficha de origen (FR01 a FR08) de cada registro principal. | 26/11/2026 | Revisión frente al OLTP (D-25). |

## 3.3. Hoja de gestión e indicadores

La hoja de gestión define los indicadores clave (KPI) con los que el centro sigue la intervención y sus semáforos. Los procesos, objetivos y estrategias se tomaron del planteamiento del proyecto (sección II).

| **Proceso** | **Intervención de estimulación musical y sensorial personalizada en adultos mayores con Alzheimer leve a moderado** |
| --- | --- |
| **Objetivo** | Mejorar el estado de ánimo de los pacientes |
| | Reducir la agitación de los pacientes |
| **Estrategias** | Música personalizada (escucha) |
| | Canto (música activa) |
| | Estimulación sensorial combinada con música (luz, aromas, tacto) |

### Indicadores, medidas y estados

| **Indicador** (sistema de información para ejecutivos) | **Medidas** (sistema de soporte de decisiones) | **Estados** |
| --- | --- | --- |
| **K1 Tasa de respuesta emocional positiva** | Participaciones con experiencia positiva (M02) | 🟢 Verde: ≥ 70 % |
| | Participaciones con experiencia valorada (M01) | 🟠 Ámbar: de 50 % a menos de 70 % |
| | | 🔴 Rojo: < 50 % |
| **K2 Reducción promedio de agitación (CMAI)** | Puntaje CMAI basal y de seguimiento (M11) | 🟢 Verde: ≥ 6 puntos |
| | | 🟠 Ámbar: de 3 a menos de 6 puntos |
| | | 🔴 Rojo: < 3 puntos (incluye aumento) |
| **K3 Reducción promedio de síntomas depresivos (CSDD)** | Puntaje CSDD basal y de seguimiento (M12) | 🟢 Verde: ≥ 4 puntos |
| | | 🟠 Ámbar: de 2 a menos de 4 puntos |
| | | 🔴 Rojo: < 2 puntos (incluye aumento) |
| **K4 Tasa de adherencia a la intervención** | Pacientes que cumplen la dosis (M10) | 🟢 Verde: ≥ 80 % |
| | Pacientes en intervención de la semana (M09) | 🟠 Ámbar: de 60 % a menos de 80 % |
| | | 🔴 Rojo: < 60 % |
| **K5 Puntaje cognitivo promedio (MMSE)** | Puntaje MMSE, último válido de cada paciente (M13) | 🟢 Verde: ≥ 24 puntos |
| | | 🟠 Ámbar: de 18 a 23 puntos |
| | | 🔴 Rojo: ≤ 17 puntos |
| **K6 Tiempo promedio de respuesta emocional** | Minutos hasta la primera respuesta positiva (M04) | 🟢 Verde: ≤ 3 minutos |
| | Sesiones con y sin respuesta (M05) | 🟠 Ámbar: más de 3 y hasta 5 minutos |
| | | 🔴 Rojo: > 5 minutos |
| **K7 Reducción promedio de episodios de agitación** | Episodios de agitación (M14) | 🟢 Verde: ≥ 1 episodio por turno |
| | Turnos observados válidos (M15) | 🟠 Ámbar: de 0,5 a menos de 1 episodio por turno |
| | | 🔴 Rojo: < 0,5 episodios por turno |

**Lectura de los semáforos.** En K1, K2, K3, K4, K5 y K7 un valor mayor es mejor; en K6 un valor menor es mejor. Los umbrales son una **propuesta del equipo y deben confirmarse con quien decide en el centro**. Solo dos tienen respaldo en las fuentes del proyecto: el verde de K2 (6 puntos) es la reducción que METRIcAL dimensionó su muestra para detectar [11], y el rojo de K6 (5 minutos) es el intervalo máximo de la observación directa de METRIcAL (3.2.5). Los demás no tienen valor de referencia en la literatura revisada.

Las fórmulas y las fichas de cada indicador se presentan a continuación.

### Fórmulas de los indicadores

| **KPI**                                                  | **Fórmula global**                                                                                                                                                                                                                                   | **Campos clave**                                                | **Ficha de origen** |
| -------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------- | ------------------- |
| **1\. Tasa de respuesta emocional positiva**             | 100 × participaciones con experiencia positiva ÷ participaciones con experiencia positiva, neutra o negativa. Tasa negativa: mismo denominador. Excluir «no sabe» y vacíos.                                                                          | Experiencia durante la sesión                                   | FR03 (anexo 3) |
| **2\. Reducción promedio de agitación (CMAI)**           | Promedio de (CMAI basal − seguimiento) por paciente con par válido. Respondedores: 100 × pacientes con reducción ≥6 puntos ÷ pacientes con par válido.                                                                                               | CMAI total; fechas                                  | FR05 (anexo 5) |
| **3\. Reducción promedio de síntomas depresivos (CSDD)** | Promedio de (CSDD basal − seguimiento) por paciente con par válido. Cruce del corte: 100 × pacientes que pasan de >10 a ≤10 ÷ pacientes con par válido y basal >10.                                                                                  | CSDD total; fechas                                              | FR06 (anexo 6) |
| **4\. Tasa de adherencia a la intervención**             | 100 × pacientes en intervención que cumplen la dosis ÷ total de pacientes en intervención de esa semana. Dosis: más de 2 sesiones realizadas y ≥30 minutos acumulados en la semana. En intervención: semana ISO comprendida entre la primera y la última sesión registradas del paciente.                                                                  | Fecha, hora de inicio y de fin                                  | FR03 y FR04 (anexos 3 y 4) |
| **5\. Puntaje cognitivo promedio (MMSE)**                | Promedio del último MMSE válido de cada paciente hasta el corte, dentro del periodo declarado. Variación: promedio de (último − primer MMSE válido) en pacientes con dos evaluaciones distintas.                                                     | MMSE total; fecha                                               | FR07 (anexo 7) |
| **6\. Tiempo promedio de respuesta emocional**           | Promedio de minutos hasta la primera respuesta positiva en sesiones musicales con respuesta y latencia válidas. % sin respuesta: 100 × observaciones válidas sin respuesta ÷ observaciones musicales con respuesta registrada o ausencia confirmada. | Hora de inicio de la música; minutos hasta la primera respuesta | FR03 (anexo 3) |
| **7\. Reducción promedio de episodios de agitación**     | Para cada paciente: tasa del trimestre inicial − tasa del último trimestre comparable. Cada tasa es episodios ÷ turnos observados con conteo válido. Promediar las diferencias de los pacientes con ambos trimestres.                                | Número de episodios de agitación por turno                      | FR08 (anexo 8) |

### KPI 1. Tasa de respuesta emocional positiva

| **Qué mide**                | Proporción de sesiones con una experiencia positiva registrada por el cuidador.                                                                                             |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**                 | 100 × participaciones con experiencia positiva ÷ participaciones con experiencia positiva, neutra o negativa. Tasa negativa: mismo denominador. Excluir «no sabe» y vacíos. |
| **Campos**                  | Experiencia durante la sesión. El efecto durante el resto del día se presenta por separado.                                                                                 |
| **Dimensiones de análisis** | Paciente, tiempo, música, intervención y cuidador, según la matriz de la sección 3.6.                                                                                       |
| **Referencia**              | El diario HOMESIDE [2] define categorías de experiencia. El indicador se expresa como proporción.                                                                               |
| **Evidencia**               | La literatura revisada describe efectos más consistentes dentro de la sesión que a largo plazo, y Cochrane [15] no halló efectos a largo plazo.                                  |
| **Limitación**              | Es un juicio subjetivo del cuidador y se confunde con su estilo de calificar. El OERS es una medida más estructurada, pero se aplica solo en observaciones.                 |
| **Ficha de origen**         | FR03 (anexo 3) |

### KPI 2. Reducción promedio de agitación (CMAI)

| **Qué mide**        | Cuánto baja en promedio la agitación entre la línea base y el seguimiento, y qué porcentaje de pacientes mejora lo suficiente.                                               |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**         | Promedio de (CMAI basal − seguimiento) por paciente con par válido. Respondedores: 100 × pacientes con reducción ≥6 puntos ÷ pacientes con par válido.                       |
| **Campos**          | CMAI total, fechas de evaluación, tipo de intervención, dosis recibida (KPI 4).                                                                     |
| **Referencia**      | METRIcAL [11] dimensionó su muestra para detectar una reducción de 6 puntos. La línea base de su piloto fue 60,98 (DE 15,37).                                                     |
| **Evidencia**       | La revisión Cochrane de 2025 [15] no encontró un efecto promedio sobre la agitación. El reporte presenta el cambio observado y el número de pacientes con resultados comparables. |
| **Limitación**      | El CMAI mide frecuencia, no episodios (los episodios se miden en el KPI 7). El proyecto usa siempre la ventana de una semana (8 días calendario) para poder comparar.                              |
| **Ficha de origen** | FR05 (anexo 5) |

### KPI 3. Reducción promedio de síntomas depresivos (CSDD)

| **Qué mide**        | Cuánto bajan en promedio los síntomas depresivos y qué porcentaje de pacientes deja de superar el punto de corte.                                                         |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**         | Promedio de (CSDD basal − seguimiento) por paciente con par válido. Cruce del corte: 100 × pacientes que pasan de >10 a ≤10 ÷ pacientes con par válido y basal >10.       |
| **Campos**          | Puntaje total CSDD, fecha y tipo de intervención asociado.                                                                                                                |
| **Referencia**      | Más de 10: depresión mayor probable. Más de 18: definida [1] (según la copia consultada del instrumento).                                                                                     |
| **Evidencia**       | Cochrane 2025 [15]: efecto pequeño sobre la depresión (SMD −0,23; certeza moderada). Es el resultado mejor respaldado.                                                         |
| **Limitación**      | La aplicación toma unos 30 minutos y requiere entrevistar al cuidador y al paciente, así que no se hace por sesión sino de forma periódica (cada 3 meses en el proyecto). |
| **Ficha de origen** | FR06 (anexo 6) |

### KPI 4. Tasa de adherencia a la intervención

| **Qué mide**        | Qué porcentaje de los pacientes recibe la intervención con la frecuencia y la duración esperadas durante las semanas en que está en intervención.                                                                                   |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**         | 100 × pacientes en intervención que cumplen la dosis ÷ total de pacientes en intervención de esa semana. Dosis: más de 2 sesiones realizadas y ≥30 minutos acumulados en la semana. En intervención: semana ISO comprendida entre la primera y la última sesión registradas del paciente. |
| **Campos**          | Código del paciente, fecha, hora de inicio, hora de fin, tipo de actividad.                                                                                                         |
| **En intervención** | Un paciente está en intervención en una semana ISO si esa semana queda entre la semana de su primera sesión y la de su última sesión registradas, ambas incluidas. El OLTP no guarda la vigencia de la intervención; se deduce de las sesiones. |
| **Para qué**        | Contextualiza los KPIs 2 y 3: sin conocer la dosis no se puede atribuir un cambio a la intervención. Permite comparar a quienes recibieron poca y mucha música.                     |
| **Limitación**      | Un paciente sin ninguna sesión no entra en el denominador. Las semanas sin sesión dentro de su periodo en intervención cuentan como «no cumple». La intervención y el cuidador de esas semanas son los de la sesión más reciente del paciente. |
| **Ficha de origen** | FR03 y FR04 (anexos 3 y 4) |

### KPI 5. Puntaje cognitivo promedio (MMSE)

| **Qué mide**           | El nivel cognitivo promedio de los pacientes y su variación entre evaluaciones.                                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Fórmula**            | Promedio del último MMSE válido de cada paciente hasta el corte, dentro del periodo declarado. Variación: promedio de (último − primer MMSE válido) en pacientes con dos evaluaciones distintas. |
| **Campos**             | MMSE total, fecha, evaluador.                                                                                                                                                                    |
| **Referencia**         | Matziorinis et al. (2024) [9], Tabla 4: MMSE medio de 28,44; 28,11; 27,05 y 22,12 según el estadio SOMI.                                                                                             |
| **Evidencia**          | La revisión Cochrane de 2025 [15] no encontró un efecto significativo sobre la cognición.                                                                                                             |
| **Limitación**         | Se aplica cada varios meses (en HOMESIDE, al inicio y al día 90; en el proyecto, en cada visita clínica, con intervalo variable) y no sirve para medir el efecto de una sesión.                                                    |
| **Uso en el análisis** | Seguimiento del puntaje cognitivo y caracterización del perfil del paciente.                                                                                                                     |
| **Ficha de origen**    | FR07 (anexo 7) |

### KPI 6. Tiempo promedio de respuesta emocional

| **Qué mide**                | Cuánto tarda en promedio el paciente en mostrar una primera respuesta positiva después de que empieza la música.                                                                                                                                     |
| --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Origen de los datos**     | Registro diseñado para el proyecto.                                                                                                                                                                                                                  |
| **Fórmula**                 | Promedio de minutos hasta la primera respuesta positiva en sesiones musicales con respuesta y latencia válidas. % sin respuesta: 100 × observaciones válidas sin respuesta ÷ observaciones musicales con respuesta registrada o ausencia confirmada. |
| **Campos**                  | Hora de inicio de la música; minutos hasta la primera respuesta observable positiva.                                                                                                                                                                 |
| **Dimensiones de análisis** | Paciente, tiempo, música, intervención y cuidador, según la matriz de la sección 3.6.                                                                                                                                                                |
| **Referencia**              | El indicador se interpreta junto con los registros válidos y su cobertura.                                                                                                                                                                           |
| **Limitación**              | La latencia se calcula a partir del inicio de la música y de la primera respuesta positiva registrada. La sesión sin respuesta se contabiliza en el indicador complementario.                                                                        |
| **Ficha de origen**         | FR03 (anexo 3) |

### KPI 7. Reducción promedio de episodios de agitación

| **Qué mide**                | Cuánto bajan en promedio los episodios de agitación entre el trimestre inicial y el más reciente.                                                                                                                     |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Origen de los datos**     | Registro diseñado para el proyecto.                                                                                                                                                                                   |
| **Fórmula**                 | Para cada paciente: tasa del trimestre inicial − tasa del último trimestre comparable. Cada tasa es episodios ÷ turnos observados con conteo válido. Promediar las diferencias de los pacientes con ambos trimestres. |
| **Campos**                  | Número de episodios de agitación por turno, que el cuidador registra al cierre del turno.                                                                                                                             |
| **Dimensiones de análisis** | Paciente, tiempo, turno, música, intervención y cuidador, según la matriz de la sección 3.6.                                                                                                                                 |
| **Referencia**              | El indicador se interpreta junto con los registros válidos y su cobertura.                                                                                                                                            |
| **Limitación**              | Depende de la definición de episodio y de que cada cuidador la aplique igual. El puntaje breve de agitación antes y después de la sesión (campo agregado) permite una lectura inmediata.                              |
| **Ficha de origen**         | FR08 (anexo 8) |

## 3.4. Hoja de análisis

La hoja de análisis lista las medidas que se analizarán y las dimensiones con sus formas de análisis (niveles). Todas las medidas son aditivas y se calculan en el datamart a partir de los formularios (sección IX); los indicadores de 3.3 se obtienen de ellas.

### Medidas

| **Código** | **Medida** | **Descripción** | **Indicador** | **Anexo** |
| --- | --- | --- | --- | --- |
| M01 | Participaciones con experiencia valorada | Participaciones con experiencia positiva, neutra o negativa; excluye «no sabe» y vacíos | K1 | 3 |
| M02 | Participaciones con experiencia positiva | Participaciones con experiencia positiva | K1 | 3 |
| M03 | Minutos de sesión | Minutos entre el ingreso y la salida del paciente | K4 (entrada) | 3 |
| M04 | Minutos hasta la primera respuesta positiva | Minutos desde el inicio de la música hasta la primera respuesta positiva | K6 | 3 |
| M05 | Sesiones con y sin respuesta | Sesiones observadas con respuesta registrada y sesiones observadas sin respuesta | K6 | 3 |
| M06 | Puntaje breve de agitación | Puntaje total de 0 a 16, antes y después de la sesión | Complemento de K2 y K7 | 3 |
| M07 | Sesiones por semana | Sesiones realizadas por paciente y semana | K4 | 4 |
| M08 | Minutos por semana | Minutos acumulados por paciente y semana | K4 | 4 |
| M09 | Pacientes en intervención | Pacientes en intervención en la semana | K4 | 4 |
| M10 | Pacientes que cumplen la dosis | Pacientes en intervención con más de 2 sesiones y 30 minutos o más en la semana | K4 | 4 |
| M11 | Puntaje CMAI | Puntaje total del CMAI, de 29 a 203 | K2 | 5 |
| M12 | Puntaje CSDD | Puntaje total del CSDD, de 0 a 38 | K3 | 6 |
| M13 | Puntaje MMSE | Puntaje total del MMSE, de 0 a 30 | K5 | 7 |
| M14 | Episodios de agitación | Episodios contados por turno | K7 | 8 |
| M15 | Turnos observados válidos | Turnos con cobertura «observado» y conteo válido | K7 | 8 |

Se calculan además, a partir de las medidas anteriores: los pares válidos de evaluación, la variación entre evaluaciones, los respondedores del CMAI y los cruces del corte del CSDD.

### Dimensiones y formas de analizarlas

| **Dimensión** | **Formas de analizar la dimensión** |
| --- | --- |
| Paciente | Código · sexo · edad · etapa (estado cognitivo y CDR) · diagnóstico · medicación · centro de atención · escenario del registro · inclusión (incluido o excluido, sección 3.1) |
| Tiempo | Fecha · semana (ISO) · mes · trimestre · año |
| Música | Pista · lista de reproducción · artista · género · año de publicación · década (época) |
| Intervención | Actividad (escucha musical, canto, estimulación sensorial) · modalidad (individual, grupal) |
| Cuidador | Responsable (código) · rol (cuidador asistencial, enfermero, terapeuta) |
| Turno | Tipo de turno (mañana, tarde, noche) |

## 3.5. Dimensiones vs. jerarquías

El cuadro organiza los niveles de cada dimensión en jerarquías, de lo más detallado (nivel 1) a lo más general, para permitir el análisis de lo genérico a lo detallado. Una dimensión puede tener varias jerarquías.

| **Dimensión** | **Nivel 1** | **Nivel 2** | **Nivel 3** | **Nivel 4** | **Nivel 5** |
| --- | --- | --- | --- | --- | --- |
| Paciente | Código | Sexo | | | |
| | Código | Etapa (estado cognitivo) | | | |
| | Código | Centro de atención | | | |
| | Código | Escenario del registro | | | |
| | Código | Inclusión (incluido o excluido) | | | |
| | Edad | Grupo de edad (menos de 60, 60–69, 70–79, 80 o más) | | | |
| Tiempo | Fecha | Mes | Trimestre | Año | |
| | Fecha | Semana (ISO) | Año ISO | | |
| Música | Pista | Género | | | |
| | Pista | Artista | | | |
| | Pista | Año de publicación | Década (época) | | |
| | Pista | Lista de reproducción | | | |
| Intervención | Actividad | | | | |
| | Modalidad | | | | |
| Cuidador | Responsable | Rol | | | |
| Turno | Tipo de turno | | | | |

Los grupos de edad son una propuesta para el análisis; el criterio de inclusión por edad (60 años o más, sección 3.1) deja la franja «menos de 60» solo para los pacientes excluidos. La semana ISO no se agrupa en el mes (una semana puede abarcar dos meses); por eso tiene su propia jerarquía hacia el año ISO.

## 3.6. Dimensiones vs. medidas

La matriz identifica qué medidas se analizan por qué dimensiones (X: se analiza; –: no se analiza). Las medidas con las mismas dimensiones y el mismo grano forman un mismo análisis dimensional.

| **Medida** | **Paciente** | **Tiempo** | **Música** | **Intervención** | **Cuidador** | **Turno** | **Análisis dimensional** |
| --- | :---: | :---: | :---: | :---: | :---: | :---: | --- |
| M01 Participaciones con experiencia valorada | X | X | X | X | X | – | 1. Sesiones |
| M02 Participaciones con experiencia positiva | X | X | X | X | X | – | 1. Sesiones |
| M03 Minutos de sesión | X | X | X | X | X | – | 1. Sesiones |
| M04 Minutos hasta la primera respuesta positiva | X | X | X | X | X | – | 1. Sesiones |
| M05 Sesiones con y sin respuesta | X | X | X | X | X | – | 1. Sesiones |
| M06 Puntaje breve de agitación | X | X | X | X | X | – | 1. Sesiones |
| M07 Sesiones por semana | X | X | – | X | X | – | 2. Adherencia |
| M08 Minutos por semana | X | X | – | X | X | – | 2. Adherencia |
| M09 Pacientes en intervención | X | X | – | X | X | – | 2. Adherencia |
| M10 Pacientes que cumplen la dosis | X | X | – | X | X | – | 2. Adherencia |
| M11 Puntaje CMAI | X | X | X | X | X | – | 3. Evaluación CMAI y CSDD |
| M12 Puntaje CSDD | X | X | X | X | X | – | 3. Evaluación CMAI y CSDD |
| M13 Puntaje MMSE | X | X | – | X | – | – | 4. Evaluación cognitiva (MMSE) |
| M14 Episodios de agitación | X | X | X | X | X | X | 5. Agitación por turno |
| M15 Turnos observados válidos | X | X | X | X | X | X | 5. Agitación por turno |

**Cómo se forman los análisis.** Las medidas con la misma fila de dimensiones se agrupan, como ocurre con M01 a M06 (sesiones), con M07 a M10 (adherencia) y con M11 y M12 (CMAI y CSDD). Hay dos precisiones:

- El grupo 1 (sesiones) y el grupo 3 (CMAI y CSDD) tienen las mismas dimensiones, pero distinto grano: una participación en una sesión frente a un puntaje por paciente, instrumento y evaluación. Se mantienen separados porque no pueden compartir una misma tabla de hechos.
- El MMSE (M13) no se analiza por música ni por cuidador, a diferencia del CMAI y el CSDD, porque se toma en la visita clínica y no en una sesión; por eso es un análisis aparte.

En total son cinco análisis dimensionales (sección 3.7).

### 3.6.1 Indicadores vs. dimensiones

La misma información, vista por indicador. Los cortes de cada KPI se definen con la matriz de la sección 3.6.


| **KPI** | **Paciente** | **Tiempo** | **Música** | **Intervención** | **Cuidador** | **Turno** |
| --- | --- | --- | --- | --- | --- | --- |
| 1\. Tasa de respuesta emocional positiva | Sí | Sí | Sí | Sí | Sí | No |
| 2\. Reducción promedio de agitación (CMAI) | Sí | Sí | Sí | Sí | Sí | No |
| 3\. Reducción promedio de síntomas depresivos (CSDD) | Sí | Sí | Sí | Sí | Sí | No |
| 4\. Tasa de adherencia a la intervención | Sí | Sí | No | Sí | Sí | No |
| 5\. Puntaje cognitivo promedio (MMSE) | Sí | Sí | No | Sí | No | No |
| 6\. Tiempo promedio de respuesta emocional | Sí | Sí | Sí | Sí | Sí | No |
| 7\. Reducción promedio de episodios de agitación | Sí | Sí | Sí | Sí | Sí | Sí |

### 3.6.2 Reglas de vínculo

Los hechos de sesión (K1 y K6) nacen dentro de una sesión y ya traen su música, su intervención y su cuidador; K4 toma la intervención y el cuidador de la sesión más reciente del paciente (ver KPI 4). Las evaluaciones clínicas (K2, K3 y K5) y los turnos de agitación (K7) no ocurren dentro de una sesión: se vinculan con el historial de sesiones del paciente mediante una tabla puente con peso en el datamart. El peso reparte el resultado entre los miembros de la dimensión y suma 1 por hecho, de modo que el total del KPI no cambia al cortarlo. Solo existen las categorías «Sí» y «No».

| **KPI y dimensión**         | **Regla de vínculo**                                                       | **Peso**                                                   | **Sin vínculo**                                                           |
| --------------------------- | -------------------------------------------------------------------------- | ---------------------------------------------------------- | ------------------------------------------------------------------------- |
| K2 y K3 con música          | Sesiones del paciente entre la evaluación basal y la evaluación considerada. | Pistas del género, artista o época ÷ pistas de las sesiones. | Par sin sesiones en el periodo: miembro «Sin exposición documentada». |
| K2 y K3 con cuidador        | Responsables de esas mismas sesiones.                                      | Sesiones del responsable ÷ sesiones del periodo.           | Par sin sesiones en el periodo: miembro «Sin responsable documentado». |
| K5 con intervención         | Sesiones del paciente acumuladas hasta la fecha del MMSE.                  | Sesiones de la actividad ÷ sesiones acumuladas.            | MMSE sin sesión previa: miembro «Sin exposición previa».                  |
| K7 con música              | Sesiones del paciente en el mismo trimestre que los turnos.                | Pistas del género, artista o época ÷ pistas del trimestre. | Paciente-trimestre sin sesión: miembro «Sin exposición documentada».      |

> **Decisión del 26/11/2026.** Las seis relaciones que figuraban como «Parcial» (K2 y K3 con música y cuidador, K5 con intervención, K7 con música) pasan a «Sí» con las reglas de vínculo anteriores, y las figuras 3 a 5 muestran todos sus ejes continuos. El vínculo se construye en el datamart; el OLTP no cambia. Detalle y cobertura medida en `docs/Relaciones_Parciales_KPI_Dimensiones.md`.

## 3.7. Análisis dimensional final

Hay un análisis dimensional por cada grupo de medidas con las mismas dimensiones y el mismo grano de la sección 3.6. Cada figura muestra el grano, las dimensiones con sus niveles principales (la lista completa está en 3.4 y 3.5) y las medidas del análisis.

| **Análisis** | **Qué representa cada fila (grano)** | **Medidas** | **Indicadores** | **Figura** |
| --- | --- | --- | --- | --- |
| 1\. Sesiones | Una participación de un paciente en una sesión. | M01 a M06 | K1, K6 y datos para K4. | 1 |
| 2\. Adherencia | Un paciente en intervención por semana (de su primera a su última sesión). | M07 a M10 | K4. | 2 |
| 3\. Evaluación CMAI y CSDD | Un puntaje por paciente, instrumento y evaluación. | M11 y M12 | K2 y K3. | 3 |
| 4\. Evaluación cognitiva (MMSE) | Un puntaje MMSE por paciente y visita clínica. | M13 | K5. | 4 |
| 5\. Agitación por turno | Un paciente por turno asistencial observado. | M14 y M15 | K7. | 5 |

**Figura 1.** Análisis dimensional 1: sesiones de estimulación musical y sensorial

![Diagrama radial de Sesiones de estimulación musical y sensorial. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image2.png)

**Figura 2.** Análisis dimensional 2: adherencia a la intervención

![Diagrama radial de Adherencia a la intervención. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image3.png)

> **Nota.** «Semana» se refiere a las semanas en intervención de cada paciente. La actividad, la modalidad y el responsable son los de la sesión más reciente del paciente (sección 3.6.2): el OLTP no guarda programa ni asignación de cuidador.

**Figura 3.** Análisis dimensional 3: evaluación CMAI y CSDD

![Diagrama radial de Evaluación CMAI y CSDD. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image4.png)

> **Nota.** Música, intervención y cuidador se vinculan con las reglas de la sección 3.6.2. «Responsable» corresponde al responsable de las sesiones del periodo vinculado.

**Figura 4.** Análisis dimensional 4: evaluación cognitiva (MMSE)

![Diagrama radial de Evaluación cognitiva (MMSE). Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image8.png)

> **Nota.** El MMSE no se analiza por música ni por cuidador porque se toma en la visita clínica. La intervención se vincula con las sesiones acumuladas hasta la fecha del MMSE (sección 3.6.2).

**Figura 5.** Análisis dimensional 5: agitación por turno

![Diagrama radial de Agitación por turno. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image5.png)

> **Nota.** La música se vincula con las sesiones del mismo trimestre (sección 3.6.2). «Responsable» corresponde al responsable del turno.

# IV. ETL Y DATAMART

*Pendiente de redacción.* El datamart se construirá en una base de datos separada del OLTP, a partir de las dimensiones y los análisis dimensionales de la sección III (3.5 a 3.7).

# V. APLICACIÓN (VISUALIZACIÓN)

Esta sección define los reportes que presentan los indicadores de la hoja de gestión (3.3) y los modelos de reporte con datos simulados. Las fichas FR01 a FR08 corresponden a los anexos 1 a 8 (sección IX).

## 5.1. Reportes para la gestión del centro

Cuadro de reportes e indicadores

| **Reporte**                     | **Contenido y presentación**                                                                                                                 | **Filtros principales**                                                         |
| ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| RP01. Respuesta por sesión      | K1 y K6. Tasa positiva, latencia y porcentaje sin respuesta, con sus denominadores. Mostrar el efecto durante el resto del día por separado. | Paciente, tiempo, música, intervención y cuidador.                              |
| RP02. Evolución de evaluaciones | K2, K3 y K5. Tendencias, cambios, respondedores CMAI, cruces CSDD y cantidad de pacientes evaluados o con par válido.                        | Paciente y tiempo. Música, intervención y cuidador según la matriz de cada KPI. |
| RP03. Seguimiento de adherencia | K4. Adherencia, total de pacientes en intervención, sesiones y minutos por semana.                                                           | Paciente, tiempo, intervención y cuidador.                                      |
| RP04. Agitación por turno       | K7. Episodios, turnos válidos, tasa por paciente y diferencia entre trimestres comparables.                                                  | Paciente, tiempo, turno, música, intervención y cuidador.                              |

## 5.2. Modelos de reportes para la hoja de gestión

Los reportes presentan los indicadores calculados a partir de las fichas de recolección. Los ejemplos utilizan datos simulados y periodos ilustrativos para mostrar el cálculo y la presentación de los resultados.

| **Reporte**                      | **Origen de los datos**                           | **Indicadores**                                    |
| -------------------------------- | ------------------------------------------------- | -------------------------------------------------- |
| RP01 · Respuesta por sesión      | FR02 · Música utilizada y FR03 · Diario de sesión | K1 · Respuesta positiva y K6 · Tiempo de respuesta |
| RP02 · Evolución de evaluaciones | FR05 · CMAI, FR06 · Cornell y FR07 · MMSE         | K2 · CMAI, K3 · CSDD y K5 · MMSE                   |
| RP03 · Seguimiento de adherencia | FR03 · Diario y FR04 · Control semanal            | K4 · Adherencia                                    |
| RP04 · Agitación por turno       | FR08 · Episodios por turno                        | K7 · Reducción de episodios                        |

Las tablas identifican el periodo, los filtros y la cantidad de registros válidos. El código de paciente permite relacionar las fuentes y mantener la identificación seudonimizada.

### **RP01 Respuesta por sesión**

**Ejemplo con datos simulados | Julio de 2024**

Origen de los datos: FR02 y FR03. Filtros disponibles: paciente, fecha, música, actividad y cuidador.

| **Indicador**                     | **Cálculo del ejemplo**                                               | **Resultado** |
| --------------------------------- | --------------------------------------------------------------------- | ------------- |
| K1 · Tasa de respuesta positiva   | 32 sesiones con experiencia positiva ÷ 40 con experiencia registrada  | 80,0 %        |
| K6 · Tiempo promedio de respuesta | 36 minutos acumulados ÷ 12 sesiones con latencia válida               | 3,0 min       |
| Sesiones sin respuesta            | 8 sesiones con ausencia confirmada ÷ 20 sesiones musicales observadas | 40,0 %        |

Las 40 sesiones con experiencia registrada son sesiones con música: en el OLTP toda sesión tiene música. La latencia se calcula en la parte de sesiones musicales observadas con respuesta válida. El efecto durante el resto del día se registra aparte.

| **Estado durante la sesión** | **Registros válidos** |
| ---------------------------- | --------------------- |
| Positiva                     | 32                    |
| Neutra                       | 6                     |
| Negativa                     | 2                     |
| Total                        | 40                    |

Antecedente de los campos del diario: Baker et al. (2019) [2].

### **RP02 Evolución de evaluaciones**

**Ejemplo con datos simulados | Corte de septiembre de 2024**

Origen de los datos: FR05, FR06 y FR07. Filtros disponibles: paciente, fechas y otros filtros disponibles por indicador.

| **Indicador**                | **Registros del ejemplo**      | **Operación**                              | **Resultado** |
| ---------------------------- | ------------------------------ | ------------------------------------------ | ------------- |
| K2 · Reducción promedio CMAI | 5 pacientes con par válido     | 58,0 inicial − 51,0 seguimiento            | 7,0 puntos    |
| K3 · Reducción promedio CSDD | 5 pacientes con par válido     | 13,0 inicial − 10,0 seguimiento            | 3,0 puntos    |
| K5 · Puntaje promedio MMSE   | 5 pacientes con puntaje válido | 108 puntos de las últimas evaluaciones ÷ 5 | 21,6 puntos   |

Los promedios inicial y de seguimiento de CMAI y CSDD se calculan con los mismos pacientes en cada indicador. Los conteos de respondedores CMAI y de cruces del corte CSDD requieren los pares individuales.

Antecedente de presentación de resultados de agitación: McCreedy et al. (2022) [10].

La captura siguiente reproduce un fragmento publicado de HOMESIDE. Los valores del cuadro anterior corresponden al ejemplo simulado del proyecto.

![](images/image6.jpg)

Baker et al. (2023), tabla 2. Fragmento publicado de MMSE al inicio y a los 90 días.

### **RP03 Seguimiento de adherencia**

**Ejemplo con datos simulados | Semana 30 de 2024**

Origen de los datos: FR03 y FR04. Filtros disponibles: paciente, semana, actividad y responsable de las sesiones.

| **Estado de los pacientes en intervención** | **Cantidad** |
| ------------------------------------------- | ------------ |
| Cumple la dosis semanal                     | 15           |
| No cumple la dosis semanal                  | 5            |
| Total en intervención                       | 20           |

**K4 · Adherencia semanal**

15 pacientes que cumplen ÷ 20 pacientes en intervención = 75,0 %.

Para clasificar el cumplimiento, FR04 consolida por paciente las sesiones realizadas y los minutos de esa semana. El criterio de este proyecto es más de dos sesiones y al menos 30 minutos acumulados. Un paciente está en intervención en la semana si esa semana queda entre su primera y su última sesión registradas; una semana sin sesiones cuenta como «no cumple».

Antecedente publicado de reporte de adherencia: Baker et al. (2023) [4].

El artículo de resultados empleó una definición distinta para el ensayo completo. Su porcentaje corresponde a esa definición.

![](images/image7.jpg)

Baker et al. (2023), sección Results. Fragmento de los porcentajes publicados de adherencia.

### **RP04 Agitación por turno**

**Ejemplo con datos simulados | Primer y tercer trimestre de 2024**

Origen de los datos: FR08. Filtros disponibles: paciente, trimestre, tipo de turno y responsable.

| **Paciente** | **Turnos válidos<br>inicial** | **Episodios<br>inicial** | **Turnos válidos<br>reciente** | **Episodios<br>reciente** | **Diferencia de tasas** |
| ------------ | ----------------------------- | ------------------------ | ------------------------------ | ------------------------- | ----------------------- |
| P001         | 10                            | 30                       | 10                             | 22                        | 0,8                     |
| P002         | 10                            | 26                       | 10                             | 20                        | 0,6                     |

**K7 · Reducción promedio de episodios por turno**

Promedio de la diferencia por paciente = (0,8 + 0,6) ÷ 2 = 0,7 episodios por turno.

Dividir los episodios por los turnos válidos en cada trimestre. Restar la tasa reciente de la inicial para cada paciente con dos trimestres comparables. Un turno sin observación no entra en el denominador. Si se observó el turno y no hubo episodios, se registra cero.

Antecedente de observación de la agitación: Mor (2021) [11].

El conteo por turno y la comparación trimestral se definieron para el proyecto.


# VI. RESULTADOS Y DISCUSIÓN

*Pendiente de redacción.*

# VIII. REFERENCIAS

Las referencias siguen el formato APA 7 y se identifican por DOI. Los números son los que se usan entre corchetes en las secciones III y IX.

1. Alexopoulos, G. S., Abrams, R. C., Young, R. C., & Shamoian, C. A. (1988). Cornell Scale for Depression in Dementia. *Biological Psychiatry, 23*(3), 271–284. https://doi.org/10.1016/0006-3223(88)90038-8

2. Baker, F. A., Bloska, J., Braat, S., Bukowska, A. A., Clark, I., Hsu, M. H., Kvamme, T., Lautenschlager, N., Lee, Y.-E. C., Smrokowska-Reichmann, A., Sousa, T. V., Stensæth, K., Tamplin, J., Wosch, T., & Odell-Miller, H. (2019). HOMESIDE: Home-based family caregiver-delivered music and reading interventions for people living with dementia: Protocol of a randomised controlled trial. *BMJ Open, 9*(11), Article e031332. https://doi.org/10.1136/bmjopen-2019-031332

3. Baker, F. A., Lee, Y.-E. C., Sousa, T. V., Stretton-Smith, P. A., Tamplin, J., Sveinsdottir, V., Geretsegger, M., Wake, J. D., Assmus, J., & Gold, C. (2022). Clinical effectiveness of music interventions for dementia and depression in elderly care (MIDDEL): Australian cohort of an international pragmatic cluster-randomised controlled trial. *The Lancet Healthy Longevity, 3*(3), e153–e165. https://doi.org/10.1016/S2666-7568(22)00027-7

4. Baker, F. A., Pac Soo, V., Bloska, J., Blauth, L., Bukowska, A. A., Flynn, L., Hsu, M. H., Janus, E., Johansson, K., Kvamme, T., Lautenschlager, N., Miller, H., Pool, J., Smrokowska-Reichmann, A., Stensæth, K., Teggelove, K., Warnke, S., Wosch, T., Odell-Miller, H., . . . Tamplin, J. (2023). Home-based family caregiver-delivered music and reading interventions for people living with dementia (HOMESIDE trial): An international randomised controlled trial. *eClinicalMedicine, 65*, Article 102224. https://doi.org/10.1016/j.eclinm.2023.102224

5. Cohen-Mansfield, J., Marx, M. S., & Rosenthal, A. S. (1989). A description of agitation in a nursing home. *Journal of Gerontology, 44*(3), M77–M84. https://doi.org/10.1093/geronj/44.3.M77

6. Flo, B. K., Matziorinis, A. M., Skouras, S., Sudmann, T. T., Gold, C., & Koelsch, S. (2022). Study protocol for the Alzheimer and music therapy study: An RCT to compare the efficacy of music therapy and physical activity on brain plasticity, depressive symptoms, and cognitive decline, in a population with and at risk for Alzheimer's disease. *PLOS ONE, 17*(6), Article e0270682. https://doi.org/10.1371/journal.pone.0270682

7. Folstein, M. F., Folstein, S. E., & McHugh, P. R. (1975). "Mini-mental state": A practical method for grading the cognitive state of patients for the clinician. *Journal of Psychiatric Research, 12*(3), 189–198. https://doi.org/10.1016/0022-3956(75)90026-6

8. Gerdner, L. A. (2012). Individualized music for dementia: Evolution and application of evidence-based protocol. *World Journal of Psychiatry, 2*(2), 26–32. https://doi.org/10.5498/wjp.v2.i2.26

9. Matziorinis, A. M., Leemans, A., Skouras, S., Flo, B. K., Bashevkin, T., & Koelsch, S. (2024). The effects of musicality on brain network topology in the context of Alzheimer's disease and memory decline. *Imaging Neuroscience, 2*, Article imag-2-00248. https://doi.org/10.1162/imag_a_00248

10. McCreedy, E. M., Sisti, A., Gutman, R., Dionne, L., Rudolph, J. L., Baier, R., Thomas, K. S., Olson, M. B., Zediker, E. E., Uth, R., Shield, R. R., & Mor, V. (2022). Pragmatic trial of personalized music for agitation and antipsychotic use in nursing home residents with dementia. *Journal of the American Medical Directors Association, 23*(7), 1171–1177. https://doi.org/10.1016/j.jamda.2021.12.030

11. Mor, V. (2021). *Music & MEmory: A pragmatic TRial for nursing home residents with ALzheimer's disease (METRIcAL)* (Protocol, version 3.0; ClinicalTrials.gov Identifier NCT03821844) [Protocolo de ensayo clínico]. ClinicalTrials.gov. https://clinicaltrials.gov/study/NCT03821844

12. Slattery, C. F., Agustus, J. L., Paterson, R. W., McCallion, O., Foulkes, A. J. M., Macpherson, K., Carton, A. M., Harding, E., Golden, H. L., Jaisin, K., Mummery, C. J., Schott, J. M., & Warren, J. D. (2019). The functional neuroanatomy of musical memory in Alzheimer's disease. *Cortex, 115*, 357–370. https://doi.org/10.1016/j.cortex.2019.02.003

13. Ting, B., Chen, D. T.-L., Hsu, W.-T., Liang, C.-S., Malau, I. A., Li, W.-C., Lee, S.-L., Jingling, L., & Su, K.-P. (2023). Does music intervention improve anxiety in dementia patients? A systematic review and meta-analysis of randomized controlled trials. *Journal of Clinical Medicine, 12*(17), Article 5497. https://doi.org/10.3390/jcm12175497

14. Ting, B., Chen, D. T.-L., Hsu, W.-T., Tsai, C.-L., Malau, I. A., Lee, S.-L., & Jingling, L. (2024). Multifaceted music therapy for depression in dementia: A network meta-analysis of randomized controlled trials. *European Journal of Investigation in Health, Psychology and Education, 14*(2), 351–367. https://doi.org/10.3390/ejihpe14020024

15. van der Steen, J. T., van der Wouden, J. C., Methley, A. M., Smaling, H. J. A., Vink, A. C., & Bruinsma, M. S. (2025). Music-based therapeutic interventions for people with dementia. *Cochrane Database of Systematic Reviews*, (3), Article CD003477. https://doi.org/10.1002/14651858.CD003477.pub5

# IX. ANEXOS

Los anexos reúnen los formularios de recolección de datos que se utilizan en el proyecto y la descripción de cada uno. Están numerados: el Anexo 1 corresponde a la ficha FR01, el Anexo 2 a la FR02, y así hasta el Anexo 8 (FR08). Los formularios identifican su procedencia y los datos que alimentan la hoja de gestión. Para las evaluaciones clínicas se registran los puntajes mediante fichas de transcripción; la aplicación de los ítems se realiza con la versión autorizada de cada escala.

| **Anexo** | **Ficha** | **Descripción** | **Quién registra y cuándo** | **Indicador y reporte** |
| --- | --- | --- | --- | --- |
| Anexo 1 | FR01 · Perfil clínico y de visita | Código, sexo, fecha de ingreso y salida, y por visita: centro, edad, educación, estado civil, residencia, diagnóstico, estado cognitivo, síntomas, medicación y perfil genético. | Personal clínico y administración: la sección A al ingreso y las demás en cada visita clínica. | Dimensión Paciente · RP01 a RP04 |
| Anexo 2 | FR02 · Música utilizada | Sesión, paciente, lista y pistas reproducidas (orden, hora de inicio y de fin) para identificar la exposición musical. | Personal: una fila por cada pista reproducida a un participante. | Cortes de K1 y K6 · RP01 |
| Anexo 3 | FR03 · Diario de sesión | Experiencia registrada, actividad, participación y horas; la sección local añade inicio de música, respuesta observada con su tipo y puntaje breve de agitación. | Cuidador o personal: una ficha por participante y sesión. | K1, K6 y datos de origen de K4 · RP01 y RP03 |
| Anexo 4 | FR04 · Control semanal (calculado) | Pacientes en intervención, sesiones realizadas y minutos acumulados por semana, derivados de FR03. | Sistema: se calcula; no se llena a mano. | K4 · RP03 |
| Anexo 5 | FR05 · Registro CMAI | Puntaje total inicial y de seguimiento, fechas y ventana de observación. | Personal, por entrevista: cada 90 días. | K2 · RP02 |
| Anexo 6 | FR06 · Registro CSDD | Puntaje total inicial y de seguimiento y fechas de evaluación. | Evaluador, por entrevista al cuidador y al paciente: cada 90 días. | K3 · RP02 |
| Anexo 7 | FR07 · Registro MMSE | Puntaje total, paciente, fecha y visita clínica; registra también MoCA, CDR y GDS de la misma visita. | Evaluador entrenado: en cada visita clínica. | K5 · RP02 |
| Anexo 8 | FR08 · Agitación por turno | Total de episodios, turno observado, cobertura, fecha y responsable. | Cuidador del turno: al cierre de cada turno. | K7 · RP04 |

RP01 = respuesta por sesión. RP02 = evolución de evaluaciones. RP03 = seguimiento de adherencia. RP04 = agitación por turno (secciones 5.1 y 5.2).

El código de paciente vincula los registros de las distintas fichas. El código de sesión relaciona el diario con la música utilizada. Cada ficha identifica al responsable que la registra, y el sistema guarda automáticamente la fecha y hora de captura, la fecha de modificación y la ficha de origen (FR01 a FR08) de cada registro principal.

> **Adaptación al OLTP (26/11/2026).** Los formularios FR01 a FR08 se adaptaron a lo que almacena el OLTP `BD_Musicoterapia_Alzheimer`: cada campo corresponde a una columna de la base y no se piden datos que la base no guarda. Cuando la versión anterior de un formulario y el OLTP diferían, prevalece el OLTP. El detalle de cada cambio está en `docs/Cambios_Hoja_Maestra_Adaptacion_OLTP.md`.
>
> **Decisiones sobre K4 y K2 (26/11/2026).** El OLTP no registra qué pacientes están «en intervención» cada semana. Para el KPI 4 se adoptó como vigencia el periodo comprendido entre la primera y la última sesión registradas de cada paciente; por eso FR04 pasa a ser un resumen calculado a partir de FR03, y se ajustaron el KPI 4, el grano «Adherencia», la Figura 2 (con una nota) y el reporte RP03. Del KPI 2 se retiró «por grupo de conductas», porque el OLTP guarda solo el puntaje total del CMAI. Ver `docs/Verificacion_KPIs_OLTP.md`.
>
> **Cambios en el OLTP (26/11/2026).** A partir de la revisión de cumplimiento se modificó el propio OLTP (con respaldo previo): se normalizaron los géneros duplicados y las listas repetidas, se agregaron restricciones de integridad e índices, se agregaron las columnas de trazabilidad (fecha de registro, fecha de modificación y ficha de origen) y se regeneraron los estados de los datos de prueba (participaciones ausentes e interrumpidas, puntajes no evaluables, turnos parcialmente observados y respuesta positiva independiente de la experiencia). La marca «escenario» y los criterios de inclusión se documentaron en la sección 3.1. Ver `docs/Cambios_OLTP_D18_D25.md`.

## Anexo 1. Perfil clínico y de visita (FR01)

**Descripción.** Ficha del perfil del paciente y de cada visita clínica: código, sexo, fechas de ingreso y salida, centro, edad, educación, estado civil, residencia, diagnóstico, estado cognitivo, síntomas, medicación y perfil genético. La completan el personal clínico y la administración (la sección A al ingreso y las secciones B a F en cada visita).

Adaptado de los datos iniciales de HOMESIDE y ALMUTH.

**Fuentes:** Baker et al. (2019) [2]; Flo et al. (2022) [6].

> **Adaptado al OLTP.** Se agregan: centro de atención, estado civil, tipo de residencia, años de educación, estado cognitivo, síntomas de la visita, medicación por visita y perfil genético. Dejan de registrarse (el OLTP no los almacena): código CIE-10, BIMS, enfermedades previas, tabaquismo, Gold-MSI, historia y preferencias musicales, fuente de las preferencias y observaciones.

Completar la sección A al ingreso. Completar las secciones B a F en cada visita clínica. La gravedad se obtiene del estado cognitivo (sección C) y del CDR registrado en FR07.

**A. Paciente**

| **Campo** | **Registro** |
| --- | --- |
| Código de paciente / fecha de ingreso al programa | \_\_\_\_\_\_\_\_\_\_ / \_\_/\_\_/\_\_\_\_ |
| Sexo registrado | ☐ Femenino ☐ Masculino ☐ No especificado |
| Fecha de salida del programa, si corresponde | \_\_/\_\_/\_\_\_\_ |
| Responsable del registro (código) | \_\_\_\_\_\_\_\_\_\_ |

**B. Visita clínica**

| **Campo** | **Registro** |
| --- | --- |
| Número de visita / fecha | \_\_\_\_ / \_\_/\_\_/\_\_\_\_ |
| Centro de atención (código) | \_\_\_\_\_\_\_\_\_\_ |
| Edad en la visita | \_\_\_\_ años |
| Años de educación completados | \_\_\_\_ años |
| Estado civil | ☐ Casado ☐ Soltero ☐ Viudo ☐ Divorciado ☐ Separado |
| Tipo de residencia | ☐ Domicilio propio ☐ Residencia asistida |
| Responsable del registro (código) | \_\_\_\_\_\_\_\_\_\_ |

**C. Diagnóstico de la visita**

| **Campo** | **Registro** |
| --- | --- |
| Diagnóstico registrado | ☐ Enfermedad de Alzheimer ☐ Deterioro cognitivo ☐ Otro: \_\_\_\_\_\_\_\_\_\_ |
| Estado cognitivo | ☐ Deterioro leve ☐ Demencia ☐ Otro: \_\_\_\_\_\_\_\_\_\_ |
| Diagnóstico de Alzheimer / papel en el diagnóstico | ☐ Sí ☐ No / ☐ Principal ☐ Contribuyente |
| Fecha del diagnóstico | \_\_/\_\_/\_\_\_\_ |

**D. Síntomas de la visita**

| **Síntoma** | **¿Presenta?** | **Severidad, si presenta** |
| --- | --- | --- |
| Agitación | ☐ Sí ☐ No | ☐ Leve ☐ Moderada ☐ Grave |
| Apatía | ☐ Sí ☐ No | ☐ Leve ☐ Moderada ☐ Grave |
| Ansiedad | ☐ Sí ☐ No | ☐ Leve ☐ Moderada ☐ Grave |
| Depresión | ☐ Sí ☐ No | ☐ Leve ☐ Moderada ☐ Grave |

**E. Medicación de la visita**

| **Medicamento (nombre según el catálogo del sistema)** |
| --- |
|  |
|  |
|  |
|  |
|  |
|  |

Anotar un medicamento por fila. El sistema no distingue «ninguna» de «no consta»: una visita sin medicamentos queda sin filas. La clase terapéutica (antipsicótico, antidepresivo, ansiolítico) no se registra.

**F. Perfil genético, si consta**

| **Campo** | **Registro** |
| --- | --- |
| Código de genotipo APOE (1 a 6) / cantidad de alelos e4 | \_\_\_\_ / ☐ 0 ☐ 1 ☐ 2 |

Es un dato sensible: registrarlo solo si consta en el registro clínico.

## Anexo 2. Música utilizada en la sesión (FR02)

**Descripción.** Ficha de la música utilizada: una fila por cada pista reproducida a un participante, con la lista de reproducción, el orden y las horas de inicio y de fin. La completa el personal.

Adaptado del registro de metadatos musicales y uso del programa descrito en METRIcAL. El vínculo con la sesión se agrega para este proyecto.

**Fuente:** Mor (2021) [11].

> **Adaptado al OLTP.** Se registra la lista de reproducción de la sesión, el orden y las horas de inicio y de fin de cada pista. La duración de la pista y el número de reproducciones se calculan a partir de esas filas. Dejan de registrarse: el campo «Uso de música» (pista identificada, lista identificada, música sin detalle, sesión sin música), la duración y las reproducciones como datos escritos.

Completar una fila por cada pista reproducida a un participante. Usar el mismo código de sesión y de paciente del diario FR03.

| **Campo** | **Registro** |
| --- | --- |
| Código de paciente / código de sesión | \_\_\_\_\_\_\_\_\_\_ / \_\_\_\_\_\_\_\_\_\_ |
| Fecha / responsable | \_\_/\_\_/\_\_\_\_ / \_\_\_\_\_\_\_\_\_\_ |
| Lista de reproducción | Nombre: \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |

| **Orden** | **Título de la pista** | **Artista** | **Álbum** | **Género** | **Año de publicación** | **Inicio** | **Fin** |
| --- | --- | --- | --- | --- | --- | --- | --- |
|  |  |  |  |  |  |  |  |
|  |  |  |  |  |  |  |  |
|  |  |  |  |  |  |  |  |
|  |  |  |  |  |  |  |  |
|  |  |  |  |  |  |  |  |
|  |  |  |  |  |  |  |  |
|  |  |  |  |  |  |  |  |

Registrar el orden de reproducción y la hora de inicio y de fin de cada pista. El tiempo de la pista y el tiempo de sesión se registran por separado. Cada pista se da de alta una sola vez en el catálogo con su título, álbum, año de publicación, al menos un artista y un género; si se conocen, también su valencia y activación (escala de 1 a 9) y si tiene letra.

## Anexo 3. Diario de sesión (FR03)

**Descripción.** Diario de la sesión por participante: participación, actividad, experiencia registrada, efecto durante el resto del día y, en la sección complementaria, inicio de la música, respuesta observada y puntaje breve de agitación. Lo completa el cuidador o el personal.

Adaptado del diario para cuidadores descrito en HOMESIDE. La sección de observación complementaria es de elaboración propia.

**Fuente:** Baker et al. (2019) [2].

> **Adaptado al OLTP.** La asistencia pasa a «participación» (completa, interrumpida, ausente) con ingreso y salida del paciente y motivo de interrupción. El tipo de actividad se limita a escucha, canto y estimulación sensorial. Se agrega el tipo de respuesta observada. Dejan de registrarse: las marcas «sin música» y «hora no registrada», la opción «otra o combinada» y los cuatro grupos del puntaje breve de agitación (queda el total).

El cuidador completa una ficha por participante y sesión. Si la sesión fue grupal, el código de sesión es común y el código de paciente distingue cada registro.

| **Campo** | **Registro** |
| --- | --- |
| Código de sesión / paciente / cuidador | \_\_\_\_\_\_\_\_\_\_ / \_\_\_\_\_\_\_\_\_\_ / \_\_\_\_\_\_\_\_\_\_ |
| Fecha / inicio / fin de la sesión | \_\_/\_\_/\_\_\_\_ Inicio \_\_:\_\_ Fin \_\_:\_\_ |
| Ingreso y salida del paciente | Ingreso \_\_:\_\_ Salida \_\_:\_\_ |
| Participación / modalidad | ☐ Completa ☐ Interrumpida ☐ Ausente \| ☐ Individual ☐ Grupal |
| Motivo de la interrupción | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |
| Tipo de actividad | ☐ Escucha ☐ Canto ☐ Estimulación sensorial |
| Experiencia durante la sesión | ☐ Negativa ☐ Neutra ☐ Positiva ☐ No sabe |
| Efecto durante el resto del día | ☐ Negativo ☐ Neutro ☐ Positivo ☐ No sabe |
| Comentarios | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |

**Observación complementaria del proyecto**

| **Campo** | **Registro** |
| --- | --- |
| Hora de inicio de la música | \_\_:\_\_ |
| Primera respuesta positiva | ☐ Observada ☐ Sin respuesta observada ☐ No se observó |
| Hora de primera respuesta / tiempo | \_\_:\_\_ / \_\_\_\_ minutos desde el inicio de la música |
| Tipo de respuesta observada | ☐ Sonrisa ☐ Alegría ☐ Canto ☐ Movimiento ☐ Participación ☐ Calma |
| Pista en curso (orden) / observador (código) | \_\_\_\_ / \_\_\_\_\_\_\_\_\_\_ |
| Descripción de la respuesta | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |

Registrar «sin respuesta observada» si se observó la sesión y no hubo respuesta positiva. Dejar el tiempo en blanco si no se registró respuesta. Cero minutos corresponde a una respuesta inmediata observada. La hora de inicio de la música cae dentro de la sesión; si no consta, se deja en blanco y el sistema no distingue entre «sin música» y «hora no registrada».

**Puntaje breve de agitación del proyecto**

| **Registro** | **Antes (0–16)** | **Después (0–16)** |
| --- | --- | --- |
| Puntaje total |  |  |

Escala breve de elaboración propia: cuatro grupos de conducta (alteraciones en la vocalización, agitación motora, agresividad y resistencia al cuidado) calificados de 0 a 4. Se registra únicamente el total, antes y después de la sesión; el OLTP no guarda el puntaje de cada grupo. Es un registro complementario de sesión. Los KPI K2 y K7 conservan como insumo el CMAI y el conteo por turno, respectivamente.

## Anexo 4. Control semanal de adherencia (FR04)

**Descripción.** Resumen semanal calculado a partir del FR03: pacientes en intervención, sesiones realizadas y minutos acumulados por semana. No se llena a mano.

Ficha de elaboración propia basada en el criterio semanal del protocolo original de HOMESIDE y en las horas del diario FR03.

**Fuente:** Baker et al. (2019) [2].

> **Adaptado al OLTP.** FR04 deja de llenarse a mano: el OLTP no tiene una tabla de control semanal, así que la ficha es un resumen calculado a partir de los diarios FR03 de cada paciente. Dejan de registrarse: el programa, la vigencia y la cobertura del registro marcadas por una persona, la clasificación «indeterminada» y el responsable de la ficha. Un paciente está **en intervención** en una semana ISO si esa semana queda entre la semana de su primera sesión y la de su última sesión registradas, ambas incluidas.

El sistema genera una ficha por cada paciente y semana en intervención, con estos datos:

| **Campo** | **Contenido calculado** |
| --- | --- |
| Paciente | Código de paciente |
| Semana ISO y fechas | Año \_\_\_\_ Semana \_\_ Del \_\_/\_\_ al \_\_/\_\_ |
| Total de sesiones / minutos | \_\_ sesiones realizadas / \_\_ minutos acumulados |
| Clasificación semanal | Cumple / No cumple |

| **Código de sesión** | **Fecha** | **Inicio** | **Fin** | **Minutos realizados** |
| --- | --- | --- | --- | --- |
|  |  |  |  |  |
|  |  |  |  |  |
|  |  |  |  |  |

Las filas salen de los diarios FR03 de la semana: son las participaciones completas o interrumpidas, y los minutos van desde el ingreso hasta la salida del paciente. Cumple si realizó más de dos sesiones y acumuló al menos 30 minutos en la semana. Una semana en intervención sin sesiones se clasifica «No cumple», con 0 sesiones y 0 minutos.

## Anexo 5. Resultado de agitación CMAI (FR05)

**Descripción.** Ficha de transcripción del puntaje total del CMAI inicial y de seguimiento, con sus fechas y la ventana de observación de una semana. La completa el personal, por entrevista, cada 90 días.

Ficha de transcripción propia. El instrumento de referencia es el CMAI de Cohen-Mansfield et al. La ventana de una semana sigue el protocolo METRIcAL.

**Fuentes:** Cohen-Mansfield et al. (1989) [5]; Mor (2021) [11].

> **Adaptado al OLTP.** Se agrega la hora de la evaluación, el motivo si no hay puntaje y la forma de cálculo. Dejan de registrarse: la versión o idioma del instrumento, el código del informante, el código del formulario aplicado y las observaciones. La ventana observada termina el día de la evaluación y empieza 7 días antes.

El evaluador transcribe el resultado del instrumento aplicado. Completar una ficha por paciente y evaluación. La periodicidad prevista para el seguimiento del proyecto es de tres meses.

| **Campo** | **Registro** |
| --- | --- |
| Código del paciente / fecha y hora | \_\_\_\_\_\_\_\_\_\_ / \_\_/\_\_/\_\_\_\_ \_\_:\_\_ |
| Evaluador / etapa de evaluación | \_\_\_\_\_\_\_\_\_\_ ☐ Inicial ☐ Seguimiento |
| Instrumento | CMAI de 29 ítems (el sistema asigna la condición «Intervención») |
| Ventana observada | Desde \_\_/\_\_/\_\_\_\_ hasta \_\_/\_\_/\_\_\_\_ |
| Puntaje total / rango | \_\_\_\_ puntos (rango 29–203) |
| Estado del puntaje | ☐ Válido ☐ No evaluable ☐ No consta |
| Motivo, si no hay puntaje | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |
| Forma de cálculo del puntaje | ☐ Puntuación directa |

## Anexo 6. Resultado de síntomas depresivos CSDD (FR06)

**Descripción.** Ficha de transcripción del puntaje total del CSDD inicial y de seguimiento, con sus fechas. La completa el evaluador, por entrevista al cuidador y al paciente, cada 90 días.

Ficha de transcripción propia. El instrumento de referencia es la escala Cornell de Alexopoulos et al.

**Fuente:** Alexopoulos et al. (1988) [1].

> **Adaptado al OLTP.** Se agrega la hora de la evaluación, el motivo si no hay puntaje y la forma de cálculo. Dejan de registrarse: la versión o idioma, el código del informante, el código del formulario aplicado y las observaciones. El periodo evaluado termina el día de la evaluación y empieza 7 días antes.

El evaluador transcribe el resultado del instrumento aplicado. Completar una ficha por paciente y evaluación. La periodicidad prevista para el seguimiento del proyecto es de tres meses.

| **Campo** | **Registro** |
| --- | --- |
| Código del paciente / fecha y hora | \_\_\_\_\_\_\_\_\_\_ / \_\_/\_\_/\_\_\_\_ \_\_:\_\_ |
| Evaluador / etapa de evaluación | \_\_\_\_\_\_\_\_\_\_ ☐ Inicial ☐ Seguimiento |
| Instrumento | CSDD / Cornell de 19 ítems (el sistema asigna la condición «Intervención») |
| Periodo evaluado | Del \_\_/\_\_/\_\_\_\_ al \_\_/\_\_/\_\_\_\_ |
| Puntaje total / rango | \_\_\_\_ puntos (rango 0–38) |
| Estado del puntaje | ☐ Válido ☐ No evaluable ☐ No consta |
| Motivo, si no hay puntaje | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |
| Forma de cálculo del puntaje | ☐ Puntuación directa |

## Anexo 7. Resultado cognitivo MMSE (FR07)

**Descripción.** Ficha de transcripción del puntaje total del MMSE por visita clínica; registra también el MoCA, el CDR y el GDS de la misma visita. La completa un evaluador entrenado.

Ficha de transcripción propia. El instrumento de referencia es el MMSE de Folstein et al.

**Fuente:** Folstein et al. (1975) [7].

> **Adaptado al OLTP.** La evaluación se registra en la visita clínica, por lo que la periodicidad es la de las visitas (intervalo variable) y no una cadencia fija de tres meses. Se agrega el número de visita, la hora, el motivo si no hay puntaje, la forma de cálculo y los demás instrumentos de la visita (MoCA, CDR, GDS). Dejan de registrarse: la versión o idioma, el código del formulario aplicado y las observaciones.

El evaluador transcribe el resultado del instrumento aplicado en la visita clínica. Completar una ficha por paciente y visita.

| **Campo** | **Registro** |
| --- | --- |
| Código del paciente / fecha y hora | \_\_\_\_\_\_\_\_\_\_ / \_\_/\_\_/\_\_\_\_ \_\_:\_\_ |
| Evaluador / etapa de evaluación | \_\_\_\_\_\_\_\_\_\_ ☐ Inicial ☐ Seguimiento |
| Visita clínica (número) | \_\_\_\_ |
| Instrumento | MMSE |
| Puntaje total / rango | \_\_\_\_ puntos (rango 0–30) |
| Estado del puntaje | ☐ Válido ☐ No evaluable ☐ No consta |
| Motivo, si no hay puntaje | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |
| Forma de cálculo del puntaje | ☐ Puntuación directa |

**Otros instrumentos de la misma visita**

| **Instrumento** | **Rango** | **Puntaje** | **Estado del puntaje** |
| --- | --- | --- | --- |
| MoCA | 0–30 | \_\_\_\_ | ☐ Válido ☐ No evaluable ☐ No consta |
| CDR global | 0; 0,5; 1; 2; 3 | \_\_\_\_ | ☐ Válido ☐ No evaluable ☐ No consta |
| GDS (opcional) | 0–15 | \_\_\_\_ | ☐ Válido ☐ No evaluable ☐ No consta |

El CDR aporta la gravedad y el MoCA, la caracterización del paciente. El KPI 5 usa solo el MMSE.

## Anexo 8. Registro de episodios de agitación por turno (FR08)

**Descripción.** Ficha del total de episodios de agitación por turno, con el turno observado, la cobertura, la fecha y el responsable. La completa el cuidador del turno al cierre del turno.

Ficha de elaboración propia. El conteo de episodios por turno fue definido por el equipo. El estudio METRIcAL sirve como antecedente para la observación de la agitación.

**Fuente:** Mor (2021) [11].

> **Adaptado al OLTP.** Se registra solo el total de episodios del turno. Dejan de registrarse: el detalle de cada episodio (inicio, fin o cese, descripción breve) y la marca «dato incompleto», que la cobertura de observación reemplaza.

Completar una ficha por paciente y turno. Si la conducta agitada cesa y vuelve a aparecer, contar otro episodio.

| **Campo** | **Registro** |
| --- | --- |
| Código del paciente / responsable | \_\_\_\_\_\_\_\_\_\_ / \_\_\_\_\_\_\_\_\_\_ |
| Fecha / turno | \_\_/\_\_/\_\_\_\_ / ☐ Mañana ☐ Tarde ☐ Noche |
| Horario del turno | Inicio \_\_:\_\_ Fin \_\_:\_\_ |
| Cobertura de observación | ☐ Observado ☐ Observación parcial ☐ No observado |
| Total de episodios del turno | \_\_\_\_ |
| Observaciones | \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_ |

Registrar 0 si el turno fue observado y no hubo episodios. Si no se observó, dejar el total vacío. Identificar por separado los turnos de observación parcial al preparar la comparación.

