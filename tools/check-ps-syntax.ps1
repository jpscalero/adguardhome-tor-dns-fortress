#Requires -Version 5.1
<#
.SYNOPSIS
    Comprueba sintaxis PowerShell y BOM UTF-8 en TODOS los .ps1 del repositorio.

.DESCRIPTION
    Recorre el repositorio completo (raiz, scripts/, extras/snort/, tools/,
    launchers/, etc.) buscando *.ps1. Para cada uno:
      - [System.Management.Automation.Language.Parser]::ParseFile debe dar 0 errores.
      - El fichero debe empezar por BOM UTF-8 (EF BB BF).
    Sale con codigo 1 si hay cualquier fallo. Se usa en local (npm run lint:ps)
    y en la CI (.github/workflows/main.yml).
#>

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$failed = 0
$count = 0
$files = @(Get-ChildItem -Path $root -Recurse -Filter '*.ps1' -File | Where-Object { $_.FullName -notmatch '[\\/](\.git|node_modules|dist)[\\/]' })
foreach ($f in $files) {
    $count++
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) {
        $failed++
        Write-Host ("ERROR sintaxis: {0}:{1}: {2}" -f $f.FullName, $errors[0].Extent.StartLineNumber, $errors[0].Message) -ForegroundColor Red
    }
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    if ($bytes.Length -lt 3 -or $bytes[0] -ne 0xEF -or $bytes[1] -ne 0xBB -or $bytes[2] -ne 0xBF) {
        $failed++
        Write-Host ("ERROR BOM UTF-8 ausente: {0}" -f $f.FullName) -ForegroundColor Red
    }
}
if ($failed -gt 0) {
    Write-Host ("PowerShell: {0} problema(s) en {1} ficheros .ps1." -f $failed, $count) -ForegroundColor Red
    exit 1
}
Write-Host ("OK: {0} ficheros .ps1 con sintaxis valida y BOM UTF-8." -f $count) -ForegroundColor Green
exit 0
