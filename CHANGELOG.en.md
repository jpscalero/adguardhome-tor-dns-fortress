# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Release 3.0.0 — DNS Fortress + Local Fortress XDR v4.5.2 + Snort 76 Rules + Full Overhaul

- **Integrated Local Fortress XDR (`fortress-xdr/`, v4.5.2):** complete source code with no heavy binaries/models in Git: loopback API `127.0.0.1:18443` with 256-bit Bearer token, 4 ONNX engines (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) with fail-closed SHA-256 verification (`xdr_integrity.py`), 400 Sigma rules, lazy YARA (120 s TTL), **native `wevtapi.dll` Sysmon reader** with zero PowerShell subprocesses (`xdr_sysmon.py`), working `<NetworkConnect onmatch="exclude">` in `sysmon-fortress.xml`, **streaming JA4 sensor** (`tshark`), **DNS Bypass detector** (Sysmon 3 vs 22 + `Dnscache` + 60 s deduplication), HVCI-compatible **RWX Memscan**, anti-FP **Temporal Graph**, strict registry persistence filter, and **on-demand 8B LLM** (`Foundation-Sec-8B` + Devil's Advocate) with `_start_lock`, orphan `llama-server.exe` cleanup, and **0 MiB idle VRAM**.
- **Expanded AI DNS Sentinel (`scripts/ai_dns_*.js`):** new modules `ai_dns_features.js` (18 signals: DGA, phishing/homoglyphs, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (honored allowlist), `ai_dns_llm.js`, and `ai-fortress-triage.ps1`, bridged to Fortress XDR `:18443` with strict redaction outside `AI_MODE=full`.
- **Snort IDS expanded from 56 to 76 rules (`config/local.rules`, `extras/snort/local.rules`, and `threshold.append`):** 20 new rules (`SID 1000114`–`1000133`) validated with `snort.exe -T` covering TCP/UDP `443` and SNI DoH leaks, oversized UDP DNS queries (tunneling), TCP DNS bursts, `.onion` leaks, modern C2 ports (Cobalt Strike/Sliver/IRC), lateral movement (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), and NTP bursts.
- **ACL hardening and network stability:** `Grant-Acl` (`scripts/repair-system.ps1`) and `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) automatically purge residual explicit ACEs from local accounts (`S-1-5-21-...`); Phase 4l improvements, escalating Watchdog v3.1, and reactive rotation in `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, documentation, and Roadmap:** workflows upgraded to SHA-pinned Node 24 actions + **CodeQL v4 (JavaScript + Python)**, **174 automated tests** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), full 12-language overhaul of `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES`, and GitHub Wiki, plus **28 RFC Issues (`#6`–`#33`)**, **5 Milestones**, and `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Release 2.3.0 — integral audit 3–4k

- **Executive summary**: consolidates integral audit phases 3, 4 and 4b–4k (more than 12 commits, from `1dba99e` to `87e2f21`) on top of the 2.2.10 baseline, with fail-closed privacy, scope-based Snort ACL, global locks without `Users`, IPv6 DoH in nftables and docs in 12 languages.
- **Blocking findings fixed (F-01..F-31, by category)**: security and privacy (fail-closed by default, HTTP 2xx check, header sanitization, SOCKS isolation); concurrency and locks (`Global\FortressStateLock`, watchdog, analyzer and failsafe); permissions and deployment (verified strict ACL, `$LASTEXITCODE` checks, `verify_snort.ps1` and `uninstall_fortress.ps1` deployed); Snort (threshold, mutex, rules and false positives); and quality (CI, PSSA, anti-stub i18n and validators).
- **Behavior changes**: failsafe is fail-closed by default and emergency requires `FAILSAFE_ALLOW_FAILOPEN=1`; `C:\Snort` ACL is applied by scope with RX on scripts; global mutexes remove `Users`; `nftables-fortress.sh` blocks IPv6 DoH on 443 TCP/UDP; `install_fortress.ps1` and `setup-snort.ps1` deploy `verify_snort.ps1` and `uninstall_fortress.ps1`; PSScriptAnalyzer has 0 blocking rules.
- **New files**: `config/public_suffix_list.dat` (real PSL for the sentinel) and `verify_snort.ps1` deployed to `C:\AdGuardHome` and `C:\Snort`.
- **Deferred after release**: F-25 (Docker digests), F-26 (inherent risks), F-36 (host cleanup) and 4k-mini-3 (4 minor observations).

## [2.2.10] - 2026-12-18

### Phases 4–4j — integral audit, deployable Snort watcher and docs (2026-12-20)

- **Phase 4 (`1dba99e`)**: forensic correction of the defects from audit `e8a597b`: per-profile failsafe, strict ACL in `repair-system.ps1` and `protect-fortress.ps1`, IPv6 in failsafe, Snort `event_filter` and 7 base rules documented in 12 languages.
- **Phase 4b (`4075f12`)**: focused correction: dedicated `Global\FortressAnalyzer` lock separate from the watchdog, mandatory `fortress-health.ps1` and locks in `setup-snort.ps1`, and scope-based Snort ACL plan.
- **Phase 4c (`2cb25ea`)**: `protect-fortress.ps1` builds `icacls` arguments with separate grants and propagates the exit code; `setup-snort.ps1` avoids the `revert_snort.ps1` self-copy.
- **Phase 4d (`bfaf825`)**: `watchdog.ps1` self-copy through `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` propagates the `protect-fortress.ps1` exit code.
- **Phase 4e (`4302a87`)**: `harden-env-acl.ps1` grants no Modify to the owner, removes its ACE and checks `$LASTEXITCODE`; `install_fortress.ps1` propagates the exit code.
- **Phase 4f (`e445c48`)**: `test_fortress.ps1` separates failures and warnings, and its exit depends only on `$failCount`; `install_fortress.ps1` checks its exit and ends with explicit `exit 0`.
- **Phase 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` allows RX and rejects only write permissions for non-privileged SIDs.
- **Phase 4h (`73c30ac`)**: `harden-env-acl.ps1` removes ACEs by privileged SID and is elevation-agnostic; `setup-snort.ps1` restarts `Snort_Notify_Watcher` after deploying the updated script.
- **Phase 4i (`7a3744f`)**: `snort-notify.ps1` does not apply `icacls` on `state` or the queue as LOCAL SERVICE; writes the startup log before initializing the queue and catches the failure with `WARN`.
- **Phase 4j (this branch)**: P0/P1/P2 fixes (F-02..F-15, F-17, F-18): `alert.ids` ACL after rotation, `fortress-health.ps1` in the ACL with RX, atomic queue with Modify, CI with `npm test`, PSSA without blocking rules, lock in `rotate-upstream.ps1`, watcher started after ACL with Ready/Running and 5 min trigger, Snort task monitoring, `$LASTEXITCODE` in ACL and integrity, `InnerException` without secrets, balanced `suppressedBySid`, `decoy_dns.js` ignoring `ENOTFOUND`/`ENODATA`, Snort task uninstall and cryptographic RNG; documentation in 12 languages and 109 tests. Deferred to 4k: F-16, F-19, F-20, F-23..F-28 and full exponential backoff.
- **Phase 4l (this branch)**: v2.3.1 fixes (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 and D-01/D-02): `decoy_dns` without import side effects, closed `-RefreshNetwork` with `snort.exe -T`, IPv6 with states and effective `::1`, mutex with ownership, ACL backups and fail-closed DPAPI secrets, selective AdGuard Home manifest with backup and rollback, atomic nftables with `nft --check`, Windows CI and 124 tests. Deferred to v2.3.2: A-08, B-02, A-25, A-26 and refactors.
- **Phase 4k (this branch)**: F-29/F-30/F-31 (deploy of `verify_snort.ps1` and `uninstall_fortress.ps1`, `2147946720` false positive only with watcher Running), F-16 (IPv6 DoH in nftables), F-32 (PSSA without `Invoke-Expression` exclusion), F-34 (warnings when writing state), F-10 (180/360/720 s exponential backoff), F-19 (behavior tests), F-33/F-35/F-20 (docs 12 languages, 56 rules, 29/29, 109 tests). Deferred: F-25, F-26, F-28 and F-36.


### Phase 3 — forensic remediation and validation (2026-12-19)

- **Failsafe and ACL**: rules verified per profile and configuration, IPv4/IPv6 DNS with success, partial and failure states, alerts outside the lock, real resolution after starting AdGuard, CRLF `.env` parsing and strict verified ACLs in `repair-system.ps1` for `config`, `data` and `logs`.
- **AI DNS Guard, Snort and concurrency**: quarantine saved after `set_rules` with rollback and atomic writes, RFC validation and real PSL, redacted logs, Snort installation in both layouts with explicit failure without the service, mandatory SHA-256 sidecar, `Snort_NetRefresh` every 15 minutes, mutex with explicit DACL and GoodbyeDPI cooldown.
- **Technical debt and tests**: fixed curl quoting, lower-noise Decoy DNS (90–240 s default), dynamic Snort network variables, and 59 Node tests with AI Guard, failsafe, mutex, ACL and Snort layout simulations in `tests/fixtures`.

### Integral audit 2026-12-19 (work branch, unpublished)

- **Failsafe and concurrency**: fail-closed by default with explicit emergency opt-in (`FAILSAFE_ALLOW_FAILOPEN=0`), alert after the state change, IPv6 `::1` reset, shared `Global\FortressStateLock` and global mutexes in failsafe, watchdog and watchdog-guard.
- **Alerts and state**: HTTP 2xx validation, asynchronous stdout and stderr reads, per-send SOCKS isolation, header and curl sanitization, and atomic `alert-state.json` writes under a mutex.
- **AI DNS Guard and Decoy DNS**: domain redaction in logs and aggregate mode, name validation, atomic quarantine after `set_rules`, `gemini-3.8-flash` fallback, correct timestamp ordering, random subdomains in Decoy DNS and a shared resolver.
- **Snort and permissions**: `threshold.conf` deployed, `snort.exe` SHA-256, installer catch-22 removed, mutex-protected rotation, non-destructive PATH rollback, HTTP verification over loopback without clearnet traffic, DoQ rule 1000113, leak rules without `$GATEWAY_IP` and restricted ACL for `data`, `logs` and `config`.
- **Documentation**: ROADMAP updated to the 2.2.10 baseline, audit annex in `AUDITORIA.en.md` and known limitations (HTTP/3, ECH, full PSL, static network variables). No version bump and no remote publication.

### Fixed (close-out audit)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` wrote an empty `Password:` because line 164 still used `$Password` (removed when moving to `-InputFile`). It now uses `$panelSecret`, clears the variable from memory right after writing the file and checks `$LASTEXITCODE` after `icacls` (if the ACL fails, it removes the file and aborts before writing the password).
- **`scripts/snort-notify.ps1`**: the nonexistent SID `S-1-5-32-519` was replaced by `S-1-5-32-544:F` (Administrators) in the `.curlcfg` temporary file ACL. The file is created empty, locked down with `icacls` and only then receives the URL/token if `$LASTEXITCODE` is 0; otherwise it is removed and `acl-failed` is returned. `Save-NotifyEnv` also verifies the ACL before writing `notify.env`.
- **`scripts/instalar-todo.ps1` and `scripts/preparar-config-inicial.ps1`**: every `icacls` call on ephemeral files or `.env` checks `$LASTEXITCODE` before writing secrets.
- **`tools/check-ps-syntax.ps1` and `tools/check-ps-param-collisions.ps1`**: exclude `.git`, `node_modules` and `dist`, so `npm run lint:ps` exits 0 when dependencies are installed. CI applies the same filter to parsing, BOM and PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: new `-Pause` switch and automatic final pause in interactive runs (outside `COMPROBAR.cmd`/npm) to read the 28/28 summary before the elevated window closes.
- **Anti-stub `tools/check-i18n.py`**: forbids summary markers, requires `##` heading parity (≥80 %), real length and paragraph ratios versus Spanish, and checks that `README`, `AUDITORIA`, `CHANGELOG` and `RELEASE-NOTES` announce the current version in all 12 languages.
- **Full translations**: replaced the 36 `de`/`el`/`sv` summaries with complete translations of the 12 families and updated the `fr`/`zh`/`ru`/`pt`/`pl`/`it`/`ar` variants frozen at 2.2.3; `README.en.md` recommends `INSTALAR-TODO.cmd`; `AUDITORIA*.md` updated to v2.2.10.
- **Wiki**: complete 12-language coverage of all technical pages (no 22-line summary landing pages), with selector bar, Mermaid and internal links validated.
- **Parity and operations**: `.gitattributes` pins `*.ps1`, `*.cmd` and `*.rules` to CRLF and SHA-256 hashes in `C:\Snort` match the repo 100 %; `VER_SNORT.exe` (unsigned WinForms viewer from `jpscalero/snort-fortress` v1.1.0) was removed from `C:\Snort` after backup and is documented; manifest regenerated with live `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (valid Adguard Software Limited signature) and the difference from the installer v1.0.0 pin is documented.

## [2.2.9] - 2026-12-18

### Fixed (security and privacy)

- **Fail-closed `scripts/snort-notify.ps1`**: with `ViaTor` enabled it no longer silently falls back to `https-direct` (real IP leak to `ntfy`). Direct delivery requires explicit `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`; when Tor fails a `[WARN]` records the code and pending events, with limited retry (`--max-time 8`), random SOCKS credential (`IsolateSOCKSAuth`) and 60 s cooldown. `config/.env.example` documents `SNORT_NTFY_STRICT_TOR=1`.
- **Cryptographically verified installer (`scripts/descargar-componentes.ps1`)**: pinned versions and SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundle 16.0.4, GoodbyeDPI 0.2.2) plus Authenticode signer validation on `AdGuardHome.exe` (`Adguard Software Limited`) before extraction or deployment; any mismatch aborts with exit code 1.
- **No secrets on the command line**: `instalar-todo.ps1`, `asistente-adguard.ps1` and `preparar-config-inicial.ps1` receive the password through an ephemeral file with `SYSTEM`/`Administrators` ACL destroyed in `finally`; `PANEL-CREDENCIALES.txt` and `.env` are created with restricted ACL. `-SkipEnvAcl` is removed.
- **Stability (`scripts/failsafe-dns.ps1`)**: real UDP DNS probe with `TimeoutMs=6500` (above `upstream_timeout`), several rounds with `ProbeAttempts`/`ProbeDelaySeconds`, and an extra service/SOCKS 9050 check before opening anti-leak rules.
- **Unified Snort**: rules `1000103` (`dsize:>512`) and `1000110`–`1000112` (`pcre` bounded to a real extension); `snort-logrotate.ps1` prunes NSSM logs (keeps 10) and rotates `snort-notify.log`; `Global\FortressSnortService` mutex between `watchdog.ps1` and `snort-health.ps1`; `setup-snort.ps1` registers `Snort_Health` and Npcap `AdminOnly=1`; `extras/snort/*` are wrappers over `scripts/`; `verify_snort.ps1` and `snort-manager.ps1` aligned with `jpscalero/snort-fortress` v1.1.0.
- **CI and PSSA**: universal UTF-8 BOM, `PSAvoidUsingPlainTextForPassword`/`PSAvoidAssignmentToAutomaticVariable`/`PSPossibleIncorrectComparisonWithNull`/`PSReviewUnusedParameter` at 0, `tools/check-version.py`, `tools/check-links.py` and `tools/check-i18n.py` wired in.
- **Documentation**: fixed links (`ROADMAP`, `LIMITS`), coherent 2.2.9 version and**12-language** coverage across the 21 doc families and the Wiki.

## [2.2.8] - 2026-12-18

### Fixed

- **`scripts/test_fortress.ps1` produced false failures when run without Administrator (commit `e3487c3`)**: when run from a non-elevated PowerShell console, the protected ACL of `C:\AdGuardHome` made reads and queries fail with "Access denied" and the suite reported 21/28 even though the machine was healthy (WARN in check 14 "failsafe task" with no tasks found; ERROR in check 16 while checking `AdGuardHome.exe`; ERROR in check 20 in `Get-Acl`/recovery; FAILED in check 21 with "hashes altered"; FAILED in check 23 with "bridge stopped"). The script now checks whether it runs as Administrator (`WindowsPrincipal.IsInRole`) and, if not, relaunches itself in an elevated UAC window (`Start-Process -Verb RunAs`, `-NoExit` to keep the output) and exits with code 1; if elevation is cancelled, it explains how to run it (`COMPROBAR.cmd` or PowerShell as Administrator). Check 16 uses `$env:FORTRESS_DIR` (default `C:\AdGuardHome`) and `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue` so it does not abort on permissions. No changes to the other checks or to `COMPROBAR.cmd`.

### Verified

- **Real machine (2026-12-18)**: with the elevated script, `test_fortress.ps1`**28/28**and `integrity-check.ps1 -Verify`**49 files unchanged**; `integrity-check.ps1 -Create` regenerated `fortress.manifest.json` and `config\baseline` after deploying `C:\AdGuardHome\test_fortress.ps1`. CI and CodeQL green on `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Added

- **23 new local rules (`SID 1000090`–`1000112`, rev 1)**: SSH (`1000090`) and RDP (`1000091`) brute force, common-port scan (`1000092`), SYN sweep (`1000093`) and ICMP flood (`1000094`) against the protected machine; remote access from outside the LAN (`1000095`); Internet egress over Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP/UPnP (`1000100`) and VNC (`1000104`); outbound (`1000101`) and inbound (`1000102`) backdoor/C2 ports; large ICMP exfiltration (`1000103`); user agents `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) and `Go-http-client` (`1000109`); `.exe` (`1000110`), `.ps1` (`1000111`) and `.bat` (`1000112`) downloads over HTTP. Total:**55 rules** in `config/local.rules` and `extras/snort/local.rules`.
- **Snort IDS manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: console program with 12 options (status, alerts, rules and SID search, config, verification, service, rotation, ntfy notifications, integrity, full report, tasks and detailed help) plus direct mode `-Opcion N` with `-Lineas`, `-Sid` and `-VerifyArgs`.
- **Noise filters for the new rules**: `extras/snort/threshold.append` and `C:\Snort\etc\threshold.conf` limit each new SID per source (60 s for `1000090`–`1000095`, 120 s for `1000096`–`1000112`).
- **Local multicast in `HOME_NET`**: `config/snort.conf.template` uses `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` so LAN SSDP/UPnP does not match `!$HOME_NET` and does not trigger rule `1000100`.

### Fixed

- **SSDP/UPnP false positive**: rule `1000100` flagged local traffic to `239.255.255.250:1900`; including `224.0.0.0/4` in `HOME_NET` stops alerts on legitimate multicast.

### Verified

- **Snort 2.9.20 in production (2026-12-18)**: `snort -T` OK with**55 rules**; `SnortIDS` `Running`; live triggers verified for `1000090` (SSH brute force on Loopback), `1000101` (port 4444), `1000105` (curl user agent) and `1000110` (`.exe` download); local SSDP no longer produces `1000100` alerts; `verify_snort.ps1`**28/28 OK**; manager tested in direct mode (options 1–4, 10–12) and through the interactive menu.

## [2.2.6] - 2026-12-18

### Fixed

- **Snort verification aligned with rev 3 rules (`verify_snort.ps1`)**: the HTTP test now sends a request with `Host: wpad` to trigger SID `1000071` (`content:"wpad"; http_header`), checks SID `1000072` (`/wpad.dat` in `http_uri`), and moves the RDP test (`1000040`) to Loopback against `$LOCAL_IP:3389`, the real destination of the rule. Before, RDP was tested against the gateway and WPAD with `Host: facebook.com`, so both checks showed WARN even though the rules worked.
- **Unified local rules (`config/local.rules`, `extras/snort/local.rules`)**: both copies now hold the same 32 rev 3 rules in ASCII and use `$GATEWAY_IP` in the DNS leak rules (`1000050`/`1000051`) instead of a fixed IP; `scripts/setup-snort.ps1` and `scripts/instalar-snort-opcional.ps1` install the same set.

### Verified

- **Snort 2.9.20 in production (2026-12-18)**: `SnortIDS` service (`Automatic`, `Running`), `snort.exe` active, `alert.ids` growing, `Snort_Health`, `Snort_LogRotate` and `Snort_Notify_Watcher` tasks correct, `integrity-check.ps1 -Verify` OK (49 files) and `verify_snort.ps1`**28/28 OK**. The inherited permissions of `C:\Snort\snort-notify.ps1` were restored (it only allowed `SERVICIO LOCAL` and blocked the manual push test).

## [2.2.5] - 2026-12-18

### Fixed

- **Failsafe DNS with a real resolution probe (`scripts/failsafe-dns.ps1`)**: besides checking that AdGuard Home opens port 53 (TCP), it sends a real DNS query (UDP 53 to `127.0.0.1`) for known names. If AdGuard answers but does not resolve (DoH/Tor bridge down), it switches to**emergency mode** (public DNS `1.1.1.1`/`1.0.0.1` and anti-leak rules disabled) so the computer keeps Internet access; when resolution returns, it restores fortress mode only (`127.0.0.1` + rules). Before, a Tor outage with AdGuard alive left DNS unanswered and the computer offline without triggering emergency mode.
- **Tor restart on failed exit (`scripts/watchdog.ps1`)**: if the end-to-end audit finds the Tor exit failing in 2 consecutive audits (even if SOCKS5 port 9050 stays open), it restarts the `tor` service with a 5-minute cooldown between restarts. Before, it only restarted when port 9050 was closed.

### Verified

- **Real machine (2026-12-18)**: the `scripts/test_fortress.ps1` suite passes**28/28**. The deployed scripts still on older versions (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) were updated, the SHA-256 manifest was regenerated with `integrity-check.ps1 -Create` (49 files), and `data\adguard-home.sha256` was updated to the signed AdGuard Home v1.0.2 binary. DNS, HTTPS, Tor, DoH bridge and watchdog were checked and work.

## [2.2.4] - 2026-12-14

### Added

- **One-step install (`INSTALAR-TODO.cmd`)**: for beginners. Downloads AdGuard
  Home, Tor and GoodbyeDPI from their official pages, completes the AdGuard Home
  wizard through its API (no browser), applies the fortress, installs the
  services and checks the result. Snort is optional and asked at the end.
- **`scripts/descargar-componentes.ps1`**: downloads and unpacks AdGuard Home,
  the Tor Expert Bundle and GoodbyeDPI. Idempotent; supports `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: creates the panel user and password with
  `/control/install/configure` and saves the credentials to
  `C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: runs the 8 steps and writes
  `instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**and**`extras\snort\`**: integrate
  Snort only when it is already installed. If it is missing, they show the guide
  and do not fail.
- **`LEEME-PRIMERO.txt`**: 4-step summary inside the package.

### Changed

- The pending translations of `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
  `docs/THREAT-MODEL` and `docs/LINUX` into 10 languages are now in the
  repository.

### Security

- The panel password **is no longer written to the install logs**
  (`instalar-todo.log`). It only stays in `PANEL-CREDENCIALES.txt` and
  `config\.env`.

## [2.2.3] - 2026-12-14

### Added

- **Native Snort 2.9.x Win64 IDS integration on Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Passive IDS capture on the physical LAN adapter via Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coexisting with `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`), and `tor` (`127.0.0.1:9050`).
  - 27 local rules (`SID 1000001`–`1000081`) covering monitored domains, LAN ICMP pings, Nmap scans (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`), RDP (`:3389`), outbound DNS/DoT leaks outside AdGuard/Tor, local discovery protocols (mDNS/LLMNR/NBT-NS), and WPAD attacks.
  - Persistent `SnortIDS` Windows service via NSSM, self-healing monitoring in `scripts/watchdog.ps1`, automated log rotation (`snort-logrotate.ps1`), 1-click verification (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`), and clean rollback (`revert_snort.ps1`).
  - DPAPI-protected (`LocalMachine`) high-entropy `ntfy` push watcher routed over Tor SOCKS5 (`snort-notify.ps1`) with per-SID rate-limiting, burst grouping, and IPv4/IPv6 endpoint sanitization.

## [2.2.2] - 2026-12-02

### Added

- **SHA-256-verified AdGuard Home `v1.0.0` bootstrap (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: automatically installs or upgrades `AdGuardHome.exe` to `v1.0.0` after verifying the official release SHA-256 checksum, keeping `AdGuardHome.yaml`, `.env`, and `data/` intact with `--check-config` validation and rollback.

### Changed

- **Docker stack updated to AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: bumps pinned `adguard/adguardhome:v0.107.80` to `adguard/adguardhome:v1.0.0` and `fortress-tor:2.2.2`.

### Fixed

- **False `WARNING` on Failsafe scheduled task check 14 (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: adds `-AtStartup` and a 3650-day `-RepetitionDuration` to `AdGuardHome_Fortress_Failsafe`, triggers its initial run during installation, and explicitly handles `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) in check 14 while reporting hex exit codes on real failures.

## [2.2.1] - 2026-12-01

### Fixed

- **Firewall compatibility for `privacy` / Unbound profile (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: prevents global outbound port 53 rules from blocking `unbound.exe` in recursive mode, toggling profile-aware rules (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` and Linux `--unbound-uid`).
- **Brave browser policies (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: enforces `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` and `WebRtcIPHandlingPolicy` under `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`.
- **AdGuard Home & Unbound template hardening (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: disables `hostsfile_enabled` and `handle_ddr`, trims `statistics.interval` to `24h`, and adds DNS rebinding protection (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` and `harden-short-bufsize: yes` to Unbound.
- **Tor defaults alignment (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min aligned with `IsolateSOCKSAuth`), removing the ignored `CircuitBuildTimeout 10` override.
- **AI Sentinel HMAC-only cache & TTL quarantine (`scripts/ai_dns_guard.js`)**: stores salted HMAC digests with 24 h expiry in `data/checked_domains.json` (auto-migrating legacy plaintext arrays) and enforces bounded expiring blocks (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **External filter list auditor (`scripts/audit-filter-lists.ps1`)**: inspects cached third-party lists under `data/filters` for unexpected `$dnsrewrite` injections or `@@` allowlist overrides.
- **CSPRNG decoy jitter (`scripts/decoy_dns.js`)**: replaces `Math.random()` with `crypto.randomInt` triangular-distributed timing.
- **PATH-hijack-proof launchers (`launchers/*.cmd`, `launchers/*.vbs`)**: drops bare `node` / `node.exe` PATH lookup in favor of trusted absolute install paths (fail-closed).
- **Hardened Docker stack (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: adds `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, pinned `adguard/adguardhome:v0.107.80`, and `fortress-tor:2.2.1`.
- **Doc honesty, EOL & GitHub Wiki sync (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: deterministic LF/CRLF `.gitattributes`, pure-Spanish `SECURITY.md`, explicit documentation of `privacy` ISP exposure (`53/UDP`) and `Quad9 + Cloudflare` upstreams (`DOH_UPSTREAMS`), plus Wiki sync removing unsafe `ServiceDll` edits.

### Changed

- **New unified Roadmap through `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: removes the obsolete `docs/ROADMAP*.md` and `docs/ROADMAP-3.0.0*.md` files and plans every security tier with verifiable exit criteria (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Added

- **Hardened DoH/Tor bridge privacy (`scripts/doh-tor-bridge.js`)**: removed the
  unique `User-Agent` fingerprint, added RFC 8467 EDNS0 Padding in 128-byte
  blocks (`--padding-block`) to obscure query lengths inside TLS/HTTP2, and added
  periodic RFC 1929 SOCKS5 credential rotation (`IsolateSOCKSAuth`,
  `--circuit-rotation-ms`, default 10 min).
- **Mandatory authentication on Tor `ControlPort 9051` (`config/torrc.template`,
  `scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
  `scripts/watchdog.ps1`)**: `CookieAuthentication 1` enabled by default plus
  shared `Get-FortressTorAuthCommand` helper (password or hex cookie) and
  idempotent migration via `-EnsureControl`.
- **Anti-bypass blocking for DoQ and public DoH IPs (`scripts/install_fortress.ps1`,
  `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
  `scripts/linux/nftables-fortress.sh`)**: blocks outbound DNS-over-QUIC
  (`853/UDP`) and direct TCP/UDP `443` traffic to known public DoH resolver IPs
  across both Windows Firewall and `nftables`.
- **DPAPI encryption for `config/.env` secrets (`scripts/protect-env-secrets.ps1`,
  `scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`)**: protects
  `ADGUARD_PASSWORD`, `GEMINI_API_KEY`, alert tokens and `TOR_CONTROL_PASSWORD`
  at rest using `DPAPI:<base64>` (`LocalMachine`), transparently unwrapped by
  PowerShell and Node.js.
- **Tor-routed Gemini calls in AI Sentinel (`scripts/ai_dns_guard.js`)**:
  `AI_USE_TOR=1` enabled by default tunnels `generativelanguage.googleapis.com:443`
  through Tor SOCKS5 (`127.0.0.1:9050`) fail-closed (zero clearnet fallback).
- **Authenticode signature verification (`scripts/integrity-check.ps1`)**: the
  SHA-256 integrity manifest now covers `AdGuardHome.exe`, `node.exe`,
  `unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` and `tor.exe` along with
  Authenticode status and signer thumbprints.
- **GitHub supply-chain security (`.github/workflows/*.yml`,
  `tools/check-mermaid.js`)**: pinned every GitHub Action to immutable commit
  SHAs, added SLSA build provenance attestations to releases
  (`actions/attest-build-provenance`), enabled **CodeQL** JavaScript scanning,
  and added automated Mermaid syntax validation in CI.
- **28-check suite (`scripts/test_fortress.ps1`)**: adds check 28 verifying
  `ControlPort` authentication and `DOQ_853` / `DOH_IPs` anti-bypass rules.

## [2.1.0] - 2026-12-01

### Added

- **Assisted Tor bridges (`scripts/tor-bridges.ps1`)**: detects Tor blocking by
  reading `status/bootstrap-phase` over `ControlPort 9051` (idempotent
  migration with `-EnsureControl`) or persistent exit failures
  (`firstFailureAt`), and applies `snowflake` or `obfs4` after running
  `tor.exe --verify-config`, saving a `.bak-bridges-*` backup and supporting
  `-Undo`. Adds `-TorrcPath` for temporary-copy testing and strict `obfs4` line
  validation (`cert=`).
- **Verified upstream rotation (`scripts/rotate-upstream.ps1`)**: probes
  resolution and DNSSEC (`AD` bit) before switching among loopback candidates
  (`5336`, `5350`, `5335` or `UPSTREAM_CANDIDATES` in `.env`; restricted to
  `5335` under `privacy`). Opt-in (`UPSTREAM_ROTATION=1`), daily scheduled task
  `AdGuardHome_Fortress_UpstreamRotate` (04:00, SYSTEM), pre-write YAML
  invariants, `--check-config` and automatic rollback if the post-switch port 53
  probe fails.
- **Opt-in external alerts (`scripts/fortress-alerts.ps1`,
  `scripts/fortress-health.ps1`)**: notifications via `ntfy` (`https://` or
  `http://127.0.0.1`/`localhost` only) and Telegram (TLS 1.2+ enforced on
  PowerShell 5.1) when the pipeline fails or failsafe enters emergency mode.
  Sends only host, level, code, fixed message and UTC timestamp (never queries),
  rate-limited by `ALERT_MIN_INTERVAL`.
- **Linux anti-leak rules (`scripts/linux/nftables-fortress.sh`)**: isolated
  `inet fortress` table using Tor's numeric UID (`id -u` or `--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove`, `--status`
  and persistence guidance without editing `/etc/nftables.conf` automatically.
- **Suite expanded to 27 checks (`scripts/test_fortress.ps1`)**: adds checks
  24–27 (`privacy` with no third parties, opt-in alerts without query data, Tor
  direct or bridged exit, and drift-free upstream rotation).
- **Preventive CI checks (`tools/check-ps-param-collisions.ps1` and
  `.github/workflows/main.yml`)**: AST detection of variable/switch parameter
  collisions, `bash -n`/`shellcheck` on Linux shell scripts, version consistency
  (`package.json` / `CHANGELOG.md` / `README*.md`) and deployment script coverage
  in `$scriptsToCopy`.

### Fixed

- **`scripts/tor-bridges.ps1`**: fixed local `$check` collision with `[switch]$Check`
  (`$configCheck`), missing path validation in `-Undo`/`-Apply`, real service
  state checks in `-Restart` and non-aborting warning in `-Apply ... -DryRun`
  when the transport binary is absent.
- **`scripts/rotate-upstream.ps1`**: rewrote `Set-DnsListKey` in a single pass
  (fixes `dns:`/`upstream_dns:` duplication), compact `-DryRun` diff (max 40
  lines), renamed `$profile` -> `$dnsProfile` and persisted diagnostic rollback
  state (`verified=false`).
- **`scripts/watchdog.ps1`, `scripts/install_fortress.ps1`,
  `scripts/uninstall_fortress.ps1`**: cooldown for `TOR_PORT_DOWN` event
  logging, idempotent migration of the 7 opt-in keys in `config/.env` preserving
  ACL and existing values, and removal of `AdGuardHome_Fortress_UpstreamRotate`
  plus 2.1.0 state files on uninstall.

### Migration and verification

- **Upgrading from 2.0.x**: re-run `scripts/install_fortress.ps1` as
  Administrator (or copy the new scripts, register
  `AdGuardHome_Fortress_UpstreamRotate` and regenerate the manifest with
  `integrity-check.ps1 -Create`); missing opt-in keys are appended to
  `config/.env` without altering existing credentials.
- **Tests run**: 27-check suite, temporary-copy rotation (marked and markerless
  YAML + invalid candidate `127.0.0.1:59999` rejection), local HTTP listener for
  `ntfy` + local Telegram mock (verifying `ALERTS_ENABLED=0`, plain external
  HTTP rejection and `ALERT_MIN_INTERVAL`), `tor-bridges.ps1` (`-VerifyConfig`,
  `-EnsureControl`, `-Apply`, `-Undo -DryRun`), `bash -n`, `node --test tests/`,
  `validate_fortress_config.py` and `markdownlint-cli2`.
- **Known limits**: live delivery to external Telegram servers was not tested
  (validated against a local HTTP mock); live `privacy` profile was not tested
  because Unbound is not installed on the local host.

## [2.0.7] - 2026-12-01

### Fixed

- **HTTP/2 bridge multiplexing and stability (`scripts/doh-tor-bridge.js`)**: reuses active `ClientHttp2Session` sessions per resolver with concurrent handshake joining (`connectingPromise`), neutralises late background rejections after `withCallerTimeout` to avoid `unhandledRejection` crashes, normalises the DNS Transaction ID in cached DoH responses (RFC 8484), supports TCP pipelining without closing the socket on an individual `SERVFAIL` and writes `doh-bridge-status.json` with a safe fallback against Windows file locks.
- **Network, model and panel protection (`scripts/ai_dns_guard.js`)**: loads `.env` before deriving `AGH_PORT` (`3000` by default), uses the `x-goog-api-key` header, always applies `heuristicVerdict` on network errors or timeouts to Gemini (closing the `SAFE` bypass), switches automatically to the alternate model (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) if the API returns `HTTP 404`, pauses scanning for 31 minutes on `HTTP 401/403/429` and deduplicates `querylog` timestamps to avoid C2 false positives.
- **Anti-cascade and loop protection (`scripts/decoy_dns.js`)**: limits the internal resolver to `tries: 1`, keeps the loop active with a 5-minute circuit breaker when AdGuard/Tor are slow, fixes the deployed `BASE_DIR` and protects the atomic write of `decoy-status.json` on Windows.
- **`.cmd` and `.vbs` launchers (`launchers/*`)**: fixes `FORTRESS_DIR` overwrite in repository mode, normalises CRLF line endings and unifies VBScript delegation to `.cmd` with portable `node\node.exe` under `SYSTEM`.
- **Self-healing without cache flushes or false positives (`scripts/watchdog.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1`, `scripts/failsafe-dns.ps1`)**: removes the unconditional `Clear-DnsClientCache` every 60/120 s when there were no repairs, probes `5350` with `.onion` while bridge `5336` is active (avoiding false degradations and preserving `5336` unless `-AllowUpstreamFallback`), extends Tor timeouts to 12 s with exit verification on `443` if a node rejects `80`, and waits for `AdGuardHome` to stop before writing `AdGuardHome.yaml`.
- **ACL, guardian and installer consistency (`protect-fortress.ps1`, `watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`, `repair-system.ps1`, `uninstall_fortress.ps1`)**: updates the manifest when it already exists even with `-SkipProtection` (avoiding guardian rollbacks), keeps S4U read access on `data`/`logs`, creates direct `443` blocking rules for `AdGuardHome.exe`, removes duplicate inherited tasks and starts `unbound` only in the `privacy` profile.
- **Diagnostics without false positives (`scripts/fortress-doctor.ps1`, `scripts/fortress-health.ps1`)**: `Get-FortressProcessList` always returns an array (in PowerShell 5.1 a single process was unwrapped and `.Count` was `$null`), and the doctor only analyses the last 15 minutes of log (and since the current bridge start) instead of errors from previous days.
- **Deployment that reloads new code (`install_fortress.ps1`, `protect-fortress.ps1`)**: stops the previous bridge before relaunching the task (`-MultipleInstances IgnoreNew` ignored startup), recycles watchdog, sentinel and decoy, and repairs root items with an empty ACL.
- **Default Gemini model**: `gemini-3.5-flash-lite` (with automatic fallback to `gemini-2.5-flash-lite` on `HTTP 404`).
- **Docker profile and YAML generators (`docker/*`, `tools/*.js`)**: adds a `healthcheck` to the `doh-bridge` sidecar before starting `adguardhome`, fixes top-level YAML section splitting in `tools/generate_config.js` and `tools/build_master_fortress.js` (no duplicate keys) and prevents `tools/apply_*.js` and `tools/update_adguard_settings.js` from injecting bootstraps or public upstreams outside Tor.

## [2.0.6] - 2026-11-30

### Added

- **Bilingual documentation**: an English mirror of the whole documentation
  (`README.en.md`, `SECURITY.en.md`, `CONTRIBUTING.en.md`, `AUDITORIA.en.md`,
  `PROMPT-ANTIGRAVITY.en.md`, `CHANGELOG.en.md`, `docker/README.en.md` and the
  `docs/*.en.md` files), with a language selector at the top of every document.
  Spanish remains the primary language; no file was removed or renamed.

### Removed

- **Private email channel**: `scripts/alert-email.ps1`, the SMTP configuration
  and the `.eml` generation are withdrawn. Email is a separate matter from the DNS
  server; the analyzer leaves its alerts in `data/analyzer-events.jsonl` and in
  `analyzer.log`.

### Changed

- **Analyzer (`scripts/fortress-analyzer.ps1`)**: the `-NoEmail` parameter and
  every dependency on the email channel are removed. Repairs, state and events do
  not change.
- **Package version**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Added

- **Real-time analyzer (`scripts/fortress-analyzer.ps1`)**: a cycle every minute
  with JSON state, JSONL events and a rotated log. It checks services, UDP/TCP
  DNS, Tor SOCKS/DNSPort, adapters, anti-leak rules, heartbeat, CPU, RAM, disk,
  IPv6 and AdGuard's direct connections. It repairs services, DNS, firewall and
  upstream; it restarts AdGuard after two failures with a cooldown.
- **Private email (`scripts/alert-email.ps1`)**: SMTP with TLS and a DPAPI
  password, a local `.eml` message with a private ACL and configuration outside
  Git in `config/alert-email.json`. Without SMTP/recipient no account is invented:
  the channel is ready and the local `.eml` is the available delivery.
- **Documentation (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: operation, state,
  repairs, SMTP configuration, limits and privacy model.

### Changed

- **Optional bridge 5336**: the watchdog, `fortress-health.ps1` and check 23 only
  require it if `AdGuardHome.yaml` declares it as upstream. With the current
  profile (`127.0.0.1:5350`) a broken legacy bridge no longer generates a failure
  or blocks AdGuard validation.
- **`AdGuardHome_Fortress_Analyzer` task**: registered every minute in S4U,
  hidden, with a single instance and a five-minute limit. It is removed by the
  uninstaller.
- **Package version**: `2.0.5`.

### Fixed

- **IPv4/IPv6 DNS on all interfaces**: the failsafe, the installer and
  `repair-system.ps1` set `127.0.0.1` on every non-loopback adapter with an IP,
  including Wi-Fi, virtual and disconnected ones. They add `::1` only if the IPv6
  stack is enabled; with `DisabledComponents=255` IPv6 is not touched and there is
  no leak through that protocol. The `fec0:...` IPv6 DNS servers left on hidden
  interfaces are removed.
- **Extended check 17**: requires IPv4 `127.0.0.1`, IPv6 `::1`, AdGuard listening
  on `::1:53` and a real IPv6 query. It is still a 23-check suite.

### Documentation

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: scope, verification commands,
  limits and rollback of the per-interface DNS change.
- README and troubleshooting updated for Wi-Fi and IPv6.

## [2.0.4] - 2026-11-28

Full verification of the fortress on Windows 11 and fixing of the failures that
prevented 23/23.

### Added

- **Documented verification (`docs/VERIFICACION-2026-11-28.md`)**: 20/23 baseline,
  root causes, changes, final 23/23 evidence and known limits.
- **Robust DNS probe in the suite**: tests 4, 5, 6 and 18 use
  `Test-FortressDnsQuery` with explicit timeout, port and RCODE, instead of
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Consolidated repair (`repair-system.ps1`)**: ACL, inbound rules 3000/9050, S4U
  tasks, hardening, active DNS wait and manifest.
- **DHCP diagnostic (`test-dhcp-mode.ps1`)**: measures DHCP with the rules
  temporarily disabled and always restores `127.0.0.1`.
- **Hardened tests**: tests 1/3 reject bindings outside loopback; test 2 requires
  confirming `IsTor`; test 14 requires an active failsafe; test 16 warns if the
  hash is missing; test 19 warns if watchdog/guard are disabled; test 21 warns if
  `integrity-check.ps1` is missing. The suite returns exit 1 on any FAILED/WARN;
  `repair-system.ps1` returns exit 1 if DNS is not ready.

### Changed

- **Watchdog and guard** are registered with the current user in S4U/Highest, not
  as SYSTEM, because AdGuard's `permcheck` removes SYSTEM from the ACL.
- **`repair-system.ps1`** only changes the system DNS with `-SetSystemDns`; before,
  it pinned it to `127.0.0.1` on every run.
- **Installer** copies `fortress-health.ps1`, `fortress-doctor.ps1`, `dns-probe.js`
  and `set-adguard-upstreams.js`, and registers the watchdog with the current
  account.
- **Test 17** returns WARN if DNS is automatic: that is the pending final
  activation, not a fortress failure.

### Fixed

- **Stale heartbeat (test 13)**: `watchdog.heartbeat` ACL and active watchdog task;
  fresh heartbeat in 10-22 s.
- **Access denied to `fortress.manifest.json` and `edition-hardening.report.json`
  (test 21)**: read ACL for Users and regenerated manifest (38 files).
- **Pending NetBIOS (test 22)**: `network-hardening.state.json` with write for
  Administrators; `harden-network-protocols.ps1` exit 0. Requires a reboot for full
  effectiveness.

### Notes

- Automatic DNS (DHCP) does not resolve while the
  `AdGuard_Block_Outbound_DNS_UDP/TCP` rules are active (Program=Any,
  RemotePort=53); the functional state is `127.0.0.1` and `AdGuardHome_DNS_Failsafe`
  keeps it there. It must not be disabled without an alternative plan.
- The controlled DHCP test confirmed that the `192.168.0.1` router rejects DNS
  queries even with the firewall open; the user approved the final `127.0.0.1`
  state.
- **Package version**: `2.0.4`.
- Final suite: **23/23**. Published to the `main` branch of
  `github.com/jpscalero/adguardhome-tor-dns-fortress` with the 2.0.4 version
  commit. No tag or release was created automatically.

## [2.0.3] - 2026-11-26

Security patch: it closes name discovery and SMBv1, the classic paths for
poisoning and credential relay on local networks.

### Added

- **Local protocol hardening (`scripts/harden-network-protocols.ps1`)**: disables
  LLMNR (`EnableMulticast=0`), NetBIOS over TCP/IP on all adapters
  (`NetbiosOptions=2`), WPAD (`AutoDetect=0` and `DisableWpad=1`) and SMBv1
  (server and client `mrxsmb10`). It saves the original state in
  `network-hardening.state.json` and is reverted with `-Undo`; `-DryRun` shows the
  state without touching anything.
- **Beginner installation (`docs/INSTALACION-FACIL.md`)**: a step-by-step guide for
  someone who has never used GitHub, PowerShell or Tor, with download links,
  SmartScreen warnings and basic troubleshooting.
- **Double-click installer (`INSTALAR.cmd`)**: it elevates itself, prepares the
  user created in the AdGuard Home wizard, generates `config\.env`, downloads
  portable Node if missing, applies the configuration and starts the services. It
  includes `COMPROBAR.cmd` and `DESINSTALAR.cmd` for day-to-day use.
- **Suite check 22**: verifies LLMNR, WPAD, NetBIOS and SMBv1.
- **DoH-over-Tor bridge (`scripts/doh-tor-bridge.js`)**: listens for DNS on
  `127.0.0.1:5336` (UDP/TCP) and sends it to Quad9 over DoH through
  `127.0.0.1:9050`, validating the TLS certificate and forwarding the DO bit.
  AdGuard Home no longer opens direct DNS connections to the Internet.
- **Suite check 23**: verifies the bridge, its listeners and that AdGuard has no
  established direct connections to 53/443/853.

### Changed

- **Installer**: new `-SkipNetworkHardening` switch; network hardening is applied
  after browser privacy. The default DNS profile becomes `tor` and registers the
  `AdGuardHome_Fortress_DoHBridge` task with a repeat every 5 minutes.
  `-SkipUnbound` now only skips Unbound, not the DNS profile.
- **Uninstaller**: reverts the network hardening and deletes its state with
  `-RemoveData`.
- **Test suite**: goes from 21 to 23 checks (22 local network, 23 DoH/Tor bridge
  and direct leaks).
- **Package version**: `2.0.3`.

### Fixed

- **DNS leak through `http_proxy`**: AdGuard Home only applies `http_proxy` to its
  HTTP client. `dnsproxy` does not support `socks5://` in upstreams, so the DoH
  queries went directly to Quad9/Cloudflare. Now the `tor`, `speed` and
  `censorship` profiles point to the local bridge `127.0.0.1:5336`; the bridge is
  the only thing that talks to `127.0.0.1:9050`. No direct fallback: if the bridge
  falls, DNS fails closed. DNSSEC is still validated at Quad9 and `.onion` on 5350.
- **`Resolve-DnsName -Port` bug**: PowerShell 5.1 does not have that parameter. The
  Unbound checks (`setup-unbound.ps1`) and the suite now use `nslookup -port=...`,
  which also distinguishes the server's real answer.

### Migration notes

- The first run over a previous `AdGuardHome.yaml` migrates the DNS block: it keeps
  filters, users and the remaining keys, creates a backup and validates with
  `--check-config`. If the bridge is not listening on 5336, the profile is not
  applied.
- NetBIOS and SMBv1 may require a reboot for the change to be complete. Disabling
  SMBv1 breaks very old machines (Windows XP/2003 and some NAS): use
  `harden-network-protocols.ps1 -Undo` to go back.

## [2.0.2] - 2026-11-25

Closing of 2.0.1's operational debt and the leap to Phase 5: the fortress no longer
depends on a third-party resolver and resists local tampering better.

### Added

- **Own recursive resolver (`config/unbound.conf.template`,
  `scripts/setup-unbound.ps1`)**: Unbound listens only on `127.0.0.1:5335`,
  resolves from the root, validates DNSSEC with an RFC 5011 trust anchor and writes
  no query log. The installer verifies the SHA256 of the official ZIP and registers
  a service or task; `-Undo` removes it.
- **DNS profiles (`scripts/apply-dns-profile.ps1`)**: `privacy` (own recursive),
  `speed` (parallel DoH over Tor) and `censorship` (DoH with long timeouts for
  hostile networks). It rewrites only the `FORTRESS-UPSTREAM` block, creates a
  backup, validates with `--check-config` and rolls back on failure. New
  `DNS_PROFILE` in `config/.env`.
- **Anti-tampering layer (`scripts/protect-fortress.ps1`)**: read-only ACL for
  Users on scripts/launchers and exclusive SYSTEM/Administrators access to
  `config`, `data` and `logs`; automatic recovery of AdGuardHome, tor, GoodbyeDPI
  and unbound; watchdog with repeat every 5 minutes; inbound firewall rules for
  3000, 9050, 9051, 5350 and 5335.
- **Watchdog guard (`scripts/watchdog-guard.ps1`)**: every 10 minutes it checks the
  heartbeat, recreates the watchdog task if it disappears, starts services,
  re-enables anti-leak rules and restores altered scripts.
- **SHA256 integrity (`scripts/integrity-check.ps1`)**: manifest and baseline copy
  of scripts and binary; `-Create`, `-Verify` and `-Restore`. The suite fails if a
  hash changed.
- **Browser privacy (`scripts/harden-browser-privacy.ps1`)**: Firefox with
  `privacy.resistFingerprinting` (UTC time zone, en-US locale), cookie isolation
  and WebRTC disabled; Chrome/Edge without third-party cookies, without direct
  WebRTC and with DoH off. Reversible with `-Undo`.
- **21-check suite**: recursive profile, reinforced tasks, ACL and service
  recovery, integrity and inbound rules.
- **Package CI**: a job that compares `git archive` with `git ls-files` so an
  incomplete ZIP can never be published again.

### Changed

- **Release (`release.yml`)**: `workflow_dispatch` requires an existing `vX.Y.Z`
  tag, checks out exactly, rejects branches, computes the title
  `# Fortress DNS <tag>` and verifies the ZIP content before publishing.
- **Installer**: new `-Profile`, `-SkipUnbound`, `-SkipProtection` and
  `-SkipBrowserPrivacy` switches; the watchdog is registered with a repeat and the
  guard is added to the deployment.
- **Uninstaller**: reverts protection, browser privacy and Unbound, and deletes the
  new inbound rules.
- **Package version**: `2.0.2`.

### Fixed

- **2.0.1 release debt**: the manual release can no longer package the `main`
  branch or inherit the previous version's title; the body is generated from
  `docs/RELEASE-NOTES.md` with the real tag.

### Migration notes

- Nothing is removed. The default profile is still `speed`; to switch to
  recursive: `scripts\setup-unbound.ps1 -PackagePath <zip>` and then
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- The `v2.0.0` release must be deleted by hand on GitHub
  (`gh release delete v2.0.0`); it requires repository permissions and is not
  automated from the workflow.


- **Credential preparation (`scripts/preparar-config-inicial.ps1`)**: takes the
  bcrypt hash that the AdGuard Home wizard creates and injects it into the hardened
  template, without asking the user to edit YAML or generate hashes.
- **Automatic services (`scripts/instalar-servicios.ps1`)**: registers and starts
  AdGuard Home, Tor and, if available, GoodbyeDPI. If GoodbyeDPI is missing, it
  warns and continues.
- **Profiles by Windows edition (`scripts/windows-edition.ps1`)**: detects Home,
  Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC, IoT and
  Server; assigns a tier and decides which hardening modules are applied.
- **Hardening by edition (`scripts/apply-edition-hardening.ps1`)**: applies
  firewall logging, DNS Client logging and Defender audit (ASR/NP/CFA) on Pro or
  higher; checks AppLocker, App Control, Credential Guard, BitLocker,
  Hyper-V/Sandbox and Application Guard without enabling them; generates
  `edition-hardening.report.json` and saves the reversible state in
  `edition-hardening.state.json`. Supports `-DryRun`, `-Undo` and `-Edition`.
- **Edition documentation (`docs/EDICIONES-WINDOWS.md`)**: full matrix by edition,
  explanation of Ethernet and special cases (IPv6-only, captive portals, VPN,
  virtual adapters).

### Changed

- **`install_fortress.ps1`**: new `-EditionProfile` and `-SkipEditionHardening`
  switches; the installer shows the detected profile, copies the edition scripts
  and applies the corresponding hardening after the browsers' DoH.
- **`install_fortress.ps1`**: new `-SkipDiagnostics` switch so the easy installer
  runs the final check after starting the services, instead of before.
- **Diagnostic suite (`scripts/test_fortress.ps1`)**: shows the Windows profile and
  the edition hardening summary without altering the existing checks; adds check
  17, which verifies that Windows' real IPv4 DNS points to `127.0.0.1` on the
  active physical adapters.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: reverts the edition hardening
  with `apply-edition-hardening.ps1 -Undo` before deleting data.

### Fixed

- **Module leak when forcing an edition profile**: `-Edition Enterprise` on a Pro
  machine enabled the Enterprise report, and on Home it could enable firewall
  logging, DNS Client logging and that same report, because those modules declared
  `Available = $true` and only looked at the requested tier. Now the real edition
  always trims the requested profile (`Tier` never exceeds `DetectedTier`) and each
  module also checks the detected tier, so a Home machine runs nothing from Pro, Pro
  nothing from Education and neither of them the Enterprise report. A profile forced
  above the edition shows as `(forced, limited to …)` with a visible warning.
- **Corrupted accents and symbols in the console**: Windows PowerShell 5.1 wrote
  with the OEM code page and the suite showed `T?nel`, `Resoluci?n` and `???` in the
  header. The new `scripts/console-utf8.ps1` helper sets the process's UTF-8 output
  and is loaded from every script, so `COMPROBAR.cmd` and direct runs now show
  accents and the shield correctly, without touching the system configuration.
- **Administrator check in the `.cmd` files**: `fltmc filters` is used instead of
  `net session`, which is unreliable on Windows Home.
- **UTF-8 BOM in the PowerShell scripts**: the header was added to the five scripts
  that lacked it and CI now verifies it on every run.
- **Firefox DoH (`harden-browser-doh.ps1`)**: `policies.json` is written without a
  BOM, a `.fortress-bak` copy is kept before modifying it and `-Undo` restores that
  copy or deletes only `DNSOverHTTPS`, without deleting other policies.
- **Services (`instalar-servicios.ps1`)**: AdGuard Home is installed from its own
  folder and the script no longer fails if Tor, AdGuard or GoodbyeDPI were already
  running; it can be repeated safely.
- **Documentation**: the README's sample output reflects the real 16 checks, the
  resolver description matches the template and the decoy warning is documented as
  `WARNING`, not as `FAILED`.

## [2.0.1] - 2026-11-24

### Fixed

- **Incomplete release package**: the workflow copied folders from a manual list and
  the 2.0.0 ZIP came out without `docker/` or `.github/` (50 entries out of 62). It
  now uses `git archive`, which packages exactly the versioned files and cannot
  forget anything.

## [2.0.0] - 2026-11-24

Consolidation of the fixes proven in production and of the pending privacy
improvements. Nothing is removed: everything from 1.0.0 still works.

### Added

- **Network failsafe (`scripts/failsafe-dns.ps1`)**: a check every two minutes with
  a TCP probe to port 53. It restores `127.0.0.1` and the anti-leak rules if AdGuard
  answers, and switches to emergency mode (public DNS and rules off) if it does not.
  It never overrides a DNS foreign to the fortress and supports `-DryRun`, `-Trace`
  and `-Restore`.
- **Secret hardening (`scripts/harden-env-acl.ps1`)**: removes the inheritance from
  `config/.env`, leaves only SYSTEM, Administrators and the owner, and saves the
  original ACL to revert with `-Restore`.
- **Verified portable Node (`scripts/bootstrap-node-portable.ps1`)**: downloads the
  official ZIP, checks the SHA256 against `SHASUMS256.txt` and leaves it in
  `<fortress>\node` without touching the registry (avoids MSI error 1603).
- **Robust launchers**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
  `ocultar_guardia.vbs` and `ocultar_decoy.vbs` resolve paths and portable
  `node.exe`, also when the watchdog runs them as SYSTEM.
- **Browser DoH disabled (`scripts/harden-browser-doh.ps1`)**: Chrome, Edge and
  Firefox policies so they do not bypass AdGuard Home, with `-Undo`.
- **`AI_MODE` in the sentinel**: `off`, `local` (Ollama), `aggregate` (salted hash,
  default) and `full`. In `aggregate` the domain never leaves the machine.
- **Extended anti-leak rules**: outbound blocking of 853/TCP (DoT) and 5353/UDP
  (mDNS), in addition to 53/UDP and 53/TCP.
- **16-check suite**: `.env` ACL, 853/mDNS rules, heartbeat freshness, failsafe
  task, DoH policies and binary integrity.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: undoes tasks, rules, DNS,
  policies and ACL, with `-DryRun` and optional `-RemoveData`.
- **Network-free unit tests (`tests/*.test.js`)**: entropy, apex, beaconing,
  redaction and local heuristics with `node --test`.
- **Real CI**: PowerShell workflow (syntax + PSScriptAnalyzer), Node (syntax +
  tests), configuration invariants, gitleaks, actionlint and markdownlint. Automatic
  release by tag with `SHA256SUMS`.
- **Templates**: bug and improvement issues, PR template, `CODEOWNERS`,
  `dependabot.yml`, third-party `NOTICE` and `docs/LIMITS.md`.
- **Docker/Linux profile** in `docker/` (AdGuard Home + Tor) and `docs/LINUX.md`.

### Changed

- **Watchdog without relaunch loops**: it checks credentials and `AI_MODE` before
  starting the sentinel, detects in-flight launchers and applies a 5-minute
  cooldown. It removes the `wscript` process leak observed in production (188
  processes).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copy of
  the new scripts, registration of the failsafe task and `.env` ACL at the end of
  the installation.
- **`torrc.template`**: `IsolateSOCKSAuth` on the `SocksPort` and `ClientUseIPv6 0`
  to avoid silent circuit timeouts.
- **Suite**: from 10 to 16 checks and updated header.

### Fixed

- **Secret read leak**: the inherited ACL of `config/.env` included an application
  container SID (`S-1-15-3-...`) and allowed packaged applications to read the
  Gemini key and the panel password.
- **Sentinel without credentials**: it is no longer relaunched in an infinite loop;
  it warns once and waits five minutes.
- **`AI_MODE=aggregate` without a key**: it falls back to local heuristics instead
  of failing.

## [1.0.0] - 2026-09-30

### Added
- **Tor SOCKS5 tunnel per upstream (`AdGuardHome.template.yaml`)**: strict routing of all upstream DNS requests to Tor's local SOCKS5 proxy (`[https://...] socks5://127.0.0.1:9050`), guaranteeing that the DoH resolvers never observe the real source IP address.
- **Diagnostic suite expanded to 10 tests (`scripts/test_fortress.ps1`)**: automated verification of port 53 UDP, Tor SOCKS5 proxy (9050), Tor native DNS (5350), local resolution, `.onion` virtual IP mapping, telemetry/DGA blocking, GoodbyeDPI driver, AI sentinel, decoy generator and SharedAccess state.
- **Heartbeat and resilience in the watchdog (`scripts/watchdog.ps1`)**: central loop protected against unhandled exceptions with a `watchdog.heartbeat` file to audit missed cycles and support for Tor circuit rotation (`SIGNAL NEWNYM` on port 9051 via `TOR_CONTROL_PASSWORD`).
- **Initial verification and mixed pool in the decoys (`scripts/decoy_dns.js`)**: initial connectivity check against `127.0.0.1` with exponential backoff and traffic diversification with a mixed pool (70% academic / 30% popular web traffic) to mitigate fingerprinting.
- **Repository policies**: addition of `SECURITY.md` with a responsible disclosure procedure and `CONTRIBUTING.md` with UTF-8 with BOM coding standards and stdlib TypeScript/JavaScript.
- **Reversibility documentation**: new section in `docs/WINDOWS_PORT_53_FIX.md` detailing the steps to restore the original Windows configuration and the `SharedAccess` service.

### Changed
- **Portable parameterization (`tools/*.js` and `launchers/*.vbs`)**: replacement of hardcoded `C:\AdGuardHome` paths with `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` and dynamic path resolution through `FileSystemObject` in all silent VBScript launchers.
- **Tor optimization (`config/torrc.template`)**: `MaxCircuitDirtiness 1800` adjustment (30 minutes to avoid excessive circuit churn), enabling of `ControlPort 127.0.0.1:9051`, `HashedControlPassword` encryption instructions, anti-censorship bridges (`UseBridges`) configuration and documentation of every directive.
- **Package metadata (`package.json`)**: definition of `"engines": { "node": ">=18" }`, check scripts, informative `postinstall` warning, repository, bugs and homepage links.
- **Safe port 53 arbitration (`scripts/watchdog.ps1`)**: allowlist of authorized processes (`dnscache`, `svchost`, `wslhost`, `wslrelay`, `AdGuardHome`) to avoid accidental termination of essential operating system services.
- **Robust HTTP client (`scripts/ai_dns_guard.js`)**: dedicated HTTP/HTTPS agents (`keepAlive: false`, `maxSockets: 4`), forced socket destruction on connection aborts or timeouts, and `SIGINT`/`SIGTERM` signal capture for orderly shutdown.

### Fixed
- **UTF-8 with BOM encoding in PowerShell scripts**: conversion of `install_fortress.ps1`, `watchdog.ps1` and `test_fortress.ps1` to UTF-8 with BOM (`0xEF, 0xBB, 0xBF`), fixing the blocking syntax error on Windows PowerShell 5.1.
- **Removal of the destructive `ServiceDll` mutation**: the `ServiceDll = ipnathlp.dll.disabled` modification was removed from the installer, adopting the clean solution based on `IcsDnsEnabled=0` and trigger removal without degrading system components.
- **`.env` processing**: improvement in the environment-variable regular-expression parser to skip comments and clean quotes in values.
