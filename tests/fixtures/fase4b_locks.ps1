$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$healthPath = Join-Path $repo 'scripts\fortress-health.ps1'
. $healthPath
$suffix = [guid]::NewGuid().ToString('N')
$wdName = 'Local\FortressTestWatchdog_' + $suffix
$anName = 'Local\FortressTestAnalyzer_' + $suffix

# 1. Un proceso (o el watchdog) retiene Local\...Watchdog: el lock del analyzer
#    debe ser independiente y adquirirse igualmente.
$wd = New-Object System.Threading.Mutex($false, $wdName)
$wdGot = $wd.WaitOne(1000)
if (-not $wdGot) { throw 'No se pudo retener el mutex watchdog simulado' }
try {
    $got = Enter-FortressAnalyzerLock -MutexName $anName -TimeoutMs 1000
    if (-not $got) { throw 'Enter-FortressAnalyzerLock bloqueado por el mutex watchdog' }
    Exit-FortressAnalyzerLock
    Write-Output 'OK a5_analyzer_lock_independent_of_watchdog'
} finally {
    try { $wd.ReleaseMutex() } catch {}
    $wd.Dispose()
}

$childPath = Join-Path $env:TEMP ('fortress-analyzer-lock-child-' + $suffix + '.ps1')
$childCode = @'
param([string]$Name, [string]$HealthPath)
. $HealthPath
$got = Enter-FortressAnalyzerLock -MutexName $Name -TimeoutMs 200
if ($got) { Exit-FortressAnalyzerLock }
Write-Output ('got=' + $got)
'@
Set-Content -LiteralPath $childPath -Value $childCode -Encoding ASCII
try {
    $heldGot = Enter-FortressAnalyzerLock -MutexName $anName -TimeoutMs 1000
    if (-not $heldGot) { throw 'No se pudo adquirir el mutex analyzer libre' }
    $blocked = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $childPath -Name $anName -HealthPath $healthPath | Out-String).Trim()
    if ($blocked -ne 'got=False') { throw ('Hijo con analyzer lock retenido: ' + $blocked) }
    Exit-FortressAnalyzerLock
    $free = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $childPath -Name $anName -HealthPath $healthPath | Out-String).Trim()
    if ($free -ne 'got=True') { throw ('Hijo tras liberar analyzer lock: ' + $free) }
    Write-Output 'OK a5_analyzer_lock_contention_and_release'
} finally {
    Remove-Item -LiteralPath $childPath -Force -ErrorAction SilentlyContinue
}
Write-Output 'ALL_PHASE4B_LOCKS_OK'
