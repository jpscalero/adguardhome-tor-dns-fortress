# 🔐 Threat Model and STRIDE / LINDDUN Matrix (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Critical Protected Assets

| Asset | Location | Applied Protection | Impact if Compromised |
| :--- | :--- | :--- | :--- |
| **AdGuard dashboard credentials** | `C:\AdGuardHome\config\.env` | Windows **DPAPI `LocalMachine`** encryption + `SYSTEM`/`Administrators` ACL without `Users`/AppContainer | Complete control over DNS filtering and upstreams |
| **Fortress XDR API Bearer token** | `C:\FortressXDR\config\api.token` | 256-bit CSPRNG, `127.0.0.1:18443` only, constant-time comparison (`hmac.compare_digest`) | Local access to telemetry or forged query injection |
| **HMAC salts (DNS Guard & XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256-bit ephemeral/local salts; no cleartext domain is persisted in cache/incidents | Dictionary reversal of stored domain hashes |
| **ONNX & GGUF models (XDR)** | `C:\FortressXDR\models\` | Mandatory fail-closed SHA-256 manifest (`xdr_integrity.py`) | Verdict poisoning or malicious execution |
| **Secret Snort `ntfy` topic** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + scoped ACL (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Unauthorized interception of IDS alert metadata |
| **Querylog and live state** | RAM (`AdGuardHome`), `data/` | 1 h in-RAM `querylog`, 24 h `statistics`, restricted ACL on `data/` and `logs/` | Profiling of browsing habits |
| **Network identity (public IP)** | External to host | 3-hop Tor tunnel + `IsolateSOCKSAuth` + direct DoT/DoQ/DoH blocking | Direct identity correlation by ISP or resolver |

---

## Adversary Profiles and Real Mitigations

| Adversary | Capabilities | Active Defenses in v3.0.0 |
| :--- | :--- | :--- |
| **ISP with DPI / Censorship** | DNS `:53` inspection, SNI/IP blocking, NXDOMAIN hijacking | DoH over Tor (`5336 -> 9050`), 128 B *EDNS0 Padding*, DNSSEC, GoodbyeDPI, and `obfs4`/`snowflake` bridges (`tor-bridges.ps1`) |
| **Third-party DNS resolver** | Query logging and user profiling | `tor` profile hides client IP (circuit rotation); `privacy` profile uses **recursive Unbound** with zero third parties |
| **Unprivileged local malware** | File reads, literal-IP DNS bypass, DGA, beaconing, RWX injection | ACLs without `Users`/`S-1-5-21-...`, WFP lockdown of `:53`/`:853`/DoH IPs, AI DNS Sentinel (18 features), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan), and Snort (76 rules) |
| **LAN attacker** | Nmap scanning, SSH/RDP/SMB brute force, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 disabled, inbound firewall on internal ports, and 76-rule Snort IDS alerting over Tor |
| **Prompt injection via domains/logs** | Crafted DNS names, `cmdline`, or User-Agents attempting to hijack the 8B LLM | Strict `<<< >>>` isolation in `xdr_llm_orchestrator.py`, enforced JSON schema, **Devil's Advocate** consensus, and `DRY_RUN=1` by default |
| **Administrator-privileged malware** | Script modification, stopping services or disabling rules | `sc failure` recovery, Watchdog + Guardian + Analyzer, SHA-256 + Authenticode manifest. **Not invincible** (see [LIMITS.en.md](LIMITS.en.md) and Roadmap v4.0–v5.0) |

---

## STRIDE / LINDDUN Summary Matrix

| Category | Concrete Threat | Implemented Mitigation | Verification |
| :--- | :--- | :--- | :--- |
| **Spoofing** | LAN DNS/WPAD/LLMNR hijacking or forged DNS responses | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Alteration of `.ps1` scripts, ONNX/GGUF models, or `AdGuardHome.exe` | ACLs without `Users` or residual SIDs, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Silent log deletion or sensor shutdown | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, rotated `alert.ids` | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | DNS or `.onion` leaks, CLI secrets, or real IP exposure in `ntfy` | Fail-closed failsafe, DPAPI, ephemeral files with no CLI secrets, fail-closed `snort-notify.ps1` over Tor, salted HMAC hashes | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Port 53 hijacking (`SharedAccess`), Tor circuit collapse, or VRAM leak | `IcsDnsEnabled=0`, escalating Watchdog v3.1, bounded `doh-tor-bridge.js` cooldown, orphan `llama-server.exe` cleanup | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Writing to scripts executed by `SYSTEM` or `LOCAL SERVICE` tasks | `Assert-SnortScriptNotUserWritable`, residual ACE purge in `Grant-Acl` and `Set-FortressPathAcl`, `ControlPort` with `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Project's Own Attack Surface

1. **Scheduled tasks running under `SYSTEM`:** require absolute integrity of the installation directory; mitigated via protected ACLs without inheritance, removal of unprivileged SIDs, and planned migration toward `AllSigned` + `NT SERVICE` accounts (Issue `#29`).
2. **Loopback ports (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** bound strictly to `127.0.0.1` and blocked on inbound firewall rules; the XDR API (`18443`) requires a 256-bit Bearer token and `ControlPort` (`9051`) requires a cookie.
3. **External binary dependencies:** `descargar-componentes.ps1` pins SHA-256 digests and validates Authenticode signatures; `fortress-xdr` validates the SHA-256 digest of every `.onnx` and `.gguf` model prior to inference.

---

## Assumptions and Out of Scope

- **Assumptions:** the host is not already compromised at the kernel/UEFI level prior to installation, the administrator account belongs exclusively to the owner, and the system clock is trustworthy for DNSSEC/TLS.
- **Out of scope in v3.0.0:** anonymity against websites where the user signs in with a personal account, a global passive adversary capable of end-to-end correlation across the entire Tor network, or kernel-level malware (partially addressed in Roadmap v4.0 WFP and v5.0 Hyper-V Whonix; see [LIMITS.en.md](LIMITS.en.md)).
