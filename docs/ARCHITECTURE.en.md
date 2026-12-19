# 🏛️ Multi-layer Security and Privacy Architecture

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Data Flow Diagram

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

## Fundamental Design Principles

### 1. Leak Resistance (Zero-Leak Policy)
* **EDNS Client Subnet (ECS) Disabled**: neither your public IP nor your ISP's subnet is transmitted in the DNS headers to the destination servers.
* **Forced AAAA Blocking**: in environments where the provider or the VPN has no full IPv6 tunnel, IPv6 requests are cancelled immediately to avoid bypass of unrouted DNS queries.
* **Refuse ANY**: `ANY` queries are automatically denied to prevent DNS amplification and infrastructure reconnaissance.

### 2. Multi-Hop Anonymization
* No upstream DNS resolver knows the user's real IP. All DoH packets are transmitted through the Tor circuit (3 hops: Entry Guard -> Middle Relay -> Exit Relay).
* Queries to Swiss and Austrian servers run in **competitive parallel** mode (`parallel`), accepting the fastest cryptographically verified (DNSSEC) answer.

### 3. Deep Inspection Evasion (Anti-DPI)
* **GoodbyeDPI** operates at packet level in the Windows kernel through `WinDivert`. It fragments the initial TLS handshake and injects offset SNI packets to neutralize any state, corporate or ISP firewall that tries to record queries or block websites.

### 4. Sentinel Artificial Intelligence and Decoy Traffic
* **`ai_dns_guard.js`**: continuously inspects the in-memory query log. It computes Shannon entropy to detect DGA domains (typical of malware) and analyses the standard deviation of time intervals to neutralize periodic C2 trojan beacons.
* **`decoy_dns.js`**: periodically issues queries to academic, cultural and open-source domains with random jitter to frustrate browsing-profile analysis and temporal traffic correlation.

---

## Own recursive profile (Phase 5)

The default profile (`tor`) uses a local bridge so that AdGuard Home opens no
direct DNS connections:

```text
Application -> 127.0.0.1:53 (AdGuard Home)
            -> 127.0.0.1:5336 (doh-tor-bridge.js)
            -> 127.0.0.1:9050 (Tor SOCKS5)
            -> 9.9.9.9:443 (Quad9 DoH primary) / 1.1.1.1:443 (fallback)
```

* `http_proxy` only covers AdGuard's HTTP client (lists, updates); `dnsproxy`
  does not support `socks5://` in upstreams. The bridge is what talks to Tor;
  AdGuard only uses loopback.
* The bridge validates the TLS certificate (`dns.quad9.net` / `cloudflare-dns.com`),
  forwards the DO bit, applies RFC 8467 EDNS0 Padding and resolves no names
  outside Tor. `.onion` stays on `127.0.0.1:5350`.
* No direct fallback: if the bridge falls, DNS fails closed. The watchdog and the
  `AdGuardHome_Fortress_DoHBridge` task relaunch it.

The `privacy` profile closes the dependence on Quad9:

```text
Application -> 127.0.0.1:53 (AdGuard Home)
            -> 127.0.0.1:5335 (recursive Unbound)
            -> DNS root -> TLD -> authoritative
```

* **Unbound** listens on loopback only, validates DNSSEC from the root, applies
  qname minimisation and writes no query log.
* **No third parties**: no intermediate resolver sees the pattern; only the
  authoritative servers of each domain, which are already part of normal Internet
  resolution.
* **Cost**: more latency on a cold cache (several queries per new name) and
  dependence on outbound 53/UDP. AdGuard Home's cache still absorbs repeated
  queries.
* **Switching**: `scripts/apply-dns-profile.ps1` rewrites only the
  `FORTRESS-UPSTREAM` block, validates with `AdGuardHome.exe --check-config` and
  rolls back on failure. `-Profile tor` goes back to the DoH bridge;
  `-Profile privacy` uses Unbound on 5335.

## Anti-tampering layer

