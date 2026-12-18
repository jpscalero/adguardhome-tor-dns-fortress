#Requires -Version 5.1
<#
.SYNOPSIS
    Descarga e instala AdGuard Home, Tor y GoodbyeDPI sin navegador, con verificacion criptografica.

.DESCRIPTION
    Para principiantes: un solo script baja los programas desde sus paginas
    oficiales, verifica su SHA-256 y (cuando el binario esta firmado) su firma
    Authenticode, y los deja en C:\AdGuardHome, C:\Tor y C:\GoodbyeDPI. Si un
    programa ya existe, no lo toca.

    Versiones fijadas (pinning) y hashes SHA-256 esperados:
      - AdGuard Home v1.0.0 (misma version que bootstrap-adguard-home.ps1,
        INSTALAR.cmd y docker/docker-compose.yml). Firma Authenticode de
        Adguard Software Limited obligatoria.
      - Tor Expert Bundle 16.0.4 (hash oficial de dist.torproject.org).
      - GoodbyeDPI 0.2.2 (hash SHA-256 del ZIP oficial de GitHub).

    Si un hash o una firma no coincide, el script se detiene con codigo
    distinto de 0 y no desplega el componente. Para actualizar una version hay
    que cambiar la constante y su hash tras verificar la publicacion oficial.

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

try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { $null = $_ }
$ProgressPreference = 'SilentlyContinue'

# --- Pinning criptografico -----------------------------------------------------
$PinnedAdGuardVersion = 'v1.0.0'
$PinnedAdGuardSha256 = @{
    'AdGuardHome_windows_amd64.zip' = '538f3863db11a054087e8b31eb7417a2c4b09a4cb689e29d59a49105dad45521'
    'AdGuardHome_windows_arm64.zip' = '9fe6a71250599666c48a6a6a79f9d05069cb43490be0c39923fae14b81c69a48'
    'AdGuardHome_windows_386.zip'   = 'a8cdec83f2d0c5bf9e1c1ea0875c862f39834b05ea2b7900c04a378deb5ac57f'
}
$PinnedAdGuardSigner = 'Adguard Software Limited'
$PinnedTorVersion = '16.0.4'
$PinnedTorSha256 = 'a604c095282582fb7a466a47c945715f0ea148cbe8bbfe71a070970c702dbbd9'
$PinnedGoodbyeVersion = '0.2.2'
$PinnedGoodbyeSha256 = '00a2f8b99cd817f8c7fc4c449033015f039d18af213de78cb66bf202277c0628'

$script:VerifyFailures = 0

function Write-Step { param([string]$Message) Write-Host ('[*] ' + $Message) -ForegroundColor Cyan }
function Write-Ok { param([string]$Message) Write-Host ('  -> ' + $Message) -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host ('  -> AVISO: ' + $Message) -ForegroundColor Yellow }
function Write-Fail { param([string]$Message) Write-Host ('  -> ERROR: ' + $Message) -ForegroundColor Red }

function Invoke-Descarga {
    param([string]$Uri, [string]$Destino)
    for ($intento = 1; $intento -le 3; $intento++) {
        try {
            if (Test-Path -LiteralPath $Destino) { Remove-Item -LiteralPath $Destino -Force -ErrorAction SilentlyContinue }
            Invoke-WebRequest -Uri $Uri -OutFile $Destino -UseBasicParsing -TimeoutSec 300
            if ((Test-Path $Destino) -and ((Get-Item $Destino).Length -gt 1024)) { return $true }
        } catch {
            Write-Warn ("Descarga fallida (intento {0} de 3): {1}" -f $intento, $_.Exception.Message)
            Start-Sleep -Seconds 3
        }
    }
    return $false
}

function Assert-Sha256 {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Expected,
        [Parameter(Mandatory = $true)][string]$Label
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw ("VERIFICACION: no existe {0} para calcular SHA-256." -f $Label) }
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    $want = $Expected.ToLowerInvariant()
    if ($actual -ne $want) {
        throw ("VERIFICACION SHA-256 fallida para {0}: esperado {1}, obtenido {2}." -f $Label, $want, $actual)
    }
    Write-Ok ("SHA-256 verificado para {0}." -f $Label)
}

