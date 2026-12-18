# Dépannage

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Pas d'Internet après l'installation

1. Vérifiez qu'AdGuard répond :

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Exécutez le mécanisme de secours (failsafe) avec traçage :

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Si le journal indique `EMERGENCY MODE`, le DNS est déjà basculé sur `1.1.1.1` et les
   règles anti-fuite sont désactivées : vous avez retrouvé votre connexion réseau. Vérifiez pourquoi AdGuard ne
   démarre pas (`AdGuardHome.log`).

## « Port 53 in use » ou AdGuard ne démarre pas

`SharedAccess` (ICS) accapare le port. L'installateur le neutralise ; si quelque chose
le réactive (une mise à jour, le point d'accès mobile), exécutez de nouveau :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Avertissement : avec `SharedAccess` désactivé, le **point d'accès mobile Windows ne
fonctionne pas**. Le partage de connexion USB fonctionne.

## Le DNS fonctionne, mais pas les domaines `.onion`

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

S'il n'y a aucun point de terminaison, le fichier `torrc` ne contient pas `DNSPort`. Copiez
`config/torrc.template` et redémarrez Tor.

## Tor se connecte, mais la latence est très élevée

C'est attendu : chaque requête à froid traverse trois sauts. Vérifiez que le cache
d'AdGuard est actif et que `MaxCircuitDirtiness` n'est pas trop bas (1800 s est la
valeur recommandée). Si le FAI bride Tor, activez les ponts (bridges) dans `torrc`.

## La sentinelle ne démarre pas ou redémarre en boucle

Le watchdog ne la relance plus lorsque des identifiants sont manquants. Vérifiez :

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Causes typiques :

| Symptôme dans le journal | Cause | Solution |
|---|---|---|
| `missing ADGUARD_PASSWORD` | `.env` absent ou vide | Créez `config/.env` à partir de `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Clé manquante | Définissez la clé ou `AI_MODE=off` |
| `No launcher` dans `watchdog.log` | Les fichiers `.cmd` n'ont pas été copiés | Relancez l'installateur |

## Nombreux processus `wscript.exe` accumulés

C'était le bogue de la version 1.0.0 : le watchdog lançait un nouveau lanceur toutes les 30 s sans
vérifier s'il y en avait déjà un en cours d'exécution. La version 2.0.0 l'évite grâce à la détection
des lanceurs en cours et à un délai de refroidissement de 5 minutes. Pour nettoyer les processus restants :

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome ou Edge ignorent le filtrage

Ils disposent de leur propre DoH. Appliquez la stratégie et vérifiez dans `chrome://policy` :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## La suite affiche WARNING sur le test du leurre (decoy)

Si le leurre a été lancé par SYSTEM, sa ligne de commande n'est pas lisible sans
élévation de privilèges. Il s'agit d'un **avertissement**, pas d'un véritable échec : exécutez la suite en tant
qu'administrateur.

## Je veux tout annuler

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Cela conserve la configuration, les journaux et les sauvegardes, sauf si vous ajoutez `-RemoveData`.

## Le watchdog ne met pas à jour le battement de cœur (test 13)

Si `watchdog.heartbeat` date de plusieurs heures ou jours, vérifiez la tâche et son identité :

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard exécute un `permcheck` qui peut retirer SYSTEM de l'ACL du répertoire. C'est
pourquoi le watchdog doit s'exécuter avec le compte utilisateur administrateur en S4U :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Si le fichier ne peut pas être lu/écrit, réparez son ACL depuis une console élevée :

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

N'enregistrez plus le watchdog en tant que SYSTEM : l'ACL pourrait le retirer au prochain
démarrage d'AdGuard.

## Le Wi-Fi ou l'IPv6 utilisent encore le routeur

Si une interface conserve `192.168.0.1` ou un DNS IPv6 `fec0:...`, le problème ne vient pas
d'AdGuard mais de la configuration de la carte réseau. Vérifiez chaque interface, y compris
les interfaces virtuelles et déconnectées :

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Dans une console **élevée**, réappliquez le failsafe :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

L'état correct est `127.0.0.1` pour IPv4 sur chaque interface non-loopback disposant d'une
adresse IP. Si la pile IPv6 est activée, ajoutez `::1` et la vérification 17 effectue une véritable
requête IPv6. Si elle est désactivée par stratégie (`DisabledComponents=255`), il n'y a aucune
adresse IPv6 à configurer et la suite accepte IPv4 comme état complet.
Détail : [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.fr.md).

## Le DNS revient tout seul à 127.0.0.1

C'est le comportement attendu du mécanisme de secours `AdGuardHome_DNS_Failsafe` : si
AdGuard répond, il adopte `127.0.0.1` afin que le système ne se retrouve jamais sans DNS.
Ce n'est ni une fuite ni un échec du test 17.

Les règles `AdGuard_Block_Outbound_DNS_UDP` et `AdGuard_Block_Outbound_DNS_TCP`
bloquent le port 53 pour **n'importe quel** programme (`Program=Any`), y compris le routeur. C'est
pourquoi le DHCP (`192.168.0.1`) ne résout pas ; le seul état fonctionnel est
`127.0.0.1`. Vérifiez avec :

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Le script `test-dhcp-mode.ps1` est un outil de diagnostic : il désactive temporairement les règles DNS
53, mesure le DHCP puis **restaure uniquement** `127.0.0.1`, les règles et les
tâches. Ne l'utilisez pas comme configuration permanente. Pour définir le DNS délibérément, utilisez :

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

Sur ce réseau, le routeur rejette le DNS même avec les règles désactivées, donc le DHCP ne
résout pas. N'ouvrez pas le port 53 en espérant corriger cela.

## NetBIOS est toujours à 1/2 après le durcissement

Le registre est déjà à `NetbiosOptions=2`, mais la carte peut conserver l'état
précédent jusqu'au redémarrage. Exécutez `harden-network-protocols.ps1` et redémarrez
Windows ; il n'est pas nécessaire de relancer le durcissement.

## Accès refusé à fortress.manifest.json (test 21)

Le manifeste ne contient aucun secret et doit être lisible sans élévation. Dans une
console élevée :

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Régénérez le manifeste après avoir modifié des scripts ; sinon le test 21 échouera également
avec un hachage obsolète.

## Tor bloqué : ponts (`tor-bridges.ps1`)

Si l'amorçage (bootstrap) de Tor se bloque ou si les sondes de sortie échouent de façon persistante :

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Les alertes n'arrivent pas (`fortress-alerts.ps1`)

1. Vérifiez l'état actuel (les jetons restent masqués) :

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Confirmez que `ALERTS_ENABLED=1` est défini dans `config\.env`.
3. `NTFY_URL` n'accepte que `https://` ou `http://127.0.0.1` / `http://localhost`
   (les URL HTTP externes en clair sont rejetées afin que les métadonnées de l'hôte ne soient jamais envoyées en
   clair).
4. Si une alerte a été ignorée comme `rate-limited`, elle se trouve encore dans l'intervalle
   `ALERT_MIN_INTERVAL` (par défaut 300 s par code).

## La rotation a été annulée (`rotate-upstream.ps1`)

Si `rotate-upstream.ps1` annule le changement (`rolledBack=true` dans
`data\upstream-rotation.state.json`), la sauvegarde `.bak-rotation-*` a été restaurée
automatiquement parce que `--check-config`, un invariant YAML ou la sonde `127.0.0.1:53` après bascule
a échoué. Inspectez les candidats et effectuez un test à blanc sans écrire :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Un site web légitime affiche `ERR_ADDRESS_INVALID` (par ex. `netflix.com`)

Snort fonctionne en mode IDS passif et ne bloque **pas** le trafic. Si le navigateur affiche `ERR_ADDRESS_INVALID`, AdGuard Home renvoie `0.0.0.0` parce que ce service est activé sous `filtering.blocked_services.ids` ou correspond à une règle de blocage dans `C:\AdGuardHome\AdGuardHome.yaml`.

1. Inspectez la raison du blocage dans l'interface web (`http://127.0.0.1:3000` -> *Filtres -> Services bloqués* ou *Journal des requêtes*).
2. Débloquez le service si nécessaire, videz le cache DNS de Windows (`Clear-DnsClientCache`) et forcez le rechargement (`Ctrl+F5`).

## `snort.exe -V` ou `SnortIDS` échoue à cause des DLL 32 bits ou de `Npcap`

L'installateur officiel Snort 2.9.20 Win64 installe des DLL WinPcap 32 bits (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) dans `C:\Snort\bin\`. Exécutez `scripts\setup-snort.ps1` (ou déplacez-les vers `C:\Snort\bin\legacy-x86-winpcap-bak\` et ajoutez `C:\Windows\System32\Npcap` au début du `PATH` système) sans toucher à `WinDivert`.

Pour vérifier l'ensemble de la pile IDS + Fortress en 1 clic, double-cliquez sur `COMPROBAR_SNORT.cmd` (ou exécutez `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Utilisation de The Fortress dans les universités, les entreprises et avec un VPN

La connexion d'un hôte **The Fortress** sur un réseau institutionnel (campus universitaire, *eduroam*, hôpital, bureau d'entreprise) ou sa combinaison avec un **VPN** (institutionnel ou commercial) crée des interactions spécifiques entre les règles locales de la Windows Filtering Platform (WFP), les tunnels Tor/`WinDivert` et les cartes réseau virtuelles. Voici l'analyse exacte couche par couche lorsque l'accès à Internet tombe dans ces environnements.

