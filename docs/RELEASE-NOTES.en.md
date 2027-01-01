# Fortress DNS — release notes

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> This file feeds the release body (`body_path` in
> `.github/workflows/release.yml`). It is kept **without a version number**: the
> workflow computes `# Fortress DNS <tag>` and prepends it, so a new release
> never inherits the previous number.

Base `2.2.2` → `2.3.0` evolved in **`3.0.0`** into a unified platform for **DNS Privacy, Anti-Censorship Evasion, 100% Local AI/XDR, and Perimeter NIDS**: `INSTALAR-TODO.cmd` downloads AdGuard Home, Tor, and GoodbyeDPI with SHA-256 + Authenticode verification, configures the panel via API without exposing CLI passwords, and integrates Snort IDS (76 rules) and Local Fortress XDR v4.5.2.

## 3.0.0 — DNS Fortress + Local Fortress XDR v4.5.2 + Snort 76 Rules + CI CodeQL v4

- **Local Fortress XDR v4.5.2 (`fortress-xdr/`):** loopback XDR engine (`127.0.0.1:18443`, 256-bit Bearer) with 4 ONNX models (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), fail-closed SHA-256 verification, 400 Sigma rules, lazy YARA (120 s TTL), **native `wevtapi.dll` Sysmon reader**, **streaming JA4 (`tshark`)**, **DNS Bypass detector** (Sysmon 3 vs 22 + `Dnscache`), HVCI **RWX Memscan**, anti-FP **Temporal Graph**, and **on-demand 8B LLM** (`Foundation-Sec-8B` + Devil's Advocate) with orphan cleanup and **0 MiB idle VRAM**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 local signals (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), triage (`ai-fortress-triage.ps1`), and bridge to Fortress XDR with HMAC privacy by default.
- **Snort IDS expanded to 76 rules (`SID 1000001`–`1000133`):** +20 ASCII rules validated with `snort -T` (TCP/UDP/SNI DoH bypass, DNS tunneling, `.onion` leak, Cobalt Strike/Sliver/IRC C2, WinRM/WMI/SMB/Kerberos lateral movement, CertUtil/BITS/HTA/DLL/MSI LOLBins, and NTP bursts) with `event_filter` entries in `threshold.append`.
- **ACL hardening and resilience:** purge of residual explicit SIDs (`S-1-5-21-...`) in `Grant-Acl` and `Set-FortressPathAcl`, escalating Watchdog v3.1, and reactive rotation in `doh-tor-bridge.js`.
- **Quality, CI, and documentation:** **174 tests** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), 7/7 CI on Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, refreshed documentation across 12 languages, complete v3.0.0 Wiki, and **28 RFC Issues (`#6`–`#33`)** across 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — integral audit 3–4k: consolidated release