function Assert-AuthenticodeValid {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$SignerPattern,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $sig = Get-AuthenticodeSignature -LiteralPath $Path
    if ($sig.Status -ne 'Valid') {
        throw ("VERIFICACION Authenticode fallida para {0}: estado {1}." -f $Label, $sig.Status)
    }
    $subject = if ($sig.SignerCertificate) { [string]$sig.SignerCertificate.Subject } else { '' }
    if ($subject -notmatch [regex]::Escape($SignerPattern)) {
        throw ("VERIFICACION Authenticode fallida para {0}: firmante inesperado '{1}'." -f $Label, $subject)
    }
    Write-Ok ("Firma Authenticode valida para {0} ({1})." -f $Label, $SignerPattern)
}

function Get-AssetGitHub {
    param([string]$Repo, [string]$Patron)
    $headers = @{ 'Accept' = 'application/vnd.github+json'; 'User-Agent' = 'fortress-installer' }
    $json = Invoke-RestMethod -Uri ("https://api.github.com/repos/{0}/releases/latest" -f $Repo) -Headers $headers -UseBasicParsing -TimeoutSec 60
    $asset = $json.assets | Where-Object { $_.name -match $Patron } | Select-Object -First 1
    if (-not $asset) { throw ("No se encontro un archivo que coincida con '{0}' en {1}." -f $Patron, $Repo) }
    return $asset
}

function Get-AdGuardAssetName {
    $arch = ''
    try { $arch = [string]$env:PROCESSOR_ARCHITECTURE } catch { $null = $_ }
    if ($arch -match 'ARM64') { return 'AdGuardHome_windows_arm64.zip' }
    if ([Environment]::Is64BitOperatingSystem -or ($arch -match 'AMD64|x64')) { return 'AdGuardHome_windows_amd64.zip' }
    return 'AdGuardHome_windows_386.zip'
}

