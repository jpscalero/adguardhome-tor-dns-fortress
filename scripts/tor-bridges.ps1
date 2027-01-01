#Requires -Version 5.1
<#
.SYNOPSIS
    Detecta bloqueo de Tor y aplica puentes obfs4/snowflake con verificacion previa.

.DESCRIPTION
    La red puede bloquear las conexiones directas a la red Tor (proveedor,
    cortafuegos corporativo o censura). Cuando el bootstrap no completa, este
    script lo detecta y ofrece un puente:

      -Check          mide el bootstrap (ControlPort 9051) y la salida Tor;
                      guarda el estado en data\tor-bridges.state.json.
      -Apply snowflake  escribe el bloque FORTRESS-BRIDGES en el torrc con el
                      transporte snowflake (no necesita puentes propios).
      -Apply obfs4    exige -BridgeLine con lineas de bridges.torproject.org.
      -Undo           retira el bloque y deja el torrc como estaba.

    Antes de escribir nada se ejecuta 'tor.exe --verify-config -f <torrc>'.
    Si Tor rechaza la configuracion, el torrc no se toca. Cada cambio guarda
    una copia torrc.bak-bridges-<fecha>.

.PARAMETER TargetDir
    Carpeta de la fortaleza (estado y copias). Por defecto FORTRESS_DIR.

.PARAMETER TorDir
    Carpeta con tor.exe y torrc. Se autodetecta C:\Tor, Program Files y APPDATA.

.PARAMETER TorrcPath
    Ruta explicita a un archivo torrc (util para pruebas en copia temporal).

.PARAMETER EnsureControl
    Anade ControlPort 127.0.0.1:9051 al torrc de forma idempotente tras validar
    con tor.exe --verify-config.

.PARAMETER Apply
    Transporte a aplicar: snowflake u obfs4.

.PARAMETER BridgeLine
    Lineas 'Bridge obfs4 ...' obtenidas en https://bridges.torproject.org/.

.PARAMETER Check
    Solo diagnostico; no modifica nada. Es la accion por defecto.

.PARAMETER VerifyConfig
    Verifica el torrc actual con tor.exe y sale.

.PARAMETER Undo
    Elimina el bloque FORTRESS-BRIDGES.

.PARAMETER DryRun
    Muestra el torrc resultante sin escribir ni reiniciar.

.PARAMETER Restart
    Reinicia el servicio Tor despues de aplicar o revertir.

.PARAMETER Force
    Escribe el bloque aunque falte el binario del transporte (Tor fallara al
    arrancar hasta que lo instales).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

.NOTES
    Codigo ASCII puro a proposito: Windows PowerShell 5.1 falla al parsear
    segun que caracteres no ASCII en scripts sin BOM.
#>

[CmdletBinding()]
param(
    [string]$TargetDir = '',
    [string]$TorDir = '',
    [string]$TorrcPath = '',
    [ValidateSet('snowflake', 'obfs4')]
    [string]$Apply = '',
    [string[]]$BridgeLine = @(),
    [switch]$Check,
    [switch]$VerifyConfig,
    [switch]$EnsureControl,
    [switch]$Undo,
    [switch]$DryRun,
    [switch]$Restart,
    [switch]$Force
)

$script:TorDirParam = $TorDir
$script:TorrcPathParam = $TorrcPath
$script:CheckRequested = [bool]$Check
$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$ErrorActionPreference = 'Stop'

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

$statePath = Join-Path $TargetDir 'data\tor-bridges.state.json'
$blockStart = '# >>> FORTRESS-BRIDGES >>>'
$blockEnd = '# <<< FORTRESS-BRIDGES <<<'

function Write-Step {
    param([string]$Message)
    Write-Host ('[*] ' + $Message) -ForegroundColor Yellow
}

function Write-Ok {
    param([string]$Message)
    Write-Host ('  -> ' + $Message) -ForegroundColor Green
}

