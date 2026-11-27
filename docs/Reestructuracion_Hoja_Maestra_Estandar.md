# Reestructuración de la hoja maestra al estándar del docente (26/11/2026)

La hoja maestra (`BASE_Informe_Inteligencia_de_Negocios_Alzheimer/BASE_Informe_Inteligencia_de_Negocios_Alzheimer.md`) se reorganizó siguiendo el estándar indicado por el docente. Este documento registra qué cambió, dónde quedó cada parte anterior y qué queda por confirmar.

> Los documentos anteriores de `docs/` y `Cumplimiento/` conservan la numeración antigua (4.1 a 4.8). Usar la tabla de equivalencias de abajo para ubicar cada sección.

## 1. Estructura nueva

| Sección | Contenido |
| --- | --- |
| I. Resumen | Pendiente de redacción |
| II. Realidad problemática | 2.1 Solución propuesta · 2.2 La brecha · 2.3 La necesidad de un sistema de BI |
| III. Requerimientos | 3.1 Fuentes y levantamiento · 3.2 Lista de requerimientos · 3.3 Hoja de gestión e indicadores · 3.4 Hoja de análisis · 3.5 Dimensiones vs. jerarquías · 3.6 Dimensiones vs. medidas · 3.7 Análisis dimensional final |
| IV. ETL y datamart | Pendiente |
| V. Aplicación (visualización) | 5.1 Reportes para la gestión del centro · 5.2 Modelos de reportes |
| VI. Resultados y discusión | Pendiente |
| VIII. Referencias | 15 referencias en APA 7 con DOI |
| IX. Anexos | Anexo 1 a Anexo 8 (formularios FR01 a FR08) con su descripción |

La lista del docente salta del VI al VIII (no hay VII). Se mantuvo tal cual; falta confirmar si el VII es «Conclusiones».

## 2. Equivalencias con la numeración anterior

| Antes | Ahora |
| --- | --- |
| IV. Requerimientos | III. Requerimientos |
| 4.1 Fuentes y levantamiento (incluye alcance, criterios de inclusión y escenario) | 3.1 (se agrega la tabla de fuentes por tipo con número de referencia y el párrafo de levantamiento) |
| 4.2 Lista de requerimientos (4.2.1 a 4.2.7) | 3.2: tabla nueva por fuente (indicadores, medidas, dimensiones con niveles y anexo) y, a continuación, 3.2.1 a 3.2.7 |
| 4.3 Hoja de gestión e indicadores | 3.3: proceso, objetivo, estrategias, indicadores con medidas y semáforos; después las fórmulas y las fichas KPI 1 a KPI 7 |
| 4.4 Reportes para la gestión del centro | 5.1 |
| 4.5 Variables, dimensiones y medidas | 3.4 (medidas y dimensiones), 3.5 (jerarquías), 3.6 (matriz medidas × dimensiones), 3.6.1 (indicadores × dimensiones) y 3.6.2 (reglas de vínculo) |
| 4.6 Análisis dimensional final | 3.7 (cinco análisis y cinco figuras) |
| 4.7 Formularios de recolección de datos (FR01 a FR08) | IX. Anexos: Anexo 1 a Anexo 8 |
| 4.8 Modelos de reportes (RP01 a RP04) | 5.2 |
| V. ETL y datamart | IV |
| VI. Aplicación | V |
| VII. Resultados y discusión | VI |
| VIII. Referencias | VIII (ahora con la lista completa) |

## 3. Cambios de contenido

