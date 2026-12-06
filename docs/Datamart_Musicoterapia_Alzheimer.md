# Datamart_Musicoterapia_Alzheimer

Datamart dimensional de los cinco análisis de la sección 3.7 de la hoja maestra. Vive en una base separada del OLTP (`Datamart_Musicoterapia_Alzheimer`) en la misma instancia; **el OLTP no se modificó** (`BD_Musicoterapia_Alzheimer`). Construido el 26/11/2026. Solo tiene tablas `Dim` y `Hecho`: no hay tablas puente.

## 1. Cómo ejecutarlo

La entrega docente y sus ejecutores están en `scripts/`. Ejecuta estos comandos desde la raíz del repositorio.

| Script | Qué hace |
| --- | --- |
| `Datamart_01_Definicion.sql` | Crea las 6 dimensiones y los 5 hechos docentes. El ejecutor aplica este paso con `-Inicializar`, sobre una base ausente o vacía. |
| `Datamart_02_Dimensiones.sql` | Define las vistas auxiliares e inserta las claves nuevas de las seis dimensiones mediante `MERGE`. |
| `Datamart_03` a `07` | Definen las vistas docentes y recargan los cinco hechos. El 04 calcula la adherencia en minutos. |
| `Refrescar-Datamart-Docente.ps1` | Ejecuta los SQL docentes y compara los KPI y conteos antes y después. El refresco se ejecuta en una transacción. |

```powershell
python .\scripts\cargar_oltp.py local
.\scripts\Refrescar-Datamart-Docente.ps1 -Inicializar
.\scripts\Refrescar-Datamart-Docente.ps1
```

Usa `-Inicializar` una vez si todavía necesitas crear el Datamart. En las cargas posteriores, el paso 02 conserva los atributos de las claves existentes y los pasos 03 a 07 reconstruyen los hechos.

Las extensiones de la aplicación web y su verificación histórica están en [database/mantenimiento](../database/mantenimiento).

## 2. Convenciones

Prefijos `Dim` y `Hecho`; nombres en CamelCase. Clave autogenerada de cada dimensión: `Key…` (INT, identidad). Cada dimensión guarda el identificador de su tabla de origen en el OLTP (`idPaciente`, `idCancion`, …); en `DimTiempo` es `idTiempo` de tipo `DATE`, la propia fecha. Los hechos no tienen clave autogenerada: su clave primaria es la concatenación de las claves de **todas** sus dimensiones. Las medidas son aditivas, así que cualquier KPI es un cociente de sumas.

## 3. Dimensiones

| Tabla | Filas | Id en el OLTP | Contenido |
| --- | ---: | --- | --- |
| `DimTiempo` | 1 094 | `idTiempo` (date) | Día con año, trimestre (`2024-T3`), mes, nombre del mes, semana ISO, año ISO y día de la semana. Calendario completo, de la semana ISO de la primera fecha hasta la última. |
| `DimPaciente` | 22 651 | `idPaciente` | Código, sexo, edad en la primera visita y grupo de edad, etapa cognitiva, CDR inicial, diagnóstico, medicación, centro, escenario e `Inclusion` (Alzheimer, CDR inicial de 0,5 a 2 y 60 años o más: 19 295 incluidos). |
| `DimMusica` | 3 093 | `idCancion` + `idListaReproduccion` | Una fila por pista y lista de reproducción, con álbum, artista principal, género principal, año y década. Miembro especial 0/0 «Sin exposición documentada». |
| `DimIntervencion` | 8 | `idActividad` + `idModalidad` | Escucha musical, Canto y Estimulación sensorial, cada una individual o grupal, más «Sin exposición documentada» y «Sin exposición previa». |
| `DimCuidador` | 7 | `idUsuarioSistema` | Código del responsable y rol (terapeuta, enfermero, cuidador asistencial); incluye «Sin responsable documentado». |
| `DimTurno` | 3 | `idTipoTurno` | Mañana, Tarde, Noche. |

## 4. Hechos (uno por análisis dimensional)

