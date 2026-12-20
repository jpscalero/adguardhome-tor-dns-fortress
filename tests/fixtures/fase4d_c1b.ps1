$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$setupPath = Join-Path $repo 'scripts\setup-snort.ps1'

$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($setupPath, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) { throw ('Errores de sintaxis en setup-snort.ps1: ' + ($errors | ForEach-Object { $_.Message })) }
$fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Copy-SnortRevertIfNeeded' }, $true)
if (-not $fn) { throw 'No se encontro Copy-SnortRevertIfNeeded en setup-snort.ps1' }
. ([ScriptBlock]::Create($fn.Extent.Text))

$base = Join-Path $env:TEMP ('fortress-4d-c1b-' + [guid]::NewGuid().ToString('N'))
try {
    $targetDir = Join-Path $base 'target'
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null

    # Caso A: origen = destino (mismo watchdog.ps1 en TargetDir) -> no falla, no copia
    $same = Join-Path $targetDir 'watchdog.ps1'
    Set-Content -LiteralPath $same -Value 'MARKER-WD-SAME' -Encoding ASCII
    $VerbosePreference = 'Continue'
    $verboseOut = (& { Copy-SnortRevertIfNeeded -SourcePath $same -TargetDir $targetDir -FileName 'watchdog.ps1' } 4>&1 | Out-String)
    if ((Get-Content -LiteralPath $same -Raw).Trim() -ne 'MARKER-WD-SAME') { throw 'El watchdog.ps1 cambio cuando origen = destino' }
    if ($verboseOut -notmatch 'se omite') { throw ('Sin Write-Verbose de omision: ' + $verboseOut) }
    Write-Output 'OK c1b_same_source_destination_skips_copy'

    # Caso B: origen != destino -> copia watchdog.ps1 con el contenido de origen
    $src = Join-Path $base 'watchdog_source.ps1'
    Set-Content -LiteralPath $src -Value 'MARKER-WD-SRC' -Encoding ASCII
    Copy-SnortRevertIfNeeded -SourcePath $src -TargetDir $targetDir -FileName 'watchdog.ps1'
    if ((Get-Content -LiteralPath $same -Raw).Trim() -ne 'MARKER-WD-SRC') { throw 'No copio watchdog.ps1 cuando origen y destino difieren' }
    Write-Output 'OK c1b_different_source_copies_watchdog'

    # Caso C: sin FileName conserva el destino por defecto revert_snort.ps1
    Copy-SnortRevertIfNeeded -SourcePath $src -TargetDir $targetDir
    $revDest = Join-Path $targetDir 'revert_snort.ps1'
    if ((Get-Content -LiteralPath $revDest -Raw).Trim() -ne 'MARKER-WD-SRC') { throw 'El destino por defecto revert_snort.ps1 no se copio' }
    Write-Output 'OK c1b_default_filename_revert_snort'

    Write-Output 'ALL_PHASE4D_C1B_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
