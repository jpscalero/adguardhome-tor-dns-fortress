# Vérification zéro confiance : prouver que tout est réel

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Pour être certain à 100 % que **La Forteresse** applique la protection sur le trafic réseau réel plutôt que d'afficher des coches vertes ou de servir des réponses obsolètes en cache, combinez les suites du dépôt avec ces **8 tests indépendants, empiriques et destructifs** depuis une fenêtre **PowerShell avec élévation de privilèges (Administrateur)**.

---

## 0. État de référence automatisé + test de reprise après panne en direct

Exécutez d'abord les deux suites de vérification intégrées, en passant `-TestRecovery` à `verify_snort.ps1` afin que `SnortIDS` soit volontairement arrêté et chronométré jusqu'à ce que le Watchdog le relance :

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Exécutez ensuite les **8 vérifications indépendantes** ci-dessous pour contrôler l'application physique des règles sans vous fier uniquement aux assertions internes.

---

## 1. Preuve négative du pare-feu : tenter une fuite DNS (doit échouer)

Si les règles Windows Filtering Platform (WFP) sont réellement actives, toute tentative directe sortante de DNS, DoT ou DoH public **doit échouer** :

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **Ce que cela prouve :** confirme que `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` et `AdGuard_Block_Outbound_DOH_IPs_TCP` sont activement appliquées dans le noyau. Si `8.8.8.8` renvoie un enregistrement A, un chemin de fuite est ouvert.

---

## 2. Propriété exclusive du port 53 et zéro connexion externe directe depuis AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **Ce que cela prouve :** écarte un détournement d'IPv4 `:53` par `SharedAccess` (`svchost.exe`) et prouve que `AdGuardHome.exe` envoie ses requêtes strictement via le loopback (`127.0.0.1:5336` ou `5350`), jamais directement vers des adresses IP tierces.

---

## 3. Preuve de sortie Tor à l'aveugle, résolution `.onion` en direct et oracle externe de fuite DNS

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Ouvrez également **`https://dnsleaktest.com`** (*Extended test*) ou **`https://ipleak.net`** dans votre navigateur :
* **Ce que cela prouve :** `check.torproject.org` doit renvoyer `"IsTor":true` avec une IP de sortie différente de votre IP FAI ; la requête `.onion` doit renvoyer une IP synthétique `10.192.x.x` (`AutomapHostsOnResolve`) ; et les sites externes de test de fuite ne doivent jamais afficher le résolveur DNS de votre FAI ni votre IP domestique.

---

## 4. Contournement du cache, échec de validation DNSSEC en direct et blocage actif par règles

Parce que le cache RAM optimiste répond aux domaines répétés en `0 ms`, testez avec des requêtes qui ne peuvent pas être usurpées depuis le cache :

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Ouvrez `http://127.0.0.1:3000` -> **Journal des requêtes** (**Query log**) : vérifiez que le sous-domaine aléatoire vient bien d'être résolu via `127.0.0.1:5336` et que `use-application-dns.net` a été bloqué. Si `dnssec-failed.org` renvoie une adresse IP, la validation DNSSEC n'est pas appliquée.

---

## 5. Vérifier que les navigateurs ne peuvent pas contourner le DNS Windows via le DoH intégré

* Dans **Chrome / Edge / Brave** : ouvrez `chrome://policy`, `edge://policy` ou `brave://policy` et confirmez que `DnsOverHttpsMode` indique **`off`**.
* Dans **Firefox** : ouvrez `about:config` et vérifiez que `network.trr.mode` est défini sur `0` ou `5`.

---

## 6. Processus en arrière-plan actifs, pilotes noyau parallèles (`Npcap` + `WinDivert`) et journaux actifs

```powershell
# Active Node daemons (AI Sentinel, Decoy DNS and DoH/Tor Bridge)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Kernel drivers coexisting without conflict
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Fresh timestamps proving real ongoing execution
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **Ce que cela prouve :** `npcap` et `WinDivert` doivent tous deux afficher `Running` ; `decoy.log` doit enregistrer une activité récente toutes les `20–55 s` et `watchdog.heartbeat` doit rester vieux de `< 120 s`.

---

## 7. Capture de paquets Snort IDS en direct, croissance en octets de `alert.ids` et test push DPAPI/Tor

Ne vous fiez pas uniquement au fait que `SnortIDS` affiche `Running` : générez du vrai trafic réseau frais et confirmez la croissance exacte en octets ainsi que la livraison chiffrée des notifications push :

```powershell
$log = 'C:\Snort\log\alert.ids'
$before = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Real ICMP ping to default gateway (triggers SID 1000010 on the physical adapter)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$after = (Get-Item $log).Length
Write-Host "alert.ids: $before -> $after bytes"
Get-Content $log -Tail 5

# Confirm DPAPI ciphertext inside notify.env (no plaintext secret) and trigger live ntfy push
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **Ce que cela prouve :** `alert.ids` grossit immédiatement sur disque avec des horodatages actuels, `notify.env` stocke du texte chiffré préfixé par `DPAPI:` (`LocalMachine`), et votre téléphone reçoit l'alerte de test envoyée via Tor SOCKS5.

---

## 8. Test destructif d'auto-réparation et d'intégrité cryptographique SHA-256

```powershell
# 1) Verify SHA-256 hashes of all deployed scripts/binaries against fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Compare AdGuardHome.exe hash against baseline record
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Manually kill SnortIDS and watch watchdog.log recover it automatically (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* En **30–40 secondes**, `watchdog.log` doit enregistrer la panne et redémarrer `SnortIDS` automatiquement (`Ctrl+C` quitte `-Wait`). Vous pouvez effectuer le même test destructif sur `Stop-Service tor -Force` et observer `watchdog.ps1` le restaurer après deux sondes `9050` échouées.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
