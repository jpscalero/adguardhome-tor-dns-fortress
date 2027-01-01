#Requires -Version 5.1
<#
.SYNOPSIS
    Rotacion de upstreams DNS verificada: prueba respuesta y DNSSEC antes de cambiar.

.DESCRIPTION
    Cambiar de resolutor a ciegas deja el equipo sin DNS. Este script prueba cada
    candidato con una consulta real que pide DNSSEC (bit DO) y exige:

      - respuesta con codigo 0 y al menos un registro A,
      - bit AD (Authentic Data) cuando el candidato valida DNSSEC.

    Candidatos por defecto, todos en loopback y sin resolver de terceros directo:

      127.0.0.1:5336   puente DoH/Tor (Quad9 por Tor)      DNSSEC requerido
      127.0.0.1:5350   Tor DNSPort (salida Tor, sin AD)     DNSSEC no exigible
      127.0.0.1:5335   Unbound recursivo (valida desde raiz) DNSSEC requerido

    Con -Rotate pasa al siguiente candidato sano. Si el elegido falla la
    verificacion previa o la comprobacion posterior por 127.0.0.1:53, restaura
    el YAML anterior: nunca se queda sin resolutor.

    La rotacion programada es opt-in: la tarea diaria solo actua si
    UPSTREAM_ROTATION=1 en config\.env. Sin -Rotate el script solo verifica.

.PARAMETER TargetDir
    Carpeta de la fortaleza. Por defecto FORTRESS_DIR o C:\AdGuardHome.

.PARAMETER Candidates
    Lista de host:puerto candidatos. Por defecto los tres de loopback.

.PARAMETER Rotate
    Pasa al siguiente candidato sano y reescribe el bloque FORTRESS-UPSTREAM.

.PARAMETER Force
    Ignora el interruptor UPSTREAM_ROTATION de config\.env.

.PARAMETER Restart
    Reinicia AdGuard Home tras escribir el YAML (necesario para aplicarlo).

.PARAMETER DryRun
    Prueba los candidatos y muestra el bloque resultante sin escribir.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -Rotate -Restart

.NOTES
    Codigo ASCII puro a proposito: Windows PowerShell 5.1 falla al parsear
    segun que caracteres no ASCII en scripts sin BOM.
#>