```mermaid
flowchart TD
    Net["🏫 Réseau universitaire / d'entreprise ou VPN"] --> Gate{"Portail captif ou blocage de Tor / du port 53 ?"}
    Gate -->|"Portail captif / Pas d'Internet avant connexion"| Fail1["⚠️ Failsafe voit 127.0.0.1:53 TCP actif<br/>Ne déclenche PAS EMERGENCY ; le pare-feu bloque le :53 DHCP"]
    Gate -->|"Pare-feu NGFW bloque Tor ou UDP :53"| Fail2["⚠️ Tor 9050 ou Unbound 5335 bloqué<br/>Le pont 5336 renvoie SERVFAIL"]
    Gate -->|"VPN Split-DNS ou Kill-Switch actif"| Fail3["⚠️ failsafe/analyzer forcent 127.0.0.1 sur l'interface VPN<br/>Le blocage :53/NRPT casse l'intranet ou le Kill-Switch"]
    Gate -->|"Filtre HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 bloque l'hôte VPN ou WinDivert<br/>fragmente les paquets VPN à faible MTU"]
```

### Scénario 1 : Coupure Internet dans une université / institution avec Fortress DNS seul

Même lorsqu'**aucun VPN** n'est encore actif, l'accès à Internet peut tomber sur un Wi-Fi de campus ou une prise filaire pour cinq raisons techniques précises :

