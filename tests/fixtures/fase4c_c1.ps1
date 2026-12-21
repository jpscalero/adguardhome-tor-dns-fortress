$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$protectPath = Join-Path $repo 'scripts\protect-fortress.ps1'

$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($protectPath, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) { throw ('Errores de sintaxis en protect-fortress.ps1: ' + ($errors | ForEach-Object { $_.Message })) }
$fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Set-RestrictedAcl' }, $true)
if (-not $fn) { throw 'No se encontro Set-RestrictedAcl en protect-fortress.ps1' }
. ([ScriptBlock]::Create($fn.Extent.Text))

$base = Join-Path $env:TEMP ('fortress-4c-c1-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $base -Force | Out-Null
$targetFile = Join-Path $base 'sample.txt'
Set-Content -LiteralPath $targetFile -Value 'x' -Encoding ASCII

$global:C1Args = @()
$global:C1Exit = 1
function global:icacls.exe {
    param([Parameter(ValueFromRemainingArguments=$true)]$Rest)
    $global:C1Args = @($Rest)
    $global:LASTEXITCODE = $global:C1Exit
}

try {
    $script:AclFailures = 0
    $DryRun = $false
    $out = (& { Set-RestrictedAcl -Path $targetFile -UsersRead -Directory } 6>&1 | Out-String)
    $argsSeen = @($global:C1Args)
    $grantIdx = [array]::IndexOf($argsSeen, '/grant:r')
    $endIdx = [array]::IndexOf($argsSeen, '/C')
    if ($grantIdx -lt 0 -or $endIdx -le $grantIdx) { throw ('Argumentos de icacls incompletos: ' + ($argsSeen -join ' | ')) }
    $grants = @($argsSeen[($grantIdx + 1)..($endIdx - 1)])
    if ($grants.Count -ne 3) { throw ('Se esperaban 3 concesiones separadas, hay ' + $grants.Count + ': ' + ($grants -join ' | ')) }
    $expected = @('*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F', '*S-1-5-32-545:(OI)(CI)RX')
    for ($i = 0; $i -lt 3; $i++) {
        if ($grants[$i] -ne $expected[$i]) { throw ('Concesion inesperada [' + $i + ']: ' + $grants[$i]) }
        if ($grants[$i] -match '\s') { throw ('Concesion concatenada con espacios: ' + $grants[$i]) }
    }
    if ($script:AclFailures -ne 1) { throw ('icacls con codigo 1 debe registrar fallo explicito; AclFailures=' + $script:AclFailures) }
    if ($out -notmatch 'ACL ERROR' -or $out -notmatch 'icacls\s+codigo\s+1') { throw ('Sin error explicito de icacls: ' + $out) }
    Write-Output 'OK c1_grants_separated'
    Write-Output 'OK c1_icacls_nonzero_fails_explicitly'

    $global:C1Args = @()
    $script:AclFailures = 0
    $out2 = (& { Set-RestrictedAcl -Path $targetFile -Directory } 6>&1 | Out-String)
    $argsSeen = @($global:C1Args)
    $grantIdx = [array]::IndexOf($argsSeen, '/grant:r')
    $endIdx = [array]::IndexOf($argsSeen, '/C')
    if ($grantIdx -lt 0 -or $endIdx -le $grantIdx) { throw ('Argumentos de icacls incompletos (sin UsersRead): ' + ($argsSeen -join ' | ')) }
    $grants2 = @($argsSeen[($grantIdx + 1)..($endIdx - 1)])
    if ($grants2.Count -ne 2) { throw ('Se esperaban 2 concesiones separadas, hay ' + $grants2.Count + ': ' + ($grants2 -join ' | ')) }
    if (@($grants2 | Where-Object { $_ -match '\s' }).Count -gt 0) { throw ('Concesion concatenada: ' + ($grants2 -join ' | ')) }
    if ($script:AclFailures -ne 1) { throw ('icacls con codigo 1 debe registrar fallo explicito (sin UsersRead); AclFailures=' + $script:AclFailures) }
    if ($out2 -notmatch 'icacls\s+codigo\s+1') { throw ('Sin error explicito de icacls (sin UsersRead): ' + $out2) }
    Write-Output 'OK c1_grants_no_usersread_separated'
    Write-Output 'ALL_PHASE4C_C1_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
