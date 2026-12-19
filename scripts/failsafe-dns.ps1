<#
.SYNOPSIS
    Failsafe de red de la fortaleza DNS: evita quedarse sin Internet si AdGuard Home cae.

.DESCRIPTION
    Se ejecuta cada 2 minutos desde el Programador de tareas (SYSTEM) y mantiene
    coherentes tres cosas: resolucion local, DNS del sistema y reglas anti-fuga.

      - AdGuard responde y ADEMAS resuelve nombres reales -> restaura MODO FORTALEZA
        (DNS 127.0.0.1 + reglas de bloqueo activas).
      - AdGuard NO responde o responde pero NO resuelve (puente DoH/Tor caido) ->
        MODO FAIL-CLOSED por defecto: mantiene DNS 127.0.0.1/::1 y reglas
        anti-fuga. El MODO EMERGENCIA (DNS publico + reglas desactivadas) solo
        se activa con -AllowEmergencyFailOpen o FAILSAFE_ALLOW_FAILOPEN=1.

    Si AdGuard responde, restaura IPv4 127.0.0.1 en todos los adaptadores
    fisicos presentes, incluida Wi-Fi, aunque DHCP haya puesto un DNS publico:
    las reglas anti-fuga bloquean ese DNS externo y dejarlo seria quedarse sin
    resolucion. Si la pila IPv6 esta habilitada, anade tambien ::1; si esta
    deshabilitada por politica (DisabledComponents=255), solo toca IPv4. En
    emergencia solo cambia adaptadores que ya apuntaban a la fortaleza.

    Sonda: consulta DNS real por UDP a 127.0.0.1:53 (peticion A con respuesta
    NOERROR y al menos una respuesta). El tiempo de espera (6500 ms) supera el
    upstream_timeout de AdGuard (5 s) y se repite varias veces (ProbeAttempts)
    para no declarar caida por un circuito Tor de 3 saltos momentaneamente
    lento. Antes de abrir las reglas anti-fuga se distingue entre AdGuard
    caido y una resolucion lenta por Tor.

.PARAMETER DryRun
    Calcula y muestra lo que haria, sin cambiar nada.

.PARAMETER Restore
    Devuelve los adaptadores a DNS automatico (DHCP) y desactiva las reglas.

.PARAMETER Trace
    Escribe una linea de traza en cada ejecucion, incluso cuando no hace nada.
    Sin este modificador el log solo crece cuando el failsafe interviene.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace

.NOTES
    Codigo ASCII puro a proposito: Windows PowerShell 5.1 falla al parsear
    segun que caracteres no ASCII en scripts sin BOM.
#>

