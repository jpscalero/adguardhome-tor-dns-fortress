# Intégration native de Snort 2.9.x IDS sur Windows 11 (« The Fortress »)

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Statut :** Intégration vérifiée et opérationnelle en mode IDS passif sous Windows 11 Pro, sans interférer avec AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) ni GoodbyeDPI (`WinDivert64.sys`).

---

## 1. Versions et composants déployés

| Composant | Version / Build vérifié | Chemin / Service |
| :--- | :--- | :--- |
| **Système d'exploitation** | Microsoft Windows 11 Pro `10.0.26300` (64 bits) | Hôte Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64 bits) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Service `GoodbyeDPI` (`Running`, coexiste avec `npcap`) |
| **AdGuard Home** | Écoute exclusivement sur `127.0.0.1:53` et `::1:53` (TCP/UDP) | Service `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | Service `tor` (`Running`) |

---

## 2. Cartographie des chemins, services et tâches planifiées

### Fichiers du dépôt

- **Installateur et intégrateur Snort :** `scripts/setup-snort.ps1` (détecte automatiquement l'adaptateur LAN actif, le sous-réseau, l'IP locale, la passerelle et le chemin NPF ; prend en charge `-DryRun` et `-Undo`).
- **Modèle de configuration :** `config/snort.conf.template` (génère `C:\Snort\etc\snort.conf`).
- **Règles locales versionnées :** `config/local.rules` (27 règles actives sur une ligne, SID `1000001`–`1000081`, utilisant les variables `$HOME_NET`, `$LOCAL_IP` et `$GATEWAY_IP`).
- **Observateur de notifications push sécurisées (`ntfy`) :** `scripts/snort-notify.ps1` (déployé vers `C:\Snort\snort-notify.ps1`).
- **Rotation des journaux :** `scripts/snort-logrotate.ps1` (déployé vers `C:\Snort\snort-logrotate.ps1`).
- **Chien de garde The Fortress :** `scripts/watchdog.ps1` (déployé vers `C:\AdGuardHome\watchdog.ps1`).
- **Vérification en 1 clic :** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Restauration complète :** `revert_snort.ps1`.

### Fichiers de production (`C:\Snort` et `C:\AdGuardHome`)

- **Binaire Snort :** `C:\Snort\bin\snort.exe` (les DLL WinPcap 32 bits fournies par l'installateur de Snort ont été déplacées vers `C:\Snort\bin\legacy-x86-winpcap-bak\` afin que les DLL Npcap x64 soient chargées à la place).
- **Configuration :** `C:\Snort\etc\snort.conf` (sauvegarde d'origine dans `C:\Snort\etc\snort.conf.orig`).
- **Règles locales :** `C:\Snort\rules\local.rules`.
- **Préprocesseurs :** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` et `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Journal d'alertes (source de vérité) :** `C:\Snort\log\alert.ids`.
- **Archives après rotation :** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Configuration ntfy chiffrée par DPAPI :** `C:\Snort\etc\notify.env` (ACL restreinte à `SYSTEM`, `Administrators` et `LOCAL SERVICE` / `S-1-5-19` en lecture seule).
- **Journal de l'observateur :** `C:\Snort\log\notify\snort-notify.log`.
- **Sauvegarde et manifeste pré-Snort :** `C:\AdGuardHome\backup-pre-snort\` et `C:\AdGuardHome\fortress.manifest.json`.

### Services et tâches planifiées

- **Service Windows `SnortIDS`** (NSSM, `Automatic`, dépendance `npcap`, `AppDirectory=C:\Snort\bin`) :

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Tâche `Snort_Notify_Watcher`** : exécute `C:\Snort\snort-notify.ps1` au démarrage sous le compte à privilèges minimaux `S-1-5-19` (`LOCAL SERVICE`, redémarrage automatique en cas d'échec, lecture via `FileShare.ReadWrite | Delete`, déduplication de `20 s` en général / `60 s` pour la découverte, plafond de rafale de 6 envois par `15 s` avec regroupement d'événements).
- **Tâche `Snort_LogRotate`** : exécute `C:\Snort\snort-logrotate.ps1` chaque jour à `03:30` et toutes les `6 h` (effectue la rotation et compresse `alert.ids` lorsque `> 10 MB` ou avec `-Force`, conserve 14 archives `.zip`, purge les captures de paquets `snort.log.*` `> 24 h`).
- **Tâche `AdGuardHome_Fortress_Watchdog`** : surveille `SnortIDS`, le processus `snort.exe`, l'existence et la croissance de `C:\Snort\log\alert.ids`, ainsi que le processus `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Déploiement sur une nouvelle machine