| Hecho | Grano | Clave primaria | Filas |
| --- | --- | --- | ---: |
| `HechoSesiones` | Una participación **no ausente** de un paciente en una sesión, repartida entre las pistas que sonaron | `KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador` | 1 018 405 |
| `HechoAdherencia` | Un paciente en intervención por semana (lunes) | `KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador` | 710 378 |
| `HechoEvaluacionCmaiCsdd` | Una evaluación clínica (CMAI y CSDD) repartida entre las unidades de exposición de las sesiones vinculadas | `KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador` | 2 267 901 |
| `HechoEvaluacionCognitiva` | Un MMSE por paciente y visita clínica, repartido entre las actividades de las sesiones acumuladas | `KeyPaciente, KeyTiempo, KeyIntervencion` | 289 455 |
| `HechoAgitacionPorTurno` | Un paciente por turno, repartido entre las unidades de exposición de su trimestre | `KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador, KeyMusica, KeyIntervencion` | 6 110 984 |

El tablero consulta los cinco hechos principales. El script 07b carga `HechoRespuestaDiaria`, `HechoTurnoDiario` y `HechoPuntajeValido` para el control global del script 08. El bloque por corte del 08 consulta los cinco hechos principales. El 07c limpia los miembros de dimensiones retirados del OLTP después de refrescar los hechos. [Comandos de carga y verificación](../scripts/COMANDOS.md)

### 4.1 Medidas y fórmula de cada indicador

| KPI | Hecho | Fórmula con el datamart | Valor |
| --- | --- | --- | ---: |
| K1 Respuesta emocional positiva | `HechoSesiones` | `100 · SUM(ParticipacionesPositivas) ÷ SUM(ParticipacionesValoradas)` | 60,26 % |
| K6 Tiempo de respuesta emocional | `HechoSesiones` | `SUM(MinutosHastaPrimeraRespuesta) ÷ SUM(SesionesConRespuesta)` | 2,66 min |
| K4 Adherencia | `HechoAdherencia` | `100 · SUM(PacientesQueCumplenDosis) ÷ SUM(PacientesEnIntervencion)` (≥ 3 sesiones y ≥ 1 800 s) | 9,07 % |
| K2 Reducción de agitación (CMAI) | `HechoEvaluacionCmaiCsdd` | `SUM(ReduccionCmai) ÷ SUM(ParesValidosCmai)` | 6,77 pts |
| K3 Reducción de depresión (CSDD) | `HechoEvaluacionCmaiCsdd` | `SUM(ReduccionCsdd) ÷ SUM(ParesValidosCsdd)` | 4,81 pts |
| K5 MMSE promedio | `HechoEvaluacionCognitiva` | `SUM(PuntajeUltimoMmse) ÷ SUM(PacientesUltimoMmse)` | 20,01 pts |
| K7 Reducción de episodios | `HechoAgitacionPorTurno` | tasa = `SUM(Episodios…) ÷ SUM(Turnos…)`; reducción = tasa inicial − tasa reciente | 1,33 por turno |

Los puntajes promedio de cada evaluación son `SUM(PuntajeCmai) ÷ SUM(EvaluacionesConCmai)` (igual para CSDD y MMSE). Las demás medidas están en `Datamart_01_Definicion.sql`.

**K7 es global.** «Turno» es la unidad de observación (episodios ÷ turnos), no una restricción: el indicador se calcula sobre todos los turnos y se puede dividir por cualquier dimensión, también por `DimTurno`. Con sumas el corte por turno da Mañana 1,3325, Tarde 1,3270 y Noche 1,3202; el valor global con sumas es 1,3266 y con la fórmula de la hoja maestra (promedio de las diferencias por paciente) 1,3300.

## 5. Cómo se vinculan las dimensiones que no son de la sesión

Las evaluaciones clínicas (K2, K3, K5) y los turnos (K7) no ocurren dentro de una sesión; se vinculan con las sesiones del paciente según la sección 3.6.2 de la hoja maestra. Como la clave del hecho incluye todas sus dimensiones, **cada evaluación o turno se reparte en varias filas**, una por combinación de dimensiones de las sesiones vinculadas, y todas sus medidas se multiplican por el peso de la combinación. La suma de las filas de una evaluación o turno es la evaluación o turno sin repartir, de modo que los KPI no cambian al cortarlos.

