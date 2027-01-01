[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Fixture de pruebas.')]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
function Get-AstFunction {
    param([string]$Path, [string]$Name)
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
    if ($errors -and $errors.Count -gt 0) { throw ('No parsea: ' + $Path) }
    foreach ($fn in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
        if ($fn.Name -eq $Name) { return $fn.Extent.Text }
    }
    throw ('No existe funcion ' + $Name + ' en ' + $Path)
}
function Assert-Eq {
    param($Actual, $Expected, [string]$Name)
    if ($Actual -ne $Expected) { throw ('FAIL ' + $Name + ': actual=' + $Actual + ' esperado=' + $Expected) }
}
function Assert-Throws {
    param([scriptblock]$Block, [string]$Pattern, [string]$Name)
    $threw = $false
    try { & $Block | Out-Null } catch { if ($_.Exception.Message -notmatch $Pattern) { throw ('FAIL ' + $Name + ' mensaje inesperado: ' + $_.Exception.Message) }; $threw = $true }
    if (-not $threw) { throw ('FAIL ' + $Name + ': no lanzo error') }
}
. ([scriptblock]::Create((Get-AstFunction -Path (Join-Path $repo 'revert_snort.ps1') -Name 'Restore-FortressManifestWithoutSnort')))
$bootPath = Join-Path $repo 'scripts\bootstrap-adguard-home.ps1'
foreach ($fnName in @('Assert-OfficialAssetSource', 'Get-FortressManifestState', 'New-FortressManifestWithUpdatedAdGuard')) {
    . ([scriptblock]::Create((Get-AstFunction -Path $bootPath -Name $fnName)))
}

$base = Join-Path $env:TEMP ('fortress-f4l-manifest-' + [guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory -Path $base -Force | Out-Null

    # --- A-07: revert_snort restaura manifest sin setup-snort.ps1 ---
    $target = Join-Path $base 'AdGuardHome'
    New-Item -ItemType Directory -Path (Join-Path $target 'config\baseline') -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $target 'watchdog.ps1') -Value '# watchdog' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $target 'failsafe-dns.ps1') -Value '# failsafe' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $target 'config\baseline\setup-snort.ps1') -Value '# stale baseline' -Encoding ASCII
    $backupDir = Join-Path $base 'backup-pre-snort'
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    $origManifest = Join-Path $backupDir 'fortress.manifest.json'
    $origObj = [ordered]@{
        created_at = '2026-01-01T00:00:00Z'
        version = '2.3.0'
        files = @(
            [ordered]@{ path = 'setup-snort.ps1'; sha256 = 'AAA' },
            [ordered]@{ path = 'watchdog.ps1'; sha256 = 'BBB' },
            [ordered]@{ path = 'failsafe-dns.ps1'; sha256 = 'CCC' }
        )
    }
    [System.IO.File]::WriteAllText($origManifest, ($origObj | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
    $res = Restore-FortressManifestWithoutSnort -SourceManifest $origManifest -AdGuardDir $target
    Assert-Eq $res.Restored $true 'a07_restored'
    Assert-Eq $res.ManifestEntries 2 'a07_count'
    $restored = Get-Content -LiteralPath (Join-Path $target 'fortress.manifest.json') -Raw | ConvertFrom-Json
    Assert-Eq @($restored.files).Count 2 'a07_files_count'
    Assert-Eq (@($restored.files | Where-Object { $_.path -eq 'setup-snort.ps1' }).Count) 0 'a07_no_setup_entry'
    Assert-Eq $restored.created_at '2026-01-01T00:00:00Z' 'a07_created_at'
    Assert-Eq $restored.version '2.3.0' 'a07_version'
    Assert-Eq (Test-Path -LiteralPath (Join-Path $target 'config\baseline\setup-snort.ps1')) $false 'a07_baseline_removed'
    # Entrada ausente: no restaura y no deja manifest incoherente
    $target2 = Join-Path $base 'AdGuardHome2'
    New-Item -ItemType Directory -Path $target2 -Force | Out-Null
    $res2 = Restore-FortressManifestWithoutSnort -SourceManifest $origManifest -AdGuardDir $target2
    Assert-Eq $res2.Restored $false 'a07_missing_no_restore'
    if ($res2.Reason -notlike 'missing-entries*') { throw ('FAIL a07_missing_reason: ' + $res2.Reason) }
    Assert-Eq (Test-Path -LiteralPath (Join-Path $target2 'fortress.manifest.json')) $false 'a07_missing_no_manifest'
    $badJson = Join-Path $base 'bad.json'
    [System.IO.File]::WriteAllText($badJson, '{no-json', (New-Object System.Text.UTF8Encoding($false)))
    $res3 = Restore-FortressManifestWithoutSnort -SourceManifest $badJson -AdGuardDir $target2
    Assert-Eq $res3.Restored $false 'a07_bad_json'
    Assert-Eq $res3.Reason 'invalid-json' 'a07_bad_json_reason'

    # --- A-23: origen, manifest selectivo y deteccion de discrepancias ---
    Assert-OfficialAssetSource -Tag 'v1.0.2' -AssetName 'AdGuardHome_windows_amd64.zip' -Url 'https://github.com/AdguardTeam/AdGuardHome/releases/download/v1.0.2/AdGuardHome_windows_amd64.zip'
    Assert-Throws { Assert-OfficialAssetSource -Tag 'v1.0.2' -AssetName 'AdGuardHome_windows_amd64.zip' -Url 'https://evil.example/AdGuardHome_windows_amd64.zip' } 'no oficial' 'a23_bad_url'
    Assert-Throws { Assert-OfficialAssetSource -Tag 'v1.0.2;rm' -AssetName 'AdGuardHome_windows_amd64.zip' -Url 'https://github.com/AdguardTeam/AdGuardHome/releases/download/v1.0.2;rm/AdGuardHome_windows_amd64.zip' } 'Tag de version' 'a23_bad_tag'
    Assert-Throws { Assert-OfficialAssetSource -Tag 'v1.0.2' -AssetName 'evil.exe' -Url 'https://github.com/AdguardTeam/AdGuardHome/releases/download/v1.0.2/evil.exe' } 'Asset' 'a23_bad_asset'

    $mb = Join-Path $base 'manifest-target'
    New-Item -ItemType Directory -Path $mb -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $mb 'a.ps1') -Value '# a' -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $mb 'b.ps1') -Value '# b' -Encoding ASCII
    $ha = (Get-FileHash -LiteralPath (Join-Path $mb 'a.ps1') -Algorithm SHA256).Hash
    $hb = (Get-FileHash -LiteralPath (Join-Path $mb 'b.ps1') -Algorithm SHA256).Hash
    $mObj = [ordered]@{
        created_at = '2026-12-01T00:00:00Z'
        version = '2.3.0'
        files = @(
            [ordered]@{ path = 'a.ps1'; sha256 = $ha },
            [ordered]@{ path = 'AdGuardHome.exe'; sha256 = 'OLDHASH'; authenticode = 'Valid'; signer_thumbprint = 'OLDTP' },
            [ordered]@{ path = 'b.ps1'; sha256 = $hb }
        )
    }
    $mPath = Join-Path $mb 'fortress.manifest.json'
    [System.IO.File]::WriteAllText($mPath, ($mObj | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
    $state = Get-FortressManifestState -ManifestPath $mPath -TargetDir $mb
    Assert-Eq $state.Exists $true 'a23_manifest_exists'
    Assert-Eq @($state.OtherEntries).Count 2 'a23_other_count'
    $newHash = ('A' * 64)
    $newManifest = New-FortressManifestWithUpdatedAdGuard -Manifest $state.Manifest -NewHash $newHash -AuthenticodeStatus 'Valid' -Thumbprint 'NEWTP'
    $json = $newManifest | ConvertTo-Json -Depth 6
    $parsed = $json | ConvertFrom-Json
    Assert-Eq @($parsed.files).Count 3 'a23_files_keep_count'
    Assert-Eq $parsed.created_at '2026-12-01T00:00:00Z' 'a23_created_at_preserved'
    Assert-Eq $parsed.version '2.3.0' 'a23_version_preserved'
    Assert-Eq $parsed.files[0].path 'a.ps1' 'a23_order_a'
    Assert-Eq $parsed.files[0].sha256 $ha 'a23_a_hash_unchanged'
    Assert-Eq $parsed.files[2].path 'b.ps1' 'a23_order_b'
    Assert-Eq $parsed.files[2].sha256 $hb 'a23_b_hash_unchanged'
    Assert-Eq $parsed.files[1].path 'AdGuardHome.exe' 'a23_exe_path'
    Assert-Eq $parsed.files[1].sha256 $newHash 'a23_exe_hash_new'
    Assert-Eq $parsed.files[1].authenticode 'Valid' 'a23_exe_auth'
    Assert-Eq $parsed.files[1].signer_thumbprint 'NEWTP' 'a23_exe_tp'
    # Discrepancia en otra entrada: aborta antes de tocar el manifest
    Set-Content -LiteralPath (Join-Path $mb 'a.ps1') -Value '# a modificado' -Encoding ASCII
    Assert-Throws { Get-FortressManifestState -ManifestPath $mPath -TargetDir $mb } 'Discrepancia de integridad' 'a23_other_mismatch'
    Set-Content -LiteralPath (Join-Path $mb 'a.ps1') -Value '# a' -Encoding ASCII
    Remove-Item -LiteralPath (Join-Path $mb 'b.ps1') -Force
    Assert-Throws { Get-FortressManifestState -ManifestPath $mPath -TargetDir $mb } 'ausente en disco' 'a23_other_missing'
} finally {
    Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Output 'ALL_FASE4L_MANIFEST_OK'
