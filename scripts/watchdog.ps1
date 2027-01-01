# ==============================================================================
# 🛡️ AdGuard Home + Tor + Centinela AI Self-Healing Watchdog v3.1
# ==============================================================================
# Monitors and auto-repairs:
# 1. Tor Service ('tor') & Port 9050 SOCKS5 connectivity
# 2. GoodbyeDPI Service (Anti-DPI / WinDivert)
# 3. AdGuard Home Service ('AdGuardHome') & Port 53 DNS live resolution
# 4. AI DNS Centinela ('ai_dns_guard.js' Node process)
# 5. Decoy DNS Traffic ('decoy_dns.js' Node process)
# 6. Safe Port 53 Conflict Arbitration (whitelists legitimate system services)
# 7. Dynamic Wi-Fi / Ethernet IP binding synchronization
# 8. End-to-end DNS -> SOCKS5 -> Upstream pipeline audit
# 9. Heartbeat monitoring and unhandled exception safety
# ==============================================================================

param(
    [string]$AdGuardDir = "C:\AdGuardHome",
    [int]$CheckIntervalSeconds = 30
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$logFile = Join-Path $AdGuardDir "watchdog.log"
$heartbeatFile = Join-Path $AdGuardDir "watchdog.heartbeat"
$maxLogBytes = 2 * 1024 * 1024 # 2MB

function Write-WatchdogLog {
    param(
        [Parameter(Mandatory=$true)][string]$Level,
        [Parameter(Mandatory=$true)][string]$Message
    )
    $ts = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
    $line = "[$ts] [$Level] $Message"
    Write-Output $line
    try {
        if ((Test-Path $logFile) -and ((Get-Item $logFile).Length -gt $maxLogBytes)) {
            $oldLog = Join-Path $AdGuardDir "watchdog.old.log"
            if (Test-Path $oldLog) { Remove-Item $oldLog -Force }
            Rename-Item -Path $logFile -NewName "watchdog.old.log" -Force
        }
        Add-Content -Path $logFile -Value $line -Encoding UTF8
    } catch {
        # Silent ignore
    }
}

function Test-PortOpen {
    param(
        [string]$IP = "127.0.0.1",
        [int]$Port = 9050,
        [int]$TimeoutMs = 1500
    )
    $tcp = $null
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $async = $tcp.BeginConnect($IP, $Port, $null, $null)
        $success = $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)
        if ($success -and $tcp.Connected) {
            $tcp.EndConnect($async)
            $tcp.Close()
            return $true
        }
        if ($null -ne $tcp) { $tcp.Close() }
        return $false
    } catch {
        if ($null -ne $tcp) { $tcp.Close() }
        return $false
    }
}

function Invoke-TorNewNym {
    if (Get-Command Invoke-FortressTorNewNym -ErrorAction SilentlyContinue) {
        $res = Invoke-FortressTorNewNym -AdGuardDir $AdGuardDir -CooldownSeconds 75 -LogFile $logFile
        if ($res -and $res.Ok) {
            Write-WatchdogLog "INFO" "[TOR CONTROL] Circuito rotado con exito (SIGNAL NEWNYM)."
            if (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue) {
                [void](Send-FortressAlert -Code 'TOR_NEWNYM' -Level 'INFO' -Message 'Circuito Tor rotado (SIGNAL NEWNYM).' -AdGuardDir $AdGuardDir)
            }
        } elseif ($res -and (-not $res.Skipped)) {
            Write-WatchdogLog "WARN" ("[TOR CONTROL] NEWNYM no aplicado: " + $res.Error)
        }
        return $res
    }
    return [pscustomobject]@{ Ok = $false; Skipped = $false; Reason = 'helper-ausente'; Error = 'helper-ausente' }
}

function Test-TorExit {
    param([int]$TimeoutMs = 15000)
    return Test-FortressTorExit -TimeoutMs $TimeoutMs
}

function Test-RepairCooldown {
    param($Last, [int]$Seconds = 300)
    if (-not $Last) { return $true }
    return (((Get-Date) - $Last).TotalSeconds -ge $Seconds)
}

function Test-WatchdogPostNymGate {
    param($LastNewNym, [int]$MinSeconds = 120)
    return (Test-RepairCooldown -Last $LastNewNym -Seconds $MinSeconds)
}

function Get-WatchdogBridgeEscalation {
    param([bool]$BridgeHealthy, [bool]$BridgeNewNymSent, $LastNewNym, $LastBridgeRestart, $LastTorRestart)
    if ($BridgeHealthy) { return 'none' }
    if ((-not $BridgeNewNymSent) -and (Test-RepairCooldown -Last $LastNewNym -Seconds 75)) { return '1' }
    if ((Test-WatchdogPostNymGate -LastNewNym $lastNewNym) -and (Test-RepairCooldown -Last $lastBridgeRestart -Seconds 180)) { return '2' }
    if ((Test-WatchdogPostNymGate -LastNewNym $lastNewNym) -and (Test-RepairCooldown -Last $lastTorRestart -Seconds 300)) { return '3' }
    return 'none'
}

function Test-WatchdogTorPostBootGrace {
    param($CompletedAt, [int]$Seconds = 75)
    if (-not $CompletedAt) { return $false }
    return (((Get-Date) - $CompletedAt).TotalSeconds -lt $Seconds)
}

function Wait-WatchdogBridgeRecovery {
    param(
        [int]$WindowSeconds = 20,
        [int]$IntervalSeconds = 4,
        [int]$DnsTimeoutMs = 14000
    )
    if ($IntervalSeconds -lt 3) { $IntervalSeconds = 3 }
    if ($IntervalSeconds -gt 4) { $IntervalSeconds = 4 }
    $started = Get-Date
    $deadline = $started.AddSeconds($WindowSeconds)
    while ($true) {
        $remaining = ($deadline - (Get-Date)).TotalSeconds
        if ($remaining -le 0) { break }
        $sleepSeconds = [int][Math]::Min($IntervalSeconds, [Math]::Max(1, [Math]::Ceiling($remaining)))
        Start-Sleep -Seconds $sleepSeconds
        if (Test-PortOpen -IP "127.0.0.1" -Port 5336 -TimeoutMs 2000) {
            $bridgeProbe = Test-FortressDnsQuery -Name 'example.com' -Port 5336 -TimeoutMs $DnsTimeoutMs
            if ($bridgeProbe -and $bridgeProbe.Success) { return $true }
        }
        if ((Get-Date) -ge $deadline) { break }
    }
    return $false
}

function Invoke-WithWatchdogStateLock {
    param(
        [Parameter(Mandatory=$true)][string]$Reason,
        [Parameter(Mandatory=$true)][scriptblock]$Action,
        [int]$TimeoutMs = 5000
    )
    $held = $false
    if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
        $held = [bool](Enter-FortressStateLock -TimeoutMs $TimeoutMs)
    } else {
        $held = $true
    }
    if (-not $held) {
        Write-WatchdogLog "WARN" "Bloqueo de estado ocupado; se pospone la operacion: $Reason."
        return $false
    }
    try {
        & $Action
        return $true
    } finally {
        if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
    }
}

$watchdogMutex = if (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue) {
    New-FortressSharedMutex -Name 'Global\FortressWatchdog'
} else {
    New-Object System.Threading.Mutex($false, 'Global\FortressWatchdog')
}
$watchdogMutexAcquired = $false
try {
    $watchdogMutexAcquired = $watchdogMutex.WaitOne(0)
} catch [System.Threading.AbandonedMutexException] {
    $watchdogMutexAcquired = $true
} catch {
    $watchdogMutexAcquired = $false
}
if (-not $watchdogMutexAcquired) {
    $watchdogMutex.Dispose()
    exit 0
}

