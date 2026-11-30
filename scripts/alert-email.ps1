#Requires -Version 5.1
<#
.SYNOPSIS
    Canal de correo privado para las alertas de la fortaleza.

.DESCRIPTION
    - Guia la configuracion SMTP con -Setup.
    - Guarda la contrasena cifrada con DPAPI del usuario actual; nunca en claro.
    - Envia con TLS y sin registrar credenciales.
    - Con -SaveEmlOnly guarda un mensaje .eml local, sin red.

    El fichero de configuracion vive en config\alert-email.json y esta excluido
    de Git. No se incluye ninguna cuenta ni credencial en el repositorio.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\alert-email.ps1 -Setup

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\alert-email.ps1 -Send -Subject "Aviso" -Body "Texto"
#>

[CmdletBinding()]
param(
    [string]$AdGuardDir = '',
    [string]$ConfigPath = '',
    [switch]$Setup,
    [switch]$Test,
    [switch]$Send,
    [switch]$SaveEmlOnly,
    [string]$Subject = 'Fortaleza DNS - aviso',
    [string]$Body = '',
    [string]$SmtpHost = '',
    [int]$SmtpPort = 587,
    [string]$From = '',
    [string]$To = '',
    [string]$Username = '',
    [string]$Password = '',
    [bool]$UseSsl = $true
)

$ErrorActionPreference = 'Stop'

if (-not $AdGuardDir) {
    $AdGuardDir = if ($env:FORTRESS_DIR) { $env:FORTRESS_DIR } else { 'C:\AdGuardHome' }
}
if (-not $ConfigPath) {
    $ConfigPath = Join-Path $AdGuardDir 'config\alert-email.json'
}

function Write-Step {
    param([string]$Message)
    Write-Host ('[*] ' + $Message) -ForegroundColor Yellow
}

function Read-AlertConfig {
    if (-not (Test-Path $ConfigPath)) { return $null }
    $raw = Get-Content -Path $ConfigPath -Raw -ErrorAction Stop
    if (-not $raw) { return $null }
    return ($raw | ConvertFrom-Json -ErrorAction Stop)
}

function ConvertTo-PlainPassword {
    param([string]$Protected)
    if (-not $Protected) { return '' }
    $secure = ConvertTo-SecureString -String $Protected -ErrorAction Stop
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    }
}

