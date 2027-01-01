# Intégration native de Snort 2.9.x ids dans Windows 11 ("La Forteresse")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> Versions de référence : v2.2.10 et v2.2.9 avec AdGuard Home v1.0.2.

> **État:** Intégration contrôlée et opérationnelle en mode IDS passif sur Windows 11 Pro sans interférer avec AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) et GoodbyeDPI (`WinDivert64.sys`).

> **Dépôt et réédition dédiés au snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (libérer `v1.0.0`, paquet `snort-fortress-v1.0.0.zip`). Votre installateur `INSTALAR_SNORT.cmd` fonctionne de deux façons qui sont automatiquement détectables:
>
> - **Autonome (Snort seulement):** n'exige pas AdGuard Home, Tor et GoodbyeDPI. Notifications ntfy par HTTPS et 23 contrôles (`verify_snort.ps1 -Standalone`).
> - Joint **(avec la forteresse):** ntfy by Tor avec sauvegarde HTTPS directe, sauvegarde datchdog / collecteur `C:\AdGuardHome\backup-pre-snort` et contrôle de 28.
>
> Ce document décrit l'intégration dans la Forteresse Le dépôt de la Forteresse Snort contient le guide complet des deux façons.

---

> v2.2.9.

## 1. Visites et composants dépliés

| Composante | Version / Vérification de construction | Route / Service |
| :--- | :--- | :--- |
| Système d'exploitation  | Microsoft Windows 11 Pro `10.0.26300` (64 bits) | Hôte Windows |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64 bits) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Service `GoodbyeDPI` (`Running`, co-existe avec `npcap`) |
| **AdGuard Home** | Écoutez exclusivement `127.0.0.1:53` et `::1:53` (TCP / UDP) | Service `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Contrôle `9051` · DNSPort `5350` | Service `tor` (`Running`) |

---

## 2. Feuille de route, services et tâches prévues

### Fichiers dans le dépôt

- Installateur et intégrateur **Snort:** `scripts/setup-snort.ps1` (adaptateur LAN automatique, sous-réseau, IP locale, passerelle NPF et chemin) prend en charge `-DryRun` et `-Undo`.
- **Modèle de configuration:** `config/snort.conf.template` (génère `C:\Snort\etc\snort.conf`).
- **Règles locales versionnées :** `config/local.rules` et `extras/snort/local.rules` (même ensemble de **76 règles** en ASCII, SID `1000001`–`1000133`, avec les variables `$HOME_NET`, `$LOCAL_IP` et `$GATEWAY_IP` ; inclut `1000072` pour `/wpad.dat`, `1000113` pour DoQ et les 20 règles `v3.0.0` `1000114`–`1000133` contre le contournement DoH, le tunneling DNS, la fuite `.onion`, les C2 modernes, le mouvement latéral et les LOLBins).
- **Watcher pousse en toute sécurité (`ntfy`):** `scripts/snort-notify.ps1` (déployé à `C:\Snort\snort-notify.ps1`).
- **Rotation du log:** `scripts/snort-logrotate.ps1` (déployé à `C:\Snort\snort-logrotate.ps1`).
- **Surveillant de la forteresse:** `scripts/watchdog.ps1` (déployé à `C:\AdGuardHome\watchdog.ps1`).
- **Vérification en 1 clic:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Directeur du snort:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 options: état, alertes, règles, configuration, vérification, service, rotation, notifications, intégrité, rapport, tâches et aide).
- **complet Réversion:** `revert_snort.ps1`.

### Fichiers en production (`C:\Snort` et `C:\AdGuardHome`)

- **Snort binaire:** `C:\Snort\bin\snort.exe` (Le Winpchap x86 DLS inclus dans le paquet Snort a été déplacé vers `C:\Snort\bin\legacy-x86-winpcap-bak\` pour charger le DLS x64 de Npcap).
- **Configurer:** `C:\Snort\etc\snort.conf` (appuie-tête original à `C:\Snort\etc\snort.conf.orig`).
- **Règles locales:** `C:\Snort\rules\local.rules`.
- **Préprocesseurs:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` et `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log des alertes (source de vérité):** `C:\Snort\log\alert.ids`.
- **Fichier de rotation comprimé:** `C:\Snort\log\archive\alert-*.ids.zip`.
-  **Chiffrement DPAPI des ntfy:** `C:\Snort\etc\notify.env` (LAC limitée à `SYSTEM`, `Administradores` et `SERVICIO LOCAL` / `S-1-5-19`).
- **Log de l'observateur:** `C:\Snort\log\notify\snort-notify.log`.
- **Retraite et multiple:** `C:\AdGuardHome\backup-pre-snort\` et `C:\AdGuardHome\fortress.manifest.json`.

### Services et tâches prévus

- **Service Windows `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Tâche `Snort_Notify_Watcher`**: exécuter `C:\Snort\snort-notify.ps1` au démarrage avec des privilèges minimums `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, réinitialisation automatique avec dysfonctionnement, lecture avec `FileShare.ReadWrite | Delete`, duplication `20 s` Général `60 s` 6 expéditions à `15 s` avec regroupement d'événements).
- Essai **`Snort_LogRotate`**: exécuter `C:\Snort\snort-logrotate.ps1` quotidiennement à `03:30` et chaque `6 h` (broyé et compresser `alert.ids` car il dépasse `10 MB` ou avec `-Force`, conserve 14 fichiers `.zip` et purges `snort.log.*` > `24 h` captures).
- Essai **`AdGuardHome_Fortress_Watchdog`**: surveillance `SnortIDS`, processus `snort.exe`, existence / croissance `C:\Snort\log\alert.ids` et processus `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Déploiement dans une nouvelle équipe

