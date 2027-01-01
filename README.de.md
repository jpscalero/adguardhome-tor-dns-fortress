# 🛡️ AdGuard Home + Tor DNS-Datenschutzfestung & Lokales XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktuelle Version: 3.0.0** — Einheitliche Plattform für **DNS-Datenschutz, Anti-Zensur-Umgehung, 100 % lokale KI/XDR-Erkennung und Perimeter-NIDS** für Windows 11/10 (mit Linux/Docker-Profil): AdGuard Home + Tor SOCKS5/DNSPort + Rekursiver Unbound + GoodbyeDPI + **AI DNS Sentinel (18 Signale + Baseline + Feedback)** + **Lokales Fortress XDR v4.5.2 (4 ONNX-Modelle + On-Demand-8B-LLM + natives `wevtapi.dll`-Sysmon + Streaming-JA4 + DNS-Bypass + HVCI-Memscan + Kill-Chain-Graph)** + **Snort IDS (76 Regeln)** + Selbstheilender Watchdog v3.1. **174 automatisierte Tests** (`140` Guard + `11` KI + `3` Admin + `20` XDR-pytest) und **29/29 Live-Prüfungen**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.de.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.de.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Lokale%20Regeln-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.de.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Zum ersten Mal hier?** Folgen Sie der **[Anleitung zur einfachen Installation](docs/INSTALACION-FACIL.de.md)** oder doppelklicken Sie auf [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): Sie lädt AdGuard Home, Tor Expert Bundle und GoodbyeDPI mit SHA-256- und Authenticode-Prüfung herunter, legt Ihr Panel-Konto ohne Klartext-Passwörter in der CLI an und macht die gesamte Festung in einem Schritt einsatzbereit.

> [!IMPORTANT]
> **Zwei kompatible Releases für Snort IDS:** Der DNS- + XDR-Kern erscheint hier; **Snort IDS** besitzt zudem ein eigenes Repository ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) für eigenständige Deployments. In diesem Repository ist Snort mit **76 verifizierten Regeln**, DPAPI-verschlüsselten `ntfy`-Benachrichtigungen über Tor und direkter Korrelation mit **Fortress XDR** integriert.

---

## 🏛️ 6-Schichten-Architektur (v3.0.0)