function Resolve-TorPaths {
    $resolvedDir = ''
    $resolvedExe = ''
    $resolvedRc = ''

    if ($script:TorDirParam) {
        $resolvedDir = $script:TorDirParam
        $resolvedExe = Join-Path $script:TorDirParam 'tor.exe'
        $resolvedRc = Join-Path $script:TorDirParam 'torrc'
    } else {
        $candidates = @(
            'C:\Tor',
            (Join-Path $env:ProgramFiles 'Tor'),
            (Join-Path $env:APPDATA 'tor')
        )
        foreach ($dir in $candidates) {
            if (-not $dir) { continue }
            $exe = Join-Path $dir 'tor.exe'
            if (Test-Path $exe) {
                $resolvedDir = $dir
                $resolvedExe = $exe
                $resolvedRc = Join-Path $dir 'torrc'
                break
            }
        }
    }

    if ($script:TorrcPathParam) {
        $resolvedRc = $script:TorrcPathParam
        if (-not $resolvedDir) {
            $parent = Split-Path -Parent $script:TorrcPathParam
            if ($parent) { $resolvedDir = $parent }
        }
    }

    return [pscustomobject]@{
        Dir = $resolvedDir
        Exe = $resolvedExe
        Rc  = $resolvedRc
    }
}

function Restart-TorServiceSafe {
    $svc = Get-Service -Name 'tor' -ErrorAction SilentlyContinue
    if (-not $svc) {
        Write-Warning 'El servicio tor no existe en este equipo; no se puede reiniciar.'
        return $false
    }
    try {
        Restart-Service -Name 'tor' -Force -ErrorAction Stop
    } catch {
        Write-Warning ('No se pudo reiniciar el servicio tor: ' + $_.Exception.Message)
        return $false
    }
    for ($i = 0; $i -lt 30; $i++) {
        $svc = Get-Service -Name 'tor' -ErrorAction SilentlyContinue
        if ($svc -and $svc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) {
            return $true
        }
        Start-Sleep -Milliseconds 500
    }
    Write-Warning 'El servicio tor no alcanzo el estado Running tras el reinicio.'
    return $false
}

function Get-TorBootstrap {
    param(
        [int]$ControlPort = 9051,
        [int]$TimeoutMs = 2500
    )
    $client = $null
    $stream = $null
    $result = [pscustomobject]@{ Available = $false; Progress = $null; Tag = ''; Summary = ''; Error = '' }
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $async = $client.BeginConnect('127.0.0.1', $ControlPort, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs, $false)) { throw 'ControlPort sin respuesta.' }
        $client.EndConnect($async)
        $client.ReceiveTimeout = $TimeoutMs
        $client.SendTimeout = $TimeoutMs
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $writer = New-Object System.IO.StreamWriter($stream)
        $writer.AutoFlush = $true

        $authLine = 'AUTHENTICATE'
        if (Get-Command Get-FortressTorAuthCommand -ErrorAction SilentlyContinue) {
            $authLine = Get-FortressTorAuthCommand -AdGuardDir $TargetDir -TorrcPath $tor.Rc
        } elseif ($env:TOR_CONTROL_PASSWORD) {
            $authLine = 'AUTHENTICATE "' + $env:TOR_CONTROL_PASSWORD + '"'
        }
        $writer.WriteLine($authLine)
        $auth = $reader.ReadLine()
        if ($auth -notmatch '^250') { throw ('Autenticacion rechazada: ' + $auth) }

        $writer.WriteLine('GETINFO status/bootstrap-phase')
        $lines = New-Object System.Collections.Generic.List[string]
        while ($true) {
            $line = $reader.ReadLine()
            if ($null -eq $line) { break }
            $lines.Add($line)
            if ($line -eq '250 OK' -or $line -eq '250 closing connection') { break }
            if ($line -match '^5[0-9][0-9]') { throw ('GETINFO fallo: ' + $line) }
        }
        $writer.WriteLine('QUIT')

        $joined = ($lines -join ' ')
        $progressMatch = [regex]::Match($joined, 'PROGRESS=(\d+)')
        $tagMatch = [regex]::Match($joined, 'TAG=([^\s]+)')
        $summaryMatch = [regex]::Match($joined, 'SUMMARY="?([^"]*)"?')
        $result.Available = $true
        if ($progressMatch.Success) { $result.Progress = [int]$progressMatch.Groups[1].Value }
        if ($tagMatch.Success) { $result.Tag = $tagMatch.Groups[1].Value }
        if ($summaryMatch.Success) { $result.Summary = $summaryMatch.Groups[1].Value }
    } catch {
        $result.Error = $_.Exception.Message
    } finally {
        if ($stream) { try { $stream.Dispose() } catch { } }
        if ($client) { try { $client.Close() } catch { } }
    }
    return $result
}