1. Installez **Npcap** (avec *Loopback Support* activé, en laissant `WinDivert` intact) et **Snort 2.9.x Win64** dans `C:\Snort` (vous pouvez passer des chemins d'installateurs locaux via les paramètres s'ils ne sont pas déjà présents).
2. Exécutez en tant qu'Administrateur :

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Vérifiez le bon fonctionnement en double-cliquant sur **`COMPROBAR_SNORT.cmd`** (ou en exécutant `verify_snort.ps1`).

---

## 4. Interfaces NPF et limitations sous Windows 11

Sortie pertinente de `snort -W` (nécessite `C:\Windows\System32\Npcap` et `C:\Snort\bin` dans la variable `PATH` de la machine) :

| Rôle | Interface typique | Chemin NPF | Objectif |
| :---: | :--- | :--- | :--- |
| **Principal** | Adaptateur physique actif (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **Service `SnortIDS`** : sous-réseau `<SUBRED_LAN>`, trafic sortant, fuites DNS/DoT, découverte LAN |
| **Optionnel** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **À la demande** : trafic `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, tests locaux vers `<IP_LOCAL>`) |

### Notes techniques et limitations documentées

1. **DLL 32 bits dans l'installateur officiel Snort 2.9.20 Win64 :** `Snort_2_9_20_Installer.x64.exe` installe `snort.exe` et `lib\` en 64 bits, mais dépose `wpcap.dll`, `Packet.dll`, `WanPacket.dll` et `npptools.dll` en 32 bits dans `C:\Snort\bin\`. Les déplacer vers `legacy-x86-winpcap-bak\` et placer `C:\Windows\System32\Npcap` en tête de `PATH` et de `AppEnvironmentExtra` garantit que Snort charge les véritables DLL x64 de Npcap (`1.89`) sans toucher à `WinDivert`.
2. **Déchargement de somme de contrôle sur les cartes réseau Windows :** `snort.conf.template` définit `config checksum_mode: none` afin que les paquets sortants capturés par Npcap avant le déchargement matériel de la somme de contrôle ne soient pas silencieusement ignorés par Snort.
3. **Trafic de bouclage (`127.0.0.1`) et auto-connexions vers `<IP_LOCAL>` :** Sous Windows, les connexions de l'hôte vers `127.0.0.1` ou sa propre adresse IP passent par `\Device\NPF_Loopback` plutôt que par la carte réseau physique. Le service persistant surveille l'adaptateur physique pour éviter le bruit constant généré par `decoy_dns.js` / `doh-tor-bridge.js` et la contention sur `alert.ids`. Pour inspecter la boucle locale à la demande :

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Mode promiscuous en Wi-Fi (802.11 Managed Mode) :** Avec Npcap en Wi-Fi (`Dot11Support=0`), Snort capture passivement le trafic réel **multicast/broadcast/couche 2** de tiers sur le LAN (vérifié via des trames mDNS IPv4/IPv6 tierces vers `224.0.0.251:5353` / `ff02::fb:5353`). En mode infrastructure 802.11 sans Monitor Mode ni Ethernet filaire, le micrologiciel Wi-Fi ignore le trafic unicast adressé uniquement à d'autres adresses MAC du LAN.
5. **Interaction avec le pare-feu Windows (WFP) et AdGuard Home :**
   - Les règles `AdGuard_Block_Outbound_DNS_UDP/TCP` bloquent le DNS sortant au niveau de la couche WFP avant qu'il n'atteigne le pilote LWF de Npcap ; Snort sert de seconde couche de détection si le pare-feu venait à être désactivé ou contourné.
   - AdGuard Home bloque les domaines configurés en renvoyant `0.0.0.0` au niveau DNS (`127.0.0.1:53`) ; si un client tente des connexions HTTP/HTTPS directes par IP avec un en-tête `Host` ou un SNI surveillé, Snort les détecte malgré tout, même lorsque `GoodbyeDPI` est actif.

---

## 5. Résumé des règles dans `config/local.rules`

| SID | Protocole / Flux | Description / Message |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP (`any`, `53`, `80,443,8080`) | Accès à `facebook` (HTTP/SNI/DNS) et domaines surveillés (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) et pings externes |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, charge utile `Nmap`) et balayages LAN |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"` (`content:"wpad"; nocase;`) |
| `1000080`–`1000081` | TCP | Fuites DoT (`853`) hors de Tor et sondes externes vers les ports internes de Fortress (`3000,5335,5336,5350,9050,9051`) |

---

## 6. Résultats de validation

| # | Contrôle obligatoire | Résultat | Preuves observées |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` et `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfaces NPF listées (adaptateur physique + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `27 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Règle ICMP (`ping` vers la passerelle) | **PASS** | `SID 1000010` : `"Haciendo ping entre equipos de la red"` journalisé dans `C:\Snort\log\alert.ids` |
| 3b | Règles Nmap (SYN, FIN, XMAS, NULL, Payload) et SSH `:22` | **PASS** | `SID 1000020`, `1000030` déclenchées sur socket TCP sur `\Device\NPF_Loopback` ; `SID 1000020`–`1000027`, `1000030`, `1000081` déclenchées sur l'adaptateur physique (`alert.ids`) via des trames L2 `wpcap.dll` |
| 3c | Règle RDP (`:3389`) | **PASS** | `SID 1000040` : `"Intento de conexión RDP"` déclenchée via socket TCP sur l'adaptateur physique et Loopback |
| 3d | Domaines surveillés (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` déclenchées via HTTP TCP `:80` et `SID 1000002` (DNS UDP `:53`) sur Loopback |
| 3e | Fuites DNS (`:53`) et DoT (`:853`) | **PASS** | Le pare-feu WFP bloque le socket UDP `:53` sortant avant qu'il n'atteigne l'adaptateur physique ; `SID 1000050`, `1000051` et `1000080` vérifiées dans `alert.ids` via `wpcap.dll` |
| 3f | Découverte locale et WPAD | **PASS** | `SID 1000060` (mDNS LAN passif), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` et `SID 1000071` (WPAD UDP/TCP) journalisées dans `alert.ids` |
| 4 | Mode promiscuous / trafic LAN tiers | **PASS (limite 802.11)** | Trames multicast mDNS IPv4/IPv6 tierces capturées passivement ; unicast 802.11 tiers limité par le micrologiciel Wi-Fi sans Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` et rotation | **PASS** | `alert.ids` actif et en croissance pendant les tests ; `snort-logrotate.ps1` (`ExitCode: 0`) et archive zip `C:\Snort\log\archive\alert-*.ids.zip` vérifiés |
| 6 | Service Windows persistant et Watchdog | **PASS** | `SnortIDS` (`Automatic`, `Running`) ; après `Stop-Service SnortIDS -Force`, `watchdog.ps1` l'a restauré en **4 s** et a journalisé `SNORT_RESTART` ; `integrity-check.ps1 -Verify` OK (`49` fichiers) |
| 7 | Notifications push sécurisées (`ntfy`) | **PASS** | Test manuel (`snort-notify.ps1 -Test`) et alertes réelles remis via `tor-socks5` (avec repli HTTPS direct) ; rafale plafonnée à 6 envois/`15 s` et `20 s`/`60 s` par SID ; IP internes anonymisées (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coexistence avec The Fortress et latence | **PASS** | `test_fortress.ps1` **28/28 OK** et `verify_snort.ps1` **28/28 OK** ; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` ; DNS local `40 ms` (hors cache) / `1 ms` (en cache) ; sortie Tor `223 ms` |

---

## 7. Gestion du canal ntfy sécurisé et rotation du topic

Le topic aléatoire à haute entropie (`fortress-snort-<32 hex>`) est chiffré à l'aide de **DPAPI (`LocalMachine`)** dans `C:\Snort\etc\notify.env` et n'est jamais écrit dans les journaux ni dans le code source.

- **Afficher l'URL d'abonnement actuelle** (Administrateur uniquement, pour s'abonner dans l'application mobile `ntfy`) :

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Effectuer une rotation cryptographique du topic** (génère un nouveau topic 128 bits, rechiffre `notify.env` et redémarre l'observateur) :

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Envoyer une notification push de test manuelle :**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Restauration complète

Pour supprimer proprement l'intégration de Snort (services, tâches planifiées, processus observateur, entrées `PATH` ajoutées, dossier `C:\Snort`, et restaurer `watchdog.ps1` + `fortress.manifest.json` d'origine) sans toucher à `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` ou `Npcap` :

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
