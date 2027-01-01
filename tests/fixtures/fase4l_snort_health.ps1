[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Fixture de pruebas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$path = Join-Path $repo 'scripts\snort-health.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
if ($errors -and $errors.Count -gt 0) { throw 'snort-health.ps1 no parsea' }
foreach ($fn in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
    if ($fn.Name -in @('ConvertTo-SnortRestartUtc', 'ConvertTo-SnortRestartStateJson')) {
        . ([scriptblock]::Create($fn.Extent.Text))
    }
}
function Assert-Eq {
    param($Actual, $Expected, [string]$Name)
    if ($Actual -ne $Expected) { throw ('FAIL ' + $Name + ': actual=' + $Actual + ' esperado=' + $Expected) }
}
Assert-Eq (ConvertTo-SnortRestartStateJson -Timestamps @()) '[]' 'json_zero'
Assert-Eq (ConvertTo-SnortRestartStateJson -Timestamps @('2026-12-21T10:00:00Z')) '["2026-12-21T10:00:00Z"]' 'json_one'
$two = ConvertTo-SnortRestartStateJson -Timestamps @('2026-12-21T10:00:00Z', '2026-12-21T11:00:00Z')
Assert-Eq $two '["2026-12-21T10:00:00Z","2026-12-21T11:00:00Z"]' 'json_two'
$parsedTwo = $two | ConvertFrom-Json
Assert-Eq @($parsedTwo).Count 2 'json_two_parse'
$d1 = ConvertTo-SnortRestartUtc -Value '2026-12-21T11:00:00+01:00'
Assert-Eq ($d1.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')) '2026-12-21T10:00:00Z' 'offset_to_utc'
$d2 = ConvertTo-SnortRestartUtc -Value '/Date(0)/'
Assert-Eq ($d2.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')) '1970-01-01T00:00:00Z' 'legacy_date'
Assert-Eq ($null -eq (ConvertTo-SnortRestartUtc -Value 'no-es-fecha')) $true 'invalid_null'
$nowIso = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
$three = ConvertTo-SnortRestartStateJson -Timestamps @($nowIso, $nowIso, $nowIso)
$parsedThree = $three | ConvertFrom-Json
Assert-Eq @($parsedThree).Count 3 'json_three'
$dtJson = ConvertTo-SnortRestartStateJson -Timestamps @([DateTime]::UtcNow)
Assert-Eq ($dtJson -match '^\["\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z"\]$') $true 'timestamp_datetime_no_rompe'
$src = Get-Content -LiteralPath $path -Raw
if ($src -notmatch "\[DateTime\]::UtcNow\.ToString\('yyyy-MM-ddTHH:mm:ssZ'\)") { throw 'sin fecha ISO UTC' }
if ($src -match '\$restarts \+= \(Get-Date\)') { throw 'append con Get-Date local' }
if ($src -match '\$restarts \| ConvertTo-Json') { throw 'array JSON por pipeline (PS 5.1 lo desenvuelve)' }
Write-Output 'ALL_FASE4L_SNORT_HEALTH_OK'