The fortress assumes the machine may be compromised by opportunistic malware,
not by an attacker with full kernel control:

| Control | Script | Effect |
|---|---|---|
| Read-only ACL | `protect-fortress.ps1` | Users cannot write scripts, launchers or configuration |
| Service recovery | `protect-fortress.ps1` | `sc failure` restarts AdGuardHome, tor, GoodbyeDPI and unbound |
| Watchdog with repeat | `install_fortress.ps1` | If killed, the Scheduler relaunches it within ≤ 5 min |
| Guard | `watchdog-guard.ps1` | Every 10 min it repairs heartbeat, services, rules and hashes |
| Integrity | `integrity-check.ps1` | SHA256 manifest and restorable baseline copy |
| Inbound firewall | `protect-fortress.ps1` | Panel, SOCKS, control, DNSPort and Unbound closed to the outside |

No local control stops a malicious administrator with physical access; what they
do is remove the trivial paths and leave a trail in `guard.log`.

## Network and Tor hardening (2.1.0)

| Component | Script | Role and safeguards |
|---|---|---|
| Assisted Tor bridges | `scripts/tor-bridges.ps1` | Reads `ControlPort 9051` (migratable via `-EnsureControl`) or persistent exit failures (`firstFailureAt`); applies `snowflake`/`obfs4` only after `tor.exe --verify-config` and `.bak-bridges-*` backup. |
| Verified rotation | `scripts/rotate-upstream.ps1` | Probes resolution and DNSSEC `AD` bit on `5336`/`5350`/`5335` (restricted to `5335` in `privacy`), enforces YAML invariants + `--check-config` and rolls back if port `53` fails. Opt-in (`UPSTREAM_ROTATION=1`). |
| Opt-in external alerts | `scripts/fortress-alerts.ps1` | Sends only host, level, code, fixed message and UTC timestamp via `ntfy` (`https://` or loopback) or Telegram (TLS 1.2+), rate-limited by `ALERT_MIN_INTERVAL`. Never sends DNS queries. |
| Linux anti-leak | `scripts/linux/nftables-fortress.sh` | Isolated `inet fortress` table using Tor's numeric UID (`--tor-uid N`), `--dry-run` and `--check` (`nft --check -f`), without editing `/etc/nftables.conf` automatically. |

## Passive Network IDS (Snort 2.9.x Win64)

As an optional perimeter visibility layer on Windows 11 (`scripts/setup-snort.ps1`), **Snort 2.9.x Win64**runs in passive IDS mode on the physical LAN adapter via**Npcap** (`LoopbackSupport=1`), coexisting with `WinDivert` (GoodbyeDPI) without touching port `53`:

- **Local rules (`config/local.rules`, 27 rules `SID 1000001`–`1000081`)**: detect monitored domains, LAN ICMP pings, Nmap scans (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`) and RDP (`:3389`) attempts, DNS (`:53`) / DoT (`:853`) leaks outside AdGuard/Tor, local discovery traffic (mDNS/LLMNR/NBT-NS), and WPAD attacks.
- **Persistence and rotation**: `SnortIDS` NSSM Windows service (`AppDirectory=C:\Snort\bin`, dependent on `npcap`), supervised by `watchdog.ps1` and rotated automatically via `scripts/snort-logrotate.ps1`.
- **Private push notifications (`scripts/snort-notify.ps1`)**: watches `C:\Snort\log\alert.ids` under least-privilege account `S-1-5-19`, protects the high-entropy `ntfy` topic/token with Windows**DPAPI** (`C:\Snort\etc\notify.env`), sanitizes internal IPv4/IPv6 endpoints, applies per-SID rate-limiting/burst grouping, and routes pushes preferentially over Tor SOCKS5 (`127.0.0.1:9050`).
- **Verification and rollback**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` and `revert_snort.ps1` (full details in [SNORT_WINDOWS_INTEGRATION.en.md](../SNORT_WINDOWS_INTEGRATION.en.md)).