Write-WatchdogLog "INFO" "Watchdog de Autorreparacion v3.1 iniciado. Monitoreando Tor, AdGuard Home, puente DoH, GoodbyeDPI, Centinela AI y Decoy DNS..."

# Check prior heartbeat on startup
try {
    if (Test-Path $heartbeatFile) {
        $lastHeartbeatStr = Get-Content -Path $heartbeatFile -Raw -ErrorAction SilentlyContinue
        if ($lastHeartbeatStr) {
            $lastTime = [DateTime]::Parse($lastHeartbeatStr.Trim())
            $diffMinutes = ([DateTime]::UtcNow - $lastTime).TotalMinutes
            if ($diffMinutes -gt 10) {
                Write-WatchdogLog "WARN" "[HEARTBEAT] Se detecto una interrupcion de servicio previa de $([Math]::Round($diffMinutes, 1)) minutos desde el ultimo latido."
            }
        }
    }
} catch {}

$torFailCount = 0
$aghFailCount = 0
$cycle = 0
$bridgeHealthy = $false
$aghDnsHealthy = $false
$pipelineHealthy = $false
$torPortOpen = $false
$lastTorRestart = $null
$lastTorDownEvent = $null
$torDownReported = $false
$torExitFailCount = 0
$lastAghRestart = $null
$lastBridgeRestart = $null
$lastDecoyStart = $null
$lastGoodbyeRestart = $null
$lastNewNym = $null
$bridgeNewNymSent = $false
$torBootstrapSince = $null
$torBootstrapGraceActive = $false
$torBootstrapLogged = $false
$torBootCompletedAt = $null

