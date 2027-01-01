<#
.SYNOPSIS
    Restringe los permisos de config\.env (contrasena del panel y clave de API).

.DESCRIPTION
    El fichero .env guarda ADGUARD_PASSWORD y GEMINI_API_KEY. Por defecto hereda
    la ACL de la carpeta, que suele incluir SIDs de contenedor de aplicaciones
    (S-1-15-3-...): cualquier app empaquetada podia leer la clave.

    Este script:
      1. Guarda la ACL actual en config\.env-acl-backup (rollback con -Restore).
      2. Quita la herencia.
      3. Concede solo FullControl a SYSTEM y Administradores y retira el ACE
         de Modify del propietario si existia.
      4. Verifica el resultado y avisa si queda algun acceso generico.

    No toca el contenido del fichero.

.PARAMETER Restore
    Devuelve la ACL guardada en el respaldo.

.PARAMETER DryRun
    Muestra lo que haria sin cambiar permisos.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\harden-env-acl.ps1
#>

[CmdletBinding()]
param(
    [string]$EnvFile = '',
    [string]$BackupDir = '',
    [switch]$Restore,
    [switch]$DryRun
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$ErrorActionPreference = 'Continue'

$fortress = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
if (-not $EnvFile) { $EnvFile = Join-Path $fortress 'config\.env' }
if (-not $BackupDir) { $BackupDir = Join-Path $fortress 'config' }
$backup = Join-Path $BackupDir '.env-acl-backup'

function Show-Acl {
    param([string]$Path)
    Write-Output '  ACL actual:'
    $aclOut = & icacls $Path 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error ('icacls fallo con codigo ' + $LASTEXITCODE + ': ' + ($aclOut | Out-String))
        exit 1
    }
    $aclOut | ForEach-Object { Write-Output ('    ' + $_) }
}

if (-not (Test-Path $EnvFile)) {
    Write-Output ("No existe {0}. Nada que hacer." -f $EnvFile)
    exit 0
}

function Get-VerifiedAclBackup {
    param([string]$RequestedPath, [string]$Directory)
    $candidates = @()
    if (Test-Path -LiteralPath $RequestedPath) { $candidates += Get-Item -LiteralPath $RequestedPath }
    $candidates += @(Get-ChildItem -LiteralPath $Directory -Filter '.env-acl-backup*' -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 })
    $nonEmpty = @($candidates | Where-Object { $_.Length -gt 0 })
    if ($nonEmpty.Count -eq 0) { return $null }
    $chosen = $nonEmpty | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
    return $chosen.FullName
}

if ($Restore) {
    $restoreBackup = Get-VerifiedAclBackup -RequestedPath $backup -Directory $BackupDir
    if (-not $restoreBackup) {
        Write-Error ("No hay respaldo de ACL verificable (no vacio) en {0}." -f $BackupDir)
        exit 1
    }
    Write-Output ("Restaurando ACL desde {0} ..." -f $restoreBackup)
    if ($DryRun) { Write-Output '  DRY-RUN: icacls /restore'; exit 0 }
    $restoreOut = @()
    $restoreOut += @(& icacls (Split-Path -Parent $EnvFile) /restore $restoreBackup 2>&1)
    $restoreCode = $LASTEXITCODE
    $restoreOut | ForEach-Object { Write-Output ('  ' + $_) }
    if ($restoreCode -ne 0) {
        Write-Error ('icacls /restore fallo con codigo ' + $restoreCode)
        exit 1
    }
    $restoreText = ($restoreOut | Out-String)
    $mProcessed = [regex]::Match($restoreText, '(?i)(\d+)\s+(?:files?|archivos?|elementos?|entries?)')
    $failedCount = 0
    $mFailed = [regex]::Match($restoreText, '(?i)(?:failed processing|failed to process|no se pudieron procesar|no se pudo procesar|errores?)\D{0,20}(\d+)')
    if ($mFailed.Success) { $failedCount = [int]$mFailed.Groups[1].Value }
    if (-not $mProcessed.Success) {
        Write-Error 'No se pudo verificar cuantos archivos proceso icacls /restore; no se informa como correcto.'
        exit 1
    }
    if ([int]$mProcessed.Groups[1].Value -le 0) {
        Write-Error 'icacls /restore proceso 0 archivos; la restauracion no es valida.'
        exit 1
    }
    if ($failedCount -gt 0) {
        Write-Error ('icacls /restore informo de ' + $failedCount + ' fallo(s) parciales.')
        exit 1
    }
    Show-Acl $EnvFile
    exit 0
}

