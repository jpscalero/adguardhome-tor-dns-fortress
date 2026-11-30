#Requires -Version 5.1
<#
.SYNOPSIS
    Analizador en tiempo real de la fortaleza DNS.

.DESCRIPTION
    Comprueba cada ciclo:
      - Servicios AdGuardHome, tor y GoodbyeDPI.
      - DNS real por UDP y TCP en 127.0.0.1:53.
      - DNSPort de Tor 5350 y puente DoH 5336 (solo si AdGuard lo usa).
      - DNS del sistema en todos los adaptadores no-loopback.
      - Reglas anti-fuga, heartbeat del watchdog, CPU, RAM y disco.
      - Conexiones directas de AdGuard a Internet.

    Repara de forma controlada: arranca servicios, reaplica 127.0.0.1,
    reactiva reglas, reinicia AdGuard tras dos fallos y, si el puente 5336
    esta configurado pero roto, cambia el upstream al DNSPort 5350 si este
    responde.

    Estado: data\analyzer-state.json
    Eventos: data\analyzer-events.jsonl
    Log: analyzer.log
    Correo local: data\private-mail\*.eml
    SMTP opcional: config\alert-email.json (contrasena DPAPI, ver alert-email.ps1)

.PARAMETER Once
    Ejecuta un solo ciclo y termina. Es el modo de la tarea programada.

.PARAMETER NoRepair
    Solo analiza; no modifica servicios, DNS, firewall ni configuracion.

.PARAMETER NoEmail
    No intenta enviar por SMTP. El .eml local se sigue generando.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once
#>

[CmdletBinding()]
param(
    [string]$AdGuardDir = '',
    [int]$IntervalSeconds = 60,
    [switch]$Once,
    [switch]$NoRepair,
    [switch]$NoEmail
)

$ErrorActionPreference = 'Continue'

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }
$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper } else { Write-Error 'Falta fortress-health.ps1'; exit 2 }

if (-not $AdGuardDir) {
    $AdGuardDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

$dataDir = Join-Path $AdGuardDir 'data'
if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
$statePath = Join-Path $dataDir 'analyzer-state.json'
$eventsPath = Join-Path $dataDir 'analyzer-events.jsonl'
$logPath = Join-Path $AdGuardDir 'analyzer.log'
$configPath = Join-Path $AdGuardDir 'AdGuardHome.yaml'
$emailScript = Join-Path $AdGuardDir 'alert-email.ps1'

function Write-AnalyzerLog {
    param([string]$Level, [string]$Message)
    try {
        if ((Test-Path $logPath) -and ((Get-Item $logPath).Length -gt 2MB)) {
            $old = $logPath + '.old.log'
            if (Test-Path $old) { Remove-Item $old -Force -ErrorAction SilentlyContinue }
            Move-Item $logPath $old -Force -ErrorAction SilentlyContinue
        }
        $line = '[{0}] [{1}] {2}' -f ([DateTime]::UtcNow.ToString('o')), $Level, $Message
        Add-Content -Path $logPath -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue
    } catch { }
}

function Add-AnalyzerEvent {
    param([string]$Code, [string]$Level = 'INFO', [string]$Message = '', [hashtable]$Data = @{})
    try {
        if ((Test-Path $eventsPath) -and ((Get-Item $eventsPath).Length -gt 2MB)) {
            $old = $eventsPath + '.old'
            if (Test-Path $old) { Remove-Item $old -Force -ErrorAction SilentlyContinue }
            Move-Item $eventsPath $old -Force -ErrorAction SilentlyContinue
        }
        $event = [ordered]@{
            ts = [DateTime]::UtcNow.ToString('o')
            level = $Level
            code = $Code
            message = $Message
            data = $Data
        }
        Add-Content -Path $eventsPath -Value ($event | ConvertTo-Json -Compress -Depth 8) -Encoding UTF8
    } catch { }
}

function Get-DnsUpstreams {
    if (-not (Test-Path $configPath)) { return @() }
    $list = New-Object System.Collections.Generic.List[string]
    $inside = $false
    foreach ($line in (Get-Content -Path $configPath -ErrorAction SilentlyContinue)) {
        if ($line -match '^  upstream_dns:\s*$') { $inside = $true; continue }
        if ($inside) {
            if ($line -match '^    -\s*(.+?)\s*$') {
                $value = $matches[1].Trim()
                $value = $value.Trim("'").Trim('"')
                [void]$list.Add($value)
                continue
            }
            if ($line -match '^\S' -or $line -match '^  [A-Za-z_]+:') { break }
        }
    }
    return @($list.ToArray())
}

function Get-FortressAdapters {
    return @(Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -ne 'Not Present' -and
        $_.InterfaceDescription -notlike '*Loopback*' -and
        $_.Name -notlike 'Loopback*' -and
        @(Get-NetIPAddress -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue).Count -gt 0
    })
}

