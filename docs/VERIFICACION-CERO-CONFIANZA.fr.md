# Contrôle de confiance zéro & #160;: Pour vérifier que rien n'est faux

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Pour avoir la certitude technique que **La Forteresse** C'est protéger les paquets réels et ce n'est pas seulement afficher des messages verts ou répondre à partir du cache, mais juste une vérification interne: combine un dépôt automatisé avec **8 tests empiriques externes et destructeurs** de **PowerShell en tant qu'administrateur**.

---

## 0. Suites automatisées + simulation réelle d'automne

D'abord lancez les suites incluses, en ajoutant `-TestRecovery` au chèque de Snort pour arrêter délibérément `SnortIDS` et mesurer sa récupération automatique par le Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

D'ici, lancez les **8 tests indépendants** pour valider la réalité physique du système sans actes de foi.

---

## 1. Essai négatif du pare-feu: forcer une fuite DNS (doivent manquer)

Si le pare-feu du PAM bloque réellement les fuites en dehors d'AdGuard, toute tentative directe de DNS public ou DoT / DoH en dehors de **doit manquer**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Ce que montre **:** confirme que `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` et `AdGuard_Block_Outbound_DOH_IPs_TCP` sont appliqués au noyau et coupent tout pilonnage. Si `8.8.8.8` a répondu avec une IP valide, il y a eu une fuite.

---

## 2. Propriété portuaire exclusive 53 et zéro Connexions externes directes d'AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Ce que montre **:** garantit que `SharedAccess` (`svchost.exe`) n'a pas détourné IPv4 `:53` et que `AdGuardHome.exe` ne résout pas directement sur Internet (`9.9.9.9`, `1.1.1.1`, etc.) mais seulement contre le loopback (`127.0.0.1:5336` ou `5350`).

---

## 3. Tor, `.onion` réel et absence de DNS IPS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

En outre, ouvrez un oracle de fuite externe comme **`https://dnsleaktest.com`** (*Extended Test*) ou **`https://ipleak.net`**:
* **Ce qu'il montre:** `check.torproject.org` doit retourner `"IsTor":true` avec une IP autre que votre domaine de connexion réel `.onion` doit retourner une IP synthétique à l'intérieur de `10.192.0.0/10` (`AutomapHostsOnResolve`); et serveurs DNS détectés par le web externe **jamais** Ils peuvent appartenir à votre IAPA domestique ou votre adresse IP réelle.

---

## 4. Test sans cache (passage de mémoire RAM), DNSSEC réel et blocage actif

Comme un cache optimiste répond à `0 ms` pour des domaines connus, il utilise des domaines qui ne peuvent pas être déformés par le cache:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Entrez `http://127.0.0.1:3000` - > **Dossier de consultation**: vous verrez le nouveau domaine randomisé généré étant routé par `127.0.0.1:5336` et `use-application-dns.net` bloqué. Si `dnssec-failed.org` renvoyait IP, la validation de DNSSEC ne serait pas effectuée.

---

## 5. Vérifiez que les navigateurs ne sautent pas dans le système avec leur propre DoH

* Chez **Chrome / Edge / Brave**: Ouvrez `chrome://policy`, `edge://policy` ou `brave://policy` et confirmez que `DnsOverHttpsMode` apparaît appliqué avec la valeur **`off`**.
* Chez **Firefox**: entré `about:config` et vérifié que `network.trr.mode` était valide pour `0` ou `5` (délégation de la résolution AdGuard Home du système).

---

## 6. Processus actifs, pilotes parallèles (`Npcap` + `WinDivert`) et logs vivants

```powershell
# Procesos Node vivos (Centinela AI, Decoy DNS y Puente DoH/Tor)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Coexistencia de drivers kernel sin conflicto
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Comprobar actividad reciente real con marcas de tiempo actuales
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **Ce qu'il montre:** `npcap` et `WinDivert` doivent être montrés simultanément comme `Running`; `decoy.log` devrait afficher un bruit récent avec *jitter* de `20–55 s` et `watchdog.heartbeat` Upgrade chaque ~ `30 s` (`< 120 s`).

---

## 7. Capture réelle du Snort IRS, croissance de `alert.ids` et alerte DPAPI via Tor

Ne pas simplement vérifier l'état `Running` pour `SnortIDS`: lance un nouvel événement réel dans votre réseau physique et vérifie l'augmentation exacte des octets et l'arrivée de la notification de chiffrement:

```powershell
$log = 'C:\Snort\log\alert.ids'
$antes = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Ping ICMP real a tu router (dispara SID 1000010 en el adaptador fisico)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$despues = (Get-Item $log).Length
Write-Host "alert.ids: $antes -> $despues bytes"
Get-Content $log -Tail 5

# Confirmar secreto DPAPI cifrado en notify.env (no en claro) y probar envio real ntfy
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* Ce que montre **:** `alert.ids` augmente sa taille à la fois avec le moment de l'équipement, `notify.env` stocke l'URL chiffrée avec le préfixe `DPAPI:` (`LocalMachine`) et reçoit sur votre appareil la notification envoyée par Tor SOCKS5.

---

## 8. Un test destructeur d'auto-récupération et d'intégrité

```powershell
# 1) Validar hashes SHA-256 de todos los scripts y binarios frente a fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Comparar hash del binario AdGuardHome.exe frente al registro base
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Parar SnortIDS manualmente y observar la recuperacion automatica del Watchdog (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* En moins de **30-40 secondes**, `watchdog.log` devrait enregistrer la chute et réactiver `SnortIDS` lui-même (`Ctrl+C` pour quitter `-Wait`). Vous pouvez également tester `Stop-Service tor -Force` et confirmer que `watchdog.ps1` le soulève après avoir détecté 2 défauts consécutifs au port de `9050`.
