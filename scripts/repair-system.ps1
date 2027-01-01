# ==============================================================================
# Reparacion final: ACL con SIDs, firewall 443, DNS adaptadores y watchdog
# El DNS del sistema solo se toca con -SetSystemDns (activacion final).
# ==============================================================================
param(
    [switch]$SetSystemDns,
    [string]$TargetDir = '',
    [switch]$AclOnly,
    [string]$LogFile = ''
)

$ErrorActionPreference = 'Continue'
$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }
$dir = if ($TargetDir) { $TargetDir } else { 'C:\AdGuardHome' }
$log = if ($LogFile) { $LogFile } else { Join-Path $env:TEMP 'fortress-final-repair.log' }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$script:AclFailures = 0

function L {
    param([string]$m)
    $line = '[' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '] ' + $m
    Write-Host $line
    try { Add-Content -Path $log -Value $line -Encoding UTF8 } catch { }
}

function Grant-Acl {
    param([string]$Path, [switch]$Directory, [switch]$UsersRead)
    if (-not (Test-Path -LiteralPath $Path)) { L ('ACL omitida (no existe): ' + $Path); return }
    try {
        $grantArgs = @()
        $removeArgs = @()
        if ($Directory) {
            if ($UsersRead) {
                $grantArgs = @('*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F', '*S-1-5-32-545:(OI)(CI)RX')
            } else {
                $grantArgs = @('*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F')
                # B10: retirar cualquier ACE explicita no privilegiada que dejaron
                # versiones anteriores (Users, Authenticated, Everyone, Interactive,
                # SERVICE, LOCAL SERVICE, NETWORK SERVICE).
                $removeArgs = @('/remove:g', '*S-1-5-32-545', '*S-1-5-11', '*S-1-1-0', '*S-1-5-4', '*S-1-5-6', '*S-1-5-19', '*S-1-5-20')
            }
            $icaclsArgs = @($Path, '/inheritance:r') + $removeArgs + @('/grant:r') + $grantArgs + @('/C')
        } else {
            if ($UsersRead) {
                $grantArgs = @('*S-1-5-18:F', '*S-1-5-32-544:F', '*S-1-5-32-545:RX')
            } else {
                $grantArgs = @('*S-1-5-18:F', '*S-1-5-32-544:F')
                $removeArgs = @('/remove:g', '*S-1-5-32-545', '*S-1-5-11', '*S-1-1-0', '*S-1-5-4', '*S-1-5-6', '*S-1-5-19', '*S-1-5-20')
            }
            $icaclsArgs = @($Path, '/inheritance:r') + $removeArgs + @('/grant:r') + $grantArgs + @('/C')
        }
        $icaclsOut = (& icacls.exe @icaclsArgs 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw ('icacls devolvio codigo ' + $LASTEXITCODE + ': ' + $icaclsOut)
        }
        $allowedSids = @('S-1-5-18', 'S-1-5-32-544')
        if ($UsersRead) { $allowedSids += 'S-1-5-32-545' }
        # Retirar cualquier ACE explicita residual de cuentas locales/creador (ej. S-1-5-21-...)
        $aclPre = Get-Acl -LiteralPath $Path -ErrorAction Stop
        $extraSids = @()
        foreach ($rule in @($aclPre.Access)) {
            $sid = ''
            try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value }
            catch { $sid = [string]$rule.IdentityReference }
            if ($sid -and ($sid -notin $allowedSids) -and ($extraSids -notcontains $sid)) {
                $extraSids += $sid
            }
        }
        foreach ($sid in $extraSids) {
            $rmOut = (& icacls.exe $Path /remove:g ('*' + $sid) /remove:d ('*' + $sid) /C 2>&1 | Out-String).Trim()
            if ($LASTEXITCODE -ne 0) {
                throw ('icacls remove fallo para ' + $sid + ' con codigo ' + $LASTEXITCODE + ': ' + $rmOut)
            }
        }
        $acl = Get-Acl -LiteralPath $Path -ErrorAction Stop
        if (-not $acl.AreAccessRulesProtected) {
            throw 'la herencia de permisos sigue activa'
        }
        $allowSids = @()
        foreach ($rule in @($acl.Access)) {
            if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
            $sid = ''
            try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value }
            catch { $sid = [string]$rule.IdentityReference }
            if ($allowSids -notcontains $sid) { $allowSids += $sid }
        }
        foreach ($requiredSid in @('S-1-5-18', 'S-1-5-32-544')) {
            if ($allowSids -notcontains $requiredSid) {
                throw ('falta ACE explicito para ' + $requiredSid + ' (encontrados: ' + ($allowSids -join ',') + ')')
            }
        }
        $unexpected = @($allowSids | Where-Object { $_ -notin $allowedSids })
        if ($unexpected.Count -gt 0) {
            throw ('ACL con SIDs no permitidos: ' + ($unexpected -join ',') + ' (permitidos: ' + ($allowedSids -join ',') + ')')
        }
        if ((-not $UsersRead) -and ($allowSids -contains 'S-1-5-32-545')) {
            throw 'Usuarios estandar conserva acceso a una ruta restringida'
        }
        L ('ACL OK: ' + $Path + ' (herencia protegida; SIDs=' + ($allowSids -join ',') + ')')
    } catch {
        $script:AclFailures++
        L ('ACL ERROR ' + $Path + ': ' + $_.Exception.Message)
    }
}

