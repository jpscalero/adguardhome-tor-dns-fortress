#Requires -Version 5.1
<#
.SYNOPSIS
    Instala y configura Snort 2.9.x Win64 IDS en modo pasivo integrado con The Fortress (Windows 11).

.DESCRIPTION
    Despliega e integra Snort 2.9.x Win64 + Npcap coexistiendo con WinDivert (GoodbyeDPI),
    AdGuard Home (127.0.0.1:53) y Tor (127.0.0.1:9050):
      1. Detecta dinamicamente la subred LAN real, puerta de enlace y ruta NPF.
      2. Genera snort.conf y local.rules desde las plantillas config\snort.conf.template y config\local.rules.
      3. Valida la configuracion con snort -T.
      4. Configura el servicio persistente SnortIDS via NSSM, rotacion de logs y watcher push DPAPI/ntfy.
      5. Actualiza el manifiesto de integridad de The Fortress si existe.

    Seguridad de la cadena de suministro: el script NO descarga ejecutables por su cuenta;
    si falta Snort, Npcap o NSSM, acepta instaladores locales (-SnortInstallerPath, -NpcapInstallerPath,
    -NssmPath) o indica la ruta esperada.

.PARAMETER TargetDir
    Carpeta de The Fortress (por defecto FORTRESS_DIR o C:\AdGuardHome).

.PARAMETER SnortDir
    Carpeta de instalacion de Snort 2.9.x Win64 (por defecto C:\Snort).

.PARAMETER SnortInstallerPath
    Instalador oficial local de Snort 2.9.x Win64 (.exe) o paquete comprimido (.zip) si aun no esta instalado.

.PARAMETER NpcapInstallerPath
    Instalador local de Npcap (.exe) si el driver npcap no esta presente.

.PARAMETER NssmPath
    Ruta local a nssm.exe (x64) si no esta en PATH ni en C:\Snort\tools\nssm.exe.

.PARAMETER InterfaceAlias
    Nombre de adaptador Windows (p. ej. Wi-Fi o Ethernet) a priorizar; por defecto se autodetecta via ruta 0.0.0.0/0.