[CmdletBinding()]
param(
    [string]$TargetDir = '',
    [string[]]$Candidates = @('127.0.0.1:5336', '127.0.0.1:5350', '127.0.0.1:5335'),
    [switch]$Rotate,
    [switch]$Force,
    [switch]$Restart,
    [switch]$DryRun
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$ErrorActionPreference = 'Stop'

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

$configPath = Join-Path $TargetDir 'AdGuardHome.yaml'
$envPath = Join-Path $TargetDir 'config\.env'
$statePath = Join-Path $TargetDir 'data\upstream-rotation.state.json'

function Write-Step {
    param([string]$Message)
    Write-Host ('[*] ' + $Message) -ForegroundColor Yellow
}

function Write-Ok {
    param([string]$Message)
    Write-Host ('  -> ' + $Message) -ForegroundColor Green
}

function Skip-DnsName {
    param([byte[]]$Data, [int]$Offset)
    $pos = $Offset
    while ($true) {
        if ($pos -ge $Data.Length) { throw 'Nombre DNS truncado.' }
        $len = [int]$Data[$pos]
        if ($len -eq 0) { return ($pos + 1) }
        if (($len -band 0xC0) -eq 0xC0) { return ($pos + 2) }
        $pos += 1 + $len
    }
}

function Resolve-FortressDnsDnssec {
    param(
        [string]$Name = 'cloudflare.com',
        [string]$Server = '127.0.0.1',
        [int]$Port = 5336,
        [int]$TimeoutMs = 6000
    )
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $udp = $null
    try {
        $id = Get-Random -Minimum 1 -Maximum 65535
        $q = New-Object System.Collections.Generic.List[byte]
        $q.Add([byte](($id -shr 8) -band 0xff))
        $q.Add([byte]($id -band 0xff))
        $q.Add(0x01); $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x01)
        $q.Add(0x00); $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x01)
        foreach ($label in $Name.TrimEnd('.').Split('.')) {
            $bytes = [System.Text.Encoding]::ASCII.GetBytes($label)
            $q.Add([byte]$bytes.Length)
            foreach ($b in $bytes) { $q.Add($b) }
        }
        $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x01)
        $q.Add(0x00); $q.Add(0x01)
        # EDNS0 OPT: root, type 41, class 4096 (1232 bytes), TTL con DO.
        $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x29)
        $q.Add(0x10); $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x00); $q.Add(0x80); $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x00)
        $query = $q.ToArray()

        $udp = New-Object System.Net.Sockets.UdpClient
        $udp.Client.ReceiveTimeout = $TimeoutMs
        $udp.Connect($Server, $Port)
        [void]$udp.Send($query, $query.Length)
        $remote = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
        $r = $udp.Receive([ref]$remote)

        if (-not $r -or $r.Length -lt 12) { throw 'Respuesta demasiado corta.' }
        $flags = ([int]$r[2] * 256) + [int]$r[3]
        $rcode = $flags -band 15
        $adBit = (($flags -band 0x0020) -ne 0)
        $qd = ([int]$r[4] * 256) + [int]$r[5]
        $an = ([int]$r[6] * 256) + [int]$r[7]

        $pos = 12
        for ($i = 0; $i -lt $qd; $i++) {
            $pos = Skip-DnsName -Data $r -Offset $pos
            $pos += 4
        }
        $hasA = $false
        $hasRrsig = $false
        for ($i = 0; $i -lt $an; $i++) {
            $pos = Skip-DnsName -Data $r -Offset $pos
            if (($pos + 10) -gt $r.Length) { throw 'Registro DNS truncado.' }
            $type = ([int]$r[$pos] * 256) + [int]$r[$pos + 1]
            $rdlen = ([int]$r[$pos + 8] * 256) + [int]$r[$pos + 9]
            if ($type -eq 1) { $hasA = $true }
            if ($type -eq 46) { $hasRrsig = $true }
            $pos += 10 + $rdlen
        }

        $sw.Stop()
        return [pscustomobject]@{
            Success = ($rcode -eq 0 -and $hasA)
            RCode = $rcode
            AdBit = $adBit
            HasRrsig = $hasRrsig
            Answers = $an
            ElapsedMs = $sw.ElapsedMilliseconds
            Error = $null
        }
    } catch {
        $sw.Stop()
        return [pscustomobject]@{
            Success = $false
            RCode = $null
            AdBit = $false
            HasRrsig = $false
            Answers = 0
            ElapsedMs = $sw.ElapsedMilliseconds
            Error = $_.Exception.Message
        }
    } finally {
        if ($udp) { try { $udp.Close() } catch { } }
    }
}

function Get-CandidateLabel {
    param([string]$Address)
    switch -Regex ($Address) {
        ':5336$' { return 'puente DoH/Tor' }
        ':5350$' { return 'Tor DNSPort' }
        ':5335$' { return 'Unbound recursivo' }
        default { return 'upstream' }
    }
}

function Test-UpstreamCandidate {
    param([string]$Address, [int]$TimeoutMs = 6000)
    $port = 0
    $server = '127.0.0.1'
    $parts = $Address.Split(':')
    if ($parts.Count -eq 2) {
        $server = $parts[0]
        [void][int]::TryParse($parts[1], [ref]$port)
    }
    $requireDnssec = ($port -ne 5350)
    $probe = Resolve-FortressDnsDnssec -Name 'cloudflare.com' -Server $server -Port $port -TimeoutMs $TimeoutMs
    $dnssecOk = (-not $requireDnssec) -or $probe.AdBit
    return [pscustomobject]@{
        Address = $Address
        Label = (Get-CandidateLabel -Address $Address)
        Reachable = [bool]$probe.Success
        DnssecRequired = $requireDnssec
        DnssecOk = [bool]$dnssecOk
        AdBit = [bool]$probe.AdBit
        HasRrsig = [bool]$probe.HasRrsig
        RCode = $probe.RCode
        ElapsedMs = $probe.ElapsedMs
        Healthy = [bool]($probe.Success -and $dnssecOk)
        Error = $probe.Error
    }
}

function Get-ActiveUpstream {
    param([string]$Text)
    $match = [regex]::Match($Text, '(?s)# >>> FORTRESS-UPSTREAM >>>.*?# <<< FORTRESS-UPSTREAM <<<')
    $scope = $Text
    if ($match.Success) { $scope = $match.Value }

    $inList = $false
    foreach ($line in ($scope -split "`r?`n")) {
        if ($line -match '^\s*upstream_dns:\s*$') { $inList = $true; continue }
        if ($inList) {
            if ($line -match '^\s{2,}-\s*(.+?)\s*$') {
                $value = $matches[1].Trim().Trim("'").Trim('"')
                if ($value -notmatch '^\[/') { return $value }
                continue
            }
            if ($line -match '^\s{2}[A-Za-z_]+:') { break }
        }
    }
    return ''
}