- **Summary**: release 2.3.0 gathers integral audit phases 3, 4 and 4b–4k (more than 12 commits) and ships fixes F-01..F-31: fail-closed privacy, scope-based permissions, concurrency with global locks, hardened Snort, IPv6 DoH in nftables, verified deployment and documentation in 12 languages.
- **Fixed bugs (grouped)**: security and privacy (no silent fallback, HTTP 2xx validation, sanitization and SOCKS isolation); failsafe and locks (fail-closed, global mutexes, separate watchdog and analyzer); ACL and deployment (strict ACL, `$LASTEXITCODE`, `verify_snort.ps1` and `uninstall_fortress.ps1` copied by `install_fortress.ps1` and `setup-snort.ps1`); Snort (threshold, mutex, tuned rules and `2147946720` false positive ignored only while the watcher runs); quality (CI, PSSA with 0 blocking rules, anti-stub i18n and validators).
- **Relevant behavior changes**: fail-closed failsafe by default (`FAILSAFE_ALLOW_FAILOPEN=1` for emergency); `C:\Snort` ACL by scope; `Global\` locks without `Users`; `nftables-fortress.sh` blocks IPv6 DoH on 443 TCP/UDP; deployment seeds `verify_snort.ps1` and `uninstall_fortress.ps1`; PSScriptAnalyzer without blocking rules.
- **Upgrade notes**: the host keeps version 2.2.10 of `integrity-check.ps1` and of the deployed scripts; the next deploy syncs 2.3.0 and regenerates the manifest. New files: `config/public_suffix_list.dat` and deployed `verify_snort.ps1`. Still deferred: F-25 (Docker digests), F-26 (inherent risks), F-36 (cleanup) and 4k-mini-3 (4 minor observations).

## 2.2.10 — audit close-out: panel password, temporary ACL and full translations

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` now writes the real password (`$panelSecret`), clears the secret from memory and writes only after a verified `icacls`; if the ACL fails, it removes the file and aborts.
- **`snort-notify.ps1`**: `.curlcfg` ACL with real SIDs (`S-1-5-32-544` instead of the nonexistent `S-1-5-32-519`), created empty, locked down and checked with `$LASTEXITCODE` before writing credentials; same for `notify.env`.
- **`lint:ps`**: excludes `.git`, `node_modules` and `dist`; CI aligns parsing, BOM and PSSA with the same filter.
- **`test_fortress.ps1`**: final pause in interactive runs and `-Pause` switch.
- **Real i18n**: `check-i18n.py` blocks summaries and requires section parity, length and version; 12 families fully translated into 12 languages and complete 12-language Wiki.
- **Operations**: SHA-256 hashes 100 % identical between repo and `C:\Snort` (CRLF EOL pinned in `.gitattributes`); `VER_SNORT.exe` removed from `C:\Snort` and documented; signed `AdGuardHome.exe` v1.0.2 documented versus the v1.0.0 pin; manifest regenerated.

## 2.2.10 — full audit: fail-closed privacy, verified installer and 12 languages

