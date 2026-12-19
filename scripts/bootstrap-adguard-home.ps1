#Requires -Version 5.1
<#
.SYNOPSIS
    Descarga o actualiza AdGuard Home en Windows con verificacion SHA-256.

.DESCRIPTION
    Comprueba la version instalada de AdGuardHome.exe en <TargetDir>. Si falta
    o es inferior a la version objetivo (por defecto v1.0.2), descarga el ZIP
    oficial desde github.com/AdguardTeam/AdGuardHome, comprueba su SHA-256
    contra el hash fijado (o checksums.txt de la release si se pide -Latest /
    otra version) y sustituye AdGuardHome.exe sin tocar AdGuardHome.yaml,
    config\.env, data\ ni logs\.

    Si existe AdGuardHome.yaml, valida el nuevo binario con --check-config y
    hace rollback automatico si falla. Si existia data\adguard-home.sha256, lo
    actualiza con el nuevo hash para que test_fortress.ps1 siga en verde.

.PARAMETER Version
    Tag objetivo de AdGuard Home (por defecto v1.0.2).

.PARAMETER TargetDir
    Carpeta de AdGuard Home. Por defecto FORTRESS_DIR o C:\AdGuardHome.

.PARAMETER Latest
    Consulta la ultima release publicada en GitHub en lugar de usar v1.0.2.

.PARAMETER Force
    Reinstala aunque la version instalada ya sea igual o superior.

.PARAMETER DryRun
    Muestra lo que haria sin descargar ni modificar archivos.

.PARAMETER SkipConfigCheck
    Omite la validacion --check-config cuando existe AdGuardHome.yaml.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\bootstrap-adguard-home.ps1
#>

