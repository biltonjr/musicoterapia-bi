# Ejecuta los scripts del datamart en orden con sqlcmd.
#   .\Datamart_Ejecutar.ps1              -> carga 02 a 07c sobre las tablas existentes; se puede repetir
#   .\Datamart_Ejecutar.ps1 -Redefinir   -> antes ejecuta 01 (BORRA y vuelve a crear las tablas del datamart)
#   .\Datamart_Ejecutar.ps1 -Verificar   -> al final ejecuta 08 (solo lectura)
param([switch]$Redefinir, [switch]$Verificar, [string]$Servidor = 'localhost')

$raiz = Split-Path $PSScriptRoot -Parent
$etl = '03_Datamart_ETL_Dimensiones_y_Hechos'
$scripts = @()
if ($Redefinir) { $scripts += '02_Datamart_Estructura\Datamart_01_Definicion.sql' }
$scripts += "$etl\Datamart_02_Dimensiones.sql", "$etl\Datamart_03_HechoSesiones.sql", "$etl\Datamart_04_HechoAdherencia.sql",
            "$etl\Datamart_05_HechoEvaluacionCmaiCsdd.sql", "$etl\Datamart_06_HechoEvaluacionCognitiva.sql",
            "$etl\Datamart_07_HechoAgitacionPorTurno.sql", "$etl\Datamart_07b_HechosIndicadores.sql",
            "$etl\Datamart_07c_LimpiarDimensiones.sql"
if ($Verificar) { $scripts += '04_Datamart_Verificacion\Datamart_08_Verificacion.sql' }

foreach ($s in $scripts) {
    Write-Host "==> $s" -ForegroundColor Cyan
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    sqlcmd -S $Servidor -E -C -b -f 65001 -W -s '|' -t 3600 -i (Join-Path $raiz $s)
    if ($LASTEXITCODE -ne 0) { Write-Host "Falló $s (código $LASTEXITCODE)" -ForegroundColor Red; exit $LASTEXITCODE }
    Write-Host ("    {0:n0} s" -f $reloj.Elapsed.TotalSeconds)
}