[CmdletBinding()]
param(
    [string]$AdGuardDir = '',
    [string]$LogFile = '',
    [string[]]$InterfaceAlias = @(),
    [string[]]$FallbackServers = @('1.1.1.1', '1.0.0.1'),
    [int]$ProbeAttempts = 3,
    [int]$ProbeDelaySeconds = 2,
    [switch]$Trace,
    [switch]$DryRun,
    [switch]$Restore,
    [switch]$AllowEmergencyFailOpen
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

# Helper compartido: Send-FortressAlert para avisar del modo emergencia
# (opt-in; sin ALERTS_ENABLED=1 en config\.env no sale nada).
$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$ErrorActionPreference = 'SilentlyContinue'
$script:RequestedInterfaces = @($InterfaceAlias)

if (-not $AdGuardDir) {
    $AdGuardDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}
if (-not $LogFile) {
    $LogFile = Join-Path $AdGuardDir 'failsafe.log'
}

# Fail-open solo por decision explicita (switch, variable de entorno o .env).
# En tor/censorship/privacy una averia nunca debe degradar a DNS publico sola.
$script:FailOpenAllowed = $AllowEmergencyFailOpen.IsPresent
if (-not $script:FailOpenAllowed -and $env:FAILSAFE_ALLOW_FAILOPEN -match '^(1|true|yes)$') { $script:FailOpenAllowed = $true }
if (-not $script:FailOpenAllowed -and (Get-Command Get-FortressEnvValue -ErrorAction SilentlyContinue)) {
    try {
        $failsafeEnvPath = Join-Path $AdGuardDir 'config\.env'
        if (Test-Path $failsafeEnvPath) {
            $failsafeEnvValue = Get-FortressEnvValue -Text ([System.IO.File]::ReadAllText($failsafeEnvPath)) -Key 'FAILSAFE_ALLOW_FAILOPEN'
            if ($failsafeEnvValue -match '^(1|true|yes)$') { $script:FailOpenAllowed = $true }
        }
    } catch { $null = $_ }
}

$FortressRules = @(
    'AdGuard_Block_Outbound_DNS_UDP',
    'AdGuard_Block_Outbound_DNS_TCP',
    'AdGuard_Block_Outbound_DOT_853',
    'AdGuard_Block_Outbound_DOQ_853',
    'AdGuard_Block_Outbound_DOH_IPs_TCP',
    'AdGuard_Block_Outbound_DOH_IPs_UDP',
    'AdGuard_Block_Outbound_MDNS'
)

function Write-FailsafeLog {
    param([string]$Message)
    $line = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Write-Output $line
    try {
        $dir = Split-Path -Parent $LogFile
        if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Add-Content -Path $LogFile -Value $line -Encoding UTF8
        # Rotacion: 512 KB
        $item = Get-Item $LogFile
        if ($item.Length -gt 512KB) {
            $old = $LogFile + '.old'
            if (Test-Path $old) { Remove-Item $old -Force }
            Move-Item $LogFile $old -Force
        }
    } catch { }
}

function Test-AdGuard53 {
    for ($i = 1; $i -le $ProbeAttempts; $i++) {
        $client = $null
        try {
            $client = New-Object System.Net.Sockets.TcpClient
            $async = $client.BeginConnect('127.0.0.1', 53, $null, $null)
            $ok = $async.AsyncWaitHandle.WaitOne(1500, $false)
            if ($ok -and $client.Connected) { $client.Close(); return $true }
        } catch {
        } finally {
            if ($client) { try { $client.Close() } catch { } }
        }
        if ($i -lt $ProbeAttempts) { Start-Sleep -Seconds $ProbeDelaySeconds }
    }
    return $false
}

function Test-AdGuardResolves {
    # Prueba real de resolucion contra AdGuard (127.0.0.1:53, UDP).
    # Devuelve $true si al menos un nombre conocido devuelve NOERROR con respuestas
    # en alguna de las rondas (Attempts) con espera superior al upstream_timeout.
    # Evita el falso positivo de 'TCP 53 abierto pero upstream/puente caido' y de
    # un circuito Tor lento ocasional.
    param(
        [string[]]$Names = @('example.com', 'www.wikipedia.org'),
        [int]$TimeoutMs = 6500,
        [int]$Attempts = 3,
        [int]$DelaySeconds = 2
    )
    if ($Attempts -lt 1) { $Attempts = 1 }
    for ($round = 1; $round -le $Attempts; $round++) {
    foreach ($name in $Names) {
        $udp = $null
        try {
            $labels = @()
            foreach ($label in $name.Split('.')) {
                $lb = [System.Text.Encoding]::ASCII.GetBytes($label)
                $labels += [byte]$lb.Length
                $labels += $lb
            }
            $labels += [byte]0
            $query = [byte[]](@(0x46, 0x53, 0x01, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00) + $labels + @(0x00, 0x01, 0x00, 0x01))
            $udp = New-Object System.Net.Sockets.UdpClient
            $udp.Client.ReceiveTimeout = $TimeoutMs
            $udp.Connect('127.0.0.1', 53)
            [void]$udp.Send($query, $query.Length)
            $remote = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
            $resp = $udp.Receive([ref]$remote)
            if ($resp.Length -ge 12) {
                $rcode = $resp[3] -band 0x0F
                $ancount = ([int]$resp[6] * 256) + [int]$resp[7]
                if ($rcode -eq 0 -and $ancount -gt 0) { return $true }
            }
        } catch {
        } finally {
            if ($udp) { try { $udp.Close() } catch { $null = $_ } }
        }
    }
    if ($round -lt $Attempts) { Start-Sleep -Seconds $DelaySeconds }
    }
    return $false
}

function Test-TcpPortOpen {
    param([string]$HostName = '127.0.0.1', [int]$Port = 9050, [int]$TimeoutMs = 800)
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $ar = $client.BeginConnect($HostName, $Port, $null, $null)
        $ok = $ar.AsyncWaitHandle.WaitOne($TimeoutMs, $false)
        if ($ok -and $client.Connected) { $client.EndConnect($ar); return $true }
        return $false
    } catch { return $false } finally {
        if ($client) { try { $client.Close() } catch { $null = $_ } }
    }
}