.PARAMETER NtfyBaseUrl
    URL base del servidor ntfy para generar un topic aleatorio de alta entropia (por defecto https://ntfy.sh).

.PARAMETER DryRun
    Muestra el plan detectado sin aplicar cambios en el sistema.

.PARAMETER Undo
    Ejecuta revert_snort.ps1 para retirar la integracion de Snort sin tocar AdGuard, Tor ni GoodbyeDPI.
#>

[CmdletBinding()]
param(
    [string]$TargetDir = '',
    [string]$SnortDir = 'C:\Snort',
    [string]$SnortInstallerPath = '',
    [string]$NpcapInstallerPath = '',
    [string]$NssmPath = '',
    [string]$InterfaceAlias = '',
    [string]$NtfyBaseUrl = 'https://ntfy.sh',
    [switch]$DryRun,
    [switch]$Undo,
    [switch]$RefreshNetwork
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }
$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
# B7: setup-snort no puede ejecutarse sin el cerrojo global; fortress-health.ps1
# es obligatorio y su ausencia o fallo de carga aborta la ejecucion.
if (-not (Test-Path -LiteralPath $healthHelper -PathType Leaf)) {
    Write-Error ('Falta fortress-health.ps1 obligatorio para los cerrojos: ' + $healthHelper)
    exit 1
}
try {
    . $healthHelper
} catch {
    Write-Error ('No se pudo cargar fortress-health.ps1: ' + $_.Exception.Message)
    exit 1
}
if ((-not (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue)) -or (-not (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue))) {
    Write-Error 'fortress-health.ps1 no expone los cerrojos requeridos (New-FortressSharedMutex/Enter-FortressStateLock); se aborta.'
    exit 1
}

$ErrorActionPreference = 'Stop'
$parentDir = Split-Path -Parent $PSScriptRoot
$repoRoot = if ($parentDir) { $parentDir } else { $PSScriptRoot }

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

function Write-Step {
    param([string]$Message)
    Write-Host ('[*] ' + $Message) -ForegroundColor Yellow
}

function Resolve-SnortResource {
    param([string[]]$Candidates)
    foreach ($candidate in $Candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    return ''
}

function Get-SnortTemplatePath {
    # A-04: primero los recursos del propio script, despues el repo.
    return (Resolve-SnortResource -Candidates @(
        (Join-Path $PSScriptRoot 'config\snort.conf.template'),
        (Join-Path $PSScriptRoot 'snort.conf.template'),
        (Join-Path $repoRoot 'config\snort.conf.template')
    ))
}
function Get-SnortRulesSourcePath {
    return (Resolve-SnortResource -Candidates @(
        (Join-Path $PSScriptRoot 'config\local.rules'),
        (Join-Path $PSScriptRoot 'local.rules'),
        (Join-Path $repoRoot 'config\local.rules')
    ))
}
function Get-SnortThresholdSourcePath {
    return (Resolve-SnortResource -Candidates @(
        (Join-Path $PSScriptRoot 'extras\snort\threshold.append'),
        (Join-Path $PSScriptRoot 'threshold.append'),
        (Join-Path $repoRoot 'extras\snort\threshold.append')
    ))
}
function Get-SnortRevertPath {
    param([string]$FileName = 'revert_snort.ps1')
    return (Resolve-SnortResource -Candidates @(
        (Join-Path $PSScriptRoot $FileName),
        (Join-Path $repoRoot $FileName),
        (Join-Path $TargetDir $FileName)
    ))
}
function Copy-SnortRevertIfNeeded {
    param(
        [string]$SourcePath,
        [string]$TargetDir,
        [string]$FileName = 'revert_snort.ps1'
    )
    if (-not $SourcePath) { return }
    $destPath = Join-Path $TargetDir $FileName
    $samePath = $false
    try {
        $samePath = [string]::Equals(
            [System.IO.Path]::GetFullPath($SourcePath),
            [System.IO.Path]::GetFullPath($destPath),
            [System.StringComparison]::OrdinalIgnoreCase)
    } catch {
        $samePath = $false
    }
    if ($samePath) {
        Write-Verbose ('Origen y destino de {0} coinciden; se omite la copia: {1}' -f $FileName, $destPath)
        return
    }
    Copy-Item -Path $SourcePath -Destination $destPath -Force
}

function Write-SnortTextAtomic {
    param(
        [string]$Path,
        [string]$Content
    )
    $dir = Split-Path -Parent $Path
    if ($dir -and (-not (Test-Path -LiteralPath $dir))) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $tmp = $Path + '.tmp-' + [guid]::NewGuid().ToString('N')
    try {
        [System.IO.File]::WriteAllText($tmp, $Content, (New-Object System.Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $tmp -Destination $Path -Force -ErrorAction Stop
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}

function Get-LanNetworkContext {
    param([string]$PreferredAlias = '')
    $defaultRoute = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Sort-Object RouteMetric | Select-Object -First 1

    $adapter = $null
    if ($PreferredAlias) {
        $adapter = Get-NetAdapter -Name $PreferredAlias -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $adapter -and $defaultRoute) {
        $adapter = Get-NetAdapter -InterfaceIndex $defaultRoute.InterfaceIndex -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $adapter) {
        $adapter = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object {
            $_.Status -eq 'Up' -and $_.InterfaceDescription -notlike '*Loopback*' -and $_.InterfaceDescription -notlike '*VirtualBox*'
        } | Select-Object -First 1
    }
    if (-not $adapter) {
        throw 'No se detecto un adaptador LAN activo con direccion IPv4.'
    }

    $ipObj = Get-NetIPAddress -InterfaceIndex $adapter.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '169.254*' -and $_.IPAddress -ne '127.0.0.1' } |
        Select-Object -First 1
    if (-not $ipObj) {
        throw "El adaptador '$($adapter.Name)' no tiene una IPv4 valida."
    }

    $ipAddr = [System.Net.IPAddress]::Parse($ipObj.IPAddress)
    $prefix = [int]$ipObj.PrefixLength
    $maskInt = if ($prefix -eq 0) { [uint32]0 } else { ([uint32]::MaxValue) -shl (32 - $prefix) }
    $ipBytes = $ipAddr.GetAddressBytes()
    [Array]::Reverse($ipBytes)
    $ipInt = [BitConverter]::ToUInt32($ipBytes, 0)
    $netInt = $ipInt -band $maskInt
    $netBytes = [BitConverter]::GetBytes($netInt)
    [Array]::Reverse($netBytes)
    $subnetCidr = (([System.Net.IPAddress]::new($netBytes)).ToString() + '/' + $prefix)

    $gw = if ($defaultRoute -and $defaultRoute.InterfaceIndex -eq $adapter.InterfaceIndex -and $defaultRoute.NextHop) {
        $defaultRoute.NextHop
    } else {
        (($ipObj.IPAddress -split '\.')[0..2] -join '.') + '.1'
    }

    return [pscustomobject]@{
        Alias      = $adapter.Name
        Guid       = $adapter.InterfaceGuid
        NpfDevice  = ('\Device\NPF_' + $adapter.InterfaceGuid)
        LocalIp    = $ipObj.IPAddress
        Prefix     = $prefix
        SubnetCidr = $subnetCidr
        GatewayIp  = $gw
    }
}

if ($Undo) {
    $revertPath = Get-SnortRevertPath
    if (-not $revertPath) {
        throw 'No se encontro revert_snort.ps1 para revertir Snort.'
    }
    if ($DryRun) {
        Write-Host ("DRY-RUN: ejecutaria {0}" -f $revertPath) -ForegroundColor Cyan
        exit 0
    }
    & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $revertPath
    exit $LASTEXITCODE
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error 'Este script requiere privilegios de Administrador.'
    exit 1
}

Write-Step 'Detectando entorno LAN, Npcap y WinDivert...'
$lan = Get-LanNetworkContext -PreferredAlias $InterfaceAlias

if ($RefreshNetwork) {
    # A1: nunca ejecutar un refresco desde un clon de usuario escribible.
    [void](Assert-SnortScriptNotUserWritable -Path $PSCommandPath)
}

# El refresco periodico y la integracion modifican snort.conf, el servicio y
# tareas: se serializan con el mismo mutex Snort + cerrojo global que usan
# watchdog, snort-health y snort-logrotate.
$snortLockMutex = $null
$snortStateLockHeld = $false
if ((-not (Get-Command New-FortressSharedMutex -ErrorAction SilentlyContinue)) -or (-not (Get-Command Enter-FortressStateLock -ErrorAction SilentlyContinue))) {
    throw 'Faltan las funciones de cerrojo de fortress-health.ps1; se aborta la integracion de Snort.'
}
$snortLockMutex = New-FortressSharedMutex -Name 'Global\FortressSnortService'
$snortMutexGot = $false
try { $snortMutexGot = $snortLockMutex.WaitOne(15000) } catch [System.Threading.AbandonedMutexException] { $snortMutexGot = $true } catch { $snortMutexGot = $false }
if (-not $snortMutexGot) {
    $snortLockMutex.Dispose()
    throw 'Otro proceso mantiene el mutex Global\FortressSnortService; reintenta la integracion de Snort.'
}
$snortStateLockHeld = [bool](Enter-FortressStateLock -TimeoutMs 15000)
if (-not $snortStateLockHeld) {
    if ($snortLockMutex) { try { $snortLockMutex.ReleaseMutex() } catch { $null = $_ }; try { $snortLockMutex.Dispose() } catch { $null = $_ } }
    throw 'Otro proceso mantiene Global\FortressStateLock; reintenta la integracion de Snort.'
}

try {
# B6: leer y comparar SOLO despues de adquirir los cerrojos.
if ($RefreshNetwork) {
    $refreshTpl = Get-SnortTemplatePath
    $refreshRules = Get-SnortRulesSourcePath
    $refreshThreshold = Get-SnortThresholdSourcePath
    if (-not $refreshTpl) { throw 'No se encontro config\snort.conf.template para refrescar la red de Snort.' }
    if (-not $refreshRules) { throw 'No se encontro config\local.rules para refrescar la red de Snort.' }
    if (-not $refreshThreshold) { throw 'No se encontro extras\snort\threshold.append para refrescar la red de Snort.' }
    $expectedConf = [System.IO.File]::ReadAllText($refreshTpl, [System.Text.Encoding]::UTF8)
    $expectedConf = $expectedConf.Replace('__HOME_NET__', $lan.SubnetCidr).Replace('__LOCAL_IP__', $lan.LocalIp).Replace('__GATEWAY_IP__', $lan.GatewayIp).Replace('__SNORT_DIR__', $SnortDir.TrimEnd('\\'))
    $expectedRules = [System.IO.File]::ReadAllText($refreshRules, [System.Text.Encoding]::UTF8)
    $expectedThreshold = [System.IO.File]::ReadAllText($refreshThreshold, [System.Text.Encoding]::UTF8)
    $confDestCheck = Join-Path $SnortDir 'etc\snort.conf'
    $rulesDestCheck = Join-Path $SnortDir 'rules\local.rules'
    $thresholdDestCheck = Join-Path $SnortDir 'etc\threshold.conf'
    $confSame = (Test-Path -LiteralPath $confDestCheck) -and ([System.IO.File]::ReadAllText($confDestCheck, [System.Text.Encoding]::UTF8) -eq $expectedConf)
    $rulesSame = (Test-Path -LiteralPath $rulesDestCheck) -and ([System.IO.File]::ReadAllText($rulesDestCheck, [System.Text.Encoding]::UTF8) -eq $expectedRules)
    $thresholdSame = (Test-Path -LiteralPath $thresholdDestCheck) -and ([System.IO.File]::ReadAllText($thresholdDestCheck, [System.Text.Encoding]::UTF8) -eq $expectedThreshold)
    $guidFile = Join-Path $SnortDir 'etc\.npf-guid'
    $guidChanged = $false
    if (Test-Path -LiteralPath $guidFile) {
        try {
            $previousGuid = ([System.IO.File]::ReadAllText($guidFile, [System.Text.Encoding]::UTF8)).Trim()
            if ($previousGuid -and ($previousGuid -ne [string]$lan.Guid)) { $guidChanged = $true }
        } catch { $guidChanged = $true }
    }
    if ($confSame -and $rulesSame -and $thresholdSame -and (-not $guidChanged)) {
        Write-Host ('  -> Red de Snort sin cambios ({0}, {1}); no se reinicia.' -f $lan.LocalIp, $lan.SubnetCidr) -ForegroundColor Green
        exit 0
    }
    Write-Host ('  -> Cambio de red detectado: refresco aislado para {0} ({1}, GW {2}, GUID {3}).' -f $lan.LocalIp, $lan.SubnetCidr, $lan.GatewayIp, $lan.Guid) -ForegroundColor Yellow

    # A-02: flujo -RefreshNetwork independiente y cerrado. Solo valida y
    # sustituye config/rules/threshold/.npf-guid; no reinstala Snort/Npcap,
    # no toca manifiesto/baseline/tareas/watchdog/verify y no ejecuta
    # integrity-check.ps1 -Create. Si algo falla, la config activa no cambia.
    $snortExeRefresh = Join-Path $SnortDir 'bin\snort.exe'
    if (-not (Test-Path -LiteralPath $snortExeRefresh -PathType Leaf)) {
        throw ('No existe {0}; -RefreshNetwork no instala Snort y aborta.' -f $snortExeRefresh)
    }
    $svcRefresh = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
    if (-not $svcRefresh) {
        throw 'No existe el servicio SnortIDS; -RefreshNetwork no lo registra y aborta.'
    }
    $etcRefresh = Join-Path $SnortDir 'etc'
    if (-not (Test-Path -LiteralPath $etcRefresh)) { New-Item -ItemType Directory -Path $etcRefresh -Force | Out-Null }
    $refreshId = [guid]::NewGuid().ToString('N')
    $tmpConf = Join-Path $etcRefresh ('.refresh-' + $refreshId + '.conf')
    $tmpRules = Join-Path $etcRefresh ('.refresh-' + $refreshId + '.rules')
    $tmpThreshold = Join-Path $etcRefresh ('.refresh-' + $refreshId + '.threshold.conf')
    $refreshOk = $false
    $snortBinRefresh = Join-Path $SnortDir 'bin'
    Push-Location $snortBinRefresh
    try {
        # La config temporal incluye reglas y threshold temporales por ruta
        # absoluta: se validan los tres artefactos sin tocar los activos.
        $validateConf = $expectedConf
        $ruleInclude = 'include $RULE_PATH/local.rules'
        $thresholdInclude = ('include ' + $SnortDir.TrimEnd('\') + '\etc\threshold.conf')
        if ((-not $validateConf.Contains($ruleInclude)) -or (-not $validateConf.Contains($thresholdInclude))) {
            throw 'La plantilla snort.conf.template no contiene los include esperados de local.rules/threshold.conf.'
        }
        $validateConf = $validateConf.Replace($ruleInclude, ('include ' + $tmpRules))
        $validateConf = $validateConf.Replace($thresholdInclude, ('include ' + $tmpThreshold))
        [System.IO.File]::WriteAllText($tmpConf, $validateConf, (New-Object System.Text.UTF8Encoding($false)))
        [System.IO.File]::WriteAllText($tmpRules, $expectedRules, (New-Object System.Text.UTF8Encoding($false)))
        [System.IO.File]::WriteAllText($tmpThreshold, $expectedThreshold, (New-Object System.Text.UTF8Encoding($false)))
        $tOutRefresh = (& cmd /c "snort.exe -T -c `"$tmpConf`" 2>&1" | Out-String)
        $tCodeRefresh = $LASTEXITCODE
        if ($tCodeRefresh -ne 0) {
            Write-Host $tOutRefresh -ForegroundColor Red
            throw ("snort -T rechazo la configuracion temporal de refresco (codigo $tCodeRefresh); no se modifica nada.")
        }
        $refreshOk = $true
    } finally {
        Pop-Location
        foreach ($tmpFile in @($tmpConf, $tmpRules, $tmpThreshold)) {
            if ($tmpFile -and (Test-Path -LiteralPath $tmpFile)) { Remove-Item -LiteralPath $tmpFile -Force -ErrorAction SilentlyContinue }
        }
    }
    if (-not $refreshOk) { throw 'La validacion temporal de Snort no termino correctamente.' }

    $refreshChanged = $false
    if (-not $confSame) { Write-SnortTextAtomic -Path $confDestCheck -Content $expectedConf; $refreshChanged = $true }
    if (-not $rulesSame) { Write-SnortTextAtomic -Path $rulesDestCheck -Content $expectedRules; $refreshChanged = $true }
    if (-not $thresholdSame) { Write-SnortTextAtomic -Path $thresholdDestCheck -Content $expectedThreshold; $refreshChanged = $true }
    if ($guidChanged -or (-not (Test-Path -LiteralPath $guidFile))) {
        Write-SnortTextAtomic -Path $guidFile -Content ([string]$lan.Guid)
        $refreshChanged = $true
    }
    if ($refreshChanged) {
        Restart-Service -Name 'SnortIDS' -Force -ErrorAction Stop
        $svcAfterRefresh = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
        if (-not $svcAfterRefresh) { throw 'SnortIDS desaparecio tras el reinicio del refresco.' }
        $svcAfterRefresh.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
        Write-Host '  -> SnortIDS reiniciado tras aplicar la configuracion validada.' -ForegroundColor Green
    }
    Write-Host '[OK] Refresco de red de Snort completado (flujo cerrado).' -ForegroundColor Green
    exit 0
}
$npcapSvc = Get-Service -Name 'npcap' -ErrorAction SilentlyContinue
$winDivertDrv = Get-CimInstance Win32_SystemDriver -Filter "Name='WinDivert'" -ErrorAction SilentlyContinue
$snortExe = Join-Path $SnortDir 'bin\snort.exe'

Write-Host ("  Adaptador activo : {0} ({1})" -f $lan.Alias, $lan.NpfDevice) -ForegroundColor Cyan
Write-Host ("  Subred / Local   : {0} (IP {1}, GW {2})" -f $lan.SubnetCidr, $lan.LocalIp, $lan.GatewayIp) -ForegroundColor Cyan
Write-Host ("  Npcap            : {0}" -f $(if ($npcapSvc) { $npcapSvc.Status } else { 'No instalado' })) -ForegroundColor Cyan
Write-Host ("  WinDivert        : {0}" -f $(if ($winDivertDrv) { $winDivertDrv.State } else { 'No detectado' })) -ForegroundColor Cyan
Write-Host ("  Snort binario    : {0}" -f $(if (Test-Path $snortExe) { $snortExe } else { 'No instalado' })) -ForegroundColor Cyan

if ($DryRun) {
    Write-Host ''
    Write-Host 'DRY-RUN: plan que se aplicaria sin modificar el sistema:' -ForegroundColor Yellow
    Write-Host "  1. Crear estructura $SnortDir\{etc,rules,log,preproc_rules,tools}"
    Write-Host "  2. Renderizar config\snort.conf.template -> $SnortDir\etc\snort.conf"
    Write-Host "  3. Copiar config\local.rules -> $SnortDir\rules\local.rules"
    Write-Host "  4. Validar con snort.exe -T -c $SnortDir\etc\snort.conf"
    Write-Host "  5. Desplegar snort-notify.ps1 y snort-logrotate.ps1 en $SnortDir"
    Write-Host "  6. Configurar servicio SnortIDS (NSSM), Snort_Notify_Watcher y Snort_LogRotate"
    Write-Host "  7. Actualizar $TargetDir\fortress.manifest.json si existe"
    exit 0
}

# 1. Instalar Npcap si falta y se proporciono instalador
if (-not $npcapSvc) {
    if ($NpcapInstallerPath -and (Test-Path $NpcapInstallerPath)) {
        Write-Step "Instalando Npcap en modo silencioso desde $NpcapInstallerPath..."
        Start-Process -FilePath $NpcapInstallerPath -ArgumentList '/S /loopback_support=yes' -Wait
        $npcapSvc = Get-Service -Name 'npcap' -ErrorAction SilentlyContinue
    }
    if (-not $npcapSvc) {
        throw 'Npcap no esta instalado. Instala Npcap (con Loopback Support) o pasa -NpcapInstallerPath.'
    }
}

# 2. Instalar Snort 2.9.x Win64 si falta y se proporciono instalador/paquete
if (-not (Test-Path $snortExe)) {
    if ($SnortInstallerPath -and (Test-Path $SnortInstallerPath)) {
        if ($SnortInstallerPath -match '\.zip$') {
            Write-Step "Descomprimiendo paquete Snort en $SnortDir..."
            Expand-Archive -Path $SnortInstallerPath -DestinationPath $SnortDir -Force
        } else {
            Write-Step "Ejecutando instalador Snort en $SnortDir..."
            Start-Process -FilePath $SnortInstallerPath -ArgumentList "/S /D=$SnortDir" -Wait
        }
    }
    if (-not (Test-Path $snortExe)) {
        throw "No se encontro $snortExe. Instala Snort 2.9.x Win64 en $SnortDir o pasa -SnortInstallerPath."
    }
}

# 3. Asegurar estructura de directorios y evitar conflicto con WinPcap x86 incluido en Snort
foreach ($sub in @('etc', 'rules', 'log', 'log\archive', 'log\notify', 'state', 'preproc_rules', 'tools')) {
    $d = Join-Path $SnortDir $sub
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
}

$npcapSysDir = "$env:SystemRoot\System32\Npcap"
$snortBinDir = Join-Path $SnortDir 'bin'
if (Test-Path (Join-Path $npcapSysDir 'wpcap.dll')) {
    $bakX86 = Join-Path $snortBinDir 'legacy-x86-winpcap-bak'
    foreach ($dll in @('wpcap.dll', 'Packet.dll', 'WanPacket.dll', 'npptools.dll')) {
        $pDll = Join-Path $snortBinDir $dll
        if (Test-Path $pDll) {
            if (-not (Test-Path $bakX86)) { New-Item -ItemType Directory -Path $bakX86 -Force | Out-Null }
            Move-Item -Path $pDll -Destination (Join-Path $bakX86 $dll) -Force
        }
    }
}

# Anadir Npcap y Snort\bin al PATH de maquina de forma idempotente
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$pathParts = @($machinePath -split ';' | Where-Object { $_ })
$pathChanged = $false
foreach ($need in @($npcapSysDir, $snortBinDir)) {
    if ((Test-Path $need) -and ($pathParts -notcontains $need)) {
        $pathParts += $need
        $pathChanged = $true
    }
    if ((Test-Path $need) -and (($env:PATH -split ';') -notcontains $need)) {
        $env:PATH = "$need;$env:PATH"
    }
}
if ($pathChanged) {
    [Environment]::SetEnvironmentVariable('Path', ($pathParts -join ';'), 'Machine')
}

# 4. Respaldo pre-Snort en TargetDir
$backupPreDir = Join-Path $TargetDir 'backup-pre-snort'
if ((Test-Path $TargetDir) -and (-not (Test-Path $backupPreDir))) {
    New-Item -ItemType Directory -Path $backupPreDir -Force | Out-Null
    foreach ($pair in @(
        @{ Src = (Join-Path $TargetDir 'watchdog.ps1'); Dst = 'watchdog.ps1' },
        @{ Src = (Join-Path $TargetDir 'config\baseline\watchdog.ps1'); Dst = 'baseline-watchdog.ps1' },
        @{ Src = (Join-Path $TargetDir 'fortress.manifest.json'); Dst = 'fortress.manifest.json' }
    )) {
        if (Test-Path $pair.Src) {
            Copy-Item -Path $pair.Src -Destination (Join-Path $backupPreDir $pair.Dst) -Force
        }
    }
    $preState = [ordered]@{
        captured_at = ([DateTime]::UtcNow.ToString('o'))
        machine_path = $machinePath
        wifi_guid = $lan.Guid
        wifi_ip = $lan.LocalIp
        gateway = $lan.GatewayIp
    }
    $preState | ConvertTo-Json -Depth 3 | Set-Content -Path (Join-Path $backupPreDir 'preflight-state.json') -Encoding UTF8
}

# 5. Renderizar snort.conf y copiar local.rules
Write-Step 'Generando snort.conf y local.rules adaptados a la red real...'
$confTplPath = Get-SnortTemplatePath
$rulesSrcPath = Get-SnortRulesSourcePath
if (-not $confTplPath) { throw 'Falta plantilla config\snort.conf.template (repo o despliegue).' }
if (-not $rulesSrcPath) { throw 'Falta fichero de reglas config\local.rules (repo o despliegue).' }

$confDest = Join-Path $SnortDir 'etc\snort.conf'
$confOrig = Join-Path $SnortDir 'etc\snort.conf.orig'
if ((Test-Path $confDest) -and (-not (Test-Path $confOrig))) {
    Copy-Item -Path $confDest -Destination $confOrig -Force
}

$confText = [System.IO.File]::ReadAllText($confTplPath, [System.Text.Encoding]::UTF8)
$confText = $confText.Replace('__HOME_NET__', $lan.SubnetCidr).Replace('__LOCAL_IP__', $lan.LocalIp).Replace('__GATEWAY_IP__', $lan.GatewayIp).Replace('__SNORT_DIR__', $SnortDir.TrimEnd('\'))
# F-08 (4j): escritura atomica de snort.conf, local.rules y threshold.conf.
Write-SnortTextAtomic -Path $confDest -Content $confText
$rulesText = [System.IO.File]::ReadAllText($rulesSrcPath, [System.Text.Encoding]::UTF8)
Write-SnortTextAtomic -Path (Join-Path $SnortDir 'rules\local.rules') -Content $rulesText

# 5b. Copiar filtros anti-ruido (threshold.conf): snort.conf lo incluye y sin el
# la validacion snort -T falla en una instalacion limpia.
$thresholdSrc = Get-SnortThresholdSourcePath
if (-not $thresholdSrc) { throw 'Falta extras\snort\threshold.append (repo o despliegue).' }
$thresholdDest = Join-Path $SnortDir 'etc\threshold.conf'
if ((Test-Path $thresholdDest) -and (-not (Test-Path ($thresholdDest + '.orig')))) {
    Copy-Item -Path $thresholdDest -Destination ($thresholdDest + '.orig') -Force
}
$thresholdText = [System.IO.File]::ReadAllText($thresholdSrc, [System.Text.Encoding]::UTF8)
Write-SnortTextAtomic -Path $thresholdDest -Content $thresholdText
Write-Host '  -> threshold.conf (filtros anti-ruido) desplegado.' -ForegroundColor Green

# 6. Validar configuracion con snort -T
Write-Step 'Validando configuracion con snort -T...'
Push-Location $snortBinDir
try {
    $tOut = (& cmd /c "snort.exe -T -c `"$confDest`" 2>&1" | Out-String)
    if ($LASTEXITCODE -ne 0) {
        Write-Host $tOut -ForegroundColor Red
        throw "snort -T fallo con codigo $LASTEXITCODE"
    }
    Write-Host '  -> snort -T completado sin errores fatales.' -ForegroundColor Green
} finally {
    Pop-Location
}

# 6b. Huella SHA-256 del binario Snort para deteccion de deriva
try {
    $snortHash = (Get-FileHash -LiteralPath $snortExe -Algorithm SHA256 -ErrorAction Stop).Hash
    [System.IO.File]::WriteAllText((Join-Path $snortBinDir 'snort.exe.sha256'), ($snortHash + '  snort.exe' + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
} catch {
    throw ("No se pudo registrar SHA-256 de snort.exe (verify_snort.ps1 lo exige): " + $_.Exception.Message)
}

# 7. Copiar snort-notify.ps1 y snort-logrotate.ps1 e inicializar canal DPAPI ntfy si falta
Write-Step 'Desplegando watcher de alertas y rotacion de logs...'
foreach ($snScript in @('snort-notify.ps1', 'snort-logrotate.ps1', 'snort-health.ps1', 'fortress-health.ps1')) {
    $srcSn = Join-Path $PSScriptRoot $snScript
    if (Test-Path $srcSn) {
        Copy-Item -Path $srcSn -Destination (Join-Path $SnortDir $snScript) -Force
    }
}

$notifyScript = Join-Path $SnortDir 'snort-notify.ps1'
$notifyEnv = Join-Path $SnortDir 'etc\notify.env'
if ((Test-Path $notifyScript) -and (-not (Test-Path $notifyEnv))) {
    & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $notifyScript -EnvFile $notifyEnv -NtfyBaseUrl $NtfyBaseUrl -RotateTopic | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Error ('snort-notify.ps1 -RotateTopic fallo con codigo ' + $LASTEXITCODE + '; no se continua sin canal ntfy.')
        exit 1
    }
    Write-Host "  -> Canal ntfy aleatorio cifrado con DPAPI generado en $notifyEnv." -ForegroundColor Green
}

# F-08 (4j): si el watcher estaba Running se detiene ahora para que el
# re-registro de la tarea y la ACL se apliquen antes de arrancarlo de nuevo.
# El arranque y la verificacion Running (Ready/Running) quedan al final,
# despues de Set-FortressSnortAcl.
$notifyTask = Get-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
if ($notifyTask -and $notifyTask.State -eq 'Running') {
    Write-Host '  -> Deteniendo Snort_Notify_Watcher para recargar el script actualizado...'
    Stop-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
}

# 8. Registrar servicio NSSM SnortIDS y tareas programadas
$nssmExe = if ($NssmPath -and (Test-Path $NssmPath)) {
    $NssmPath
} elseif (Test-Path (Join-Path $SnortDir 'tools\nssm.exe')) {
    Join-Path $SnortDir 'tools\nssm.exe'
} else {
    $cmdNssm = Get-Command nssm.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmdNssm) { $cmdNssm.Source } else { '' }
}

if ($nssmExe) {
    Write-Step "Configurando servicio SnortIDS via NSSM ($nssmExe)..."
    $svcArgs = "-c `"$confDest`" -A fast -i $($lan.NpfDevice) -l `"$SnortDir\log`""
    if (-not (Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue)) {
        & $nssmExe install SnortIDS $snortExe $svcArgs | Out-Null
    } else {
        & $nssmExe stop SnortIDS 2>&1 | Out-Null
        & $nssmExe set SnortIDS Application $snortExe | Out-Null
        & $nssmExe set SnortIDS AppParameters $svcArgs | Out-Null
    }
    & $nssmExe set SnortIDS DisplayName 'Snort IDS (The Fortress)' | Out-Null
    & $nssmExe set SnortIDS AppDirectory $snortBinDir | Out-Null
    & $nssmExe set SnortIDS Start SERVICE_AUTO_START | Out-Null
    & $nssmExe set SnortIDS DependOnService npcap | Out-Null
    & $nssmExe set SnortIDS AppRestartDelay 5000 | Out-Null
    & $nssmExe set SnortIDS AppStdout (Join-Path $SnortDir 'log\snort-service.stdout.log') | Out-Null
    & $nssmExe set SnortIDS AppStderr (Join-Path $SnortDir 'log\snort-service.stderr.log') | Out-Null
    & $nssmExe set SnortIDS AppRotateFiles 1 | Out-Null
    & $nssmExe set SnortIDS AppRotateBytes 5242880 | Out-Null
    & $nssmExe set SnortIDS AppEnvironmentExtra ("PATH=$npcapSysDir;$snortBinDir;$env:SystemRoot\system32;$env:SystemRoot;$env:SystemRoot\System32\Wbem") | Out-Null
    Start-Service -Name 'SnortIDS'
    Write-Host '  -> Servicio SnortIDS activo.' -ForegroundColor Green
} else {
    Write-Warning 'No se encontro nssm.exe; el servicio SnortIDS no fue registrado automaticamente.'
}

$registeredSnortSvc = Get-Service -Name 'SnortIDS' -ErrorAction SilentlyContinue
if (-not $registeredSnortSvc) {
    throw 'SnortIDS no existe tras la integracion (NSSM ausente o registro fallido); no se declara instalacion satisfactoria.'
}
if ($registeredSnortSvc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running) {
    try {
        Start-Service -Name 'SnortIDS' -ErrorAction Stop
        $registeredSnortSvc.WaitForStatus('Running', [TimeSpan]::FromSeconds(30))
    } catch {
        throw ("SnortIDS existe pero no esta en ejecucion: " + $_.Exception.Message)
    }
}

if (Test-Path $notifyScript) {
    $nAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f $notifyScript)
    $nTrigger = @(
        (New-ScheduledTaskTrigger -AtStartup),
        (New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(5)) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650))
    )
    $nSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
    $localSvcAccount = ([System.Security.Principal.SecurityIdentifier]'S-1-5-19').Translate([System.Security.Principal.NTAccount]).Value
    $nPrincipal = New-ScheduledTaskPrincipal -UserId $localSvcAccount -LogonType ServiceAccount
    Register-ScheduledTask -TaskName 'Snort_Notify_Watcher' -Action $nAction -Trigger $nTrigger -Settings $nSettings -Principal $nPrincipal -Force | Out-Null
}

$logRotateScript = Join-Path $SnortDir 'snort-logrotate.ps1'
if (Test-Path $logRotateScript) {
    $rAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f $logRotateScript)
    $rTriggers = @(
        (New-ScheduledTaskTrigger -Daily -At '03:30'),
        (New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(10) -RepetitionInterval (New-TimeSpan -Hours 6) -RepetitionDuration (New-TimeSpan -Days 3650))
    )
    $rSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew
    $rPrincipal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName 'Snort_LogRotate' -Action $rAction -Trigger $rTriggers -Settings $rSettings -Principal $rPrincipal -Force | Out-Null
}

$healthScript = Join-Path $SnortDir 'snort-health.ps1'
if (Test-Path $healthScript) {
    $hAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f $healthScript) -WorkingDirectory $SnortDir
    $hTrigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650)
    $hSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -RestartCount 2 -RestartInterval (New-TimeSpan -Minutes 5)
    Register-ScheduledTask -TaskName 'Snort_Health' -Action $hAction -Trigger $hTrigger -Settings $hSettings -Principal $rPrincipal -Force | Out-Null
    Start-ScheduledTask -TaskName 'Snort_Health' -ErrorAction SilentlyContinue
}

# A3: ACL restringida y por ambitos para C:\Snort, aplicada ANTES de registrar
# la tarea de refresco y arrancar el watcher. SYSTEM/Admins Full en todo el
# arbol; LOCAL SERVICE (Snort_Notify_Watcher) solo RX en bin, etc y su script,
# R en notify.env/alert.ids, y Modify solo en log\notify y state.
Write-Step 'Aplicando ACL restringida a la carpeta de Snort...'
try {
    [void](Set-FortressSnortAcl -SnortDir $SnortDir)
    Write-Host '  -> ACL Snort verificada por ambitos (raiz, bin, etc, log, log\notify, state).' -ForegroundColor Green
} catch {
    throw ('No se pudo endurecer la ACL de ' + $SnortDir + ': ' + $_.Exception.Message)
}

# 8b. Tarea de refresco dinamico de red (IP/subred/puerta de enlace por DHCP).
# A1/A-05: script desplegado y protegido en TargetDir si The Fortress existe;
# en modo standalone se usa una copia protegida dentro de SnortDir\tools.
$refreshScript = ''
if (Test-Path -LiteralPath $TargetDir) {
    $deployedRefresh = Join-Path $TargetDir 'setup-snort.ps1'
    if (-not (Test-Path -LiteralPath $deployedRefresh)) {
        $localSetupSrc = Join-Path $PSScriptRoot 'setup-snort.ps1'
        if (Test-Path -LiteralPath $localSetupSrc) {
            Copy-SnortRevertIfNeeded -SourcePath $localSetupSrc -TargetDir $TargetDir -FileName 'setup-snort.ps1'
        }
    }
    if (Test-Path -LiteralPath $deployedRefresh) {
        $refreshScript = Assert-SnortScriptNotUserWritable -Path (Join-Path $TargetDir 'setup-snort.ps1')
    }
}
if (-not $refreshScript) {
    $standaloneTools = Join-Path $SnortDir 'tools'
    if (-not (Test-Path -LiteralPath $standaloneTools)) { New-Item -ItemType Directory -Path $standaloneTools -Force | Out-Null }
    $localSetupSrc = Join-Path $PSScriptRoot 'setup-snort.ps1'
    if (-not (Test-Path -LiteralPath $localSetupSrc -PathType Leaf)) {
        throw 'No se encontro setup-snort.ps1 junto al script para el refresco standalone.'
    }
    Copy-SnortRevertIfNeeded -SourcePath $localSetupSrc -TargetDir $standaloneTools -FileName 'setup-snort.ps1'
    $revStandalone = Get-SnortRevertPath
    if ($revStandalone) { Copy-SnortRevertIfNeeded -SourcePath $revStandalone -TargetDir $standaloneTools -FileName 'revert_snort.ps1' }
    $verifyStandalone = Get-SnortRevertPath -FileName 'verify_snort.ps1'
    if ($verifyStandalone) { Copy-SnortRevertIfNeeded -SourcePath $verifyStandalone -TargetDir $standaloneTools -FileName 'verify_snort.ps1' }
    $refreshScript = Assert-SnortScriptNotUserWritable -Path (Join-Path $standaloneTools 'setup-snort.ps1')
}
$netAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}" -RefreshNetwork -TargetDir "{1}" -SnortDir "{2}"' -f $refreshScript, $TargetDir, $SnortDir)
$netTriggers = @(
    (New-ScheduledTaskTrigger -AtStartup),
    (New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(12)) -RepetitionInterval (New-TimeSpan -Minutes 15) -RepetitionDuration (New-TimeSpan -Days 3650))
)
$netSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
$netPrincipal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -TaskName 'Snort_NetRefresh' -Action $netAction -Trigger $netTriggers -Settings $netSettings -Principal $netPrincipal -Force | Out-Null
# Guardar el GUID del adaptador para detectar cambios de NIC en el proximo refresco.
try { [System.IO.File]::WriteAllText((Join-Path $SnortDir 'etc\.npf-guid'), [string]$lan.Guid, (New-Object System.Text.UTF8Encoding($false))) } catch { }

# Npcap en modo AdminOnly (solo administradores pueden abrir capturas)
try {
    if (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Npcap') {
        Set-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Npcap' -Name 'AdminOnly' -Value 1 -Type DWord -ErrorAction Stop
        Write-Host '  -> Npcap AdminOnly=1.' -ForegroundColor Green
    }
} catch {
    Write-Warning ("No se pudo fijar Npcap AdminOnly=1: " + $_.Exception.Message)
}

# 9. Sincronizar watchdog.ps1 y manifiesto en TargetDir si existe
if (Test-Path $TargetDir) {
    $wdSrc = Join-Path $PSScriptRoot 'watchdog.ps1'
    if (Test-Path $wdSrc) { Copy-SnortRevertIfNeeded -SourcePath $wdSrc -TargetDir $TargetDir -FileName 'watchdog.ps1' }

    $revSrc = Get-SnortRevertPath
    if ($revSrc) { Copy-SnortRevertIfNeeded -SourcePath $revSrc -TargetDir $TargetDir }

    $verifySrc = Get-SnortRevertPath -FileName 'verify_snort.ps1'
    if ($verifySrc) {
        Copy-SnortRevertIfNeeded -SourcePath $verifySrc -TargetDir $TargetDir -FileName 'verify_snort.ps1'
        if ((Test-Path -LiteralPath $SnortDir) -and ([System.IO.Path]::GetFullPath($SnortDir) -ne [System.IO.Path]::GetFullPath($TargetDir))) {
            Copy-SnortRevertIfNeeded -SourcePath $verifySrc -TargetDir $SnortDir -FileName 'verify_snort.ps1'
        }
    }

    $intScript = Join-Path $TargetDir 'integrity-check.ps1'
    if (Test-Path $intScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $intScript -Create -TargetDir $TargetDir | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Error ('integrity-check.ps1 -Create fallo con codigo ' + $LASTEXITCODE + '.')
            exit 1
        }
    }
}

