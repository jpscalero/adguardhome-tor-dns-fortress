#Requires -Version 5.1
<#
.SYNOPSIS
    Guardian del watchdog: lo resucita y repara lo que el malware desactiva.

.DESCRIPTION
    Se ejecuta cada 10 minutos como SYSTEM (tarea AdGuardHome_Fortress_Guard):

      - Si el heartbeat tiene mas de 5 minutos, relanza el watchdog.
      - Si la tarea del watchdog desaparecio, la vuelve a registrar.
      - Arranca AdGuardHome, tor y unbound si estan detenidos.
      - Reactiva las reglas anti-fuga si alguien las apago.
      - Verifica los hashes de los scripts; si cambiaron, restaura la copia base
        y reinicia AdGuard Home.

    Todo queda en guard.log. No envia nada a la red.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\watchdog-guard.ps1
#>

[CmdletBinding()]
param(
    [string]$TargetDir = '',
    [int]$MaxHeartbeatAgeSeconds = 300
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$ErrorActionPreference = 'SilentlyContinue'

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

$logFile = Join-Path $TargetDir 'guard.log'
$heartbeat = Join-Path $TargetDir 'watchdog.heartbeat'
$watchdogTask = 'AdGuardHome_Fortress_Watchdog'
$guardTask = 'AdGuardHome_Fortress_Guard'
$watchdog = Join-Path $TargetDir 'watchdog.ps1'
$integrity = Join-Path $TargetDir 'integrity-check.ps1'
$actions = @()
$servicesRestarted = @()

function Write-GuardLog {
    param([string]$Level, [string]$Message)
    $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Level, $Message
    try {
        Add-Content -Path $logFile -Value $line -Encoding UTF8
        $item = Get-Item $logFile
        if ($item.Length -gt 512KB) {
            $old = $logFile + '.old'
            if (Test-Path $old) { Remove-Item $old -Force }
            Move-Item $logFile $old -Force
        }
    } catch { }
}

function Register-WatchdogTask {
    if (-not (Test-Path $watchdog)) { return }
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f $watchdog)
    $triggers = @(
        (New-ScheduledTaskTrigger -AtStartup),
        (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650))
    )
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
    $existingGuard = Get-ScheduledTask -TaskName $guardTask -ErrorAction SilentlyContinue
    if ($existingGuard -and $existingGuard.Principal -and $existingGuard.Principal.UserId -and ($existingGuard.Principal.UserId -notmatch 'SYSTEM$')) {
        $principal = New-ScheduledTaskPrincipal -UserId $existingGuard.Principal.UserId -LogonType S4U -RunLevel Highest
    } elseif ($env:USERNAME -and ($env:USERNAME -ne 'SYSTEM')) {
        $principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType S4U -RunLevel Highest
    } else {
        $principal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    }
    Register-ScheduledTask -TaskName $watchdogTask -Action $action -Trigger $triggers -Settings $settings -Principal $principal -Force | Out-Null
    $script:actions += 'watchdog_task_recreated'
}

function Ensure-Service {
    param([string]$Name)
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if (-not $svc) { return }
    if ($svc.Status -ne 'Running') {
        Start-Service -Name $Name -ErrorAction SilentlyContinue
        # B4: sin Start-Sleep dentro del cerrojo; la espera se hace fuera.
        $script:servicesRestarted += $Name
        $script:actions += ('service_' + $Name + '_restarted')
    }
}