- **Fail-closed Snort notify**: with Tor enabled there is no silent `https-direct` fallback; only with `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Retry with `--max-time 8`, rotating SOCKS credential, 60 s cooldown and always-logged `[WARN]`.
- **Verified installer**: pinned SHA-256 for AdGuard Home v1.0.0, Tor 16.0.4 and GoodbyeDPI 0.2.2; mandatory Authenticode signer check on `AdGuardHome.exe`; fatal error with exit code 1.
- **No CLI secrets**: passwords via an ephemeral file with exclusive ACL destroyed in `finally`; immediate restrictive ACL on `PANEL-CREDENCIALES.txt` and `.env`.
- **Tolerant failsafe**: real UDP DNS probe with a 6.5 s timeout, retries and service/SOCKS check before opening anti-leak rules.
- **Unified Snort**: 55 tuned rules, NSSM and `snort-notify.log` rotation, watchdog/`Snort_Health` mutex, `verify_snort.ps1` and `snort-manager.ps1` aligned with `snort-fortress` v1.1.0.
- **Quality**: CI with universal BOM, blocking PSSA, version, link and i18n checks; 21 doc families in 12 languages and updated Wiki.

## 2.2.9 — `test_fortress.ps1` self-elevates and stops reporting false failures

- **Test self-elevation (`scripts/test_fortress.ps1`)**: when run without Administrator rights, it checks the role (`WindowsPrincipal.IsInRole`) and relaunches itself in an elevated UAC window (`Start-Process -Verb RunAs`, `-NoExit` to keep the output); if UAC is cancelled, it explains how to run it (`COMPROBAR.cmd` or PowerShell as Administrator). Before, the ACL of `C:\AdGuardHome` caused "Access denied" and false failures in checks 14, 16, 20, 21 and 23 (21/28) even when the machine was healthy.
- **Safer check 16**: it uses `$env:FORTRESS_DIR` (default `C:\AdGuardHome`) and `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue` so it does not abort on permissions.
- **Audit and changelog**: finding H8 in `AUDITORIA.md`/`AUDITORIA.en.md` and fix documented in `CHANGELOG.md`/`CHANGELOG.en.md`.
- **Verified**: `test_fortress.ps1`**28/28**when elevated, `integrity-check.ps1 -Verify`**49 files unchanged**, and manifest and baseline regenerated with `integrity-check.ps1 -Create`; CI and CodeQL green.

## 2.2.8 — Stronger Snort and a complete manager

- **55 local rules (`config/local.rules`, `extras/snort/local.rules`)**: 23 new rules (`SID 1000090`–`1000112`) for SSH/RDP brute force, scans and ICMP floods, remote access from outside the LAN, Telnet/FTP/SMB/RDP/VNC/SSDP to the Internet, backdoor/C2 ports (`1337, 4444, 4445, 6667, 31337`), large ICMP exfiltration, user agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) and `.exe`/`.ps1`/`.bat` downloads over HTTP.
- **Fewer false positives**: `HOME_NET` includes local multicast `224.0.0.0/4` and LAN SSDP/UPnP (`239.255.255.250:1900`) no longer triggers `1000100`. New `event_filter` entries for every new SID.
- **Snort manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: 12-option menu (status, alerts, rules and SID search, config, verification, service, rotation, ntfy notifications, integrity, full report, tasks and detailed help) plus direct mode `-Opcion N`.

## 2.2.7 — Snort verification aligned with rev 3 rules

- **`verify_snort.ps1`**: tests RDP against `$LOCAL_IP:3389` on Loopback (`SID 1000040`), sends `Host: wpad` for `SID 1000071`, and checks `SID 1000072` (`/wpad.dat` in `http_uri`).
- **Unified rules (`config/local.rules`, `extras/snort/local.rules`)**: 32 rev 3 rules in ASCII, with `$GATEWAY_IP` instead of the fixed router IP.

## 2.2.6 — DNS without outages when Tor fails

- **Failsafe with real DNS probe (`scripts/failsafe-dns.ps1`)**: checks that AdGuard Home not only opens port 53 but actually resolves real names (UDP 53 query to `127.0.0.1`). If it answers but does not resolve (DoH/Tor bridge down), it enables emergency mode with public DNS (`1.1.1.1`/`1.0.0.1`) and anti-leak rules disabled; when it recovers, it returns to `127.0.0.1` only and re-enables the rules.
- **Watchdog restarts Tor when its exit fails (`scripts/watchdog.ps1`)**: after 2 consecutive audits with the Tor exit failing (even if port 9050 stays open), it restarts the `tor` service with a 5-minute cooldown between restarts.

## 2.2.5 — One-step install for beginners

- **Single double-click (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: a UAC launcher runs 8 steps, downloads AdGuard Home, Tor Expert Bundle and GoodbyeDPI from their official pages, applies the fortress, installs the services and checks the result. Snort is optional and asked at the end; if missing, it shows the guide and does not fail.
- **Automatic components and credentials (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: idempotent download and extraction of the components (`-SoloLista`, `-Force`) and creation of the panel user and password through `/control/install/configure`, with no browser.
- **Password kept out of the logs**: `instalar-todo.log` no longer contains the panel password; it stays only in `C:\AdGuardHome\PANEL-CREDENCIALES.txt` and `config\.env`.
- **`LEEME-PRIMERO.txt`** with the 4 install steps, plus `scripts/instalar-snort-opcional.ps1` and `extras/snort/`.

## 2.2.4 — Native Snort 2.9.x Win64 IDS on Windows 11

- **Automated setup and parameterized rules (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: passive capture on the physical LAN adapter via Npcap coexisting with `WinDivert` (GoodbyeDPI), with 27 rules (`SID 1000001`–`1000081`) covering monitored domains, ICMP, Nmap scans (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, DNS/DoT leaks, mDNS/LLMNR/NBT-NS, and WPAD.
- **Persistence, alerts, and operations (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` service, DPAPI-encrypted `ntfy` pushes routed over Tor SOCKS5 with rate-limiting and IP sanitization, automated `alert.ids` rotation, 1-click verification, and clean rollback.

