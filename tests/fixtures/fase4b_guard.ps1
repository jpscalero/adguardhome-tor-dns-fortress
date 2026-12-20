[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mocks de test con parametros usados por las funciones simuladas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base = Join-Path $env:TEMP ('fortress-guard-' + [guid]::NewGuid().ToString('N'))
$target = Join-Path $base 'AdGuardHome'
$guardCopy = Join-Path $base 'watchdog-guard.ps1'
$trace = Join-Path $base 'trace.txt'
$env:GUARD_TRACE = $trace
$global:guardLockCalls = 0
$global:guardRestoreBusy = $false

function global:Enter-FortressStateLock {
    param([int]$TimeoutMs = 15000)
    $global:guardLockCalls++
    Add-Content -LiteralPath $env:GUARD_TRACE -Value 'ENTER'
    if (($global:guardLockCalls -ge 2) -and $global:guardRestoreBusy) {
        Add-Content -LiteralPath $env:GUARD_TRACE -Value 'ENTER_DENIED'
        return $false
    }
    return $true
}
function global:Exit-FortressStateLock { Add-Content -LiteralPath $env:GUARD_TRACE -Value 'EXIT' }
function global:Get-ScheduledTask {
    param([string]$TaskName, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    return [pscustomobject]@{ TaskName = $TaskName; Principal = $null }
}
function global:Start-ScheduledTask {
    param([string]$TaskName, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($TaskName -eq 'AdGuardHome_Fortress_DoHBridge') { Add-Content -LiteralPath $env:GUARD_TRACE -Value 'BRIDGE_START' }
}
function global:Stop-ScheduledTask { param([string]$TaskName, [Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Register-ScheduledTask { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Get-Service {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    return [pscustomobject]@{ Status = 'Running'; Name = $Name }
}
function global:Start-Service { param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Restart-Service {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    Add-Content -LiteralPath $env:GUARD_TRACE -Value ('RESTART_' + $Name)
}
function global:Get-NetFirewallRule {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    return [pscustomobject]@{ Enabled = 'True'; Name = $Name }
}
function global:Enable-NetFirewallRule { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Disable-NetFirewallRule { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:New-NetFirewallRule { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Get-FortressDnsProfile { param([string]$AdGuardDir) return 'tor' }
function global:Sync-FortressProfileFirewall { param([string]$ProfileName, [string]$TargetDir) return }
function global:Test-FortressDnsQuery {
    param([string]$Name, [string]$Server, [int]$Port = 53, [int]$TimeoutMs = 8000, [switch]$Tcp)
    return [pscustomobject]@{ Success = $true; Error = $null }
}
function global:Get-CimInstance { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return @() }
function global:Stop-Process { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Start-Sleep { param([Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
function global:Write-GuardLog { param([string]$Level, [string]$Message) return }

try {
    New-Item -ItemType Directory -Path $target -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'scripts\watchdog-guard.ps1') -Destination $guardCopy
    $integrity = Join-Path $target 'integrity-check.ps1'
    $fakeIntegrity = @'
param([string]$TargetDir = '', [switch]$Verify, [switch]$Restore)
if ($Verify) { Write-Output 'AdGuardHome.exe'; exit 3 }
if ($Restore) {
    Add-Content -LiteralPath $env:GUARD_TRACE -Value 'RESTORE'
    exit 0
}
exit 0
'@
    Set-Content -LiteralPath $integrity -Value $fakeIntegrity -Encoding ASCII

    # Caso 1: lock libre para -Restore; debe re-adquirirse y liberarse en finally.
    $global:guardLockCalls = 0
    $global:guardRestoreBusy = $false
    & $guardCopy -TargetDir $target -MaxHeartbeatAgeSeconds 300
    $lines1 = @(Get-Content -LiteralPath $trace)
    $enterIdx = @(0..($lines1.Count - 1) | Where-Object { $lines1[$_] -eq 'ENTER' })
    $exitIdx = @(0..($lines1.Count - 1) | Where-Object { $lines1[$_] -eq 'EXIT' })
    $restoreIdx = [array]::IndexOf($lines1, 'RESTORE')
    $restartIdx = [array]::IndexOf($lines1, 'RESTART_AdGuardHome')
    $bridgeIdx = [array]::IndexOf($lines1, 'BRIDGE_START')
    if ($enterIdx.Count -ne 2) { throw ('Se esperaban 2 ENTER (inicial + restore), traza: ' + ($lines1 -join ',')) }
    if ($exitIdx.Count -ne 2) { throw ('Se esperaban 2 EXIT, traza: ' + ($lines1 -join ',')) }
    if ($restoreIdx -lt 0 -or $restartIdx -lt 0 -or $bridgeIdx -lt 0) { throw ('Faltan acciones de restore/reinicio, traza: ' + ($lines1 -join ',')) }
    if (-not ($restoreIdx -gt $enterIdx[1] -and $restoreIdx -lt $exitIdx[1])) { throw ('RESTORE fuera del segundo cerrojo, traza: ' + ($lines1 -join ',')) }
    if (-not ($restartIdx -gt $enterIdx[1] -and $restartIdx -lt $exitIdx[1])) { throw ('RESTART fuera del segundo cerrojo, traza: ' + ($lines1 -join ',')) }
    if (-not ($bridgeIdx -gt $enterIdx[1] -and $bridgeIdx -lt $exitIdx[1])) { throw ('BRIDGE_START fuera del segundo cerrojo, traza: ' + ($lines1 -join ',')) }
    Write-Output 'OK b4_restore_and_restarts_inside_relocked_section'

    # Caso 2: lock ocupado en restore; no debe ejecutar -Restore ni reinicios.
    Remove-Item -LiteralPath $trace -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $target 'guard.log') -Force -ErrorAction SilentlyContinue
    $global:guardLockCalls = 0
    $global:guardRestoreBusy = $true
    & $guardCopy -TargetDir $target -MaxHeartbeatAgeSeconds 300
    $lines2 = @(Get-Content -LiteralPath $trace)
    if ($lines2 -contains 'RESTORE' -or ($lines2 | Where-Object { $_ -like 'RESTART_*' }) -or $lines2 -contains 'BRIDGE_START') {
        throw ('Acciones ejecutadas sin cerrojo, traza: ' + ($lines2 -join ','))
    }
    $logText = if (Test-Path (Join-Path $target 'guard.log')) { Get-Content -LiteralPath (Join-Path $target 'guard.log') -Raw } else { '' }
    if ($logText -notmatch 'integrity_restore_skipped_lock_busy') { throw ('guard.log sin constancia de omision por cerrojo: ' + $logText) }
    Write-Output 'OK b4_restore_skipped_when_lock_busy'
    Write-Output 'ALL_PHASE4B_GUARD_OK'
} finally {
    $global:guardLockCalls = 0
    $global:guardRestoreBusy = $false
    Remove-Item Env:\GUARD_TRACE -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
