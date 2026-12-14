#Requires -Version 5.1
<#
.SYNOPSIS
    Integra Snort IDS de forma opcional en la Fortaleza DNS.

.DESCRIPTION
    Snort no viene con la fortaleza: es un extra. Este script comprueba si ya
    esta instalado y, si lo esta, aplica las reglas y los filtros del paquete
    (extras\snort) con el instalador corregido.

    Si no esta instalado, no descarga nada: muestra la pagina oficial y los
    pasos. Asi la instalacion principal nunca falla por Snort.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\instalar-snort-opcional.ps1
#>

[CmdletBinding()]
param(
    [string]$SnortDir = 'C:\Snort'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$extras = Join-Path $repoRoot 'extras\snort'

function Write-Step { param([string]$Message) Write-Host ('[*] ' + $Message) -ForegroundColor Cyan }
function Write-Ok { param([string]$Message) Write-Host ('  -> ' + $Message) -ForegroundColor Green }
function Write-Warn2 { param([string]$Message) Write-Host ('  -> AVISO: ' + $Message) -ForegroundColor Yellow }

$snortExe = Join-Path $SnortDir 'bin\snort.exe'
$servicio = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue

if (-not (Test-Path $snortExe)) {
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
    Write-Warn2 'Snort esta en C:\Snort, pero no existe el servicio SnortIDS.'
    Write-Warn2 'Falta el servicio que arranca Snort al encender el equipo.'
    Write-Host '  Guia: docs\WINDOWS_PORT_53_FIX.md y extras\snort\.'
    Write-Host '  El resto de la fortaleza no se toca.'
    exit 0
}

$setup = Join-Path $extras 'setup-snort-integration.ps1'
if (-not (Test-Path $setup)) {
    Write-Warn2 ('No se encontro {0}. Se omite la integracion de Snort.' -f $setup)
    exit 1
}

Write-Step 'Aplicando reglas y filtros de Snort (paquete extras\snort)...'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $setup -FixDir $extras
$rc = $LASTEXITCODE
if ($rc -ne 0) {
    Write-Warn2 'El instalador de Snort devolvio un aviso. Revisa C:\Snort\log\setup-snort-integration.log'
    exit $rc
}

$svc = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -eq 'Running') { Write-Ok 'SnortIDS en ejecucion con las reglas nuevas.' }
exit 0
