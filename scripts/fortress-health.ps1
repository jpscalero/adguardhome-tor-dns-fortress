# ==============================================================================
# Fortress Health - funciones compartidas por watchdog y doctor
# ==============================================================================
# Codigo ASCII puro: Windows PowerShell 5.1 sin BOM puede fallar con acentos.
# No depende de nslookup ni de Resolve-DnsName (ninguno acepta -Port en Windows).
# ==============================================================================

$script:FortressDirDefault = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
$script:FortressStateMutex = $null
$script:FortressStateLockOwner = $null
$script:FortressAnalyzerMutex = $null

# Crea un mutex Global con DACL explicita: SYSTEM y Administradores con
# FullControl; LOCAL SERVICE (Snort_Notify_Watcher) con Synchronize+Modify
# porque es consumidor legitimo. BUILTIN\Users queda fuera (A4): un usuario
# estandar no debe poder abrir ni bloquear los cerrojos de estado.
# Si la DACL no se puede aplicar se lanza error explicito (sin fallback opaco).
function New-FortressSharedMutex {
    param([Parameter(Mandatory=$true)][string]$Name)
    $security = New-Object System.Security.AccessControl.MutexSecurity
    $full = [System.Security.AccessControl.MutexRights]::FullControl
    $syncModify = [System.Security.AccessControl.MutexRights]::Synchronize -bor [System.Security.AccessControl.MutexRights]::Modify
    $allow = [System.Security.AccessControl.AccessControlType]::Allow
    foreach ($sidText in @('S-1-5-18', 'S-1-5-32-544')) {
        $sid = New-Object System.Security.Principal.SecurityIdentifier($sidText)
        $rule = New-Object System.Security.AccessControl.MutexAccessRule($sid, $full, $allow)
        $security.AddAccessRule($rule)
    }
    $localServiceSid = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-19')
    $localServiceRule = New-Object System.Security.AccessControl.MutexAccessRule($localServiceSid, $syncModify, $allow)
    $security.AddAccessRule($localServiceRule)
    $created = $false
    try {
        return (New-Object System.Threading.Mutex($false, $Name, [ref]$created, $security))
    } catch {
        throw ('No se pudo crear el mutex {0} con DACL explicita: {1}' -f $Name, $_.Exception.Message)
    }
}

# Cerrojo global entre sesiones (SYSTEM, tareas S4U y consola) para cambios de
# DNS, firewall, AdGuardHome.yaml y servicios. Local\ no coordina sesiones.
function Enter-FortressStateLock {
    param([int]$TimeoutMs = 15000)
    try {
        $currentThread = [System.Threading.Thread]::CurrentThread.ManagedThreadId
        if ($script:FortressStateMutex) {
            # Reentrada solo si el mutex ya pertenece a este mismo hilo; otro hilo
            # del proceso no puede apropiarse de un mutex que no libero.
            if ($script:FortressStateLockOwner -eq $currentThread) { return $true }
            return $false
        }
        $mutex = New-FortressSharedMutex -Name 'Global\FortressStateLock'
        $acquired = $false
        try { $acquired = $mutex.WaitOne($TimeoutMs) } catch [System.Threading.AbandonedMutexException] { $acquired = $true } catch { $acquired = $false }
        if ($acquired) {
            $script:FortressStateMutex = $mutex
            $script:FortressStateLockOwner = $currentThread
            return $true
        }
        $mutex.Dispose()
        return $false
    } catch {
        return $false
    }
}

function Exit-FortressStateLock {
    try {
        if (-not $script:FortressStateMutex) { return }
        $currentThread = [System.Threading.Thread]::CurrentThread.ManagedThreadId
        if (($null -ne $script:FortressStateLockOwner) -and ($script:FortressStateLockOwner -ne $currentThread)) {
            # Solo el hilo propietario puede liberar; nunca se libera dos veces.
            return
        }
        try { $script:FortressStateMutex.ReleaseMutex() } catch { $null = $_ }
        try { $script:FortressStateMutex.Dispose() } catch { $null = $_ }
        $script:FortressStateMutex = $null
        $script:FortressStateLockOwner = $null
    } catch { $null = $_ }
}

function ConvertTo-FortressIpv6Policy {
    param(
        $RawValue,
        [bool]$HasValue = $true,
        [bool]$ReadError = $false
    )
    if ($ReadError) {
        return [pscustomobject]@{ Policy = 'Unknown'; Disabled = $false; Known = $false; Value = 'read-error' }
    }
    if (-not $HasValue) {
        return [pscustomobject]@{ Policy = 'Enabled'; Disabled = $false; Known = $true; Value = 'absent' }
    }
    if ($null -eq $RawValue) {
        # null significa valor ausente/por defecto: IPv6 habilitado.
        return [pscustomobject]@{ Policy = 'Enabled'; Disabled = $false; Known = $true; Value = 'null' }
    }
    try {
        $n = [int64]$RawValue
    } catch {
        return [pscustomobject]@{ Policy = 'Unknown'; Disabled = $false; Known = $false; Value = 'invalid' }
    }
    if ($n -lt 0) {
        if ($n -lt -2147483648) {
            return [pscustomobject]@{ Policy = 'Unknown'; Disabled = $false; Known = $false; Value = 'invalid' }
        }
        $n = $n + 4294967296
    }
    if ($n -gt [int64]4294967295) {
        return [pscustomobject]@{ Policy = 'Unknown'; Disabled = $false; Known = $false; Value = 'invalid' }
    }
    $u = [uint32]$n
    $label = ('0x{0:X8}' -f $u)
    # 255 (0xFF) y -1/0xFFFFFFFF deshabilitan IPv6 por politica. 0 y 0x20
    # (preferir IPv4) NO lo deshabilitan. Se compara con uint32 explicito
    # porque 0xFFFFFFFF es Int32 -1 en PowerShell 5.1.
    $disabled = (($u -eq [uint32]255) -or ($u -eq [uint32]::MaxValue))
    return [pscustomobject]@{
        Policy = $(if ($disabled) { 'Disabled' } else { 'Enabled' })
        Disabled = $disabled
        Known = $true
        Value = $label
    }
}

function Get-FortressIpv6Status {
    param(
        [string]$AdGuardDir = $script:FortressDirDefault,
        [int]$DnsPort = 53,
        [int]$ProbeTimeoutMs = 4000
    )
    $null = $AdGuardDir
    $result = [ordered]@{
        Status = 'Unknown'
        Policy = 'Unknown'
        DisabledByPolicy = $false
        DisabledComponents = $null
        HasIpv6Address = $false
        HasGlobalIpv6 = $false
        AdGuardListeningOnV6 = $false
        DnsResolutionV6 = $false
        ShouldUseLoopback = $false
        Detail = ''
    }
    $raw = $null
    $hasValue = $false
    $readError = $false
    try {
        $reg = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters' -ErrorAction Stop
        if ($null -ne $reg) {
            $names = @($reg.PSObject.Properties | ForEach-Object { $_.Name })
            if ($names -contains 'DisabledComponents') {
                $hasValue = $true
                $raw = $reg.DisabledComponents
            }
        }
    } catch [System.Management.Automation.ItemNotFoundException] {
        $hasValue = $false
    } catch [System.Management.Automation.PSArgumentException] {
        $hasValue = $false
    } catch {
        $readError = $true
        $result.Detail = 'No se pudo leer DisabledComponents: ' + $_.Exception.Message
    }
    $policy = ConvertTo-FortressIpv6Policy -RawValue $raw -HasValue $hasValue -ReadError $readError
    $result.Policy = $policy.Policy
    $result.DisabledByPolicy = [bool]$policy.Disabled
    $result.DisabledComponents = $policy.Value
    if (-not $policy.Known) {
        $result.Status = 'Unknown'
        if (-not $result.Detail) { $result.Detail = 'Valor de DisabledComponents no reconocido.' }
        return [pscustomobject]$result
    }
    if ($policy.Disabled) {
        $result.Status = 'Disabled'
        return [pscustomobject]$result
    }

    try {
        $v6Addrs = @(Get-NetIPAddress -AddressFamily IPv6 -ErrorAction Stop | Where-Object {
            $_.IPAddress -and $_.IPAddress -ne '::1' -and $_.InterfaceAlias -notlike 'Loopback*' -and $_.AddressState -notin @('Tentative', 'Duplicate')
        })
    } catch {
        $result.Status = 'Unknown'
        $result.Detail = 'No se pudo consultar la pila IPv6: ' + $_.Exception.Message
        return [pscustomobject]$result
    }
    $globalAddrs = @($v6Addrs | Where-Object { $_.IPAddress -notlike 'fe80:*' -and $_.IPAddress -notlike 'fc*' -and $_.IPAddress -notlike 'fd*' })
    $result.HasIpv6Address = ($v6Addrs.Count -gt 0)
    $result.HasGlobalIpv6 = ($globalAddrs.Count -gt 0)
    if (-not $result.HasIpv6Address) {
        $result.Status = 'EnabledNoConnectivity'
        $result.Detail = 'IPv6 habilitado por politica pero sin direcciones IPv6 en adaptadores.'
        return [pscustomobject]$result
    }

    $adguardListening = $false
    try {
        $aghPids = @(Get-Process -Name 'AdGuardHome' -ErrorAction SilentlyContinue | ForEach-Object { [int]$_.Id })
        $eps = @(Get-NetUDPEndpoint -LocalPort $DnsPort -ErrorAction Stop | Where-Object { $_.LocalAddress -in @('::1', '::') })
        if ($aghPids.Count -gt 0) {
            $eps = @($eps | Where-Object { $aghPids -contains [int]$_.OwningProcess })
        } else {
            $eps = @()
        }
        $adguardListening = ($eps.Count -gt 0)
    } catch {
        $adguardListening = $false
        $result.Detail = 'No se pudo comprobar el socket IPv6 de AdGuard: ' + $_.Exception.Message
    }
    $result.AdGuardListeningOnV6 = $adguardListening

    $dnsOk = $false
    if ($adguardListening) {
        try {
            if (Get-Command Test-FortressDnsQuery -ErrorAction SilentlyContinue) {
                $probe = Test-FortressDnsQuery -Name 'example.com' -Server '::1' -Port $DnsPort -TimeoutMs $ProbeTimeoutMs
                $dnsOk = [bool]($probe -and $probe.Success)
            }
        } catch {
            $dnsOk = $false
        }
    }
    $result.DnsResolutionV6 = $dnsOk
    $result.ShouldUseLoopback = [bool]($adguardListening -and $dnsOk)

    if ($result.HasGlobalIpv6 -and $adguardListening -and $dnsOk) {
        $result.Status = 'Operational'
        $result.Detail = 'IPv6 operativo y AdGuard resuelve DNS por ::1.'
    } else {
        $result.Status = 'Partial'
        if (-not $result.HasGlobalIpv6) {
            $result.Detail = 'IPv6 parcial: solo direcciones link-local/ULA sin conectividad global.'
        } elseif (-not $adguardListening) {
            $result.Detail = 'IPv6 parcial: AdGuard Home no escucha en ::1 ni en ::.'
        } else {
            $result.Detail = 'IPv6 parcial: AdGuard escucha en IPv6 pero la resolucion DNS por ::1 fallo.'
        }
    }
    return [pscustomobject]$result
}

