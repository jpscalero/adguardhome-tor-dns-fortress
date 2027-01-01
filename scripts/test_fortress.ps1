# ==============================================================================
# 🛡️ Fortress Verification & Health Diagnostics Suite (28-Point Audit)
# Project: adguardhome-tor-dns-fortress
# Author: jpscalero
# ==============================================================================

param(
    [switch]$NoElevate,
    [string]$RcFile = '',
    [switch]$Pause
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

# Este test necesita Administrador (ACL de C:\AdGuardHome, servicio, tareas e
# integridad). Sin elevacion se relanza en una ventana elevada para evitar
# fallos falsos por "Acceso denegado".
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    if ($NoElevate) {
        Write-Host '[ERROR] test_fortress.ps1 necesita Administrador y se pidio -NoElevate.' -ForegroundColor Red
        if ($RcFile) { try { Set-Content -LiteralPath $RcFile -Value 2 -Encoding ASCII } catch { $null = $_ } }
        exit 2
    }
    Write-Host ''
    Write-Host '[ADMIN] Este test necesita permisos de Administrador. Se abrira una ventana elevada...' -ForegroundColor Yellow
    $scriptPath = if ($PSCommandPath) { $PSCommandPath } else { Join-Path $PSScriptRoot 'test_fortress.ps1' }
    $rcFile = Join-Path $env:TEMP ('fortress-test-rc-' + [guid]::NewGuid().ToString('N') + '.txt')
    $interactiveRun = (-not $env:npm_lifecycle_event) -and [Environment]::UserInteractive -and (-not [Console]::IsInputRedirected) -and (-not [Console]::IsOutputRedirected)
    try {
        $extraPause = if ($Pause -or $interactiveRun) { ' -Pause' } else { '' }
        $argLine = '-NoProfile -ExecutionPolicy Bypass -File "' + $scriptPath + '" -RcFile "' + $rcFile + '"' + $extraPause
        $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -WorkingDirectory (Split-Path -Parent $scriptPath) -ArgumentList $argLine -PassThru -Wait
        $code = 1
        if (Test-Path -LiteralPath $rcFile) {
            try { $code = [int](Get-Content -LiteralPath $rcFile -Raw).Trim() } catch { $code = 1 }
            Remove-Item -LiteralPath $rcFile -Force -ErrorAction SilentlyContinue
        } elseif ($p) {
            $code = [int]$p.ExitCode
        }
        exit $code
    } catch {
        Write-Host '[ERROR] No se pudo elevar. Usa COMPROBAR.cmd o abre PowerShell como Administrador.' -ForegroundColor Red
        exit 1
    }
}

# Helper compartido: consultas DNS reales con timeout y puerto explicito.
$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$fortressDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ""

# Perfil de edicion (informativo; no cambia el numero de comprobaciones).
$editionInfo = $null
$editionScript = Join-Path $PSScriptRoot 'windows-edition.ps1'
if (Test-Path $editionScript) {
    . $editionScript
    $editionInfo = Get-WindowsFortressProfile
    Write-Host ("   Windows: {0}" -f $editionInfo.Summary) -ForegroundColor DarkCyan
    $editionReport = Join-Path $fortressDir 'edition-hardening.report.json'
    if (Test-Path $editionReport) {
        try {
            $reportData = Get-Content -Path $editionReport -Raw | ConvertFrom-Json
            $editionApplied = @($reportData.Applied | Where-Object { $_ }).Count
            $editionWarnings = @($reportData.Warnings | Where-Object { $_ }).Count
            Write-Host ("   Hardening de edicion: {0} modulo(s), {1} aviso(s)" -f $editionApplied, $editionWarnings) -ForegroundColor DarkCyan
        } catch { }
    }
} else {
    Write-Host '   Windows: perfil de edicion no disponible (windows-edition.ps1 ausente).' -ForegroundColor DarkGray
}
Write-Host ""

$passed = 0
$warnings = 0
$failCount = 0
$total = 0

function Assert-Check {
    param(
        [string]$Title,
        [scriptblock]$CheckBlock
    )
    $script:total++
    Write-Host "[$script:total] $Title... " -NoNewline
    try {
        $result = & $CheckBlock
        if ($result -eq $true) {
            Write-Host "OK" -ForegroundColor Green
            $script:passed++
        } elseif ($result -eq "WARN") {
            Write-Host "AVISO" -ForegroundColor Yellow
            $script:warnings++
        } else {
            Write-Host "FAILED" -ForegroundColor Red
            $script:failCount++
        }
    } catch {
        Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
        $script:failCount++
    }
}

