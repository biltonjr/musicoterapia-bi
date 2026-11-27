# Datamart_Musicoterapia_Alzheimer

Datamart dimensional de los cinco análisis de la sección 3.7 de la hoja maestra. Vive en una base separada del OLTP (`Datamart_Musicoterapia_Alzheimer`) en la misma instancia; **el OLTP no se modificó** (`BD_Musicoterapia_Alzheimer`). Fecha de construcción: 26/11/2026.

## 1. Cómo ejecutarlo

Todos los scripts están en `scripts/` y se corren con `sqlcmd -S localhost -E -C -f 65001`. El ejecutor `Datamart_Ejecutar.ps1` los lanza en orden.

| Script | Qué hace |
| --- | --- |
| `Datamart_01_Definicion.sql` | Crea la base si no existe y **borra y vuelve a crear** las 17 tablas (dimensiones, hechos y puentes) con sus claves. |
| `Datamart_02_Dimensiones.sql` | Vistas `v_datos…` y `MERGE` de las seis dimensiones. |
| `Datamart_03` a `07` | Vista y `MERGE` de cada hecho y de sus tablas puente. |
| `Datamart_08_Verificacion.sql` | Solo lectura: conteos, los 7 KPI frente al OLTP, K7 por turno y suma de pesos de los puentes. |
| `Datamart_Ejecutar.ps1` | `-Redefinir` ejecuta antes el 01; `-Verificar` ejecuta al final el 08. |

```powershell
.\scripts\Datamart_Ejecutar.ps1 -Redefinir -Verificar   # carga completa desde cero
.\scripts\Datamart_Ejecutar.ps1                         # solo incorpora lo nuevo del OLTP
```

**Los scripts 02 a 07 se pueden ejecutar n veces.** Cada `MERGE` solo tiene `WHEN NOT MATCHED THEN INSERT`: agrega las filas cuya clave aún no existe. Se comprobó con una segunda ejecución completa: 0 filas nuevas en las 17 tablas. Una ejecución sin filas nuevas toma unos 25 s; la carga inicial, cerca de 2 min.

Límite que conviene conocer: como el `MERGE` solo inserta, **una fila ya cargada no se actualiza** si cambia en el OLTP (p. ej. un MMSE corregido, o el «último MMSE» de un paciente que se desplaza al llegar uno nuevo). Para refrescar todo se ejecuta el 01 y luego 02 a 07.

## 2. Convenciones

Prefijos `Dim` y `Hecho`; nombres en CamelCase. Clave autogenerada de cada dimensión: `Key…` (INT, identidad). Cada dimensión guarda el identificador de su tabla de origen en el OLTP (`idPaciente`, `idCancion`, …); en `DimTiempo` es `idTiempo` de tipo `DATE`, la propia fecha. Los hechos no tienen clave autogenerada: su clave primaria es la concatenación de las claves de dimensión. Las medidas son aditivas, así que cualquier KPI es un cociente de sumas.

## 3. Dimensiones

| Tabla | Filas | Id en el OLTP | Contenido |
| --- | ---: | --- | --- |
| `DimTiempo` | 1 094 | `idTiempo` (date) | Día con año, trimestre, mes, nombre del mes, semana ISO, año ISO y día de la semana. Calendario completo, de la semana ISO de la primera fecha hasta la última. |
| `DimPaciente` | 22 651 | `idPaciente` | Código, sexo, edad en la primera visita y grupo de edad, etapa cognitiva, CDR inicial, diagnóstico, medicación, centro, escenario e `Inclusion` (Alzheimer, CDR inicial de 0,5 a 2 y 60 años o más: 19 295 incluidos). |
| `DimMusica` | 3 093 | `idCancion` + `idListaReproduccion` | Una fila por pista y lista de reproducción, con álbum, artista principal, género principal, año y década. Miembro especial 0/0 «Sin exposición documentada». |
| `DimIntervencion` | 8 | `idActividad` + `idModalidad` | Actividad y modalidad de la sesión; incluye «Sin exposición previa» y «Sin exposición documentada». |
| `DimCuidador` | 7 | `idUsuarioSistema` | Código del responsable y rol; incluye «Sin responsable documentado». |
| `DimTurno` | 3 | `idTipoTurno` | Mañana, Tarde, Noche. |