# Cerrojo compartido con failsafe/watchdog para no contradecir cambios de estado.
$stateLockHeld = $false
if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
    $stateLockHeld = Enter-FortressStateLock -TimeoutMs 15000
    if (-not $stateLockHeld) {
        Write-GuardLog 'WARN' 'Bloqueo de estado ocupado por otro componente; se omite esta vuelta.'
        exit 0
    }
}
try {
# 1. Heartbeat y tarea del watchdog.
$task = Get-ScheduledTask -TaskName $watchdogTask -ErrorAction SilentlyContinue
if (-not $task) {
    Register-WatchdogTask
} else {
    $age = 999999
    if (Test-Path $heartbeat) { $age = ((Get-Date) - (Get-Item $heartbeat).LastWriteTime).TotalSeconds }
    if ($age -gt $MaxHeartbeatAgeSeconds) {
        Start-ScheduledTask -TaskName $watchdogTask -ErrorAction SilentlyContinue
        $script:actions += 'watchdog_restarted'
    }
}

# 2. Servicios del nucleo (unbound solo si el perfil activo lo usa).
foreach ($svc in @('AdGuardHome', 'tor')) {
    Ensure-Service -Name $svc
}
$unboundNeeded = $false
$aghYaml = Join-Path $TargetDir 'AdGuardHome.yaml'
$envFile = Join-Path $TargetDir 'config\.env'
if ((Test-Path $aghYaml) -and ((Get-Content -Path $aghYaml -Raw -ErrorAction SilentlyContinue) -match '127\.0\.0\.1:5335')) {
    $unboundNeeded = $true
} elseif ((Test-Path $envFile) -and ((Get-Content -Path $envFile -Raw -ErrorAction SilentlyContinue) -match '(?m)^[ \t]*DNS_PROFILE[ \t]*=[ \t]*privacy\b')) {
    $unboundNeeded = $true
}
if ($unboundNeeded) {
    Ensure-Service -Name 'unbound'
}

# 3. Reglas anti-fuga (solo si AdGuardHome esta Running; si esta caido el failsafe gestiona la emergencia).
$aghSvcState = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
if ($aghSvcState -and $aghSvcState.Status -eq 'Running') {
    $activeProfileGuard = if (Get-Command Get-FortressDnsProfile -ErrorAction SilentlyContinue) {
        Get-FortressDnsProfile -AdGuardDir $TargetDir
    } else {
        'tor'
    }
    if (Get-Command Sync-FortressProfileFirewall -ErrorAction SilentlyContinue) {
        Sync-FortressProfileFirewall -ProfileName $activeProfileGuard -TargetDir $TargetDir
    }
    $dohPublicIps = @('1.1.1.1', '1.0.0.1', '8.8.8.8', '8.8.4.4', '9.9.9.9', '149.112.112.112', '94.140.14.14', '94.140.14.15', '208.67.222.222', '208.67.220.220')
    $rules = @(
        'AdGuard_Block_Outbound_DNS_UDP',
        'AdGuard_Block_Outbound_DNS_TCP',
        'AdGuard_Block_Outbound_DOT_853',
        'AdGuard_Block_Outbound_DOQ_853',
        'AdGuard_Block_Outbound_DOH_IPs_TCP',
        'AdGuard_Block_Outbound_DOH_IPs_UDP',
        'AdGuard_Block_Outbound_MDNS'
    )
    foreach ($name in $rules) {
        if ($activeProfileGuard -eq 'privacy' -and $name -in @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')) {
            continue
        }
        $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
        if ((-not $rule) -or ($rule.Enabled -ne 'True')) {
            if ($rule) { Enable-NetFirewallRule -Name $name -ErrorAction SilentlyContinue }
            elseif ($name -eq 'AdGuard_Block_Outbound_DNS_UDP') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound Plaintext DNS UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 53 -Enabled True | Out-Null
            } elseif ($name -eq 'AdGuard_Block_Outbound_DNS_TCP') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound Plaintext DNS TCP' -Direction Outbound -Action Block -Protocol TCP -RemotePort 53 -Enabled True | Out-Null
            } elseif ($name -eq 'AdGuard_Block_Outbound_DOT_853') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound DNS-over-TLS 853' -Direction Outbound -Action Block -Protocol TCP -RemotePort 853 -Enabled True | Out-Null
            } elseif ($name -eq 'AdGuard_Block_Outbound_DOQ_853') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound DNS-over-QUIC 853 UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 853 -Enabled True | Out-Null
            } elseif ($name -eq 'AdGuard_Block_Outbound_DOH_IPs_TCP') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound Direct DoH IPs 443 TCP' -Direction Outbound -Action Block -Protocol TCP -RemotePort 443 -RemoteAddress $dohPublicIps -Enabled True | Out-Null
            } elseif ($name -eq 'AdGuard_Block_Outbound_DOH_IPs_UDP') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound Direct DoH IPs 443 UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 443 -RemoteAddress $dohPublicIps -Enabled True | Out-Null
            } elseif ($name -eq 'AdGuard_Block_Outbound_MDNS') {
                New-NetFirewallRule -Name $name -DisplayName 'AdGuard - Block Outbound mDNS 5353' -Direction Outbound -Action Block -Protocol UDP -RemotePort 5353 -Enabled True | Out-Null
            }
            $script:actions += ('rule_' + $name + '_restored')
        }
    }
    # B4: comprobar resolucion DNS real, no solo que el servicio este Running.
    if (Get-Command Test-FortressDnsQuery -ErrorAction SilentlyContinue) {
        $dnsProbe = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 8000
        if (-not $dnsProbe.Success) {
            Write-GuardLog 'WARN' ('AdGuardHome Running pero la resolucion DNS real falla: ' + [string]$dnsProbe.Error)
            $script:actions += 'adguard_dns_probe_failed'
        }
    }
    if ($activeProfileGuard -eq 'privacy') {
        $unboundExeGuard = ''
        if (Get-Command Resolve-FortressUnboundExe -ErrorAction SilentlyContinue) {
            $unboundExeGuard = Resolve-FortressUnboundExe -TargetDir $TargetDir
        }
        if (-not $unboundExeGuard) {
            foreach ($ubCandidate in @((Join-Path $TargetDir 'unbound\unbound.exe'), $(if ($env:ProgramFiles) { Join-Path $env:ProgramFiles 'Unbound\unbound.exe' } else { '' }))) {
                if ($ubCandidate -and (Test-Path -LiteralPath $ubCandidate)) { $unboundExeGuard = $ubCandidate; break }
            }
        }
        $aghExeGuard = Join-Path $TargetDir 'AdGuardHome.exe'
        $privacySpecs = @(
            @{ Name = 'AdGuard_Allow_Unbound_DNS_UDP'; Display = 'AdGuard - Allow Unbound Recursive DNS UDP 53'; Action = 'Allow'; Protocol = 'UDP'; Program = $unboundExeGuard },
            @{ Name = 'AdGuard_Allow_Unbound_DNS_TCP'; Display = 'AdGuard - Allow Unbound Recursive DNS TCP 53'; Action = 'Allow'; Protocol = 'TCP'; Program = $unboundExeGuard },
            @{ Name = 'AdGuard_Block_AdGuard_Direct_DNS_UDP'; Display = 'AdGuard - Block AdGuardHome Direct DNS UDP 53'; Action = 'Block'; Protocol = 'UDP'; Program = $aghExeGuard },
            @{ Name = 'AdGuard_Block_AdGuard_Direct_DNS_TCP'; Display = 'AdGuard - Block AdGuardHome Direct DNS TCP 53'; Action = 'Block'; Protocol = 'TCP'; Program = $aghExeGuard }
        )
        foreach ($spec in $privacySpecs) {
            $rule = Get-NetFirewallRule -Name $spec.Name -ErrorAction SilentlyContinue
            if ($rule -and $rule.Enabled -ne 'True') {
                Enable-NetFirewallRule -Name $spec.Name -ErrorAction SilentlyContinue
                $script:actions += ('rule_' + $spec.Name + '_restored')
            } elseif (-not $rule -and $spec.Program -and (Test-Path -LiteralPath $spec.Program)) {
                New-NetFirewallRule -Name $spec.Name -DisplayName $spec.Display -Direction Outbound -Action $spec.Action -Protocol $spec.Protocol -RemotePort 53 -Program $spec.Program -Enabled True | Out-Null
                $script:actions += ('rule_' + $spec.Name + '_restored')
            }
        }
        foreach ($globalName in @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')) {
            $globalRule = Get-NetFirewallRule -Name $globalName -ErrorAction SilentlyContinue
            if ($globalRule -and $globalRule.Enabled -eq 'True') {
                Disable-NetFirewallRule -Name $globalName -ErrorAction SilentlyContinue
                $script:actions += ('rule_' + $globalName + '_disabled_for_privacy')
            }
        }
    }
}

} finally {
    if ($stateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
}

# B4: las esperas por servicios reiniciados se hacen fuera del cerrojo.
if ($servicesRestarted.Count -gt 0) {
    Start-Sleep -Seconds 2
}

# 4. Integridad del codigo: fuera del cerrojo de estado (proceso propio).
if (Test-Path $integrity) {
    $verifyOut = (& powershell.exe -ExecutionPolicy Bypass -NoProfile -File $integrity -Verify -TargetDir $TargetDir 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0) {
        Write-GuardLog 'CRITICAL' 'Integridad de scripts alterada; restaurando copia base.'
        # B4 (Fase 4b): -Verify es solo lectura y puede ir sin cerrojo, pero
        # -Restore y los reinicios deben re-adquirir Global\FortressStateLock
        # y liberarlo siempre en finally.
        $restoreLockHeld = $false
        if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
            $restoreLockHeld = [bool](Enter-FortressStateLock -TimeoutMs 15000)
        }
        if (-not $restoreLockHeld) {
            Write-GuardLog 'WARN' 'Cerrojo de estado ocupado o ausente; se omite -Restore en esta vuelta.'
            $script:actions += 'integrity_restore_skipped_lock_busy'
        } else {
            try {
                & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $integrity -Restore -TargetDir $TargetDir | Out-Null
                if ($verifyOut -match 'AdGuardHome\.exe') {
                    Restart-Service -Name 'AdGuardHome' -Force -ErrorAction SilentlyContinue
                    $script:actions += 'adguard_restarted_after_exe_restore'
                }
                $script:actions += 'integrity_restored'
                # Reciclar procesos que ejecutan codigo restaurado (puente, centinela y senuelo).
                Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                    Where-Object {
                        $_.Name -eq 'node.exe' -and $_.CommandLine -and (
                            $_.CommandLine -like '*ai_dns_guard.js*' -or
                            $_.CommandLine -like '*decoy_dns.js*'
                        )
                    } |
                    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; $script:actions += 'node_recycled_after_restore' }
                $bridgeTask = Get-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                if ($bridgeTask) {
                    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -eq 'node.exe' -and $_.CommandLine -like '*doh-tor-bridge.js*' } |
                        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
                    Stop-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                    Start-Sleep -Milliseconds 500
                    Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_DoHBridge' -ErrorAction SilentlyContinue
                    $script:actions += 'doh_bridge_restarted_after_restore'
                }
            } finally {
                if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
            }
        }
    }
}

# 5. Guardian presente (si alguien lo borra, se recrea en la siguiente vuelta
#    del watchdog; aqui solo se deja constancia).
if (-not (Get-ScheduledTask -TaskName $guardTask -ErrorAction SilentlyContinue)) {
    $script:actions += 'guard_task_missing'
}

if ($actions.Count -gt 0) {
    Write-GuardLog 'HEAL' ('Acciones: ' + ($actions -join ', '))
} elseif (Test-Path $logFile) {
    Write-GuardLog 'INFO' 'Sin intervenciones.'
}
exit 0