# Reescribe una lista del bloque dns: en una sola pasada sin duplicar secciones.
function Set-DnsListKey {
    param([string]$Text, [string]$Key, [string[]]$Values)
    $lines = [regex]::Split($Text, '\r?\n')

    $dnsIndex = -1
    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($lines[$i] -match '^dns:\s*$') { $dnsIndex = $i; break }
    }
    if ($dnsIndex -lt 0) { throw 'No se encontro la seccion dns: en AdGuardHome.yaml.' }

    $dnsEnd = $lines.Length
    for ($i = $dnsIndex + 1; $i -lt $lines.Length; $i++) {
        if ($lines[$i] -match '^\S') { $dnsEnd = $i; break }
    }

    $out = [System.Collections.Generic.List[string]]::new()
    $written = $false
    $skipValues = $false
    $keyPattern = '^  ' + [regex]::Escape($Key) + ':\s*(\[\])?\s*$'

    for ($i = 0; $i -lt $lines.Length; $i++) {
        if ($i -eq $dnsEnd -and -not $written) {
            $out.Add('  ' + $Key + ':')
            foreach ($value in $Values) { $out.Add('    - ' + $value) }
            $written = $true
        }

        $line = $lines[$i]
        if ($i -gt $dnsIndex -and $i -lt $dnsEnd) {
            if ($skipValues) {
                if ($line -match '^\s{4,}-\s') { continue }
                $skipValues = $false
            }
            if ($line -match $keyPattern) {
                $out.Add('  ' + $Key + ':')
                foreach ($value in $Values) { $out.Add('    - ' + $value) }
                $skipValues = $true
                $written = $true
                continue
            }
        }

        $out.Add($line)
    }

    if (-not $written) {
        $out.Add('  ' + $Key + ':')
        foreach ($value in $Values) { $out.Add('    - ' + $value) }
    }
    return ($out -join "`r`n")
}

function Assert-RotatedYamlInvariants {
    param(
        [string]$OriginalText,
        [string]$UpdatedText,
        [string]$ExpectedAddress
    )
    $origLines = [regex]::Split($OriginalText, '\r?\n')
    $updLines = [regex]::Split($UpdatedText, '\r?\n')

    $dnsHeaders = @($updLines | Where-Object { $_ -match '^dns:\s*$' }).Count
    if ($dnsHeaders -ne 1) {
        throw ('Invariante YAML roto: se esperaban 1 bloque dns:, encontrados ' + $dnsHeaders + '.')
    }
    $upstreamHeaders = @($updLines | Where-Object { $_ -match '^  upstream_dns:\s*$' }).Count
    if ($upstreamHeaders -ne 1) {
        throw ('Invariante YAML roto: se esperaba 1 clave upstream_dns:, encontradas ' + $upstreamHeaders + '.')
    }
    $bootstrapHeaders = @($updLines | Where-Object { $_ -match '^  bootstrap_dns:\s*$' }).Count
    if ($bootstrapHeaders -ne 1) {
        throw ('Invariante YAML roto: se esperaba 1 clave bootstrap_dns:, encontradas ' + $bootstrapHeaders + '.')
    }
    if ($updLines.Length -gt ($origLines.Length + 6)) {
        throw ('Invariante YAML roto: el archivo crecio de ' + $origLines.Length + ' a ' + $updLines.Length + ' lineas.')
    }

    # Verifica que upstream_dns tenga exactamente 2 entradas (candidato + .onion)
    $inUpstream = $false
    $upstreamEntries = New-Object System.Collections.Generic.List[string]
    foreach ($line in $updLines) {
        if ($line -match '^  upstream_dns:\s*$') { $inUpstream = $true; continue }
        if ($inUpstream) {
            if ($line -match '^\s{4,}-\s*(.+?)\s*$') {
                $val = $Matches[1].Trim().Trim("'").Trim('"')
                $upstreamEntries.Add($val)
                continue
            }
            if ($line -match '^\s{4,}#') { continue }
            break
        }
    }
    if ($upstreamEntries.Count -ne 2 -or $upstreamEntries[0] -ne $ExpectedAddress) {
        throw ('Invariante YAML roto: upstream_dns inesperado (' + ($upstreamEntries -join ', ') + ').')
    }
}

