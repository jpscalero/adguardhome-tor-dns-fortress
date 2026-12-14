#Requires -Version 5.1
<#
.SYNOPSIS
    Reversion limpia y completa de la integracion de Snort IDS en Windows 11.

.DESCRIPTION
    Detiene y elimina servicios de Snort, tareas programadas (watcher de alertas y
    rotacion de logs), procesos residuales, entradas de PATH anadidas, reglas de
    firewall Snort_* (si existieran) y restaura watchdog.ps1 + manifiesto de
    integridad de The Fortress desde C:\AdGuardHome\backup-pre-snort.

    NO toca AdGuardHome, Tor, GoodbyeDPI, WinDivert ni Npcap.

.PARAMETER KeepLogs
    Conserva C:\Snort\log antes de limpiar C:\Snort (crea respaldo en C:\AdGuardHome\snort-logs-backup).

.PARAMETER KeepSnortDir
    Detiene servicios y tareas y restaura watchdog.ps1, pero deja C:\Snort intacto.

.EXAMPLE
    powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\revert_snort.ps1
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$KeepLogs,
    [switch]$KeepSnortDir
)

$ErrorActionPreference = 'Continue'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error "Este script debe ejecutarse como Administrador."
    exit 1
}

$AdGuardDir = 'C:\AdGuardHome'
$SnortDir = 'C:\Snort'
$BackupDir = Join-Path $AdGuardDir 'backup-pre-snort'

function Write-Step {
    param([string]$Msg)
    Write-Host "[REVERT] $Msg" -ForegroundColor Cyan
}

# 1. Detener y eliminar tareas programadas creadas para Snort
$snortTasks = @('Snort_Notify_Watcher', 'Snort_LogRotate', 'SnortIDS_Start')
foreach ($taskName in $snortTasks) {
    $t = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($t) {
        Write-Step "Deteniendo y eliminando tarea programada: $taskName"
        Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
    }
}

# 2. Detener procesos del watcher de notificaciones y de snort.exe
Write-Step "Deteniendo procesos residuales de snort-notify.ps1 y snort.exe..."
$notifyProcs = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
    $_.CommandLine -and ($_.CommandLine -like '*snort-notify.ps1*')
})
foreach ($p in $notifyProcs) {
    try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
}

# 3. Detener y eliminar servicios Windows de Snort (NSSM / nativo)
$snortServices = @('SnortIDS', 'SnortLoopback', 'SnortNotify', 'Snort')
$nssmCmd = Get-Command nssm.exe -ErrorAction SilentlyContinue
$nssmExe = if ($nssmCmd) { $nssmCmd.Source } elseif (Test-Path 'C:\Snort\tools\nssm.exe') { 'C:\Snort\tools\nssm.exe' } else { $null }

foreach ($svcName in $snortServices) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($svc) {
        Write-Step "Deteniendo y eliminando servicio Windows: $svcName"
        if ($svc.Status -ne 'Stopped') {
            Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
        }
        if ($nssmExe) {
            & $nssmExe stop $svcName 2>&1 | Out-Null
            & $nssmExe remove $svcName confirm 2>&1 | Out-Null
        } else {
            & sc.exe stop $svcName 2>&1 | Out-Null
            Start-Sleep -Seconds 1
            & sc.exe delete $svcName 2>&1 | Out-Null
        }
    }
}

Get-Process -Name 'snort' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# 4. Eliminar reglas de firewall exclusivas de Snort (si existieran)
$fwRules = @(Get-NetFirewallRule -Name 'Snort_*' -ErrorAction SilentlyContinue)
foreach ($r in $fwRules) {
    Write-Step "Eliminando regla de firewall: $($r.Name)"
    Remove-NetFirewallRule -Name $r.Name -ErrorAction SilentlyContinue
}