function Grant-AclTree {
    param([string]$RootPath, [switch]$UsersRead)
    if (-not (Test-Path -LiteralPath $RootPath)) { L ('ACL omitida (no existe): ' + $RootPath); return }
    # Recolectar antes de tocar ACL: al proteger el padre, los hijos sin ACE
    # explicita podrian quedarse sin derechos de lectura para enumerarlos.
    $items = @(Get-ChildItem -LiteralPath $RootPath -Recurse -Force -ErrorAction SilentlyContinue)
    $files = @($items | Where-Object { -not $_.PSIsContainer })
    $dirs = @($items | Where-Object { $_.PSIsContainer } | Sort-Object { $_.FullName.Length } -Descending)
    foreach ($item in $files) { Grant-Acl -Path $item.FullName -UsersRead:$UsersRead }
    foreach ($item in $dirs) { Grant-Acl -Path $item.FullName -Directory -UsersRead:$UsersRead }
    Grant-Acl -Path $RootPath -Directory -UsersRead:$UsersRead
}

L 'Inicio reparacion final.'
L ('Usuario: ' + [Security.Principal.WindowsIdentity]::GetCurrent().Name)

# 1) ACL con SIDs (no depende del idioma de Windows).
# La raiz no se aplica con /T para no propagar Usuarios a config/data/logs.
Grant-Acl -Path $dir -Directory -UsersRead
foreach ($sub in @('node', 'scripts', 'launchers')) {
    Grant-AclTree -RootPath (Join-Path $dir $sub) -UsersRead
}
foreach ($sub in @('config', 'data', 'logs')) {
    Grant-AclTree -RootPath (Join-Path $dir $sub)
}
# B9: configuracion (AdGuardHome.yaml) y logs sensibles solo SYSTEM/Admins.
$restrictedFiles = @('AdGuardHome.yaml', 'AdGuardHome.log', 'watchdog.log',
                     'doh-bridge.log', 'failsafe.log', 'analyzer.log', 'guard.log',
                     'watchdog.heartbeat')
foreach ($f in $restrictedFiles) {
    Grant-Acl -Path (Join-Path $dir $f)
}
foreach ($f in @('AdGuardHome.exe',
                 'console-utf8.ps1', 'watchdog.ps1', 'fortress-health.ps1',
                 'fortress-analyzer.ps1', 'fortress-doctor.ps1', 'test_fortress.ps1',
                 'integrity-check.ps1', 'protect-fortress.ps1', 'watchdog-guard.ps1',
                 'windows-edition.ps1', 'apply-dns-profile.ps1', 'harden-network-protocols.ps1',
                 'doh-tor-bridge.js', 'decoy_dns.js', 'dns-probe.js',
                 'ai_dns_guard.js', 'set-adguard-upstreams.js', 'failsafe-dns.ps1',
                 'fortress.manifest.json', 'edition-hardening.report.json',
                 'network-hardening.state.json')) {
    Grant-Acl -Path (Join-Path $dir $f) -UsersRead
}
Get-ChildItem -Path $dir -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -in @('.ps1', '.js', '.cmd', '.vbs') } |
    ForEach-Object { Grant-Acl -Path $_.FullName -UsersRead }
