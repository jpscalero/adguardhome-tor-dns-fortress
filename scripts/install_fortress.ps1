<#
.SYNOPSIS
    1-Click Automated Setup for AdGuard Home + Tor DNS Privacy Fortress on Windows 11 / 10.
.DESCRIPTION
    Configures port 53 exclusivity, applies the Windows 11 SharedAccess neutralizer,
    configures Tor SOCKS5 proxying, deploys hardened AdGuard Home YAML,
    and installs the self-healing background watchdog.
#>

param(
    [string]$TargetDir = "C:\AdGuardHome",
    [switch]$SkipTorInstall = $false,
    [switch]$Force = $false,
    [switch]$DryRun = $false,
    [switch]$SkipEnvAcl = $false,
    [switch]$SkipBrowserDoh = $false,
    [switch]$SkipDiagnostics = $false,
    [ValidateSet('Auto', 'Home', 'Pro', 'Education', 'Enterprise')]
    [string]$EditionProfile = 'Auto',
    [switch]$SkipEditionHardening = $false,
    [Alias('Profile')]
    [ValidateSet('tor', 'speed', 'censorship', 'privacy')]
    [string]$DnsProfile = 'tor',
    [switch]$SkipUnbound = $false,
    [switch]$SkipProtection = $false,
    [switch]$SkipBrowserPrivacy = $false,
    [switch]$SkipNetworkHardening = $false,
    [switch]$IncludeSnort = $false
)

# Ensure script is running as Administrator
$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }
$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error "Este script requiere privilegios de Administrador. Por favor, ejecútalo como Administrador."
    exit 1
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   🚀 INSTALADOR AUTOMATIZADO - DNS PRIVACY FORTRESS     " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ""

# Perfil de edicion: Home, Pro, Education o Enterprise.
$fortressProfile = $null
$editionScript = Join-Path $PSScriptRoot 'windows-edition.ps1'
if (Test-Path $editionScript) {
    . $editionScript
    $fortressProfile = Get-WindowsFortressProfile -Edition $EditionProfile
    Show-WindowsFortressProfile -WindowsProfile $fortressProfile
} else {
    Write-Warning "No se encontro windows-edition.ps1; se instalara solo el nucleo."
}

# -DryRun: muestra el plan completo y sale sin tocar nada.
if ($DryRun) {
    Write-Host "MODO DRY-RUN: no se aplicara ningun cambio." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Plan de instalacion en ${TargetDir}:"
    Write-Host "  1. Neutralizar SharedAccess (IcsDnsEnabled=0, triggers, arranque deshabilitado)"
    Write-Host "  2. Copiar config/AdGuardHome.template.yaml si no existe"
    Write-Host "  3. Desplegar config/torrc.template en las rutas de Tor detectadas"
    Write-Host "  4. Copiar watchdog, failsafe, analizador, centinela, decoy, suite y lanzadores"
    Write-Host "  5. Apuntar los adaptadores activos a 127.0.0.1"
    Write-Host "  6. Crear reglas de firewall: 53/UDP, 53/TCP, 853/TCP+UDP, 5353/UDP e IPs DoH"
    Write-Host "  7. Registrar tareas: watchdog (boot), failsafe (2 min), analizador (1 min) y puente DoH/Tor"
    Write-Host "  8. Restringir la ACL de config\.env"
    Write-Host "  9. Desactivar el DoH propio de Chrome/Edge/Firefox y uniformar el fingerprint"
    Write-Host " 10. Endurecer LLMNR, NetBIOS, WPAD y SMBv1 (red local)"
    Write-Host " 11. Aplicar el hardening adicional de la edicion Windows"
    Write-Host " 12. Desplegar el perfil DNS ($DnsProfile); privacy instala Unbound recursivo"
    Write-Host " 13. Aplicar la capa anti-manipulacion (ACL, servicios, guardian, integridad)"
    Write-Host " 14. Desplegar Snort 2.9.x IDS si se solicita (-IncludeSnort)"
    Write-Host " 15. Ejecutar scripts/test_fortress.ps1"
    if ($fortressProfile) {
        Write-Host ""
        Write-Host ("  Perfil detectado: {0}" -f $fortressProfile.Summary) -ForegroundColor Cyan
        Write-Host ("  Modulos de edicion: {0}" -f ($fortressProfile.EnabledModules -join ', ')) -ForegroundColor Cyan
    }
    Write-Host ""
    Write-Host "Vuelve a ejecutarlo sin -DryRun para aplicar." -ForegroundColor Green
    exit 0
}
Write-Host ""