function Get-FortressDir {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    return $AdGuardDir
}

function Test-FortressTcpPort {
    param(
        [string]$Server = '127.0.0.1',
        [int]$Port = 53,
        [int]$TimeoutMs = 1500
    )
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $async = $client.BeginConnect($Server, $Port, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { return $false }
        $client.EndConnect($async)
        return [bool]$client.Connected
    } catch {
        return $false
    } finally {
        if ($client) { try { $client.Close() } catch { } }
    }
}

function Read-FortressExact {
    param(
        [System.IO.Stream]$Stream,
        [int]$Count,
        [int]$TimeoutMs = 5000
    )
    $Stream.ReadTimeout = $TimeoutMs
    $buffer = New-Object byte[] $Count
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($buffer, $offset, $Count - $offset)
        if ($read -le 0) { throw 'Conexion cerrada antes de completar la lectura.' }
        $offset += $read
    }
    return ,$buffer
}

function Test-FortressDnsQuery {
    param(
        [string]$Name = 'example.com',
        [string]$Server = '127.0.0.1',
        [int]$Port = 53,
        [int]$TimeoutMs = 12000,
        [switch]$Tcp
    )
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $transport = if ($Tcp) { 'tcp' } else { 'udp' }
    try {
        $id = Get-Random -Minimum 1 -Maximum 65535
        $q = New-Object System.Collections.Generic.List[byte]
        $q.Add([byte](($id -shr 8) -band 0xff))
        $q.Add([byte]($id -band 0xff))
        $q.Add(0x01); $q.Add(0x00)  # flags: RD
        $q.Add(0x00); $q.Add(0x01)  # QDCOUNT
        $q.Add(0x00); $q.Add(0x00)  # ANCOUNT
        $q.Add(0x00); $q.Add(0x00)  # NSCOUNT
        $q.Add(0x00); $q.Add(0x00)  # ARCOUNT
        foreach ($label in $Name.TrimEnd('.').Split('.')) {
            $bytes = [System.Text.Encoding]::ASCII.GetBytes($label)
            if ($bytes.Length -lt 1 -or $bytes.Length -gt 63) { throw 'Etiqueta DNS invalida.' }
            $q.Add([byte]$bytes.Length)
            foreach ($b in $bytes) { $q.Add($b) }
        }
        $q.Add(0x00)
        $q.Add(0x00); $q.Add(0x01)  # QTYPE A
        $q.Add(0x00); $q.Add(0x01)  # QCLASS IN
        $query = $q.ToArray()

        if ($Tcp) {
            $client = New-Object System.Net.Sockets.TcpClient
            try {
                $async = $client.BeginConnect($Server, $Port, $null, $null)
                if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { throw 'Timeout TCP.' }
                $client.EndConnect($async)
                $stream = $client.GetStream()
                $stream.ReadTimeout = $TimeoutMs
                $stream.WriteTimeout = $TimeoutMs
                $queryLength = [int]$query.Length
                $lengthBytes = New-Object byte[] 2
                $lengthBytes[0] = [byte](($queryLength -shr 8) -band 0xff)
                $lengthBytes[1] = [byte]($queryLength -band 0xff)
                $stream.Write($lengthBytes, 0, 2)
                $stream.Write($query, 0, $query.Length)
                $stream.Flush()
                $prefix = Read-FortressExact -Stream $stream -Count 2 -TimeoutMs $TimeoutMs
                $responseLength = ([int]$prefix[0] * 256) + [int]$prefix[1]
                if ($responseLength -lt 12 -or $responseLength -gt 65535) { throw 'Longitud DNS TCP invalida.' }
                $response = Read-FortressExact -Stream $stream -Count $responseLength -TimeoutMs $TimeoutMs
            } finally {
                if ($client) { try { $client.Close() } catch { } }
            }
        } else {
            $udp = New-Object System.Net.Sockets.UdpClient
            try {
                $udp.Client.ReceiveTimeout = $TimeoutMs
                $udp.Connect($Server, $Port)
                [void]$udp.Send($query, $query.Length)
                $remote = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
                $response = $udp.Receive([ref]$remote)
            } finally {
                if ($udp) { try { $udp.Close() } catch { } }
            }
        }

        if (-not $response -or $response.Length -lt 12) { throw 'Respuesta DNS demasiado corta.' }
        $b0 = [int]$response[0]; $b1 = [int]$response[1]
        $b2 = [int]$response[2]; $b3 = [int]$response[3]
        $b6 = [int]$response[6]; $b7 = [int]$response[7]
        $responseId = ($b0 * 256) + $b1
        if ($responseId -ne $id) { throw 'ID DNS no coincide.' }
        $flags = ($b2 * 256) + $b3
        $rcode = $flags -band 15
        $answers = ($b6 * 256) + $b7
        $sw.Stop()
        $errorText = if ($rcode -eq 0) { $null } else { 'DNS RCODE ' + $rcode }
        return [pscustomobject]@{
            Success = ($rcode -eq 0 -and $answers -gt 0)
            Name = $Name
            Server = $Server
            Port = $Port
            Transport = $transport
            RCode = $rcode
            Answers = $answers
            Bytes = $response.Length
            ElapsedMs = $sw.ElapsedMilliseconds
            Error = $errorText
        }
    } catch {
        $sw.Stop()
        return [pscustomobject]@{
            Success = $false
            Name = $Name
            Server = $Server
            Port = $Port
            Transport = $transport
            RCode = $null
            Answers = 0
            Bytes = 0
            ElapsedMs = $sw.ElapsedMilliseconds
            Error = $_.Exception.Message
        }
    }
}

function Test-FortressTorExit {
    param(
        [string]$SocksHost = '127.0.0.1',
        [int]$SocksPort = 9050,
        [string]$TargetHost = 'example.com',
        [int]$TargetPort = 80,
        [int]$TimeoutMs = 20000
    )
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $client = $null
    $stream = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $async = $client.BeginConnect($SocksHost, $SocksPort, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { throw 'Timeout conectando a SOCKS5.' }
        $client.EndConnect($async)
        $client.ReceiveTimeout = $TimeoutMs
        $client.SendTimeout = $TimeoutMs
        $stream = $client.GetStream()
        $greeting = [byte[]](0x05, 0x01, 0x00)
        $stream.Write($greeting, 0, $greeting.Length)
        $reply = Read-FortressExact -Stream $stream -Count 2 -TimeoutMs $TimeoutMs
        if ($reply[0] -ne 0x05 -or $reply[1] -ne 0x00) { throw 'SOCKS5 rechazo el metodo sin autenticacion.' }

        $hostBytes = [System.Text.Encoding]::ASCII.GetBytes($TargetHost)
        if ($hostBytes.Length -gt 255) { throw 'Destino SOCKS5 demasiado largo.' }
        $request = New-Object System.Collections.Generic.List[byte]
        $request.Add(0x05); $request.Add(0x01); $request.Add(0x00); $request.Add(0x03)
        $request.Add([byte]$hostBytes.Length)
        foreach ($b in $hostBytes) { $request.Add($b) }
        $request.Add([byte](($TargetPort -shr 8) -band 0xff))
        $request.Add([byte]($TargetPort -band 0xff))
        $requestBytes = $request.ToArray()
        $stream.Write($requestBytes, 0, $requestBytes.Length)
        $head = Read-FortressExact -Stream $stream -Count 4 -TimeoutMs $TimeoutMs
        if ($head[0] -ne 0x05) { throw 'Respuesta SOCKS5 invalida.' }
        if ($head[1] -ne 0x00) { throw ('SOCKS5 CONNECT rechazado (codigo ' + $head[1] + ').') }
        $atyp = $head[3]
        if ($atyp -eq 0x01) {
            [void](Read-FortressExact -Stream $stream -Count 4 -TimeoutMs $TimeoutMs)
        } elseif ($atyp -eq 0x04) {
            [void](Read-FortressExact -Stream $stream -Count 16 -TimeoutMs $TimeoutMs)
        } elseif ($atyp -eq 0x03) {
            $len = Read-FortressExact -Stream $stream -Count 1 -TimeoutMs $TimeoutMs
            [void](Read-FortressExact -Stream $stream -Count ([int]$len[0]) -TimeoutMs $TimeoutMs)
        } else {
            throw 'SOCKS5 ATYP desconocido.'
        }
        [void](Read-FortressExact -Stream $stream -Count 2 -TimeoutMs $TimeoutMs)

        if ($TargetPort -eq 80) {
            $http = [System.Text.Encoding]::ASCII.GetBytes("GET / HTTP/1.0`r`nHost: $TargetHost`r`nConnection: close`r`n`r`n")
            $stream.Write($http, 0, $http.Length)
            $stream.Flush()
            $buffer = New-Object byte[] 256
            $read = $stream.Read($buffer, 0, $buffer.Length)
            if ($read -le 0) { throw 'Sin respuesta HTTP a traves de Tor.' }
            $text = [System.Text.Encoding]::ASCII.GetString($buffer, 0, $read)
            if ($text -notmatch '^HTTP/') { throw 'Respuesta HTTP invalida a traves de Tor.' }
        }
        $sw.Stop()
        return [pscustomobject]@{
            Success = $true
            Target = "$TargetHost`:$TargetPort"
            ElapsedMs = $sw.ElapsedMilliseconds
            Error = $null
        }
    } catch {
        $sw.Stop()
        return [pscustomobject]@{
            Success = $false
            Target = "$TargetHost`:$TargetPort"
            ElapsedMs = $sw.ElapsedMilliseconds
            Error = $_.Exception.Message
        }
    } finally {
        if ($stream) { try { $stream.Dispose() } catch { } }
        if ($client) { try { $client.Close() } catch { } }
    }
}