Grant-Acl -Path (Join-Path $dir 'config\.env')

if ($AclOnly) {
    if ($script:AclFailures -gt 0) {
        L ('Fin reparacion ACL con ' + $script:AclFailures + ' error(es).')
        exit 1
    }
    L 'Fin reparacion ACL: todas las rutas verificadas.'
    exit 0
}

# 2) Firewall: bloquear 443 directo de AdGuard (TCP y UDP).
try {
    $exe = Join-Path $dir 'AdGuardHome.exe'
    foreach ($spec in @(
        @{ Name = 'AdGuard_Block_AdGuard_Direct_HTTPS_TCP'; Proto = 'TCP'; Display = 'AdGuard - Block direct HTTPS 443 TCP' },
        @{ Name = 'AdGuard_Block_AdGuard_Direct_HTTPS_UDP'; Proto = 'UDP'; Display = 'AdGuard - Block direct HTTPS 443 UDP' }
    )) {
        if (-not (Get-NetFirewallRule -Name $spec.Name -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -Name $spec.Name -DisplayName $spec.Display -Direction Outbound -Action Block -Program $exe -Protocol $spec.Proto -RemotePort 443 -Enabled True -Profile Any | Out-Null
            L ('Firewall creado: ' + $spec.Name)
        } else {
            L ('Firewall ya existe: ' + $spec.Name)
        }
    }
} catch { L ('Firewall ERROR: ' + $_.Exception.Message) }

# 2b) Firewall: cerrar el panel 3000 y SOCKS 9050 al exterior.
foreach ($spec in @(
    @{ Name = 'AdGuard_Block_Inbound_Panel_3000'; Display = 'AdGuard - Block inbound panel 3000'; Port = 3000 },
    @{ Name = 'AdGuard_Block_Inbound_SOCKS_9050'; Display = 'AdGuard - Block inbound SOCKS 9050'; Port = 9050 }
)) {
    try {
        if (-not (Get-NetFirewallRule -Name $spec.Name -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -Name $spec.Name -DisplayName $spec.Display -Direction Inbound -Action Block -Protocol TCP -LocalPort $spec.Port -Enabled True -Profile Any | Out-Null
            L ('Firewall inbound creado: ' + $spec.Name)
        } else { L ('Firewall inbound ya existe: ' + $spec.Name) }
    } catch { L ('Firewall inbound ERROR ' + $spec.Name + ': ' + $_.Exception.Message) }
}

# 3) DNS 127.0.0.1 (y ::1 solo si IPv6 esta habilitado) en los adaptadores.
if (-not $SetSystemDns) {
    L 'DNS del sistema sin cambios (usar -SetSystemDns para apuntarlo a la fortaleza).'
} else {
    try {
        $ipv6Info = $null
        try {
            if (Get-Command Get-FortressIpv6Status -ErrorAction SilentlyContinue) {
                $ipv6Info = Get-FortressIpv6Status -AdGuardDir $dir -DnsPort 53
            }
        } catch { $ipv6Info = $null }
        $dnsServers = @('127.0.0.1')
        if ($ipv6Info -and $ipv6Info.ShouldUseLoopback -and ($ipv6Info.Status -in @('Operational', 'Partial'))) { $dnsServers += '::1' }
        $dnsLabel = ($dnsServers -join '/')
        $adapters = @(Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue | Where-Object {
            $_.Status -ne 'Not Present' -and
            $_.InterfaceDescription -notlike '*Loopback*' -and
            $_.Name -notlike 'Loopback*' -and
            @(Get-NetIPAddress -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue).Count -gt 0
        })
        foreach ($a in $adapters) {
            try {
                Set-DnsClientServerAddress -InterfaceIndex $a.InterfaceIndex -ServerAddresses $dnsServers -ErrorAction Stop
                L ('DNS ' + $dnsLabel + ': ' + $a.Name + ' (idx ' + $a.InterfaceIndex + ')')
            } catch { L ('DNS ERROR ' + $a.Name + ': ' + $_.Exception.Message) }
        }
    } catch { L ('DNS lista ERROR: ' + $_.Exception.Message) }
}

# 4) WPAD/AutoDetect del usuario actual.
try {
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -Name AutoDetect -Value 0 -Type DWord -Force
    L 'WPAD AutoDetect=0.'
} catch { L ('WPAD ERROR: ' + $_.Exception.Message) }

# 4b) Hardening de red local (idempotente; requiere reinicio para NetBIOS/SMBv1).
$networkScript = Join-Path $dir 'harden-network-protocols.ps1'
if (Test-Path $networkScript) {
    try {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $networkScript -TargetDir $dir 2>&1 | ForEach-Object { L ('NET: ' + $_) }
        L ('Hardening exit: ' + $LASTEXITCODE)
        Grant-Acl -Path (Join-Path $dir 'network-hardening.state.json') -UsersRead
    } catch { L ('Hardening red ERROR: ' + $_.Exception.Message) }
} else { L 'No existe harden-network-protocols.ps1' }

# 5) Parar watchdog/guardian, retirar tareas heredadas duplicadas, registrar tareas S4U, reiniciar AdGuard y arrancar limpio.
try {
    foreach ($legacy in @('AdGuardHome_DNS_Failsafe', 'AdGuardHome_DNS_Decoy')) {
        if (Get-ScheduledTask -TaskName $legacy -ErrorAction SilentlyContinue) {
            Stop-ScheduledTask -TaskName $legacy -ErrorAction SilentlyContinue
            Unregister-ScheduledTask -TaskName $legacy -Confirm:$false -ErrorAction SilentlyContinue
            L ('Tarea heredada retirada: ' + $legacy)
        }
    }
    Stop-ScheduledTask -TaskName 'AdGuardHome_Fortress_Watchdog' -ErrorAction SilentlyContinue
    Stop-ScheduledTask -TaskName 'AdGuardHome_Fortress_Guard' -ErrorAction SilentlyContinue
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq 'powershell.exe' -and $_.CommandLine -like '*-File*watchdog.ps1*' } |
        ForEach-Object {
            try { Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop; L ('watchdog detenido: ' + $_.ProcessId) } catch { L ('watchdog no detenido ' + $_.ProcessId + ': ' + $_.Exception.Message) }
        }
} catch { L ('watchdog stop ERROR: ' + $_.Exception.Message) }

# 5b) Registrar watchdog y guardian con la cuenta actual (S4U), no SYSTEM.
try {
    $taskUser = "$env:USERDOMAIN\$env:USERNAME"
    $taskSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
    $wdAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f (Join-Path $dir 'watchdog.ps1'))
    $wdTriggers = @(
        (New-ScheduledTaskTrigger -AtStartup),
        (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650))
    )
    $wdPrincipal = New-ScheduledTaskPrincipal -UserId $taskUser -LogonType S4U -RunLevel Highest
    Register-ScheduledTask -TaskName 'AdGuardHome_Fortress_Watchdog' -Action $wdAction -Trigger $wdTriggers -Settings $taskSettings -Principal $wdPrincipal -Force | Out-Null
    L ('Watchdog S4U registrado: ' + $taskUser)

    if (Test-Path (Join-Path $dir 'watchdog-guard.ps1')) {
        $gAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f (Join-Path $dir 'watchdog-guard.ps1'))
        $gTriggers = @(
            (New-ScheduledTaskTrigger -AtStartup),
            (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) -RepetitionInterval (New-TimeSpan -Minutes 10) -RepetitionDuration (New-TimeSpan -Days 3650))
        )
        Register-ScheduledTask -TaskName 'AdGuardHome_Fortress_Guard' -Action $gAction -Trigger $gTriggers -Settings $taskSettings -Principal $wdPrincipal -Force | Out-Null
        L 'Guardian S4U registrado.'
    }
} catch { L ('Tareas S4U ERROR: ' + $_.Exception.Message) }