1. **Interblocage en boucle fermée par portail captif (`Test-AdGuard53`)** :
   - `scripts/failsafe-dns.ps1` vérifie la santé d'AdGuard via une vérification de socket TCP vers `127.0.0.1:53` (`Test-AdGuard53`), et non en résolvant des domaines externes (précisément pour éviter les faux positifs lorsqu'un seul résolveur amont ralentit).
   - Comme `AdGuardHome.exe` reste actif localement, le failsafe **n'entre PAS en `EMERGENCY MODE`** : il conserve `127.0.0.1` sur la carte Wi-Fi et maintient `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) activées.
   - La passerelle du campus intercepte ou exige son DNS DHCP interne (`10.x.x.x` / `172.16.x.x`) pour résoudre le portail de connexion avant d'autoriser le trafic sortant. Pendant ce temps, Tor (`9050`) ne peut pas s'amorcer -> `doh-tor-bridge.js` (`5336`) renvoie `SERVFAIL`, et Windows ne peut pas résoudre le portail en UDP `:53` en clair parce que le pare-feu le bloque.
2. **Pare-feu du campus bloquant les nœuds Tor directs ou les IP DoH publiques** :
   - Les pare-feu NGFW/IPS institutionnels bloquent souvent les ports annuaire/OR de Tor (`9001`, `9030`, empreintes TLS de Tor) ainsi que les adresses IP DoH connues.
   - Symptôme : Windows indique un accès limité ou *Pas d'Internet* ; `127.0.0.1:53` répond localement, mais les requêtes non mises en cache expirent (`upstream_timeout: 5s` dans `AdGuardHome.yaml` expire avant même le délai d'attente de `12s` de `doh-tor-bridge.js`).
   - Solution : activez les **ponts Tor (`snowflake` ou `obfs4`)** via `scripts\tor-bridges.ps1` et passez au profil **`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS institutionnelle (proxy MITM) ou proxy WPAD/PAC obligatoire** :
   - `doh-tor-bridge.js` valide strictement le certificat TLS pour `dns.quad9.net` / `cloudflare-dns.com` sur des IP fixes via SOCKS5. Si le campus impose un proxy MITM HTTPS avant tout accès externe, la validation TLS stricte échoue par sécurité, à moins que les ponts Tor ne contournent le proxy.
   - De plus, `scripts/harden-network-protocols.ps1` définit `AutoDetect = 0` et `DisableWpad = 1` : si l'institution exige la découverte automatique WPAD/PAC pour l'accès web, les navigateurs se bloqueront même lorsque le DNS fonctionne.
4. **Utilisation du profil `privacy` (Unbound récursif `:5335`)** :
   - `privacy` envoie des requêtes directes en clair `53/UDP` depuis Unbound vers les serveurs racines/TLD/faisant autorité. La quasi-totalité des réseaux de campus et publics bloquent le trafic sortant direct `53/UDP` en dehors de leurs propres résolveurs DNS DHCP, provoquant un `SERVFAIL` total immédiat jusqu'au retour sur `tor`.
5. **Conflit de `GoodbyeDPI` (`WinDivert64.sys`) avec le NAC 802.1X ou des équipements intermédiaires stricts** :
   - Les réseaux utilisant des agents NAC ou des boîtiers DPI qui rejettent le découpage TCP `ClientHello` / les astuces de TTL peuvent abandonner silencieusement les connexions HTTPS (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) juste après le succès de la résolution DNS.

### Scénario 2 : Coupure Internet lors de la combinaison d'un VPN + The Fortress DNS

L'activation d'un **VPN** (institutionnel tel que *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard* ; ou commercial tel que *Mullvad*, *ProtonVPN*, *Tailscale*) par-dessus **The Fortress** peut déclencher **sept mécanismes de défaillance concurrents** qui coupent à la fois l'intranet du campus et l'Internet public :

1. **Carte VPN virtuelle réécrite vers `127.0.0.1` par `failsafe-dns.ps1` et `fortress-analyzer.ps1`** :
   - `Get-TargetAdapters` (`failsafe-dns.ps1`) comme `Get-FortressAdapters` (`fortress-analyzer.ps1`) sélectionnent toutes les cartes (`Get-NetAdapter -IncludeHidden`) qui portent une IP et ne sont pas nommées `*Loopback*` — ce qui **capture chaque carte réseau VPN virtuelle** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Toutes les `1–2 minutes`, ils réécrivent le DNS de la carte VPN vers `127.0.0.1` (`::1`) et réactivent `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Rupture du Split-DNS, de l'intranet du campus et de la table Windows NRPT** :
   - Les VPN universitaires/d'entreprise poussent des serveurs DNS privés (`10.x.x.x` / `172.16.x.x`) et des règles Windows **NRPT** (*Name Resolution Policy Table*) pour les suffixes internes (`*.uni.local`, portails de campus).
   - Une fois la carte VPN forcée sur `127.0.0.1`, AdGuard transmet ces noms d'hôtes internes via Tor vers Quad9/Cloudflare (`NXDOMAIN`). Si Windows les achemine via NRPT directement vers le DNS `53/UDP/TCP` du VPN, `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) les bloque silencieusement. De nombreux clients VPN détectent l'échec DNS ou l'altération de stratégie et **ferment le tunnel ou bloquent tout le trafic**.
