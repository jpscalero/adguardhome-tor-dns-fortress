$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$base = Join-Path $env:TEMP ('fortress-snort-' + [guid]::NewGuid().ToString('N'))
Add-Type -Namespace FortressSnortSimWin32 -Name PathUtil -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
public static extern int GetLongPathName(string lpszShortPath, System.Text.StringBuilder lpszLongPath, int cchBuffer);
'@
try {
    New-Item -ItemType Directory -Path $base -Force | Out-Null
    $sbLong = New-Object System.Text.StringBuilder 1024
    if ([FortressSnortSimWin32.PathUtil]::GetLongPathName($base, $sbLong, $sbLong.Capacity) -gt 0) {
        $base = $sbLong.ToString()
    }
    $fakeSetup = @'
param([string]$TargetDir = '', [string]$SnortDir = '')
if ($env:SNORT_TEST_MARKER) {
    Set-Content -LiteralPath $env:SNORT_TEST_MARKER -Value ("SETUP=" + $PSCommandPath + "|TARGET=" + $TargetDir + "|SNORT=" + $SnortDir) -Encoding ASCII
}
$rc = 0
if ($env:SNORT_TEST_RC) { $rc = [int]$env:SNORT_TEST_RC }
exit $rc
'@

    # B15: wrapper que simula Get-Service/Start-Service (SnortIDS presente o ausente)
    # sin depender del servicio real de la maquina.
    $wrapper = Join-Path $base 'invoke-with-mock-service.ps1'
    $wrapperCode = @'
param([string]$Inst, [string]$SnortDir, [string]$TargetDir = '', [string]$ServicePresent = '1')
function Get-Service {
    param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest)
    if ($Name -eq 'SnortIDS') {
        if ($ServicePresent -eq '1') { return [pscustomobject]@{ Status = 'Running' } }
        return $null
    }
    return (Microsoft.PowerShell.Management\Get-Service -Name $Name -ErrorAction SilentlyContinue)
}
function Start-Service { param([string]$Name, [Parameter(ValueFromRemainingArguments=$true)]$Rest) return }
if ($TargetDir) {
    & $Inst -SnortDir $SnortDir -TargetDir $TargetDir
} else {
    & $Inst -SnortDir $SnortDir
}
exit $LASTEXITCODE
'@
    Set-Content -LiteralPath $wrapper -Value $wrapperCode -Encoding ASCII

    function Invoke-Layout {
        param([string]$Name, [string]$ScriptDir, [string]$TargetArg, [int]$SetupRc, [int]$ExpectedRc, [string]$ServicePresent = '1', [bool]$ExpectMarker = $true, [bool]$UseYamlTarget)
        $snortDir = Join-Path $base ($Name + '-snort')
        New-Item -ItemType Directory -Path (Join-Path $snortDir 'bin') -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $snortDir 'bin\snort.exe') -Value 'fake' -Encoding ASCII
        if ($UseYamlTarget) { Set-Content -LiteralPath (Join-Path $ScriptDir 'AdGuardHome.yaml') -Value 'x' -Encoding ASCII }
        $env:SNORT_TEST_MARKER = Join-Path $base ($Name + '-args.txt')
        $env:SNORT_TEST_RC = [string]$SetupRc
        $inst = Join-Path $ScriptDir 'instalar-snort-opcional.ps1'
        $wrapperArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $wrapper, '-Inst', $inst, '-SnortDir', $snortDir, '-ServicePresent', $ServicePresent)
        if ($TargetArg) { $wrapperArgs += @('-TargetDir', $TargetArg) }
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $out = & powershell.exe @wrapperArgs 2>&1 | Out-String
        $rc = $LASTEXITCODE
        $ErrorActionPreference = $prevEap

        if ($rc -ne $ExpectedRc) { throw ("SNORT LAYOUT FAIL {0}: rc={1} esperado={2} out={3}" -f $Name, $rc, $ExpectedRc, $out) }
        if ($ExpectMarker) {
            $markerText = Get-Content -LiteralPath $env:SNORT_TEST_MARKER -Raw -ErrorAction Stop
            $expectedSetup = Join-Path $ScriptDir 'setup-snort.ps1'
            if ($markerText -notmatch [regex]::Escape('SETUP=' + $expectedSetup + '|')) { throw ("SNORT LAYOUT FAIL {0}: setup incorrecto: {1}" -f $Name, $markerText) }
            $expectedTarget = if ($UseYamlTarget) { $ScriptDir } else { $TargetArg }
            if ($expectedTarget -and ($markerText -notmatch [regex]::Escape('|TARGET=' + $expectedTarget + '|'))) { throw ("SNORT LAYOUT FAIL {0}: target incorrecto: {1}" -f $Name, $markerText) }
            if ($markerText -notmatch [regex]::Escape('|SNORT=' + $snortDir)) { throw ("SNORT LAYOUT FAIL {0}: snortdir incorrecto: {1}" -f $Name, $markerText) }
        }
        Write-Output ("OK snort_layout_" + $Name + "=rc" + $rc)
    }

    # Layout repositorio simulado: <base>\repo\scripts con installer + setup falsos
    $layoutRepo = Join-Path $base 'repo\scripts'
    New-Item -ItemType Directory -Path $layoutRepo -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'scripts\instalar-snort-opcional.ps1') -Destination (Join-Path $layoutRepo 'instalar-snort-opcional.ps1')
    Set-Content -LiteralPath (Join-Path $layoutRepo 'setup-snort.ps1') -Value $fakeSetup -Encoding ASCII
    Invoke-Layout -Name 'repo_rc0' -ScriptDir $layoutRepo -TargetArg (Join-Path $base 'target-a') -SetupRc 0 -ExpectedRc 0 -UseYamlTarget $false
    Invoke-Layout -Name 'repo_rc7' -ScriptDir $layoutRepo -TargetArg (Join-Path $base 'target-a2') -SetupRc 7 -ExpectedRc 7 -UseYamlTarget $false
    # Servicio ausente: el instalador no debe declarar exito aunque setup devuelva 0
    Invoke-Layout -Name 'repo_service_absent' -ScriptDir $layoutRepo -TargetArg (Join-Path $base 'target-a3') -SetupRc 0 -ExpectedRc 1 -ServicePresent '0' -ExpectMarker $false -UseYamlTarget $false

    # Layout desplegado simulado: <base>\AdGuardHome con installer + setup falsos, target implicito por YAML
    $layoutDeploy = Join-Path $base 'AdGuardHome'
    New-Item -ItemType Directory -Path $layoutDeploy -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'scripts\instalar-snort-opcional.ps1') -Destination (Join-Path $layoutDeploy 'instalar-snort-opcional.ps1')
    Set-Content -LiteralPath (Join-Path $layoutDeploy 'setup-snort.ps1') -Value $fakeSetup -Encoding ASCII
    Invoke-Layout -Name 'deploy_rc0' -ScriptDir $layoutDeploy -TargetArg '' -SetupRc 0 -ExpectedRc 0 -UseYamlTarget $true
    Invoke-Layout -Name 'deploy_rc5' -ScriptDir $layoutDeploy -TargetArg '' -SetupRc 5 -ExpectedRc 5 -UseYamlTarget $true
    Write-Output 'ALL_SNORT_LAYOUT_TESTS_OK'
} finally {
    Remove-Item Env:\SNORT_TEST_MARKER -ErrorAction SilentlyContinue
    Remove-Item Env:\SNORT_TEST_RC -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