function Get-FortressJsonFile {
    param([string]$Path)
    try {
        if (-not (Test-Path $Path)) { return $null }
        $raw = Get-Content -Path $Path -Raw -ErrorAction Stop
        if (-not $raw) { return $null }
        return ($raw | ConvertFrom-Json -ErrorAction Stop)
    } catch {
        return $null
    }
}

function Write-FortressTextAtomic {
    param([string]$Path, [string]$Content)
    if (-not $Path) { throw 'Ruta de escritura vacia.' }
    $dir = Split-Path -Parent $Path
    if ($dir -and (-not (Test-Path -LiteralPath $dir))) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $tmp = $Path + '.' + $PID + '.' + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.tmp'
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    try {
        [System.IO.File]::WriteAllText($tmp, $Content, $utf8)
        if (-not (Test-Path -LiteralPath $Path)) {
            Move-Item -LiteralPath $tmp -Destination $Path -Force -ErrorAction Stop
        } else {
            try {
                [System.IO.File]::Replace($tmp, $Path, $null, $true)
            } catch {
                # B3/C3: fallback transaccional. Nunca se borra $Path antes de tener
                # el temporal colocado: se mueve el original a .bak, se coloca el
                # temporal y solo entonces se elimina el .bak. Si falla, se restaura
                # el original y se propaga el error (nunca se silencia).
                $backup = $Path + '.bak-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
                Move-Item -LiteralPath $Path -Destination $backup -Force -ErrorAction Stop
                try {
                    Move-Item -LiteralPath $tmp -Destination $Path -Force -ErrorAction Stop
                } catch {
                    if (-not (Test-Path -LiteralPath $Path)) {
                        try { Move-Item -LiteralPath $backup -Destination $Path -Force -ErrorAction Stop } catch { $null = $_ }
                    }
                    throw
                }
                Remove-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue
            }
        }
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}

# A5: lock propio del analyzer. Nunca comparte Global\FortressWatchdog, que
# watchdog.ps1 retiene durante toda la vida del daemon.
function Enter-FortressAnalyzerLock {
    param([int]$TimeoutMs = 15000, [string]$MutexName = 'Global\FortressAnalyzer')
    if ($script:FortressAnalyzerMutex) { return $true }
    try {
        $mutex = New-FortressSharedMutex -Name $MutexName
        $got = $false
        try { $got = $mutex.WaitOne($TimeoutMs) } catch [System.Threading.AbandonedMutexException] { $got = $true } catch { $got = $false }
        if ($got) {
            $script:FortressAnalyzerMutex = $mutex
            return $true
        }
        $mutex.Dispose()
        return $false
    } catch {
        return $false
    }
}

function Exit-FortressAnalyzerLock {
    try {
        if ($script:FortressAnalyzerMutex) {
            try { $script:FortressAnalyzerMutex.ReleaseMutex() } catch { $null = $_ }
            try { $script:FortressAnalyzerMutex.Dispose() } catch { $null = $_ }
            $script:FortressAnalyzerMutex = $null
        }
    } catch { $null = $_ }
}

# A1: rechaza scripts de Snort escribibles por no administradores o con ACEs
# ajenas a SYSTEM/Administradores, mirando tambien el directorio padre.
# Rechaza SIDs no privilegiados con bits de escritura en archivo hoja o directorio padre.
function Assert-SnortScriptNotUserWritable {
    param([string]$Path)
    if (-not $Path -or (-not (Test-Path -LiteralPath $Path -PathType Leaf))) {
        throw ('No existe el script requerido: ' + $Path)
    }
    if ([System.IO.Path]::GetExtension($Path) -ine '.ps1') {
        throw ('El script de Snort debe ser .ps1: ' + $Path)
    }
    $writeBits = [System.Security.AccessControl.FileSystemRights]::Write -bor `
        [System.Security.AccessControl.FileSystemRights]::Delete -bor `
        [System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor `
        [System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor `
        [System.Security.AccessControl.FileSystemRights]::TakeOwnership
    $privileged = @('S-1-5-18', 'S-1-5-32-544')
    $fileAcl = Get-Acl -LiteralPath $Path -ErrorAction Stop
    foreach ($rule in @($fileAcl.Access)) {
        if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
        $sid = ''
        try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sid = [string]$rule.IdentityReference }
        if ($sid -notin $privileged) {
            if (($rule.FileSystemRights -band $writeBits) -ne 0) {
                throw ('El script de Snort ' + $Path + ' tiene write para SID no privilegiado ' + $sid + '; se rechaza.')
            }
        }
    }
    $parent = Split-Path -Parent $Path
    if ($parent -and (Test-Path -LiteralPath $parent -PathType Container)) {
        $parentAcl = Get-Acl -LiteralPath $parent -ErrorAction Stop
        foreach ($rule in @($parentAcl.Access)) {
            if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
            $sid = ''
            try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sid = [string]$rule.IdentityReference }
            if ($sid -in $privileged) { continue }
            if ($sid -in @('S-1-5-19', 'S-1-5-20', 'S-1-5-6')) {
                if (($rule.FileSystemRights -band $writeBits) -ne 0) {
                    throw ('El directorio padre de ' + $Path + ' es modificable por un SID de servicio (' + $sid + '); se rechaza.')
                }
                continue
            }
            if (($rule.FileSystemRights -band $writeBits) -ne 0) {
                throw ('El directorio padre de ' + $Path + ' es modificable por un SID no privilegiado (' + $sid + '); se rechaza.')
            }
        }
    }
    return $Path
}

# A3: plan de ACL de C:\Snort. SYSTEM/Administradores Full en todo el arbol;
# LOCAL SERVICE solo RX en bin/etc y scripts propios, y Modify solo en
# log\notify y state. Nunca Modify sobre bin\snort.exe ni scripts de SYSTEM.
function Get-FortressSnortAclPlan {
    param([string]$SnortDir)
    if (-not $SnortDir) { throw 'SnortDir vacio para el plan de ACL.' }
    $root = $SnortDir.TrimEnd('\')
    $privFull = @('*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F')
    $removeAll = @('*S-1-5-32-545', '*S-1-5-11', '*S-1-1-0', '*S-1-5-4', '*S-1-5-6', '*S-1-5-19', '*S-1-5-20')
    $ops = New-Object System.Collections.Generic.List[object]
    $ops.Add(@{ Name = 'root'; Path = $root; Mode = 'tree'; LocalAccess = 'none'; Optional = $false; Args = @($root, '/inheritance:r', '/remove:g') + $removeAll + @('/grant:r') + $privFull + @('/T', '/C') })
    foreach ($sub in @('bin', 'etc')) {
        $p = Join-Path $root $sub
        $ops.Add(@{ Name = $sub; Path = $p; Mode = 'tree'; LocalAccess = 'RX'; Optional = $false; Args = @($p, '/inheritance:r', '/remove:g') + $removeAll + @('/grant:r') + $privFull + @('*S-1-5-19:(OI)(CI)RX', '/T', '/C') })
    }
    foreach ($sub in @('log\notify', 'state')) {
        $p = Join-Path $root $sub
        $name = if ($sub -like '*notify*') { 'log_notify' } else { 'state' }
        $ops.Add(@{ Name = $name; Path = $p; Mode = 'tree'; LocalAccess = 'M'; Optional = $false; Args = @($p, '/inheritance:r', '/remove:g') + $removeAll + @('/grant:r') + $privFull + @('*S-1-5-19:(OI)(CI)M', '/T', '/C') })
    }
    foreach ($item in @(
        @{ Name = 'alert'; Rel = 'log\alert.ids'; LocalAccess = 'R'; Rights = '*S-1-5-19:R'; Optional = $true },
        @{ Name = 'notify_env'; Rel = 'etc\notify.env'; LocalAccess = 'R'; Rights = '*S-1-5-19:R'; Optional = $true },
        @{ Name = 'snort_notify_ps1'; Rel = 'snort-notify.ps1'; LocalAccess = 'RX'; Rights = '*S-1-5-19:RX'; Optional = $false },
        @{ Name = 'fortress_health_ps1'; Rel = 'fortress-health.ps1'; LocalAccess = 'RX'; Rights = '*S-1-5-19:RX'; Optional = $false }
    )) {
        $p = Join-Path $root $item.Rel
        $ops.Add(@{ Name = $item.Name; Path = $p; Mode = 'file'; LocalAccess = $item.LocalAccess; Optional = [bool]$item.Optional; Args = @($p, '/inheritance:r', '/remove:g') + $removeAll + @('/grant:r') + $privFull + @($item.Rights) })
    }
    return $ops.ToArray()
}

function Get-FortressAclSidRights {
    param([string]$Path)
    $acl = Get-Acl -LiteralPath $Path -ErrorAction Stop
    $map = @{}
    foreach ($rule in @($acl.Access)) {
        if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
        $sid = ''
        try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sid = [string]$rule.IdentityReference }
        if (-not $map.ContainsKey($sid)) { $map[$sid] = [int]$rule.FileSystemRights }
        else { $map[$sid] = [int]$map[$sid] -bor [int]$rule.FileSystemRights }
    }
    return [pscustomobject]@{ Protected = [bool]$acl.AreAccessRulesProtected; Rights = $map }
}