function Set-ActiveUpstream {
    param([string]$Text, [string]$Address)
    $match = [regex]::Match($Text, '(?s)# >>> FORTRESS-UPSTREAM >>>.*?# <<< FORTRESS-UPSTREAM <<<')
    if (-not $match.Success) {
        # Instalacion anterior sin marcadores: se reescriben las listas dns.
        $values = @($Address, "'[/onion/]127.0.0.1:5350'")
        $legacy = Set-DnsListKey -Text $Text -Key 'upstream_dns' -Values $values
        $legacy = Set-DnsListKey -Text $legacy -Key 'bootstrap_dns' -Values @($Address)
        return $legacy
    }

    $mode = ''
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($match.Value -split "`r?`n")) {
        if ($line -match '^\s*upstream_dns:\s*$') {
            $mode = 'upstream'
            $out.Add($line)
            $out.Add('    - ' + $Address)
            $out.Add("    - '[/onion/]127.0.0.1:5350'")
            continue
        }
        if ($line -match '^\s*bootstrap_dns:\s*$') {
            $mode = 'bootstrap'
            $out.Add($line)
            $out.Add('    - ' + $Address)
            continue
        }
        if ($mode -and $line -match '^\s{4,}-\s') { continue }
        if ($line -match '^\s{2}[A-Za-z_]+:') { $mode = '' }
        $out.Add($line)
    }
    $newBlock = ($out -join "`r`n")
    return $Text.Substring(0, $match.Index) + $newBlock + $Text.Substring($match.Index + $match.Length)
}

# ---------------------------------------------------------------------------
# Contexto: perfil, interruptor y YAML
# ---------------------------------------------------------------------------
if (-not (Test-Path $configPath)) {
    Write-Error ('No existe ' + $configPath + '. Ejecuta primero el instalador.')
    exit 4
}

$dnsProfile = 'tor'
$rotationEnabled = $false
$candidatesProvided = $PSBoundParameters.ContainsKey('Candidates')
if (Test-Path $envPath) {
    $envText = [System.IO.File]::ReadAllText($envPath)
    $profileMatch = [regex]::Match($envText, '(?m)^[ \t]*DNS_PROFILE[ \t]*=[ \t]*([A-Za-z0-9_-]+)')
    if ($profileMatch.Success) { $dnsProfile = $profileMatch.Groups[1].Value.ToLowerInvariant() }
    $rotationMatch = [regex]::Match($envText, '(?m)^[ \t]*UPSTREAM_ROTATION[ \t]*=[ \t]*([A-Za-z0-9_-]+)')
    if ($rotationMatch.Success) {
        $rotationEnabled = ($rotationMatch.Groups[1].Value -in @('1', 'true', 'yes'))
    }
    if (-not $candidatesProvided) {
        $candMatch = [regex]::Match($envText, '(?m)^[ \t]*UPSTREAM_CANDIDATES[ \t]*=[ \t]*([^\r\n]+)')
        if ($candMatch.Success) {
            $parsedCands = @($candMatch.Groups[1].Value.Trim().Trim('"').Trim("'") -split '[,\s]+' | Where-Object { $_ -and $_ -match ':\d+$' })
            if ($parsedCands.Count -gt 0) { $Candidates = $parsedCands }
        }
    }
}

if ($dnsProfile -eq 'privacy') {
    # El perfil privacy promete que ningun tercero ve el patron de consultas:
    # rotar al puente DoH/Tor lo romperia, asi que solo se verifica 5335.
    $Candidates = @($Candidates | Where-Object { $_ -match ':5335$' })
    if ($Candidates.Count -eq 0) { $Candidates = @('127.0.0.1:5335') }
}

$original = [System.IO.File]::ReadAllText($configPath)
$active = Get-ActiveUpstream -Text $original

Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host '   ROTACION DE UPSTREAMS DNS - FORTALEZA' -ForegroundColor Cyan
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host ('  Perfil .......... {0}' -f $dnsProfile)
Write-Host ('  Activo .......... {0}' -f $(if ($active) { $active } else { '(no detectado)' }))
Write-Host ('  Rotacion ........ {0}' -f $(if ($rotationEnabled) { 'activada (UPSTREAM_ROTATION=1)' } else { 'desactivada (opt-in)' }))
Write-Host ''

