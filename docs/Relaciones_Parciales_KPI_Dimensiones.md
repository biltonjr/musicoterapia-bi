# Cómo eliminar las relaciones «Parcial» entre KPI y dimensiones

**Fecha:** 2026-11-26 · **Script:** [`Cumplimiento/sql/cobertura_relaciones_parciales.sql`](../Cumplimiento/sql/cobertura_relaciones_parciales.sql) (solo lectura) · **Estado: aplicada la recomendación (Ruta 1 + Ruta 2) el 2026-11-26.** La hoja maestra se actualizó (matriz, reglas de vínculo, RP04, Figuras 3 y 4; ver [`Cambios_Hoja_Maestra_Adaptacion_OLTP.md`](Cambios_Hoja_Maestra_Adaptacion_OLTP.md)). Lo que sigue es el análisis que respaldó la decisión, con las coberturas **originales**.

> **Actualización tras D-22 (2026-11-26).** El OLTP se modificó después (ver [`Cambios_OLTP_D18_D25.md`](Cambios_OLTP_D18_D25.md)): hay participaciones ausentes, interrumpidas y evaluaciones sin puntaje válido. Se volvió a medir la cobertura y las reglas de vínculo siguen valiendo, pero ya **no hay registros sin vínculo en ningún caso «ninguno»**:
>
> | Celda | Cobertura original | Cobertura tras D-22 | Sin vínculo → miembro |
> |---|---:|---:|---|
> | K2 y K3 × Música | 100 % de 22 651 pares | **96,8 %** de 21 443 pares (20 750 con sesiones) | «Sin exposición documentada» (693 pares) |
> | K2 y K3 × Cuidador | 100 % | **96,8 %** (20 750) | «Sin responsable documentado» (693 pares) |
> | K2 y K3, cada seguimiento trimestral (90 días previos) | 100 % de 67 953 | 95,5 % (64 919 de 67 953); 96,3 % con cualquier sesión previa | — |
> | K5 × Intervención | 96,6 % de 18 570 | **93,4 %** de 17 727 (16 554) | «Sin exposición previa» |
> | K7 × Música | 98,0 % de 49 429 | **93,5 %** de 47 669 paciente-trimestres (44 558) | «Sin exposición documentada» |
>
> Otras medidas actuales: 5,2 responsables distintos por ventana (de 1 a 6); solo 590 de 20 750 pacientes (2,8 %) tienen un responsable con más de 50 % de las sesiones y 36 de 21 443 pares un género con más de 50 % de las pistas, de modo que sigue sin haber «cuidador único» ni «género único» y se mantiene el reparto con peso. Con «solo los 90 días previos» K5 baja a 14,4 %. Para K7, alternativas de enlace con la sesión del paciente: mismo día 11,0 %, 7 días previos 42,8 %, 30 días previos 78,6 %, cualquier fecha previa 79,1 % de los 453 020 turnos.
>
> La hoja maestra se corrigió: la columna «Sin vínculo» de las reglas de 4.5 ya no dice «Ninguno» para K2 y K3.

## Qué relaciones son parciales

La matriz de 4.5 marca «Parcial» en seis celdas:

| KPI | Dimensión | Por qué es parcial |
|---|---|---|
| K2 Reducción CMAI | Música | La evaluación no ocurre dentro de una sesión: se enlaza «a través del historial de sesiones» |
| K2 Reducción CMAI | Cuidador | El OLTP no guarda asignación cuidador-paciente; se infiere de las sesiones |
| K3 Reducción CSDD | Música | Igual que K2 |
| K3 Reducción CSDD | Cuidador | Igual que K2 |
| K5 MMSE | Intervención | El MMSE se toma en la visita clínica, no en una sesión |
| K7 Episodios de agitación | Música | El turno de agitación no ocurre dentro de una sesión |

Las demás celdas «Sí» tienen un hecho que ya nace dentro de una sesión (K1, K4, K6) o un vínculo directo. Las «No» (K5 × Música, K5 × Cuidador, K4 × Música) no se analizan.

Una relación deja de ser parcial cuando el vínculo está **definido por una regla, es calculable con los datos y no deja registros sin enlazar ni ambiguos**. Eso hay que construirlo; el OLTP actual no trae las claves.

## Qué permiten los datos hoy

