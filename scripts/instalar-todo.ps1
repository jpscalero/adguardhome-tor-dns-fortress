#Requires -Version 5.1
<#
.SYNOPSIS
    Instalacion completa en un paso para principiantes.

.DESCRIPTION
    Descarga AdGuard Home, Tor y GoodbyeDPI, configura el panel sin navegador,
    aplica la fortaleza, instala los servicios y comprueba el resultado.
    Snort es opcional y se pregunta al final.

.PARAMETER TargetDir
    Carpeta de AdGuard Home. Por defecto C:\AdGuardHome.

.PARAMETER TorDir
    Carpeta de Tor. Por defecto C:\Tor.

.PARAMETER GoodbyeDir
    Carpeta de GoodbyeDPI. Por defecto C:\GoodbyeDPI.

.PARAMETER Snort
    Preguntar, Si o No. Por defecto Preguntar.

.PARAMETER SaltarGoodbye
    No descarga ni instala GoodbyeDPI.

.PARAMETER SaltarDescargas
    No descarga nada; usa lo que ya exista en el equipo.

.PARAMETER PanelPassword
    Contrasena del panel como SecureString (opcional). Si se omite, se genera
    una aleatoria. Nunca se pasa en claro por la linea de comandos a los
    scripts hijos: se entrega con un fichero efimero de ACL exclusiva.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\instalar-todo.ps1
#>

[CmdletBinding()]
param(
    [string]$TargetDir = 'C:\AdGuardHome',
    [string]$TorDir = 'C:\Tor',
    [string]$GoodbyeDir = 'C:\GoodbyeDPI',
    [ValidateSet('Preguntar', 'Si', 'No')]
    [string]$Snort = 'Preguntar',
    [switch]$SaltarGoodbye,
    [switch]$SaltarDescargas,
    [Security.SecureString]$PanelPassword = $null
)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

$repoRoot = Split-Path -Parent $PSScriptRoot
$logFile = Join-Path $repoRoot 'instalar-todo.log'
$previousFortressDir = $env:FORTRESS_DIR
$env:FORTRESS_DIR = $TargetDir

function Write-Step { param([string]$Message) Write-Host ''; Write-Host ('=== ' + $Message) -ForegroundColor Cyan }
function Write-Ok { param([string]$Message) Write-Host ('    OK: ' + $Message) -ForegroundColor Green }
function Write-Warn2 { param([string]$Message) Write-Host ('    AVISO: ' + $Message) -ForegroundColor Yellow }

function Assert-Admin {
    $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $admin) {
        Write-Host 'Se necesitan permisos de administrador.' -ForegroundColor Red
        Write-Host 'Haz doble clic en INSTALAR-TODO.cmd y acepta el aviso de Windows.'
        exit 1
    }
}

function Invoke-Child {
    param([string]$Script, [string[]]$Argumentos)
    $ruta = Join-Path $PSScriptRoot $Script
    if (-not (Test-Path $ruta)) { throw ("Falta el script {0}." -f $ruta) }
    $lista = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $ruta) + $Argumentos
    # La salida del hijo va a consola/transcript; nunca debe mezclarse con el
    # codigo de salida que devuelve esta funcion.
    & powershell.exe @lista 2>&1 | ForEach-Object { Write-Host $_ }
    return $LASTEXITCODE
}

function New-SecurePassword {
    param([int]$Largo = 20)
    $letras = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    $bytes = New-Object byte[] $Largo
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $chars = for ($i = 0; $i -lt $Largo; $i++) { $letras[$bytes[$i] % $letras.Length] }
    return (-join $chars)
}

function New-EphemeralSecretFile {
    param([string]$Secret)
    $p = Join-Path $env:TEMP ('fortress-secret-' + [guid]::NewGuid().ToString('N') + '.tmp')
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($p, '', $utf8)
    & icacls $p /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        try { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue } catch { $null = $_ }
        throw ('No se pudo aplicar la ACL restrictiva al fichero efimero (icacls salio con codigo {0}).' -f $LASTEXITCODE)
    }
    [System.IO.File]::WriteAllText($p, $Secret, $utf8)
    return $p
}

