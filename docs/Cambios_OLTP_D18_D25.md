# Cambios al OLTP y a la hoja maestra por las discrepancias D-18 a D-25

**Fecha:** 2026-11-26 · **OLTP:** `BD_Musicoterapia_Alzheimer` (SQL Server 2025, `localhost`) · **Scripts:** [`sql/cambios_oltp/`](../sql/cambios_oltp/)

## Decisión que originó los cambios

Hasta ahora el OLTP no se había tocado. Tras la propagación de los formularios, el usuario resolvió las discrepancias que seguían abiertas en [`Cumplimiento/03_Discrepancias_Pendientes_de_Decision.md`](../Cumplimiento/03_Discrepancias_Pendientes_de_Decision.md):

| # | Decisión del usuario | Qué se hizo |
|---|---|---|
| D-18 | «Sí, documenta en la hoja maestra» | Se documentó la marca `escenario` en 4.1, 4.2.1, 4.2.7 y 4.5 |
| D-20 | «Define los criterios de inclusión» | Se definieron tres criterios en 4.1; se aplican en el datamart, **sin tocar datos** |
| D-22 | «Dale» | Se regeneraron los estados y las respuestas de los datos de prueba |
| D-23 | «Agrega las restricciones» | 10 restricciones nuevas, una unicidad y 25 índices |
| D-24 | «Normaliza» | Se unieron los géneros duplicados y se quitaron las canciones repetidas de una lista |
| D-25 | «Agrega las columnas» | Tres columnas de trazabilidad en ocho tablas |

Estas decisiones **levantan la regla del 2026-11-26** («la base no se toca»): el OLTP sí se modificó, con respaldo previo. Los cambios a los formularios por el OLTP (documento [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md)) siguen vigentes.

## Respaldo y cómo revertir

Antes de cualquier cambio: `BACKUP DATABASE … WITH COPY_ONLY, COMPRESSION, CHECKSUM`, verificado con `RESTORE VERIFYONLY`. Archivo (fuera del repositorio): `C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\BD_Musicoterapia_Alzheimer_antes_D18-D25_20261126.bak`. Para volver al estado anterior hay que restaurar ese archivo (`RESTORE DATABASE … WITH REPLACE`), lo que descarta todo lo posterior.

## Scripts (en el orden en que se ejecutaron)

| Script | Discrepancia | Resultado |
|---|---|---|
| `01_D24_normalizar_catalogos.sql` | D-24 | Etiquetas 51 → 46; vínculos canción-etiqueta 465 → 469; filas de lista 489 → 485 |
| `02_D25_trazabilidad.sql` | D-25 | 3 columnas × 8 tablas |
| `03_D22_regenerar_datos.sql` | D-22 | Estados y respuestas regenerados (detalle abajo); con comprobaciones que revierten todo si algo no cuadra |
| `04_D23_restricciones_e_indices.sql` | D-23 | 40 CHECK en total (0 no confiables), 21 UNIQUE, 25 índices nuevos |
| `05_estado_seguimiento_egresado.sql` | Pendiente de D-16 (ver «Estado de seguimiento») | 22 651 pacientes `ACTIVO` → `EGRESADO` |

Cada script es una transacción con `XACT_ABORT`. El primer intento de `02` falló al compilar y no dejó nada a medias (se comprobó). Los scripts leen ASCII (sin acentos) para no depender de la página de códigos de `sqlcmd`.

## D-24 · Catálogos

| Antes | Después |
|---|---|
| `CHILDREN`S` (con acento grave), `CHILDREN'S`, `CHILDREN'S MUSIC` | `CHILDREN'S MUSIC` |
| `CHANSON`, `CHANSON FRANÇAISE` | `CHANSON FRANÇAISE` |
| `NATURE`, `NATURE SOUNDS` | `NATURE SOUNDS` |
| `INSTRUMENTAL,NEW AGE` (compuesto) | Se separó: las 4 canciones quedan con `INSTRUMENTAL` y con `NEW AGE` |
| Lista 32: 4 canciones repetidas seguidas (órdenes 4-5, 6-7, 8-9 y 10-11) | Se dejó la primera aparición y se renumeró el orden 1 a n |

