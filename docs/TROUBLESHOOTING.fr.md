# Résolution des problèmes

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Sans Internet après l'installation

1. Vérifiez que AdGuard a répondu:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Échec d'exécution avec signe:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Si le journal indique `MODO EMERGENCIA`, le DNS est déjà à `1.1.1.1` et les règles
l'anti-évasion est désactivée: Vous avez récupéré la chaîne. Vérifiez pourquoi AdGuard ne l'est pas.
Débuts (`AdGuardHome.log`).

## "port 53 en cours d'utilisation" ou AdGuard ne démarre pas

Le port de détournement de `SharedAccess` (ICS). L'installateur la neutralise. si quelque chose
Réactivé (mise à jour, point d'accès mobile), ré-exécuté:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Avertissement: avec `SharedAccess` désactivé, * * raccourci mobile Windows
fonctionne * * Le pourboire USB l'a fait.

## DNS fonctionne mais les domaines `.onion` ne fonctionnent pas

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

S'il n'y a pas de paramètre, `torrc` n'a pas de `DNSPort`. Copia `config/torrc.template` et
Redémarrez Tor.

## Tor se connecte mais la latence est élevée

Attendu: Chaque consultation froide croise trois sauts. Vérifiez ce cache
AdGuard être actif et que `MaxCircuitDirtiness` n'est pas trop bas (1800 s)
la valeur recommandée). Si l'IAPA étrangle Tor, active les grilles à `torrc`.

## La sentinelle ne démarre ni ne redémarre avec une boucle

Le chien de garde ne le rend pas si ses papiers sont manquants. Vérifier:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Causes typiques:

| Symptômes au log | Cause | Résolution |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` absent ou vide | Créer `config/.env` à partir de `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | La clé a disparu. | Mettez la clé ou `AI_MODE=off` |
| `Sin lanzador` à `watchdog.log` | Aucune copie de `.cmd` | Exécutez à nouveau l'installateur |

## Nombreux processus `wscript.exe` accumulés

C'était le bug de la version 1.0.0: Le chien de garde a lancé un nouveau lanceur toutes les 30 s sans
Vérifiez s'il y en a eu un sur son vol. La version 2.0.0 empêche cela avec la détection de
Pichet actuel et refroidissement de 5 minutes. Pour éliminer les autres:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome ou Edge ignorent le filtrage