# 1. Neutralize Windows 11 Port 53 Hijack (SharedAccess / ICS)
Write-Host "[1/6] Aplicando solución nativa para el puerto 53 en Windows 11..." -ForegroundColor Yellow
try {
    $paramPath = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters'
    if (-not (Test-Path $paramPath)) {
        New-Item -Path $paramPath -Force | Out-Null
    }
    Set-ItemProperty -Path $paramPath -Name 'IcsDnsEnabled' -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $paramPath -Name 'EnableDNS' -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $paramPath -Name 'EnableDNSMcast' -Value 0 -Type DWord -Force
    Set-ItemProperty -Path $paramPath -Name 'DnsDoneNotification' -Value 1 -Type DWord -Force
    
    # Neutralize RPC triggers, failure recovery and disable service start
    & sc.exe triggerinfo SharedAccess delete 2>&1 | Out-Null
    & sc.exe failure SharedAccess reset= 0 actions= "" 2>&1 | Out-Null
    & sc.exe config SharedAccess start= disabled 2>&1 | Out-Null
    Stop-Service SharedAccess -Force -ErrorAction SilentlyContinue

    # Stop any running SharedAccess svchost instances holding port 53 (never Dnscache)
    $endpoints = @(Get-NetUDPEndpoint -LocalPort 53 -ErrorAction SilentlyContinue)
    foreach ($ep in $endpoints) {
        $p = Get-Process -Id $ep.OwningProcess -ErrorAction SilentlyContinue
        if ($p -and $p.ProcessName -eq "svchost") {
            $svcs = @(Get-CimInstance Win32_Service -Filter "ProcessId=$($ep.OwningProcess)" -ErrorAction SilentlyContinue)
            $isDnsCache = @($svcs | Where-Object { $_.Name -eq 'Dnscache' }).Count -gt 0
            $isIcs = @($svcs | Where-Object { $_.Name -eq 'SharedAccess' }).Count -gt 0
            if ($isIcs -and (-not $isDnsCache)) {
                Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
            }
        }
    }
    Write-Host "  -> Puerto 53 liberado y desencadenadores neutralizados con éxito." -ForegroundColor Green
} catch {
    Write-Warning "  -> Error aplicando configuración de SharedAccess: $($_.Exception.Message)"
}

# 2. Directory & Configuration Setup
Write-Host "[2/6] Configurando estructura de directorios en $TargetDir..." -ForegroundColor Yellow
if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
}

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$templateConfig = Join-Path $repoRoot "config\AdGuardHome.template.yaml"
$targetConfig = Join-Path $TargetDir "AdGuardHome.yaml"

if (-not (Test-Path $targetConfig) -or $Force) {
    if (Test-Path $templateConfig) {
        Copy-Item -Path $templateConfig -Destination $targetConfig -Force
        Write-Host "  -> Plantilla de configuración copiada a $targetConfig" -ForegroundColor Green
    }
} else {
    Write-Host "  -> Archivo de configuración existente detectado en $targetConfig. Manteniendo configuración existente." -ForegroundColor Cyan
}

# 2.4. Plantilla de Unbound (la usa setup-unbound.ps1 desde TargetDir)
$unboundTemplate = Join-Path $repoRoot "config\unbound.conf.template"
if (Test-Path $unboundTemplate) {
    Copy-Item -Path $unboundTemplate -Destination (Join-Path $TargetDir "unbound.conf.template") -Force
}

# 2.4b. Recursos de Snort (layout desplegado C:\AdGuardHome) y PSL para AI Guard.
$extraDeployFiles = @(
    @{ Src = 'config\public_suffix_list.dat'; Dst = 'config\public_suffix_list.dat' },
    @{ Src = 'config\snort.conf.template'; Dst = 'config\snort.conf.template' },
    @{ Src = 'config\local.rules'; Dst = 'config\local.rules' },
    @{ Src = 'extras\snort\threshold.append'; Dst = 'extras\snort\threshold.append' },
    @{ Src = 'revert_snort.ps1'; Dst = 'revert_snort.ps1' },
    @{ Src = 'verify_snort.ps1'; Dst = 'verify_snort.ps1' }
)
foreach ($extra in $extraDeployFiles) {
    $extraSrc = Join-Path $repoRoot $extra.Src
    if (Test-Path -LiteralPath $extraSrc) {
        $extraDst = Join-Path $TargetDir $extra.Dst
        $extraDir = Split-Path -Parent $extraDst
        if (-not (Test-Path -LiteralPath $extraDir)) { New-Item -ItemType Directory -Path $extraDir -Force | Out-Null }
        Copy-Item -Path $extraSrc -Destination $extraDst -Force
    }
}

