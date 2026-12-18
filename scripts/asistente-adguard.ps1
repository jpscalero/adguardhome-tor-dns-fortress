#Requires -Version 5.1
<#
.SYNOPSIS
    Completa el asistente inicial de AdGuard Home sin abrir el navegador.

.DESCRIPTION
    Arranca AdGuard Home en un puerto temporal, espera al asistente y lo
    configura por su API oficial (/control/install/configure). Asi el
    AdGuardHome.yaml queda con usuario y contrasena reales (hash bcrypt) sin
    que el novato tenga que crear la cuenta a mano.

    Si ya hay un usuario valido, no hace nada. Guarda las credenciales en
    <TargetDir>\PANEL-CREDENCIALES.txt.

.PARAMETER TargetDir
    Carpeta de AdGuard Home. Por defecto C:\AdGuardHome.

.PARAMETER WebPort
    Puerto temporal del panel durante el asistente. Por defecto 3000.

.PARAMETER DnsPort
    Puerto DNS que se escribe en la configuracion. Por defecto 53.

.PARAMETER Usuario
    Usuario del panel. Por defecto admin.

.PARAMETER InputFile
    Ruta a un fichero efimero con la contrasena del panel (ACL exclusiva,
    lo borra quien invoca). Si se omite, se genera una aleatoria segura.

.PARAMETER TimeoutSegundos
    Espera maxima a que el asistente responda. Por defecto 90.

.PARAMETER KeepRunning
    No cierra AdGuard Home al terminar (para pruebas).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\asistente-adguard.ps1
#>

[CmdletBinding()]
param(
    [string]$TargetDir = 'C:\AdGuardHome',
    [int]$WebPort = 3000,
    [int]$DnsPort = 53,
    [string]$Usuario = 'admin',
    [string]$InputFile = '',
    [int]$TimeoutSegundos = 90,
    [switch]$KeepRunning,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'

try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

function Write-Step { param([string]$Message) Write-Host ('[*] ' + $Message) -ForegroundColor Cyan }
function Write-Ok { param([string]$Message) Write-Host ('  -> ' + $Message) -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host ('  -> AVISO: ' + $Message) -ForegroundColor Yellow }

$exe = Join-Path $TargetDir 'AdGuardHome.exe'
$config = Join-Path $TargetDir 'AdGuardHome.yaml'
$credFile = Join-Path $TargetDir 'PANEL-CREDENCIALES.txt'

if (-not (Test-Path $exe)) { throw ("No existe {0}. Descarga AdGuard Home primero." -f $exe) }

# Ya configurado: un hash bcrypt valido en users:
if (Test-Path $config) {
    $texto = Get-Content -Path $config -Raw
    if ($texto -match 'password:\s*\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}') {
        Write-Ok 'AdGuard Home ya tiene usuario y contrasena. No se toca.'
        exit 0
    }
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

$panelSecret = ''
if ($InputFile) {
    if (-not (Test-Path -LiteralPath $InputFile)) { throw ("No existe el fichero de contrasena: {0}" -f $InputFile) }
    $panelSecret = [System.IO.File]::ReadAllText($InputFile, [System.Text.Encoding]::UTF8).TrimEnd("`r", "`n")
}
if (-not $panelSecret) { $panelSecret = New-SecurePassword }

Write-Step 'Arrancando AdGuard Home para el asistente...'
$argumentos = @('-w', $TargetDir, '-c', $config, '--web-addr', ("127.0.0.1:{0}" -f $WebPort), '--no-check-update', '--no-permcheck')
$proc = Start-Process -FilePath $exe -ArgumentList $argumentos -WorkingDirectory $TargetDir -PassThru -WindowStyle Hidden
Write-Ok ("Proceso iniciado (PID {0})." -f $proc.Id)

$base = ("http://127.0.0.1:{0}" -f $WebPort)
$listo = $false
$limite = (Get-Date).AddSeconds($TimeoutSegundos)
while ((Get-Date) -lt $limite) {
    if ($proc.HasExited) { throw 'AdGuard Home termino antes de abrir el asistente. Revisa el puerto y el log.' }
    # En el primer arranque /control/status redirige en bucle a /install.html.
    # /install.html devuelve 200 mientras el asistente esta pendiente.
    try {
        $r = Invoke-WebRequest -Uri ($base + '/install.html') -UseBasicParsing -TimeoutSec 5
        if ($r.StatusCode -eq 200) { $listo = $true; break }
    } catch {
        $null = $_
    }
    if (Test-Path $config) {
        $t = Get-Content -Path $config -Raw
        if ($t -match 'password:\s*\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}') {
            Write-Ok 'AdGuard Home ya estaba configurado.'
            if (-not $KeepRunning) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
            exit 0
        }
    }
    Start-Sleep -Seconds 2
}
if (-not $listo) {
    if (-not $KeepRunning) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    throw 'El asistente de AdGuard Home no respondio a tiempo.'
}
Write-Ok 'Asistente disponible.'

$cuerpo = @{
    web      = @{ ip = '127.0.0.1'; port = $WebPort }
    dns      = @{ ip = '127.0.0.1'; port = $DnsPort }
    username = $Usuario
    password = $panelSecret
} | ConvertTo-Json

try {
    $resp = Invoke-RestMethod -Uri ($base + '/control/install/configure') -Method Post -Body $cuerpo -ContentType 'application/json' -TimeoutSec 30
    Write-Ok 'Asistente completado (usuario y contrasena guardados).'
} catch {
    if (-not $KeepRunning) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    throw ("No se pudo configurar el asistente: {0}" -f $_.Exception.Message)
}

# Esperar a que el YAML tenga el hash definitivo.
$ok = $false
$limite = (Get-Date).AddSeconds(30)
while ((Get-Date) -lt $limite) {
    if (Test-Path $config) {
        $texto = Get-Content -Path $config -Raw
        if ($texto -match 'password:\s*\$2[aby]\$\d{2}\$[./A-Za-z0-9]{53}') { $ok = $true; break }
    }
    Start-Sleep -Seconds 2
}
if (-not $ok) { Write-Warn 'No se encontro el hash en AdGuardHome.yaml; revisa el panel.' }

if (-not $KeepRunning) {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
}

if ($ok) {
    $contenido = @(
        'AdGuard Home - credenciales del panel',
        ('Panel:    http://127.0.0.1:{0}' -f $WebPort),
        ('Usuario:  {0}' -f $Usuario),
        ('Password: {0}' -f $panelSecret),
        '',
        'Guarda este archivo o borra este texto cuando apuntes la contrasena.',
        'La contrasena tambien esta en config\.env como ADGUARD_PASSWORD.'
    ) -join "`r`n"
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($credFile, '', $utf8NoBom)
    & icacls $credFile /inheritance:r /grant:r '*S-1-5-18:F' '*S-1-5-32-544:F' 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Remove-Item -LiteralPath $credFile -Force -ErrorAction SilentlyContinue
        $panelSecret = ''
        throw ('No se pudo aplicar la ACL restrictiva a {0} (icacls salio con codigo {1}).' -f $credFile, $LASTEXITCODE)
    }
    [System.IO.File]::WriteAllText($credFile, $contenido + "`r`n", $utf8NoBom)
    $panelSecret = ''
    Write-Ok ('Credenciales guardadas en {0}' -f $credFile)
}

$panelSecret = ''
Write-Host ''
Write-Host 'Asistente de AdGuard Home completado.' -ForegroundColor Green
Write-Host ('  Usuario:  {0}' -f $Usuario)
if (-not $Quiet) { Write-Host ('  Credenciales: {0}' -f $credFile) }
Write-Host ''
exit 0