# F-08 (4j): el watcher se arranca SOLO despues de aplicar la ACL completa.
# Cubre State Ready y State Running; exige Running a los 5s y a los 30s.
$notifyTaskFinal = Get-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
if (-not $notifyTaskFinal) {
    Write-Error 'No existe la tarea Snort_Notify_Watcher tras la integracion.'
    exit 1
}
if ($notifyTaskFinal.State -eq 'Ready') {
    Start-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
} elseif ($notifyTaskFinal.State -eq 'Running') {
    Stop-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Start-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
} else {
    Write-Error ('Snort_Notify_Watcher en estado inesperado: ' + $notifyTaskFinal.State)
    exit 1
}
Start-Sleep -Seconds 5
$notifyTaskAfter5 = Get-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
if (-not $notifyTaskAfter5 -or $notifyTaskAfter5.State -ne 'Running') {
    Write-Error 'Snort_Notify_Watcher no quedo Running 5s despues del arranque.'
    exit 1
}
Start-Sleep -Seconds 30
$notifyTaskAfter30 = Get-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
if (-not $notifyTaskAfter30 -or $notifyTaskAfter30.State -ne 'Running') {
    Write-Error 'Snort_Notify_Watcher no sigue Running 30s despues del arranque.'
    exit 1
}
Write-Host '  -> Snort_Notify_Watcher Running y estable (5s y 30s).' -ForegroundColor Green

Write-Host '[OK] Integracion de Snort IDS completada.' -ForegroundColor Green
} finally {
    if ($snortStateLockHeld -and (Get-Command Exit-FortressStateLock -ErrorAction SilentlyContinue)) { Exit-FortressStateLock }
    if ($snortLockMutex) {
        try { $snortLockMutex.ReleaseMutex() } catch { $null = $_ }
        try { $snortLockMutex.Dispose() } catch { $null = $_ }
    }
}
exit 0