| Celda | Regla de vínculo posible | Cobertura medida |
|---|---|---|
| K2 y K3 × Música | Sesiones del paciente entre la evaluación basal y el último seguimiento | **100 %** de los 22 651 pares (12,1 sesiones en promedio). Pero ningún paciente tiene un género con más del 50 % de las pistas: no hay un «género único» |
| K2 y K3 × Cuidador | Responsables de esas mismas sesiones | **100 %** de los pares, con 5,3 responsables distintos por ventana (de 2 a 6). Solo 489 pacientes (2,2 %) tienen un responsable con más del 50 % de las sesiones: no hay un «cuidador único» |
| K2 y K3, cada seguimiento trimestral | Sesiones en los 90 días previos | **100 %** de los 67 953 seguimientos |
| K5 × Intervención | Sesiones acumuladas hasta la fecha del MMSE | **96,6 %** del último MMSE de cada paciente (17 940 de 18 570). Con «solo los 90 días previos» baja a 14,9 %, porque las sesiones ocupan unos 7,5 meses y los MMSE siguen hasta 3 años |
| K7 × Música | Sesiones del paciente en el mismo trimestre | **98,0 %** de los 49 429 paciente-trimestres con turnos válidos |
| K7 × Música (alternativas) | Sesión más reciente anterior al turno | 82,4 % de los turnos; en los 7 días previos, 45,0 %; el mismo día, 11,6 % |

## Tres formas de eliminar lo parcial

### Ruta 1. Definir la regla y construir el vínculo en el datamart (sin tocar el OLTP) · recomendada

Crear en el datamart tablas puente que unan cada evaluación (o paciente-trimestre) con las sesiones que le corresponden y repartir el resultado con un **peso**, para que no se cuente dos veces:

| Celda | Regla propuesta | Peso del puente | Registros sin vínculo |
|---|---|---|---|
| K2 y K3 × Música | Pistas de las sesiones entre la basal y el último seguimiento | Pistas del género (o artista, época) ÷ pistas de la ventana | Ninguno |
| K2 y K3 × Cuidador | Responsables de esas sesiones | Sesiones del responsable ÷ sesiones de la ventana | Ninguno |
| K5 × Intervención | Actividad y número de sesiones acumulados hasta el MMSE | Sesiones de la actividad ÷ sesiones acumuladas | 3,4 % → miembro «Sin exposición previa» |
| K7 × Música | Sesiones del mismo trimestre que el turno | Pistas del género ÷ pistas del trimestre | 2,0 % → miembro «Sin exposición documentada» |

Con esto las seis celdas pasan a «Sí». Se justifica el peso porque no existe un género ni un cuidador dominante: elegir uno solo (el más frecuente) falsearía el corte. La alternativa de «atributo único» (género o cuidador predominante) solo es limpia en K5 y K7.

### Ruta 2. Cambiar la matriz de la hoja maestra

Es lo más barato y no pide datos nuevos. Cada celda se marca «Sí» (con la regla de la Ruta 1 documentada) o «No» (se renuncia al corte). Hay que editar:
- la matriz de 4.5 (6 celdas) y el párrafo que define «Parcial», que se sustituye por las reglas de vínculo;
- los filtros de RP02 y RP04 en 4.4 («según la matriz de cada KPI», «música como corte parcial»);
- las Figuras 3 y 4, cuyos ejes discontinuos representan estos vínculos: hay que regenerarlas con ejes continuos o quitarlos.

### Ruta 3. Hacer el vínculo directo en el OLTP · exige levantar la regla de no modificar la base

`evaluacion_paciente` ya tiene `id_participacion_sesion` e `id_exposicion_musical`, ambas sin poblar (0 filas). Poblarlas con la participación más reciente anterior a la evaluación guardaría el vínculo en vez de inferirlo. Para el turno de agitación haría falta una clave nueva a la participación, y para el cuidador una tabla de asignación. La limitación: una sola clave guarda **una** sesión, y K2 y K3 comparan un periodo con varias; no se perdería la cobertura pero sí el reparto entre géneros y cuidadores, así que seguiría haciendo falta el puente de la Ruta 1.

## Recomendación

Ruta 1 más Ruta 2: definir las reglas, construir los puentes con peso en el datamart y actualizar la matriz, el párrafo de «Parcial», RP02 y RP04 y las Figuras 3 y 4. No requiere cambios en el OLTP. Para K5 × Intervención y K7 × Música, si prefieres no cargar con el miembro «sin exposición» (3,4 % y 2,0 %), marcarlas «No» es la salida más sencilla.