## 2.2.3 — Verified AdGuard Home v1.0.0 & clean Failsafe check

- **Official AdGuard Home `v1.0.0` bootstrap (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: automatically installs or upgrades `AdGuardHome.exe` to `v1.0.0` with SHA-256 verification, `--check-config` validation, and rollback without touching `AdGuardHome.yaml` or `.env`, and bumps Docker to `adguard/adguardhome:v1.0.0`.
- **Failsafe scheduled task check 14 fix**: registers `-AtStartup` + `-RepetitionDuration`, runs `AdGuardHome_Fortress_Failsafe` on install, and handles `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) in `scripts/test_fortress.ps1` so fresh installs pass `28/28`.

## 2.2.2 — Comprehensive bug fixes & 5.0.0 Roadmap

- **Working `privacy` / Unbound profile**: automatic per-profile firewall coordination across Windows scripts (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) and `--unbound-uid` support on Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor / Brave hardening**: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, Unbound `private-address:` anti-rebinding + `deny-any: yes`, Tor `NumEntryGuards 1` + `MaxCircuitDirtiness 600`, and**Brave** enterprise DoH/WebRTC policies.
- **AI Sentinel & Decoy**: HMAC-only `checked_domains.json` with 24 h TTL (zero plaintext domain history), expiring quarantine (`ai_quarantine.json`, `--list-blocked`, `--unblock`), `scripts/audit-filter-lists.ps1`, and `crypto.randomInt` decoy timing.
- **Launchers & Docker**: removed unsafe bare `PATH` fallback from `.cmd`/`.vbs` launchers; Docker runs as `USER tor` with `cap_drop: ALL`, `read_only`, `no-new-privileges` and pinned `adguard/adguardhome:v0.107.80`.
- **Docs & Roadmap**: pure-Spanish `SECURITY.md`, `.gitattributes`, cleaned GitHub Wiki without `ipnathlp.dll.disabled`, and new [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.en.md) replacing legacy roadmap files.

## 2.2.1 — Cryptographic hardening, DoH/Tor privacy and supply chain

- **DoH/Tor bridge (`scripts/doh-tor-bridge.js`)**: removes static `User-Agent`,
  adds 128-byte RFC 8467 EDNS0 Padding (`--padding-block`), and rotates RFC 1929
  credentials (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **Protected `ControlPort 9051` (`config/torrc.template`, `tor-bridges.ps1`,
  `watchdog.ps1`)**: `CookieAuthentication 1` enabled by default with automatic
  cookie/password authentication via `Get-FortressTorAuthCommand`.
- **Anti-bypass DoQ / DoH IP blocking (`install_fortress.ps1`,
  `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
  `uninstall_fortress.ps1`, `nftables-fortress.sh`)**: blocks `853/UDP` and
  direct TCP/UDP `443` traffic to known public DoH resolver IPs.
- **DPAPI `.env` secrets (`scripts/protect-env-secrets.ps1`) & Tor-routed AI
  (`scripts/ai_dns_guard.js`)**: at-rest protection via `DPAPI:<base64>`
  (`LocalMachine`) and fail-closed `AI_USE_TOR=1` tunneling for Gemini API calls.
- **Authenticode integrity (`scripts/integrity-check.ps1`) & CI supply chain**:
  SHA-256 + Authenticode checks on critical binaries, SHA-pinned GitHub
  Actions, **CodeQL**JS analysis,**SLSA Provenance** release attestations and
  Mermaid validation in CI.
- **28-check suite**: adds check 28 (`ControlPort` auth and `DOQ_853` / `DOH_IPs` rules).

## 2.2.0 — Network and Tor hardening