**No se unieron** otros géneros parecidos que no figuraban en el hallazgo: `AMBIENT` y `AMBIENT ELECTRONIC`, `GOSPEL` y `CHRISTIAN & GOSPEL`, `MODERN`, `MODERNISM` y `MODERN CLASSICAL`, `POP CHANSON`. Conviene revisarlos con quien conozca el catálogo.

**Exposiciones fuera de la lista de la sesión:** se dejaron tal cual (17 430 de 1 021 149 tras D-22; antes 19 617). Se interpretan como música a petición y la hoja maestra lo dice en 4.2.2. Si se prefiere que cada pista pertenezca a la lista, habría que decidir cómo (ampliar la lista o reasignar la pista).

## D-25 · Columnas de trazabilidad

Se agregaron `fecha_registro` (datetime2, no nula, valor por defecto `SYSDATETIME()`), `fecha_modificacion` (datetime2, nula) y `ficha_origen` (nvarchar(10), con CHECK de FR01, FR02, FR03, FR05, FR06, FR07, FR08) a la fila principal de cada ficha:

| Tabla | Ficha |
|---|---|
| `paciente`, `visita_clinica` | FR01 |
| `exposicion_musical` | FR02 |
| `sesion_musical`, `participacion_sesion`, `observacion_paciente` | FR03 |
| `resultado_evaluacion` | FR05 (CMAI), FR06 (CSDD), FR07 (MMSE, MoCA, CDR, GDS) |
| `agitacion_turno` | FR08 |

FR04 no guarda filas (es un resumen calculado). Las tablas hijas (diagnóstico, síntomas, medicación, perfil genético, clasificación de la observación, evaluación) heredan la trazabilidad de su fila principal.

**Advertencias:**
- Las filas anteriores a este cambio tienen como `fecha_registro` la fecha de la carga (2026-11-26), no la de captura original, que el OLTP no guardaba. Los registros nuevos tomarán su fecha real por el valor por defecto.
- `fecha_modificacion` solo se actualiza si la aplicación lo hace (no hay disparadores). La regeneración de D-22 la marcó en cada fila que cambió.

## D-22 · Datos regenerados

La carga es **determinista** (semilla = identificador de la fila con `CHECKSUM`) y se aplicó a **todos los pacientes**, sean `HIBRIDO` o `SINTETICO_IA`: los 22 651 son datos de prueba (36 centros, 275 012 participaciones con estados uniformes). Los porcentajes son decisión mía y se pueden ajustar en el script:

| Dato | Antes | Después |
|---|---|---|
| Participación | 100 % `COMPLETA` | `COMPLETA` 243 108 · `INTERRUMPIDA` 17 992 (con motivo y salida anticipada) · `AUSENTE` 13 912 |
| Experiencia de la sesión | positiva 159 908 · neutra 75 283 · negativa 30 155 · no sabe 9 666 · sin vacíos | positiva 147 005 · neutra 69 231 · negativa 27 704 · no sabe 8 888 · vacía 22 184 (incluye las 13 912 ausentes) |
| Respuesta positiva | Atada a la experiencia: solo las positivas la tenían | Independiente: `OBSERVADA` 138 569 · `SIN_RESPUESTA` 64 283 · `NO_OBSERVADA` 58 248 (probabilidades de respuesta: 80 % si la experiencia es positiva, 20 % neutra, 10 % negativa, 25 % no sabe, 20 % vacía) |
| Efecto del resto del día | Idéntico a la experiencia | Correlacionado pero distinto; 21 504 vacíos |
| Puntaje breve de agitación | Siempre presente | 23 924 vacíos |
| Comentarios | Siempre vacíos | 28 052 con texto |
| Puntaje de evaluación (`resultado_evaluacion`) | 100 % `VALIDO` | `VALIDO` 503 415 · `NO_EVALUABLE` 15 976 · `NO_CONSTA` 10 750 (sin puntaje y con motivo) |
| Cobertura del turno (`agitacion_turno`) | 100 % `OBSERVADO` | `OBSERVADO` 403 107 · `OBSERVACION_PARCIAL` 31 901 (episodios × 0,6) · `NO_OBSERVADO` 18 012 (sin conteo) |