- **Medidas.** Se numeraron M01 a M15 (hoja de análisis, 3.4) y cada una indica su indicador y su anexo. Las medidas derivadas (pares válidos, variación, respondedores del CMAI y cruces del corte del CSDD) se calculan a partir de ellas.
- **Dimensiones y niveles.** Seis dimensiones: Paciente, Tiempo, Música, Intervención, Cuidador y Turno. **Turno** es una dimensión nueva en el cuadro (ya existía como eje en la figura de agitación por turno); aplica solo al K7. La jerarquía de 3.5 usa hasta cinco niveles; los grupos de edad y la jerarquía Semana ISO → Año ISO son propuestas del equipo.
- **Matriz de 3.6.** Las medidas con las mismas dimensiones forman un mismo análisis dimensional. Salen **cinco** análisis: Sesiones (M01–M06), Adherencia (M07–M10), Evaluación CMAI y CSDD (M11–M12), Evaluación cognitiva MMSE (M13) y Agitación por turno (M14–M15).
  - Sesiones y CMAI/CSDD tienen las mismas dimensiones, pero distinto grano (una participación en una sesión frente a un puntaje por paciente, instrumento y evaluación); se mantienen separados porque no pueden compartir tabla de hechos.
  - El MMSE se separó del CMAI y el CSDD porque no se analiza por música ni por cuidador (se toma en la visita clínica). Antes iba en el mismo análisis «Evaluaciones periódicas».
- **Figuras** (carpeta `images/`):
  - `image2.png` (Sesiones): «Observador» pasa a «Responsable».
  - `image3.png` (Adherencia): «Programa» pasa a «Actividad» y «Modalidad»; «Asignado» pasa a «Responsable».
  - `image4.png` (Evaluación CMAI y CSDD): nuevo título, el cuadro de medidas sin el MMSE, sin la nota al pie y «Asignado» pasa a «Responsable».
  - `image8.png` (Evaluación cognitiva MMSE): figura nueva con tres ejes (Tiempo, Intervención y Paciente).
  - `image5.png` (Agitación por turno) no cambió.
- **Semáforos (3.3).** Cada KPI tiene verde, ámbar y rojo. **Los umbrales son una propuesta del equipo.** Solo dos tienen respaldo en las fuentes: el verde de K2 (6 puntos, reducción que METRIcAL dimensionó para detectar) y el rojo de K6 (5 minutos, intervalo máximo de la observación directa de METRIcAL). Falta confirmarlos con quien decide en el centro.
- **Fuentes y requerimientos (3.1 y 3.2).** Las tablas por fuente citan el número de referencia y el anexo de donde sale cada medida o dimensión. Las columnas «Origen» de 3.2.1 a 3.2.4 y 3.2.5 llevan el número de referencia. El levantamiento se hizo por revisión documental; las entrevistas siguen pendientes (ver 2.3).
- **Referencias.** Los enlaces a documentos locales o sitios sin DOI se reemplazaron por el número de referencia. Las citas del texto de II usan autor y año (APA); las tablas de III y IX usan el número entre corchetes.
- **Anexos.** El Anexo *n* corresponde a la ficha FR0*n*. Se agregó una tabla índice (descripción, quién registra y cuándo, indicador y reporte) y una descripción al inicio de cada anexo. Las notas de adaptación al OLTP pasaron a la introducción de IX.
- **Texto retirado.** Se quitó de II la afirmación «y la cognición» sobre el canto (Ting et al., 2024), porque la revisión de ese artículo trata la depresión y no se pudo confirmar el resto.

## 4. Referencias: qué verificar antes de entregar

Las 15 referencias tienen DOI (la 11, el protocolo de METRIcAL, se cita por su registro en ClinicalTrials.gov porque no tiene DOI). La verificación en línea se hizo con búsquedas web; la consulta directa a Crossref falló por límite de solicitudes y PubMed Central pidió una verificación anti-robot que no se eludió. Conviene revisar en la página de cada editor:

- Las listas de autores de Baker et al. (2019), Ting et al. (2023, 2024), Slattery et al. (2019) y van der Steen et al. (2025), que se tomaron de resúmenes de búsqueda.
- Que Matziorinis et al. (2024) sea la fuente de la «Tabla 4» (MMSE medio por estadio) citada en el KPI 5.
- Folstein et al. (1975), citada de memoria (el DOI sí coincide con el del artículo original).
- Los puntos de corte del CSDD (10 y 18), tomados de la copia del instrumento consultada.

## 5. Pendiente

- Redactar I (resumen), IV (ETL y datamart) y VI (resultados y discusión).
- Confirmar con el docente si el VII es «Conclusiones».
- Regenerar el `.docx` a partir de esta hoja (el original no se sobrescribe).
- Confirmar los semáforos con quien decide en el centro.