Write-Output ("Fichero: {0}" -f $EnvFile)
Show-Acl $EnvFile

if ($DryRun) {
    Write-Output ''
    Write-Output 'DRY-RUN: se aplicarian estos cambios:'
    Write-Output '  icacls <env> /inheritance:r'
    Write-Output '  icacls <env> /grant *S-1-5-18:(F)          # SYSTEM'
    Write-Output '  icacls <env> /grant *S-1-5-32-544:(F)      # Administradores'
    Write-Output '  icacls <env> /remove:g <propietario>       # quita Modify del propietario'
    exit 0
}

Write-Output 'Guardando respaldo de la ACL (sin sobrescribir respaldos existentes)...'
if (-not (Test-Path $BackupDir)) { New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null }
if (Test-Path -LiteralPath $backup) {
    $stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
    $backup = '{0}.{1}.{2}' -f $backup, $stamp, ([guid]::NewGuid().ToString('N').Substring(0, 8))
}
(& icacls (Split-Path -Parent $EnvFile) /save $backup /t /c) 2>&1 | ForEach-Object { Write-Output ('  ' + $_) }
if ($LASTEXITCODE -ne 0) {
    Write-Error ('icacls /save fallo con codigo ' + $LASTEXITCODE)
    exit 1
}
if (-not (Test-Path -LiteralPath $backup)) {
    Write-Error ('icacls /save no creo el respaldo {0}; no se modifican ACL.' -f $backup)
    exit 1
}
if ((Get-Item -LiteralPath $backup).Length -le 0) {
    Write-Error ('El respaldo de ACL {0} esta vacio; no se modifican ACL.' -f $backup)
    exit 1
}

Write-Output 'Quitando herencia (elimina Usuarios / Authenticated Users / AppContainer)...'
(& icacls $EnvFile /inheritance:r) 2>&1 | ForEach-Object { Write-Output ('  ' + $_) }
if ($LASTEXITCODE -ne 0) {
    Write-Error ('icacls /inheritance:r fallo con codigo ' + $LASTEXITCODE)
    exit 1
}

Write-Output 'Concediendo acceso minimo necesario...'
(& icacls $EnvFile /grant '*S-1-5-18:(F)') 2>&1 | ForEach-Object { Write-Output ('  SYSTEM: ' + $_) }
if ($LASTEXITCODE -ne 0) {
    Write-Error ('icacls /grant SYSTEM fallo con codigo ' + $LASTEXITCODE)
    exit 1
}
(& icacls $EnvFile /grant '*S-1-5-32-544:(F)') 2>&1 | ForEach-Object { Write-Output ('  Administradores: ' + $_) }
if ($LASTEXITCODE -ne 0) {
    Write-Error ('icacls /grant Administradores fallo con codigo ' + $LASTEXITCODE)
    exit 1
}

$privileged = @('S-1-5-18', 'S-1-5-32-544')
$acl = Get-Acl $EnvFile
foreach ($rule in $acl.Access) {
    if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
    $sid = ''
    try {
        $sid = $rule.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value
    } catch {
        $sid = [string]$rule.IdentityReference
    }
    if ($sid -notin $privileged) {
        & icacls $EnvFile '/remove:g' ('*' + $sid)
        if ($LASTEXITCODE -ne 0) {
            Write-Error ('icacls /remove:g fallo con codigo ' + $LASTEXITCODE + ' para ' + $sid)
            exit 1
        }
    }
}

Write-Output ''
Show-Acl $EnvFile

Write-Output ''
Write-Output 'Verificacion:'
$acl = Get-Acl $EnvFile
$acl.Access | ForEach-Object {
    Write-Output ('  {0,-45} {1} ({2})' -f $_.IdentityReference, $_.FileSystemRights, $_.AccessControlType)
}

$generic = $acl.Access | Where-Object {
    $_.IdentityReference -match 'Everyone|Users|Usuarios|Authenticated|Autenticados|S-1-15-3'
}
if ($generic) {
    Write-Output ''
    Write-Output 'AVISO: quedan entradas genericas:'
    $generic | ForEach-Object { Write-Output ('  ' + $_.IdentityReference) }
    exit 1
}

Write-Output ''
Write-Output 'OK: el .env solo es accesible por SYSTEM y Administradores.'
exit 0