function Expand-Componente {
    param([string]$Archivo, [string]$Destino, [string]$ExeNombre, [string]$ExeValidacionFirma = '')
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
        if ($ExeValidacionFirma) {
            Assert-AuthenticodeValid -Path $exe.FullName -SignerPattern $ExeValidacionFirma -Label $ExeNombre
        }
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
Write-Host '   (versiones fijadas, SHA-256 y Authenticode)           ' -ForegroundColor Cyan
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host ''

# --- 1. AdGuard Home (v1.0.0 fijada, SHA-256 + Authenticode) -------------------
$aghExe = Join-Path $TargetDir 'AdGuardHome.exe'
if ((Test-Path $aghExe) -and (-not $Force)) {
    Write-Step 'AdGuard Home ya esta instalado; se omite la descarga.'
} else {
    Write-Step ("AdGuard Home {0} (fuente oficial: GitHub AdguardTeam)..." -f $PinnedAdGuardVersion)
    try {
        $assetName = Get-AdGuardAssetName
        $expectedHash = $PinnedAdGuardSha256[$assetName]
        if (-not $expectedHash) { throw ("No hay SHA-256 fijado para {0}." -f $assetName) }
        $url = 'https://github.com/AdguardTeam/AdGuardHome/releases/download/{0}/{1}' -f $PinnedAdGuardVersion, $assetName
        if ($SoloLista) {
            Write-Ok ("Se descargaria {0} (SHA-256 {1})" -f $url, $expectedHash)
        } else {
            $zip = Join-Path $descargas $assetName
            if (-not (Invoke-Descarga -Uri $url -Destino $zip)) { throw 'No se pudo descargar AdGuard Home.' }
            Assert-Sha256 -Path $zip -Expected $expectedHash -Label $assetName
            if (-not (Expand-Componente -Archivo $zip -Destino $TargetDir -ExeNombre 'AdGuardHome.exe' -ExeValidacionFirma $PinnedAdGuardSigner)) { throw 'No se pudo extraer AdGuard Home.' }
            Assert-AuthenticodeValid -Path $aghExe -SignerPattern $PinnedAdGuardSigner -Label 'AdGuardHome.exe'
            Write-Ok ("AdGuard Home {0} instalado en {1}" -f $PinnedAdGuardVersion, $TargetDir)
        }
    } catch {
        Write-Fail ("AdGuard Home: {0}" -f $_.Exception.Message)
        $script:VerifyFailures++
    }
}

# --- 2. Tor Expert Bundle (version fijada + SHA-256) ---------------------------
$torExe = Join-Path $TorDir 'tor.exe'
if ((Test-Path $torExe) -and (-not $Force)) {
    Write-Step 'Tor ya esta instalado; se omite la descarga.'
} else {
    Write-Step ("Tor Expert Bundle {0} (fuente oficial: torproject.org)..." -f $PinnedTorVersion)
    try {
        $info = Invoke-RestMethod -Uri 'https://aus1.torproject.org/torbrowser/update_3/release/downloads.json' -UseBasicParsing -TimeoutSec 60
        $latest = [string]$info.version
        if ($latest -and ($latest -ne $PinnedTorVersion)) {
            Write-Warn ("Tor ha publicado {0}; esta instalacion usa la version fijada {1} hasta revisar su SHA-256." -f $latest, $PinnedTorVersion)
        }
        $url = 'https://dist.torproject.org/torbrowser/{0}/tor-expert-bundle-windows-x86_64-{0}.tar.gz' -f $PinnedTorVersion
        if ($SoloLista) {
            Write-Ok ("Se descargaria {0} (SHA-256 {1})" -f $url, $PinnedTorSha256)
        } else {
            $tgz = Join-Path $descargas ('tor-expert-{0}.tar.gz' -f $PinnedTorVersion)
            if (-not (Invoke-Descarga -Uri $url -Destino $tgz)) { throw 'No se pudo descargar Tor.' }
            Assert-Sha256 -Path $tgz -Expected $PinnedTorSha256 -Label ('tor-expert-bundle-' + $PinnedTorVersion + '.tar.gz')
            if (-not (Expand-Componente -Archivo $tgz -Destino $TorDir -ExeNombre 'tor.exe')) { throw 'No se pudo extraer Tor.' }
            Write-Ok ("Tor {0} instalado en {1}" -f $PinnedTorVersion, $TorDir)
        }
    } catch {
        Write-Fail ("Tor: {0}" -f $_.Exception.Message)
        $script:VerifyFailures++
    }
}

# --- 3. GoodbyeDPI (version fijada + SHA-256) ----------------------------------
if ($SaltarGoodbye) {
    Write-Step 'GoodbyeDPI omitido (-SaltarGoodbye).'
} elseif ((Test-Path (Join-Path $GoodbyeDir 'goodbyedpi.exe')) -and (-not $Force)) {
    Write-Step 'GoodbyeDPI ya esta instalado; se omite la descarga.'
} else {
    Write-Step ("GoodbyeDPI {0} (fuente oficial: GitHub ValdikSS)..." -f $PinnedGoodbyeVersion)
    try {
        $assetName = 'goodbyedpi-' + $PinnedGoodbyeVersion + '.zip'
        $url = 'https://github.com/ValdikSS/GoodbyeDPI/releases/download/{0}/{1}' -f $PinnedGoodbyeVersion, $assetName
        if ($SoloLista) {
            Write-Ok ("Se descargaria {0} (SHA-256 {1})" -f $url, $PinnedGoodbyeSha256)
        } else {
            $zip = Join-Path $descargas $assetName
            if (-not (Invoke-Descarga -Uri $url -Destino $zip)) { throw 'No se pudo descargar GoodbyeDPI.' }
            Assert-Sha256 -Path $zip -Expected $PinnedGoodbyeSha256 -Label $assetName
            if (-not (Expand-Componente -Archivo $zip -Destino $GoodbyeDir -ExeNombre 'goodbyedpi.exe')) { throw 'No se pudo extraer GoodbyeDPI.' }
            Write-Ok ("GoodbyeDPI {0} instalado en {1}" -f $PinnedGoodbyeVersion, $GoodbyeDir)
        }
    } catch {
        Write-Fail ("GoodbyeDPI: {0}" -f $_.Exception.Message)
        $script:VerifyFailures++
    }
}

if (-not $SoloLista) {
    Remove-Item -Path $descargas -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
$adguardOk = Test-Path $aghExe
$torOk = Test-Path $torExe
Write-Host ("AdGuard Home: {0} | Tor: {1} | Fallos de verificacion: {2}" -f $(if ($adguardOk) { 'OK' } else { 'FALTA' }), $(if ($torOk) { 'OK' } else { 'FALTA' }), $script:VerifyFailures) -ForegroundColor $(if ($adguardOk -and $torOk -and $script:VerifyFailures -eq 0) { 'Green' } else { 'Yellow' })
Write-Host ''
if ($SoloLista) { exit 0 }
if ($adguardOk -and $torOk -and $script:VerifyFailures -eq 0) { exit 0 }
exit 1
