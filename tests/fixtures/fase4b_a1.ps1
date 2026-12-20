[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mocks de test con parametros usados por las funciones simuladas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base = Join-Path $env:TEMP ('fortress-a1-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $base -Force | Out-Null
$script:FakeAcls = @{}
function New-AllowRule {
    param([string]$Sid, [System.Security.AccessControl.FileSystemRights]$Rights)
    $id = New-Object System.Security.Principal.SecurityIdentifier($Sid)
    return (New-Object System.Security.AccessControl.FileSystemAccessRule($id, $Rights, [System.Security.AccessControl.AccessControlType]::Allow))
}
function Get-Acl {
    param([string]$LiteralPath, [string]$Path, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    $key = if ($LiteralPath) { $LiteralPath } else { $Path }
    if (-not $script:FakeAcls.ContainsKey($key)) { throw ('Get-Acl simulado sin datos para ' + $key) }
    return [pscustomobject]@{ Access = @($script:FakeAcls[$key]); AreAccessRulesProtected = $true }
}
try {
    . (Join-Path $repo 'scripts\fortress-health.ps1')
    $good = Join-Path $base 'good.ps1'
    Set-Content -LiteralPath $good -Value 'x' -Encoding ASCII
    $badExt = Join-Path $base 'bad.cmd'
    Set-Content -LiteralPath $badExt -Value 'x' -Encoding ASCII

    $privOnly = @((New-AllowRule 'S-1-5-18' 'FullControl'), (New-AllowRule 'S-1-5-32-544' 'FullControl'))
    $script:FakeAcls[$base] = $privOnly
    $script:FakeAcls[$good] = $privOnly
    $script:FakeAcls[$badExt] = $privOnly
    $res = Assert-SnortScriptNotUserWritable -Path $good
    if ($res -ne $good) { throw 'script limpio no devuelto' }
    Write-Output 'OK a1_clean_script_accepted'

    $throws = $false
    try { [void](Assert-SnortScriptNotUserWritable -Path $badExt) } catch { $throws = $true }
    if (-not $throws) { throw 'extension no .ps1 aceptada' }
    Write-Output 'OK a1_non_ps1_rejected'

    $script:FakeAcls[$good] = $privOnly + @((New-AllowRule 'S-1-5-32-545' 'Read'))
    $throws = $false
    try { [void](Assert-SnortScriptNotUserWritable -Path $good) } catch { $throws = $true }
    if ($throws) { throw 'ACE Allow de Users con Read en el script deberia aceptarse' }
    Write-Output 'OK a1_users_read_on_file_accepted'
    $script:FakeAcls[$good] = $privOnly

    foreach ($case in @(
        @{ Sid = 'S-1-5-32-545'; Rights = 'Modify' },
        @{ Sid = 'S-1-5-19'; Rights = 'Modify' },
        @{ Sid = 'S-1-5-20'; Rights = 'Write' },
        @{ Sid = 'S-1-5-6'; Rights = 'ChangePermissions' },
        @{ Sid = 'S-1-5-11'; Rights = 'TakeOwnership' }
    )) {
        $script:FakeAcls[$base] = $privOnly + @((New-AllowRule $case.Sid $case.Rights))
        $throws = $false
        try { [void](Assert-SnortScriptNotUserWritable -Path $good) } catch { $throws = $true }
        if (-not $throws) { throw ('padre con ' + $case.Sid + ':' + $case.Rights + ' fue aceptado') }
    }
    Write-Output 'OK a1_writable_parent_rejected'

    $script:FakeAcls[$base] = $privOnly + @((New-AllowRule 'S-1-5-19' 'ReadAndExecute'))
    $res = Assert-SnortScriptNotUserWritable -Path $good
    if ($res -ne $good) { throw 'padre con LOCAL SERVICE solo lectura fue rechazado' }
    Write-Output 'OK a1_readonly_parent_accepted'

    $script:FakeAcls[$base] = $privOnly + @((New-AllowRule 'S-1-5-32-545' 'Read'))
    $res = Assert-SnortScriptNotUserWritable -Path $good
    if ($res -ne $good) { throw 'padre con Users solo lectura fue rechazado' }
    Write-Output 'ALL_PHASE4B_A1_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
