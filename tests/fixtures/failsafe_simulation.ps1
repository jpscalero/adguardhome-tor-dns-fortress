# Harness temporal de pruebas fase 3 (sin tocar DNS/firewall/servicios reales)
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mocks de test con parametros usados por las funciones simuladas.')]
param()
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:TEMP ('fortress-fs-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $root -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $root 'config') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $root 'data') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $root 'logs') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $root 'unbound') -Force | Out-Null
Set-Content -LiteralPath (Join-Path $root 'AdGuardHome.exe') -Value 'fake' -Encoding ASCII
Set-Content -LiteralPath (Join-Path $root 'unbound\unbound.exe') -Value 'fake' -Encoding ASCII
$script:DnsProfile = 'tor'
Set-Content -LiteralPath (Join-Path $root 'config\.env') -Value 'DNS_PROFILE=tor' -Encoding ASCII

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path (Join-Path $repoRoot "scripts") "failsafe-dns.ps1") -AdGuardDir $root -LogFile (Join-Path $root "failsafe.log") -ProbeAttempts 1 -ProbeDelaySeconds 0
$ErrorActionPreference = 'Stop'

$script:RuleStore = @{}
$script:CreatedRules = @()
$script:FailDnsSet = $false
$script:FailDnsAlias = ''
$script:StartMakesHealthy = $false
$script:FailRuleCreate = $false
$script:Adapters = @([pscustomobject]@{ Name = 'Wi-Fi'; InterfaceIndex = 1; Status = 'Up'; InterfaceDescription = 'Intel Wi-Fi' })
$script:DnsStore = @{ 'Wi-Fi' = @{ 'IPv4' = @('192.168.1.1'); 'IPv6' = @('fe80::1') } }
$script:Ipv6Disabled = $null

