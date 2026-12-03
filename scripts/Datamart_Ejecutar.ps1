# Ejecuta los scripts del datamart en orden con sqlcmd.
#   .\Datamart_Ejecutar.ps1              -> migración (02 a 07b) sobre las tablas existentes; se puede repetir
#   .\Datamart_Ejecutar.ps1 -Redefinir   -> antes ejecuta 01 (BORRA y vuelve a crear las tablas del datamart)
#   .\Datamart_Ejecutar.ps1 -Verificar   -> al final ejecuta 08 (solo lectura)
param([switch]$Redefinir, [switch]$Verificar, [string]$Servidor = 'localhost')

$carpeta = $PSScriptRoot
$scripts = @()
if ($Redefinir) { $scripts += 'Datamart_01_Definicion.sql' }
$scripts += 'Datamart_02_Dimensiones.sql', 'Datamart_03_HechoSesiones.sql', 'Datamart_04_HechoAdherencia.sql',
            'Datamart_05_HechoEvaluacionCmaiCsdd.sql', 'Datamart_06_HechoEvaluacionCognitiva.sql',
            'Datamart_07_HechoAgitacionPorTurno.sql', 'Datamart_07b_HechosIndicadores.sql'
if ($Verificar) { $scripts += 'Datamart_08_Verificacion.sql' }

foreach ($s in $scripts) {
    Write-Host "==> $s" -ForegroundColor Cyan
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    sqlcmd -S $Servidor -E -C -b -f 65001 -W -s '|' -t 3600 -i (Join-Path $carpeta $s)
    if ($LASTEXITCODE -ne 0) { Write-Host "Falló $s (código $LASTEXITCODE)" -ForegroundColor Red; exit $LASTEXITCODE }
    Write-Host ("    {0:n0} s" -f $reloj.Elapsed.TotalSeconds)
}