Consecuencias en otras tablas: las participaciones ausentes pierden sus exposiciones y observaciones; en las interrumpidas se eliminan las pistas posteriores a la salida y se recorta el fin de la última. Resultado: `exposicion_musical` 1 100 544 → 1 021 149 filas y `observacion_paciente` y `clasificacion_observacion` 159 908 → 138 569. La latencia de las observaciones nuevas va de 0,32 a 8,00 minutos (promedio 2,66; antes 2,76).

**Alcance no cubierto:** la clasificación «indeterminada» de K4 sigue sin existir (FR04 ya es un resumen calculado sin esa categoría). El desajuste de `estado_seguimiento` (todos `ACTIVO` con fecha de salida) se corrigió después; ver «Estado de seguimiento».

## D-23 · Restricciones e índices

| Tabla | Restricción |
|---|---|
| `paciente` | `CHK_paciente_sexo` (femenino, masculino, no especificado) · `CHK_paciente_estado_seguimiento` (activo, egresado, abandono, fallecido) |
| `sesion_musical` | `CHK_sesion_tipo_actividad` (escucha, canto, estimulación sensorial) |
| `instrumento_evaluacion` | `CHK_instrumento_tipo` (clínico, observacional) |
| `resultado_evaluacion` | `UQ_reseval_evaluacion_instrumento` · `CHK_reseval_puntaje_estado` (puntaje presente si y solo si es válido) |
| `participacion_sesion` | `CHK_part_horas` · `CHK_part_ausente` (sin horas ni respuesta) · `CHK_part_motivo` (motivo si y solo si interrumpida) · `CHK_part_respuesta_latencia` (observada si y solo si hay minutos y hora) |
| `agitacion_turno` | `CHK_agiturno_total_cobertura` (sin conteo si y solo si no observado) |
| Ocho tablas de D-25 | `CHK_<tabla>_ficha_origen` |

Los dominios de `estado_seguimiento` y `tipo_instrumento` son **propuestos**: los datos solo usan `EGRESADO` (desde el script 05; antes `ACTIVO`) y `CLINICO`. Ajústalos si hace falta. Se crearon 25 índices `IX_fk_…` en las claves foráneas que no encabezaban ningún índice (el hallazgo contaba 26; uno quedó cubierto por la nueva unicidad de `resultado_evaluacion`). Todas las restricciones se validaron al crearse (`is_not_trusted = 0`).

## D-20 · Criterios de inclusión (no modifica datos)

Definidos en la sección 4.1 y aplicados por el datamart con una marca «Incluido / Excluido». Un paciente se incluye si cumple los tres:

1. Diagnóstico de Alzheimer en alguna visita.
2. Primer CDR **válido** entre 0,5 y 2.
3. Edad ≥ 60 años en la primera visita.

Medido sobre los datos regenerados (`Cumplimiento/sql/verificacion_kpis.sql`):

| Medida | Pacientes |
|---|---:|
| Total | 22 651 |
| Con diagnóstico de Alzheimer | 22 651 (el hallazgo de 900 pacientes sin Alzheimer era a nivel de visita, no de paciente) |
| Sin CDR válido | 1 009 |
| CDR inicial 0 | 1 425 |
| CDR inicial 3 | 4 |
| Edad < 60 en la primera visita | 990 |
| **Incluidos** | **19 295 (85,2 %)**: `SINTETICO_IA` 9 522 de 10 000 · `HIBRIDO` 9 773 de 12 651 |

La marca no borra registros. Un CDR de 3 en una evaluación posterior (1 528 pacientes incluidos) no excluye: es progresión.

## D-18 · Escenario

