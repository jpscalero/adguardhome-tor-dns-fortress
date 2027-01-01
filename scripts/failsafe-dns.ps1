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
    NOERROR y al menos una respuesta). El tiempo de espera (14000 ms) supera el
    upstream_timeout de AdGuard (13 s) y se repite varias veces (ProbeAttempts)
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

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Parametros usados dentro de funciones del script (ambito dinamico); falso positivo de PSSA en PS 5.1.')]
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
    # La salida de consola no debe contaminar los valores de retorno de las
    # funciones (estado de reglas/DNS); el registro persistente va al log.
    Write-Host $line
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
        [int]$TimeoutMs = 14000,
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

$script:PrivacyRules = @(
    'AdGuard_Allow_Unbound_DNS_UDP',
    'AdGuard_Allow_Unbound_DNS_TCP',
    'AdGuard_Block_AdGuard_Direct_DNS_UDP',
    'AdGuard_Block_AdGuard_Direct_DNS_TCP'
)
$script:GlobalPlainDnsRules = @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')
$script:DohPublicIps = @('1.1.1.1', '1.0.0.1', '8.8.8.8', '8.8.4.4', '9.9.9.9', '149.112.112.112', '94.140.14.14', '94.140.14.15', '208.67.222.222', '208.67.220.220')

function Get-FortressProfileContext {
    $activeProfile = 'tor'
    if (Get-Command Get-FortressDnsProfile -ErrorAction SilentlyContinue) {
        try { $activeProfile = [string](Get-FortressDnsProfile -AdGuardDir $AdGuardDir) } catch { $activeProfile = 'tor' }
    }
    $activeProfile = $activeProfile.Trim().ToLowerInvariant()
    if ($activeProfile -notin @('tor', 'speed', 'censorship', 'privacy')) { $activeProfile = 'tor' }
    if ($activeProfile -eq 'privacy') {
        $required = @($FortressRules | Where-Object { $_ -notin $script:GlobalPlainDnsRules }) + @($script:PrivacyRules)
        $disabled = @($script:GlobalPlainDnsRules)
    } else {
        $required = @($FortressRules)
        $disabled = @($script:PrivacyRules)
    }
    return [pscustomobject]@{
        Profile = $activeProfile
        Required = @($required)
        MustBeDisabled = @($disabled)
    }
}

function Test-FortressRuleIsEnabled {
    param($Rule)
    if (-not $Rule) { return $false }
    $value = [string]$Rule.Enabled
    return [bool]($value -match '^(?i:true|1)$')
}

function Resolve-FailsafeUnboundExe {
    if (Get-Command Resolve-FortressUnboundExe -ErrorAction SilentlyContinue) {
        $found = Resolve-FortressUnboundExe -TargetDir $AdGuardDir
        if ($found) { return $found }
    }
    foreach ($candidate in @(
        (Join-Path $AdGuardDir 'unbound\unbound.exe'),
        $(if ($env:ProgramFiles) { Join-Path $env:ProgramFiles 'Unbound\unbound.exe' } else { '' })
    )) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    return ''
}

function New-FortressRuleByName {
    param([string]$Name)
    $dohIps = $script:DohPublicIps
    switch ($Name) {
        'AdGuard_Block_Outbound_DNS_UDP' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound Plaintext DNS UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 53 -Enabled True | Out-Null
            return $true
        }
        'AdGuard_Block_Outbound_DNS_TCP' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound Plaintext DNS TCP' -Direction Outbound -Action Block -Protocol TCP -RemotePort 53 -Enabled True | Out-Null
            return $true
        }
        'AdGuard_Block_Outbound_DOT_853' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound DNS-over-TLS 853' -Direction Outbound -Action Block -Protocol TCP -RemotePort 853 -Enabled True | Out-Null
            return $true
        }
        'AdGuard_Block_Outbound_DOQ_853' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound DNS-over-QUIC 853 UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 853 -Enabled True | Out-Null
            return $true
        }
        'AdGuard_Block_Outbound_DOH_IPs_TCP' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound Direct DoH IPs 443 TCP' -Direction Outbound -Action Block -Protocol TCP -RemotePort 443 -RemoteAddress $dohIps -Enabled True | Out-Null
            return $true
        }
        'AdGuard_Block_Outbound_DOH_IPs_UDP' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound Direct DoH IPs 443 UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 443 -RemoteAddress $dohIps -Enabled True | Out-Null
            return $true
        }
        'AdGuard_Block_Outbound_MDNS' {
            New-NetFirewallRule -Name $Name -DisplayName 'AdGuard - Block Outbound mDNS 5353' -Direction Outbound -Action Block -Protocol UDP -RemotePort 5353 -Enabled True | Out-Null
            return $true
        }
    }
    if ($Name -like 'AdGuard_Allow_Unbound_DNS_*') {
        $ubExe = Resolve-FailsafeUnboundExe
        if (-not $ubExe) { return $false }
        $proto = if ($Name -like '*_TCP') { 'TCP' } else { 'UDP' }
        New-NetFirewallRule -Name $Name -DisplayName ('AdGuard - Allow Unbound Recursive DNS ' + $proto + ' 53') -Direction Outbound -Action Allow -Protocol $proto -RemotePort 53 -Program $ubExe -Enabled True | Out-Null
        return $true
    }
    if ($Name -like 'AdGuard_Block_AdGuard_Direct_DNS_*') {
        $aghExe = Join-Path $AdGuardDir 'AdGuardHome.exe'
        if (-not (Test-Path -LiteralPath $aghExe)) { return $false }
        $proto = if ($Name -like '*_TCP') { 'TCP' } else { 'UDP' }
        New-NetFirewallRule -Name $Name -DisplayName ('AdGuard - Block AdGuardHome Direct DNS ' + $proto + ' 53') -Direction Outbound -Action Block -Protocol $proto -RemotePort 53 -Program $aghExe -Enabled True | Out-Null
        return $true
    }
    return $false
}

