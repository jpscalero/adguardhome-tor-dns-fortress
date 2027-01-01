#Requires -Version 5.1
<#
.SYNOPSIS
    Sincroniza los Issues RFC del repositorio con un tablero GitHub Projects v2.
.DESCRIPTION
    Requiere que GitHub CLI (`gh`) tenga los permisos `project` y `read:project`:
      gh auth refresh -s project,read:project
    Crea (o reutiliza) el proyecto "Fortaleza DNS + XDR — Roadmap Maestro" y añade
    todos los issues abiertos del repositorio `jpscalero/adguardhome-tor-dns-fortress`.
#>
[CmdletBinding()]
param(
    [string]$Owner = 'jpscalero',
    [string]$Repo = 'jpscalero/adguardhome-tor-dns-fortress',
    [string]$ProjectTitle = 'Fortaleza DNS + XDR - Roadmap Maestro'
)

$ErrorActionPreference = 'Stop'

$projListRaw = & gh project list --owner $Owner --format json 2>&1
if ($LASTEXITCODE -ne 0) {
    throw ("No se pudo acceder a GitHub Projects. Ejecuta primero: gh auth refresh -s project,read:project`nDetalle: " + ($projListRaw -join ' '))
}

$projList = ($projListRaw | Out-String | ConvertFrom-Json).projects
$proj = $projList | Where-Object { $_.title -eq $ProjectTitle } | Select-Object -First 1

if ($null -eq $proj) {
    $createdRaw = & gh project create --owner $Owner --title $ProjectTitle --format json 2>&1
    if ($LASTEXITCODE -ne 0) { throw ("Error creando proyecto: " + ($createdRaw -join ' ')) }
    $proj = $createdRaw | Out-String | ConvertFrom-Json
    Write-Output ("Proyecto creado: #" + $proj.number + " -> " + $proj.url)
} else {
    Write-Output ("Proyecto existente: #" + $proj.number + " -> " + $proj.url)
}

& gh project link $proj.number --owner $Owner --repo $Repo 2>&1 | Out-Null

$existingItemsRaw = & gh project item-list $proj.number --owner $Owner --limit 200 --format json 2>&1
$existingUrls = @{}
if ($LASTEXITCODE -eq 0) {
    $parsedItems = ($existingItemsRaw | Out-String | ConvertFrom-Json).items
    foreach ($it in @($parsedItems)) {
        if ($null -ne $it.content -and $it.content.url) {
            $existingUrls[$it.content.url] = $true
        }
    }
}

$issuesRaw = & gh issue list --repo $Repo --state open --limit 200 --json number,title,url 2>&1
if ($LASTEXITCODE -ne 0) { throw ("Error listando issues: " + ($issuesRaw -join ' ')) }
$issues = $issuesRaw | Out-String | ConvertFrom-Json

$added = 0
foreach ($iss in @($issues)) {
    if ($existingUrls.ContainsKey($iss.url)) { continue }
    & gh project item-add $proj.number --owner $Owner --url $iss.url 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { $added++ }
}

Write-Output ("Sincronizacion completa: " + $added + " issues anadidos al proyecto #" + $proj.number + " (" + $proj.url + ").")