function Test-TorConfig {
    param([string]$Exe, [string]$Rc)
    if (-not (Test-Path $Exe)) { return [pscustomobject]@{ Ok = $false; Text = 'tor.exe no encontrado.' } }
    if (-not (Test-Path $Rc)) { return [pscustomobject]@{ Ok = $false; Text = ('torrc no encontrado en ' + $Rc) } }
    $previousEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & $Exe --verify-config -f $Rc 2>&1
        $exit = $LASTEXITCODE
        $text = ($output | Out-String).Trim()
    } catch {
        $exit = 1
        $text = $_.Exception.Message
    } finally {
        $ErrorActionPreference = $previousEap
    }
    return [pscustomobject]@{ Ok = ($exit -eq 0); Text = $text }
}

function Get-BridgeBlock {
    param(
        [string]$Transport,
        [string]$PluginDir,
        [string[]]$Lines
    )

    $block = New-Object System.Collections.Generic.List[string]
    $block.Add($blockStart)
    $block.Add('# Puentes aplicados por scripts/tor-bridges.ps1.')
    $block.Add('# Revierte con: tor-bridges.ps1 -Undo')
    $block.Add('UseBridges 1')

    if ($Transport -eq 'snowflake') {
        $plugin = Join-Path $PluginDir 'snowflake-client.exe'
        $block.Add(('ClientTransportPlugin snowflake exec "{0}"' -f $plugin))
        $block.Add('Bridge snowflake 192.0.2.3:80 2B280B23E1107BB62ABFC40DDCC8824814F80A72 fingerprint=2B280B23E1107BB62ABFC40DDCC8824814F80A72 url=https://snowflake-broker.torproject.net/ fronts=cdn.sstatic.net ice=stun:stun.l.google.com:19302,stun:stun.antisip.com:3478,stun:stun.epygi.com:3478,stun:stun.voip.blackberry.com:3478 utls-imitate=hellorandomizedalpn')
    } else {
        $plugin = Join-Path $PluginDir 'obfs4proxy.exe'
        $block.Add(('ClientTransportPlugin obfs4 exec "{0}"' -f $plugin))
        foreach ($line in $Lines) {
            $trimmed = $line.Trim()
            if (-not $trimmed) { continue }
            if ($trimmed -match '^Bridge\s') {
                $block.Add($trimmed)
            } else {
                $block.Add('Bridge ' + $trimmed)
            }
        }
    }

    $block.Add($blockEnd)
    return ($block -join "`r`n")
}

function Remove-BridgeBlock {
    param([string]$Text)
    $cleaned = [regex]::Replace($Text, '(?s)(?:\r?\n)?' + [regex]::Escape($blockStart) + '.*?' + [regex]::Escape($blockEnd) + '(?:\r?\n)?', "`r`n")
    return $cleaned.TrimEnd() + "`r`n"
}

function Test-TorrcCandidate {
    param([string]$Exe, [string]$Content)
    $tempRc = Join-Path $env:TEMP ('fortress-torrc-' + [guid]::NewGuid().ToString('N') + '.conf')
    try {
        [System.IO.File]::WriteAllText($tempRc, $Content, (New-Object System.Text.UTF8Encoding($false)))
        return (Test-TorConfig -Exe $Exe -Rc $tempRc)
    } finally {
        Remove-Item -LiteralPath $tempRc -Force -ErrorAction SilentlyContinue
    }
}

# ---------------------------------------------------------------------------
# Resolucion de rutas y torrc
# ---------------------------------------------------------------------------
$tor = Resolve-TorPaths
if (-not $tor.Exe -or -not (Test-Path $tor.Exe)) {
    Write-Warning 'No se encontro tor.exe. Usa -TorDir C:\Tor para indicar la carpeta.'
}

