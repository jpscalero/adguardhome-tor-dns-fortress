#Requires -Version 5.1
<#
.SYNOPSIS
    Rotacion segura de logs de Snort IDS en Windows (alert.ids y snort.log.*).

.DESCRIPTION
    Verifica el tamano de C:\Snort\log\alert.ids, archiva el fichero y limpia
    capturas antiguas. Pausa SnortIDS durante el archivado y verifica que vuelve
    a arrancar. Escribe un log propio en C:\Snort\log\snort-logrotate.log.
#>

[CmdletBinding()]
param(
    [string]$LogDir = 'C:\Snort\log',
    [string]$ServiceName = 'SnortIDS',
    [long]$MaxAlertBytes = 10485760,
    [int]$KeepArchives = 14,
    [int]$PacketLogRetentionHours = 24,
    [int]$KeepServiceLogs = 10,
    [switch]$Force
)

$ErrorActionPreference = 'Continue'
$fortressHealth = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path -LiteralPath $fortressHealth) { . $fortressHealth }
$alertFile = Join-Path $LogDir 'alert.ids'
$archiveDir = Join-Path $LogDir 'archive'
$rotateLock = Join-Path $LogDir '.rotating'
$logFile = Join-Path $LogDir 'snort-logrotate.log'

function Write-RotateLog {
    param([string]$Level, [string]$Message)
    $line = '[{0}] [{1}] {2}' -f ([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')), $Level, $Message
    try {
        if ((Test-Path $logFile) -and ((Get-Item $logFile).Length -gt 1MB)) {
            Move-Item -Path $logFile -Destination ($logFile + '.old') -Force -ErrorAction SilentlyContinue
        }
        Add-Content -Path $logFile -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue
    } catch { $null = $_ }
}

if (-not (Test-Path $LogDir)) { exit 0 }
if (-not (Test-Path $archiveDir)) { New-Item -ItemType Directory -Path $archiveDir -Force | Out-Null }

# 1. Limpiar capturas binarias snort.log.* antiguas o excesivas
$cutoff = (Get-Date).AddHours(-$PacketLogRetentionHours)
$pktLogs = @(Get-ChildItem -Path $LogDir -Filter 'snort.log.*' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
$idx = 0
foreach ($pl in $pktLogs) {
    $idx++
    if ($idx -eq 1 -and $pl.LastWriteTime -gt $cutoff -and $pl.Length -lt 104857600) { continue }
    if ($pl.LastWriteTime -lt $cutoff -or $idx -gt 5) {
        Remove-Item -Path $pl.FullName -Force -ErrorAction SilentlyContinue
    }
}

# 1.5. Rotar/purgar logs historicos de NSSM (conservar los KeepServiceLogs mas recientes)
#      y rotar snort-notify.log si supera 1 MB.
foreach ($prefix in @('snort-service.stderr-', 'snort-service.stdout-')) {
    $svcLogs = @(Get-ChildItem -Path $LogDir -Filter ($prefix + '*.log') -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($svcLogs.Count -gt $KeepServiceLogs) {
        $removed = 0
        $svcLogs | Select-Object -Skip $KeepServiceLogs | ForEach-Object {
            Remove-Item -Path $_.FullName -Force -ErrorAction SilentlyContinue
            if (-not (Test-Path -LiteralPath $_.FullName)) { $removed++ }
        }
        if ($removed -gt 0) { Write-RotateLog 'INFO' ("Purgados {0} logs historicos de NSSM ({1})." -f $removed, $prefix) }
    }
}
$notifyLog = Join-Path (Join-Path $LogDir 'notify') 'snort-notify.log'
if ((Test-Path -LiteralPath $notifyLog) -and ((Get-Item -LiteralPath $notifyLog -ErrorAction SilentlyContinue).Length -gt 1MB)) {
    $notifyOld = $notifyLog + '.old'
    if (Test-Path -LiteralPath $notifyOld) { Remove-Item -LiteralPath $notifyOld -Force -ErrorAction SilentlyContinue }
    Move-Item -LiteralPath $notifyLog -Destination $notifyOld -Force -ErrorAction SilentlyContinue
    Write-RotateLog 'INFO' 'snort-notify.log rotado a .old (superaba 1 MB).'
}

# 2. Rotar alert.ids si supera MaxAlertBytes o si se solicita -Force
if (-not (Test-Path $alertFile)) { Write-RotateLog 'SKIP' 'alert.ids no existe'; exit 0 }
$item = Get-Item -Path $alertFile -ErrorAction SilentlyContinue
if (-not $item) { Write-RotateLog 'SKIP' 'alert.ids no accesible'; exit 0 }
if ((-not $Force) -and ($item.Length -lt $MaxAlertBytes)) { exit 0 }
if ($item.Length -eq 0) { Write-RotateLog 'SKIP' 'alert.ids vacio'; exit 0 }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$staged = Join-Path $archiveDir ("alert-$stamp.ids")
$zipPath = Join-Path $archiveDir ("alert-$stamp.ids.zip")
$svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
$wasRunning = ($svc -and $svc.Status -eq 'Running')
$exitCode = 0
$moved = $false

$rotateMutex = if (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue) {
    New-FortressSharedMutex -Name 'Global\FortressSnortService'
} else {
    New-Object System.Threading.Mutex($false, 'Global\FortressSnortService')
}
$rotateMutexGot = $false
try { $rotateMutexGot = $rotateMutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $rotateMutexGot = $true } catch { $rotateMutexGot = $false }
if (-not $rotateMutexGot) {
    Write-RotateLog 'SKIP' 'Otro proceso opera SnortIDS; rotacion omitida.'
    $rotateMutex.Dispose()
    exit 0
}
$stateLockHeld = $false
if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
    $stateLockHeld = [bool](Enter-FortressStateLock -TimeoutMs 5000)
    if (-not $stateLockHeld) {
        Write-RotateLog 'SKIP' 'Bloqueo de estado ocupado por otro componente; rotacion omitida.'
        try { $rotateMutex.ReleaseMutex() } catch { $null = $_ }
        $rotateMutex.Dispose()
        exit 0
    }
}
# B5: la comprobacion .rotating se hace ya dentro del mutex y del cerrojo; el
# release de ambos se garantiza en finally para todos los caminos.
$heldRotateLock = $false
try {
    if (Test-Path -LiteralPath $rotateLock) {
        Write-RotateLog 'SKIP' 'rotacion ya en curso'
        $exitCode = 0
    } else {
        $heldRotateLock = $true
        'rotating' | Out-File -FilePath $rotateLock -Encoding ASCII -Force
        $innerOk = $true
        try {
            if ($wasRunning) {
                Stop-Service -Name $ServiceName -Force -ErrorAction Stop
                (Get-Service -Name $ServiceName).WaitForStatus('Stopped', [TimeSpan]::FromSeconds(20))
            }

            for ($i = 0; $i -lt 3 -and -not $moved; $i++) {
                try {
                    Move-Item -Path $alertFile -Destination $staged -Force -ErrorAction Stop
                    $moved = $true
                } catch {
                    Start-Sleep -Seconds 2
                }
            }
            if (-not $moved) { throw 'No se pudo mover alert.ids; Snort sigue bloqueandolo.' }

            [System.IO.File]::WriteAllText($alertFile, '', (New-Object System.Text.UTF8Encoding($false)))
            # F-02 (4j): el alert.ids nuevo conserva la ACL restringida tras cada rotacion
            # (SYSTEM/Admins Full; LOCAL SERVICE solo lectura).
            & icacls $alertFile /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' '*S-1-5-19:R' 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) {
                throw ('No se pudo aplicar la ACL restringida a alert.ids (icacls codigo ' + $LASTEXITCODE + ').')
            }
            Write-RotateLog 'INFO' "alert.ids archivado en $zipPath"
        } catch {
            $innerOk = $false
            $exitCode = 1
            Write-RotateLog 'ERROR' $_.Exception.Message
        } finally {
            if ($wasRunning) {
                try {
                    Start-Service -Name $ServiceName -ErrorAction Stop
                    (Get-Service -Name $ServiceName).WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
                    Write-RotateLog 'INFO' 'SnortIDS reiniciado correctamente.'
                } catch {
                    $exitCode = 1
                    Write-RotateLog 'ERROR' "SnortIDS no arranco tras la rotacion: $($_.Exception.Message)"
                }
            }
        }

        if ($innerOk -and $moved -and (Test-Path $staged)) {
            try {
                Compress-Archive -Path $staged -DestinationPath $zipPath -Force -ErrorAction Stop
                Remove-Item -Path $staged -Force -ErrorAction SilentlyContinue
                Write-RotateLog 'INFO' "Archivo comprimido: $zipPath"
            } catch {
                Write-RotateLog 'WARN' "No se pudo comprimir el archivo: $($_.Exception.Message)"
            }
        }

        $archives = @(Get-ChildItem -Path $archiveDir -Filter 'alert-*.zip' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
        if ($archives.Count -gt $KeepArchives) {
            $archives | Select-Object -Skip $KeepArchives | Remove-Item -Force -ErrorAction SilentlyContinue
        }
    }
} catch {
    $exitCode = 1
    Write-RotateLog 'ERROR' $_.Exception.Message
} finally {
    if ($heldRotateLock) { Remove-Item -Path $rotateLock -Force -ErrorAction SilentlyContinue }
    if ($stateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
    try { $rotateMutex.ReleaseMutex() } catch { $null = $_ }
    try { $rotateMutex.Dispose() } catch { $null = $_ }
}
exit $exitCode
