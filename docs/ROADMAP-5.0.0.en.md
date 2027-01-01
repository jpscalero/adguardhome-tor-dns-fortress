# 🗺️ Master Roadmap & Deep Research: DNS Fortress + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Guiding principle:** no release moves forward for cosmetics or empty promises. Every milestone ships only when its exit criteria are backed by automated CI checks, regression tests, and real live verification (`scripts/test_fortress.ps1`), without promising false guarantees beyond [docs/LIMITS.en.md](LIMITS.en.md).

## Current Delivered State (`v3.0.0` over `2.2.10 → 2.3.0 → 3.0.0`)

Building on the hardened foundation inherited from `2.2.10` and `2.3.0`, release **`v3.0.0`** consolidates a unified 6-layer architecture that is operational and verified in production:

- **DNS Core, Tor, Unbound & Anti-Leak:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, 1 h RAM `querylog`, real PSL), `doh-tor-bridge.js` (RFC 8467 128 B *EDNS0 Padding*, `IsolateSOCKSAuth`, reactive rotation), **recursive Unbound** (`privacy`, anti-rebinding), fail-closed failsafe by default, escalating Watchdog v3.1, `ControlPort` with `CookieAuthentication 1`, DPAPI-encrypted `.env`, and automatic purge of residual ACEs (`S-1-5-21-...`).
- **AI DNS Sentinel + Local Fortress XDR v4.5.2:** 18 local DNS signals (`ai_dns_features.js`, baseline, allowlist), loopback API `127.0.0.1:18443` with 256-bit Bearer token, **4 ONNX models**, **400 Sigma rules**, **lazy YARA**, **native `wevtapi.dll` Sysmon**, **streaming JA4 (`tshark`)**, **DNS Bypass (Sysmon 3 vs 22 + `Dnscache`)**, **HVCI RWX Memscan**, **anti-FP Temporal Graph**, and **on-demand 8B LLM** (`Foundation-Sec-8B` + **Devil's Advocate**, orphan cleanup, and **0 MiB idle VRAM**).
- **Snort 2.9.20 Win64 IDS expanded to 76 rules:** passive Npcap detection coexisting with WinDivert covering DNS/DoT/DoQ/DoH leaks, DNS tunneling, `.onion` leaks, modern C2 (Cobalt Strike/Sliver/IRC), lateral movement (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), fail-closed DPAPI `ntfy` alerts via Tor, and direct ingestion into XDR.
- **Quality & Supply Chain:** **174 automated tests** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), 7/7 CI on Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, full-history `gitleaks`, 12-language documentation, and SLSA Provenance on Releases.

---

## Evolutionary Architecture (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Current<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Panel"]
    V31 --> V35["v3.5.0<br/>Multi-DoH Sharding<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Anti-Forensics"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + Local SOC"]
```

---

## Milestones & 28 GitHub RFC Issues Map

All deep-research tracks are tracked as **28 RFC Issues (`#6`–`#33`)** grouped into **5 Milestones** and syncable with GitHub Projects v2 via `tools/sync-github-project.ps1`:

| Milestone | Primary Focus | Included RFC Issues |
| :--- | :--- | :--- |
| **`v3.1.0`** | Next-Gen AI/XDR, Snort↔XDR Pipeline, SMHNR, and Loopback Observability | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Distributed DNS Anonymity, ODoH RFC 9230, Post-Quantum, and ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Kernel WFP Killswitch, Snort 3 / Suricata 7–8 JA4, and Anti-Forensics | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Least Privilege (`AllSigned` / `NT SERVICE`), SLSA/SBOM Supply Chain, and Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Amnesic Mode, ETW-TI, and Auto-Response | `#10`–`#11`, `#26`, `#28` |

---

## 1. AI, Machine Learning & Local Fortress XDR Track (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) over the Temporal Graph:** score heterogeneous `Process -> Domain -> IP -> ASN -> JA4 -> Registry` subgraphs on CPU (< 8 ms, < 15 MB) to catch slow campaigns and coordinated DGAs before weaponization.
- [ ] **(`#7` · v3.1.0) Build and sign 4 real QLoRA GGUF adapters:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re`, and `lora-devil-advocate` hot-swappable via `POST /lora-adapters` with 0 MiB idle VRAM and >= 99% JSON determinism.
- [ ] **(`#8` · v3.1.0) Adversarial Training & Conformal Calibration:** harden all 4 ONNX models against adversarial dictionary/Markov DGAs and escalate to the LLM strictly inside the calibrated uncertainty band (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Closed-Loop Active Learning + Hybrid RAG (BM25 + ONNX Embeddings):** leverage human triage (`ai-fortress-triage.ps1`) with HMAC salting and local semantic lookup in `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) ETW-TI / AMSI Correlation & Evasive Injection Detection:** detect unbacked `MEM_PRIVATE` RX memory (*Sleep Mask*), read-only `ntdll.dll` integrity verification, and Sysmon ID 7 events without breaking HVCI.
- [ ] **(`#11` · v5.0.0) Reversible Gradual Auto-Response Engine (`XDR_RESPONSE_LEVEL=0..3`):** temporary AdGuard DNS quarantine, WFP IP blocking, and reversible process suspension with an inviolable critical-process allowlist and `xdr-unblock-all` kill-button.

---

## 2. DNS Server Security & Privacy Track (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) SMHNR Lockdown, DNS Devolution & Event Log 4946–4948 Monitoring:** enforce `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (reversible via `-Undo`), and repair `hosts`, Proxy/PAC, or Firewall tampering in < 5 s.
- [ ] **(`#17` · v3.1.0) Temporary Captive Portal Mode (`captive-portal.ps1`):** controlled opening toward the DHCP gateway with a mandatory hard auto-close timer and cache/socket flush.
- [ ] **(`#12` · v3.5.0) Deterministic Multi-Resolver Sharding (HMAC + Disjoint Tor Circuits):** shard `eTLD+1` domains across Quad9, Mullvad, DNS.SB, Wikimedia, and LibreDNS over independent Tor circuits to eliminate any single point of observation.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) & ODoQ Evaluation over Tor:** HPKE encryption separating Relay and Target + adaptive padding against *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) SPKI Pinning + Post-Quantum TLS Negotiation (`X25519MLKEM768` / RFC 10024):** fail-closed rejection of unpinned CA certificates and hybrid ML-KEM-768 key exchange against *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) DNS Anti-Rebinding & Smoothed Cache in `doh-tor-bridge.js`:** block binary answers containing private IPs for public domains under the `tor` profile and smooth TTL cadence.
- [ ] **(`#18` · v3.5.0) End-to-End Encrypted Client Hello (ECH) & Dynamic DoH/DoQ List:** transparent pass-through of `HTTPS/SVCB` records and verified updates of blocked IPv4/IPv6 DoH endpoints.
- [ ] **(`#19` · v3.5.0) 2nd-Generation Decoy DNS:** correlated web + CDN browsing sessions, day/night circadian profile, and per-host CSPRNG seed.

