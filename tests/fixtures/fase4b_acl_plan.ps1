$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $repo 'scripts\fortress-health.ps1')

$plan = @(Get-FortressSnortAclPlan -SnortDir 'C:\Snort')
function Get-Op {
    param([string]$Name)
    $op = @($plan | Where-Object { $_.Name -eq $Name })
    if ($op.Count -ne 1) { throw ("Plan ACL sin operacion unica: " + $Name) }
    return $op[0]
}
function Get-JoinedArgs {
    param([object]$Op)
    return (@($Op.Args) -join '|')
}

$root = Get-Op 'root'
$rootArgs = Get-JoinedArgs $root
if ($root.Path -ne 'C:\Snort') { throw 'root path incorrecto' }
if ($rootArgs -notmatch '\|/inheritance:r\|') { throw 'root sin /inheritance:r' }
if ($rootArgs -notmatch '\|/T\|/C$') { throw 'root sin /T /C' }
if ($rootArgs -notmatch '\*S-1-5-18:\(OI\)\(CI\)F') { throw 'root sin SYSTEM Full' }
if ($rootArgs -notmatch '\*S-1-5-32-544:\(OI\)\(CI\)F') { throw 'root sin Administradores Full' }
if ($rootArgs -notmatch '\|/remove:g\|.*\*S-1-5-19(\||$)') { throw 'root no retira LOCAL SERVICE del arbol' }
if ($rootArgs -notmatch '\|/remove:g\|.*\*S-1-5-32-545(\||$)') { throw 'root no retira Users' }
if ($rootArgs -match '\*S-1-5-19:\(') { throw 'root no debe conceder permisos a LOCAL SERVICE' }

foreach ($name in @('bin', 'etc')) {
    $op = Get-Op $name
    $a = Get-JoinedArgs $op
    if ($op.Path -ne ('C:\Snort\' + $name)) { throw ("path incorrecto en " + $name) }
    if ($a -notmatch '\*S-1-5-19:\(OI\)\(CI\)RX') { throw ($name + ' sin RX para LOCAL SERVICE') }
    if ($a -match '\*S-1-5-19:\(OI\)\(CI\)(M|F|W|D)') { throw ($name + ' da escritura a LOCAL SERVICE') }
    if ($a -notmatch '\|/T\|/C$') { throw ($name + ' sin /T /C') }
}

foreach ($name in @('log_notify', 'state')) {
    $op = Get-Op $name
    $a = Get-JoinedArgs $op
    if ($a -notmatch '\*S-1-5-19:\(OI\)\(CI\)M') { throw ($name + ' sin Modify para LOCAL SERVICE') }
    if ($a -match '\*S-1-5-19:\(OI\)\(CI\)(F|W)') { throw ($name + ' da permisos excesivos') }
}
$lnPath = (Get-Op 'log_notify').Path
$stPath = (Get-Op 'state').Path
if ($lnPath -ne 'C:\Snort\log\notify') { throw 'log_notify path incorrecto' }
if ($stPath -ne 'C:\Snort\state') { throw 'state path incorrecto' }

foreach ($name in @('alert', 'notify_env')) {
    $op = Get-Op $name
    $a = Get-JoinedArgs $op
    if ($a -notmatch '\*S-1-5-19:R(\||$)') { throw ($name + ' sin Read para LOCAL SERVICE') }
    if ($a -match '\*S-1-5-19:(M|F|W|RX|Modify)') { throw ($name + ' con permisos de mas') }
}

$notifyOp = Get-Op 'snort_notify_ps1'
if ((Get-JoinedArgs $notifyOp) -notmatch '\*S-1-5-19:RX') { throw 'snort-notify.ps1 sin RX para LOCAL SERVICE' }
if ((Get-JoinedArgs $notifyOp) -match '\*S-1-5-19:.*M') { throw 'snort-notify.ps1 no puede tener Modify' }

# F-03 (4j): fortress-health.ps1 (cargado por el watcher LOCAL SERVICE) va en el plan con RX.
$healthOp = Get-Op 'fortress_health_ps1'
if ($healthOp.Path -ne 'C:\Snort\fortress-health.ps1') { throw 'fortress-health.ps1 path incorrecto' }
if ((Get-JoinedArgs $healthOp) -notmatch '\*S-1-5-19:RX') { throw 'fortress-health.ps1 sin RX para LOCAL SERVICE' }
if ((Get-JoinedArgs $healthOp) -match '\*S-1-5-19:.*M') { throw 'fortress-health.ps1 no puede tener Modify' }

foreach ($sysScript in @('snort-logrotate.ps1', 'snort-health.ps1', 'setup-snort.ps1')) {
    $hits = @($plan | Where-Object { $_.Path -like ('*' + $sysScript) })
    if ($hits.Count -gt 0) { throw ($sysScript + ' ejecutado por SYSTEM no puede recibir ACE de LOCAL SERVICE') }
}
$binExeHits = @($plan | Where-Object { $_.Path -eq 'C:\Snort\bin' })
if ($binExeHits.Count -ne 1) { throw 'bin debe tener una sola operacion RX (sin Modify sobre snort.exe)' }

Write-Output 'ALL_PHASE4B_ACL_PLAN_OK'