$results = @()
foreach ($candidate in $Candidates) {
    $probe = Test-UpstreamCandidate -Address $candidate
    $results += $probe
    $status = if ($probe.Healthy) { 'OK' } else { 'FALLO' }
    $color = if ($probe.Healthy) { 'Green' } else { 'Red' }
    $detail = if ($probe.Healthy) {
        'DNSSEC ' + $(if ($probe.DnssecRequired) { 'verificado (AD)' } else { 'no exigible (Tor)' }) + ', ' + $probe.ElapsedMs + ' ms'
    } else {
        $probe.Error
    }
    Write-Host ('  [{0}] {1,-22} {2,-18} {3}' -f $status, $probe.Address, $probe.Label, $detail) -ForegroundColor $color
}
Write-Host ''

$healthyList = @($results | Where-Object { $_.Healthy })
if ($healthyList.Count -eq 0) {
    Write-Warning 'Ningun candidato responde con DNSSEC valido; se conserva el upstream actual.'
    exit 2
}

if (-not $Rotate) {
    $currentProbe = $results | Where-Object { $_.Address -eq $active } | Select-Object -First 1
    if ($currentProbe -and -not $currentProbe.Healthy) {
        Write-Host 'El upstream activo no supera la verificacion; usa -Rotate para pasar a uno sano.' -ForegroundColor Yellow
        exit 2
    }
    Write-Host ('Upstream activo verificado: ' + $(if ($active) { $active } else { '(sin bloque)' })) -ForegroundColor Green
    if (-not $DryRun) {
        try {
            if (-not (Test-Path (Split-Path -Parent $statePath))) {
                New-Item -ItemType Directory -Path (Split-Path -Parent $statePath) -Force | Out-Null
            }
            $state = [ordered]@{
                updatedAt = [DateTime]::UtcNow.ToString('o')
                profile = $dnsProfile
                active = $active
                rotated = $false
                verified = $true
                candidates = @($results | ForEach-Object { [ordered]@{ address = $_.Address; healthy = $_.Healthy; dnssec = $_.AdBit; ms = $_.ElapsedMs } })
            }
            [System.IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
        } catch { Write-Warning ('No se pudo escribir upstream-rotation.state.json: ' + $_.Exception.Message) }
    }
    exit 0
}

if (-not $rotationEnabled -and -not $Force) {
    Write-Host 'Rotacion programada desactivada: define UPSTREAM_ROTATION=1 en config\.env o usa -Force.' -ForegroundColor Yellow
    exit 0
}

# Elegir el siguiente sano despues del activo.
$order = @($healthyList | ForEach-Object { $_.Address })
$next = $null
$activeIndex = [array]::IndexOf($order, $active)
if ($activeIndex -ge 0) {
    for ($i = 1; $i -le $order.Count; $i++) {
        $candidate = $order[($activeIndex + $i) % $order.Count]
        if ($candidate -ne $active) { $next = $candidate; break }
    }
} else {
    $next = $order[0]
}

if (-not $next -or $next -eq $active) {
    Write-Host 'No hay otro candidato sano; se conserva el upstream actual.' -ForegroundColor Yellow
    exit 0
}

Write-Step ('Rotando {0} -> {1}' -f $(if ($active) { $active } else { '(sin bloque)' }), $next)
$updated = Set-ActiveUpstream -Text $original -Address $next
Assert-RotatedYamlInvariants -OriginalText $original -UpdatedText $updated -ExpectedAddress $next

if ($DryRun) {
    Write-Host 'DRY-RUN: cambios en AdGuardHome.yaml:' -ForegroundColor Cyan
    $origLines = [regex]::Split($original, '\r?\n')
    $updLines = [regex]::Split($updated, '\r?\n')
    $diff = @(Compare-Object -ReferenceObject $origLines -DifferenceObject $updLines -SyncWindow 5)
    $maxDiffLines = 40
    $shown = 0
    foreach ($entry in $diff) {
        if ($shown -ge $maxDiffLines) {
            Write-Host ('... ' + ($diff.Count - $maxDiffLines) + ' lineas mas') -ForegroundColor DarkGray
            break
        }
        $prefix = if ($entry.SideIndicator -eq '<=') { '- ' } else { '+ ' }
        Write-Host ($prefix + $entry.InputObject)
        $shown++
    }
    if ($diff.Count -eq 0) {
        Write-Host '  (sin cambios de lineas)' -ForegroundColor DarkGray
    }
    exit 0
}

# F-07 (4j): serializar la rotacion con Global\FortressStateLock para no competir
# con watchdog, failsafe, analyzer u otros scripts que tocan AdGuardHome.yaml o
# el servicio AdGuardHome. Si el cerrojo no esta disponible u ocupado: exit 2.
if ((-not (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue)) -or (-not (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue))) {
    Write-Warning 'No se pudo cargar Global\FortressStateLock; rotacion omitida.'
    exit 2
}
if (-not (Enter-FortressStateLock -TimeoutMs 15000)) {
    Write-Warning 'Bloqueo Global\FortressStateLock ocupado; rotacion omitida.'
    exit 2
}

try {
$backup = $configPath + '.bak-rotation-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
Copy-Item -Path $configPath -Destination $backup -Force
$svc = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
$wasRunning = [bool]($svc -and $svc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running)
$stoppedForWrite = $false
$verified = $false

try {
    if ($Restart -and $wasRunning) {
        Stop-Service -Name 'AdGuardHome' -Force
        for ($i = 0; $i -lt 20; $i++) {
            $svc = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
            if (-not $svc -or $svc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Stopped) { break }
            Start-Sleep -Milliseconds 500
        }
        $stoppedForWrite = $true
    } elseif ($wasRunning) {
        Write-Warning 'AdGuard Home esta en ejecucion: sin -Restart puede sobrescribir AdGuardHome.yaml al cerrarse.'
    }

    [System.IO.File]::WriteAllText($configPath, $updated, (New-Object System.Text.UTF8Encoding($false)))

    $aghExe = Join-Path $TargetDir 'AdGuardHome.exe'
    if (Test-Path $aghExe) {
        $previousEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $checkOutput = & $aghExe -c $configPath --check-config 2>&1
        $checkExit = $LASTEXITCODE
        $ErrorActionPreference = $previousEap
        if ($checkExit -ne 0) {
            $checkOutput | ForEach-Object { Write-Host ('  ' + $_) -ForegroundColor DarkGray }
            throw 'AdGuardHome --check-config rechazo la configuracion rotada.'
        }
    }

    if ($Restart -and $wasRunning) {
        Start-Service -Name 'AdGuardHome'
        Start-Sleep -Seconds 3
        $post = Test-FortressDnsQuery -Name 'example.com' -Server '127.0.0.1' -Port 53 -TimeoutMs 12000
        if (-not $post.Success) {
            throw ('AdGuard no resuelve por 53 tras la rotacion: ' + $post.Error)
        }
        $verified = $true
        Write-Ok ('Verificacion posterior por 127.0.0.1:53 en ' + $post.ElapsedMs + ' ms.')
    } else {
        Write-Warning 'Rotacion escrita sin comprobacion en vivo por 127.0.0.1:53 (verified=false; usa -Restart).'
    }

    if (-not (Test-Path (Split-Path -Parent $statePath))) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $statePath) -Force | Out-Null
    }
    $state = [ordered]@{
        updatedAt = [DateTime]::UtcNow.ToString('o')
        profile = $dnsProfile
        previous = $active
        active = $next
        rotated = $true
        verified = $verified
        backup = $backup
        candidates = @($results | ForEach-Object { [ordered]@{ address = $_.Address; healthy = $_.Healthy; dnssec = $_.AdBit; ms = $_.ElapsedMs } })
    }
    [System.IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok ('Upstream activo: ' + $next)
    exit 0
} catch {
    $failReason = $_.Exception.Message
    Write-Warning ('Rotacion fallida: ' + $failReason + '. Restaurando el upstream anterior.')
    Copy-Item -Path $backup -Destination $configPath -Force
    if ($stoppedForWrite -and $wasRunning) {
        Start-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
    }
    try {
        if (-not (Test-Path (Split-Path -Parent $statePath))) {
            New-Item -ItemType Directory -Path (Split-Path -Parent $statePath) -Force | Out-Null
        }
        $failedState = [ordered]@{
            updatedAt = [DateTime]::UtcNow.ToString('o')
            profile = $dnsProfile
            active = $active
            attempted = $next
            rotated = $false
            verified = $false
            rolledBack = $true
            error = $failReason
            backup = $backup
        }
        [System.IO.File]::WriteAllText($statePath, ($failedState | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
    } catch { Write-Warning ('No se pudo escribir upstream-rotation.state.json: ' + $_.Exception.Message) }
    exit 3
}
} finally {
    if (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue) { Exit-FortressStateLock }
}
