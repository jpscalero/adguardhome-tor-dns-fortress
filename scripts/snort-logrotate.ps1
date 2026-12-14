#Requires -Version 5.1
<#
.SYNOPSIS
    Rotacion segura de logs de Snort IDS en Windows (alert.ids y snort.log.*).

.DESCRIPTION
    Verifica tamano de C:\Snort\log\alert.ids (rotacion forzada o si supera MaxAlertBytes)
    y limpia capturas binarias snort.log.* antiguas para evitar crecimiento indefinido.
    Pausa brevemente SnortIDS durante el archivado para evitar bloqueos de fichero en Windows.
#>

[CmdletBinding()]
param(
    [string]$LogDir = 'C:\Snort\log',
    [string]$ServiceName = 'SnortIDS',
    [long]$MaxAlertBytes = 10485760,
    [int]$KeepArchives = 14,
    [int]$PacketLogRetentionHours = 24,
    [switch]$Force
)

$ErrorActionPreference = 'Continue'
$alertFile = Join-Path $LogDir 'alert.ids'
$archiveDir = Join-Path $LogDir 'archive'
$rotateLock = Join-Path $LogDir '.rotating'

if (-not (Test-Path $LogDir)) { exit 0 }
if (-not (Test-Path $archiveDir)) { New-Item -ItemType Directory -Path $archiveDir -Force | Out-Null }

# 1. Limpiar capturas binarias snort.log.* antiguas o excesivas
$cutoff = (Get-Date).AddHours(-$PacketLogRetentionHours)
$pktLogs = @(Get-ChildItem -Path $LogDir -Filter 'snort.log.*' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
$idx = 0
foreach ($pl in $pktLogs) {
    $idx++
    # No borrar el fichero mas reciente si tiene menos de retencion y el servicio esta activo
    if ($idx -eq 1 -and $pl.LastWriteTime -gt $cutoff -and $pl.Length -lt 104857600) { continue }
    if ($pl.LastWriteTime -lt $cutoff -or $idx -gt 5) {
        Remove-Item -Path $pl.FullName -Force -ErrorAction SilentlyContinue
    }
}

# 2. Rotar alert.ids si supera MaxAlertBytes o si se solicita -Force (y tiene contenido)
if (-not (Test-Path $alertFile)) { exit 0 }
$item = Get-Item -Path $alertFile -ErrorAction SilentlyContinue
if (-not $item) { exit 0 }
if ((-not $Force) -and ($item.Length -lt $MaxAlertBytes)) { exit 0 }
if ($item.Length -eq 0) { exit 0 }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$staged = Join-Path $archiveDir ("alert-$stamp.ids")
$zipPath = Join-Path $archiveDir ("alert-$stamp.ids.zip")

try {
    'rotating' | Out-File -FilePath $rotateLock -Encoding ASCII -Force
    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    $wasRunning = ($svc -and $svc.Status -eq 'Running')
    if ($wasRunning) {
        Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
        try { $svc.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(15)) } catch { Start-Sleep -Seconds 2 }
    }

    if (Test-Path $alertFile) {
        Move-Item -Path $alertFile -Destination $staged -Force
        [System.IO.File]::WriteAllText($alertFile, '', (New-Object System.Text.UTF8Encoding($false)))
    }

    if ($wasRunning) {
        Start-Service -Name $ServiceName -ErrorAction SilentlyContinue
    }

    if (Test-Path $staged) {
        Compress-Archive -Path $staged -DestinationPath $zipPath -Force
        Remove-Item -Path $staged -Force -ErrorAction SilentlyContinue
    }

    # Mantener solo los ultimos $KeepArchives archivos comprimidos
    $archives = @(Get-ChildItem -Path $archiveDir -Filter 'alert-*.zip' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($archives.Count -gt $KeepArchives) {
        $archives | Select-Object -Skip $KeepArchives | Remove-Item -Force -ErrorAction SilentlyContinue
    }
} finally {
    Remove-Item -Path $rotateLock -Force -ErrorAction SilentlyContinue
}

exit 0