Se documentó en 4.1 (qué es y cómo se usa), 4.2.1 (campo «Escenario del registro»), 4.2.7 (regla 7) y 4.5 (atributo de la dimensión Paciente). Los indicadores incluyen ambos escenarios; el datamart conserva la marca para comparar o excluir. La descripción de `HIBRIDO` es genérica («el resto de los registros»): el OLTP solo la define por contraste con `SINTETICO_IA` y por el permiso `VER_ESCENARIOS` («Comparar escenarios HIBRIDO vs SINTETICO_IA»).

## Efecto en los KPI y en las relaciones de la matriz 4.5

Resultados de prueba **tras D-22** (detalle en [`Verificacion_KPIs_OLTP.md`](Verificacion_KPIs_OLTP.md)): K1 60,3 % · K2 6,77 puntos (21 443 pares válidos, antes 22 651) · K3 4,81 puntos · K4 9,06 % · K5 20,0 · K6 2,66 minutos con 31,7 % sin respuesta · K7 1,33. Con solo los pacientes incluidos suben K1 (62,7 %), K2 (7,38), K3 (5,18) y K7 (1,49).

La regeneración también cambió la cobertura de los vínculos que reemplazaron a los «Parcial» (script `cobertura_relaciones_parciales.sql`): K2 y K3 con música y cuidador 96,8 % de los pares (antes 100 %), K5 con intervención 93,4 % (antes 96,6 %) y K7 con música 93,5 % (antes 98,0 %). La hoja maestra ya no dice «ninguno» para los pares de K2 y K3 sin sesiones: van a los miembros «Sin exposición documentada» y «Sin responsable documentado». Ver [`Relaciones_Parciales_KPI_Dimensiones.md`](Relaciones_Parciales_KPI_Dimensiones.md).

## Propagación a la hoja maestra

Ver [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md), sección «Propagación del texto (cuarta tanda)».

## Estado de seguimiento (script 05, 2026-11-26)

Lo señalaba D-16: los 22 651 pacientes estaban `ACTIVO` aunque todos tienen `fecha_salida_programa` (del 15 al 31 de diciembre de 2024, anterior a la fecha de hoy). Se pasaron a `EGRESADO` los pacientes `ACTIVO` con fecha de salida ya ocurrida (22 651, es decir, todos) y se marcó `fecha_modificacion` en cada fila. No se asignó `ABANDONO` ni `FALLECIDO`: el OLTP no tiene datos que lo respalden.

- **Respaldo previo** (COPY_ONLY, verificado): `C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER\MSSQL\Backup\BD_Musicoterapia_Alzheimer_antes_D26_estado_20261126.bak`. Restaurarlo deshace solo este cambio si se hace antes de nuevos cambios; el respaldo anterior (`..._antes_D18-D25_...`) deshace todo.
- **Comprobaciones del script** (revierte si fallan): filas cambiadas igual a las candidatas, ningún `ACTIVO` con salida pasada y el mismo total de pacientes. Después: 0 restricciones no confiables y 0 egresados sin fecha de salida.
- **Efecto en los KPI:** ninguno. Ni los KPI ni la hoja maestra usan `estado_seguimiento`; K4 se apoya en las fechas de las sesiones (opción C).
- Una consecuencia a tener en cuenta: con todos `EGRESADO`, el dominio `ACTIVO` queda sin uso hasta que haya pacientes en curso.

## Pendiente o por decidir

- Revisar los criterios de inclusión (CDR 0,5 a 2 y edad ≥ 60 son mi propuesta) y los porcentajes de D-22.
- Géneros casi duplicados (AMBIENT, GOSPEL, MODERN…): no se tocan en el OLTP; se resolverán en el datamart con una «familia de género» (tabla de equivalencias), una vez el usuario valide el mapeo. Mi propuesta de partida: GOSPEL con CHRISTIAN & GOSPEL y AMBIENT ELECTRONIC con AMBIENT.
- Exposiciones fuera de la lista de la sesión (17 430): se dejan como música a petición; en el datamart, miembro «Fuera de la lista» e indicador `en_lista`.
- El `.docx` no se actualizó; se generará uno nuevo desde el `.md` al final, sin sobrescribir el original.