3. **Collision directe avec les Kill-Switches / règles WFP des VPN commerciaux Full-Tunnel** :
   - Les règles anti-fuite des VPN commerciaux bloquent souvent le DNS loopback local `127.0.0.1:53` ou les paquets hors tunnel, tandis que les règles WFP de Fortress (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloquent les serveurs DNS du fournisseur VPN. Les deux pare-feu bloquent mutuellement leurs requêtes DNS (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Point de terminaison VPN bloqué par `HaGeZi filter_52`** :
   - `config/AdGuardHome.template.yaml` active par défaut **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)**. Lorsqu'un client VPN résout le nom d'hôte de sa passerelle (`vpn.university.edu` ou des relais commerciaux) via AdGuard Home, cette liste peut renvoyer `0.0.0.0` / `NXDOMAIN` et empêcher le tunnel de se connecter ou de se reconnecter.
5. **Reconstruction des circuits Tor-sur-VPN et décalage de délai d'attente (`5s` contre `12s`)** :
   - L'activation ou la désactivation d'un VPN modifie la route par défaut de Windows pendant que `tor.exe` (`9050`) conserve des sockets liés à la liaison précédente -> Tor doit reconstruire des circuits à 3 sauts *à l'intérieur* du tunnel VPN (10–30 s). Le délai `upstream_timeout: 5s` d'AdGuard expire avant que `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) ne renvoie une réponse, inondant les requêtes de `SERVFAIL`.
6. **Double fragmentation (`GoodbyeDPI` + MTU VPN réduit)** :
   - WireGuard (`MTU ~1420`) et OpenVPN/IPsec (`MTU 1280–1380`) réduisent la taille des charges utiles. Combiner cela avec le découpage d'en-tête TCP / la modification de fenêtre de `WinDivert` provoque des blocages lors des négociations TLS (`ERR_CONNECTION_TIMED_OUT`).
7. **Collision de sous-réseau avec `VirtualAddrNetworkIPv4 10.192.0.0/10` de Tor** :
   - Dans `config/torrc.template`, Tor mappe les services `.onion` dans `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). Si le réseau du campus ou la plage d'adresses du VPN attribue des adresses dans cette plage, le routage entre en conflit avec le sous-réseau virtuel de Tor.