# 1. Port 53 UDP Binding Check
Assert-Check "Puerto 53 UDP vinculado exclusivamente a AdGuard Home" {
    $all = @(Get-NetUDPEndpoint -LocalPort 53 -ErrorAction SilentlyContinue)
    if ($all.Count -eq 0) {
        Write-Host " (Puerto 53 UDP no está en escucha -> AdGuard Home no está iniciado) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    $external = @($all | Where-Object { $_.LocalAddress -notin @('127.0.0.1', '::1') })
    if ($external.Count -gt 0) {
        Write-Host (" (expuesto en {0}; debe escuchar solo en loopback) " -f (($external | ForEach-Object { $_.LocalAddress }) -join ',')) -NoNewline -ForegroundColor Yellow
        return $false
    }
    foreach ($ep in $all) {
        $proc = Get-Process -Id $ep.OwningProcess -ErrorAction SilentlyContinue
        if (-not $proc -or $proc.ProcessName -ne 'AdGuardHome') {
            Write-Host " (PID $($ep.OwningProcess) no es AdGuardHome -> Revisa ICS/SharedAccess o dnscache) " -NoNewline -ForegroundColor Yellow
            return $false
        }
    }
    return $true
}

# 2. Tor SOCKS5 Port 9050 Check & Anonymity Verification
Assert-Check "Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)" {
    $tcp = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $tcp.BeginConnect("127.0.0.1", 9050, $null, $null)
        $wait = $async.AsyncWaitHandle.WaitOne(1500, $false)
        if (-not ($wait -and $tcp.Connected)) {
            $tcp.Close()
            Write-Host " (Puerto 9050 cerrado -> El servicio Tor no está iniciado) " -NoNewline -ForegroundColor Yellow
            return $false
        }
        $tcp.EndConnect($async)
        $tcp.Close()

        # Confirmar salida Tor; no basta con que el puerto SOCKS5 acepte TCP.
        # El primer circuito puede tardar: 3 intentos con timeout amplio.
        $torConfirmed = $false
        for ($attempt = 1; $attempt -le 3; $attempt++) {
            try {
                $torApi = curl.exe -s --max-time 15 --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip 2>$null
                if ($torApi -match '"IsTor"\s*:\s*true') {
                    Write-Host "(Exit IP confirmada) " -NoNewline -ForegroundColor Gray
                    $torConfirmed = $true
                    break
                }
            } catch {}
            if ($attempt -lt 3) { Start-Sleep -Seconds 2 }
        }
        if ($torConfirmed) { return $true }
        Write-Host " (SOCKS5 abierto, salida Tor no confirmada) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    } catch {
        $tcp.Close()
        Write-Host " (Error al conectar a Tor 9050: $($_.Exception.Message)) " -NoNewline -ForegroundColor Yellow
        return $false
    }
}

# 3. Tor DNSPort 5350 Check
Assert-Check "Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)" {
    $all5350 = @(Get-NetUDPEndpoint -LocalPort 5350 -ErrorAction SilentlyContinue)
    $ep5350 = @($all5350 | Where-Object { $_.LocalAddress -eq '127.0.0.1' })
    $external5350 = @($all5350 | Where-Object { $_.LocalAddress -notin @('127.0.0.1', '::1') })
    if ($external5350.Count -gt 0) {
        Write-Host (" (DNSPort expuesto en {0}; debe escuchar solo en loopback) " -f (($external5350 | ForEach-Object { $_.LocalAddress }) -join ',')) -NoNewline -ForegroundColor Yellow
        return $false
    }
    if ($ep5350.Count -gt 0) {
        return $true
    }
    Write-Host " (DNSPort 5350 no responde -> Verifica que torrc incluya 'DNSPort 127.0.0.1:5350') " -NoNewline -ForegroundColor Yellow
    return $false
}

# 4. Standard DNS Live Resolution (github.com)
Assert-Check "Resolución DNS local en 127.0.0.1:53 (github.com)" {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $r = Test-FortressDnsQuery -Name 'github.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000
    $sw.Stop()
    Write-Host "($($sw.ElapsedMilliseconds)ms) " -NoNewline -ForegroundColor Gray
    if ($r.Success -and $r.Answers -gt 0) { return $true }
    Write-Host " (fallo: $($r.Error)) " -NoNewline -ForegroundColor Yellow
    return $false
}

# 5. Tor .onion Native Resolution Check
Assert-Check "Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)" {
    $r = Test-FortressDnsQuery -Name '2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion' -Server '127.0.0.1' -Port 53 -TimeoutMs 20000
    return ($r.Success -and $r.Answers -gt 0)
}

# 6. Anti-Tracking / Canary Blocklist Check
Assert-Check "Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)" {
    $r = Test-FortressDnsQuery -Name 'use-application-dns.net' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000
    # Se considera bloqueado si AdGuard responde NXDOMAIN (RCODE 3).
    return ($r.RCode -eq 3)
}

# 7. GoodbyeDPI Anti-Censorship Service Check
Assert-Check "Servicio GoodbyeDPI (Anti-DPI / WinDivert)" {
    $s = Get-Service -Name "GoodbyeDPI" -ErrorAction SilentlyContinue
    return ($s -and $s.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running)
}

