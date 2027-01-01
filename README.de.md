# 🛡️ AdGuard Home + Tor DNS-Datenschutzfestung & Lokales XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktuelle Version: 3.0.0** — Geordnet **vom Einfachsten (3 Klicks, ohne IT-Kenntnisse) bis ins tiefste Detail** (6-Schichten-Architektur, Snort IDS mit 76 Regeln, Lokales Fortress XDR v4.5.2 mit 4 ONNX + 8B LLM sowie Roadmap mit 5 Projekten / 28 RFC-Issues). **174 automatisierte Tests** und **29/29 Live-Prüfungen**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.de.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.de.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Lokale%20Regeln-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.de.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Stufe 1 — Einstieg: In 3 Klicks starten (Ohne IT-Kenntnisse)

### Was macht dieses Projekt einfach erklärt?
1. **Blockiert Werbung, Tracker und bösartige Websites** auf Ihrem gesamten Computer (in Browsern und Programmen).
2. **Verbirgt vor Ihrem Internetanbieter, welche Websites Sie aufrufen**, indem DNS-Abfragen verschlüsselt über Tor gesendet werden – ohne Ihre Videos, Spiele oder Downloads auszubremsen.
3. **Überwacht und repariert sich selbst**, und Sie können alles jederzeit mit einem Doppelklick prüfen oder deinstallieren.

### Kinderleichte Installation (3 Mausschritte, null Befehle)

