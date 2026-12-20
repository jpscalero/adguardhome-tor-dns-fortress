#Requires -Version 5.1
<#
.SYNOPSIS
    Watcher en tiempo real de alertas de Snort IDS con rate-limit, sanitizacion y push seguro a ntfy.

.DESCRIPTION
    Monitoriza C:\Snort\log\alert.ids en tiempo real contemplando rotacion de ficheros,
    aplica deduplicacion/rate-limit por SID y agrupacion de rafagas, sanitiza IPs
    internas y envia notificaciones push a ntfy a traves de Tor SOCKS5.

    Privacidad fail-closed: cuando SNORT_NTFY_VIA_TOR=1 (modo conjunto con The
    Fortress) y Tor falla o no esta disponible, NO se hace respaldo automatico
    por HTTPS directo. El respaldo directo solo se usa si el usuario activa
    explicitamente SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1 (expone la IP real al
    servidor ntfy) o si SNORT_NTFY_VIA_TOR=0 (modo autonomo sin Tor).

    Cada intento por Tor usa un tiempo maximo acotado (20 s, conexion 12 s) y,
    si falla, reintenta una vez con credenciales SOCKS5 efimeras (--proxy-user)
    para forzar un circuito distinto en Tor (IsolateSOCKSAuth). La URL del topic
    y el token nunca se pasan en la linea de comandos: van en un fichero
    temporal de configuracion de curl con ACL restringida que se borra en
    finally.

    Cola persistente fail-closed: si Tor falla, el evento se encola en
    C:\Snort\state\notify-queue.json (ACL restringida a SYSTEM y Administrators,
    maximo 200 eventos FIFO) y se drena en orden cuando Tor SOCKS5 se recupera,
    incluso tras reinicios del script o del equipo. Nunca se pierde el contador
    de eventos agrupados: al fallar un envio se restaura $suppressedBySid.

    El topic de alta entropia se almacena cifrado con DPAPI en
    C:\Snort\etc\notify.env.
#>

[CmdletBinding()]
param(
    [string]$AlertFile = 'C:\Snort\log\alert.ids',
    [string]$EnvFile = 'C:\Snort\etc\notify.env',
    [string]$StateDir = 'C:\Snort\log\notify',
    [string]$QueueFile = 'C:\Snort\state\notify-queue.json',
    [int]$PollMs = 500,
    [int]$DefaultCooldownSeconds = 20,
    [int]$DiscoveryCooldownSeconds = 60,
    [string]$NtfyBaseUrl = 'https://ntfy.sh',
    [switch]$FromStart,
    [switch]$Test,
    [switch]$RotateTopic,
    [switch]$ShowTopic
)

$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Security -ErrorAction SilentlyContinue

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch { $null = $_ }

$script:DpapiEntropy = [System.Text.Encoding]::ASCII.GetBytes('Fortress-Snort-Notify-DPAPI-v1')
$script:TorMaxTimeSeconds = 20
$script:TorConnectTimeoutSeconds = 12
$script:TorAttempts = 2
$script:TorBackoffSeconds = 60
$script:QueueMaxEvents = 200
$script:QueueDrainBatch = 10
$script:SuppressedCap = 9999
$script:CurlPath = if (Test-Path (Join-Path $env:SystemRoot 'System32\curl.exe')) { Join-Path $env:SystemRoot 'System32\curl.exe' } else { 'curl.exe' }

function Protect-DpapiSecret {
    param([string]$PlainText)
    if ([string]::IsNullOrEmpty($PlainText)) { return '' }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($PlainText)
    $cipher = [System.Security.Cryptography.ProtectedData]::Protect(
        $bytes,
        $script:DpapiEntropy,
        [System.Security.Cryptography.DataProtectionScope]::LocalMachine
    )
    return ('DPAPI:' + [Convert]::ToBase64String($cipher))
}

function Unprotect-DpapiSecret {
    param([string]$Value)
    if ([string]::IsNullOrEmpty($Value)) { return '' }
    if (-not $Value.StartsWith('DPAPI:')) { return $Value }
    try {
        $cipher = [Convert]::FromBase64String($Value.Substring(6).Trim())
        $plain = [System.Security.Cryptography.ProtectedData]::Unprotect(
            $cipher,
            $script:DpapiEntropy,
            [System.Security.Cryptography.DataProtectionScope]::LocalMachine
        )
        return [System.Text.Encoding]::UTF8.GetString($plain)
    } catch {
        return ''
    }
}

function New-HighEntropyNtfyUrl {
    param([string]$BaseUrl = 'https://ntfy.sh')
    $buf = New-Object byte[] 16
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($buf) } finally { $rng.Dispose() }
    $hex = ([System.BitConverter]::ToString($buf) -replace '-', '').ToLowerInvariant()
    return ($BaseUrl.TrimEnd('/') + '/fortress-snort-' + $hex)
}