function ConvertTo-FortressRuleTokenList {
    param($Value)
    $out = @()
    foreach ($item in @($Value)) {
        if ($null -eq $item) { continue }
        foreach ($part in ([string]$item -split ',')) {
            $token = $part.Trim().Trim('"').ToLowerInvariant()
            if (-not $token) { continue }
            if ($token -match '^(.+)/32$') { $token = $matches[1] }
            $out += $token
        }
    }
    return @($out)
}

function Normalize-FortressProgramPath {
    param([string]$ProgramPath)
    if (-not $ProgramPath) { return '' }
    $value = $ProgramPath.Trim().Trim('"')
    try { $value = [Environment]::ExpandEnvironmentVariables($value) } catch { $null = $_ }
    return $value.TrimEnd([char]92).ToLowerInvariant()
}

function Get-FortressRuleExpectedSpec {
    param([string]$Name)
    switch ($Name) {
        'AdGuard_Block_Outbound_DNS_UDP' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'UDP'; Port = 53; RemoteAddresses = @(); Program = '' } }
        'AdGuard_Block_Outbound_DNS_TCP' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'TCP'; Port = 53; RemoteAddresses = @(); Program = '' } }
        'AdGuard_Block_Outbound_DOT_853' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'TCP'; Port = 853; RemoteAddresses = @(); Program = '' } }
        'AdGuard_Block_Outbound_DOQ_853' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'UDP'; Port = 853; RemoteAddresses = @(); Program = '' } }
        'AdGuard_Block_Outbound_DOH_IPs_TCP' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'TCP'; Port = 443; RemoteAddresses = @($script:DohPublicIps); Program = '' } }
        'AdGuard_Block_Outbound_DOH_IPs_UDP' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'UDP'; Port = 443; RemoteAddresses = @($script:DohPublicIps); Program = '' } }
        'AdGuard_Block_Outbound_MDNS' { return [pscustomobject]@{ Action = 'Block'; Protocol = 'UDP'; Port = 5353; RemoteAddresses = @(); Program = '' } }
    }
    if ($Name -like 'AdGuard_Allow_Unbound_DNS_*') {
        $ubExe = Resolve-FailsafeUnboundExe
        if (-not $ubExe) { return $null }
        $proto = if ($Name -like '*_TCP') { 'TCP' } else { 'UDP' }
        return [pscustomobject]@{ Action = 'Allow'; Protocol = $proto; Port = 53; RemoteAddresses = @(); Program = $ubExe }
    }
    if ($Name -like 'AdGuard_Block_AdGuard_Direct_DNS_*') {
        $aghExe = Join-Path $AdGuardDir 'AdGuardHome.exe'
        if (-not (Test-Path -LiteralPath $aghExe)) { return $null }
        $proto = if ($Name -like '*_TCP') { 'TCP' } else { 'UDP' }
        return [pscustomobject]@{ Action = 'Block'; Protocol = $proto; Port = 53; RemoteAddresses = @(); Program = $aghExe }
    }
    return $null
}

function Test-FortressRuleConfiguration {
    param($Rule, [string]$Name)
    if (-not $Rule) { return $false }
    $spec = Get-FortressRuleExpectedSpec -Name $Name
    if (-not $spec) { return $false }
    try {
        $ruleAction = [string]$Rule.Action
        $ruleDirection = [string]$Rule.Direction
        if (-not $ruleAction -or $ruleAction -ine $spec.Action) { return $false }
        if (-not $ruleDirection -or $ruleDirection -ine 'Outbound') { return $false }
        $portFilter = Get-NetFirewallPortFilter -AssociatedNetFirewallRule $Rule -ErrorAction Stop
        if (-not $portFilter) { return $false }
        if ([string]$portFilter.Protocol -ine $spec.Protocol) { return $false }
        $ports = @(ConvertTo-FortressRuleTokenList -Value $portFilter.RemotePort)
        if ($ports -notcontains ([string]$spec.Port)) { return $false }
        if (@($spec.RemoteAddresses).Count -gt 0) {
            $addrFilter = Get-NetFirewallAddressFilter -AssociatedNetFirewallRule $Rule -ErrorAction Stop
            if (-not $addrFilter) { return $false }
            $actualAddresses = @(ConvertTo-FortressRuleTokenList -Value $addrFilter.RemoteAddress)
            foreach ($expectedAddress in @($spec.RemoteAddresses)) {
                $normAddress = ([string]$expectedAddress).Trim().ToLowerInvariant()
                if ($actualAddresses -notcontains $normAddress) { return $false }
            }
        }
        if ($spec.Program) {
            $appFilter = Get-NetFirewallApplicationFilter -AssociatedNetFirewallRule $Rule -ErrorAction Stop
            if (-not $appFilter) { return $false }
            $expectedProgram = Normalize-FortressProgramPath -ProgramPath $spec.Program
            $actualProgram = Normalize-FortressProgramPath -ProgramPath ([string]$appFilter.Program)
            if (-not $expectedProgram -or $actualProgram -ne $expectedProgram) { return $false }
        }
        return $true
    } catch {
        return $false
    }
}

function Test-FortressRuleMatches {
    param($Rule, [string]$Name)
    if (-not $Rule) { return $false }
    if (-not (Test-FortressRuleIsEnabled -Rule $Rule)) { return $false }
    return [bool](Test-FortressRuleConfiguration -Rule $Rule -Name $Name)
}

function Get-FortressRulesState {
    try {
        $ctx = Get-FortressProfileContext
        $presentRequired = 0
        $missing = 0
        $disabled = 0
        $misconfigured = 0
        $conflicting = 0
        foreach ($name in $ctx.Required) {
            $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if (-not $rule) { $missing++; continue }
            $presentRequired++
            if (-not (Test-FortressRuleIsEnabled -Rule $rule)) { $disabled++; continue }
            if (-not (Test-FortressRuleConfiguration -Rule $rule -Name $name)) { $misconfigured++ }
        }
        foreach ($name in $ctx.MustBeDisabled) {
            $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if ($rule -and (Test-FortressRuleIsEnabled -Rule $rule)) { $conflicting++ }
        }
        if ($missing -eq 0 -and $disabled -eq 0 -and $misconfigured -eq 0 -and $conflicting -eq 0) { return 'on' }
        if ($presentRequired -eq 0) { return 'absent' }
        return 'partial'
    } catch {
        return 'error'
    }
}