function ConvertFrom-SecureOnce {
    param([Security.SecureString]$Secure)
    if (-not $Secure) { return '' }
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

Assert-Admin
Start-Transcript -Path $logFile -Append -Force | Out-Null
$secretFiles = New-Object System.Collections.Generic.List[string]

try {
    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '   FORTALEZA DNS - INSTALACION FACIL EN UN PASO             ' -ForegroundColor Cyan
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host 'Esto puede tardar entre 10 y 30 minutos. No cierres la ventana.'

    Write-Step 'PASO 1 de 8: descargar AdGuard Home, Tor y GoodbyeDPI'
    if ($SaltarDescargas) {
        Write-Ok 'Descargas omitidas (-SaltarDescargas).'
    } else {
        $argsDescarga = @('-TargetDir', $TargetDir, '-TorDir', $TorDir, '-GoodbyeDir', $GoodbyeDir)
        if ($SaltarGoodbye) { $argsDescarga += '-SaltarGoodbye' }
        $rc = Invoke-Child -Script 'descargar-componentes.ps1' -Argumentos $argsDescarga
        if ($rc -ne 0) {
            Write-Warn2 'Falta AdGuard Home o Tor. Revisa los mensajes de arriba.'
            Write-Warn2 'La instalacion se detiene para no dejarte un sistema a medias.'
            exit 1
        }
        Write-Ok 'Programas descargados.'
    }

    Write-Step 'PASO 2 de 8: crear el usuario del panel (sin navegador)'
    $yaml = Join-Path $TargetDir 'AdGuardHome.yaml'
    $envFile = Join-Path $TargetDir 'config\.env'
    $configurado = $false
    if (Test-Path $yaml) {
        $texto = Get-Content -Path $yaml -Raw
        $configurado = ($texto -match 'password:\s*\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}')
    }

    $panelSecret = ''
    if (-not $configurado) {
        $panelSecret = ConvertFrom-SecureOnce -Secure $PanelPassword
        if (-not $panelSecret) { $panelSecret = New-SecurePassword }
        $secretFile = New-EphemeralSecretFile -Secret $panelSecret
        [void]$secretFiles.Add($secretFile)
        $rc = Invoke-Child -Script 'asistente-adguard.ps1' -Argumentos @('-TargetDir', $TargetDir, '-InputFile', $secretFile, '-Quiet')
        if ($rc -ne 0) { throw 'No se pudo completar el asistente de AdGuard Home.' }
        Write-Ok 'Usuario del panel creado: admin'
        Write-Ok ('La contrasena NO se escribe en este registro. Esta en {0}\PANEL-CREDENCIALES.txt' -f $TargetDir)
    } elseif (-not (Test-Path $envFile)) {
        Write-Host '    El panel ya tiene contrasena, pero falta config\.env.'
        $seguro = Read-Host 'Escribe la contrasena actual del panel' -AsSecureString
        $panelSecret = ConvertFrom-SecureOnce -Secure $seguro
        Write-Ok 'Contrasena leida.'
    } else {
        Write-Ok 'El panel ya estaba configurado.'
    }

    Write-Step 'PASO 3 de 8: preparar la configuracion de la fortaleza'
    $argsPrep = @('-TargetDir', $TargetDir, '-RepoRoot', $repoRoot, '-AiMode', 'off')
    if ($configurado -and (Test-Path $envFile)) { $argsPrep += '-SkipServiceStop' }
    if ($panelSecret) {
        $prepSecretFile = New-EphemeralSecretFile -Secret $panelSecret
        [void]$secretFiles.Add($prepSecretFile)
        $argsPrep += @('-InputFile', $prepSecretFile)
    }
    $rc = Invoke-Child -Script 'preparar-config-inicial.ps1' -Argumentos $argsPrep
    if ($rc -ne 0) { throw 'Fallo la preparacion de la configuracion.' }
    Write-Ok 'Configuracion preparada.'
    Write-Ok 'Centinela AI en AI_MODE=off: no necesita Gemini ni Ollama y no envia datos fuera del equipo.'

    Write-Step 'PASO 4 de 8: instalar Node portable (opcional)'
    if (Test-Path (Join-Path $TargetDir 'node\node.exe')) {
        Write-Ok 'Node ya esta instalado.'
    } else {
        $rc = Invoke-Child -Script 'bootstrap-node-portable.ps1' -Argumentos @('-TargetDir', $TargetDir)
        if ($rc -ne 0) { Write-Warn2 'Node no se instalo. El centinela quedara en aviso; el DNS funciona igual.' } else { Write-Ok 'Node instalado.' }
    }

    Write-Step 'PASO 5 de 8: aplicar la fortaleza (DNS, Tor, firewall, tareas)'
    $rc = Invoke-Child -Script 'install_fortress.ps1' -Argumentos @('-TargetDir', $TargetDir, '-SkipDiagnostics')
    if ($rc -ne 0) { throw 'El instalador de la fortaleza devolvio un error.' }
    Write-Ok 'Fortaleza aplicada.'

    Write-Step 'PASO 6 de 8: instalar y arrancar los servicios'
    $argsServ = @('-TargetDir', $TargetDir, '-TorDir', $TorDir, '-GoodbyeDir', $GoodbyeDir)
    if ($SaltarGoodbye) { $argsServ += '-SkipGoodbyeDPI' }
    $rc = Invoke-Child -Script 'instalar-servicios.ps1' -Argumentos $argsServ
    if ($rc -ne 0) { throw 'No se pudieron instalar los servicios.' }
    Write-Ok 'Servicios activos.'

    Write-Step 'PASO 7 de 8: Snort IDS (opcional)'
    $quiereSnort = $false
    switch ($Snort) {
        'Si' { $quiereSnort = $true }
        'No' { $quiereSnort = $false }
        default {
            $resp = Read-Host 'Quieres instalar tambien Snort IDS? (s/n, Enter = no)'
            $quiereSnort = ($resp -match '^[sSyY]')
        }
    }
    if ($quiereSnort) {
        $rc = Invoke-Child -Script 'instalar-snort-opcional.ps1' -Argumentos @('-TargetDir', $TargetDir)
        if ($rc -ne 0) { Write-Warn2 'Snort no quedo integrado. Revisa el mensaje anterior; el DNS sigue funcionando.' } else { Write-Ok 'Snort revisado.' }
    } else {
        Write-Ok 'Snort omitido.'
    }

    Write-Step 'PASO 8 de 8: comprobacion final'
    $rcFailsafe = Invoke-Child -Script 'failsafe-dns.ps1' -Argumentos @('-AdGuardDir', $TargetDir)
    if ($rcFailsafe -ne 0) { Write-Warn2 ('failsafe-dns.ps1 devolvio codigo {0}; se continua con la comprobacion final.' -f $rcFailsafe) }
    Start-Sleep -Seconds 8
    $rc = Invoke-Child -Script 'test_fortress.ps1' -Argumentos @()

    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    if ($rc -eq 0) {
        Write-Host '   INSTALACION TERMINADA Y COMPROBADA                       ' -ForegroundColor Green
    } else {
        Write-Host '   INSTALACION TERMINADA CON AVISOS                         ' -ForegroundColor Yellow
        Write-Host '   Espera 2 minutos y ejecuta COMPROBAR.cmd'
    }
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ('Panel:     http://127.0.0.1:3000')
    Write-Host ('Usuario:   admin')
    Write-Host ('Contrasena: abre {0}' -f (Join-Path $TargetDir 'PANEL-CREDENCIALES.txt'))
    Write-Host ('Registro:  {0}' -f $logFile)
    Write-Host 'Secretos:  config\.env queda con ACL restringida; puedes cifrarlo con scripts\protect-env-secrets.ps1'
    Write-Host ''
} catch {
    Write-Host ''
    Write-Host ('ERROR: {0}' -f $_.Exception.Message) -ForegroundColor Red
    Write-Host 'Vuelve a ejecutar INSTALAR-TODO.cmd: es seguro repetirlo.' -ForegroundColor Yellow
    exit 1
} finally {
    foreach ($sf in $secretFiles) { Remove-Item -LiteralPath $sf -Force -ErrorAction SilentlyContinue }
    $panelSecret = ''
    if ($null -eq $previousFortressDir) { Remove-Item Env:\FORTRESS_DIR -ErrorAction SilentlyContinue } else { $env:FORTRESS_DIR = $previousFortressDir }
    try { Stop-Transcript | Out-Null } catch { $null = $_ }
}

exit 0
