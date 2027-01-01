[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Fixture de pruebas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$path = Join-Path $repo 'scripts\tor-bridges.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
if ($errors -and $errors.Count -gt 0) { throw 'tor-bridges.ps1 no parsea' }
foreach ($fn in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    if ($fn.Name -eq 'Test-Obfs4BridgeLine') { . ([scriptblock]::Create($fn.Extent.Text)) }
}
if (-not (Get-Command Test-Obfs4BridgeLine -ErrorAction SilentlyContinue)) { throw 'falta Test-Obfs4BridgeLine' }
function Assert-Eq {
    param($Actual, $Expected, [string]$Name)
    if ($Actual -ne $Expected) { throw ('FAIL ' + $Name + ': actual=' + $Actual + ' esperado=' + $Expected) }
}
$fp = '0123456789ABCDEF0123456789ABCDEF01234567'
$base = 'obfs4 192.0.2.10:443 ' + $fp + ' cert=abcDEF012+/= iat-mode=0'
Assert-Eq (Test-Obfs4BridgeLine -Line $base) $true 'valid_full'
Assert-Eq (Test-Obfs4BridgeLine -Line ('Bridge ' + $base)) $true 'valid_bridge_prefix'
Assert-Eq (Test-Obfs4BridgeLine -Line ('obfs4 192.0.2.10:443 ' + $fp + ' cert=abcDEF012+/=')) $true 'valid_no_iat'
Assert-Eq (Test-Obfs4BridgeLine -Line ('obfs4 [2001:db8::1]:443 ' + $fp + ' cert=abc+/=')) $true 'valid_ipv6_endpoint'
Assert-Eq (Test-Obfs4BridgeLine -Line ('obfs4 192.0.2.10:443 ' + $fp.Substring(0, 39) + ' cert=abc')) $false 'bad_fingerprint'
Assert-Eq (Test-Obfs4BridgeLine -Line ('obfs4 192.0.2.10:443 ' + $fp)) $false 'missing_cert'
Assert-Eq (Test-Obfs4BridgeLine -Line ('obfs4 192.0.2.10 ' + $fp + ' cert=abc')) $false 'missing_port'
Assert-Eq (Test-Obfs4BridgeLine -Line ('meek 192.0.2.10:443 ' + $fp + ' cert=abc')) $false 'wrong_transport'
Assert-Eq (Test-Obfs4BridgeLine -Line '') $false 'empty'
Assert-Eq (Test-Obfs4BridgeLine -Line ($base + [char]7)) $false 'control_bel'
Assert-Eq (Test-Obfs4BridgeLine -Line ($base + [char]9 + 'x')) $false 'control_tab'
Assert-Eq (Test-Obfs4BridgeLine -Line ($base + [char]10 + 'Bridge obfs4 evil')) $false 'control_lf_injection'
Assert-Eq (Test-Obfs4BridgeLine -Line ($base + [char]13)) $false 'control_cr'
Assert-Eq (Test-Obfs4BridgeLine -Line ($base + [char]27 + '[31m')) $false 'control_esc'
Assert-Eq (Test-Obfs4BridgeLine -Line ('obfs4 192.0.2.10:443 ' + $fp + ' cert=' + ('a' * 1100))) $false 'too_long'
$src = Get-Content -LiteralPath $path -Raw
if (-not $src.Contains('Test-Obfs4BridgeLine -Line $trimmed')) { throw 'el bucle -BridgeLine no usa Test-Obfs4BridgeLine' }
Write-Output 'ALL_FASE4L_TOR_BRIDGE_OK'