Ils ont leur propre DoH. Appliquer la politique et vérifier à `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## La suite dit AVSO à la vérification des leurres

Si le leurre a été lancé par SYSTEM, sa ligne de commande n'est pas lisible sans élévation. C'est
Un **remarque**, pas un vrai bug: exécuter la suite en tant qu'administrateur.

## Je veux tout annuler.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Conservez la configuration, les journaux et les sauvegardes à moins d'ajouter `-RemoveData`.

## Le chien de garde ne met pas à jour le rythme cardiaque (Test 13)

Si `watchdog.heartbeat` a des heures ou des jours, vérifiez la tâche et son identité:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard exécute un `permcheck` qui peut supprimer SYSTEM du répertoire ACL.
C'est pourquoi le chien de garde devrait fonctionner avec le compte utilisateur de gestion chez S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Si le fichier ne peut pas être lu / écrit, corrigez votre ACL avec une console élevée:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Ne pas réenregistrer le chien de garde comme SYSTEM: L'ACL peut le supprimer à
prochain départ d'AdGuard.

## WiFi ou IPv6 continuent d'utiliser le routeur

Si une interface préserve `192.168.0.1` ou un DNS IPv6 `fec0:...`, le problème ne
C'est chez AdGuard mais dans la configuration de l'adaptateur. Vérifiez tout
interfaces, y compris les interfaces virtuelles et distantes:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Dans une console **élevée**, appliquez de nouveau la fonction Failsecure:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Le bon statut est `127.0.0.1` pour IPv4 à toutes les interfaces
Pas de boucle avec une adresse IP. Si la pile IPv6 est activée, ajouter `::1` et
Vérifiez 17 effectue une consultation réelle avec IPv6. Si désactivé par
politique (`DisabledComponents=255`), il n'y a pas d'adresse IPv6 à configurer et
Suite accepte IPv4 comme statut complet. Détail:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.fr.md).

## DNS de retour seulement à 127.0.0.1

C'est la performance attendue de Failsafe `AdGuardHome_DNS_Failsafe`: Oui.
AdGuard a répondu, a adopté `127.0.0.1` de sorte que le système ne manque pas de DNS. Pas du tout.
Une fuite ou un défaut de fonctionnement de l'essai 17.

Les `AdGuard_Block_Outbound_DNS_UDP` et
`AdGuard_Block_Outbound_DNS_TCP` block port 53 pour **tout**
programme (`Program=Any`) y compris routeur. C'est pourquoi DHCP (`192.168.0.1`) ne
résout; Le seul statut fonctionnel est `127.0.0.1`. Vérifiez avec:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Le script `test-dhcp-mode.ps1` est un diagnostic: désactive temporairement
DNS 53, mesures DHCP et **restaurer seulement** `127.0.0.1`, règles et
tâches. Ne l'utilisez pas comme configuration permanente. Pour fixer la forme DNS
utilise délibérément:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

Sur ce réseau le routeur rejette DNS même avec les règles désactivées, donc
DHCP ne résout pas. N'ouvre pas le port 53 et espère le réparer.

## NetBIOS reste à 1 / 2 après durcissement

Le registre est déjà à `NetbiosOptions=2`, mais l'adaptateur peut
statut antérieur jusqu'au redémarrage. `harden-network-protocols.ps1` et
Redémarrer Windows Pas besoin de relancer le durcissement.

## Refusé l'accès à forteresse.manifest.json (test 21)

Le manifeste ne contient aucun secret et doit être lu sans élévation. A
console haute:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Régénère le manifeste après avoir modifié les scripts; Sinon, l ' essai 21 aussi
Échec par un hachage dépassé.

## Tor fermé: ponts (`tor-bridges.ps1`)

Si le bootstrap de Tor est bloqué ou si la sortie échoue constamment:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alertes non arrivées (`fortress-alerts.ps1`)

1. Vérifiez l'état actuel (sans afficher de jetons):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Vérifiez que `ALERTS_ENABLED=1` est à `config\.env`.
3. `NTFY_URL` accepte uniquement `https://` ou `http://127.0.0.1` / `http://localhost`
(Les URL HTTP externes sont rejetées pour éviter de filtrer le nom de l'équipement dans
Bien sûr).
4. Si une alerte a été omise avec `rate-limited`, c'est dans la fenêtre
`ALERT_MIN_INTERVAL` (par défaut 300 s par code).

## Rotation inversée (`rotate-upstream.ps1`)

Si `rotate-upstream.ps1` défie le changement (`rolledBack=true` à
`data\upstream-rotation.state.json`), la sauvegarde a été automatiquement restaurée
`.bak-rotation-*` parce que `--check-config`, certains YAML ou
Sonde DNS plus tard à `127.0.0.1:53`. Vérifier les candidats et simuler sans
écrire:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Un site légitime montre `ERR_ADDRESS_INVALID` (p. 3) e. g `netflix.com`)

Snort fonctionne dans les pages web passives IDS et **ne bloque pas**. Si le navigateur affiche `ERR_ADDRESS_INVALID`, AdGuard Home répond `0.0.0.0` parce que le service apparaît dans `filtering.blocked_services.ids` ou une règle de blocage `C:\AdGuardHome\AdGuardHome.yaml`.

1. Vérifiez quelle règle les bloque sur le panneau web (`http://127.0.0.1:3000` - > *Filtres - >* ou  Consultation Record).
2. Retirez le service correspondant de  Fermé Services et purgez Windows DNS cache (`Clear-DnsClientCache`) et rechargez avec `Ctrl+F5`.

## `snort.exe -V` ou `SnortIDS` échoue avec les DL x86 ou `Npcap`

L'installateur officiel de Snort 2.9.20 Win64 comprend 32 bits Winpchap DLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) à l'intérieur de `C:\Snort\bin\`. Exécutez `scripts\setup-snort.ps1` (ou déplacez-les vers `C:\Snort\bin\legacy-x86-winpcap-bak\` et ajoutez `C:\Windows\System32\Npcap` au système `PATH`) sans toucher `WinDivert`.

Pour vérifier la pile entière à 1 clic, double-cliquez sur `COMPROBAR_SNORT.cmd` (ou `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Utilisation dans les universités, les lieux de travail et avec VPN

