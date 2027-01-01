# 🛡️ AdGuard Home + Tor Forteresse de Confidentialité DNS & XDR Local

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Version actuelle : 3.0.0** — Classé **du plus simple (3 clics, sans connaissances informatiques) au plus approfondi** (Architecture en 6 couches, Snort IDS 76 règles, Fortress XDR Local v4.5.2 avec 4 ONNX + LLM 8B et Feuille de Route de 5 Projets / 28 Issues RFC). **174 tests automatisés** et **29/29 vérifications en direct**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.fr.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.fr.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20R%C3%A8gles%20Locales-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.fr.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Niveau 1 — Basique : Démarrez en 3 Clics (Sans Connaissances Informatiques)

### Que fait ce projet en termes simples ?
1. **Supprime les publicités, traceurs et sites malveillants** sur tout votre ordinateur (navigateurs et logiciels).
2. **Cache à votre opérateur Internet les sites que vous consultez**, en envoyant les requêtes DNS chiffrées via Tor sans ralentir vos vidéos, jeux ni téléchargements.
3. **Se surveille et se répare tout seul**, et vous pouvez le vérifier ou le désinstaller à tout moment d'un double-clic.

### Installation ultra-simple (3 étapes à la souris, zéro commande)

1. **Téléchargez le pack :** ouvrez **[Releases (Dernière version v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** et cliquez sur `fortress-v3.0.0.zip` (ou cliquez sur le bouton vert **`Code` → `Download ZIP`** ci-dessus).
2. **Décompressez le dossier :** clic droit sur le fichier ZIP → **`Extraire tout...`** → cliquez sur **`Extraire`**.
3. **Double-cliquez sur [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd) :** lorsque Windows demande si vous autorisez les modifications, cliquez sur **`Oui`** et patientez quelques minutes.

> [!TIP]
> **Vous n'avez jamais utilisé GitHub ni PowerShell ?** Lisez le **[Guide d'Installation Facile étape par étape](docs/INSTALACION-FACIL.fr.md)** ou ouvrez [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). L'installateur télécharge tout depuis les sites officiels en vérifiant la signature numérique et le SHA-256, crée votre tableau de bord sur `http://127.0.0.1:3000` et enregistre votre mot de passe en toute sécurité dans `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort et Fortress XDR sont facultatifs** (si vous répondez non, tout le reste fonctionne à l'identique).

### Vos 5 boutons en 1 clic (sans console)

