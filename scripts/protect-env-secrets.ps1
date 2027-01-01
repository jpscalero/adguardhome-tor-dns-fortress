#Requires -Version 5.1
<#
.SYNOPSIS
    Cifra y descifra con Windows DPAPI (LocalMachine) los secretos de config\.env.

.DESCRIPTION
    Protege en reposo ADGUARD_PASSWORD, GEMINI_API_KEY, NTFY_URL, NTFY_TOKEN,
    TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID, TOR_CONTROL_PASSWORD y AI_HASH_SALT
    usando el prefijo DPAPI:<base64> (ambito LocalMachine con entropia fija
    AdGuardHome-Fortress-DPAPI-v1).

    Permite que tanto los scripts PowerShell (SYSTEM / Administradores) como
    el centinela Node.js lean config\.env sin exponer secretos en claro en disco
    o en copias de seguridad offline.

.PARAMETER EnvFile
    Ruta al fichero .env (por defecto <FORTRESS_DIR>\config\.env).

.PARAMETER StatusOnly
    Muestra el estado de cada clave (DPAPI, PLAINTEXT, EMPTY/TEMPLATE) sin
    imprimir secretos ni escribir cambios.

.PARAMETER Unprotect
    Revierte las claves DPAPI:... a texto plano en disco.

.PARAMETER DryRun
    Simula los cambios sin escribir en disco.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
#>

[CmdletBinding()]
param(
    [string]$EnvFile = '',
    [switch]$StatusOnly,
    [switch]$Unprotect,
    [switch]$DryRun
)

$consoleHelper = Join-Path $PSScriptRoot 'console-utf8.ps1'
if (Test-Path $consoleHelper) { . $consoleHelper }

$healthHelper = Join-Path $PSScriptRoot 'fortress-health.ps1'
if (-not (Test-Path $healthHelper)) {
    Write-Error 'No se encontro scripts\fortress-health.ps1 (requerido para helpers DPAPI).'
    exit 2
}
. $healthHelper

$ErrorActionPreference = 'Stop'

$fortress = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
if (-not $EnvFile) { $EnvFile = Join-Path $fortress 'config\.env' }

if (-not (Test-Path $EnvFile)) {
    Write-Output ("No existe {0}. Nada que hacer." -f $EnvFile)
    exit 0
}

$targetKeys = @(
    'ADGUARD_PASSWORD',
    'GEMINI_API_KEY',
    'NTFY_URL',
    'NTFY_TOKEN',
    'TELEGRAM_BOT_TOKEN',
    'TELEGRAM_CHAT_ID',
    'TOR_CONTROL_PASSWORD',
    'AI_HASH_SALT'
)

function Test-TemplateOrEmptySecret {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $true }
    $trimmed = $Value.Trim()
    return ($trimmed -imatch '^(cambia_esto|your_.*|change_.*|placeholder|changeme|tu_contrasena|__.*__)$')
}