Connexion d'un équipement protégé avec **La Forteresse** dans un réseau institutionnel (campus universitaire, *eduroam*, hôpital, bureau) ou en combinaison avec un VPN  (institutionnel ou commercial) introduit des interactions spécifiques entre le pare-feu local du PAM, les tunnels Tor / WinDivert et les adaptateurs virtuels. Si vous perdez Internet dans ces scénarios, voici une couche de diagnostic exacte par cape.

```mermaid
flowchart TD
    Red["🏫 Réseau universitaire / VPN"] --> Gate{"Portail captif ou blocage Tor/53 ?"}
    Gate -->|"Portail captif / pas d'Internet préalable"| Fail1["⚠️ Le failsafe voit 127.0.0.1:53 TCP actif<br/>Ne passe pas en URGENCE ; le pare-feu bloque :53 DHCP"]
    Gate -->|"Le pare-feu NGFW bloque Tor ou UDP :53"| Fail2["⚠️ Tor 9050 ou Unbound 5335 bloqué<br/>Le pont 5336 renvoie SERVFAIL"]
    Gate -->|"VPN split-DNS ou kill-switch actif"| Fail3["⚠️ failsafe/analyzer forcent 127.0.0.1 sur la carte VPN<br/>Le blocage :53/NRPT casse l'intranet ou le kill-switch"]
    Gate -->|"Filtre HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 bloque l'hôte VPN ou WinDivert fragmente les paquets à faible MTU"]
```

### Scénario 1: Internet coupé à l'université / centre en utilisant uniquement le DNS de la forteresse

Même si **et** sont toujours activés sans VPN, il est courant de perdre la connexion en se connectant au WiFi ou au câble d'un centre pour cinq raisons techniques concrètes:

1. Portail captif **attaché à une boucle fermée (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` vérifie si AdGuard est en vie en ouvrant une socket TCP à `127.0.0.1:53` (`Test-AdGuard53`), et ne résout pas les domaines réels (précisément pour éviter les faux positifs si seulement un amont échoue).
   - Puisque `AdGuardHome.exe` reste actif localement, le **Failsecure n'entre pas dans `MODO EMERGENCIA`**: maintient `127.0.0.1` dans l'adaptateur Wi-Fi et maintient `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) activé.
   - Le routeur du campus intercepte ou exige l'utilisation de son DNS interne DHCP (`10.x.x.x` / `172.16.x.x`) pour rediriger vers le portail web de connexion et couper le trafic vers Internet jusqu'à l'authentification. Résultat: Tor (`9050`) ne peut pas compléter *bootstrap*, `doh-tor-bridge.js` (`5336`) retourne `SERVFAIL` et Windows ne peut pas résoudre le portail par UDP `:53` tout en étant bloqué par Firewall.
