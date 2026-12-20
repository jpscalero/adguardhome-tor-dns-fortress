$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Output 'SKIP_ADMIN_REQUIRED_FASE4B_ACL'; exit 3 }
. (Join-Path $repo 'scripts\fortress-health.ps1')
$base = Join-Path $env:TEMP ('fortress-snort-acl-' + [guid]::NewGuid().ToString('N'))
$snortDir = Join-Path $base 'Snort'
try {
    foreach ($d in @('bin', 'etc', 'log', 'log\notify', 'state')) {
        New-Item -ItemType Directory -Path (Join-Path $snortDir $d) -Force | Out-Null
    }
    foreach ($f in @('bin\snort.exe', 'etc\snort.conf', 'etc\notify.env', 'log\alert.ids', 'snort-notify.ps1', 'snort-logrotate.ps1', 'snort-health.ps1', 'fortress-health.ps1')) {
        Set-Content -LiteralPath (Join-Path $snortDir $f) -Value 'x' -Encoding ASCII
    }
    $ok = Set-FortressSnortAcl -SnortDir $snortDir
    if (-not $ok) { throw 'Set-FortressSnortAcl no devolvio true' }
    Write-Output 'OK a3_set_snort_acl_succeeded'

    foreach ($rel in @('bin', 'bin\snort.exe', 'etc', 'etc\notify.env', 'snort-notify.ps1', 'log\notify', 'state', 'log\alert.ids', 'log', 'snort-logrotate.ps1', 'snort-health.ps1', 'fortress-health.ps1')) {
        $info = Get-FortressAclSidRights -Path (Join-Path $snortDir $rel)
        if (-not $info.Protected) { throw ('ACL sin proteger en ' + $rel) }
        if (-not $info.Rights.ContainsKey('S-1-5-18') -or -not $info.Rights.ContainsKey('S-1-5-32-544')) { throw ('Faltan SYSTEM/Admins en ' + $rel) }
    }
    $writeMask = [int]([System.Security.AccessControl.FileSystemRights]::Write -bor [System.Security.AccessControl.FileSystemRights]::Delete -bor [System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [System.Security.AccessControl.FileSystemRights]::TakeOwnership)
    foreach ($rel in @('bin', 'bin\snort.exe', 'etc', 'etc\notify.env', 'snort-notify.ps1', 'log\alert.ids', 'fortress-health.ps1')) {
        $info = Get-FortressAclSidRights -Path (Join-Path $snortDir $rel)
        if (-not $info.Rights.ContainsKey('S-1-5-19')) { throw ('LOCAL SERVICE sin lectura en ' + $rel) }
        $r = [int]$info.Rights['S-1-5-19']
        if (($r -band $writeMask) -ne 0) { throw ('LOCAL SERVICE con escritura en ' + $rel) }
        if (($r -band [int][System.Security.AccessControl.FileSystemRights]::Read) -eq 0) { throw ('LOCAL SERVICE sin permiso de lectura en ' + $rel) }
    }
    Write-Output 'OK a3_local_service_readonly_on_bin_etc_notify_and_alert'

    foreach ($rel in @('log\notify', 'state')) {
        $info = Get-FortressAclSidRights -Path (Join-Path $snortDir $rel)
        if (-not $info.Rights.ContainsKey('S-1-5-19')) { throw ('LOCAL SERVICE sin acceso en ' + $rel) }
        $r = [int]$info.Rights['S-1-5-19']
        if (($r -band [int][System.Security.AccessControl.FileSystemRights]::Write) -eq 0) { throw ('LOCAL SERVICE sin Modify en ' + $rel) }
        if (($r -band [int][System.Security.AccessControl.FileSystemRights]::Delete) -eq 0) { throw ('LOCAL SERVICE sin Modify (Delete) en ' + $rel) }
        $excess = [int]([System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [System.Security.AccessControl.FileSystemRights]::TakeOwnership)
        if (($r -band $excess) -ne 0) { throw ('LOCAL SERVICE con permisos excesivos en ' + $rel) }
    }
    Write-Output 'OK a3_local_service_modify_only_on_log_notify_and_state'

    foreach ($rel in @('', 'log', 'snort-logrotate.ps1', 'snort-health.ps1')) {
        $target = if ($rel) { Join-Path $snortDir $rel } else { $snortDir }
        $info = Get-FortressAclSidRights -Path $target
        if ($info.Rights.ContainsKey('S-1-5-19')) { throw ('LOCAL SERVICE no debe tener ACE en ' + $(if ($rel) { $rel } else { 'raiz' })) }
    }
    Write-Output 'OK a3_no_local_service_on_root_or_system_scripts'
    Write-Output 'ALL_PHASE4B_ACL_REAL_OK'
} finally {
    if (Test-Path -LiteralPath $base) {
        try {
            $me = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
            & icacls.exe $base /grant ('*' + $me + ':(OI)(CI)F') /T /C | Out-Null
        } catch { $null = $_ }
        try { Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
    }
}
