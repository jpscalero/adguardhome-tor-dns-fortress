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
    [switch]$Undo
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$ErrorActionPreference = 'Stop'
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

function Write-Step {
    param([string]$Message)
    Write-Host ('[*] ' + $Message) -ForegroundColor Yellow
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
    $revertPath = Join-Path $TargetDir 'revert_snort.ps1'
    if (-not (Test-Path $revertPath)) { $revertPath = Join-Path $repoRoot 'revert_snort.ps1' }
    if (-not (Test-Path $revertPath)) {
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
foreach ($sub in @('etc', 'rules', 'log', 'log\archive', 'log\notify', 'preproc_rules', 'tools')) {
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
$confTplPath = Join-Path $repoRoot 'config\snort.conf.template'
$rulesSrcPath = Join-Path $repoRoot 'config\local.rules'
if (-not (Test-Path $confTplPath)) { throw "Falta plantilla $confTplPath" }
if (-not (Test-Path $rulesSrcPath)) { throw "Falta fichero de reglas $rulesSrcPath" }

$confDest = Join-Path $SnortDir 'etc\snort.conf'
$confOrig = Join-Path $SnortDir 'etc\snort.conf.orig'
if ((Test-Path $confDest) -and (-not (Test-Path $confOrig))) {
    Copy-Item -Path $confDest -Destination $confOrig -Force
}

$confText = [System.IO.File]::ReadAllText($confTplPath, [System.Text.Encoding]::UTF8)
$confText = $confText.Replace('__HOME_NET__', $lan.SubnetCidr).Replace('__LOCAL_IP__', $lan.LocalIp).Replace('__GATEWAY_IP__', $lan.GatewayIp).Replace('__SNORT_DIR__', $SnortDir.TrimEnd('\'))
[System.IO.File]::WriteAllText($confDest, $confText, (New-Object System.Text.UTF8Encoding($false)))
Copy-Item -Path $rulesSrcPath -Destination (Join-Path $SnortDir 'rules\local.rules') -Force

# 5b. Copiar filtros anti-ruido (threshold.conf): snort.conf lo incluye y sin el
# la validacion snort -T falla en una instalacion limpia.
$thresholdSrc = Join-Path $repoRoot 'extras\snort\threshold.append'
if (-not (Test-Path $thresholdSrc)) { $thresholdSrc = Join-Path $PSScriptRoot '..\extras\snort\threshold.append' }
if (-not (Test-Path $thresholdSrc)) { throw "Falta $thresholdSrc" }
$thresholdDest = Join-Path $SnortDir 'etc\threshold.conf'
if ((Test-Path $thresholdDest) -and (-not (Test-Path ($thresholdDest + '.orig')))) {
    Copy-Item -Path $thresholdDest -Destination ($thresholdDest + '.orig') -Force
}
Copy-Item -Path $thresholdSrc -Destination $thresholdDest -Force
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
    Write-Warning ("No se pudo registrar SHA-256 de snort.exe: " + $_.Exception.Message)
}

# 7. Copiar snort-notify.ps1 y snort-logrotate.ps1 e inicializar canal DPAPI ntfy si falta
Write-Step 'Desplegando watcher de alertas y rotacion de logs...'
foreach ($snScript in @('snort-notify.ps1', 'snort-logrotate.ps1', 'snort-health.ps1')) {
    $srcSn = Join-Path $PSScriptRoot $snScript
    if (Test-Path $srcSn) {
        Copy-Item -Path $srcSn -Destination (Join-Path $SnortDir $snScript) -Force
    }
}

$notifyScript = Join-Path $SnortDir 'snort-notify.ps1'
$notifyEnv = Join-Path $SnortDir 'etc\notify.env'
if ((Test-Path $notifyScript) -and (-not (Test-Path $notifyEnv))) {
    & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $notifyScript -EnvFile $notifyEnv -NtfyBaseUrl $NtfyBaseUrl -RotateTopic | Out-Null
    Write-Host "  -> Canal ntfy aleatorio cifrado con DPAPI generado en $notifyEnv." -ForegroundColor Green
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

if (Test-Path $notifyScript) {
    $nAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File "{0}"' -f $notifyScript)
    $nTrigger = New-ScheduledTaskTrigger -AtStartup
    $nSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit (New-TimeSpan -Days 3650)
    $localSvcAccount = ([System.Security.Principal.SecurityIdentifier]'S-1-5-19').Translate([System.Security.Principal.NTAccount]).Value
    $nPrincipal = New-ScheduledTaskPrincipal -UserId $localSvcAccount -LogonType ServiceAccount
    Register-ScheduledTask -TaskName 'Snort_Notify_Watcher' -Action $nAction -Trigger $nTrigger -Settings $nSettings -Principal $nPrincipal -Force | Out-Null
    Start-ScheduledTask -TaskName 'Snort_Notify_Watcher' -ErrorAction SilentlyContinue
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
    $wdDst = Join-Path $TargetDir 'watchdog.ps1'
    if (Test-Path $wdSrc) { Copy-Item -Path $wdSrc -Destination $wdDst -Force }

    $revSrc = Join-Path $repoRoot 'revert_snort.ps1'
    if (Test-Path $revSrc) { Copy-Item -Path $revSrc -Destination (Join-Path $TargetDir 'revert_snort.ps1') -Force }

    $intScript = Join-Path $TargetDir 'integrity-check.ps1'
    if (Test-Path $intScript) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $intScript -Create -TargetDir $TargetDir | Out-Null
    }
}

Write-Host '[OK] Integracion de Snort IDS completada.' -ForegroundColor Green
exit 0