function Save-AlertConfig {
    param(
        [string]$HostName,
        [int]$Port,
        [string]$FromAddress,
        [string]$ToAddress,
        [string]$User,
        [string]$PlainPassword,
        [bool]$Ssl
    )
    if ($PlainPassword) {
        $secure = ConvertTo-SecureString -String $PlainPassword -AsPlainText -Force
        $protected = ConvertFrom-SecureString -SecureString $secure
    } else {
        $protected = ''
    }
    $config = [ordered]@{
        version = '2.0.5'
        smtpHost = $HostName
        smtpPort = $Port
        from = $FromAddress
        to = $ToAddress
        username = $User
        passwordProtected = $protected
        useSsl = $Ssl
        createdAt = [DateTime]::UtcNow.ToString('o')
    }
    $folder = Split-Path -Parent $ConfigPath
    if (-not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    [System.IO.File]::WriteAllText($ConfigPath, ($config | ConvertTo-Json -Depth 4), (New-Object System.Text.UTF8Encoding($false)))
    try {
        & icacls $ConfigPath /inheritance:r /grant:r ('{0}:(R,W)' -f $env:USERNAME) '*S-1-5-32-544:F' 2>&1 | Out-Null
    } catch { }
    Write-Step ('Configuracion guardada en {0} (contrasena DPAPI, sin texto claro).' -f $ConfigPath)
}

function New-AlertMail {
    param(
        [string]$MailFrom,
        [string]$MailTo,
        [string]$MailSubject,
        [string]$MailBody
    )
    $mail = New-Object System.Net.Mail.MailMessage
    $mail.From = New-Object System.Net.Mail.MailAddress($MailFrom)
    $mail.To.Add($MailTo)
    $mail.Subject = $MailSubject
    $mail.Body = $MailBody
    $mail.IsBodyHtml = $false
    $mail.BodyEncoding = [System.Text.Encoding]::UTF8
    $mail.Headers.Add('X-Fortress', 'AdGuardHome-Tor-DNS-Fortress/2.0.5')
    $mail.Headers.Add('Auto-Submitted', 'auto-generated')
    return $mail
}

function Save-Eml {
    param(
        [string]$MailFrom,
        [string]$MailTo,
        [string]$MailSubject,
        [string]$MailBody
    )
    $folder = Join-Path $AdGuardDir 'data\private-mail'
    if (-not (Test-Path $folder)) { New-Item -ItemType Directory -Path $folder -Force | Out-Null }
    $safeSubject = ($MailSubject -replace '[^A-Za-z0-9._-]', '_')
    $path = Join-Path $folder ('fortress-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $safeSubject + '.eml')
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($MailBody))
    $lines = @(
        'From: ' + $MailFrom,
        'To: ' + $MailTo,
        'Subject: ' + $MailSubject,
        'Date: ' + (Get-Date).ToString('r'),
        'MIME-Version: 1.0',
        'Content-Type: text/plain; charset=utf-8',
        'Content-Transfer-Encoding: base64',
        'X-Fortress: AdGuardHome-Tor-DNS-Fortress/2.0.5',
        'Auto-Submitted: auto-generated',
        '',
        $encoded
    )
    [System.IO.File]::WriteAllLines($path, $lines, (New-Object System.Text.UTF8Encoding($false)))
    try { & icacls $path /inheritance:r /grant:r ('{0}:(R,W)' -f $env:USERNAME) '*S-1-5-32-544:F' 2>&1 | Out-Null } catch { }
    Write-Step ('Mensaje .eml privado guardado en {0}' -f $path)
    return $path
}

if ($Setup) {
    Write-Step 'Configuracion del correo privado (SMTP con TLS).'
    if (-not $SmtpHost) { $SmtpHost = Read-Host 'Servidor SMTP (ej. smtp.protonmail.ch)' }
    if (-not $From) { $From = Read-Host 'Direccion remitente' }
    if (-not $To) { $To = Read-Host 'Direccion destinataria' }
    if (-not $Username) { $Username = Read-Host ('Usuario SMTP [' + $From + ']') }
    if (-not $Username) { $Username = $From }
    if (-not $Password) {
        $securePassword = Read-Host 'Contrasena SMTP (no se muestra)' -AsSecureString
        $Password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword))
    }
    Save-AlertConfig -HostName $SmtpHost -Port $SmtpPort -FromAddress $From -ToAddress $To -User $Username -PlainPassword $Password -Ssl $UseSsl
    if ($Test) {
        $cfg = Read-AlertConfig
        $plain = ConvertTo-PlainPassword -Protected $cfg.passwordProtected
        $mail = New-AlertMail -MailFrom $cfg.from -MailTo $cfg.to -MailSubject 'Fortaleza DNS - prueba de correo privado' -MailBody 'Canal SMTP configurado correctamente.'
        $client = New-Object System.Net.Mail.SmtpClient($cfg.smtpHost, [int]$cfg.smtpPort)
        $client.EnableSsl = [bool]$cfg.useSsl
        $client.Timeout = 15000
        if ($cfg.username) { $client.Credentials = New-Object System.Net.NetworkCredential($cfg.username, $plain) }
        $client.Send($mail)
        $client.Dispose()
        $mail.Dispose()
        Write-Step 'Correo de prueba enviado.'
    }
    exit 0
}

if ($SaveEmlOnly) {
    $cfg = Read-AlertConfig
    $mailFrom = if ($cfg -and $cfg.from) { $cfg.from } else { 'fortress@localhost' }
    $mailTo = if ($cfg -and $cfg.to) { $cfg.to } else { 'local@localhost' }
    Save-Eml -MailFrom $mailFrom -MailTo $mailTo -MailSubject $Subject -MailBody $Body | Out-Null
    exit 0
}

if ($Test -or $Send) {
    $cfg = Read-AlertConfig
    if (-not $cfg) {
        Write-Error ('No hay configuracion de correo en {0}. Ejecuta -Setup.' -f $ConfigPath)
        exit 2
    }
    $plain = ConvertTo-PlainPassword -Protected $cfg.passwordProtected
    $mailSubject = if ($Test) { 'Fortaleza DNS - prueba de correo privado' } else { $Subject }
    $mailBody = if ($Test) { 'Canal SMTP configurado correctamente.' } else { $Body }
    $mail = New-AlertMail -MailFrom $cfg.from -MailTo $cfg.to -MailSubject $mailSubject -MailBody $mailBody
    $client = New-Object System.Net.Mail.SmtpClient($cfg.smtpHost, [int]$cfg.smtpPort)
    $client.EnableSsl = [bool]$cfg.useSsl
    $client.Timeout = 15000
    if ($cfg.username) { $client.Credentials = New-Object System.Net.NetworkCredential($cfg.username, $plain) }
    try {
        $client.Send($mail)
        Write-Step 'Correo enviado por SMTP TLS.'
        exit 0
    } catch {
        Write-Error ('No se pudo enviar el correo: ' + $_.Exception.Message)
        exit 1
    } finally {
        $client.Dispose()
        $mail.Dispose()
    }
}

Write-Host 'Uso: -Setup, -Test, -Send, o -SaveEmlOnly.' -ForegroundColor Cyan
exit 0
