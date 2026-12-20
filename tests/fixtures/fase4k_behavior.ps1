[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mocks de test con parametros usados por las funciones simuladas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

function Get-FunctionAstText {
    param([string]$FilePath, [string]$Name)
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($FilePath, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) { throw ('Errores de sintaxis en ' + $FilePath + ': ' + ($errors | ForEach-Object { $_.Message })) }
    $fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $Name }, $true)
    if (-not $fn) { throw ('No se encontro ' + $Name + ' en ' + $FilePath) }
    return $fn.Extent.Text
}

# 1. F-30: 2147946720 (0x800710E0) solo se ignora con Snort_Notify_Watcher Running.
$healthPath = Join-Path $repo 'scripts\snort-health.ps1'
. ([ScriptBlock]::Create((Get-FunctionAstText -FilePath $healthPath -Name 'Test-SnortTaskResultIgnored')))
if (-not (Test-SnortTaskResultIgnored -TaskName 'Snort_Notify_Watcher' -TaskState 'Running' -LastResult 2147946720)) {
    throw 'F-30 (a): Running + 2147946720 debe ignorarse'
}
if (Test-SnortTaskResultIgnored -TaskName 'Snort_Notify_Watcher' -TaskState 'Ready' -LastResult 2147946720) {
    throw 'F-30 (b): Ready + 2147946720 debe avisar'
}
if (Test-SnortTaskResultIgnored -TaskName 'Snort_Notify_Watcher' -TaskState 'Running' -LastResult 1) {
    throw 'F-30 (c): Running + 1 debe avisar'
}
Write-Output 'OK f30_last_task_result'

# 2. F-29: Copy-SnortRevertIfNeeded con FileName verify_snort.ps1.
$setupPath = Join-Path $repo 'scripts\setup-snort.ps1'
. ([ScriptBlock]::Create((Get-FunctionAstText -FilePath $setupPath -Name 'Copy-SnortRevertIfNeeded')))
$base = Join-Path $env:TEMP ('fortress-4k-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $base -Force | Out-Null
try {
    $srcDir = Join-Path $base 'src'
    $dstDir = Join-Path $base 'dst'
    New-Item -ItemType Directory -Path $srcDir -Force | Out-Null
    New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
    $src = Join-Path $srcDir 'verify_snort.ps1'
    Set-Content -LiteralPath $src -Value '# verify fixture' -Encoding ASCII
    Copy-SnortRevertIfNeeded -SourcePath $src -TargetDir $dstDir -FileName 'verify_snort.ps1'
    $dst = Join-Path $dstDir 'verify_snort.ps1'
    if (-not (Test-Path -LiteralPath $dst)) { throw 'F-29: no se copio verify_snort.ps1' }
    $h1 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
    $h2 = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if ($h1 -ne $h2) { throw 'F-29: SHA-256 distinto tras copiar' }
    Write-Output 'OK f29_copy_verify_snort'

    Copy-SnortRevertIfNeeded -SourcePath $dst -TargetDir $dstDir -FileName 'verify_snort.ps1' -Verbose
    Write-Output 'OK f29_same_path_skips'

    # 3. F-04: Save-NotifyQueue en temp dir (temporal GUID, ACL Modify, reemplazo atomico).
    $notifyPath = Join-Path $repo 'scripts\snort-notify.ps1'
    $script:QueueMaxEvents = 20
    function Write-NotifyLog { param([string]$Level, [string]$Message) }
    . ([ScriptBlock]::Create((Get-FunctionAstText -FilePath $notifyPath -Name 'Save-NotifyQueue')))
    $queue = Join-Path $base 'notify-queue.json'
    $events = @(
        [pscustomobject]@{ Title = 't1'; Body = 'b1'; SID = 1000040 },
        [pscustomobject]@{ Title = 't2'; Body = 'b2'; SID = 1000072 }
    )
    Save-NotifyQueue -Path $queue -Events $events
    if (-not (Test-Path -LiteralPath $queue)) { throw 'F-04: notify-queue.json no existe' }
    $raw = [System.IO.File]::ReadAllText($queue)
    $parsed = $raw | ConvertFrom-Json
    $parsedCount = @($parsed | ForEach-Object { $_ }).Count
    if ($parsedCount -ne 2) { throw ('F-04: eventos esperados 2, hay ' + $parsedCount) }
    $orphans = @(Get-ChildItem -LiteralPath $base -Filter 'notify-queue.json.*.tmp' -ErrorAction SilentlyContinue)
    if ($orphans.Count -ne 0) { throw ('F-04: temporales residuales: ' + $orphans.Count) }
    $acl = Get-Acl -LiteralPath $queue
    $lsRules = @($acl.Access | Where-Object {
        try { $_.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value -eq 'S-1-5-19' } catch { $false }
    })
    if ($lsRules.Count -lt 1) { throw 'F-04: no hay ACE para LOCAL SERVICE en la cola' }
    $rights = [string]$lsRules[0].FileSystemRights
    if ($rights -notlike '*Modify*') { throw ('F-04: LOCAL SERVICE debe tener Modify; tiene ' + $rights) }
    if ($rights -like '*FullControl*') { throw ('F-04: LOCAL SERVICE no debe tener FullControl; tiene ' + $rights) }
    Write-Output 'OK f04_notify_queue_atomic_acl'

    Write-Output 'ALL_PHASE4K_BEHAVIOR_OK'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