# 2.5. Tor Configuration Deployment
Write-Host "[2.5/6] Verificando y desplegando configuración de Tor..." -ForegroundColor Yellow
$torPaths = @("C:\Tor\torrc", "C:\Program Files\Tor\torrc")
$torTemplate = Join-Path $repoRoot "config\torrc.template"
if ((Test-Path $torTemplate) -and (-not $SkipTorInstall)) {
    foreach ($tp in $torPaths) {
        $tDir = Split-Path $tp
        if (Test-Path $tDir) {
            if ((-not (Test-Path $tp)) -or $Force) {
                Copy-Item -Path $torTemplate -Destination $tp -Force
                Write-Host "  -> Configuración de Tor desplegada en $tp" -ForegroundColor Green
            }
        }
    }
}

# 3. Copy scripts, launchers and diagnostic suite to AdGuardHome directory
Write-Host "[3/6] Desplegando scripts de Centinela AI, Decoy, Watchdog y Lanzadores..." -ForegroundColor Yellow
$scriptsToCopy = @(
    "console-utf8.ps1",
    "watchdog.ps1",
    "failsafe-dns.ps1",
    "harden-env-acl.ps1",
    "protect-env-secrets.ps1",
    "audit-filter-lists.ps1",
    "harden-browser-doh.ps1",
    "harden-browser-privacy.ps1",
    "harden-network-protocols.ps1",
    "setup-unbound.ps1",
    "apply-dns-profile.ps1",
    "rotate-upstream.ps1",
    "tor-bridges.ps1",
    "fortress-alerts.ps1",
    "protect-fortress.ps1",
    "watchdog-guard.ps1",
    "integrity-check.ps1",
    "windows-edition.ps1",
    "apply-edition-hardening.ps1",
    "ai_dns_guard.js",
    "ai_dns_features.js",
    "ai_dns_baseline.js",
    "ai_dns_feedback.js",
    "ai_dns_llm.js",
    "ai-fortress-triage.ps1",
    "decoy_dns.js",
    "doh-tor-bridge.js",
    "dns-probe.js",
    "fortress-health.ps1",
    "fortress-analyzer.ps1",
    "fortress-doctor.ps1",
    "repair-system.ps1",
    "set-adguard-upstreams.js",
    "test_fortress.ps1",
    "instalar-todo.ps1",
    "descargar-componentes.ps1",
    "asistente-adguard.ps1",
    "instalar-snort-opcional.ps1",
    "setup-snort.ps1",
    "snort-notify.ps1",
    "snort-logrotate.ps1",
    "snort-health.ps1",
    "uninstall_fortress.ps1"
)
foreach ($s in $scriptsToCopy) {
    $src = Join-Path $repoRoot "scripts\$s"
    if (Test-Path $src) {
        Copy-Item -Path $src -Destination (Join-Path $TargetDir $s) -Force
    }
}

# 3.2. Asegurar ControlPort 9051 en torrc de forma idempotente (para lectura de bootstrap)
$torBridgesScript = Join-Path $TargetDir "tor-bridges.ps1"
if ((Test-Path $torBridgesScript) -and (-not $SkipTorInstall)) {
    & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $torBridgesScript -TargetDir $TargetDir -EnsureControl
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "  -> No se pudo asegurar ControlPort en torrc; el nucleo Tor sigue operativo."
    }
}

# Deploy silent VBS launchers with aliases
$launchersDir = Join-Path $repoRoot "launchers"
if (Test-Path $launchersDir) {
    Get-ChildItem -Path $launchersDir -Filter "*.vbs" | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $TargetDir $_.Name) -Force
    }
    # Lanzadores .cmd (resuelven rutas y el node portable). Los VBS delegan en ellos.
    Get-ChildItem -Path $launchersDir -Filter "*.cmd" -ErrorAction SilentlyContinue | ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $TargetDir $_.Name) -Force
    }
    # Ensure standard aliases for watchdog compatibility
    $aliasMap = @{
        "start_ai_guard.vbs" = "ocultar_guardia.vbs"
        "start_decoy.vbs"    = "ocultar_decoy.vbs"
    }
    foreach ($srcName in $aliasMap.Keys) {
        $srcPath = Join-Path $TargetDir $srcName
        $dstPath = Join-Path $TargetDir $aliasMap[$srcName]
        if ((Test-Path $srcPath) -and (-not (Test-Path $dstPath))) {
            Copy-Item -Path $srcPath -Destination $dstPath -Force
        }
    }
}