1. **Paket herunterladen:** Öffnen Sie **[Releases (Neueste Version v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** und klicken Sie auf `fortress-v3.0.0.zip` (oder klicken Sie oben auf die grüne Schaltfläche **`Code` → `Download ZIP`**).
2. **Ordner entpacken:** Rechtsklick auf die ZIP-Datei → **`Alle extrahieren...`** → **`Extrahieren`**.
3. **Doppelklick auf [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** Wenn Windows fragt, ob Änderungen zugelassen werden sollen, klicken Sie auf **`Ja`** und warten Sie einige Minuten.

> [!TIP]
> **Noch nie GitHub oder PowerShell verwendet?** Lesen Sie die **[Schritt-für-Schritt-Anleitung zur einfachen Installation](docs/INSTALACION-FACIL.de.md)** oder öffnen Sie [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). Der Installer lädt alles von offiziellen Seiten mit Prüfung der digitalen Signatur und SHA-256 herunter, richtet Ihr Panel unter `http://127.0.0.1:3000` ein und speichert Ihr Passwort sicher in `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort und Fortress XDR sind optional** (wenn Sie Nein wählen, funktioniert alles andere genauso).

### Ihre 5 1-Klick-Schaltflächen (ohne Konsole)

| Datei | Wirkung beim Doppelklick |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Installiert und konfiguriert alles automatisch von Grund auf |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Prüft, ob die Festung zu 100 % aktiv ist (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Macht alle Änderungen rückgängig und stellt Windows exakt wie zuvor her |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Prüft das Einbruchserkennungssystem Snort IDS (nur falls aktiviert) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Öffnet ein einfaches Menü mit 12 Optionen zur Verwaltung von Snort |

### Windows- und Netzwerkkompatibilität (automatisch)

Läuft unter **Windows 10 und Windows 11 (64-Bit)** über **WLAN oder Ethernet-Kabel**. Der Installer erkennt Ihre Windows-Edition automatisch und wendet nur kompatible Maßnahmen an:

| Edition | Angewendetes Profil | Automatisch aktiviert |
| :--- | :--- | :--- |
| **Home** | Basis | Vollständiger DNS- + Tor- + Unbound-Kern + Firewall + Failsafe + Watchdog + Analyzer |
| **Pro** | Erweitert | Alles aus Home + Firewall-/DNS-Protokollierung, Defender-Audit (ASR/NP/CFA), App Control, BitLocker und Hyper-V/Sandbox |
| **Education** | Bildung | Alles aus Pro + AppLocker, Credential Guard und Application Guard (Nur-Lesen) |
| **Enterprise** | Unternehmen | Alles aus Education + konsolidierter Bericht `edition-hardening.report.json` |

Details unter [docs/EDICIONES-WINDOWS.de.md](docs/EDICIONES-WINDOWS.de.md) und [docs/DNS-ALL-INTERFACES-2026-11-28.de.md](docs/DNS-ALL-INTERFACES-2026-11-28.de.md).

### 🆘 Was tun, wenn etwas fehlschlägt oder das Internet ausfällt?
1. **Schnelldiagnose:** Führen Sie `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace` aus.
2. **In 10 Sekunden zurücksetzen:** Doppelklicken Sie auf [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (und `revert_snort.ps1`, falls Snort aktiviert wurde).
3. **Universitätsnetze, Hotels oder VPNs:** Lesen Sie [docs/TROUBLESHOOTING.de.md](docs/TROUBLESHOOTING.de.md) und [docs/LIMITS.de.md](docs/LIMITS.de.md).

---

## 🟡 Stufe 2 — Fortgeschritten: DNS-Profile, Datenschutz und Prüfung

### Erweitertes Deployment per PowerShell (Administrator)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS-Festung (Profile: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Optional) Eigener rekursiver Resolver Unbound (Profil privacy, null Drittanbieter)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Optional) Passives Snort IDS (76 Regeln + DPAPI-Alarme über Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Optional) Lokales Fortress XDR (4 ONNX + On-Demand-8B-LLM + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Für gehärtetes **Linux und Docker** (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): siehe [docs/LINUX.de.md](docs/LINUX.de.md).

### Datenschutz des Wächters: `AI_MODE`

| Modus | Was den Rechner verlässt | Haupt-Engine | Empfohlene Nutzung |
| :--- | :--- | :--- | :--- |
| `off` | **Nichts** | 18 lokale Heuristik-Signale | Maximale Einfachheit ohne XDR |
| `local` | **Nichts** (`127.0.0.1:18443` / `11434`) | **Lokales Fortress XDR (4 ONNX + 8B LLM)** | **Maximaler Schutz + null Cloud** |
| `aggregate` *(Standard)* | Nur gesalzener HMAC-Hash + Metriken | Heuristiken + lokale XDR-Brücke falls aktiv | Ausgewogener Alltag |
| `full` | Vollständige Domain (über Tor `AI_USE_TOR=1`) | Tiefenanalyse beim Debugging | Nur kontrollierte Tests |

### Live-Prüfung und 174 automatisierte Tests

```powershell
# Umfassende Live-Diagnose (29 Prüfungen, UAC-Auto-Elevation)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Echtzeit-Analyzer (ein manueller Durchlauf; läuft jede Minute)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Automatisierte Repository-Suites (174 Tests)
npm test                   # 140 Kern-, DoH-Brücken-, Watchdog- und Regressionstests
npm run test:ai            # 11 DNS-KI-Tests (18 Features, Baseline, Feedback, Guard)
npm run test:admin         # 3 erhöhte ACL- und Health-Tests unter Windows
npm run test:xdr           # 20 pytest-Tests für Fortress XDR v4.5.2
npm run lint:ps            # 71 .ps1-Skripte mit gültiger Syntax und UTF-8-BOM
npm run validate:config    # YAML- + Datenschutz- + Anti-Leak-Invarianten
```

Unabhängige Negativtests (*Zero-Trust* gegen `8.8.8.8`/`853`, `dnssec-failed.org`, echten Tor-Exit, `alert.ids` und SHA-256) in [docs/VERIFICACION-CERO-CONFIANZA.de.md](docs/VERIFICACION-CERO-CONFIANZA.de.md).

---

## 🟠 Stufe 3 — Erweitert: 6-Schichten-Architektur und Snort IDS (76 Regeln)

> 📖 Formales Design, DNS-Profile und Fail-Closed-Invarianten in [docs/ARCHITECTURE.de.md](docs/ARCHITECTURE.de.md) und im [Offiziellen Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Home-de).

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 Workstation (Zero-Leak Loopback)"]
        Apps["🌐 Browser + Anwendungen<br/>(Natives DoH/WebRTC blockiert)"]
        Decoy["🎲 Täuschungs-DNS (decoy_dns.js)<br/>CSPRNG-Rauschen + Jitter"]
        Apps -->|UDP/TCP 53 0ms Cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 DNS-KI-Schicht + Fortress XDR v4.5.2 (100 % Lokal)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 Signale · Baseline · HMAC-Feedback"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · Lazy-YARA"]
            Sensors["📡 Native Live-Sensoren<br/>Sysmon wevtapi.dll · Streaming-JA4 tshark<br/>DNS-Bypass (ID 3 vs 22) · HVCI RWX Memscan"]
            Graph["🕸️ Zeitgraph + On-Demand-8B-LLM<br/>Foundation-Sec-8B + Advocatus Diaboli (0 MiB VRAM Leerlauf)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Resilienz und Perimeter-NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed-Failsafe<br/>+ 1-Min-Analyzer + 10-Min-Wächter"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 Regeln)<br/>DoH-Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Überwacht und Repariert| AGH
        Watchdog -.->|Überwacht und Repariert| Snort
    end

    subgraph Transport ["🧅 Anonymität und DPI-Umgehung"]
        Bridge["🔌 DoH/Tor-Brücke (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekursiver Unbound (127.0.0.1:5335)<br/>Profil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP-Segmentierung · SNI-Verschleierung"]
    end

    subgraph External ["🌍 Internet / Tor-Netzwerk"]
        Resolvers["🔒 Primäres Quad9 + Backup Cloudflare (DoH)<br/>+ DNSSEC-Root-Server (Profil privacy)"]
        Onion["🧅 Versteckte .onion-Dienste"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI-Meldungen über Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### Verifizierte Technische Säulen

| Schicht | Komponenten | Verifizierte Garantien |
| :--- | :--- | :--- |
| **🧅 Gepanzerte DNS-Ebene** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 Profile (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), `IsolateSOCKSAuth`-Rotation, `CookieAuthentication 1`, WFP-Blockade von DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` und DoH-IPs `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 lokale Signale (DGA, Phishing/Homoglyphen, TXT/NXDOMAIN-Tunneling, Fast-Flux, Beaconing), gesalzener HMAC-Cache, beim Triage respektierte Allowlist, strikte Schwärzung außerhalb von `AI_MODE=full` und atomare Quarantäne mit Rollback. |
| **🔎 Perimeter-Snort-IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 lokale ASCII-Regeln**, validiert mit `snort -T` (DoH-Bypass TCP/UDP/SNI, DNS-Tunneling, `.onion`-Leaks, Cobalt Strike/Sliver/IRC C2, WinRM/WMI/SMB/Kerberos Lateral Movement, CertUtil/BITS/HTA/DLL/MSI LOLBins, Nmap, SSH/RDP, WPAD), Anti-Rausch-`threshold.conf`, bereichsbezogene ACLs und Fail-Closed-DPAPI-`ntfy`-Benachrichtigungen über Tor. |
| **🐕 Selbstheilung und ACLs** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Gestaffelter Watchdog v3.1, Fail-Closed-Failsafe standardmäßig, 60-s-Analyzer, saubere Port-53-Arbitrierung (`IcsDnsEnabled=0`), automatische Bereinigung verbleibender ACEs (`S-1-5-21-...`), Sperrung von LLMNR/NetBIOS/WPAD/SMBv1 und SHA-256- + Authenticode-Manifest. |

> [!IMPORTANT]
> **Zwei kompatible Releases für Snort IDS:** Der DNS- + XDR-Kern wird hier mit **76 integrierten Regeln** veröffentlicht; **Snort IDS** besitzt zudem ein eigenes Repository ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) für eigenständige Installationen ohne AdGuard/Tor. Vollständige Anleitung in [SNORT_WINDOWS_INTEGRATION.de.md](SNORT_WINDOWS_INTEGRATION.de.md).

### ⚠️ Bekannte Risiken und Betriebsgrenzen

1. **GoodbyeDPI (`WinDivert`) und Anti-Cheats/EDRs:** Einige Kernel-Anti-Cheats (*Vanguard*, *EAC*, *BattlEye*) können mit `WinDivert64.sys` kollidieren; Sie können `GoodbyeDPI` stoppen, ohne DNS über Tor oder Fortress XDR zu verlieren.
2. **Kaltstartlatenz über Tor:** Der erste Cache-Miss über 3 Hops dauert `200–800 ms`; der optimistische 32-MB-RAM-Cache fängt Wiederholungen in **0 ms** ab.
3. **Hochrisiko-TLDs:** `.zip`, `.mov`, `.country` usw. werden standardmäßig blockiert; fügen Sie bei Bedarf gezielte Ausnahmen (`@@||beispiel.zip^`) in AdGuard hinzu.

---

## 🔴 Stufe 4 — Tiefgang: Lokales Fortress XDR v4.5.2, STRIDE-Modell und 5 Projekte (`v3.1 → v5.0`)

### 🧬 Lokales Fortress XDR (v4.5.2 — 100 % Offline)

Das Verzeichnis [`fortress-xdr/`](fortress-xdr/README.txt) enthält den vollständigen Quellcode der lokalen XDR-Engine ohne Cloud-Abhängigkeiten (`.onnx`/`.gguf`-Modelle und SQLite-Datenbanken werden lokal unter `C:\FortressXDR\` trainiert oder heruntergeladen und niemals ins Repository hochgeladen):

- **Native Engines und Sensoren:** Loopback-API `127.0.0.1:18443` (256-Bit-Bearer), **4 ONNX-Engines** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) mit Fail-Closed-SHA-256-Prüfung (`xdr_integrity.py`), **400 Sigma-Regeln**, **Lazy-YARA** (120 s TTL), **nativer `wevtapi.dll`-Sysmon-Leser** (null PowerShell-Unterprozesse), **Streaming-JA4** (`tshark`), **DNS-Bypass**-Detektor (Sysmon 3 vs. 22 + `Dnscache`), **HVCI-RWX-Memscan** und Anti-FP-**Zeitgraph**.
- **On-Demand-8B-LLM und verifiziertes Red Team:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` mit **Advocatus-Diaboli**-Konsens, Bereinigung verwaister Prozesse und **0 MiB VRAM im Leerlauf** (~15–85 MB RAM). Reale Red-Team-Kennzahlen: **`0/520` FP**, `98,64 %` DGA (`100 %` Wörterbuch), `100 %` Tunneling/Phishing/Bypass und `20/20` Kill Chains. Läuft standardmäßig im Modus **`DRY_RUN=1`**.

### 🗺️ 5 Spezialisierte Projekte und 28 RFC-Issues (`#6`–`#33`)

Die Tiefenforschungs-Roadmap (`v3.1 → v5.0`) gliedert sich in **5 thematische Projekte**, **5 Milestones** und **28 technische RFC-Issues**:

| Projekt | Schwerpunkt der Tiefenforschung | RFC-Issues |
| :--- | :--- | :---: |
| **1. Lokale KI & Fortress XDR Next-Gen** | GraphSAGE-ONNX-GNN, 4 QLoRA-GGUF-Adapter, Adversarial Training + Conformal Prediction, Active Learning + Vektor-RAG, ETW-TI/Sleep Mask und reversible Auto-Response | `#6`–`#11`, `#23`, `#32` |
| **2. DNS-Server, Datenschutz & Kryptografie** | Multi-DoH-HMAC-Sharding, **ODoH (RFC 9230)** über Tor, **SPKI-Pinning + Post-Quanten-TLS `X25519MLKEM768` (RFC 10024)**, Anti-Rebinding, SMHNR + Event Log, Captive Portal, ECH und Täuschungs-DNS v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 & NIDS Next-Gen** | Offline-PCAP-Suite in CI, bidirektionale Pipeline Snort↔XDR↔AdGuard, ET-Open-Updater über Tor, **Snort 3 Win64 Npcap** und **Suricata 7/8 + natives JA4 + EVE JSON** | `#20`–`#24` |
| **4. Kernel-WFP, Arti Rust, Anti-Forensik & Hyper-V** | Kernel-WFP-Killswitch `default-deny`, **Arti (Rust) + Vanguards + CGO**, anonyme NTS/`sdwdate`-Zeit + passives NCSI + ohne `hiberfil.sys` sowie Whonix-artiges Hyper-V-Gateway + amnestischer RAM-Only-Modus | `#25`–`#28` |
| **5. Supply Chain, AllSigned, Linux/OpenWrt & Qualität** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + HMAC-DPAPI-Manifest, CycloneDX-SBOM + reproduzierbares ZIP + OpenSSF Scorecard ≥ 9.0, Fuzzing, Dashboard `127.0.0.1` + Prometheus und Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Um alle **5 Projekte** automatisch im Tab **Projects** auf GitHub anzulegen und zu verknüpfen:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Vollständige Details in [docs/ROADMAP-5.0.0.de.md](docs/ROADMAP-5.0.0.de.md), [docs/THREAT-MODEL.de.md](docs/THREAT-MODEL.de.md) und [RFC-Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Repository-Struktur

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Stufe 1: 1-Klick
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Vorlagen für AdGuard, Tor, Unbound, Snort (76 Regeln), PSL & .env.example
├── scripts/                    # Installer, DoH/Tor-Brücke, AI DNS Sentinel (5 Module), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Lokale XDR-v4.5.2-Engine (14 Python-Module, Sysmon-XML, ONNX/QLoRA-Training, Red Team, 20 Tests)
├── launchers/                  # Stille .vbs-Starter ohne unsichere PATH-Suche
├── extras/snort/               # Wrapper, synchronisierte Regeln & event_filter-Regeln (threshold.append)
├── tests/                      # 140 Guard- + 11 KI- + 3 Admin-Tests + PowerShell-Fixtures
├── tools/                      # CI-Validatoren (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Gehärtete Linux-Container (read_only, cap_drop ALL, nur Loopback)
├── docs/                       # Einfache Installation, Architektur, STRIDE Threat Model, v5.0 Roadmap, Limits (12 Sprachen)
├── .github/                    # 7-Job-CI, CodeQL v4 (JS + Python), SLSA-Release, Issue-/PR-/RFC-Vorlagen
└── SNORT_WINDOWS_INTEGRATION.de.md / AUDITORIA.de.md / CHANGELOG.de.md / SECURITY.de.md / CONTRIBUTING.de.md
```

---

## 📚 Offizielles Wiki und Vollständige Dokumentation (12 Sprachen, Progressive Reihenfolge)

| Stufe | Dokument im Repo | Wiki-Seite | Inhalt |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.de.md](docs/INSTALACION-FACIL.de.md) | [1-Klick-Installationsanleitung](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion-de) | Kinderleichte Schritt-für-Schritt-Installation für Einsteiger |
| 🟢 1 | [docs/EDICIONES-WINDOWS.de.md](docs/EDICIONES-WINDOWS.de.md) | [Port-53-Lösung Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11-de) | Kompatibilität Windows Home/Pro/Ent & Port-53-Arbitrierung |
| 🟡 2 | [docs/TROUBLESHOOTING.de.md](docs/TROUBLESHOOTING.de.md) | [Runbook und Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery-de) | Wiederherstellung, Campus/VPN, Captive Portals & täglicher Support |
| 🟡 2 | [docs/ANALYZER.de.md](docs/ANALYZER.de.md) | [Browser- und OS-Härtung](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas-de) | 1-Min-Analyzer, ECH, deaktiviertes DoH & LAN-Protokolle |
| 🟠 3 | [docs/ARCHITECTURE.de.md](docs/ARCHITECTURE.de.md) | [Architektur und Datenfluss](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos-de) | 6-Schichten-Topologie, DNS-Profile, XDR & Manipulationsschutz |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.de.md](SNORT_WINDOWS_INTEGRATION.de.md) | [Natives Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11-de) | 76 Regeln, Npcap + WinDivert, DPAPI/Tor `ntfy` & Manager |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.de.md](docs/VERIFICACION-CERO-CONFIANZA.de.md) | [AI Sentinel und Täuschungsverkehr](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo-de) | 18 DNS-KI-Signale, CSPRNG-Täuschung & destruktive Tests |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local und KI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA-de) | 4 ONNX, 8B LLM, `wevtapi.dll` Sysmon, JA4, DNS-Bypass & Memscan |
| 🔴 4 | [docs/THREAT-MODEL.de.md](docs/THREAT-MODEL.de.md) | [Zero-Trust-Verifikation](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias-de) | STRIDE-/LINDDUN-Matrix, kritische Assets & reale Grenzen |
| 🔴 4 | [docs/ROADMAP-5.0.0.de.md](docs/ROADMAP-5.0.0.de.md) | [Roadmap, Forschung und Projekte](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos-de) | 5 thematische Projekte, 28 RFC-Issues (`#6`–`#33`) & 5 Milestones |
| 🔴 4 | [docs/LIMITS.de.md](docs/LIMITS.de.md) | [Benchmarks und Leistung](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento-de) | Transparente Grenzen, 0 ms Cache & 0 MiB VRAM im Leerlauf |

---

## 💚 Projekt unterstützen und Lizenz

100 % Open Source unter der [MIT-Lizenz](LICENSE). Wenn Ihnen das Projekt hilft, können Sie es direkt unter **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)) unterstützen.

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Richtlinien:** [CHANGELOG.de.md](CHANGELOG.de.md) · [AUDITORIA.de.md](AUDITORIA.de.md) · [SECURITY.de.md](SECURITY.de.md) · [CONTRIBUTING.de.md](CONTRIBUTING.de.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