$rawContent = [System.IO.File]::ReadAllText($EnvFile, (New-Object System.Text.UTF8Encoding($false)))
$newline = if ($rawContent.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $rawContent -split "`r?`n", -1

if ($StatusOnly) {
    Write-Output ("Estado de secretos en {0}:" -f $EnvFile)
    $foundStatus = @{}
    foreach ($line in $lines) {
        if ($line -match '^\s*(?:#|;|$)') { continue }
        if ($line -match '^[ \t]*([A-Za-z0-9_]+)[ \t]*=[ \t]*([^\r\n]*)$') {
            $k = $matches[1].Trim()
            if ($k -notin $targetKeys) { continue }
            $v = $matches[2].Trim().Trim('"').Trim("'")
            if ($v.StartsWith('DPAPI:')) {
                $foundStatus[$k] = 'DPAPI'
            } elseif (Test-TemplateOrEmptySecret -Value $v) {
                $foundStatus[$k] = 'EMPTY/TEMPLATE'
            } else {
                $foundStatus[$k] = 'PLAINTEXT'
            }
        }
    }
    foreach ($k in $targetKeys) {
        $st = if ($foundStatus.ContainsKey($k)) { $foundStatus[$k] } else { 'ABSENT' }
        Write-Output ("  {0,-22} : {1}" -f $k, $st)
    }
    exit 0
}

$outLines = New-Object System.Collections.Generic.List[string]
$changedCount = 0
$changedKeys = New-Object System.Collections.Generic.List[string]
$expectedValues = @{}

foreach ($line in $lines) {
    if ($line -match '^\s*(?:#|;|$)') {
        [void]$outLines.Add($line)
        continue
    }
    if ($line -match '^([ \t]*)([A-Za-z0-9_]+)([ \t]*=[ \t]*)([^\r\n]*)$') {
        $indent = $matches[1]
        $k = $matches[2].Trim()
        $eqSep = $matches[3]
        $rawVal = $matches[4].Trim()
        if ($k -in $targetKeys) {
            $cleanVal = $rawVal.Trim('"').Trim("'")
            if ($Unprotect) {
                if ($cleanVal.StartsWith('DPAPI:')) {
                    $plain = Unprotect-FortressDpapiValue -Value $cleanVal
                    if (-not $plain) {
                        Write-Error ("No se pudo descifrar {0} con DPAPI LocalMachine en este equipo." -f $k)
                        exit 3
                    }
                    if ((-not [string]::IsNullOrEmpty($plain)) -and (-not $expectedValues.ContainsKey($k))) { $expectedValues[$k] = $plain }
                    [void]$outLines.Add($indent + $k + $eqSep + $plain)
                    $changedCount++
                    [void]$changedKeys.Add($k)
                    continue
                }
            } else {
                if ((-not $cleanVal.StartsWith('DPAPI:')) -and (-not (Test-TemplateOrEmptySecret -Value $cleanVal))) {
                    $cipher = Protect-FortressDpapiValue -PlainText $cleanVal
                    if (-not $cipher) {
                        Write-Error ("Fallo al cifrar {0} con DPAPI." -f $k)
                        exit 3
                    }
                    if (-not $expectedValues.ContainsKey($k)) { $expectedValues[$k] = $cleanVal }
                    [void]$outLines.Add($indent + $k + $eqSep + $cipher)
                    $changedCount++
                    [void]$changedKeys.Add($k)
                    continue
                }
            }
        }
    }
    [void]$outLines.Add($line)
}

if ($changedCount -eq 0) {
    Write-Output ($(if ($Unprotect) { 'No habia claves DPAPI que descifrar.' } else { 'Todas las claves presentes ya estan cifradas o vacias.' }))
    exit 0
}

if ($DryRun) {
    $verb = if ($Unprotect) { 'descifrarian' } else { 'cifrarian' }
    Write-Output ("DRY-RUN: se {0} {1} clave(s) en {2}: {3}" -f $verb, $changedCount, $EnvFile, ($changedKeys -join ', '))
    exit 0
}

function Initialize-ProtectedTempFile {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force -ErrorAction Stop }
    $stream = [System.IO.File]::Open($Path, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    $stream.Close()
    & icacls $Path /inheritance:r 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw ('icacls /inheritance:r fallo con codigo ' + $LASTEXITCODE) }
    & icacls $Path /grant '*S-1-5-18:(F)' 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw ('icacls /grant SYSTEM fallo con codigo ' + $LASTEXITCODE) }
    & icacls $Path /grant '*S-1-5-32-544:(F)' 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw ('icacls /grant Administradores fallo con codigo ' + $LASTEXITCODE) }
}