function Assert-FortressSnortAcl {
    param([string]$SnortDir)
    $root = $SnortDir.TrimEnd('\')
    $expectations = @(
        @{ Label = 'root'; Path = $root; Local = 'none'; Optional = $false },
        @{ Label = 'bin'; Path = (Join-Path $root 'bin'); Local = 'RX'; Optional = $false },
        @{ Label = 'bin_snort'; Path = (Join-Path $root 'bin\snort.exe'); Local = 'RX'; Optional = $false },
        @{ Label = 'etc'; Path = (Join-Path $root 'etc'); Local = 'RX'; Optional = $false },
        @{ Label = 'notify_env'; Path = (Join-Path $root 'etc\notify.env'); Local = 'R'; Optional = $true },
        @{ Label = 'log'; Path = (Join-Path $root 'log'); Local = 'none'; Optional = $false },
        @{ Label = 'log_notify'; Path = (Join-Path $root 'log\notify'); Local = 'M'; Optional = $false },
        @{ Label = 'state'; Path = (Join-Path $root 'state'); Local = 'M'; Optional = $false },
        @{ Label = 'alert'; Path = (Join-Path $root 'log\alert.ids'); Local = 'R'; Optional = $true },
        @{ Label = 'snort_notify_ps1'; Path = (Join-Path $root 'snort-notify.ps1'); Local = 'RX'; Optional = $false },
        @{ Label = 'fortress_health_ps1'; Path = (Join-Path $root 'fortress-health.ps1'); Local = 'RX'; Optional = $false },
        @{ Label = 'snort_logrotate_ps1'; Path = (Join-Path $root 'snort-logrotate.ps1'); Local = 'none'; Optional = $true },
        @{ Label = 'snort_health_ps1'; Path = (Join-Path $root 'snort-health.ps1'); Local = 'none'; Optional = $true }
    )
    $writeMask = [int]([System.Security.AccessControl.FileSystemRights]::Write -bor [System.Security.AccessControl.FileSystemRights]::Delete -bor [System.Security.AccessControl.FileSystemRights]::DeleteSubdirectoriesAndFiles -bor [System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [System.Security.AccessControl.FileSystemRights]::TakeOwnership)
    $privMask = [int]([System.Security.AccessControl.FileSystemRights]::ChangePermissions -bor [System.Security.AccessControl.FileSystemRights]::TakeOwnership)
    $localSid = 'S-1-5-19'
    foreach ($exp in $expectations) {
        if (-not (Test-Path -LiteralPath $exp.Path)) {
            if ($exp.Optional) { continue }
            throw ('Falta ruta critica de Snort para verificar ACL: ' + $exp.Path)
        }
        $info = Get-FortressAclSidRights -Path $exp.Path
        if (-not $info.Protected) { throw ('La herencia de ACL sigue activa en ' + $exp.Label + ' (' + $exp.Path + ').') }
        foreach ($sid in @($info.Rights.Keys)) {
            if ($sid -notin @('S-1-5-18', 'S-1-5-32-544', $localSid)) { throw ('SID no permitido en ' + $exp.Label + ': ' + $sid) }
        }
        if (-not $info.Rights.ContainsKey('S-1-5-18') -or -not $info.Rights.ContainsKey('S-1-5-32-544')) { throw ('Faltan ACE de SYSTEM/Administradores en ' + $exp.Label) }
        $localRights = 0
        if ($info.Rights.ContainsKey($localSid)) { $localRights = [int]$info.Rights[$localSid] }
        if ($exp.Local -eq 'none') {
            if ($localRights -ne 0) { throw ('LOCAL SERVICE no debe tener permisos en ' + $exp.Label + ' (' + $exp.Path + ').') }
        } elseif ($exp.Local -eq 'M') {
            if (($localRights -band [int][System.Security.AccessControl.FileSystemRights]::Write) -eq 0) { throw ('LOCAL SERVICE necesita Modify en ' + $exp.Label + '.') }
            if (($localRights -band [int][System.Security.AccessControl.FileSystemRights]::Delete) -eq 0) { throw ('LOCAL SERVICE necesita Modify (Delete) en ' + $exp.Label + '.') }
            if (($localRights -band $privMask) -ne 0) { throw ('LOCAL SERVICE tiene permisos excesivos en ' + $exp.Label + '.') }
        } else {
            if (($localRights -band $writeMask) -ne 0) { throw ('LOCAL SERVICE tiene permisos de escritura en ' + $exp.Label + ' (' + $exp.Path + ').') }
            if (($localRights -band [int][System.Security.AccessControl.FileSystemRights]::Read) -eq 0) { throw ('LOCAL SERVICE necesita lectura en ' + $exp.Label + '.') }
        }
    }
}

# A3: aplica ACL exacta a una ruta. En directorios usa (OI)(CI) y en
# archivos permisos sin flags de herencia (icacls con (OI)(CI) + /T deja a los
# archivos sin ACE). Sin /T: cada ruta se procesa individualmente.
function Set-FortressPathAcl {
    param([string]$Path, [string]$LocalAccess = 'none')
    $removeAll = @('*S-1-5-32-545', '*S-1-5-11', '*S-1-1-0', '*S-1-5-4', '*S-1-5-6', '*S-1-5-19', '*S-1-5-20')
    $isDir = Test-Path -LiteralPath $Path -PathType Container
    if ($isDir) {
        $grants = @('*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F')
    } else {
        $grants = @('*S-1-5-18:F', '*S-1-5-32-544:F')
    }
    if ($LocalAccess -ne 'none') {
        if ($LocalAccess -eq 'M') { $rights = 'M' }
        elseif ($LocalAccess -eq 'RX') { $rights = 'RX' }
        else { $rights = 'R' }
        if ($isDir) { $grants += ('*S-1-5-19:(OI)(CI)' + $rights) }
        else { $grants += ('*S-1-5-19:' + $rights) }
    }
    $icaclsArgs = @($Path, '/inheritance:r', '/remove:g') + $removeAll + @('/grant:r') + $grants + @('/C')
    $out = (& icacls.exe @icaclsArgs 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -ne 0) { throw ('icacls fallo en ' + $Path + ' con codigo ' + $LASTEXITCODE + ': ' + $out) }
    # Retirar cualquier ACE explicita residual (ej. cuenta local/creador S-1-5-21-...)
    $allowedSids = @('S-1-5-18', 'S-1-5-32-544')
    if ($LocalAccess -ne 'none') { $allowedSids += 'S-1-5-19' }
    $aclNow = Get-Acl -LiteralPath $Path -ErrorAction Stop
    $extraSids = @()
    foreach ($rule in @($aclNow.Access)) {
        $sid = ''
        try { $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value }
        catch { $sid = [string]$rule.IdentityReference }
        if ($sid -and ($sid -notin $allowedSids) -and ($extraSids -notcontains $sid)) {
            $extraSids += $sid
        }
    }
    foreach ($sid in $extraSids) {
        $rmOut = (& icacls.exe $Path /remove:g ('*' + $sid) /remove:d ('*' + $sid) /C 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) { throw ('icacls remove fallo en ' + $Path + ' para ' + $sid + ' con codigo ' + $LASTEXITCODE + ': ' + $rmOut) }
    }
}

function Set-FortressSnortAcl {
    param([string]$SnortDir)
    $root = $SnortDir.TrimEnd('\')
    foreach ($dir in @('bin', 'etc', 'log', 'log\notify', 'state')) {
        $p = Join-Path $root $dir
        if (-not (Test-Path -LiteralPath $p -PathType Container)) { throw ('Falta directorio critico de Snort: ' + $p) }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $root 'bin\snort.exe'))) { throw ('Falta bin\snort.exe en ' + $root) }
    $ops = Get-FortressSnortAclPlan -SnortDir $root
    foreach ($op in @($ops)) {
        if ($op.Optional -and (-not (Test-Path -LiteralPath $op.Path))) { continue }
        if (-not $op.Optional -and (-not (Test-Path -LiteralPath $op.Path))) { throw ('Falta ruta critica para ACL de Snort: ' + $op.Path) }
        $targets = New-Object System.Collections.Generic.List[string]
        if ($op.Mode -eq 'tree') {
            if (-not (Test-Path -LiteralPath $op.Path -PathType Container)) { throw ('Se esperaba directorio para ACL de Snort: ' + $op.Path) }
            $targets.Add((Get-Item -LiteralPath $op.Path -Force).FullName)
            foreach ($child in @(Get-ChildItem -LiteralPath $op.Path -Recurse -Force -ErrorAction Stop)) {
                $targets.Add($child.FullName)
            }
        } else {
            $targets.Add((Get-Item -LiteralPath $op.Path -Force).FullName)
        }
        foreach ($t in $targets) {
            Set-FortressPathAcl -Path $t -LocalAccess $op.LocalAccess
        }
    }
    Assert-FortressSnortAcl -SnortDir $root
    return $true
}

function Write-FortressState {
    param(
        [hashtable]$State,
        [string]$AdGuardDir = $script:FortressDirDefault
    )
    try {
        $dataDir = Join-Path $AdGuardDir 'data'
        if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
        $path = Join-Path $dataDir 'fortress-state.json'
        $State['updatedAt'] = [DateTime]::UtcNow.ToString('o')
        $json = $State | ConvertTo-Json -Depth 10
        $tmp = $path + '.' + $PID + '.tmp'
        [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
        try {
            Move-Item -Path $tmp -Destination $path -Force -ErrorAction Stop
        } catch {
            Remove-Item -Path $tmp -Force -ErrorAction SilentlyContinue
            [System.IO.File]::WriteAllText($path, $json, (New-Object System.Text.UTF8Encoding($false)))
        }
    } catch {
        # El estado no debe tumbar el watchdog.
    }
}

function Add-FortressEvent {
    param(
        [string]$Code,
        [string]$Level = 'INFO',
        [string]$Message = '',
        [hashtable]$Data = @{},
        [string]$AdGuardDir = $script:FortressDirDefault
    )
    try {
        $dataDir = Join-Path $AdGuardDir 'data'
        if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
        $path = Join-Path $dataDir 'fortress-events.jsonl'
        if ((Test-Path $path) -and ((Get-Item $path).Length -gt 2MB)) {
            $old = $path + '.old'
            if (Test-Path $old) { Remove-Item $old -Force }
            Move-Item $path $old -Force
        }
        $eventRecord = [ordered]@{
            ts = [DateTime]::UtcNow.ToString('o')
            level = $Level
            code = $Code
            message = $Message
            data = $Data
        }
        $line = $eventRecord | ConvertTo-Json -Compress -Depth 8
        Add-Content -Path $path -Value $line -Encoding UTF8
    } catch {
        # El historial no debe tumbar el watchdog.
    }
}

function Get-FortressServiceStatus {
    param([string]$Name = 'AdGuardHome')
    try {
        $svc = Get-Service -Name $Name -ErrorAction Stop
        return [string]$svc.Status
    } catch {
        return 'ausente'
    }
}

function Get-FortressDecoyStatus {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    return Get-FortressJsonFile -Path (Join-Path $AdGuardDir 'data\decoy-status.json')
}

function Get-FortressBridgeStatus {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    return Get-FortressJsonFile -Path (Join-Path $AdGuardDir 'data\doh-bridge-status.json')
}

function Get-FortressDnsUpstreams {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    $path = Join-Path $AdGuardDir 'AdGuardHome.yaml'
    if (-not (Test-Path $path)) { return @() }
    $list = New-Object System.Collections.Generic.List[string]
    $inside = $false
    foreach ($line in (Get-Content -Path $path -ErrorAction SilentlyContinue)) {
        if ($line -match '^  upstream_dns:\s*$') { $inside = $true; continue }
        if ($inside) {
            if ($line -match '^    -\s*(.+?)\s*$') {
                $value = $matches[1].Trim().Trim("'").Trim('"')
                [void]$list.Add($value)
                continue
            }
            if ($line -match '^\S' -or $line -match '^  [A-Za-z_]+:') { break }
        }
    }
    return @($list.ToArray())
}

function Test-FortressBridgeRequired {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    return (@(Get-FortressDnsUpstreams -AdGuardDir $AdGuardDir | Where-Object { $_ -match '5336' }).Count -gt 0)
}

function Get-FortressDnsProfile {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    $envPath = Join-Path $AdGuardDir 'config\.env'
    if (Test-Path $envPath) {
        try {
            $envText = [System.IO.File]::ReadAllText($envPath)
            $p = Get-FortressEnvValue -Text $envText -Key 'DNS_PROFILE'
            if ($p) {
                $norm = $p.Trim().ToLowerInvariant()
                if ($norm -in @('tor', 'speed', 'censorship', 'privacy')) {
                    return $norm
                }
            }
        } catch { }
    }
    $ups = @(Get-FortressDnsUpstreams -AdGuardDir $AdGuardDir)
    if (@($ups | Where-Object { $_ -match '127\.0\.0\.1:5335|\[::1\]:5335' }).Count -gt 0) {
        return 'privacy'
    }
    return 'tor'
}

function Resolve-FortressUnboundExe {
    param(
        [string]$TargetDir = $script:FortressDirDefault,
        [string]$PreferredDir = ''
    )
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($PreferredDir) { [void]$candidates.Add((Join-Path $PreferredDir 'unbound.exe')) }
    [void]$candidates.Add((Join-Path $TargetDir 'unbound\unbound.exe'))
    if ($env:ProgramFiles) { [void]$candidates.Add((Join-Path $env:ProgramFiles 'Unbound\unbound.exe')) }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    try {
        $svc = Get-CimInstance Win32_Service -Filter "Name='unbound'" -ErrorAction SilentlyContinue
        if ($svc -and $svc.PathName) {
            $rawPath = $svc.PathName.Trim()
            if ($rawPath -match '^"([^"]+)"') { $rawPath = $matches[1] }
            else { $rawPath = ($rawPath -split '\s+')[0] }
            if ($rawPath -and (Test-Path $rawPath)) { return $rawPath }
        }
    } catch { }
    $cmd = Get-Command 'unbound.exe' -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -and (Test-Path $cmd.Source)) { return $cmd.Source }
    return ''
}

function Ensure-FortressProgramFirewallRule {
    param(
        [string]$Name,
        [string]$DisplayName,
        [string]$Action,
        [string]$Protocol,
        [int]$Port,
        [string]$ProgramPath
    )
    if (-not $ProgramPath -or (-not (Test-Path $ProgramPath))) { return }
    $existing = Get-NetFirewallRule -Name $Name -ErrorAction SilentlyContinue
    if ($existing) {
        $appFilter = Get-NetFirewallApplicationFilter -AssociatedNetFirewallRule $existing -ErrorAction SilentlyContinue
        if ($appFilter -and $appFilter.Program -ieq $ProgramPath) {
            if ($existing.Enabled -ne 'True') {
                Enable-NetFirewallRule -Name $Name -ErrorAction SilentlyContinue | Out-Null
            }
            return
        }
        Remove-NetFirewallRule -Name $Name -ErrorAction SilentlyContinue
    }
    New-NetFirewallRule -Name $Name -DisplayName $DisplayName -Direction Outbound -Action $Action -Protocol $Protocol -RemotePort $Port -Program $ProgramPath -Enabled True -ErrorAction SilentlyContinue | Out-Null
}

function Sync-FortressProfileFirewall {
    param(
        [string]$ProfileName = '',
        [string]$TargetDir = $script:FortressDirDefault,
        [string]$UnboundExePath = ''
    )
    if (-not $ProfileName) {
        $ProfileName = Get-FortressDnsProfile -AdGuardDir $TargetDir
    }
    $normProfile = $ProfileName.Trim().ToLowerInvariant()
    $globalRules = @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')
    $allowUnboundRules = @('AdGuard_Allow_Unbound_DNS_UDP', 'AdGuard_Allow_Unbound_DNS_TCP')
    $aghDirectRules = @('AdGuard_Block_AdGuard_Direct_DNS_UDP', 'AdGuard_Block_AdGuard_Direct_DNS_TCP')

    if ($normProfile -eq 'privacy') {
        $ubExe = if ($UnboundExePath) { $UnboundExePath } else { Resolve-FortressUnboundExe -TargetDir $TargetDir }
        if ($ubExe) {
            Ensure-FortressProgramFirewallRule -Name 'AdGuard_Allow_Unbound_DNS_UDP' -DisplayName 'AdGuard - Allow Unbound Recursive DNS UDP 53' -Action 'Allow' -Protocol 'UDP' -Port 53 -ProgramPath $ubExe
            Ensure-FortressProgramFirewallRule -Name 'AdGuard_Allow_Unbound_DNS_TCP' -DisplayName 'AdGuard - Allow Unbound Recursive DNS TCP 53' -Action 'Allow' -Protocol 'TCP' -Port 53 -ProgramPath $ubExe
        }
        $aghExe = Join-Path $TargetDir 'AdGuardHome.exe'
        if (Test-Path $aghExe) {
            Ensure-FortressProgramFirewallRule -Name 'AdGuard_Block_AdGuard_Direct_DNS_UDP' -DisplayName 'AdGuard - Block AdGuardHome Direct DNS UDP 53' -Action 'Block' -Protocol 'UDP' -Port 53 -ProgramPath $aghExe
            Ensure-FortressProgramFirewallRule -Name 'AdGuard_Block_AdGuard_Direct_DNS_TCP' -DisplayName 'AdGuard - Block AdGuardHome Direct DNS TCP 53' -Action 'Block' -Protocol 'TCP' -Port 53 -ProgramPath $aghExe
        }
        # En Windows Firewall cualquier regla Block global anula las reglas Allow; se desactivan
        # mientras privacy usa Unbound y se reactivan automaticamente al volver a tor/speed/censorship.
        foreach ($gName in $globalRules) {
            $r = Get-NetFirewallRule -Name $gName -ErrorAction SilentlyContinue
            if ($r -and $r.Enabled -eq 'True') {
                Disable-NetFirewallRule -Name $gName -ErrorAction SilentlyContinue | Out-Null
            }
        }
        return
    }

    foreach ($uName in $allowUnboundRules) {
        $r = Get-NetFirewallRule -Name $uName -ErrorAction SilentlyContinue
        if ($r -and $r.Enabled -eq 'True') {
            Disable-NetFirewallRule -Name $uName -ErrorAction SilentlyContinue | Out-Null
        }
    }
    foreach ($dName in $aghDirectRules) {
        $r = Get-NetFirewallRule -Name $dName -ErrorAction SilentlyContinue
        if ($r -and $r.Enabled -eq 'True') {
            Disable-NetFirewallRule -Name $dName -ErrorAction SilentlyContinue | Out-Null
        }
    }
    foreach ($gName in $globalRules) {
        $r = Get-NetFirewallRule -Name $gName -ErrorAction SilentlyContinue
        if ($r) {
            if ($r.Enabled -ne 'True') { Enable-NetFirewallRule -Name $gName -ErrorAction SilentlyContinue | Out-Null }
        } elseif ($gName -eq 'AdGuard_Block_Outbound_DNS_UDP') {
            New-NetFirewallRule -Name $gName -DisplayName 'AdGuard - Block Outbound Plaintext DNS UDP' -Direction Outbound -Action Block -Protocol UDP -RemotePort 53 -Enabled True -ErrorAction SilentlyContinue | Out-Null
        } else {
            New-NetFirewallRule -Name $gName -DisplayName 'AdGuard - Block Outbound Plaintext DNS TCP' -Direction Outbound -Action Block -Protocol TCP -RemotePort 53 -Enabled True -ErrorAction SilentlyContinue | Out-Null
        }
    }
}

function Get-FortressProcessList {
    param([string]$Pattern)
    try {
        [object[]]$items = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -eq 'node.exe' -and $_.CommandLine -and ($_.CommandLine -like $Pattern)
        })
        return ,$items
    } catch {
        return ,@()
    }
}

