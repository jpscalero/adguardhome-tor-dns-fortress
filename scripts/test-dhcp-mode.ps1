# ==============================================================================
# Prueba controlada del modo DHCP (2026-11-28)
# - Pausa failsafe/guard/watchdog para que no reimpongan 127.0.0.1.
# - Desactiva SOLO las reglas de DNS 53 (UDP/TCP) durante la prueba.
# - Deja Ethernet en DHCP y comprueba router, sistema y web.
# - Restaura SIEMPRE las reglas, el DNS 127.0.0.1 y las tareas.
# ==============================================================================
param(
    [string]$AdGuardDir = 'C:\AdGuardHome',
    [int]$InterfaceIndex = 0,
    [string]$Router = ''
)

$ErrorActionPreference = 'Continue'
$dir = $AdGuardDir
$dataDir = Join-Path $dir 'data'
if (-not (Test-Path $dataDir)) { New-Item -ItemType Directory -Path $dataDir -Force | Out-Null }
$log = Join-Path $dataDir ('dhcp-mode-' + (Get-Date -Format 'yyyyMMdd') + '.txt')

if ($InterfaceIndex -le 0 -or -not $Router) {
    $defaultRoute = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Where-Object { $_.NextHop -and $_.NextHop -ne '0.0.0.0' } |
        Sort-Object RouteMetric, InterfaceMetric |
        Select-Object -First 1
    if ($InterfaceIndex -le 0 -and $defaultRoute) { $InterfaceIndex = [int]$defaultRoute.InterfaceIndex }
    if (-not $Router -and $defaultRoute) { $Router = [string]$defaultRoute.NextHop }
}
$iface = if ($InterfaceIndex -gt 0) { $InterfaceIndex } else { 14 }
$router = if ($Router) { $Router } else { '192.168.0.1' }

$candidateTasks = @(
    'AdGuardHome_Fortress_Failsafe',
    'AdGuardHome_Fortress_Analyzer',
    'AdGuardHome_Fortress_Guard',
    'AdGuardHome_Fortress_Watchdog',
    'AdGuardHome_DNS_Failsafe'
)
$tasks = @()
foreach ($ct in $candidateTasks) {
    $existingTask = Get-ScheduledTask -TaskName $ct -ErrorAction SilentlyContinue
    if ($existingTask -and $existingTask.State -ne 'Disabled') {
        $tasks += $ct
    }
}
$rules = @('AdGuard_Block_Outbound_DNS_UDP', 'AdGuard_Block_Outbound_DNS_TCP')
$origRules = @{}
$result = $false

