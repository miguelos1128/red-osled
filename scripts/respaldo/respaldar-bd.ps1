# Respalda una base de datos MySQL en un archivo .sql con fecha.
# Instrucciones de instalacion y restauracion: LEEME.md, en esta misma carpeta.
# Este archivo no lleva acentos a proposito: PowerShell 5.1 los lee mal sin BOM.
#
# Codigos de salida: 0 = todo bien, 1 = no hay respaldo, 2 = hay respaldo pero fallo la copia externa.

param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_]+$')]
    [string]$BaseDatos,

    [string]$Carpeta = 'C:\RespaldosBD',
    [string]$Credenciales = 'C:\RespaldosBD\mysql-respaldo.cnf',
    [string]$CopiaExterna = '',

    [ValidateRange(1, 3650)]
    [int]$DiasConservar = 30,

    [string]$CarpetaMySql = ''
)

$ErrorActionPreference = 'Stop'
$MinimoConservar = 7   # Nunca se borran los 7 mas recientes, aunque sean viejos

function Write-Registro([string]$Mensaje) {
    $linea = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Mensaje
    Write-Output $linea
    Add-Content -LiteralPath (Join-Path $Carpeta 'respaldo.log') -Value $linea -Encoding UTF8
}

function Get-MySqlDump {
    if ($CarpetaMySql) { return Join-Path $CarpetaMySql 'mysqldump.exe' }
    $encontrado = Get-ChildItem -Path 'C:\Program Files\MySQL\*\bin\mysqldump.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if ($encontrado) { return $encontrado.FullName }
    return ''
}

# Solo toca archivos con el nombre exacto que genera este script para esta base
function Remove-RespaldosViejos([string]$Ruta) {
    $patron = '^' + [regex]::Escape($BaseDatos) + '_\d{4}-\d{2}-\d{2}_\d{6}\.sql$'
    $limite = (Get-Date).AddDays(-$DiasConservar)
    Get-ChildItem -LiteralPath $Ruta -File |
        Where-Object { $_.Name -match $patron } |
        Sort-Object Name -Descending |
        Select-Object -Skip $MinimoConservar |
        Where-Object { $_.LastWriteTime -lt $limite } |
        ForEach-Object {
            Remove-Item -LiteralPath $_.FullName -Force
            Write-Registro "Borrado por antiguedad: $($_.FullName)"
        }
}

if (-not (Test-Path -LiteralPath $Carpeta)) {
    New-Item -ItemType Directory -Path $Carpeta -Force | Out-Null
}

$temporal = ''
try {
    $mysqldump = Get-MySqlDump
    if (-not $mysqldump -or -not (Test-Path -LiteralPath $mysqldump)) { throw 'No se encontro mysqldump.exe. Indica su carpeta con -CarpetaMySql.' }
    if (-not (Test-Path -LiteralPath $Credenciales)) { throw "No existe el archivo de credenciales: $Credenciales" }

    $nombre = '{0}_{1}.sql' -f $BaseDatos, (Get-Date -Format 'yyyy-MM-dd_HHmmss')
    $destino = Join-Path $Carpeta $nombre
    $temporal = "$destino.tmp"

    # --defaults-extra-file debe ir primero. --single-transaction no detiene el sistema.
    $argumentos = @(
        "--defaults-extra-file=$Credenciales",
        '--single-transaction', '--routines', '--triggers', '--events',
        '--no-tablespaces', '--set-gtid-purged=OFF', '--default-character-set=utf8mb4',
        "--result-file=$temporal", $BaseDatos
    )
    # En PowerShell 5.1 un aviso de mysqldump no debe tratarse como error: decide el codigo de salida
    $ErrorActionPreference = 'Continue'
    $mensajes = & $mysqldump @argumentos 2>&1 | ForEach-Object { "$_" }
    $codigo = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($codigo -ne 0) { throw "mysqldump fallo (codigo $codigo): $($mensajes -join ' ')" }

    # Un respaldo cortado no tiene la linea final
    $final = Get-Content -LiteralPath $temporal -Tail 3 -Encoding UTF8
    if (-not ($final -match '^-- Dump completed')) { throw 'El respaldo quedo incompleto.' }
    $tablas = @(Select-String -LiteralPath $temporal -Pattern '^CREATE TABLE ').Count
    if ($tablas -eq 0) { throw 'El respaldo no contiene ninguna tabla.' }

    Move-Item -LiteralPath $temporal -Destination $destino
    $kb = [math]::Round((Get-Item -LiteralPath $destino).Length / 1KB)
    Write-Registro "OK: $destino ($tablas tablas, $kb KB)"
}
catch {
    if ($temporal -and (Test-Path -LiteralPath $temporal)) { Remove-Item -LiteralPath $temporal -Force }
    Write-Registro "ERROR: $($_.Exception.Message)"
    exit 1
}

# Desde aqui ya hay un respaldo bueno; solo entonces se borran los viejos
$salida = 0
try { Remove-RespaldosViejos $Carpeta }
catch { Write-Registro "AVISO: no se pudieron borrar respaldos viejos: $($_.Exception.Message)" }

if ($CopiaExterna) {
    try {
        if (-not (Test-Path -LiteralPath $CopiaExterna)) { throw "No existe la carpeta $CopiaExterna (USB desconectada?)" }
        $copia = Join-Path $CopiaExterna $nombre
        Copy-Item -LiteralPath $destino -Destination $copia
        if ((Get-FileHash -LiteralPath $destino).Hash -ne (Get-FileHash -LiteralPath $copia).Hash) { throw 'La copia no es identica al original.' }
        Write-Registro "OK: copia externa en $copia"
        Remove-RespaldosViejos $CopiaExterna
    }
    catch {
        Write-Registro "ERROR en la copia externa: $($_.Exception.Message)"
        $salida = 2
    }
}
exit $salida