# 5. Restaurar watchdog.ps1 y manifiesto de integridad de The Fortress
if (Test-Path $BackupDir) {
    $origWatchdog = Join-Path $BackupDir 'watchdog.ps1'
    $origBaselineWatchdog = Join-Path $BackupDir 'baseline-watchdog.ps1'
    $origManifest = Join-Path $BackupDir 'fortress.manifest.json'

    if (Test-Path $origWatchdog) {
        Write-Step "Restaurando C:\AdGuardHome\watchdog.ps1 desde backup-pre-snort..."
        Copy-Item -Path $origWatchdog -Destination (Join-Path $AdGuardDir 'watchdog.ps1') -Force
    }
    if (Test-Path $origBaselineWatchdog) {
        $baseDst = Join-Path $AdGuardDir 'config\baseline\watchdog.ps1'
        if (Test-Path (Split-Path $baseDst -Parent)) {
            Copy-Item -Path $origBaselineWatchdog -Destination $baseDst -Force
        }
    }
    if (Test-Path $origManifest) {
        Write-Step "Restaurando C:\AdGuardHome\fortress.manifest.json..."
        Copy-Item -Path $origManifest -Destination (Join-Path $AdGuardDir 'fortress.manifest.json') -Force
    }
    $extraBaseline = Join-Path $AdGuardDir 'config\baseline\revert_snort.ps1'
    if (Test-Path $extraBaseline) {
        Remove-Item -Path $extraBaseline -Force -ErrorAction SilentlyContinue
    }

    # Reiniciar watchdog para que tome la version restaurada
    $wdProcs = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
        $_.ProcessId -ne $PID -and $_.CommandLine -and ($_.CommandLine -like '*-File*watchdog.ps1*')
    })
    foreach ($wp in $wdProcs) {
        try { Stop-Process -Id $wp.ProcessId -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
    }
    $wdTask = Get-ScheduledTask -TaskName 'AdGuardHome_Fortress_Watchdog' -ErrorAction SilentlyContinue
    if ($wdTask) {
        Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_Watchdog' -ErrorAction SilentlyContinue
    }

    # Restaurar Machine PATH si fue modificado
    $preflightPath = Join-Path $BackupDir 'preflight-state.json'
    if (Test-Path $preflightPath) {
        try {
            $pre = Get-Content -Path $preflightPath -Raw | ConvertFrom-Json
            if ($pre.machine_path) {
                $curPath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
                $filtered = ($curPath -split ';' | Where-Object {
                    $_ -and ($_ -notmatch '^[Cc]:\\Snort(\\bin)?$') -and ($_ -ne 'C:\Windows\System32\Npcap')
                })
                # Solo quitar Npcap si no estaba antes en preflight
                $origParts = $pre.machine_path -split ';'
                if ($origParts -contains 'C:\Windows\System32\Npcap') {
                    $filtered += 'C:\Windows\System32\Npcap'
                }
                $newPath = ($filtered | Select-Object -Unique) -join ';'
                [Environment]::SetEnvironmentVariable('Path', $newPath, 'Machine')
                Write-Step "Variable Machine PATH limpiada de entradas de Snort."
            }
        } catch {
            Write-Warning "No se pudo limpiar PATH: $($_.Exception.Message)"
        }
    }
}

# 6. Limpiar claves SNORT_* de C:\AdGuardHome\config\.env sin borrar credenciales previas
$envFile = Join-Path $AdGuardDir 'config\.env'
if (Test-Path $envFile) {
    $lines = Get-Content -Path $envFile -ErrorAction SilentlyContinue
    $cleaned = @($lines | Where-Object { $_ -notmatch '^\s*(SNORT_|# --- Snort IDS)' })
    if ($cleaned.Count -ne $lines.Count) {
        Write-Step "Eliminando variables SNORT_* de $envFile..."
        [System.IO.File]::WriteAllLines($envFile, $cleaned, (New-Object System.Text.UTF8Encoding($false)))
    }
}

# 7. Respaldar logs si se solicito y eliminar C:\Snort
if ((Test-Path $SnortDir) -and (-not $KeepSnortDir)) {
    if ($KeepLogs -and (Test-Path (Join-Path $SnortDir 'log'))) {
        $logBackup = Join-Path $AdGuardDir ("snort-logs-backup-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        New-Item -ItemType Directory -Path $logBackup -Force | Out-Null
        Copy-Item -Path (Join-Path $SnortDir 'log\*') -Destination $logBackup -Recurse -Force -ErrorAction SilentlyContinue
        Write-Step "Logs conservados en $logBackup"
    }
    Write-Step "Eliminando directorio $SnortDir..."
    Remove-Item -Path $SnortDir -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path $SnortDir) {
        Write-Warning "Algunos ficheros en $SnortDir no pudieron borrarse (verifica desinstalador NSIS en C:\Snort\Uninstall.exe o procesos abiertos)."
    }
}

# 8. Verificar que The Fortress sigue intacto
Write-Step "Verificando estado del stack The Fortress (AdGuardHome, tor, GoodbyeDPI, npcap, WinDivert)..."
Get-Service -Name 'AdGuardHome', 'tor', 'GoodbyeDPI' -ErrorAction SilentlyContinue | Select-Object Name, Status | Format-Table -AutoSize
Get-CimInstance Win32_SystemDriver | Where-Object { $_.Name -in @('npcap', 'WinDivert') } | Select-Object Name, State, Status | Format-Table -AutoSize

Write-Host "[OK] Reversion de Snort completada sin alterar AdGuardHome, Tor ni GoodbyeDPI." -ForegroundColor Green
exit 0
