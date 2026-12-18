# 🛡️ Forteresse DNS de confidentialité AdGuard Home + Tor

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Version actuelle : 2.2.3** — Intégration passive native de **Snort 2.9.x Win64 IDS** (`setup-snort.ps1`, alertes `ntfy` DPAPI acheminées via Tor, supervision `watchdog.ps1`, `COMPROBAR_SNORT.cmd` et `revert_snort.ps1`), s'appuyant sur la `2.2.2` et la [Feuille de route 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.fr.md).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Architecture de confidentialité maximale et d'évasion anti-censure pour Windows 11 / 10 :**  
> Un serveur DNS local **AdGuard Home** ultra-durci, entièrement acheminé via **Tor SOCKS5**, avec évasion **GoodbyeDPI**, une **sentinelle IA en temps réel**, un **générateur de trafic leurre** et un **watchdog auto-réparateur**.

> [!TIP]
> 🔰 **Vous n'avez jamais utilisé GitHub ni PowerShell auparavant ?**
>
> Suivez le **[guide d'installation facile pour débutants](docs/INSTALACION-FACIL.fr.md)**.
> Il vous indique quoi télécharger, où le décompresser et sur quel bouton cliquer à
> chaque étape ; à la fin, il vous suffit de double-cliquer sur `INSTALAR.cmd`. Aucune
> connaissance en programmation n'est requise.

---

## 🏛️ Schéma d'architecture

> 📖 *Pour le modèle de menaces détaillé et la conception formelle de la sécurité, voir [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.fr.md) et le [Wiki officiel](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.fr).*

```mermaid
flowchart TD
    subgraph Host ["💻 Hôte local (Windows 11)"]
        Browser["🌐 Navigateur (Brave / Chrome / Firefox)"]
        Decoy["🎲 Bruit DNS leurre (decoy_dns.js)"]
        Apps["📦 Applications système"]
        
        Browser -->|Requête DNS UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Trafic leurre aléatoire| AGH
        Apps -->|Requête DNS UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Modules de défense locaux"]
            Centinela["🤖 Sentinelle IA (ai_dns_guard.js)<br/>• Analyse d'entropie DGA<br/>• Détection de balises C2"]
            Watchdog["🐕 Watchdog auto-réparateur (watchdog.ps1)<br/>• Supervision des services<br/>• Arbitrage du port 53"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Détection passive LAN &amp; fuites<br/>• Alertes ntfy/Tor avec limitation de débit"]
            Cache["⚡ Cache optimiste en RAM (32 Mo / 100k+ domaines)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Surveille et répare| AGH
        Watchdog -.->|Surveille et répare| TorProxy
        Watchdog -.->|Surveille et répare| GDPI
        Watchdog -.->|Surveille et répare| Snort
    end

    subgraph EvasionLayer ["🛡️ Couche anti-inspection (GoodbyeDPI)"]
        GDPI["⚡ Pilote WinDivert<br/>• Segmentation TCP<br/>• Faux en-tête Host<br/>• Obfuscation SNI"]
    end

    subgraph AnonymityLayer ["🧅 Couche d'anonymisation (Tor)"]
        DoHBridge["🔌 Passerelle DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Service Tor (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Résolveur DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Réseau externe (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 principal + repli Cloudflare via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (repli Cloudflare)<br/>• Bourrage EDNS0 + DNSSEC validé"]
        OnionNet["🧅 Réseau Tor (services cachés .onion)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Requêtes .onion| OnionDNS
    TorProxy -->|Tunnel chiffré à 3 sauts| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Fonctionnalités principales

| Module | Fonction et avantage |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 complet** | AdGuard Home ne communique jamais directement avec Internet : il utilise le DNSPort de Tor `127.0.0.1:5350` (recommandé) ou la passerelle locale `127.0.0.1:5336` comme serveur amont. Votre FAI ne voit ni les domaines ni le résolveur. |
| **📈 Analyseur en temps réel** | `fortress-analyzer.ps1` vérifie chaque minute les services, le DNS UDP/TCP, Tor, les cartes réseau, les règles anti-fuite, le CPU/RAM/disque et les fuites directes. Il répare les services, le DNS, le pare-feu et l'amont ; après deux échecs, il redémarre AdGuard. État dans `data/analyzer-state.json`, événements dans `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH via Tor** | La passerelle utilise Quad9 en principal (`9.9.9.9`/`149.112.112.112`) avec Cloudflare en repli (`1.1.1.1`/`1.0.0.1`), valide TLS, ajoute le bourrage EDNS0 RFC 8467 et transmet le bit DO (`DOH_UPSTREAMS` configurable). |
| **⚡ Cache optimiste haute vitesse** | 32 Mo de RAM pour plus de 100 000 domaines. Réponses instantanées en 0 ms pour les domaines récurrents, actualisées en arrière-plan sans latence perceptible pour l'utilisateur. |
| **🛡️ Évasion DPI (GoodbyeDPI)** | Segmentation au niveau noyau des paquets TCP et obfuscation SNI pour contourner les pare-feu gouvernementaux, l'inspection profonde de paquets (DPI) des FAI et la censure. |
| **🛠️ Correctif natif du port 53 sur Windows 11** | Inclut le script d'arbitrage qui neutralise le détournement de `0.0.0.0:53 UDP` par le service `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinelle IA en temps réel** | Script Node.js qui analyse le journal des requêtes en direct, calcule l'entropie de Shannon (détection de malwares DGA) et surveille les balises C2 périodiques. |
| **🎲 Générateur de trafic leurre** | Injecte du bruit statistique et des requêtes aléatoires à gigue temporelle vers des sites neutres et académiques afin de brouiller le profilage des habitudes de navigation. |
| **🐕 Watchdog auto-réparateur** | Service de supervision en arrière-plan qui surveille l'état de Tor, d'AdGuard Home et de GoodbyeDPI, et les redémarre automatiquement en cas de panne. |
| **🌱 Résolveur récursif propre (Unbound)** | Profil `privacy` : résout depuis la racine avec validation DNSSEC locale, sans déléguer ni à Quad9 ni à Cloudflare. Aucun tiers ne voit le motif de requêtes. |
| **🔐 Couche anti-altération** | ACL en lecture seule, récupération automatique des services, watchdog répété toutes les 5 min, garde toutes les 10 min et manifeste SHA256 des scripts. |
| **🕵️ Confidentialité du navigateur** | Firefox avec empreinte uniforme (fuseau horaire UTC, locale en-US) et cookies isolés ; Chrome/Edge sans cookies tiers ni WebRTC direct. |
| **🔗 Durcissement des protocoles locaux** | Désactive LLMNR, NetBIOS sur TCP/IP, WPAD et SMBv1 (serveur et client), bloquant l'empoisonnement de noms et le relais NTLM sur le LAN. Réversible avec `-Undo`. |
| **🪟 Profils par édition de Windows** | Détecte Home, Pro, Education ou Enterprise et applique uniquement le durcissement pris en charge par l'édition, sans casser le cœur DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (optionnel)** | Inspection passive du LAN dans `C:\Snort` via Npcap en coexistence avec WinDivert (`scripts/setup-snort.ps1`), 27 règles locales (`config/local.rules`), alertes `ntfy` DPAPI acheminées via Tor (`scripts/snort-notify.ps1`), vérificateur en 1 clic (`COMPROBAR_SNORT.cmd`) et restauration (`revert_snort.ps1`). |

---

## 🪟 Compatibilité selon l'édition de Windows et Ethernet

L'installateur détecte l'édition réelle du système et adapte le durcissement :

| Édition | Profil | Ce qu'elle ajoute au cœur |
|---|---|---|
| **Home** | Basique | Uniquement le cœur DNS/Tor/pare-feu/failsafe/watchdog. |
| **Pro** | Avancé | Journalisation du pare-feu, journalisation du client DNS, audit Defender (ASR/NP/CFA), App Control, BitLocker et rapports Hyper-V/Sandbox en lecture seule. |
| **Education** | Éducation | Tout ce qui est dans Pro plus AppLocker, Credential Guard et Application Guard, en lecture seule. |
| **Enterprise** | Entreprise | Tout ce qui est dans Education plus le rapport consolidé `edition-hardening.report.json`. |

L'édition réelle fait foi : une machine Home ne peut pas exécuter les modules Pro, Education ou Enterprise, et Pro ne peut pas exécuter ceux d'Education/Enterprise, pas même en forçant `-Edition` manuellement (le profil est réduit et un avertissement s'affiche).

**Est-ce que cela fonctionne en Ethernet et en Wi-Fi ?** Oui. L'installateur et le failsafe configurent IPv4 `127.0.0.1` sur chaque carte non-loopback disposant d'une IP, y compris les cartes Wi-Fi, virtuelles et déconnectées. IPv6 `::1` est également appliqué lorsque la pile IPv6 est activée ; sur cette machine elle est désactivée par stratégie (`DisabledComponents=255`), il n'y a donc aucune adresse IPv6 à configurer et aucune fuite par ce protocole. Le pare-feu bloque par port (pas par interface) et AdGuard/Tor écoutent sur loopback. Vérifiez les cas particuliers tels que les VPN imposant leur propre DNS, les réseaux uniquement IPv6 ou les portails captifs. La matrice complète, les commandes de vérification et ces cas particuliers figurent dans **[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.fr.md)** et le changement DNS IPv4/IPv6 dans **[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.fr.md)**.

---

## 🚀 Déploiement rapide (en 1 clic)

> 🔰 **Première fois ici ?** Utilisez le **[guide d'installation facile](docs/INSTALACION-FACIL.fr.md)**.
> Téléchargez le ZIP du dépôt, décompressez-le dans `C:\fortaleza` et double-cliquez sur
> `INSTALAR.cmd`. Le guide explique également comment installer AdGuard Home, Tor et
> GoodbyeDPI étape par étape.

### Installation facile (Windows, sans console)

1. Téléchargez le dépôt avec **Code → Download ZIP** et décompressez-le dans `C:\fortaleza`.
2. Installez AdGuard Home et terminez son assistant (créez votre utilisateur et votre mot de passe).
3. Décompressez Tor dans `C:\Tor` et, en option, GoodbyeDPI dans `C:\GoodbyeDPI`.
4. Double-cliquez sur `INSTALAR.cmd` et suivez les instructions.

Pour vérifier l'état à tout moment, double-cliquez sur `COMPROBAR.cmd`.
Pour annuler les modifications, double-cliquez sur `DESINSTALAR.cmd`.

### Prérequis
1. **Windows 11 ou 10 (64 bits)** avec PowerShell 5.1 ou PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installé ou décompressé dans `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installé en tant que service (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installé en tant que service (`service_install_russia_blacklist.cmd` ou équivalent).
5. [Node.js](https://nodejs.org/) (optionnel mais recommandé pour la sentinelle IA et le trafic leurre).

### Installation automatisée

> **Sur une nouvelle machine**, utilisez `INSTALAR.cmd` (ou le guide facile) : cet
> installateur avancé suppose qu'AdGuard Home dispose déjà d'un administrateur créé
> dans son assistant et ne génère pas le hachage de mot de passe lui-même.

Ouvrez une console PowerShell en tant qu'**Administrateur** et exécutez :

```powershell
# Cloner ou télécharger le dépôt
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Exécuter l'installateur automatisé
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

L'installateur :
* Neutralise le détournement du port 53 sur Windows 11.
* Lie AdGuard Home exclusivement à `127.0.0.1:53` (et `::1:53` si IPv6 est activé).
* Copie le modèle de configuration durci `AdGuardHome.template.yaml` s'il n'existe aucune configuration préalable.
* Pointe chaque carte non-loopback avec une IP vers `127.0.0.1` ; ajoute `::1` uniquement si la pile IPv6 est activée.
* Détecte Windows Home/Pro/Education/Enterprise et applique le durcissement autorisé par chaque édition.
* Applique le profil DNS choisi (`-Profile tor|speed|censorship|privacy`) ; `tor` enregistre la passerelle DoH/Tor et `privacy` déploie Unbound récursif.
* Normalise l'empreinte du navigateur et isole les cookies (`harden-browser-privacy.ps1`).
* Désactive LLMNR, NetBIOS sur TCP/IP, WPAD et SMBv1 (`harden-network-protocols.ps1`).
* Durcit les scripts, services et tâches contre toute altération (`protect-fortress.ps1`).
* Enregistre le Watchdog avec une répétition toutes les 5 minutes, l'analyseur chaque minute et son garde toutes les 10 minutes.
* Exécute la suite de vérification en 28 points (et intègre en option Snort IDS avec `-IncludeSnort` ou `scripts\setup-snort.ps1`).

Profil récursif propre (optionnel, recommandé pour une confidentialité maximale) :

```powershell
# Le ZIP officiel d'Unbound est téléchargé séparément et son SHA256 est vérifié
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Retour au profil DoH sur Tor (passerelle locale 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

L'installateur accepte aussi `-Profile tor|speed|privacy|censorship` ; si vous choisissez `privacy` sans avoir déployé Unbound, il avertit et utilise `tor`.

---

## 🧪 Vérification et diagnostics

Pour vérifier à tout moment que la forteresse fonctionne à 100 % :

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Sortie attendue :
```text
==========================================================
   🛡️ SUITE DE DIAGNOSTIC SANTÉ & SÉCURITÉ FORTRESS       
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Advanced
   Durcissement d'édition : 7 module(s), 0 avertissement(s)

[1] Port 53 UDP lié exclusivement à AdGuard Home... OK
[2] Tunnel Tor SOCKS5 à l'écoute et sortie anonyme (127.0.0.1:9050)... OK
[3] Port DNS natif Tor à l'écoute (UDP 127.0.0.1:5350)... OK
[4] Résolution DNS locale sur 127.0.0.1:53 (github.com)... (159ms) OK
[5] Résolution native de domaines .onion Tor (IP virtuelle 10.x.x.x)... OK
[6] Blocage actif de la télémétrie et des domaines à risque (NXDOMAIN)... OK
[7] Service GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Sentinelle IA pour la détection DGA/C2 (ai_dns_guard.js)... OK
[9] Générateur de trafic leurre anti-empreinte (decoy_dns.js)... OK
[10] Neutralisation du détournement du port 53 (SharedAccess/ICS)... OK
[11] Permissions restreintes de config\.env (sans Users/AppContainer)... OK
[12] Règles anti-fuite DoT 853 et mDNS 5353 actives... OK
[13] Battement récent du watchdog (< 120 s)... OK
[14] Tâche planifiée failsafe enregistrée... OK
[15] DoH du navigateur désactivé par stratégie (Chrome/Edge)... OK
[16] Intégrité du binaire AdGuardHome (hachage enregistré)... OK
[17] Le DNS réel de Windows pointe vers la forteresse en IPv4 (IPv6 ::1 si activé)... OK
[18] Profil DNS actif (passerelle DoH/Tor ou Unbound)... OK
[19] Watchdog avec répétition et garde anti-altération enregistré... OK
[20] Répertoire et services protégés avec récupération automatique... OK
[21] Intégrité des scripts et ports sensibles fermés vers l'extérieur... OK
[22] LLMNR, NetBIOS, WPAD et SMBv1 désactivés (réseau local)... OK
[23] DNS amont sécurisé et AdGuard sans connexions DNS directes... OK
[24] Profil privacy sans résolveur tiers sur le chemin... OK
[25] Alertes externes opt-in (ntfy/Telegram) sans données de requêtes... OK
[26] Sortie directe Tor ou ponts obfs4/snowflake... OK
[27] Rotation amont vérifiée sans dérive... OK
[28] Durcissement v2.2 (ControlPort authentifié, DoQ 853/UDP, IP DoH)... OK

==========================================================
   ✅ TOUS LES TESTS RÉUSSIS (28/28) : FORTERESSE 100 % ACTIVE
==========================================================
```

Pour vérifier également **Snort IDS** en 1 clic : double-cliquez sur `COMPROBAR_SNORT.cmd` (ou exécutez `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Pour obtenir une preuve indépendante (sans vous fier uniquement aux contrôles internes) qu'il n'existe ni fuites DNS, ni blocages placebo, ni illusions de cache obsolète — y compris des tests négatifs vers `8.8.8.8`/`853`, un DNSSEC cassé (`dnssec-failed.org`), une vérification en direct de la sortie Tor, la croissance des paquets dans `alert.ids` et des contrôles SHA-256 — voir [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.fr.md).

---

## 📈 Analyseur en temps réel

L'installateur enregistre `AdGuardHome_Fortress_Analyzer`, qui exécute un cycle
chaque minute. L'analyseur vérifie les services `AdGuardHome`, `tor` et `GoodbyeDPI`,
le DNS réel sur UDP et TCP, le DNSPort 5350, la passerelle 5336 uniquement si le YAML
l'utilise, les cartes réseau, les règles anti-fuite, le battement, le CPU, la RAM et le disque. Si quelque chose
échoue, il démarre les services, réapplique `127.0.0.1`, réactive les règles et, si la
passerelle configurée ne répond pas mais que le 5350 répond, bascule l'amont vers
`127.0.0.1:5350`. Après deux échecs DNS, il redémarre AdGuard avec un délai de récupération.

```powershell
# Un passage manuel (la tâche planifiée le fait déjà chaque minute)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# État, événements et journal
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Les alertes sont enregistrées dans `data/analyzer-events.jsonl` et `analyzer.log` ;
en option (opt-in), vous pouvez activer les alertes externes via `ntfy` ou Telegram.
Détails et limites dans [docs/ANALYZER.en.md](docs/ANALYZER.fr.md).

## 🔎 Nouveautés de la 2.2.3 — Snort 2.9.x Win64 IDS natif

- **Déploiement automatisé (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)** : configure Snort 2.9.x Win64 en mode passif sur la carte LAN physique via **Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coexistant proprement avec `WinDivert` (GoodbyeDPI) sans toucher au port `53`.
- **27 règles locales (`SID 1000001`–`1000081`)** : détectent les domaines surveillés, les pings ICMP sur le LAN, les scans Nmap (SYN/FIN/XMAS/NULL/Payload), les tentatives de connexion SSH (`:22`) et RDP (`:3389`), les fuites DNS/DoT hors d'AdGuard/Tor, le trafic de découverte mDNS/LLMNR/NBT-NS et les attaques WPAD.
- **Service persistant, notifications DPAPI/Tor et rotation (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)** : service NSSM `SnortIDS`, auto-réparation par le Watchdog, rotation de `alert.ids` et alertes `ntfy` chiffrées par DPAPI acheminées via Tor SOCKS5 (`127.0.0.1:9050`) avec limitation de débit et anonymisation des IP internes.
- **Vérification en un clic et restauration propre** : `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) et `revert_snort.ps1`. Guide technique complet dans [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.fr.md).

```powershell
# Prévisualiser ou installer Snort IDS intégré à La Forteresse (Administrateur)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Vérifier Snort + La Forteresse ou supprimer proprement uniquement Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Nouveautés de la 2.2.0 — Durcissement cryptographique et chaîne logistique

- **Passerelle DoH sans empreinte + bourrage EDNS0 (`scripts/doh-tor-bridge.js`)** : supprime l'en-tête statique `User-Agent`, complète les paquets DNS par blocs de 128 octets (RFC 8467) et fait tourner les identifiants SOCKS5 `IsolateSOCKSAuth` toutes les 10 minutes.
- **`ControlPort 9051` Tor authentifié (`CookieAuthentication 1`)** : empêche l'accès local non privilégié au contrôle de Tor tandis que `watchdog.ps1` et `tor-bridges.ps1` s'authentifient automatiquement par cookie/mot de passe.
- **Blocage anti-contournement pour DoQ (`853/UDP`) et les IP DoH publiques (`443`)** : appliqué via le pare-feu Windows et `nftables` (et proprement basculé par `failsafe-dns.ps1` lors d'un repli d'urgence).
- **Chiffrement DPAPI des secrets `.env` (`scripts/protect-env-secrets.ps1`)** et requêtes Gemini AI acheminées via Tor (`AI_USE_TOR=1`, mode fail-closed).
- **Vérification des binaires Authenticode + CI/Release durcie** : vérification de signature des binaires dans le manifeste SHA-256, GitHub Actions immuables épinglées par SHA, analyse JS **CodeQL** et attestations de release **SLSA Provenance**.

```powershell
# Inspecter l'état ou chiffrer les secrets config\.env avec Windows DPAPI (Administrateur)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Nouveautés de la 2.1.0 — Durcissement réseau et Tor

- **Ponts Tor assistés (`scripts/tor-bridges.ps1`)** : détecte le blocage de Tor
  via `ControlPort 9051` (migration idempotente avec `-EnsureControl`) ou des
  échecs de sortie persistants, et applique `snowflake` ou `obfs4` après validation
  avec `tor.exe --verify-config` et sauvegarde d'une copie `.bak-bridges-*`.
  Réversible avec `-Undo`.
- **Rotation vérifiée du serveur amont (`scripts/rotate-upstream.ps1`)** : sonde
  la résolution et DNSSEC (bit `AD`) sur `127.0.0.1:5336`, `127.0.0.1:5350` et
  `127.0.0.1:5335` avant de basculer ; nécessite `UPSTREAM_ROTATION=1` dans
  `config/.env` (tâche quotidienne `AdGuardHome_Fortress_UpstreamRotate` à 04:00),
  valide les invariants YAML + `--check-config` et rétablit automatiquement l'état précédent si
  la vérification du port 53 après bascule échoue.
- **Alertes externes opt-in (`scripts/fortress-alerts.ps1`)** : notifie via
  `ntfy` (`https://` ou `http://127.0.0.1`/`localhost`) ou Telegram (TLS 1.2+)
  lorsque la chaîne tombe ou que le failsafe entre en mode d'urgence. N'envoie que l'hôte,
  le niveau, le code, un message fixe et l'horodatage UTC (jamais les domaines ni les requêtes),
  avec limitation de débit par `ALERT_MIN_INTERVAL`.
- **Règles anti-fuite Linux avec `nftables` (`scripts/linux/nftables-fortress.sh`)** :
  table isolée `inet fortress` utilisant l'UID numérique de Tor (`--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` et `--status`.

Clés opt-in ajoutées à `config/.env` (migrées automatiquement par l'installateur
sans écraser les valeurs existantes) : `UPSTREAM_ROTATION`, `UPSTREAM_CANDIDATES`,
`ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`,
`TELEGRAM_CHAT_ID` et `ALERT_MIN_INTERVAL`.

```powershell
# Vérification des ponts Tor et validation de torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Vérification / simulation de rotation amont (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# État des alertes externes opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Risques connus et limites opérationnelles

Avant de déployer la forteresse dans des environnements de production ou sur des
machines de jeu quotidiennes, gardez à l'esprit les aspects techniques suivants :

1. **Impact de GoodbyeDPI / WinDivert sur les anti-triches et les EDR** :
   - GoodbyeDPI utilise le pilote de filtrage de paquets au niveau noyau [WinDivert](https://reqrypt.org/windivert.html).
   - Certains systèmes anti-triche de jeux modernes (par exemple *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) ou solutions EDR d'entreprise peuvent détecter la présence ou l'injection de paquets WinDivert comme une activité anormale ou un conflit de hooks. Si vous rencontrez des incompatibilités, vous pouvez mettre en pause ou désinstaller le service GoodbyeDPI sans affecter la résolution DNS locale via Tor.
2. **Latence initiale de résolution DNS via Tor** :
   - Les requêtes DNS qui traversent les trois sauts du réseau Tor subissent une latence typique de **200 ms à 800 ms** lors de la première requête (défaut de cache).
   - Toutefois, grâce au **cache optimiste en RAM** (32 Mo / 100 000+ enregistrements), les requêtes suivantes pour les domaines fréquents reçoivent une réponse instantanée en **0 ms**, tout en étant actualisées en arrière-plan sans pénaliser l'expérience de navigation.
3. **Blocage préventif des TLD à haut risque (`.zip`, `.mov`, etc.)** :
   - La configuration par défaut bloque les domaines utilisant des TLD fréquemment associés aux campagnes de hameçonnage et à l'usurpation d'extensions de fichiers (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, etc.). Si vous devez accéder à un site d'entreprise légitime sous ces TLD, vous pouvez ajouter une règle d'exception dans `Filtres -> Règles personnalisées` du panneau web d'AdGuard Home (par exemple `@@||example.zip^`).
4. **Réseaux universitaires / d'entreprise, portails captifs et VPN** :
   - Sur les réseaux de campus ou d'entreprise, le failsafe détecte `127.0.0.1:53` actif en TCP et maintient le port `53` sortant bloqué tandis qu'un VPN Split-DNS ou un VPN Kill-Switch entre en conflit avec les règles WFP et `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Voir le diagnostic complet, les modes de coexistence et la procédure propre de pause temporaire dans [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.fr.md).

---

## 📁 Structure du dépôt

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuration maîtresse durcie d'AdGuard Home
│   ├── torrc.template                # Configuration durcie du service Tor
│   ├── unbound.conf.template         # Résolveur récursif : loopback uniquement + DNSSEC
│   ├── snort.conf.template           # Modèle passif Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 27 règles IDS locales (Nmap, SSH, RDP, fuites DNS, WPAD, mDNS)
│   └── .env.example                 # Variables d'environnement et exemples d'identifiants
├── scripts/
│   ├── install_fortress.ps1         # Installateur automatisé pour Windows 11/10
│   ├── test_fortress.ps1            # Suite de vérification santé et diagnostic
│   ├── watchdog.ps1                 # Watchdog de supervision et d'auto-réparation (inclut SnortIDS)
│   ├── setup-snort.ps1              # Intégration passive Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Moniteur de notifications push ntfy chiffrées DPAPI via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotation et archivage de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analyseur en temps réel, état et réparations
│   ├── windows-edition.ps1          # Détection Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Durcissement réversible par édition
│   ├── ai_dns_guard.js              # Sentinelle IA pour détection de menaces et DGA
│   ├── decoy_dns.js                 # Générateur de trafic leurre et obfuscation
│   ├── setup-unbound.ps1            # Installe le résolveur récursif (hachage vérifié)
│   ├── apply-dns-profile.ps1        # Profils tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotation amont vérifiée avec DNSSEC et restauration
│   ├── tor-bridges.ps1              # Ponts obfs4/snowflake avec --verify-config et ControlPort
│   ├── fortress-alerts.ps1          # Alertes externes opt-in via ntfy/Telegram (sans données de requêtes)
│   ├── doh-tor-bridge.js            # Passerelle DNS-over-HTTPS sur SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, services, watchdog, pare-feu, intégrité
│   ├── watchdog-guard.ps1           # Relance le watchdog et répare les règles/services
│   ├── integrity-check.ps1          # Manifeste SHA256 et restauration
│   ├── harden-browser-privacy.ps1   # Empreinte uniforme et cookies isolés
│   ├── harden-network-protocols.ps1 # Désactivation de LLMNR/NetBIOS/WPAD/SMBv1
│   └── linux/nftables-fortress.sh   # Règles anti-fuite Linux nftables (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanceur silencieux en arrière-plan pour le Watchdog
│   ├── start_ai_guard.vbs           # Lanceur silencieux pour la Sentinelle IA
│   └── start_decoy.vbs              # Lanceur silencieux pour le Trafic Leurre
├── docs/
│   ├── ARCHITECTURE.md              # Documentation technique et modèle de menaces
│   ├── EDICIONES-WINDOWS.md         # Matrice par édition et comportement Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explication approfondie du correctif SharedAccess
├── tools/                           # Scripts utilitaires pour migration et durcissement avancé
│   ├── build_master_fortress.js     # Générateur de configuration unifiée
│   ├── apply_full_frontier_hardening.js # Optimiseur TLS local et journaux amnésiques
│   ├── apply_maximum_hardening.js   # Injecteur de protection Bogus NXDOMAIN et TTL
│   ├── apply_server_security_privacy.js # Restrictions réseau privé et limitation de débit
│   └── update_adguard_settings.js   # Mise à jour sélective des règles et bootstraps
├── COMPROBAR_SNORT.cmd              # Vérification en un clic de Snort IDS + La Forteresse
├── verify_snort.ps1                 # Suite complète de vérification Snort IDS
├── revert_snort.ps1                 # Suppression propre de Snort sans toucher à AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guide technique complet pour Snort 2.9.x sur Windows 11
├── CHANGELOG.md                     # Journal détaillé des versions et correctifs
├── CONTRIBUTING.md                  # Guide de contribution et normes de codage
├── SECURITY.md                      # Politique de sécurité et signalement de vulnérabilités
├── .gitignore                       # Protection stricte des identifiants, journaux et clés
├── LICENSE                          # Licence MIT
└── package.json                     # Métadonnées du projet
```

---

## 📚 Wiki officiel et documentation complète

Toute la documentation technique exhaustive est disponible dans le **[Wiki officiel GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)** :

* 📖 **[Manuel maître de la Forteresse (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard.fr)** : philosophie, modèle de menaces, diagrammes et configuration complète.
* 🏛️ **[Architecture et flux de données](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.fr)** : diagramme de séquence temporelle, cache optimiste en RAM et cycle des paquets.
* 🔒 **[Cryptographie DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica.fr)** : chaîne de confiance (KSK/ZSK/RRSIG) et neutralisation du détournement par le FAI.
* 🛠️ **[La solution définitive pour le port 53 sous Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11.fr)** : rétro-ingénierie de `ipnathlp.dll`, utilisation de `IcsDnsEnabled` et arbitrage des sockets.
* 🤖 **[Sentinelle IA et trafic leurre](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo.fr)** : algorithme d'entropie de Shannon pour DGA, balises C2 et gigue aléatoire (20-55s).
* 🎯 **[Listes de blocage et flux de menaces](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia.fr)** : répertoire des listes actives, syntaxe avancée et flux dynamiques (URLhaus/ThreatFox).
* 🌐 **[Durcissement des navigateurs et du système](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas.fr)** : Encrypted Client Hello (ECH), désactivation de LLMNR, NetBIOS et WPAD sous Windows.
* 🔎 **[Snort 2.9.x IDS natif sous Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11.fr)** : intégration passive Npcap/WinDivert, 27 règles locales, alertes `ntfy` via Tor et restauration.
* 📡 **[Intégration routeur et appareils mobiles](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles.fr)** : protection de tout le LAN (téléviseurs connectés, téléphones, consoles) et VPN mobile (WireGuard/Tailscale).
* ⚡ **[Benchmarks et tests de performance](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento.fr)** : latence de 0 ms avec le cache optimiste, empreinte mémoire (< 180 Mo) et scripts de test.
* 🚨 **[Guide d'exploitation et reprise après sinistre](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery.fr)** : procédures de maintenance, rotation Tor et scénarios de réponse aux incidents.
* 🏫 **[Réseaux universitaires, VPN et coupures réseau](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red.fr)** : diagnostic approfondi sur Wi-Fi de campus (*eduroam*), portails captifs, collisions VPN + DNS et tous les scénarios de panne.
* 🔍 **[Vérification Zero-Trust (prouver que tout fonctionne)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias.fr)** : 8 tests négatifs et destructifs indépendants prouvant l'application effective au niveau des paquets.

---

## 💚 Soutenir le projet (Revolut)

Le projet est et restera open source sous licence MIT. Si vous le trouvez
utile, vous pouvez faire un don directement sur mon compte Revolut, sans boutiques, licences
ni commandes intermédiaires :

**https://revolut.me/jpscalero**

Le bouton **Sponsor** de GitHub utilise le lien déclaré dans
[`.github/FUNDING.yml`](.github/FUNDING.yml). Il n'y a ni passerelle de paiement propre, ni
panier, ni données clients : le don s'effectue sur Revolut et ce dépôt
ne reçoit rien.

## 🧭 Canaux officiels (tout sur GitHub)

| Quoi | Où |
|---|---|
| Code et documentation | Ce dépôt et [`docs/`](docs/) |
| Téléchargements | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Entraide communautaire | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Dons | [Revolut](https://revolut.me/jpscalero) |

Il n'existe aucun site web externe : la page d'accueil, la documentation technique et
les actualités se trouvent dans le README, dans `docs/` et dans les releases GitHub.

## 👤 Auteur
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licence et politiques
* **Licence** : Licence MIT. Voir le fichier [LICENSE](LICENSE) pour plus de détails.
* **Journal des modifications** : Voir [CHANGELOG.md](CHANGELOG.fr.md).
* **Sécurité et signalements** : Voir [SECURITY.en.md](SECURITY.fr.md).
* **Guide de contribution** : Voir [CONTRIBUTING.en.md](CONTRIBUTING.fr.md).

---

## 🧭 État du projet et phases

| Phase | Contenu | État |
|---|---|---|
| 1. Professionnalisation | CI réelle (PowerShell, Node, config, secrets, docs), modèles d'issue et PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Correctifs de production | Failsafe réseau, ACL `config/.env`, Node portable avec SHA256, lanceurs `.cmd`/`.vbs` et un watchdog sans boucles | ✅ |
| 3. Confidentialité et durcissement | `AI_MODE`, isolation des circuits Tor, pare-feu 853/mDNS, DoH navigateur, suite de 27 tests | ✅ |
| 4. Exploitation | Désinstallateur avec restauration, tests sans réseau, `-DryRun` dans l'installateur, profil Docker/Linux + `nftables` | ✅ |
| 5. Indépendance et protection | Unbound récursif, profils DNS, rotation vérifiée, ponts Tor, alertes opt-in, couche anti-altération et intégrité SHA256 | ✅ |

## 🔒 Confidentialité de la sentinelle : AI_MODE

La sentinelle doit voir les domaines pour détecter les DGA et le beaconing, ce qui entre
en conflit avec la promesse de confidentialité. `AI_MODE` rend ce compromis explicite :

| Mode | Ce qui quitte la machine | Détection | Usage recommandé |
|---|---|---|---|
| `off` | Rien | Heuristiques locales | Confidentialité maximale |
| `local` | Rien (modèle sur `127.0.0.1:11434`) | Modèle local | Avec suffisamment de GPU/RAM |
| `aggregate` *(par défaut)* | Hachage salé + entropie, longueur et TLD | Moyenne | Usage quotidien |
| `full` | Domaine complet vers Gemini | Élevée | Débogage |

## 🧪 Vérification

```powershell
# Suite complète (nécessite les droits d'administrateur)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitaires de la sentinelle (sans réseau, sans admin, sans identifiants)
node --test tests/

# Invariants de configuration (YAML + garanties de confidentialité)
python tools/validate_fortress_config.py
```

> **Vérification 2026-11-28 :** le battement/ACL du watchdog, l'accès au manifeste, l'élément
> NetBIOS en attente et la robustesse des tests DNS ont été corrigés. Résultat
> final : **23/23**. Rapport complet, causes profondes et limites DNS dans
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.fr.md).
>
> Avec les règles anti-fuite actuelles, le DNS automatique (DHCP) ne résout pas ; l'état
> fonctionnel est `127.0.0.1` et le failsafe le maintient tel quel. Ne désactivez pas
> le failsafe et n'ouvrez pas le port 53 sans revoir le modèle de menaces.

## 🆘 En cas de problème

1. **Plus d'Internet après un changement** : `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Aucune résolution du tout** : vérifiez `failsafe.log` ; le mode d'urgence laisse un DNS public en place.
3. **Tout annuler** : `scripts\uninstall_fortress.ps1` (conserve les données sauf avec `-RemoveData`).
4. Guide complet dans [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.fr.md).

## 📚 Documentation

| Document | Contenu |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.fr.md) | Installation à partir de zéro pour débutants |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.fr.md) | Home/Pro/Education/Enterprise, modules et Ethernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.fr.md) | Conception et flux de données |
| [docs/LIMITS.en.md](docs/LIMITS.fr.md) | Ce que la forteresse NE protège PAS |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.fr.md) | Modèle de menaces |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.fr.md) | Pannes typiques et solutions |
| [docs/ANALYZER.en.md](docs/ANALYZER.fr.md) | Analyseur en temps réel et réparations |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.fr.md) | Feuille de route complète d'architecture (`2.2.1 → 5.0.0`) avec critères de sortie |
| [docs/LINUX.en.md](docs/LINUX.fr.md) | Profil Linux/Docker |

---

## Mise à jour v2.2.9

Cette traduction est basée sur la version 2.2.3 conservée dans la sauvegarde locale. Les nouveautés 2.2.4–2.2.9 (installateur vérifié SHA-256/Authenticode, notifications Snort fail-closed via Tor, failsafe DNS tolérant, 55 règles Snort et 12 langues) sont détaillées dans [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