function Get-SystemDnsState {
    param([object[]]$Adapters)
    $bad = New-Object System.Collections.Generic.List[string]
    foreach ($a in $Adapters) {
        $servers = @()
        try {
            $cfg = Get-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
            if ($cfg) { $servers = @($cfg.ServerAddresses) }
        } catch { }
        if ($servers -notcontains '127.0.0.1') { [void]$bad.Add([string]$a.Name) }
    }
    return @($bad.ToArray())
}

function Get-FirewallState {
    $names = @(
        'AdGuard_Block_Outbound_DNS_UDP',
        'AdGuard_Block_Outbound_DNS_TCP',
        'AdGuard_Block_Outbound_DOT_853',
        'AdGuard_Block_Outbound_MDNS'
    )
    $disabled = New-Object System.Collections.Generic.List[string]
    foreach ($name in $names) {
        $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
        if ($rule -and $rule.Enabled -ne 'True') { [void]$disabled.Add($name) }
    }
    return @($disabled.ToArray())
}

function Set-SystemDnsLoopback {
    param([object[]]$Adapters)
    $changed = 0
    foreach ($a in $Adapters) {
        try {
            Set-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -ServerAddresses @('127.0.0.1') -ErrorAction Stop
            $changed++
        } catch { Write-AnalyzerLog 'WARN' ('No se pudo fijar DNS en {0}: {1}' -f $a.Name, $_.Exception.Message) }
    }
    if ($changed -gt 0) { Clear-DnsClientCache -ErrorAction SilentlyContinue }
    return $changed
}

function Repair-UpstreamToTorDns {
    param([string]$Reason)
    if (-not (Test-Path $configPath)) { return $false }
    $content = Get-Content -Path $configPath -Raw -ErrorAction SilentlyContinue
    if ($content -notmatch '127\.0\.0\.1:5336') { return $false }
    $backup = $configPath + '.bak-analyzer-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item $configPath $backup -Force -ErrorAction SilentlyContinue
    $newContent = $content -replace '127\.0\.0\.1:5336', '127.0.0.1:5350'
    [System.IO.File]::WriteAllText($configPath, $newContent, (New-Object System.Text.UTF8Encoding($false)))
    $check = & (Join-Path $AdGuardDir 'AdGuardHome.exe') --check-config -c $configPath 2>&1
    if ($LASTEXITCODE -ne 0) {
        Copy-Item $backup $configPath -Force -ErrorAction SilentlyContinue
        Write-AnalyzerLog 'ERROR' ('El YAML con 5350 no valida; restaurado. ' + (($check | Out-String).Trim()))
        return $false
    }
    Restart-Service -Name 'AdGuardHome' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 5
    Write-AnalyzerLog 'HEAL' ('Upstream 5336 sustituido por 5350: ' + $Reason)
    Add-AnalyzerEvent -Code 'UPSTREAM_REPAIR' -Level 'WARN' -Message 'Puente 5336 roto; AdGuard pasa a Tor DNSPort 5350.' -Data @{ backup = $backup }
    return $true
}