# 8. AI DNS Sentinel Background Process Check
Assert-Check "Centinela AI de detección DGA/C2 (ai_dns_guard.js)" {
    $ai = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*ai_dns_guard.js*" }
    if ($null -ne $ai) {
        return $true
    }
    Write-Host " (Módulo opcional detenido -> Iniciar con start_ai_guard.vbs si configuraste .env) " -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 9. Decoy DNS Traffic Generator Check
Assert-Check "Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)" {
    $decoy = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq "node.exe" -and $_.CommandLine -like "*decoy_dns.js*" }
    if ($null -ne $decoy) {
        return $true
    }
    Write-Host " (Módulo opcional detenido -> Iniciar con start_decoy.vbs) " -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 10. Windows 11 Port 53 Hijack Neutralization Check
Assert-Check "Neutralización de secuestro de puerto 53 (SharedAccess/ICS)" {
    $sa = Get-Service -Name "SharedAccess" -ErrorAction SilentlyContinue
    $reg = Get-ItemPropertyValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -ErrorAction SilentlyContinue
    $stopped = (-not $sa) -or ($sa.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running)
    if ($stopped -and $reg -eq 0) {
        return $true
    }
    Write-Host " (SharedAccess status: $($sa.Status), IcsDnsEnabled: $reg -> Ejecuta scripts/install_fortress.ps1) " -NoNewline -ForegroundColor Yellow
    return $false
}

# 11. ACL de secretos (config\.env)
Assert-Check "Permisos de config\.env restringidos (sin Usuarios/AppContainer)" {
    $envFile = Join-Path $fortressDir "config\.env"
    if (-not (Test-Path $envFile)) {
        $envFile = "C:\AdGuardHome\config\.env"
    }
    if (-not (Test-Path $envFile)) {
        Write-Host " (no existe .env; credenciales no configuradas) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $acl = Get-Acl $envFile
    $generic = @($acl.Access | Where-Object {
        $_.IdentityReference -match 'Everyone|Users|Usuarios|Authenticated|Autenticados|S-1-15-3'
    })
    if ($generic.Count -gt 0) {
        Write-Host " (acceso generico: $($generic[0].IdentityReference) -> scripts\harden-env-acl.ps1) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    return $true
}

# 12. Reglas anti-fuga ampliadas (853/TCP+UDP, IPs DoH y 5353/UDP; adaptadas al perfil activo)
Assert-Check "Reglas anti-fuga DoT/DoQ/mDNS y puerto 53 activas" {
    $dir12 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $profile12 = if (Get-Command Get-FortressDnsProfile -ErrorAction SilentlyContinue) { Get-FortressDnsProfile -AdGuardDir $dir12 } else { 'tor' }
    $names = @('AdGuard_Block_Outbound_DOT_853', 'AdGuard_Block_Outbound_MDNS')
    if ($profile12 -eq 'privacy') {
        $names += @('AdGuard_Block_AdGuard_Direct_DNS_UDP', 'AdGuard_Block_AdGuard_Direct_DNS_TCP')
    } else {
        $names += @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')
    }
    $missing = @()
    foreach ($n in $names) {
        $r = Get-NetFirewallRule -Name $n -ErrorAction SilentlyContinue
        if (-not $r -or $r.Enabled -ne 'True') { $missing += $n }
    }
    if ($missing.Count -eq 0) {
        Write-Host ("(perfil {0}) " -f $profile12) -NoNewline -ForegroundColor Gray
        return $true
    }
    Write-Host " (faltan o desactivadas: $($missing -join ', ') -> install_fortress.ps1 / apply-dns-profile.ps1) " -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 13. Frescura del heartbeat del watchdog
Assert-Check "Heartbeat del watchdog reciente (< 120 s)" {
    $hb = Join-Path $fortressDir "watchdog.heartbeat"
    if (-not (Test-Path $hb)) { $hb = "C:\AdGuardHome\watchdog.heartbeat" }
    if (-not (Test-Path $hb)) {
        Write-Host " (sin heartbeat: watchdog no ejecutado) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $age = ((Get-Date) - (Get-Item $hb).LastWriteTime).TotalSeconds
    Write-Host "($([int]$age)s) " -NoNewline -ForegroundColor Gray
    return ($age -lt 120)
}

# 14. Tarea programada del failsafe (debe haber una activa, no solo registrada)
Assert-Check "Tarea programada del failsafe activa" {
    $names = @('AdGuardHome_DNS_Failsafe', 'AdGuardHome_Fortress_Failsafe')
    $tasks = @($names | ForEach-Object { Get-ScheduledTask -TaskName $_ -ErrorAction SilentlyContinue })
    if ($tasks.Count -eq 0) {
        Write-Host " (ninguna registrada -> install_fortress.ps1) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $active = @($tasks | Where-Object { $_.State -ne 'Disabled' })
    if ($active.Count -eq 0) {
        Write-Host " (todas deshabilitadas; el DNS no se mantendria) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $bad = @()
    $pending = @()
    foreach ($t in $active) {
        $info = Get-ScheduledTaskInfo -TaskName $t.TaskName -ErrorAction SilentlyContinue
        if ($info -and $info.LastTaskResult -eq 267011) {
            Start-ScheduledTask -TaskName $t.TaskName -ErrorAction SilentlyContinue
            for ($i14 = 0; $i14 -lt 20; $i14++) {
                Start-Sleep -Milliseconds 250
                $info = Get-ScheduledTaskInfo -TaskName $t.TaskName -ErrorAction SilentlyContinue
                if (-not $info -or ($info.LastTaskResult -ne 267011 -and $info.LastTaskResult -ne 267009)) { break }
            }
        }
        if ($info -and $info.LastTaskResult -eq 267011) {
            $pending += $t.TaskName
        } elseif ($info -and $info.LastTaskResult -ne 0 -and $info.LastTaskResult -ne 267009) {
            $bad += ('{0} (0x{1:X})' -f $t.TaskName, $info.LastTaskResult)
        }
    }
    if ($bad.Count -gt 0) {
        Write-Host (" (ultimo resultado con error: {0}) " -f ($bad -join ', ')) -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    if ($pending.Count -gt 0) {
        Write-Host (" (pendiente de primera ejecucion: {0}) " -f ($pending -join ', ')) -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    Write-Host ("(activa: {0}) " -f (($active | ForEach-Object { $_.TaskName }) -join ', ')) -NoNewline -ForegroundColor Gray
    return $true
}

# 15. DoH propio del navegador desactivado
Assert-Check "DoH del navegador desactivado por politica (Chrome/Edge/Brave)" {
    $chrome = Get-ItemPropertyValue -Path 'HKLM:\SOFTWARE\Policies\Google\Chrome' -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue
    $edge = Get-ItemPropertyValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue
    $brave = Get-ItemPropertyValue -Path 'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave' -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue
    $braveInstalled = [bool](
        (Test-Path (Join-Path $env:ProgramFiles 'BraveSoftware\Brave-Browser\Application\brave.exe')) -or
        (Test-Path (Join-Path ${env:ProgramFiles(x86)} 'BraveSoftware\Brave-Browser\Application\brave.exe')) -or
        ($env:LOCALAPPDATA -and (Test-Path (Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\Application\brave.exe')))
    )
    $braveOk = (-not $braveInstalled) -or ($brave -eq 'off')
    if (($chrome -eq 'off') -and ($edge -eq 'off') -and $braveOk) { return $true }
    Write-Host " (chrome=$chrome edge=$edge brave=$brave -> scripts\harden-browser-doh.ps1) " -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 16. Integridad del binario de AdGuard Home
Assert-Check "Integridad del binario de AdGuardHome (hash registrado)" {
    $fortressDir16 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $exe = Join-Path $fortressDir16 "AdGuardHome.exe"
    if (-not (Test-Path -LiteralPath $exe -ErrorAction SilentlyContinue)) { $exe = "C:\AdGuardHome\AdGuardHome.exe" }
    if (-not (Test-Path -LiteralPath $exe -ErrorAction SilentlyContinue)) {
        Write-Host " (binario no encontrado) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $hashFile = Join-Path (Split-Path $exe) "data\adguard-home.sha256"
    $current = (Get-FileHash -Path $exe -Algorithm SHA256).Hash
    if (-not (Test-Path -LiteralPath $hashFile -ErrorAction SilentlyContinue)) {
        try {
            New-Item -ItemType Directory -Path (Split-Path $hashFile) -Force | Out-Null
            Set-Content -Path $hashFile -Value $current -Encoding ASCII
        } catch { }
        Write-Host "(hash inicial registrado; vuelve a ejecutar para verificar) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $expected = (Get-Content $hashFile -Raw).Trim()
    if ($expected -eq $current) { return $true }
    Write-Host " (el binario cambio desde el ultimo registro; revisa la actualizacion) " -NoNewline -ForegroundColor Yellow
    return $false
}

# 17. DNS real de Windows en IPv4 e IPv6, incluida Wi-Fi
Assert-Check "DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)" {
    $adapters = @(Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue | Where-Object {
        $_.Status -ne 'Not Present' -and
        $_.InterfaceDescription -notlike '*Loopback*' -and
        $_.Name -notlike 'Loopback*' -and
        @(Get-NetIPAddress -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue).Count -gt 0
    })
    if ($adapters.Count -eq 0) {
        Write-Host " (sin adaptadores de red con IP) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }

    $ipv6Disabled = $false
    $ipv6Status = 'Unknown'
    $useIpv6Loopback = $false
    try {
        if (Get-Command Get-FortressIpv6Status -ErrorAction SilentlyContinue) {
            $ipv6Info = Get-FortressIpv6Status -AdGuardDir $fortressDir -DnsPort 53
            $ipv6Status = [string]$ipv6Info.Status
            $ipv6Disabled = ($ipv6Status -eq 'Disabled')
            $useIpv6Loopback = [bool]$ipv6Info.ShouldUseLoopback
        }
    } catch { $ipv6Status = 'Unknown' }
    $bad = @()
    foreach ($adapter in $adapters) {
        $dns4 = @(Get-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty ServerAddresses | Where-Object { $_ })
        $dns6 = @(Get-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -AddressFamily IPv6 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty ServerAddresses | Where-Object { $_ })
        $v4Ok = ($dns4.Count -eq 1 -and $dns4[0] -eq '127.0.0.1')
        $v6Ok = (-not $useIpv6Loopback) -or ($dns6.Count -eq 1 -and $dns6[0] -eq '::1')
        if (-not ($v4Ok -and $v6Ok)) {
            $shown4 = if ($dns4.Count -gt 0) { $dns4 -join ',' } else { 'automatico' }
            $shown6 = if ($dns6.Count -gt 0) { $dns6 -join ',' } else { 'automatico' }
            $bad += ('{0}=IPv4:{1}/IPv6:{2}' -f $adapter.Name, $shown4, $shown6)
        }
    }

    if ($bad.Count -eq 0) {
        if ($ipv6Disabled) {
            Write-Host ('({0}; IPv4 127.0.0.1 / IPv6 desactivado por politica) ' -f (($adapters | ForEach-Object { $_.Name }) -join ', ')) -NoNewline -ForegroundColor Gray
            return $true
        }
        if ($useIpv6Loopback) {
            Write-Host ('({0}; IPv4 127.0.0.1 / IPv6 ::1 verificado) ' -f (($adapters | ForEach-Object { $_.Name }) -join ', ')) -NoNewline -ForegroundColor Gray
            return $true
        }
        if ($ipv6Status -in @('EnabledNoConnectivity', 'Partial', 'Unknown')) {
            Write-Host ('({0}; IPv4 127.0.0.1 / IPv6 {1}: no se exige ::1) ' -f (($adapters | ForEach-Object { $_.Name }) -join ', '), $ipv6Status) -NoNewline -ForegroundColor Gray
            return $true
        }
        Write-Host ('({0}; IPv4 127.0.0.1 / IPv6 no verificable) ' -f (($adapters | ForEach-Object { $_.Name }) -join ', ')) -NoNewline -ForegroundColor Yellow
        return $false
    }

    # En modo de verificacion previa el DNS puede seguir en automatico. Eso no es
    # un fallo, es la activacion final pendiente; no se debe forzar el cambio.
    $onlyAutomatic = (($bad | Where-Object { $_ -notmatch 'IPv4:automatico/IPv6:automatico$' }).Count -eq 0)
    if ($onlyAutomatic) {
        Write-Host '(DNS en automatico; activacion final pendiente) ' -NoNewline -ForegroundColor Yellow
        return 'WARN'
    }

    Write-Host ('(DNS real no apunta a la fortaleza: {0}) ' -f ($bad -join '; ')) -NoNewline -ForegroundColor Yellow
    return $false
}

# 18. Perfil DNS activo (puente Tor o resolutor recursivo propio)
Assert-Check "Perfil DNS activo (puente DoH/Tor o Unbound)" {
    $fortressDir18 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $envFile18 = Join-Path $fortressDir18 'config\.env'
    $dnsProfileName = 'tor'
    if (Test-Path $envFile18) {
        $match = [regex]::Match((Get-Content $envFile18 -Raw), '(?m)^[ \t]*DNS_PROFILE[ \t]*=[ \t]*([A-Za-z0-9_-]+)')
        if ($match.Success) { $dnsProfileName = $match.Groups[1].Value.ToLowerInvariant() }
    }
    if ($dnsProfileName -eq 'privacy') {
        $port = 5335
        $label = 'Unbound'
    } elseif ((Get-Command Test-FortressBridgeRequired -ErrorAction SilentlyContinue) -and (-not (Test-FortressBridgeRequired -AdGuardDir $fortressDir18))) {
        $port = 5350
        $label = 'Tor DNSPort'
    } else {
        $port = 5336
        $label = 'puente DoH/Tor'
    }
    if ($port -eq 5350) {
        $ep = Get-NetUDPEndpoint -LocalPort $port -ErrorAction SilentlyContinue |
            Where-Object { $_.LocalAddress -in @('127.0.0.1', '::1') }
    } else {
        $ep = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
            Where-Object { $_.LocalAddress -in @('127.0.0.1', '::1') }
    }
    if (-not $ep) {
        Write-Host (" (perfil {0} pero {1} no escucha en {2}) " -f $dnsProfileName, $label, $port) -NoNewline -ForegroundColor Yellow
        return $false
    }
    # nslookup no soporta -port en todas las versiones de Windows; se usa la sonda real.
    $r = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port $port -TimeoutMs 10000
    if (-not $r.Success) {
        Write-Host (" ({0} escucha pero no resuelve example.com: {1}) " -f $label, $r.Error) -NoNewline -ForegroundColor Yellow
        return $false
    }
    Write-Host ("({0} 127.0.0.1:{1}) " -f $label, $port) -NoNewline -ForegroundColor Gray
    return $true
}

# 19. Watchdog reforzado y guardian
Assert-Check "Watchdog con repeticion y guardian anti-manipulacion registrados" {
    $wd = Get-ScheduledTask -TaskName 'AdGuardHome_Fortress_Watchdog' -ErrorAction SilentlyContinue
    $guard = Get-ScheduledTask -TaskName 'AdGuardHome_Fortress_Guard' -ErrorAction SilentlyContinue
    if ($wd -and $guard) {
        if ($wd.State -eq 'Disabled' -or $guard.State -eq 'Disabled') {
            Write-Host " (watchdog o guardian deshabilitado) " -NoNewline -ForegroundColor Yellow
            return "WARN"
        }
        $repetition = @($wd.Triggers | Where-Object { $_.Repetition -and $_.Repetition.Interval })
        if ($repetition.Count -gt 0) { return $true }
        Write-Host " (watchdog sin trigger de repeticion -> protect-fortress.ps1) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    Write-Host " (faltan tareas -> protect-fortress.ps1) " -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 20. ACL del directorio y recuperacion de servicios
Assert-Check "Directorio protegido y servicios con recuperacion automatica" {
    $fortressDir20 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    if (-not (Test-Path $fortressDir20)) {
        Write-Host " (directorio ausente) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $acl = Get-Acl $fortressDir20
    $writableUsers = @($acl.Access | Where-Object {
        $_.AccessControlType -eq 'Allow' -and
        $_.IdentityReference -match 'Users|Usuarios|Everyone|Authenticated' -and
        ($_.FileSystemRights -match 'Write|Modify|FullControl')
    })
    if ($writableUsers.Count -gt 0) {
        Write-Host " (Usuarios pueden escribir -> protect-fortress.ps1) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    $failure = (& sc.exe qfailure AdGuardHome 2>&1 | Out-String)
    if ($failure -notmatch 'RESTART|REINICIAR') {
        Write-Host " (AdGuardHome sin acciones de recuperacion -> protect-fortress.ps1) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    return $true
}

# 21. Integridad de scripts y bloqueo entrante de puertos sensibles
Assert-Check "Integridad de scripts y puertos sensibles cerrados al exterior" {
    $fortressDir21 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $manifest = Join-Path $fortressDir21 'fortress.manifest.json'
    if (-not (Test-Path $manifest)) {
        Write-Host " (sin manifiesto -> protect-fortress.ps1) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $checker = Join-Path $fortressDir21 'integrity-check.ps1'
    if (-not (Test-Path $checker)) {
        Write-Host " (manifiesto presente pero falta integrity-check.ps1) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $checker -Verify -TargetDir $fortressDir21 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host " (hashes alterados -> integrity-check.ps1 -Restore) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    $missing = @()
    foreach ($ruleName in @('AdGuard_Block_Inbound_Panel_3000', 'AdGuard_Block_Inbound_SOCKS_9050')) {
        $r = Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue
        if (-not $r -or $r.Enabled -ne 'True') { $missing += $ruleName }
    }
    if ($missing.Count -gt 0) {
        Write-Host (" (faltan reglas entrantes: {0}) " -f ($missing -join ', ')) -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    return $true
}

# 22. Endurecimiento de protocolos de red local (LLMNR/NetBIOS/WPAD/SMBv1)
Assert-Check "LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)" {
    $issues = @()

    $llmnr = $null
    $llmnrKey = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' -ErrorAction SilentlyContinue
    if ($llmnrKey -and ($llmnrKey.GetValueNames() -contains 'EnableMulticast')) { $llmnr = [int]$llmnrKey.GetValue('EnableMulticast') }
    if ($llmnr -ne 0) { $issues += 'LLMNR' }

    $wpadUser = $null
    $wpadUserKey = Get-Item -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction SilentlyContinue
    if ($wpadUserKey -and ($wpadUserKey.GetValueNames() -contains 'AutoDetect')) { $wpadUser = [int]$wpadUserKey.GetValue('AutoDetect') }
    $wpadMachine = $null
    $wpadMachineKey = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\WinHttp' -ErrorAction SilentlyContinue
    if ($wpadMachineKey -and ($wpadMachineKey.GetValueNames() -contains 'DisableWpad')) { $wpadMachine = [int]$wpadMachineKey.GetValue('DisableWpad') }
    if (($wpadUser -ne 0) -or ($wpadMachine -ne 1)) { $issues += 'WPAD' }

    $nics22 = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' -ErrorAction SilentlyContinue | Where-Object { $_.SettingID })
    $nbPending = @($nics22 | Where-Object { $null -eq $_.TcpipNetbiosOptions -or [int]$_.TcpipNetbiosOptions -ne 2 })
    if ($nbPending.Count -gt 0) { $issues += ('NetBIOS ({0}/{1})' -f $nbPending.Count, $nics22.Count) }

    try {
        $smbCfg = Get-SmbServerConfiguration -ErrorAction Stop
        if ($smbCfg.EnableSMB1Protocol) { $issues += 'SMBv1 servidor' }
    } catch { }

    $smbStart = $null
    $smbKey = Get-Item -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\mrxsmb10' -ErrorAction SilentlyContinue
    if ($smbKey -and ($smbKey.GetValueNames() -contains 'Start')) { $smbStart = [int]$smbKey.GetValue('Start') }
    if (($null -ne $smbStart) -and ([int]$smbStart -ne 4)) { $issues += 'SMBv1 cliente' }

    if ($issues.Count -eq 0) { return $true }
    Write-Host (" (pendiente: {0} -> scripts\harden-network-protocols.ps1) " -f ($issues -join ', ')) -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 23. Upstream seguro (puente 5336 o Tor DNSPort 5350) y ausencia de fugas de AdGuard
Assert-Check "Upstream DNS seguro y AdGuard sin conexiones DNS directas" {
    $fortressDir23 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $bridgeRequired23 = $true
    if (Get-Command Test-FortressBridgeRequired -ErrorAction SilentlyContinue) {
        $bridgeRequired23 = Test-FortressBridgeRequired -AdGuardDir $fortressDir23
    }
    if (-not $bridgeRequired23) {
        $udp5350 = Get-NetUDPEndpoint -LocalPort 5350 -ErrorAction SilentlyContinue |
            Where-Object { $_.LocalAddress -in @('127.0.0.1', '::1') }
        if (-not $udp5350) {
            Write-Host " (Tor DNSPort 5350 sin listener UDP) " -NoNewline -ForegroundColor Yellow
            return $false
        }
        $probe5350 = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5350 -TimeoutMs 8000
        if (-not $probe5350.Success) {
            Write-Host (" (Tor DNSPort 5350 no resuelve: {0}) " -f $probe5350.Error) -NoNewline -ForegroundColor Yellow
            return $false
        }
        $agh23 = Get-Process -Name 'AdGuardHome' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($agh23) {
            $direct23 = @(Get-NetTCPConnection -OwningProcess $agh23.Id -State Established -ErrorAction SilentlyContinue |
                Where-Object {
                    $_.RemoteAddress -notin @('127.0.0.1', '::1') -and
                    ($_.RemotePort -in @(53, 443, 853))
                })
            if ($direct23.Count -gt 0) {
                Write-Host (" (AdGuard con {0} conexion(es) directas a {1}) " -f $direct23.Count, $direct23[0].RemoteAddress) -NoNewline -ForegroundColor Yellow
                return $false
            }
        }
        Write-Host "(Tor DNSPort 5350) " -NoNewline -ForegroundColor Gray
        return $true
    }
    $bridge = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -eq 'node.exe' -and $_.CommandLine -like '*doh-tor-bridge.js*' })
    if ($bridge.Count -eq 0) {
        Write-Host " (puente detenido -> inicia AdGuardHome_Fortress_DoHBridge) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    $tcp = Get-NetTCPConnection -LocalPort 5336 -State Listen -ErrorAction SilentlyContinue |
        Where-Object { $_.LocalAddress -in @('127.0.0.1', '::1') }
    $udp = Get-NetUDPEndpoint -LocalPort 5336 -ErrorAction SilentlyContinue |
        Where-Object { $_.LocalAddress -in @('127.0.0.1', '::1') }
    if (-not $tcp -or -not $udp) {
        Write-Host " (puente sin listener TCP/UDP en 5336) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    $agh = Get-Process -Name 'AdGuardHome' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($agh) {
        $direct = @(Get-NetTCPConnection -OwningProcess $agh.Id -State Established -ErrorAction SilentlyContinue |
            Where-Object {
                $_.RemoteAddress -notin @('127.0.0.1', '::1') -and
                ($_.RemotePort -in @(53, 443, 853))
            })
        if ($direct.Count -gt 0) {
            Write-Host (" (AdGuard con {0} conexion(es) directas a {1}) " -f $direct.Count, $direct[0].RemoteAddress) -NoNewline -ForegroundColor Yellow
            return $false
        }
    }
    Write-Host ("(puente PID {0}) " -f $bridge[0].ProcessId) -NoNewline -ForegroundColor Gray
    return $true
}

# 24. Perfil privacy sin resolutor de terceros en la ruta
Assert-Check "Perfil privacy sin resolutor de terceros en la ruta" {
    $dir24 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $envFile24 = Join-Path $dir24 'config\.env'
    $profile24 = 'tor'
    if (Test-Path $envFile24) {
        $m24 = [regex]::Match((Get-Content $envFile24 -Raw), '(?m)^[ \t]*DNS_PROFILE[ \t]*=[ \t]*([A-Za-z0-9_-]+)')
        if ($m24.Success) { $profile24 = $m24.Groups[1].Value.ToLowerInvariant() }
    }
    if ($profile24 -ne 'privacy') {
        Write-Host ("(perfil {0}; solo aplica a privacy) " -f $profile24) -NoNewline -ForegroundColor Gray
        return $true
    }
    if (-not (Get-Command Get-FortressDnsUpstreams -ErrorAction SilentlyContinue)) { return "WARN" }
    $ups24 = @(Get-FortressDnsUpstreams -AdGuardDir $dir24)
    $external24 = @($ups24 | Where-Object { $_ -notmatch '^(\[/.*)?(127\.0\.0\.1|\[::1\]|::1):' })
    if ($external24.Count -gt 0) {
        Write-Host (" (resolutor externo en privacy: {0}) " -f ($external24 -join ', ')) -NoNewline -ForegroundColor Yellow
        return $false
    }
    $probe24 = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 5335 -TimeoutMs 8000
    if (-not $probe24.Success) {
        Write-Host " (Unbound 5335 no responde) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    Write-Host "(solo loopback) " -NoNewline -ForegroundColor Gray
    return $true
}

# 25. Alertas externas opt-in (ntfy / Telegram)
Assert-Check "Alertas externas opt-in (ntfy/Telegram) sin datos de consultas" {
    if (-not (Get-Command Get-FortressAlertConfig -ErrorAction SilentlyContinue)) { return "WARN" }
    $dir25 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $cfg25 = Get-FortressAlertConfig -AdGuardDir $dir25
    if (-not $cfg25.Enabled) {
        Write-Host "(opt-in desactivado; no sale nada) " -NoNewline -ForegroundColor Gray
        return $true
    }
    $channels25 = @()
    if ($cfg25.NtfyUrl) { $channels25 += 'ntfy' }
    if ($cfg25.TelegramToken -and $cfg25.TelegramChatId) { $channels25 += 'telegram' }
    if ($channels25.Count -eq 0) {
        Write-Host " (ALERTS_ENABLED=1 sin canal configurado) " -NoNewline -ForegroundColor Yellow
        return $false
    }
    Write-Host ("({0}) " -f ($channels25 -join ',')) -NoNewline -ForegroundColor Gray
    return $true
}

# 26. Tor con salida directa o puentes configurados
Assert-Check "Tor con salida directa o puentes obfs4/snowflake" {
    $bridges26 = $false
    $torrcs26 = @('C:\Tor\torrc', (Join-Path $env:ProgramFiles 'Tor\torrc'), (Join-Path $env:APPDATA 'tor\torrc'))
    foreach ($rc26 in $torrcs26) {
        if ($rc26 -and (Test-Path $rc26)) {
            $text26 = [System.IO.File]::ReadAllText($rc26)
            if ($text26 -match '# >>> FORTRESS-BRIDGES >>>' -or $text26 -match '(?m)^\s*UseBridges\s+1') {
                $bridges26 = $true
            }
        }
    }
    if ($bridges26) {
        Write-Host "(puentes configurados) " -NoNewline -ForegroundColor Gray
        return $true
    }
    $exit26 = Test-FortressTorExit -TimeoutMs 12000
    if ($exit26.Success) {
        Write-Host "(salida directa OK) " -NoNewline -ForegroundColor Gray
        return $true
    }
    Write-Host " (Tor no sale y no hay puentes -> scripts\tor-bridges.ps1 -Check) " -NoNewline -ForegroundColor Yellow
    return "WARN"
}

# 27. Rotacion de upstreams verificada sin deriva
Assert-Check "Rotacion de upstreams verificada sin deriva" {
    $dir27 = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
    $state27 = Join-Path $dir27 'data\upstream-rotation.state.json'
    if (-not (Test-Path $state27)) {
        Write-Host "(sin rotacion ejecutada; opt-in) " -NoNewline -ForegroundColor Gray
        return $true
    }
    $st27 = $null
    try { $st27 = Get-Content -Path $state27 -Raw | ConvertFrom-Json } catch { return "WARN" }
    $active27 = ''
    if (Get-Command Get-FortressDnsUpstreams -ErrorAction SilentlyContinue) {
        $active27 = @(Get-FortressDnsUpstreams -AdGuardDir $dir27 | Where-Object { $_ -notmatch '^\[/' }) | Select-Object -First 1
    }
    if ($st27.active -and $active27 -and $st27.active -ne $active27) {
        Write-Host (" (estado {0} != YAML {1}) " -f $st27.active, $active27) -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    Write-Host ("({0}) " -f $st27.active) -NoNewline -ForegroundColor Gray
    return $true
}

# 28. Endurecimiento v2.2 (ControlPort autenticado, anti-bypass DoQ/DoH y privacidad IA)
Assert-Check "Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)" {
    $torrcs28 = @('C:\Tor\torrc', (Join-Path $env:ProgramFiles 'Tor\torrc'), (Join-Path $env:APPDATA 'tor\torrc'))
    $unauthControl = @()
    foreach ($rc28 in $torrcs28) {
        if (-not $rc28 -or -not (Test-Path $rc28)) { continue }
        $txt28 = [System.IO.File]::ReadAllText($rc28)
        if (($txt28 -match '(?m)^\s*ControlPort\s+') -and ($txt28 -notmatch '(?m)^\s*(CookieAuthentication\s+1|HashedControlPassword\s+)')) {
            $unauthControl += $rc28
        }
    }
    if ($unauthControl.Count -gt 0) {
        Write-Host " (ControlPort sin autenticacion -> scripts\tor-bridges.ps1 -EnsureControl -Restart) " -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    $missingFw28 = @()
    foreach ($r28 in @('AdGuard_Block_Outbound_DOQ_853', 'AdGuard_Block_Outbound_DOH_IPs_TCP', 'AdGuard_Block_Outbound_DOH_IPs_UDP')) {
        $ruleObj = Get-NetFirewallRule -Name $r28 -ErrorAction SilentlyContinue
        if (-not $ruleObj -or $ruleObj.Enabled -ne 'True') { $missingFw28 += $r28 }
    }
    if ($missingFw28.Count -gt 0) {
        Write-Host (" (faltan reglas v2.2: {0}) " -f ($missingFw28 -join ', ')) -NoNewline -ForegroundColor Yellow
        return "WARN"
    }
    Write-Host "(ControlPort OK + DoQ/DoH bloqueados) " -NoNewline -ForegroundColor Gray
    return $true
}

# 29. Integracion Snort IDS opcional (AVISO si no esta activa; nunca fallo del nucleo DNS)
Assert-Check "Integracion Snort IDS opcional (SnortIDS y Snort_Notify_Watcher)" {
    $snortSvc29 = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
    $snortTask29 = Get-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
    $svcOk29 = [bool]($snortSvc29 -and $snortSvc29.Status -eq 'Running')
    $taskOk29 = [bool]($snortTask29 -and $snortTask29.State -eq 'Running')
    if ($svcOk29 -and $taskOk29) {
        Write-Host "(SnortIDS Running + Snort_Notify_Watcher Running) " -NoNewline -ForegroundColor Gray
        return $true
    }
    $detail29 = @()
    if (-not $svcOk29) { $detail29 += ('SnortIDS=' + $(if ($snortSvc29) { $snortSvc29.Status } else { 'ausente' })) }
    if (-not $taskOk29) { $detail29 += ('Snort_Notify_Watcher=' + $(if ($snortTask29) { $snortTask29.State } else { 'ausente' })) }
    Write-Host (" (opcional: Snort no activo -> {0}; no es fallo del nucleo DNS) " -f ($detail29 -join ', ')) -NoNewline -ForegroundColor Yellow
    return "WARN"
}

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Cyan
if ($failCount -eq 0 -and $warnings -eq 0 -and $passed -eq $total) {
    Write-Host "   ✅ TODAS LAS PRUEBAS SUPERADAS ($passed/$total): FORTALEZA 100% ACTIVA" -ForegroundColor Green
} elseif ($failCount -eq 0) {
    Write-Host "   ✅ NÚCLEO CRÍTICO PROTEGIDO ($passed/$total servicios OK, $warnings avisos, $failCount fallos)" -ForegroundColor Green
} else {
    Write-Host "   ❌ RESULTADO: $passed superadas, $failCount fallos, $warnings avisos de $total pruebas" -ForegroundColor Red
}
Write-Host "==========================================================" -ForegroundColor Cyan

# El código de salida depende solo de fallos reales: los avisos informativos no son fallo.
$finalCode = if ($failCount -gt 0) { 1 } else { 0 }
if ($RcFile) { try { Set-Content -LiteralPath $RcFile -Value $finalCode -Encoding ASCII } catch { $null = $_ } }
$isInteractive = (-not $env:npm_lifecycle_event) -and [Environment]::UserInteractive -and (-not [Console]::IsInputRedirected) -and (-not [Console]::IsOutputRedirected)
if ($Pause -or ((-not $NoElevate) -and (-not $RcFile) -and $isInteractive)) {
    Write-Host ''
    try { Read-Host 'Pulsa Enter para cerrar la ventana' | Out-Null } catch { $null = $_ }
}
exit $finalCode
