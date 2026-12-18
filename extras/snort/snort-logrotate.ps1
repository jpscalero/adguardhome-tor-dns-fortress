#Requires -Version 5.1
<#
.SYNOPSIS
    Wrapper de compatibilidad. Delega en scripts\snort-logrotate.ps1 (implementacion canonica).
#>
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$canonical = Join-Path $repoRoot 'scripts\snort-logrotate.ps1'
if (-not (Test-Path -LiteralPath $canonical)) { throw "No se encontro $canonical" }
& $canonical @args
exit $LASTEXITCODE