function Get-FortressPipeline {
    param(
        [string]$AdGuardDir = $script:FortressDirDefault,
        [switch]$SkipTorExit
    )
    $torPort = Test-FortressTcpPort -Port 9050 -TimeoutMs 1500
    $torExit = $null
    if ($torPort -and -not $SkipTorExit) {
        $torExit = Test-FortressTorExit -TimeoutMs 12000
        if (-not $torExit.Success) {
            # Algunos nodos de salida rechazan el puerto 80 pero permiten 443 (DoH).
            $torExit443 = Test-FortressTorExit -TargetHost '9.9.9.9' -TargetPort 443 -TimeoutMs 12000
            if ($torExit443.Success) { $torExit = $torExit443 }
        }
    }
    $bridgeRequired = Test-FortressBridgeRequired -AdGuardDir $AdGuardDir
    $bridgePort = $null
    $bridgeDns = $null
    if ($bridgeRequired) {
        $bridgePort = Test-FortressTcpPort -Port 5336 -TimeoutMs 1500
        if ($bridgePort) {
            $bridgeDns = Test-FortressDnsQuery -Name 'example.com' -Port 5336 -TimeoutMs 12000
        }
    }
    $aghService = Get-FortressServiceStatus -Name 'AdGuardHome'
    $aghDns = $null
    if ($aghService -eq 'Running') {
        $aghDns = Test-FortressDnsQuery -Name 'example.com' -Port 53 -TimeoutMs 12000
    }
    $bridgeHealthy = [bool]((-not $bridgeRequired) -or ($bridgePort -and $bridgeDns -and $bridgeDns.Success))
    $healthy = [bool](
        $torPort -and
        ($SkipTorExit -or ($torExit -and $torExit.Success)) -and
        $bridgeHealthy -and
        ($aghService -eq 'Running') -and
        ($aghDns -and $aghDns.Success)
    )
    return [pscustomobject]@{
        Healthy = $healthy
        TorPort = $torPort
        TorExit = $torExit
        BridgeRequired = $bridgeRequired
        BridgePort = $bridgePort
        BridgeDns = $bridgeDns
        AdGuardService = $aghService
        AdGuardDns = $aghDns
        CheckedAt = [DateTime]::UtcNow.ToString('o')
    }
}

