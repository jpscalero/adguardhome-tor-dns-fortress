#Requires -Version 5.1
<#
.SYNOPSIS
    Integra Snort IDS de forma opcional en la Fortaleza DNS.

.DESCRIPTION
    Snort no viene con la fortaleza: es un extra. Este script comprueba si ya
    esta instalado y, si lo esta, aplica las reglas y los filtros del paquete
    (extras\snort) con el instalador corregido.

    Funciona en los dos layouts:
      - Repositorio: scripts\instalar-snort-opcional.ps1 -> scripts\setup-snort.ps1
      - Desplegado: C:\AdGuardHome\instalar-snort-opcional.ps1 ->
        C:\AdGuardHome\setup-snort.ps1 (copiado por install_fortress.ps1)

    Si no esta instalado, no descarga nada: muestra la pagina oficial y los
    pasos. Asi la instalacion principal nunca falla por Snort.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\instalar-snort-opcional.ps1
#>

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'TargetDir se usa dentro de Resolve-TargetDir (ambito dinamico); falso positivo de PSSA en PS 5.1.')]
[CmdletBinding()]
param(
    [string]$SnortDir = 'C:\Snort',
    [string]$TargetDir = ''
)

$ErrorActionPreference = 'Stop'
$scriptDir = $PSScriptRoot
$repoRoot = Split-Path -Parent $scriptDir

function Write-Step { param([string]$Message) Write-Host ('[*] ' + $Message) -ForegroundColor Cyan }
function Write-Ok { param([string]$Message) Write-Host ('  -> ' + $Message) -ForegroundColor Green }
function Write-Warn2 { param([string]$Message) Write-Host ('  -> AVISO: ' + $Message) -ForegroundColor Yellow }

function Resolve-SetupScript {
    $candidates = @(
        (Join-Path $scriptDir 'setup-snort.ps1'),
        (Join-Path $repoRoot 'scripts\setup-snort.ps1'),
        (Join-Path $scriptDir 'scripts\setup-snort.ps1')
    ) | Select-Object -Unique
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    return ''
}

function Resolve-TargetDir {
    if ($TargetDir) { return $TargetDir }
    if (Test-Path -LiteralPath (Join-Path $scriptDir 'AdGuardHome.yaml')) { return $scriptDir }
    if ($env:FORTRESS_DIR) { return $env:FORTRESS_DIR }
    return 'C:\AdGuardHome'
}

$snortExe = Join-Path $SnortDir 'bin\snort.exe'
$servicio = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue

if (-not (Test-Path -LiteralPath $snortExe)) {
    Write-Step 'Snort no esta instalado. Es opcional; el DNS funciona igual.'
    Write-Host ''
    Write-Host 'Si lo quieres, en este orden:'
    Write-Host '  1. Descarga Snort 2.9.20 para Windows 64 bits:'
    Write-Host '     https://www.snort.org/downloads'
    Write-Host '  2. Instala Npcap (marca "WinPcap API-compatible mode").'
    Write-Host '  3. Instala Snort en C:\Snort.'
    Write-Host '  4. Vuelve a ejecutar INSTALAR-TODO.cmd y responde "s" a Snort.'
    Write-Host ''
    exit 0
}

if (-not $servicio) {
    Write-Warn2 'Snort esta instalado pero el servicio SnortIDS no existe todavia.'
    Write-Warn2 'Se ejecutara setup-snort.ps1 para registrarlo (necesita NSSM y Npcap).'
}

$setup = Resolve-SetupScript
if (-not $setup) {
    Write-Warn2 ('No se encontro setup-snort.ps1 en {0}, {1}\scripts ni {2}' -f $scriptDir, $repoRoot, $scriptDir)
    exit 1
}

$effectiveTarget = Resolve-TargetDir
Write-Step ('Aplicando reglas y filtros de Snort (setup: {0}; target: {1})...' -f $setup, $effectiveTarget)
$setupArgs = @(
    '-NoProfile',
    '-ExecutionPolicy', 'Bypass',
    '-File', $setup,
    '-TargetDir', $effectiveTarget,
    '-SnortDir', $SnortDir
)
$rc = 1
try {
    & powershell.exe @setupArgs
    $rc = $LASTEXITCODE
} catch {
    Write-Warn2 ('No se pudo ejecutar setup-snort.ps1: ' + $_.Exception.Message)
    exit 1
}
if ($rc -ne 0) {
    Write-Warn2 ('El instalador de Snort devolvio codigo {0}. Revisa C:\Snort\log\setup-snort-integration.log' -f $rc)
    exit $rc
}

# Un codigo 0 del setup no basta: el servicio debe existir y estar en ejecucion.
$svc = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
if (-not $svc) {
    Write-Warn2 'setup-snort.ps1 devolvio 0 pero el servicio SnortIDS no existe; integracion NO satisfactoria.'
    exit 1
}
if ($svc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running) {
    try {
        Start-Service -Name 'SnortIDS' -ErrorAction Stop
        (Get-Service -Name 'SnortIDS').WaitForStatus('Running', [TimeSpan]::FromSeconds(15))
    } catch {
        Write-Warn2 ('SnortIDS existe pero no esta en ejecucion: ' + $_.Exception.Message)
        exit 1
    }
}
$svc = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) {
    Write-Ok 'SnortIDS en ejecucion con las reglas nuevas.'
    exit 0
}
Write-Warn2 'No se pudo confirmar SnortIDS en ejecucion; integracion NO satisfactoria.'
exit 1