function Assert-EnvSecretsOutput {
    param([string]$Text, [bool]$ExpectEncrypted)
    foreach ($line in ($Text -split "`r?`n", -1)) {
        if ($line -match '^\s*(?:#|;|$)') { continue }
        if ($line -match '^[ \t]*([A-Za-z0-9_]+)[ \t]*=[ \t]*([^\r\n]*)$') {
            $k = $matches[1].Trim()
            if ($k -notin $targetKeys) { continue }
            $v = $matches[2].Trim().Trim('"').Trim("'")
            if (Test-TemplateOrEmptySecret -Value $v) { continue }
            if ($ExpectEncrypted) {
                if (-not $v.StartsWith('DPAPI:')) { throw ('Validacion: ' + $k + ' seguiria en texto plano en el resultado.') }
                $plain = Unprotect-FortressDpapiValue -Value $v
                if (-not $plain) { throw ('Validacion: no se pudo descifrar ' + $k + ' tras cifrar.') }
                if ($expectedValues.ContainsKey($k) -and ($plain -cne $expectedValues[$k])) {
                    throw ('Validacion: el roundtrip DPAPI de ' + $k + ' no coincide con el original.')
                }
            } else {
                if ($v.StartsWith('DPAPI:')) { throw ('Validacion: ' + $k + ' sigue cifrada tras -Unprotect.') }
                if ($expectedValues.ContainsKey($k) -and ($v -cne $expectedValues[$k])) {
                    throw ('Validacion: el valor descifrado de ' + $k + ' no coincide.')
                }
            }
        }
    }
    return $true
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$updatedText = $outLines -join $newline
$backupPath = $EnvFile + '.bak-dpapi'
$tmpPath = ''
$backupTmp = ''
try {
    if (-not (Assert-EnvSecretsOutput -Text $updatedText -ExpectEncrypted (-not $Unprotect))) {
        throw 'La validacion del contenido generado fallo.'
    }

    $tmpPath = $EnvFile + '.tmp-' + [guid]::NewGuid().ToString('N')
    Initialize-ProtectedTempFile -Path $tmpPath
    [System.IO.File]::WriteAllText($tmpPath, $updatedText, $utf8NoBom)

    # ACL endurecida sobre el temporal ANTES de sustituir el original.
    $aclHelper = Join-Path $PSScriptRoot 'harden-env-acl.ps1'
    if (Test-Path $aclHelper) {
        & powershell.exe -ExecutionPolicy Bypass -NoProfile -File $aclHelper -EnvFile $tmpPath -BackupDir (Split-Path -Parent $EnvFile) | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw ('harden-env-acl.ps1 fallo sobre el temporal {0} (codigo {1}).' -f $tmpPath, $LASTEXITCODE)
        }
    }

    # Respaldo .bak-dpapi SOLO con contenido cifrado (nunca plaintext):
    # - al cifrar: el resultado ya cifrado (elimina cualquier copia plaintext previa);
    # - al descifrar: el original cifrado.
    $backupContent = if ($Unprotect) { $rawContent } else { $updatedText }
    $backupTmp = $backupPath + '.tmp-' + [guid]::NewGuid().ToString('N')
    Initialize-ProtectedTempFile -Path $backupTmp
    [System.IO.File]::WriteAllText($backupTmp, $backupContent, $utf8NoBom)
    if (Test-Path -LiteralPath $backupPath) {
        [System.IO.File]::Replace($backupTmp, $backupPath, $null)
    } else {
        Move-Item -LiteralPath $backupTmp -Destination $backupPath -Force
    }
    $backupTmp = ''
    if ((-not (Test-Path -LiteralPath $backupPath)) -or ((Get-Item -LiteralPath $backupPath).Length -eq 0)) {
        throw ('Respaldo no verificable en ' + $backupPath + '; no se modifica el .env.')
    }
    $backupText = [System.IO.File]::ReadAllText($backupPath, $utf8NoBom)
    if ($backupText -cne $backupContent) { throw 'El respaldo no coincide con el contenido esperado.' }

    # Validacion final del temporal antes del reemplazo atomico.
    $tmpRead = [System.IO.File]::ReadAllText($tmpPath, $utf8NoBom)
    if ($tmpRead -cne $updatedText) { throw 'El temporal no coincide con el contenido generado.' }
    [void](Assert-EnvSecretsOutput -Text $tmpRead -ExpectEncrypted (-not $Unprotect))

    if (Test-Path -LiteralPath $EnvFile) {
        [System.IO.File]::Replace($tmpPath, $EnvFile, $null)
    } else {
        Move-Item -LiteralPath $tmpPath -Destination $EnvFile -Force
    }
    $tmpPath = ''
    $finalRead = [System.IO.File]::ReadAllText($EnvFile, $utf8NoBom)
    if ($finalRead -cne $updatedText) { throw 'La verificacion posterior al reemplazo no coincide.' }
} catch {
    if ($tmpPath -and (Test-Path -LiteralPath $tmpPath)) { Remove-Item -LiteralPath $tmpPath -Force -ErrorAction SilentlyContinue }
    if ($backupTmp -and (Test-Path -LiteralPath $backupTmp)) { Remove-Item -LiteralPath $backupTmp -Force -ErrorAction SilentlyContinue }
    Write-Error ('No se modifico {0}: {1}' -f $EnvFile, $_.Exception.Message)
    exit 3
}

$doneVerb = if ($Unprotect) { 'descifrada(s)' } else { 'cifrada(s) con DPAPI' }
Write-Output ("OK: {0} clave(s) {1} ({2}). Respaldo cifrado en {3}" -f $changedCount, $doneVerb, ($changedKeys -join ', '), $backupPath)
exit 0