function Get-FortressRulesState {
    $activeProfile = if (Get-Command Get-FortressDnsProfile -ErrorAction SilentlyContinue) {
        Get-FortressDnsProfile -AdGuardDir $AdGuardDir
    } else {
        'tor'
    }
    $states = @()
    foreach ($name in $FortressRules) {
        if ($activeProfile -eq 'privacy' -and $name -in @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')) {
            continue
        }
        $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
        if ($rule) { $states += [bool]($rule.Enabled -eq 'True') }
    }
    if ($activeProfile -eq 'privacy') {
        foreach ($pName in @('AdGuard_Allow_Unbound_DNS_UDP', 'AdGuard_Allow_Unbound_DNS_TCP', 'AdGuard_Block_AdGuard_Direct_DNS_UDP', 'AdGuard_Block_AdGuard_Direct_DNS_TCP')) {
            $rule = Get-NetFirewallRule -Name $pName -ErrorAction SilentlyContinue
            if ($rule) { $states += [bool]($rule.Enabled -eq 'True') }
        }
    }
    if ($states.Count -eq 0) { return 'absent' }
    if ($states -contains $false) { return 'partial' }
    return 'on'
}

function Set-FortressRules {
    param([bool]$Enabled)
    $activeProfile = if (Get-Command Get-FortressDnsProfile -ErrorAction SilentlyContinue) {
        Get-FortressDnsProfile -AdGuardDir $AdGuardDir
    } else {
        'tor'
    }
    if ($DryRun) {
        Write-FailsafeLog ("DRY-RUN: reglas firewall ({0}) -> {1}" -f $activeProfile, $(if ($Enabled) { 'ON' } else { 'OFF' }))
        return
    }
    if ($Enabled) {
        if (Get-Command Sync-FortressProfileFirewall -ErrorAction SilentlyContinue) {
            Sync-FortressProfileFirewall -ProfileName $activeProfile -TargetDir $AdGuardDir
        }
        foreach ($name in $FortressRules) {
            if ($activeProfile -eq 'privacy' -and $name -in @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')) {
                continue
            }
            $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if ($rule -and $rule.Enabled -ne 'True') {
                Enable-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            }
        }
    } else {
        $allDisable = @($FortressRules) + @(
            'AdGuard_Allow_Unbound_DNS_UDP',
            'AdGuard_Allow_Unbound_DNS_TCP',
            'AdGuard_Block_AdGuard_Direct_DNS_UDP',
            'AdGuard_Block_AdGuard_Direct_DNS_TCP'
        )
        foreach ($name in $allDisable) {
            $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if ($rule -and $rule.Enabled -eq 'True') {
                Disable-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            }
        }
    }
}

function Get-TargetAdapters {
    param([string[]]$Aliases = @())
    if ($Aliases.Count -gt 0) { return $Aliases }
    $names = @()
    # Incluye Wi-Fi, adaptadores virtuales y desconectados con direccion IP:
    # su DNS queda preparado para la proxima conexion y no puede heredar el
    # DNS del router. Loopback se excluye: no es una salida de red.
    Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Status -ne 'Not Present' -and
            $_.InterfaceDescription -notlike '*Loopback*' -and
            $_.Name -notlike 'Loopback*'
        } |
        Where-Object {
            @(Get-NetIPAddress -InterfaceIndex $_.InterfaceIndex -ErrorAction SilentlyContinue).Count -gt 0
        } |
        ForEach-Object { $names += $_.Name }
    return $names
}

function Get-CurrentDns {
    param([string]$Alias, [string]$Family = 'IPv4')
    $cfg = Get-DnsClientServerAddress -InterfaceAlias $Alias -AddressFamily $Family -ErrorAction SilentlyContinue
    if (-not $cfg) { return @() }
    return @($cfg.ServerAddresses | Where-Object { $_ -and ([string]$_).Trim().Length -gt 0 })
}

