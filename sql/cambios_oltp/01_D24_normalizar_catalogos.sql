/* D-24 · Normalizar catalogos (2026-11-26)
   - Une los generos duplicados en etiqueta_musical (CHILDREN'S x3, CHANSON x2, NATURE x2)
     y separa el compuesto 'INSTRUMENTAL,NEW AGE' en sus dos generos.
   - Quita los 4 pares duplicados de lista_reproduccion_cancion (lista 32) y renumera el orden.
   No toca las exposiciones fuera de lista (musica a peticion): se documenta en la hoja maestra.
   Ejecutar con: sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -i <este archivo> */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;

-- 1) Verificar que los ids corresponden a los nombres esperados
CREATE TABLE #esperado (id bigint, patron nvarchar(100));
INSERT #esperado VALUES (12, N'CHILDREN`S'), (13, N'CHILDREN''S'), (17, N'CHILDREN''S MUSIC'),
  (34, N'CHANSON'), (28, N'CHANSON FRAN%AISE'), (10, N'NATURE'), (49, N'NATURE SOUNDS'),
  (51, N'INSTRUMENTAL,NEW AGE'), (50, N'INSTRUMENTAL'), (9, N'NEW AGE');
IF (SELECT COUNT(*) FROM #esperado e JOIN etiqueta_musical m ON m.id_etiqueta_musical = e.id AND m.nombre_etiqueta LIKE e.patron) <> 10
BEGIN RAISERROR('Los ids de etiqueta_musical no coinciden con lo esperado; se cancela.', 16, 1); END;

-- 2) Mapa antiguo -> canonico
CREATE TABLE #map (old_id bigint, new_id bigint);
INSERT #map VALUES (12,17),(13,17),(34,28),(10,49),(51,50),(51,9);

DECLARE @a int, @b int; SELECT @a = COUNT(*) FROM etiqueta_musical; SELECT @b = COUNT(*) FROM cancion_etiqueta;
PRINT 'Antes: etiquetas = ' + CAST(@a AS varchar(10)) + ', vinculos cancion_etiqueta = ' + CAST(@b AS varchar(10));

INSERT cancion_etiqueta (id_cancion, id_etiqueta_musical)
SELECT DISTINCT ce.id_cancion, m.new_id
FROM cancion_etiqueta ce JOIN #map m ON m.old_id = ce.id_etiqueta_musical
WHERE NOT EXISTS (SELECT 1 FROM cancion_etiqueta x WHERE x.id_cancion = ce.id_cancion AND x.id_etiqueta_musical = m.new_id);

DELETE FROM cancion_etiqueta WHERE id_etiqueta_musical IN (SELECT DISTINCT old_id FROM #map);
DELETE FROM etiqueta_musical WHERE id_etiqueta_musical IN (SELECT DISTINCT old_id FROM #map);

SELECT @a = COUNT(*) FROM etiqueta_musical; SELECT @b = COUNT(*) FROM cancion_etiqueta;
PRINT 'Despues: etiquetas = ' + CAST(@a AS varchar(10)) + ', vinculos cancion_etiqueta = ' + CAST(@b AS varchar(10));

-- 3) Duplicados en lista_reproduccion_cancion: dejar la primera aparicion y renumerar
;WITH d AS (
  SELECT id_lista_reproduccion_cancion,
         ROW_NUMBER() OVER (PARTITION BY id_lista_reproduccion, id_cancion ORDER BY orden_cancion_en_lista) rn
  FROM lista_reproduccion_cancion)
DELETE FROM lista_reproduccion_cancion WHERE id_lista_reproduccion_cancion IN (SELECT id_lista_reproduccion_cancion FROM d WHERE rn > 1);
PRINT 'Filas eliminadas en lista_reproduccion_cancion: ' + CAST(@@ROWCOUNT AS varchar(10));

UPDATE lista_reproduccion_cancion SET orden_cancion_en_lista = orden_cancion_en_lista + 10000;
;WITH n AS (
  SELECT id_lista_reproduccion_cancion, ROW_NUMBER() OVER (PARTITION BY id_lista_reproduccion ORDER BY orden_cancion_en_lista) rn
  FROM lista_reproduccion_cancion)
UPDATE l SET orden_cancion_en_lista = n.rn
FROM lista_reproduccion_cancion l JOIN n ON n.id_lista_reproduccion_cancion = l.id_lista_reproduccion_cancion;

-- 4) Comprobaciones
IF EXISTS (SELECT 1 FROM lista_reproduccion_cancion GROUP BY id_lista_reproduccion, id_cancion HAVING COUNT(*) > 1)
  RAISERROR('Quedan canciones repetidas en una lista.', 16, 1);
IF EXISTS (SELECT 1 FROM (SELECT id_lista_reproduccion, MAX(orden_cancion_en_lista) mx, COUNT(*) n FROM lista_reproduccion_cancion GROUP BY id_lista_reproduccion) z WHERE mx <> n)
  RAISERROR('El orden de alguna lista no es contiguo.', 16, 1);

COMMIT;
PRINT 'D-24 aplicado.';
