# Harness de pruebas Fase 2B/3 (sin tocar servicios, DNS ni firewall reales)
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mocks de test con parametros usados por las funciones simuladas.')]
param()
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$watchdogPath = Join-Path (Join-Path $repoRoot 'scripts') 'watchdog.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($watchdogPath, [ref]$tokens, [ref]$errors)
if ($errors -and $errors.Count -gt 0) { throw ('watchdog.ps1 con errores de sintaxis: ' + $errors[0].Message) }

foreach ($name in @(
    'Test-RepairCooldown',
    'Test-WatchdogPostNymGate',
    'Get-WatchdogBridgeEscalation',
    'Test-WatchdogTorPostBootGrace',
    'Wait-WatchdogBridgeRecovery'
)) {
    $fn = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name }, $true)
    if (-not $fn) { throw ('funcion ausente en watchdog.ps1: ' + $name) }
    . ([scriptblock]::Create($fn.Extent.Text))
}

$script:Clock = [DateTime]::Parse('2026-12-28T12:00:00Z').ToUniversalTime()
$script:Sleeps = @()
$script:PortOpen = $false
$script:DnsSuccess = $false
$script:ProbeTimeouts = @()

function Get-Date {
    return $script:Clock
}
function Start-Sleep {
    param([int]$Seconds)
    $script:Sleeps += $Seconds
    $script:Clock = $script:Clock.AddSeconds($Seconds)
}
function Test-PortOpen {
    param([string]$IP = '127.0.0.1', [int]$Port = 5336, [int]$TimeoutMs = 1500)
    return [bool]$script:PortOpen
}
function Test-FortressDnsQuery {
    param([string]$Name = 'example.com', [int]$Port = 5336, [int]$TimeoutMs = 12000)
    $script:ProbeTimeouts += $TimeoutMs
    return [pscustomobject]@{ Success = [bool]$script:DnsSuccess; Error = $(if ($script:DnsSuccess) { '' } else { 'simulado' }) }
}

$results = @()
function Assert-Eq {
    param($Actual, $Expected, [string]$Name)
    if (($Actual -is [bool]) -and ($Expected -is [bool])) {
        if ($Actual -ne $Expected) { throw ('ASSERT ' + $Name + ': esperado=' + $Expected + ' actual=' + $Actual) }
    } elseif ([string]$Actual -ne [string]$Expected) {
        throw ('ASSERT ' + $Name + ': esperado=' + $Expected + ' actual=' + $Actual)
    }
    $script:results += ($Name + '=OK')
}

# 8a. No se entra en Escalon 2/3 antes de 120 s desde NEWNYM.
$now = $script:Clock
Assert-Eq (Test-WatchdogPostNymGate -LastNewNym ($now.AddSeconds(-60))) $false 'post_nym_60s_blocked'
Assert-Eq (Test-WatchdogPostNymGate -LastNewNym ($now.AddSeconds(-119))) $false 'post_nym_119s_blocked'
Assert-Eq (Test-WatchdogPostNymGate -LastNewNym ($now.AddSeconds(-120))) $true 'post_nym_120s_allowed'

# 8b. Gracia post-arranque de Tor de 75 s activa incluso con Progress == 100.
$now = $script:Clock
Assert-Eq (Test-WatchdogTorPostBootGrace -CompletedAt ($now.AddSeconds(-74)) -Seconds 75) $true 'post_boot_74s_grace'
Assert-Eq (Test-WatchdogTorPostBootGrace -CompletedAt ($now.AddSeconds(-75)) -Seconds 75) $false 'post_boot_75s_end'
Assert-Eq (Test-WatchdogTorPostBootGrace -CompletedAt $null -Seconds 75) $false 'post_boot_null_no_grace'

# 8c. Tras reiniciar el puente se sondea cada 4 s hasta 20 s y se resuelve antes.
$script:Clock = [DateTime]::Parse('2026-12-28T12:00:00Z').ToUniversalTime()
$script:Sleeps = @()
$script:ProbeTimeouts = @()
$script:PortOpen = $false
$script:DnsSuccess = $false
$rec = Wait-WatchdogBridgeRecovery -WindowSeconds 20 -IntervalSeconds 4 -DnsTimeoutMs 14000
Assert-Eq $rec $false 'recovery_fails_after_window'
Assert-Eq ($script:Sleeps -join ',') '4,4,4,4,4' 'recovery_poll_every_4s_max_20s'

$script:Clock = [DateTime]::Parse('2026-12-28T12:00:00Z').ToUniversalTime()
$script:Sleeps = @()
$script:ProbeTimeouts = @()
$script:PortOpen = $true
$script:DnsSuccess = $true
$recOk = Wait-WatchdogBridgeRecovery -WindowSeconds 20 -IntervalSeconds 4 -DnsTimeoutMs 14000
Assert-Eq $recOk $true 'recovery_ok_probe'
Assert-Eq ($script:Sleeps -join ',') '4' 'recovery_first_probe_after_4s'
Assert-Eq ($script:ProbeTimeouts -join ',') '14000' 'recovery_dns_timeout_14000'

# 8d. Secuencia completa de escalones: t=0 -> 1/3 (NEWNYM), t=80 no repite, t=125 escala a 2/3.
$script:Clock = [DateTime]::Parse('2026-12-28T12:00:00Z').ToUniversalTime()
$lastNewNym = $null
$lastBridgeRestart = $null
$lastTorRestart = $null
$bridgeNewNymSent = $false
$esc0 = Get-WatchdogBridgeEscalation -BridgeHealthy $false -BridgeNewNymSent $bridgeNewNymSent -LastNewNym $lastNewNym -LastBridgeRestart $lastBridgeRestart -LastTorRestart $lastTorRestart
Assert-Eq $esc0 '1' 'escalation_t0_new_nym'
if ($esc0 -eq '1') { $lastNewNym = Get-Date; $bridgeNewNymSent = $true }
$script:Clock = $script:Clock.AddSeconds(80)
$esc80 = Get-WatchdogBridgeEscalation -BridgeHealthy $false -BridgeNewNymSent $bridgeNewNymSent -LastNewNym $lastNewNym -LastBridgeRestart $lastBridgeRestart -LastTorRestart $lastTorRestart
Assert-Eq $esc80 'none' 'escalation_t80_no_repeat_new_nym'
$script:Clock = $script:Clock.AddSeconds(45)
$esc125 = Get-WatchdogBridgeEscalation -BridgeHealthy $false -BridgeNewNymSent $bridgeNewNymSent -LastNewNym $lastNewNym -LastBridgeRestart $lastBridgeRestart -LastTorRestart $lastTorRestart
Assert-Eq $esc125 '2' 'escalation_t125_bridge_restart'
Assert-Eq (Get-WatchdogBridgeEscalation -BridgeHealthy $true -BridgeNewNymSent $true -LastNewNym $lastNewNym -LastBridgeRestart $lastBridgeRestart -LastTorRestart $lastTorRestart) 'none' 'escalation_healthy_none'

$results | ForEach-Object { Write-Output $_ }
Write-Output 'ALL_WATCHDOG_BRIDGEFIX_OK'
