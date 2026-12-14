#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Integra y corrige Snort IDS en The Fortress: reglas, tareas, ACLs y Npcap.

.DESCRIPTION
    - Guarda una copia de seguridad de etc/, rules/ y los scripts.
    - Copia local.rules corregido, threshold.append, snort-logrotate y snort-health.
    - Valida con snort -T y restaura si falla.
    - Crea las tareas Snort_Notify_Watcher, Snort_LogRotate y Snort_Health.
    - Pone Npcap en AdminOnly=1 y reinicia npcap + SnortIDS.
    - Endurece las ACL de C:\Snort y de notify.env.
    - Verifica servicio, tareas, DNS y primeras alertas.
#>

[CmdletBinding()]
param(
    [string]$FixDir = 'C:\Snort\fix-20261214',
    [switch]$SkipNpcapRestart
)

$ErrorActionPreference = 'Stop'
$base = 'C:\Snort'
$logDir = Join-Path $base 'log'
$logFile = Join-Path $logDir 'setup-snort-integration.log'
$errors = New-Object System.Collections.Generic.List[string]

function Write-Log {
    param([string]$Level, [string]$Message)
    $line = '[{0}] [{1}] {2}' -f ([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')), $Level, $Message
    Write-Host $line
    try { Add-Content -Path $logFile -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue } catch { $null = $_ }
}

function Get-AccountName {
    param([string]$Sid)
    try {
        return (New-Object System.Security.Principal.SecurityIdentifier($Sid)).Translate([System.Security.Principal.NTAccount]).Value
    } catch {
        return $Sid
    }
}

if (-not (Test-Path $FixDir)) { throw "No existe $FixDir con los ficheros corregidos." }
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
if (-not (Test-Path (Join-Path $base 'log\notify'))) { New-Item -ItemType Directory -Path (Join-Path $base 'log\notify') -Force | Out-Null }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $base ("backup-pre-fix-" + $stamp)
New-Item -ItemType Directory -Path $backup -Force | Out-Null
Copy-Item -Path (Join-Path $base 'etc') -Destination $backup -Recurse -Force
Copy-Item -Path (Join-Path $base 'rules') -Destination $backup -Recurse -Force
foreach ($script in 'snort-notify.ps1', 'snort-logrotate.ps1') {
    $src = Join-Path $base $script
    if (Test-Path $src) { Copy-Item -Path $src -Destination $backup -Force }
}
Write-Log 'INFO' "Copia de seguridad: $backup"

try {
    Copy-Item -Path (Join-Path $FixDir 'local.rules') -Destination (Join-Path $base 'rules\local.rules') -Force
    Copy-Item -Path (Join-Path $FixDir 'snort-logrotate.ps1') -Destination (Join-Path $base 'snort-logrotate.ps1') -Force
    Copy-Item -Path (Join-Path $FixDir 'snort-health.ps1') -Destination (Join-Path $base 'snort-health.ps1') -Force

    $thresholdPath = Join-Path $base 'etc\threshold.conf'
    $thresholdText = Get-Content -Path $thresholdPath -Raw
    if ($thresholdText -notmatch 'The Fortress: filtros anti-ruido') {
        $thresholdBlock = Get-Content -Path (Join-Path $FixDir 'threshold.append') -Raw
        if ($thresholdText -and -not $thresholdText.EndsWith("`n")) { $thresholdText += "`r`n" }
        Set-Content -Path $thresholdPath -Value ($thresholdText + $thresholdBlock) -Encoding ASCII
        Write-Log 'INFO' 'Filtros anti-ruido anadidos a threshold.conf.'
    } else {
        Write-Log 'INFO' 'threshold.conf ya tenia los filtros anti-ruido.'
    }

    $nonAscii = Select-String -Path (Join-Path $base 'rules\local.rules') -Pattern '[^\x00-\x7F]'
    if ($nonAscii) { throw 'local.rules contiene caracteres no ASCII.' }

    Write-Log 'INFO' 'Validando configuracion con snort -T...'
    Push-Location (Join-Path $base 'bin')
    $oldEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    & .\snort.exe -T -c (Join-Path $base 'etc\snort.conf') 2>&1 | Tee-Object -FilePath (Join-Path $logDir 'snort-config-test.log')
    $testCode = $LASTEXITCODE
    $ErrorActionPreference = $oldEap
    Pop-Location
    if ($testCode -ne 0) { throw "snort -T fallo con codigo $testCode." }
    Write-Log 'INFO' 'snort -T correcto.'

    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $systemAccount = Get-AccountName 'S-1-5-18'
    $localService = Get-AccountName 'S-1-5-19'

    $notifyArgs = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' -f (Join-Path $base 'snort-notify.ps1')
    $rotateArgs = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' -f (Join-Path $base 'snort-logrotate.ps1')
    $healthArgs = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' -f (Join-Path $base 'snort-health.ps1')

    $notifyAction = New-ScheduledTaskAction -Execute $ps -Argument $notifyArgs -WorkingDirectory $base
    $rotateAction = New-ScheduledTaskAction -Execute $ps -Argument $rotateArgs -WorkingDirectory $base
    $healthAction = New-ScheduledTaskAction -Execute $ps -Argument $healthArgs -WorkingDirectory $base

    $notifyTrigger = New-ScheduledTaskTrigger -AtStartup
    $rotateTrigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(2)) -RepetitionInterval (New-TimeSpan -Hours 6) -RepetitionDuration (New-TimeSpan -Days 3650)
    $healthTrigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650)

    $notifyPrincipal = New-ScheduledTaskPrincipal -UserId $localService -LogonType ServiceAccount -RunLevel Limited
    $systemPrincipal = New-ScheduledTaskPrincipal -UserId $systemAccount -LogonType ServiceAccount -RunLevel Highest

    $notifySettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)
    $taskSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -RestartCount 2 -RestartInterval (New-TimeSpan -Minutes 5)

    Register-ScheduledTask -TaskName 'Snort_Notify_Watcher' -Action $notifyAction -Trigger $notifyTrigger -Principal $notifyPrincipal -Settings $notifySettings -Description 'Watcher de alertas Snort IDS con rate-limit y ntfy via Tor.' -Force | Out-Null
    Register-ScheduledTask -TaskName 'Snort_LogRotate' -Action $rotateAction -Trigger $rotateTrigger -Principal $systemPrincipal -Settings $taskSettings -Description 'Rotacion de alert.ids y limpieza de snort.log.' -Force | Out-Null
    Register-ScheduledTask -TaskName 'Snort_Health' -Action $healthAction -Trigger $healthTrigger -Principal $systemPrincipal -Settings $taskSettings -Description 'Vigilancia de SnortIDS, alert.ids y tareas.' -Force | Out-Null
    Write-Log 'INFO' 'Tareas Snort_Notify_Watcher, Snort_LogRotate y Snort_Health registradas.'

    if (-not $SkipNpcapRestart) {
        Set-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Npcap' -Name 'AdminOnly' -Value 1 -Type DWord
        Write-Log 'INFO' 'Npcap AdminOnly=1.'
        try {
            Stop-Service -Name 'SnortIDS' -Force -ErrorAction SilentlyContinue
            Restart-Service -Name 'npcap' -Force -ErrorAction Stop
            Write-Log 'INFO' 'Servicio npcap reiniciado.'
        } catch {
            Write-Log 'WARN' "Restart-Service npcap fallo: $($_.Exception.Message). Probando sc.exe."
            try {
                & sc.exe stop npcap | Out-Null
                Start-Sleep -Seconds 3
                & sc.exe start npcap | Out-Null
                if ($LASTEXITCODE -ne 0) { throw "sc.exe start npcap salio con $LASTEXITCODE" }
                Write-Log 'INFO' 'Servicio npcap reiniciado con sc.exe.'
            } catch {
                $errors.Add("npcap no se pudo reiniciar: $($_.Exception.Message)")
                Write-Log 'ERROR' $errors[$errors.Count - 1]
            }
        }
        Start-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
        try {
            (Get-Service -Name 'SnortIDS').WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
            Write-Log 'INFO' 'SnortIDS en ejecucion.'
        } catch {
            $errors.Add('SnortIDS no arranco tras reiniciar npcap.')
            Write-Log 'ERROR' $errors[$errors.Count - 1]
        }
    }

    # Rotacion forzada para retirar el alert.ids con mensajes corruptos.
    try {
        & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $base 'snort-logrotate.ps1') -Force
        $rotateCode = $LASTEXITCODE
        if ($rotateCode -ne 0) { throw "snort-logrotate.ps1 salio con codigo $rotateCode" }
        Write-Log 'INFO' 'alert.ids archivado y recreado.'
    } catch {
        $errors.Add("No se pudo rotar alert.ids: $($_.Exception.Message)")
        Write-Log 'ERROR' $errors[$errors.Count - 1]
    }

    # ACL: quitar Modify de Usuarios autentificados y limitar LocalService.
    # OJO: /inheritance:r se aplica SOLO al raiz. Combinarlo con /T deja a los
    # hijos sin ACE heredadas (DACL vacio) y rompe snort.exe y los logs.
    $icacls = Join-Path $env:SystemRoot 'System32\icacls.exe'
    & $icacls $base /inheritance:r | Out-Null
    & $icacls $base /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-19:(OI)(CI)RX' '*S-1-5-32-545:(OI)(CI)RX' /T /C | Out-Null
    $repaired = 0
    foreach ($item in @(Get-ChildItem -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue)) {
        try {
            if ((Get-Acl -LiteralPath $item.FullName -ErrorAction Stop).Access.Count -eq 0) {
                & $icacls $item.FullName /reset 2>&1 | Out-Null
                $repaired++
            }
        } catch { $null = $_ }
    }
    if ($repaired -gt 0) { Write-Log 'WARN' "DACL vacios restaurados con /reset: $repaired" }
    & $icacls (Join-Path $base 'etc\notify.env') /reset | Out-Null
    & $icacls (Join-Path $base 'etc\notify.env') /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' '*S-1-5-19:R' | Out-Null
    & $icacls (Join-Path $base 'log\notify') /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-19:(OI)(CI)M' '*S-1-5-32-545:(OI)(CI)RX' | Out-Null
        & $icacls (Join-Path $base 'log\notify') /grant:r '*S-1-5-19:(OI)(CI)M' '*S-1-5-32-545:(OI)(CI)RX' /T | Out-Null
    foreach ($item in @(Get-ChildItem -LiteralPath (Join-Path $base 'log\notify') -Recurse -Force -ErrorAction SilentlyContinue)) {
        try {
            if ((Get-Acl -LiteralPath $item.FullName -ErrorAction Stop).Access.Count -eq 0) {
                & $icacls $item.FullName /reset 2>&1 | Out-Null
            }
        } catch { $null = $_ }
    }
    Write-Log 'INFO' 'ACL de C:\Snort, notify.env y log\notify endurecidas (usuarios: solo lectura).'

    $badAcl = @()
    foreach ($p in (Join-Path $base 'bin\snort.exe'), (Join-Path $base 'rules\local.rules'), (Join-Path $base 'snort-notify.ps1'), (Join-Path $base 'snort-health.ps1'), (Join-Path $base 'snort-logrotate.ps1'), (Join-Path $base 'log\alert.ids'), (Join-Path $base 'log\notify'), (Join-Path $base 'etc\notify.env')) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $acl = Get-Acl -LiteralPath $p
        $acl.Access | Where-Object {
            $_.AccessControlType -eq 'Allow' -and
            $_.FileSystemRights -match 'Modify|FullControl|Write' -and
            $_.IdentityReference -match 'Usuarios autentificados|Authenticated Users|BUILTIN\\Usuarios|BUILTIN\\Users'
        } | ForEach-Object { $badAcl += "$p -> $($_.IdentityReference) $($_.FileSystemRights)" }
    }
    if ($badAcl.Count -gt 0) {
        $errors.Add('ACL debil detectada: ' + ($badAcl -join '; '))
        Write-Log 'ERROR' $errors[$errors.Count - 1]
    } else {
        Write-Log 'INFO' 'Sin ACE de escritura para usuarios estandar.'
    }

    Start-ScheduledTask -TaskName 'Snort_Health' -ErrorAction SilentlyContinue
    Start-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 12

    Write-Log 'INFO' '=== ESTADO FINAL ==='
    Get-Service -Name 'SnortIDS', 'npcap', 'GoodbyeDPI' -ErrorAction SilentlyContinue | Select-Object Name, Status, StartType | Format-Table -AutoSize | Out-String | Write-Host
    Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -like 'Snort_*' } | Select-Object TaskName, State | Format-Table -AutoSize | Out-String | Write-Host
    Get-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Npcap' -Name 'AdminOnly' -ErrorAction SilentlyContinue | Select-Object AdminOnly | Format-List | Out-String | Write-Host

    $notifyLog = Join-Path $base 'log\notify\snort-notify.log'
    if (Test-Path $notifyLog) {
        Write-Log 'INFO' 'Notifier:'
        try {
            Get-Content -Path $notifyLog -Tail 5 -ErrorAction Stop | ForEach-Object { Write-Log 'INFO' "  $_" }
        } catch {
            Write-Log 'WARN' "No se pudo leer snort-notify.log: $($_.Exception.Message)"
        }
    } else {
        Write-Log 'WARN' 'snort-notify.log no existe todavia; revisa la tarea Snort_Notify_Watcher.'
    }

    try {
        Resolve-DnsName -Name 'example.com' -Server 127.0.0.1 -Type A -DnsOnly -ErrorAction Stop | Select-Object -First 2 Name, IPAddress | Format-Table -AutoSize | Out-String | Write-Host
        Write-Log 'INFO' 'DNS local responde.'
    } catch {
        $errors.Add('DNS local no responde: ' + $_.Exception.Message)
        Write-Log 'ERROR' $errors[$errors.Count - 1]
    }

    if (Test-Path (Join-Path $base 'log\alert.ids')) {
        Write-Log 'INFO' 'Ultimas lineas de alert.ids:'
        Get-Content -Path (Join-Path $base 'log\alert.ids') -Tail 5 -ErrorAction SilentlyContinue | ForEach-Object { Write-Log 'INFO' "  $_" }
    }
} catch {
    Write-Log 'ERROR' $_.Exception.Message
    Write-Log 'WARN' 'Restaurando copia de seguridad de reglas y scripts.'
    Copy-Item -Path (Join-Path $backup 'etc\*') -Destination (Join-Path $base 'etc') -Force -ErrorAction SilentlyContinue
    Copy-Item -Path (Join-Path $backup 'rules\*') -Destination (Join-Path $base 'rules') -Force -ErrorAction SilentlyContinue
    foreach ($script in 'snort-notify.ps1', 'snort-logrotate.ps1') {
        $src = Join-Path $backup $script
        if (Test-Path $src) { Copy-Item -Path $src -Destination (Join-Path $base $script) -Force -ErrorAction SilentlyContinue }
    }
    $errors.Add($_.Exception.Message)
}

if ($errors.Count -gt 0) {
    Write-Log 'ERROR' ("Fallos pendientes: " + ($errors -join ' | '))
    exit 1
}
Write-Log 'INFO' 'Integracion completada sin errores.'
exit 0
