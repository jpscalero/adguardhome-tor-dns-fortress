#Requires -Version 5.1
<#
.SYNOPSIS
    Audita las listas de bloqueo descargadas por AdGuard Home buscando reglas
    peligrosas ($dnsrewrite o excepciones @@|| no autorizadas).

.DESCRIPTION
    Inspecciona los ficheros de cache de filtros en <TargetDir>\data\filters
    para detectar si alguna lista de terceros comprometida intenta inyectar
    redirecciones DNS ($dnsrewrite=...) o excepciones masivas (@@||...^).

    Por defecto reporta el resumen sin fallar salvo que detecte reglas
    $dnsrewrite en listas externas (con -Strict falla tambien ante excepciones @@
    no esperadas fuera del filtro Allowlist Referral oficial ID 1788277955).

.PARAMETER TargetDir
    Carpeta base de la fortaleza (por defecto FORTRESS_DIR o C:\AdGuardHome).

.PARAMETER FiltersDir
    Ruta explicita a la carpeta data\filters (util para pruebas).

.PARAMETER Strict
    Devuelve codigo de salida 1 si hay cualquier excepcion @@ o $dnsrewrite
    en listas externas (excluyendo el filtro Allowlist Referral ID 1788277955).

.PARAMETER Json
    Emite la salida en formato JSON.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\audit-filter-lists.ps1
#>

[CmdletBinding()]
param(
    [string]$TargetDir = '',
    [string]$FiltersDir = '',
    [switch]$Strict,
    [switch]$Json
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$ErrorActionPreference = 'Stop'

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}
if (-not $FiltersDir) {
    $FiltersDir = Join-Path $TargetDir 'data\filters'
}

$officialAllowlistIds = @('1788277955.txt')
$report = [ordered]@{
    filtersDir = $FiltersDir
    scannedFiles = 0
    dnsrewriteFindings = @()
    unexpectedAllowlistFindings = @()
    knownAllowlistCount = 0
    status = 'ok'
}

if (-not (Test-Path $FiltersDir)) {
    if ($Json) {
        $report.status = 'no-filters-dir'
        $report | ConvertTo-Json -Depth 6
    } else {
        Write-Host ("No existe {0}; aun no se descargaron listas de AdGuard Home." -f $FiltersDir) -ForegroundColor Yellow
    }
    exit 0
}

$files = @(Get-ChildItem -Path $FiltersDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @('.txt', '.list', '') })
$rewriteHits = New-Object System.Collections.Generic.List[object]
$allowHits = New-Object System.Collections.Generic.List[object]
$knownCount = 0

foreach ($file in $files) {
    $report.scannedFiles++
    $isKnownAllow = ($file.Name -in $officialAllowlistIds)
    $lineNo = 0
    foreach ($line in [System.IO.File]::ReadLines($file.FullName)) {
        $lineNo++
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('!') -or $trimmed.StartsWith('#')) { continue }

        if ($trimmed -match '\$dnsrewrite=') {
            [void]$rewriteHits.Add([ordered]@{
                file = $file.Name
                line = $lineNo
                rule = $trimmed.Substring(0, [Math]::Min(160, $trimmed.Length))
            })
        } elseif ($trimmed.StartsWith('@@')) {
            if ($isKnownAllow) {
                $knownCount++
            } else {
                [void]$allowHits.Add([ordered]@{
                    file = $file.Name
                    line = $lineNo
                    rule = $trimmed.Substring(0, [Math]::Min(160, $trimmed.Length))
                })
            }
        }
    }
}

$report.dnsrewriteFindings = @($rewriteHits.ToArray())
$report.unexpectedAllowlistFindings = @($allowHits.ToArray())
$report.knownAllowlistCount = $knownCount

$hasRewrite = ($rewriteHits.Count -gt 0)
$hasUnexpectedAllow = ($allowHits.Count -gt 0)
if ($hasRewrite -or ($Strict -and $hasUnexpectedAllow)) {
    $report.status = 'alert'
} elseif ($hasUnexpectedAllow) {
    $report.status = 'warn'
}

if ($Json) {
    $report | ConvertTo-Json -Depth 6
} else {
    Write-Host ("Auditoria de listas de filtros ({0} fichero(s) en {1}):" -f $report.scannedFiles, $FiltersDir) -ForegroundColor Cyan
    Write-Host ("  Reglas `$dnsrewrite externas : {0}" -f $rewriteHits.Count)
    Write-Host ("  Excepciones @@ inesperadas  : {0} (en lista oficial Allowlist Referral: {1})" -f $allowHits.Count, $knownCount)
    foreach ($hit in ($rewriteHits | Select-Object -First 10)) {
        Write-Host ("  [ALERTA dnsrewrite] {0}:{1} -> {2}" -f $hit.file, $hit.line, $hit.rule) -ForegroundColor Red
    }
    foreach ($hit in ($allowHits | Select-Object -First 10)) {
        Write-Host ("  [AVISO @@]          {0}:{1} -> {2}" -f $hit.file, $hit.line, $hit.rule) -ForegroundColor Yellow
    }
}

if ($report.status -eq 'alert') { exit 1 }
exit 0