function Save-NotifyEnv {
    param(
        [string]$Path,
        [string]$NtfyUrl,
        [string]$NtfyToken = '',
        [string]$ViaTor = '1',
        [string]$StrictTor = '1',
        [string]$AllowDirectFallback = '0'
    )
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $encUrl = Protect-DpapiSecret -PlainText $NtfyUrl
    $encTok = if ($NtfyToken) { Protect-DpapiSecret -PlainText $NtfyToken } else { '' }
    $lines = @(
        '# Configuracion cifrada DPAPI de notificaciones Snort IDS (The Fortress)',
        "SNORT_NTFY_URL=$encUrl",
        "SNORT_NTFY_TOKEN=$encTok",
        "SNORT_NTFY_VIA_TOR=$ViaTor",
        "SNORT_NTFY_STRICT_TOR=$StrictTor",
        "SNORT_NTFY_ALLOW_DIRECT_FALLBACK=$AllowDirectFallback"
    )
    $utf8Env = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, '', $utf8Env)
    & icacls $Path /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' '*S-1-5-19:R' 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        try { Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
        throw ('No se pudo aplicar la ACL restrictiva a {0} (icacls salio con codigo {1}).' -f $Path, $LASTEXITCODE)
    }
    [System.IO.File]::WriteAllLines($Path, $lines, $utf8Env)
}

function Get-NotifyConfig {
    param([string]$Path)
    $cfg = [ordered]@{
        Url = ''
        Token = ''
        ViaTor = $true
        StrictTor = $true
        AllowDirectFallback = $false
    }
    if (-not (Test-Path $Path)) { return [pscustomobject]$cfg }
    $raw = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    $mUrl = [regex]::Match($raw, '(?m)^[ \t]*SNORT_NTFY_URL[ \t]*=[ \t]*([^\r\n]+)')
    if ($mUrl.Success) { $cfg.Url = Unprotect-DpapiSecret -Value $mUrl.Groups[1].Value.Trim() }
    $mTok = [regex]::Match($raw, '(?m)^[ \t]*SNORT_NTFY_TOKEN[ \t]*=[ \t]*([^\r\n]*)')
    if ($mTok.Success) { $cfg.Token = Unprotect-DpapiSecret -Value $mTok.Groups[1].Value.Trim() }
    $mTor = [regex]::Match($raw, '(?m)^[ \t]*SNORT_NTFY_VIA_TOR[ \t]*=[ \t]*([^\r\n]+)')
    if ($mTor.Success) {
        $v = $mTor.Groups[1].Value.Trim()
        $cfg.ViaTor = ($v -eq '1' -or $v -ieq 'true')
    }
    # F-14 (4j): SNORT_NTFY_STRICT_TOR se conserva por compatibilidad de formato.
    # El fail-closed efectivo lo gobierna SNORT_NTFY_ALLOW_DIRECT_FALLBACK=0:
    # sin opt-in explicito nunca se usa HTTPS directo con ViaTor activo.
    $mStrict = [regex]::Match($raw, '(?m)^[ \t]*SNORT_NTFY_STRICT_TOR[ \t]*=[ \t]*([^\r\n]+)')
    if ($mStrict.Success) {
        $vs = $mStrict.Groups[1].Value.Trim()
        $cfg.StrictTor = -not ($vs -eq '0' -or $vs -ieq 'false')
    }
    $mAllow = [regex]::Match($raw, '(?m)^[ \t]*SNORT_NTFY_ALLOW_DIRECT_FALLBACK[ \t]*=[ \t]*([^\r\n]+)')
    if ($mAllow.Success) {
        $va = $mAllow.Groups[1].Value.Trim()
        $cfg.AllowDirectFallback = ($va -eq '1' -or $va -ieq 'true')
    }
    return [pscustomobject]$cfg
}

if (-not (Test-Path $StateDir)) { New-Item -ItemType Directory -Path $StateDir -Force | Out-Null }
$logPath = Join-Path $StateDir 'snort-notify.log'

