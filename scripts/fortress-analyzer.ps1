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
    reactiva reglas, reinicia el puente 5336 o AdGuard tras fallos confirmados.
    Por defecto conserva el upstream 5336 (DNSSEC + HTTPS/TXT/SRV) y solo
    reescribe a 5350 si se solicita explicitamente con -AllowUpstreamFallback.

    Estado: data\analyzer-state.json
    Eventos: data\analyzer-events.jsonl
    Log: analyzer.log

.PARAMETER Once
    Ejecuta un solo ciclo y termina. Es el modo de la tarea programada.

.PARAMETER NoRepair
    Solo analiza; no modifica servicios, DNS, firewall ni configuracion.

.PARAMETER AllowUpstreamFallback
    Si el puente 5336 falla durante 3 ciclos seguidos y 5350 responde, permite
    sustituir 127.0.0.1:5336 por 127.0.0.1:5350 en AdGuardHome.yaml.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once
#>

[CmdletBinding()]
param(
    [string]$AdGuardDir = '',
    [int]$IntervalSeconds = 60,
    [switch]$Once,
    [switch]$NoRepair,
    [switch]$AllowUpstreamFallback
)

$ErrorActionPreference = 'Continue'
$script:AllowUpstreamFallback = [bool]$AllowUpstreamFallback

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
        $eventRecord = [ordered]@{
            ts = [DateTime]::UtcNow.ToString('o')
            level = $Level
            code = $Code
            message = $Message
            data = $Data
        }
        Add-Content -Path $eventsPath -Value ($eventRecord | ConvertTo-Json -Compress -Depth 8) -Encoding UTF8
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
    $activeProfile = if (Get-Command Get-FortressDnsProfile -ErrorAction SilentlyContinue) {
        Get-FortressDnsProfile -AdGuardDir $AdGuardDir
    } else {
        'tor'
    }
    $names = New-Object System.Collections.Generic.List[string]
    if ($activeProfile -eq 'privacy') {
        [void]$names.Add('AdGuard_Block_AdGuard_Direct_DNS_UDP')
        [void]$names.Add('AdGuard_Block_AdGuard_Direct_DNS_TCP')
    } else {
        [void]$names.Add('AdGuard_Block_Outbound_DNS_UDP')
        [void]$names.Add('AdGuard_Block_Outbound_DNS_TCP')
    }
    foreach ($r in @(
        'AdGuard_Block_Outbound_DOT_853',
        'AdGuard_Block_Outbound_DOQ_853',
        'AdGuard_Block_Outbound_DOH_IPs_TCP',
        'AdGuard_Block_Outbound_DOH_IPs_UDP',
        'AdGuard_Block_Outbound_MDNS'
    )) {
        [void]$names.Add($r)
    }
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

function Test-AnalyzerCooldown {
    param([string]$IsoTimestamp, [int]$Seconds = 300)
    if (-not $IsoTimestamp) { return $true }
    try {
        $parsed = [DateTime]::Parse($IsoTimestamp).ToUniversalTime()
        return (([DateTime]::UtcNow - $parsed).TotalSeconds -ge $Seconds)
    } catch {
        return $true
    }
}

function Get-AdGuardDirectConnections {
    $leaks = New-Object System.Collections.Generic.List[string]
    try {
        $aghProcs = @(Get-Process -Name 'AdGuardHome' -ErrorAction SilentlyContinue)
        if ($aghProcs.Count -eq 0) { return @() }
        $pids = @($aghProcs | ForEach-Object { $_.Id })
        $conns = @(Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue | Where-Object {
            ($_.OwningProcess -in $pids) -and
            ($_.RemotePort -in @(53, 443, 853)) -and
            ($_.RemoteAddress -notmatch '^(127\.|::1$|0\.0\.0\.0$|::)')
        })
        foreach ($c in $conns) {
            [void]$leaks.Add(('{0}:{1}' -f $c.RemoteAddress, $c.RemotePort))
        }
    } catch { }
    return @($leaks.ToArray())
}

