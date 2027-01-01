# 🏛️ Architecture de Sécurité, Confidentialité et XDR Multicouche (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagramme d'Architecture et Flux de Données (6 Couches)

```mermaid
flowchart TD
    subgraph Host ["💻 Hôte Local Windows 11 / 10"]
        Apps["🌐 Navigateurs + Applications<br/>(DoH intégré et WebRTC désactivés)"]
        Decoy["🎲 DNS Leurre (decoy_dns.js)<br/>CSPRNG + Jitter Dynamique"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>Cache RAM 32 Mo · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 Défense IA + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 signaux · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA paresseux · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Graphe Temporel 900s + LLM 8B<br/>Foundation-Sec-8B + Avocat du Diable"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Supervision et NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analyseur 1 min + Gardien 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 règles)<br/>DoH Bypass · Tunneling · C2 · Latéral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervise et Répare| AGH
        Watchdog -.->|Supervise et Répare| Snort
    end

    subgraph Anon ["🧅 Anonymat et Anti-DPI"]
        Bridge["🔌 Pont DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Récursif (127.0.0.1:5335)<br/>Profil privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Fragmentation TCP · Obfuscation SNI"]
    end

    subgraph Net ["🌍 Réseau Externe"]
        Upstreams["🔒 Quad9 + Cloudflare DoH via Tor<br/>ou Serveurs Racines DNSSEC"]
        Onion["🧅 Réseau .onion"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Alertes DPAPI via Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Principes Fondamentaux de Conception

### 1. Politique Zéro Fuite et Fail-Closed
- **EDNS Client Subnet (ECS) désactivé** et `Refuse ANY` actif pour empêcher l'amplification et l'exposition du sous-réseau.
- **Arbitrage propre du port `53` :** `IcsDnsEnabled=0` neutralise le détournement par `SharedAccess` sans altérer de DLL Windows signées.
- **Blocage périmétrique WFP :** fermeture sortante des ports UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` et des IP DoH publiques connues sur `443`. Dans `failsafe-dns.ps1`, le comportement est *fail-closed* par défaut (`FAILSAFE_ALLOW_FAILOPEN=1` uniquement si l'opérateur active explicitement le mode de secours ouvert).

### 2. Anonymisation Multi-Sauts et Profils DNS Commutables
- **Profil `tor` (par défaut) :** `Application -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 principal / Cloudflare secours`. Le pont valide TLS, supprime `User-Agent`, ajoute un *EDNS0 Padding* RFC 8467 par blocs de 128 B et fait tourner les circuits RFC 1929 (`IsolateSOCKSAuth`) avec temporisation réactive. Les requêtes `.onion` vont directement vers `127.0.0.1:5350`.
- **Profil `privacy` (Unbound récursif) :** `Application -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> Racine DNS -> TLD -> Autoritaire`. Valide DNSSEC localement, applique la *QNAME Minimisation*, filtre les IP privées (`private-address:` anti-rebinding) et élimine tout résolveur tiers intermédiaire.
- **Commutation atomique :** `scripts/apply-dns-profile.ps1` réécrit uniquement le bloc `FORTRESS-UPSTREAM`, valide via `AdGuardHome.exe --check-config` et revient automatiquement en arrière en cas d'erreur.

### 3. Contournement Anti-DPI et Confidentialité du Navigateur
- **GoodbyeDPI (`WinDivert64.sys`)** fragmente le handshake TLS initial et obfusque le SNI face aux pare-feu étatiques ou de FAI sans interférer avec le pilote Npcap de Snort.
- **`harden-browser-privacy.ps1`** désactive le DoH intégré de Chrome, Edge, Brave et Firefox par stratégie système, isole les cookies et supprime les fuites directes WebRTC.
- **`harden-network-protocols.ps1`** désactive LLMNR, NetBIOS sur TCP/IP, WPAD et SMBv1 (réversible via `-Undo`).

---

## Couche d'Intelligence Artificielle DNS et Fortress XDR Local (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** extrait 18 signaux locaux sur chaque domaine, type de requête (`TXT`/`NULL`/`ANY`), ratio `NXDOMAIN` et réponses : entropie de Shannon, DGA par dictionnaire, phishing/homoglyphes IDN, tunneling DNS, Fast-Flux et beaconing temporel.
- **`ai_dns_baseline.js` et `ai_dns_feedback.js`** maintiennent des profils locaux de normalité ainsi qu'une allowlist auditable respectée avant toute escalade vers le XDR.
- **`ai_dns_guard.js`** interroge `POST http://127.0.0.1:18443/v1/analyze/dns` avec un jeton Bearer 256 bits, caviarde les domaines hors `AI_MODE=full` et ne stocke le cache des domaines évalués que sous forme de hachages HMAC salés localement.

### 2. Fortress XDR Local (`fortress-xdr/src/`)
- **Moteurs rapides sur CPU (`xdr_engines.py`) :** 4 modèles ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) soumis à vérification SHA-256 obligatoire (`xdr_integrity.py`), 400 règles Sigma avec évaluation OR/`|all`/`filter` et moteur YARA à chargement paresseux libérant la mémoire après 120 s d'inactivité.
- **Capteurs natifs en direct :**
  - `xdr_sysmon.py` : lecture incrémentale native via `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) sur Sysmon (ID 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security et System sans aucun sous-processus PowerShell.
  - `xdr_ja4.py` : capteur TLS ClientHello en streaming continu (`tshark -l -n -Q`) alimentant le graphe et détectant les empreintes malveillantes ou sans SNI.
  - `xdr_dns_bypass.py` : croise Sysmon ID 3 (réseau) avec Sysmon ID 22 (DNS) et le cache hôte `Dnscache` sur une fenêtre de 300 s (déduplication 60 s) afin de repérer les connexions directes vers une IP publique sans résolution préalable.
  - `xdr_memscan.py` : balayage passif en lecture seule (`VirtualQueryEx`) compatible HVCI/VBS à la recherche de régions privées RWX/YARA dans les processus non JIT.
- **Corrélation et consensus LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`) :** graphe orienté temporel de 900 s avec déduplication anti-FP ; uniquement face à des menaces à fort signal, il démarre `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`) à la demande, confronte le spécialiste à l'**Avocat du Diable**, nettoie automatiquement les orphelins au démarrage et libère le GPU jusqu'à **0 MiB de VRAM** après 60 s d'inactivité.

