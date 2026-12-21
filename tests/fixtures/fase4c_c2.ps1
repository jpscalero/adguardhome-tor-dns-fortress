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

$base = Join-Path $env:TEMP ('fortress-4c-c2-' + [guid]::NewGuid().ToString('N'))
try {
    $targetDir = Join-Path $base 'target'
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    $same = Join-Path $targetDir 'revert_snort.ps1'
    Set-Content -LiteralPath $same -Value 'MARKER-SAME' -Encoding ASCII

    $VerbosePreference = 'Continue'
    $verboseOut = (& { Copy-SnortRevertIfNeeded -SourcePath $same -TargetDir $targetDir } 4>&1 | Out-String)
    if ((Get-Content -LiteralPath $same -Raw).Trim() -ne 'MARKER-SAME') { throw 'El archivo cambio cuando origen = destino' }
    if ($verboseOut -notmatch 'coinciden') { throw ('Sin Write-Verbose de omision: ' + $verboseOut) }
    Write-Output 'OK c2_same_source_destination_skips_copy'

    $src = Join-Path $base 'revert_snort_source.ps1'
    Set-Content -LiteralPath $src -Value 'MARKER-SRC' -Encoding ASCII
    Copy-SnortRevertIfNeeded -SourcePath $src -TargetDir $targetDir
    if ((Get-Content -LiteralPath $same -Raw).Trim() -ne 'MARKER-SRC') { throw 'No copio revert_snort.ps1 cuando origen y destino difieren' }
    Write-Output 'OK c2_different_source_copies'
    Write-Output 'ALL_PHASE4C_C2_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