try {
    Restart-Service -Name 'AdGuardHome' -Force -ErrorAction Stop
    Start-Sleep -Seconds 5
    L ('AdGuardHome: ' + (Get-Service AdGuardHome).Status)
} catch { L ('AdGuardHome restart ERROR: ' + $_.Exception.Message) }

try {
    Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_Watchdog' -ErrorAction SilentlyContinue
    Start-ScheduledTask -TaskName 'AdGuardHome_Fortress_Guard' -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 6
    L 'Watchdog y guardian arrancados.'
} catch { L ('watchdog start ERROR: ' + $_.Exception.Message) }

# 6) Pruebas finales dentro de la elevacion.
$node = Join-Path $dir 'node\node.exe'
$probe = Join-Path $dir 'dns-probe.js'
if ((Test-Path $node) -and (Test-Path $probe)) {
    # AdGuard puede tardar en calentar tras el reinicio; esperar su DNS real.
    $dnsReady = $false
    for ($i = 0; $i -lt 10; $i++) {
        $readyOut = & $node $probe --name example.com --server 127.0.0.1 --port 53 --timeout 8000 2>&1
        if (($readyOut | Out-String) -match '"ok"\s*:\s*true') { $dnsReady = $true; break }
        Start-Sleep -Seconds 2
    }
    L ('AdGuard DNS listo tras reparacion: ' + $dnsReady)
    if (-not $dnsReady) {
        L 'ERROR: AdGuard no resolvio example.com tras la reparacion; no se declara exito.'
        exit 1
    }
    foreach ($q in @(
        @{ Name = 'example.com'; Port = 53; Extra = @() },
        @{ Name = 'dnssec-failed.org'; Port = 53; Extra = @('--dnssec') },
        @{ Name = 'duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion'; Port = 53; Extra = @('--timeout', '20000') }
    )) {
        try {
            $nodeArgs = @($probe, '--name', $q.Name, '--server', '127.0.0.1', '--port', "$($q.Port)") + $q.Extra
            if ($nodeArgs -notcontains '--timeout') { $nodeArgs += @('--timeout', '12000') }
            $out = & $node @nodeArgs 2>&1
            L ('DNS ' + $q.Name + ': ' + (($out | Out-String).Trim()))
        } catch { L ('DNS ' + $q.Name + ' ERROR: ' + $_.Exception.Message) }
    }
}