- **Unidad de exposición.** Es cada pista que sonó en una participación (participación × pista). Una participación sin música es una unidad con la música 0/0. Si no hay sesiones en el periodo hay una sola unidad con los miembros especiales (música «Sin exposición documentada», intervención «Sin exposición documentada» o «Sin exposición previa», cuidador «Sin responsable documentado»).
- **Peso** de una combinación = unidades de la combinación ÷ unidades del periodo (`DECIMAL(19,12)`, suma 1).
- **Periodo.** K2 y K3: sesiones entre la evaluación basal y la evaluada. K5: sesiones acumuladas hasta la fecha del MMSE. K7: sesiones del paciente en el trimestre del turno.
- **K5** no tiene música ni cuidador, así que su unidad es la participación (peso = participaciones de la actividad y modalidad ÷ participaciones acumuladas), igual que en 3.6.2.
- El máximo de filas por evaluación o turno es 70 (CMAI y CSDD), 6 (MMSE) y 30 (agitación).

## 6. Verificación (26/11/2026)

`Datamart_08_Verificacion.sql` compara los siete KPI con los valores del OLTP (`docs/Verificacion_KPIs_OLTP.md`) y los siete coinciden. Bases: 243 940 participaciones valoradas (K1), 138 569 sesiones con respuesta (K6), 710 378 paciente-semanas en intervención (K4), 21 443 pares válidos (K2 y K3), 17 727 pacientes con MMSE válido (K5) y 20 192 pacientes con dos trimestres comparables (K7).

El reparto conserva los totales: en las 90 604 evaluaciones CMAI/CSDD, las 77 947 MMSE y los 453 020 turnos, la desviación máxima respecto del valor sin repartir es de 0,00000003 (redondeo de `DECIMAL(19,9)`), y ninguna evaluación o turno queda fuera. Cortes de ejemplo, cuya suma es el total:

| Corte | Miembros (valor) |
| --- | --- |
| K2 por actividad | Canto 6,69 · Escucha musical 6,83 · Estimulación sensorial 6,87 · Sin exposición documentada 6,33 (693 pares) |
| K2 por rol del cuidador | Cuidador asistencial 6,98 · Enfermero 6,91 · Terapeuta 6,55 |
| K5 por actividad | Canto 19,93 · Escucha musical 19,92 · Estimulación sensorial 19,87 · Sin exposición previa 21,25 (1 173 pacientes) |
| K7 por modalidad (sumas) | Grupal 1,14 · Individual 1,49 · Sin exposición documentada 1,33 |

## 7. Decisiones tomadas al construirlo

Quedan a criterio del usuario; ninguna toca el OLTP.

1. **Sin tablas puente (decisión del 26/11/2026).** Se reparten las medidas en el grano del hecho. Costo: más filas (6,1 millones en agitación) y medidas fraccionarias (`DECIMAL(19,9)`), por lo que no se cuentan filas: se suman medidas.
2. **Una sola base de peso por hecho.** En K2, K3 y K7 la música, la intervención y el cuidador se reparten con el mismo peso por pista expuesta. Así se respeta la combinación real de cada sesión sin suponer que las dimensiones son independientes. La regla de 3.6.2 pesaba la intervención y el cuidador por sesiones; los totales no cambian pero algunos cortes cambian levemente.
3. **Las vistas `v_datos…` viven en el datamart**, no en el OLTP, y leen el OLTP con nombres de tres partes.
4. **K2 y K3 con intervención, y K7 con intervención** figuran como «Sí» en 3.6.1 pero 3.6.2 no tiene regla propia. Se aplicó la misma ventana que usa la música.
5. **`HechoSesiones` ya viene repartido por pista**: cada participación se divide entre las pistas que sonaron (peso = 1 ÷ pistas). Las participaciones con asistencia «ausente» se excluyen.
6. **Artista y género principales.** `DimMusica` guarda el artista de menor orden de presentación y la primera etiqueta de género de cada pista; una pista con varios artistas o géneros no se duplica.
7. **Fecha de los hechos clínicos.** K2 y K3 se ubican en la fecha del último seguimiento válido del par; K5 en la del último MMSE válido. Así el corte por `DimTiempo` coincide con el momento que mide el indicador.
8. **K4** asigna intervención y cuidador de la sesión más reciente del paciente, como indica la nota de la figura 2.

## 8. Pendiente

- Redactar la sección IV de la hoja maestra (ETL y datamart) con base en este documento.
- Reescribir 3.6.2 con la regla única de peso por unidad de exposición y agregar las filas de K2/K3 con intervención y de K7 con intervención.
