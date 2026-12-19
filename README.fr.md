# 🛡️ AdGuard Home + Tor DNS privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **commence par:** si votre première fois, utilisez [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): Téléchargez AdGuard Home, Tor et GoodbyeDPI avec la vérification SHA-256, créez votre utilisateur de panneau sans afficher de mots de passe dans la ligne de commande et appliquez la forteresse en une seule étape. Guide: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.fr.md).

> **Version actuelle: 2.2.10**- clôture de la vérification: Correction `asistente-adguard.ps1` (le mot de passe du panneau a été écrit vide à `PANEL-CREDENCIALES.txt` et maintenant il est clair de la mémoire après une vérification `icacls`), valide l'ACL du fichier temporel `.curlcfg` de `snort-notify.ps1` avec les ASI réels (`S-1-5-32-544` et `S-1-5-18` / `S-1-5-19`) et exclut `node_modules` / `dist` dans `lint:ps` et PSSA, ajoute une pause interactive à `test_fortress.ps1` Harden. `check-i18n.py` et la traduction complète de la documentation et du Wiki vers**12 langues**. Maintien 2.2.9 (notifier l'échec, installer SHA-256 / Authenticode, tolérance, 55 règles et mutex Snort).

> [!IMPORTANT]
> **Deux versions indépendantes.**Le DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) est publié dans ce dépôt.**Snort ids**possède son propre dépôt et sa propre version: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort exploite**uniquement**(autonome, sans AdGuard / Tor / GoodbyeDPI) ou**avec la Forteresse** (joint avec ntfy via Tor). Le mode est automatiquement détecté. Ici Snort reste intégré avec `INSTALAR-TODO.cmd` et avec la libération de Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Architecture maximale de confidentialité et anti-censure pour Windows 11 / 10:**
> Serveur DNS local **AdGuard Home**Ultra- blindé, 100% canalisé par**Tor SOCKS5**avec évasion**GoodbyeDPI**, sentinelle**A en temps réel**,**eau de mer**et**chien de montre autoreparable**.

> [!TIP]
> 🔰 **n'avez-vous jamais utilisé GitHub ou PowerShell?**
>
> Suivez le guide d'installation facile **[pour les débutants](docs/INSTALACION-FACIL.fr.md)**.
> Télécharger le ZIP, les défaire n'importe où et double-cliquez
> `INSTALAR-TODO.cmd`. Télécharger AdGuard Home, Tor et GoodbyeDPI, créez votre utilisateur
> du panneau et laisser tout fonctionner. Snort est facultatif. Pas besoin de savoir
> programme.

---

## Diagramme d'architecture 🏛️

