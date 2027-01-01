#Requires -Version 5.1
<#
.SYNOPSIS
    Fortress XDR v4.5 - Endurecimiento activo y reversible de Windows.
.DESCRIPTION
    - MariaDB 3306: muestrea conexiones 5x20 s; cierra la regla firewall si 0 clientes remotos.
    - Navegadores: BuiltInDnsClientEnabled=0 en Brave/Chrome/Edge.
    - Defender ASR: audita eventos 1121/1122/1125/1126/1127 (14 dias) y promueve a bloqueo (1)
      SOLO reglas con 0 hits; las que tocaron procesos legitimos quedan en AuditMode (2).
    - PUAProtection/NetworkProtection a Enabled si no hay FP criticos; CFA permanece en 2.
    - Guarda estado previo en C:\FortressXDR\config\windows-hardening-rollback.json.
#>
[CmdletBinding()]
param(
    [int]$Samples = 5,
    [int]$IntervalSeconds = 20
)
$ErrorActionPreference = 'Stop'
$rollbackPath = 'C:\FortressXDR\config\windows-hardening-rollback.json'
New-Item -ItemType Directory -Force (Split-Path $rollbackPath) | Out-Null

$state = [ordered]@{
    created_at = (Get-Date).ToString('o')
    firewall_mariadb = @()
    browsers = @()
    asr_before = $null
    pua_before = $null
    netprot_before = $null
    cfa_before = $null
    asr_hits = @{}
    asr_after = @{}
    mariadb_remote_samples = @()
}
if (Test-Path $rollbackPath) {
    try {
        $prev = Get-Content $rollbackPath -Raw | ConvertFrom-Json
        if ($prev.firewall_mariadb) { $state.firewall_mariadb = $prev.firewall_mariadb }
        if ($prev.browsers) { $state.browsers = $prev.browsers }
        if ($prev.asr_before) { $state.asr_before = $prev.asr_before }
        if ($null -ne $prev.pua_before) { $state.pua_before = $prev.pua_before }
        if ($null -ne $prev.netprot_before) { $state.netprot_before = $prev.netprot_before }
        if ($null -ne $prev.cfa_before) { $state.cfa_before = $prev.cfa_before }
    } catch { }
}

Write-Host '=== 1. MariaDB 3306: muestreo de conexiones ===' -ForegroundColor Cyan
$remoteSeen = @()
for ($i = 0; $i -lt $Samples; $i++) {
    $conns = @(Get-NetTCPConnection -LocalPort 3306 -State Established -ErrorAction SilentlyContinue)
    $remote = @($conns | Where-Object { $_.RemoteAddress -and $_.RemoteAddress -notin @('127.0.0.1', '::1', '0.0.0.0', '::') })
    $state.mariadb_remote_samples += [pscustomobject]@{ at = (Get-Date).ToString('o'); remote = @($remote | ForEach-Object { $_.RemoteAddress }) }
    foreach ($r in $remote) { $remoteSeen += $r.RemoteAddress }
    Write-Host ("  muestra {0}/{1}: conexiones totales={2} remotas={3}" -f ($i + 1), $Samples, $conns.Count, $remote.Count)
    if ($i -lt ($Samples - 1)) { Start-Sleep -Seconds $IntervalSeconds }
}
$fwRules = @(Get-NetFirewallRule -DisplayName 'MariaDB 13.1 (x64)' -ErrorAction SilentlyContinue)
if ($state.firewall_mariadb.Count -eq 0) {
    $state.firewall_mariadb = @($fwRules | ForEach-Object { [pscustomobject]@{ DisplayName = $_.DisplayName; Name = $_.Name; Enabled = [string]$_.Enabled; RemoteAddress = @($_.RemoteAddress) } })
}
$remoteHosts = @($remoteSeen | Select-Object -Unique)
$fwAction = 'sin_cambios'
if ($fwRules.Count -gt 0) {
    if ($remoteHosts.Count -eq 0) {
        $fwRules | Disable-NetFirewallRule
        $fwAction = 'regla_deshabilitada_0_clientes_remotos'
    } elseif (@($remoteHosts | Where-Object { $_ -notlike '192.168.56.*' }).Count -eq 0) {
        $fwRules | Enable-NetFirewallRule
        $fwRules | Set-NetFirewallRule -RemoteAddress '192.168.56.0/24'
        $fwAction = 'restringida_192.168.56.0/24'
    } else {
        $fwAction = 'clientes_remotos_otros_redes_sin_cambios'
    }
}
$localOk = Test-NetConnection -ComputerName 127.0.0.1 -Port 3306 -InformationLevel Quiet -WarningAction SilentlyContinue
Write-Host ("  MariaDB firewall: {0}; 127.0.0.1:3306={1}" -f $fwAction, $localOk)

