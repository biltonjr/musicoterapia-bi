**EXPERIENCIA CURRICULAR DE INTELIGENCIA DE NEGOCIOS**

**ESTIMULACIÓN MUSICAL Y SENSORIAL PERSONALIZADA PARA MEJORAR EL ESTADO DE ÁNIMO Y REDUCIR LA AGITACIÓN EN ADULTOS MAYORES CON ALZHEIMER LEVE A MODERADO: SISTEMA DE INTELIGENCIA DE NEGOCIOS PARA UN CENTRO GERIÁTRICO, 2022–2024**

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

[**I. RESUMEN 2**](#i-resumen)

[**II. REALIDAD PROBLEMÁTICA 3**](#ii-realidad-problemática)

[2.1. Solución propuesta 3](#_1n6f6hjsqqyf)

[2.2. La brecha 4](#_ce69cuzb3a3h)

[2.3. La necesidad de un sistema de BI 4](#21---la-necesidad-de-un-sistema-de-bi)

[**IV. REQUERIMIENTOS 5**](#iv-requerimientos)

[4.1 Fuentes y levantamiento de requerimientos 5](#41-fuentes-y-levantamiento-de-requerimientos)

[4.2 Lista de requerimientos 5](#42-lista-de-requerimientos)

[4.3 Hoja de gestión e indicadores 8](#43-hoja-de-gestión-e-indicadores)

[4.4 Reportes para la gestión del centro 11](#44-reportes-para-la-gestión-del-centro)

[4.5 Variables, dimensiones y medidas 11](#45-variables-dimensiones-y-medidas)

[4.6 Análisis dimensional final 12](#46-análisis-dimensional-final)

[4.7 Formularios de recolección de datos 15](#47-formularios-de-recolección-de-datos)

[4.8 Modelos de reportes para la hoja de gestión 24](#48-modelos-de-reportes-para-la-hoja-de-gestión)

[**V. ETL Y DATAMART 29**](#v-etl-y-datamart)

[**VI. APLICACIÓN (VISUALIZACIÓN) 29**](#vi-aplicación-visualización)

[**VII. RESULTADOS Y DISCUSIÓN 29**](#vii-resultados-y-discusión)

[**VIII. REFERENCIAS 29**](#viii-referencias)

#

# I. RESUMEN

# II. REALIDAD PROBLEMÁTICA

La demencia es un problema creciente en la salud pública. En 2021 vivían con demencia unos 55 millones de personas en el mundo y estimaciones indican que se duplicará en 20 años, siendo el Alzheimer la forma más común de esta enfermedad, representando entre el 60 y 80 % de los casos (Flo et al., 2022). No tiene cura y los fármacos solo alivian síntomas de forma limitada, por lo que se buscan intervenciones no farmacológicas.

Además de la pérdida de memoria, el Alzheimer causa síntomas emocionales y conductuales: depresión, ansiedad y agitación. Estos síntomas deterioran la calidad de vida del paciente y sobrecargan al personal. Casi la mitad de los residentes con demencia moderada o grave presenta agitación clínicamente importante, y los antipsicóticos usados para controlarla aumentan el riesgo de caídas y de muerte (McCreedy et al., 2022). En el ensayo METRIcAL, entre el 26 % y el 30 % de los residentes usaba antipsicóticos.

Se propone la estimulación musical y sensorial personalizada: música elegida según la historia del paciente, ofrecida en sesiones de canto, escucha o combinada con otros estímulos (luz, aromas, tacto). La hipótesis es que la memoria musical se conserva parcialmente en la enfermedad y que evocar recuerdos positivos mejora el ánimo o distrae del dolor. Pero la conservación no es total: la memoria semántica musical parece mantenerse y la episódica se deteriora (Slattery et al., 2019).

La revisión Cochrane 2025 (30 ensayos, 1.720 pacientes) halló:

| **Resultado**                   | **Efecto**               | **Certeza**     |
| ------------------------------- | ------------------------ | --------------- |
| **Depresión**                   | Mejora leve (SMD −0,23)  | Moderada        |
| ---                             | ---                      | ---             |
| **Agitación**                   | Sin efecto (−0,05)       | Moderada        |
| ---                             | ---                      | ---             |
| **Ansiedad**                    | Sin efecto (−0,15)       | Baja a muy baja |
| ---                             | ---                      | ---             |
| **Calidad de vida y cognición** | Sin efecto significativo | Baja            |
| ---                             | ---                      | ---             |

- Los ensayos grandes (METRIcAL, MIDDEL, HOMESIDE) no mostraron mejoras sostenidas.
- Los efectos dentro de la sesión son más consistentes que los de largo plazo, aunque el estudio de estrés de MIDDEL halló que ocurrían también leyendo un libro.
- La música activa con canto parece beneficiar más la depresión y la cognición que solo escuchar (Ting et al., 2024), pero la comparación es indirecta.
- Los efectos sobre ansiedad son inconsistentes entre revisiones (Ting 2023: −0,67; Cochrane: −0,15).

A pesar de lo anterior, persisten vacíos importantes que limitan su aplicación en un centro geriátrico:

- Los promedios ocultan diferencias entre pacientes: Un efecto pequeño en promedio puede esconder pacientes que responden mucho y otros que no.
- La personalización no está probada: No hay ensayo abierto que compare música preferida con no preferida ni música de la época del paciente con la que no lo es. La idea de la época proviene de estudios en adultos sanos.
- Los autores atribuyen parte de los resultados nulos a la implementación: dificultad para identificar la música preferida y para registrar las sesiones.
- No hay datos por sesión disponibles: Los ensayos grandes no comparten datos individuales.

Como el efecto promedio es pequeño y la evidencia es mixta, el proyecto no asume que la intervención funciona. Pregunta en qué medida mejora el ánimo y reduce la agitación en adultos mayores con Alzheimer leve a moderado en un centro geriátrico (2022–2024), y qué tipo de intervención y de música produce la mayor respuesta en cada perfil de paciente.

## 2.1. La necesidad de un sistema de BI

Cada sesión produce información (paciente, tipo de intervención, música, ánimo y agitación antes y después) que rara vez se registra y analiza de forma sistemática. Un data mart permite medir el cambio por sesión y comparar qué intervención y qué música dan más respuesta según el perfil del paciente. Esto apoya a quien decide qué ofrecer a cada paciente. Esta necesidad es una propuesta nuestra: debe confirmarse en las entrevistas.

# IV. REQUERIMIENTOS

## **4.1 Fuentes y levantamiento de requerimientos**

El levantamiento de información se basa en la revisión documental de HOMESIDE, METRIcAL, ALMUTH y las referencias de las escalas CMAI, CSDD y MMSE. A partir de estas fuentes se identifican los datos necesarios para describir al paciente, registrar cada sesión y comparar evaluaciones y turnos.

El capítulo relaciona los datos de entrada con la hoja de gestión. Los formularios establecen qué se registra y quién lo registra. Los reportes presentan los indicadores, sus denominadores y los filtros que corresponden a cada consulta.

### 4.2 Lista de requerimientos

Los requerimientos de información se organizan por paciente, música, sesión y evaluación periódica. Las tablas identifican el origen de cada campo y el rol responsable de registrarlo. Los formularios correspondientes se presentan en la sección 4.7.

## 4.2.1 Datos del paciente

| **Campo**                         | **Valores o escala**                                                                                          | **Origen**                                                                                    | **Quién registra** |
| --------------------------------- | ------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- | ------------------ |
| Código del paciente               | Código anonimizado, sin nombre ni documento                                                                   | METRIcAL (solo código de estudio)                                                             | Administración     |
| Edad y sexo                       | Número; categoría                                                                                             | ALMUTH, HOMESIDE                                                                              | Personal           |
| Diagnóstico                       | Código CIE-10                                                                                                 | HOMESIDE, METRIcAL (MDS)                                                                      | Personal clínico   |
| Etapa o gravedad                  | CDR; puntaje MMSE; BIMS                                                                                       | MIDDEL; METRIcAL (BIMS)                                                                       | Personal clínico   |
| Nivel educativo                   | Categorías                                                                                                    | ALMUTH                                                                                        | Personal           |
| Medicación                        | Antipsicóticos, antidepresivos y ansiolíticos (sí o no por tipo)                                              | METRIcAL, ALMUTH                                                                              | Personal clínico   |
| Enfermedades previas y tabaquismo | Texto o categorías                                                                                            | ALMUTH                                                                                        | Personal           |
| Habilidad musical autorreferida   | Puntaje Gold-MSI                                                                                              | ALMUTH                                                                                        | Paciente o familia |
| Historia y preferencias musicales | Lugar de nacimiento, dónde vivió de adolescente y de joven, instrumento o coro, géneros y artistas preferidos | Music Care; Gerdner 2012 (descripción general); METRIcAL (evaluación definida por el usuario) | Familia y personal |

## 4.2.2 Música y estímulo

| **Campo**                           | **Valores o escala**                                                       | **Origen**                                      | **Quién registra**    |
| ----------------------------------- | -------------------------------------------------------------------------- | ----------------------------------------------- | --------------------- |
| Artista, álbum, título              | Texto                                                                      | METRIcAL (metadatos del iPod)                   | Personal              |
| Duración y número de reproducciones | Minutos; entero                                                            | METRIcAL                                        | Automático o personal |
| Género                              | Categoría                                                                  | METRIcAL                                        | Personal              |
| Época de la música                  | Década o periodo                                                           | Campo complementario del proyecto               | Personal              |
| Tipo de actividad o intervención    | Escucha musical, canto, estimulación sensorial u otra actividad registrada | HOMESIDE ("tipos de actividad"); ALMUTH (canto) | Personal              |

## 4.2.3 Registro de sesión por participante

| **Campo**                                                              | **Valores o escala**                                                                              | **Origen**       | **Quién registra**   |
| ---------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------- | ---------------- | -------------------- |
| Fecha, hora de inicio y hora de fin                                    | Fecha; hora                                                                                       | HOMESIDE         | Cuidador o personal  |
| Experiencia durante la sesión                                          | Negativa, neutra, positiva, no sabe                                                               | HOMESIDE         | Cuidador o personal  |
| Efecto durante el resto del día                                        | Negativo, neutro, positivo, no sabe                                                               | HOMESIDE         | Cuidador o personal  |
| Comentarios                                                            | Texto libre                                                                                       | HOMESIDE         | Cuidador o personal  |
| Asistencia y cumplimiento del protocolo                                | Asistencia por sesión y registro complementario de cumplimiento del protocolo                     | ALMUTH; METRIcAL | Personal             |
| Observación directa en intervalos de hasta 5 minutos, con y sin música | OERS (placer, ira, ansiedad o miedo, tristeza, alerta); ABMI (14 conductas); MPES (participación) | METRIcAL         | Observador entrenado |

## 4.2.4 Evaluación periódica

| **Campo**                                 | **Valores o escala**                                                                       | **Origen**                | **Quién registra**                 |
| ----------------------------------------- | ------------------------------------------------------------------------------------------ | ------------------------- | ---------------------------------- |
| Fecha de evaluación y evaluador           | Fecha; código del evaluador                                                                | Todos los estudios        | Evaluador                          |
| CMAI                                      | 29 ítems con frecuencia de 1 a 7, total de 29 a 203 y ventana de observación de una semana | METRIcAL                  | Personal, por entrevista           |
| CSDD                                      | 19 ítems de 0 a 2; total 0 a 38                                                            | Alexopoulos et al. (1988) | Entrevista a cuidador y a paciente |
| NPI-Q                                     | 12 dominios; gravedad 0 a 36; malestar 0 a 60                                              | HOMESIDE                  | Informante                         |
| PAS                                       | 4 grupos de 0 a 4; total 0 a 16                                                            | Rosen et al. (1994)       | Observador                         |
| Conducta agresiva del MDS                 | 4 ítems de 0 a 3                                                                           | METRIcAL (MDS)            | Personal                           |
| MMSE                                      | 0 a 30                                                                                     | HOMESIDE, ALMUTH, MIDDEL  | Evaluador entrenado                |
| QoL-AD                                    | 13 a 52                                                                                    | HOMESIDE                  | Paciente y familia                 |
| MADRS, GDS, escala de Lawton (opcionales) | Según cada escala                                                                          | HOMESIDE, MIDDEL, ALMUTH  | Evaluador                          |

**El seguimiento del proyecto contempla evaluaciones de MMSE, CMAI y CSDD cada tres meses. Para el CMAI se emplea una ventana de observación de una semana, conforme al protocolo METRIcAL.**

## 4.2.5 Calendario de evaluación de los estudios

| **Estudio** | **Momentos de evaluación**                                                                                                                                                     | **Referencia**                          |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------- |
| HOMESIDE    | Línea base (día −1): MMSE, NPI-Q, MADRS y QoL-AD. Día 90: los mismos. Día 180 (seguimiento): NPI-Q, MADRS y QoL-AD. El diario figura en el calendario durante la intervención. | Baker et al. (2019), protocolo HOMESIDE |
| ALMUTH      | Línea base (−1 día) y 12 meses: variables basales, GDS, MMSE, FCSRT, lista de palabras, SCD-Q, CWIT, Lawton y Gold-MSI.                                                        | Flo et al. (2022), protocolo ALMUTH     |
| METRIcAL    | Observación directa en 2 visitas (máximo 4 observaciones de hasta 5 minutos por visita); entrevistas a informantes a los 4 y 8 meses.                                          | Protocolo METRIcAL v3.0                 |

## 4.2.6 Campos de elaboración propia

**El equipo incorpora campos de observación directa para registrar la latencia de respuesta, los episodios de agitación por turno y la observación breve antes y después de la sesión.**

| **Campo agregado**                                      | **Definición**                                                                                                                                                                                                    | **KPI**                | **Alcance**                      |
| ------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------- | -------------------------------- |
| Hora de inicio de la música                             | Hora en que empieza la reproducción de la música. Es distinta de la hora de inicio de la sesión y es el punto de partida del tiempo de respuesta.                                                                 | KPI 6                  | Registro del proyecto            |
| Minutos hasta la primera respuesta observable positiva  | Minutos desde el inicio de la música hasta que el cuidador u observador registra la primera respuesta positiva. Si no hay respuesta durante la sesión se registra "sin respuesta", no un cero.                    | KPI 6                  | Registro del proyecto            |
| Número de episodios de agitación por turno              | Conteo, al cierre de cada turno, de los periodos continuos de conducta agitada (de cualquiera de los tipos del CMAI) que observó el cuidador del turno. Si la conducta cesa y reaparece, se cuenta otro episodio. | KPI 7                  | Registro del proyecto            |
| Puntaje breve de agitación antes y después de la sesión | Escala breve de elaboración propia con cuatro grupos de conducta calificados de 0 a 4. Se registra antes y después de la sesión y aporta contexto al análisis de agitación.                                       | Complemento de K2 y K7 | Registro complementario FR03     |
| Tipo de respuesta observada                             | Descripción de la primera respuesta positiva observable, como sonrisa, canto, movimiento o calma.                                                                                                                 | KPI 1 y 6              | Campo descriptivo complementario |

## 4.2.7 Reglas de captura

Estas reglas definen los criterios de registro y comparación de los indicadores.

| **N.º** | **Decisión**                                                                                                                                             | **Fecha**  | **Origen**                                                                          |
| ------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- | ----------------------------------------------------------------------------------- |
| 1       | Agregar los campos "hora de inicio de la música" y "minutos hasta la primera respuesta observable positiva" para medir el tiempo de respuesta emocional. | 19/11/2026 | Diseño del proyecto para el diario FR03.                                            |
| 2       | Agregar el conteo de episodios de agitación por turno y el puntaje breve de agitación antes y después de la sesión.                                      | 19/11/2026 | Diseño del proyecto para el diario FR03 y el registro FR08.                         |
| 3       | Usar la ventana de 1 semana en el CMAI.                                                                                                                  | 19/11/2026 | Protocolo METRIcAL v3.0.                                                            |
| 4       | Aplicar el MMSE, el CMAI y el CSDD cada 3 meses.                                                                                                         | 19/11/2026 | Periodicidad de seguimiento definida para el proyecto.                              |
| 5       | Registrar los puntajes en fichas de transcripción y emplear el registro breve de sesión como complemento.                                                | 19/11/2026 | Los indicadores clínicos se basan en los puntajes de las escalas CMAI, CSDD y MMSE. |

### 4.3 Hoja de gestión e indicadores

| **KPI**                                                  | **Fórmula global**                                                                                                                                                                                                                                   | **Campos clave**                                                | **Ficha de origen** |
| -------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------- | ------------------- |
| **1\. Tasa de respuesta emocional positiva**             | 100 × participaciones con experiencia positiva ÷ participaciones con experiencia positiva, neutra o negativa. Tasa negativa: mismo denominador. Excluir «no sabe» y vacíos.                                                                          | Experiencia durante la sesión                                   | FR03                |
| **2\. Reducción promedio de agitación (CMAI)**           | Promedio de (CMAI basal − seguimiento) por paciente con par válido. Respondedores: 100 × pacientes con reducción ≥6 puntos ÷ pacientes con par válido.                                                                                               | CMAI total y por grupo; fechas                                  | FR05                |
| **3\. Reducción promedio de síntomas depresivos (CSDD)** | Promedio de (CSDD basal − seguimiento) por paciente con par válido. Cruce del corte: 100 × pacientes que pasan de >10 a ≤10 ÷ pacientes con par válido y basal >10.                                                                                  | CSDD total; fechas                                              | FR06                |
| **4\. Tasa de adherencia a la intervención**             | 100 × pacientes en intervención que cumplen la dosis ÷ total de pacientes en intervención de esa semana. Dosis: más de 2 sesiones realizadas y ≥30 minutos acumulados en la semana.                                                                  | Fecha, hora de inicio y de fin                                  | FR03 y FR04         |
| **5\. Puntaje cognitivo promedio (MMSE)**                | Promedio del último MMSE válido de cada paciente hasta el corte, dentro del periodo declarado. Variación: promedio de (último − primer MMSE válido) en pacientes con dos evaluaciones distintas.                                                     | MMSE total; fecha                                               | FR07                |
| **6\. Tiempo promedio de respuesta emocional**           | Promedio de minutos hasta la primera respuesta positiva en sesiones musicales con respuesta y latencia válidas. % sin respuesta: 100 × observaciones válidas sin respuesta ÷ observaciones musicales con respuesta registrada o ausencia confirmada. | Hora de inicio de la música; minutos hasta la primera respuesta | FR03                |
| **7\. Reducción promedio de episodios de agitación**     | Para cada paciente: tasa del trimestre inicial − tasa del último trimestre comparable. Cada tasa es episodios ÷ turnos observados con conteo válido. Promediar las diferencias de los pacientes con ambos trimestres.                                | Número de episodios de agitación por turno                      | FR08                |

### KPI 1. Tasa de respuesta emocional positiva

| **Qué mide**                | Proporción de sesiones con una experiencia positiva registrada por el cuidador.                                                                                             |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**                 | 100 × participaciones con experiencia positiva ÷ participaciones con experiencia positiva, neutra o negativa. Tasa negativa: mismo denominador. Excluir «no sabe» y vacíos. |
| **Campos**                  | Experiencia durante la sesión. El efecto durante el resto del día se presenta por separado.                                                                                 |
| **Dimensiones de análisis** | Paciente, tiempo, música, intervención y cuidador, según la matriz de la sección 4.5.                                                                                       |
| **Referencia**              | El diario HOMESIDE define categorías de experiencia. El indicador se expresa como proporción.                                                                               |
| **Evidencia**               | La literatura revisada describe efectos más consistentes dentro de la sesión que a largo plazo, y Cochrane no halló efectos a largo plazo.                                  |
| **Limitación**              | Es un juicio subjetivo del cuidador y se confunde con su estilo de calificar. El OERS es una medida más estructurada, pero se aplica solo en observaciones.                 |
| **Ficha de origen**         | FR03                                                                                                                                                                        |

### KPI 2. Reducción promedio de agitación (CMAI)

| **Qué mide**        | Cuánto baja en promedio la agitación entre la línea base y el seguimiento, y qué porcentaje de pacientes mejora lo suficiente.                                               |
| ------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**         | Promedio de (CMAI basal − seguimiento) por paciente con par válido. Respondedores: 100 × pacientes con reducción ≥6 puntos ÷ pacientes con par válido.                       |
| **Campos**          | CMAI total y por grupo de conductas, fechas de evaluación, tipo de intervención, dosis recibida (KPI 4).                                                                     |
| **Referencia**      | METRIcAL dimensionó su muestra para detectar una reducción de 6 puntos. La línea base de su piloto fue 60,98 (DE 15,37).                                                     |
| **Evidencia**       | La revisión Cochrane de 2025 no encontró un efecto promedio sobre la agitación. El reporte presenta el cambio observado y el número de pacientes con resultados comparables. |
| **Limitación**      | El CMAI mide frecuencia, no episodios (los episodios se miden en el KPI 7). El proyecto usa siempre la ventana de 1 semana para poder comparar.                              |
| **Ficha de origen** | FR05                                                                                                                                                                         |

### KPI 3. Reducción promedio de síntomas depresivos (CSDD)

| **Qué mide**        | Cuánto bajan en promedio los síntomas depresivos y qué porcentaje de pacientes deja de superar el punto de corte.                                                         |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**         | Promedio de (CSDD basal − seguimiento) por paciente con par válido. Cruce del corte: 100 × pacientes que pasan de >10 a ≤10 ÷ pacientes con par válido y basal >10.       |
| **Campos**          | Puntaje total CSDD, fecha y tipo de intervención asociado.                                                                                                                |
| **Referencia**      | Más de 10: depresión mayor probable. Más de 18: definida (según la copia consultada).                                                                                     |
| **Evidencia**       | Cochrane 2025: efecto pequeño sobre la depresión (SMD −0,23; certeza moderada). Es el resultado mejor respaldado.                                                         |
| **Limitación**      | La aplicación toma unos 30 minutos y requiere entrevistar al cuidador y al paciente, así que no se hace por sesión sino de forma periódica (cada 3 meses en el proyecto). |
| **Ficha de origen** | FR06                                                                                                                                                                      |

### KPI 4. Tasa de adherencia a la intervención

| **Qué mide**        | Qué porcentaje de los pacientes recibe la intervención con la frecuencia y la duración esperadas.                                                                                   |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Fórmula**         | 100 × pacientes en intervención que cumplen la dosis ÷ total de pacientes en intervención de esa semana. Dosis: más de 2 sesiones realizadas y ≥30 minutos acumulados en la semana. |
| **Campos**          | Código del paciente, fecha, hora de inicio, hora de fin, tipo de actividad.                                                                                                         |
| **Para qué**        | Contextualiza los KPIs 2 y 3: sin conocer la dosis no se puede atribuir un cambio a la intervención. Permite comparar a quienes recibieron poca y mucha música.                     |
| **Ficha de origen** | FR03 y FR04                                                                                                                                                                         |

### KPI 5. Puntaje cognitivo promedio (MMSE)

| **Qué mide**           | El nivel cognitivo promedio de los pacientes y su variación entre evaluaciones.                                                                                                                  |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Fórmula**            | Promedio del último MMSE válido de cada paciente hasta el corte, dentro del periodo declarado. Variación: promedio de (último − primer MMSE válido) en pacientes con dos evaluaciones distintas. |
| **Campos**             | MMSE total, fecha, evaluador.                                                                                                                                                                    |
| **Referencia**         | Matziorinis et al. (2024), Tabla 4: MMSE medio de 28,44; 28,11; 27,05 y 22,12 según el estadio SOMI.                                                                                             |
| **Evidencia**          | La revisión Cochrane de 2025 no encontró un efecto significativo sobre la cognición.                                                                                                             |
| **Limitación**         | Se aplica cada varios meses (en HOMESIDE, al inicio y al día 90; en el proyecto, cada 3 meses) y no sirve para medir el efecto de una sesión.                                                    |
| **Uso en el análisis** | Seguimiento del puntaje cognitivo y caracterización del perfil del paciente.                                                                                                                     |
| **Ficha de origen**    | FR07                                                                                                                                                                                             |

### KPI 6. Tiempo promedio de respuesta emocional

| **Qué mide**                | Cuánto tarda en promedio el paciente en mostrar una primera respuesta positiva después de que empieza la música.                                                                                                                                     |
| --------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Origen de los datos**     | Registro diseñado para el proyecto.                                                                                                                                                                                                                  |
| **Fórmula**                 | Promedio de minutos hasta la primera respuesta positiva en sesiones musicales con respuesta y latencia válidas. % sin respuesta: 100 × observaciones válidas sin respuesta ÷ observaciones musicales con respuesta registrada o ausencia confirmada. |
| **Campos**                  | Hora de inicio de la música; minutos hasta la primera respuesta observable positiva.                                                                                                                                                                 |
| **Dimensiones de análisis** | Paciente, tiempo, música, intervención y cuidador, según la matriz de la sección 4.5.                                                                                                                                                                |
| **Referencia**              | El indicador se interpreta junto con los registros válidos y su cobertura.                                                                                                                                                                           |
| **Limitación**              | La latencia se calcula a partir del inicio de la música y de la primera respuesta positiva registrada. La sesión sin respuesta se contabiliza en el indicador complementario.                                                                        |
| **Ficha de origen**         | FR03                                                                                                                                                                                                                                                 |

### KPI 7. Reducción promedio de episodios de agitación

| **Qué mide**                | Cuánto bajan en promedio los episodios de agitación entre el trimestre inicial y el más reciente.                                                                                                                     |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Origen de los datos**     | Registro diseñado para el proyecto.                                                                                                                                                                                   |
| **Fórmula**                 | Para cada paciente: tasa del trimestre inicial − tasa del último trimestre comparable. Cada tasa es episodios ÷ turnos observados con conteo válido. Promediar las diferencias de los pacientes con ambos trimestres. |
| **Campos**                  | Número de episodios de agitación por turno, que el cuidador registra al cierre del turno.                                                                                                                             |
| **Dimensiones de análisis** | Paciente, tiempo, música, intervención y cuidador, según la matriz de la sección 4.5.                                                                                                                                 |
| **Referencia**              | El indicador se interpreta junto con los registros válidos y su cobertura.                                                                                                                                            |
| **Limitación**              | Depende de la definición de episodio y de que cada cuidador la aplique igual. El puntaje breve de agitación antes y después de la sesión (campo agregado) permite una lectura inmediata.                              |
| **Ficha de origen**         | FR08                                                                                                                                                                                                                  |

### 4.4 Reportes para la gestión del centro

Cuadro de reportes e indicadores

| **Reporte**                     | **Contenido y presentación**                                                                                                                 | **Filtros principales**                                                         |
| ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| RP01. Respuesta por sesión      | K1 y K6. Tasa positiva, latencia y porcentaje sin respuesta, con sus denominadores. Mostrar el efecto durante el resto del día por separado. | Paciente, tiempo, música, intervención y cuidador.                              |
| RP02. Evolución de evaluaciones | K2, K3 y K5. Tendencias, cambios, respondedores CMAI, cruces CSDD y cantidad de pacientes evaluados o con par válido.                        | Paciente y tiempo. Música, intervención y cuidador según la matriz de cada KPI. |
| RP03. Seguimiento de adherencia | K4. Adherencia, total de pacientes en intervención, sesiones y minutos por semana.                                                           | Paciente, tiempo, intervención y cuidador.                                      |
| RP04. Agitación por turno       | K7. Episodios, turnos válidos, tasa por paciente y diferencia entre trimestres comparables.                                                  | Paciente, tiempo, intervención y cuidador. Música como corte parcial.           |

### 4.5 Variables, dimensiones y medidas

La hoja de gestión consolida los indicadores del centro. Las dimensiones permiten consultar el mismo cálculo por paciente, tiempo, música, intervención o cuidador, según la disponibilidad de un vínculo entre los registros.

| **KPI**                                              | **Paciente** | **Tiempo** | **Música** | **Intervención** | **Cuidador** |
| ---------------------------------------------------- | ------------ | ---------- | ---------- | ---------------- | ------------ |
| 1\. Tasa de respuesta emocional positiva             | Sí           | Sí         | Sí         | Sí               | Sí           |
| 2\. Reducción promedio de agitación (CMAI)           | Sí           | Sí         | Parcial    | Sí               | Parcial      |
| 3\. Reducción promedio de síntomas depresivos (CSDD) | Sí           | Sí         | Parcial    | Sí               | Parcial      |
| 4\. Tasa de adherencia a la intervención             | Sí           | Sí         | No         | Sí               | Sí           |
| 5\. Puntaje cognitivo promedio (MMSE)                | Sí           | Sí         | No         | Parcial          | No           |
| 6\. Tiempo promedio de respuesta emocional           | Sí           | Sí         | Sí         | Sí               | Sí           |
| 7\. Reducción promedio de episodios de agitación     | Sí           | Sí         | Parcial    | Sí               | Sí           |

| **Dimensión** | **Con qué atributos se puede agrupar**                                               | **Campos de origen**                         |
| ------------- | ------------------------------------------------------------------------------------ | -------------------------------------------- |
| Paciente      | Perfil (edad, sexo) y condición clínica (etapa o gravedad, diagnóstico, medicación). | Sección 4.1                                  |
| Tiempo        | Fecha, semana de intervención, mes y trimestre.                                      | Fechas de sesión y de evaluación (4.3 y 4.4) |
| Música        | Género, época y artista de la música usada.                                          | Sección 4.2                                  |
| Intervención  | Tipo de actividad (música personalizada, canto, otra estimulación sensorial).        | Secciones 4.2 y 4.3                          |
| Cuidador      | Cuidador o personal que registra o aplica la intervención.                           | Secciones 4.3 y 4.4                          |

**La categoría «Parcial» identifica relaciones indirectas que requieren un vínculo documentado entre registros. La exposición musical se asocia con la evaluación del paciente a través del historial de sesiones. El cuidador se identifica por su asignación y rol durante el periodo.**

### 4.6 Análisis dimensional final

Grano por proceso

| **Proceso**             | **Qué representa cada fila**                       | **Indicadores**         |
| ----------------------- | -------------------------------------------------- | ----------------------- |
| Sesiones                | Una participación de un paciente en una sesión.    | K1, K6 y datos para K4. |
| Adherencia              | Un paciente inscrito por semana elegible.          | K4.                     |
| Evaluaciones periódicas | Un puntaje por paciente, instrumento y evaluación. | K2, K3 y K5.            |
| Agitación por turno     | Un paciente por turno asistencial observado.       | K7.                     |

Las figuras 1 a 4 presentan el grano, las dimensiones y las medidas para el análisis de las sesiones, la adherencia, las evaluaciones periódicas y la agitación por turno.

**Figura 1.** Análisis dimensional de sesiones de estimulación musical y sensorial

![Diagrama radial de Sesiones de estimulación musical y sensorial. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image2.png)

**Figura 2.** Análisis dimensional de adherencia a la intervención

![Diagrama radial de Adherencia a la intervención. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image3.png)

**Figura 3.** Análisis dimensional de evaluaciones periódicas

![Diagrama radial de Evaluaciones periódicas. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image4.png)

**Figura 4.** Análisis dimensional de agitación por turno

![Diagrama radial de Agitación por turno. Los ejes muestran las dimensiones y niveles; el cuadro inferior lista las medidas.](images/image5.png)

### **4.7 Formularios de recolección de datos**

Los formularios identifican su procedencia y los datos que alimentan la hoja de gestión. Para las evaluaciones clínicas se registran los puntajes mediante fichas de transcripción. La aplicación de los ítems se realiza con la versión autorizada de cada escala.

| **Ficha**                    | **Dato que aporta**                                                                                                   | **Indicador y reporte**                      |
| ---------------------------- | --------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- |
| FR01 · Perfil y preferencias | Código, edad, sexo, diagnóstico, etapa y preferencias para caracterización y filtros.                                 | Dimensión paciente · RP01–RP04               |
| FR02 · Música utilizada      | Sesión, paciente y pista o lista utilizada para identificar la exposición musical.                                    | Segmentación de K1 y K6 · RP01               |
| FR03 · Diario de sesión      | Experiencia registrada, actividad, asistencia y horas. La sección local añade inicio de música y respuesta observada. | K1, K6 y datos de origen de K4 · RP01 y RP03 |
| FR04 · Control semanal       | Total de pacientes en intervención, sesiones realizadas y minutos acumulados.                                         | K4 · RP03                                    |
| FR05 · Registro CMAI         | Puntaje total inicial y de seguimiento, fechas y ventana de observación.                                              | K2 · RP02                                    |
| FR06 · Registro CSDD         | Puntaje total inicial y de seguimiento y fechas de evaluación.                                                        | K3 · RP02                                    |
| FR07 · Registro MMSE         | Puntaje total, paciente, fecha y versión aplicada.                                                                    | K5 · RP02                                    |
| FR08 · Agitación por turno   | Episodios, turno observado, fecha y responsable.                                                                      | K7 · RP04                                    |

RP01 = respuesta por sesión. RP02 = evolución de evaluaciones. RP03 = seguimiento de adherencia. RP04 = agitación por turno.

El código de paciente vincula los registros de las distintas fichas. El código de sesión relaciona el diario con la música utilizada. Cada ficha identifica su fuente y conserva la trazabilidad del registro.

### **FR01 Perfil y preferencias musicales**

Adaptado de los datos iniciales de HOMESIDE y ALMUTH y del protocolo de música individualizada de Gerdner.

[Baker et al. (2019), HOMESIDE](https://pmc.ncbi.nlm.nih.gov/articles/PMC6886975/) · [Flo et al. (2022), ALMUTH](https://doi.org/10.1371/journal.pone.0270682) · [Gerdner (2012)](https://pmc.ncbi.nlm.nih.gov/articles/PMC3782173/)

Completar al ingreso. Actualizar cuando cambien las preferencias o la información disponible en el registro clínico.

| **Campo**                                | **Registro**                                                                                                                                               |
| ---------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Código de paciente / fecha de registro   | \_**\_**\_**\_**\_**\_**\_**\_** / \__**/ \_**_ / \_**\_**                                                                                                 |
| Edad / sexo registrado                   | \_**\_** años / \_**\_**\_**\_**\_**\_**\_**\_**                                                                                                           |
| Diagnóstico registrado / código CIE-10   | \_**\_**\_**\_**\_**\_**\_**\_** / \_**\_**\____                                                                                                           |
| Etapa registrada / fuente                | ☐ Leve ☐ Moderada ☐ Otra ☐ No consta<br>Fuente o evaluación: \_**\_**\_**\_**\_**\_**                                                                      |
| Medicación, si consta                    | ☐ Antipsicóticos ☐ Antidepresivos ☐ Ansiolíticos<br>☐ Ninguna de las anteriores ☐ No consta                                                                |
| Datos de contexto, si constan            | Educación: \_**\_**\____ Tabaquismo: \_**\_**\__**<br>Antecedentes: \_**\_**\_**\___\__ Gold-MSI: \_**\_**                                                 |
| Fuente de las preferencias               | ☐ Paciente ☐ Familiar ☐ Cuidador ☐ Otra: \_**\_**\____                                                                                                     |
| Antecedentes musicales                   | Música que escuchaba, cantaba o tocaba: \_**\_**\_**\_**\_**\_**<br>\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__            |
| Géneros, artistas o canciones preferidos | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__<br>\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__ |
| Música que prefiere evitar               | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__                                                                                |
| Observaciones / responsable              | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__<br>Código del responsable: \_**\_**\_**\_**\_**\_**                            |

### **FR02 Música utilizada en la sesión**

Adaptado del registro de metadatos musicales y uso del programa descrito en METRIcAL. El vínculo con la sesión se agrega para este proyecto.

[Protocolo METRIcAL v3.0](https://cdn.clinicaltrials.gov/large-docs/44/NCT03821844/Prot_SAP_000.pdf)

Completar una fila por pista o lista utilizada. Usar el mismo código de sesión y de paciente del diario FR03.

| **Campo**                             | **Registro**                                                                          |
| ------------------------------------- | ------------------------------------------------------------------------------------- |
| Código de paciente / código de sesión | \_**\_**\_**\_**\_**\_**\_**\_** / \_**\_**\_**\_**\_**\_**\_**\_**                   |
| Fecha / responsable                   | \__**/ \_**_ / \_**\_** / \_**\_**\_**\_**\_**\_**\_**\_**                            |
| Uso de música                         | ☐ Pista identificada ☐ Lista identificada<br>☐ Música sin detalle ☐ Sesión sin música |

| **Código o título de pista / lista** | **Artista** | **Álbum** | **Género** | **Duración de pista** | **Reproducciones** |
| ------------------------------------ | ----------- | --------- | ---------- | --------------------- | ------------------ |
|                                      |             |           |            |                       |                    |
|                                      |             |           |            |                       |                    |
|                                      |             |           |            |                       |                    |
|                                      |             |           |            |                       |                    |
|                                      |             |           |            |                       |                    |
|                                      |             |           |            |                       |                    |
|                                      |             |           |            |                       |                    |

Registrar duración y reproducciones cuando estén disponibles. El tiempo de la pista y el tiempo de sesión se registran por separado.

### **FR03 Diario de sesión**

Adaptado del diario para cuidadores descrito en HOMESIDE. La sección de observación complementaria es de elaboración propia.

[Baker et al. (2019), HOMESIDE](https://pmc.ncbi.nlm.nih.gov/articles/PMC6886975/)

El cuidador completa una ficha por participante y sesión. Si la sesión fue grupal, el código de sesión es común y el código de paciente distingue cada registro.

| **Campo**                              | **Registro**                                                                                          |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| Código de sesión / paciente / cuidador | \_**\_**\_**\_**\__/ \_**\_**\_**\_**\__ / \_**\_**\_**\_**\__                                        |
| Fecha / inicio / fin                   | \__**/ \_**_ / \_**\_** Inicio \_**\_:_\_** Fin \_**\_:_\_**                                          |
| Asistencia / modalidad                 | ☐ Asistió ☐ No asistió \| ☐ Individual ☐ Grupal                                                       |
| Tipo de actividad                      | ☐ Escucha ☐ Canto ☐ Estimulación sensorial<br>☐ Otra o combinada: \_**\_**\_**\_**\_**\_**\_**\_**\__ |
| Experiencia durante la sesión          | ☐ Negativa ☐ Neutra ☐ Positiva ☐ No sabe                                                              |
| Efecto durante el resto del día        | ☐ Negativo ☐ Neutro ☐ Positivo ☐ No sabe                                                              |
| Comentarios                            | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__                           |

**Observación complementaria del proyecto**

| **Campo**                          | **Registro**                                                 |
| ---------------------------------- | ------------------------------------------------------------ |
| Hora de inicio de la música        | \_**\_:_\_** ☐ Sin música ☐ Hora no registrada               |
| Primera respuesta positiva         | ☐ Observada ☐ Sin respuesta observada ☐ No se observó        |
| Hora de primera respuesta / tiempo | \_**\_:_\_** / \_**\_** minutos desde el inicio de la música |

Registrar «sin respuesta observada» si se observó la sesión y no hubo respuesta positiva. Dejar el tiempo en blanco si no se registró respuesta. Cero minutos corresponde a una respuesta inmediata observada.

**Puntaje breve de agitación del proyecto**

| **Grupo de conducta**           | **Antes (0–4)** | **Después (0–4)** |
| ------------------------------- | --------------- | ----------------- |
| Alteraciones en la vocalización |                 |                   |
| Agitación motora                |                 |                   |
| Agresividad                     |                 |                   |
| Resistencia al cuidado          |                 |                   |
| Total (0–16)                    |                 |                   |

Aplicar la pauta propia descrita en el formulario base. Es un registro complementario de sesión. Los KPI K2 y K7 conservan como insumo el CMAI y el conteo por turno, respectivamente.

### **FR04 Control semanal de adherencia**

Ficha de elaboración propia basada en el criterio semanal del protocolo original de HOMESIDE y en las horas del diario FR03.

[Baker et al. (2019), HOMESIDE](https://pmc.ncbi.nlm.nih.gov/articles/PMC6886975/)

Completar para cada paciente activo en el programa durante la semana. Incluir pacientes activos con ausencia de sesiones confirmada.

| **Campo**                         | **Registro**                                                   |
| --------------------------------- | -------------------------------------------------------------- |
| Paciente / programa / responsable | \_**\_**\_**\_**\__/ \_**\_**\_**\_**\__ / \_**\_**\_**\_**\__ |
| Semana ISO y fechas               | Año \_**\_** Semana \_**\_** Del \_**/\_** al \_**/\_**        |
| Vigencia en la semana             | ☐ En intervención ☐ Fuera de intervención                      |
| Cobertura del registro            | ☐ Completa ☐ Insuficiente ☐ Cero sesiones confirmado           |

| **Código de sesión** | **Fecha** | **Inicio** | **Fin** | **Minutos realizados** |
| -------------------- | --------- | ---------- | ------- | ---------------------- |
|                      |           |            |         |                        |
|                      |           |            |         |                        |
|                      |           |            |         |                        |
|                      |           |            |         |                        |
|                      |           |            |         |                        |
|                      |           |            |         |                        |

| **Campo**                   | **Registro**                                               |
| --------------------------- | ---------------------------------------------------------- |
| Total de sesiones / minutos | \_**\_** sesiones realizadas / \_**\_** minutos acumulados |
| Clasificación semanal       | ☐ Cumple ☐ No cumple ☐ Indeterminada                       |

Cumple si realizó más de dos sesiones y acumuló al menos 30 minutos en la semana. La clasificación es indeterminada cuando la cobertura no permite aplicar la regla.

### **FR05 Resultado de agitación CMAI**

Ficha de transcripción propia. El instrumento de referencia es el CMAI de Cohen-Mansfield et al. La ventana de una semana sigue el protocolo METRIcAL.

[Referencia de CMAI (1989)](https://doi.org/10.1093/geronj/44.3.m77) · [Protocolo METRIcAL v3.0](https://cdn.clinicaltrials.gov/large-docs/44/NCT03821844/Prot_SAP_000.pdf) · [Catálogo CMAI](https://fairdata.mapi-trust.org/dataset/cohen-mansfield-agitation-inventory)

El evaluador transcribe el resultado del instrumento aplicado. Completar una ficha por paciente y evaluación. La periodicidad prevista para el seguimiento del proyecto es de tres meses.

| **Campo**                       | **Registro**                                                                                                                                               |
| ------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Código del paciente / fecha     | \_**\_**\_**\_**\_**\_**\_**\_** / \__**/ \_**_ / \_**\_**                                                                                                 |
| Evaluador / etapa de evaluación | \_**\_**\_**\_**\__ ☐ Inicial ☐ Seguimiento                                                                                                                |
| Instrumento y versión o idioma  | CMAI de 29 ítems / \_**\_**\_**\_**\_**\_**\_**\_**\__                                                                                                     |
| Ventana observada / informante  | Desde \_**/\_**/\_**\__ hasta \_**/\_**/\_**\__<br>Código del informante: \_**\_**\____                                                                    |
| Puntaje total / rango           | \_**\_** puntos (rango 29–203)                                                                                                                             |
| Estado del puntaje              | ☐ Válido ☐ No evaluable ☐ No consta                                                                                                                        |
| Código del formulario aplicado  | \_**\_**\_**\_**\_**\_**\_**\_**                                                                                                                           |
| Observaciones                   | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__<br>\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__ |

### **FR06 Resultado de síntomas depresivos CSDD**

Ficha de transcripción propia. El instrumento de referencia es la escala Cornell de Alexopoulos et al.

[Artículo original (1988)](https://doi.org/10.1016/0006-3223%2888%2990038-8) · [Formulario de referencia e instrucciones](https://memorykeepers.org/wp-content/uploads/2023/04/Cornell-Scale-for-Depression-in-Dementia-tool.pdf)

El evaluador transcribe el resultado del instrumento aplicado. Completar una ficha por paciente y evaluación. La periodicidad prevista para el seguimiento del proyecto es de tres meses.

| **Campo**                       | **Registro**                                                                                                                                               |
| ------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Código del paciente / fecha     | \_**\_**\_**\_**\_**\_**\_**\_** / \__**/ \_**_ / \_**\_**                                                                                                 |
| Evaluador / etapa de evaluación | \_**\_**\_**\_**\__ ☐ Inicial ☐ Seguimiento                                                                                                                |
| Instrumento y versión o idioma  | CSDD / Cornell / \_**\_**\_**\_**\_**\_**\_**\_**\__                                                                                                       |
| Informante / periodo evaluado   | Código: \_**\_**\____ Del \_**/\_**/\_**\__ al \_**/\_**/\_**\__                                                                                           |
| Puntaje total / rango           | \_**\_** puntos (rango 0–38)                                                                                                                               |
| Estado del puntaje              | ☐ Válido ☐ No evaluable ☐ No consta                                                                                                                        |
| Código del formulario aplicado  | \_**\_**\_**\_**\_**\_**\_**\_**                                                                                                                           |
| Observaciones                   | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__<br>\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__ |

### **FR07 Resultado cognitivo MMSE**

Ficha de transcripción propia. El instrumento de referencia es el MMSE de Folstein et al.

[Artículo original (1975)](https://doi.org/10.1016/0022-3956%2875%2990026-6) · [Instrumento MMSE (PAR)](https://www.parinc.com/products/MMSE)

El evaluador transcribe el resultado del instrumento aplicado. Completar una ficha por paciente y evaluación. La periodicidad prevista para el seguimiento del proyecto es de tres meses.

| **Campo**                       | **Registro**                                                                                                                                               |
| ------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Código del paciente / fecha     | \_**\_**\_**\_**\_**\_**\_**\_** / \__**/ \_**_ / \_**\_**                                                                                                 |
| Evaluador / etapa de evaluación | \_**\_**\_**\_**\__ ☐ Inicial ☐ Seguimiento                                                                                                                |
| Instrumento y versión o idioma  | MMSE / \_**\_**\_**\_**\_**\_**\_**\_**\__                                                                                                                 |
| Puntaje total / rango           | \_**\_** puntos (rango 0–30)                                                                                                                               |
| Estado del puntaje              | ☐ Válido ☐ No evaluable ☐ No consta                                                                                                                        |
| Código del formulario aplicado  | \_**\_**\_**\_**\_**\_**\_**\_**                                                                                                                           |
| Observaciones                   | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__<br>\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__ |

### **FR08 Registro de episodios de agitación por turno**

Ficha de elaboración propia. El conteo de episodios por turno fue definido por el equipo. El estudio METRIcAL sirve como antecedente para la observación de la agitación.

[Protocolo METRIcAL v3.0](https://cdn.clinicaltrials.gov/large-docs/44/NCT03821844/Prot_SAP_000.pdf)

Completar una ficha por paciente y turno. Si la conducta agitada cesa y vuelve a aparecer, registrar otro episodio.

| **Campo**                         | **Registro**                                                        |
| --------------------------------- | ------------------------------------------------------------------- |
| Código del paciente / responsable | \_**\_**\_**\_**\_**\_**\_**\_** / \_**\_**\_**\_**\_**\_**\_**\_** |
| Fecha / turno                     | \__**/ \_**_ / \_**\_** / \_**\_**\_**\_**\_**\_**\_**\_**\__       |
| Horario del turno                 | Inicio \_**\_:_\_** Fin \_**\_:_\_**                                |
| Cobertura de observación          | ☐ Observado ☐ Observación parcial ☐ No observado                    |

| **Episodio** | **Inicio** | **Fin o cese observado** | **Descripción breve** |
| ------------ | ---------- | ------------------------ | --------------------- |
| 1            |            |                          |                       |
| 2            |            |                          |                       |
| 3            |            |                          |                       |
| 4            |            |                          |                       |
| 5            |            |                          |                       |
| 6            |            |                          |                       |

| **Campo**                    | **Registro**                                                                |
| ---------------------------- | --------------------------------------------------------------------------- |
| Total de episodios del turno | \_**\_**\__ ☐ Dato incompleto                                               |
| Observaciones                | \_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\_**\__ |

Registrar 0 si el turno fue observado y no hubo episodios. Si no se observó, dejar el total vacío. Identificar por separado los turnos de observación parcial al preparar la comparación.

### **4.8 Modelos de reportes para la hoja de gestión**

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

Las 40 sesiones con experiencia registrada incluyen sesiones con y sin música. La latencia se calcula en la parte de sesiones musicales observadas con respuesta válida. El efecto durante el resto del día se registra aparte.

| **Estado durante la sesión** | **Registros válidos** |
| ---------------------------- | --------------------- |
| Positiva                     | 32                    |
| Neutra                       | 6                     |
| Negativa                     | 2                     |
| Total                        | 40                    |

Antecedente de los campos del diario. [Protocolo HOMESIDE (Baker et al., 2019)](https://pmc.ncbi.nlm.nih.gov/articles/PMC6886975/)

### **RP02 Evolución de evaluaciones**

**Ejemplo con datos simulados | Corte de septiembre de 2024**

Origen de los datos: FR05, FR06 y FR07. Filtros disponibles: paciente, fechas y otros filtros disponibles por indicador.

| **Indicador**                | **Registros del ejemplo**      | **Operación**                              | **Resultado** |
| ---------------------------- | ------------------------------ | ------------------------------------------ | ------------- |
| K2 · Reducción promedio CMAI | 5 pacientes con par válido     | 58,0 inicial − 51,0 seguimiento            | 7,0 puntos    |
| K3 · Reducción promedio CSDD | 5 pacientes con par válido     | 13,0 inicial − 10,0 seguimiento            | 3,0 puntos    |
| K5 · Puntaje promedio MMSE   | 5 pacientes con puntaje válido | 108 puntos de las últimas evaluaciones ÷ 5 | 21,6 puntos   |

Los promedios inicial y de seguimiento de CMAI y CSDD se calculan con los mismos pacientes en cada indicador. Los conteos de respondedores CMAI y de cruces del corte CSDD requieren los pares individuales.

Antecedente de presentación de resultados de agitación. [Artículo METRIcAL (McCreedy et al., 2022)](https://pubmed.ncbi.nlm.nih.gov/35038407/)

La captura siguiente reproduce un fragmento publicado de HOMESIDE. Los valores del cuadro anterior corresponden al ejemplo simulado del proyecto.

![](images/image6.jpg)

Baker et al. (2023), tabla 2. Fragmento publicado de MMSE al inicio y a los 90 días.

### **RP03 Seguimiento de adherencia**

**Ejemplo con datos simulados | Semana 30 de 2024**

Origen de los datos: FR03 y FR04. Filtros disponibles: paciente, semana, programa y responsable asignado.

| **Estado de los pacientes en intervención** | **Cantidad** |
| ------------------------------------------- | ------------ |
| Cumple la dosis semanal                     | 15           |
| No cumple la dosis semanal                  | 5            |
| Cobertura insuficiente                      | 0            |
| Total en intervención                       | 20           |

**K4 · Adherencia semanal**

15 pacientes que cumplen ÷ 20 pacientes en intervención = 75,0 %.

Para clasificar el cumplimiento, FR04 consolida por paciente las sesiones realizadas y los minutos de esa semana. El criterio de este proyecto es más de dos sesiones y al menos 30 minutos acumulados. Cuando una semana contiene casos indeterminados se presentan por separado.

Antecedente publicado de reporte de adherencia. [Resultados HOMESIDE (Baker et al., 2023)](https://pmc.ncbi.nlm.nih.gov/articles/PMC10725050/)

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

Antecedente de observación de la agitación. [Protocolo METRIcAL](https://cdn.clinicaltrials.gov/large-docs/44/NCT03821844/Prot_SAP_000.pdf)

El conteo por turno y la comparación trimestral se definieron para el proyecto.

# V. ETL Y DATAMART

# VI. APLICACIÓN (VISUALIZACIÓN)

# VII. RESULTADOS Y DISCUSIÓN

# VIII. REFERENCIAS