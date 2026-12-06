# Inicializa o refresca el Datamart docente en la instancia local.
[CmdletBinding()]
param([switch]$Inicializar, [string]$Servidor = 'localhost\SQLEXPRESS')

$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$directorio = Join-Path $raiz '03_Datamart_ETL_Dimensiones_y_Hechos'
$archivos = @(
    'Datamart_02_Dimensiones.sql'
    'Datamart_03_HechoSesiones.sql'
    'Datamart_04_HechoAdherencia.sql'
    'Datamart_05_HechoEvaluacionCmaiCsdd.sql'
    'Datamart_06_HechoEvaluacionCognitiva.sql'
    'Datamart_07_HechoAgitacionPorTurno.sql'
    'Datamart_07b_HechosIndicadores.sql'
    'Datamart_07c_LimpiarDimensiones.sql'
)
$rutas = foreach ($archivo in $archivos) {
    (Get-Item -LiteralPath (Join-Path $directorio $archivo)).FullName
}

$medir = @'
INSERT #indicadores (fase, kpi, valor)
SELECT @fase, kpi, valor FROM dbo.v_ver_kpiDatamartFilas;

INSERT #filas (fase, tabla, filas)
SELECT @fase, t.name, SUM(p.row_count)
FROM sys.tables AS t
JOIN sys.dm_db_partition_stats AS p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name;
'@

$comando = @(
    ':ON ERROR EXIT'
    'SET NOCOUNT ON;'
    'DECLARE @bloqueo int;'
    "EXEC @bloqueo = sys.sp_getapplock @Resource=N'Musicoterapia Datamart docente',"
    "    @LockMode=N'Exclusive', @LockOwner=N'Session', @LockTimeout=0;"
    "IF @bloqueo < 0 THROW 50002, N'Ya hay una carga docente activa.', 1;"
    "IF OBJECT_ID(N'BD_Musicoterapia_Alzheimer.dbo.paciente') IS NULL"
    "    THROW 50001, N'El OLTP local no está preparado.', 1;"
    'GO'
)
if ($Inicializar) {
    $definicion = (Get-Item -LiteralPath (Join-Path $raiz '02_Datamart_Estructura\Datamart_01_Definicion.sql')).FullName
    $comando += @(
        "IF DB_ID(N'Datamart_Musicoterapia_Alzheimer') IS NOT NULL"
        "    EXEC(N'IF EXISTS (SELECT 1 FROM Datamart_Musicoterapia_Alzheimer.sys.tables)" +
        " THROW 50003, N''El Datamart ya tiene tablas. Ejecute el refresco sin -Inicializar.'', 1;');"
        'GO'
        (':r "{0}"' -f $definicion)
        'GO'
    )
}
$comando += @(
    'USE [Datamart_Musicoterapia_Alzheimer];'
    'GO'
    'SET XACT_ABORT ON;'
    'CREATE TABLE #indicadores (fase tinyint, kpi char(2), valor decimal(20,6));'
    'CREATE TABLE #filas (fase tinyint, tabla sysname, filas bigint);'
    "PRINT N'Midiendo el Datamart antes del refresco';"
    "IF OBJECT_ID(N'dbo.v_ver_kpiDatamartFilas') IS NOT NULL"
    'BEGIN'
    ($medir -replace '@fase', '1')
    'END'
    'GO'
    'BEGIN TRANSACTION;'
    'GO'
)
foreach ($ruta in $rutas) {
    $comando += @(
        "PRINT N'==> $(Split-Path -Leaf $ruta)';"
        'GO'
        (':r "{0}"' -f $ruta)
        'GO'
    )
}
$comando += @(
    'COMMIT TRANSACTION;'
    "PRINT N'Carga docente confirmada. Verificando';"
    'GO'
    (':r "{0}"' -f (Get-Item -LiteralPath (Join-Path $raiz '04_Datamart_Verificacion\Datamart_08_Verificacion.sql')).FullName)
    'GO'
    'USE [Datamart_Musicoterapia_Alzheimer];'
    ($medir -replace '@fase', '2')
    @'
PRINT N'--- Antes y después del refresco';
SELECT d.kpi, antes = a.valor, despues = d.valor, cambio = d.valor - a.valor
FROM #indicadores AS d
LEFT JOIN #indicadores AS a ON a.kpi = d.kpi AND a.fase = 1
WHERE d.fase = 2 ORDER BY d.kpi;

SELECT d.tabla, antes = a.filas, despues = d.filas, cambio = d.filas - a.filas
FROM #filas AS d
LEFT JOIN #filas AS a ON a.tabla = d.tabla AND a.fase = 1
WHERE d.fase = 2 ORDER BY d.tabla;
'@
    'GO'
)

$temporal = [IO.Path]::GetTempFileName()
try {
    [IO.File]::WriteAllLines($temporal, $comando, [Text.UTF8Encoding]::new($false))
    sqlcmd -S $Servidor -d 'master' -E -C -b -X1 -x -f 65001 -W -s '|' -t 3600 -i $temporal
    if ($LASTEXITCODE -ne 0) { throw "sqlcmd terminó con código $LASTEXITCODE." }
}
finally {
    Remove-Item -LiteralPath $temporal
}