function L {
    param([string]$m)
    $line = '[' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '] ' + $m
    Write-Host $line
    try { Add-Content -Path $log -Value $line -Encoding UTF8 } catch { }
}
Set-Content -Path $log -Value ('Prueba DHCP ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) -Encoding UTF8

L 'Inicio. Guardando estado de reglas.'
foreach ($r in $rules) {
    $rule = Get-NetFirewallRule -Name $r -ErrorAction SilentlyContinue
    if ($rule) {
        $origRules[$r] = [string]$rule.Enabled
        L ("Regla {0}: {1}" -f $r, $rule.Enabled)
    } else { L ("Regla ausente: " + $r) }
}

try {
    L 'Pausando tareas que reimponen DNS/reglas.'
    foreach ($t in $tasks) {
        try {
            Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
            Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
            L ('Pausada: ' + $t)
        } catch { L ('No se pudo pausar ' + $t + ': ' + $_.Exception.Message) }
    }
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -match 'failsafe-dns\.ps1|watchdog\.ps1|watchdog-guard\.ps1' } |
        ForEach-Object { try { Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop; L ('Proceso detenido: ' + $_.ProcessId) } catch { } }

    L 'Desactivando reglas DNS 53.'
    foreach ($r in $rules) {
        try { Disable-NetFirewallRule -Name $r -ErrorAction Stop; L ('Desactivada: ' + $r) } catch { L ('ERROR al desactivar ' + $r + ': ' + $_.Exception.Message) }
    }

    L 'Poniendo Ethernet en DHCP.'
    Set-DnsClientServerAddress -InterfaceIndex $iface -ResetServerAddresses -ErrorAction Stop
    Clear-DnsClientCache
    Start-Sleep -Seconds 3
    $dns = @(Get-DnsClientServerAddress -InterfaceIndex $iface -AddressFamily IPv4 | Select-Object -ExpandProperty ServerAddresses)
    L ('DNS tras DHCP: ' + (($dns | Where-Object { $_ }) -join ','))

    L 'Sonda TCP 53 al router.'
    $tcp = Test-NetConnection -ComputerName $router -Port 53 -InformationLevel Quiet -WarningAction SilentlyContinue
    L ('TCP 53 router: ' + $tcp)

    L ('Resolucion al router ' + $router + '.')
    try {
        $rr = Resolve-DnsName -Name 'example.com' -Server $router -DnsOnly -ErrorAction Stop | Where-Object { $_.Type -eq 'A' } | Select-Object -First 1
        L ('Router A: ' + $rr.IPAddress)
    } catch { L ('Router ERROR: ' + $_.Exception.Message) }

    L 'Resolucion del sistema (DHCP).'
    try {
        $rs = Resolve-DnsName -Name 'example.com' -DnsOnly -ErrorAction Stop | Where-Object { $_.Type -eq 'A' } | Select-Object -First 1
        L ('Sistema A: ' + $rs.IPAddress)
        $result = $true
    } catch { L ('Sistema ERROR: ' + $_.Exception.Message) }

    L 'Prueba HTTPS (sin depender de la sonda DNS).'
    try {
        $web = Invoke-WebRequest -Uri 'https://example.com' -UseBasicParsing -TimeoutSec 12 -ErrorAction Stop
        L ('HTTPS status: ' + $web.StatusCode)
        if ($web.StatusCode -eq 200) { $result = $true }
    } catch { L ('HTTPS ERROR: ' + $_.Exception.Message) }
}
catch {
    L ('ERROR en la prueba: ' + $_.Exception.Message)
}
finally {
    L 'Restaurando entorno de fortaleza.'
    foreach ($r in $rules) {
        try {
            if ($origRules.ContainsKey($r) -and $origRules[$r] -eq 'True') {
                Enable-NetFirewallRule -Name $r -ErrorAction Stop
                L ('Reactivada: ' + $r)
            }
        } catch { L ('ERROR al reactivar ' + $r + ': ' + $_.Exception.Message) }
    }

    try {
        Set-DnsClientServerAddress -InterfaceIndex $iface -ServerAddresses '127.0.0.1' -ErrorAction Stop
        Clear-DnsClientCache
        L 'DNS restaurado a 127.0.0.1.'
    } catch { L ('ERROR al restaurar DNS: ' + $_.Exception.Message) }

    foreach ($t in $tasks) {
        try {
            Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
            Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
            L ('Rehabilitada y arrancada: ' + $t)
        } catch { L ('ERROR al rehabilitar ' + $t + ': ' + $_.Exception.Message) }
    }
    Start-Sleep -Seconds 8
    $after = @(Get-DnsClientServerAddress -InterfaceIndex $iface -AddressFamily IPv4 | Select-Object -ExpandProperty ServerAddresses)
    L ('DNS final: ' + (($after | Where-Object { $_ }) -join ','))
    try {
        $final = Resolve-DnsName -Name 'example.com' -Server '127.0.0.1' -DnsOnly -ErrorAction Stop | Where-Object { $_.Type -eq 'A' } | Select-Object -First 1
        L ('AdGuard final A: ' + $final.IPAddress)
    } catch { L ('AdGuard final ERROR: ' + $_.Exception.Message) }
    $hb = Join-Path $dir 'watchdog.heartbeat'
    if (Test-Path $hb) { L ('Heartbeat edad: ' + [int]((Get-Date) - (Get-Item $hb).LastWriteTime).TotalSeconds + 's') }
    L ('Resultado DHCP funcional: ' + $result)
    L 'Fin.'
}
if ($result) { exit 0 } else { exit 1 }
