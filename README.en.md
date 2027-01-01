# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Current version: 3.0.0** — Unified platform for **DNS Privacy, Anti-Censorship Evasion, 100% Local AI/XDR, and Perimeter NIDS** for Windows 11/10 (with Linux/Docker profile): AdGuard Home + Tor SOCKS5/DNSPort + Recursive Unbound + GoodbyeDPI + **AI DNS Sentinel (18 signals + baseline + feedback)** + **Local Fortress XDR v4.5.2 (4 ONNX models + on-demand 8B LLM + native `wevtapi.dll` Sysmon + streaming JA4 + DNS Bypass + HVCI Memscan + Kill-Chain Graph)** + **Snort IDS (76 rules)** + Self-Healing Watchdog v3.1. **174 automated tests** (`140` guard + `11` AI + `3` admin + `20` XDR pytest) and **29/29 live checks**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.en.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.en.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.en.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **First time here?** Follow the **[Easy Installation Guide](docs/INSTALACION-FACIL.en.md)** or double-click [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): it downloads AdGuard Home, Tor Expert Bundle, and GoodbyeDPI with SHA-256 and Authenticode verification, creates your dashboard user without exposing passwords on the CLI, and brings the entire fortress online in one step.

> [!IMPORTANT]
> **Two compatible releases for Snort IDS:** The DNS + XDR core is published here; **Snort IDS** also has its own dedicated repository ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) for standalone deployments. In this repository, Snort is integrated with **76 verified rules**, DPAPI-encrypted `ntfy` notifications over Tor, and direct correlation with **Fortress XDR**.

---

## 🏛️ 6-Layer Architecture (v3.0.0)

