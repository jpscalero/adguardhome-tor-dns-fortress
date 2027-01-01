#Requires -Version 5.1
<#
.SYNOPSIS
    Instala/actualiza Fortress XDR v4.1 (tareas programadas) en C:\FortressXDR.
.DESCRIPTION
    Copia src/ y scripts/ al runtime, crea el token si falta (sin mostrarlo) y
    registra FortressXDR_Daemon (al arranque, SYSTEM) y FortressXDR_IntelUpdate
    (diaria 03:45, actualizador TI fail-closed via Tor). No toca el plano DNS.
#>
param(
    [string]$RuntimeDir = 'C:\FortressXDR',
    [string]$RepoDir = (Split-Path -Parent $PSScriptRoot),
    [switch]$SkipTasks,
    [switch]$SkipRestart
)

$ErrorActionPreference = 'Stop'
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error 'Se requieren privilegios de Administrador.'
    exit 1
}

foreach ($d in @('config', 'data', 'logs', 'models\onnx', 'models\llm', 'models\lora', 'intel', 'rules', 'eval', 'src', 'scripts')) {
    $p = Join-Path $RuntimeDir $d
    if (-not (Test-Path -LiteralPath $p)) {
        New-Item -ItemType Directory -Path $p -Force | Out-Null
    }
}

$srcSrc = Join-Path $RepoDir 'src'
$dstSrc = Join-Path $RuntimeDir 'src'
if (Test-Path -LiteralPath $srcSrc) {
    Copy-Item -Path (Join-Path $srcSrc '*') -Destination $dstSrc -Force
}
$repoScripts = Join-Path $RepoDir 'scripts'
$dstScripts = Join-Path $RuntimeDir 'scripts'
if (Test-Path -LiteralPath $repoScripts) {
    Copy-Item -Path (Join-Path $repoScripts '*') -Destination $dstScripts -Force
}

# ACL restringida en config/data/logs (SYSTEM + Administradores).
foreach ($d in @('config', 'data', 'logs')) {
    $p = Join-Path $RuntimeDir $d
    & icacls.exe $p /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' /Q | Out-Null
}

# Token 256-bit sin imprimirlo.
$tokenFile = Join-Path $RuntimeDir 'config\api.token'
if (-not (Test-Path -LiteralPath $tokenFile)) {
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rng.Dispose()
    $token = [Convert]::ToBase64String($bytes).Replace('+', '-').Replace('/', '_').TrimEnd('=')
    [System.IO.File]::WriteAllText($tokenFile, $token, [System.Text.Encoding]::ASCII)
    & icacls.exe $tokenFile /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' /Q | Out-Null
}

if ($SkipTasks) {
    Write-Host 'Tareas omitidas (-SkipTasks).'
    exit 0
}

$python = Join-Path $RuntimeDir '.venv\Scripts\python.exe'
if (-not (Test-Path -LiteralPath $python)) {
    Write-Error ('Falta el venv ligero: ' + $python)
    exit 1
}

$daemonScript = Join-Path $dstSrc 'xdr_daemon.py'
$updaterScript = Join-Path $dstSrc 'xdr_intel_updater.py'

$actionDaemon = New-ScheduledTaskAction -Execute $python -Argument ('"' + $daemonScript + '"') -WorkingDirectory $dstSrc
$triggerBoot = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName 'FortressXDR_Daemon' -Action $actionDaemon -Trigger $triggerBoot -Principal $principal -Settings $settings -Force | Out-Null

$actionIntel = New-ScheduledTaskAction -Execute $python -Argument ('"' + $updaterScript + '"') -WorkingDirectory $dstSrc
$triggerDaily = New-ScheduledTaskTrigger -Daily -At '03:45'
Register-ScheduledTask -TaskName 'FortressXDR_IntelUpdate' -Action $actionIntel -Trigger $triggerDaily -Principal $principal -Settings $settings -Force | Out-Null

if (-not $SkipRestart) {
    Stop-ScheduledTask -TaskName 'FortressXDR_Daemon' -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    Start-ScheduledTask -TaskName 'FortressXDR_Daemon'
    Start-Sleep -Seconds 3
}

Get-ScheduledTask -TaskName 'FortressXDR_*' | Select-Object TaskName, State | Format-Table -AutoSize
exit 0