> 📖 Formales Design, Fail-Closed-Invarianten und vollständige Datenflüsse in [docs/ARCHITECTURE.de.md](docs/ARCHITECTURE.de.md) und im [Offiziellen Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 Workstation (Zero-Leak Loopback)"]
        Apps["🌐 Browser + Anwendungen<br/>(Natives DoH/WebRTC deaktiviert)"]
        Decoy["🎲 Decoy-DNS (decoy_dns.js)<br/>CSPRNG-Rauschen + Jitter"]
        Apps -->|UDP/TCP 53 0ms Cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 DNS-KI-Schicht + Fortress XDR v4.5.2 (100% Lokal)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 Merkmale · Baseline · HMAC-Feedback"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · Lazy YARA"]
            Sensors["📡 Native Live-Sensoren<br/>Sysmon wevtapi.dll · Streaming-JA4 tshark<br/>DNS-Bypass (ID 3 vs 22) · HVCI-RWX-Memscan"]
            Graph["🕸️ Temporaler Graph + On-Demand-8B-LLM<br/>Foundation-Sec-8B + Advocatus Diaboli (0 MiB Idle-VRAM)"]
            Sentinel <-->|Bearer-Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Resilienz & Perimeter-NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed-Failsafe<br/>+ 1-Min-Analyzer + 10-Min-Wächter"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 Regeln)<br/>DoH-Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Überwacht & Repariert| AGH
        Watchdog -.->|Überwacht & Repariert| Snort
    end

    subgraph Transport ["🧅 Anonymität & Anti-DPI-Umgehung"]
        Bridge["🔌 DoH/Tor-Brücke (127.0.0.1:5336)<br/>EDNS0-Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekursiver Unbound (127.0.0.1:5335)<br/>Profil privacy · QNAME-Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP-Segmentierung · SNI-Verschleierung"]
    end

    subgraph External ["🌍 Internet / Tor-Netzwerk"]
        Resolvers["🔒 Quad9 Haupt- + Cloudflare Backup-Resolver (DoH)<br/>+ DNSSEC-Root-Nameserver (Profil privacy)"]
        Onion["🧅 Versteckte .onion-Dienste"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI-Meldungen via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Technische Säulen von v3.0.0

| Schicht | Komponenten | Verifizierte Garantien |
| :--- | :--- | :--- |
| **🧅 Gehärtete DNS-Ebene** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 Profile (`tor`, `privacy`, `speed`, `censorship`), 128 B *EDNS0 Padding* (RFC 8467), `IsolateSOCKSAuth`-Rotation, `CookieAuthentication 1`, WFP-Sperre für DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` und bekannte DoH-IPs auf Port `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 lokale Signale (DGA, Phishing/Homoglyphen, TXT/NXDOMAIN-Tunneling, Fast-Flux, Beaconing), gesalzener HMAC-Cache, respektierte Allowlist bei der Triage, strikte Schwärzung außerhalb von `AI_MODE=full` und atomare Quarantäne mit Rollback. |
| **🧬 Lokales Fortress XDR v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | Loopback-API `127.0.0.1:18443` mit 256-Bit-Bearer-Token, **4 ONNX-Engines**, **400 Sigma-Regeln**, **Lazy-YARA** (120 s TTL), **nativer `wevtapi.dll`-Sysmon-Leser** (null PowerShell-Subprozesse), **Streaming-JA4** (`tshark`), **DNS-Bypass-Detektor** (Sysmon 3 vs 22 + `Dnscache`), HVCI-kompatibler **RWX-Memscan**, Anti-FP-**Temporal-Graph** und **On-Demand-8B-LLM** mit **Advocatus-Diaboli**-Konsens, automatischer Bereinigung verwaister Prozesse und **0 MiB VRAM im Leerlauf**. |
| **🔎 Perimeter-Snort-IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 lokale ASCII-Regeln** validiert mit `snort -T` (TCP/UDP/SNI-DoH-Bypass, DNS-Tunneling, `.onion`-Lecks, Cobalt Strike/Sliver/IRC-C2, Lateral Movement über WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), Anti-Rausch-`threshold.conf`, bereichsbasierte ACLs und Fail-Closed-DPAPI-`ntfy`-Meldungen über Tor. |
| **🐕 Selbstheilung & Härtung** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Gestufter Watchdog v3.1, standardmäßig Fail-Closed-Failsafe, Echtzeit-Analyzer alle 60 s, sichere Port-53-Arbitrierung (`IcsDnsEnabled=0`), automatische Bereinigung verbliebener ACEs (`S-1-5-21-...`), Abschaltung von LLMNR/NetBIOS/WPAD/SMBv1, SHA-256- + Authenticode-Manifest und Profile pro Windows-Edition. |
| **🔬 Qualität, CI & Supply Chain** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 automatisierte Tests**, 7/7 CI-Jobs (Windows PS 5.1 + Ubuntu Node + Config + Release-Archiv + vollständiger Verlauf `gitleaks` + Docs/12 Sprachen/Mermaid/Links), **CodeQL v4 (JavaScript + Python)** und Releases mit **SLSA Build Provenance**. |

---

## 🚀 Schnellbereitstellung (Windows 11 / 10)

### Option A — Automatische 1-Klick-Installation (empfohlen)

1. Laden Sie das verifizierte Paket aus [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) herunter (oder `git clone`).
2. Entpacken Sie es und doppelklicken Sie auf [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. Der Assistent lädt alle Komponenten mit **SHA-256 + Authenticode**-Prüfung herunter, konfiguriert AdGuard Home per API ohne Passwörter in der CLI (`PANEL-CREDENCIALES.txt` wird mit restriktiver ACL erstellt), richtet die Festung ein und fragt, ob Snort IDS integriert werden soll.

### Option B — Erweiterte PowerShell-Bereitstellung (Administrator)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS-Festung (Profile: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Optional) Eigener rekursiver Unbound-Resolver (Profil privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Optional) Passives Snort IDS (76 Regeln + DPAPI-ntfy über Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Optional) Lokales Fortress XDR (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Für Linux (gehärtetes `read_only`-Docker + Anti-Leck-IPv4/IPv6-`nftables`): siehe [docs/LINUX.de.md](docs/LINUX.de.md).

---

## 🧬 Lokales Fortress XDR (v4.5.2)

Das Verzeichnis [`fortress-xdr/`](fortress-xdr/README.txt) enthält den vollständigen Quellcode der lokalen XDR-Engine ganz ohne Cloud-Abhängigkeiten (binäre `.onnx`/`.gguf`-Modelle und SQLite-Datenbanken werden lokal unter `C:\FortressXDR\` über die Skripte in `fortress-xdr/training/` und `xdr_intel_updater.py` trainiert oder geladen und niemals ins Repository eingecheckt):

- **Verifizierte Produktionslatenz und Ressourcenbedarf:** Daemon ~15–85 MB RAM im Leerlauf, CPU-ONNX-Inferenz < 10 ms, **0 MiB VRAM im Leerlauf** (das LLM `Foundation-Sec-8B` wird nur bei Bedarf geladen, wenn ein Ereignis `LLM_MIN_CPU_SCORE` überschreitet oder eine Kill Chain auslöst, und nach 60 s Inaktivität inklusive Bereinigung verwaister Prozesse wieder entladen).
- **Verifiziertes Red Teaming (echtes LLM):** `0/520` Fehlalarme, `98,64 %` DGA-Erkennung (`100 %` Wörterbuch-DGA), `100 %` DNS-Tunneling, `100 %` Phishing, `100 %` DNS-Bypass, `20/20` Kill Chains und `20/20` Konsens mit Advocatus Diaboli.
- **Sicherer Standardmodus (`DRY_RUN=1`):** auditiert, korreliert und meldet Vorfälle, ohne kritische Prozesse zu beenden oder die DNS-Konnektivität zu unterbrechen.
- **Fail-Closed-Integrität:** `xdr_integrity.py` prüft vor dem Laden den SHA-256-Hash jedes `.onnx`- und `.gguf`-Modells gegen das Manifest.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Lokale Regeln)

Passive Erfassung über **Npcap** in Koexistenz mit `WinDivert` (GoodbyeDPI), ohne Port `53` zu berühren. In `v3.0.0` wächst der Regelsatz [`config/local.rules`](config/local.rules) von **56 auf 76 mit `snort -T` validierte Regeln**:

- **DNS/DoT/DoQ/DoH-Leckschutz (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** erkennt UDP/TCP `:53`-Lecks, DoT `:853/TCP`, DoQ `:853/UDP`, **direktes TCP/UDP `443`-DoH** zu Cloudflare/Google/Quad9/OpenDNS, öffentliche DoH-SNI, überdimensionierte UDP-DNS-Anfragen (`dsize:>200`, Tunneling) sowie `.onion`-Lecks außerhalb von Tor.
- **C2, Backdoors & Lateral Movement (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** Nmap-Scans (SYN/FIN/XMAS/NULL/Payload), SSH/RDP/SMB-Brute-Force, klassische und moderne C2-Ports (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC-C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) und Kerberos/LDAP (`88/389/636`).
- **LOLBins, Gefährliche Downloads & LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, WPAD-Angriffe (`/wpad.dat`), User-Agents `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, HTTP-Downloads `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` sowie NTP-Bursts (`:123`).

Alle Details, der interaktive Manager (`GESTOR_SNORT.cmd`), die Prüfung (`COMPROBAR_SNORT.cmd`) und der vollständige Rückbau (`revert_snort.ps1`) stehen in [SNORT_WINDOWS_INTEGRATION.de.md](SNORT_WINDOWS_INTEGRATION.de.md).

---

## 🪟 Kompatibilität nach Windows-Edition und Netzwerk

| Edition | Angewendetes Profil | Automatische Abdeckung |
| :--- | :--- | :--- |
| **Home** | Basis | Kern-DNS/Tor/Unbound/Firewall/Failsafe/Watchdog/Analyzer |
| **Pro** | Erweitert | Alles aus Home + Firewall-/DNS-Client-Protokollierung, Defender-Audit (ASR/NP/CFA), App Control, BitLocker und Hyper-V/Sandbox |
| **Education** | Bildung | Alles aus Pro + AppLocker, Credential Guard und Application Guard (Nur-Lese-Audit) |
| **Enterprise** | Unternehmen | Alles aus Education + konsolidierter Bericht `edition-hardening.report.json` |

Funktioniert über **Ethernet, WLAN und virtuelle Adapter**: alle Nicht-Loopback-Adapter mit IP-Adresse setzen IPv4 `127.0.0.1` (sowie `::1`, sobald der IPv6-Stack aktiv ist). Siehe [docs/EDICIONES-WINDOWS.de.md](docs/EDICIONES-WINDOWS.de.md) und [docs/DNS-ALL-INTERFACES-2026-11-28.de.md](docs/DNS-ALL-INTERFACES-2026-11-28.de.md).

---

## 🧪 Prüfung, Diagnose und Testsuite

```powershell
# Umfassende Live-Diagnose (29 Prüfungen, automatische UAC-Elevation)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Snort-IDS-Diagnose und interaktiver Manager mit 12 Optionen
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Echtzeit-Analyzer (ein manueller Durchlauf)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Automatisierte Repository-Testsuiten (174 Tests)
npm test                   # 140 Kern-, DoH-Brücken-, Watchdog- und Regressionstests
npm run test:ai            # 11 DNS-KI-Tests (Features, Baseline, Feedback, Guard)
npm run test:admin         # 3 erhöhte Windows-ACL- und Health-Tests
npm run test:xdr           # 20 pytest-Tests für Fortress XDR v4.5.2
npm run lint:ps            # 71 .ps1-Skripte mit gültiger Syntax und UTF-8-BOM
npm run validate:config    # YAML- + Datenschutz- + Anti-Leck-Invarianten
```

Unabhängige Negativtests (*Zero-Trust* gegen `8.8.8.8`/`853`, `dnssec-failed.org`, echten Tor-Exit, `alert.ids` und SHA-256-Integrität) in [docs/VERIFICACION-CERO-CONFIANZA.de.md](docs/VERIFICACION-CERO-CONFIANZA.de.md).

---

## 🔒 Datenschutz des Sentinels: `AI_MODE`

| Modus | Was den Host verlässt | Haupt-Engine | Empfohlener Einsatz |
| :--- | :--- | :--- | :--- |
| `off` | **Nichts** | Lokale Heuristiken + 18 Merkmale | Absoluter Datenschutz ohne XDR |
| `local` | **Nichts** (`127.0.0.1:18443` / `11434`) | **Lokales Fortress XDR (4 ONNX + 8B-LLM)** | **Maximaler Schutz + null Cloud** |
| `aggregate` *(Standard)* | Nur gesalzener HMAC-Hash + statistische Kennzahlen | Heuristiken + lokales XDR falls aktiv | Ausgewogener Alltagsbetrieb |
| `full` | Vollständige Domain (über Tor bei `AI_USE_TOR=1`) | Tiefenanalyse im Debugging | Nur für kontrollierte Tests |

---

## 🗺️ Master-Roadmap & Tiefenforschung (`v3.1 → v5.0`)

Die tiefgehende Weiterentwicklung des Projekts ist in **5 Milestones** und **28 technische RFC-Issues (`#6`–`#33`)** auf GitHub entlang von 6 Achsen gegliedert:

- **KI & Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GraphSAGE-ONNX-GNN auf dem temporalen Graphen, 4 signierte QLoRA-GGUF-Adapter, Adversarial Training + Conformal Prediction, Active Learning + lokales Vektor-RAG, fortgeschrittene Injection-Erkennung (Sleep Mask / NTDLL) und reversible gestufte Auto-Response.
- **DNS-Server & Kryptografie (`area:dns-privacy`, `#12`–`#19`):** HMAC-Multi-DoH-Sharding über disjunkte Tor-Circuits, **ODoH (RFC 9230)** über Tor, **SPKI-Pinning + Post-Quanten-TLS `X25519MLKEM768` (RFC 10024)**, Anti-Rebinding in der DoH-Brücke, SMHNR-Sperre + Event-Log-Überwachung 4946–4948, Captive-Portal-Modus mit hartem Auto-Close, End-to-End-ECH und Decoy-DNS der 2. Generation.
- **Snort IDS & Next-Gen-NIDS (`area:snort-ids`, `#20`–`#24`):** Offline-PCAP-Testsuite für alle 76+ Regeln, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) mit nativem JA4 + EVE JSON → XDR**, bidirektionale Korrelation Snort ↔ XDR ↔ AdGuard und Community-Feed-Updater über Tor mit Fail-Closed-`snort -T`.
- **Kernel, Anti-Forensik & Kompartimentierung (`area:kernel-hardening`, `#25`–`#28`):** WFP-`default-deny`-Killswitch, **Arti (Rust) + Vanguards + CGO**, anonyme Zeitsynchronisation NTS/`sdwdate` + passives NCSI + ohne `hiberfil.sys` sowie Hyper-V-Gateway im Whonix-Stil + amnesisches RAM-Only-Profil.
- **Supply Chain & Observability (`area:supply-chain` / `area:observability`, `#29`–`#33`):** virtuelle `NT SERVICE`-Konten, PowerShell `AllSigned` + HMAC-DPAPI-Manifest, CycloneDX-SBOM + reproduzierbare Builds + OpenSSF Scorecard ≥ 9.0, kontinuierliches DNS/SOCKS5/XDR-Fuzzing, Loopback-Web-Dashboard `127.0.0.1` + Prometheus sowie Linux-`systemd` + eBPF + OpenWrt-VLAN-Parität.

Alle Details finden sich in [docs/ROADMAP-5.0.0.de.md](docs/ROADMAP-5.0.0.de.md), in den [RFC-Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) und auf der Wiki-Seite [Roadmap, Forschung und Projekte](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Zur Synchronisation des GitHub-Projects-v2-Boards mit allen 28 Issues nach `gh auth refresh -s project,read:project` dient `tools/sync-github-project.ps1`.

---

## ⚠️ Bekannte Risiken und Betriebsgrenzen

1. **GoodbyeDPI (`WinDivert`) und Anti-Cheats/EDRs:** einige Kernel-Anti-Cheats (*Vanguard*, *EAC*, *BattlEye*) können mit `WinDivert64.sys` kollidieren; Sie können `GoodbyeDPI` stoppen, ohne DNS über Tor oder Fortress XDR zu verlieren.
2. **Kaltstart-Latenz in Tor:** der erste Cache-Miss über 3 Hops dauert `200–800 ms`; der optimistische 32-MB-RAM-Cache beantwortet Wiederholungen in **0 ms**.
3. **Hochrisiko-TLDs:** `.zip`, `.mov`, `.country` usw. werden standardmäßig blockiert; fügen Sie gezielte Ausnahmen (`@@||beispiel.zip^`) hinzu, falls benötigt.
4. **Universitätsnetze, Captive Portals und VPNs:** lesen Sie [docs/TROUBLESHOOTING.de.md](docs/TROUBLESHOOTING.de.md) und die reale Abgrenzung in [docs/LIMITS.de.md](docs/LIMITS.de.md).

---

## 📁 Repository-Struktur

```text
adguardhome-tor-dns-fortress/
├── config/                     # Vorlagen für AdGuard, Tor, Unbound, Snort (76 Regeln), PSL und .env.example
├── scripts/                    # Installer, DoH/Tor-Brücke, AI DNS Sentinel (5 Module), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Lokale XDR-Engine v4.5.2 (14 Python-Module, Sysmon XML, ONNX/QLoRA-Training, Red Team, 20 Tests)
├── launchers/                  # Stille .vbs-Starter ohne unsichere PATH-Suche
├── extras/snort/               # Wrapper, synchronisierte Regeln und event_filter-Einträge (threshold.append)
├── tests/                      # 140 Guard-Tests + 11 KI + 3 Admin + PowerShell-Fixtures
├── tools/                      # CI-Validatoren (i18n, Links, Version, md-quality, Mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Gehärtete Linux-Container (read_only, cap_drop ALL, nur Loopback)
├── docs/                       # Architektur, STRIDE-Bedrohungsmodell, Roadmap v5.0, Grenzen, Anleitungen (12 Sprachen)
├── .github/                    # 7-Job-CI, CodeQL v4 (JS + Python), SLSA-Release, Issue/PR/RFC-Vorlagen
├── INSTALAR-TODO.cmd           # 1-Klick-Bereitstellung verifiziert via SHA-256 und Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Offizielles Wiki & Dokumentation (12 Sprachen)

Die gesamte enzyklopädische Dokumentation auf Stand **v3.0.0** befindet sich im **[Offiziellen GitHub-Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Dokument im Repo | Seite im Wiki | Inhalt |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.de.md](docs/INSTALACION-FACIL.de.md) | [1-Klick-Installationsanleitung](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Schritt-für-Schritt-Bereitstellung für Einsteiger und Profis |
| [docs/ARCHITECTURE.de.md](docs/ARCHITECTURE.de.md) | [Architektur & Datenfluss](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6-Schichten-Topologie, DNS-Profile, XDR und Manipulationsschutz |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Lokales Fortress XDR & KI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, 8B-LLM, natives Sysmon, Streaming-JA4, DNS-Bypass und Memscan |
| [SNORT_WINDOWS_INTEGRATION.de.md](SNORT_WINDOWS_INTEGRATION.de.md) | [Natives Windows 11 Snort IDS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 Regeln, Npcap + WinDivert, DPAPI/Tor-`ntfy` und Manager |
| [docs/THREAT-MODEL.de.md](docs/THREAT-MODEL.de.md) | [Zero-Trust-Verifizierung](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | STRIDE/LINDDUN-Matrix, Schutzgüter und destruktive Tests |
| [docs/ROADMAP-5.0.0.de.md](docs/ROADMAP-5.0.0.de.md) | [Roadmap, Forschung & Projekte](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC-Issues (`#6`–`#33`) und 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.de.md](docs/TROUBLESHOOTING.de.md) | [Runbook & Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Wiederherstellung, Campus/VPN-Betrieb und forensische Diagnose |
| [docs/LIMITS.de.md](docs/LIMITS.de.md) | [Benchmarks & Leistung](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Geschützter Bereich, Grenzen und reale Messwerte |
| [docs/ANALYZER.de.md](docs/ANALYZER.de.md) | [KI-Sentinel & Decoy-Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 1-Min-Analyzer, DGA-Entropie, Baseline und Täuschungsverkehr |
| [docs/WINDOWS_PORT_53_FIX.de.md](docs/WINDOWS_PORT_53_FIX.de.md) | [Port-53-Lösung Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Reversible Neutralisierung von `SharedAccess` / ICS |

---

## 🆘 Wenn etwas fehlschlägt

1. **Kein Internet nach einer Änderung:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Status und automatische Reparaturen prüfen:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Zustand des lokalen XDR prüfen:** `GET http://127.0.0.1:18443/v1/health` mit dem Bearer-Token aus `C:\FortressXDR\config\api.token` abfragen.
4. **Vollständig rückgängig machen:** `scripts\uninstall_fortress.ps1` (behält Daten außer bei `-RemoveData`) und `revert_snort.ps1` für Snort.

---

## 💚 Projekt unterstützen & Lizenz

100 % Open-Source-Projekt unter der [MIT-Lizenz](LICENSE). Wenn es Ihnen hilft, können Sie es direkt unter **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)) unterstützen.

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Richtlinien:** [CHANGELOG.de.md](CHANGELOG.de.md) · [AUDITORIA.de.md](AUDITORIA.de.md) · [SECURITY.de.md](SECURITY.de.md) · [CONTRIBUTING.de.md](CONTRIBUTING.de.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