function Set-SystemDns {
    param([string[]]$ServersV4, [string[]]$ServersV6, [switch]$ForceFortress)
    $changed = 0
    $fortressMode = ($ServersV4 -contains '127.0.0.1')
    $ipv6Disabled = $false
    try {
        $dc = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters' -Name DisabledComponents -ErrorAction SilentlyContinue).DisabledComponents
        if ($null -ne $dc -and [int]$dc -eq 255) { $ipv6Disabled = $true }
    } catch { }
    $desired = @($ServersV4)
    if (-not $ipv6Disabled -and @($ServersV6).Count -gt 0) { $desired += $ServersV6 }
    $desiredText = ($desired -join ',')
    foreach ($alias in Get-TargetAdapters -Aliases $script:RequestedInterfaces) {
        $currentV4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
        $currentV6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
        $isFortressV4 = ($currentV4.Count -eq 1 -and $currentV4[0] -eq '127.0.0.1')
        $isFortressV6 = ($currentV6.Count -eq 1 -and $currentV6[0] -eq '::1')

        if ($fortressMode) {
            if ($isFortressV4 -and ($ipv6Disabled -or $isFortressV6)) { continue }
            $hasForeign = (($currentV4.Count -gt 0 -and -not $isFortressV4) -or (-not $ipv6Disabled -and $currentV6.Count -gt 0 -and -not $isFortressV6))
            if ($hasForeign -and -not $ForceFortress) {
                if ($Trace) { Write-FailsafeLog ("{0}: DNS {1}/{2} no es de la fortaleza; no se toca" -f $alias, ($currentV4 -join ','), ($currentV6 -join ',')) }
                continue
            }
            if ($DryRun) {
                Write-FailsafeLog ("DRY-RUN: {0} DNS -> {1}" -f $alias, $desiredText)
                continue
            }
            Set-DnsClientServerAddress -InterfaceAlias $alias -ServerAddresses $desired -ErrorAction SilentlyContinue
            $changed++
            if ($Trace) { Write-FailsafeLog ("{0}: DNS -> {1}" -f $alias, $desiredText) }
            continue
        }

        # Emergencia (solo con opt-in): cambia adaptadores que apuntaban a la fortaleza.
        if ((-not $isFortressV4) -and (-not $isFortressV6)) {
            if ($Trace) { Write-FailsafeLog ("{0}: DNS {1}/{2} ajeno a la fortaleza; no se toca" -f $alias, ($currentV4 -join ','), ($currentV6 -join ',')) }
            continue
        }
        if ($DryRun) {
            Write-FailsafeLog ("DRY-RUN: {0} DNS -> {1} (IPv6 ::1 -> automatico)" -f $alias, ($ServersV4 -join ','))
            continue
        }
        if ($isFortressV6 -and (-not $ipv6Disabled)) {
            Set-DnsClientServerAddress -InterfaceAlias $alias -ResetServerAddresses -ErrorAction SilentlyContinue
        }
        if (@($ServersV4).Count -gt 0) {
            Set-DnsClientServerAddress -InterfaceAlias $alias -ServerAddresses $ServersV4 -ErrorAction SilentlyContinue
        }
        $changed++
        if ($Trace) { Write-FailsafeLog ("{0}: DNS -> {1} (IPv6 automatico si era ::1)" -f $alias, ($ServersV4 -join ',')) }
    }
    return $changed
}

function Reset-SystemDns {
    foreach ($alias in Get-TargetAdapters -Aliases $script:RequestedInterfaces) {
        $currentV4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
        $currentV6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
        $isFortress = (($currentV4.Count -eq 1 -and $currentV4[0] -eq '127.0.0.1') -or ($currentV6.Count -eq 1 -and $currentV6[0] -eq '::1'))
        if (-not $isFortress) { continue }
        if ($DryRun) { Write-FailsafeLog ("DRY-RUN: {0} DNS -> automatico" -f $alias); continue }
        Set-DnsClientServerAddress -InterfaceAlias $alias -ResetServerAddresses -ErrorAction SilentlyContinue
        Write-FailsafeLog ("{0}: DNS devuelto a automatico" -f $alias)
    }
}

# ---------------------------------------------------------------------------
# Ejecucion (con exclusion mutua para evitar condiciones de carrera)
# ---------------------------------------------------------------------------

