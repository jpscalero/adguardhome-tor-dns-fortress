#Requires -Version 5.1
<#
.SYNOPSIS
    Vigila SnortIDS, el proceso snort, alert.ids y las tareas de integracion.

.DESCRIPTION
    Comprueba el servicio, el proceso y las tareas Snort_Notify_Watcher /
    Snort_LogRotate. Reinicia SnortIDS solo si el servicio esta parado o el
    proceso snort no existe, con un maximo de 3 reinicios por hora. Una red
    tranquila puede dejar alert.ids sin cambios: eso no es un fallo. Escribe
    en C:\Snort\log\snort-health.log.
#>

$ErrorActionPreference = 'Continue'
$fortressHealth = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path -LiteralPath $fortressHealth) { . $fortressHealth }
$logFile = 'C:\Snort\log\snort-health.log'
$stateFile = 'C:\Snort\log\snort-health-state.json'
$alertFile = 'C:\Snort\log\alert.ids'
$rotateLock = 'C:\Snort\log\.rotating'

function Write-HealthLog {
    param([string]$Level, [string]$Message)
    $line = '[{0}] [{1}] {2}' -f ([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')), $Level, $Message
    try {
        if ((Test-Path $logFile) -and ((Get-Item $logFile).Length -gt 1MB)) {
            Move-Item -Path $logFile -Destination ($logFile + '.old') -Force -ErrorAction SilentlyContinue
        }
        Add-Content -Path $logFile -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue
    } catch { $null = $_ }
}

if (Test-Path $rotateLock) {
    Write-HealthLog 'SKIP' 'Rotacion de alert.ids en curso.'
    exit 0
}

$svc = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
if (-not $svc) {
    Write-HealthLog 'ERROR' 'El servicio SnortIDS no existe.'
    exit 1
}

$proc = Get-Process -Name 'snort' -ErrorAction SilentlyContinue
$alert = Get-Item -Path $alertFile -ErrorAction SilentlyContinue
$age = if ($alert) { [int]([DateTime]::UtcNow - $alert.LastWriteTimeUtc).TotalMinutes } else { -1 }
$needRestart = ($svc.Status -ne 'Running') -or (-not $proc)
if (-not $alert) { Write-HealthLog 'WARN' 'alert.ids no existe; puede ser normal si no hay alertas.' }

function ConvertTo-SnortRestartUtc {
    param($Value)
    if ($null -eq $Value) { return $null }
    if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
    $text = ([string]$Value).Trim()
    if (-not $text) { return $null }
    # Compatibilidad con estados antiguos serializados por PS 5.1 (/Date(ms)/).
    if ($text -match '^/Date\((-?\d+)\)/$') {
        try { return [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$matches[1]).UtcDateTime } catch { return $null }
    }
    $styles = [System.Globalization.DateTimeStyles]::AssumeUniversal -bor [System.Globalization.DateTimeStyles]::AdjustToUniversal
    try { return [DateTime]::Parse($text, [System.Globalization.CultureInfo]::InvariantCulture, $styles) } catch { return $null }
}

function ConvertTo-SnortRestartStateJson {
    param([object[]]$Timestamps = @())
    $iso = @()
    foreach ($item in @($Timestamps)) {
        $dt = ConvertTo-SnortRestartUtc -Value $item
        if ($dt) { $iso += $dt.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') }
    }
    # JSON manual: PowerShell 5.1 desenvuelve arrays de 0/1 elementos al usar
    # la pipeline con ConvertTo-Json y dejaria de ser un array JSON.
    $parts = @()
    foreach ($ts in $iso) { $parts += ('"' + $ts + '"') }
    return ('[' + ($parts -join ',') + ']')
}

$restarts = @()
if (Test-Path $stateFile) {
    try {
        $raw = Get-Content -Path $stateFile -Raw -ErrorAction Stop
        if ($raw) {
            $parsedState = $raw | ConvertFrom-Json
            if ($null -ne $parsedState) { $restarts = @($parsedState) }
        }
    } catch { $restarts = @() }
}
$cutoffUtc = [DateTime]::UtcNow.AddHours(-1)
$restarts = @($restarts | ForEach-Object { ConvertTo-SnortRestartUtc -Value $_ } | Where-Object { $_ -and ($_.ToUniversalTime() -gt $cutoffUtc) } | ForEach-Object { $_.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') })

if ($needRestart) {
    if ($restarts.Count -ge 3) {
        Write-HealthLog 'ERROR' 'Tres reinicios en una hora; no se reinicia otra vez. Revisa SnortIDS y alert.ids.'
        exit 1
    }
    $svcMutex = if (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue) {
        New-FortressSharedMutex -Name 'Global\FortressSnortService'
    } else {
        New-Object System.Threading.Mutex($false, 'Global\FortressSnortService')
    }
    $svcMutexGot = $false
    try { $svcMutexGot = $svcMutex.WaitOne(15000) } catch [System.Threading.AbandonedMutexException] { $svcMutexGot = $true } catch { $svcMutexGot = $false }
    if (-not $svcMutexGot) {
        Write-HealthLog 'SKIP' 'El watchdog u otro proceso esta operando SnortIDS; se omite el reinicio.'
        $svcMutex.Dispose()
        exit 0
    }
    $stateLockHeld = $false
    if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
        $stateLockHeld = [bool](Enter-FortressStateLock -TimeoutMs 10000)
        if (-not $stateLockHeld) {
            Write-HealthLog 'SKIP' 'Bloqueo de estado ocupado; se omite el reinicio de SnortIDS.'
            try { $svcMutex.ReleaseMutex() } catch { $null = $_ }
            $svcMutex.Dispose()
            exit 0
        }
    }
    try {
        $svc = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
        $procNow = Get-Process -Name 'snort' -ErrorAction SilentlyContinue
        if ($svc -and $svc.Status -eq 'Running' -and $procNow) {
            Write-HealthLog 'SKIP' 'SnortIDS ya recuperado por otro componente (watchdog); no se reinicia.'
        } else {
            Write-HealthLog 'WARN' "Reiniciando SnortIDS (estado=$($svc.Status), proceso=$([bool]$procNow), alertAgeMin=$age)."
            try {
                Restart-Service -Name 'SnortIDS' -Force -ErrorAction Stop
                (Get-Service -Name 'SnortIDS').WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
                $restarts += [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
                $restartJson = ConvertTo-SnortRestartStateJson -Timestamps @($restarts)
                [System.IO.File]::WriteAllText($stateFile, $restartJson, (New-Object System.Text.UTF8Encoding($false)))
                Write-HealthLog 'INFO' 'SnortIDS arrancado correctamente.'
            } catch {
                Write-HealthLog 'ERROR' "No se pudo arrancar SnortIDS: $($_.Exception.Message)"
                exit 1
            }
        }
    } finally {
        if ($stateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
        try { $svcMutex.ReleaseMutex() } catch { $null = $_ }
        $svcMutex.Dispose()
    }
}

# F-30 (4k): Get-ScheduledTaskInfo no expone .State; Running + 0x800710E0 (ERROR_IGNORE_NEW) no es fallo.
function Test-SnortTaskResultIgnored {
    param([string]$TaskName, [string]$TaskState, [int64]$LastResult)
    return (($TaskName -eq 'Snort_Notify_Watcher') -and ($TaskState -eq 'Running') -and ($LastResult -eq 2147946720))
}

foreach ($name in @('Snort_Notify_Watcher', 'Snort_LogRotate', 'Snort_NetRefresh')) {
    $task = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    if (-not $task) {
        Write-HealthLog 'ERROR' "La tarea $name no existe."
        continue
    }
    if ($task.State -eq 'Disabled') {
        Write-HealthLog 'ERROR' "La tarea $name esta deshabilitada."
        continue
    }
    # F-10 (4j): el watcher debe estar Running de forma continua.
    if (($name -eq 'Snort_Notify_Watcher') -and ($task.State -ne 'Running')) {
        Write-HealthLog 'WARN' "La tarea $name no esta Running (estado=$($task.State))."
    }
    # LastTaskResult distinto de 0 (excluyendo 267009 = tarea en ejecucion) indica fallo.
    $taskInfo  = Get-ScheduledTaskInfo -TaskName $name -ErrorAction SilentlyContinue
    $taskObj   = Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
    $taskState = if ($taskObj) { [string]$taskObj.State } else { '' }
    if ($taskInfo -and ($null -ne $taskInfo.LastTaskResult)) {
        $lastResult = [int64]$taskInfo.LastTaskResult
        $isIgnoreNewRunning = Test-SnortTaskResultIgnored -TaskName $name -TaskState $taskState -LastResult $lastResult
        if (($lastResult -ne 0) -and ($lastResult -ne 267009) -and (-not $isIgnoreNewRunning)) {
            Write-HealthLog 'WARN' "La tarea $name termino con LastTaskResult=$lastResult."
        }
    }
}

try {
    $free = (Get-PSDrive -Name C -ErrorAction Stop).Free
    if ($free -lt 2GB) { Write-HealthLog 'ERROR' 'Menos de 2 GB libres en C:.' }
} catch { $null = $_ }

Write-HealthLog 'OK' "servicio=$($svc.Status) proceso=$([bool]$proc) alertAgeMin=$age"
exit 0
