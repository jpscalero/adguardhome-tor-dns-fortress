# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Current version: 3.0.0** — Ordered **from the simplest basics (3 clicks, no IT knowledge needed) to the deepest layers** (6-layer architecture, 76-rule Snort IDS, Local Fortress XDR v4.5.2 with 4 ONNX + 8B LLM, and 5-Project / 28-RFC-Issue Roadmap). **174 automated tests** and **29/29 live checks**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.en.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.en.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.en.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Level 1 — Basic: Start in 3 Clicks (No IT Knowledge Needed)

### What does this project do in plain words?
1. **Blocks ads, trackers, and malicious websites** across your entire computer (browsers and apps).
2. **Hides which websites you visit from your ISP**, sending encrypted DNS queries through Tor without slowing down your videos, games, or downloads.
3. **Monitors and repairs itself automatically**, and you can verify or uninstall it anytime with a double-click.

### Super-easy installation (3 mouse steps, zero commands)

1. **Download the package:** go to **[Releases (Latest v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** and click `fortress-v3.0.0.zip` (or click the green **`Code` → `Download ZIP`** button above).
2. **Extract the folder:** right-click the ZIP file → **`Extract All...`** → click **`Extract`**.
3. **Double-click [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** when Windows asks if you allow changes, click **`Yes`** and wait a few minutes.

> [!TIP]
> **Never used GitHub or PowerShell before?** Read the **[Step-by-Step Easy Installation Guide](docs/INSTALACION-FACIL.en.md)** or open [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). The installer downloads everything from official pages while verifying digital signatures and SHA-256 hashes, creates your dashboard at `http://127.0.0.1:3000`, and saves your password safely in `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort and Fortress XDR are optional** (if you answer no, everything else still works).

### Your 5 one-click buttons (no console)

| File | What it does on double-click |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Installs and configures everything automatically from scratch |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Checks that the fortress is 100% active (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Reverts all changes and leaves Windows exactly as it was |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Verifies the Snort IDS intrusion detector (only if you enabled it) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Opens a simple 12-option menu to manage Snort |

### Windows & Network Compatibility (automatic)

Works on **Windows 10 and Windows 11 (64-bit)** over **Wi-Fi or Ethernet cable**. The installer automatically detects your Windows edition and applies only compatible features:

| Edition | Applied Profile | What it enables automatically |
| :--- | :--- | :--- |
| **Home** | Basic | Full DNS + Tor + Unbound core + firewall + failsafe + watchdog + analyzer |
| **Pro** | Advanced | Everything in Home + firewall/DNS logging, Defender audit (ASR/NP/CFA), App Control, BitLocker & Hyper-V/Sandbox |
| **Education** | Education | Everything in Pro + AppLocker, Credential Guard & Application Guard (read-only) |
| **Enterprise** | Enterprise | Everything in Education + consolidated `edition-hardening.report.json` report |

Details in [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md) and [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.en.md).

### 🆘 What if something fails or I lose Internet access?
1. **Quick diagnosis:** run `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Roll back in 10 seconds:** double-click [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (and `revert_snort.ps1` if you enabled Snort).
3. **University networks, hotels, or VPNs:** check [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md) and [docs/LIMITS.en.md](docs/LIMITS.en.md).

---

## 🟡 Level 2 — Intermediate: DNS Profiles, Privacy & Verification

### Advanced PowerShell Deployment (Administrator)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS Fortress (profiles: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Optional) Local recursive resolver Unbound (privacy profile, zero third parties)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Optional) Passive Snort IDS (76 rules + DPAPI alerts via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Optional) Local Fortress XDR (4 ONNX + on-demand 8B LLM + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> For hardened **Linux and Docker** (`read_only`, `cap_drop: ALL`, IPv4/IPv6 `nftables`): see [docs/LINUX.en.md](docs/LINUX.en.md).

### Sentinel Privacy: `AI_MODE`

| Mode | What leaves the host | Primary engine | Recommended use |
| :--- | :--- | :--- | :--- |
| `off` | **Nothing** | 18 local heuristic signals | Maximum simplicity without XDR |
| `local` | **Nothing** (`127.0.0.1:18443` / `11434`) | **Local Fortress XDR (4 ONNX + 8B LLM)** | **Maximum protection + zero cloud** |
| `aggregate` *(default)* | Salted HMAC hash + metrics only | Heuristics + local XDR bridge if active | Balanced daily usage |
| `full` | Full domain (via Tor `AI_USE_TOR=1`) | Deep debugging analysis | Controlled testing only |

### Live Verification & 174 Automated Tests

```powershell
# Comprehensive live diagnostics (29 checks, UAC auto-elevation)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Real-time analyzer (one manual pass; runs every minute)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Repository automated suites (174 tests)
npm test                   # 140 core, DoH bridge, watchdog & regression tests
npm run test:ai            # 11 DNS AI tests (18 features, baseline, feedback, guard)
npm run test:admin         # 3 elevated Windows ACL & health tests
npm run test:xdr           # 20 pytest tests for Fortress XDR v4.5.2
npm run lint:ps            # 71 .ps1 scripts with valid syntax & UTF-8 BOM
npm run validate:config    # YAML + privacy + anti-leak invariants
```

Independent negative tests (*Zero-Trust* against `8.8.8.8`/`853`, `dnssec-failed.org`, real Tor exit, `alert.ids`, and SHA-256) in [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.en.md).

---

## 🟠 Level 3 — Advanced: 6-Layer Architecture & Snort IDS (76 Rules)

> 📖 Formal design, DNS profiles, and fail-closed invariants in [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) and the [Official Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Home-en).

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 Workstation (Zero-Leak Loopback)"]
        Apps["🌐 Browsers + Applications<br/>(Native DoH/WebRTC blocked)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG Noise + Jitter"]
        Apps -->|UDP/TCP 53 0ms cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 DNS AI Layer + Fortress XDR v4.5.2 (100% Local)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 features · Baseline · HMAC Feedback"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · Lazy YARA"]
            Sensors["📡 Live Native Sensors<br/>Sysmon wevtapi.dll · Streaming JA4 tshark<br/>DNS Bypass (ID 3 vs 22) · HVCI RWX Memscan"]
            Graph["🕸️ Temporal Graph + On-Demand 8B LLM<br/>Foundation-Sec-8B + Devil's Advocate (0 MiB idle VRAM)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Resilience & Perimeter NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed Failsafe<br/>+ 1-min Analyzer + 10-min Guardian"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 rules)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Monitors & Repairs| AGH
        Watchdog -.->|Monitors & Repairs| Snort
    end

    subgraph Transport ["🧅 Anonymity & DPI Evasion"]
        Bridge["🔌 DoH/Tor Bridge (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Recursive Unbound (127.0.0.1:5335)<br/>privacy profile · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP Segmentation · SNI Obfuscation"]
    end

    subgraph External ["🌍 Internet / Tor Network"]
        Resolvers["🔒 Primary Quad9 + Fallback Cloudflare (DoH)<br/>+ DNSSEC Root Servers (privacy profile)"]
        Onion["🧅 .onion Hidden Services"]
    end

    AGH -->|tor profile| Bridge
    AGH -->|privacy profile| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI Alerts via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### Verified Technical Pillars

| Layer | Components | Verified Guarantees |
| :--- | :--- | :--- |
| **🧅 Armored DNS Plane** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profiles (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), `IsolateSOCKSAuth` rotation, `CookieAuthentication 1`, WFP blocking of DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353`, and DoH IPs `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 local signals (DGA, phishing/homoglyphs, TXT/NXDOMAIN tunneling, Fast-Flux, beaconing), salted HMAC cache, allowlist respected during triage, strict redaction outside `AI_MODE=full`, and atomic quarantine with rollback. |
| **🔎 Perimeter Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 local ASCII rules** validated with `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, `.onion` leaks, Cobalt Strike/Sliver/IRC C2, WinRM/WMI/SMB/Kerberos lateral movement, CertUtil/BITS/HTA/DLL/MSI LOLBins, Nmap, SSH/RDP, WPAD), anti-noise `threshold.conf`, scoped ACLs, and fail-closed DPAPI `ntfy` alerts via Tor. |
| **🐕 Self-Healing & ACLs** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Staged Watchdog v3.1, fail-closed failsafe by default, 60 s analyzer, clean port 53 arbitration (`IcsDnsEnabled=0`), automatic purge of residual ACEs (`S-1-5-21-...`), LLMNR/NetBIOS/WPAD/SMBv1 lockdown, and SHA-256 + Authenticode manifest. |

> [!IMPORTANT]
> **Two compatible releases for Snort IDS:** The DNS + XDR core is published here with **76 integrated rules**; **Snort IDS** also has its own repository ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) for standalone installations without AdGuard/Tor. Full guide in [SNORT_WINDOWS_INTEGRATION.en.md](SNORT_WINDOWS_INTEGRATION.en.md).

### ⚠️ Known Risks & Operational Limitations

1. **GoodbyeDPI (`WinDivert`) and anti-cheats/EDRs:** some kernel anti-cheats (*Vanguard*, *EAC*, *BattlEye*) may conflict with `WinDivert64.sys`; you can stop `GoodbyeDPI` without losing DNS-over-Tor or Fortress XDR.
2. **Cold latency on Tor:** the first cache miss across 3 hops takes `200–800 ms`; the 32 MB optimistic RAM cache absorbs repeat lookups in **0 ms**.
3. **High-risk TLDs:** `.zip`, `.mov`, `.country`, etc. are blocked by default; add targeted exceptions (`@@||example.zip^`) in AdGuard if needed.

---

## 🔴 Level 4 — Deep Dive: Local Fortress XDR v4.5.2, STRIDE Model & 5 Projects (`v3.1 → v5.0`)

### 🧬 Local Fortress XDR (v4.5.2 — 100% Offline)

The [`fortress-xdr/`](fortress-xdr/README.txt) directory includes the complete source code of the local XDR engine with zero cloud dependencies (`.onnx`/`.gguf` models and SQLite databases are trained or downloaded locally into `C:\FortressXDR\` and never committed to the repository):

- **Native engines and sensors:** `127.0.0.1:18443` loopback API (256-bit Bearer), **4 ONNX engines** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) with fail-closed SHA-256 verification (`xdr_integrity.py`), **400 Sigma rules**, **lazy YARA** (120 s TTL), **native `wevtapi.dll` Sysmon reader** (zero PowerShell subprocesses), **streaming JA4** (`tshark`), **DNS Bypass** detector (Sysmon 3 vs 22 + `Dnscache`), **HVCI RWX Memscan**, and anti-FP **Temporal Graph**.
- **On-demand 8B LLM & verified Red Team:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` with **Devil's Advocate** consensus, orphan cleanup, and **0 MiB idle VRAM** (~15–85 MB RAM). Real Red Team metrics: **`0/520` FP**, `98.64%` DGA (`100%` dictionary), `100%` tunneling/phishing/bypass, and `20/20` Kill Chains. Runs in **`DRY_RUN=1`** by default.

### 🗺️ 5 Specialized Projects & 28 RFC Issues (`#6`–`#33`)

The deep research roadmap (`v3.1 → v5.0`) is organized into **5 thematic Projects**, **5 Milestones**, and **28 technical RFC Issues**:

| Project | Deep Research Focus | RFC Issues |
| :--- | :--- | :---: |
| **1. Local AI & Next-Gen Fortress XDR** | GraphSAGE ONNX GNN, 4 QLoRA GGUF adapters, adversarial training + Conformal Prediction, Active Learning + vector RAG, ETW-TI/Sleep Mask, and reversible auto-response | `#6`–`#11`, `#23`, `#32` |
| **2. DNS Server, Privacy & Cryptography** | Multi-DoH HMAC sharding, **ODoH (RFC 9230)** over Tor, **SPKI pinning + Post-Quantum `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Captive Portal, ECH, and Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 & Next-Gen NIDS** | Offline CI PCAP suite, bidirectional Snort↔XDR↔AdGuard pipeline, ET Open updater via Tor, **Snort 3 Win64 Npcap**, and **Suricata 7/8 + native JA4 + EVE JSON** | `#20`–`#24` |
| **4. WFP Kernel, Rust Arti, Anti-Forensics & Hyper-V** | Kernel WFP `default-deny` killswitch, **Arti (Rust) + Vanguards + CGO**, anonymous NTS/`sdwdate` time + passive NCSI + no `hiberfil.sys`, and Whonix-style Hyper-V gateway + RAM-only amnesic mode | `#25`–`#28` |
| **5. Supply Chain, AllSigned, Linux/OpenWrt & Quality** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + HMAC-DPAPI manifest, CycloneDX SBOM + reproducible ZIP + OpenSSF Scorecard ≥ 9.0, fuzzing, `127.0.0.1` Dashboard + Prometheus, and Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

To automatically create and link all **5 Projects** under the GitHub **Projects** tab:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Full details in [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.en.md), [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.en.md), and [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Repository Structure

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Level 1: 1-click
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # AdGuard, Tor, Unbound, Snort (76 rules), PSL & .env.example templates
├── scripts/                    # Installer, DoH/Tor bridge, AI DNS Sentinel (5 modules), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Local XDR v4.5.2 Engine (14 Python modules, Sysmon XML, ONNX/QLoRA training, Red Team, 20 tests)
├── launchers/                  # Silent .vbs launchers without unsafe PATH lookup
├── extras/snort/               # Wrappers, synced rules & event_filter rules (threshold.append)
├── tests/                      # 140 guard + 11 AI + 3 admin tests + PowerShell fixtures
├── tools/                      # CI validators (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Hardened Linux containers (read_only, cap_drop ALL, loopback only)
├── docs/                       # Easy Install, Architecture, STRIDE Threat Model, v5.0 Roadmap, Limits (12 languages)
├── .github/                    # 7-job CI, CodeQL v4 (JS + Python), SLSA Release, Issue/PR/RFC templates
└── SNORT_WINDOWS_INTEGRATION.en.md / AUDITORIA.en.md / CHANGELOG.en.md / SECURITY.en.md / CONTRIBUTING.en.md
```

---

## 📚 Official Wiki & Complete Documentation (12 Languages, Progressive Order)

| Level | Repo Document | Wiki Page | Content |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.en.md) | [1-Click Installation Guide](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion-en) | Super-easy step-by-step install for beginners |
| 🟢 1 | [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md) | [Windows 11 Port 53 Fix](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11-en) | Windows Home/Pro/Ent compatibility & port 53 arbitration |
| 🟡 2 | [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md) | [Operations Runbook & Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery-en) | Recovery, campus/VPN, captive portals & daily support |
| 🟡 2 | [docs/ANALYZER.en.md](docs/ANALYZER.en.md) | [Browser & OS Hardening](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas-en) | 1-min analyzer, ECH, disabled DoH & LAN protocols |
| 🟠 3 | [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) | [Architecture & Data Flow](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos-en) | 6-layer topology, DNS profiles, XDR & anti-tampering |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.en.md](SNORT_WINDOWS_INTEGRATION.en.md) | [Native Snort IDS on Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11-en) | 76 rules, Npcap + WinDivert, DPAPI/Tor `ntfy` & manager |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.en.md) | [AI Sentinel & Decoy Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo-en) | 18 DNS AI signals, CSPRNG decoy & destructive tests |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Local Fortress XDR & AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA-en) | 4 ONNX, 8B LLM, `wevtapi.dll` Sysmon, JA4, DNS Bypass & Memscan |
| 🔴 4 | [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.en.md) | [Zero-Trust Verification](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias-en) | STRIDE/LINDDUN matrix, critical assets & real limits |
| 🔴 4 | [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.en.md) | [Roadmap, Research & Projects](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos-en) | 5 thematic Projects, 28 RFC Issues (`#6`–`#33`) & 5 Milestones |
| 🔴 4 | [docs/LIMITS.en.md](docs/LIMITS.en.md) | [Benchmarks & Performance](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento-en) | Transparent limits, 0 ms cache & 0 MiB idle VRAM |

---

## 💚 Support the Project & License

100% open source under the [MIT License](LICENSE). If you find it useful, you can support the project directly at **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Author:** [@jpscalero](https://github.com/jpscalero)
- **Policies:** [CHANGELOG.en.md](CHANGELOG.en.md) · [AUDITORIA.en.md](AUDITORIA.en.md) · [SECURITY.en.md](SECURITY.en.md) · [CONTRIBUTING.en.md](CONTRIBUTING.en.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