function Repair-UpstreamToTorDns {
    param([string]$Reason)
    if (-not (Test-Path $configPath)) { return $false }
    $aghExe = Join-Path $AdGuardDir 'AdGuardHome.exe'
    $content = Get-Content -Path $configPath -Raw -ErrorAction SilentlyContinue
    if ($content -notmatch '127\.0\.0\.1:5336') { return $false }
    $newContent = $content -replace '127\.0\.0\.1:5336', '127.0.0.1:5350'

    if (Test-Path $aghExe) {
        $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ('agh-analyzer-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
        $candidatePath = Join-Path $tempDir 'AdGuardHome.yaml'
        try {
            [System.IO.File]::WriteAllText($candidatePath, $newContent, (New-Object System.Text.UTF8Encoding($false)))
            $check = & $aghExe --check-config -c $candidatePath -w $tempDir 2>&1
            if ($LASTEXITCODE -ne 0) {
                Write-AnalyzerLog 'ERROR' ('El YAML candidato con 5350 no valida; no se aplica. ' + (($check | Out-String).Trim()))
                return $false
            }
        } finally {
            Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    $backup = $configPath + '.bak-analyzer-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item $configPath $backup -Force -ErrorAction SilentlyContinue
    Stop-Service -Name 'AdGuardHome' -Force -ErrorAction SilentlyContinue
    try {
        $svcWait = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
        if ($svcWait) { $svcWait.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(15)) }
    } catch { Start-Sleep -Seconds 2 }
    [System.IO.File]::WriteAllText($configPath, $newContent, (New-Object System.Text.UTF8Encoding($false)))
    Start-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 5
    Write-AnalyzerLog 'HEAL' ('Upstream 5336 sustituido por 5350: ' + $Reason)
    Add-AnalyzerEvent -Code 'UPSTREAM_REPAIR' -Level 'WARN' -Message 'Puente 5336 roto de forma persistente; AdGuard pasa a Tor DNSPort 5350.' -Data @{ backup = $backup }
    return $true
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
    $dnsUdp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000
    $dnsTcp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000 -Tcp
    $torPort = Test-FortressTcpPort -Server '127.0.0.1' -Port 9050 -TimeoutMs 1500
    # Cuando el puente 5336 es el upstream principal, 5350 solo se usa para .onion
    # (AutomapHostsOnResolve local, instantaneo y sin depender de circuitos de salida).
    $torProbeDomain = if ($bridgeRequired) { '2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion' } else { 'example.com' }
    $torDns = Test-FortressDnsQuery -Name $torProbeDomain -Server '127.0.0.1' -Port 5350 -TimeoutMs 10000
    $bridgePort = Test-FortressTcpPort -Server '127.0.0.1' -Port 5336 -TimeoutMs 1500
    $bridgeDns = $null
    if ($bridgePort) { $bridgeDns = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5336 -TimeoutMs 12000 }
    $bridgeHealthy = [bool]($bridgePort -and $bridgeDns -and $bridgeDns.Success)
    $directLeaks = @(Get-AdGuardDirectConnections)

    $previousState = $null
    try { if (Test-Path $statePath) { $previousState = Get-Content $statePath -Raw | ConvertFrom-Json } } catch { }
    $lastAdGuardRestartAt = if ($previousState -and $previousState.lastAdGuardRestartAt) { [string]$previousState.lastAdGuardRestartAt } else { $null }
    $lastBridgeRestartAt = if ($previousState -and $previousState.lastBridgeRestartAt) { [string]$previousState.lastBridgeRestartAt } else { $null }
    $prevAghFailures = if ($previousState -and $previousState.adguardFailures) { [int]$previousState.adguardFailures } else { 0 }
    $prevBridgeFailures = if ($previousState -and $previousState.bridgeFailures) { [int]$previousState.bridgeFailures } else { 0 }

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
    if ($directLeaks.Count -gt 0) { [void]$issues.Add('Conexiones directas de AdGuardHome fuera de loopback: ' + ($directLeaks -join ', ')) }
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
    if ($null -ne $cpu -and $cpu -ge 95) { [void]$warnings.Add('CPU alta: ' + $cpu + '%') }
    if ($null -ne $ram -and $ram -ge 95) { [void]$warnings.Add('RAM alta: ' + $ram + '%') }
    if ($null -ne $disk -and $disk -le 5) { [void]$warnings.Add('Disco C bajo: ' + $disk + '% libre') }

    $ipv6Info = $null
    try {
        if (Get-Command Get-FortressIpv6Status -ErrorAction SilentlyContinue) {
            $ipv6Info = Get-FortressIpv6Status -AdGuardDir $AdGuardDir -DnsPort 53
        }
    } catch { $ipv6Info = $null }
    $ipv6Status = if ($ipv6Info) { [string]$ipv6Info.Status } else { 'Unknown' }
    # Solo se considera IPv6 deshabilitado con DisabledComponents=255/0xFFFFFFFF; null/Unknown -> false.
    $ipv6Disabled = [bool]($ipv6Info -and ($ipv6Info.DisabledByPolicy -eq $true) -and ($ipv6Status -eq 'Disabled'))
    if ($ipv6Status -in @('Operational', 'Partial', 'EnabledNoConnectivity')) {
        $v6External = @(Get-DnsClientServerAddress -AddressFamily IPv6 -ErrorAction SilentlyContinue | Where-Object {
            $_.ServerAddresses -and ($_.ServerAddresses -notcontains '::1') -and ($_.InterfaceAlias -notlike 'Loopback*')
        })
        if ($v6External.Count -gt 0) { [void]$warnings.Add('DNS IPv6 externo en ' + $v6External.Count + ' adaptador(es)') }
    }

    $repairs = New-Object System.Collections.Generic.List[string]
    $bridgeFailures = if ($bridgeRequired -and -not $bridgeHealthy) { $prevBridgeFailures + 1 } else { 0 }
    # A5 (Fase 4b): el analyzer usa su propio mutex Global\FortressAnalyzer y
    # despues Global\FortressStateLock. Nunca el mutex del daemon watchdog, que
    # se retiene durante toda su vida (bloquearia toda reparacion).
    # Bootstrap Tor (solo lectura): si esta en progreso no se reinicia el puente.
    $bootInfo = $null
    if ($Repair -and (Get-Command Get-FortressTorBootstrapStatus -ErrorAction SilentlyContinue)) {
        try { $bootInfo = Get-FortressTorBootstrapStatus -AdGuardDir $AdGuardDir -TimeoutMs 1500 } catch { $bootInfo = $null }
    }
    $torBootstrapping = [bool]($bootInfo -and $bootInfo.Reachable -and $null -ne $bootInfo.Progress -and $bootInfo.Progress -gt 0 -and $bootInfo.Progress -lt 100)
    # Antiguedad del puente: si arranco hace menos de 180 s se le da margen (warmup asincrono).
    $bridgeStartedAt = $null
    try {
        $bridgeStatus = Get-FortressBridgeStatus -AdGuardDir $AdGuardDir
        if ($bridgeStatus -and $bridgeStatus.startedAt) {
            $parsedStarted = [DateTime]::MinValue
            if ([DateTime]::TryParse([string]$bridgeStatus.startedAt, [ref]$parsedStarted)) { $bridgeStartedAt = $parsedStarted.ToUniversalTime() }
        }
    } catch { $bridgeStartedAt = $null }
    $bridgeAgeSeconds = if ($bridgeStartedAt) { ([DateTime]::UtcNow - $bridgeStartedAt).TotalSeconds } else { 9999 }
    $bridgeIsYoung = ($bridgeAgeSeconds -lt 180)

    $repairLockError = ''
    $repairsDone = New-Object System.Collections.Generic.List[string]
    $bridgeRestartThisCycle = $false
    $adguardRestartThisCycle = $false
    $analyzerLockHeld = $false
    if ($Repair) {
        # Cerrojo propio del analyzer: Global\FortressAnalyzer con DACL (nunca el del watchdog).
        if (Get-Command Enter-FortressAnalyzerLock -ErrorAction SilentlyContinue) {
            $analyzerLockHeld = [bool](Enter-FortressAnalyzerLock -TimeoutMs 5000)
            if (-not $analyzerLockHeld) { $repairLockError = 'analyzer-busy' }
        } else { $repairLockError = 'analyzer-lock-missing' }
        if ($analyzerLockHeld) {
            # Fase 1: mutaciones rapidas sin sondas ni esperas bajo Global\FortressStateLock (<2 s).
            $stateLockShort = $false
            if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
                $stateLockShort = [bool](Enter-FortressStateLock -TimeoutMs 3000)
                if (-not $stateLockShort) { $repairLockError = 'state-lock-busy' }
            } else { $repairLockError = 'state-lock-missing' }
            if ($stateLockShort) {
                try {
                    if ($badDns.Count -gt 0) {
                        $n = Set-SystemDnsLoopback -Adapters $adapters
                        if ($n -gt 0) { [void]$repairsDone.Add('DNS 127.0.0.1 reaplicado en ' + $n + ' adaptador(es)') }
                    }
                    foreach ($svc in @('tor','GoodbyeDPI','AdGuardHome')) {
                        $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
                        if ($s -and $s.Status -ne 'Running') {
                            try { Start-Service -Name $svc -ErrorAction Stop; [void]$repairsDone.Add('Servicio ' + $svc + ' arrancado') } catch { }
                        }
                    }
                    if ($disabledFw.Count -gt 0) {
                        foreach ($name in $disabledFw) { try { Enable-NetFirewallRule -Name $name -ErrorAction Stop; [void]$repairsDone.Add('Regla reactivada: ' + $name) } catch { } }
                    }
                    if ($bridgeRequired -and (-not $bridgeHealthy)) {
                        if ($torBootstrapping) {
                            [void]$repairsDone.Add('Puente 5336 sin resolver con Tor en bootstrap (' + $bootInfo.Progress + '%): sin reinicio')
                        } elseif ($bridgeIsYoung) {
                            [void]$repairsDone.Add('Puente 5336 sin resolver pero arrancado hace ' + [Math]::Round($bridgeAgeSeconds) + ' s (<180 s): se espera al warmup')
                        } elseif (Test-AnalyzerCooldown -IsoTimestamp $lastBridgeRestartAt -Seconds 180) {
                            $lastBridgeRestartAt = $now.ToString('o')
                            $bridgeProcs = Get-FortressProcessList -Pattern '*doh-tor-bridge.js*'
                            foreach ($bp in $bridgeProcs) {
                                try { Stop-Process -Id $bp.ProcessId -Force -ErrorAction SilentlyContinue } catch { }
                            }
                            Stop-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                            Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                            $bridgeRestartThisCycle = $true
                            [void]$repairsDone.Add('Puente DoH/Tor 5336 reiniciado (cooldown 180 s)')
                        }
                    }
                } finally {
                    if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
                }
            }
            # Fase 2 (fuera de todo cerrojo): esperas y sondas reales.
            if ($bridgeRestartThisCycle) {
                Start-Sleep -Seconds 4
                $bridgePort = Test-FortressTcpPort -Server '127.0.0.1' -Port 5336 -TimeoutMs 2000
                $bridgeDns = $null
                if ($bridgePort) { $bridgeDns = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5336 -TimeoutMs 12000 }
                $bridgeHealthy = [bool]($bridgePort -and $bridgeDns -and $bridgeDns.Success)
            }
            $upstreamHealthy = ($bridgeRequired -and $bridgeHealthy) -or ((-not $bridgeRequired) -and $torDns.Success)
            if ((-not $dnsUdp.Success -or -not $dnsTcp.Success) -and $upstreamHealthy -and $Repair) {
                $fails = $prevAghFailures + 1
                if ($fails -ge 2 -and (Test-AnalyzerCooldown -IsoTimestamp $lastAdGuardRestartAt -Seconds 300)) {
                    $stateLockShort2 = $false
                    if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) { $stateLockShort2 = [bool](Enter-FortressStateLock -TimeoutMs 3000) }
                    if ($stateLockShort2) {
                        try {
                            $lastAdGuardRestartAt = $now.ToString('o')
                            Restart-Service -Name 'AdGuardHome' -Force -ErrorAction Stop
                            $adguardRestartThisCycle = $true
                            [void]$repairsDone.Add('AdGuardHome reiniciado tras ' + $fails + ' fallos (cooldown 5m)')
                        } catch { } finally {
                            if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
                        }
                    }
                }
            }
            if ($adguardRestartThisCycle) {
                Start-Sleep -Seconds 5
                $dnsUdp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000
                $dnsTcp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000 -Tcp
                if ($dnsUdp.Success -and $dnsTcp.Success) { $bridgeFailures = 0 }
            }
            if ($bridgeRestartThisCycle -and $bridgeHealthy) {
                $bridgeFailures = 0
                $dnsUdp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000
                $dnsTcp = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000 -Tcp
            }
            if ($bridgeRequired -and (-not $bridgeHealthy) -and $script:AllowUpstreamFallback -and $bridgeFailures -ge 3) {
                # Fallback 5350 solo opt-in explicito; nunca se activa por defecto.
                $torExitDns = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5350 -TimeoutMs 10000
                if ($torExitDns.Success) {
                    $fallbackLock = $false
                    if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) { $fallbackLock = [bool](Enter-FortressStateLock -TimeoutMs 5000) }
                    if ($fallbackLock) {
                        try {
                            if (Repair-UpstreamToTorDns -Reason ('Puente 5336 sin respuesta tras ' + $bridgeFailures + ' ciclos y 5350 operativo.')) {
                                [void]$repairsDone.Add('Upstream cambiado a 127.0.0.1:5350')
                            }
                        } finally { if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock } }
                    }
                }
            }
            if ($analyzerLockHeld -and (Get-Command Exit-FortressAnalyzerLock -ErrorAction SilentlyContinue)) { Exit-FortressAnalyzerLock; $analyzerLockHeld = $false }
        }
    }
    foreach ($r in $repairsDone) { [void]$repairs.Add($r) }
    if ($repairLockError) { Write-AnalyzerLog 'WARN' ('Reparacion omitida por concurrencia: ' + $repairLockError) }

    if ($repairs.Count -gt 0) {
        foreach ($r in $repairs) { Write-AnalyzerLog 'HEAL' $r }
    }
    $healthy = ($issues.Count -eq 0)
    $status = if ($healthy) { 'healthy' } else { 'degraded' }

    $alertKey = (($issues + $warnings) -join '|')
    $shouldAlert = $false
    if (-not $previousState) { $shouldAlert = $true }
    elseif ([string]$previousState.status -ne $status) { $shouldAlert = $true }
    elseif ([string]$previousState.alertKey -ne $alertKey) { $shouldAlert = $true }
    elseif ($previousState.lastAlertAt) {
        try { if (((Get-Date).ToUniversalTime() - [DateTime]::Parse($previousState.lastAlertAt).ToUniversalTime()).TotalMinutes -ge 30) { $shouldAlert = $true } } catch { }
    }

    $upstreamHealthyNow = ($bridgeRequired -and $bridgeHealthy) -or ((-not $bridgeRequired) -and $torDns.Success)
    $aghFailuresNow = if ($dnsUdp.Success -and $dnsTcp.Success) { 0 } elseif (-not $upstreamHealthyNow) { 0 } else { $prevAghFailures + 1 }

    $state = [ordered]@{
        version = '2.0.7'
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
        bridgeFailures = $bridgeFailures
        adguardFailures = $aghFailuresNow
        lastAdGuardRestartAt = $lastAdGuardRestartAt
        lastBridgeRestartAt = $lastBridgeRestartAt
        directConnections = @($directLeaks)
        badDnsAdapters = @($badDns)
        disabledFirewallRules = @($disabledFw)
        heartbeatAgeSeconds = $heartbeatAge
        metrics = [ordered]@{ cpuPercent = $cpu; ramPercent = $ram; diskFreePercent = $disk; ipv6Disabled = $ipv6Disabled; ipv6Status = $ipv6Status }
        lastAlertAt = $(if ($shouldAlert) { $now.ToString('o') } else { $previousState.lastAlertAt })
    }
    try {
        $jsonState = ($state | ConvertTo-Json -Depth 10)
        $tmp = $statePath + '.' + $PID + '.tmp'
        [System.IO.File]::WriteAllText($tmp, $jsonState, (New-Object System.Text.UTF8Encoding($false)))
        try {
            Move-Item $tmp $statePath -Force -ErrorAction Stop
        } catch {
            Remove-Item $tmp -Force -ErrorAction SilentlyContinue
            [System.IO.File]::WriteAllText($statePath, $jsonState, (New-Object System.Text.UTF8Encoding($false)))
        }
    } catch { }

    if ($shouldAlert) {
        Add-AnalyzerEvent -Code 'ALERT' -Level ($(if ($status -eq 'healthy') { 'INFO' } else { 'WARN' })) -Message $status -Data ([ordered]@{
            issues = @($issues)
            warnings = @($warnings)
            repairs = @($repairs)
            dnsUdp = $dnsUdp.Success
            dnsTcp = $dnsTcp.Success
            torDns = $torDns.Success
            upstreams = @($upstreams)
        })
    }

    Write-AnalyzerLog 'INFO' ('Ciclo: ' + $status + '; issues=' + $issues.Count + '; repairs=' + $repairs.Count)
    return $state
}

$acquired = $false
if (Get-Command Enter-FortressAnalyzerLock -ErrorAction SilentlyContinue) {
    $acquired = [bool](Enter-FortressAnalyzerLock -TimeoutMs 0 -MutexName 'Global\FortressAnalyzer')
}
if (-not $acquired) { exit 0 }
try {
    do {
        $result = Invoke-AnalyzerCycle -Repair:(-not $NoRepair)
        Write-Host ('[' + $result.lastRun + '] ' + $result.status + ' | issues=' + @($result.issues).Count + ' | repairs=' + @($result.repairs).Count)
        if ($Once) { break }
        Start-Sleep -Seconds ([math]::Max(15, $IntervalSeconds))
    } while ($true)
} finally {
    if (Get-Command Exit-FortressAnalyzerLock -ErrorAction SilentlyContinue) { Exit-FortressAnalyzerLock }
}
exit 0
