# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

> **Current version: 2.2.10**— audit close-out: fixes `asistente-adguard.ps1` (the panel password was written empty into `PANEL-CREDENCIALES.txt` and is now cleared from memory after a verified `icacls`), validates the `.curlcfg` temporary file ACL in `snort-notify.ps1` with real SIDs (`S-1-5-32-544` and `S-1-5-18`/`S-1-5-19`), excludes `node_modules`/`dist` from `lint:ps` and PSSA, adds an interactive pause to `test_fortress.ps1`, hardens `check-i18n.py` against stubs and fully translates the documentation and Wiki into**12 languages**. Keeps 2.2.9 (fail-closed notify, SHA-256/Authenticode installer, tolerant failsafe, 55 rules and Snort mutex).

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Start here:** on your first run use [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): it downloads AdGuard Home, Tor and GoodbyeDPI with SHA-256 verification, creates your panel user without exposing passwords on the command line and applies the fortress in one step. Guide: [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.en.md).

> [!IMPORTANT]
> **Two independent releases.**DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) is published in this repository;**Snort IDS**has its own repository and release: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort works**standalone**(no AdGuard/Tor/GoodbyeDPI) or**alongside The Fortress** (combined mode, ntfy over Tor); the mode is detected automatically. Here Snort remains integrated in `INSTALAR-TODO.cmd` and in the Fortaleza DNS release.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Maximum-Privacy Architecture and Anti-Censorship Evasion for Windows 11 / 10:**  
> An ultra-hardened local **AdGuard Home**DNS server, fully channelled through**Tor SOCKS5**, with**GoodbyeDPI**evasion, a**real-time AI sentinel**, a**decoy traffic generator**and a**self-healing watchdog**.

> [!TIP]
> 🔰 **Never used GitHub or PowerShell before?**
>
> Follow the **[easy installation guide for beginners](docs/INSTALACION-FACIL.en.md)**.
> It tells you what to download, where to unpack it and which button to press at
> every step; at the end you only have to double-click `INSTALAR-TODO.cmd`. No
> programming knowledge required.

---

## 🏛️ Architecture Diagram