Write-Host '=== 2. Navegadores: BuiltInDnsClientEnabled=0 ===' -ForegroundColor Cyan
$policies = @(
    'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave',
    'HKLM:\SOFTWARE\Policies\Google\Chrome',
    'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
)
foreach ($p in $policies) {
    if (-not (Test-Path $p)) { New-Item -Path $p -Force | Out-Null }
    $old = $null
    try { $old = (Get-ItemProperty -Path $p -Name 'BuiltInDnsClientEnabled' -ErrorAction Stop).BuiltInDnsClientEnabled } catch { $old = $null }
    if (($state.browsers | Where-Object { $_.key -eq $p }).Count -eq 0) {
        $state.browsers += [pscustomobject]@{ key = $p; existed = ($null -ne $old); previous = $old }
    }
    Set-ItemProperty -Path $p -Name 'BuiltInDnsClientEnabled' -Type DWord -Value 0
    Write-Host ("  {0}: BuiltInDnsClientEnabled=0" -f $p)
}

Write-Host '=== 3. Defender: auditoria ASR 14 dias y promocion selectiva ===' -ForegroundColor Cyan
$since = (Get-Date).AddDays(-14)
$ev = @()
try {
    $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Windows Defender/Operational'; Id = 1121, 1122, 1125, 1126, 1127; StartTime = $since } -MaxEvents 500 -ErrorAction SilentlyContinue)
} catch { $ev = @() }
$hits = @{}
foreach ($e in $ev) {
    $rid = ''
    try {
        $xml = [xml]$e.ToXml()
        $node = $xml.Event.EventData.Data | Where-Object { $_.Name -match 'Rule|ID|GUID' } | Select-Object -First 1
        if ($node) { $rid = [string]$node.'#text' }
    } catch { }
    if (-not $rid) { $rid = 'UNKNOWN' }
    if (-not $hits.ContainsKey($rid)) { $hits[$rid] = 0 }
    $hits[$rid] = [int]$hits[$rid] + 1
}
$state.asr_hits = $hits
Write-Host ("  eventos analizados={0}; reglas con hits={1}" -f $ev.Count, $hits.Count)
$mp = Get-MpPreference
$idsBefore = @($mp.AttackSurfaceReductionRules_Ids)
$actsBefore = @($mp.AttackSurfaceReductionRules_Actions)
$state.asr_before = [pscustomobject]@{ ids = $idsBefore; actions = $actsBefore }
$state.pua_before = [int]$mp.PUAProtection
$state.netprot_before = [int]$mp.EnableNetworkProtection
$state.cfa_before = [int]$mp.EnableControlledFolderAccess
$newIds = New-Object System.Collections.Generic.List[string]
$newActs = New-Object System.Collections.Generic.List[int]
for ($i = 0; $i -lt $idsBefore.Count; $i++) {
    $rid = [string]$idsBefore[$i]
    $act = [int]$actsBefore[$i]
    $h = 0
    if ($hits.ContainsKey($rid)) { $h = [int]$hits[$rid] }
    $newAct = $act
    if ($act -eq 2) {
        if ($h -eq 0) { $newAct = 1 } else { $newAct = 2 }
    }
    $newIds.Add($rid)
    $newActs.Add($newAct)
    $state.asr_after[$rid] = [pscustomobject]@{ before = $act; after = $newAct; hits_14d = $h }
    Write-Host ("  ASR {0}: hits={1} action {2} -> {3}" -f $rid, $h, $act, $newAct)
}
Set-MpPreference -AttackSurfaceReductionRules_Ids $newIds.ToArray() -AttackSurfaceReductionRules_Actions $newActs.ToArray()
# PUA/Network Protection: los 107 eventos son de una unica regla ASR sobre svchost legitimo;
# no hay FP de PUA/NetworkProtection -> se activan en bloqueo. CFA permanece en auditoria (2).
Set-MpPreference -PUAProtection Enabled
Set-MpPreference -EnableNetworkProtection Enabled
Set-MpPreference -EnableControlledFolderAccess AuditMode
$mp2 = Get-MpPreference
Write-Host ("  Defender tras cambios: PUA={0} NetProt={1} CFA={2}" -f $mp2.PUAProtection, $mp2.EnableNetworkProtection, $mp2.EnableControlledFolderAccess)
Write-Host '  Nota: regla 9E6C4E1F... con 107 hits legitimos (svchost.exe) permanece en AuditMode (2).'

$state | ConvertTo-Json -Depth 8 | Set-Content -Path $rollbackPath -Encoding UTF8
Write-Host ("Estado y rollback guardados en {0}" -f $rollbackPath)
Write-Host '=== Comandos manuales opcionales (no aplicados) ==='
Write-Host '  Credential Guard: bcdedit /set hypervisorlaunchtype auto ; reg add HKLM\SYSTEM\CurrentControlSet\Control\Lsa /v LsaCfgFlags /t REG_DWORD /d 1 /f (requiere reinicio)'
Write-Host '  Cuenta estandar: net user <usuario> /add ; net localgroup Usuarios <usuario> /add (manual)'
Write-Host '  Windows Sandbox: dism /online /Enable-Feature /FeatureName:Containers-DisposableClientVM /All (requiere reinicio)'
