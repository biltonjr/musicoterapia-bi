# Comprueba si el datamart de Azure SQL usa los índices columnstore (Validar_Columnstore_Azure.sql).
# Ejecuta las 5 consultas del tablero (escenario HIBRIDO, pacientes elegibles, 2022-2024) y muestra
# su tiempo, cuántas veces se leyó cada índice NCCI_ y si los planes usan el índice en modo por lotes.
# Solo lee: no cambia datos ni índices. Pide la contraseña de Azure en pantalla; no la guarda.
#   .\Validar-Columnstore-Azure.ps1
#   .\Validar-Columnstore-Azure.ps1 -Usuario otro_usuario
param(
    [string]$Servidor = 'sql-bi-musica.database.windows.net',
    [string]$Usuario = 'davidl',
    [string]$Datamart = 'Datamart_Musicoterapia_Alzheimer'
)

$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'Validar_Columnstore_Azure.sql'
$salida = Join-Path $PSScriptRoot 'validacion_columnstore_azure.txt'

$segura = Read-Host "Contraseña de '$Usuario' en $Servidor" -AsSecureString
$env:SQLCMDPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura))
try {
    $argumentos = @('-S', $Servidor, '-U', $Usuario, '-N', '-l', '120', '-d', $Datamart,
                    '-i', $script, '-W', '-s', '|', '-b', '-t', '0', '-f', '65001')
    # Azure SQL serverless puede estar en pausa: la primera conexión la reanuda y tarda en responder.
    for ($intento = 1; $intento -le 3; $intento++) {
        Write-Host "Validando índices columnstore en $Datamart..." -ForegroundColor Cyan
        $inicio = Get-Date
        $lineas = sqlcmd @argumentos
        if ($LASTEXITCODE -eq 0) { break }
        $lineas | Write-Host
        if ($intento -lt 3) {
            Write-Host "Azure no respondió o falló (intento $intento de 3); reintentando en 30 s..." -ForegroundColor Yellow
            Start-Sleep -Seconds 30
        }
    }
}
finally {
    Remove-Item Env:\SQLCMDPASSWORD -ErrorAction SilentlyContinue
}

if ($LASTEXITCODE -ne 0) { throw "No se pudo validar Azure. Revisa el mensaje anterior." }
$texto = ($lineas | Out-String) + ("Tiempo: {0:n0} s" -f ((Get-Date) - $inicio).TotalSeconds)
$texto | Set-Content -LiteralPath $salida -Encoding UTF8
# En pantalla, solo el resumen (desde los tiempos); el archivo guarda también los resultados de cada consulta.
$desde = [array]::IndexOf([string[]]$lineas, 'consulta|segundos')
if ($desde -ge 0) { $lineas[$desde..($lineas.Count - 1)] | Write-Host } else { $lineas | Write-Host }
Write-Host ("Tiempo: {0:n0} s" -f ((Get-Date) - $inicio).TotalSeconds)
Write-Host "Listo. Resultado completo en $salida" -ForegroundColor Green
