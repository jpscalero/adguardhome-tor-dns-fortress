# Master Roadmap: DNS Fortress 2.2.10 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Governing principle:**no version ships by calendar date or cosmetics; each milestone advances only when**every** exit criterion has automated CI verification and real checks in `scripts/test_fortress.ps1`, without sacrificing stability or overstating guarantees documented in [docs/LIMITS.en.md](LIMITS.en.md).

## Current baseline (`2.2.10` in production)

The current core already protects the DNS plane with verified guarantees:

- **Hardened DNS pipeline (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, 1 h RAM-only `querylog`, 24 h `statistics`) wired to `doh-tor-bridge.js` (no static `User-Agent`, 128 B RFC 8467 EDNS0 Padding, RFC 1929 `IsolateSOCKSAuth` credential rotation, Quad9 primary + Cloudflare fallback) or to**own recursive Unbound** (`127.0.0.1:5335`, `private-address:` anti-rebinding, `deny-any: yes`, profile-aware firewall sync and Linux `--unbound-uid`).
- **Protected control & secrets**: mandatory `CookieAuthentication 1` on Tor `ControlPort 9051` (`NumEntryGuards 1`, `MaxCircuitDirtiness 600`), Windows DPAPI `LocalMachine` encryption for `config/.env` (`protect-env-secrets.ps1`), outbound blocking for DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` and public DoH IPs on `443`, Chrome/Edge/Brave/Firefox anti-DoH & WebRTC policies, PATH-hijack-proof launchers, and hardened Docker containers (`USER tor`, `cap_drop: ALL`, `read_only`).
- **Privacy-preserving AI Sentinel & Decoy**: Gemini API calls tunneled through Tor SOCKS5 (`AI_USE_TOR=1`, fail-closed), HMAC-only domain cache (`data/checked_domains.json`), TTL-bounded quarantine (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), external filter list auditor (`audit-filter-lists.ps1`), and CSPRNG (`crypto.randomInt`) triangular-jitter decoy generator.
- **Host IDS and frictionless deployment**: passive Snort 2.9.x Win64 (`2.2.3`, 27 rules, `SnortIDS` service, Tor-routed `ntfy` alerts, rotation and rollback) and one-double-click install (`2.2.10`, `INSTALAR-TODO.cmd`, official downloads and the AdGuard wizard through the API).
- **Verified supply chain**: all GitHub Actions pinned by immutable commit SHA, SLSA Provenance cryptographic attestations on releases,**CodeQL**JS scanning, AST `[switch]` collision checker, Mermaid CI validator, and**28-check** suite.

---

## Evolutionary Architecture toward 5.0.0

```mermaid
flowchart LR
    V22["v2.2.10<br/>DNS+Tor+DPAPI+Snort<br/>(Current)"] --> V23["v2.3.0<br/>Windows endpoint +<br/>loopback observability"]
    V23 --> V24["v2.4.0<br/>SBOM + reproducible builds +<br/>CI sandbox + fuzzing"]
    V24 --> V30["v3.0.0<br/>Linux systemd parity +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Multi-DoH sharding +<br/>ODoH + post-quantum"]
    V35 --> V40["v4.0.0<br/>WFP kernel killswitch +<br/>Tor time + anti-forensics"]
    V40 --> V50["v5.0.0<br/>Rust Arti + Vanguards +<br/>Hyper-V Whonix gateway"]
