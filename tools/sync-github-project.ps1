#Requires -Version 5.1
<#
.SYNOPSIS
    Crea y sincroniza 5 tableros especializados de GitHub Projects v2 vinculados al repositorio.
.DESCRIPTION
    Requiere que GitHub CLI (`gh`) tenga los permisos `project` y `read:project`:
      gh auth refresh -s project,read:project

    Crea (o reutiliza) 5 proyectos tematicos enlazados a `jpscalero/adguardhome-tor-dns-fortress`
    y anade automaticamente cada Issue RFC (#6..#33) segun sus labels y area tecnica:
      1. IA Local y Fortress XDR Next-Gen
      2. Servidor DNS, Privacidad y Criptografia
      3. Snort IDS, Suricata JA4 y NIDS Next-Gen
      4. Kernel WFP, Arti Rust, Anti-Forense y Hyper-V
      5. Supply Chain, AllSigned, Linux/OpenWrt y Calidad
#>
[CmdletBinding()]
param(
    [string]$Owner = 'jpscalero',
    [string]$Repo = 'jpscalero/adguardhome-tor-dns-fortress'
)

$ErrorActionPreference = 'Stop'

$projListRaw = & gh project list --owner $Owner --limit 50 --format json 2>&1
if ($LASTEXITCODE -ne 0) {
    throw ("No se pudo acceder a GitHub Projects. Ejecuta primero:`n  gh auth refresh -s project,read:project`nDetalle: " + ($projListRaw -join ' '))
}

$existingProjects = @((($projListRaw | Out-String | ConvertFrom-Json).projects))

$issuesRaw = & gh issue list --repo $Repo --state open --limit 200 --json number,title,url,labels 2>&1
if ($LASTEXITCODE -ne 0) { throw ("Error listando issues: " + ($issuesRaw -join ' ')) }
$issues = @($issuesRaw | Out-String | ConvertFrom-Json)

$projectSpecs = @(
    @{
        Title = '1. IA Local y Fortress XDR Next-Gen'
        Short = 'GNN ONNX, 4 adaptadores QLoRA GGUF, entrenamiento adversarial, Active Learning, ETW-TI y auto-respuesta gradual.'
        Labels = @('area:ai-xdr')
        ExtraIssues = @(23, 32)
    },
    @{
        Title = '2. Servidor DNS, Privacidad y Criptografia'
        Short = 'Sharding multi-DoH, ODoH RFC 9230, SPKI + X25519MLKEM768, anti-rebinding, SMHNR, Portal Cautivo, ECH y Decoy v2.'
        Labels = @('area:dns-privacy')
        ExtraIssues = @()
    },
    @{
        Title = '3. Snort IDS, Suricata JA4 y NIDS Next-Gen'
        Short = 'Suite PCAP offline CI, pipeline Snort-XDR-AdGuard, actualizador ET Open via Tor, Snort 3 Win64 y Suricata 7/8 JA4.'
        Labels = @('area:snort-ids')
        ExtraIssues = @()
    },
    @{
        Title = '4. Kernel WFP, Arti Rust, Anti-Forense y Hyper-V'
        Short = 'Killswitch WFP default-deny, Arti Rust + Vanguards, hora anonima NTS/sdwdate, NCSI pasivo y pasarela Hyper-V Whonix.'
        Labels = @('area:kernel-hardening')
        ExtraIssues = @()
    },
    @{
        Title = '5. Supply Chain, AllSigned, Linux/OpenWrt y Calidad'
        Short = 'NT SERVICE, PowerShell AllSigned TPM, manifiesto HMAC-DPAPI, SBOM CycloneDX, Scorecard >= 9.0, fuzzing, Dashboard 127.0.0.1 y Linux/VLAN.'
        Labels = @('area:supply-chain', 'area:observability')
        ExtraIssues = @()
    }
)

$summary = @()
foreach ($spec in $projectSpecs) {
    $proj = $existingProjects | Where-Object { $_.title -eq $spec.Title } | Select-Object -First 1
    if ($null -eq $proj) {
        $createdRaw = & gh project create --owner $Owner --title $spec.Title --format json 2>&1
        if ($LASTEXITCODE -ne 0) { throw ("Error creando proyecto '" + $spec.Title + "': " + ($createdRaw -join ' ')) }
        $proj = $createdRaw | Out-String | ConvertFrom-Json
        $existingProjects += $proj
        Write-Output ("CREADO #" + $proj.number + ": " + $spec.Title + " -> " + $proj.url)
    } else {
        Write-Output ("EXISTE #" + $proj.number + ": " + $spec.Title + " -> " + $proj.url)
    }

    & gh project edit $proj.number --owner $Owner --description $spec.Short --visibility PUBLIC 2>&1 | Out-Null
    & gh project link $proj.number --owner $Owner --repo $Repo 2>&1 | Out-Null

    $existingUrls = @{}
    $itemsRaw = & gh project item-list $proj.number --owner $Owner --limit 200 --format json 2>&1
    if ($LASTEXITCODE -eq 0) {
        $parsedItems = ($itemsRaw | Out-String | ConvertFrom-Json).items
        foreach ($it in @($parsedItems)) {
            if ($null -ne $it.content -and $it.content.url) {
                $existingUrls[$it.content.url] = $true
            }
        }
    }

    $added = 0
    foreach ($iss in $issues) {
        $issLabels = @($iss.labels | ForEach-Object { $_.name })
        $matchesLabel = $false
        foreach ($lb in $spec.Labels) {
            if ($issLabels -contains $lb) { $matchesLabel = $true; break }
        }
        $matchesExtra = ($spec.ExtraIssues -contains [int]$iss.number)
        if (-not ($matchesLabel -or $matchesExtra)) { continue }
        if ($existingUrls.ContainsKey($iss.url)) { continue }
        & gh project item-add $proj.number --owner $Owner --url $iss.url 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { $added++ }
    }
    $summary += ("Proyecto #" + $proj.number + " (" + $spec.Title + "): +" + $added + " issues -> " + $proj.url)
}

Write-Output '=== RESUMEN DE 5 PROYECTOS SINCRONIZADOS ==='
$summary | ForEach-Object { Write-Output $_ }