# 4. Set Windows DNS Client to 127.0.0.1 (and ::1 only if IPv6 is usable and AdGuard resolves on ::1)
$ipv6Info = $null
try {
    if (Get-Command Get-FortressIpv6Status -ErrorAction SilentlyContinue) {
        $ipv6Info = Get-FortressIpv6Status -AdGuardDir $TargetDir -DnsPort 53
    }
} catch { $ipv6Info = $null }
$dnsServers = @("127.0.0.1")
if ($ipv6Info -and $ipv6Info.ShouldUseLoopback -and ($ipv6Info.Status -in @('Operational', 'Partial'))) { $dnsServers += "::1" }
Write-Host ("[4/6] Configurando adaptadores de red de Windows hacia {0}..." -f ($dnsServers -join ' / ')) -ForegroundColor Yellow
$adapters = Get-NetAdapter -IncludeHidden | Where-Object {
    $_.Status -ne 'Not Present' -and
    $_.InterfaceDescription -notlike '*Loopback*' -and
    $_.Name -notlike 'Loopback*' -and
    @(Get-NetIPAddress -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue).Count -gt 0
}
foreach ($adapter in $adapters) {
    try {
        Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -ServerAddresses $dnsServers -ErrorAction Stop
        Write-Host ("  -> Adaptador '{0}' configurado con {1}" -f $adapter.Name, ($dnsServers -join ' / ')) -ForegroundColor Green
    } catch { Write-Warning "  -> No se pudo configurar '$($adapter.Name)': $($_.Exception.Message)" }
}
Clear-DnsClientCache
Write-Host "  -> Caché DNS de Windows purgada." -ForegroundColor Green

# 4.5. Anti-Bypass Windows Firewall Rules (Prevent Direct Outbound Plaintext DNS Leaks)
Write-Host "[4.5/6] Configurando reglas de firewall anti-fugas (bloqueo de bypass UDP/TCP 53 saliente)..." -ForegroundColor Yellow
$fwRules = @(
    @{ Name = "AdGuard_Block_Outbound_DNS_UDP"; Display = "AdGuard - Block Outbound Plaintext DNS UDP"; Protocol = "UDP"; Port = 53 },
    @{ Name = "AdGuard_Block_Outbound_DNS_TCP"; Display = "AdGuard - Block Outbound Plaintext DNS TCP"; Protocol = "TCP"; Port = 53 },
    @{ Name = "AdGuard_Block_Outbound_DOT_853"; Display = "AdGuard - Block Outbound DNS-over-TLS 853"; Protocol = "TCP"; Port = 853 },
    @{ Name = "AdGuard_Block_Outbound_DOQ_853"; Display = "AdGuard - Block Outbound DNS-over-QUIC 853 UDP"; Protocol = "UDP"; Port = 853 },
    @{ Name = "AdGuard_Block_Outbound_MDNS"; Display = "AdGuard - Block Outbound mDNS 5353"; Protocol = "UDP"; Port = 5353 }
)
foreach ($r in $fwRules) {
    if (-not (Get-NetFirewallRule -Name $r.Name -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -Name $r.Name -DisplayName $r.Display -Direction Outbound -Action Block -Protocol $r.Protocol -RemotePort $r.Port -Enabled True | Out-Null
        Write-Host "  -> Regla de bloqueo saliente '$($r.Display)' configurada." -ForegroundColor Green
    }
}
$dohPublicIps = @('1.1.1.1', '1.0.0.1', '8.8.8.8', '8.8.4.4', '9.9.9.9', '149.112.112.112', '94.140.14.14', '94.140.14.15', '208.67.222.222', '208.67.220.220')
foreach ($proto in @("TCP", "UDP")) {
    $dohRuleName = "AdGuard_Block_Outbound_DOH_IPs_$proto"
    if (-not (Get-NetFirewallRule -Name $dohRuleName -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -Name $dohRuleName -DisplayName "AdGuard - Block Outbound Direct DoH IPs 443 ($proto)" `
            -Direction Outbound -Action Block -Protocol $proto -RemotePort 443 `
            -RemoteAddress $dohPublicIps -Enabled True | Out-Null
        Write-Host "  -> Regla anti-bypass DoH directo 443/$proto configurada." -ForegroundColor Green
    }
}
$aghExePath = Join-Path $TargetDir "AdGuardHome.exe"
if (Test-Path $aghExePath) {
    foreach ($proto in @("TCP", "UDP")) {
        $ruleName = "AdGuard_Block_AdGuard_Direct_HTTPS_$proto"
        if (-not (Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue)) {
            New-NetFirewallRule -Name $ruleName -DisplayName "AdGuard - Block AdGuardHome Direct 443 ($proto)" `
                -Direction Outbound -Action Block -Program $aghExePath -Protocol $proto -RemotePort 443 `
                -RemoteAddress @("1.0.0.0-126.255.255.255", "128.0.0.0-255.255.255.255") -Enabled True | Out-Null
            Write-Host "  -> Regla anti-fuga 443/$proto para AdGuardHome.exe configurada." -ForegroundColor Green
        }
    }
}

# 5. Register Watchdog Scheduled Task
Write-Host "[5/6] Registrando tarea programada de autorrecuperación (Watchdog)..." -ForegroundColor Yellow
$taskName = "AdGuardHome_Fortress_Watchdog"
$watchdogScript = Join-Path $TargetDir "watchdog.ps1"
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$watchdogScript`""
$trigger = New-ScheduledTaskTrigger -AtStartup
# Watchdog con repeticion: si un malware lo mata, el Programador lo relanza
# en menos de 5 minutos. -MultipleInstances IgnoreNew evita duplicados.
$triggers = @(
    (New-ScheduledTaskTrigger -AtStartup),
    (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650))
)
$watchdogUser = "$env:USERDOMAIN\$env:USERNAME"
$principal = New-ScheduledTaskPrincipal -UserId $watchdogUser -LogonType S4U -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $triggers -Settings $settings -Principal $principal -Force | Out-Null
Write-Host "  -> Tarea programada '$taskName' registrada y activa." -ForegroundColor Green

# 5.5. Register Failsafe Scheduled Task (cada 2 minutos) y retirar tareas heredadas duplicadas
Write-Host "[5.5/6] Registrando failsafe de red (cada 2 minutos)..." -ForegroundColor Yellow
foreach ($legacyTask in @("AdGuardHome_DNS_Failsafe", "AdGuardHome_DNS_Decoy")) {
    if (Get-ScheduledTask -TaskName $legacyTask -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $legacyTask -Confirm:$false -ErrorAction SilentlyContinue
        Write-Host "  -> Tarea heredada '$legacyTask' retirada para evitar conflictos." -ForegroundColor Cyan
    }
}
$failsafeScript = Join-Path $TargetDir "failsafe-dns.ps1"
if (Test-Path $failsafeScript) {
    $failsafeTaskName = "AdGuardHome_Fortress_Failsafe"
    $fsAction = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$failsafeScript`""
    $fsTriggers = @(
        (New-ScheduledTaskTrigger -AtStartup),
        (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 2) -RepetitionDuration (New-TimeSpan -Days 3650))
    )
    $fsSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
    Register-ScheduledTask -TaskName $failsafeTaskName -Action $fsAction -Trigger $fsTriggers -Settings $fsSettings -User "NT AUTHORITY\SYSTEM" -Force | Out-Null
    Write-Host "  -> Tarea programada '$failsafeTaskName' registrada (cada 2 min)." -ForegroundColor Green
} else {
    Write-Host "  -> AVISO: no se encontro failsafe-dns.ps1; failsafe no registrado." -ForegroundColor Yellow
}