```

---

## Version Summary through 5.0.0

| Version | Core pillar | Key goal |
|---|---|---|
| **2.3.0** | Windows endpoint hardening & telemetry-free visibility | SMHNR block, `hosts`/proxy/firewall-event watch, Captive Portal mode, loopback dashboard, Pester |
| **2.4.0** | Verified supply chain & adversarial testing | CycloneDX SBOM, OpenSSF Scorecard, GPG/SHA binaries, DNS fuzzing, Sandbox CI |
| **3.0.0** | Native Linux/Router parity & least privilege | `systemd` units, OpenWrt/VLAN gateway, `NT SERVICE` accounts, `AllSigned`, HMAC manifest |
| **3.5.0** | Distributed DNS anonymity & post-quantum crypto | Multi-resolver sharding, ODoH RFC 9230, SPKI pinning, `X25519MLKEM768` |
| **4.0.0** | Kernel-level killswitch (WFP) & full host anti-forensics | Kernel `default-deny` egress, Tor/NTS time sync, no `hiberfil.sys`/NCSI, MAC randomization |
| **5.0.0**| Maximum autonomous compartmentalized fortress |**Arti** (Rust) + `vanguards`, Hyper-V Whonix-style Tor gateway VM, RAM-only amnesic mode, Linux eBPF, 100% local AI |

---

## 2.3.0 — Windows Endpoint Hardening & Telemetry-Free Observability (minor)

Closes native Windows leaks around the DNS layer and exposes 100% local visibility without outbound telemetry.

- [ ] **Disable Windows *Smart Multi-Homed Name Resolution (SMHNR)* and DNS devolution** in `scripts/harden-network-protocols.ps1`: enforce `DisableSmartNameResolution = 1` and `UseDomainNameDevolution = 0` with full `-Undo` rollback, stopping parallel out-of-band queries across Wi-Fi/Ethernet/VPN/Hyper-V adapters.
- [ ] **Anti-hijack monitoring for `hosts`, system proxy/PAC and real-time firewall events**:
  - Watch `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) and `WinHttpSettings` for silent tampering outside AdGuard Home.
  - Event Log subscriber (`4946`/`4947`/`4948` and service state events) restoring anti-leak controls in seconds rather than waiting up to 10 minutes for the guard task.
- [ ] **Timed Captive Portal mode (`scripts/captive-portal.ps1 -Minutes 5`)**: safe temporary bypass to log in on hotel/airport Wi-Fi with a mandatory hard auto-lock timer (impossible to forget open) plus clean socket/cache flush on re-arm.
- [ ] **Loopback-only observability (`127.0.0.1` strictly)**:
  - `scripts/fortress-status.ps1` (`npm run status`): instant status view of `53`/`5336`/`9050` latency, DPAPI secret status, profile firewall state, AI quarantine summary and filter list audit.
  - Static HTML+JSON dashboard and opt-in Prometheus loopback exporter (`METRICS_PORT` bound strictly to `127.0.0.1`).
- [ ] **Pester test suite & installer idempotency**: automated CI tests for `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor`/`privacy`), `-DryRun`, and back-to-back `install_fortress.ps1` runs verifying zero duplicate tasks/rules.

**Exit criteria (2.3.0):**SMHNR and proxy/hosts verified in `test_fortress.ps1` (**32/32**), `captive-portal.ps1` auto-rearm tested, dashboard/metrics bound solely to `127.0.0.1`, and Pester suite green on CI (`windows-latest`).

---

## 2.4.0 — Verified Supply Chain, Fuzzing & Sandbox Integration (minor)

Extends origin trust from third-party binaries through deterministic packaging and continuous adversarial fuzzing.

- [ ] **Cryptographic binary bootstrapper (`scripts/bootstrap-binaries.ps1`)**: automated**Tor Project GPG signature**check (Tor Expert Bundle),**Node.js `SHASUMS256.txt.sig`** verification, and pinned signed digests for AdGuard Home, Unbound and GoodbyeDPI (fail-closed on any mismatch).
- [ ] **CycloneDX SBOM + Deterministic Reproducible Builds**: emit `fortress-vX.Y.Z.sbom.json` in `release.yml`, build deterministic ZIP archives with normalized timestamps (`SOURCE_DATE_EPOCH`) and canonical ordering, and publish with SLSA Provenance attestations.
- [ ] **OpenSSF Scorecard + signed commits/tags**: integrate Scorecard in CI (target `>= 8.5`), enforce signed Git tags/commits workflow and protected `main` branch rules.
- [ ] **DNS parser & RFC 8467 padding fuzzer**: continuous fuzz suite (`fuzz-dns.js`) hammering `doh-tor-bridge.js` with malformed DNS headers, cyclic compression pointers, boundary lengths and broken SOCKS5 frames.
- [ ] **Windows Sandbox (`.wsb`) / CI VM end-to-end integration + formal STRIDE/LINDDUN**:
  - Reproducible `.wsb` sandbox executing *install → `test_fortress.ps1` → uninstall → clean state check*.
  - Upgrade [docs/THREAT-MODEL.en.md](THREAT-MODEL.en.md) with a formal **STRIDE / LINDDUN** matrix linking every threat to its automated check ID.

**Exit criteria (2.4.0):** zero unverified binary downloads, reproducible ZIP verified in CI (`zip1.sha256 == zip2.sha256`), `npm run test:fuzz` crash-free, and signed SBOM attached to Releases.

---

## 3.0.0 — Native Linux Parity, Least Privilege & Code Signing (major)

Evolves the fortress into a multi-OS platform with strict privilege separation and enforced script execution signing.

