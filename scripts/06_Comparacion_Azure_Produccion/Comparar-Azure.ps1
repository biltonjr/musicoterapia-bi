# Compara los KPI y conteos del Datamart y del OLTP local con los de Azure SQL.
# Pide la contraseña de Azure en pantalla; no la guarda.
#   .\Comparar-Azure.ps1
#   .\Comparar-Azure.ps1 -Usuario otro_usuario
param(
    [string]$Servidor = 'sql-bi-musica.database.windows.net',
    [string]$Usuario = 'davidl',
    [string]$Oltp = 'BD_Musicoterapia_Alzheimer',
    [string]$Datamart = 'Datamart_Musicoterapia_Alzheimer',
    [switch]$SoloOltp
)

$ErrorActionPreference = 'Stop'
$carpeta = $PSScriptRoot
$salida = Join-Path $carpeta 'comparacion_azure.txt'

function Invoke-Consulta([string]$base, [string]$archivo, [bool]$azure) {
    $argumentos = @('-d', $base, '-i', (Join-Path $carpeta $archivo), '-h', '-1', '-W', '-s', '|', '-b', '-t', '600')
    if ($azure) { $argumentos = @('-S', $Servidor, '-U', $Usuario, '-N', '-l', '120') + $argumentos }
    else { $argumentos = @('-S', 'localhost', '-E', '-C') + $argumentos }
    # Azure SQL serverless puede estar en pausa: la primera conexión la reanuda y tarda en responder.
    for ($intento = 1; $intento -le 3; $intento++) {
        $lineas = sqlcmd @argumentos
        if ($LASTEXITCODE -eq 0 -or -not $azure) { break }
        Write-Host "Azure aún no responde (intento $intento de 3); reintentando en 30 s..." -ForegroundColor Yellow
        Start-Sleep -Seconds 30
    }
    if ($LASTEXITCODE -ne 0) { throw "Falló la consulta $archivo en $base ($(if ($azure) {'Azure'} else {'local'}))." }
    $tabla = @{}
    foreach ($l in $lineas) {
        $c = $l -split '\|'
        if ($c.Count -eq 3) { $tabla["$($c[0])|$($c[1])"] = [decimal]$c[2] }
    }
    $tabla
}

$segura = Read-Host "Contraseña de '$Usuario' en $Servidor" -AsSecureString
$env:SQLCMDPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura))
try {
    $pares = @(, @($Oltp, 'Comparar_Conteo_Oltp.sql'))
    if (-not $SoloOltp) { $pares += , @($Datamart, 'Comparar_KPI_Datamart.sql') }
    $resultado = foreach ($par in $pares) {
        Write-Host "Consultando $($par[0])..." -ForegroundColor Cyan
        $local = Invoke-Consulta $par[0] $par[1] $false
        $azure = Invoke-Consulta $par[0] $par[1] $true
        foreach ($clave in ($local.Keys + $azure.Keys | Sort-Object -Unique)) {
            $tipo, $nombre = $clave -split '\|', 2
            $l = $local[$clave]; $a = $azure[$clave]
            $tolerancia = if ($tipo -eq 'KPI') { 0.0005 } else { 0 }
            [pscustomobject]@{
                Base     = $par[0]
                Tipo     = $tipo
                Nombre   = $nombre
                Local    = $l
                Azure    = $a
                Coincide = if ($null -eq $l -or $null -eq $a) { 'FALTA' }
                           elseif ([math]::Abs($l - $a) -le $tolerancia) { 'Sí' } else { 'NO' }
            }
        }
    }
}
finally {
    Remove-Item Env:\SQLCMDPASSWORD -ErrorAction SilentlyContinue
}

$texto = $resultado | Format-Table -AutoSize | Out-String -Width 200
$texto | Set-Content -LiteralPath $salida -Encoding UTF8
Write-Host $texto
$distintos = @($resultado | Where-Object Coincide -ne 'Sí').Count
Write-Host ("Diferencias: {0}. Resultado guardado en {1}" -f $distintos, $salida) -ForegroundColor $(if ($distintos) { 'Yellow' } else { 'Green' })