[CmdletBinding()]
param(
    [string]$Version = 'v1.0.2',
    [string]$TargetDir = '',
    [switch]$Latest,
    [switch]$Force,
    [switch]$DryRun,
    [switch]$SkipConfigCheck
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$ErrorActionPreference = 'Stop'

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

# PowerShell 5.1 necesita TLS 1.2 explicito para github.com
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {
    Write-Verbose $_.Exception.Message
}

$PinnedVersion = 'v1.0.2'
$PinnedChecksums = @{
    'v1.0.2' = @{
        'AdGuardHome_windows_amd64.zip' = '3ebb7126f159271870586c591a5506225f9e3aeea933b3b9a21f0a00cf13c04a'
        'AdGuardHome_windows_arm64.zip' = 'e5d19389b3399818532b2cf3aa3aaea28888594fc563bd564f5ca06d889634c9'
        'AdGuardHome_windows_386.zip'   = '6c2525c05c40a588d97144ab82e520b214efc0eb8cc96ea418e36ba0b5586bd4'
    }
}

function Write-Step {
    param([string]$Message)
    Write-Output ('[*] ' + $Message)
}

function Format-TagVersion {
    param([string]$TagText)
    $clean = ([string]$TagText).Trim()
    if (-not $clean) { return $PinnedVersion }
    if (-not $clean.StartsWith('v')) { $clean = 'v' + $clean }
    return $clean
}

function ConvertFrom-VersionString {
    param([string]$Text)
    if (-not $Text) { return $null }
    $m = [regex]::Match($Text, 'v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?')
    if (-not $m.Success) { return $null }
    return [pscustomobject]@{
        Major      = [int]$m.Groups[1].Value
        Minor      = [int]$m.Groups[2].Value
        Patch      = [int]$m.Groups[3].Value
        PreRelease = [string]$m.Groups[4].Value
        Tag        = ('v{0}.{1}.{2}{3}' -f $m.Groups[1].Value, $m.Groups[2].Value, $m.Groups[3].Value, $(if ($m.Groups[4].Value) { '-' + $m.Groups[4].Value } else { '' }))
    }
}

function Compare-AdGuardVersion {
    param([string]$Left, [string]$Right)
    $a = ConvertFrom-VersionString -Text $Left
    $b = ConvertFrom-VersionString -Text $Right
    if (-not $a -and -not $b) { return 0 }
    if (-not $a) { return -1 }
    if (-not $b) { return 1 }
    foreach ($field in @('Major', 'Minor', 'Patch')) {
        if ($a.$field -lt $b.$field) { return -1 }
        if ($a.$field -gt $b.$field) { return 1 }
    }
    if (-not $a.PreRelease -and $b.PreRelease) { return 1 }
    if ($a.PreRelease -and -not $b.PreRelease) { return -1 }
    return [string]::Compare($a.PreRelease, $b.PreRelease, [System.StringComparison]::OrdinalIgnoreCase)
}

function Get-WindowsAssetName {
    $archName = ''
    try {
        $archName = [string][System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    } catch {
        Write-Verbose $_.Exception.Message
    }
    if (-not $archName) {
        $archName = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
    }
    if ($archName -match 'arm64') { return 'AdGuardHome_windows_arm64.zip' }
    if ([Environment]::Is64BitOperatingSystem -or ($archName -match 'amd64|x64|64')) { return 'AdGuardHome_windows_amd64.zip' }
    return 'AdGuardHome_windows_386.zip'
}

function Get-InstalledAdGuardVersion {
    param([string]$ExePath)
    if (-not (Test-Path $ExePath)) { return $null }
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $raw = ((& $ExePath --version 2>&1) -join ' ').Trim()
    } catch {
        return $null
    } finally {
        $ErrorActionPreference = $prevEap
    }
    return ConvertFrom-VersionString -Text $raw
}

function Resolve-TargetTag {
    param([bool]$UseLatest, [string]$RequestedVersion)
    if ($UseLatest) {
        Write-Step 'Consultando ultima release de AdGuard Home en GitHub...'
        $headers = @{ 'User-Agent' = 'adguardhome-tor-dns-fortress' }
        $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/AdguardTeam/AdGuardHome/releases/latest' -Headers $headers -UseBasicParsing -TimeoutSec 20
        if (-not $rel -or -not $rel.tag_name) {
            throw 'No se pudo obtener tag_name desde GitHub releases/latest.'
        }
        return (Format-TagVersion -TagText ([string]$rel.tag_name))
    }
    return (Format-TagVersion -TagText $RequestedVersion)
}

function Get-ExpectedZipHash {
    param([string]$Tag, [string]$AssetName)
    if ($PinnedChecksums.ContainsKey($Tag) -and $PinnedChecksums[$Tag].ContainsKey($AssetName)) {
        return $PinnedChecksums[$Tag][$AssetName]
    }
    $sumsUrl = 'https://github.com/AdguardTeam/AdGuardHome/releases/download/{0}/checksums.txt' -f $Tag
    Write-Step ("Descargando checksums.txt de {0}..." -f $Tag)
    $resp = Invoke-WebRequest -Uri $sumsUrl -UseBasicParsing -TimeoutSec 20
    $text = if ($resp.Content -is [byte[]]) {
        [System.Text.Encoding]::UTF8.GetString($resp.Content)
    } else {
        [string]$resp.Content
    }
    foreach ($line in ($text -split "`r?`n")) {
        $trimmed = $line.Trim()
        if ($trimmed -match ('^([0-9a-fA-F]{64})\s+(?:\./)?' + [regex]::Escape($AssetName) + '$')) {
            return $Matches[1].ToLowerInvariant()
        }
    }
    throw ("No se encontro el SHA-256 de {0} en checksums.txt ({1})." -f $AssetName, $Tag)
}

$targetTag = Resolve-TargetTag -UseLatest ([bool]$Latest) -RequestedVersion $Version
$assetName = Get-WindowsAssetName
$zipUrl = 'https://github.com/AdguardTeam/AdGuardHome/releases/download/{0}/{1}' -f $targetTag, $assetName
$aghExe = Join-Path $TargetDir 'AdGuardHome.exe'
$yamlPath = Join-Path $TargetDir 'AdGuardHome.yaml'

$installedInfo = Get-InstalledAdGuardVersion -ExePath $aghExe
if ($installedInfo -and (-not $Force)) {
    $cmp = Compare-AdGuardVersion -Left $installedInfo.Tag -Right $targetTag
    if ($cmp -ge 0) {
        Write-Step ("AdGuard Home ya esta actualizado ({0}) en {1}." -f $installedInfo.Tag, $TargetDir)
        exit 0
    }
    Write-Step ("AdGuard Home detectado: {0} -> actualizando a {1}." -f $installedInfo.Tag, $targetTag)
} elseif ($installedInfo) {
    Write-Step ("AdGuard Home detectado: {0} -> reinstalando {1} (-Force)." -f $installedInfo.Tag, $targetTag)
} else {
    Write-Step ("AdGuard Home no encontrado en {0} -> instalando {1}." -f $TargetDir, $targetTag)
}

if ($DryRun) {
    Write-Step ("DRY-RUN: descargaria {0}" -f $zipUrl)
    Write-Step ("DRY-RUN: verificaria SHA-256 oficial e instalaria en {0}" -f $aghExe)
    exit 0
}

function Test-ServiceTargetsDir {
    param([string]$ServiceName, [string]$DirPath)
    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if (-not $svc -or $svc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running) {
        return $false
    }
    try {
        $cim = Get-CimInstance Win32_Service -Filter ("Name='{0}'" -f $ServiceName) -ErrorAction SilentlyContinue
        if ($cim -and $cim.PathName) {
            $normDir = [System.IO.Path]::GetFullPath($DirPath).TrimEnd('\') + '\'
            return ($cim.PathName.IndexOf($normDir, [System.StringComparison]::OrdinalIgnoreCase) -ge 0)
        }
    } catch {
        Write-Verbose $_.Exception.Message
    }
    return (Test-Path (Join-Path $DirPath 'AdGuardHome.exe'))
}

$svcTouchesTarget = Test-ServiceTargetsDir -ServiceName 'AdGuardHome' -DirPath $TargetDir
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($svcTouchesTarget -and (-not $isAdmin)) {
    throw 'El servicio AdGuardHome esta en ejecucion en esa carpeta. Ejecuta este script como Administrador para actualizarlo.'
}

if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
}

$tmp = Join-Path $env:TEMP ('adguardhome-bootstrap-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null

try {
    $expectedHash = Get-ExpectedZipHash -Tag $targetTag -AssetName $assetName
    $zipPath = Join-Path $tmp $assetName
    Write-Step ("Descargando {0}..." -f $zipUrl)
    Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -UseBasicParsing -TimeoutSec 120

    Write-Step 'Verificando integridad SHA-256...'
    $actualHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $expectedHash) {
        throw ("SHA-256 no coincide. Esperado {0}, obtenido {1}. Descarga abortada." -f $expectedHash, $actualHash)
    }
    Write-Step ("SHA-256 verificado: {0}" -f $actualHash)

    $extractDir = Join-Path $tmp 'extracted'
    Expand-Archive -Path $zipPath -DestinationPath $extractDir -Force

    $extractedExe = Join-Path $extractDir 'AdGuardHome\AdGuardHome.exe'
    if (-not (Test-Path $extractedExe)) {
        $foundExe = Get-ChildItem -Path $extractDir -Filter 'AdGuardHome.exe' -Recurse -File | Select-Object -First 1
        if ($foundExe) { $extractedExe = $foundExe.FullName }
    }
    if (-not (Test-Path $extractedExe)) {
        throw 'No se encontro AdGuardHome.exe dentro del archivo ZIP descargado.'
    }

    $exeSig = Get-AuthenticodeSignature -LiteralPath $extractedExe
    if ($exeSig.Status -ne 'Valid') {
        throw ("Firma Authenticode de AdGuardHome.exe no valida ({0}). Instalacion abortada." -f $exeSig.Status)
    }
    $signerSubject = if ($exeSig.SignerCertificate) { [string]$exeSig.SignerCertificate.Subject } else { '' }
    if ($signerSubject -notmatch 'Adguard Software Limited') {
        throw ("Firmante inesperado para AdGuardHome.exe: '{0}'. Instalacion abortada." -f $signerSubject)
    }
    Write-Step 'Firma Authenticode de AdGuardHome.exe verificada (Adguard Software Limited).'

    $stagedInfo = Get-InstalledAdGuardVersion -ExePath $extractedExe
    if (-not $stagedInfo) {
        throw 'El binario descargado no respondio correctamente a --version.'
    }

    $wasServiceRunning = $svcTouchesTarget
    $backupExe = Join-Path $tmp 'AdGuardHome.exe.bak'
    $hadExistingExe = Test-Path $aghExe

    if ($wasServiceRunning) {
        Write-Step 'Deteniendo temporalmente el servicio AdGuardHome para sustituir el binario...'
        Stop-Service -Name 'AdGuardHome' -Force -ErrorAction Stop
        for ($i = 0; $i -lt 20; $i++) {
            $svcNow = Get-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
            if (-not $svcNow -or $svcNow.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Stopped) { break }
            Start-Sleep -Milliseconds 500
        }
    }

    if ($hadExistingExe) {
        Get-Process -Name 'AdGuardHome' -ErrorAction SilentlyContinue | Where-Object {
            try { $_.Path -eq $aghExe } catch { $false }
        } | ForEach-Object {
            Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
        }
        Start-Sleep -Milliseconds 400
        Copy-Item -Path $aghExe -Destination $backupExe -Force
    }

    try {
        $extractedRoot = Split-Path -Parent $extractedExe
        Copy-Item -Path $extractedExe -Destination $aghExe -Force
        foreach ($docFile in @('LICENSE.txt', 'CHANGELOG.md', 'README.md')) {
            $docSrc = Join-Path $extractedRoot $docFile
            if (Test-Path $docSrc) {
                Copy-Item -Path $docSrc -Destination (Join-Path $TargetDir $docFile) -Force
            }
        }

        if ((Test-Path $yamlPath) -and (-not $SkipConfigCheck)) {
            Write-Step 'Validando configuracion actual con el nuevo binario (--check-config)...'
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            $checkOut = & $aghExe -c $yamlPath --check-config 2>&1
            $checkExit = $LASTEXITCODE
            $ErrorActionPreference = $prevEap
            if ($checkExit -ne 0) {
                $checkOut | ForEach-Object { Write-Output ('  ' + $_) }
                throw 'El nuevo binario rechazo AdGuardHome.yaml en --check-config.'
            }
        }

        $dataDir = Join-Path $TargetDir 'data'
        $hashFile = Join-Path $dataDir 'adguard-home.sha256'
        if ((Test-Path $dataDir) -and (Test-Path $hashFile)) {
            $newExeHash = (Get-FileHash -Path $aghExe -Algorithm SHA256).Hash
            Set-Content -Path $hashFile -Value $newExeHash -Encoding ASCII
            Write-Step 'Hash de integridad data\adguard-home.sha256 actualizado.'
        }
    } catch {
        if ($hadExistingExe -and (Test-Path $backupExe)) {
            Copy-Item -Path $backupExe -Destination $aghExe -Force -ErrorAction SilentlyContinue
            Write-Step 'Rollback realizado al binario anterior de AdGuardHome.exe.'
        }
        if ($wasServiceRunning) {
            Start-Service -Name 'AdGuardHome' -ErrorAction SilentlyContinue
        }
        throw
    }

    if ($wasServiceRunning) {
        Write-Step 'Reiniciando servicio AdGuardHome...'
        Start-Service -Name 'AdGuardHome' -ErrorAction Stop
    }

    $finalInfo = Get-InstalledAdGuardVersion -ExePath $aghExe
    $finalTag = if ($finalInfo) { $finalInfo.Tag } else { $targetTag }
    Write-Step ("AdGuard Home {0} listo en {1}" -f $finalTag, $aghExe)
} finally {
    if (Test-Path $tmp) {
        Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