---

## IDS Réseau Passif (Snort 2.9.20 Win64 — 76 Règles)

- **Capture non intrusive (`scripts/setup-snort.ps1`) :** Snort écoute en mode passif sur la carte réseau physique via **Npcap** (`AdminOnly=1`, `checksum_mode: none`), coexistant proprement avec `WinDivert`.
- **Couverture (`config/local.rules`, 76 règles `SID 1000001`–`1000133`) :** domaines surveillés HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), force brute SSH/RDP/SMB, fuites DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH direct TCP/UDP `443` et SNI**, requêtes DNS surdimensionnées (tunneling), fuite `.onion`, ports C2 modernes (Cobalt Strike/Sliver/IRC), mouvement latéral (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) et découverte LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Notifications fail-closed et alimentation XDR :** `snort-notify.ps1` s'exécute sous `LOCAL SERVICE` (`S-1-5-19`), lit les identifiants chiffrés par DPAPI (`C:\Snort\etc\notify.env`), assainit les IP internes et expédie via Tor SOCKS5 sans repli silencieux ; en parallèle `xdr_snort.py` ingère `alert.ids` dans le graphe de Fortress XDR.

---

## Couche Anti-Altération et Auto-Réparation

| Contrôle | Script | Mécanisme vérifié |
| :--- | :--- | :--- |
| **ACL stricte avec purge des SID** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Héritage désactivé (`icacls /inheritance:r`), permissions minimales par portées et purge automatique des ACE explicites résiduelles (`S-1-5-21-...`). |
| **Verrous globaux sans `Users`** | `fortress-health.ps1` | Mutex dédiés `Global\FortressStateLock`, `Global\FortressAnalyzer` et `Global\FortressSnortService` avec DACL exclusive `SYSTEM`/`Administrators`. |
| **Supervision multiniveau** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Watchdog v3.1 gradué (120 s post-NEWNYM, délai de grâce Tor 75 s), analyseur toutes les 60 s, gardien toutes les 10 min et récupération `sc failure`. |
| **Intégrité SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Manifeste vérifiable des scripts et binaires (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + modèles ONNX/GGUF. |
| **Pare-feu entrant et Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Ports internes (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) fermés vers l'extérieur ; table `inet fortress` atomique avec blocage DoH IPv4/IPv6 sous Linux. |