# 7) Estado de ACL y watchdog.
try {
    $acl = Get-Acl (Join-Path $dir 'watchdog.log')
    L ('ACL watchdog.log: ' + (($acl.Access | ForEach-Object { $_.IdentityReference.ToString() + '=' + $_.FileSystemRights }) -join '; '))
    $tail = Get-Content (Join-Path $dir 'watchdog.log') -Tail 4 -ErrorAction SilentlyContinue
    L ('watchdog.log: ' + (($tail | Out-String).Trim()))
    $ti = Get-ScheduledTaskInfo -TaskName 'AdGuardHome_Fortress_Watchdog' -ErrorAction SilentlyContinue
    L ('watchdog LastRunTime=' + $ti.LastRunTime + ' LastTaskResult=' + $ti.LastTaskResult)
} catch { L ('estado final ERROR: ' + $_.Exception.Message) }

# 8) Regenerar manifiesto al final (incluye los scripts reparados).
try {
    $integrity = Join-Path $dir 'integrity-check.ps1'
    if (Test-Path $integrity) {
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $integrity -Create -TargetDir $dir 2>&1 | ForEach-Object { L ('MANIFEST: ' + $_) }
        Grant-Acl -Path (Join-Path $dir 'fortress.manifest.json') -UsersRead
    }
} catch { L ('Manifest ERROR: ' + $_.Exception.Message) }

L 'Fin reparacion final.'
if ($script:AclFailures -gt 0) {
    L ('Reparacion final con ' + $script:AclFailures + ' error(es) de ACL.')
    exit 1
}
exit 0