# -----------------------------------------------------------------------------
# Alertas externas opt-in (ntfy / Telegram).
# Solo salen codigo, nivel, mensaje fijo y marca de tiempo: nunca dominios,
# consultas ni rutas. La URL y el token viven en config/.env con ACL restringida
# y jamas se escriben en logs.
# -----------------------------------------------------------------------------

$script:FortressDpapiEntropy = [System.Text.Encoding]::ASCII.GetBytes('AdGuardHome-Fortress-DPAPI-v1')

function Protect-FortressDpapiValue {
    param([string]$PlainText)
    if ($null -eq $PlainText -or $PlainText -eq '') { return '' }
    if ($PlainText.StartsWith('DPAPI:')) { return $PlainText }
    Add-Type -AssemblyName System.Security -ErrorAction SilentlyContinue
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($PlainText)
    $cipher = [System.Security.Cryptography.ProtectedData]::Protect(
        $bytes,
        $script:FortressDpapiEntropy,
        [System.Security.Cryptography.DataProtectionScope]::LocalMachine
    )
    return ('DPAPI:' + [Convert]::ToBase64String($cipher))
}

function Unprotect-FortressDpapiValue {
    param([string]$Value)
    if ([string]::IsNullOrEmpty($Value)) { return '' }
    if (-not $Value.StartsWith('DPAPI:')) { return $Value }
    try {
        Add-Type -AssemblyName System.Security -ErrorAction SilentlyContinue
        $b64 = $Value.Substring(6).Trim()
        $cipher = [Convert]::FromBase64String($b64)
        $plainBytes = [System.Security.Cryptography.ProtectedData]::Unprotect(
            $cipher,
            $script:FortressDpapiEntropy,
            [System.Security.Cryptography.DataProtectionScope]::LocalMachine
        )
        return [System.Text.Encoding]::UTF8.GetString($plainBytes)
    } catch {
        return ''
    }
}

function Get-FortressTorAuthCommand {
    param(
        [string]$AdGuardDir = $script:FortressDirDefault,
        [string]$TorrcPath = ''
    )
    if ($env:TOR_CONTROL_PASSWORD) {
        $pass = Unprotect-FortressDpapiValue -Value $env:TOR_CONTROL_PASSWORD
        if ($pass) { return ('AUTHENTICATE "' + $pass + '"') }
    }
    $envPath = Join-Path $AdGuardDir 'config\.env'
    if (Test-Path $envPath) {
        try {
            $envText = [System.IO.File]::ReadAllText($envPath)
            $filePass = Get-FortressEnvValue -Text $envText -Key 'TOR_CONTROL_PASSWORD'
            if ($filePass) { return ('AUTHENTICATE "' + $filePass + '"') }
        } catch { }
    }

    $rcCandidates = New-Object System.Collections.Generic.List[string]
    foreach ($candidateRc in @($TorrcPath, 'C:\Tor\torrc', (Join-Path $AdGuardDir 'tor\torrc'), (Join-Path $env:ProgramFiles 'Tor\torrc'), (Join-Path $env:APPDATA 'tor\torrc'))) {
        if ($candidateRc -and (-not $rcCandidates.Contains($candidateRc))) {
            [void]$rcCandidates.Add($candidateRc)
        }
    }

    $cookieCandidates = New-Object System.Collections.Generic.List[string]
    foreach ($rc in $rcCandidates) {
        if (-not (Test-Path $rc)) { continue }
        try {
            $rcText = [System.IO.File]::ReadAllText($rc)
            $cookieMatch = [regex]::Match($rcText, '(?m)^\s*CookieAuthFile\s+([^\r\n#]+)')
            if ($cookieMatch.Success) {
                $cookieFile = $cookieMatch.Groups[1].Value.Trim().Trim('"').Trim("'")
                if ($cookieFile -and (-not $cookieCandidates.Contains($cookieFile))) {
                    [void]$cookieCandidates.Add($cookieFile)
                }
            }
            $dataMatch = [regex]::Match($rcText, '(?m)^\s*DataDirectory\s+([^\r\n#]+)')
            if ($dataMatch.Success) {
                $dataDir = $dataMatch.Groups[1].Value.Trim().Trim('"').Trim("'")
                if ($dataDir) {
                    $cPath = Join-Path $dataDir 'control_auth_cookie'
                    if (-not $cookieCandidates.Contains($cPath)) { [void]$cookieCandidates.Add($cPath) }
                }
            }
        } catch { }
    }

    foreach ($fallbackCookie in @(
        (Join-Path $AdGuardDir 'tor\data\control_auth_cookie'),
        'C:\Tor\data\control_auth_cookie',
        (Join-Path $env:ProgramData 'tor\control_auth_cookie'),
        (Join-Path $env:APPDATA 'tor\control_auth_cookie'),
        (Join-Path $env:LOCALAPPDATA 'tor\control_auth_cookie'),
        (Join-Path $env:WINDIR 'ServiceProfiles\LocalService\AppData\Roaming\tor\control_auth_cookie'),
        (Join-Path $env:WINDIR 'System32\config\systemprofile\AppData\Roaming\tor\control_auth_cookie')
    )) {
        if ($fallbackCookie -and (-not $cookieCandidates.Contains($fallbackCookie))) {
            [void]$cookieCandidates.Add($fallbackCookie)
        }
    }

    foreach ($cookiePath in $cookieCandidates) {
        if (-not (Test-Path $cookiePath)) { continue }
        try {
            $bytes = [System.IO.File]::ReadAllBytes($cookiePath)
            if ($bytes -and $bytes.Length -ge 32) {
                $hex = ([System.BitConverter]::ToString($bytes) -replace '-', '')
                return ('AUTHENTICATE ' + $hex)
            }
        } catch { }
    }

    return 'AUTHENTICATE'
}

function Get-FortressTorBootstrapStatus {
    param(
        [string]$AdGuardDir = $script:FortressDirDefault,
        [int]$TimeoutMs = 1500,
        [int]$Port = 9051
    )
    $result = [pscustomobject]@{ Reachable = $false; Progress = $null; Tag = $null; Summary = $null; Error = $null }
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { throw 'timeout-control' }
        $client.EndConnect($async)
        $client.ReceiveTimeout = $TimeoutMs
        $client.SendTimeout = $TimeoutMs
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $writer = New-Object System.IO.StreamWriter($stream)
        $writer.AutoFlush = $true
        $authCmd = Get-FortressTorAuthCommand -AdGuardDir $AdGuardDir
        $writer.WriteLine($authCmd)
        $authLine = $reader.ReadLine()
        if (-not ($authLine -and $authLine.StartsWith('250'))) { throw 'auth-rechazada' }
        $writer.WriteLine('GETINFO status/bootstrap-phase')
        $phaseLine = $null
        for ($i = 0; $i -lt 16; $i++) {
            $line = $reader.ReadLine()
            if ($null -eq $line) { break }
            if ($line -match 'status/bootstrap-phase=(.*)$') { $phaseLine = $Matches[1]; break }
            if ($line -match '^250 ') { break }
        }
        try { $writer.WriteLine('QUIT') } catch { }
        if (-not $phaseLine) { throw 'sin-respuesta-bootstrap' }
        $progress = $null
        $tag = $null
        $summary = $null
        if ($phaseLine -match 'PROGRESS=(\d+)') { $progress = [int]$Matches[1] }
        if ($phaseLine -match 'TAG=([^\s]+)') { $tag = $Matches[1] }
        if ($phaseLine -match 'SUMMARY="([^"]*)"') { $summary = $Matches[1] }
        $result = [pscustomobject]@{ Reachable = $true; Progress = $progress; Tag = $tag; Summary = $summary; Error = $null }
    } catch {
        $result = [pscustomobject]@{ Reachable = $false; Progress = $null; Tag = $null; Summary = $null; Error = $_.Exception.Message }
    } finally {
        if ($client) { try { $client.Close() } catch { } }
    }
    return $result
}

function Invoke-FortressTorNewNym {
    param(
        [string]$AdGuardDir = $script:FortressDirDefault,
        [int]$CooldownSeconds = 60,
        [string]$LogFile = '',
        [switch]$Force
    )
    # Cooldown explicito y compartido entre watchdog y analyzer (data\tor-new-nym.json).
    $cooldownFile = Join-Path $AdGuardDir 'data\tor-new-nym.json'
    $now = [DateTime]::UtcNow
    if (-not $Force) {
        $last = $null
        if (Test-Path -LiteralPath $cooldownFile) {
            try {
                $state = Get-Content -LiteralPath $cooldownFile -Raw -ErrorAction Stop | ConvertFrom-Json
                if ($state.lastNewNymAt) { $last = [DateTime]::Parse([string]$state.lastNewNymAt).ToUniversalTime() }
            } catch { $last = $null }
        }
        if ($last) {
            $age = ($now - $last).TotalSeconds
            if ($age -lt $CooldownSeconds) {
                return [pscustomobject]@{ Ok = $false; Skipped = $true; Reason = 'cooldown'; Error = $null }
            }
        }
    }
    $authCmd = Get-FortressTorAuthCommand -AdGuardDir $AdGuardDir
    $ok = $false
    $errText = $null
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $async = $client.BeginConnect('127.0.0.1', 9051, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne(1500, $false)) { throw 'timeout-control' }
        $client.EndConnect($async)
        $client.ReceiveTimeout = 2500
        $client.SendTimeout = 2500
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $writer = New-Object System.IO.StreamWriter($stream)
        $writer.AutoFlush = $true
        $writer.WriteLine($authCmd)
        $resp = $reader.ReadLine()
        if ($resp -and $resp.StartsWith('250')) {
            $writer.WriteLine('SIGNAL NEWNYM')
            $resp2 = $reader.ReadLine()
            if ($resp2 -and $resp2.StartsWith('250')) { $ok = $true } else { $errText = 'newnym-rechazado' }
        } else { $errText = 'auth-rechazada' }
        try { $writer.WriteLine('QUIT') } catch { }
    } catch {
        $errText = $_.Exception.Message
    } finally {
        if ($client) { try { $client.Close() } catch { } }
    }
    if ($ok) {
        try {
            $dir = Split-Path -Parent $cooldownFile
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
            [System.IO.File]::WriteAllText($cooldownFile, ('{"lastNewNymAt":"' + $now.ToString('o') + '"}'), (New-Object System.Text.UTF8Encoding($false)))
        } catch { }
    } else {
        $msg = 'NEWNYM fallo: ' + $errText
        if ($LogFile) {
            try {
                $line = '[' + [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ') + '] [WARN] ' + $msg
                Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8
            } catch { }
        } elseif (Get-Command Write-WatchdogLog -ErrorAction SilentlyContinue) {
            Write-WatchdogLog 'WARN' $msg
        }
    }
    return [pscustomobject]@{ Ok = $ok; Skipped = $false; Reason = $(if ($ok) { 'sent' } else { 'failed' }); Error = $errText }
}

