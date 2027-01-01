# 🛡️ AdGuard Home + Tor Forteresse de Confidentialité DNS & XDR Local

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Version actuelle : 3.0.0** — Plateforme unifiée de **Confidentialité DNS, Contournement Anti-Censure, IA/XDR 100 % Local et NIDS Périmétrique** pour Windows 11/10 (avec profil Linux/Docker) : AdGuard Home + Tor SOCKS5/DNSPort + Unbound Récursif + GoodbyeDPI + **AI DNS Sentinel (18 signaux + baseline + feedback)** + **Fortress XDR Local v4.5.2 (4 modèles ONNX + LLM 8B à la demande + Sysmon natif `wevtapi.dll` + JA4 en streaming + DNS Bypass + Memscan HVCI + Graphe Kill-Chain)** + **Snort IDS (76 règles)** + Watchdog Auto-Réparateur v3.1. **174 tests automatisés** (`140` guard + `11` IA + `3` admin + `20` pytest XDR) et **29/29 vérifications en direct**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.fr.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.fr.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20R%C3%A8gles%20Locales-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.fr.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Première visite ?** Suivez le **[Guide d'installation facile](docs/INSTALACION-FACIL.fr.md)** ou double-cliquez sur [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd) : il télécharge AdGuard Home, Tor Expert Bundle et GoodbyeDPI avec vérification SHA-256 et Authenticode, crée votre utilisateur du panneau sans exposer de mots de passe en CLI et rend toute la forteresse opérationnelle en une seule étape.

> [!IMPORTANT]
> **Deux versions compatibles pour Snort IDS :** Le noyau DNS + XDR est publié ici ; **Snort IDS** dispose en outre de son propre dépôt ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) pour les déploiements autonomes. Dans ce dépôt, Snort est intégré avec **76 règles vérifiées**, des notifications `ntfy` chiffrées par DPAPI via Tor et une corrélation directe avec **Fortress XDR**.

---

## 🏛️ Architecture en 6 Couches (v3.0.0)