> 📖 *Pour un modèle de menace détaillé et un design de sécurité formel, vérifiez avec [docs/ARCHITECTURE.md](docs/ARCHITECTURE.fr.md) et [Wiki Official](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Hôte local (Windows 11)"]
        Browser["🌐 Navigateur (Brave / Chrome / Firefox)"]
        Decoy["🎲 Bruit DNS leurre (decoy_dns.js)"]
        Apps["📦 Applications système"]

        Browser -->|Requête UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter du trafic leurre 20-55 s| AGH
        Apps -->|Requête UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Modules de défense locale"]
            Centinela["🤖 Sentinelle IA (ai_dns_guard.js)<br/>• Entropie DGA de Shannon<br/>• Détection de balises C2<br/>• Injection de règles NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Scans Nmap, SSH, RDP<br/>• Fuites DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Watchdog auto-réparant (watchdog.ps1)<br/>• Surveillance des services (Tor, AGH, GDPI, SnortIDS)<br/>• Arbitrage du port 53"]
            Cache["⚡ Cache RAM optimiste<br/>• 32 Mo de RAM (~100k entrées)<br/>• TTL optimiste 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Surveille et répare automatiquement| AGH
        Watchdog -.->|Surveille et répare automatiquement| TorProxy
        Watchdog -.->|Surveille et répare automatiquement| GDPI
        Watchdog -.->|Surveille et répare automatiquement| Snort
        Snort -->|Alertes DPAPI via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Couche anti-inspection (espace noyau)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Segmentation TCP des paquets SNI<br/>• En-tête Host factice<br/>• Obfuscation SNI"]
    end

    subgraph AnonymityLayer ["🧅 Couche d'anonymisation (réseau Tor)"]
        DoHBridge["🔌 Pont DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Passerelle Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Résolveur DNS natif Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Réseau externe (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 principal + Cloudflare secours via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + DNSSEC validé"]
        OnionNet["🧅 Réseau Tor (services cachés .onion)"]
    end

    AGH -->|Boucle DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Requêtes .onion| OnionDNS
    TorProxy -->|Tunnel chiffré à 3 sauts| Resolvers
    OnionDNS --> OnionNet
```

---

## Caractéristiques principales de ✨

| Module | Fonction et avantages |
| :--- | :--- |
| **Tunnel 🧅 Tor SOCKS5 Intégral** | AdGuard Home ne parle pas avec Internet: utiliser le pont local DNSPort (recommandé) ou `127.0.0.1:5336` de Tor `127.0.0.1:5350` en amont. Votre IPA ne voit ni les domaines ni le résolveur. |
| **📈 Analyseur en temps réel** | `fortress-analyzer.ps1` vérifie chaque minute les services, DNS UDP / TCP, Tor, adaptateurs, règles anti-évasion, CPU / RAM / disque et fuites directes. Reforms services, DNS, pare-feu et en amont après deux bogues Reboot AdGuard. Statut à `data/analyzer-state.json` et événements à `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare utilisant Tor** | Le pont utilise le Quad9 primaire (`9.9.9.9` / `149.112.112.112`) avec dossier Cloudflare (`1.1.1.1` / `1.0.0.1`), avec un certificat TLS valide, ajoute *EDNS0 pavage* RFC 8467 et envoie le bit DO (configurable avec `DOH_UPSTREAMS`). |
| **⚡ Caché Optimiste à grande vitesse** | 32 MB RAM pour plus de 100 000 domaines. Réponses instantanées en 0 ms pour les domaines récurrents, rafraîchissant en arrière-plan sans latence utilisateur. |
| **🛡️ DPI (GoodbyeDPI)** | segmentation des paquets TCP et l'effusation SNI pour éviter les pare-feu gouvernementaux, une surveillance profonde des IPS et de la censure. |
| **🛠️ native solution port 53 Windows 11** | Il comprend un script d'arbitrage qui neutralise le détournement de `0.0.0.0:53 UDP` par le service `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinel AI en temps réel** | Node.js script qui analyse le journal des requêtes en direct, calcule l'entropie de Shannon (détection de malwares DMA) et surveille les balises C2 régulières. |
| **🎲 Générateur de circulation des sièges (décoy)** | Injecter du bruit statistique et des consultations aléatoires sur des sites neutres et universitaires pour briser le profil des habitudes de navigation. |
| **🐕 chien de garde à déclaration obligatoire** | Un service de surveillance des antécédents surveille l'état de Tor, AdGuard Home et GoodbyeDPI et les réinitialise automatiquement en cas de défaillance. |
| **🌱 Solliciteur (Unbound)** | Profil `privacy`: résout à partir de la racine avec la validation locale DNSSEC, sans déléguer à Quad9 / Cloudflare. Aucune tierce partie ne voit le déroulement des consultations. |
| **🔐 plaque anti-manipulation** | Un ACL en lecture seule, récupération automatique de service, chien de garde avec répéter toutes les 5 min, regarder toutes les 10 min et SHA256 signe des scripts. |
| **🕵️ confidentialité du navigateur** | Firefox avec une empreinte digitale uniforme (UTC fuseau horaire, langue fr-US) et des cookies isolés Chrome / Edge sans cookies tiers ou direct WebRTC. |
| **🔗 Local** Protocoles | Désactive LLMNR, NetBIOS à propos de TCP / IP, WPAD et SMBv1 (serveur et client), empoisonnement de nom de fermeture et relais NTLM au LAN. Réversible avec `-Undo`. |
| **🪟 Windows** Modifier les profils | Il détecte Home, Pro, Education ou Enterprise et n'applique que le durcissement que cette édition supporte sans briser le noyau DNS / Tor. |
| **🔎 Snort 2.9.x Win64 IDS (facultatif)**| surveillance passive du réseau `C:\Snort` piste Npcap coexistant avec WinDivert (`scripts/setup-snort.ps1`),**55 règles locales** (`config/local.rules`), pousser `ntfy` à basculer en utilisant Tor (`scripts/snort-notify.ps1`), gestionnaire de consoles (`GESTOR_SNORT.cmd`), 1 clic (`COMPROBAR_SNORT.cmd`) et Reversion (`revert_snort.ps1`). Aussi en tant que projet indépendant et publication: Forteresse [Snort](https://github.com/jpscalero/snort-fortress) (autonome et articulaire). |

---

## 🪟 Modifier la compatibilité de Windows et Ethernet

L'installateur détecte l'édition réelle du système et adapte le durcissement:

| Modifier | Profil | Quoi ajouter au cœur |
|---|---|---|
| **Accueil** | Données de base | Juste DNS / Tor / pare-feu / panne / coeur de chien de montre. |
| **Pro** | Avancé | Registre des pare-feu, Registre des clients DNS, Audit de report (ASR / NP / CFA), Contrôle des applications, BitLocker et Hyper-V / Sandbox à la lecture. |
| **Éducation** | Éducation | Tout sur Pro plus AppLocker, Creative Guard et Application Guard en lecture. |
| **Entreprise** | Société | Tout sur l'éducation et le rapport global `edition-hardening.report.json`. |

L'édition réelle commande: un ordinateur domestique ne peut pas exécuter des modules Pro,
Éducation ou Entreprise et Pro ne peuvent pas gérer ceux de l'éducation / Entreprise, ou
même forcer `-Edition` à la main (découpes de profil et avertissements).

**Vous travaillez pour Ethernet et WiFi?** Oui. L'installateur et le correctif Failsecure
IPv4 `127.0.0.1` pour tous les adaptateurs non loopback avec IP, y compris WiFi,
virtuel et non connecté. IPv6 `::1` s'applique également lorsque la pile IPv6 est
autorisé dans cette équipe est handicapé par la politique
(`DisabledComponents=255`), il n'y a donc pas d'adresse IPv6 à configurer
Ce protocole a fui. Le pare-feu bloque par port (pas par interface) et
AdGuard / Tor écoute en boucle. Vérifier les cas spéciaux
en tant que VPN qui impose vos réseaux DNS, IPv6 ou portails captifs. La matrice
complète, vérifier les commandes et ces cas sont dans
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.fr.md)** et changement DNS
IPv4 / IPv6 à **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.fr.md)**.

---

## Déploiement rapide de 🚀 (1 clic)

> 🔰 **C'est votre première fois?**Utiliser**[Guide d'installation facile](docs/INSTALACION-FACIL.fr.md)**.
> Télécharger le ZIP, les défaire n'importe où et double-cliquez
> `INSTALAR-TODO.cmd`. Télécharger AdGuard Home, Tor et GoodbyeDPI,
> Créez votre utilisateur de panneau et laissez tout fonctionner. Snort est facultatif.