> 📖 Formal design, fail-closed invariants, and full data flows in [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) and the [Official Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 Workstation (Zero-Leak Loopback)"]
        Apps["🌐 Browsers + Applications<br/>(Native DoH/WebRTC disabled)"]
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

    subgraph Transport ["🧅 Anonymity & Anti-DPI Evasion"]
        Bridge["🔌 DoH/Tor Bridge (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Recursive Unbound (127.0.0.1:5335)<br/>privacy profile · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP Segmentation · SNI Obfuscation"]
    end

    subgraph External ["🌍 Internet / Tor Network"]
        Resolvers["🔒 Quad9 Primary + Cloudflare Backup (DoH)<br/>+ DNSSEC Root Nameservers (privacy profile)"]
        Onion["🧅 .onion Hidden Services"]
    end

    AGH -->|tor profile| Bridge
    AGH -->|privacy profile| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI alerts via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Technical Pillars of v3.0.0

| Layer | Components | Verified Guarantees |
| :--- | :--- | :--- |
| **🧅 Hardened DNS Plane** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profiles (`tor`, `privacy`, `speed`, `censorship`), 128 B *EDNS0 Padding* (RFC 8467), `IsolateSOCKSAuth` rotation, `CookieAuthentication 1`, WFP blocking of DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353`, and known DoH IPs on `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 local signals (DGA, phishing/homoglyphs, TXT/NXDOMAIN tunneling, Fast-Flux, beaconing), salted HMAC cache, allowlist honored during triage, strict redaction outside `AI_MODE=full`, and atomic quarantine with rollback. |
| **🧬 Local Fortress XDR v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | Loopback API `127.0.0.1:18443` with 256-bit Bearer token, **4 ONNX engines**, **400 Sigma rules**, **lazy YARA** (120 s TTL), **native `wevtapi.dll` Sysmon reader** (zero PowerShell subprocesses), **streaming JA4** (`tshark`), **DNS Bypass detector** (Sysmon 3 vs 22 + `Dnscache`), HVCI-compatible **RWX Memscan**, anti-FP **Temporal Graph**, and **on-demand 8B LLM** with **Devil's Advocate** consensus, automatic orphan cleanup, and **0 MiB idle VRAM**. |
| **🔎 Perimeter Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 local ASCII rules** validated with `snort -T` (TCP/UDP/SNI DoH bypass, DNS tunneling, `.onion` leaks, Cobalt Strike/Sliver/IRC C2, WinRM/WMI/SMB/Kerberos lateral movement, CertUtil/BITS/HTA/DLL/MSI LOLBins, Nmap, SSH/RDP, WPAD), anti-noise `threshold.conf`, scope-based ACLs, and fail-closed DPAPI `ntfy` alerts over Tor. |
| **🐕 Self-Healing & Hardening** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Escalating Watchdog v3.1, fail-closed failsafe by default, 60 s real-time analyzer, safe port 53 arbitration (`IcsDnsEnabled=0`), automatic purge of residual ACEs (`S-1-5-21-...`), LLMNR/NetBIOS/WPAD/SMBv1 shutdown, SHA-256 + Authenticode manifest, and per-edition Windows profiles. |
| **🔬 Quality, CI & Supply Chain** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 automated tests**, 7/7 CI jobs (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + full-history `gitleaks` + Docs/12 languages/Mermaid/links), **CodeQL v4 (JavaScript + Python)**, and Releases with **SLSA Build Provenance**. |

---

## 🚀 Quick Deployment (Windows 11 / 10)

### Option A — 1-click automatic installation (recommended)

1. Download the verified package from [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (or `git clone`).
2. Extract it and double-click [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. The wizard downloads components with **SHA-256 + Authenticode** verification, configures AdGuard Home via API without exposing CLI passwords (`PANEL-CREDENCIALES.txt` is created with a restricted ACL), deploys the fortress, and asks whether to integrate Snort IDS.

### Option B — Advanced PowerShell deployment (Administrator)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS Fortress (profiles: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Optional) Self-hosted recursive Unbound resolver (privacy profile)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Optional) Passive Snort IDS (76 rules + DPAPI ntfy over Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Optional) Local Fortress XDR (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> For Linux (hardened `read_only` Docker + anti-leak IPv4/IPv6 `nftables`): see [docs/LINUX.en.md](docs/LINUX.en.md).

---

## 🧬 Local Fortress XDR (v4.5.2)

The [`fortress-xdr/`](fortress-xdr/README.txt) directory contains the complete source code of the local XDR engine with zero cloud dependencies (binary `.onnx`/`.gguf` models and SQLite databases are trained or downloaded locally into `C:\FortressXDR\` via the scripts under `fortress-xdr/training/` and `xdr_intel_updater.py`, never committed to the repository):

- **Verified production latency and footprint:** ~15–85 MB idle daemon RAM, < 10 ms CPU ONNX inference, **0 MiB idle VRAM** (`Foundation-Sec-8B` loads strictly on demand when an event exceeds `LLM_MIN_CPU_SCORE` or triggers a Kill Chain, and automatically unloads after 60 s of inactivity with orphan process cleanup).
- **Verified Red Team results (live LLM):** `0/520` false positives, `98.64%` DGA detection (`100%` dictionary DGA), `100%` DNS tunneling, `100%` phishing, `100%` DNS Bypass, `20/20` Kill Chains, and `20/20` Devil's Advocate consensus.
- **Safe default mode (`DRY_RUN=1`):** audits, correlates, and raises alerts/incidents without terminating critical processes or breaking DNS connectivity.
- **Fail-closed integrity:** `xdr_integrity.py` verifies the SHA-256 digest of every `.onnx` and `.gguf` model against the manifest before loading.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Local Rules)

Passive capture via **Npcap** coexisting with `WinDivert` (GoodbyeDPI) without touching port `53`. In `v3.0.0`, the [`config/local.rules`](config/local.rules) ruleset grows from **56 to 76 rules verified** with `snort -T`:

- **DNS/DoT/DoQ/DoH anti-leak (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** detects UDP/TCP `:53` leaks, DoT `:853/TCP`, DoQ `:853/UDP`, **direct TCP/UDP `443` DoH** to Cloudflare/Google/Quad9/OpenDNS, public DoH SNI, oversized UDP DNS queries (`dsize:>200`, tunneling), and `.onion` leaks outside Tor.
- **C2, Backdoors & Lateral Movement (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** Nmap scans (SYN/FIN/XMAS/NULL/Payload), SSH/RDP/SMB brute force, classic and modern C2 ports (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`), and Kerberos/LDAP (`88/389/636`).
- **LOLBins, Dangerous Downloads & LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, WPAD attacks (`/wpad.dat`), `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client` User-Agents, HTTP `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` downloads, and NTP bursts (`:123`).

Full details, interactive manager (`GESTOR_SNORT.cmd`), validation (`COMPROBAR_SNORT.cmd`), and rollback (`revert_snort.ps1`) in [SNORT_WINDOWS_INTEGRATION.en.md](SNORT_WINDOWS_INTEGRATION.en.md).

---

## 🪟 Windows Edition & Network Compatibility

| Edition | Applied Profile | Automatic Coverage |
| :--- | :--- | :--- |
| **Home** | Basic | Core DNS/Tor/Unbound/firewall/failsafe/watchdog/analyzer |
| **Pro** | Advanced | Everything in Home + firewall/DNS Client logging, Defender audit (ASR/NP/CFA), App Control, BitLocker, and Hyper-V/Sandbox |
| **Education** | Education | Everything in Pro + AppLocker, Credential Guard, and Application Guard (read-only audit) |
| **Enterprise** | Enterprise | Everything in Education + consolidated `edition-hardening.report.json` |

Works over **Ethernet, Wi-Fi, and virtual adapters**: all non-loopback adapters with an IP bind IPv4 `127.0.0.1` (and `::1` whenever the IPv6 stack is active). See [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md) and [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.en.md).

---

## 🧪 Verification, Diagnostics & Test Suite

```powershell
# Full live diagnostics (29 checks, automatic UAC elevation)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Snort IDS diagnostics and 12-option interactive manager
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Real-time analyzer (single manual pass)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Repository automated test suites (174 tests)
npm test                   # 140 core, DoH bridge, watchdog, and regression tests
npm run test:ai            # 11 DNS AI tests (features, baseline, feedback, guard)
npm run test:admin         # 3 elevated Windows ACL and health tests
npm run test:xdr           # 20 pytest tests for Fortress XDR v4.5.2
npm run lint:ps            # 71 .ps1 scripts with valid syntax and UTF-8 BOM
npm run validate:config    # YAML + privacy + anti-leak invariants
```

Independent negative tests (*Zero-Trust* against `8.8.8.8`/`853`, `dnssec-failed.org`, real Tor exit, `alert.ids`, and SHA-256 integrity) in [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.en.md).

---

## 🔒 Sentinel Privacy: `AI_MODE`

| Mode | What Leaves the Host | Primary Engine | Recommended Use |
| :--- | :--- | :--- | :--- |
| `off` | **Nothing** | Local heuristics + 18 features | Absolute privacy without XDR |
| `local` | **Nothing** (`127.0.0.1:18443` / `11434`) | **Local Fortress XDR (4 ONNX + 8B LLM)** | **Maximum protection + zero cloud** |
| `aggregate` *(default)* | Salted HMAC hash + statistical metrics only | Heuristics + local XDR if enabled | Balanced daily operation |
| `full` | Full domain (via Tor if `AI_USE_TOR=1`) | Deep inspection under debugging | Controlled testing only |

---

## 🗺️ Master Roadmap & Deep Research (`v3.1 → v5.0`)

The project's long-term evolution research is organized into **5 Milestones** and **28 technical RFC Issues (`#6`–`#33`)** on GitHub spanning 6 axes:

- **AI & Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GraphSAGE ONNX GNN on the temporal graph, 4 signed QLoRA GGUF adapters, adversarial training + Conformal Prediction, Active Learning + local vector RAG, advanced injection detection (Sleep Mask / NTDLL), and reversible gradual auto-response.
- **DNS Server & Cryptography (`area:dns-privacy`, `#12`–`#19`):** HMAC multi-DoH sharding over disjoint Tor circuits, **ODoH (RFC 9230)** over Tor, **SPKI pinning + Post-Quantum TLS `X25519MLKEM768` (RFC 10024)**, DNS anti-rebinding in the DoH bridge, SMHNR lockdown + Event Log 4946–4948 monitoring, Captive Portal with hard auto-close, end-to-end ECH, and 2nd-generation decoy DNS.
- **Snort IDS & Next-Gen NIDS (`area:snort-ids`, `#20`–`#24`):** Offline PCAP test battery for all 76+ rules, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) with native JA4 + EVE JSON → XDR**, bidirectional Snort ↔ XDR ↔ AdGuard correlation, and Tor-routed community feed updater with fail-closed `snort -T`.
- **Kernel, Anti-Forensics & Compartmentalization (`area:kernel-hardening`, `#25`–`#28`):** WFP `default-deny` killswitch, **Arti (Rust) + Vanguards + CGO**, anonymous timekeeping NTS/`sdwdate` + passive NCSI + no `hiberfil.sys`, and Whonix-style Hyper-V gateway + RAM-only amnesic profile.
- **Supply Chain & Observability (`area:supply-chain` / `area:observability`, `#29`–`#33`):** `NT SERVICE` virtual accounts, PowerShell `AllSigned` + HMAC-DPAPI manifest, CycloneDX SBOM + reproducible builds + OpenSSF Scorecard ≥ 9.0, continuous DNS/SOCKS5/XDR fuzzing, `127.0.0.1` loopback Web Dashboard + Prometheus, and Linux `systemd` + eBPF + OpenWrt VLAN parity.

Read the full specification in [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.en.md), the [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues), and the Wiki page [Roadmap, Research, and Projects](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). To sync the GitHub Projects v2 board with all 28 issues after running `gh auth refresh -s project,read:project`, use `tools/sync-github-project.ps1`.

---

## ⚠️ Known Risks & Operational Limitations

1. **GoodbyeDPI (`WinDivert`) and anti-cheats/EDRs:** some kernel anti-cheats (*Vanguard*, *EAC*, *BattlEye*) can conflict with `WinDivert64.sys`; you can stop `GoodbyeDPI` without losing DNS over Tor or Fortress XDR.
2. **Cold Tor latency:** the first cache miss across 3 hops takes `200–800 ms`; the 32 MB optimistic RAM cache serves repeat lookups in **0 ms**.
3. **High-risk TLDs:** `.zip`, `.mov`, `.country`, etc. are blocked by default; add targeted exceptions (`@@||example.zip^`) if you need one.
4. **University networks, captive portals, and VPNs:** review [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md) and the real boundary map in [docs/LIMITS.en.md](docs/LIMITS.en.md).

---

## 📁 Repository Structure

```text
adguardhome-tor-dns-fortress/
├── config/                     # AdGuard, Tor, Unbound, Snort (76 rules), PSL, and .env.example templates
├── scripts/                    # Installer, DoH/Tor bridge, AI DNS Sentinel (5 modules), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Local XDR Engine v4.5.2 (14 Python modules, Sysmon XML, ONNX/QLoRA training, Red Team, 20 tests)
├── launchers/                  # Silent .vbs launchers without unsafe PATH resolution
├── extras/snort/               # Wrappers, synced rules, and event_filter entries (threshold.append)
├── tests/                      # 140 guard tests + 11 AI + 3 admin + PowerShell fixtures
├── tools/                      # CI validators (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Hardened Linux containers (read_only, cap_drop ALL, loopback only)
├── docs/                       # Architecture, STRIDE Threat Model, v5.0 Roadmap, Limits, Guides (12 languages)
├── .github/                    # 7-job CI, CodeQL v4 (JS + Python), SLSA Release, Issue/PR/RFC templates
├── INSTALAR-TODO.cmd           # 1-Click deployment verified by SHA-256 and Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Official Wiki & Documentation (12 Languages)

Full encyclopedic documentation updated to **v3.0.0** lives in the **[Official GitHub Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Repo Document | Wiki Page | Contents |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.en.md) | [1-Click Installation Guide](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Step-by-step deployment for beginners and advanced users |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) | [Architecture & Data Flow](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6-layer topology, DNS profiles, XDR, and anti-tampering |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Local Fortress XDR & AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, 8B LLM, native Sysmon, streaming JA4, DNS Bypass, and Memscan |
| [SNORT_WINDOWS_INTEGRATION.en.md](SNORT_WINDOWS_INTEGRATION.en.md) | [Native Windows 11 Snort IDS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 rules, Npcap + WinDivert, DPAPI/Tor `ntfy`, and manager |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.en.md) | [Zero-Trust Verification](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | STRIDE/LINDDUN matrix, assets, and destructive tests |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.en.md) | [Roadmap, Research & Projects](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC Issues (`#6`–`#33`) and 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md) | [Operations Runbook & Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Recovery, campus/VPN operation, and forensic diagnostics |
| [docs/LIMITS.en.md](docs/LIMITS.en.md) | [Benchmarks & Performance](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | What is protected, what stays out of scope, and real metrics |
| [docs/ANALYZER.en.md](docs/ANALYZER.en.md) | [AI Sentinel & Decoy Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 1-min analyzer, DGA entropy, baseline, and decoy |
| [docs/WINDOWS_PORT_53_FIX.en.md](docs/WINDOWS_PORT_53_FIX.en.md) | [Windows 11 Port 53 Fix](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Reversible neutralization of `SharedAccess` / ICS |

---

## 🆘 If Something Fails

1. **No Internet after a change:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Check status and automatic repairs:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Check local XDR health:** query `GET http://127.0.0.1:18443/v1/health` using the Bearer token from `C:\FortressXDR\config\api.token`.
4. **Full rollback:** `scripts\uninstall_fortress.ps1` (preserves data unless `-RemoveData` is passed) and `revert_snort.ps1` for Snort.

---

## 💚 Support the Project & License

100% open-source project under the [MIT License](LICENSE). If you find it useful, you can support it directly at **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Author:** [@jpscalero](https://github.com/jpscalero)
- **Policies:** [CHANGELOG.en.md](CHANGELOG.en.md) · [AUDITORIA.en.md](AUDITORIA.en.md) · [SECURITY.en.md](SECURITY.en.md) · [CONTRIBUTING.en.md](CONTRIBUTING.en.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