if ($VerifyConfig) {
    if (-not $tor.Exe -or -not (Test-Path $tor.Exe)) {
        Write-Warning 'tor.exe no encontrado; no se puede verificar el torrc.'
        exit 4
    }
    if (-not $tor.Rc -or -not (Test-Path $tor.Rc)) {
        Write-Warning ('torrc no encontrado: ' + $tor.Rc)
        exit 4
    }
    $configCheck = Test-TorConfig -Exe $tor.Exe -Rc $tor.Rc
    if ($configCheck.Ok) {
        Write-Ok ('torrc valido: ' + $tor.Rc)
        exit 0
    }
    Write-Host $configCheck.Text -ForegroundColor Red
    Write-Warning 'tor.exe --verify-config rechazo la configuracion.'
    exit 4
}

if ($EnsureControl) {
    if (-not $tor.Rc -or -not (Test-Path $tor.Rc)) {
        Write-Error ('torrc no encontrado: ' + $tor.Rc)
        exit 4
    }
    if (-not $tor.Exe -or -not (Test-Path $tor.Exe)) {
        Write-Error 'No se encontro tor.exe para validar el torrc.'
        exit 4
    }
    $originalRc = [System.IO.File]::ReadAllText($tor.Rc)
    $hasControl = ($originalRc -match '(?m)^\s*ControlPort\s+')
    $hasAuth = ($originalRc -match '(?m)^\s*(CookieAuthentication\s+1|HashedControlPassword\s+)')
    if ($hasControl -and $hasAuth) {
        Write-Ok ('ControlPort y CookieAuthentication ya estan configurados en ' + $tor.Rc)
        exit 0
    }
    $additions = New-Object System.Collections.Generic.List[string]
    if (-not $hasControl) { [void]$additions.Add('ControlPort 127.0.0.1:9051') }
    if (-not $hasAuth) { [void]$additions.Add('CookieAuthentication 1') }
    $updatedRc = $originalRc.TrimEnd() + "`r`n" + ($additions -join "`r`n") + "`r`n"
    $configCheck = Test-TorrcCandidate -Exe $tor.Exe -Content $updatedRc
    if (-not $configCheck.Ok) {
        Write-Host $configCheck.Text -ForegroundColor Red
        Write-Error ('tor.exe --verify-config rechazo anadir: ' + ($additions -join ', '))
        exit 4
    }
    if ($DryRun) {
        Write-Host ('DRY-RUN: se anadiria al torrc: ' + ($additions -join ', ')) -ForegroundColor Cyan
        exit 0
    }
    $backup = $tor.Rc + '.bak-bridges-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -Path $tor.Rc -Destination $backup -Force
    [System.IO.File]::WriteAllText($tor.Rc, $updatedRc, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok (($additions -join ' + ') + ' anadido(s); copia en ' + $backup)
    if ($Restart) {
        if (Restart-TorServiceSafe) {
            Write-Ok 'Servicio Tor reiniciado y en ejecucion.'
        } else {
            exit 5
        }
    }
    exit 0
}

if ($Undo) {
    if (-not $tor.Rc -or -not (Test-Path $tor.Rc)) {
        Write-Warning ('torrc no encontrado: ' + $(if ($tor.Rc) { $tor.Rc } else { '(ruta vacia)' }))
        exit 4
    }
    $original = [System.IO.File]::ReadAllText($tor.Rc)
    if ($original -notmatch [regex]::Escape($blockStart)) {
        Write-Ok 'El torrc no tiene puentes aplicados por la fortaleza.'
        exit 0
    }
    $updated = Remove-BridgeBlock -Text $original
    if ($tor.Exe -and (Test-Path $tor.Exe)) {
        $configCheck = Test-TorrcCandidate -Exe $tor.Exe -Content $updated
        if (-not $configCheck.Ok) {
            Write-Host $configCheck.Text -ForegroundColor Red
            Write-Error 'tor.exe --verify-config rechazo el torrc tras retirar el bloque; no se aplico nada.'
            exit 4
        }
    }
    if ($DryRun) {
        Write-Host 'DRY-RUN: bloque FORTRESS-BRIDGES eliminado del torrc.' -ForegroundColor Cyan
        exit 0
    }
    $backup = $tor.Rc + '.bak-bridges-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -Path $tor.Rc -Destination $backup -Force
    [System.IO.File]::WriteAllText($tor.Rc, $updated, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok ('Puentes retirados; copia en ' + $backup)
    if ($Restart) {
        if (Restart-TorServiceSafe) {
            Write-Ok 'Servicio Tor reiniciado y en ejecucion.'
        } else {
            exit 5
        }
    }
    exit 0
}

function Test-Obfs4BridgeLine {
    param([string]$Line)
    if ([string]::IsNullOrWhiteSpace($Line)) { return $false }
    if ($Line.Length -gt 1024) { return $false }
    # Rechaza caracteres de control (CR/LF, TAB, NUL, escape) sobre la linea
    # original, antes de Trim, sin bloquear el alfabeto legitimo de obfs4
    # (base64, '=', ':', '/', '+', '.', '-').
    if ($Line -match '[\x00-\x1F\x7F]') { return $false }
    $trimmed = $Line.Trim()
    $body = if ($trimmed -match '^Bridge\s+') { $trimmed.Substring(7).Trim() } else { $trimmed }
    if ($body -notmatch '^obfs4\s+\S+:\d+\s+[0-9A-Fa-f]{40}(?:\s|$)') { return $false }
    if ($body -notmatch '(?:^|\s)cert=[^\s]+') { return $false }
    return $true
}

# ---------------------------------------------------------------------------
# Aplicar un transporte
# ---------------------------------------------------------------------------
if ($Apply) {
    if (-not $tor.Exe -or -not (Test-Path $tor.Exe) -or -not $tor.Rc -or -not (Test-Path $tor.Rc)) {
        Write-Error ('No se encontro tor.exe/torrc. Usa -TorDir o -TorrcPath. Detectado: ' + $tor.Dir)
        exit 4
    }

    $rawLines = @($BridgeLine)
    $cleanLines = New-Object System.Collections.Generic.List[string]
    $seenLines = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $transport = $Apply
    if ($transport -eq 'obfs4') {
        if ($rawLines.Count -eq 0) {
            Write-Error 'obfs4 necesita -BridgeLine con lineas de https://bridges.torproject.org/ (opcion "Get Bridges").'
            exit 2
        }
        foreach ($rawLine in $rawLines) {
            $trimmed = if ($null -eq $rawLine) { '' } else { ([string]$rawLine).Trim() }
            if (-not $trimmed) {
                Write-Error 'Se detecto una linea vacia en -BridgeLine.'
                exit 2
            }
            if (-not (Test-Obfs4BridgeLine -Line $trimmed)) {
                Write-Error ('Linea -BridgeLine invalida (obfs4 <ip>:<puerto> <huella40hex> cert=... sin caracteres de control): ' + ([regex]::Replace($trimmed, '[\x00-\x1F\x7F]', '?')))
                exit 2
            }
            $normalized = if ($trimmed -match '^Bridge\s+') { $trimmed } else { 'Bridge ' + $trimmed }
            if ($seenLines.Add($normalized)) {
                $cleanLines.Add($normalized)
            }
        }
        if ($cleanLines.Count -eq 0) {
            Write-Error 'No hay lineas obfs4 validas en -BridgeLine.'
            exit 2
        }
    }

    $pluginDir = Join-Path $tor.Dir 'PluggableTransports'
    $pluginName = if ($transport -eq 'snowflake') { 'snowflake-client.exe' } else { 'obfs4proxy.exe' }
    $pluginPath = Join-Path $pluginDir $pluginName
    if (-not (Test-Path $pluginPath)) {
        if ($DryRun) {
            Write-Warning ('AVISO (DRY-RUN): no existe ' + $pluginPath + '. Instalalo antes de aplicar sin -Force.')
        } elseif (-not $Force) {
            Write-Warning ('No existe ' + $pluginPath + '. Descarga el transporte oficial en https://www.torproject.org/download/tor/ o repite con -Force.')
            exit 3
        }
    }

    $current = [System.IO.File]::ReadAllText($tor.Rc)
    $base = Remove-BridgeBlock -Text $current
    $block = Get-BridgeBlock -Transport $transport -PluginDir $pluginDir -Lines $cleanLines.ToArray()
    $updated = $base.TrimEnd() + "`r`n`r`n" + $block + "`r`n"

    # Verificacion previa: se escribe en un temporal y Tor valida ese torrc.
    $configCheck = Test-TorrcCandidate -Exe $tor.Exe -Content $updated
    if (-not $configCheck.Ok) {
        Write-Host $configCheck.Text -ForegroundColor Red
        Write-Error 'tor.exe --verify-config rechazo la configuracion propuesta; no se aplico nada.'
        exit 4
    }
    Write-Ok 'Configuracion propuesta validada con tor.exe --verify-config.'

    if ($DryRun) {
        Write-Host ('DRY-RUN: bloque ' + $transport + ' que se anadiria:') -ForegroundColor Cyan
        Write-Host $block
        exit 0
    }

    if (-not (Test-Path (Split-Path -Parent $statePath))) {
        New-Item -ItemType Directory -Path (Split-Path -Parent $statePath) -Force | Out-Null
    }
    $backup = $tor.Rc + '.bak-bridges-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -Path $tor.Rc -Destination $backup -Force
    [System.IO.File]::WriteAllText($tor.Rc, $updated, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok ('Puentes ' + $transport + ' aplicados; copia en ' + $backup)

    $state = [ordered]@{
        updatedAt = [DateTime]::UtcNow.ToString('o')
        transport = $transport
        torrc = $tor.Rc
        backup = $backup
        plugin = $pluginPath
        pluginPresent = (Test-Path $pluginPath)
    }
    [System.IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))

    if ($Restart) {
        Write-Step 'Reiniciando Tor para probar los puentes...'
        if (-not (Restart-TorServiceSafe)) { exit 5 }
        $deadline = (Get-Date).AddSeconds(45)
        $last = $null
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Seconds 5
            $last = Get-TorBootstrap
            if ($last.Available -and $null -ne $last.Progress -and $last.Progress -ge 100) { break }
        }
        if ($last -and $last.Available -and $null -ne $last.Progress) {
            Write-Ok ('Bootstrap tras aplicar: ' + $last.Progress + '% ' + $last.Tag)
        } else {
            Write-Warning 'No se pudo leer el bootstrap; revisa tor.log y C:\Tor con -Check.'
        }
    }
    exit 0
}

# ---------------------------------------------------------------------------
# Diagnostico (accion por defecto y -Check)
# ---------------------------------------------------------------------------
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host '   PUENTES TOR - FORTALEZA DNS' -ForegroundColor Cyan
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host ('  tor.exe .......... {0}' -f $(if ($tor.Exe) { $tor.Exe } else { '(no encontrado)' }))
Write-Host ('  torrc ............ {0}' -f $(if ($tor.Rc) { $tor.Rc } else { '(no encontrado)' }))
Write-Host ''

$bootstrap = Get-TorBootstrap
$portOpen = $false
if (Get-Command Test-FortressTcpPort -ErrorAction SilentlyContinue) {
    $portOpen = Test-FortressTcpPort -Port 9050 -TimeoutMs 1500
}
$bridgesConfigured = $false
if ($tor.Rc -and (Test-Path $tor.Rc)) {
    $torrcText = [System.IO.File]::ReadAllText($tor.Rc)
    $bridgesConfigured = ($torrcText -match [regex]::Escape($blockStart)) -or ($torrcText -match '(?m)^\s*UseBridges\s+1\s*$')
}

if ($bootstrap.Available) {
    Write-Host ('  Bootstrap ........ {0}% ({1})' -f $bootstrap.Progress, $bootstrap.Tag)
    if ($bootstrap.Summary) { Write-Host ('  Detalle .......... {0}' -f $bootstrap.Summary) -ForegroundColor DarkGray }
} else {
    Write-Host ('  Bootstrap ........ ControlPort no disponible ({0})' -f $bootstrap.Error) -ForegroundColor DarkGray
}
Write-Host ('  SOCKS5 9050 ...... {0}' -f $(if ($portOpen) { 'en escucha' } else { 'sin respuesta' }))
Write-Host ('  Puentes .......... {0}' -f $(if ($bridgesConfigured) { 'configurados' } else { 'ninguno' }))
Write-Host ''

$healthy = $false
if ($bootstrap.Available -and $null -ne $bootstrap.Progress) {
    $healthy = ($bootstrap.Progress -ge 100)
} elseif ($portOpen) {
    $exitTest = $null
    if (Get-Command Test-FortressTorExit -ErrorAction SilentlyContinue) {
        $exitTest = Test-FortressTorExit -TimeoutMs 12000
    }
    $healthy = [bool]($exitTest -and $exitTest.Success)
}

# Persistencia del progreso y fallos: detecta bloqueo con o sin ControlPort.
$nowUtc = [DateTime]::UtcNow
$previous = $null
if (Test-Path $statePath) {
    try { $previous = Get-Content -Path $statePath -Raw | ConvertFrom-Json } catch { }
}
$since = $nowUtc
$stuck = $false
$firstFailureAt = $null
$consecutiveFailures = 0

if ($healthy) {
    $stuck = $false
    $firstFailureAt = $null
    $consecutiveFailures = 0
} else {
    $prevFails = if ($previous -and $null -ne $previous.consecutiveFailures) { [int]$previous.consecutiveFailures } else { 0 }
    $consecutiveFailures = $prevFails + 1
    if ($previous -and $previous.firstFailureAt) {
        try { $firstFailureAt = [DateTime]::Parse([string]$previous.firstFailureAt).ToUniversalTime() } catch { $firstFailureAt = $nowUtc }
    } else {
        $firstFailureAt = $nowUtc
    }

    if ($bootstrap.Available -and $null -ne $bootstrap.Progress) {
        if ($previous -and $null -ne $previous.progress -and [int]$previous.progress -eq [int]$bootstrap.Progress -and [int]$bootstrap.Progress -lt 100) {
            try {
                $since = [DateTime]::Parse($previous.since).ToUniversalTime()
                $stuck = (($nowUtc - $since).TotalSeconds -ge 120)
            } catch { }
        }
    } else {
        # Sin ControlPort: si la salida falla durante >=180 s o en 2+ ejecuciones, se clasifica como bloqueado.
        $failSeconds = ($nowUtc - $firstFailureAt).TotalSeconds
        if ($failSeconds -ge 180 -or $consecutiveFailures -ge 2) {
            $stuck = $true
        }
    }
}

if (-not $DryRun) {
    try {
        if (-not (Test-Path (Split-Path -Parent $statePath))) {
            New-Item -ItemType Directory -Path (Split-Path -Parent $statePath) -Force | Out-Null
        }
        $state = [ordered]@{
            updatedAt = $nowUtc.ToString('o')
            progress = $bootstrap.Progress
            tag = $bootstrap.Tag
            since = $since.ToString('o')
            firstFailureAt = $(if ($firstFailureAt) { $firstFailureAt.ToString('o') } else { $null })
            consecutiveFailures = $consecutiveFailures
            portOpen = $portOpen
            bridgesConfigured = $bridgesConfigured
            stuck = $stuck
        }
        [System.IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
    } catch { }
}

if ($healthy) {
    Write-Host 'Tor completa el bootstrap; no hacen falta puentes.' -ForegroundColor Green
    exit 0
}

if ($bridgesConfigured) {
    Write-Host 'Hay puentes configurados pero Tor no completa la salida.' -ForegroundColor Red
    Write-Host 'Revisa el transporte instalado y las lineas Bridge; prueba otras lineas de bridges.torproject.org.' -ForegroundColor Yellow
    exit 3
}

if ($stuck -or (-not $portOpen)) {
    Write-Host 'Tor parece bloqueado: el bootstrap no avanza y la salida no responde.' -ForegroundColor Red
    Write-Host ''
    Write-Host 'Opciones:' -ForegroundColor Cyan
    Write-Host '  snowflake (sin pedir puentes):' -ForegroundColor Gray
    Write-Host '    powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart'
    Write-Host '  obfs4 (pide lineas en https://bridges.torproject.org/):' -ForegroundColor Gray
    Write-Host '    powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply obfs4 -BridgeLine "Bridge obfs4 IP:PORT HUELLA cert=... iat-mode=0" -Restart'
    exit 2
}

Write-Host 'Tor esta arrancando y el bootstrap aun no termina; vuelve a ejecutar -Check en un minuto.' -ForegroundColor Yellow
exit 1
