/* D-25 · Columnas de trazabilidad (2026-11-26)
   Agrega fecha_registro, fecha_modificacion y ficha_origen a la fila principal de cada ficha.
   - fecha_registro: fecha y hora de captura. Las filas existentes reciben la fecha de esta carga (2026-11-26),
     no la de captura original, que el OLTP no guardaba.
   - fecha_modificacion: NULL hasta que alguien modifica la fila (la aplicacion debe actualizarla).
   - ficha_origen: FR01, FR02, FR03, FR05, FR06, FR07 o FR08 (FR04 es un resumen calculado, no guarda filas).
   Ejecutar con: sqlcmd -S localhost -E -C -d BD_Musicoterapia_Alzheimer -b -i <este archivo> */
SET NOCOUNT ON; SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @t TABLE (tabla sysname, ficha nvarchar(10));
INSERT @t VALUES (N'paciente', N'FR01'), (N'visita_clinica', N'FR01'),
                 (N'sesion_musical', N'FR03'), (N'participacion_sesion', N'FR03'), (N'observacion_paciente', N'FR03'),
                 (N'exposicion_musical', N'FR02'), (N'resultado_evaluacion', N'FR07'), (N'agitacion_turno', N'FR08');

DECLARE @tabla sysname, @ficha nvarchar(10), @sql nvarchar(max);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT tabla, ficha FROM @t;
OPEN c; FETCH NEXT FROM c INTO @tabla, @ficha;
WHILE @@FETCH_STATUS = 0
BEGIN
  IF COL_LENGTH(N'dbo.' + @tabla, N'fecha_registro') IS NOT NULL
    RAISERROR('La tabla %s ya tiene las columnas de trazabilidad.', 16, 1, @tabla);
  SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@tabla)
    + N' ADD fecha_registro datetime2 NOT NULL CONSTRAINT ' + QUOTENAME(N'DF_' + @tabla + N'_fecha_registro') + N' DEFAULT SYSDATETIME(),'
    + N' fecha_modificacion datetime2 NULL,'
    + N' ficha_origen nvarchar(10) NOT NULL CONSTRAINT ' + QUOTENAME(N'DF_' + @tabla + N'_ficha_origen') + N' DEFAULT N''' + @ficha + N''';';
  EXEC (@sql);
  FETCH NEXT FROM c INTO @tabla, @ficha;
END
CLOSE c; DEALLOCATE c;

-- La ficha de cada resultado depende del instrumento
EXEC (N'UPDATE r SET ficha_origen = CASE i.codigo_instrumento WHEN N''CMAI'' THEN N''FR05'' WHEN N''CSDD'' THEN N''FR06'' ELSE N''FR07'' END FROM dbo.resultado_evaluacion r JOIN dbo.instrumento_evaluacion i ON i.id_instrumento_evaluacion = r.id_instrumento_evaluacion;');

-- Restriccion de valores (se agrega en una segunda pasada porque las columnas deben existir al compilar el CHECK)
DECLARE @tabla2 sysname, @sql2 nvarchar(max);
DECLARE c2 CURSOR LOCAL FAST_FORWARD FOR SELECT tabla FROM @t;
OPEN c2; FETCH NEXT FROM c2 INTO @tabla2;
WHILE @@FETCH_STATUS = 0
BEGIN
  SET @sql2 = N'ALTER TABLE dbo.' + QUOTENAME(@tabla2) + N' ADD CONSTRAINT ' + QUOTENAME(N'CHK_' + @tabla2 + N'_ficha_origen')
    + N' CHECK (ficha_origen IN (N''FR01'', N''FR02'', N''FR03'', N''FR05'', N''FR06'', N''FR07'', N''FR08''));';
  EXEC (@sql2);
  FETCH NEXT FROM c2 INTO @tabla2;
END
CLOSE c2; DEALLOCATE c2;

COMMIT;
PRINT 'D-25 aplicado.';
