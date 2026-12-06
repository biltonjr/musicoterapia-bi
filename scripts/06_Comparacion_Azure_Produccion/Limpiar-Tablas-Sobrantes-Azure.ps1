# Borra de la OLTP de Azure las tablas Dim*/Hecho* que quedaron vacías de una configuración anterior.
# Solo borra una tabla si existe, tiene 0 filas y ninguna clave foránea la referencia.
# Con -IncluirComposicion también borra HechoComposicionExperiencia del datamart de Azure (hecho obsoleto que la app no usa).
#   .\Limpiar-Tablas-Sobrantes-Azure.ps1                 -> solo muestra qué borraría; no cambia nada
#   .\Limpiar-Tablas-Sobrantes-Azure.ps1 -Aplicar        -> borra las tablas vacías de la OLTP
#   .\Limpiar-Tablas-Sobrantes-Azure.ps1 -Aplicar -IncluirComposicion
param(
    [string]$Servidor = 'sql-bi-musica.database.windows.net',
    [string]$Usuario = 'davidl',
    [string]$Oltp = 'BD_Musicoterapia_Alzheimer',
    [string]$Datamart = 'Datamart_Musicoterapia_Alzheimer',
    [switch]$Aplicar,
    [switch]$IncluirComposicion
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$tablasOltp = 'DimCuidador', 'DimIntervencion', 'DimMusica', 'DimPaciente', 'DimTiempo', 'DimTurno',
              'HechoAdherencia', 'HechoAgitacionPorTurno', 'HechoEvaluacionCmaiCsdd', 'HechoEvaluacionCognitiva', 'HechoSesiones'

function New-Sql([string[]]$tablas, [bool]$exigirVacia, [bool]$borrar) {
    $lista = ($tablas | ForEach-Object { "(N'$_')" }) -join ','
    @"
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @t TABLE (nombre sysname);
INSERT @t VALUES $lista;
DECLARE @r TABLE (nombre sysname, filas bigint NULL, referencias int NULL, accion nvarchar(40));
INSERT @r
SELECT t.nombre,
       (SELECT SUM(p.rows) FROM sys.partitions p WHERE p.object_id = OBJECT_ID(N'dbo.' + t.nombre) AND p.index_id IN (0, 1)),
       -- Referencias desde tablas que no están en la lista (esas impiden borrar)
       (SELECT COUNT(*) FROM sys.foreign_keys f WHERE f.referenced_object_id = OBJECT_ID(N'dbo.' + t.nombre)
                                                AND f.parent_object_id <> f.referenced_object_id
                                                AND OBJECT_NAME(f.parent_object_id) NOT IN (SELECT nombre FROM @t)),
       NULL
FROM @t t;
UPDATE @r SET accion = CASE
    WHEN OBJECT_ID(N'dbo.' + nombre, N'U') IS NULL THEN N'no existe'
    WHEN referencias > 0 THEN N'se conserva: tiene referencias'
    WHEN $([int]$exigirVacia) = 1 AND filas > 0 THEN N'se conserva: tiene filas'
    ELSE N'$(if ($borrar) { 'borrada' } else { 'se borraría' })' END;
-- Una tabla de la lista que se conserva mantiene también las tablas que referencia (por ejemplo, sus dimensiones)
WHILE @@ROWCOUNT > 0
    UPDATE r SET accion = N'se conserva: tiene referencias'
    FROM @r r
    WHERE r.accion IN (N'borrada', N'se borraría')
      AND EXISTS (SELECT 1 FROM sys.foreign_keys f JOIN @r k ON k.nombre = OBJECT_NAME(f.parent_object_id)
                  WHERE f.referenced_object_id = OBJECT_ID(N'dbo.' + r.nombre)
                    AND f.parent_object_id <> f.referenced_object_id
                    AND k.accion LIKE N'se conserva%');
$(if ($borrar) { @"
BEGIN TRANSACTION;
DECLARE @n sysname, @sql nvarchar(400);
-- Borra en orden de dependencias: cada vez, una tabla que ninguna otra tabla existente referencia
WHILE 1 = 1 BEGIN
    SET @n = NULL;
    SELECT TOP (1) @n = r.nombre FROM @r r
    WHERE r.accion = N'borrada' AND OBJECT_ID(N'dbo.' + r.nombre, N'U') IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM sys.foreign_keys f
                      WHERE f.referenced_object_id = OBJECT_ID(N'dbo.' + r.nombre)
                        AND f.parent_object_id <> f.referenced_object_id)
    ORDER BY r.nombre;
    IF @n IS NULL BREAK;
    SET @sql = N'DROP TABLE dbo.' + QUOTENAME(@n);
    EXEC sys.sp_executesql @sql;
END
IF EXISTS (SELECT 1 FROM @r WHERE accion = N'borrada' AND OBJECT_ID(N'dbo.' + nombre, N'U') IS NOT NULL)
    THROW 50000, N'No se pudieron borrar todas las tablas por sus dependencias; no se borró ninguna.', 1;
COMMIT;
"@ })
SELECT DB_NAME() AS base, nombre, ISNULL(CAST(filas AS varchar(20)), '-') AS filas, accion FROM @r ORDER BY nombre;
"@
}

function Invoke-Azure([string]$base, [string]$sql) {
    $archivo = New-TemporaryFile
    try {
        Set-Content -Path $archivo -Value $sql -Encoding UTF8
        # Azure SQL serverless puede estar en pausa: la primera conexión la reanuda y tarda en responder.
        for ($intento = 1; $intento -le 3; $intento++) {
            sqlcmd -S $Servidor -U $Usuario -N -l 120 -d $base -b -W -s '|' -f 65001 -i $archivo
            if ($LASTEXITCODE -eq 0) { return }
            Write-Host "Azure no respondió (intento $intento de 3); reintentando en 30 s..." -ForegroundColor Yellow
            Start-Sleep -Seconds 30
        }
        throw "Falló la consulta en $base. Si el error dice 'Login failed', revisa la contraseña."
    } finally { Remove-Item $archivo -ErrorAction SilentlyContinue }
}

$segura = Read-Host "Contraseña de '$Usuario' en $Servidor" -AsSecureString
$env:SQLCMDPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura))
try {
    if (-not $Aplicar) { Write-Host 'Modo revisión: no se borra nada. Usa -Aplicar para borrar.' -ForegroundColor Cyan }
    Invoke-Azure $Oltp (New-Sql $tablasOltp $true $Aplicar.IsPresent)
    if ($IncluirComposicion) {
        Invoke-Azure $Datamart (New-Sql @('HechoComposicionExperiencia') $false $Aplicar.IsPresent)
    }
} finally {
    Remove-Item Env:SQLCMDPASSWORD -ErrorAction SilentlyContinue
}