### Diagnostics dans les environnements universitaires ou VPN

Exécutez ces commandes dans **PowerShell avec élévation de privilèges (Administrateur)** :

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Procédures de fonctionnement sûr et de remédiation

#### Option A : Coexistence en gardant AdGuard + Tor actifs (VPN de campus Split-DNS ou Wi-Fi censuré)

1. Ajoutez votre passerelle VPN institutionnelle à la liste blanche dans les *Règles de filtrage personnalisées* d'AdGuard (`http://127.0.0.1:3000`) afin que `HaGeZi filter_52` ne la bloque jamais :
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. Passez au profil `censorship` (`upstream_timeout: 10s`) et activez les ponts `snowflake` si les relais Tor sont bloqués :
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Si les pages HTTPS restent figées sur le Wi-Fi du campus ou via VPN alors que le DNS fonctionne, mettez uniquement `GoodbyeDPI` en pause (le DNS sur Tor reste actif) :
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Si le LAN/VPN institutionnel utilise `10.192.0.0/10`, remplacez `VirtualAddrNetworkIPv4` dans `%APPDATA%\tor\torrc` (ou `C:\AdGuardHome\tor\torrc`) par `172.16.0.0/12` et redémarrez `tor`.

#### Option B : Pause temporaire propre (portails captifs, WPAD/PAC obligatoire ou VPN à Kill-Switch incompatible)