# 5.52. Registrar el analizador en tiempo real (cada minuto)
Write-Host "[5.52/6] Registrando analizador en tiempo real (cada minuto)..." -ForegroundColor Yellow
$analyzerScript = Join-Path $TargetDir "fortress-analyzer.ps1"
if (Test-Path $analyzerScript) {
    $analyzerTaskName = "AdGuardHome_Fortress_Analyzer"
    $anAction = New-ScheduledTaskAction -Execute "powershell.exe" -Argument ("-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$analyzerScript`" -Once")
    $anTriggers = @(
        (New-ScheduledTaskTrigger -AtStartup),
        (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1) -RepetitionDuration (New-TimeSpan -Days 3650))
    )
    $anSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
    $anPrincipal = New-ScheduledTaskPrincipal -UserId $watchdogUser -LogonType S4U -RunLevel Highest
    Register-ScheduledTask -TaskName $analyzerTaskName -Action $anAction -Trigger $anTriggers -Settings $anSettings -Principal $anPrincipal -Force | Out-Null
    Start-ScheduledTask -TaskName $analyzerTaskName -ErrorAction SilentlyContinue
    Write-Host "  -> Tarea '$analyzerTaskName' registrada (cada minuto)." -ForegroundColor Green
} else {
    Write-Warning "  -> No se encontro fortress-analyzer.ps1; analizador no registrado."
}