function Get-FortressEnvValue {
    param(
        [string]$Text,
        [string]$Key
    )
    if (-not $Text) { return '' }
    # Consumir el CR opcional antes de $ para que los .env con CRLF (Windows)
    # tambien se parseen; sin \r? el valor quedaba vacio y el perfil caia a tor.
    $match = [regex]::Match($Text, '(?m)^[ \t]*' + [regex]::Escape($Key) + '[ \t]*=[ \t]*([^\r\n]*)\r?$')
    if (-not $match.Success) { return '' }
    $rawVal = $match.Groups[1].Value.Trim().Trim('"').Trim("'")
    if ($rawVal.StartsWith('DPAPI:')) {
        return (Unprotect-FortressDpapiValue -Value $rawVal)
    }
    return $rawVal
}

function Get-FortressAlertConfig {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    $config = [ordered]@{
        Enabled = $false
        NtfyUrl = ''
        NtfyToken = ''
        TelegramToken = ''
        TelegramChatId = ''
        MinIntervalSeconds = 300
        AllowDirect = $false
        EnvFile = (Join-Path $AdGuardDir 'config\.env')
    }
    try {
        if (-not (Test-Path $config.EnvFile)) { return [pscustomobject]$config }
        $text = [System.IO.File]::ReadAllText($config.EnvFile)
        $enabled = Get-FortressEnvValue -Text $text -Key 'ALERTS_ENABLED'
        $config.Enabled = ($enabled -eq '1' -or $enabled -ieq 'true' -or $enabled -ieq 'yes')
        $config.NtfyUrl = Get-FortressEnvValue -Text $text -Key 'NTFY_URL'
        $config.NtfyToken = Get-FortressEnvValue -Text $text -Key 'NTFY_TOKEN'
        $config.TelegramToken = Get-FortressEnvValue -Text $text -Key 'TELEGRAM_BOT_TOKEN'
        $config.TelegramChatId = Get-FortressEnvValue -Text $text -Key 'TELEGRAM_CHAT_ID'
        $interval = Get-FortressEnvValue -Text $text -Key 'ALERT_MIN_INTERVAL'
        if ($interval -match '^\d+$' -and [int]$interval -ge 30) {
            $config.MinIntervalSeconds = [int]$interval
        }
        $allowDirect = Get-FortressEnvValue -Text $text -Key 'ALERTS_ALLOW_DIRECT'
        $config.AllowDirect = ($allowDirect -eq '1' -or $allowDirect -ieq 'true' -or $allowDirect -ieq 'yes')
    } catch { }
    return [pscustomobject]$config
}

function Get-FortressAlertStatePath {
    param([string]$AdGuardDir = $script:FortressDirDefault)
    $dataDir = Join-Path $AdGuardDir 'data'
    if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
    return (Join-Path $dataDir 'alert-state.json')
}

function Test-FortressNtfyUrl {
    param([string]$Url)
    if (-not $Url) { return $false }
    try {
        $uri = [Uri]$Url
        if (-not $uri.IsAbsoluteUri) { return $false }
        if ($uri.Scheme -ieq 'https') { return $true }
        if ($uri.Scheme -ieq 'http' -and ($uri.Host -in @('127.0.0.1', 'localhost', '::1', '[::1]'))) {
            return $true
        }
        return $false
    } catch {
        return $false
    }
}

function Test-FortressLocalHttpUrl {
    param([string]$Url)
    if (-not $Url) { return $false }
    try {
        $uri = [Uri]$Url
        if (-not $uri.IsAbsoluteUri) { return $false }
        return ($uri.Scheme -ieq 'http' -and ($uri.Host -in @('127.0.0.1', 'localhost', '::1', '[::1]')))
    } catch {
        return $false
    }
}

