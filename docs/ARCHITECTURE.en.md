# 🏛️ Multi-Layer Security, Privacy, and XDR Architecture (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Architecture and Data Flow Diagram (6 Layers)

```mermaid
flowchart TD
    subgraph Host ["💻 Local Windows 11 / 10 Host"]
        Apps["🌐 Browsers + Applications<br/>(Native DoH and WebRTC disabled)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Dynamic Jitter"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 AI Defense + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 features · Baseline · HMAC Feedback"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · Lazy YARA · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + RWX Memscan"]
            Graph["🕸️ 900s Temporal Graph + 8B LLM<br/>Foundation-Sec-8B + Devil's Advocate"]
            Sentinel <-->|256-bit Bearer| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Supervision & NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed Failsafe<br/>+ 1-min Analyzer + 10-min Guardian"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 rules)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Monitors & Repairs| AGH
        Watchdog -.->|Monitors & Repairs| Snort
    end

    subgraph Anon ["🧅 Anonymity & Anti-DPI"]
        Bridge["🔌 DoH/Tor Bridge (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Recursive Unbound (127.0.0.1:5335)<br/>privacy profile · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP Fragmentation · SNI Obfuscation"]
    end

    subgraph Net ["🌍 External Network"]
        Upstreams["🔒 Quad9 + Cloudflare DoH via Tor<br/>or DNSSEC Root Nameservers"]
        Onion["🧅 .onion Network"]
    end

    AGH -->|tor profile| Bridge
    AGH -->|privacy profile| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI alerts via Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Core Design Principles

### 1. Zero-Leak and Fail-Closed Policy
- **EDNS Client Subnet (ECS) disabled** and `Refuse ANY` enabled to prevent amplification and subnet exposure.
- **Clean port `53` arbitration:** `IcsDnsEnabled=0` neutralizes `SharedAccess` hijacking without tampering with signed Windows DLLs.
- **Perimeter WFP blocking:** outbound lockdown of UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353`, and known public DoH IPs on `443`. In `failsafe-dns.ps1`, behavior is *fail-closed* by default (`FAILSAFE_ALLOW_FAILOPEN=1` only if the operator explicitly opts in to open fallback).

### 2. Multi-Hop Anonymization and Switchable DNS Profiles
- **`tor` profile (default):** `Application -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 primary / Cloudflare backup`. The bridge validates TLS, strips `User-Agent`, applies RFC 8467 *EDNS0 Padding* in 128 B blocks, and rotates RFC 1929 (`IsolateSOCKSAuth`) circuits with reactive cooldown. `.onion` lookups go directly to `127.0.0.1:5350`.
- **`privacy` profile (recursive Unbound):** `Application -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> DNS Root -> TLD -> Authoritative`. Validates DNSSEC locally, enforces *QNAME Minimisation*, filters private IPs (`private-address:` anti-rebinding), and eliminates every third-party intermediary resolver.
- **Atomic switching:** `scripts/apply-dns-profile.ps1` rewrites only the `FORTRESS-UPSTREAM` block, validates with `AdGuardHome.exe --check-config`, and rolls back automatically on any failure.

### 3. Anti-DPI Evasion and Browser Privacy
- **GoodbyeDPI (`WinDivert64.sys`)** fragments the initial TLS handshake and obfuscates SNI against state or ISP firewalls without interfering with Snort's Npcap driver.
- **`harden-browser-privacy.ps1`** disables built-in DoH in Chrome, Edge, Brave, and Firefox via system policy, isolates cookies, and disables direct WebRTC IP leaks.
- **`harden-network-protocols.ps1`** disables LLMNR, NetBIOS over TCP/IP, WPAD, and SMBv1 (reversible via `-Undo`).

---

## DNS Artificial Intelligence Layer and Local Fortress XDR (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** extracts 18 local signals for each domain, query type (`TXT`/`NULL`/`ANY`), `NXDOMAIN` ratio, and responses: Shannon entropy, dictionary DGA, phishing/IDN homoglyphs, DNS tunneling, Fast-Flux, and temporal beaconing.
- **`ai_dns_baseline.js` and `ai_dns_feedback.js`** maintain local normality baselines and an auditable allowlist respected before escalating to XDR.
- **`ai_dns_guard.js`** queries `POST http://127.0.0.1:18443/v1/analyze/dns` with a 256-bit Bearer token, redacts domains outside `AI_MODE=full`, and stores the evaluated domain cache strictly as locally salted HMAC hashes.

