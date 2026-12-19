param([string]$MutexName = '')
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$healthPath = Join-Path $repoRoot 'scripts\fortress-health.ps1'
. $healthPath

# 1. Parseo .env con CRLF, LF y sin salto final (regresion perfil/alertas)
if ((Get-FortressEnvValue -Text ("DNS_PROFILE=privacy`r`n") -Key 'DNS_PROFILE') -ne 'privacy') { throw 'CRLF .env no parseado' }
if ((Get-FortressEnvValue -Text "DNS_PROFILE=speed`n" -Key 'DNS_PROFILE') -ne 'speed') { throw 'LF .env no parseado' }
if ((Get-FortressEnvValue -Text 'DNS_PROFILE=censorship' -Key 'DNS_PROFILE') -ne 'censorship') { throw 'sin salto final no parseado' }
if ((Get-FortressEnvValue -Text ("FAILSAFE_ALLOW_FAILOPEN=`"1`"`r`n") -Key 'FAILSAFE_ALLOW_FAILOPEN') -ne '1') { throw 'valor entrecomillado CRLF no parseado' }
Write-Output 'OK env_crlf_parse'

# 2. Mutex compartido con DACL SYSTEM/Admins/Usuarios/LocalService y contencion entre procesos
if (-not $MutexName) { $MutexName = 'Global\FortressTestMutex_' + [guid]::NewGuid().ToString('N') }
$m = New-FortressSharedMutex -Name $MutexName
$acl = $m.GetAccessControl()
$sids = @()
foreach ($ace in @($acl.Access)) {
    $sid = $ace.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value
    $sids += ($sid + ':' + $ace.MutexRights.ToString() + ':' + $ace.AccessControlType.ToString())
}
$sids = @($sids | Sort-Object)
foreach ($need in @('S-1-5-18', 'S-1-5-32-544', 'S-1-5-32-545', 'S-1-5-19')) {
    if (-not ($sids | Where-Object { $_ -like ($need + ':*') })) { throw ("Falta ACE para " + $need + ": " + ($sids -join ';')) }
}
if (-not ($sids | Where-Object { $_ -like 'S-1-5-32-545:*Modify*Synchronize*' })) { throw ('Usuarios sin Modify+Synchronize: ' + ($sids -join ';')) }
if (-not ($sids | Where-Object { $_ -like 'S-1-5-19:*Modify*Synchronize*' })) { throw ('LocalService sin Modify+Synchronize: ' + ($sids -join ';')) }
Write-Output ('OK mutex_acl=' + ($sids -join ';'))
if (-not $m.WaitOne(0)) { throw 'No se pudo adquirir el mutex libre' }

$childPath = Join-Path $env:TEMP ('fortress-test-mutex-child-' + [guid]::NewGuid().ToString('N') + '.ps1')
$childCode = @'
param([string]$Name, [string]$HealthPath)
. $HealthPath
$m = New-FortressSharedMutex -Name $Name
$got = $false
try { $got = $m.WaitOne(0) } catch { $got = $false }
Write-Output ("got=" + $got)
if ($got) { try { $m.ReleaseMutex() } catch {} }
$m.Dispose()
'@
Set-Content -LiteralPath $childPath -Value $childCode -Encoding ASCII
try {
    $held = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $childPath -Name $MutexName -HealthPath $healthPath | Out-String).Trim()
    if ($held -ne 'got=False') { throw ('Hijo con mutex retenido: ' + $held) }
    Write-Output 'OK mutex_contention_blocks_other_process'
    $m.ReleaseMutex()
    $free = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $childPath -Name $MutexName -HealthPath $healthPath | Out-String).Trim()
    if ($free -ne 'got=True') { throw ('Hijo tras liberar: ' + $free) }
    Write-Output 'OK mutex_released_other_process_acquires'
} finally {
    Remove-Item -LiteralPath $childPath -Force -ErrorAction SilentlyContinue
}

# 3. Comillas curl: una barra se duplica (no se cuadruplica) y la comilla se escapa
$q1 = ConvertTo-FortressCurlQuoted ('C:\ruta\' + '"x"' + '\fin')
$expected1 = '"C:\\ruta\\\"x\"\\fin"'
if ($q1 -ne $expected1) { throw ('Curl quoting incorrecto: [' + $q1 + '] esperado=[' + $expected1 + ']') }
if ((ConvertTo-FortressCurlQuoted $null) -ne '""') { throw 'Curl null incorrecto' }
Write-Output 'OK curl_quoted_health_single_backslash'
$m.Dispose()
Write-Output 'ALL_HEALTH_SIMULATION_TESTS_OK'