## 4. Hechos (uno por análisis dimensional)

| Hecho | Grano | Clave primaria | Filas |
| --- | --- | --- | ---: |
| `HechoSesiones` | Una participación **no ausente** de un paciente en una sesión, repartida entre las pistas que sonaron | `KeyPaciente, KeyTiempo, KeyMusica, KeyIntervencion, KeyCuidador` | 1 018 405 |
| `HechoAdherencia` | Un paciente en intervención por semana (lunes) | `KeyPaciente, KeyTiempo, KeyIntervencion, KeyCuidador` | 710 378 |
| `HechoEvaluacionCmaiCsdd` | Una evaluación clínica de un paciente (CMAI y CSDD) | `KeyPaciente, KeyTiempo` | 90 604 |
| `HechoEvaluacionCognitiva` | Un MMSE por paciente y visita clínica | `KeyPaciente, KeyTiempo` | 77 947 |
| `HechoAgitacionPorTurno` | Un paciente por turno asistencial | `KeyPaciente, KeyTiempo, KeyTurno, KeyCuidador` | 453 020 |

### 4.1 Medidas y fórmula de cada indicador

| KPI | Hecho | Fórmula con el datamart | Valor |
| --- | --- | --- | ---: |
| K1 Respuesta emocional positiva | `HechoSesiones` | `100 · SUM(ParticipacionesPositivas) ÷ SUM(ParticipacionesValoradas)` | 60,26 % |
| K6 Tiempo de respuesta emocional | `HechoSesiones` | `SUM(MinutosHastaPrimeraRespuesta) ÷ SUM(SesionesConRespuesta)` | 2,66 min |
| K4 Adherencia | `HechoAdherencia` | `100 · SUM(PacientesQueCumplenDosis) ÷ SUM(PacientesEnIntervencion)` | 9,06 % |
| K2 Reducción de agitación (CMAI) | `HechoEvaluacionCmaiCsdd` | `SUM(ReduccionCmai) ÷ SUM(ParesValidosCmai)` | 6,77 pts |
| K3 Reducción de depresión (CSDD) | `HechoEvaluacionCmaiCsdd` | `SUM(ReduccionCsdd) ÷ SUM(ParesValidosCsdd)` | 4,81 pts |
| K5 MMSE promedio | `HechoEvaluacionCognitiva` | `SUM(PuntajeUltimoMmse) ÷ SUM(PacientesUltimoMmse)` | 20,01 pts |
| K7 Reducción de episodios | `HechoAgitacionPorTurno` | tasa = `SUM(Episodios…) ÷ SUM(Turnos…)`; reducción = tasa inicial − tasa reciente | 1,33 por turno |

Las medidas restantes (`MinutosSesion`, `PuntajeAgitacionAntes/Despues`, `SesionesPorSemana`, `MinutosPorSemana`, `PuntajeCmai`, `PuntajeCsdd`, `PuntajeMmse`, `VariacionMmse`, `EpisodiosAgitacion`, `TurnosObservadosValidos`, …) están en `Datamart_01_Definicion.sql`.

**K7 es global.** «Turno» es la unidad de observación (episodios ÷ turnos), no una restricción: el indicador se calcula sobre todos los turnos de todos los pacientes y se puede dividir por cualquier dimensión, también por `DimTurno`. Con sumas el corte por turno da Mañana 1,3325, Tarde 1,3270 y Noche 1,3202; el valor global con sumas es 1,3266 y con la fórmula de la hoja maestra (promedio de las diferencias por paciente) 1,3300.

## 5. Tablas puente

Las evaluaciones clínicas (K2, K3, K5) y los turnos (K7) no ocurren dentro de una sesión; se vinculan con las sesiones del paciente según la sección 3.6.2 de la hoja maestra. Para no repetir las medidas, el vínculo va en tablas puente con `Peso` (`DECIMAL(18,12)`) que **suma 1 por hecho**. Para cortar por la dimensión vinculada: `SUM(medida · Peso)`.

