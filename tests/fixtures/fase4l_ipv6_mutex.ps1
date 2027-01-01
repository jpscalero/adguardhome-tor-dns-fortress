[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Fixture de pruebas con parametros usados por funciones dot-sourceadas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $repo 'scripts\fortress-health.ps1')
function Assert-Eq {
    param($Actual, $Expected, [string]$Name)
    if ($Actual -ne $Expected) { throw ('FAIL ' + $Name + ': actual=' + $Actual + ' esperado=' + $Expected) }
}
$cases = @(
    @{ v = 0; e = 'Enabled'; d = $false; n = 'val_0' },
    @{ v = 0x20; e = 'Enabled'; d = $false; n = 'val_0x20' },
    @{ v = 255; e = 'Disabled'; d = $true; n = 'val_255' },
    @{ v = -1; e = 'Disabled'; d = $true; n = 'val_minus1' },
    @{ v = 0xFFFFFFFF; e = 'Disabled'; d = $true; n = 'val_0xFFFFFFFF' },
    @{ v = $null; e = 'Enabled'; d = $false; n = 'val_null' }
)
foreach ($c in $cases) {
    $p = ConvertTo-FortressIpv6Policy -RawValue $c.v
    Assert-Eq $p.Policy $c.e ($c.n + '_policy')
    Assert-Eq $p.Disabled $c.d ($c.n + '_disabled')
    Assert-Eq $p.Known $true ($c.n + '_known')
}
Assert-Eq (ConvertTo-FortressIpv6Policy -RawValue $null -HasValue $false).Policy 'Enabled' 'absent_policy'
Assert-Eq (ConvertTo-FortressIpv6Policy -RawValue 'no-numero').Policy 'Unknown' 'invalid_policy'
$r = ConvertTo-FortressIpv6Policy -RawValue 255 -ReadError $true
Assert-Eq $r.Policy 'Unknown' 'readerror_policy'
Assert-Eq $r.Known $false 'readerror_known'
Assert-Eq $r.Value 'read-error' 'readerror_value'
$health = Get-Content -LiteralPath (Join-Path $repo 'scripts\fortress-health.ps1') -Raw
foreach ($status in @('Disabled', 'EnabledNoConnectivity', 'Operational', 'Partial', 'Unknown')) {
    if (-not $health.Contains("'" + $status + "'")) { throw ('Falta estado A-15: ' + $status) }
}
# Mutex: ownership del hilo, reentrada sin doble adquisicion y doble liberacion inocua
$name = 'Local\FortressLTest-' + [guid]::NewGuid().ToString('N')
$m = New-FortressSharedMutex -Name $name
Assert-Eq ($m.WaitOne(0)) $true 'mutex_wait'
$script:FortressStateMutex = $m
$script:FortressStateLockOwner = [System.Threading.Thread]::CurrentThread.ManagedThreadId
Assert-Eq (Enter-FortressStateLock -TimeoutMs 0) $true 'reentrant_enter'
Assert-Eq (Enter-FortressStateLock -TimeoutMs 0) $true 'reentrant_enter_twice'
Exit-FortressStateLock
Assert-Eq ($null -eq $script:FortressStateMutex) $true 'released_null'
Exit-FortressStateLock
$m2 = New-FortressSharedMutex -Name $name
Assert-Eq ($m2.WaitOne(0)) $true 'mutex_reacquire_after_release'
$m2.ReleaseMutex()
$m2.Dispose()
$script:FortressStateMutex = $null
$script:FortressStateLockOwner = $null
Write-Output 'ALL_FASE4L_IPV6_MUTEX_OK'