1. Installez **Npcap** (avec *Loopback Support* activé sans `WinDivert`) et **Snort 2.9.x Win64** à `C:\Snort` (vous pouvez passer les installateurs locaux par paramètre s'ils sont actuellement absents).
2. Il est administrateur:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Vérifiez tout en double-cliquez sur **`COMPROBAR_SNORT.cmd`** (ou exécutez `verify_snort.ps1`).

---

## 4. Interfaces NPF et contraintes sur Windows 11

Liste importante de `snort -W` (exige `C:\Windows\System32\Npcap` et `C:\Snort\bin` au système `PATH`):

| Rôle | Interface typique | Voie NPF | Utilisation |
| :---: | :--- | :--- | :--- |
| **principal**| Adaptateur physique actif (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | Service**`SnortIDS`**: Sous-réseau `<SUBRED_LAN>`, trafic externalisé, fuites DNS / DoT, découverte de réseau local |
| **Optionnel**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Sous demande**: Trafic `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, essais locaux contre `<IP_LOCAL>`) |

### Notes techniques et contraintes documentées

1. **DLL 32 bits chez l'installateur officiel Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` et `lib\` 64 bits mais comprend `wpcap.dll`, `Packet.dll`, `WanPacket.dll` et `npptools.dll` à 32 bits à l'intérieur de `C:\Snort\bin\`. Pour les remettre à `legacy-x86-winpcap-bak\` et les mettre avant `C:\Windows\System32\Npcap` en `PATH` et `AppEnvironmentExtra`, Snort charge les vraies dls x64 de Npcap (`1.89`) inchangé `WinDivert`.
2. Déchargement des commandes de **à NIC Windows:** Dans `snort.conf.template` figure `config checksum_mode: none` de sorte que les paquets sortants capturés par Npcap avant le téléchargement du somme de contrôle par matériel ne sont pas exclus par Snort.
3. **Loopback Traffic (`127.0.0.1`) et connexions automatiques à `<IP_LOCAL>`:** Sur Windows, les connexions de son propre hôte à `127.0.0.1` ou son propre IP circulent à travers `\Device\NPF_Loopback` et ne passent pas par NIC physique. L'adaptateur physique est prioritaire en service continu pour éviter le bruit constant de `decoy_dns.js` / `doh-tor-bridge.js` et pour éviter le confinement de `alert.ids`. Pour inspecter le loopback à la fois:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. Mode Promoscuo au WiFi (802.11 Mode géré):avec Npcap sur Wi-Fi (`Dot11Support=0`), Snort capture le trafic réel de tiers àmulticast / Roadcast / cape 2du LAN (vérifié avec les modèles) mDNS IPv4 / IPv6 d'autres équipements de réseau local à `224.0.0.251:5353` / `ff02::fb:5353`). Au Wi-Fi en mode infrastructure sans moniteur de mode ou câble Ethernet, firmware 802.11 jeter unicast destiné exclusivement à d'autres MAC LAN.
5. **Interaction avec les pare-feu Windows (PAM) et AdGuard Home:**
   - Les règles du `AdGuard_Block_Outbound_DNS_UDP/TCP` bloquent les consultations du PAM sur le DNS avant d'atteindre le pilote du Npcap LWF. Snort agit comme un deuxième détecteur si le pare-feu a été désactivé ou échappé.
   - AdGuard Home bloque les domaines établis en retournant `0.0.0.0` à DNS (`127.0.0.1:53`); Si un client essaie IP-directement HTTP / HTTPS avec la surveillance `Host` ou SNI, Snort le détecte même avec `GoodbyeDPI` actif.


6. **Multicast local à `HOME_NET` (2.2.7):** `HOME_NET` comprend `224.0.0.0/4` ainsi que le LAN et `127.0.0.1/32`. Ainsi, les SSDP/UPnP et mDNS du LAN ne coïncident pas avec `!$HOME_NET` et cessent de marquer les alertes "à Internet" (règle `1000100`). Le trafic multicast suspect reste couvert par des règles spécifiques.

---

## 5. Résumé des règles dans `config/local.rules` (76 règles)

| SID | Protocole/flux | Description / message |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` et TLS SNI `443` (`1000006` - `1000009`) | Accès aux domaines `facebook` (HTTP / SNI / DNS) et de surveillance (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) et ping extérieur |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, charge utile `Nmap`) et balayage du réseau local |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (seulement pour la machine protégée) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) et `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) à l'extérieur de Tor et une tentative extérieure dans les ports internes Forteresse (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Force gist SSH (`22`) et RDP (`3389`) avec 6 SYN / 60 s, balayage du port commun (8 / 5 s), balayage SYN (25 / 10 s) et inondation ICMP (20 / 5 s) avec `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` et `$HOME_NET ->!$HOME_NET` | Accès à distance depuis l'extérieur du LAN (`21,22,23,445,3389`) et Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) et VNC (`5900`) vers Internet |
| `1000100`–`1000103` | UDP `1900`, porte arrière TCP, ICMP | SSDP / UPnP vers Internet (à l'exclusion de la multidiffusion locale), les connexions aux ports backdoor / C2 (`1337,4444,4445,6667,31337`), l'entrée Internet vers ces ports et l'exfiltration ICMP (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | Agents utilisateurs `curl`, `wget`, PowerShell, `python-requests` et `Go-http-client` `.exe`, `.ps1` et `.bat` téléchargements par HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Fuite potentielle DNS-over-QUIC (`853/UDP`) hors Tor |
| `1000114`–`1000117` | TCP/UDP `443` vers IP DoH et SNI TLS | Fuite DoH directe TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) et par SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Requête DNS UDP surdimensionnée (`dsize:>200`, tunneling), rafale DNS TCP externe (10/30 s) et fuite potentielle `.onion` hors Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Connexions sortantes/entrantes vers des ports C2 courants (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) et canal C2 IRC (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Externe | Mouvement latéral WinRM (`5985/5986`), WMI/RPC (`135`), balayage/force brute SMB (`445`, 6/30 s) et accès externe à Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | LOLBins HTTP (`CertUtil`, `Microsoft BITS`, stagers `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), téléchargements `.dll`/`.msi` par HTTP et rafale NTP (`15/60 s`) |