function Send-FortressAlert {
    param([string]$Status, [string]$Body, [string[]]$Issues)
    $safeBody = $Body + "`r`n`r`n---`r`nGenerado por fortress-analyzer.ps1; no incluye secretos.`r`n"
    $eml = $null
    if (Test-Path $emailScript) {
        try {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $emailScript -SaveEmlOnly -Subject ('[Fortaleza] ' + $Status) -Body $safeBody 2>&1 | Out-Null
            $eml = @(Get-ChildItem (Join-Path $dataDir 'private-mail') -Filter '*.eml' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
        } catch { }
    }
    $sent = $false
    $hasConfig = Test-Path (Join-Path $AdGuardDir 'config\alert-email.json')
    if ((-not $NoEmail) -and $hasConfig -and (Test-Path $emailScript)) {
        try {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $emailScript -Send -Subject ('[Fortaleza] ' + $Status) -Body $safeBody 2>&1 | Out-Null
            $sent = ($LASTEXITCODE -eq 0)
        } catch { $sent = $false }
    }
    Add-AnalyzerEvent -Code 'ALERT' -Level ($(if ($Status -eq 'healthy') { 'INFO' } else { 'WARN' })) -Message $Status -Data @{
        issues = @($Issues)
        eml = $(if ($eml -and $eml.Count -gt 0) { $eml[0].FullName } else { $null })
        smtpSent = $sent
    }
}

function Invoke-AnalyzerCycle {
    param([switch]$Repair)
    $now = [DateTime]::UtcNow
    $adapters = @(Get-FortressAdapters)
    $badDns = @(Get-SystemDnsState -Adapters $adapters)
    $disabledFw = @(Get-FirewallState)
    $upstreams = @(Get-DnsUpstreams)
    $bridgeRequired = @($upstreams | Where-Object { $_ -match '5336' }).Count -gt 0

    $aghStatus = Get-FortressServiceStatus -Name 'AdGuardHome'
    $torStatus = Get-FortressServiceStatus -Name 'tor'
    $gdStatus = Get-FortressServiceStatus -Name 'GoodbyeDPI'
    $dnsUdp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000
    $dnsTcp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000 -Tcp
    $torPort = Test-FortressTcpPort -Server '127.0.0.1' -Port 9050 -TimeoutMs 1500
    $torDns = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5350 -TimeoutMs 7000
    $bridgePort = Test-FortressTcpPort -Server '127.0.0.1' -Port 5336 -TimeoutMs 1500
    $bridgeDns = $null
    if ($bridgePort) { $bridgeDns = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5336 -TimeoutMs 7000 }
    $bridgeHealthy = [bool]($bridgePort -and $bridgeDns -and $bridgeDns.Success)

    $issues = New-Object System.Collections.Generic.List[string]
    $warnings = New-Object System.Collections.Generic.List[string]
    if ($aghStatus -ne 'Running') { [void]$issues.Add('AdGuardHome no esta Running') }
    if (-not $dnsUdp.Success) { [void]$issues.Add('DNS UDP 53 falla: ' + $dnsUdp.Error) }
    if (-not $dnsTcp.Success) { [void]$issues.Add('DNS TCP 53 falla: ' + $dnsTcp.Error) }
    if ($torStatus -ne 'Running') { [void]$issues.Add('tor no esta Running') }
    if (-not $torPort) { [void]$issues.Add('Tor SOCKS 9050 no escucha') }
    if (-not $torDns.Success) { [void]$issues.Add('Tor DNSPort 5350 no resuelve') }
    if ($bridgeRequired -and -not $bridgeHealthy) { [void]$issues.Add('Puente 5336 configurado pero no resuelve') }
    if ($badDns.Count -gt 0) { [void]$issues.Add('Adaptadores sin 127.0.0.1: ' + ($badDns -join ', ')) }
    if ($disabledFw.Count -gt 0) { [void]$warnings.Add('Reglas anti-fuga desactivadas: ' + ($disabledFw -join ', ')) }
    if ($gdStatus -ne 'Running') { [void]$warnings.Add('GoodbyeDPI no esta Running') }

    $heartbeatAge = $null
    $heartbeat = Join-Path $AdGuardDir 'watchdog.heartbeat'
    if (Test-Path $heartbeat) {
        $heartbeatAge = [int]((Get-Date) - (Get-Item $heartbeat).LastWriteTime).TotalSeconds
        if ($heartbeatAge -gt 180) { [void]$warnings.Add('Watchdog heartbeat antiguo: ' + $heartbeatAge + ' s') }
    } else {
        [void]$warnings.Add('Falta watchdog.heartbeat')
    }

    $cpu = $null; $ram = $null; $disk = $null
    try { $cpu = [int](Get-CimInstance Win32_Processor -ErrorAction Stop | Measure-Object LoadPercentage -Average).Average } catch { }
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        if ($os.TotalVisibleMemorySize -gt 0) { $ram = [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100, 1) }
    } catch { }
    try {
        $d = Get-PSDrive -Name C -ErrorAction Stop
        $used = $d.Used; $free = $d.Free
        if (($used + $free) -gt 0) { $disk = [math]::Round(($free / ($used + $free)) * 100, 1) }
    } catch { }
    if ($cpu -ne $null -and $cpu -ge 95) { [void]$warnings.Add('CPU alta: ' + $cpu + '%') }
    if ($ram -ne $null -and $ram -ge 95) { [void]$warnings.Add('RAM alta: ' + $ram + '%') }
    if ($disk -ne $null -and $disk -le 5) { [void]$warnings.Add('Disco C bajo: ' + $disk + '% libre') }

    $ipv6Disabled = $true
    try {
        $dc = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters' -Name DisabledComponents -ErrorAction SilentlyContinue).DisabledComponents
        if ($null -ne $dc -and $dc -ne 255) { $ipv6Disabled = $false }
    } catch { }
    if (-not $ipv6Disabled) {
        $v6External = @(Get-DnsClientServerAddress -AddressFamily IPv6 -ErrorAction SilentlyContinue | Where-Object {
            $_.ServerAddresses -and ($_.ServerAddresses -notcontains '::1') -and ($_.InterfaceAlias -notlike 'Loopback*')
        })
        if ($v6External.Count -gt 0) { [void]$warnings.Add('DNS IPv6 externo en ' + $v6External.Count + ' adaptador(es)') }
    }

    $repairs = New-Object System.Collections.Generic.List[string]
    if ($Repair) {
        if ($badDns.Count -gt 0) {
            $n = Set-SystemDnsLoopback -Adapters $adapters
            if ($n -gt 0) { [void]$repairs.Add('DNS 127.0.0.1 reaplicado en ' + $n + ' adaptador(es)') }
        }
        foreach ($svc in @('tor','GoodbyeDPI','AdGuardHome')) {
            $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
            if ($s -and $s.Status -ne 'Running') {
                try { Start-Service -Name $svc -ErrorAction Stop; [void]$repairs.Add('Servicio ' + $svc + ' arrancado') } catch { }
            }
        }
        if ($disabledFw.Count -gt 0) {
            foreach ($name in $disabledFw) { try { Enable-NetFirewallRule -Name $name -ErrorAction Stop; [void]$repairs.Add('Regla reactivada: ' + $name) } catch { } }
        }
        if (-not $dnsUdp.Success -or -not $dnsTcp.Success) {
            $previous = $null
            try { if (Test-Path $statePath) { $previous = Get-Content $statePath -Raw | ConvertFrom-Json } } catch { }
            $fails = if ($previous -and $previous.adguardFailures) { [int]$previous.adguardFailures + 1 } else { 1 }
            if ($fails -ge 2) {
                try {
                    Restart-Service -Name 'AdGuardHome' -Force -ErrorAction Stop
                    [void]$repairs.Add('AdGuardHome reiniciado tras ' + $fails + ' fallos')
                    Start-Sleep -Seconds 5
                    $dnsUdp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000
                    $dnsTcp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000 -Tcp
                } catch { }
            }
        }
        if ($bridgeRequired -and -not $bridgeHealthy -and $torDns.Success) {
            if (Repair-UpstreamToTorDns -Reason 'El puente 5336 no responde y 5350 si.') {
                [void]$repairs.Add('Upstream cambiado a 127.0.0.1:5350')
                $dnsUdp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000
                $dnsTcp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000 -Tcp
            }
        }
        Clear-DnsClientCache -ErrorAction SilentlyContinue
    }

    if ($repairs.Count -gt 0) {
        foreach ($r in $repairs) { Write-AnalyzerLog 'HEAL' $r }
    }
    $healthy = ($issues.Count -eq 0)
    $status = if ($healthy) { 'healthy' } else { 'degraded' }

    $previousState = $null
    try { if (Test-Path $statePath) { $previousState = Get-Content $statePath -Raw | ConvertFrom-Json } } catch { }
    $alertKey = (($issues + $warnings) -join '|')
    $shouldAlert = $false
    if (-not $previousState) { $shouldAlert = $true }
    elseif ([string]$previousState.status -ne $status) { $shouldAlert = $true }
    elseif ([string]$previousState.alertKey -ne $alertKey) { $shouldAlert = $true }
    elseif ($previousState.lastAlertAt) {
        try { if (((Get-Date).ToUniversalTime() - [DateTime]::Parse($previousState.lastAlertAt).ToUniversalTime()).TotalMinutes -ge 30) { $shouldAlert = $true } } catch { }
    }

    $state = [ordered]@{
        version = '2.0.5'
        lastRun = $now.ToString('o')
        status = $status
        healthy = $healthy
        alertKey = $alertKey
        issues = @($issues)
        warnings = @($warnings)
        repairs = @($repairs)
        services = [ordered]@{ adguard = $aghStatus; tor = $torStatus; goodbyedpi = $gdStatus }
        dns = [ordered]@{ udp = $dnsUdp; tcp = $dnsTcp; torDns = $torDns; bridge = $bridgeDns }
        upstreams = @($upstreams)
        bridgeRequired = $bridgeRequired
        badDnsAdapters = @($badDns)
        disabledFirewallRules = @($disabledFw)
        heartbeatAgeSeconds = $heartbeatAge
        metrics = [ordered]@{ cpuPercent = $cpu; ramPercent = $ram; diskFreePercent = $disk; ipv6Disabled = $ipv6Disabled }
        lastAlertAt = $(if ($shouldAlert) { $now.ToString('o') } else { $previousState.lastAlertAt })
    }
    if (Test-Path $statePath) { $state['adguardFailures'] = $(if ($dnsUdp.Success -and $dnsTcp.Success) { 0 } elseif ($previousState -and $previousState.adguardFailures) { [int]$previousState.adguardFailures + 1 } else { 1 }) }
    else { $state['adguardFailures'] = $(if ($dnsUdp.Success -and $dnsTcp.Success) { 0 } else { 1 }) }
    try {
        $tmp = $statePath + '.tmp'
        [System.IO.File]::WriteAllText($tmp, ($state | ConvertTo-Json -Depth 10), (New-Object System.Text.UTF8Encoding($false)))
        Move-Item $tmp $statePath -Force
    } catch { }

    if ($shouldAlert) {
        $body = New-Object System.Collections.Generic.List[string]
        [void]$body.Add('Estado: ' + $status)
        [void]$body.Add('Fecha UTC: ' + $now.ToString('o'))
        [void]$body.Add('AdGuard: ' + $aghStatus + ' | DNS UDP=' + $dnsUdp.Success + ' TCP=' + $dnsTcp.Success)
        [void]$body.Add('Tor: ' + $torStatus + ' | SOCKS=' + $torPort + ' | DNSPort5350=' + $torDns.Success)
        [void]$body.Add('Upstreams: ' + ($upstreams -join ', '))
        [void]$body.Add('Adaptadores sin 127.0.0.1: ' + $(if ($badDns.Count) { $badDns -join ', ' } else { 'ninguno' }))
        [void]$body.Add('CPU=' + $cpu + '% RAM=' + $ram + '% DiscoLibre=' + $disk + '%')
        if ($issues.Count -gt 0) { [void]$body.Add(''); [void]$body.Add('Incidencias:'); foreach ($i in $issues) { [void]$body.Add('- ' + $i) } }
        if ($warnings.Count -gt 0) { [void]$body.Add(''); [void]$body.Add('Avisos:'); foreach ($w in $warnings) { [void]$body.Add('- ' + $w) } }
        if ($repairs.Count -gt 0) { [void]$body.Add(''); [void]$body.Add('Reparaciones:'); foreach ($r in $repairs) { [void]$body.Add('- ' + $r) } }
        try { Send-FortressAlert -Status $status -Body ($body -join "`r`n") -Issues @($issues) } catch { Write-AnalyzerLog 'ERROR' ('Alerta: ' + $_.Exception.Message) }
    }

    Write-AnalyzerLog 'INFO' ('Ciclo: ' + $status + '; issues=' + $issues.Count + '; repairs=' + $repairs.Count)
    return $state
}

$mutex = New-Object System.Threading.Mutex($false, 'Local\FortressAnalyzer')
$acquired = $false
try {
    $acquired = $mutex.WaitOne(0)
    if (-not $acquired) { exit 0 }
    do {
        $result = Invoke-AnalyzerCycle -Repair:(-not $NoRepair)
        Write-Host ('[' + $result.lastRun + '] ' + $result.status + ' | issues=' + @($result.issues).Count + ' | repairs=' + @($result.repairs).Count)
        if ($Once) { break }
        Start-Sleep -Seconds ([math]::Max(15, $IntervalSeconds))
    } while ($true)
} finally {
    if ($acquired) { try { $mutex.ReleaseMutex() } catch { } }
    $mutex.Dispose()
}
exit 0