function Set-FortressRules {
    param([bool]$Enabled)
    $ctx = Get-FortressProfileContext
    if ($DryRun) {
        Write-FailsafeLog ("DRY-RUN: reglas firewall ({0}) -> {1}" -f $ctx.Profile, $(if ($Enabled) { 'ON' } else { 'OFF' }))
        return $true
    }
    if ($Enabled) {
        if (Get-Command Sync-FortressProfileFirewall -ErrorAction SilentlyContinue) {
            try { Sync-FortressProfileFirewall -ProfileName $ctx.Profile -TargetDir $AdGuardDir } catch {
                Write-FailsafeLog ("ERROR sincronizando reglas del perfil {0}: {1}" -f $ctx.Profile, $_.Exception.Message)
            }
        }
        foreach ($name in $ctx.Required) {
            $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            $configOk = ($rule -and (Test-FortressRuleConfiguration -Rule $rule -Name $name))
            if (-not $configOk) {
                if ($rule) {
                    Write-FailsafeLog ("Regla {0} con configuracion incorrecta: eliminada y recreada." -f $name)
                    try { Remove-NetFirewallRule -Name $name -ErrorAction SilentlyContinue | Out-Null } catch {
                        Write-FailsafeLog ("ERROR eliminando regla {0}: {1}" -f $name, $_.Exception.Message)
                    }
                    $rule = $null
                }
                $created = $false
                try { $created = [bool](New-FortressRuleByName -Name $name) } catch {
                    Write-FailsafeLog ("ERROR creando regla {0}: {1}" -f $name, $_.Exception.Message)
                }
                if ($created) { Write-FailsafeLog ("Regla {0} ausente o invalida: recreada." -f $name) }
                $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
                $configOk = ($rule -and (Test-FortressRuleConfiguration -Rule $rule -Name $name))
            }
            if ($rule -and $configOk -and (-not (Test-FortressRuleIsEnabled -Rule $rule))) {
                try { Enable-NetFirewallRule -Name $name -ErrorAction SilentlyContinue } catch {
                    Write-FailsafeLog ("ERROR habilitando regla {0}: {1}" -f $name, $_.Exception.Message)
                }
            }
        }
        foreach ($name in $ctx.MustBeDisabled) {
            $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
            if ($rule -and (Test-FortressRuleIsEnabled -Rule $rule)) {
                try { Disable-NetFirewallRule -Name $name -ErrorAction SilentlyContinue } catch {
                    Write-FailsafeLog ("ERROR deshabilitando regla conflictiva {0}: {1}" -f $name, $_.Exception.Message)
                }
            }
        }
        $state = Get-FortressRulesState
        if ($state -ne 'on') {
            Write-FailsafeLog ("ERROR reglas anti-fuga del perfil {0}: estado={1}" -f $ctx.Profile, $state)
            return $false
        }
        return $true
    }
    $allDisable = @($FortressRules) + @($script:PrivacyRules) | Select-Object -Unique
    foreach ($name in $allDisable) {
        $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
        if ($rule -and (Test-FortressRuleIsEnabled -Rule $rule)) {
            try { Disable-NetFirewallRule -Name $name -ErrorAction SilentlyContinue } catch {
                Write-FailsafeLog ("ERROR deshabilitando regla {0}: {1}" -f $name, $_.Exception.Message)
            }
        }
    }
    $remaining = @()
    foreach ($name in $allDisable) {
        $rule = Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue
        if ($rule -and (Test-FortressRuleIsEnabled -Rule $rule)) { $remaining += $name }
    }
    if ($remaining.Count -gt 0) {
        Write-FailsafeLog ("ERROR: quedan reglas activas tras desactivarlas: {0}" -f ($remaining -join ','))
        return $false
    }
    return $true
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

function Test-FortressDnsMatches {
    param([string[]]$Actual, [string[]]$Expected)
    $a = @($Actual | Where-Object { $_ -and ([string]$_).Trim().Length -gt 0 } | ForEach-Object { ([string]$_).Trim().ToLowerInvariant() })
    $e = @($Expected | Where-Object { $_ -and ([string]$_).Trim().Length -gt 0 } | ForEach-Object { ([string]$_).Trim().ToLowerInvariant() })
    if ($a.Count -ne $e.Count) { return $false }
    for ($i = 0; $i -lt $e.Count; $i++) {
        if ($a[$i] -ne $e[$i]) { return $false }
    }
    return $true
}

function Set-SystemDns {
    param([string[]]$ServersV4 = @(), [string[]]$ServersV6 = @(), [switch]$ForceFortress)
    $serversV4List = @($ServersV4 | Where-Object { $_ })
    $serversV6List = @($ServersV6 | Where-Object { $_ })
    $changed = 0
    $verified = @()
    $failed = @()
    $fortressMode = ($serversV4List -contains '127.0.0.1')
    $ipv6Disabled = $true
    try {
        if (Get-Command Get-FortressIpv6Status -ErrorAction SilentlyContinue) {
            $ipv6Info = Get-FortressIpv6Status -AdGuardDir $AdGuardDir -DnsPort 53
            $ipv6Disabled = -not ([bool]$ipv6Info.ShouldUseLoopback)
        }
    } catch { $ipv6Disabled = $true }
    $applyV6 = (-not $ipv6Disabled) -and ($serversV6List.Count -gt 0)
    $desired = @($serversV4List)
    if ($applyV6) { $desired += $serversV6List }
    $desiredText = ($desired -join ',')
    if ($DryRun) {
        foreach ($alias in Get-TargetAdapters -Aliases $script:RequestedInterfaces) {
            Write-FailsafeLog ("DRY-RUN: {0} DNS -> {1}" -f $alias, $(if ($desiredText) { $desiredText } else { 'automatico' }))
        }
        return [pscustomobject]@{ Changed = 0; Success = $false; Status = 'dry-run'; FailedAdapters = @(); VerifiedAdapters = @(); IPv6Disabled = $ipv6Disabled; DryRun = $true }
    }

    foreach ($alias in @(Get-TargetAdapters -Aliases $script:RequestedInterfaces)) {
        $currentV4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
        $currentV6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
        $isFortressV4 = (Test-FortressDnsMatches -Actual $currentV4 -Expected @('127.0.0.1'))
        $isFortressV6 = (Test-FortressDnsMatches -Actual $currentV6 -Expected @('::1'))

        if ($fortressMode) {
            $alreadyOk = $isFortressV4 -and ($ipv6Disabled -or $isFortressV6)
            if ($alreadyOk) {
                $verified += $alias
                continue
            }
            $hasForeign = (($currentV4.Count -gt 0 -and -not $isFortressV4) -or (-not $ipv6Disabled -and $currentV6.Count -gt 0 -and -not $isFortressV6))
            if ($hasForeign -and -not $ForceFortress) {
                Write-FailsafeLog ("ERROR {0}: DNS {1}/{2} ajeno a la fortaleza y ForceFortress no esta activo; no se verifica." -f $alias, ($currentV4 -join ','), ($currentV6 -join ','))
                $failed += $alias
                continue
            }
            try {
                Set-DnsClientServerAddress -InterfaceAlias $alias -ServerAddresses $desired -ErrorAction Stop
            } catch {
                Write-FailsafeLog ("ERROR {0}: no se pudo aplicar DNS {1}: {2}" -f $alias, $desiredText, $_.Exception.Message)
                $failed += $alias
                continue
            }
            $newV4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
            $newV6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
            $v4Ok = Test-FortressDnsMatches -Actual $newV4 -Expected $serversV4List
            $v6Ok = (-not $applyV6) -or (Test-FortressDnsMatches -Actual $newV6 -Expected $serversV6List)
            if ($v4Ok -and $v6Ok) {
                $changed++
                $verified += $alias
                Write-FailsafeLog ("{0}: DNS -> {1} verificado (IPv4={2}; IPv6={3})" -f $alias, $desiredText, ($newV4 -join ','), $(if ($ipv6Disabled) { 'deshabilitado' } else { ($newV6 -join ',') }))
            } else {
                Write-FailsafeLog ("ERROR {0}: verificacion DNS fallida tras aplicar {1} (leido IPv4={2}; IPv6={3})." -f $alias, $desiredText, ($newV4 -join ','), ($newV6 -join ','))
                $failed += $alias
            }
            continue
        }

        # Emergencia (solo con opt-in): cambia adaptadores que apuntaban a la fortaleza.
        if ((-not $isFortressV4) -and (-not $isFortressV6)) {
            if ($Trace) { Write-FailsafeLog ("{0}: DNS {1}/{2} ajeno a la fortaleza; no se toca" -f $alias, ($currentV4 -join ','), ($currentV6 -join ',')) }
            continue
        }
        try {
            if ($isFortressV6 -and (-not $ipv6Disabled)) {
                Set-DnsClientServerAddress -InterfaceAlias $alias -ResetServerAddresses -ErrorAction Stop
            }
            if ($serversV4List.Count -gt 0) {
                Set-DnsClientServerAddress -InterfaceAlias $alias -ServerAddresses $serversV4List -ErrorAction Stop
            }
        } catch {
            Write-FailsafeLog ("ERROR {0}: no se pudo aplicar DNS de emergencia ({1}): {2}" -f $alias, ($serversV4List -join ','), $_.Exception.Message)
            $failed += $alias
            continue
        }
        $newV4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
        $newV6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
        $v4Ok = Test-FortressDnsMatches -Actual $newV4 -Expected $serversV4List
        $v6Ok = (-not $isFortressV6) -or (-not (Test-FortressDnsMatches -Actual $newV6 -Expected @('::1')))
        if ($v4Ok -and $v6Ok) {
            $changed++
            $verified += $alias
            Write-FailsafeLog ("{0}: DNS -> {1} verificado (IPv6 automatico si era ::1)" -f $alias, $(if ($serversV4List.Count -gt 0) { ($serversV4List -join ',') } else { 'automatico' }))
        } else {
            Write-FailsafeLog ("ERROR {0}: verificacion DNS de emergencia fallida (leido IPv4={1}; IPv6={2})." -f $alias, ($newV4 -join ','), ($newV6 -join ','))
            $failed += $alias
        }
    }

    $targets = @(Get-TargetAdapters -Aliases $script:RequestedInterfaces)
    $status = 'failure'
    $success = $false
    if ($targets.Count -eq 0) {
        $status = 'failure'
        Write-FailsafeLog 'ERROR: no hay adaptadores de red destino para configurar DNS.'
    } elseif ($failed.Count -eq 0) {
        $status = 'success'
        $success = $true
    } elseif ($verified.Count -gt 0) {
        $status = 'partial'
    } else {
        $status = 'failure'
    }
    return [pscustomobject]@{
        Changed = $changed
        Success = $success
        Status = $status
        FailedAdapters = @($failed)
        VerifiedAdapters = @($verified)
        IPv6Disabled = $ipv6Disabled
        DryRun = $false
    }
}

function Reset-SystemDns {
    $ok = $true
    foreach ($alias in @(Get-TargetAdapters -Aliases $script:RequestedInterfaces)) {
        $currentV4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
        $currentV6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
        $isFortress = (Test-FortressDnsMatches -Actual $currentV4 -Expected @('127.0.0.1')) -or (Test-FortressDnsMatches -Actual $currentV6 -Expected @('::1'))
        if (-not $isFortress) { continue }
        if ($DryRun) { Write-FailsafeLog ("DRY-RUN: {0} DNS -> automatico" -f $alias); continue }
        try {
            Set-DnsClientServerAddress -InterfaceAlias $alias -ResetServerAddresses -ErrorAction Stop
            Write-FailsafeLog ("{0}: DNS devuelto a automatico" -f $alias)
        } catch {
            Write-FailsafeLog ("ERROR {0}: no se pudo devolver DNS a automatico: {1}" -f $alias, $_.Exception.Message)
            $ok = $false
        }
    }
    return $ok
}

function Invoke-FortressModeRestore {
    param([string]$Context = 'fortress')
    if ($DryRun) {
        Write-FailsafeLog ("DRY-RUN: restauracion de modo fortaleza ({0})" -f $Context)
        return [pscustomobject]@{ Status = 'dry-run'; RulesOk = $false; DnsOk = $false; RulesState = 'dry-run'; DnsStatus = 'dry-run'; FailedAdapters = @() }
    }
    $rulesOk = $false
    try {
        $rulesOk = [bool](Set-FortressRules $true)
    } catch {
        Write-FailsafeLog ("ERROR aplicando reglas anti-fuga ({0}): {1}" -f $Context, $_.Exception.Message)
    }
    $rulesState = Get-FortressRulesState
    if ($rulesOk -and ($rulesState -ne 'on')) {
        $rulesOk = $false
    }
    $dnsResult = $null
    try {
        $dnsResult = Set-SystemDns -ServersV4 @('127.0.0.1') -ServersV6 @('::1') -ForceFortress
    } catch {
        Write-FailsafeLog ("ERROR aplicando DNS de fortaleza ({0}): {1}" -f $Context, $_.Exception.Message)
        $dnsResult = [pscustomobject]@{ Changed = 0; Success = $false; Status = 'failure'; FailedAdapters = @('error'); VerifiedAdapters = @(); DryRun = $false }
    }
    $dnsOk = [bool]($dnsResult -and $dnsResult.Success)
    $status = 'failure'
    if ($rulesOk -and $dnsOk) { $status = 'success' }
    elseif ($rulesOk -or $dnsOk) { $status = 'partial' }
    $changedCount = 0
    if ($dnsResult -and $dnsResult.PSObject.Properties['Changed']) { $changedCount = [int]$dnsResult.Changed }
    if ($changedCount -gt 0) { try { Clear-DnsClientCache } catch { $null = $_ } }
    Write-FailsafeLog ("RESTAURACION {0}: estado={1} reglas={2} dns={3} adaptadores_fallidos={4}" -f $Context.ToUpperInvariant(), $status, $rulesState, $dnsResult.Status, (@($dnsResult.FailedAdapters) -join ','))
    return [pscustomobject]@{
        Status = $status
        RulesOk = $rulesOk
        DnsOk = $dnsOk
        RulesState = $rulesState
        DnsStatus = $dnsResult.Status
        FailedAdapters = @($dnsResult.FailedAdapters)
    }
}

function Invoke-FailsafeRestoreReport {
    param([string]$Context)
    $result = Invoke-FortressModeRestore -Context $Context
    $alerts = @()
    $code = 0
    if ($result.Status -eq 'dry-run') {
        return [pscustomobject]@{ ExitCode = 0; Alerts = @(); Result = $result }
    }
    if ($result.Status -eq 'partial') { $code = 2 }
    elseif ($result.Status -eq 'failure') { $code = 1 }
    if ($code -ne 0) {
        $alertCode = if ($result.Status -eq 'partial') { 'FAILSAFE_RESTORE_PARTIAL' } else { 'FAILSAFE_RESTORE_FAILED' }
        $alerts += [pscustomobject]@{
            Code = $alertCode
            Level = 'CRITICAL'
            Message = ("Restauracion " + $result.Status + " (" + $Context + "): reglas=" + $result.RulesState + " dns=" + $result.DnsStatus + " adaptadores_fallidos=" + (@($result.FailedAdapters) -join ',') + ".")
        }
    }
    return [pscustomobject]@{ ExitCode = $code; Alerts = @($alerts); Result = $result }
}

function Invoke-FailsafeCycle {
    param($Probe = $null)
    $adguardUp = Test-AdGuard53
    $adguardResolves = $false
    $rulesState = 'error'
    $service = $null
    if ($Probe) {
        $adguardUp = [bool]$Probe.AdGuard53
        $adguardResolves = [bool]$Probe.AdGuardResolves
        $rulesState = [string]$Probe.RulesState
        $service = $Probe.Service
    } else {
        if ($adguardUp) { $adguardResolves = Test-AdGuardResolves -Attempts $ProbeAttempts -DelaySeconds $ProbeDelaySeconds }
        $rulesState = Get-FortressRulesState
        $service = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
    }

    if ($Trace) {
        Write-FailsafeLog ("traza: adguard_53={0} adguard_resuelve={1} reglas={2} servicio={3}" -f $adguardUp, $adguardResolves, $rulesState, $(if ($service) { $service.Status } else { 'ausente' }))
    }
    if ($adguardUp -and (-not $adguardResolves)) {
        Write-FailsafeLog 'AdGuard responde en 53 pero no resuelve nombres (puente/upstream caido).'
    }

    if ($adguardUp -and $adguardResolves) {
        if ($rulesState -ne 'on') {
            Write-FailsafeLog ("MODO FORTALEZA: AdGuard responde en 53 y las reglas estan {0}. Restaurando." -f $rulesState)
        }
        $rep = Invoke-FailsafeRestoreReport -Context 'adguard-ok'
        return [pscustomobject]@{ ExitCode = [int]$rep.ExitCode; Alerts = @($rep.Alerts) }
    }

    if (-not $Probe) {
        # Compatibilidad: sin -Probe el ciclo hace sus propias sondas (fixture/uso directo).
    # AdGuard no responde: intentar levantarlo antes de rendirse
    if ($service -and $service.Status -ne 'Running') {
        Write-FailsafeLog ("AdGuard no responde en 53 pero el servicio esta {0}. Intentando iniciarlo." -f $service.Status)
        if (-not $DryRun) {
            $started = $false
            try {
                Start-Service -Name 'AdGuardHome' -ErrorAction Stop
                $started = $true
            } catch {
                Write-FailsafeLog ("ERROR iniciando AdGuardHome: {0}" -f $_.Exception.Message)
            }
            if ($started) {
                Start-Sleep -Seconds 5
                $portAfterStart = Test-AdGuard53
                $resolvesAfterStart = $false
                if ($portAfterStart) {
                    $resolvesAfterStart = [bool](Test-AdGuardResolves -Attempts 1 -DelaySeconds 0)
                }
                if ($portAfterStart -and $resolvesAfterStart) {
                    Write-FailsafeLog 'AdGuard arranco y resuelve DNS real; restaurando modo fortaleza.'
                    $rep = Invoke-FailsafeRestoreReport -Context 'adguard-restarted'
                    return [pscustomobject]@{ ExitCode = [int]$rep.ExitCode; Alerts = @($rep.Alerts) }
                }
                Write-FailsafeLog ("AdGuard arranco pero aun no resuelve DNS real (puerto53={0}); se aplica fail-closed." -f $portAfterStart)
            }
        }
    }

    if ($adguardUp -and $service -and $service.Status -eq 'Running') {
        $torSocksUp = Test-TcpPortOpen -HostName '127.0.0.1' -Port 9050
        if ($torSocksUp) {
            Write-FailsafeLog ("AdGuard sigue respondiendo en 53 y el servicio esta Running, pero la resolucion fallo tras {0} intento(s); Tor SOCKS 9050 abierto: posible circuito Tor lento. Se hace una ronda extra antes de la emergencia." -f $ProbeAttempts)
            $adguardResolves = [bool](Test-AdGuardResolves -Attempts 1 -DelaySeconds $ProbeDelaySeconds)
        } else {
            Write-FailsafeLog ("AdGuard responde en 53 pero no resuelve tras {0} intento(s) y Tor SOCKS 9050 no escucha: upstream/puente caido." -f $ProbeAttempts)
        }
    }
    }

    if ($adguardUp -and $adguardResolves) {
        Write-FailsafeLog 'La resolucion se recupero en la ronda extra; no se activa el modo emergencia.'
        $rep = Invoke-FailsafeRestoreReport -Context 'adguard-recovered'
        return [pscustomobject]@{ ExitCode = [int]$rep.ExitCode; Alerts = @($rep.Alerts) }
    }

    if (-not $script:FailOpenAllowed) {
        Write-FailsafeLog 'MODO FAIL-CLOSED: AdGuard no resuelve; se aplican y verifican DNS local (127.0.0.1/::1) y reglas anti-fuga. No se usa DNS publico.'
        $rep = Invoke-FailsafeRestoreReport -Context 'fail-closed'
        $alerts = @()
        if (-not $DryRun) {
            $alerts += [pscustomobject]@{
                Code = 'FAILSAFE_FAILCLOSED'
                Level = 'CRITICAL'
                Message = ('AdGuard no resuelve; FAIL-CLOSED activo con restauracion=' + $rep.Result.Status + ' (reglas=' + $rep.Result.RulesState + ', dns=' + $rep.Result.DnsStatus + '). Sin fallback a DNS publico.')
            }
            $alerts += @($rep.Alerts)
        }
        return [pscustomobject]@{ ExitCode = [int]$rep.ExitCode; Alerts = @($alerts) }
    }

    Write-FailsafeLog 'MODO EMERGENCIA (opt-in): AdGuard no resuelve; DNS publico y reglas anti-fuga desactivadas'
    if ($DryRun) {
        [void](Set-FortressRules $false)
        [void](Set-SystemDns -ServersV4 $FallbackServers -ServersV6 @())
        return [pscustomobject]@{ ExitCode = 0; Alerts = @() }
    }
    $rulesOff = $false
    try { $rulesOff = [bool](Set-FortressRules $false) } catch {
        Write-FailsafeLog ("ERROR desactivando reglas en emergencia: {0}" -f $_.Exception.Message)
    }
    $dnsResult = $null
    try { $dnsResult = Set-SystemDns -ServersV4 $FallbackServers -ServersV6 @() } catch {
        Write-FailsafeLog ("ERROR aplicando DNS de emergencia: {0}" -f $_.Exception.Message)
        $dnsResult = [pscustomobject]@{ Changed = 0; Success = $false; Status = 'failure'; FailedAdapters = @('error'); VerifiedAdapters = @(); DryRun = $false }
    }
    $dnsOk = [bool]($dnsResult -and $dnsResult.Success)
    $status = 'failure'
    if ($rulesOff -and $dnsOk) { $status = 'success' }
    elseif ($rulesOff -or $dnsOk) { $status = 'partial' }
    $emergencyChanged = 0
    if ($dnsResult -and $dnsResult.PSObject.Properties['Changed']) { $emergencyChanged = [int]$dnsResult.Changed }
    if ($emergencyChanged -gt 0) { try { Clear-DnsClientCache } catch { $null = $_ } }
    Write-FailsafeLog ("MODO EMERGENCIA activo (DNS {0}); estado={1} reglas={2} dns={3}" -f ($FallbackServers -join ','), $status, $rulesOff, $dnsResult.Status)
    $alerts = @()
    $alerts += [pscustomobject]@{
        Code = 'FAILSAFE_EMERGENCY'
        Level = 'ERROR'
        Message = ('AdGuard no resuelve; modo emergencia opt-in activo (DNS publico, reglas anti-fuga desactivadas); estado=' + $status + ' dns=' + $dnsResult.Status + '.')
    }
    $exitCode = 0
    if ($status -eq 'partial') {
        $exitCode = 2
        $alerts += [pscustomobject]@{ Code = 'FAILSAFE_RESTORE_PARTIAL'; Level = 'CRITICAL'; Message = ('Emergencia parcial: reglas_off=' + $rulesOff + ' dns=' + $dnsResult.Status + ' adaptadores_fallidos=' + (@($dnsResult.FailedAdapters) -join ',') + '.') }
    } elseif ($status -eq 'failure') {
        $exitCode = 1
        $alerts += [pscustomobject]@{ Code = 'FAILSAFE_RESTORE_FAILED'; Level = 'CRITICAL'; Message = ('Emergencia fallida: reglas_off=' + $rulesOff + ' dns=' + $dnsResult.Status + ' adaptadores_fallidos=' + (@($dnsResult.FailedAdapters) -join ',') + '.') }
    }
    return [pscustomobject]@{ ExitCode = $exitCode; Alerts = @($alerts) }
}

function Get-FailsafeBootstrapState {
    $result = [pscustomobject]@{ Reachable = $false; Progress = $null; Summary = ''; Active = $false }
    try {
        if (Get-Command Get-FortressTorBootstrapStatus -ErrorAction SilentlyContinue) {
            $b = Get-FortressTorBootstrapStatus -AdGuardDir $AdGuardDir -TimeoutMs 1500
            if ($b -and $b.Reachable) {
                $result.Reachable = $true
                $result.Progress = $b.Progress
                $result.Summary = [string]$b.Summary
                if ($null -ne $b.Progress -and $b.Progress -gt 0 -and $b.Progress -lt 100) { $result.Active = $true }
            }
        }
    } catch { }
    return $result
}

function Test-FailsafeDnsConform {
    $v6Disabled = $true
    try {
        if (Get-Command Get-FortressIpv6Status -ErrorAction SilentlyContinue) {
            $ipv6Info = Get-FortressIpv6Status -AdGuardDir $AdGuardDir -DnsPort 53
            $v6Disabled = -not ([bool]$ipv6Info.ShouldUseLoopback)
        }
    } catch { $v6Disabled = $true }
    $allOk = $true
    foreach ($alias in @(Get-TargetAdapters -Aliases $script:RequestedInterfaces)) {
        $v4 = @(Get-CurrentDns -Alias $alias -Family 'IPv4')
        $v6 = @(Get-CurrentDns -Alias $alias -Family 'IPv6')
        $isFortressV4 = Test-FortressDnsMatches -Actual $v4 -Expected @('127.0.0.1')
        $isFortressV6 = Test-FortressDnsMatches -Actual $v6 -Expected @('::1')
        if (-not ($isFortressV4 -and ($v6Disabled -or $isFortressV6))) { $allOk = $false }
    }
    return [pscustomobject]@{ Conform = $allOk; IPv6Disabled = $v6Disabled }
}

function Invoke-FailsafeMain {
    $failsafeMutex = if (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue) {
        New-FortressSharedMutex -Name 'Global\FortressFailsafe'
    } else {
        New-Object System.Threading.Mutex($false, 'Global\FortressFailsafe')
    }
    $failsafeMutexAcquired = $false
    $stateLockHeld = $false
    $pendingAlerts = @()
    $exitCode = 0
    $skip = $false
    try {
        try {
            $failsafeMutexAcquired = $failsafeMutex.WaitOne(0)
        } catch [System.Threading.AbandonedMutexException] {
            $failsafeMutexAcquired = $true
        } catch {
            $failsafeMutexAcquired = $false
        }
        if (-not $failsafeMutexAcquired -and -not $Restore -and -not $DryRun) {
            $skip = $true
        }
        if ((-not $skip) -and $Restore) {
            # Desinstalacion: mutacion completa bajo el cerrojo global.
            if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
                $stateLockHeld = Enter-FortressStateLock -TimeoutMs 15000
                if (-not $stateLockHeld) {
                    Write-FailsafeLog 'Otro proceso mantiene el bloqueo de estado; no se declara exito (B2).'
                    if (-not $DryRun) {
                        $exitCode = 2
                        $pendingAlerts += [pscustomobject]@{ Code = 'FAILSAFE_STATE_LOCK_BUSY'; Level = 'CRITICAL'; Message = 'Failsafe no pudo adquirir Global\\FortressStateLock; ciclo omitido sin declarar exito.' }
                    }
                    $skip = $true
                }
            }
            if (-not $skip) {
                try {
                    Write-FailsafeLog 'MODO DESINSTALACION: devolviendo adaptadores a DNS automatico'
                    $resetOk = $true
                    try { $resetOk = [bool](Reset-SystemDns) } catch {
                        $resetOk = $false
                        Write-FailsafeLog ("ERROR restaurando DNS automatico: {0}" -f $_.Exception.Message)
                    }
                    $rulesOff = $false
                    try { $rulesOff = [bool](Set-FortressRules $false) } catch {
                        Write-FailsafeLog ("ERROR desactivando reglas: {0}" -f $_.Exception.Message)
                    }
                    if (-not $DryRun) { try { Clear-DnsClientCache } catch { $null = $_ } }
                    if ($resetOk -and $rulesOff) {
                        $exitCode = 0
                        Write-FailsafeLog 'Desinstalacion completada'
                    } else {
                        $exitCode = 1
                        Write-FailsafeLog ("ERROR desinstalacion parcial: reset_ok={0} reglas_off={1}" -f $resetOk, $rulesOff)
                    }
                } finally {
                    Exit-FortressStateLock
                    $stateLockHeld = $false
                }
            }
        }
        if ((-not $skip) -and (-not $Restore)) {
            # FASE 1: sondas (53, resolucion real, servicio, reglas y bootstrap Tor) FUERA del cerrojo.
            $bootstrap = Get-FailsafeBootstrapState
            $adguardUp = Test-AdGuard53
            $adguardResolves = $false
            if ($adguardUp) { $adguardResolves = [bool](Test-AdGuardResolves -Attempts $ProbeAttempts -DelaySeconds $ProbeDelaySeconds) }
            $service = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
            if ($adguardUp -and (-not $adguardResolves) -and $service -and $service.Status -eq 'Running' -and (-not $bootstrap.Active)) {
                $torSocksUp = Test-TcpPortOpen -HostName '127.0.0.1' -Port 9050
                if ($torSocksUp) {
                    Write-FailsafeLog ("AdGuard sigue respondiendo en 53 y el servicio esta Running, pero la resolucion fallo tras {0} intento(s); Tor SOCKS 9050 abierto: posible circuito Tor lento. Se hace una ronda extra antes de la emergencia." -f $ProbeAttempts)
                    $adguardResolves = [bool](Test-AdGuardResolves -Attempts 1 -DelaySeconds $ProbeDelaySeconds)
                } else {
                    Write-FailsafeLog ("AdGuard responde en 53 pero no resuelve tras {0} intento(s) y Tor SOCKS 9050 no escucha: upstream/puente caido." -f $ProbeAttempts)
                }
            }
            $probe = [pscustomobject]@{
                AdGuard53 = [bool]$adguardUp
                AdGuardResolves = [bool]$adguardResolves
                Service = $service
                RulesState = (Get-FortressRulesState)
                BootstrapActive = [bool]$bootstrap.Active
                BootstrapProgress = $bootstrap.Progress
            }

            # FASE 2: bootstrap Tor + fail-closed. Si DNS y reglas ya son conformes: silencio y sin tocar nada.
            if ($bootstrap.Active -and (-not $script:FailOpenAllowed)) {
                $conform = $false
                try { $conform = [bool](Test-FailsafeDnsConform).Conform } catch { $conform = $false }
                if ($conform -and $probe.RulesState -eq 'on') {
                    if ($Trace) { Write-FailsafeLog ("bootstrap Tor en curso (" + $bootstrap.Progress + "%) y fail-closed conforme: sin cambios.") }
                    $skip = $true
                } else {
                    Write-FailsafeLog ("bootstrap Tor en curso (" + $bootstrap.Progress + "%), fail-closed no conforme: restaurando DNS/reglas.")
                }
            }

            # FASE 3: AdGuard parado -> arranque con cerrojo corto; espera y sonda fuera.
            if ((-not $skip) -and (-not $adguardUp) -and $service -and $service.Status -ne 'Running' -and (-not $bootstrap.Active)) {
                Write-FailsafeLog ("AdGuard no responde en 53 pero el servicio esta {0}. Intentando iniciarlo." -f $service.Status)
                $started = $false
                if (-not $DryRun) {
                    if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) { $stateLockHeld = Enter-FortressStateLock -TimeoutMs 15000 } else { $stateLockHeld = $true }
                    if (-not $stateLockHeld) {
                        Write-FailsafeLog 'Otro proceso mantiene el bloqueo de estado; no se declara exito (B2).'
                        $exitCode = 2
                        $pendingAlerts += [pscustomobject]@{ Code = 'FAILSAFE_STATE_LOCK_BUSY'; Level = 'CRITICAL'; Message = 'Failsafe no pudo adquirir Global\\FortressStateLock; ciclo omitido sin declarar exito.' }
                        $skip = $true
                    } else {
                        try {
                            try { Start-Service -Name 'AdGuardHome' -ErrorAction Stop; $started = $true } catch { Write-FailsafeLog ("ERROR iniciando AdGuardHome: {0}" -f $_.Exception.Message) }
                        } finally {
                            if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
                            $stateLockHeld = $false
                        }
                    }
                }
                if ($started) {
                    Start-Sleep -Seconds 5
                    $portAfterStart = Test-AdGuard53
                    $resolvesAfterStart = $false
                    if ($portAfterStart) { $resolvesAfterStart = [bool](Test-AdGuardResolves -Attempts 1 -DelaySeconds 0) }
                    if ($portAfterStart -and $resolvesAfterStart) {
                        Write-FailsafeLog 'AdGuard arranco y resuelve DNS real; restaurando modo fortaleza.'
                        $lockOk = if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) { Enter-FortressStateLock -TimeoutMs 15000 } else { $true }
                        if (-not $lockOk) {
                            Write-FailsafeLog 'Otro proceso mantiene el bloqueo de estado; no se declara exito (B2).'
                            $exitCode = 2
                            $pendingAlerts += [pscustomobject]@{ Code = 'FAILSAFE_STATE_LOCK_BUSY'; Level = 'CRITICAL'; Message = 'Failsafe no pudo adquirir Global\\FortressStateLock; ciclo omitido sin declarar exito.' }
                        } else {
                            try {
                                $rep = Invoke-FailsafeRestoreReport -Context 'adguard-restarted'
                                $exitCode = [int]$rep.ExitCode
                                $pendingAlerts = @($rep.Alerts)
                            } finally {
                                if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
                            }
                        }
                        $skip = $true
                    } else {
                        Write-FailsafeLog ("AdGuard arranco pero aun no resuelve DNS real (puerto53={0}); se aplica fail-closed." -f $portAfterStart)
                        $probe.AdGuard53 = [bool]$portAfterStart
                        $probe.AdGuardResolves = [bool]$resolvesAfterStart
                        $probe.Service = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
                        $probe.RulesState = Get-FortressRulesState
                    }
                }
            }

            # FASE 4: mutacion bajo Global\\FortressStateLock (sin sondas DNS ni esperas dentro).
            if (-not $skip) {
                if (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue) {
                    $stateLockHeld = Enter-FortressStateLock -TimeoutMs 15000
                    if (-not $stateLockHeld) {
                        Write-FailsafeLog 'Otro proceso mantiene el bloqueo de estado; no se declara exito (B2).'
                        if (-not $DryRun) {
                            $exitCode = 2
                            $pendingAlerts += [pscustomobject]@{
                                Code = 'FAILSAFE_STATE_LOCK_BUSY'
                                Level = 'CRITICAL'
                                Message = 'Failsafe no pudo adquirir Global\\FortressStateLock; ciclo omitido sin declarar exito.'
                            }
                        }
                        $skip = $true
                    }
                }
                if (-not $skip) {
                    try {
                        $cycleResult = Invoke-FailsafeCycle -Probe $probe
                        $exitCode = [int]$cycleResult.ExitCode
                        $pendingAlerts = @($cycleResult.Alerts)
                    } finally {
                        if ($stateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
                        $stateLockHeld = $false
                    }
                }
            }
        }
    } finally {
        if ($stateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
        if ($failsafeMutexAcquired) { try { $failsafeMutex.ReleaseMutex() } catch { $null = $_ } }
        try { $failsafeMutex.Dispose() } catch { $null = $_ }
    }
    # Las alertas salen por Tor DESPUES de liberar el cerrojo de estado.
    if ((-not $DryRun) -and ($pendingAlerts.Count -gt 0) -and (Get-Command Send-FortressAlert -ErrorAction SilentlyContinue)) {
        foreach ($alert in $pendingAlerts) {
            try {
                [void](Send-FortressAlert -Code $alert.Code -Level $alert.Level -Message $alert.Message -AdGuardDir $AdGuardDir)
            } catch { $null = $_ }
        }
    }
    return $exitCode
}

if ($MyInvocation.InvocationName -ne '.') {
    $failsafeExitCode = Invoke-FailsafeMain
    exit $failsafeExitCode
}