$failsafeMutex = New-Object System.Threading.Mutex($false, 'Global\FortressFailsafe')
$failsafeMutexAcquired = $false
$stateLockHeld = $false
try {
    try {
        $failsafeMutexAcquired = $failsafeMutex.WaitOne(0)
    } catch [System.Threading.AbandonedMutexException] {
        $failsafeMutexAcquired = $true
    } catch {
        $failsafeMutexAcquired = $false
    }
    if (-not $failsafeMutexAcquired -and -not $Restore -and -not $DryRun) {
        exit 0
    }

    if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
        $stateLockHeld = Enter-FortressStateLock -TimeoutMs 15000
        if (-not $stateLockHeld) {
            Write-FailsafeLog 'Otro proceso mantiene el bloqueo de estado; se omite este ciclo.'
            exit 0
        }
    }

    if ($Restore) {
        Write-FailsafeLog 'MODO DESINSTALACION: devolviendo adaptadores a DNS automatico'
        Reset-SystemDns
        Set-FortressRules $false
        Clear-DnsClientCache
        Write-FailsafeLog 'Desinstalacion completada'
        exit 0
    }

    $adguardUp = Test-AdGuard53
    $adguardResolves = $false
    if ($adguardUp) { $adguardResolves = Test-AdGuardResolves -Attempts $ProbeAttempts -DelaySeconds $ProbeDelaySeconds }
    $rulesState = Get-FortressRulesState
    $service = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue

    if ($Trace) {
        Write-FailsafeLog ("traza: adguard_53={0} adguard_resuelve={1} reglas={2} servicio={3}" -f $adguardUp, $adguardResolves, $rulesState, $(if ($service) { $service.Status } else { 'ausente' }))
    }

    if ($adguardUp -and (-not $adguardResolves)) {
        Write-FailsafeLog 'AdGuard responde en 53 pero no resuelve nombres (puente/upstream caido).'
    }

    if ($adguardUp -and $adguardResolves) {
        $rulesChanged = ($rulesState -ne 'on')
        if ($rulesChanged) {
            Write-FailsafeLog ("MODO FORTALEZA: AdGuard responde en 53 y las reglas estan {0}. Restaurando." -f $rulesState)
            Set-FortressRules $true
            Write-FailsafeLog 'MODO FORTALEZA restaurado (reglas anti-fuga)'
        }
        $dnsChanged = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
        if ((-not $DryRun) -and ($rulesChanged -or ($dnsChanged -gt 0))) {
            Clear-DnsClientCache
        }
        exit 0
    }

    # AdGuard no responde: intentar levantarlo antes de rendirse
    if ($service -and $service.Status -ne 'Running') {
        Write-FailsafeLog ("AdGuard no responde en 53 pero el servicio esta {0}. Intentando iniciarlo." -f $service.Status)
        if (-not $DryRun) {
            try { Start-Service -Name 'AdGuardHome' -ErrorAction Stop } catch { }
            Start-Sleep -Seconds 5
            if (Test-AdGuard53) {
                Write-FailsafeLog 'AdGuard arranco correctamente; no hace falta el modo emergencia'
                Set-FortressRules $true
                $dnsChanged = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
                if (($rulesState -ne 'on') -or ($dnsChanged -gt 0)) { Clear-DnsClientCache }
                exit 0
            }
        }
    }

    if ($adguardUp -and $service -and $service.Status -eq 'Running') {
        $torSocksUp = Test-TcpPortOpen -HostName '127.0.0.1' -Port 9050
        if ($torSocksUp) {
            Write-FailsafeLog ("AdGuard sigue respondiendo en 53 y el servicio esta Running, pero la resolucion fallo tras {0} intento(s); Tor SOCKS 9050 abierto: posible circuito Tor lento. Se hace una ronda extra antes de la emergencia." -f $ProbeAttempts)
            $adguardResolves = Test-AdGuardResolves -Attempts 1 -DelaySeconds $ProbeDelaySeconds
        } else {
            Write-FailsafeLog ("AdGuard responde en 53 pero no resuelve tras {0} intento(s) y Tor SOCKS 9050 no escucha: upstream/puente caido." -f $ProbeAttempts)
        }
    }
    if ($adguardUp -and $adguardResolves) {
        Write-FailsafeLog 'La resolucion se recupero en la ronda extra; no se activa el modo emergencia.'
        Set-FortressRules $true
        $dnsChanged = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
        if ((-not $DryRun) -and ($dnsChanged -gt 0)) { Clear-DnsClientCache }
        exit 0
    }
    if (-not $script:FailOpenAllowed) {
        Write-FailsafeLog 'MODO FAIL-CLOSED: AdGuard no resuelve; se mantienen DNS local (127.0.0.1/::1) y reglas anti-fuga. No se usa DNS publico.'
        if (-not $DryRun) { Clear-DnsClientCache }
        if (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue) {
            [void](Send-FortressAlert -Code 'FAILSAFE_FAILCLOSED' -Level 'CRITICAL' -Message 'AdGuard no resuelve; modo FAIL-CLOSED activo (sin fallback a DNS publico).' -AdGuardDir $AdGuardDir)
        }
        exit 0
    }
    Write-FailsafeLog 'MODO EMERGENCIA (opt-in): AdGuard no resuelve; DNS publico y reglas anti-fuga desactivadas'
    Set-FortressRules $false
    [void](Set-SystemDns -ServersV4 $FallbackServers -ServersV6 @())
    if (-not $DryRun) { Clear-DnsClientCache }
    Write-FailsafeLog ("MODO EMERGENCIA activo (DNS {0})" -f ($FallbackServers -join ','))
    if (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue) {
        [void](Send-FortressAlert -Code 'FAILSAFE_EMERGENCY' -Level 'ERROR' -Message 'AdGuard no resuelve; modo emergencia opt-in activo (DNS publico, reglas anti-fuga desactivadas).' -AdGuardDir $AdGuardDir)
    }
    exit 0
} finally {
    if ($stateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
    if ($failsafeMutexAcquired) { try { $failsafeMutex.ReleaseMutex() } catch { } }
    $failsafeMutex.Dispose()
}