- **Assisted Tor bridges (`scripts/tor-bridges.ps1`)**: bootstrap inspection via
  `ControlPort 9051` (`-EnsureControl`) and `firstFailureAt` persistence;
  applies `snowflake` or `obfs4` only after `tor.exe --verify-config` with
  `-Undo` rollback.
- **Verified upstream rotation (`scripts/rotate-upstream.ps1`)**: opt-in
  (`UPSTREAM_ROTATION=1`, daily task `AdGuardHome_Fortress_UpstreamRotate` at
  04:00), DNSSEC (`AD`) probing, strict YAML invariants, `--check-config` and
  automatic rollback on port 53 failure.
- **Opt-in external alerts (`scripts/fortress-alerts.ps1`)**: `ntfy` (`https://`
  or loopback) and Telegram (TLS 1.2+), sending only host/level/code/UTC time,
  no query data and `ALERT_MIN_INTERVAL` rate-limiting.
- **Linux anti-leak (`scripts/linux/nftables-fortress.sh`)**: isolated `inet
  fortress` table using Tor's numeric UID (`--tor-uid N`), `--dry-run` and
  `--check`.
- **27-check suite**: adds checks 24–27 (`privacy`, opt-in alerts, Tor
  bridges/exit and drift-free rotation).

## Patch 2.1.0 — email leaves the DNS server

- **Email channel withdrawn:** `alert-email.ps1`, the SMTP configuration and the
  `.eml` messages are removed. Email is a separate matter; the analyzer records
  its alerts in `data/analyzer-events.jsonl` and `analyzer.log`.
- **Analyzer:** `-NoEmail` disappears; the checks, repairs and JSON state stay the
  same.
- **Suite:** still 23 checks.

## Patch 2.0.6 — analyzer and private email

- **Real-time analyzer:** `AdGuardHome_Fortress_Analyzer` task every minute; state
  `data/analyzer-state.json`, events `data/analyzer-events.jsonl` and log
  `analyzer.log`. It repairs services, DNS, firewall and upstream; restarts
  AdGuard after two failures and leaves a trace of every repair.
- **Optional bridge 5336:** only required if the YAML declares it. The current
  profile uses Tor DNSPort `127.0.0.1:5350`; a broken legacy bridge no longer
  blocks the watchdog or check 23.
- **Private email:** SMTP TLS with a DPAPI password and a local `.eml` with a
  private ACL. `config/alert-email.json` is out of Git; without an SMTP server,
  sender and recipient there is no external delivery, only the local message. No
  credential or account is included in the package.
- **Suite:** still 23 checks; check 23 accepts 5350 or the bridge depending on the
  configured upstream.

## Patch 2.0.5 — verification and closing