while ($true) {
    try {
        $cycle++

        # Update heartbeat file
        try {
            [DateTime]::UtcNow.ToString("o") | Out-File -FilePath $heartbeatFile -Encoding UTF8 -Force
        } catch {}

        # --------------------------------------------------------------------------
        # 1. TOR SERVICE & SOCKS5 PROXY HEALTH CHECK
        # --------------------------------------------------------------------------
        try {
            $torSvc = Get-Service -Name "tor" -ErrorAction SilentlyContinue
            if ((-not $torSvc) -or ($torSvc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running)) {
                Write-WatchdogLog "WARN" "Tor Service no esta en ejecucion. Iniciando..."
                [void](Invoke-WithWatchdogStateLock -Reason 'iniciar Tor' -Action {
                    Start-Service -Name "tor" -ErrorAction SilentlyContinue
                })
                Start-Sleep -Seconds 3
                $torBootstrapSince = $null
                $torBootstrapLogged = $false
                $torBootCompletedAt = $null
            }

            $torBootstrapGraceActive = $false
            try {
                $torSvcNow = Get-Service -Name "tor" -ErrorAction SilentlyContinue
                if ($torSvcNow -and $torSvcNow.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running -and (Get-Command Get-FortressTorBootstrapStatus -ErrorAction SilentlyContinue)) {
                    $torBoot = Get-FortressTorBootstrapStatus -AdGuardDir $AdGuardDir -TimeoutMs 1500
                    if ($torBoot -and $torBoot.Reachable -and $null -ne $torBoot.Progress -and $torBoot.Progress -gt 0 -and $torBoot.Progress -lt 100) {
                        $torBootCompletedAt = $null
                        if (-not $torBootstrapSince) { $torBootstrapSince = Get-Date }
                        $bootElapsed = ((Get-Date) - $torBootstrapSince).TotalSeconds
                        if ($bootElapsed -lt 240) {
                            $torBootstrapGraceActive = $true
                            if ((-not $torBootstrapLogged) -or ($cycle % 10 -eq 0)) {
                                Write-WatchdogLog "INFO" ("[BOOTSTRAP] Tor en bootstrap (" + $torBoot.Progress + "% " + $torBoot.Summary + "); gracia activa " + [Math]::Round(240 - $bootElapsed) + " s: no se reinicia puente ni Tor.")
                                $torBootstrapLogged = $true
                            }
                        }
                    } elseif ($torBoot -and $torBoot.Reachable -and $torBoot.Progress -eq 100) {
                        if (-not $torBootCompletedAt) {
                            $torBootCompletedAt = Get-Date
                            if ($torBootstrapSince) { Write-WatchdogLog "INFO" "[BOOTSTRAP] Tor bootstrap completado (100%)." }
                            $torBootstrapSince = $null
                            $torBootstrapLogged = $false
                        }
                        if (Test-WatchdogTorPostBootGrace -CompletedAt $torBootCompletedAt -Seconds 75) {
                            $torBootstrapGraceActive = $true
                            $graceLeft = [Math]::Round(75 - ((Get-Date) - $torBootCompletedAt).TotalSeconds)
                            if ((-not $torBootstrapLogged) -or ($cycle % 10 -eq 0)) {
                                Write-WatchdogLog "INFO" ("[BOOTSTRAP] Gracia post-arranque de Tor activa (" + $graceLeft + " s): no NEWNYM ni reinicio de puente; FAIL-CLOSED.")
                                $torBootstrapLogged = $true
                            }
                        }
                    }
                }
            } catch { }

            $torPortOpen = Test-PortOpen -IP "127.0.0.1" -Port 9050 -TimeoutMs 2000
            if (-not $torPortOpen) {
                $torFailCount++
                Write-WatchdogLog "WARN" "Tor puerto SOCKS5 9050 no responde (Fallo $torFailCount de 2)."
                if ($torFailCount -ge 2 -and $torBootstrapGraceActive) {
                    if ($cycle % 10 -eq 0) { Write-WatchdogLog "INFO" "[BOOTSTRAP] Tor sigue en bootstrap; no se reinicia Tor durante la gracia de 240 s." }
                } elseif ($torFailCount -ge 2) {
                    if ((-not $torDownReported) -or (Test-RepairCooldown -Last $lastTorDownEvent -Seconds 300)) {
                        Add-FortressEvent -Code 'TOR_PORT_DOWN' -Level 'WARN' -Message 'Puerto SOCKS5 9050 sin respuesta.' -AdGuardDir $AdGuardDir
                        $lastTorDownEvent = Get-Date
                        $torDownReported = $true
                    }
                    if (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue) {
                        [void](Send-FortressAlert -Code 'TOR_PORT_DOWN' -Level 'WARN' -Message 'Puerto SOCKS5 9050 sin respuesta; Tor no puede resolver por el puente.' -AdGuardDir $AdGuardDir)
                    }
                    if (Test-RepairCooldown -Last $lastTorRestart -Seconds 300) {
                        Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Reiniciando Tor Service por falta de respuesta en puerto 9050..."
                        Add-FortressEvent -Code 'TOR_RESTART' -Level 'WARN' -Message 'Puerto 9050 sin respuesta; reinicio de Tor.' -AdGuardDir $AdGuardDir
                        $lastTorRestart = Get-Date
                        [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar Tor' -Action {
                            if ($torSvc -and $torSvc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) {
                                Stop-Service -Name "tor" -Force -ErrorAction SilentlyContinue
                                try {
                                    $torSvcStop = Get-Service -Name "tor" -ErrorAction SilentlyContinue
                                    if ($torSvcStop) { $torSvcStop.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(5)) }
                                } catch { }
                                $torCheckStop = Get-Service -Name "tor" -ErrorAction SilentlyContinue
                                if ($torCheckStop -and $torCheckStop.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Stopped) {
                                    Get-Process -Name "tor" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
                                }
                            }
                            Start-Service -Name "tor" -ErrorAction SilentlyContinue
                        })
                        Start-Sleep -Seconds 5
                        $torPortOpen = Test-PortOpen -IP "127.0.0.1" -Port 9050 -TimeoutMs 2000
                        $torFailCount = 0
                    } elseif ($cycle % 10 -eq 0) {
                        Write-WatchdogLog "WARN" "Tor sigue sin responder; reinicio en espera por cooldown de 5 minutos."
                    }
                }
            } else {
                if ($torFailCount -gt 0 -or $torDownReported) {
                    Write-WatchdogLog "INFO" "Tor SOCKS5 puerto 9050 recuperado exitosamente."
                }
                $torFailCount = 0
                $torDownReported = $false
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando estado de Tor: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 1.4. DOH-OVER-TOR BRIDGE HEALTH CHECK
        # --------------------------------------------------------------------------
        $bridgeRequired = Test-FortressBridgeRequired -AdGuardDir $AdGuardDir
        $bridgeHealthy = -not $bridgeRequired
        if ($bridgeRequired) {
        try {
            $bridgePortOpen = Test-PortOpen -IP "127.0.0.1" -Port 5336 -TimeoutMs 1500
            if ($bridgePortOpen) {
                $bridgeProbe = Test-FortressDnsQuery -Name 'example.com' -Port 5336 -TimeoutMs 14000
                if ($bridgeProbe.Success) {
                    $bridgeHealthy = $true
                } else {
                    Write-WatchdogLog "WARN" "Puente DoH/Tor 5336 no resuelve: $($bridgeProbe.Error)."
                }
            } else {
                Write-WatchdogLog "WARN" "Puente DoH/Tor 5336 no escucha."
            }

            if ($bridgeHealthy) {
                $bridgeNewNymSent = $false
            }
            $bridgeEscalation = Get-WatchdogBridgeEscalation -BridgeHealthy $bridgeHealthy -BridgeNewNymSent $bridgeNewNymSent -LastNewNym $lastNewNym -LastBridgeRestart $lastBridgeRestart -LastTorRestart $lastTorRestart
            if (-not $bridgeHealthy -and $torBootstrapGraceActive) {
                if ($cycle % 10 -eq 0) { Write-WatchdogLog "INFO" "[BOOTSTRAP] Puente 5336 sin resolver con Tor en bootstrap; no se reinicia el puente durante la gracia de 240 s." }
            } elseif ($bridgeEscalation -eq '1') {
                $lastNewNym = Get-Date
                $bridgeNewNymSent = $true
                Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Escalon 1/3: rotando circuito Tor (NEWNYM, cooldown 75 s) por puente 5336 sin resolver..."
                Add-FortressEvent -Code 'BRIDGE_NEWNYM' -Level 'WARN' -Message 'Puente 5336 no sano; rotacion NEWNYM (cooldown 75 s).' -AdGuardDir $AdGuardDir
                [void](Invoke-TorNewNym)
            } elseif ($bridgeEscalation -eq '2') {
                Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Escalon 2/3: reiniciando puente DoH/Tor (tarea AdGuardHome_Fortress_DoHBridge)..."
                Add-FortressEvent -Code 'BRIDGE_RESTART' -Level 'WARN' -Message 'Puente 5336 no sano; reinicio controlado.' -AdGuardDir $AdGuardDir
                $lastBridgeRestart = Get-Date
                [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar puente DoH/Tor' -Action {
                    $bridgeProcs = Get-FortressProcessList -Pattern '*doh-tor-bridge.js*'
                    foreach ($bp in $bridgeProcs) {
                        try { Stop-Process -Id $bp.ProcessId -Force -ErrorAction SilentlyContinue } catch { }
                    }
                    Stop-ScheduledTask -TaskName "AdGuardHome_Fortress_DoHBridge" -ErrorAction SilentlyContinue
                    Start-ScheduledTask -TaskName "AdGuardHome_Fortress_DoHBridge" -ErrorAction SilentlyContinue
                })
                $bridgeHealthy = [bool](Wait-WatchdogBridgeRecovery -WindowSeconds 20 -IntervalSeconds 4 -DnsTimeoutMs 14000)
                if ($bridgeHealthy) {
                    Write-WatchdogLog "INFO" "Puente DoH/Tor recuperado y resolviendo por HTTP/2."
                } else {
                    Write-WatchdogLog "ERROR" "El puente sigue sin resolver tras 20 s de sondeo; revisa doh-bridge.log."
                }
            } elseif ($bridgeEscalation -eq '3') {
                Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Escalon 3/3: reiniciando Tor como ultimo recurso (cooldown 300 s)..."
                Add-FortressEvent -Code 'TOR_RESTART_BRIDGE' -Level 'WARN' -Message 'Puente 5336 sigue sin resolver; reinicio de Tor como ultimo recurso.' -AdGuardDir $AdGuardDir
                $lastTorRestart = Get-Date
                [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar Tor ultimo recurso' -Action {
                    Stop-Service -Name "tor" -Force -ErrorAction SilentlyContinue
                    try {
                        $torSvcStop2 = Get-Service -Name "tor" -ErrorAction SilentlyContinue
                        if ($torSvcStop2) { $torSvcStop2.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(5)) }
                    } catch { }
                    Start-Service -Name "tor" -ErrorAction SilentlyContinue
                })
                Start-Sleep -Seconds 5
            } elseif (-not $bridgeHealthy -and ($cycle % 10 -eq 0)) {
                Write-WatchdogLog "WARN" "Puente 5336 sin resolver; escalones en espera por cooldown (NEWNYM 75 s, post-NEWNYM 120 s, puente 180 s, Tor 300 s)."
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando el puente DoH/Tor: $($_.Exception.Message)"
        }
        }

        # --------------------------------------------------------------------------
        # 1.5. GOODBYEDPI SERVICE HEALTH CHECK (Anti-DPI Evasion)
        # --------------------------------------------------------------------------
        try {
            $gdSvc = Get-Service -Name "GoodbyeDPI" -ErrorAction SilentlyContinue
            if ($gdSvc -and ($gdSvc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running)) {
                if (Test-RepairCooldown -Last $lastGoodbyeRestart -Seconds 300) {
                    Write-WatchdogLog "WARN" "GoodbyeDPI Service no esta en ejecucion. Iniciando..."
                    [void](Invoke-WithWatchdogStateLock -Reason 'iniciar GoodbyeDPI' -Action {
                        Start-Service -Name "GoodbyeDPI" -ErrorAction SilentlyContinue
                    })
                    $lastGoodbyeRestart = Get-Date
                } elseif ($cycle % 10 -eq 0) {
                    Write-WatchdogLog "WARN" "GoodbyeDPI sigue detenido; inicio en espera por cooldown de 5 minutos."
                }
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando GoodbyeDPI: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 1.6. SNORT IDS SERVICE, ALERT LOG & NOTIFY WATCHER HEALTH CHECK
        # --------------------------------------------------------------------------
        $snortRunning = $false
        $snortLogExists = $false
        $snortLogBytes = 0
        $snortNotifyRunning = $false
        try {
            # F-10 (4j): rutas reales desde config (.env SNORT_DIR / FORTRESS_SNORT_DIR / defecto).
            $snortDirSetting = ''
            $snortEnvCfg = Join-Path $AdGuardDir 'config\.env'
            if ((Test-Path -LiteralPath $snortEnvCfg) -and (Get-Command Get-FortressEnvValue -ErrorAction SilentlyContinue)) {
                try {
                    $snortEnvText = [System.IO.File]::ReadAllText($snortEnvCfg)
                    $snortDirSetting = Get-FortressEnvValue -Text $snortEnvText -Key 'SNORT_DIR'
                } catch { $snortDirSetting = '' }
            }
            if (-not $snortDirSetting) { $snortDirSetting = if ($env:FORTRESS_SNORT_DIR) { $env:FORTRESS_SNORT_DIR } else { 'C:\Snort' } }
            $snortLogPath = Join-Path $snortDirSetting 'log\alert.ids'
            $snortRotateLock = Join-Path $snortDirSetting 'log\.rotating'
            $isRotating = $false
            if (Test-Path $snortRotateLock) {
                $lockAge = ((Get-Date) - (Get-Item $snortRotateLock).LastWriteTime).TotalSeconds
                if ($lockAge -lt 60) { $isRotating = $true }
            }

            $snortSvc = Get-Service -Name "SnortIDS" -ErrorAction SilentlyContinue
            if ($snortSvc -and (-not $isRotating)) {
                # Mutex compartido con Snort_Health: evita que ambos reinicien SnortIDS a la vez.
                $snortMutex = if (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue) {
                    New-FortressSharedMutex -Name 'Global\FortressSnortService'
                } else {
                    New-Object System.Threading.Mutex($false, 'Global\FortressSnortService')
                }
                $snortMutexGot = $false
                try { $snortMutexGot = $snortMutex.WaitOne(10000) } catch [System.Threading.AbandonedMutexException] { $snortMutexGot = $true } catch { $snortMutexGot = $false }
                if (-not $snortMutexGot) {
                    Write-WatchdogLog "INFO" "SnortIDS ocupado por Snort_Health u otro proceso; se omite este ciclo."
                } else {
                try {
                $snortSvc = Get-Service -Name "SnortIDS" -ErrorAction SilentlyContinue
                if ($snortSvc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running) {
                    Write-WatchdogLog "WARN" "SnortIDS Service no esta en ejecucion. Iniciando..."
                    if (Get-Command Add-FortressEvent -ErrorAction SilentlyContinue) {
                        Add-FortressEvent -Code 'SNORT_RESTART' -Level 'WARN' -Message 'SnortIDS detenido; reinicio automatico.' -AdGuardDir $AdGuardDir
                    }
                    [void](Invoke-WithWatchdogStateLock -Reason 'iniciar SnortIDS' -Action {
                        Start-Service -Name "SnortIDS" -ErrorAction SilentlyContinue
                    })
                    Start-Sleep -Seconds 3
                    $snortSvc = Get-Service -Name "SnortIDS" -ErrorAction SilentlyContinue
                }
                $snortProc = @(Get-Process -Name "snort" -ErrorAction SilentlyContinue)
                $snortRunning = ($snortSvc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) -and ($snortProc.Count -gt 0)
                if ($snortSvc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running -and $snortProc.Count -eq 0) {
                    Write-WatchdogLog "WARN" "SnortIDS figura Running pero snort.exe no esta vivo. Reiniciando..."
                    [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar SnortIDS' -Action {
                        Restart-Service -Name "SnortIDS" -Force -ErrorAction SilentlyContinue
                    })
                }
                } finally {
                    try { $snortMutex.ReleaseMutex() } catch { $null = $_ }
                    $snortMutex.Dispose()
                }
                }
            }

            if (Test-Path $snortLogPath) {
                $snortLogItem = Get-Item -Path $snortLogPath -ErrorAction SilentlyContinue
                if ($snortLogItem) {
                    $snortLogExists = $true
                    $snortLogBytes = [long]$snortLogItem.Length
                    if ($null -ne $script:lastSnortLogBytes -and $snortLogBytes -gt $script:lastSnortLogBytes) {
                        $delta = $snortLogBytes - $script:lastSnortLogBytes
                        if ($cycle % 10 -eq 0) {
                            Write-WatchdogLog "INFO" "SnortIDS activo: alert.ids crecio +$delta bytes (total $snortLogBytes bytes)."
                        }
                    }
                    $script:lastSnortLogBytes = $snortLogBytes
                }
            } elseif ($snortRunning -and ($cycle % 10 -eq 0)) {
                Write-WatchdogLog "INFO" "SnortIDS activo; aun no se ha generado C:\Snort\log\alert.ids (sin alertas nuevas)."
            }

            # F-10 (4j): filtrar por nombre de proceso y aplicar tope de reintentos.
            $notifyProc = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -eq 'powershell.exe' -and $_.ProcessId -ne $PID -and $_.CommandLine -and $_.CommandLine -like "*-File*snort-notify.ps1*" })
            $snortNotifyRunning = ($notifyProc.Count -gt 0)
            if (-not $snortNotifyRunning) {
                $notifyTask = Get-ScheduledTask -TaskName "Snort_Notify_Watcher" -ErrorAction SilentlyContinue
                if ($notifyTask) {
                    $maxRetries = 3
                    if ($null -eq $script:snortNotifyRetries) { $script:snortNotifyRetries = 0 }
                    if ($null -eq $script:launchBackoff) { $script:launchBackoff = @{} }
                    $lastNotifyStart = $script:launchBackoff["snort_notify"]
                    # F-10 (4k): backoff exponencial 180/360/720 s segun reintentos acumulados.
                    $backoffSec = [Math]::Min(720, [int](180 * [Math]::Pow(2, [Math]::Max(0, $script:snortNotifyRetries - 1))))
                    $coolingNotify = ($lastNotifyStart -and ((Get-Date) - $lastNotifyStart).TotalSeconds -lt $backoffSec)
                    if ($script:snortNotifyRetries -ge $maxRetries) {
                        if (-not $script:snortNotifyAlerted) {
                            $script:snortNotifyAlerted = $true
                            Write-WatchdogLog "ERROR" "Snort_Notify_Watcher no arranca tras $maxRetries intentos; se deja de relanzar hasta que vuelva a estar activo."
                            if (Get-Command Add-FortressEvent -ErrorAction SilentlyContinue) {
                                Add-FortressEvent -Code 'SNORT_NOTIFY_FAILED' -Level 'ERROR' -Message 'Snort_Notify_Watcher no arranca tras el tope de reintentos.' -AdGuardDir $AdGuardDir
                            }
                            if (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue) {
                                [void](Send-FortressAlert -Code 'SNORT_NOTIFY_FAILED' -Level 'ERROR' -Message 'Snort_Notify_Watcher no arranca tras el tope de reintentos.' -AdGuardDir $AdGuardDir)
                            }
                        }
                    } elseif (-not $coolingNotify) {
                        $script:launchBackoff["snort_notify"] = Get-Date
                        $script:snortNotifyRetries++
                        Write-WatchdogLog "WARN" "Watcher Snort_Notify_Watcher no esta activo. Iniciando tarea (intento $($script:snortNotifyRetries)/$maxRetries)..."
                        [void](Invoke-WithWatchdogStateLock -Reason 'iniciar Snort_Notify_Watcher' -Action {
                            Start-ScheduledTask -TaskName "Snort_Notify_Watcher" -ErrorAction SilentlyContinue
                        })
                    }
                }
            } else {
                $script:snortNotifyRetries = 0
                $script:snortNotifyAlerted = $false
                if ($notifyProc.Count -gt 1) {
                    [void](Invoke-WithWatchdogStateLock -Reason 'terminar snort-notify duplicado' -Action {
                        $notifyProc | Select-Object -Skip 1 | ForEach-Object {
                            Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
                            Write-WatchdogLog "WARN" "Terminada instancia duplicada de snort-notify.ps1 (PID: $($_.ProcessId))."
                        }
                    })
                }
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando SnortIDS: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 2. ADGUARD HOME SERVICE & DNS HEALTH CHECK
        # --------------------------------------------------------------------------
        try {
            $aghSvc = Get-Service -Name "AdGuardHome" -ErrorAction SilentlyContinue
            if ((-not $aghSvc) -or ($aghSvc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running)) {
                Write-WatchdogLog "WARN" "AdGuard Home Service detenido. Iniciando..."
                [void](Invoke-WithWatchdogStateLock -Reason 'iniciar AdGuardHome' -Action {
                    Start-Service -Name "AdGuardHome" -ErrorAction SilentlyContinue
                })
                Start-Sleep -Seconds 3
            }

            $aghDnsHealthy = $false
            if ($aghSvc -and $aghSvc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) {
                $dnsProbe = Test-FortressDnsQuery -Name 'example.com' -Port 53 -TimeoutMs 14000
                $aghDnsHealthy = [bool]$dnsProbe.Success
                if (-not $aghDnsHealthy) {
                    if (-not $bridgeHealthy) {
                        $aghFailCount = 0
                        Write-WatchdogLog "WARN" "AdGuard Home no pudo resolver porque el puente/upstream no esta sano ($($dnsProbe.Error)); se omite reiniciar AdGuard."
                    } else {
                        $aghFailCount++
                        Write-WatchdogLog "WARN" "AdGuard Home no respondio consulta DNS real (Fallo $aghFailCount de 2): $($dnsProbe.Error)."
                        if ($aghFailCount -ge 2 -and (Test-RepairCooldown -Last $lastAghRestart -Seconds 300)) {
                            Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Reiniciando AdGuard Home por falta de respuesta DNS..."
                            Add-FortressEvent -Code 'ADGUARD_RESTART' -Level 'WARN' -Message 'AdGuard no resuelve con el puente sano; reinicio controlado.' -AdGuardDir $AdGuardDir
                            $lastAghRestart = Get-Date
                            [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar AdGuardHome sin DNS' -Action {
                                Restart-Service -Name "AdGuardHome" -Force -ErrorAction SilentlyContinue
                            })
                            Start-Sleep -Seconds 4
                            $aghFailCount = 0
                        } elseif ($aghFailCount -ge 2) {
                            Write-WatchdogLog "WARN" "AdGuard sigue sin resolver; reinicio en espera por cooldown de 5 minutos."
                        }
                    }
                } else {
                    if ($aghFailCount -gt 0) {
                        Write-WatchdogLog "INFO" "AdGuard Home ha recuperado la resolucion DNS real."
                    }
                    $aghFailCount = 0
                }
            } else {
                if ($cycle % 10 -eq 0) {
                    Write-WatchdogLog "INFO" "AdGuard no esta Running; no se valida DNS."
                }
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando AdGuard Home: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 2.2. DYNAMIC NETWORK INTERFACE SYNCHRONIZATION
        # --------------------------------------------------------------------------
        # Ensures AdGuard Home bind_hosts always matches the machine's current Wi-Fi/Ethernet IP
        # Prevents daemon failure on DHCP lease renewal or network switching
        try {
            $defaultRoute = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
            $activeIp = ''
            if ($defaultRoute) {
                $activeIp = (Get-NetIPAddress -InterfaceIndex $defaultRoute.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
                    $_.IPAddress -notlike '169.254*' -and $_.IPAddress -ne '127.0.0.1'
                }).IPAddress | Select-Object -First 1
            }
            if (-not $activeIp) {
                $activeIp = (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {
                    $_.InterfaceAlias -in @('Wi-Fi', 'Ethernet') -and
                    $_.IPAddress -notlike '169.254*' -and
                    $_.IPAddress -ne '127.0.0.1'
                }).IPAddress | Select-Object -First 1
            }
            $parsedIp = $null
            if ($activeIp -and ((-not [System.Net.IPAddress]::TryParse([string]$activeIp, [ref]$parsedIp)) -or ($parsedIp.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork))) {
                $activeIp = ''
            }

            $cfgPath = Join-Path $AdGuardDir "AdGuardHome.yaml"
            if ($activeIp -and (Test-Path $cfgPath)) {
                $cfg = [System.IO.File]::ReadAllText($cfgPath)
                $bindMatch = [regex]::Match($cfg, '(?ms)^([ \t]*bind_hosts:[ \t]*\r?\n)((?:[ \t]*-[ \t]*[^\r\n]*\r?\n)+)')
                if ($bindMatch.Success) {
                    $bindSection = $bindMatch.Groups[2].Value
                    $bindLines = $bindSection -split "`n"
                    $boundIp = ''
                    $newLines = @()
                    foreach ($lineText in $bindLines) {
                        $lineCopy = $lineText
                        if ($lineCopy -match '^([ \t]*-[ \t]*[''"]?)(\d{1,3}(?:\.\d{1,3}){3})([''"]?[ \t]*\r?)$') {
                            $lineIp = $Matches[2]
                            if (($lineIp -ne '127.0.0.1') -and (-not $boundIp)) {
                                $boundIp = $lineIp
                                if ($lineIp -ne $activeIp) {
                                    $lineCopy = $Matches[1] + $activeIp + $Matches[3]
                                }
                            }
                        }
                        $newLines += $lineCopy
                    }
                    if ($boundIp -and ($boundIp -ne $activeIp)) {
                        Write-WatchdogLog "WARN" "Cambio de IP de red detectado ($boundIp -> $activeIp). Actualizando bind_hosts..."
                        $newSection = ($newLines -join "`n")
                        $cfg = $cfg.Remove($bindMatch.Groups[2].Index, $bindMatch.Groups[2].Length).Insert($bindMatch.Groups[2].Index, $newSection)
                        $lockHeld = $false
                        if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
                            $lockHeld = Enter-FortressStateLock -TimeoutMs 5000
                        } else {
                            $lockHeld = $true
                        }
                        if (-not $lockHeld) {
                            Write-WatchdogLog "WARN" "Bloqueo de estado ocupado; se pospone la actualizacion de bind_hosts."
                        } else {
                            try {
                                Stop-Service -Name "AdGuardHome" -Force -ErrorAction SilentlyContinue
                                try {
                                    $aghWait = Get-Service -Name "AdGuardHome" -ErrorAction SilentlyContinue
                                    if ($aghWait) { $aghWait.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(15)) }
                                } catch { $null = $_ }
                                [System.IO.File]::WriteAllText($cfgPath, $cfg, (New-Object System.Text.UTF8Encoding($false)))
                                Start-Service -Name "AdGuardHome" -ErrorAction SilentlyContinue
                                Write-WatchdogLog "HEAL" "[AUTO-REPAIR] AdGuard Home reconfigurado y reiniciado con la nueva IP activa ($activeIp)."
                            } finally {
                                if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
                            }
                        }
                    }
                }
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error en sincronizacion dinamica de interfaz: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 2.5. SAFE PORT 53 CONFLICT ARBITRATION (Whitelist Guarded)
        # --------------------------------------------------------------------------
        try {
            $allowedProcNames = @("AdGuardHome", "dnscache", "dnsched", "wslhost", "wslrelay")
            $udp53 = @(Get-NetUDPEndpoint -LocalPort 53 -ErrorAction SilentlyContinue)
            foreach ($ep in $udp53) {
                $proc = Get-Process -Id $ep.OwningProcess -ErrorAction SilentlyContinue
                if ($proc -and ($proc.Name -notin $allowedProcNames)) {
                    $hostedSvcs = @(Get-CimInstance Win32_Service -Filter "ProcessId=$($ep.OwningProcess)" -ErrorAction SilentlyContinue)
                    $hostsDnsCache = @($hostedSvcs | Where-Object { $_.Name -eq 'Dnscache' }).Count -gt 0
                    $hostsSharedAccess = @($hostedSvcs | Where-Object { $_.Name -eq 'SharedAccess' }).Count -gt 0
                    if ($hostsDnsCache) {
                        continue
                    }

                    $procPath = $proc.Path
                    Write-WatchdogLog "WARN" "Puerto 53 UDP ocupado por proceso no autorizado: $($proc.Name) (PID: $($proc.Id), Ruta: $procPath)."

                    [void](Invoke-WithWatchdogStateLock -Reason 'arbitrar puerto 53' -TimeoutMs 8000 -Action {
                        # Disable ICS DNS in registry
                        $regPath = "HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters"
                        Set-ItemProperty -Path $regPath -Name "IcsDnsEnabled" -Value 0 -Type DWord -ErrorAction SilentlyContinue

                        # Try graceful stop of SharedAccess
                        Stop-Service SharedAccess -Force -ErrorAction SilentlyContinue
                        try {
                            $saSvc = Get-Service SharedAccess -ErrorAction SilentlyContinue
                            if ($saSvc) { $saSvc.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(3)) }
                        } catch { }

                        # Verify if still holding port
                        $stillHolding = @(Get-NetUDPEndpoint -LocalPort 53 -ErrorAction SilentlyContinue |
                            Where-Object { $_.OwningProcess -eq $ep.OwningProcess })

                        if ($stillHolding.Count -gt 0) {
                            # Only terminate if confirmed to host SharedAccess / ipnathlp (never arbitrary svchost)
                            if ($hostsSharedAccess -or ($procPath -like "*ipnathlp*")) {
                                Stop-Process -Id $ep.OwningProcess -Force -ErrorAction SilentlyContinue
                                Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Secuestrador ICS terminado forzosamente (PID: $($ep.OwningProcess))."
                            } else {
                                Write-WatchdogLog "WARN" "El proceso $($proc.Name) (PID: $($proc.Id)) retiene el puerto 53 pero no aloja SharedAccess. Omitiendo terminacion forzada para proteger el sistema."
                                return
                            }
                        }

                        # Restart AdGuard Home to reclaim port
                        Restart-Service -Name "AdGuardHome" -Force -ErrorAction SilentlyContinue
                        Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Puerto 53 recuperado para AdGuard Home."
                    })
                }
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error en arbitraje de puerto 53: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 3. CENTINELA AI (ai_dns_guard.js) HEALTH CHECK
        # --------------------------------------------------------------------------
        try {
            $aiProc = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*ai_dns_guard.js*" })

            if ($aiProc.Count -eq 0 -and -not $aghDnsHealthy) {
                if ($cycle % 10 -eq 0) {
                    Write-WatchdogLog "INFO" "Centinela AI no se relanza: AdGuard DNS no esta sano."
                }
            } elseif ($aiProc.Count -eq 0) {
                # ------------------------------------------------------------------
                # Guardas anti-bucle (Fase 2):
                #  - sin credenciales validas el centinela sale con codigo 1 y el
                #    watchdog lo relanzaria cada 30 s para siempre;
                #  - si ya hay un lanzador en vuelo, no se lanza otro (esto causo
                #    una fuga de 188 procesos wscript).
                # ------------------------------------------------------------------
                if ($null -eq $script:launchBackoff) { $script:launchBackoff = @{} }

                $envFile = Join-Path $AdGuardDir "config\.env"
                if (-not (Test-Path $envFile)) { $envFile = Join-Path $AdGuardDir ".env" }
                $hasAghPass = $false
                $hasGeminiKey = $false
                $aiMode = "aggregate"
                if (Test-Path $envFile) {
                    try {
                        $envText = Get-Content -Path $envFile -Raw -ErrorAction Stop
                        $aghMatch = [regex]::Match($envText, "(?m)^[ \t]*ADGUARD_PASSWORD[ \t]*=[ \t]*([^\r\n]*)")
                        if ($aghMatch.Success) {
                            $aghVal = $aghMatch.Groups[1].Value.Trim().Trim('"').Trim("'")
                            $hasAghPass = ($aghVal.Length -gt 0) -and ($aghVal -notmatch '^(?i)(cambia_esto|your_.*|change_.*|placeholder|changeme|tu_contrasena|__.*__)$')
                        }
                        $gemMatch = [regex]::Match($envText, "(?m)^[ \t]*GEMINI_API_KEY[ \t]*=[ \t]*([^\r\n]*)")
                        if ($gemMatch.Success) {
                            $gemVal = $gemMatch.Groups[1].Value.Trim().Trim('"').Trim("'")
                            $hasGeminiKey = ($gemVal.Length -gt 0) -and ($gemVal -notmatch '^(?i)(cambia_esto|your_.*|change_.*|placeholder|changeme|tu_contrasena|__.*__)$')
                        }
                        $modeMatch = [regex]::Match($envText, "(?m)^[ \t]*AI_MODE[ \t]*=[ \t]*([A-Za-z0-9_-]+)")
                        if ($modeMatch.Success) { $aiMode = $modeMatch.Groups[1].Value.ToLowerInvariant() }
                    } catch {
                        Write-WatchdogLog "WARN" "No se pudo leer config\.env: $($_.Exception.Message)"
                    }
                }

                # En off/local/aggregate el centinela funciona sin GEMINI_API_KEY (usa heuristica local)
                $needsKey = ($aiMode -eq "full")
                $aiLauncher = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                    Where-Object {
                        $_.CommandLine -and (
                            $_.CommandLine -like "*start_ai_guard*" -or
                            $_.CommandLine -like "*ocultar_guardia*" -or
                            $_.CommandLine -like "*ai_dns_guard.js*"
                        )
                    })

                $last = $script:launchBackoff["ai"]
                $cooling = ($last -and ((Get-Date) - $last).TotalSeconds -lt 300)

                if (-not $hasAghPass -or ($needsKey -and -not $hasGeminiKey)) {
                    if (-not $cooling) {
                        Write-WatchdogLog "WARN" "Centinela AI sin credenciales validas (ADGUARD_PASSWORD / GEMINI_API_KEY en modo full). No se relanza."
                        $script:launchBackoff["ai"] = Get-Date
                    }
                } elseif ($aiLauncher.Count -gt 0) {
                    if (-not $cooling) {
                        Write-WatchdogLog "INFO" "Lanzador del centinela AI ya en curso; se espera a que arranque."
                        $script:launchBackoff["ai"] = Get-Date
                    }
                } elseif ($cooling) {
                    # Enfriamiento: evita relanzar en bucle si arranca y muere.
                } else {
                    Write-WatchdogLog "WARN" "Centinela AI (ai_dns_guard.js) no esta en ejecucion. Relanzando..."
                    $script:launchBackoff["ai"] = Get-Date

                    $cmdPath = Join-Path $AdGuardDir "start_ai_guard.cmd"
                    $vbsPath = Join-Path $AdGuardDir "ocultar_guardia.vbs"
                    if (-not (Test-Path $cmdPath)) { $cmdPath = Join-Path $AdGuardDir "launchers\start_ai_guard.cmd" }
                    if (-not (Test-Path $vbsPath)) { $vbsPath = Join-Path $AdGuardDir "launchers\ocultar_guardia.vbs" }

                    try {
                        if (Test-Path $cmdPath) {
                            Start-Process -FilePath "cmd.exe" -ArgumentList "/c `"$cmdPath`"" -WindowStyle Hidden
                        } elseif (Test-Path $vbsPath) {
                            Start-Process -FilePath "wscript.exe" -ArgumentList $vbsPath -WindowStyle Hidden
                        } else {
                            Write-WatchdogLog "ERROR" "No se encontro lanzador (start_ai_guard.cmd / ocultar_guardia.vbs)."
                        }
                    } catch {
                        Write-WatchdogLog "ERROR" "Error lanzando centinela AI: $($_.Exception.Message)"
                    }

                    Start-Sleep -Seconds 3
                    $newAi = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*ai_dns_guard.js*" })
                    if ($newAi.Count -gt 0) {
                        Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Centinela AI relanzado con exito (PID: $($newAi[0].ProcessId))."
                        $script:launchBackoff.Remove("ai")
                    } else {
                        Write-WatchdogLog "ERROR" "Fallo el relanzamiento automatico de Centinela AI. Reintento en 5 minutos."
                    }
                }
            } elseif ($aiProc.Count -gt 1) {
                # Deduplicate multiple instances
                [void](Invoke-WithWatchdogStateLock -Reason 'terminar Centinela AI duplicado' -Action {
                    $aiProc | Select-Object -Skip 1 | ForEach-Object {
                        Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
                        Write-WatchdogLog "WARN" "Terminada instancia duplicada de Centinela AI (PID: $($_.ProcessId))."
                    }
                })
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando Centinela AI: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 3.5. DECOY DNS TRAFFIC (decoy_dns.js) HEALTH CHECK
        # --------------------------------------------------------------------------
        try {
            $decoyProc = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*decoy_dns.js*" })

            if ($decoyProc.Count -eq 0 -and -not ($bridgeHealthy -and $aghDnsHealthy)) {
                if ($cycle % 10 -eq 0) {
                    Write-WatchdogLog "INFO" "Decoy no se relanza: pipeline no sano (bridge=$bridgeHealthy dns=$aghDnsHealthy)."
                }
            } elseif ($decoyProc.Count -eq 0) {
                if ($null -eq $script:launchBackoff) { $script:launchBackoff = @{} }

                $decoyLauncher = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                    Where-Object {
                        $_.CommandLine -and (
                            $_.CommandLine -like "*start_decoy*" -or
                            $_.CommandLine -like "*ocultar_decoy*" -or
                            $_.CommandLine -like "*decoy_dns.js*"
                        )
                    })
                $lastDecoy = $script:launchBackoff["decoy"]
                $coolingDecoy = ($lastDecoy -and ((Get-Date) - $lastDecoy).TotalSeconds -lt 300)

                if ($decoyLauncher.Count -gt 0) {
                    if (-not $coolingDecoy) {
                        Write-WatchdogLog "INFO" "Lanzador del generador decoy ya en curso; se espera a que arranque."
                        $script:launchBackoff["decoy"] = Get-Date
                    }
                } elseif ($coolingDecoy) {
                    # Enfriamiento activo: no duplicar lanzamientos.
                } else {
                    Write-WatchdogLog "WARN" "Generador Decoy DNS no esta en ejecucion. Relanzando..."
                    $script:launchBackoff["decoy"] = Get-Date

                    $cmdPath = Join-Path $AdGuardDir "start_decoy.cmd"
                    $vbsPath = Join-Path $AdGuardDir "ocultar_decoy.vbs"
                    if (-not (Test-Path $cmdPath)) { $cmdPath = Join-Path $AdGuardDir "launchers\start_decoy.cmd" }
                    if (-not (Test-Path $vbsPath)) { $vbsPath = Join-Path $AdGuardDir "launchers\ocultar_decoy.vbs" }

                    try {
                        if (Test-Path $cmdPath) {
                            Start-Process -FilePath "cmd.exe" -ArgumentList "/c `"$cmdPath`"" -WindowStyle Hidden
                        } elseif (Test-Path $vbsPath) {
                            Start-Process -FilePath "wscript.exe" -ArgumentList $vbsPath -WindowStyle Hidden
                        } else {
                            Write-WatchdogLog "ERROR" "No se encontro lanzador (start_decoy.cmd / ocultar_decoy.vbs)."
                        }
                    } catch {
                        Write-WatchdogLog "ERROR" "Error lanzando generador decoy: $($_.Exception.Message)"
                    }

                    Start-Sleep -Seconds 3
                    $newDecoy = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*decoy_dns.js*" })
                    if ($newDecoy.Count -gt 0) {
                        Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Generador Decoy DNS relanzado con exito (PID: $($newDecoy[0].ProcessId))."
                        $script:launchBackoff.Remove("decoy")
                    } else {
                        Write-WatchdogLog "ERROR" "Fallo el relanzamiento del generador decoy. Reintento en 5 minutos."
                    }
                }
            } elseif ($decoyProc.Count -gt 1) {
                # Deduplicate multiple instances
                [void](Invoke-WithWatchdogStateLock -Reason 'terminar Decoy DNS duplicado' -Action {
                    $decoyProc | Select-Object -Skip 1 | ForEach-Object {
                        Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
                        Write-WatchdogLog "WARN" "Terminada instancia duplicada de Decoy DNS (PID: $($_.ProcessId))."
                    }
                })
            }
        } catch {
            Write-WatchdogLog "ERROR" "Error comprobando Generador Decoy: $($_.Exception.Message)"
        }

        # --------------------------------------------------------------------------
        # 3.9. MUTUAL RESURRECTION: recreate the guard task if it disappeared
        # --------------------------------------------------------------------------
        if ($cycle % 10 -eq 0) {
            try {
                $guardTask = Get-ScheduledTask -TaskName "AdGuardHome_Fortress_Guard" -ErrorAction SilentlyContinue
                if (-not $guardTask) {
                    $guardScript = Join-Path $AdGuardDir "watchdog-guard.ps1"
                    if (Test-Path $guardScript) {
                        $guardAction = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$guardScript`""
                        $guardTriggers = @(
                            (New-ScheduledTaskTrigger -AtStartup),
                            (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) -RepetitionInterval (New-TimeSpan -Minutes 10) -RepetitionDuration (New-TimeSpan -Days 3650))
                        )
                        $guardSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
                        if ($env:USERNAME -eq 'SYSTEM') {
                            $guardPrincipal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
                        } else {
                            $guardPrincipal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType S4U -RunLevel Highest
                        }
                        [void](Invoke-WithWatchdogStateLock -Reason 'recrear tarea guardian' -Action {
                            Register-ScheduledTask -TaskName "AdGuardHome_Fortress_Guard" -Action $guardAction -Trigger $guardTriggers -Settings $guardSettings -Principal $guardPrincipal -Force | Out-Null
                        })
                        Write-WatchdogLog "HEAL" "[ANTI-TAMPER] Guardian eliminado; tarea recreada."
                    }
                }
            } catch {
                Write-WatchdogLog "WARN" "No se pudo verificar el guardian: $($_.Exception.Message)"
            }
        }

        # --------------------------------------------------------------------------
        # 4. END-TO-END PIPELINE AUDIT (Every 10 cycles = ~5 minutes)
        # --------------------------------------------------------------------------
        if ($cycle % 10 -eq 0) {
            try {
                $pipeSw = [System.Diagnostics.Stopwatch]::StartNew()
                $pipe = Get-FortressPipeline -AdGuardDir $AdGuardDir
                $pipeSw.Stop()
                $pipelineHealthy = [bool]$pipe.Healthy

                if ($pipelineHealthy) {
                    Write-WatchdogLog "INFO" "[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK en $($pipeSw.ElapsedMilliseconds)ms."
                } else {
                    $torDetail = if ($pipe.TorExit) { if ($pipe.TorExit.Success) { 'ok' } else { $pipe.TorExit.Error } } else { 'sin-prueba' }
                    $bridgeDetail = if ($pipe.BridgeDns) { if ($pipe.BridgeDns.Success) { 'ok' } else { $pipe.BridgeDns.Error } } else { 'sin-prueba' }
                    $aghDetail = if ($pipe.AdGuardDns) { if ($pipe.AdGuardDns.Success) { 'ok' } else { $pipe.AdGuardDns.Error } } else { 'sin-prueba' }
                    Write-WatchdogLog "WARN" "[PIPELINE FAIL] torPort=$($pipe.TorPort) torExit=$torDetail bridgePort=$($pipe.BridgePort) bridgeDns=$bridgeDetail agh=$($pipe.AdGuardService) aghDns=$aghDetail"
                    if (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue) {
                        [void](Send-FortressAlert -Code 'PIPELINE_FAIL' -Level 'WARN' -Message ('Pipeline no sano (tor=' + $pipe.TorPort + ' puente=' + $pipe.BridgePort + ' adguard=' + $pipe.AdGuardService + '); revisa watchdog.log.') -AdGuardDir $AdGuardDir)
                    }

                    if (-not $pipe.TorPort -or ($pipe.TorExit -and -not $pipe.TorExit.Success)) {
                        $torExitFailCount++
                        Write-WatchdogLog "WARN" "Salida Tor no sana (Fallo $torExitFailCount de 2): $torDetail"
                        if ($torExitFailCount -ge 2 -and (Test-RepairCooldown -Last $lastTorRestart -Seconds 300)) {
                            Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Reiniciando Tor Service tras 2 auditorias con salida fallida..."
                            Add-FortressEvent -Code 'TOR_RESTART' -Level 'WARN' -Message 'Salida Tor fallida en 2 auditorias; reinicio de Tor.' -AdGuardDir $AdGuardDir
                            $lastTorRestart = Get-Date
                            $torExitFailCount = 0
                            [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar Tor tras auditoria' -Action {
                                Stop-Service -Name "tor" -Force -ErrorAction SilentlyContinue
                                Start-Sleep -Seconds 2
                                $torCheckStop = Get-Service -Name "tor" -ErrorAction SilentlyContinue
                                if ($torCheckStop -and $torCheckStop.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Stopped) {
                                    Get-Process -Name "tor" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
                                    Start-Sleep -Seconds 1
                                }
                                Start-Service -Name "tor" -ErrorAction SilentlyContinue
                                Start-Sleep -Seconds 5
                            })
                        } else {
                            Add-FortressEvent -Code 'TOR_EXIT_FAIL' -Level 'WARN' -Message "Salida Tor fallida: $torDetail" -AdGuardDir $AdGuardDir
                        }
                    } else {
                        $torExitFailCount = 0
                    }

                    if (-not $pipe.BridgePort -or ($pipe.BridgeDns -and -not $pipe.BridgeDns.Success)) {
                        if (Test-RepairCooldown -Last $lastBridgeRestart -Seconds 180) {
                            Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Reiniciando puente DoH/Tor tras auditoria fallida..."
                            Add-FortressEvent -Code 'BRIDGE_FAIL' -Level 'WARN' -Message "Puente fallido: $bridgeDetail" -AdGuardDir $AdGuardDir
                            $lastBridgeRestart = Get-Date
                            [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar puente tras auditoria' -Action {
                                $bridgeProcs = Get-FortressProcessList -Pattern '*doh-tor-bridge.js*'
                                foreach ($bp in $bridgeProcs) {
                                    try { Stop-Process -Id $bp.ProcessId -Force -ErrorAction SilentlyContinue } catch { }
                                }
                                Stop-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                                Start-Sleep -Seconds 1
                                Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                                Start-Sleep -Seconds 4
                            })
                        }
                    }

                    if ($pipe.AdGuardService -eq 'Running' -and $pipe.BridgeDns -and $pipe.BridgeDns.Success -and $pipe.AdGuardDns -and -not $pipe.AdGuardDns.Success) {
                        if (Test-RepairCooldown -Last $lastAghRestart -Seconds 300) {
                            Write-WatchdogLog "HEAL" "[AUTO-REPAIR] Reiniciando AdGuard tras auditoria DNS fallida..."
                            Add-FortressEvent -Code 'ADGUARD_DNS_FAIL' -Level 'WARN' -Message "AdGuard DNS fallido: $aghDetail" -AdGuardDir $AdGuardDir
                            $lastAghRestart = Get-Date
                            [void](Invoke-WithWatchdogStateLock -Reason 'reiniciar AdGuard tras auditoria' -Action {
                                Restart-Service -Name 'AdGuardHome' -Force -ErrorAction SilentlyContinue
                                Start-Sleep -Seconds 4
                            })
                        }
                    }
                }

                # La rotacion de circuito ya no se hace cada 5 minutos: eso
                # provocaba cortes durante la construccion del circuito.
                if ($cycle % 60 -eq 0) { Invoke-TorNewNym }
            } catch {
                Write-WatchdogLog "WARN" "Auditoria end-to-end fallo con excepcion: $($_.Exception.Message)"
            }
        }

    } catch {
        Write-WatchdogLog "ERROR" "Excepcion no controlada en ciclo del watchdog: $($_.Exception.Message)"
    }

    try {
        $decoyStatus = Get-FortressDecoyStatus -AdGuardDir $AdGuardDir
        $bridgeStatus = Get-FortressBridgeStatus -AdGuardDir $AdGuardDir
        $aiNow = @(Get-FortressProcessList -Pattern '*ai_dns_guard.js*')
        $decoyNow = @(Get-FortressProcessList -Pattern '*decoy_dns.js*')
        $state = @{
            cycle = $cycle
            tor = @{ port = $torPortOpen; service = (Get-FortressServiceStatus -Name 'tor'); failCount = $torFailCount }
            bridge = @{ healthy = $bridgeHealthy; status = $bridgeStatus }
            adguard = @{ service = (Get-FortressServiceStatus -Name 'AdGuardHome'); dnsHealthy = $aghDnsHealthy; failCount = $aghFailCount }
            pipeline = @{ healthy = $pipelineHealthy }
            decoy = @{ running = ($decoyNow.Count -gt 0); status = $decoyStatus }
            ai = @{ running = ($aiNow.Count -gt 0) }
            snort = @{ service = (Get-FortressServiceStatus -Name 'SnortIDS'); running = $snortRunning; logExists = $snortLogExists; logBytes = $snortLogBytes; notifyRunning = $snortNotifyRunning }
        }
        Write-FortressState -State $state -AdGuardDir $AdGuardDir
    } catch { }

    Start-Sleep -Seconds $CheckIntervalSeconds
}
