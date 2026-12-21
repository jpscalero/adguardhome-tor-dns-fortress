$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$scriptPath = Join-Path $repo 'scripts\harden-env-acl.ps1'

$base = Join-Path $env:TEMP ('fortress-4e-c1-' + [guid]::NewGuid().ToString('N'))
try {
    $cfgDir = Join-Path $base 'config'
    New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
    $envFile = Join-Path $cfgDir '.env'
    Set-Content -LiteralPath $envFile -Value 'TEST_KEY=value' -Encoding ASCII

    $me = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    $mySid = $me.User.Value
    $meName = $me.Name
    & icacls $envFile /grant ($meName + ':(M)') | Out-Null
    if ($LASTEXITCODE -ne 0) { throw ('No se pudo anadir ACE del usuario actual: ' + $meName) }

    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $scriptPath -EnvFile $envFile -BackupDir $cfgDir 2>&1
    if ($LASTEXITCODE -ne 0) { throw ('harden-env-acl.ps1 fallo con exit ' + $LASTEXITCODE + ': ' + ($out | Out-String)) }

    $acl = Get-Acl -LiteralPath $envFile
    $sids = @()
    foreach ($rule in @($acl.Access)) {
        if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
        $sid = ''
        try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sid = [string]$rule.IdentityReference }
        $sids += $sid
    }
    if ($sids -contains $mySid) { throw ('El ACE del propietario sigue presente: ' + $mySid + ' -> ' + ($sids -join ',')) }
    if ($sids -contains 'S-1-5-32-545') { throw ('Los Usuarios conservan acceso: ' + ($sids -join ',')) }
    foreach ($required in @('S-1-5-18', 'S-1-5-32-544')) {
        if ($sids -notcontains $required) { throw ('Falta SID requerido ' + $required + ': ' + ($sids -join ',')) }
    }
    foreach ($sid in $sids) {
        if ($sid -notin @('S-1-5-18', 'S-1-5-32-544')) { throw ('SID inesperado tras el fix: ' + $sid) }
    }
    Write-Output 'OK c1b_no_owner_modify'
    Write-Output 'ALL_PHASE4E_C1_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