# 5.55. Registrar el puente DoH-over-Tor (AdGuard -> 5336 -> 9050)
Write-Host "[5.55/6] Registrando puente DoH-over-Tor (127.0.0.1:5336 -> 9050)..." -ForegroundColor Yellow
$bridgeScript = Join-Path $TargetDir "doh-tor-bridge.js"
if (Test-Path $bridgeScript) {
    $nodeExe = Join-Path $TargetDir "node\node.exe"
    if (-not (Test-Path $nodeExe)) {
        $nodeCmd = Get-Command node -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($nodeCmd) { $nodeExe = $nodeCmd.Source }
    }
    if ($nodeExe -and (Test-Path $nodeExe)) {
        $bridgeTaskName = "AdGuardHome_Fortress_DoHBridge"
        $bridgeLog = Join-Path $TargetDir "doh-bridge.log"
        # Detener instancia previa para que Start-ScheduledTask no sea ignorado por MultipleInstances IgnoreNew
        Stop-ScheduledTask -TaskName $bridgeTaskName -ErrorAction SilentlyContinue
        Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*doh-tor-bridge.js*" } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        Start-Sleep -Milliseconds 400
        $bridgeAction = New-ScheduledTaskAction -Execute $nodeExe -Argument ('"{0}" --log-file "{1}"' -f $bridgeScript, $bridgeLog) -WorkingDirectory $TargetDir
        $bridgeTriggers = @(
            (New-ScheduledTaskTrigger -AtStartup),
            (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650))
        )
        $bridgeSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
        $bridgePrincipal = New-ScheduledTaskPrincipal -UserId "NT AUTHORITY\SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        Register-ScheduledTask -TaskName $bridgeTaskName -Action $bridgeAction -Trigger $bridgeTriggers -Settings $bridgeSettings -Principal $bridgePrincipal -Force | Out-Null
        Start-ScheduledTask -TaskName $bridgeTaskName
        $bridgeReady = $false
        for ($i = 0; $i -lt 20; $i++) {
            $probe = New-Object System.Net.Sockets.TcpClient
            try {
                $async = $probe.BeginConnect("127.0.0.1", 5336, $null, $null)
                if ($async.AsyncWaitHandle.WaitOne(500, $false) -and $probe.Connected) { $bridgeReady = $true; break }
            } catch { } finally { $probe.Close() }
            Start-Sleep -Milliseconds 300
        }
        if ($bridgeReady) {
            Write-Host "  -> Puente DoH/Tor activo en 127.0.0.1:5336." -ForegroundColor Green
        } else {
            Write-Warning "  -> El puente no respondio en 5336; revisa la tarea $bridgeTaskName y doh-bridge.log."
        }
    } else {
        Write-Warning "  -> No se encontro node.exe; el puente DoH/Tor no se registro."
    }
} else {
    Write-Warning "  -> No se encontro doh-tor-bridge.js; el perfil tor no funcionara."
}