The full suite was back to **23/23** on Windows 11. The watchdog heartbeat and
ACL, manifest access, the pending NetBIOS item and the tests that could give
false positives were fixed. All the evidence is in
[`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.en.md).

- **Final DNS:** `127.0.0.1`. DHCP was tested with the anti-leak rules open and
  the `192.168.0.1` router rejected the queries; the failsafe keeps `127.0.0.1` so
  as not to break Internet.
- **Scripts:** the one-off patches were consolidated into `repair-system.ps1`;
  `test-dhcp-mode.ps1` remains as a diagnostic with automatic restoration.
- **Tests:** the suite returns exit 1 on any failure or warning; the checks for
  external binds, Tor exit, active failsafe, hash and manifest were hardened.

## Highlights

- **Own recursive resolver (Unbound)**: `privacy` profile that resolves from the
  root with local DNSSEC, without Quad9 or Cloudflare. No third party sees the
  query pattern. It requires downloading the official Unbound ZIP and verifying
  its SHA256; the installer does not download binaries blindly.
- **DoH/Tor bridge**: AdGuard Home talks to `127.0.0.1:5336`; the bridge
  (`doh-tor-bridge.js`) goes out through `127.0.0.1:9050` to Quad9 DoH. It fixes
  the leak produced by `http_proxy`, which does not cover dnsproxy's DNS. No
  direct fallback; if the bridge falls, DNS fails closed.
- **Switchable DNS profiles**: `tor` (default), `speed`, `censorship` and
  `privacy`. The `FORTRESS-UPSTREAM` block is rewritten with a backup,
  `--check-config` validation and automatic rollback. Old YAML files without
  markers are migrated preserving filters, users and the remaining keys.
- **Anti-tampering layer**: read-only ACL, automatic service recovery, watchdog
  repeating every 5 minutes, guard every 10 minutes, inbound rules for
  panel/SOCKS/control/DNSPort/Unbound and a SHA256 manifest with script
  restoration.
- **Browser privacy**: Firefox with a uniform fingerprint (UTC time zone, en-US
  locale), isolated cookies and WebRTC disabled; Chrome/Edge without third-party
  cookies or direct WebRTC. Reversible.
- **Hardened local protocols**: LLMNR, NetBIOS over TCP/IP, WPAD and SMBv1 (server
  and client) disabled, with reversible state and `-Undo`. It closes name
  poisoning and NTLM relay on the LAN.
- **Reliable 2.0.2 release**: `workflow_dispatch` requires an existing tag, checks
  out exactly that tag, rejects branches, computes the title and verifies that the
  ZIP contains every versioned file. A CI job repeats that comparison on every
  push.
- **23-check suite**: includes the bridge and the absence of direct DNS
  connections from AdGuard.

## Installation

```powershell
# From an administrator PowerShell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Recursive profile (optional, recommended if privacy is your priority):

```powershell
# 1. Download the official Unbound ZIP for Windows and compute its hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Deploy the resolver (loopback only, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Enable the profile and restart AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

To go back to the DoH-over-Tor profile: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Upgrading from 2.0.4 / 2.0.2 / 2.0.3

1. Copy `config/.env` (do not lose it).
2. Run the installer; it keeps the existing `AdGuardHome.yaml` unless `-Force`.
3. Add `DNS_PROFILE=tor` to your `.env` (or let the profile write it). The
   installer migrates the DNS block and registers the bridge automatically.
4. Run `scripts\protect-fortress.ps1` to apply the ACL, guard and integrity
   manifest.
5. Reboot and verify with the 23-point suite.
6. If you upgrade from 2.0.2 or 2.0.3, run
   `scripts\harden-network-protocols.ps1` and `scripts\repair-system.ps1`
   (the installer already copies and applies the hardening).
7. Reboot to complete NetBIOS/SMBv1; run the suite again and require exit 0 with
   23/23.

## Package verification

The ZIP is generated with `git archive` and the workflow compares it with
`git ls-tree -r --name-only <tag>`: if a file is missing or extra, the release
fails. Verify its integrity:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Packaging history

- **2.0.6** — private email withdrawn from the DNS project; analyzer and suite
  23/23 with no functional changes.
- **2.0.5** — real-time analyzer, private SMTP/DPAPI email with a local `.eml`,
  optional bridge 5336 and check 23 adapted to the 5350 upstream.
- **2.0.4** — full 23/23 verification, ACL/heartbeat, manifest, NetBIOS and
  strict tests; consolidated repair. Final DNS `127.0.0.1` approved after
  confirming that the router rejects DHCP-DNS.
- **2.0.3** — security patch for local protocols (LLMNR, NetBIOS, WPAD and
  SMBv1) and the DoH/Tor bridge to close dnsproxy's DNS leak, with suite checks
  22 and 23.
- **2.0.2** — manual release validated by tag, computed body, ZIP compared with
  the versioned tree and 2.0.1 debt closed (except deleting `v2.0.0`, which
  requires repository permissions).
- **2.0.1** — the 2.0.0 ZIP came out incomplete (50 of 62 files) because the
  workflow copied folders from a manual list. It now uses `git archive`.
- **2.0.0** — first release with failsafe, `AI_MODE` and Docker profile.