---

## 3. Snort IDS & Next-Generation NIDS Track (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Rule Expansion + Offline PCAP Suite in CI:** selectable profiles (`strict`/`balanced`/`soc-hunt`), ARP/DHCP spoofing detection, and 100% automated trigger verification using test PCAPs without touching live networks.
- [ ] **(`#23` · v3.1.0) Bidirectional Snort ↔ Fortress XDR ↔ AdGuard Pipeline:** attribute every `alert.ids` record to its `PID` + process + DNS history via Sysmon ID 3 and attach the XDR verdict to `ntfy` notifications.
- [ ] **(`#24` · v3.1.0) Community Rules Updater (ET Open / Community) over Tor:** SOCKS5-verified download, mandatory `snort.exe -T` validation on a staging copy, and automatic rollback on any anomaly.
- [ ] **(`#21` · v4.0.0) Migration/Coexistence with Snort 3 (Win64 Npcap):** multi-threaded engine, modern DNS/TLS inspectors, Lua scripting, and direct `alert_json` output into XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) with Native JA4 & EVE JSON → XDR:** `AF_PACKET` capture, `ja4-fingerprints: yes`, SNI-less TLS rules, and `xdr_suricata_eve.py` connector.

---

## 4. Kernel, Anti-Forensics & Maximum Compartmentalization Track (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Native Windows Filtering Platform Kernel Killswitch (WFP `default-deny`):** reversible sublayer allowing only loopback `:53`/`:18443`, `tor.exe`/`unbound.exe`, and a signed process allowlist.
- [ ] **(`#27` · v4.0.0) Anonymous Timekeeping (NTS / `sdwdate` over Tor), Passive NCSI & Anti-Forensics:** eliminate plaintext NTP (`time.windows.com`) and NCSI probes, disable `hiberfil.sys`, enable `ClearPageFileAtShutdown`, and audit Wi-Fi MAC randomization.
- [ ] **(`#26` · v5.0.0) Rust Tor Engine (`Arti` 2.x) + Native `Vanguards` + CGO Encryption:** memory-safe `-TorEngine arti` backend with native protection against Entry Guard discovery attacks.
- [ ] **(`#28` · v5.0.0) Whonix-Style Compartmentalized Hyper-V Gateway + RAM-Only Amnesic Profile:** isolated gateway micro-VM with no direct physical route from Windows plus an encrypted RAM volume with zero SSD/NVMe writes.

---

## 5. Supply Chain, Least Privilege & Observability Track (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Zero-Telemetry Local Web Dashboard (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** Bearer-authenticated unified console (DNS/Tor latencies, ONNX/LLM/VRAM, Kill-Chain graph, and Snort alerts) making 0 external connections.
- [ ] **(`#29` · v4.5.0) `NT SERVICE` Virtual Accounts, `AllSigned` Scripts (TPM/DPAPI) & HMAC-SHA256 Manifest:** remove `-ExecutionPolicy Bypass` from scheduled tasks and protect the manifest against malicious regeneration.
- [ ] **(`#30` · v4.5.0) Tor GPG Verification + Node SHASUMS + CycloneDX SBOM + Reproducible Builds + OpenSSF Scorecard ≥ 9.0:** bit-for-bit deterministic packaging with SLSA attestation and SBOM attached to every Release.
- [ ] **(`#31` · v4.5.0) Continuous Fuzzing (DNS / SOCKS5 / XDR API) & End-to-End Windows Sandbox CI (`.wsb`):** 10,000+ malformed packets and clean install → verify → uninstall lifecycle.
- [ ] **(`#33` · v4.5.0) Native Linux Parity (Hardened `systemd` + eBPF/LSM) & OpenWrt/VLAN Gateway:** transparent `DNAT :53` capture per VLAN (Main, Guest, IoT/Smart TV) and `cgroup`/`UID` isolation.

---

## Decisions Rejected or Scoped by Design

- **Blanket blind blocking of QUIC `443/UDP`:** breaks HTTP/3 and legitimate video calls; only `443/UDP` to known public DoH IPs and `853/UDP` (DoQ) are blocked, deferring per-process granular control to WFP (`#25`).
- **Commercial double-VPN over Tor without compartmentalization:** introduces a centralized third party and extra latency without improving upon 3-hop Tor + Sharding/ODoH.
- **Tampering with signed Windows DLLs (`ServiceDll` / `ipnathlp.dll.disabled`):** permanently rejected for security and post-Windows Update stability.