> **Important :** Exécuter `failsafe-dns.ps1 -Restore` seul ne suffit pas, car `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) et `AdGuardHome_Fortress_Guard` (10 min) rétabliront automatiquement `127.0.0.1` et les règles du pare-feu en quelques minutes.

**1. Mettre proprement The Fortress en pause pendant l'authentification ou l'utilisation d'un VPN incompatible :**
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

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Réarmer The Fortress une fois terminé (après connexion au portail captif ou déconnexion du VPN) :**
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
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catalogue étendu des causes de coupure Internet

Au-delà des environnements universitaires et VPN, la matrice ci-dessous couvre toutes les autres causes connues de perte totale ou partielle d'Internet sous Windows 11/10 avec cette pile :

| Cause de la coupure | Symptôme typique | Diagnostic exact | Résolution |
|---|---|---|---|
| **Portail captif (hôtel, aéroport, train, hôpital)** | Le Wi-Fi indique « Connecté, pas d'Internet » ; le portail de connexion ne s'ouvre jamais. | `failsafe-dns.ps1` voit TCP `127.0.0.1:53` ouvert et maintient `:53/UDP` bloqué vers le DHCP du routeur. | Utilisez l'**Option B (Pause temporaire propre)** ci-dessus pour vous connecter, puis réarmez. |
| **Dérive de l'horloge système (NTP bloqué / pile CMOS morte / dual-boot)** | Presque **tous** les domaines renvoient `SERVFAIL` et Tor refuse de s'amorcer malgré une liaison fonctionnelle. | Vérifiez `Get-Date` et `w32tm /query /status`. Tor rejette les horodatages de consensus décalés et DNSSEC (`enable_dnssec: true`) considère les signatures `RRSIG` valides comme expirées. | Forcez la synchronisation de l'horloge (`w32tm /resync /force` ou paramètres Date et heure de Windows) et redémarrez `tor` et `AdGuardHome`. |
| **Profil `privacy` (Unbound `5335`) bloqué par un filtre `:53` du FAI/public** | Internet coupe immédiatement après le passage à `-Profile privacy`, fonctionne sous `tor`. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` expire car le trafic sortant direct `53/UDP` est bloqué en amont. | Revenez à `tor` : `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Réseaux IPv6 uniquement ou RDNSS indésirable (`fec0:...`) face à `aaaa_disabled: true`** | Le partage de connexion mobile ou un campus IPv6 uniquement ne fournit qu'une connectivité IPv6 ou impose le DNS IPv6 du FAI. | `Get-DnsClientServerAddress -AddressFamily IPv6` affiche un DNS étranger ou la route par défaut IPv4 est absente dans `Get-NetRoute`. | Vérifiez `ClientUseIPv6` dans `torrc` et `aaaa_disabled` dans `AdGuardHome.yaml`, ou mettez temporairement en pause via l'Option B. |
| **Mise en veille/hibernation ou bascule Wi-Fi <-> station USB/partage de connexion (`Wi-Fi 2`, `Ethernet 2`)** | Après le réveil ou le changement d'interface réseau, les requêtes se figent pendant 30–90 s ou échouent en continu. | `watchdog.ps1` ne synchronise `bind_hosts` que pour les alias littéraux `Wi-Fi` et `Ethernet`, et des sockets TCP/HTTP2 périmés restent ouverts dans Tor et `doh-tor-bridge.js`. | `Restart-Service tor -Force`, redémarrez `AdGuardHome_Fortress_DoHBridge`, exécutez `Clear-DnsClientCache` et `brave://restart` / `chrome://restart`. |
| **Pont DoH/Tor `5336` arrêté ou saturé en file d'attente** | `AdGuardHome` répond sur `:53` TCP, mais tous les domaines non mis en cache renvoient `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` échoue ou `C:\AdGuardHome\doh-bridge.log` affiche des erreurs SOCKS5/TLS répétées. | Exécutez `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` ou redémarrez `AdGuardHome_Fortress_DoHBridge`. |
| **Arrêt manuel/inattendu d'`AdGuardHome` dans la fenêtre de 2 min du failsafe** | La navigation s'arrête juste après l'arrêt d'AdGuard jusqu'à l'exécution du prochain cycle de failsafe. | `Get-Service AdGuardHome` est `Stopped` alors que `AdGuard_Block_Outbound_DNS_UDP/TCP` restent activées. | Exécutez `Start-Service AdGuardHome` ou déclenchez `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **`GoodbyeDPI` incompatible avec un EDR, un anti-triche ou un DPI FAI strict** | `Resolve-DnsName github.com -Server 127.0.0.1` réussit, mais les navigateurs se bloquent (`ERR_CONNECTION_RESET`). | L'arrêt de `GoodbyeDPI` rétablit immédiatement le chargement des pages. | `Stop-Service GoodbyeDPI -Force` (conserve la protection DNS-sur-Tor complète active). |
| **Faux blocages sélectifs (`ERR_ADDRESS_INVALID` / HaGeZi / Sentinelle IA)** | Des services légitimes ou CDN spécifiques ne se chargent pas alors que d'autres fonctionnent. | Vérifiez le *Journal des requêtes* sur `http://127.0.0.1:3000` pour `0.0.0.0` (`blocked_services`) ou des règles de quarantaine dynamique provenant de `ai_dns_guard.js`. | Débloquez le service ou ajoutez `@@||domain^$important`, puis exécutez `Clear-DnsClientCache` et `Ctrl+F5`. |
| **Nœud d'entrée Tor mort ou bridage du FAI** | `tor` est `Running` sur `9050`, mais `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` échoue de façon répétée. | `scripts\tor-bridges.ps1 -Check` signale des échecs de sortie persistants. | Renouvelez les circuits (`SIGNAL NEWNYM`) ou activez `snowflake`/`obfs4` : `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Vérification Zero-Trust (prouver que rien n'est simulé)

Pour vérifier empiriquement et indépendamment (au-delà de `test_fortress.ps1` et `verify_snort.ps1`) que le pare-feu bloque les véritables fuites `8.8.8.8`/`853`, que DNSSEC rejette `dnssec-failed.org`, que Tor fait réellement transiter le trafic hors de votre FAI, qu'`alert.ids` grossit octet par octet sur de vraies trames, et que le Watchdog relance les services arrêtés en `< 40 s`, suivez les 8 tests dans **[VERIFICACION-CERO-CONFIANZA.en.md](VERIFICACION-CERO-CONFIANZA.fr.md)**.

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