### 2. Local Fortress XDR (`fortress-xdr/src/`)
- **Fast CPU engines (`xdr_engines.py`):** 4 ONNX models (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) with mandatory SHA-256 verification (`xdr_integrity.py`), 400 Sigma rules supporting OR/`|all`/`filter` evaluation, and a lazy-loaded YARA engine that frees memory after 120 s of inactivity.
- **Live native sensors:**
  - `xdr_sysmon.py`: native incremental event reader via `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) across Sysmon (IDs 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security, and System with zero PowerShell subprocesses.
  - `xdr_ja4.py`: continuous streaming TLS ClientHello sensor (`tshark -l -n -Q`) feeding the graph and detecting malicious or SNI-less fingerprints.
  - `xdr_dns_bypass.py`: correlates Sysmon ID 3 (network) against Sysmon ID 22 (DNS) and the host `Dnscache` over a 300 s window (60 s deduplication) to detect direct connections to public IPs without prior DNS resolution.
  - `xdr_memscan.py`: passive read-only scanner (`VirtualQueryEx`) compatible with HVCI/VBS hunting private RWX/YARA memory regions in non-JIT processes.
- **Correlation and LLM consensus (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** 900 s temporal directed graph with anti-FP deduplication; only on high-signal threats does it launch `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`) on demand, pits the specialist verdict against **Devil's Advocate**, automatically cleans up orphan processes on startup, and releases GPU memory back to **0 MiB VRAM** after 60 s idle.

---

## Passive Network IDS (Snort 2.9.20 Win64 — 76 Rules)

- **Non-intrusive capture (`scripts/setup-snort.ps1`):** Snort listens passively on the physical NIC through **Npcap** (`AdminOnly=1`, `checksum_mode: none`), coexisting cleanly with `WinDivert`.
- **Coverage (`config/local.rules`, 76 rules `SID 1000001`–`1000133`):** monitored HTTP/DNS/SNI domains, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP/SMB brute force, DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **direct TCP/UDP `443` DoH and SNI**, oversized DNS queries (tunneling), `.onion` leaks, modern C2 ports (Cobalt Strike/Sliver/IRC), lateral movement (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), and LAN discovery (mDNS/LLMNR/NBT-NS/WPAD).
- **Fail-closed notifications and XDR ingestion:** `snort-notify.ps1` runs under `LOCAL SERVICE` (`S-1-5-19`), reads DPAPI-encrypted credentials (`C:\Snort\etc\notify.env`), sanitizes internal IPs, and delivers alerts via Tor SOCKS5 without silent fallback; in parallel, `xdr_snort.py` ingests `alert.ids` into the Fortress XDR graph.

---

## Anti-Tampering and Self-Healing Layer

| Control | Script | Verified Mechanism |
| :--- | :--- | :--- |
| **Strict ACL with SID purge** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Inheritance disabled (`icacls /inheritance:r`), least-privilege scoped grants, and automatic purge of residual explicit ACEs (`S-1-5-21-...`). |
| **Global locks without `Users`** | `fortress-health.ps1` | Dedicated mutexes `Global\FortressStateLock`, `Global\FortressAnalyzer`, and `Global\FortressSnortService` with exclusive `SYSTEM`/`Administrators` DACL. |
| **Multi-level supervision** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Escalating Watchdog v3.1 (120 s post-NEWNYM, 75 s Tor grace period), 60 s analyzer, 10-minute guardian, and `sc failure` recovery. |
| **SHA-256 + Authenticode integrity** | `integrity-check.ps1`, `xdr_integrity.py` | Verifiable manifest for scripts and binaries (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + ONNX/GGUF models. |
| **Inbound firewall & Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Internal ports (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) closed externally; atomic `inet fortress` table with IPv4/IPv6 DoH blocking on Linux. |