| Puente | Une | Peso |
| --- | --- | --- |
| `PuenteEvaluacionCmaiCsddMusica` | evaluación ↔ música | pistas expuestas entre la evaluación basal y la evaluada ÷ total de pistas |
| `PuenteEvaluacionCmaiCsddIntervencion` | evaluación ↔ intervención | participaciones por actividad y modalidad ÷ participaciones del periodo |
| `PuenteEvaluacionCmaiCsddCuidador` | evaluación ↔ cuidador | participaciones del responsable ÷ participaciones del periodo |
| `PuenteEvaluacionCognitivaIntervencion` | MMSE ↔ intervención | participaciones acumuladas hasta la fecha del MMSE por actividad y modalidad ÷ acumuladas |
| `PuenteAgitacionPorTurnoMusica` | paciente-trimestre ↔ música | pistas del trimestre ÷ total de pistas del trimestre |
| `PuenteAgitacionPorTurnoIntervencion` | paciente-trimestre ↔ intervención | participaciones del trimestre ÷ total del trimestre |

Los dos puentes de agitación se enlazan por `KeyPaciente` y `Trimestre` (texto `AAAA-Tn`, igual al de `DimTiempo`), porque K7 compara trimestres y no fechas. Sin sesiones en el periodo, el vínculo cae en el miembro especial de la dimensión (los «Sin exposición…»).

## 6. Verificación (26/11/2026)

`Datamart_08_Verificacion.sql` compara los siete KPI con los valores del OLTP (`docs/Verificacion_KPIs_OLTP.md`) y los siete coinciden. Bases: 243 939 participaciones valoradas (K1), 138 568 sesiones con respuesta (K6), 710 378 paciente-semanas en intervención (K4), 21 443 pares válidos (K2 y K3), 17 727 pacientes con MMSE válido (K5) y 20 192 pacientes con dos trimestres comparables (K7).

En los seis puentes el peso suma 1 (mínimo y máximo 1,0000000000) y ningún hecho queda sin puente. Los cortes ponderados dan el mismo total que el hecho sin cortar.

## 7. Decisiones tomadas al construirlo

Quedan a criterio del usuario; ninguna toca el OLTP.

1. **Las vistas `v_datos…` viven en el datamart**, no en el OLTP, y leen el OLTP con nombres de tres partes. Así el OLTP queda intacto.
2. **Tablas `Puente…` además de `Dim` y `Hecho`.** La regla «clave del hecho = concatenación de dimensiones» no permite que un hecho tenga varias músicas, intervenciones o cuidadores a la vez. El puente con peso evita duplicar medidas y conserva los totales.
3. **K2 y K3 con intervención, y K7 con intervención**, figuran como «Sí» en 3.6.1 pero 3.6.2 no tiene regla propia. Se aplicó la misma ventana que usa la música (K2 y K3: entre la evaluación basal y la evaluada; K7: el trimestre del turno). **Conviene agregar esas filas a 3.6.2.**
4. **`HechoSesiones` ya viene repartido por pista**: cada participación se divide entre las pistas que sonaron (peso = 1 ÷ pistas), de modo que `KeyMusica` corta directamente sin puente. Las participaciones con asistencia «ausente» se excluyen.
5. **Artista y género principales.** `DimMusica` guarda el artista de menor orden de presentación y la primera etiqueta de género de cada pista; una pista con varios artistas o géneros no se duplica.
6. **Fecha de los hechos clínicos.** K2 y K3 se ubican en la fecha del último seguimiento válido del par; K5 en la del último MMSE válido. Así el corte por `DimTiempo` coincide con el momento que mide el indicador.
7. **K2 con 693 pares sin exposición documentada** y **K5 con 1 173 pacientes «Sin exposición previa»**: quedan en el miembro especial, no se descartan.
8. **K4** asigna intervención y cuidador de la sesión más reciente del paciente (hasta la semana), como indica la nota de la figura 2.

## 8. Pendiente

- Redactar la sección IV de la hoja maestra (ETL y datamart) con base en este documento.
- Agregar a 3.6.2 las reglas de K2/K3 con intervención y de K7 con intervención.