- [ ] **Native Linux parity (`systemd`, zero Docker required)**:
  - Sandboxed units (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) for `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` and `fortress-decoy`.
  - Native `systemd-resolved` arbitration (`DNSStubListener=no`) and tight integration with `scripts/linux/nftables-fortress.sh` (`--tor-uid` & `--unbound-uid`).
- [ ] **LAN Gateway / OpenWrt / Raspberry Pi profile**:
  - Edge DNS firewall deployment for home/office networks: transparent `DNAT` on port `53` across guest/IoT/main VLANs so closed devices (Smart TVs, phones, consoles) cannot bypass filtering.
- [ ] **Windows virtual service accounts (`NT SERVICE\...`)**: move DoH bridge, Decoy and AI Sentinel out of `SYSTEM`/interactive user tokens into tightly scoped service SIDs with least-privilege ACLs on `data\` and `logs\`.
- [ ] **`AllSigned` execution + HMAC-DPAPI signed manifest**:
  - Local code-signing certificate provisioning (`New-FortressSigningCert` with non-exportable DPAPI/TPM private key) to sign deployed `.ps1` files and replace `-ExecutionPolicy Bypass` with `-ExecutionPolicy AllSigned` across all scheduled tasks.
  - Authenticate `fortress.manifest.json` with a **DPAPI-protected HMAC-SHA256** key so even an opportunistic admin process cannot re-hash tampered scripts undetected.
- [ ] **Unified declarative v3 schema**: versioned `fortress.config.json` contract enabling lossless upgrades across Windows and Linux.

**Exit criteria (3.0.0):** helper daemons never run unnecessarily as `SYSTEM`, zero unsigned `.ps1` tasks under Windows Scheduler, verified Linux/OpenWrt deployments, and lossless migration from `2.x`.

---

## 3.5.0 — Distributed DNS Anonymity, ODoH & Post-Quantum Crypto (minor)

Eliminates any single upstream observer and protects DoH sessions against future quantum decryption.

- [ ] **Deterministic multi-resolver sharding**: partition domains consistently via salted HMAC across multiple independent jurisdictions (Quad9 Switzerland, Mullvad Sweden, DNS.SB Germany, Wikimedia, AdGuard, LibreDNS) over disjoint Tor circuits so**no single DoH provider** ever sees the complete browsing profile.
- [ ] **Oblivious DoH (ODoH — RFC 9230) over Tor**: HPKE end-to-end encrypted DNS queries inside `doh-tor-bridge.js` routed via separate ODoH relay and target servers (the relay sees only the Tor exit without the query; the target sees only the query without origin/circuit linkage).
- [ ] **SPKI Cryptographic Pinning + Post-Quantum Hybrid TLS (`X25519MLKEM768`)**:
  - Pin primary + backup SHA-256 SPKI hashes per upstream to stop rogue CAs or compromised Tor exit nodes.
  - Prefer hybrid post-quantum key exchange wherever supported by Node/OpenSSL against *"harvest now, decrypt later"*.
- [ ] **Bridge-level anti-rebinding + jittered decoupled TTL cache**: drop RFC1918/ULA private IPs (`127.0.0.0/8`, `169.254.0.0/16`) returned for public domains even in `tor` mode, and smooth optimistic cache refresh timings at the bridge layer.
- [ ] **2nd-Gen realistic Decoy**: diurnal activity curves, realistic bursts (*page domain + real CDN subresources*), and per-install cryptographic PRNG seeding so every fortress node emits a distinct traffic signature.

**Exit criteria (3.5.0):** automated RFC 9230 ODoH & negative SPKI pinning tests, bridge anti-rebinding verified, and multi-provider sharding with zero single-provider visibility.

---

## 4.0.0 — Kernel Network Isolation (WFP), Tor Time & Anti-Forensics (major)

Locks down the entire network stack inside the Windows kernel and closes side-channel and forensic persistence vectors.

- [ ] **Kernel-level Windows Filtering Platform (WFP) Killswitch**:
  - Reversible opt-in WFP **`default-deny` outbound policy**: drops all non-loopback egress except `tor.exe` (or explicitly scoped `Unbound` in `privacy`), loopback DNS (`53`), and an explicit allowlist of signed applications.
  - Prevents browsers, telemetry or malware from escaping via literal IPs, embedded proxies or non-standard DoH ports.
- [ ] **Leak-free anonymous clock sync (`sdwdate` / NTS over Tor)**:
  - Disable plaintext `time.windows.com` sync and derive trusted time (critical for Tor/TLS/DNSSEC) from median HTTPS `Date` headers across disjoint Tor circuits or authenticated **Network Time Security (NTS)**.
- [ ] **NCSI telemetry suppression & full host anti-forensics**:
  - Switch Windows **NCSI** probes (`msftconnecttest.com`) to passive/local mode so adapters never beacon on connect.
  - Disable hibernation (`hiberfil.sys` contains RAM snapshots including in-memory querylog), enable `ClearPageFileAtShutdown = 1`, verify BitLocker TPM+PIN status, and verify per-SSID **Wi-Fi MAC randomization** in the test suite.
- [ ] **Per-process WebRTC / QUIC control & optional internal DoT/DoH server**: fine-grained WebRTC/QUIC leak guards plus optional local CA-signed DoT (`853`) / DoH (`443`) endpoint for modern LAN mobile clients.

**Exit criteria (4.0.0):** packet capture on physical NIC proves zero cleartext DNS, NTP or NCSI frames outside Tor with WFP enabled; verified absence of `hiberfil.sys` and disk forensic artifacts.

---

## 5.0.0 — Maximum Autonomous Fortress: Arti (Rust), Vanguards & Whonix-Style Hyper-V Gateway (major)

Architectural culmination engineered to withstand even user-space compromise on the host workstation, combining memory safety, physical/virtual compartmentalization, and zero-cloud autonomy.

- [ ] **Next-gen Rust Tor engine (`Arti`) + `vanguards`**:
  - Modular migration from C `tor.exe` to Tor Project's memory-safe Rust **Arti** daemon with native stream isolation and `vanguards` circuit-layer defense against guard discovery and timing Sybil attacks.
- [ ] **Compartmentalized Hyper-V / WSL2 Tor Gateway (`Fortress-Gateway VM`, Whonix model)**:
  - Automated micro-VM Linux gateway isolating Tor/Arti + `nftables` + AdGuard Home + DoH/ODoH bridge.
  - The Windows workstation attaches exclusively to an internal virtual switch with **no physical NIC route to the Internet**: even if malware or a compromised browser bypasses local Windows controls, it physically lacks any network path bypassing the Tor Gateway VM.
- [ ] **Ephemeral RAM-Only Amnesic Profile (`Amnesic Profile`)**:
  - Runs caches, `checked_domains`, `ai_quarantine`, runtime config and logs entirely inside an encrypted RAMDisk volume with **zero SSD/NVMe writes** and cryptographic key zeroization on shutdown.
- [ ] **Linux eBPF / LSM enforcement + Zero-Cloud Local AI Sentinel**:
  - Kernel `eBPF` per-cgroup/UID filters blocking covert DNS/DoH/ICMP exfiltration on Linux even from compromised user binaries.
  - Fully offline DGA & C2 beacon engine running quantized local inference (ONNX / loopback Ollama < 300 MB RAM) with zero external metadata or hash transmission.
- [ ] **Comprehensive v5.0 Certification Suite (60+ checks + External Audit)**:
  - End-to-end live audit covering Hyper-V isolation, WFP kernel policy, Arti/vanguards, ODoH, SPKI pinning, MAC randomization, Tor time sync, zero disk writes and `AllSigned` + HMAC integrity.

**Exit criteria (5.0.0):**reproducible bypass resistance against unprivileged host processes and compromised browsers under Hyper-V + WFP isolation; zero-disk-write verification in amnesic mode; zero external cleartext or mandatory cloud calls;**60/60** suite green across Windows and Linux.

---

## Evaluated & Rejected (or Strictly Scoped) Ideas

- **Unconditional global blocking of `443/UDP` (all QUIC)**: breaks YouTube, HTTP/3 and legitimate video conferencing. Since `2.2.x`,**`443/UDP` is blocked strictly for known public DoH IPs** alongside `853/UDP` (DoQ); per-app QUIC policy lands in `4.0.0`.
- **Dual commercial VPN over Tor without compartmentalization**: increases latency and introduces a centralized trust point without improving anonymity over 3-hop Tor circuits.
- **Mutating protected Windows system DLL mappings (`ServiceDll` / `ipnathlp.dll.disabled`)**: violates [SECURITY.en.md](../SECURITY.en.md) and breaks across Windows Updates. Port `53` arbitration strictly uses native `SharedAccess` DNS settings (`IcsDnsEnabled = 0`) or WFP/Hyper-V compartmentalization.
