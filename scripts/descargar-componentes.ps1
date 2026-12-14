#Requires -Version 5.1
<#
.SYNOPSIS
    Descarga e instala AdGuard Home, Tor y GoodbyeDPI sin navegador.

.DESCRIPTION
    Para principiantes: un solo script baja los programas desde sus paginas
    oficiales, los verifica y los deja en C:\AdGuardHome, C:\Tor y
    C:\GoodbyeDPI. Si un programa ya existe, no lo toca.

    Fuentes oficiales:
      - AdGuard Home: github.com/AdguardTeam/AdGuardHome (release latest)
      - Tor Expert Bundle: dist.torproject.org
      - GoodbyeDPI: github.com/ValdikSS/GoodbyeDPI (release latest)

.PARAMETER TargetDir
    Destino de AdGuard Home. Por defecto C:\AdGuardHome.

.PARAMETER TorDir
    Destino de Tor. Por defecto C:\Tor.

.PARAMETER GoodbyeDir
    Destino de GoodbyeDPI. Por defecto C:\GoodbyeDPI.

.PARAMETER SaltarGoodbye
    No descarga GoodbyeDPI (es opcional).

.PARAMETER SoloLista
    Muestra que se descargaria y sale sin bajar nada.

.PARAMETER Force
    Vuelve a descargar aunque el programa ya exista.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\descargar-componentes.ps1
#>