function ConvertTo-FortressCurlQuoted {
    param([string]$Value)
    if ($null -eq $Value) { return '""' }
    $clean = ($Value -replace '[\x00-\x1F\x7F]', ' ')
    # curl desescapa \\ y \" dentro de comillas dobles: cada barra invertida
    # original se escribe como doble barra (1 -> 2), no como cuadruple.
    $escaped = $clean.Replace('\', '\\').Replace('"', '\"')
    return ('"' + $escaped + '"')
}

function Invoke-FortressTorPost {
    param(
        [string]$Url,
        [System.Collections.IDictionary]$Headers = @{},
        [string]$Body = '',
        [int]$MaxTimeSeconds = 20,
        [int]$ConnectTimeoutSeconds = 12
    )
    # Envio fail-closed por Tor SOCKS5. La URL y las cabeceras (token incluido)
    # van en un .curlcfg efimero con ACL restringida, nunca en la linea de comandos.
    if (-not (Test-FortressTcpPort -Server '127.0.0.1' -Port 9050 -TimeoutMs 800)) {
        return [pscustomobject]@{ Ok = $false; Output = ''; Error = 'tor-socks5-down'; ExitCode = -1 }
    }
    $curlPath = if (Test-Path (Join-Path $env:SystemRoot 'System32\curl.exe')) { Join-Path $env:SystemRoot 'System32\curl.exe' } else { 'curl.exe' }
    $cfgFile = Join-Path $env:TEMP ('fortress-alert-' + [guid]::NewGuid().ToString('N') + '.curlcfg')
    $proc = $null
    try {
        $lines = New-Object System.Collections.Generic.List[string]
        $lines.Add('url = ' + (ConvertTo-FortressCurlQuoted -Value $Url))
        foreach ($key in $Headers.Keys) {
            $lines.Add('header = ' + (ConvertTo-FortressCurlQuoted -Value ([string]$key + ': ' + [string]$Headers[$key])))
        }
        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($cfgFile, '', $utf8NoBom)
        # LOCAL SERVICE ejecuta alertas (Snort watcher/tareas): necesita Modify
        # para escribir el .curlcfg; nunca Users ni Everyone.
        & icacls $cfgFile /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' '*S-1-5-19:M' 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            $code = $LASTEXITCODE
            try { Remove-Item -LiteralPath $cfgFile -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
            return [pscustomobject]@{ Ok = $false; Output = ''; Error = ('acl-failed-' + $code); ExitCode = -1 }
        }
        [System.IO.File]::WriteAllLines($cfgFile, $lines, $utf8NoBom)
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $curlPath
        $isolationUser = 'fg-alert-' + [guid]::NewGuid().ToString('N').Substring(0, 12)
        $argList = @(
            '-sS',
            '--socks5-hostname', '127.0.0.1:9050',
            '--proxy-user', ($isolationUser + ':isolate'),
            '--max-time', [string]$MaxTimeSeconds,
            '--connect-timeout', [string]$ConnectTimeoutSeconds,
            '-K', $cfgFile,
            '--data-binary', '@-',
            '-w', "`n%{http_code}"
        )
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
        $bytes = $utf8NoBom.GetBytes($Body)
        $proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
        $proc.StandardInput.Close()
        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()
        $exited = $proc.WaitForExit(($MaxTimeSeconds + 5) * 1000)
        if (-not $exited) {
            try { $proc.Kill() } catch { $null = $_ }
            try { [void]$proc.WaitForExit(2000) } catch { $null = $_ }
            return [pscustomobject]@{ Ok = $false; Output = ''; Error = 'curl-timeout-local'; ExitCode = -1 }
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
        $errShort = ($err -replace '[\r\n]+', ' ').Trim()
        if ($errShort.Length -gt 160) { $errShort = $errShort.Substring(0, 160) }
        if ($proc.ExitCode -eq 0 -and $httpCode -ge 200 -and $httpCode -lt 300) {
            return [pscustomobject]@{ Ok = $true; Output = $bodyOut; Error = $null; ExitCode = 0 }
        }
        if ($proc.ExitCode -eq 0 -and $httpCode -gt 0) {
            return [pscustomobject]@{ Ok = $false; Output = $bodyOut; Error = ('http-' + $httpCode); ExitCode = $httpCode }
        }
        return [pscustomobject]@{ Ok = $false; Output = $bodyOut; Error = ('curl-exit-' + $proc.ExitCode + $(if ($errShort) { ': ' + $errShort } else { '' })); ExitCode = $proc.ExitCode }
    } catch {
        return [pscustomobject]@{ Ok = $false; Output = ''; Error = ('curl-exception-' + $_.Exception.GetType().Name); ExitCode = -1 }
    } finally {
        if ($proc) { try { $proc.Dispose() } catch { $null = $_ } }
        if (Test-Path -LiteralPath $cfgFile) {
            try { Remove-Item -LiteralPath $cfgFile -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
        }
    }
}

function Send-FortressAlert {
    param(
        [string]$Code,
        [string]$Level = 'WARN',
        [string]$Message = '',
        [string]$AdGuardDir = $script:FortressDirDefault,
        [switch]$Force
    )
    $result = [pscustomobject]@{ Sent = $false; Channels = @(); Skipped = $null; Errors = @() }
    try {
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        } catch { }

        $config = Get-FortressAlertConfig -AdGuardDir $AdGuardDir
        if (-not $config.Enabled) { $result.Skipped = 'alerts-disabled'; return $result }

        $hasNtfy = [bool]$config.NtfyUrl
        $hasTelegram = [bool]($config.TelegramToken -and $config.TelegramChatId)
        if (-not $hasNtfy -and -not $hasTelegram) {
            $result.Skipped = 'no-channels'
            return $result
        }

        $statePath = Get-FortressAlertStatePath -AdGuardDir $AdGuardDir
        $state = @{}
        $stateMutex = New-FortressSharedMutex -Name 'Global\FortressAlertState'
        $stateMutexGot = $false
        try {
            try { $stateMutexGot = $stateMutex.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $stateMutexGot = $true } catch { $stateMutexGot = $false }
            if (Test-Path $statePath) {
                try {
                    $raw = Get-Content -Path $statePath -Raw -ErrorAction SilentlyContinue
                    if ($raw) {
                        $obj = $raw | ConvertFrom-Json -ErrorAction Stop
                        foreach ($prop in $obj.PSObject.Properties) { $state[$prop.Name] = $prop.Value }
                    }
                } catch { }
            }
            if (-not $Force) {
                $last = $state[$Code]
                if ($last) {
                    try {
                        $age = ([DateTime]::UtcNow - [DateTime]::Parse($last).ToUniversalTime()).TotalSeconds
                        if ($age -lt $config.MinIntervalSeconds) {
                            $result.Skipped = 'rate-limited'
                            return $result
                        }
                    } catch { }
                }
            }
        } finally {
            if ($stateMutexGot) { try { $stateMutex.ReleaseMutex() } catch { $null = $_ } }
            try { $stateMutex.Dispose() } catch { $null = $_ }
        }

        $stamp = [DateTime]::UtcNow.ToString('yyyy-MM-dd HH:mm:ss')
        $hostName = $env:COMPUTERNAME
        # Cabeceras HTTP solo ASCII (evita rechazos/inyeccion con nombres localizados).
        $headerHost = [regex]::Replace([string]$hostName, '[^\x20-\x7E]', '?')
        $title = 'Fortaleza DNS [{0}] {1}' -f $headerHost, $Level
        $text = '{0} | {1} {2}: {3} | {4} UTC' -f $hostName, $Level, $Code, $Message, $stamp
        $priority = switch ($Level.ToUpperInvariant()) {
            'ERROR' { 'urgent' }
            'CRITICAL' { 'urgent' }
            'WARN' { 'high' }
            default { 'default' }
        }
        $allowDirect = $false
        if ($config.PSObject.Properties['AllowDirect'] -and $config.AllowDirect) { $allowDirect = $true }
        if ($env:FORTRESS_ALERTS_ALLOW_DIRECT -match '^(1|true|yes)$') { $allowDirect = $true }

        if ($hasNtfy) {
            if (-not (Test-FortressNtfyUrl -Url $config.NtfyUrl)) {
                $result.Errors += 'ntfy: URL rechazada (usa https:// o http://127.0.0.1/localhost)'
            } else {
                $ntfyLocal = Test-FortressLocalHttpUrl -Url $config.NtfyUrl
                $ntfyHeaders = [ordered]@{ Title = $title; Priority = $priority; Tags = 'shield'; 'Content-Type' = 'text/plain; charset=utf-8' }
                if ($config.NtfyToken) { $ntfyHeaders['Authorization'] = 'Bearer ' + $config.NtfyToken }
                $ntfySent = $false
                $ntfyErr = ''
                if ($ntfyLocal) {
                    try {
                        $localHeaders = @{ Title = $title; Priority = $priority; Tags = 'shield' }
                        if ($config.NtfyToken) { $localHeaders['Authorization'] = 'Bearer ' + $config.NtfyToken }
                        $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($text)
                        $response = Invoke-WebRequest -Uri $config.NtfyUrl -Method Post -Body $bodyBytes -Headers $localHeaders -TimeoutSec 8 -UseBasicParsing
                        if ([int]$response.StatusCode -ge 200 -and [int]$response.StatusCode -lt 300) { $ntfySent = $true } else { $ntfyErr = ('HTTP ' + [int]$response.StatusCode) }
                    } catch {
                        $ntfyErr = $_.Exception.GetType().Name
                    }
                } else {
                    $torRes = Invoke-FortressTorPost -Url $config.NtfyUrl -Headers $ntfyHeaders -Body $text
                    if ($torRes.Ok -and ($torRes.Output -match '"id"\s*:')) {
                        $ntfySent = $true
                    } else {
                        $ntfyErr = if (-not $torRes.Ok) { $torRes.Error } else { 'respuesta sin id' }
                    }
                    if (-not $ntfySent -and $allowDirect) {
                        # Opt-in explicito documentado (ALERTS_ALLOW_DIRECT=1): unico caso con HTTPS directo.
                        try {
                            $directHeaders = @{ Title = $title; Priority = $priority; Tags = 'shield' }
                            if ($config.NtfyToken) { $directHeaders['Authorization'] = 'Bearer ' + $config.NtfyToken }
                            $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($text)
                            $response = Invoke-WebRequest -Uri $config.NtfyUrl -Method Post -Body $bodyBytes -Headers $directHeaders -TimeoutSec 12 -UseBasicParsing
                            if ([int]$response.StatusCode -ge 200 -and [int]$response.StatusCode -lt 300) { $ntfySent = $true; $result.Channels += 'ntfy-direct-optin' } else { $ntfyErr += ('; directo HTTP ' + [int]$response.StatusCode) }
                        } catch {
                            $ntfyErr += ('; directo ' + $_.Exception.GetType().Name)
                        }
                    }
                }
                if ($ntfySent) {
                    if (-not $ntfyLocal -and -not ($result.Channels -contains 'ntfy-direct-optin')) { $result.Channels += 'ntfy' }
                } else {
                    if (-not $allowDirect -and -not $ntfyLocal) {
                        $result.Errors += ('ntfy: tor-failed fail-closed (' + $ntfyErr + ')')
                    } else {
                        $result.Errors += ('ntfy: ' + $ntfyErr)
                    }
                }
            }
        }

        if ($hasTelegram) {
            $tgBase = 'https://api.telegram.org'
            if ($env:FORTRESS_TELEGRAM_API_BASE) {
                $customBase = $env:FORTRESS_TELEGRAM_API_BASE.Trim().TrimEnd('/')
                try {
                    $customUri = [Uri]$customBase
                    if ($customUri.Scheme -ieq 'http' -and ($customUri.Host -in @('127.0.0.1', 'localhost', '::1', '[::1]'))) {
                        $tgBase = $customBase
                    }
                } catch { }
            }
            $tgLocal = Test-FortressLocalHttpUrl -Url $tgBase
            $tgText = ($title + [Environment]::NewLine + $text)
            $tgApi = $tgBase + '/bot' + $config.TelegramToken + '/sendMessage'
            $tgSent = $false
            $tgErr = ''
            if ($tgLocal) {
                try {
                    $form = @{ chat_id = $config.TelegramChatId; text = $tgText; disable_web_page_preview = 'true' }
                    $response = Invoke-RestMethod -Uri $tgApi -Method Post -Body $form -TimeoutSec 8
                    if ($response.ok) { $tgSent = $true } else { $tgErr = 'respuesta no ok' }
                } catch {
                    $tgErr = $_.Exception.GetType().Name
                }
            } else {
                $formBody = 'chat_id=' + [Uri]::EscapeDataString([string]$config.TelegramChatId) + '&text=' + [Uri]::EscapeDataString($tgText) + '&disable_web_page_preview=true'
                $tgHeaders = @{ 'Content-Type' = 'application/x-www-form-urlencoded' }
                $torRes = Invoke-FortressTorPost -Url $tgApi -Headers $tgHeaders -Body $formBody
                if ($torRes.Ok) {
                    try {
                        $parsed = $torRes.Output | ConvertFrom-Json -ErrorAction Stop
                        if ($parsed.ok) { $tgSent = $true } else { $tgErr = 'respuesta no ok' }
                    } catch {
                        $tgErr = 'respuesta JSON invalida'
                    }
                } else {
                    $tgErr = $torRes.Error
                }
                if (-not $tgSent -and $allowDirect) {
                    try {
                        $form = @{ chat_id = $config.TelegramChatId; text = $tgText; disable_web_page_preview = 'true' }
                        $response = Invoke-RestMethod -Uri $tgApi -Method Post -Body $form -TimeoutSec 12
                        if ($response.ok) { $tgSent = $true; $result.Channels += 'telegram-direct-optin' } else { $tgErr += '; directo respuesta no ok' }
                    } catch {
                        $tgErr += ('; directo ' + $_.Exception.GetType().Name)
                    }
                }
            }
            if ($tgSent) {
                if ($result.Channels -notcontains 'telegram-direct-optin') { $result.Channels += 'telegram' }
            } else {
                if (-not $allowDirect -and -not $tgLocal) {
                    $result.Errors += ('telegram: tor-failed fail-closed (' + $tgErr + ')')
                } else {
                    $result.Errors += ('telegram: ' + $tgErr)
                }
            }
        }

        if ($result.Channels.Count -gt 0) {
            $result.Sent = $true
            try {
                $writeLock = New-FortressSharedMutex -Name 'Global\FortressAlertState'
                $writeLockGot = $false
                try {
                    try { $writeLockGot = $writeLock.WaitOne(5000) } catch [System.Threading.AbandonedMutexException] { $writeLockGot = $true } catch { $writeLockGot = $false }
                    $freshState = @{}
                    if (Test-Path $statePath) {
                        try {
                            $rawNow = Get-Content -Path $statePath -Raw -ErrorAction SilentlyContinue
                            if ($rawNow) {
                                $objNow = $rawNow | ConvertFrom-Json -ErrorAction Stop
                                foreach ($prop in $objNow.PSObject.Properties) { $freshState[$prop.Name] = $prop.Value }
                            }
                        } catch { }
                    }
                    if ($freshState.Count -eq 0) { foreach ($k in $state.Keys) { $freshState[$k] = $state[$k] } }
                    if (-not $writeLockGot) {
                        $result.Errors += 'alert-state: no se adquirio Global\\FortressAlertState; estado no escrito'
                    } else {
                        $freshState[$Code] = [DateTime]::UtcNow.ToString('o')
                        $freshState['lastSentAt'] = [DateTime]::UtcNow.ToString('o')
                        $freshState['lastCode'] = $Code
                        $json = ($freshState | ConvertTo-Json -Depth 6)
                        Write-FortressTextAtomic -Path $statePath -Content $json
                    }
                } finally {
                    if ($writeLockGot) { try { $writeLock.ReleaseMutex() } catch { $null = $_ } }
                    try { $writeLock.Dispose() } catch { $null = $_ }
                }
            } catch { }
        }
    } catch {
        $result.Errors += ('alerta: ' + $_.Exception.GetType().Name)
    }
    return $result
}
