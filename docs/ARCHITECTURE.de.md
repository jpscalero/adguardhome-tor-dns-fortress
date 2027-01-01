# 🏛️ Mehrschichtige Sicherheits-, Datenschutz- und XDR-Architektur (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Architektur- und Datenflussdiagramm (6 Schichten)

```mermaid
flowchart TD
    subgraph Host ["💻 Lokaler Host Windows 11 / 10"]
        Apps["🌐 Browser + Anwendungen<br/>(Eigenes DoH und WebRTC deaktiviert)"]
        Decoy["🎲 Decoy-DNS (decoy_dns.js)<br/>CSPRNG + Dynamischer Jitter"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 KI-Abwehr + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 Merkmale · Baseline · HMAC-Feedback"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · Lazy YARA · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS-Bypass (3 vs 22) + RWX-Memscan"]
            Graph["🕸️ 900s Temporaler Graph + 8B-LLM<br/>Foundation-Sec-8B + Advocatus Diaboli"]
            Sentinel <-->|256-Bit Bearer| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Überwachung & NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed-Failsafe<br/>+ 1-Min-Analyzer + 10-Min-Wächter"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 Regeln)<br/>DoH-Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Überwacht & Repariert| AGH
        Watchdog -.->|Überwacht & Repariert| Snort
    end

    subgraph Anon ["🧅 Anonymität & Anti-DPI"]
        Bridge["🔌 DoH/Tor-Brücke (127.0.0.1:5336)<br/>EDNS0-Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekursiver Unbound (127.0.0.1:5335)<br/>Profil privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP-Fragmentierung · SNI-Verschleierung"]
    end

    subgraph Net ["🌍 Externes Netzwerk"]
        Upstreams["🔒 Quad9 + Cloudflare DoH via Tor<br/>oder DNSSEC-Root-Nameserver"]
        Onion["🧅 .onion-Netzwerk"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI-Meldungen via Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Grundlegende Designprinzipien

### 1. Zero-Leak- und Fail-Closed-Richtlinie
- **EDNS Client Subnet (ECS) deaktiviert** und `Refuse ANY` aktiv, um Verstärkungsangriffe und Subnetz-Preisgabe zu verhindern.
- **Saubere Arbitrierung von Port `53`:** `IcsDnsEnabled=0` neutralisiert die Übernahme durch `SharedAccess`, ohne signierte Windows-DLLs zu manipulieren.
- **WFP-Perimetersperre:** ausgehende Sperrung von UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` sowie bekannten öffentlichen DoH-IPs auf Port `443`. In `failsafe-dns.ps1` gilt standardmäßig *Fail-Closed* (`FAILSAFE_ALLOW_FAILOPEN=1` nur bei expliziter Freigabe durch den Betreiber).

### 2. Multi-Hop-Anonymisierung und umschaltbare DNS-Profile
- **Profil `tor` (Standard):** `Anwendung -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 Haupt- / Cloudflare Backup-Resolver`. Die Brücke prüft TLS, entfernt `User-Agent`, ergänzt RFC-8467-*EDNS0 Padding* in 128-B-Blöcken und rotiert RFC-1929-Circuits (`IsolateSOCKSAuth`) mit reaktiver Abklingzeit. `.onion`-Anfragen gehen direkt an `127.0.0.1:5350`.
- **Profil `privacy` (rekursiver Unbound):** `Anwendung -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> DNS-Root -> TLD -> Autoritativ`. Validiert DNSSEC lokal, nutzt *QNAME Minimisation*, filtert private IP-Bereiche (`private-address:` Anti-Rebinding) und beseitigt jeden zwischengeschalteten Drittanbieter-Resolver.
- **Atomare Umschaltung:** `scripts/apply-dns-profile.ps1` schreibt ausschließlich den Block `FORTRESS-UPSTREAM` neu, validiert per `AdGuardHome.exe --check-config` und führt bei jedem Fehler ein automatisches Rollback durch.

### 3. Anti-DPI-Umgehung und Browser-Datenschutz
- **GoodbyeDPI (`WinDivert64.sys`)** fragmentiert den initialen TLS-Handshake und verschleiert den SNI gegenüber staatlichen oder ISP-Firewalls, ohne den Npcap-Treiber von Snort zu stören.
- **`harden-browser-privacy.ps1`** deaktiviert das integrierte DoH von Chrome, Edge, Brave und Firefox per Systemrichtlinie, isoliert Cookies und unterbindet direkte WebRTC-Lecks.
- **`harden-network-protocols.ps1`** deaktiviert LLMNR, NetBIOS über TCP/IP, WPAD und SMBv1 (reversibel über `-Undo`).

---

## Schicht für DNS-Künstliche-Intelligenz und Lokales Fortress XDR (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** extrahiert 18 lokale Signale für jede Domain, jeden Abfragetyp (`TXT`/`NULL`/`ANY`), das `NXDOMAIN`-Verhältnis und Antworten: Shannon-Entropie, Wörterbuch-DGA, Phishing/IDN-Homoglyphen, DNS-Tunneling, Fast-Flux und zeitliches Beaconing.
- **`ai_dns_baseline.js` und `ai_dns_feedback.js`** pflegen lokale Normalitätsprofile sowie eine prüfbare Allowlist, die vor jeder Eskalation ans XDR berücksichtigt wird.
- **`ai_dns_guard.js`** fragt `POST http://127.0.0.1:18443/v1/analyze/dns` mit einem 256-Bit-Bearer-Token ab, schwärzt Domains außerhalb von `AI_MODE=full` und speichert den Cache geprüfter Domains ausschließlich als lokal gesalzene HMAC-Hashes.