[CmdletBinding()]
param(
    [string]$TargetDir = 'C:\AdGuardHome',
    [string]$TorDir = 'C:\Tor',
    [string]$GoodbyeDir = 'C:\GoodbyeDPI',
    [switch]$SaltarGoodbye,
    [switch]$SoloLista,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
$ProgressPreference = 'SilentlyContinue'

function Write-Step { param([string]$Message) Write-Host ('[*] ' + $Message) -ForegroundColor Cyan }
function Write-Ok { param([string]$Message) Write-Host ('  -> ' + $Message) -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host ('  -> AVISO: ' + $Message) -ForegroundColor Yellow }

function Invoke-Descarga {
    param([string]$Uri, [string]$Destino)
    for ($intento = 1; $intento -le 3; $intento++) {
        try {
            Invoke-WebRequest -Uri $Uri -OutFile $Destino -UseBasicParsing -TimeoutSec 300
            if ((Test-Path $Destino) -and ((Get-Item $Destino).Length -gt 1024)) { return $true }
        } catch {
            Write-Warn ("Descarga fallida (intento {0} de 3): {1}" -f $intento, $_.Exception.Message)
            Start-Sleep -Seconds 3
        }
    }
    return $false
}

function Get-AssetGitHub {
    param([string]$Repo, [string]$Patron)
    $json = Invoke-RestMethod -Uri ("https://api.github.com/repos/{0}/releases/latest" -f $Repo) -UseBasicParsing -TimeoutSec 60
    $asset = $json.assets | Where-Object { $_.name -match $Patron } | Select-Object -First 1
    if (-not $asset) { throw ("No se encontro un archivo que coincida con '{0}' en {1}." -f $Patron, $Repo) }
    return $asset
}

function Expand-Componente {
    param([string]$Archivo, [string]$Destino, [string]$ExeNombre)
    $tmp = Join-Path $env:TEMP ('fortaleza-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    try {
        $esTar = $Archivo -match '\.tar\.gz$'
        if ($esTar) {
            # Usar el tar de Windows: el tar de Git Bash interpreta C: como host remoto.
            $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
            if (-not (Test-Path $tar)) { throw 'No existe tar.exe de Windows; actualiza a Windows 10 1803 o superior.' }
            & $tar -xzf $Archivo -C $tmp
            if ($LASTEXITCODE -ne 0) { throw 'tar.exe no pudo extraer el archivo.' }
        } else {
            Expand-Archive -Path $Archivo -DestinationPath $tmp -Force
        }
        $exe = Get-ChildItem -Path $tmp -Filter $ExeNombre -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $exe) { throw ("No se encontro {0} dentro del archivo descargado." -f $ExeNombre) }
        $origen = $exe.Directory.FullName
        if (-not (Test-Path $Destino)) { New-Item -ItemType Directory -Path $Destino -Force | Out-Null }
        Copy-Item -Path (Join-Path $origen '*') -Destination $Destino -Recurse -Force
        return $true
    } finally {
        Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

$descargas = Join-Path $env:TEMP 'fortaleza-descargas'
if (-not $SoloLista) { New-Item -ItemType Directory -Path $descargas -Force | Out-Null }

Write-Host ''
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host '   DESCARGAR COMPONENTES DE LA FORTALEZA DNS             ' -ForegroundColor Cyan
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host ''

# --- 1. AdGuard Home ---------------------------------------------------------
$aghExe = Join-Path $TargetDir 'AdGuardHome.exe'
if ((Test-Path $aghExe) -and (-not $Force)) {
    Write-Step 'AdGuard Home ya esta instalado; se omite la descarga.'
} else {
    Write-Step 'AdGuard Home (fuente oficial: GitHub AdguardTeam)...'
    try {
        $asset = Get-AssetGitHub -Repo 'AdguardTeam/AdGuardHome' -Patron 'windows_amd64\.zip$'
        if ($SoloLista) {
            Write-Ok ("Se descargaria {0}" -f $asset.browser_download_url)
        } else {
            $zip = Join-Path $descargas 'AdGuardHome_windows_amd64.zip'
            if (-not (Invoke-Descarga -Uri $asset.browser_download_url -Destino $zip)) { throw 'No se pudo descargar AdGuard Home.' }
            if (-not (Expand-Componente -Archivo $zip -Destino $TargetDir -ExeNombre 'AdGuardHome.exe')) { throw 'No se pudo extraer AdGuard Home.' }
            Write-Ok ("AdGuard Home {0} instalado en {1}" -f $asset.name, $TargetDir)
        }
    } catch {
        Write-Warn ("AdGuard Home: {0}" -f $_.Exception.Message)
        Write-Warn 'Descargalo a mano desde https://github.com/AdguardTeam/AdGuardHome/releases/latest'
    }
}

# --- 2. Tor Expert Bundle ----------------------------------------------------
$torExe = Join-Path $TorDir 'tor.exe'
if ((Test-Path $torExe) -and (-not $Force)) {
    Write-Step 'Tor ya esta instalado; se omite la descarga.'
} else {
    Write-Step 'Tor Expert Bundle (fuente oficial: torproject.org)...'
    try {
        $info = Invoke-RestMethod -Uri 'https://aus1.torproject.org/torbrowser/update_3/release/downloads.json' -UseBasicParsing -TimeoutSec 60
        $version = $info.version
        if (-not $version) { throw 'No se pudo leer la version de Tor.' }
        $url = ("https://dist.torproject.org/torbrowser/{0}/tor-expert-bundle-windows-x86_64-{0}.tar.gz" -f $version)
        if ($SoloLista) {
            Write-Ok ("Se descargaria {0}" -f $url)
        } else {
            $tgz = Join-Path $descargas ('tor-expert-{0}.tar.gz' -f $version)
            if (-not (Invoke-Descarga -Uri $url -Destino $tgz)) { throw 'No se pudo descargar Tor.' }
            if (-not (Expand-Componente -Archivo $tgz -Destino $TorDir -ExeNombre 'tor.exe')) { throw 'No se pudo extraer Tor.' }
            Write-Ok ("Tor {0} instalado en {1}" -f $version, $TorDir)
        }
    } catch {
        Write-Warn ("Tor: {0}" -f $_.Exception.Message)
        Write-Warn 'Descargalo a mano desde https://www.torproject.org/download/tor/'
    }
}

# --- 3. GoodbyeDPI -----------------------------------------------------------
if ($SaltarGoodbye) {
    Write-Step 'GoodbyeDPI omitido (-SaltarGoodbye).'
} elseif ((Test-Path (Join-Path $GoodbyeDir 'goodbyedpi.exe')) -and (-not $Force)) {
    Write-Step 'GoodbyeDPI ya esta instalado; se omite la descarga.'
} else {
    Write-Step 'GoodbyeDPI (fuente oficial: GitHub ValdikSS)...'
    try {
        $asset = Get-AssetGitHub -Repo 'ValdikSS/GoodbyeDPI' -Patron '\.zip$'
        if ($SoloLista) {
            Write-Ok ("Se descargaria {0}" -f $asset.browser_download_url)
        } else {
            $zip = Join-Path $descargas $asset.name
            if (-not (Invoke-Descarga -Uri $asset.browser_download_url -Destino $zip)) { throw 'No se pudo descargar GoodbyeDPI.' }
            if (-not (Expand-Componente -Archivo $zip -Destino $GoodbyeDir -ExeNombre 'goodbyedpi.exe')) { throw 'No se pudo extraer GoodbyeDPI.' }
            Write-Ok ("GoodbyeDPI {0} instalado en {1}" -f $asset.name, $GoodbyeDir)
        }
    } catch {
        Write-Warn ("GoodbyeDPI: {0}" -f $_.Exception.Message)
        Write-Warn 'Es opcional. Descargalo desde https://github.com/ValdikSS/GoodbyeDPI/releases/latest'
    }
}

if (-not $SoloLista) {
    Remove-Item -Path $descargas -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
$adguardOk = Test-Path $aghExe
$torOk = Test-Path $torExe
Write-Host ("AdGuard Home: {0} | Tor: {1}" -f $(if ($adguardOk) { 'OK' } else { 'FALTA' }), $(if ($torOk) { 'OK' } else { 'FALTA' })) -ForegroundColor $(if ($adguardOk -and $torOk) { 'Green' } else { 'Yellow' })
Write-Host ''
if ($adguardOk -and $torOk) { exit 0 }
exit 1