> 📖 *For the detailed threat model and the formal security design, see [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) and the [Official Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Local host (Windows 11)"]
        Browser["🌐 Browser (Brave / Chrome / Firefox)"]
        Decoy["🎲 Decoy DNS Noise (decoy_dns.js)"]
        Apps["📦 System applications"]

        Browser -->|UDP/TCP request 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Decoy traffic jitter 20-55 s| AGH
        Apps -->|UDP/TCP request 0 ms| AGH

        subgraph LocalDefense ["🧠 Local defense modules"]
            Centinela["🤖 AI Sentinel (ai_dns_guard.js)<br/>• Shannon DGA entropy<br/>• C2 beacon detection<br/>• NXDOMAIN rule injection"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Nmap, SSH, RDP scans<br/>• DNS/DoT leaks, WPAD, mDNS"]
            Watchdog["🐕 Self-Healing Watchdog (watchdog.ps1)<br/>• Service monitor (Tor, AGH, GDPI, SnortIDS)<br/>• Port 53 arbitration"]
            Cache["⚡ RAM Optimistic Cache<br/>• 32 MB RAM (~100k records)<br/>• Optimistic TTL 1m-24h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitors and auto-repairs| AGH
        Watchdog -.->|Monitors and auto-repairs| TorProxy
        Watchdog -.->|Monitors and auto-repairs| GDPI
        Watchdog -.->|Monitors and auto-repairs| Snort
        Snort -->|DPAPI alerts via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Anti-inspection layer (Kernel Space)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• TCP segmentation of SNI packets<br/>• Fake Host header<br/>• SNI obfuscation"]
    end

    subgraph AnonymityLayer ["🧅 Anonymization layer (Tor network)"]
        DoHBridge["🔌 DoH/Tor bridge (127.0.0.1:5336)"]
        TorProxy["🧅 Tor SOCKS5 gateway (127.0.0.1:9050)"]
        OnionDNS["🧅 Tor native DNS resolver (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 External network (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primary + Cloudflare backup via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + validated DNSSEC"]
        OnionNet["🧅 Tor network (.onion hidden services)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Queries .onion| OnionDNS
    TorProxy -->|Encrypted 3-hop tunnel| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Main Features

| Module | Function and benefit |
| :--- | :--- |
| **🧅 Full Tor SOCKS5 tunnel** | AdGuard Home never talks to the Internet: it uses Tor's DNSPort `127.0.0.1:5350` (recommended) or the local bridge `127.0.0.1:5336` as upstream. Your ISP sees neither the domains nor the resolver. |
| **📈 Real-time analyzer** | `fortress-analyzer.ps1` checks services, UDP/TCP DNS, Tor, adapters, anti-leak rules, CPU/RAM/disk and direct leaks every minute. It repairs services, DNS, firewall and upstream; after two failures it restarts AdGuard. State in `data/analyzer-state.json`, events in `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH via Tor** | The bridge uses Quad9 primary (`9.9.9.9`/`149.112.112.112`) with Cloudflare fallback (`1.1.1.1`/`1.0.0.1`), validates TLS, adds RFC 8467 EDNS0 Padding and forwards the DO bit (`DOH_UPSTREAMS` configurable). |
| **⚡ High-speed optimistic cache** | 32 MB of RAM for more than 100,000 domains. Instant 0 ms answers for recurring domains, refreshed in the background with no user-facing latency. |
| **🛡️ DPI evasion (GoodbyeDPI)** | Kernel-level segmentation of TCP packets and SNI obfuscation to bypass government firewalls, ISP deep packet inspection and censorship. |
| **🛠️ Native Windows 11 port 53 fix** | Includes the arbitration script that neutralizes the hijacking of `0.0.0.0:53 UDP` by the `SharedAccess` service (ICS / Hyper-V Default Switch). |
| **🤖 Real-time AI sentinel** | Node.js script that analyses the live query log, computes Shannon entropy (DGA malware detection) and watches for periodic C2 beacons. |
| **🎲 Decoy traffic generator** | Injects statistical noise and random jittered queries to neutral and academic sites to break browsing-habit profiling. |
| **🐕 Self-healing watchdog** | Background supervisor service that watches the state of Tor, AdGuard Home and GoodbyeDPI, restarting them automatically on failure. |
| **🌱 Own recursive resolver (Unbound)** | `privacy` profile: resolves from the root with local DNSSEC validation, delegating to neither Quad9 nor Cloudflare. No third party sees the query pattern. |
| **🔐 Anti-tampering layer** | Read-only ACL, automatic service recovery, watchdog repeating every 5 min, guard every 10 min and a SHA256 manifest of the scripts. |
| **🕵️ Browser privacy** | Firefox with a uniform fingerprint (UTC time zone, en-US locale) and isolated cookies; Chrome/Edge without third-party cookies or direct WebRTC. |
| **🔗 Local protocol hardening** | Disables LLMNR, NetBIOS over TCP/IP, WPAD and SMBv1 (server and client), closing name poisoning and NTLM relay on the LAN. Reversible with `-Undo`. |
| **🪟 Windows edition profiles** | Detects Home, Pro, Education or Enterprise and applies only the hardening that edition supports, without breaking the DNS/Tor core. |
| **🔎 Snort 2.9.x Win64 IDS (optional)**| Passive LAN inspection in `C:\Snort` via Npcap coexisting with WinDivert (`scripts/setup-snort.ps1`),**55 local rules** (`config/local.rules`), Tor-routed DPAPI `ntfy` alerts (`scripts/snort-notify.ps1`), console manager (`GESTOR_SNORT.cmd`), 1-click verifier (`COMPROBAR_SNORT.cmd`), and rollback (`revert_snort.ps1`). Also available as a separate project and release: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (standalone and combined modes). |

---

## 🪟 Compatibility by Windows edition and Ethernet

The installer detects the real edition of the system and adapts the hardening:

| Edition | Profile | What it adds over the core |
|---|---|---|
| **Home** | Basic | Only the DNS/Tor/firewall/failsafe/watchdog core. |
| **Pro** | Advanced | Firewall logging, DNS Client logging, Defender audit (ASR/NP/CFA), App Control, BitLocker and read-only Hyper-V/Sandbox reporting. |
| **Education** | Education | Everything in Pro plus AppLocker, Credential Guard and Application Guard, read-only. |
| **Enterprise** | Enterprise | Everything in Education plus the consolidated report `edition-hardening.report.json`. |

The real edition rules: a Home machine cannot run Pro, Education or Enterprise
modules, and Pro cannot run the Education/Enterprise ones, not even by forcing
`-Edition` by hand (the profile is trimmed and a warning is shown).

**Does it work over Ethernet and Wi-Fi?** Yes. The installer and the failsafe set
IPv4 `127.0.0.1` on every non-loopback adapter with an IP, including Wi-Fi,
virtual and disconnected ones. IPv6 `::1` is also applied when the IPv6 stack is
enabled; on this machine it is disabled by policy
(`DisabledComponents=255`), so there is no IPv6 address to configure and no leak
through that protocol. The firewall blocks by port (not by interface) and
AdGuard/Tor listen on loopback. Check the special cases such as VPNs that force
their own DNS, IPv6-only networks or captive portals. The full matrix, the
verification commands and those cases are in
**[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md)** and the
IPv4/IPv6 DNS change in
**[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.en.md)**.

---

## 🚀 Quick Deployment (1-Click)

> 🔰 **First time here?**Use the**[easy installation guide](docs/INSTALACION-FACIL.en.md)**.
> Download the repository ZIP, unpack it into `C:\fortaleza` and double-click
> `INSTALAR.cmd`. The guide also explains how to install AdGuard Home, Tor and
> GoodbyeDPI step by step.

### Easy installation (Windows, no console)

1. Download the repository with **Code → Download ZIP** and unpack it into
   `C:\fortaleza`.
2. Install AdGuard Home and complete its wizard (create your user and password).
3. Unpack Tor into `C:\Tor` and, optionally, GoodbyeDPI into `C:\GoodbyeDPI`.
4. Double-click `INSTALAR.cmd` and follow the instructions.

To check the status at any time, double-click `COMPROBAR.cmd`.
To undo the changes, double-click `DESINSTALAR.cmd`.

### Prerequisites
1. **Windows 11 or 10 (64-bit)** with PowerShell 5.1 or PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installed or unpacked in `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installed as a service (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installed as a service (`service_install_russia_blacklist.cmd` or similar).
5. [Node.js](https://nodejs.org/) (optional but recommended for the AI Sentinel and the Decoy Traffic).

### Automated installation

> **On a new machine**, use `INSTALAR.cmd` (or the easy guide): this advanced
> installer assumes AdGuard Home already has an administrator created in its
> wizard and does not generate the password hash by itself.

Open a PowerShell console as **Administrator** and run:

```powershell
# Clone or download the repository
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Run the automated installer
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

The installer:
* Neutralizes port 53 hijacking on Windows 11.
* Binds AdGuard Home exclusively to `127.0.0.1:53` (and `::1:53` if IPv6 is enabled).
* Copies the hardened configuration template `AdGuardHome.template.yaml` if no previous configuration exists.
* Points every non-loopback adapter with an IP to `127.0.0.1`; adds `::1` only if the IPv6 stack is enabled.
* Detects Windows Home/Pro/Education/Enterprise and applies the hardening each edition allows.
* Applies the chosen DNS profile (`-Profile tor|speed|censorship|privacy`); `tor` registers the DoH/Tor bridge and `privacy` deploys recursive Unbound.
* Normalizes the browser fingerprint and isolates cookies (`harden-browser-privacy.ps1`).
* Disables LLMNR, NetBIOS over TCP/IP, WPAD and SMBv1 (`harden-network-protocols.ps1`).
* Hardens scripts, services and tasks against tampering (`protect-fortress.ps1`).
* Registers the Watchdog with a repeat every 5 minutes, the analyzer every minute and its guard every 10.
* Runs the 28-check verification suite (and optionally integrates Snort IDS with `-IncludeSnort` or `scripts\setup-snort.ps1`).

Own recursive profile (optional, recommended for maximum privacy):

```powershell
# The official Unbound ZIP is downloaded separately and its SHA256 is verified
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Back to the DoH-over-Tor profile (local bridge 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

The installer also accepts `-Profile tor|speed|privacy|censorship`; if you choose
`privacy` without having deployed Unbound, it warns and uses `tor`.

---

## 🧪 Verification and Diagnostics

To verify at any time that the fortress is running at 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Expected output:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Advanced
   Edition hardening: 7 module(s), 0 warning(s)

[1] Port 53 UDP bound exclusively to AdGuard Home... OK
[2] Tor SOCKS5 tunnel listening and anonymous exit (127.0.0.1:9050)... OK
[3] Tor native DNS port listening (UDP 127.0.0.1:5350)... OK
[4] Local DNS resolution on 127.0.0.1:53 (github.com)... (159ms) OK
[5] Native Tor .onion domain resolution (Virtual IP 10.x.x.x)... OK
[6] Active blocking of telemetry and risky domains (NXDOMAIN)... OK
[7] GoodbyeDPI service (Anti-DPI / WinDivert)... OK
[8] AI Sentinel for DGA/C2 detection (ai_dns_guard.js)... OK
[9] Anti-fingerprinting decoy traffic generator (decoy_dns.js)... OK
[10] Neutralization of port 53 hijacking (SharedAccess/ICS)... OK
[11] Restricted config\.env permissions (no Users/AppContainer)... OK
[12] Active DoT 853 and mDNS 5353 anti-leak rules... OK
[13] Recent watchdog heartbeat (< 120 s)... OK
[14] Failsafe scheduled task registered... OK
[15] Browser DoH disabled by policy (Chrome/Edge)... OK
[16] AdGuardHome binary integrity (registered hash)... OK
[17] Real Windows DNS points to the fortress over IPv4 (IPv6 ::1 if enabled)... OK
[18] Active DNS profile (DoH/Tor bridge or Unbound)... OK
[19] Watchdog with repeat and anti-tampering guard registered... OK
[20] Protected directory and services with automatic recovery... OK
[21] Script integrity and sensitive ports closed to the outside... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 disabled (local network)... OK
[23] Secure upstream DNS and AdGuard with no direct DNS connections... OK
[24] Privacy profile without third-party resolver in the path... OK
[25] Opt-in external alerts (ntfy/Telegram) without query data... OK
[26] Tor direct exit or obfs4/snowflake bridges... OK
[27] Verified upstream rotation with zero drift... OK
[28] v2.2 hardening (authenticated ControlPort, DoQ 853/UDP, DoH IPs)... OK

==========================================================
   ✅ ALL TESTS PASSED (28/28): FORTRESS 100% ACTIVE
==========================================================
```

To verify **Snort IDS** in 1 click as well: double-click `COMPROBAR_SNORT.cmd` (or run `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

To manage Snort through a guided menu (status, alerts, rules, config, verification, service, rotation, notifications, integrity, report and tasks): double-click `GESTOR_SNORT.cmd` (or run `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

For independent proof (without relying only on internal checks) that there are no DNS leaks, placebo blocks, or stale cache illusions —including negative tests against `8.8.8.8`/`853`, broken DNSSEC (`dnssec-failed.org`), live Tor exit verification, `alert.ids` packet growth, and SHA-256 checks— see [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.en.md).

---

## 📈 Real-time analyzer

The installer registers `AdGuardHome_Fortress_Analyzer`, which runs a cycle
every minute. The analyzer checks the `AdGuardHome`, `tor` and `GoodbyeDPI`
services, real DNS over UDP and TCP, DNSPort 5350, bridge 5336 only if the YAML
uses it, adapters, anti-leak rules, heartbeat, CPU, RAM and disk. If something
fails it starts services, reapplies `127.0.0.1`, re-enables rules and, if the
configured bridge does not answer but 5350 does, switches the upstream to
`127.0.0.1:5350`. After two DNS failures it restarts AdGuard with a cooldown.

```powershell
# A manual pass (the scheduled task already does it every minute)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# State, events and log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Alerts are recorded in `data/analyzer-events.jsonl` and `analyzer.log`;
optionally (opt-in) you can enable external alerts through `ntfy` or Telegram.
Details and limits in [docs/ANALYZER.en.md](docs/ANALYZER.en.md).

## 🔎 What is new in 2.2.4 — one-step install for beginners

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: one double-click downloads AdGuard Home, Tor Expert Bundle and GoodbyeDPI from their official pages, completes the AdGuard Home wizard through the API, applies the fortress, installs the services and checks the result. Snort is optional and is asked at the end.
- **Automatic downloads and credentials (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: idempotent download and extraction of the components (`-SoloLista`, `-Force`) and creation of the panel user and password through `/control/install/configure`, with no browser.
- **Password kept out of the logs**: `instalar-todo.log` no longer contains the panel password. It is stored only in `C:\AdGuardHome\PANEL-CREDENCIALES.txt` and `config\.env`.
- **`LEEME-PRIMERO.txt`** with the 4 install steps inside the package.

## 🔎 What is new in 2.2.8 — `test_fortress.ps1` without Administrator

- **Test self-elevation (`scripts/test_fortress.ps1`)**: when not run as Administrator, it relaunches itself in an elevated UAC window (`-NoExit` to keep the result) and exits with code 1; if UAC is cancelled, it explains how to run it (`COMPROBAR.cmd` or PowerShell as Administrator).
- **No more false permission failures**: before, the ACL of `C:\AdGuardHome` caused "Access denied" in checks 14, 16, 20, 21 and 23 (21/28) even when the machine was healthy. Check 16 uses `$env:FORTRESS_DIR` (default `C:\AdGuardHome`) and `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue`.
- **Verified**: `test_fortress.ps1` 28/28 when elevated, `integrity-check.ps1 -Verify` 49 files unchanged and manifest regenerated (`-Create`). Details in `CHANGELOG.en.md` and finding H8 in `AUDITORIA.en.md`.

## 🔎 What is new in 2.2.7 — Stronger Snort and a complete manager

- **55 local rules (`config/local.rules`, `extras/snort/local.rules`)**: 23 new rules (`SID 1000090`–`1000112`) for SSH/RDP brute force, scans and ICMP floods, remote access from outside the LAN, Telnet/FTP/SMB/RDP/VNC/SSDP to the Internet, backdoor/C2 ports (`1337, 4444, 4445, 6667, 31337`), large ICMP exfiltration, user agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) and `.exe`/`.ps1`/`.bat` downloads over HTTP.
- **Fewer false positives**: `HOME_NET` now includes local multicast `224.0.0.0/4`; LAN SSDP/UPnP (`239.255.255.250:1900`) no longer triggers `1000100`. Every new SID has a per-source `event_filter` (60 or 120 s).
- **Snort manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: console program with 12 options (status, alerts, rules and SID search, config, verification, service, rotation, ntfy notifications, integrity, full report, tasks and detailed help) plus direct mode `-Opcion N` for automation.
- **Verified live**: `snort -T` with 55 rules, real triggers for `1000090`, `1000101`, `1000105` and `1000110`, manager tested and `verify_snort.ps1` 28/28.

## 🔎 What is new in 2.2.3 — Native Snort 2.9.x Win64 IDS

- **Automated deployment (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: configures Snort 2.9.x Win64 in passive mode on the physical LAN adapter via**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coexisting cleanly with `WinDivert` (GoodbyeDPI) without touching port `53`.
- **27 local rules (`SID 1000001`–`1000081`)**: detect monitored domains, LAN ICMP pings, Nmap scans (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`) and RDP (`:3389`) connection attempts, DNS/DoT leaks outside AdGuard/Tor, mDNS/LLMNR/NBT-NS discovery traffic, and WPAD attacks.
- **Persistent service, DPAPI/Tor push & rotation (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` service, Watchdog auto-healing, `alert.ids` rotation, and DPAPI-encrypted `ntfy` alerts routed via Tor SOCKS5 (`127.0.0.1:9050`) with rate-limiting and internal IP sanitization.
- **One-click check & clean rollback**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) and `revert_snort.ps1`. Full technical guide in [SNORT_WINDOWS_INTEGRATION.en.md](SNORT_WINDOWS_INTEGRATION.en.md).

```powershell
# Preview or install Snort IDS integrated with The Fortress (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Verify Snort + The Fortress or cleanly remove only Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ What is new in 2.2.0 — Cryptographic hardening & supply chain

- **Fingerprint-free DoH bridge + EDNS0 Padding (`scripts/doh-tor-bridge.js`)**: removes the static `User-Agent` header, pads DNS packets to 128-byte blocks (RFC 8467), and rotates SOCKS5 `IsolateSOCKSAuth` credentials every 10 minutes.
- **Authenticated Tor `ControlPort 9051` (`CookieAuthentication 1`)**: prevents unprivileged local access to Tor control while `watchdog.ps1` and `tor-bridges.ps1` authenticate via cookie/password automatically.
- **Anti-bypass blocking for DoQ (`853/UDP`) and public DoH IPs (`443`)**: enforced across Windows Firewall and `nftables` (and cleanly toggled by `failsafe-dns.ps1` during emergency fallback).
- **DPAPI encryption for `.env` secrets (`scripts/protect-env-secrets.ps1`)** and Tor-tunneled Gemini AI queries (`AI_USE_TOR=1`, fail-closed).
- **Authenticode binary verification + hardened CI/Release**: binary signature checks in the SHA-256 manifest, immutable SHA-pinned GitHub Actions,**CodeQL**JS scanning, and**SLSA Provenance** release attestations.

```powershell
# Inspect status or encrypt config\.env secrets with Windows DPAPI (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ What is new in 2.1.0 — Network and Tor hardening

- **Assisted Tor bridges (`scripts/tor-bridges.ps1`)**: detects Tor blocking
  via `ControlPort 9051` (idempotent migration with `-EnsureControl`) or
  persistent exit failures, and applies `snowflake` or `obfs4` after validating
  with `tor.exe --verify-config` and saving a `.bak-bridges-*` backup.
  Reversible with `-Undo`.
- **Verified upstream rotation (`scripts/rotate-upstream.ps1`)**: probes
  resolution and DNSSEC (`AD` bit) on `127.0.0.1:5336`, `127.0.0.1:5350` and
  `127.0.0.1:5335` before switching; requires `UPSTREAM_ROTATION=1` in
  `config/.env` (daily task `AdGuardHome_Fortress_UpstreamRotate` at 04:00),
  validates YAML invariants + `--check-config` and rolls back automatically if
  the post-switch port 53 check fails.
- **Opt-in external alerts (`scripts/fortress-alerts.ps1`)**: notifies via
  `ntfy` (`https://` or `http://127.0.0.1`/`localhost`) or Telegram (TLS 1.2+)
  when the pipeline falls or failsafe enters emergency mode. Sends only host,
  level, code, fixed message and UTC timestamp (never domains or queries),
  rate-limited by `ALERT_MIN_INTERVAL`.
- **Linux anti-leak rules with `nftables` (`scripts/linux/nftables-fortress.sh`)**:
  isolated `inet fortress` table using Tor's numeric UID (`--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` and `--status`.

Opt-in keys added to `config/.env` (migrated automatically by the installer
without overwriting existing values): `UPSTREAM_ROTATION`, `UPSTREAM_CANDIDATES`,
`ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`,
`TELEGRAM_CHAT_ID` and `ALERT_MIN_INTERVAL`.

```powershell
# Tor bridges check and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Upstream rotation verification / dry-run (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Opt-in external alerts status
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Known Risks and Operational Limitations

Before deploying the fortress in production environments or daily gaming
machines, keep the following technical aspects in mind:

1. **Impact of GoodbyeDPI / WinDivert on anti-cheats and EDRs**:
   - GoodbyeDPI uses the kernel-level packet filtering driver [WinDivert](https://reqrypt.org/windivert.html).
   - Some modern game anti-cheat systems (e.g. *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) or corporate EDR solutions may detect the presence or injection of WinDivert packets as anomalous activity or hook conflicts. If you experience incompatibilities, you can pause or uninstall the GoodbyeDPI service without affecting local DNS resolution through Tor.
2. **Initial Tor DNS resolution latency**:
   - DNS queries that cross the three hops of the Tor network experience a typical latency of **200 ms to 800 ms** on the first query (cache miss).
   - However, thanks to the **optimistic RAM cache**(32 MB / 100,000+ records), later queries for frequent domains are answered instantly in**0 ms**, refreshing in the background without penalizing the browsing experience.
3. **Preventive blocking of high-risk TLDs (`.zip`, `.mov`, etc.)**:
   - The default configuration blocks domains that use TLDs frequently associated with phishing campaigns and file-extension impersonation (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, etc.). If you need to reach a legitimate corporate site under these TLDs, you can add an exception rule in `Filters -> Custom rules` in the AdGuard Home web panel (e.g. `@@||example.zip^`).
4. **University / corporate networks, captive portals and VPNs**:
   - On campus or enterprise networks, failsafe sees TCP `127.0.0.1:53` alive and keeps outbound port `53` blocked while a Split-DNS VPN or VPN Kill-Switch collides with WFP rules and `failsafe-dns.ps1` / `fortress-analyzer.ps1`. See the full diagnosis, coexistence modes and clean temporary pause procedure in [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md#using-the-fortress-in-universities-workplaces-and-with-a-vpn).

---

## 📁 Repository Structure

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Hardened AdGuard Home master configuration
│   ├── torrc.template                # Hardened Tor service configuration
│   ├── unbound.conf.template         # Recursive resolver: loopback only + DNSSEC
│   ├── snort.conf.template           # Passive Snort 2.9.x Win64 template (checksum_mode: none)
│   ├── local.rules                   # 55 local IDS rules (brute force, scans, DNS leaks, WPAD, downloads)
│   └── .env.example                 # Environment variables and sample credentials
├── scripts/
│   ├── install_fortress.ps1         # Automated installer for Windows 11/10
│   ├── test_fortress.ps1            # Health and diagnostic verification suite
│   ├── watchdog.ps1                 # Supervision and self-recovery watchdog (includes SnortIDS)
│   ├── setup-snort.ps1              # Passive Snort 2.9.x Win64 + Npcap + NSSM integration
│   ├── snort-notify.ps1             # DPAPI-encrypted ntfy push watcher via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotation and archiving for C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Real-time analyzer, state and repairs
│   ├── windows-edition.ps1          # Home/Pro/Education/Enterprise detection
│   ├── apply-edition-hardening.ps1  # Reversible hardening per edition
│   ├── ai_dns_guard.js              # AI sentinel for threat and DGA detection
│   ├── decoy_dns.js                 # Decoy traffic generator and obfuscation
│   ├── setup-unbound.ps1            # Installs the recursive resolver (verified hash)
│   ├── apply-dns-profile.ps1        # tor / speed / censorship / privacy profiles
│   ├── rotate-upstream.ps1          # Verified upstream rotation with DNSSEC and rollback
│   ├── tor-bridges.ps1              # obfs4/snowflake bridges with --verify-config and ControlPort
│   ├── fortress-alerts.ps1          # Opt-in external alerts via ntfy/Telegram (no query data)
│   ├── doh-tor-bridge.js            # DNS-over-HTTPS bridge over SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, services, watchdog, firewall, integrity
│   ├── watchdog-guard.ps1           # Revives the watchdog and repairs rules/services
│   ├── integrity-check.ps1          # SHA256 manifest and restoration
│   ├── harden-browser-privacy.ps1   # Uniform fingerprint and isolated cookies
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 disabled
│   └── linux/nftables-fortress.sh   # Linux nftables anti-leak rules (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Silent background launcher for the Watchdog
│   ├── start_ai_guard.vbs           # Silent launcher for the AI Sentinel
│   └── start_decoy.vbs              # Silent launcher for the Decoy Traffic
├── docs/
│   ├── ARCHITECTURE.md              # Technical documentation and threat model
│   ├── EDICIONES-WINDOWS.md         # Per-edition matrix and Ethernet behaviour
│   └── WINDOWS_PORT_53_FIX.md       # In-depth explanation of the SharedAccess fix
├── tools/                           # Utility scripts for migration and advanced hardening
│   ├── build_master_fortress.js     # Unified configuration builder
│   ├── apply_full_frontier_hardening.js # Local TLS optimizer and amnesic logs
│   ├── apply_maximum_hardening.js   # Bogus NXDOMAIN and TTL protection injector
│   ├── apply_server_security_privacy.js # Private network restrictions and rate limiting
│   └── update_adguard_settings.js   # Selective updater for rules and bootstraps
├── COMPROBAR_SNORT.cmd              # One-click check for Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Snort IDS management menu (12 options)
├── snort-manager.ps1                # Snort IDS manager program (status, alerts, rules, service...)
├── verify_snort.ps1                 # Comprehensive Snort IDS verification suite
├── revert_snort.ps1                 # Clean Snort rollback without touching AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Complete technical guide for Snort 2.9.x on Windows 11
├── CHANGELOG.md                     # Detailed log of versions and fixes
├── CONTRIBUTING.md                  # Contribution guide and coding standards
├── SECURITY.md                      # Security policy and vulnerability reporting
├── .gitignore                       # Strict protection of credentials, logs and keys
├── LICENSE                          # MIT License
└── package.json                     # Project metadata
```

---

## 📚 Official Wiki and Full Documentation

All the exhaustive technical documentation is available in the **[Official GitHub Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[Fortress Master Manual (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: philosophy, threat model, diagrams and full configuration.
* 🏛️ **[Architecture and Data Flow](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: temporal sequence diagram, optimistic RAM cache and packet cycle.
* 🔒 **[DNSSEC Cryptography & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: chain of trust (KSK/ZSK/RRSIG) and neutralization of ISP hijacking.
* 🛠️ **[The Definitive Windows 11 Port 53 Fix](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: reverse engineering of `ipnathlp.dll`, use of `IcsDnsEnabled` and socket arbitration.
* 🤖 **[AI Sentinel and Decoy Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Shannon entropy algorithm for DGA, C2 beacons and random jitter (20-55s).
* 🎯 **[Blocklists and Threat Feeds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: directory of active lists, advanced syntax and dynamic feeds (URLhaus/ThreatFox).
* 🌐 **[Browser and System Hardening](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypted Client Hello (ECH), disabling LLMNR, NetBIOS and WPAD on Windows.
* 🔎 **[Native Snort 2.9.x IDS on Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: passive Npcap/WinDivert integration, 55 local rules, console manager, `ntfy` alerts via Tor and rollback.
* 📡 **[Router and Mobile Device Integration](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: protection for the whole LAN (smart TVs, phones, consoles) and mobile VPN (WireGuard/Tailscale).
* ⚡ **[Benchmarks and Performance Tests](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: 0 ms latency with the optimistic cache, memory impact (< 180 MB) and test scripts.
* 🚨 **[Operations Runbook and Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: maintenance procedures, Tor rotation and incident playbooks.
* 🏫 **[University Networks, VPNs and Internet Outages](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)**: deep diagnosis on campus Wi-Fi (*eduroam*), captive portals, VPN + DNS collisions and all outage scenarios.
* 🔍 **[Zero-Trust Verification (Prove Everything Works)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 independent negative and destructive tests proving packet-level enforcement.

---

## 💚 Supporting the project (Revolut)

The project is and will remain open source under the MIT license. If you find it
useful, you can donate directly to my Revolut account, with no stores, licenses
or orders in between:

**https://revolut.me/jpscalero**

The GitHub **Sponsor** button uses the link declared in
[`.github/FUNDING.yml`](.github/FUNDING.yml). There is no own payment gateway, no
cart and no customer data: the donation happens on Revolut and this repository
receives nothing.

## 🧭 Official channels (all on GitHub)

| What | Where |
|---|---|
| Code and documentation | This repository and [`docs/`](docs/) |
| Downloads | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Community support | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Donations | [Revolut](https://revolut.me/jpscalero) |

There is no external website: the landing page, the technical documentation and
the news live in the README, in `docs/` and in the GitHub releases.

## 👤 Author
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 License and Policies
* **License**: MIT License. See the [LICENSE](LICENSE) file for details.
* **Changelog**: See [CHANGELOG.en.md](CHANGELOG.en.md).
* **Security and Reports**: See [SECURITY.en.md](SECURITY.en.md).
* **Contribution Guide**: See [CONTRIBUTING.en.md](CONTRIBUTING.en.md).

---

## 🧭 Project status and phases

| Phase | Content | Status |
|---|---|---|
| 1. Professionalization | Real CI (PowerShell, Node, config, secrets, docs), issue and PR templates, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Production fixes | Network failsafe, `config/.env` ACL, portable Node with SHA256, `.cmd`/`.vbs` launchers and a watchdog without loops | ✅ |
| 3. Privacy and hardening | `AI_MODE`, Tor circuit isolation, 853/mDNS firewall, browser DoH, 27-test suite | ✅ |
| 4. Operations | Uninstaller with rollback, network-free tests, `-DryRun` in the installer, Docker/Linux profile + `nftables` | ✅ |
| 5. Independence and protection | Recursive Unbound, DNS profiles, verified rotation, Tor bridges, opt-in alerts, anti-tampering layer and SHA256 integrity | ✅ |

## 🔒 Sentinel privacy: AI_MODE

The sentinel needs to see domains to detect DGA and beaconing, and that clashes
with the privacy promise. `AI_MODE` makes the trade-off explicit:

| Mode | What leaves the machine | Detection | Recommended use |
|---|---|---|---|
| `off` | Nothing | Local heuristics | Maximum privacy |
| `local` | Nothing (model on `127.0.0.1:11434`) | Local model | With enough GPU/RAM |
| `aggregate` *(default)* | Salted hash + entropy, length and TLD | Medium | Daily use |
| `full` | Full domain to Gemini | High | Debugging |

## 🧪 Verification

```powershell
# Full suite (requires administrator)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Sentinel unit tests (no network, no admin, no credentials)
node --test tests/

# Configuration invariants (YAML + privacy guarantees)
python tools/validate_fortress_config.py
```

> **Verification 2026-11-28:** the watchdog heartbeat/ACL, manifest access, the
> pending NetBIOS item and the robustness of the DNS tests were fixed. Final
> result: **23/23**. Full report, root causes and DNS limits in
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.en.md).
>
> With the current anti-leak rules, automatic (DHCP) DNS does not resolve; the
> functional state is `127.0.0.1` and the failsafe keeps it there. Do not disable
> the failsafe or open port 53 without reviewing the threat model.

## 🆘 If something fails

1. **No Internet after a change**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **No resolution at all**: check `failsafe.log`; emergency mode leaves public DNS in place.
3. **Roll everything back**: `scripts\uninstall_fortress.ps1` (keeps data unless `-RemoveData`).
4. Full guide in [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md).

## 📚 Documentation

| Document | Content |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.en.md) | Installation from scratch for beginners |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md) | Home/Pro/Education/Enterprise, modules and Ethernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) | Design and data flow |
| [docs/LIMITS.en.md](docs/LIMITS.en.md) | What the fortress does NOT protect |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.en.md) | Threat model |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md) | Typical failures and fixes |
| [docs/ANALYZER.en.md](docs/ANALYZER.en.md) | Real-time analyzer and repairs |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.en.md) | Full architecture roadmap (`2.2.1 → 5.0.0`) with exit criteria |
| [docs/LINUX.en.md](docs/LINUX.en.md) | Linux/Docker profile |
| [SNORT_WINDOWS_INTEGRATION.en.md](SNORT_WINDOWS_INTEGRATION.en.md) | Native Snort 2.9.x Win64 IDS integration, local rules, Tor/`ntfy` alerts, 1-click verification, and rollback |