### 2. Lokales Fortress XDR (`fortress-xdr/src/`)
- **Schnelle CPU-Engines (`xdr_engines.py`):** 4 ONNX-Modelle (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) mit obligatorischer SHA-256-Prüfung (`xdr_integrity.py`), 400 Sigma-Regeln mit OR/`|all`/`filter`-Auswertung und eine verzögert geladene YARA-Engine, die nach 120 s Inaktivität Speicher wieder freigibt.
- **Native Live-Sensoren:**
  - `xdr_sysmon.py`: nativer inkrementeller Ereignisleser über `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) für Sysmon (IDs 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security und System mit null PowerShell-Subprozessen.
  - `xdr_ja4.py`: kontinuierlicher Streaming-TLS-ClientHello-Sensor (`tshark -l -n -Q`), der den Graphen speist und bösartige oder SNI-lose Fingerprints erkennt.
  - `xdr_dns_bypass.py`: korreliert Sysmon ID 3 (Netzwerk) mit Sysmon ID 22 (DNS) und dem Host-Cache `Dnscache` im 300-s-Fenster (60 s Deduplizierung), um direkte Verbindungen zu öffentlichen IPs ohne vorherige DNS-Auflösung aufzudecken.
  - `xdr_memscan.py`: passiver Nur-Lese-Scanner (`VirtualQueryEx`), kompatibel mit HVCI/VBS, zur Suche nach privaten RWX/YARA-Speicherbereichen in Nicht-JIT-Prozessen.
- **Korrelation und LLM-Konsens (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** gerichteter temporaler 900-s-Graph mit Anti-FP-Deduplizierung; nur bei Bedrohungen mit starkem Signal startet er bei Bedarf `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), stellt das Spezialistenurteil dem **Advocatus Diaboli** gegenüber, bereinigt verwaiste Prozesse beim Start automatisch und gibt die GPU nach 60 s Leerlauf auf **0 MiB VRAM** frei.

---

## Passives Netzwerk-IDS (Snort 2.9.20 Win64 — 76 Regeln)

- **Nicht-invasive Erfassung (`scripts/setup-snort.ps1`):** Snort lauscht passiv auf der physischen Netzwerkkarte über **Npcap** (`AdminOnly=1`, `checksum_mode: none`) und koexistiert sauber mit `WinDivert`.
- **Abdeckung (`config/local.rules`, 76 Regeln `SID 1000001`–`1000133`):** überwachte HTTP/DNS/SNI-Domains, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP/SMB-Brute-Force, DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **direktes TCP/UDP `443`-DoH und SNI**, überdimensionierte DNS-Anfragen (Tunneling), `.onion`-Lecks, moderne C2-Ports (Cobalt Strike/Sliver/IRC), Lateral Movement (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) und LAN-Erkennung (mDNS/LLMNR/NBT-NS/WPAD).
- **Fail-Closed-Meldungen und XDR-Anbindung:** `snort-notify.ps1` läuft unter `LOCAL SERVICE` (`S-1-5-19`), liest DPAPI-verschlüsselte Zugangsdaten (`C:\Snort\etc\notify.env`), bereinigt interne IPs und versendet über Tor SOCKS5 ohne stillen Fallback; parallel liest `xdr_snort.py` `alert.ids` in den Fortress-XDR-Graphen ein.

---

## Manipulationsschutz- und Selbstheilungsschicht

| Kontrolle | Skript | Verifizierter Mechanismus |
| :--- | :--- | :--- |
| **Strikte ACL mit SID-Bereinigung** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Deaktivierte Vererbung (`icacls /inheritance:r`), bereichsbasierte Minimalrechte und automatische Entfernung verbliebener expliziter ACEs (`S-1-5-21-...`). |
| **Globale Sperren ohne `Users`** | `fortress-health.ps1` | Getrennte Mutexe `Global\FortressStateLock`, `Global\FortressAnalyzer` und `Global\FortressSnortService` mit exklusiver `SYSTEM`/`Administrators`-DACL. |
| **Mehrstufige Überwachung** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Gestufter Watchdog v3.1 (120 s nach NEWNYM, 75 s Tor-Kulanzzeit), 60-s-Analyzer, 10-Minuten-Wächter und `sc failure`-Wiederherstellung. |
| **SHA-256 + Authenticode-Integrität** | `integrity-check.ps1`, `xdr_integrity.py` | Prüfbares Manifest für Skripte und Binärdateien (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + ONNX/GGUF-Modelle. |
| **Eingehende Firewall & Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Interne Ports (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) nach außen gesperrt; atomare `inet fortress`-Tabelle mit IPv4/IPv6-DoH-Sperre unter Linux. |
