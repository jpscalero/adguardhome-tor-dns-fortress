#Requires -Version 5.1
<#
.SYNOPSIS
    Estado, prueba y alertas externas opt-in (ntfy / Telegram).

.DESCRIPTION
    Envia avisos cuando el pipeline cae, cuando el failsafe entra en modo
    emergencia o cuando Tor rota circuito. Es opt-in: sin ALERTS_ENABLED=1 y
    una URL de ntfy o un bot de Telegram en config\.env no sale nada.

    El cuerpo del aviso solo contiene equipo, nivel, codigo, mensaje fijo y
    marca de tiempo. Nunca incluye dominios consultados, IPs de destino ni
    rutas locales. La URL y los tokens no se imprimen ni se registran.

    Llamado desde watchdog.ps1 y failsafe-dns.ps1 a traves de la funcion
    Send-FortressAlert de fortress-health.ps1. Este script es la via manual.

.PARAMETER TargetDir
    Carpeta de la fortaleza. Por defecto FORTRESS_DIR o C:\AdGuardHome.

.PARAMETER Status
    Muestra si las alertas estan activas, que canales hay y el ultimo envio.

.PARAMETER Test
    Envia una alerta de prueba por todos los canales configurados.

.PARAMETER Simulate
    Genera la alerta asociada a un evento (pipeline, tor, failsafe, bridge).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
#>

[CmdletBinding()]
param(
    [string]$TargetDir = '',
    [switch]$Status,
    [switch]$Test,
    [ValidateSet('pipeline', 'tor', 'failsafe', 'bridge')]
    [string]$Simulate = ''
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (Test-Path $healthHelper) { . $healthHelper }

$ErrorActionPreference = 'Stop'

if (-not $TargetDir) {
    $TargetDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}

function Get-MaskedUrl {
    param([string]$Url)
    if (-not $Url) { return '(sin configurar)' }
    if ((Get-Command Test-FortressNtfyUrl -ErrorAction SilentlyContinue) -and (-not (Test-FortressNtfyUrl -Url $Url))) {
        return '(URL rechazada: usa https:// o http://127.0.0.1)'
    }
    try {
        $uri = [Uri]$Url
        return ($uri.Scheme + '://' + $uri.Host + '/***')
    } catch {
        return '(URL invalida)'
    }
}

$config = Get-FortressAlertConfig -AdGuardDir $TargetDir
$showStatus = $Status.IsPresent
if (-not $Test -and -not $Simulate) { $showStatus = $true }

if ($Test -or $Simulate) {
    $code = 'TEST'
    $level = 'INFO'
    $message = 'Prueba manual de alertas externas.'
    if ($Simulate -eq 'pipeline') {
        $code = 'PIPELINE_FAIL'
        $level = 'WARN'
        $message = 'Simulacion: pipeline Tor/puente/AdGuard no sano.'
    } elseif ($Simulate -eq 'tor') {
        $code = 'TOR_PORT_DOWN'
        $level = 'WARN'
        $message = 'Simulacion: puerto SOCKS5 de Tor sin respuesta.'
    } elseif ($Simulate -eq 'failsafe') {
        $code = 'FAILSAFE_EMERGENCY'
        $level = 'ERROR'
        $message = 'Simulacion: AdGuard no responde; modo emergencia.'
    } elseif ($Simulate -eq 'bridge') {
        $code = 'BRIDGE_FAIL'
        $level = 'WARN'
        $message = 'Simulacion: puente DoH/Tor sin resolver.'
    }

    if (-not $config.Enabled) {
        Write-Host 'Alertas desactivadas: define ALERTS_ENABLED=1 en config\.env.' -ForegroundColor Yellow
        exit 2
    }

    Write-Host ('Enviando alerta {0} ({1})...' -f $code, $level) -ForegroundColor Cyan
    $result = Send-FortressAlert -Code $code -Level $level -Message $message -AdGuardDir $TargetDir -Force
    if ($result.Sent) {
        Write-Host ('Enviada por: {0}' -f ($result.Channels -join ', ')) -ForegroundColor Green
        exit 0
    }
    if ($result.Skipped) {
        Write-Host ('No enviada: {0}' -f $result.Skipped) -ForegroundColor Yellow
        exit 2
    }
    Write-Host ('No enviada: {0}' -f ($result.Errors -join '; ')) -ForegroundColor Red
    exit 1
}

# Estado (accion por defecto)
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host '   ALERTAS EXTERNAS - FORTALEZA DNS' -ForegroundColor Cyan
Write-Host '==========================================================' -ForegroundColor Cyan
Write-Host ''
Write-Host ('  .env ............ {0}' -f $config.EnvFile)
Write-Host ('  Activas ......... {0}' -f $(if ($config.Enabled) { 'si' } else { 'no (opt-in desactivado)' }))
Write-Host ('  ntfy ............ {0}' -f (Get-MaskedUrl -Url $config.NtfyUrl))
Write-Host ('  Telegram ........ {0}' -f $(if ($config.TelegramToken -and $config.TelegramChatId) { 'configurado' } else { '(sin configurar)' }))
Write-Host ('  Intervalo minimo  {0} s por codigo' -f $config.MinIntervalSeconds)
Write-Host '  Contenido envio   equipo, nivel, codigo, mensaje y hora UTC (nunca consultas)' -ForegroundColor DarkGray
Write-Host ''

$statePath = Join-Path $TargetDir 'data\alert-state.json'
if (Test-Path $statePath) {
    try {
        $state = Get-Content -Path $statePath -Raw | ConvertFrom-Json
        Write-Host 'Ultimo envio registrado:' -ForegroundColor Cyan
        if ($state.lastSentAt) {
            Write-Host ('  {0} ({1})' -f $state.lastSentAt, $state.lastCode)
        }
        foreach ($prop in $state.PSObject.Properties) {
            if ($prop.Name -in @('lastSentAt', 'lastCode')) { continue }
            Write-Host ('  {0}: {1}' -f $prop.Name, $prop.Value) -ForegroundColor DarkGray
        }
    } catch {
        Write-Warning ('No se pudo leer {0}' -f $statePath)
    }
} else {
    Write-Host 'Sin envios registrados todavia.' -ForegroundColor DarkGray
}
Write-Host ''
Write-Host 'Prueba: powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test' -ForegroundColor DarkGray
exit 0