> 📖 Conception formelle, invariants fail-closed et flux complets dans [docs/ARCHITECTURE.fr.md](docs/ARCHITECTURE.fr.md) et sur le [Wiki Officiel](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Poste Windows 11 / 10 (Loopback Zéro Fuite)"]
        Apps["🌐 Navigateurs + Applications<br/>(DoH natif/WebRTC désactivés)"]
        Decoy["🎲 DNS Leurre (decoy_dns.js)<br/>Bruit CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 cache 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>Cache RAM 32 Mo · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Couche IA DNS + Fortress XDR v4.5.2 (100% Local)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 signaux · Baseline · Feedback HMAC"]
            XDR["🧬 API Fortress XDR (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA paresseux"]
            Sensors["📡 Capteurs Natifs en Direct<br/>Sysmon wevtapi.dll · JA4 tshark streaming<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Graphe Temporel + LLM 8B à la Demande<br/>Foundation-Sec-8B + Avocat du Diable (0 MiB VRAM repos)"]
            Sentinel <-->|Jeton Bearer| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Résilience et NIDS Périmétrique"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analyseur 1 min + Gardien 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 règles)<br/>DoH Bypass · Tunneling · C2 · Latéral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervise et Répare| AGH
        Watchdog -.->|Supervise et Répare| Snort
    end

    subgraph Transport ["🧅 Anonymat et Contournement DPI"]
        Bridge["🔌 Pont DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Récursif (127.0.0.1:5335)<br/>Profil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Segmentation TCP · Obfuscation SNI"]
    end

    subgraph External ["🌍 Internet / Réseau Tor"]
        Resolvers["🔒 Quad9 Principal + Cloudflare Secours (DoH)<br/>+ Serveurs Racines DNSSEC (profil privacy)"]
        Onion["🧅 Services Cachés .onion"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Alertes DPAPI via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Piliers Techniques de v3.0.0

| Couche | Composants | Garanties vérifiées |
| :--- | :--- | :--- |
| **🧅 Plan DNS Blindé** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profils (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotation `IsolateSOCKSAuth`, `CookieAuthentication 1`, blocage WFP de DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et des IP DoH connues sur `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 signaux locaux (DGA, phishing/homoglyphes, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC salé, allowlist respectée lors du triage, caviardage strict hors `AI_MODE=full` et quarantaine atomique avec rollback. |
| **🧬 Fortress XDR Local v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | API loopback `127.0.0.1:18443` avec jeton Bearer 256 bits, **4 moteurs ONNX**, **400 règles Sigma**, **YARA paresseux** (TTL 120 s), lecteur **Sysmon natif `wevtapi.dll`** (zéro sous-processus PowerShell), **JA4 en streaming** (`tshark`), détecteur **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX** compatible HVCI, **Graphe Temporel** anti-FP et **LLM 8B à la demande** avec consensus **Avocat du Diable**, nettoyage automatique des orphelins et **0 MiB de VRAM au repos**. |
| **🔎 Snort IDS Périmétrique** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 règles locales ASCII** validées par `snort -T` (contournement DoH TCP/UDP/SNI, tunneling DNS, fuites `.onion`, C2 Cobalt Strike/Sliver/IRC, mouvement latéral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` anti-bruit, ACL par portées et alertes `ntfy` DPAPI via Tor en mode fail-closed. |
| **🐕 Auto-Réparation et Durcissement** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 gradué, failsafe fail-closed par défaut, analyseur temps réel toutes les 60 s, arbitrage sûr du port 53 (`IcsDnsEnabled=0`), purge automatique des ACE résiduelles (`S-1-5-21-...`), désactivation LLMNR/NetBIOS/WPAD/SMBv1, manifeste SHA-256 + Authenticode et profils par édition Windows. |
| **🔬 Qualité, CI et Chaîne Logistique** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 tests automatisés**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Archive Release + `gitleaks` historique complet + Docs/12 langues/Mermaid/liens), **CodeQL v4 (JavaScript + Python)** et Releases avec **SLSA Build Provenance**. |

---

## 🚀 Déploiement Rapide (Windows 11 / 10)

### Option A — Installation automatique en 1 double-clic (recommandée)

1. Téléchargez le paquet vérifié depuis [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (ou `git clone`).
2. Décompressez et double-cliquez sur [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. L'assistant télécharge les composants avec vérification **SHA-256 + Authenticode**, configure AdGuard Home par API sans exposer de mots de passe en CLI (`PANEL-CREDENCIALES.txt` est créé avec une ACL restreinte), déploie la forteresse et propose d'intégrer Snort IDS.

### Option B — Déploiement avancé via PowerShell (Administrateur)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Forteresse DNS (profils : tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Facultatif) Résolveur récursif autonome Unbound (profil privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Facultatif) Snort IDS passif (76 règles + ntfy DPAPI via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Facultatif) Fortress XDR Local (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Pour Linux (Docker durci `read_only` + `nftables` anti-fuite IPv4/IPv6) : consultez [docs/LINUX.fr.md](docs/LINUX.fr.md).

---

## 🧬 Fortress XDR Local (v4.5.2)

Le répertoire [`fortress-xdr/`](fortress-xdr/README.txt) contient l'intégralité du code source du moteur XDR local sans aucune dépendance cloud (les modèles binaires `.onnx`/`.gguf` et bases SQLite sont entraînés ou téléchargés localement dans `C:\FortressXDR\` via les scripts de `fortress-xdr/training/` et `xdr_intel_updater.py`, jamais versionnés dans le dépôt) :

- **Latence et empreinte vérifiées en production :** démon ~15–85 Mo de RAM au repos, inférence ONNX < 10 ms sur CPU, **0 MiB de VRAM au repos** (le LLM `Foundation-Sec-8B` ne se charge qu'à la demande lorsqu'un événement dépasse `LLM_MIN_CPU_SCORE` ou déclenche une Kill Chain, puis se décharge automatiquement après 60 s d'inactivité avec nettoyage des processus orphelins).
- **Red Team vérifié (LLM réel) :** `0/520` faux positifs, `98,64 %` de détection DGA (`100 %` dictionnaire), `100 %` tunneling DNS, `100 %` phishing, `100 %` DNS Bypass, `20/20` Kill Chains et `20/20` consensus avec l'Avocat du Diable.
- **Mode sûr par défaut (`DRY_RUN=1`) :** audite, corrèle et génère alertes et incidents sans interrompre de processus critiques ni rompre la connectivité DNS.
- **Intégrité fail-closed :** `xdr_integrity.py` vérifie le SHA-256 de chaque modèle `.onnx` et `.gguf` par rapport au manifeste avant son chargement.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Règles Locales)

Intégration passive via **Npcap** coexistant avec `WinDivert` (GoodbyeDPI) sans toucher au port `53`. Dans `v3.0.0`, le jeu [`config/local.rules`](config/local.rules) passe de **56 à 76 règles vérifiées** avec `snort -T` :

- **Anti-fuite DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`) :** détecte les fuites UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, le **DoH direct TCP/UDP `443`** vers Cloudflare/Google/Quad9/OpenDNS, les SNI DoH publics, les requêtes DNS UDP surdimensionnées (`dsize:>200`, tunneling) et les fuites `.onion` hors Tor.
- **C2, Backdoors et Mouvement Latéral (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`) :** balayages Nmap (SYN/FIN/XMAS/NULL/Payload), force brute SSH/RDP/SMB, ports C2 classiques et modernes (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), C2 IRC (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) et Kerberos/LDAP (`88/389/636`).
- **LOLBins, Téléchargements Dangereux et LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`) :** mDNS/LLMNR/NBT-NS, attaques WPAD (`/wpad.dat`), User-Agents `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, téléchargements HTTP `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` et rafales NTP (`:123`).

Détails complets, gestionnaire interactif (`GESTOR_SNORT.cmd`), validation (`COMPROBAR_SNORT.cmd`) et désinstallation (`revert_snort.ps1`) dans [SNORT_WINDOWS_INTEGRATION.fr.md](SNORT_WINDOWS_INTEGRATION.fr.md).

---

## 🪟 Compatibilité par Édition de Windows et Réseau

| Édition | Profil appliqué | Couverture automatique |
| :--- | :--- | :--- |
| **Home** | Basique | Noyau DNS/Tor/Unbound/pare-feu/failsafe/watchdog/analyseur |
| **Pro** | Avancé | Tout le profil Home + journalisation pare-feu/client DNS, audit Defender (ASR/NP/CFA), App Control, BitLocker et Hyper-V/Sandbox |
| **Education** | Éducation | Tout le profil Pro + AppLocker, Credential Guard et Application Guard (lecture seule) |
| **Enterprise** | Entreprise | Tout le profil Education + rapport consolidé `edition-hardening.report.json` |

Fonctionne sur **Ethernet, Wi-Fi et cartes virtuelles** : tous les adaptateurs non-loopback disposant d'une IP fixent IPv4 `127.0.0.1` (et `::1` lorsque la pile IPv6 est active). Consultez [docs/EDICIONES-WINDOWS.fr.md](docs/EDICIONES-WINDOWS.fr.md) et [docs/DNS-ALL-INTERFACES-2026-11-28.fr.md](docs/DNS-ALL-INTERFACES-2026-11-28.fr.md).

---

## 🧪 Vérification, Diagnostic et Suite de Tests

```powershell
# Diagnostic complet en direct (29 contrôles, élévation UAC automatique)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Diagnostic Snort IDS et gestionnaire interactif à 12 options
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Analyseur temps réel (une passe manuelle)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suites automatisées du dépôt (174 tests)
npm test                   # 140 tests noyau, pont DoH, watchdog et régressions
npm run test:ai            # 11 tests IA DNS (features, baseline, feedback, guard)
npm run test:admin         # 3 tests élevés d'ACL et santé sous Windows
npm run test:xdr           # 20 tests pytest pour Fortress XDR v4.5.2
npm run lint:ps            # 71 scripts .ps1 avec syntaxe valide et BOM UTF-8
npm run validate:config    # Invariants YAML + confidentialité + anti-fuite
```

Tests négatifs indépendants (*Zero-Trust* contre `8.8.8.8`/`853`, `dnssec-failed.org`, sortie Tor réelle, `alert.ids` et intégrité SHA-256) dans [docs/VERIFICACION-CERO-CONFIANZA.fr.md](docs/VERIFICACION-CERO-CONFIANZA.fr.md).

---

## 🔒 Confidentialité de la Sentinelle : `AI_MODE`

| Mode | Ce qui quitte le poste | Moteur principal | Usage recommandé |
| :--- | :--- | :--- | :--- |
| `off` | **Rien** | Heuristiques locales + 18 features | Confidentialité absolue sans XDR |
| `local` | **Rien** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + LLM 8B)** | **Protection maximale + zéro cloud** |
| `aggregate` *(défaut)* | Uniquement hash HMAC salé + métriques statistiques | Heuristiques + XDR local si actif | Usage quotidien équilibré |
| `full` | Domaine complet (via Tor si `AI_USE_TOR=1`) | Analyse approfondie en débogage | Tests contrôlés uniquement |

---

## 🗺️ Feuille de Route Directrice et Recherche Approfondie (`v3.1 → v5.0`)

La recherche d'évolution du projet s'articule autour de **5 Jalons (Milestones)** et **28 Issues RFC techniques (`#6`–`#33`)** sur GitHub couvrant 6 axes :

- **IA et Fortress XDR (`area:ai-xdr`, `#6`–`#11`) :** GNN GraphSAGE ONNX sur le graphe temporel, 4 adaptateurs QLoRA GGUF signés, entraînement adversarial + Conformal Prediction, Active Learning + RAG vectoriel local, détection avancée d'injection (Sleep Mask / NTDLL) et auto-réponse graduelle réversible.
- **Serveur DNS et Cryptographie (`area:dns-privacy`, `#12`–`#19`) :** sharding multi-DoH HMAC avec circuits Tor disjoints, **ODoH (RFC 9230)** sur Tor, épinglage **SPKI + TLS Post-Quantique `X25519MLKEM768` (RFC 10024)**, anti-rebinding dans le pont DoH, fermeture SMHNR + surveillance Event Log 4946–4948, Portail Captif à fermeture automatique stricte, ECH de bout en bout et DNS leurre 2e génération.
- **Snort IDS et NIDS Nouvelle Génération (`area:snort-ids`, `#20`–`#24`) :** batterie PCAP hors ligne pour les 76+ règles, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Passerelle) avec JA4 natif + EVE JSON → XDR**, corrélation bidirectionnelle Snort ↔ XDR ↔ AdGuard et outil de mise à jour des flux communautaires via Tor avec `snort -T` fail-closed.
- **Noyau, Anti-Forensique et Compartimentation (`area:kernel-hardening`, `#25`–`#28`) :** killswitch WFP `default-deny`, moteur **Arti (Rust) + Vanguards + CGO**, horloge anonyme NTS/`sdwdate` + NCSI passif + suppression `hiberfil.sys`, et passerelle Hyper-V de type Whonix + profil amnésique RAM-only.
- **Chaîne Logistique et Observabilité (`area:supply-chain` / `area:observability`, `#29`–`#33`) :** comptes `NT SERVICE`, PowerShell `AllSigned` + manifeste HMAC-DPAPI, SBOM CycloneDX + builds reproductibles + OpenSSF Scorecard ≥ 9.0, fuzzing continu DNS/SOCKS5/XDR, Tableau de Bord Web loopback `127.0.0.1` + Prometheus et parité Linux `systemd` + eBPF + OpenWrt VLAN.

Consultez tous les détails dans [docs/ROADMAP-5.0.0.fr.md](docs/ROADMAP-5.0.0.fr.md), les [Issues RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) et la page Wiki [Feuille de route, Recherche et Projets](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Pour synchroniser le tableau GitHub Projects v2 avec les 28 issues après `gh auth refresh -s project,read:project`, exécutez `tools/sync-github-project.ps1`.

---

## ⚠️ Risques Connus et Limites Opérationnelles

1. **GoodbyeDPI (`WinDivert`) et anti-triches/EDR :** certains anti-triches noyau (*Vanguard*, *EAC*, *BattlEye*) peuvent entrer en conflit avec `WinDivert64.sys` ; vous pouvez arrêter `GoodbyeDPI` sans perdre le DNS sur Tor ni Fortress XDR.
2. **Latence à froid sous Tor :** le premier défaut de cache sur 3 sauts prend `200–800 ms` ; le cache optimiste de 32 Mo en RAM absorbe les répétitions en **0 ms**.
3. **TLD à haut risque :** `.zip`, `.mov`, `.country`, etc. sont bloqués par défaut ; ajoutez des exceptions ciblées (`@@||exemple.zip^`) si besoin.
4. **Réseaux universitaires, portails captifs et VPN :** consultez [docs/TROUBLESHOOTING.fr.md](docs/TROUBLESHOOTING.fr.md) et la cartographie des limites réelles dans [docs/LIMITS.fr.md](docs/LIMITS.fr.md).

---

## 📁 Structure du Dépôt

```text
adguardhome-tor-dns-fortress/
├── config/                     # Modèles AdGuard, Tor, Unbound, Snort (76 règles), PSL et .env.example
├── scripts/                    # Installateur, pont DoH/Tor, AI DNS Sentinel (5 modules), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Moteur XDR Local v4.5.2 (14 modules Python, Sysmon XML, entraînement ONNX/QLoRA, Red Team, 20 tests)
├── launchers/                  # Lanceurs silencieux .vbs sans résolution risquée du PATH
├── extras/snort/               # Wrappers, règles synchronisées et filtres event_filter (threshold.append)
├── tests/                      # 140 tests guard + 11 IA + 3 admin + fixtures PowerShell
├── tools/                      # Validateurs CI (i18n, liens, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Conteneurs Linux durcis (read_only, cap_drop ALL, loopback uniquement)
├── docs/                       # Architecture, Modèle de Menaces STRIDE, Roadmap v5.0, Limites, Guides (12 langues)
├── .github/                    # CI 7 jobs, CodeQL v4 (JS + Python), Release SLSA, modèles Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Déploiement 1-Clic vérifié par SHA-256 et Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Officiel et Documentation (12 Langues)

Toute la documentation encyclopédique mise à jour pour **v3.0.0** réside sur le **[Wiki Officiel GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)** :

| Document dans le Dépôt | Page sur le Wiki | Contenu |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.fr.md](docs/INSTALACION-FACIL.fr.md) | [Guide d'installation 1-Clic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Déploiement pas à pas pour débutants et utilisateurs avancés |
| [docs/ARCHITECTURE.fr.md](docs/ARCHITECTURE.fr.md) | [Architecture et Flux de Données](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologie en 6 couches, profils DNS, XDR et anti-altération |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local et IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon natif, JA4 streaming, DNS Bypass et Memscan |
| [SNORT_WINDOWS_INTEGRATION.fr.md](SNORT_WINDOWS_INTEGRATION.fr.md) | [Snort IDS Natif Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 règles, Npcap + WinDivert, `ntfy` DPAPI/Tor et gestionnaire |
| [docs/THREAT-MODEL.fr.md](docs/THREAT-MODEL.fr.md) | [Vérification Zéro Confiance](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matrice STRIDE/LINDDUN, actifs protégés et tests destructifs |
| [docs/ROADMAP-5.0.0.fr.md](docs/ROADMAP-5.0.0.fr.md) | [Roadmap, Recherche et Projets](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 Issues RFC (`#6`–`#33`) et 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.fr.md](docs/TROUBLESHOOTING.fr.md) | [Runbook et Reprise d'Activité](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Récupération, campus/VPN et diagnostic forensique |
| [docs/LIMITS.fr.md](docs/LIMITS.fr.md) | [Benchmarks et Performances](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Périmètre protégé, hors champ et mesures réelles |
| [docs/ANALYZER.fr.md](docs/ANALYZER.fr.md) | [Sentinelle IA et Trafic Leurre](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | Analyseur 1 min, entropie DGA, baseline et trafic leurre |
| [docs/WINDOWS_PORT_53_FIX.fr.md](docs/WINDOWS_PORT_53_FIX.fr.md) | [Solution Port 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Neutralisation réversible de `SharedAccess` / ICS |

---

## 🆘 En Cas de Problème

1. **Plus d'Internet après un changement :** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Consulter l'état et les réparations automatiques :** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Vérifier la santé du XDR local :** interrogez `GET http://127.0.0.1:18443/v1/health` avec le jeton Bearer issu de `C:\FortressXDR\config\api.token`.
4. **Retour arrière complet :** `scripts\uninstall_fortress.ps1` (conserve les données sauf avec `-RemoveData`) et `revert_snort.ps1` pour Snort.

---

## 💚 Soutenir le Projet et Licence

Projet 100 % open source sous [Licence MIT](LICENSE). S'il vous est utile, vous pouvez le soutenir directement sur **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Auteur :** [@jpscalero](https://github.com/jpscalero)
- **Politiques :** [CHANGELOG.fr.md](CHANGELOG.fr.md) · [AUDITORIA.fr.md](AUDITORIA.fr.md) · [SECURITY.fr.md](SECURITY.fr.md) · [CONTRIBUTING.fr.md](CONTRIBUTING.fr.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