# 5.57. Rotacion verificada de upstreams (opt-in: el script sale sin cambios
# hasta que UPSTREAM_ROTATION=1 este en config\.env).
Write-Host "[5.57/6] Registrando rotacion verificada de upstreams (opt-in)..." -ForegroundColor Yellow
$rotateScript = Join-Path $TargetDir "rotate-upstream.ps1"
if (Test-Path $rotateScript) {
    $rotateTaskName = "AdGuardHome_Fortress_UpstreamRotate"
    $rotAction = New-ScheduledTaskAction -Execute "powershell.exe" -Argument ("-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$rotateScript`" -Rotate -Restart") -WorkingDirectory $TargetDir
    $rotTrigger = New-ScheduledTaskTrigger -Daily -At 04:00
    $rotSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
    Register-ScheduledTask -TaskName $rotateTaskName -Action $rotAction -Trigger $rotTrigger -Settings $rotSettings -User "NT AUTHORITY\SYSTEM" -Force | Out-Null
    Write-Host "  -> Tarea '$rotateTaskName' registrada (diaria 04:00; inactiva hasta UPSTREAM_ROTATION=1)." -ForegroundColor Green
} else {
    Write-Host "  -> AVISO: no se encontro rotate-upstream.ps1; rotacion no registrada." -ForegroundColor Yellow
}

# 5.6. Migracion idempotente de claves nuevas en config\.env + ACL + DoH del navegador
Write-Host "[5.6/6] Actualizando claves faltantes en config\.env, permisos y DoH del navegador..." -ForegroundColor Yellow
$envFilePath = Join-Path $TargetDir "config\.env"
if (Test-Path $envFilePath) {
    $defaultNewEnvKeys = @(
        @{ Key = 'UPSTREAM_ROTATION'; Value = '0' },
        @{ Key = 'ALERTS_ENABLED'; Value = '0' },
        @{ Key = 'NTFY_URL'; Value = '' },
        @{ Key = 'NTFY_TOKEN'; Value = '' },
        @{ Key = 'TELEGRAM_BOT_TOKEN'; Value = '' },
        @{ Key = 'TELEGRAM_CHAT_ID'; Value = '' },
        @{ Key = 'ALERT_MIN_INTERVAL'; Value = '300' }
    )
    $envContent = [System.IO.File]::ReadAllText($envFilePath)
    $addedKeys = New-Object System.Collections.Generic.List[string]
    foreach ($entry in $defaultNewEnvKeys) {
        if ($envContent -notmatch ('(?m)^\s*' + [regex]::Escape($entry.Key) + '\s*=')) {
            $addedKeys.Add($entry.Key + '=' + $entry.Value)
        }
    }
    if ($addedKeys.Count -gt 0) {
        $mergedEnv = $envContent.TrimEnd() + "`r`n`r`n# Claves 2.1.0 (opt-in, anadidas automaticamente por el instalador)`r`n" + ($addedKeys -join "`r`n") + "`r`n"
        [System.IO.File]::WriteAllText($envFilePath, $mergedEnv, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host ("  -> Anadidas {0} clave(s) opt-in faltantes a config\.env sin tocar valores existentes." -f $addedKeys.Count) -ForegroundColor Green
    }
}
if ((-not $SkipEnvAcl) -and (Test-Path $envFilePath)) {
    $aclScript = Join-Path $TargetDir "harden-env-acl.ps1"
    if (Test-Path $aclScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $aclScript -EnvFile $envFilePath
        if ($LASTEXITCODE -ne 0) {
            Write-Host ("  -> ERROR: harden-env-acl.ps1 fallo con exit " + $LASTEXITCODE) -ForegroundColor Red
            exit $LASTEXITCODE
        }
        Write-Host "  -> ACL del .env restringida (SYSTEM + Administradores)." -ForegroundColor Green
    }
} elseif (-not $SkipEnvAcl) {
    Write-Host "  -> AVISO: no existe config\.env todavia; crea tus credenciales y ejecuta scripts\harden-env-acl.ps1" -ForegroundColor Yellow
}

if (-not $SkipBrowserDoh) {
    $browserScript = Join-Path $TargetDir "harden-browser-doh.ps1"
    if (Test-Path $browserScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $browserScript
        if ($LASTEXITCODE -ne 0) {
            Write-Warning ("  -> harden-browser-doh.ps1 devolvio codigo " + $LASTEXITCODE + "; revisa las politicas de navegador.")
        } else {
            Write-Host "  -> DoH propio de los navegadores desactivado (Chrome/Edge/Firefox)." -ForegroundColor Green
        }
    }
}

if (-not $SkipBrowserPrivacy) {
    $privacyScript = Join-Path $TargetDir "harden-browser-privacy.ps1"
    if (Test-Path $privacyScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $privacyScript
        if ($LASTEXITCODE -ne 0) {
            Write-Warning ("  -> harden-browser-privacy.ps1 devolvio codigo " + $LASTEXITCODE + "; revisa las politicas de navegador.")
        } else {
            Write-Host "  -> Fingerprint uniforme y cookies aisladas (Firefox/Chrome/Edge)." -ForegroundColor Green
        }
    }
}

if (-not $SkipNetworkHardening) {
    $networkScript = Join-Path $TargetDir "harden-network-protocols.ps1"
    if (Test-Path $networkScript) {
        Write-Host "[5.65/6] Endureciendo protocolos de red local (LLMNR, NetBIOS, WPAD, SMBv1)..." -ForegroundColor Yellow
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $networkScript -TargetDir $TargetDir
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "  -> El endurecimiento de red devolvio un aviso; revisa los mensajes."
        } else {
            Write-Host "  -> LLMNR, NetBIOS, WPAD y SMBv1 desactivados (reversible con -Undo)." -ForegroundColor Green
        }
    }
}

# 5.7. Hardening adicional segun la edicion de Windows
if (-not $SkipEditionHardening) {
    $editionHardening = Join-Path $TargetDir "apply-edition-hardening.ps1"
    if (($fortressProfile) -and (Test-Path $editionHardening)) {
        Write-Host ("[5.7/6] Aplicando hardening de la edicion {0}..." -f $fortressProfile.EditionName) -ForegroundColor Yellow
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $editionHardening -TargetDir $TargetDir -Edition $EditionProfile
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "  -> El hardening de edicion devolvio un aviso; el nucleo DNS/Tor sigue instalado."
        }
    } else {
        Write-Host "  -> AVISO: no se encontro apply-edition-hardening.ps1; se omite el hardening adicional." -ForegroundColor Yellow
    }
}

# 5.8. Perfil DNS: tor (por defecto), speed, censorship o privacy
if (($DnsProfile -eq 'privacy') -and (-not $SkipUnbound)) {
    Write-Host "[5.8/6] Desplegando resolutor recursivo propio (Unbound)..." -ForegroundColor Yellow
    $unboundScript = Join-Path $TargetDir "setup-unbound.ps1"
    if (Test-Path $unboundScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $unboundScript -TargetDir $TargetDir
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "  -> No se pudo instalar Unbound; se usara el perfil tor. Ejecuta scripts\setup-unbound.ps1 y vuelve a aplicar privacy."
            $DnsProfile = 'tor'
        }
    }
}
$profileScript = Join-Path $TargetDir "apply-dns-profile.ps1"
$configFile = Join-Path $TargetDir "AdGuardHome.yaml"
if ((Test-Path $profileScript) -and (Test-Path $configFile)) {
    & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $profileScript -Profile $DnsProfile -TargetDir $TargetDir -Restart
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "  -> El perfil $DnsProfile no se pudo aplicar; revisa AdGuardHome.yaml."
    } else {
        Write-Host "  -> Perfil DNS activo: $DnsProfile." -ForegroundColor Green
    }
}