function Get-MockRuleSpec {
    param([string]$Name)
    $doh = @('1.1.1.1','1.0.0.1','8.8.8.8','8.8.4.4','9.9.9.9','149.112.112.112','94.140.14.14','94.140.14.15','208.67.222.222','208.67.220.220')
    switch ($Name) {
        'AdGuard_Block_Outbound_DNS_UDP' { return @{ Action='Block'; Protocol='UDP'; Port=53; RemoteAddresses=@(); Program='' } }
        'AdGuard_Block_Outbound_DNS_TCP' { return @{ Action='Block'; Protocol='TCP'; Port=53; RemoteAddresses=@(); Program='' } }
        'AdGuard_Block_Outbound_DOT_853' { return @{ Action='Block'; Protocol='TCP'; Port=853; RemoteAddresses=@(); Program='' } }
        'AdGuard_Block_Outbound_DOQ_853' { return @{ Action='Block'; Protocol='UDP'; Port=853; RemoteAddresses=@(); Program='' } }
        'AdGuard_Block_Outbound_DOH_IPs_TCP' { return @{ Action='Block'; Protocol='TCP'; Port=443; RemoteAddresses=@($doh); Program='' } }
        'AdGuard_Block_Outbound_DOH_IPs_UDP' { return @{ Action='Block'; Protocol='UDP'; Port=443; RemoteAddresses=@($doh); Program='' } }
        'AdGuard_Block_Outbound_MDNS' { return @{ Action='Block'; Protocol='UDP'; Port=5353; RemoteAddresses=@(); Program='' } }
        'AdGuard_Allow_Unbound_DNS_UDP' { return @{ Action='Allow'; Protocol='UDP'; Port=53; RemoteAddresses=@(); Program=(Join-Path $root 'unbound\unbound.exe') } }
        'AdGuard_Allow_Unbound_DNS_TCP' { return @{ Action='Allow'; Protocol='TCP'; Port=53; RemoteAddresses=@(); Program=(Join-Path $root 'unbound\unbound.exe') } }
        'AdGuard_Block_AdGuard_Direct_DNS_UDP' { return @{ Action='Block'; Protocol='UDP'; Port=53; RemoteAddresses=@(); Program=(Join-Path $root 'AdGuardHome.exe') } }
        'AdGuard_Block_AdGuard_Direct_DNS_TCP' { return @{ Action='Block'; Protocol='TCP'; Port=53; RemoteAddresses=@(); Program=(Join-Path $root 'AdGuardHome.exe') } }
    }
    return $null
}
function New-MockRuleRecord {
    param([string]$Name, [string]$Enabled = 'True')
    $s = Get-MockRuleSpec -Name $Name
    return @{ Enabled = $Enabled; Action = $s.Action; Direction = 'Outbound'; Protocol = $s.Protocol; Port = $s.Port; RemoteAddresses = @($s.RemoteAddresses); Program = $s.Program }
}
function Get-NetFirewallRule {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:RuleStore.ContainsKey($Name)) {
        $r = $script:RuleStore[$Name]
        return [pscustomobject]@{ Name = $Name; Enabled = $r.Enabled; Action = $r.Action; Direction = $r.Direction }
    }
    return $null
}
function New-NetFirewallRule {
    param([string]$Name, [string]$DisplayName, [string]$Direction, [string]$Action, [string]$Protocol, [int]$RemotePort, [string[]]$RemoteAddress, [string]$Program, [string]$Enabled = 'True', [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:FailRuleCreate) { throw 'fallo simulado creando regla' }
    $script:RuleStore[$Name] = @{ Enabled = $Enabled; Action = $Action; Direction = $Direction; Protocol = $Protocol; Port = $RemotePort; RemoteAddresses = @($RemoteAddress); Program = $Program }
    $script:CreatedRules += $Name
}
function Remove-NetFirewallRule {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:RuleStore.ContainsKey($Name)) { $script:RuleStore.Remove($Name); $script:RemovedRules += $Name }
}
function Enable-NetFirewallRule {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:RuleStore.ContainsKey($Name)) { $script:RuleStore[$Name].Enabled = 'True' }
}
function Disable-NetFirewallRule {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:RuleStore.ContainsKey($Name)) { $script:RuleStore[$Name].Enabled = 'False' }
}
function Get-NetFirewallPortFilter {
    param($AssociatedNetFirewallRule, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    $r = $script:RuleStore[$AssociatedNetFirewallRule.Name]
    if (-not $r) { return $null }
    return [pscustomobject]@{ Protocol = $r.Protocol; RemotePort = [string]$r.Port }
}
function Get-NetFirewallAddressFilter {
    param($AssociatedNetFirewallRule, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    $r = $script:RuleStore[$AssociatedNetFirewallRule.Name]
    if (-not $r) { return $null }
    return [pscustomobject]@{ RemoteAddress = @($r.RemoteAddresses) }
}
function Get-NetFirewallApplicationFilter {
    param($AssociatedNetFirewallRule, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    $r = $script:RuleStore[$AssociatedNetFirewallRule.Name]
    if (-not $r) { return $null }
    return [pscustomobject]@{ Program = [string]$r.Program }
}
function Sync-FortressProfileFirewall {
    param([string]$ProfileName = '', [string]$TargetDir = '', [string]$UnboundExePath = '')
    # Simula el comportamiento de perfiles sin tocar firewall real.
    if ($ProfileName -eq 'privacy') {
        if ($script:RuleStore.ContainsKey('AdGuard_Block_Outbound_DNS_UDP')) { $script:RuleStore['AdGuard_Block_Outbound_DNS_UDP'].Enabled = 'False' }
        if ($script:RuleStore.ContainsKey('AdGuard_Block_Outbound_DNS_TCP')) { $script:RuleStore['AdGuard_Block_Outbound_DNS_TCP'].Enabled = 'False' }
    } else {
        foreach ($n in @('AdGuard_Allow_Unbound_DNS_UDP','AdGuard_Allow_Unbound_DNS_TCP','AdGuard_Block_AdGuard_Direct_DNS_UDP','AdGuard_Block_AdGuard_Direct_DNS_TCP')) {
            if ($script:RuleStore.ContainsKey($n)) { $script:RuleStore[$n].Enabled = 'False' }
        }
    }
}
function Get-NetAdapter {
    param([switch]$IncludeHidden, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    return $script:Adapters
}
function Get-NetIPAddress {
    param([int]$InterfaceIndex = 0, [string]$AddressFamily = '', [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    return [pscustomobject]@{ IPAddress = '192.168.1.50'; InterfaceIndex = $InterfaceIndex; AddressFamily = 'IPv4' }
}
function Get-DnsClientServerAddress {
    param([string]$InterfaceAlias = '', [string]$AddressFamily = 'IPv4', [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    $entry = $script:DnsStore[$InterfaceAlias]
    if (-not $entry) { return $null }
    return [pscustomobject]@{ ServerAddresses = @($entry[$AddressFamily]) }
}
function Set-DnsClientServerAddress {
    param([string]$InterfaceAlias = '', [int]$InterfaceIndex = 0, [string[]]$ServerAddresses = @(), [switch]$ResetServerAddresses, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:FailDnsSet) { throw 'fallo simulado aplicando DNS' }
    if (-not $InterfaceAlias) {
        $a = $script:Adapters | Where-Object { $_.InterfaceIndex -eq $InterfaceIndex } | Select-Object -First 1
        if ($a) { $InterfaceAlias = $a.Name }
    }
    if ($script:FailDnsAlias -and ($InterfaceAlias -eq $script:FailDnsAlias)) { throw 'fallo simulado de adaptador' }
    if (-not $script:DnsStore.ContainsKey($InterfaceAlias)) { $script:DnsStore[$InterfaceAlias] = @{ 'IPv4' = @(); 'IPv6' = @() } }
    if ($ResetServerAddresses) {
        $script:DnsStore[$InterfaceAlias]['IPv4'] = @()
        $script:DnsStore[$InterfaceAlias]['IPv6'] = @()
        return
    }
    $v4 = @($ServerAddresses | Where-Object { $_ -match '^[0-9.]+$' })
    $v6 = @($ServerAddresses | Where-Object { $_ -match ':' })
    if ($v4.Count -gt 0) { $script:DnsStore[$InterfaceAlias]['IPv4'] = @($v4) }
    if ($v6.Count -gt 0) { $script:DnsStore[$InterfaceAlias]['IPv6'] = @($v6) }
}
function Get-ItemProperty {
    param([string]$Path = '', [string]$Name = '', [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($Path -like '*Tcpip6*') {
        return [pscustomobject]@{ DisabledComponents = $script:Ipv6Disabled }
    }
    return $null
}
function Get-FortressIpv6Status {
    param([string]$AdGuardDir = '', [int]$DnsPort = 53, [int]$ProbeTimeoutMs = 4000)
    $dc = $script:Ipv6Disabled
    $policy = 'Enabled'
    if ($null -ne $dc) {
        try {
            $u = [uint32]([int64]$dc -band 0xFFFFFFFF)
            if (($u -eq 255) -or ($u -eq 0xFFFFFFFF)) { $policy = 'Disabled' }
        } catch { $policy = 'Unknown' }
    }
    $usable = ($policy -eq 'Enabled')
    return [pscustomobject]@{
        Status = $(if ($usable) { 'Operational' } elseif ($policy -eq 'Disabled') { 'Disabled' } else { 'Unknown' })
        Policy = $policy
        DisabledByPolicy = ($policy -eq 'Disabled')
        DisabledComponents = [string]$dc
        HasIpv6Address = $usable
        HasGlobalIpv6 = $usable
        AdGuardListeningOnV6 = $usable
        DnsResolutionV6 = $usable
        ShouldUseLoopback = $usable
        Detail = 'simulado'
    }
}
function Clear-DnsClientCache { }
function Get-Service {
    param([string]$Name = '', [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($Name -eq 'AdGuardHome') { return [pscustomobject]@{ Status = $script:AdguardServiceStatus } }
    return $null
}
function Start-Service {
    param([string]$Name = '', [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:FailStartService) { throw 'fallo simulado start' }
    $script:AdguardServiceStatus = 'Running'
    if ($script:StartMakesHealthy) { $script:AdguardPortUp = $true; $script:AdguardResolves = $true }
}
function Test-AdGuard53 { return [bool]$script:AdguardPortUp }
function Test-AdGuardResolves {
    param([int]$Attempts = 1, [int]$DelaySeconds = 0, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($script:ResolveQueue.Count -gt 0) {
        $v = $script:ResolveQueue[0]
        if ($script:ResolveQueue.Count -gt 1) { $script:ResolveQueue.RemoveAt(0) }
        return [bool]$v
    }
    return [bool]$script:AdguardResolves
}
function Test-TcpPortOpen { param([string]$HostName = '', [int]$Port = 0, [Parameter(ValueFromRemainingArguments=$true)]$Rest) return [bool]$script:TorPortUp }

function Reset-Mocks {
    param([string]$DnsProfile = 'tor', [string]$RulesPreset = 'on')
    $script:RuleStore = @{}
    $all = @(
        'AdGuard_Block_Outbound_DNS_UDP','AdGuard_Block_Outbound_DNS_TCP','AdGuard_Block_Outbound_DOT_853',
        'AdGuard_Block_Outbound_DOQ_853','AdGuard_Block_Outbound_DOH_IPs_TCP','AdGuard_Block_Outbound_DOH_IPs_UDP',
        'AdGuard_Block_Outbound_MDNS',
        'AdGuard_Allow_Unbound_DNS_UDP','AdGuard_Allow_Unbound_DNS_TCP',
        'AdGuard_Block_AdGuard_Direct_DNS_UDP','AdGuard_Block_AdGuard_Direct_DNS_TCP'
    )
    foreach ($n in $all) { $script:RuleStore[$n] = New-MockRuleRecord -Name $n }
    if ($DnsProfile -eq 'privacy') {
        foreach ($n in @('AdGuard_Block_Outbound_DNS_UDP','AdGuard_Block_Outbound_DNS_TCP')) { $script:RuleStore[$n].Enabled = 'False' }
    } else {
        foreach ($n in @('AdGuard_Allow_Unbound_DNS_UDP','AdGuard_Allow_Unbound_DNS_TCP','AdGuard_Block_AdGuard_Direct_DNS_UDP','AdGuard_Block_AdGuard_Direct_DNS_TCP')) { $script:RuleStore[$n].Enabled = 'False' }
    }
    if ($RulesPreset -eq 'absent') { $script:RuleStore = @{} }
    elseif ($RulesPreset -eq 'partial') {
        $keep = @('AdGuard_Block_Outbound_DNS_UDP')
        if ($DnsProfile -eq 'privacy') { $keep = @('AdGuard_Block_Outbound_DOT_853') }
        foreach ($n in @($script:RuleStore.Keys)) { if ($n -notin $keep) { $script:RuleStore.Remove($n) } }
        foreach ($n in @($script:RuleStore.Keys)) { $script:RuleStore[$n].Enabled = 'False' }
    } elseif ($RulesPreset -eq 'partial-disabled') {
        $disabledName = if ($DnsProfile -eq 'privacy') { 'AdGuard_Block_Outbound_DOT_853' } else { 'AdGuard_Block_Outbound_MDNS' }
        $script:RuleStore[$disabledName].Enabled = 'False'
    } elseif ($RulesPreset -eq 'misconfigured') {
        $badName = 'AdGuard_Block_Outbound_MDNS'
        if ($DnsProfile -eq 'privacy') { $badName = 'AdGuard_Block_Outbound_DOH_IPs_TCP' }
        $script:RuleStore[$badName].Port = 1234
    } elseif ($RulesPreset -eq 'privacy-specific-missing') {
        foreach ($n in @('AdGuard_Allow_Unbound_DNS_UDP','AdGuard_Allow_Unbound_DNS_TCP','AdGuard_Block_AdGuard_Direct_DNS_UDP','AdGuard_Block_AdGuard_Direct_DNS_TCP')) {
            if ($script:RuleStore.ContainsKey($n)) { $script:RuleStore.Remove($n) }
        }
    }
    $script:DnsStore = @{ 'Wi-Fi' = @{ 'IPv4' = @('192.168.1.1'); 'IPv6' = @('fe80::1') } }
    $script:Ipv6Disabled = $null
    $script:FailDnsSet = $false
    $script:FailDnsAlias = ''
    $script:StartMakesHealthy = $false
    $script:FailRuleCreate = $false
    $script:AdguardServiceStatus = 'Running'
    $script:AdguardPortUp = $true
    $script:AdguardResolves = $true
    $script:ResolveQueue = New-Object System.Collections.ArrayList
    $script:TorPortUp = $true
    $script:FailStartService = $false
    $script:CreatedRules = @()
    $script:RemovedRules = @()
    $script:DnsProfile = $DnsProfile
    Set-Content -LiteralPath (Join-Path $root 'config\.env') -Value ("DNS_PROFILE=" + $DnsProfile) -Encoding ASCII
    $script:FailOpenAllowed = $false
    $script:DryRun = $false
    $script:Trace = $false
    $script:Restore = $false
    $script:RequestedInterfaces = @()
}

$results = @()
function Assert-Eq {
    param($Actual, $Expected, [string]$Label)
    if ($Actual -ne $Expected) { throw ("ASSERT FAIL {0}: actual={1} expected={2}" -f $Label, $Actual, $Expected) }
    $script:results += ("OK " + $Label + "=" + $Actual)
}

try {
    # 1. perfil tor: estado completo, ausente, parcial, deshabilitada
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    Assert-Eq (Get-FortressRulesState) 'on' 'tor_on'
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'absent'
    Assert-Eq (Get-FortressRulesState) 'absent' 'tor_absent'
    Assert-Eq (Set-FortressRules $true) $true 'tor_recreate_result'
    Assert-Eq (Get-FortressRulesState) 'on' 'tor_recreated_state'
    Assert-Eq (@($script:CreatedRules | Where-Object { $_ -eq 'AdGuard_Block_Outbound_DOH_IPs_TCP' }).Count) 1 'tor_creates_doh'
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'partial-disabled'
    Assert-Eq (Get-FortressRulesState) 'partial' 'tor_partial_disabled'
    Assert-Eq (Set-FortressRules $true) $true 'tor_enable_result'
    Assert-Eq (Get-FortressRulesState) 'on' 'tor_enabled_state'

    # 2. privacy: requiere 5 base + 4 especificas; globales deshabilitadas
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'misconfigured'
    Assert-Eq (Get-FortressRulesState) 'partial' 'tor_misconfigured_state'
    Assert-Eq (Set-FortressRules $true) $true 'tor_misconfigured_repaired'
    Assert-Eq (Get-FortressRulesState) 'on' 'tor_misconfigured_on'
    Assert-Eq (@($script:RemovedRules | Where-Object { $_ -eq 'AdGuard_Block_Outbound_MDNS' }).Count) 1 'tor_misconfigured_removed'

    Reset-Mocks -DnsProfile 'privacy' -RulesPreset 'on'
    Assert-Eq (Get-FortressRulesState) 'on' 'privacy_on'
    Reset-Mocks -DnsProfile 'privacy' -RulesPreset 'privacy-specific-missing'
    Assert-Eq (Get-FortressRulesState) 'partial' 'privacy_missing_specific'
    Assert-Eq (Set-FortressRules $true) $true 'privacy_recreate_result'
    Assert-Eq (Get-FortressRulesState) 'on' 'privacy_recreated_state'
    Reset-Mocks -DnsProfile 'privacy' -RulesPreset 'on'
    $script:RuleStore['AdGuard_Block_Outbound_DNS_UDP'].Enabled = 'True'
    Assert-Eq (Get-FortressRulesState) 'partial' 'privacy_conflict_global'
    Assert-Eq (Set-FortressRules $true) $true 'privacy_disable_conflict_result'
    Assert-Eq (Get-FortressRulesState) 'on' 'privacy_resolved_conflict'

    # 3. fallo al crear regla -> no declara exito
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'absent'
    $script:FailRuleCreate = $true
    Assert-Eq (Set-FortressRules $true) $false 'rule_create_failure_result'
    Assert-Eq (Get-FortressRulesState) 'absent' 'rule_create_failure_state'

    # 4. DNS DHCP cambiado, IPv4 e IPv6, verificacion
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $dnsRes = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
    Assert-Eq $dnsRes.Status 'success' 'dns_success_status'
    Assert-Eq $dnsRes.Success $true 'dns_success_bool'
    Assert-Eq ($dnsRes.Changed -ge 1) $true 'dns_changed_count'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '127.0.0.1' 'dns_v4_applied'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv6']) -join ',') '::1' 'dns_v6_applied'
    # IPv6 deshabilitada por politica
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $script:Ipv6Disabled = 255
    $dnsRes2 = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
    Assert-Eq $dnsRes2.Status 'success' 'dns_ipv6_disabled_status'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv6']) -join ',') 'fe80::1' 'dns_ipv6_disabled_untouched'
    # fallo total al aplicar DNS
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $script:FailDnsSet = $true
    $dnsRes3 = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
    Assert-Eq $dnsRes3.Status 'failure' 'dns_failure_status'
    Assert-Eq $dnsRes3.Success $false 'dns_failure_bool'
    # restauracion parcial (reglas ok, DNS falla)
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'partial-disabled'
    $script:FailDnsSet = $true
    $rep = Invoke-FailsafeRestoreReport -Context 'test'
    Assert-Eq $rep.Result.Status 'partial' 'restore_partial_status'
    Assert-Eq $rep.ExitCode 2 'restore_partial_exit'
    Assert-Eq (@($rep.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_RESTORE_PARTIAL') $true 'restore_partial_alert'
    # restauracion fallida (reglas sin crear + DNS falla)
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'absent'
    $script:FailRuleCreate = $true
    $script:FailDnsSet = $true
    $rep2 = Invoke-FailsafeRestoreReport -Context 'test'
    Assert-Eq $rep2.Result.Status 'failure' 'restore_failed_status'
    Assert-Eq $rep2.ExitCode 1 'restore_failed_exit'
    Assert-Eq (@($rep2.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_RESTORE_FAILED') $true 'restore_failed_alert'

    # 5. AdGuard caido: fail-closed aplica reglas y DNS
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'partial'
    $script:AdguardPortUp = $false
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Stopped'
    $script:FailStartService = $true
    $cyc = Invoke-FailsafeCycle
    Assert-Eq $cyc.ExitCode 0 'failclosed_cycle_exit'
    Assert-Eq ($script:RuleStore.Values | Where-Object { $_.Enabled -eq 'True' } | Measure-Object).Count 7 'failclosed_rules_enabled'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '127.0.0.1' 'failclosed_v4_loopback'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv6']) -join ',') '::1' 'failclosed_v6_loopback'
    Assert-Eq (@($cyc.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_FAILCLOSED') $true 'failclosed_alert'

    # 6. AdGuard detenido pero arranca y resuelve de verdad -> restaura fortaleza
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'partial'
    $script:AdguardPortUp = $false
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Stopped'
    $script:FailStartService = $false
    $script:StartMakesHealthy = $true
    $cycStart = Invoke-FailsafeCycle
    Assert-Eq $cycStart.ExitCode 0 'adguard_restarted_exit'
    Assert-Eq (Get-FortressRulesState) 'on' 'adguard_restarted_rules'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '127.0.0.1' 'adguard_restarted_dns'

    # 6b. AdGuard arranca pero NO resuelve -> fail-closed, no restauracion falsa
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'partial'
    $script:AdguardPortUp = $false
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Stopped'
    $script:FailStartService = $false
    $script:StartMakesHealthy = $false
    $cycBadStart = Invoke-FailsafeCycle
    Assert-Eq $cycBadStart.ExitCode 0 'adguard_start_no_dns_exit'
    Assert-Eq (Get-FortressRulesState) 'on' 'adguard_start_no_dns_rules'
    Assert-Eq (@($cycBadStart.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_FAILCLOSED') $true 'adguard_start_no_dns_failclosed'

    # 6c. Tor detenido con AdGuard sin resolver (perfil privacy/Unbound caido) -> fail-closed
    Reset-Mocks -DnsProfile 'privacy' -RulesPreset 'on'
    $script:AdguardPortUp = $true
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Running'
    $script:TorPortUp = $false
    $cycTorDown = Invoke-FailsafeCycle
    Assert-Eq $cycTorDown.ExitCode 0 'tor_down_cycle_exit'
    Assert-Eq (@($script:RuleStore.Values | Where-Object { $_.Enabled -eq 'True' }).Count) 9 'tor_down_privacy_rules_on'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '127.0.0.1' 'tor_down_loopback'
    Assert-Eq (@($cycTorDown.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_FAILCLOSED') $true 'tor_down_failclosed'

    # 6d. Tor lento: ronda extra de resolucion recupera y restaura sin emergencia
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'partial'
    $script:AdguardPortUp = $true
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Running'
    $script:TorPortUp = $true
    $script:ResolveQueue = New-Object System.Collections.ArrayList
    [void]$script:ResolveQueue.Add($false)
    [void]$script:ResolveQueue.Add($true)
    $cycSlowTor = Invoke-FailsafeCycle
    Assert-Eq $cycSlowTor.ExitCode 0 'tor_slow_recovery_exit'
    Assert-Eq (Get-FortressRulesState) 'on' 'tor_slow_recovery_rules'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '127.0.0.1' 'tor_slow_recovery_dns'
    Assert-Eq (@($cycSlowTor.Alerts).Count) 0 'tor_slow_recovery_no_alert'

    # 6e. Unbound ausente en privacy: no se declara reglas OK; restauracion parcial (exit 2)
    Reset-Mocks -DnsProfile 'privacy' -RulesPreset 'on'
    $ubFake = Join-Path $root 'unbound\unbound.exe'
    Move-Item -LiteralPath $ubFake -Destination ($ubFake + '.bak') -Force
    try {
        $script:AdguardPortUp = $false
        $script:AdguardResolves = $false
        $script:AdguardServiceStatus = 'Stopped'
        $script:FailStartService = $true
        $cycNoUnbound = Invoke-FailsafeCycle
        Assert-Eq $cycNoUnbound.ExitCode 2 'unbound_missing_partial_exit'
        Assert-Eq (@($cycNoUnbound.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_RESTORE_PARTIAL') $true 'unbound_missing_partial_alert'
        Assert-Eq (@($cycNoUnbound.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_FAILCLOSED') $true 'unbound_missing_failclosed_alert'
    } finally {
        if (Test-Path -LiteralPath ($ubFake + '.bak')) { Move-Item -LiteralPath ($ubFake + '.bak') -Destination $ubFake -Force }
    }

    # 6f. DNS ajeno puesto por DHCP sin ForceFortress -> no se verifica ni declara exito
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $script:DnsStore = @{ 'Wi-Fi' = @{ 'IPv4' = @('8.8.8.8'); 'IPv6' = @('fe80::1') } }
    $dnsForeign = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1')
    Assert-Eq $dnsForeign.Status 'failure' 'dns_foreign_failure_status'
    Assert-Eq $dnsForeign.Success $false 'dns_foreign_failure_bool'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '8.8.8.8' 'dns_foreign_untouched'

    # 6g. Dos adaptadores, uno falla -> restauracion parcial con lista de fallidos
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $script:Adapters = @(
        [pscustomobject]@{ Name = 'Wi-Fi'; InterfaceIndex = 1; Status = 'Up'; InterfaceDescription = 'Intel Wi-Fi' },
        [pscustomobject]@{ Name = 'Ethernet'; InterfaceIndex = 2; Status = 'Up'; InterfaceDescription = 'Realtek Ethernet' }
    )
    $script:DnsStore = @{
        'Wi-Fi' = @{ 'IPv4' = @('192.168.1.1'); 'IPv6' = @('fe80::1') }
        'Ethernet' = @{ 'IPv4' = @('192.168.1.2'); 'IPv6' = @('fe80::2') }
    }
    $script:FailDnsAlias = 'Ethernet'
    $dnsPartial = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
    Assert-Eq $dnsPartial.Status 'partial' 'dns_two_adapters_partial'
    Assert-Eq $dnsPartial.Success $false 'dns_two_adapters_partial_bool'
    Assert-Eq (@($dnsPartial.FailedAdapters) -join ',') 'Ethernet' 'dns_two_adapters_failed'
    Assert-Eq (@($dnsPartial.VerifiedAdapters) -join ',') 'Wi-Fi' 'dns_two_adapters_verified'
    $script:Adapters = @([pscustomobject]@{ Name = 'Wi-Fi'; InterfaceIndex = 1; Status = 'Up'; InterfaceDescription = 'Intel Wi-Fi' })

    # 7. fail-open solo opt-in
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $script:DnsStore = @{ 'Wi-Fi' = @{ 'IPv4' = @('127.0.0.1'); 'IPv6' = @('::1') } }
    $script:AdguardPortUp = $false
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Stopped'
    $script:FailStartService = $true
    $script:FailOpenAllowed = $true
    $cyc2 = Invoke-FailsafeCycle
    Assert-Eq $cyc2.ExitCode 0 'emergency_cycle_exit'
    Assert-Eq (@($script:DnsStore['Wi-Fi']['IPv4']) -join ',') '1.1.1.1,1.0.0.1' 'emergency_dns'
    Assert-Eq (@($script:RuleStore.Values | Where-Object { $_.Enabled -eq 'True' }).Count) 0 'emergency_rules_off'
    Assert-Eq (@($cyc2.Alerts | ForEach-Object { $_.Code }) -contains 'FAILSAFE_EMERGENCY') $true 'emergency_alert'

    # 8. residencia de alertas: main libera cerrojo antes de Send-FortressAlert
    Reset-Mocks -DnsProfile 'tor' -RulesPreset 'on'
    $script:AdguardPortUp = $false
    $script:AdguardResolves = $false
    $script:AdguardServiceStatus = 'Running'
    $script:FailOpenAllowed = $false
    $script:Order = @()
    function New-FortressSharedMutex {
        param([string]$Name)
        $obj = [pscustomobject]@{ Name = $Name }
        $obj | Add-Member -MemberType ScriptMethod -Name WaitOne -Value { param($t) return $true }
        $obj | Add-Member -MemberType ScriptMethod -Name ReleaseMutex -Value { }
        $obj | Add-Member -MemberType ScriptMethod -Name Dispose -Value { }
        return $obj
    }
    function Enter-FortressStateLock { param([int]$TimeoutMs = 15000) $script:Order += 'LOCK_ACQUIRED'; return $true }
    function Exit-FortressStateLock { $script:Order += 'LOCK_RELEASED' }
    function Send-FortressAlert {
        param([string]$Code, [string]$Level = 'WARN', [string]$Message = '', [string]$AdGuardDir = '', [switch]$Force)
        $script:Order += ('ALERT_' + $Code)
        return [pscustomobject]@{ Sent = $true }
    }
    $mainCode = Invoke-FailsafeMain
    Assert-Eq $mainCode 0 'main_failclosed_exit'
    $lockIdx = [Array]::IndexOf($script:Order, 'LOCK_RELEASED')
    $alertIdx = -1
    for ($i = 0; $i -lt $script:Order.Count; $i++) { if ($script:Order[$i] -like 'ALERT_*') { $alertIdx = $i; break } }
    Assert-Eq (($lockIdx -ge 0) -and ($alertIdx -gt $lockIdx)) $true 'alert_after_lock_release'
    Assert-Eq ($script:Order -join '|') 'LOCK_ACQUIRED|LOCK_RELEASED|ALERT_FAILSAFE_FAILCLOSED' 'alert_order_exact'

    $results | ForEach-Object { Write-Output $_ }
    Write-Output 'ALL_FAILSAFE_TESTS_OK'
} catch {
    Write-Output ('TEST_ERROR: ' + $_.Exception.Message + ' | ' + $_.ScriptStackTrace)
    $results | ForEach-Object { Write-Output $_ }
    exit 1
} finally {
    try { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue } catch { }
}