### Installation à une étape (recommandé, Windows)

1. Télécharger le dépôt avec **Code → Télécharger ZIP** et l'acheter.
2. Double-cliquez sur `INSTALAR-TODO.cmd` et acceptez l'avis de Windows.
3. Attendez. À la fin, vous verrez le panneau, l'utilisateur `admin` et le chemin de fichier
avec le mot de passe (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

L'installateur télécharge des programmes de ses pages officielles, complète son
AdGuard Home Assistant pour API (sans navigateur) et demandez si vous voulez Snort.
Le mot de passe n'est jamais écrit dans les journaux d'installation.

### Installation manuelle (avancée)

1. Installez AdGuard Home sur `C:\AdGuardHome` et créez votre utilisateur comme assistant.
2. Décompresser le couple à `C:\Tor` et, en option, GoodbyeDPI à `C:\GoodbyeDPI`.
3. Double-cliquez sur `INSTALAR.cmd` et suivez les instructions.

Pour vérifier l'état à tout moment, double-cliquez sur `COMPROBAR.cmd`.
Pour annuler les modifications, double-cliquez sur `DESINSTALAR.cmd`.

### Besoin
1. **Windows 11 ou 10 (64 bits)** avec PowerShell 5.1 ou PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installé ou décompressé à `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installé comme service (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installé comme service (`service_install_russia_blacklist.cmd` ou similaire).
5. [Node.js](https://nodejs.org/) (facultatif mais recommandé pour le trafic sentinelle et fantastique de l'IA).

### Installation automatisée

> **Sur un nouvel ordinateur**, utilisez `INSTALAR.cmd` (ou guide facile): cet installateur
> avancé suppose que AdGuard Home a déjà un administrateur créé à son
> Assistant et ne génère pas le mot de passe seul.

Ouvrez une console PowerShell en tant que **Administrator** et exécutez:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

L'installateur:
* Neutralise le détournement de port 53 à Windows 11.
* Affecter AdGuard Home exclusivement à `127.0.0.1:53` (et `::1:53` si IPv6 est activé).
* Copiez le modèle de configuration blindée `AdGuardHome.template.yaml` si aucune configuration précédente n'existe.
* Configurez tous les adaptateurs non loopback avec IP à `127.0.0.1` ajouter `::1` seulement si la pile IPv6 est activée.
* Détecte Windows Home / Pro / Education / Enterprise et applique le durcissement qui permet chaque problème.
* Appliquer le profil DNS choisi (`-Profile tor|speed|censorship|privacy`) `tor` recherche le pont DoH / Tor et `privacy` déploie régulièrement Unbound.
* Unifier les empreintes digitales du navigateur et isoler les cookies (`harden-browser-privacy.ps1`).
* Convient à LLMNR, NetBIOS sur TCP / IP, WPAD et SMBv1 (`harden-network-protocols.ps1`).
* Scénarios, services et tâches anti-manipulation (`protect-fortress.ps1`).
* Il fouille le chien de garde avec une répétition toutes les 5 minutes, son analyseur toutes les minutes et son gardien toutes les 10 minutes.
* Il gère la suite de surveillance de 28 vérifications (et intègre en option les ids Snort avec `-IncludeSnort` ou `scripts\setup-snort.ps1`).

Profil récursif propre (facultatif, recommandé pour une intimité maximale):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

L'installateur accepte également `-Profile tor|speed|privacy|censorship` si vous choisissez
`privacy` sans Unbound, avisez et utilisez `tor`.

---

## 🧪 Surveillance et diagnostic

Pour vérifier à tout moment que la forteresse fonctionne à 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Produit escompté:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

Pour vérifier également **Snort IDS** en 1 clic: double-cliquez sur `COMPROBAR_SNORT.cmd` (ou `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Pour gérer Snort avec un menu guidé (état, alertes, règles, configuration, vérification, service, rotation, notifications, intégrité, rapport et tâches): double-cliquez sur `GESTOR_SNORT.cmd` (ou `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Pour vérifier de manière indépendante (sans s'appuyer uniquement sur leurs propres scripts) qu'il n'y a pas de fuites, de blocs simulés ou de cache d'erreur - tests négatifs contre `8.8.8.8` / `853`, DNSSEC cassé `dnssec-failed.org`, sortie IP réelle Tor, `alert.ids` live et SHA-256 intégrité -, vérifiez [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.fr.md).

---

## 📈 Analyseur temps réel

L'installateur enregistre `AdGuardHome_Fortress_Analyzer`, qui exécute un cycle
Chaque minute. L'analyseur vérifie les services `AdGuardHome`, `tor` et
`GoodbyeDPI`, DNS réel par UDP et TCP, DNSPort 5350, pont 5336 seulement
Si YAML les utilise, adaptateurs, règles anti-leaking, Heartbeat, CPU,
RAM et disque. Si quelque chose échoue, commencez les services, réappliquez `127.0.0.1`,
Réactive les règles et, si le pont défini ne répond pas mais 5350 le fait, change le
en amont de `127.0.0.1:5350`. Après deux dysfonctionnements DNS redémarre AdGuard avec
refroidissement.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Les alertes sont enregistrées à `data/analyzer-events.jsonl` et `analyzer.log`.
En option (opt-in), vous pouvez activer les avertissements extérieurs par `ntfy` ou Telegram.
Détails et limites à [docs/ANALYZER.md](docs/ANALYZER.fr.md).

## 🔎 Nouvelles de 2.2.4 - installation à une étape pour les débutants

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: un double clic télécharger AdGuard Home, Tor Expert Bundle et GoodbyeDPI à partir de leurs pages officielles, compléter l'API Wizard de AdGuard Home, appliquer la forteresse, installer les services et vérifier le résultat. Snort est facultative et elle se demande à la fin.
- **Téléchargements et références automatiques (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: télécharger et supprimer les composants d'un formulaire idempuissant (`-SoloLista`, `-Force`) et créer l'utilisateur et le mot de passe du panneau par `/control/install/configure`, sans navigateur.
- **Mot de passe en dehors des journaux**: `instalar-todo.log` ne contient plus le mot de passe du panneau. Il n'est stocké qu'à `C:\AdGuardHome\PANEL-CREDENCIALES.txt` et `config\.env`.
- **`LEEME-PRIMERO.txt`** avec 4 étapes d'installation à l'intérieur du paquet.

## 🔎 Nouvelles du 2.2.8 - `test_fortress.ps1` sans administrateur

- **Essai d'élévation automatique (`scripts/test_fortress.ps1`)**: s'il n'est pas exécuté en tant qu'administrateur, il est réédité dans une fenêtre surélevée avec UAC (`-NoExit` pour préserver le résultat) et se termine avec le code 1. si l'UCA est annulé, expliquez comment l'exécuter (`COMPROBAR.cmd` ou PowerShell en tant qu'administrateur).
- **Sans fausse autorisation**: plus tôt, l'ACL de `C:\AdGuardHome` a provoqué "Accès refusé" aux contrôles 14, 16, 20, 21 et 23 (21 / 28), même si l'équipement était correct. Check 16 utilise `$env:FORTRESS_DIR` (par défaut `C:\AdGuardHome`) et `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Vérifier**: `test_fortress.ps1` 28 / 28 en haute, `integrity-check.ps1 -Verify` 49 fichiers inchangés et collecteur régénéré (`-Create`). Détail dans `CHANGELOG.md` et `AUDITORIA.md` H8.

## Nouvelles de 🔎 du 2.2.7 - Snort fort et manager complet

- **55 règles locales (`config/local.rules`, `extras/snort/local.rules`)**: 23 nouvelles règles (`SID 1000090` – `1000112`) contre la force brute SSH / RDP, les scanners ICMP et les inondations, à distance de l'extérieur du LAN, Telnet / FTP / SMB / RDP / VNC / SSDP vers Internet, les ports backdoor / C2 (`1337, 4444, 4445, 6667, 31337`), haute infiltration ICMP, utilisateurs-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) et téléchargements `.exe` / `.ps1` / `.bat` par HTTP.
- **moins faked Positif**: `HOME_NET` comprend `224.0.0.0/4` multicast local Le LAN SSDP / UPnP (`239.255.255.250:1900`) arrête de marquer `1000100`. Tous les nouveaux DI ont `event_filter` par origine (60 ou 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: programme console avec 12 options (status, alertes, règles et recherche par SID, configuration, vérification, service, rotation, notifications ntfy, intégrité, rapport complet, tâches et aide détaillée) et mode direct `-Opcion N` pour l'automatisation.
- **vérifié à chaud**: `snort -T` avec 55 règles, tournage réel de `1000090`, `1000101`, `1000105` et `1000110`, gestionnaire testé et `verify_snort.ps1` 28 / 28.

## 🔎 Nouvelles du 2.2.3 - Snort 2.9.x Natif de Win64 IDS

- **Automatisé (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x configurer Win64 en mode passif sur l'adaptateur LAN physique via**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coexistant avec `WinDivert` (GoodbyeDPI) sans interférer avec le port `53`.
- **27 règles locales (`SID 1000001` – `1000081`)**: ils détectent des domaines surveillés, des pings CRI au LAN, des scans Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) et RDP (`:3389`), DNS / DoT hors AdGuard / Tor trafic mDNS / LLMNR / NBT-NS et attaque WPAD.
- service persistant, pousser DPAPI / Tor et rotation (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`): Service NSSM `SnortIDS`, surveillance automatique à Watchdog, rotation `alert.ids` et informations `ntfy` avec chiffrement DPAPI via Tor SOCKS5 (`127.0.0.1:9050`) avec limitation de taux et désinfection IP interne.
- **1-cliquez sur vérifier et effacer la version**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) et `revert_snort.ps1`. Un guide complet de [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.fr.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Nouveau 2.2.0 - Cryptographie et chaîne d'approvisionnement

- **Bridge DoH / Tor sans impression + *EDNS0 pavage* (`scripts/doh-tor-bridge.js`)**: supprime le `User-Agent` unique, remplit les paquets DNS de 128 octets (RFC 8467) et tourne les circuits SOCKS5 toutes les 10 minutes avec `IsolateSOCKSAuth`.
- Contrôle **`9051` authentifié (`CookieAuthentication 1`)**: bloquer les requêtes locales non privilégiées vers Tor alors que `watchdog.ps1` et `tor-bridges.ps1` authentifient automatiquement par cookie / mot de passe.
- **DoQ (`853/UDP`) et public DoH (`443`)**: des règles coordonnées sur Windows Firewall et `nftables` (et temporairement désactivées par `failsafe-dns.ps1` en cas d'urgence).
- **`.env` Secrets avec Windows DPAPI (`scripts/protect-env-secrets.ps1`)** et `ai_dns_guard.js` à Gemini consultations acheminées par Tor SOCKS5 (`AI_USE_TOR=1`, *a échoué-fermé*).
- **Intégrité Authenticode + CI /**blindé Version: signature de validation aux binaires critiques, actions définies par SHA immuable,**CodeQL**JS et**SLSA Provenance** dans les versions.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Nouvelles de 2.1.0 - Chargement du réseau et du Tor

- **Puente Tor assisté (`scripts/tor-bridges.ps1`)**: détecte le bloc Tor
`ControlPort 9051` (migration impossible avec `-EnsureControl`) ou dysfonctionnements
et appliquer `snowflake` ou `obfs4` après validation avec
Les copies `tor.exe --verify-config` et `.bak-bridges-*`. Réversible avec `-Undo`.
- **Retraite en amont (`scripts/rotate-upstream.ps1`)** vérifiée: Essai
résolution et DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` et
`127.0.0.1:5335` avant de changer la demande `UPSTREAM_ROTATION=1` à
`config/.env` (tâche quotidienne `AdGuardHome_Fortress_UpstreamRotate` à 04: 00),
Valide inchangée YAML + `--check-config` et réinitialise automatiquement en cas d'échec
après vérification au port 53.
- **Opt-in extérieur (`scripts/fortress-alerts.ps1`)**: notifier au sujet de `ntfy`
(`https://` ou `http://127.0.0.1` / `localhost`) ou Télégramme (TLS 1.2 +) si
le pipeline descend ou Failsafe tombe en urgence. Envoie juste du matériel, niveau,
code, définir le message et le temps UTC (jamais les domaines ou les demandes) avec un
Fréquence `ALERT_MIN_INTERVAL`.
- **Fuite anti- Linux avec `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` avec UID numérique Tor (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` et `--status`.

Clés optionnelles ajoutées à `config/.env` (migrant automatiquement par
installateur sans écraser les valeurs existantes): `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` et `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Risques connus et limites d'exploitation

Avant de déployer la forteresse dans des environnements de production ou des stations de jeux quotidiennes, tenir compte des aspects techniques suivants:

1. **Impact de GoodbyeDPI / WinDivert sur les antiquités et les EDR**:
   - GoodbyeDPI utilise le pilote de filtrage [WinDivert](https://reqrypt.org/windivert.html) au niveau du noyau.
   - Certains systèmes anti-trap de jeux vidéo modernes (par exemple: *Vandard*, *Easy Anti-Cheat*, *BattlEye*) ou les solutions EDR d'entreprise peuvent détecter la présence ou l'injection de paquets WinDivert comme une activité anormale ou des conflits de crochets. Si vous éprouvez des incompatibilités, vous pouvez interrompre ou désinstaller le service GoodbyeDPI sans affecter la résolution DNS locale par Tor.
2. **Latence de résolution initiale DNS par Tor**:
   - Les consultations DNS passant par les trois sauts du réseau Tor connaissent une latence typique entre **200 ms et 800 ms** lors de la première consultation (cache miss).
   - Néanmoins, avec le **Caché Optimist à RAM**(32 Mo / 100 000 + logs), les consultations après-communes sur le domaine sont réglées instantanément à**0 ms**, rafraîchissant en arrière-plan sans pénaliser l'expérience de navigation de l'utilisateur.
3. **TLDS à risque élevé (`.zip`, `.mov`, etc.)** blocage préventif:
   - La configuration par défaut bloque les domaines utilisant les TLDS souvent associés à des campagnes de phying et d'extension de fichiers (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, etc.). Si vous devez avoir accès à un site d'entreprise légitime sous ces TLD, vous pouvez ajouter une règle d'exception à `Filtros -> Reglas personalizadas` sur la AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **Université et réseaux d'entreprises, portails captifs et VPN**:
   - Sur le campus ou les entreprises, le Failsecure voit le port local `127.0.0.1:53` vivant et maintient un port extérieur `53` verrouillé alors qu'un *Split-DNS* ou un *Kill-Switch* avec PAM et `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Voir le diagnostic détaillé et comment vivre ou arrêter avec [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.fr.md#utilisation-dans-les-universités-les-lieux-de-travail-et-avec-vpn) proprement.

---

## Structure du répertoire 📁

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Documentation officielle et complète

Toute la documentation technique est disponible sur le site Web du **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officier**:

* 📖 **[Manuel principal complet de Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Philosophie, modèle de menace, diagrammes et configuration complète.
* 🏛️ **[Architecture et flux de données](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Diagramme de séquence temporaire, cache optimiste RAM et cycle de paquets.
* 🔒 **Crypographie [DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Chaîne de confiance (KSK / ZSK / RSIG) et neutralisation de l'enlèvement par les FSI.
* 🛠️ **[Final Port 53 solution à Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` inverse ingénierie, `IcsDnsEnabled` utilisation et arbitrage de socket.
* 🤖 **[Sentinelle AI et circulation des sièges](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: L'algorithme Entropy de Shannon pour la DGA, les balises C2 et le jeu aléatoire (20-55s).
* 🎯 **[Listes immobilières et Feds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Répertoire de listes actives, syntaxe avancée et flux dynamiques (URLhaus / ThreatFox).
* 🌐 **[Navigation et](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Client encryplé Bonjour (ECH), désactivation de LLMNR, NetBIOS et WPAD sur Windows.
* 🔎 **[Snort 2.9.x IDS Natif de Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Intégration passive avec Npcap et WinDivert, 55 règles locales, gestionnaire de consoles, alertes `ntfy` utilisant Tor et reversion.
* 📡 **[Intégration au routeur et aux appareils mobiles](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Protection de l'ensemble du réseau local (télévisions intelligentes, mobiles, consoles) et du VPN mobile (WireGuard / Tailscale).
* ⚡ **[Points de repère et essais de performance](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Prêt en 0 ms avec cache optimiste, impact mémoire (< 180 Mo) et scripts de test.
* 🚨 **[Opérations et reprise après sinistre](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Procédures d'entretien, rotation de Tor et jeux avec incident.
* 🏫 **Réseau universitaire [, VPN et](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connexion Cortes: Un diagnostic de campus complet (*eduroam*), portails captifs, VPN + DNS et autres coupures réseau.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 tests indépendants et destructeurs pour prouver que toute protection agit vraiment.

---

## Projet de soutien 💚 (Révolution)

Le projet est et continuera d'être open source sous licence MIT. Si ça dépend de toi
utile, vous pouvez donner directement à mon compte Revolut, sans magasins, licences
et commandes par les moyens suivants:

**https://revolut.me/jpscalero**

Le bouton **de GitHub Sponsor** utilise le lien indiqué à
[`.github/FUNDING.yml`](.github/FUNDING.yml). Pas de catwalk, pas de chariot,
ou renseignements sur le client: Le don est fait à Revolut et ce dépôt n'est pas
Il n'a rien.

## 🧭 Chaînes officielles (toutes à GitHub)

| Quoi? | où |
|---|---|
| Code et documentation | Ce dépôt et [`docs/`](docs/) |
| Charges | [Réactions](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Soutien communautaire | [Questions](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Subventions | [Revolut](https://revolut.me/jpscalero) |

Pas de site externe: couverture, documentation technique et développements
Ils vivent à Readme, `docs/` et GitHub.

## 👤 Auteur
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licence et politiques
* **Licence**: Licence MIT. Consultez le fichier [LICENSE](LICENSE) pour plus de détails.
* **Historique des changements de**: Vérifiez [CHANGELOG.md](CHANGELOG.fr.md).
* **Sécurité et rapports**: Vérifiez [SECURITY.md](SECURITY.fr.md).
* **Guide de contribution:** Vérifiez [CONTRIBUTING.md](CONTRIBUTING.fr.md).

---

## 🧭 État et phases du projet

| Phase | Contenu | État |
|---|---|---|
| 1. Professionnalisme | CI (PowerShell, Noeud, config, secrets, docs), numéros et modèles PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Corrections concernant la production | Réseau Failsecure, `config/.env` ACL, SHA256 noeud portable, `.cmd` / `.vbs` pichet et sans boucles | ✅ |
| 3. Confidentialité et durcissement | `AI_MODE`, Isolation du circuit Tor, Pare-feu 853 / mDNS, navigateur DoH, Suite de 27 tests | ✅ |
| 4. Fonctionnement | Désinstaller avec runback, tests non réseau, `-DryRun` à l'installateur, Docker / profil Linux + `nftables` | ✅ |
| 5. Indépendance et protection | Unbound récursif, profils DNS, rotation contrôlée, ponts Tor, alertes opt-in, couche anti-manipulation et intégrité SHA256 | ✅ |

## 🔒 Confidentialité sentinelle: Mode AI

La sentinelle doit voir des domaines pour détecter DGA et battre, et c'est mauvais avec
La promesse de la vie privée. `AI_MODE` s'engage explicitement:

| Mode | Qu'est-ce qui se passe avec l'équipement | Détection | Utilisation recommandée |
|---|---|---|---|
| `off` | Rien. | Heuristique locale | Confidentialité maximale |
| `local` | Rien (modèle à `127.0.0.1:11434`) | Modèle local | avec suffisamment de GpU / RAM |
| `aggregate` *(par défaut)* | Hash avec sel + entropie, longueur et TLD | Moyenne | Voie quotidienne |
| `full` | Domaine complet vers Gemini | Élevée | Dépuration |

## Vérification 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Vérification 2026-11-28:** ont été corrigés le battement du coeur / ACL du chien de garde,
> accès à NetBIOS multiple, exceptionnel et renforcement des tests DNS.
> Résultat final: **23 / 23**. Rapport complet, causes profondes et limites du DNS
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.fr.md).
>
> Avec les règles anti-évasion d'aujourd'hui, DNS ne résout pas et
> l'état fonctionnel est `127.0.0.1` et le Failsecure le maintient. Ne pas désactiver
> Port non sécurisé ou ouvert 53 sans révision du modèle de menace.

## 🆘 Si quelque chose échoue

1. **Sans Internet après un changement de**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Sans Résolution Générale**: Examiner le mode d'urgence `failsafe.log` laisser DNS public.
3. **Retour vers** complètement: `scripts\uninstall_fortress.ps1` (préserve les données sauf `-RemoveData`).
4. Un guide complet pour [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.fr.md).

## 📚 Documentation

| Numéro | Contenu |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.fr.md) | Installation à partir de zéro pour les débutants |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.fr.md) | Accueil / Pro / Éducation / Entreprise, modules et Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.fr.md) | Conception et débit des données |
| [docs/LIMITS.md](docs/LIMITS.fr.md) | Ce qui ne protège PAS la forteresse |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.fr.md) | Modèle de menace |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.fr.md) | Défis typiques et solutions |
| [docs/ANALYZER.md](docs/ANALYZER.fr.md) | Analyseur en temps réel et réparations |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.fr.md) | Carte routière d'architecture complète (`2.2.1 → 5.0.0`) avec critères de sortie |
| [docs/LINUX.md](docs/LINUX.fr.md) | Profil Linux / Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.fr.md) | Intégration naturelle de Snort 2.9.x IDS Win64, règles locales, alertes Tor / `ntfy`, vérification et réversion en 1 clic |