# 5.9. Capa anti-manipulacion (ACL, recuperacion de servicios, guardian, integridad)
if (-not $SkipProtection) {
    Write-Host "[5.9/6] Aplicando proteccion anti-manipulacion..." -ForegroundColor Yellow
    $protectScript = Join-Path $TargetDir "protect-fortress.ps1"
    if (Test-Path $protectScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $protectScript -TargetDir $TargetDir
        if ($LASTEXITCODE -ne 0) {
            Write-Host ("  -> ERROR: protect-fortress.ps1 fallo con exit " + $LASTEXITCODE + ". ACL no aplicada correctamente.") -ForegroundColor Red
            exit $LASTEXITCODE
        }
        Write-Host "  -> ACL, recuperacion de servicios, guardian y manifiesto aplicados." -ForegroundColor Green
    }
} else {
    $existingManifest = Join-Path $TargetDir "fortress.manifest.json"
    $integrityScript = Join-Path $TargetDir "integrity-check.ps1"
    if ((Test-Path $existingManifest) -and (Test-Path $integrityScript)) {
        Write-Host "[5.9/6] Actualizando manifiesto de integridad existente (-SkipProtection)..." -ForegroundColor Yellow
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $integrityScript -Create -TargetDir $TargetDir
        if ($LASTEXITCODE -ne 0) {
            Write-Error ('integrity-check.ps1 -Create fallo con codigo ' + $LASTEXITCODE + '.')
            exit $LASTEXITCODE
        }
    }
}

# 5.95. Reciclar procesos en segundo plano antiguos para aplicar el codigo recien desplegado
if (-not $SkipDiagnostics) {
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object {
            ($_.Name -eq "powershell.exe" -and $_.CommandLine -like "*watchdog.ps1*") -or
            ($_.Name -eq "node.exe" -and ($_.CommandLine -like "*ai_dns_guard.js*" -or $_.CommandLine -like "*decoy_dns.js*"))
        } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Stop-ScheduledTask -TaskName "AdGuardHome_Fortress_Watchdog" -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
    Start-ScheduledTask -TaskName "AdGuardHome_Fortress_Failsafe" -ErrorAction SilentlyContinue
    Start-ScheduledTask -TaskName "AdGuardHome_Fortress_Watchdog" -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt 16; $i++) {
        $aiReady = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*ai_dns_guard.js*" }).Count -gt 0
        $decoyReady = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*decoy_dns.js*" }).Count -gt 0
        if ($aiReady -and $decoyReady) { break }
        Start-Sleep -Seconds 1
    }
}

# 5.98. Despliegue opcional de Snort 2.9.x IDS (-IncludeSnort)
if ($IncludeSnort) {
    $snortSetupScript = Join-Path $repoRoot "scripts\setup-snort.ps1"
    if (Test-Path $snortSetupScript) {
        Write-Host "[5.98/6] Integrando Snort 2.9.x IDS en modo pasivo..." -ForegroundColor Yellow
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $snortSetupScript -TargetDir $TargetDir
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "  -> setup-snort.ps1 devolvio codigo $LASTEXITCODE; la fortaleza DNS/Tor sigue operativa."
        }
    }
}

# 6. Final verification
if ($SkipDiagnostics) {
    Write-Host "[6/6] Diagnóstico omitido (-SkipDiagnostics). Se ejecutará al final, con los servicios ya arrancados." -ForegroundColor Cyan
} else {
    Write-Host "[6/6] Ejecutando comprobación de salud del sistema..." -ForegroundColor Yellow
    $diagScript = Join-Path $repoRoot "scripts\test_fortress.ps1"
    if (Test-Path $diagScript) {
        & $diagScript
        if ($LASTEXITCODE -eq 1) {
            Write-Host ("  -> ERROR: test_fortress.ps1 detecto fallos reales (exit " + $LASTEXITCODE + ").") -ForegroundColor Red
            exit 1
        } elseif ($LASTEXITCODE -ne 0) {
            Write-Host ("  -> ERROR: test_fortress.ps1 fallo con exit " + $LASTEXITCODE + ".") -ForegroundColor Red
            exit $LASTEXITCODE
        }
        Write-Host "  -> Comprobacion de salud completada sin fallos reales." -ForegroundColor Green
    }
}

Write-Host ""
if ($SkipDiagnostics) {
    Write-Host "Configuración aplicada. El instalador fácil continúa con los servicios y la comprobación final." -ForegroundColor Green
} else {
    Write-Host "🎉 INSTALACIÓN COMPLETADA. Tu sistema ahora navega con privacidad total a través de la fortaleza DNS." -ForegroundColor Green
}
if ($fortressProfile) {
    Write-Host ("Perfil Windows aplicado: {0}" -f $fortressProfile.Summary) -ForegroundColor Cyan
}
exit 0