| Fichier | Ce qu'il fait d'un double-clic |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Installe et configure tout automatiquement à partir de zéro |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Vérifie que la forteresse est active à 100 % (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Annule toutes les modifications et laisse Windows exactement tel qu'il était |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Vérifie le détecteur d'intrusion Snort IDS (uniquement si activé) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Ouvre un menu simple à 12 options pour gérer Snort |

### Compatibilité Windows et Réseau (automatique)

Fonctionne sous **Windows 10 et Windows 11 (64 bits)** en **Wi-Fi ou câble Ethernet**. L'installateur détecte automatiquement votre édition de Windows et n'applique que ce qui est compatible :

| Édition | Profil appliqué | Ce qu'elle active automatiquement |
| :--- | :--- | :--- |
| **Home** | Basique | Noyau complet DNS + Tor + Unbound + pare-feu + failsafe + watchdog + analyseur |
| **Pro** | Avancé | Tout ce qui est dans Home + journalisation pare-feu/DNS, audit Defender (ASR/NP/CFA), App Control, BitLocker et Hyper-V/Sandbox |
| **Education** | Éducation | Tout ce qui est dans Pro + AppLocker, Credential Guard et Application Guard (lecture) |
| **Enterprise** | Entreprise | Tout ce qui est dans Education + rapport consolidé `edition-hardening.report.json` |

Détails dans [docs/EDICIONES-WINDOWS.fr.md](docs/EDICIONES-WINDOWS.fr.md) et [docs/DNS-ALL-INTERFACES-2026-11-28.fr.md](docs/DNS-ALL-INTERFACES-2026-11-28.fr.md).

### 🆘 Et si quelque chose échoue ou si je perds Internet ?
1. **Diagnostic rapide :** exécutez `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Revenir en arrière en 10 secondes :** double-cliquez sur [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (et `revert_snort.ps1` si vous avez activé Snort).
3. **Réseaux universitaires, hôtels ou VPN :** consultez [docs/TROUBLESHOOTING.fr.md](docs/TROUBLESHOOTING.fr.md) et [docs/LIMITS.fr.md](docs/LIMITS.fr.md).

---

## 🟡 Niveau 2 — Intermédiaire : Profils DNS, Confidentialité et Vérification

### Déploiement avancé via PowerShell (Administrateur)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Forteresse DNS (profils : tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Facultatif) Résolveur récursif autonome Unbound (profil privacy, zéro tiers)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Facultatif) Snort IDS passif (76 règles + alertes DPAPI via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Facultatif) Fortress XDR Local (4 ONNX + LLM 8B à la demande + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Pour **Linux et Docker** durcis (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6) : consultez [docs/LINUX.fr.md](docs/LINUX.fr.md).

### Confidentialité de la Sentinelle : `AI_MODE`

| Mode | Ce qui sort du poste | Moteur principal | Usage recommandé |
| :--- | :--- | :--- | :--- |
| `off` | **Rien** | 18 signaux heuristiques locaux | Simplicité maximale sans XDR |
| `local` | **Rien** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + LLM 8B)** | **Protection maximale + zéro cloud** |
| `aggregate` *(défaut)* | Uniquement empreinte HMAC salée + métriques | Heuristiques + pont local XDR si actif | Usage quotidien équilibré |
| `full` | Domaine complet (via Tor `AI_USE_TOR=1`) | Analyse approfondie en débogage | Tests contrôlés uniquement |

### Vérification en direct et 174 tests automatisés

```powershell
# Diagnostic intégral en direct (29 vérifications, auto-élévation UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Analyseur temps réel (une passe manuelle ; tourne chaque minute)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suites automatisées du dépôt (174 tests)
npm test                   # 140 tests du noyau, pont DoH, watchdog et régressions
npm run test:ai            # 11 tests IA DNS (18 features, baseline, feedback, guard)
npm run test:admin         # 3 tests élevés d'ACL et de santé sous Windows
npm run test:xdr           # 20 tests pytest de Fortress XDR v4.5.2
npm run lint:ps            # 71 scripts .ps1 avec syntaxe valide et BOM UTF-8
npm run validate:config    # Invariants YAML + confidentialité + anti-fuite
```

Tests négatifs indépendants (*Zéro Confiance* contre `8.8.8.8`/`853`, `dnssec-failed.org`, sortie Tor réelle, `alert.ids` et SHA-256) dans [docs/VERIFICACION-CERO-CONFIANZA.fr.md](docs/VERIFICACION-CERO-CONFIANZA.fr.md).

---

## 🟠 Niveau 3 — Avancé : Architecture en 6 Couches et Snort IDS (76 Règles)

> 📖 Conception formelle, profils DNS et invariants fail-closed dans [docs/ARCHITECTURE.fr.md](docs/ARCHITECTURE.fr.md) et sur le [Wiki Officiel](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Home-fr).

```mermaid
flowchart TD
    subgraph Host ["💻 Poste Windows 11 / 10 (Loopback Zéro Fuite)"]
        Apps["🌐 Navigateurs + Applications<br/>(DoH natif/WebRTC bloqués)"]
        Decoy["🎲 DNS Leurre (decoy_dns.js)<br/>Bruit CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 cache 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>Cache RAM 32 Mo · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Couche IA DNS + Fortress XDR v4.5.2 (100 % Local)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 signaux · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA paresseux"]
            Sensors["📡 Capteurs Natifs en Direct<br/>Sysmon wevtapi.dll · JA4 streaming tshark<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Graphe Temporel + LLM 8B à la Demande<br/>Foundation-Sec-8B + Avocat du Diable (0 MiB VRAM repos)"]
            Sentinel <-->|Bearer Token| XDR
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

    subgraph Transport ["🧅 Anonymat et Évasion DPI"]
        Bridge["🔌 Pont DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Récursif (127.0.0.1:5335)<br/>Profil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Segmentation TCP · Obfuscation SNI"]
    end

    subgraph External ["🌍 Internet / Réseau Tor"]
        Resolvers["🔒 Quad9 Principal + Cloudflare Secours (DoH)<br/>+ Serveurs Racine DNSSEC (profil privacy)"]
        Onion["🧅 Services Cachés .onion"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Notifications DPAPI via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### Piliers Techniques Vérifiés

| Couche | Composants | Garanties vérifiées |
| :--- | :--- | :--- |
| **🧅 Plan DNS Blindé** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profils (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 o (RFC 8467), rotation `IsolateSOCKSAuth`, `CookieAuthentication 1`, blocage WFP de DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et IP DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 signaux locaux (DGA, phishing/homoglyphes, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC salé, allowlist respectée au triage, rédaction stricte hors `AI_MODE=full` et quarantaine atomique avec rollback. |
| **🔎 Snort IDS Périmétrique** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 règles locales ASCII** validées avec `snort -T` (contournement DoH TCP/UDP/SNI, tunneling DNS, fuites `.onion`, C2 Cobalt Strike/Sliver/IRC, mouvement latéral WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` anti-bruit, ACL par périmètre et notifications `ntfy` DPAPI via Tor fail-closed. |
| **🐕 Auto-Réparation et ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 échelonné, failsafe fail-closed par défaut, analyseur toutes les 60 s, arbitrage propre du port 53 (`IcsDnsEnabled=0`), purge automatique des ACE résiduelles (`S-1-5-21-...`), fermeture LLMNR/NetBIOS/WPAD/SMBv1 et manifeste SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Deux versions compatibles pour Snort IDS :** Le noyau DNS + XDR est publié ici avec **76 règles intégrées** ; **Snort IDS** dispose aussi de son propre dépôt ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) pour des installations autonomes sans AdGuard/Tor. Guide complet dans [SNORT_WINDOWS_INTEGRATION.fr.md](SNORT_WINDOWS_INTEGRATION.fr.md).

### ⚠️ Risques Connus et Limites Opérationnelles

1. **GoodbyeDPI (`WinDivert`) et anti-triches/EDR :** certains anti-triches noyau (*Vanguard*, *EAC*, *BattlEye*) peuvent entrer en conflit avec `WinDivert64.sys` ; vous pouvez arrêter `GoodbyeDPI` sans perdre le DNS via Tor ni Fortress XDR.
2. **Latence à froid sous Tor :** le premier défaut de cache sur 3 sauts prend `200–800 ms` ; le cache optimiste de 32 Mo en RAM absorbe les répétitions en **0 ms**.
3. **TLD à haut risque :** `.zip`, `.mov`, `.country`, etc. sont bloqués par défaut ; ajoutez des exceptions ciblées (`@@||exemple.zip^`) dans AdGuard si besoin.

---

## 🔴 Niveau 4 — Approfondi : Fortress XDR Local v4.5.2, Modèle STRIDE et 5 Projets (`v3.1 → v5.0`)

### 🧬 Fortress XDR Local (v4.5.2 — 100 % Hors Ligne)

Le répertoire [`fortress-xdr/`](fortress-xdr/README.txt) contient le code source intégral du moteur XDR local sans aucune dépendance cloud (les modèles `.onnx`/`.gguf` et bases SQLite sont entraînés ou téléchargés localement dans `C:\FortressXDR\` et ne sont jamais envoyés dans le dépôt) :

- **Moteurs et capteurs natifs :** API loopback `127.0.0.1:18443` (Bearer 256 bits), **4 moteurs ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) avec vérification SHA-256 fail-closed (`xdr_integrity.py`), **400 règles Sigma**, **YARA paresseux** (TTL 120 s), lecteur **Sysmon natif `wevtapi.dll`** (zéro sous-processus PowerShell), **JA4 en streaming** (`tshark`), détecteur **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX HVCI** et **Graphe Temporel** anti-FP.
- **LLM 8B à la demande et Red Team vérifié :** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` avec consensus **Avocat du Diable**, nettoyage des orphelins et **0 MiB de VRAM au repos** (~15–85 Mo RAM). Métriques Red Team réelles : **`0/520` FP**, `98,64 %` DGA (`100 %` dictionnaire), `100 %` tunneling/phishing/bypass et `20/20` Kill Chains. Fonctionne par défaut en **`DRY_RUN=1`**.

### 🗺️ 5 Projets Spécialisés et 28 Issues RFC (`#6`–`#33`)

La feuille de route de recherche approfondie (`v3.1 → v5.0`) est structurée en **5 Projets thématiques**, **5 Milestones** et **28 Issues RFC techniques** :

| Projet | Axe de recherche approfondie | Issues RFC |
| :--- | :--- | :---: |
| **1. IA Locale et Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 adaptateurs QLoRA GGUF, entraînement adversarial + Conformal Prediction, Active Learning + RAG vectoriel, ETW-TI/Sleep Mask et auto-réponse réversible | `#6`–`#11`, `#23`, `#32` |
| **2. Serveur DNS, Confidentialité et Cryptographie** | Sharding multi-DoH HMAC, **ODoH (RFC 9230)** sur Tor, épinglage **SPKI + Post-Quantique `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Portail Captif, ECH et Leurre v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 et NIDS Next-Gen** | Suite PCAP hors ligne en CI, pipeline bidirectionnel Snort↔XDR↔AdGuard, mise à jour ET Open via Tor, **Snort 3 Win64 Npcap** et **Suricata 7/8 + JA4 natif + EVE JSON** | `#20`–`#24` |
| **4. Noyau WFP, Arti Rust, Anti-Forensique et Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, horloge anonyme NTS/`sdwdate` + NCSI passif + sans `hiberfil.sys` et passerelle Hyper-V Whonix + mode amnésique RAM-only | `#25`–`#28` |
| **5. Chaîne Logistique, AllSigned, Linux/OpenWrt et Qualité** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + manifeste HMAC-DPAPI, SBOM CycloneDX + ZIP reproductible + OpenSSF Scorecard ≥ 9.0, fuzzing, Tableau de bord `127.0.0.1` + Prometheus et Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Pour créer et lier automatiquement les **5 Projets** dans l'onglet **Projects** de GitHub :

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Détails complets dans [docs/ROADMAP-5.0.0.fr.md](docs/ROADMAP-5.0.0.fr.md), [docs/THREAT-MODEL.fr.md](docs/THREAT-MODEL.fr.md) et [Issues RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Structure du Dépôt

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Niveau 1 : 1 clic
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Modèles AdGuard, Tor, Unbound, Snort (76 règles), PSL et .env.example
├── scripts/                    # Installateur, pont DoH/Tor, AI DNS Sentinel (5 modules), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Moteur XDR Local v4.5.2 (14 modules Python, Sysmon XML, entraînement ONNX/QLoRA, Red Team, 20 tests)
├── launchers/                  # Lanceurs silencieux .vbs sans recherche non sûre dans PATH
├── extras/snort/               # Wrappers, règles synchronisées et filtres event_filter (threshold.append)
├── tests/                      # 140 tests guard + 11 IA + 3 admin + fixtures PowerShell
├── tools/                      # Validateurs CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Conteneurs Linux durcis (read_only, cap_drop ALL, loopback uniquement)
├── docs/                       # Installation facile, Architecture, Threat Model STRIDE, Roadmap v5.0, Limites (12 langues)
├── .github/                    # CI 7 jobs, CodeQL v4 (JS + Python), Release SLSA, modèles Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.fr.md / AUDITORIA.fr.md / CHANGELOG.fr.md / SECURITY.fr.md / CONTRIBUTING.fr.md
```

---

## 📚 Wiki Officiel et Documentation Complète (12 Langues, Ordre Progressif)

| Niveau | Document dans le Dépôt | Page sur le Wiki | Contenu |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.fr.md](docs/INSTALACION-FACIL.fr.md) | [Guide d'Installation 1-Clic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion-fr) | Installation ultra-simple étape par étape pour débutants |
| 🟢 1 | [docs/EDICIONES-WINDOWS.fr.md](docs/EDICIONES-WINDOWS.fr.md) | [Solution Port 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11-fr) | Compatibilité Windows Home/Pro/Ent et arbitrage port 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.fr.md](docs/TROUBLESHOOTING.fr.md) | [Runbook et Reprise d'Activité](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery-fr) | Récupération, campus/VPN, portails captifs et support quotidien |
| 🟡 2 | [docs/ANALYZER.fr.md](docs/ANALYZER.fr.md) | [Durcissement Navigateurs et OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas-fr) | Analyseur 1 min, ECH, DoH désactivé et protocoles LAN |
| 🟠 3 | [docs/ARCHITECTURE.fr.md](docs/ARCHITECTURE.fr.md) | [Architecture et Flux de Données](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos-fr) | Topologie en 6 couches, profils DNS, XDR et anti-manipulation |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.fr.md](SNORT_WINDOWS_INTEGRATION.fr.md) | [Snort IDS Natif Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11-fr) | 76 règles, Npcap + WinDivert, `ntfy` DPAPI/Tor et gestionnaire |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.fr.md](docs/VERIFICACION-CERO-CONFIANZA.fr.md) | [Sentinelle IA et Trafic Leurre](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo-fr) | 18 signaux IA DNS, leurre CSPRNG et tests destructifs |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local et IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA-fr) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass et Memscan |
| 🔴 4 | [docs/THREAT-MODEL.fr.md](docs/THREAT-MODEL.fr.md) | [Vérification Zéro Confiance](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias-fr) | Matrice STRIDE/LINDDUN, actifs critiques et limites réelles |
| 🔴 4 | [docs/ROADMAP-5.0.0.fr.md](docs/ROADMAP-5.0.0.fr.md) | [Roadmap, Recherche et Projets](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos-fr) | 5 Projets thématiques, 28 Issues RFC (`#6`–`#33`) et 5 Milestones |
| 🔴 4 | [docs/LIMITS.fr.md](docs/LIMITS.fr.md) | [Benchmarks et Performances](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento-fr) | Limites transparentes, cache 0 ms et 0 MiB VRAM au repos |

---

## 💚 Soutenir le Projet et Licence

Projet 100 % open source sous [Licence MIT](LICENSE). S'il vous est utile, vous pouvez le soutenir directement sur **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Auteur :** [@jpscalero](https://github.com/jpscalero)
- **Politiques :** [CHANGELOG.fr.md](CHANGELOG.fr.md) · [AUDITORIA.fr.md](AUDITORIA.fr.md) · [SECURITY.fr.md](SECURITY.fr.md) · [CONTRIBUTING.fr.md](CONTRIBUTING.fr.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
