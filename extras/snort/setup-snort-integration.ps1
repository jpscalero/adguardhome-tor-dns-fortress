#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Wrapper de compatibilidad. Delega en scripts\setup-snort.ps1 (implementacion canonica).
.DESCRIPTION
    Se conserva el nombre historico para llamadas antiguas. -FixDir se acepta pero se ignora:
    las reglas, scripts y tareas se toman del repositorio actual (extras\snort\local.rules,
    scripts\setup-snort.ps1, scripts\snort-health.ps1 y scripts\snort-logrotate.ps1).
#>
[CmdletBinding()]
param(
    [string]$FixDir = '',
    [switch]$SkipNpcapRestart
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$canonical = Join-Path $repoRoot 'scripts\setup-snort.ps1'
if (-not (Test-Path -LiteralPath $canonical)) { throw "No se encontro $canonical" }
if ($FixDir) { Write-Verbose "-FixDir se ignora (wrapper): $FixDir" }
if ($SkipNpcapRestart) { Write-Verbose '-SkipNpcapRestart se ignora: scripts\setup-snort.ps1 aplica Npcap de forma idempotente.' }
& $canonical
exit $LASTEXITCODE
