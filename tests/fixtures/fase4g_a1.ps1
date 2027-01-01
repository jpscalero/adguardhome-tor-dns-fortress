$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$healthPath = Join-Path $repo 'scripts\fortress-health.ps1'

$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($healthPath, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) { throw ('Errores de sintaxis en fortress-health.ps1: ' + ($errors | ForEach-Object { $_.Message })) }
$fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Assert-SnortScriptNotUserWritable' }, $true)
if (-not $fn) { throw 'No se encontro Assert-SnortScriptNotUserWritable en fortress-health.ps1' }
. ([ScriptBlock]::Create($fn.Extent.Text))

function Set-AclExact {
    param([string]$Target, [string[]]$Grants, [switch]$Directory)
    $suffix = if ($Directory) { '(OI)(CI)' } else { '' }
    $allowedSids = @()
    foreach ($g in $Grants) {
        $allowedSids += (($g -split ':', 2)[0])
    }
    $argsList = @($Target, '/inheritance:r', '/grant:r')
    foreach ($g in $Grants) {
        $parts = $g -split ':', 2
        $argsList += ('*' + $parts[0] + ':' + $suffix + $parts[1])
    }
    & icacls @argsList | Out-Null
    if ($LASTEXITCODE -ne 0) { throw ('icacls fallo con codigo ' + $LASTEXITCODE + ' sobre ' + $Target) }
    $extraSids = @()
    $aclNow = Get-Acl -LiteralPath $Target
    foreach ($rule in $aclNow.Access) {
        $sidVal = $null
        try { $sidVal = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $sidVal = $rule.IdentityReference.Value }
        if ($sidVal -and ($sidVal -notin $allowedSids) -and ($sidVal -notin $extraSids)) {
            $extraSids += $sidVal
        }
    }
    foreach ($sid in $extraSids) {
        & icacls $Target /remove:g ('*' + $sid) /remove:d ('*' + $sid) | Out-Null
        if ($LASTEXITCODE -ne 0) { throw ('icacls remove fallo con codigo ' + $LASTEXITCODE + ' para ' + $sid + ' sobre ' + $Target) }
    }
}

$base = Join-Path $env:TEMP ('fortress-4g-a1-' + [guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory -Path $base -Force | Out-Null
    # El directorio padre solo tiene SYSTEM y Administradores (sin escritura para no privilegiados).
    Set-AclExact -Target $base -Grants @('S-1-5-18:F', 'S-1-5-32-544:F') -Directory
    $target = Join-Path $base 'script.ps1'
    Set-Content -LiteralPath $target -Value 'x' -Encoding ASCII

    # Caso A: SYSTEM:F + Administradores:F + Usuarios:RX -> debe pasar
    Set-AclExact -Target $target -Grants @('S-1-5-18:F', 'S-1-5-32-544:F', 'S-1-5-32-545:RX')
    $res = Assert-SnortScriptNotUserWritable -Path $target
    if ($res -ne $target) { throw 'Caso A no devolvio la ruta del script' }
    Write-Output 'OK a1_users_rx_on_file_accepted'

    # Caso B: SYSTEM:F + Administradores:F + Usuarios:M -> debe fallar
    Set-AclExact -Target $target -Grants @('S-1-5-18:F', 'S-1-5-32-544:F', 'S-1-5-32-545:M')
    $throws = $false
    try { [void](Assert-SnortScriptNotUserWritable -Path $target) } catch { $throws = $true }
    if (-not $throws) { throw 'Caso B: ACE Usuarios:M en el archivo hoja fue aceptado' }
    Write-Output 'OK a1_users_modify_on_file_rejected'

    # Caso C: SYSTEM:F + Administradores:F (sin Usuarios) -> debe pasar
    Set-AclExact -Target $target -Grants @('S-1-5-18:F', 'S-1-5-32-544:F')
    $res = Assert-SnortScriptNotUserWritable -Path $target
    if ($res -ne $target) { throw 'Caso C no devolvio la ruta del script' }
    Write-Output 'OK a1_priv_only_on_file_accepted'

    Write-Output 'ALL_PHASE4G_A1_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