2. **Pare-feu de l'Université qui bloquent les nœuds directs ou publics** Tor DoH:
   - De nombreux campus utilisent des pare-feu NFW / IPS qui bloquent les ports ou les impressions TLS de Tor (`9001`, `9030`, répertoires Tor) et bloquent les photos publiques de DoH.
   - Symptômes: Windows indique un accès limité ou *sans accès Internet* `127.0.0.1:53` écoute mais les consultations non-cakes expirent (`upstream_timeout: 5s` à `AdGuardHome.yaml` expire même avant `12s` à partir du pont `doh-tor-bridge.js`).
   - solution: ponts **activés (`snowflake` ou `obfs4`)**avec `scripts\tor-bridges.ps1` et utiliser le profil**`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS (proxy institutionnel MITM) ou WPAD / PAC**:
   - `doh-tor-bridge.js` strictement valide avec le serveur TLS certificat DoH distant (`dns.quad9.net`, `cloudflare-dns.com`) par DoH un Fixed pics sur SOCKS5. Si le centre force un proxy HTTPS avec son propre certificat avant de quitter ou d'intercéder SSL sans pont Tor fonctionnel, la connexion TLS échoue.
   - En outre, `scripts/harden-network-protocols.ps1` définit `AutoDetect = 0` et `DisableWpad = 1`: si le centre nécessite une autodécouverte WPAD / PAC pour donner une sortie HTTP / HTTPS aux navigateurs, la navigation web sera bloquée même si le DNS a répondu.
4. **Utilisation du profil `privacy` (Unbound récursif `:5335`)**:
   - Le profil `privacy` efface les consultations directes DNS (`53/UDP`) de Unbound aux serveurs root / TLD / faisant autorité. Presque tous les réseaux publics et universitaires bloquent le trafic vers le port `53/UDP` qui ne va pas à leur propre serveur DNS interne, ce qui conduit à `SERVFAIL` total et retour au profil `tor`.
5. **`GoodbyeDPI` (`WinDivert64.sys`) interférence avec NAC 802.1X ou TSO strict**:
   - Si le centre utilise la surveillance d'accès réseau (*Nac*), les portails 802.1X ou *middlebox* sensible à la fragmentation `ClientHello` TLS / la manipulation TTL, `GoodbyeDPI` peut obtenir toutes les connexions HTTPS accrochées (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) même si DNS fonctionne.

### Scénario 2: Coupe Internet avec un VPN + forteresse DNS

Lors de l'activation d'un VPN  (université comme *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard* et ou commercial comme *Mullvad*, *PrononVPN*, *Tailscale*) au-dessus de **La Forteresse**peut entrer en contact avec sept mécanismes**à la fois** et couper l'intranet du centre et Internet:

1. Le détournement d'adaptateur virtuel VPN **par `failsafe-dns.ps1` et `fortress-analyzer.ps1`**:
   - `Get-TargetAdapters` (`failsafe-dns.ps1`) comme `Get-FortressAdapters` (`fortress-analyzer.ps1`) liste tous les adaptateurs (`Get-NetAdapter -IncludeHidden`) avec une IP et sans nom `*Loopback*`, ce que **inclut la carte virtuelle du VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Chaque `1–2 minutos` réécrit le DNS depuis l'interface virtuelle VPN en le renvoyant à `127.0.0.1` (et `::1`) et en réactive `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Rupture Split-DNS, Intranet universitaire et règles NRPT Windows**:
   - University VPN injecte habituellement un DNS privé interne (`10.x.x.x` / `172.16.x.x`) et **NRPT** (*Name Resolution Policy Table*) pour résoudre des domaines internes (`*.uni.local`, bibliothèques, campus) à travers le tunnel.
   - En forçant `127.0.0.1` dans l'adaptateur VPN, AdGuard envoie ces noms internes par Tor vers Quad9 / Cloudflare, retournant `NXDOMAIN`. Et si Windows essaie d'utiliser la table NRPT sur l'IP VPN DNS par UDP / TCP `:53`, la règle `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) les bloque tranquillement. De nombreux clients VPN d'entreprise détectent la gestion DNS et **fermer le tunnel ou bloquer l'ensemble du réseau pour la sécurité**.
