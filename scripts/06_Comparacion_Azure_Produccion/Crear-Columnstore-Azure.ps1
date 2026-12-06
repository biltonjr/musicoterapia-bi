# Crea los índices columnstore de los 5 hechos en el datamart de Azure SQL (Azure_Columnstore.sql).
# No cambia columnas ni filas, y se puede ejecutar varias veces: omite los índices que ya existen.
# Pide la contraseña de Azure en pantalla; no la guarda.
#   .\Crear-Columnstore-Azure.ps1
#   .\Crear-Columnstore-Azure.ps1 -Usuario otro_usuario
param(
    [string]$Servidor = 'sql-bi-musica.database.windows.net',
    [string]$Usuario = 'davidl',
    [string]$Datamart = 'Datamart_Musicoterapia_Alzheimer'
)

$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'Azure_Columnstore.sql'
$salida = Join-Path $PSScriptRoot 'columnstore_azure.txt'

$segura = Read-Host "Contraseña de '$Usuario' en $Servidor" -AsSecureString
$env:SQLCMDPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura))
try {
    $argumentos = @('-S', $Servidor, '-U', $Usuario, '-N', '-l', '120', '-d', $Datamart,
                    '-i', $script, '-W', '-s', '|', '-b', '-t', '0')
    # Azure SQL serverless puede estar en pausa: la primera conexión la reanuda y tarda en responder.
    # Reintentar es seguro porque el script omite los índices que ya se crearon.
    for ($intento = 1; $intento -le 3; $intento++) {
        Write-Host "Creando índices columnstore en $Datamart (puede tardar varios minutos)..." -ForegroundColor Cyan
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

if ($LASTEXITCODE -ne 0) { throw "No se pudieron crear los índices en Azure. Revisa el mensaje anterior." }
$texto = ($lineas | Out-String) + ("Tiempo: {0:n0} s" -f ((Get-Date) - $inicio).TotalSeconds)
$texto | Set-Content -LiteralPath $salida -Encoding UTF8
Write-Host $texto
Write-Host "Listo. Resultado guardado en $salida" -ForegroundColor Green
