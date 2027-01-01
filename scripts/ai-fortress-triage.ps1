#Requires -Version 5.1
<#
.SYNOPSIS
    Triaje post-incidente y auditoria supply-chain del diff de audit-filter-lists.ps1.
.DESCRIPTION
    Reune evidencia local (servicios, tareas, integridad, estado DNS y logs
    recientes) y compara los scripts criticos con su copia en git o backup.
    Solo lectura: no modifica servicios, ficheros ni registro.
#>
param(
    [string]$TargetDir = 'C:\AdGuardHome',
    [string]$RepoDir = (Split-Path -Parent $PSScriptRoot),
    [string]$OutputDir = 'C:\FortressXDR\logs',
    [switch]$Json
)

$ErrorActionPreference = 'Continue'
$result = [ordered]@{
    timestamp = (Get-Date).ToUniversalTime().ToString('o')
    host = $env:COMPUTERNAME
    targetDir = $TargetDir
    services = @()
    tasks = @()
    files = @()
    supplyChain = @()
    dns = @()
}

$watch = @('AdGuardHome', 'GoodbyeDPI', 'SnortIDS', 'tor', 'WinDefend')
foreach ($name in $watch) {
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    $result.services += [pscustomobject]@{
        name = $name
        status = if ($svc) { [string]$svc.Status } else { 'Absent' }
    }
}

$taskNames = @(
    'AdGuardHome_Fortress_Analyzer',
    'AdGuardHome_Fortress_DoHBridge',
    'AdGuardHome_Fortress_Failsafe',
    'AdGuardHome_Fortress_Guard',
    'AdGuardHome_Fortress_UpstreamRotate',
    'AdGuardHome_Fortress_Watchdog',
    'FortressXDR_Daemon',
    'FortressXDR_IntelUpdate'
)
foreach ($tn in $taskNames) {
    $t = Get-ScheduledTask -TaskName $tn -ErrorAction SilentlyContinue
    $result.tasks += [pscustomobject]@{
        name = $tn
        state = if ($t) { [string]$t.State } else { 'Absent' }
    }
}

$crit = @('ai_dns_guard.js', 'decoy_dns.js', 'doh-tor-bridge.js', 'audit-filter-lists.ps1', 'watchdog.ps1')
foreach ($rel in $crit) {
    $deployed = Join-Path $TargetDir $rel
    $repo = Join-Path (Join-Path $RepoDir 'scripts') $rel
    $dHash = $null
    $rHash = $null
    if (Test-Path -LiteralPath $deployed) {
        $dHash = (Get-FileHash -LiteralPath $deployed -Algorithm SHA256).Hash
    }
    if (Test-Path -LiteralPath $repo) {
        $rHash = (Get-FileHash -LiteralPath $repo -Algorithm SHA256).Hash
    }
    $result.files += [pscustomobject]@{
        file = $rel
        deployed = [bool](Test-Path -LiteralPath $deployed)
        repo = [bool](Test-Path -LiteralPath $repo)
        match = [bool]($dHash -and $rHash -and ($dHash -eq $rHash))
    }
}

# Auditoria supply-chain: cambios sin commit en scripts criticos del repo.
try {
    if ((Test-Path -LiteralPath (Join-Path $RepoDir '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
        $dirty = & git -C $RepoDir status --porcelain -- scripts 2>$null
        $result.supplyChain = @($dirty | Where-Object { $_ -match 'audit-filter-lists|ai_dns|decoy_dns|doh-tor-bridge' })
    }
} catch {
    $result.supplyChain = @('ERROR: ' + $_.Exception.Message)
}

# Comprobacion DNS minima (solo lectura).
foreach ($d in @('example.com', 'www.wikipedia.org', 'doubleclick.net')) {
    $ans = $null
    try {
        $ans = Resolve-DnsName -Name $d -Type A -DnsOnly -ErrorAction Stop |
            Where-Object { $_.IPAddress } | Select-Object -First 1 -ExpandProperty IPAddress
    } catch {
        $ans = $null
    }
    $result.dns += [pscustomobject]@{ domain = $d; answer = if ($ans) { $ans } else { 'NXDOMAIN/ERROR' } }
}

if ($Json) {
    $result | ConvertTo-Json -Depth 5
} else {
    Write-Host '=== Fortress Triage ===' -ForegroundColor Cyan
    Write-Host ('Timestamp: ' + $result.timestamp)
    Write-Host 'Servicios:'
    $result.services | Format-Table -AutoSize | Out-String | Write-Host
    Write-Host 'Tareas:'
    $result.tasks | Format-Table -AutoSize | Out-String | Write-Host
    Write-Host 'Ficheros (deployed vs repo):'
    $result.files | Format-Table -AutoSize | Out-String | Write-Host
    Write-Host 'DNS:'
    $result.dns | Format-Table -AutoSize | Out-String | Write-Host
    if ($result.supplyChain.Count -gt 0) {
        Write-Host 'Supply-chain (cambios sin commit en scripts criticos):' -ForegroundColor Yellow
        $result.supplyChain | ForEach-Object { Write-Host ('  ' + $_) }
    } else {
        Write-Host 'Supply-chain: scripts criticos sin cambios pendientes.' -ForegroundColor Green
    }
}

try {
    if (-not (Test-Path -LiteralPath $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $outFile = Join-Path $OutputDir ("triage-$stamp.json")
    $result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $outFile -Encoding UTF8
} catch {
    Write-Warning ('No se pudo guardar el informe: ' + $_.Exception.Message)
}
exit 0