function Write-NotifyLog {
    param([string]$Level, [string]$Message)
    $line = '[{0}] [{1}] {2}' -f ([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')), $Level, $Message
    try {
        if ((Test-Path $logPath) -and ((Get-Item $logPath).Length -gt 2MB)) {
            $old = $logPath + '.old'
            if (Test-Path $old) { Remove-Item $old -Force -ErrorAction SilentlyContinue }
            Move-Item -Path $logPath -Destination $old -Force -ErrorAction SilentlyContinue
        }
        Add-Content -Path $logPath -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue
    } catch { $null = $_ }
}

if ($RotateTopic) {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { Write-Error "RotateTopic requiere privilegios de Administrador."; exit 1 }
    $existing = Get-NotifyConfig -Path $EnvFile
    $newUrl = New-HighEntropyNtfyUrl -BaseUrl $NtfyBaseUrl
    Save-NotifyEnv -Path $EnvFile -NtfyUrl $newUrl -NtfyToken $existing.Token -ViaTor ($(if ($existing.ViaTor) { '1' } else { '0' })) -StrictTor ($(if ($existing.StrictTor) { '1' } else { '0' })) -AllowDirectFallback ($(if ($existing.AllowDirectFallback) { '1' } else { '0' }))
    Write-Output "Nuevo topic ntfy generado y cifrado con DPAPI en $EnvFile"
    Write-Output "URL de suscripcion (guardala en tu app ntfy y no la compartas): $newUrl"
    exit 0
}

if ($ShowTopic) {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { Write-Error "ShowTopic requiere privilegios de Administrador."; exit 1 }
    $cfg = Get-NotifyConfig -Path $EnvFile
    if (-not $cfg.Url) { Write-Error "No hay SNORT_NTFY_URL configurado en $EnvFile"; exit 1 }
    Write-Output $cfg.Url
    exit 0
}

function Initialize-NotifyQueue {
    param([string]$Path)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    # La ACL de C:\Snort\state y de la cola la aplica Set-FortressSnortAcl en
    # setup-snort.ps1; LOCAL SERVICE solo necesita M (sin WRITE_DAC).
    if (-not (Test-Path -LiteralPath $Path)) {
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($Path, '[]', $utf8)
    }
}

function Read-NotifyQueue {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    try {
        $raw = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
        if ([string]::IsNullOrWhiteSpace($raw)) { return @() }
        $parsed = $raw | ConvertFrom-Json -ErrorAction Stop
        if ($null -eq $parsed) { return @() }
        $items = @($parsed)
        return @($items | Where-Object { $_ -and $_.Title -and $_.Body } | Select-Object -Last $script:QueueMaxEvents)
    } catch {
        Write-NotifyLog 'WARN' "Cola fail-closed corrupta en $Path; se conserva copia .corrupt y se reinicia vacia."
        try {
            $corrupt = $Path + '.corrupt'
            if (Test-Path -LiteralPath $corrupt) { Remove-Item -LiteralPath $corrupt -Force -ErrorAction SilentlyContinue }
            Move-Item -LiteralPath $Path -Destination $corrupt -Force -ErrorAction SilentlyContinue
        } catch { $null = $_ }
        return @()
    }
}

function Save-NotifyQueue {
    param(
        [string]$Path,
        [object[]]$Events
    )
    $list = @($Events)
    if ($list.Count -gt $script:QueueMaxEvents) {
        $list = @($list | Select-Object -Last $script:QueueMaxEvents)
    }
    $json = if ($list.Count -eq 0) { '[]' } else { '[ ' + (($list | ForEach-Object { $_ | ConvertTo-Json -Depth 4 -Compress }) -join ', ') + ' ]' }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    # F-04 (4j): temporal unico, ACL con Modify (no FullControl) y reemplazo atomico.
    $tmp = $Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [System.IO.File]::WriteAllText($tmp, '[]', $utf8)
        & icacls $tmp /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' '*S-1-5-19:M' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw ('No se pudo aplicar la ACL restrictiva a la cola temporal {0} (icacls codigo {1}).' -f $tmp, $LASTEXITCODE)
        }
        [System.IO.File]::WriteAllText($tmp, $json, $utf8)
        Move-Item -LiteralPath $tmp -Destination $Path -Force -ErrorAction Stop
    } catch {
        Write-NotifyLog 'WARN' ('Save-NotifyQueue fallo: ' + $_.Exception.Message)
        if (Test-Path -LiteralPath $tmp) {
            try { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
        }
        throw
    }
}

function Add-NotifyQueueEvent {
    param(
        [string]$Path,
        [string]$Title,
        [string]$Body,
        [string]$Priority,
        [string]$Tags,
        [string]$Sid,
        [int]$Prio,
        [string]$Source = 'tor-failed'
    )
    $items = @(Read-NotifyQueue -Path $Path)
    $queuedEvent = [pscustomobject]@{
        EnqueuedUtc = [DateTime]::UtcNow.ToString('o')
        Title = $Title
        Body = $Body
        Priority = $Priority
        Tags = $Tags
        Sid = $Sid
        Prio = $Prio
        Source = $Source
    }
    $items += $queuedEvent
    if ($items.Count -gt $script:QueueMaxEvents) {
        $items = @($items | Select-Object -Last $script:QueueMaxEvents)
    }
    Save-NotifyQueue -Path $Path -Events $items
    Write-NotifyLog 'WARN' "Evento SID=$Sid encolado en cola fail-closed ($($items.Count)/$($script:QueueMaxEvents))."
}

function New-SnortNtfyPayload {
    param(
        [string]$Msg,
        [int]$Prio,
        [string]$Proto,
        [string]$SrcSafe,
        [string]$DstSafe,
        [string]$Sid,
        [int]$SupCount = 0
    )
    $supNote = if ($SupCount -gt 0) { " (+$SupCount eventos agrupados)" } else { '' }
    $ntfyPriority = switch ($Prio) {
        1 { 'urgent' }
        2 { 'high' }
        default { 'default' }
    }
    $ntfyTags = switch ($Prio) {
        1 { 'rotating_light,shield' }
        2 { 'warning,shield' }
        default { 'shield' }
    }
    return [pscustomobject]@{
        Title = "Fortaleza IDS [SID $Sid] Prio $Prio"
        Body = "$Msg$supNote | $Proto | $SrcSafe -> $DstSafe | $([DateTime]::UtcNow.ToString('yyyy-MM-dd HH:mm:ss')) UTC"
        Priority = $ntfyPriority
        Tags = $ntfyTags
    }
}

function Invoke-NotifyQueueDrain {
    param(
        [string]$QueuePath,
        $Config,
        [ref]$BackoffUntil,
        [ref]$Pending,
        [hashtable]$LastSentBySid
    )
    $drained = 0
    while ($drained -lt $script:QueueDrainBatch) {
        $items = @(Read-NotifyQueue -Path $QueuePath)
        if ($items.Count -eq 0) { break }
        $now = Get-Date
        if ($now -lt $BackoffUntil.Value) { break }
        $item = $items[0]
        $push = Send-SnortNtfyPush -Title ([string]$item.Title) -Body ([string]$item.Body) -Priority ([string]$item.Priority) -Tags ([string]$item.Tags) -Config $Config
        if (-not $push.Sent) {
            $BackoffUntil.Value = $now.AddSeconds($script:TorBackoffSeconds)
            if ($push.TorBlocked) {
                Write-NotifyLog 'WARN' "Drenado de cola detenido: Tor bloqueado ($($push.Error)); fail-closed, se conservan $($items.Count) evento(s) en cola."
            } else {
                Write-NotifyLog 'WARN' "Drenado de cola detenido ($($push.Transport): $($push.Error)); se conservan $($items.Count) evento(s) en cola."
            }
            break
        }
        $remaining = @($items | Select-Object -Skip 1)
        Save-NotifyQueue -Path $QueuePath -Events $remaining
        $drained++
        $Pending.Value = [Math]::Max(0, [int]$Pending.Value - 1)
        if ($push.Fallback) {
            Write-NotifyLog 'WARN' "Fallback https-direct por fallo Tor ($($push.Error)) al drenar cola; IP real expuesta al destino ntfy."
        }
        $sidItem = [string]$item.Sid
        if ($sidItem) {
            $LastSentBySid[$sidItem] = $now
            try { [void]$recentSendTimestamps.Add($now) } catch { $null = $_ }
        }
        Write-NotifyLog 'ALERT' "Cola drenada en orden ($($push.Transport)) SID=$sidItem; restantes=$($remaining.Count)."
    }
    return $drained
}

function Protect-SnortEndpoint {
    param([string]$Endpoint)
    if ([string]::IsNullOrWhiteSpace($Endpoint)) { return 'desconocido' }
    $ip = $Endpoint
    $port = ''
    if ($Endpoint -match '^(\d{1,3}(?:\.\d{1,3}){3}):(\d+)$') {
        $ip = $Matches[1]
        $port = ':' + $Matches[2]
    } elseif ($Endpoint -match '^((?:[0-9a-fA-F]{1,4}:){7}[0-9a-fA-F]{1,4}):(\d+)$') {
        $ip = $Matches[1]
        $port = ':' + $Matches[2]
    } elseif ($Endpoint -match '^([0-9a-fA-F:]+):(\d+)$' -and $Endpoint.Contains('::')) {
        $ip = $Matches[1]
        $port = ':' + $Matches[2]
    }

    if ($ip -eq '127.0.0.1' -or $ip -eq '::1' -or $ip -match '^(?:0000:){7}0001$') { return ('loopback' + $port) }
    if ($ip -match '^192\.168\.\d{1,3}\.(\d{1,3})$') { return ('LAN(.' + $Matches[1] + ')' + $port) }
    if ($ip -match '^10\.\d{1,3}\.\d{1,3}\.(\d{1,3})$') { return ('LAN10(.' + $Matches[1] + ')' + $port) }
    if ($ip -match '^172\.(1[6-9]|2\d|3[0-1])\.\d{1,3}\.(\d{1,3})$') { return ('LAN172(.' + $Matches[2] + ')' + $port) }
    if ($ip -match '^169\.254\.\d{1,3}\.(\d{1,3})$') { return ('LinkLocal(.' + $Matches[1] + ')' + $port) }
    if ($ip -match '^(?i)(?:fe80|fc[0-9a-f]{2}|fd[0-9a-f]{2}):') { return ('LAN-IPv6' + $port) }
    if ($ip -match '^(?i)ff02:(?:0000:){6}00fb$') { return ('Multicast(mDNS-IPv6)' + $port) }
    if ($ip -match '^(224\.|239\.|(?i)ff0[0-9a-f]:)') { return ('Multicast(' + $ip + ')' + $port) }
    if ($ip -match '^[0-9a-fA-F:]+$' -and $ip.Contains(':')) {
        $lastSeg = ($ip -split ':')[-1]
        return ('IPv6(:' + $lastSeg + ')' + $port)
    }
    return ($ip + $port)
}

function Test-TorSocksUp {
    $tcp = $null
    try {
        $tcp = New-Object System.Net.Sockets.TcpClient
        $ar = $tcp.BeginConnect('127.0.0.1', 9050, $null, $null)
        if ($ar.AsyncWaitHandle.WaitOne(800, $false) -and $tcp.Connected) {
            $tcp.EndConnect($ar)
            return $true
        }
        return $false
    } catch {
        return $false
    } finally {
        if ($tcp) { try { $tcp.Close() } catch { $null = $_ } }
    }
}

function ConvertTo-CurlQuoted {
    param([string]$Value)
    if ($null -eq $Value) { return '""' }
    $clean = ($Value -replace '[\x00-\x1F\x7F]', ' ')
    # curl desescapa \\ y \" dentro de comillas dobles: 1 barra -> 2 barras.
    $escaped = $clean.Replace('\', '\\').Replace('"', '\"')
    return ('"' + $escaped + '"')
}

function Invoke-NtfyTorPush {
    # Un intento por Tor SOCKS5. La URL y el token van en un fichero de configuracion
    # temporal de curl (ACL restringida) para no exponerlos en Win32_Process.CommandLine.
    param(
        [string]$Url,
        [string]$Token,
        [string]$SafeTitle,
        [string]$Body,
        [string]$Priority,
        [string]$Tags,
        [string]$IsolationUser = '',
        [int]$MaxTimeSeconds = 20,
        [int]$ConnectTimeoutSeconds = 12
    )
    $cfgFile = Join-Path $env:TEMP ('fortress-ntfy-' + [guid]::NewGuid().ToString('N') + '.curlcfg')
    $proc = $null
    try {
        $lines = New-Object System.Collections.Generic.List[string]
        $lines.Add('url = ' + (ConvertTo-CurlQuoted -Value $Url))
        $lines.Add('header = ' + (ConvertTo-CurlQuoted -Value ('Title: ' + $SafeTitle)))
        $lines.Add('header = ' + (ConvertTo-CurlQuoted -Value ('Priority: ' + $Priority)))
        $lines.Add('header = ' + (ConvertTo-CurlQuoted -Value ('Tags: ' + $Tags)))
        $lines.Add('header = "Content-Type: text/plain; charset=utf-8"')
        if ($Token) {
            $lines.Add('header = ' + (ConvertTo-CurlQuoted -Value ('Authorization: Bearer ' + $Token)))
        }
        # Crear el fichero vacio, blindar la ACL y solo entonces escribir credenciales.
        $utf8NoBomCfg = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($cfgFile, '', $utf8NoBomCfg)
        # A2: el watcher corre como LOCAL SERVICE y escribe el .curlcfg; necesita
        # Modify (no solo Read) o se autobloquea. Nunca Users ni Everyone.
        & icacls $cfgFile /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' '*S-1-5-19:M' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            try { Remove-Item -LiteralPath $cfgFile -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
            return [pscustomobject]@{ Sent = $false; Error = ('acl-failed-' + $LASTEXITCODE) }
        }
        [System.IO.File]::WriteAllLines($cfgFile, $lines, $utf8NoBomCfg)

        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:CurlPath
        $argList = @(
            '-sS',
            '--socks5-hostname', '127.0.0.1:9050',
            '--max-time', [string]$MaxTimeSeconds,
            '--connect-timeout', [string]$ConnectTimeoutSeconds,
            '-K', $cfgFile,
            '--data-binary', '@-',
            '-w', "`n%{http_code}"
        )
        if ($IsolationUser) {
            $argList += @('--proxy-user', ($IsolationUser + ':isolate'))
        }
        $psi.Arguments = ($argList | ForEach-Object {
            if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
        }) -join ' '
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

        $proc = [System.Diagnostics.Process]::Start($psi)
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        $bytes = $utf8NoBom.GetBytes($Body)
        $proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
        $proc.StandardInput.Close()
        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()
        $exited = $proc.WaitForExit(($MaxTimeSeconds + 3) * 1000)
        if (-not $exited) {
            try { $proc.Kill() } catch { $null = $_ }
            try { [void]$proc.WaitForExit(2000) } catch { $null = $_ }
            return [pscustomobject]@{ Sent = $false; Error = 'curl-timeout-local' }
        }
        $out = ''
        $err = ''
        try { $out = $outTask.Result } catch { $null = $_ }
        try { $err = $errTask.Result } catch { $null = $_ }
        $httpCode = 0
        $bodyOut = $out
        $lastNl = $out.LastIndexOf("`n")
        if ($lastNl -ge 0) {
            $codeText = $out.Substring($lastNl + 1).Trim()
            [void][int]::TryParse($codeText, [ref]$httpCode)
            $bodyOut = $out.Substring(0, $lastNl)
        }
        if ($proc.ExitCode -eq 0 -and $httpCode -ge 200 -and $httpCode -lt 300 -and $bodyOut -match '"id"\s*:') {
            return [pscustomobject]@{ Sent = $true; Error = $null }
        }
        $errShort = ($err -replace '[\r\n]+', ' ').Trim()
        if ($errShort.Length -gt 160) { $errShort = $errShort.Substring(0, 160) }
        if ($proc.ExitCode -eq 0 -and $httpCode -gt 0) {
            return [pscustomobject]@{ Sent = $false; Error = ('http-' + $httpCode) }
        }
        return [pscustomobject]@{ Sent = $false; Error = ("curl-exit-$($proc.ExitCode)" + $(if ($errShort) { ': ' + $errShort } else { '' })) }
    } catch {
        # F-13 (4j): incluir solo el tipo de InnerException (nunca URL ni token).
        return [pscustomobject]@{ Sent = $false; Error = ('curl-exception-' + $_.Exception.GetType().Name + '-inner-' + $(if ($_.Exception.InnerException) { $_.Exception.InnerException.GetType().Name } else { 'none' })) }
    } finally {
        if ($proc) { try { $proc.Dispose() } catch { $null = $_ } }
        if (Test-Path -LiteralPath $cfgFile) {
            try { Remove-Item -LiteralPath $cfgFile -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
        }
    }
}

function Send-SnortNtfyPush {
    param(
        [string]$Title,
        [string]$Body,
        [string]$Priority = 'default',
        [string]$Tags = 'shield',
        $Config
    )
    if (-not $Config -or -not $Config.Url) { return [pscustomobject]@{ Sent = $false; Transport = 'none'; Error = 'No NTFY URL'; TorBlocked = $false; Fallback = $false } }
    try {
        $uri = [Uri]$Config.Url
        if ($uri.Scheme -ine 'https' -and -not ($uri.Scheme -ieq 'http' -and $uri.Host -in @('127.0.0.1', 'localhost'))) {
            return [pscustomobject]@{ Sent = $false; Transport = 'rejected'; Error = 'Insecure URL scheme'; TorBlocked = $false; Fallback = $false }
        }
    } catch {
        return [pscustomobject]@{ Sent = $false; Transport = 'invalid'; Error = 'Invalid URL'; TorBlocked = $false; Fallback = $false }
    }

    # Evitar caracteres no-ASCII en cabeceras HTTP para compatibilidad universal con curl/WinHTTP
    $safeTitle = $Title -replace '[^\x20-\x7E]', ''
    $viaTor = [bool]$Config.ViaTor
    $allowDirect = $false
    if ($Config.PSObject.Properties['AllowDirectFallback'] -and $Config.AllowDirectFallback) { $allowDirect = $true }

    # 1. Por Tor SOCKS5 si esta habilitado
    if ($viaTor) {
        $torErr = 'tor-socks5-down'
        if (Test-TorSocksUp) {
            for ($attempt = 1; $attempt -le $script:TorAttempts; $attempt++) {
                $isoUser = if ($attempt -eq 1) { '' } else { 'fg' + ([guid]::NewGuid().ToString('N').Substring(0, 12)) }
                $r = Invoke-NtfyTorPush -Url $Config.Url -Token $Config.Token -SafeTitle $safeTitle -Body $Body -Priority $Priority -Tags $Tags -IsolationUser $isoUser -MaxTimeSeconds $script:TorMaxTimeSeconds -ConnectTimeoutSeconds $script:TorConnectTimeoutSeconds
                if ($r.Sent) {
                    return [pscustomobject]@{ Sent = $true; Transport = 'tor-socks5'; Error = $null; TorBlocked = $false; Fallback = $false }
                }
                $torErr = ('attempt-{0}: {1}' -f $attempt, $r.Error)
            }
        }
        # Fail-closed: sin opt-in explicito no se usa HTTPS directo con ViaTor activo.
        if (-not $allowDirect) {
            return [pscustomobject]@{ Sent = $false; Transport = 'tor-failed'; Error = $torErr; TorBlocked = $true; Fallback = $false }
        }
    } else {
        $torErr = 'tor-disabled'
    }

    # 2. Respaldo HTTPS directo TLS 1.2+ (solo modo autonomo u opt-in explicito)
    try {
        $headers = @{
            Title = $safeTitle
            Priority = $Priority
            Tags = $Tags
        }
        if ($Config.Token) { $headers['Authorization'] = 'Bearer ' + $Config.Token }
        $bodyBytes = ([System.Text.Encoding]::UTF8).GetBytes($Body)
        $resp = Invoke-RestMethod -Uri $Config.Url -Method Post -Headers $headers -Body $bodyBytes -ContentType 'text/plain; charset=utf-8' -TimeoutSec 12
        return [pscustomobject]@{ Sent = $true; Transport = 'https-direct'; Error = $(if ($viaTor) { $torErr } else { $null }); TorBlocked = $false; Fallback = $viaTor }
    } catch {
        return [pscustomobject]@{ Sent = $false; Transport = 'failed'; Error = $_.Exception.GetType().Name; TorBlocked = $false; Fallback = $viaTor }
    }
}

$cfg = Get-NotifyConfig -Path $EnvFile
if (-not $cfg.Url) {
    Write-NotifyLog 'ERROR' "No se encontro SNORT_NTFY_URL valido en $EnvFile."
    exit 1
}

if ($Test) {
    $hostTag = $env:COMPUTERNAME
    $stamp = [DateTime]::UtcNow.ToString('yyyy-MM-dd HH:mm:ss')
    $res = Send-SnortNtfyPush -Title "Fortaleza IDS [$hostTag] TEST" -Body "Prueba manual segura de alertas Snort IDS ($stamp UTC). Canal cifrado y operativo." -Priority 'default' -Tags 'shield,white_check_mark' -Config $cfg
    if ($res.Sent) {
        if ($res.Fallback) { Write-NotifyLog 'WARN' "Fallback https-direct por fallo Tor ($($res.Error)); IP real expuesta al destino ntfy." }
        Write-NotifyLog 'INFO' "Notificacion manual enviada correctamente via $($res.Transport)."
        Write-Output "OK: Notificacion manual enviada via $($res.Transport)."
        exit 0
    } else {
        Write-NotifyLog 'WARN' "Fallo envio manual ($($res.Transport)): $($res.Error)"
        Write-Error "Fallo envio manual ($($res.Transport)): $($res.Error)"
        exit 1
    }
}

# Mutex global con DACL explicita (SYSTEM/Administradores/LOCAL SERVICE);
# sin Users (A4). Evita duplicacion del watcher entre sesiones y cuentas distintas.
$fortressHealth = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path -LiteralPath $fortressHealth) { . $fortressHealth }
$mutex = if (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue) {
    New-FortressSharedMutex -Name 'Global\FortressSnortNotify'
} else {
    New-Object System.Threading.Mutex($false, 'Global\FortressSnortNotify')
}
$acquired = $false
try {
    $acquired = $mutex.WaitOne(0)
} catch [System.Threading.AbandonedMutexException] {
    $acquired = $true
} catch {
    $acquired = $false
}
if (-not $acquired) {
    $mutex.Dispose()
    exit 0
}

$policyLabel = if ($cfg.ViaTor) {
    if ($cfg.AllowDirectFallback) { 'Tor con fallback directo autorizado (opt-in)' } else { 'fail-closed: solo Tor, sin fallback directo' }
} else { 'autonomo: HTTPS directo' }
Write-NotifyLog 'INFO' "Watcher snort-notify iniciado sobre $AlertFile (DefaultCooldown=${DefaultCooldownSeconds}s, DiscoveryCooldown=${DiscoveryCooldownSeconds}s, politica=$policyLabel)."

try {
    Initialize-NotifyQueue -Path $QueueFile
} catch {
    Write-NotifyLog 'WARN' ('Initialize-NotifyQueue fallo: ' + $_.Exception.Message)
}
$queueAtStart = @(Read-NotifyQueue -Path $QueueFile).Count
if ($queueAtStart -gt 0) {
    Write-NotifyLog 'WARN' "Cola fail-closed con $queueAtStart evento(s) pendientes al iniciar; se drenaran en orden al recuperarse Tor."
}

$offset = [long]0
if ((Test-Path $AlertFile) -and (-not $FromStart)) {
    try { $offset = (Get-Item $AlertFile).Length } catch { $offset = 0 }
}

$lastSentBySid = @{}
$suppressedBySid = @{}
$recentSendTimestamps = New-Object System.Collections.Generic.List[datetime]
$torBackoffUntil = [DateTime]::MinValue
$pendingDuringBackoff = 0
$alertPattern = '^(?<ts>\S+)\s+\[\*\*\]\s+\[(?<gid>\d+):(?<sid>\d+):(?<rev>\d+)\]\s+(?<msg>.+?)\s+\[\*\*\]\s+(?:\[Classification:\s*(?<class>[^\]]+)\]\s+)?(?:\[Priority:\s*(?<prio>\d+)\]\s+)?\{(?<proto>[^}]+)\}\s+(?<src>\S+)\s+->\s+(?<dst>\S+)'

while ($true) {
    try {
        # Drenar primero la cola persistente FIFO cuando el backoff haya expirado.
        if ((Get-Date) -ge $torBackoffUntil) {
            $drainedNow = Invoke-NotifyQueueDrain -QueuePath $QueueFile -Config $cfg -BackoffUntil ([ref]$torBackoffUntil) -Pending ([ref]$pendingDuringBackoff) -LastSentBySid $lastSentBySid
            if ($drainedNow -gt 0) {
                Write-NotifyLog 'INFO' "Cola fail-closed: $drainedNow evento(s) entregados en orden."
            }
        }
        if (Test-Path $AlertFile) {
            $fi = Get-Item -Path $AlertFile -ErrorAction SilentlyContinue
            if ($fi) {
                if ($fi.Length -lt $offset) {
                    Write-NotifyLog 'INFO' "Rotacion o truncado detectado en $AlertFile ($offset -> $($fi.Length) bytes). Releyendo desde inicio."
                    $offset = [long]0
                }
                if ($fi.Length -gt $offset) {
                    $fs = $null
                    $sr = $null
                    try {
                        $fs = New-Object System.IO.FileStream($AlertFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, ([System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete))
                        [void]$fs.Seek($offset, [System.IO.SeekOrigin]::Begin)
                        $sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8)
                        $newLines = New-Object System.Collections.Generic.List[string]
                        while ($null -ne ($line = $sr.ReadLine())) {
                            if (-not [string]::IsNullOrWhiteSpace($line)) { [void]$newLines.Add($line) }
                        }
                        $offset = $fs.Position
                    } finally {
                        if ($sr) { try { $sr.Dispose() } catch { $null = $_ } }
                        if ($fs) { try { $fs.Dispose() } catch { $null = $_ } }
                    }

                    foreach ($line in $newLines) {
                        $m = [regex]::Match($line, $alertPattern)
                        if (-not $m.Success) { continue }

                        $sid = $m.Groups['sid'].Value
                        $msg = $m.Groups['msg'].Value.Trim()
                        $prio = if ($m.Groups['prio'].Success) { [int]$m.Groups['prio'].Value } else { 3 }
                        $proto = $m.Groups['proto'].Value.Trim()
                        $srcSafe = Protect-SnortEndpoint -Endpoint $m.Groups['src'].Value.Trim()
                        $dstSafe = Protect-SnortEndpoint -Endpoint $m.Groups['dst'].Value.Trim()

                        $cooldown = if ($sid -in @('1000060', '1000061', '1000062')) { $DiscoveryCooldownSeconds } else { $DefaultCooldownSeconds }
                        $now = Get-Date

                        $last = $lastSentBySid[$sid]
                        if ($last -and (($now - $last).TotalSeconds -lt $cooldown)) {
                            $suppressedBySid[$sid] = ([int]$suppressedBySid[$sid]) + 1
                            continue
                        }

                        # Backoff breve tras fallo de Tor: no bloquear el bucle 20 s por cada alerta acumulada.
                        # Los eventos nuevos se encolan en disco para no perderlos entre reintentos.
                        if ($now -lt $torBackoffUntil) {
                            $suppressedBySid[$sid] = [Math]::Min($script:SuppressedCap, ([int]$suppressedBySid[$sid]) + 1)
                            $pendingDuringBackoff++
                            $queuedPayload = New-SnortNtfyPayload -Msg $msg -Prio $prio -Proto $proto -SrcSafe $srcSafe -DstSafe $dstSafe -Sid $sid -SupCount ([int]$suppressedBySid[$sid])
                            Add-NotifyQueueEvent -Path $QueueFile -Title $queuedPayload.Title -Body $queuedPayload.Body -Priority $queuedPayload.Priority -Tags $queuedPayload.Tags -Sid $sid -Prio $prio -Source 'tor-backoff'
                            # F-14 (4j): el contador ya viaja en el cuerpo encolado; se equilibra a 0.
                            $suppressedBySid[$sid] = 0
                            if (($pendingDuringBackoff % 5) -eq 1) {
                                Write-NotifyLog 'WARN' ("Tor en backoff hasta {0:HH:mm:ss}Z; eventos pendientes={1}; encolados fail-closed sin fallback directo." -f $torBackoffUntil.ToUniversalTime(), $pendingDuringBackoff)
                            }
                            continue
                        }

                        # Limite global de rafagas: maximo 6 envios en 15s entre distintos SIDs
                        $cutoffBurst = $now.AddSeconds(-15)
                        for ($i = $recentSendTimestamps.Count - 1; $i -ge 0; $i--) {
                            if ($recentSendTimestamps[$i] -lt $cutoffBurst) { $recentSendTimestamps.RemoveAt($i) }
                        }
                        if ($recentSendTimestamps.Count -ge 6) {
                            $suppressedBySid[$sid] = ([int]$suppressedBySid[$sid]) + 1
                            continue
                        }

                        $supCount = [int]$suppressedBySid[$sid]
                        $suppressedBySid[$sid] = 0
                        $payload = New-SnortNtfyPayload -Msg $msg -Prio $prio -Proto $proto -SrcSafe $srcSafe -DstSafe $dstSafe -Sid $sid -SupCount $supCount
                        $title = $payload.Title
                        $body = $payload.Body
                        $ntfyPrio = $payload.Priority
                        $ntfyTags = $payload.Tags
                        $supNote = if ($supCount -gt 0) { " (+$supCount eventos agrupados)" } else { '' }
                        $push = Send-SnortNtfyPush -Title $title -Body $body -Priority $ntfyPrio -Tags $ntfyTags -Config $cfg
                        if ($push.Sent) {
                            if ($push.Fallback) {
                                Write-NotifyLog 'WARN' "Fallback https-direct por fallo Tor ($($push.Error)); IP real expuesta al destino ntfy."
                            }
                            $lastSentBySid[$sid] = $now
                            [void]$recentSendTimestamps.Add($now)
                            $pendingDuringBackoff = 0
                            Write-NotifyLog 'ALERT' "Push enviado ($($push.Transport)) SID=$sid Prio=$prio $srcSafe->$dstSafe$supNote"
                        } else {
                            # Preservar contadores agrupados y encolar el evento en disco (fail-closed).
                            $suppressedBySid[$sid] = [Math]::Min($script:SuppressedCap, ([int]$suppressedBySid[$sid]) + 1 + $supCount)
                            $torBackoffUntil = $now.AddSeconds($script:TorBackoffSeconds)
                            $pendingDuringBackoff++
                            Add-NotifyQueueEvent -Path $QueueFile -Title $title -Body $body -Priority $ntfyPrio -Tags $ntfyTags -Sid $sid -Prio $prio -Source $push.Transport
                            if ($push.TorBlocked) {
                                Write-NotifyLog 'WARN' "Envio por Tor fallido ($($push.Error)); fail-closed activo (sin fallback https-direct). Evento SID=$sid encolado; suppressedBySid[$sid]=$($suppressedBySid[$sid]). Backoff ${script:TorBackoffSeconds}s; eventos pendientes=$pendingDuringBackoff."
                            } else {
                                Write-NotifyLog 'WARN' "Error enviando push SID=$sid ($($push.Transport)): $($push.Error); evento encolado fail-closed, suppressedBySid[$sid]=$($suppressedBySid[$sid]), backoff ${script:TorBackoffSeconds}s."
                            }
                            # F-14 (4j): el evento ya esta encolado con su SupCount; equilibrar contador.
                            $suppressedBySid[$sid] = 0
                        }
                    }
                }
            }
        }
    } catch {
        Write-NotifyLog 'ERROR' "Excepcion en bucle watcher: $($_.Exception.Message)"
    }
    Start-Sleep -Milliseconds $PollMs
}
