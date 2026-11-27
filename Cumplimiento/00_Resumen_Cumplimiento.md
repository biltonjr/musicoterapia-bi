# Cumplimiento del OLTP frente a la Hoja Maestra: resumen

> **Nota (2026-11-26).** Esta revisión se hizo contra la hoja maestra anterior (commit `b7bec70`) y con el OLTP sin modificar. Después se adaptaron los formularios al OLTP (ver `docs/Cambios_Hoja_Maestra_Adaptacion_OLTP.md`) y, al resolverse las discrepancias D-18 a D-25, **se modificó el propio OLTP** con respaldo previo (ver `docs/Cambios_OLTP_D18_D25.md`; scripts en `sql/cambios_oltp/`). Los números de abajo describen el momento de la revisión; las 25 discrepancias de `03_Discrepancias_Pendientes_de_Decision.md` están ahora resueltas. `Esquema_OLTP.md` refleja el esquema original y tiene un bloque con los cambios posteriores. Las secciones de la hoja maestra citadas en esta carpeta usan la numeración anterior (4.1 a 4.8); ver las equivalencias en `docs/Reestructuracion_Hoja_Maestra_Estandar.md`.

**Resultado:** el OLTP `BD_Musicoterapia_Alzheimer` **no cumple por completo** la hoja maestra. De 124 ítems verificados: **69 cumplen (55,6 %)**, **26 cumplen parcialmente (21,0 %)** y **29 no cumplen (23,4 %)**. Se verificaron el esquema, las restricciones y los datos reales (solo lectura; el OLTP no se modificó).

## Qué hay en esta carpeta

| Archivo | Contenido |
|---|---|
| `01_Checklist_Cumplimiento.md` | Checklist de 124 ítems marcados ☑ / ◐ / ☐ con la evidencia de cada uno |
| `02_Comparacion_HojaMaestra_vs_OLTP.md` | Lo que dice la hoja maestra frente a lo implementado, ficha por ficha, instrumento por instrumento, KPI y rol |
| `03_Discrepancias_Pendientes_de_Decision.md` | 25 discrepancias con acción propuesta; espero tu decisión antes de tocar nada |
| `04_Evidencia_Datos.md` | Cifras de respaldo y fuentes de `Referencias/` consultadas |
| `Esquema_OLTP.md` | Esquema real extraído: 30 tablas, columnas, claves, FK y CHECK |
| `sql/verificaciones.sql` | Todas las consultas de la revisión, reejecutables |

## Lo que sí cumple

- FR02 (música) y el núcleo de FR03 (diario, respuesta positiva, latencia, hora de inicio de la música) y de FR08 (turno, cobertura, episodios).
- Los campos fuente de K1, K3, K5, K6 y K7; los granos de sesión, evaluación y turno; CMAI y CSDD cada 90 días; el periodo 2022–2024; el código de paciente anonimizado; los roles y permisos por ficha.

## Lo que más pesa (decisiones tuyas, detalle en el archivo 03)

1. **FR01:** no existen las preferencias e historia musical, base de la «música personalizada».
2. **FR04:** no existe el control semanal; K4 no tiene denominador fiable y la vigencia del paciente no coincide con la intervención real.
3. **MMSE** no se aplica cada 3 meses (intervalo medio 177 días), contra la regla 4.
4. **No previsto en la hoja maestra:** perfil genético APOE, 10 000 pacientes `SINTETICO_IA`, 36 centros (la hoja maestra dice uno).
5. **Datos uniformes:** 100 % `COMPLETA`, `VALIDO` y `OBSERVADO`, con experiencia positiva, respuesta observada y efecto positivo coincidiendo en las mismas filas.

Datamarts, medidas, dimensiones, ETL, reportes y visualización quedan fuera, como indicaste.