---

## 6. Résultats de validation

| # | Essai obligatoire | Résultat | Preuves |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` et `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfaces NPF listées (adaptateur physique + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Règle ICMP (`ping` à la porte) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` enregistré avec `C:\Snort\log\alert.ids` |
| 3b | Règles Nmap (SYN, FIN, XMAS, NULL, charge utile) et SSH `:22` | **PASS** | `SID 1000020`, `1000030` tiré par prise TCP à `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` tiré sur l'adaptateur physique (`alert.ids`) en utilisant L2 avec `wpcap.dll` |
| 3c | Règle RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` tiré par socket TCP vers `$LOCAL_IP:3389` capturé à `\Device\NPF_Loopback` (les connexions à l'hôte lui-même ne traversent pas la NIC physique) |
| 3d | Domaines de surveillance (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` a tiré en utilisant HTTP TCP `:80` et `SID 1000002` (DNS UDP `:53`) à Loopback |
| 3e | Fuga DNS (`:53`) et DoT (`:853`) | **PASS** | Pare-feu Le PAM bloque la prise UDP `:53` avant d'atteindre l'adaptateur physique. `SID 1000050`, `1000051` et `1000080` vérifiés à `alert.ids` en utilisant `wpcap.dll` |
| 3f | Découverte locale et WPAD | **PASS** | `SID 1000060` (passif de mDNS), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` en `http_header`) et `SID 1000072` (WPAD `/wpad.dat` en `http_uri`) enregistrés auprès de `alert.ids` |
| 4 | Mode promiscuité / trafic autre que LAN | **PASS (limite 802.11)** | Puits multicasts mDNS IPv4 / IPv6 de tiers pris passivement Unicast 802.11 parmi des tiers limités par le firmware autoFi sans mode Monitor |
| 5 | `C:\Snort\log\alert.ids` et rotation | **PASS** | `alert.ids` activé et croissant pendant les essais `snort-logrotate.ps1` (`ExitCode: 0`) et vérifié fichier compressé `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | Service Windows persistant et Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`) après `Stop-Service SnortIDS -Force`, `watchdog.ps1` l'a récupéré à**4 s** et a enregistré `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (fichiers `49`) |
| 7 | Notifications de poussée sécurisées (`ntfy`) | **PASS** | Test manuel (`snort-notify.ps1 -Test`) et alertes réelles fournies par `tor-socks5` (avec sauvegarde HTTPS directe) Fermes limitées à 6 expéditions / `15 s` et `20 s` / `60 s` par SID; Photos internes reclassées (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coexistence avec la forteresse et la latence | **PASS**| `test_fortress.ps1`**28 / 28 OK**et `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS local `40 ms` (sans cache) / `1 ms` (cache) Tor `223 ms` sortie |

> **Note de répétition:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) limite chaque SID par origine de 60 à 300 g. Si `verify_snort.ps1` est à nouveau lancé dans cette fenêtre, certains SID ne sont pas enregistrés et la vérification affiche AVSO. Attendez 5 minutes ou réinitialisez `SnortIDS` pour un passage clair.

---

## 7. ntfy Gestion de la voie protégée et rotation thématique

Le sujet randomisé haute entropie (`fortress-snort-<32 hex>`) est crypté avec **DPAPI (`LocalMachine`)** à `C:\Snort\etc\notify.env` et n'est jamais écrit en login ou en code source.

- **Vérifiez l'URL d'abonnement** actuelle (uniquement Administrateur, pour ajouter le canal à l'application mobile `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Rotation du sujet cryptiquement** (génère une nouvelle configuration de 128 bits `notify.env` et redémarre l'observateur):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Envoyer l'essai manuel:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Directeur du snort (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

programme console avec menu pour utiliser Snort sans rappeler les commandes. Le lanceur `GESTOR_SNORT.cmd` commande l'élévation (UAC) et ouvre `snort-manager.ps1`. Il prend également en charge le mode d'automatisation directe:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Option | Fonction | Détail |
| :---: | :--- | :--- |
| 1 | Généralités | Services, processus `snort.exe` (pID, uptime, CPU, mémoire), `alert.ids`, alertes 24 heures, tâches, chien de garde, notifications, rotation et configuration |
| 2 | Alertes | SID (top 15) et dernières alertes N avec heure, SID, protocole et origine Filtre de destination → `-Sid` et `-Lineas` |
| 3 | Règles et filtres | Les 76 règles (SID, révision, protocole, message), les filtres `event_filter` dans `threshold.conf` et la recherche d'une règle par SID |
| 4 | Configuration | Variables réseau, `checksum_mode`, `logdir`, `detection`, comprend, 17 préprocesseurs, services et fichiers clés |
| 5 | Vérification | Exécuter `verify_snort.ps1` (complète, sans ntfy, sans Loopback ou avec `-TestRecovery`) |
| 6 | Services | Voir statut, démarrage, arrêt ou réinitialisation `SnortIDS` |
| 7 | Rotation | Statut `alert.ids`, archives `log\archive` et captures `snort.log.*` lance `snort-logrotate.ps1 -Force` |
| 8 | Notifications | Statut de l'observateur, dernières lignes d'inscription, test de poussée, voir sujet ou sujet tournant |
| 9 | Intégrité | `integrity-check.ps1 -Verify` et/ou `test_fortress.ps1` |
| 10 | Rapport annuel | Genera `C:\Snort\log\informe-snort-<fecha>.txt` avec statut, alertes, règles, filtres, configuration, tâches et notifications |
| 11 | Tâches | `Snort_*` et `AdGuardHome_Fortress_*` avec état, performance finale, résultat et prochaine performance |
| 12 | Aide | Guide détaillé des options, fichiers, règles, filtres et résolution de problèmes |

> Le gestionnaire lit seulement le statut et les alertes dans les options d'information. Options 5-10 exécuter les actions réelles (vérifier, service, rotation, pousser ntfy, intégrité et rapport). Si vous répétez la vérification dans les 5 minutes, `event_filter` peut donner AVIDOS.

---

## 9. Réversion complète

Pour désinstaller l'intégration de Snort proprement (services, tâches, processus de veille, entrées `PATH` ajoutées, dossier `C:\Snort` et restaurer `watchdog.ps1` + `fortress.manifest.json`) sans toucher `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` et `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Mise à jour v2.2.1

- `scripts/snort-notify.ps1` est fermé avec `SNORT_NTFY_VIA_TOR=1` (sans chute directe mais `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) avec retard de Tor, SOCKS rotatif et backoff de 60 s.
- Connexion `scripts/snort-logrotate.ps1` purga NSSM (conserve 10) et `snort-notify.log` `scripts/snort-health.ps1` et `scripts/watchdog.ps1` brisés partagent le mutex `Global\FortressSnortService`.
- les normes `1000103` (`dsize:>512`) et `1000110` - `1000112` (`pcre` attachées à l'extension réelle) validées avec `snort -T`; `extras/snort/*.ps1` sont des enveloppes `scripts/` `verify_snort.ps1` et `snort-manager.ps1` correspondent `jpscalero/snort-fortress` v1.1.1.0.

## Mise à jour v2.2.10

- **`snort-notify.ps1`**: ACL du fichier temporaire `.curlcfg` avec des ASI valides (`S-1-5-18`, `S-1-5-32-544` et `S-1-5-19`) Il est créé vide et purifié avec `icacls` vérifié par `$LASTEXITCODE` et seulement alors sont URL / jeton écrit. Le fichier est supprimé de `finally`.
- **`VER_SNORT.exe`**: La visière WINforms de `jpscalero/snort-fortress` v1.1.0 (sans Authenticode et avec `FileVersion 0.0.0.0`) n'est pas déployée conjointement dans `C:\Snort`. Retraite et rétention avec dossier externe. Utilisez `COMPROBAR_SNORT.cmd` ou `GESTOR_SNORT.cmd` Si vous souhaitez obtenir le Visor, obtenez-le de la version `snort-fortress`.
- **Alertes légitimes**: `1000060` (mDNS Irev4 / Irev6 de voisins comme `.93`, `.108`, `.115` ou `fe80::...` local), `1000061` / `1000062` / `1000070` pendant `verify_snort.ps1` (sondes d'essai de `.247`) et `1000105` (Utilisateur-Agent) `curl` dans les tests) sont des détections attendues et des non-fonctions de l'IRS. L'hôte n'émet pas LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` en activité et `Dnscache\Parameters\EnableMDNS=0`.
- **Parité**: `.gitattributes` fixe `*.ps1`, `*.cmd` et `*.rules` dans CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` et `rules\local.rules` ont SHA-256 identique au dépôt.

## Mise à jour v3.0.0 — 76 Règles, Corrélation XDR et Feuille de Route Snort 3 / Suricata

- **+20 nouvelles règles (`SID 1000114`–`1000133`) validées avec `snort -T` :** détection passive du contournement DoH TCP/UDP `443` et SNI, du tunneling DNS UDP/TCP, de la fuite `.onion`, des ports C2 modernes (Cobalt Strike/Sliver/IRC), du mouvement latéral WinRM/WMI/SMB/Kerberos, des LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) et des rafales NTP, avec filtres `event_filter` dédiés dans `extras/snort/threshold.append`.
- **Intégration avec Fortress XDR v4.5.2 :** `fortress-xdr/src/xdr_snort.py` ingère `C:\Snort\log\alert.ids` en temps réel et corrèle les alertes NIDS avec les événements Sysmon, JA4 et DNS dans le graphe de Kill Chains.
- **Purge des ACE résiduelles dans l'ACL par portées :** `Set-FortressPathAcl` dans `scripts/fortress-health.ps1` supprime également tout SID explicite résiduel (`S-1-5-21-...`) avant d'exécuter `Assert-FortressSnortAcl`.
- **Évolution documentée (Issues `#20`–`#24`) :** batterie PCAP hors ligne en CI, pipeline bidirectionnel Snort ↔ XDR ↔ AdGuard, outil de mise à jour communautaire via Tor, coexistence **Snort 3 Win64 Npcap** et **Suricata 7/8 (Linux/Passerelle) avec JA4 natif + EVE JSON**.