3. **Conflit frontal avec *commercial Kill-Switch* / PAM VPN (Mull-Tunnel)**:
   - Les clients VPN avec protection *anti-DNS-leak* par pare-feu tout trafic vers `127.0.0.1:53` ou hors du tunnel tandis que les règles de la Forteresse (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloquent toute tentative d'utiliser le DNS du fournisseur VPN. Les deux piles ne passent pas les consultations DNS: perte totale de connectivité (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Fermé par la liste `HaGeZi filter_52`**:
   - La liste `config/AdGuardHome.template.yaml` **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** a été activée par défaut. Si VPN essaie de résoudre le domaine de son catwalk (`vpn.universidad.edu` ou serveurs commerciaux) via AdGuard Home, cette liste peut renvoyer `0.0.0.0` / `NXDOMAIN` et empêcher le tunnel de se connecter ou de se reconnecter.
5. **Reconstruire les circuits Tor sur VPN et timeouts (`5s` vs. `12s`)**:
   - Lorsque vous vous levez ou tombez, le VPN change la table de chemin par défaut de Windows. Les circuits actifs de `tor.exe` (`9050`) perdent leur chemin physique et doivent renégocier 3 *saute dans* depuis le tunnel VPN. Pendant ces 10-30 secondes - ou si le VPN a une latence élevée - le temps d'arrêt `5s` à AdGuard (`upstream_timeout: 5s`) réduit la demande avant la fin de `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`), inondant `SERVFAIL`.
6. **Double fragmentation par `GoodbyeDPI` + MTU réduite à partir du VPN**:
   - Les écoutes telles que WireGuard (`MTU ~1420`) ou OpenVPN / IPsec (`MTU 1280–1380`) réduisent la charge utile IP. Si `GoodbyeDPI` (`WinDivert`) fragmente l'en-tête TCP ou TTL sur un changement de trafic ou d'interface déjà encapsulé, les sessions HTTPS sont gelées après la solution DNS.
7. **Une gamme privée avec `VirtualAddrNetworkIPv4 10.192.0.0/10` de Tor**:
   - À `config/torrc.template`, Tor mapia `.onion` à `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Si le réseau universitaire ou le pool DHCP du VPN assignent des photos dans ce même segment, il y aura conflit de routage avec le trafic local / VPN.

### Diagnostic spécifique en milieu universitaire ou avec VPN

Exécutez ces commandes à **PowerShell en tant qu'administrateur de** pour voir exactement ce qui coupe le réseau:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Comment résoudre et opérer en toute sécurité à l'université / VPN

#### Option A: Vivre avec AdGuard + Tor (VPN University Split-DNS ou réseau avec censure)

1. Si le VPN ne se connecte pas, vérifiez le dossier de consultation (`http://127.0.0.1:3000`) et ajoutez à *Custom Rules* une exception prioritaire pour votre domaine VPN si `HaGeZi filter_52` le bloque:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. La plage de temps d'arrêt augmente en passant au profil `censorship` (`upstream_timeout: 10s`) et, si le campus bloque Tor directement, active les ponts `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Si les sites HTTPS sont accrochés avec un VPN activé ou eduroan tout en résolvant DNS, arrêter temporairement seulement `GoodbyeDPI` (le tunnel DNS sur Tor reste intact):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Si intranet ou VPN utilise la gamme `10.192.0.0/10`, `VirtualAddrNetworkIPv4` dans `%APPDATA%\tor\torrc` (ou `C:\AdGuardHome\tor\torrc`) un `172.16.0.0/12` et redémarre `tor`.

#### Option B: Temps propre (portails captifs, WPAD)

> **Important:** Il ne suffit pas d'exécuter `failsafe-dns.ps1 -Restore`, car les tâches `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) et `AdGuardHome_Fortress_Guard` (10 min) restaureraient automatiquement `127.0.0.1` et les règles du pare-feu après quelques minutes.

**1. Prêtez la forteresse pour authentifier le portail captif ou utiliser un VPN d'entreprise incompatible:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Réactiver toute la forteresse après l'achèvement (après avoir passé le portail captif ou débranché le VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catalogue supplémentaire de coupures potentielles de connexion Internet

Outre les scénarios universitaires et VPN, le tableau suivant couvre toutes les autres défaillances connues susceptibles de quitter complètement ou partiellement l'équipement sans accès à Internet:

| Motifs de la Cour | Symptômes typiques | Diagnostic de l'étendue | Résolution |
|---|---|---|---|
| **Hôtel / aéroport / train portail captif**| Wi-Fi dit « Connecté sans Internet » Le navigateur n'ouvre pas la page d'accès HTTPS ou les sites Web. | `failsafe-dns.ps1` voit `127.0.0.1:53` vivant et bloque UDP `:53` au DHCP du routeur. | Pour exécuter temporairement l'option**B (modèle propre)** de la section précédente pour authentifier le portail et le réactiver ultérieurement. |
| **Pold System Watch (NTP / CMOS / bi-boot)**| Presque**tous les domaines** échouent (`SERVFAIL`) et Tor ne termine pas le bootstrap même si le réseau physique a une sortie. | Vérifiez l'heure avec `Get-Date` et `w32tm /query /status`. Tor rejette le consensus hors fenêtre et DNSSEC (`enable_dnssec: true`) invalide les signatures `RRSIG` valides. | Synchronisez manuellement (Réglages `w32tm /resync /force` ou Windows) et réinitialisez `tor` et `AdGuardHome`. |
| Profil **`privacy` (Unbound `5335`) à ISP / routeur filtrage `:53` sortie** | Lorsque vous passez à `-Profile privacy`, toute navigation est perdue à la fois. à `tor` revenir. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` quitte le temps: Le réseau de raccourcis UDP / TCP `:53` directement depuis Unbound. | Retour au profil `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| Réseau **IPv6 seulement ou RDNSS `fec0:...` avec `aaaa_disabled: true`** | Les réseaux mobiles ou le campus double-stop n'attribuent qu'un IPv6 fonctionnel ou un autre serveur DHCPv6. | `Get-DnsClientServerAddress -AddressFamily IPv6` affiche les erreurs de chemin DNS ou IPv4 de l'opérateur à `Get-NetRoute`. | Dans les réseaux avec une pile IPv6 native et non opérationnelle, vérifiez `ClientUseIPv6` à `torrc` et `aaaa_disabled` à `AdGuardHome.yaml`, ou faites une pause avec l'option B. |
| **Interrupteur rapide WiFi ↔ Ethernet / USB Dock ou** Hibernation Awaking | Après avoir repris l'ordinateur portable ou saisi un adaptateur Ethernet USB-C (`Ethernet 2`), tout donne du temps pour 30-90 s ou ne résout pas. | `watchdog.ps1` ne synchronise que `bind_hosts` pour `Wi-Fi` et `Ethernet`.Les sessions TCP / TLS précédentes de Tor et `doh-tor-bridge.js` sont suspendues. | `Restart-Service tor -Force`, réinitialisez la tâche `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` et `brave://restart` / `chrome://restart`. |
| **Pont DoH / Tor `5336` arrêté ou saturé** | `AdGuardHome` répond à `:53` TCP mais chaque requête non caked renvoie `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` échoue ou `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` affiche des erreurs TLS / SOCKS5 consécutives. | Exécutez `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` ou réinitialisez manuellement `AdGuardHome_Fortress_DoHBridge`. |
| **Fermeture manuelle / crash de `AdGuardHome` avant d'exécuter Failsecure (2 min fenêtre)** | Navigation soudainement coupée après l'arrêt AdGuard à la main. | `Get-Service AdGuardHome` est `Stopped` alors que `AdGuard_Block_Outbound_DNS_UDP/TCP` reste à `Enabled=True`. | Démarrez `Start-Service AdGuardHome` ou lancez `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` immédiatement. |
| **Incompatibilité avec `GoodbyeDPI` avec EDR, antichèques ou IPS** | `Resolve-DnsName github.com -Server 127.0.0.1` fonctionne mais le navigateur échoue avec `ERR_CONNECTION_RESET` ou charge infinie. | En arrêtant le service `GoodbyeDPI` la page charge à la fois. | `Stop-Service GoodbyeDPI -Force` (si la coupe persiste avec la réinitialisation, le mode de réglage en service ou la maintenance DNS / Tor sans `WinDivert`). |
| **Faux bloc sélectif (`ERR_ADDRESS_INVALID` / HaGeZi / Listes Sentinelle AI)** | Un ou plusieurs sites légitimes concrets cessent d'ouvrir avec une chute partielle. | Dans `http://127.0.0.1:3000` (*Registre des consultations*) domaine a été bloqué (`0.0.0.0` par `blocked_services` ou règle `ai_dns_guard.js`). | Débloquer le service ou ajouter l'exception `@@||dominio^$important` et exécuter `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Garde d'entrée de Tor tombé ou étranglé par** | Tor est `Running` et `9050` écoute mais `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` est mauvais et mauvais. | `scripts\tor-bridges.ps1 -Check` signale une défaillance persistante de la sortie ou un bootstrap stagné. | Tourner le circuit ou activer `snowflake` / `obfs4` pont: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero Trust Check (vérifier qu'il n'y a rien de faux)

Si vous voulez vérifier empiriquement et indépendamment (au-delà de `test_fortress.ps1` et `verify_snort.ps1`) que le pare-feu bloque les fuites réelles à `8.8.8.8` / `853` que DNSSEC a rejeté `dnssec-failed.org` Que Tor change votre IP de sortie sans utiliser votre IPS, que `alert.ids` et que le Watchdog relance les services qui ont été perdus à moins de `40 s`, après les 8 tests de **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.fr.md)**.
