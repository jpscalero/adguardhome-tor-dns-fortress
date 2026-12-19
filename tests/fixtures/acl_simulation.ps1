$ErrorActionPreference = 'Stop'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Output 'SKIP_ACL_NOT_ADMIN'; exit 3 }
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base = Join-Path $env:TEMP ('fortress-acl-' + [guid]::NewGuid().ToString('N'))
$target = Join-Path $base 'AdGuardHome'
$log = Join-Path $base 'repair.log'
try {
    foreach ($d in @('', 'config', 'data', 'logs', 'scripts', 'node', 'launchers', 'data\nested')) {
        New-Item -ItemType Directory -Path (Join-Path $target $d) -Force | Out-Null
    }
    foreach ($f in @('config\AdGuardHome.yaml', 'config\.env', 'data\ai_quarantine.json', 'data\nested\state.json', 'logs\decoy.log', 'scripts\watchdog.ps1', 'watchdog.ps1', 'AdGuardHome.exe')) {
        Set-Content -LiteralPath (Join-Path $target $f) -Value 'x' -Encoding ASCII
    }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'scripts\repair-system.ps1') -TargetDir $target -AclOnly -LogFile $log | Out-Null
    $rc = $LASTEXITCODE
    Write-Output ("repair_exit=" + $rc)
    if ($rc -ne 0) { Get-Content -LiteralPath $log | Where-Object { $_ -match 'ERROR' } | ForEach-Object { Write-Output $_ }; throw 'repair-system devolvio error' }
    function Get-AllowSids {
        param([string]$Path)
        $acl = Get-Acl -LiteralPath $Path
        $sids = @()
        foreach ($rule in @($acl.Access)) {
            if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
            $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value
            if ($sid -notin $sids) { $sids += $sid }
        }
        return [pscustomobject]@{ Protected = [bool]$acl.AreAccessRulesProtected; Sids = @($sids | Sort-Object) }
    }
    function Assert-Acl {
        param([string]$Path, [bool]$Protected, [string[]]$Allowed, [string]$Label)
        $info = Get-AllowSids -Path $Path
        if ($info.Protected -ne $Protected) { throw ("ACL FAIL {0}: protected={1}" -f $Label, $info.Protected) }
        $unexpected = @($info.Sids | Where-Object { $_ -notin $Allowed })
        if ($unexpected.Count -gt 0) { throw ("ACL FAIL {0}: sids inesperados={1}" -f $Label, ($unexpected -join ',')) }
        foreach ($need in $Allowed) {
            if ($info.Sids -notcontains $need) { throw ("ACL FAIL {0}: falta {1} (sids={2})" -f $Label, $need, ($info.Sids -join ',')) }
        }
        Write-Output ("OK acl_" + $Label + "=" + ($info.Sids -join '+'))
    }
    $restricted = @('S-1-5-18', 'S-1-5-32-544')
    $root = @('S-1-5-18', 'S-1-5-32-544', 'S-1-5-32-545')
    Assert-Acl -Path $target -Protected $true -Allowed $root -Label 'root'
    foreach ($d in @('config', 'data', 'logs', 'data\nested')) {
        Assert-Acl -Path (Join-Path $target $d) -Protected $true -Allowed $restricted -Label ('dir_' + $d.Replace('\', '_'))
    }
    foreach ($f in @('config\AdGuardHome.yaml', 'config\.env', 'data\ai_quarantine.json', 'data\nested\state.json', 'logs\decoy.log')) {
        Assert-Acl -Path (Join-Path $target $f) -Protected $true -Allowed $restricted -Label ('file_' + $f.Replace('\', '_'))
    }
    foreach ($f in @('watchdog.ps1', 'scripts\watchdog.ps1', 'AdGuardHome.exe')) {
        Assert-Acl -Path (Join-Path $target $f) -Protected $true -Allowed $root -Label ('file_' + $f.Replace('\', '_'))
    }
    foreach ($d in @('config', 'data', 'logs')) {
        $newFile = Join-Path (Join-Path $target $d) 'nuevo.txt'
        Set-Content -LiteralPath $newFile -Value 'new' -Encoding ASCII
        Assert-Acl -Path $newFile -Protected $false -Allowed $restricted -Label ('inherited_new_' + $d)
    }
    Write-Output 'ALL_ACL_TESTS_OK'
} finally {
    if (Test-Path -LiteralPath $base) {
        try { & icacls.exe $target /grant '*S-1-5-32-545:(OI)(CI)F' /T /C | Out-Null } catch { }
        try { Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue } catch { }
    }
}
