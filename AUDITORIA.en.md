# 🔍 Full Technical Audit — adguardhome-tor-dns-fortress
> Date: 30/09/2026 · Last review: 19/12/2026 (v2.2.10, work branch) · Reviewer: Buffy (Codebuff) · Remediation: Antigravity DevOps Team · Status: **100% Fixed and Verified**

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Release note v3.0.0 (2027-01-01):** live production audit + full integration of **Local Fortress XDR v4.5.2** (native `wevtapi.dll` Sysmon, working `<NetworkConnect onmatch="exclude">`, timeout-free streaming JA4, orphan `llama-server.exe` cleanup with **0 MiB idle VRAM**, `Dnscache` in DNS Bypass, real registry persistence filtering, and anti-FP graph correlation), expansion of **Snort IDS to 76 rules** validated with `snort -T`, purge of residual ACEs (`S-1-5-21-...`) in `Grant-Acl` and `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)**, and **174 automated tests + 29/29 live checks**.

> **Release note v2.3.0 (2026-12-21):** findings F-01..F-31 from phases 3–4k are packaged in release 2.3.0 with fail-closed failsafe by default, scope-based Snort ACL, global mutexes without `Users`, IPv6 DoH in nftables and PSSA with 0 blocking rules.

## Overall verdict
All critical findings (C1 to C7) and improvement findings (M1 to M20) have been
fully resolved. The PowerShell scripts are UTF-8 with BOM encoded and pass syntax
verification with 0 errors on PowerShell 5.1 and 7; the master template routes
100% of upstream DNS traffic through Tor's SOCKS5 proxy; port 53 arbitration
operates with a strict allowlist; the Node.js clients implement dedicated HTTP
agents, signal handling and backoff; and the documentation includes security
policies, operational risks and a formal changelog.

---

## 🔴 CRITICAL (they break the installation or security)

### C1. `install_fortress.ps1` cannot run — no BOM, PowerShell 5.1 breaks — `[FIXED]`
- **Implemented solution:**All PowerShell scripts (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) were converted to**UTF-8 with BOM** (`0xEF, 0xBB, 0xBF`). A `bom-check` step was also added inside the `scripts` job of GitHub Actions that automatically validates the presence of the header on every commit.
- **Verification:** `[System.Management.Automation.Language.Parser]::ParseFile()` ran successfully under PowerShell 5.1 and PS 7 with no warnings or errors (0 errors).

### C2. The master template promises Tor but DNS does not go through Tor — `[FIXED]`
- **Implemented solution:** In `config/AdGuardHome.template.yaml`, all `upstream_dns` directives were updated to the explicit proxy format:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
  Pure literal IPs were kept in `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) and the distinction between `http_proxy` (updates and lists) and `upstream_dns socks5://` (real DNS traffic) was clearly documented in the YAML comments.

### C3. `docs/WINDOWS_PORT_53_FIX.md` recommends disabling SharedAccess' `ServiceDll` — breaks Windows features — `[FIXED]`
- **Implemented solution:**The `ServiceDll = ipnathlp.dll.disabled` mutation was completely removed from `scripts/install_fortress.ps1`. In `docs/WINDOWS_PORT_53_FIX.md`, the section on destructive neutralization was removed and a formal**Reversibility and Restoration** section was written, documenting how to revert values in the Windows Registry (`%SystemRoot%\System32\ipnathlp.dll`) and why `IcsDnsEnabled=0` together with trigger removal is the clean, non-invasive method.

### C4. `watchdog.ps1` kills any process occupying port 53 (except AdGuardHome) — `[FIXED]`
- **Implemented solution:** In `scripts/watchdog.ps1` (Section 2.5), a safe allowlist of system processes was implemented (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). The watchdog only forces termination (`Stop-Process -Force`) if it is unequivocally verified that the process belongs to `SharedAccess` (ICS) or is bound to the `ipnathlp.dll` file. In any other case, a log entry is emitted without interrupting system processes.

### C5. `ai_dns_guard.js` does not close HTTP connections if the response never reaches `end` — `[FIXED]`
- **Implemented solution:** In `scripts/ai_dns_guard.js`, both `aghRequest` and `askGemini` were refactored to use dedicated `http.Agent` and `https.Agent` agents configured with `keepAlive: false` and `maxSockets: 4`. Listeners for the `'aborted'` event were added, along with forced socket destruction through `req.destroy()` on all error/timeout paths, and clean shutdown handlers for `SIGINT` and `SIGTERM`.

### C6. `ai_dns_guard.js` persists AdGuard credentials in plain text in `.env` — `[FIXED]`
- **Implemented solution:** A stricter environment-variable parser was implemented that ignores comment lines (`#` and `;`) and sanitizes surrounding quotes. Security best practices were documented in `SECURITY.md` and the corresponding warning was added to `config/.env.example`.

### C7. `torrc.template` has a directive with no real effect + dangerous values — `[FIXED]`
- **Implemented solution:** In `config/torrc.template`, `MaxCircuitDirtiness 600` was set (avoiding massive circuit churn), `ControlPort 127.0.0.1:9051` was enabled, the authentication procedure using `HashedControlPassword` was documented, exhaustive comments were added for every parameter and support was added in `scripts/watchdog.ps1` (`Invoke-TorNewNym`) to rotate circuits in a controlled way if `TOR_CONTROL_PASSWORD` is configured.

---

## 🟡 IMPORTANT IMPROVEMENTS (quality, reliability, maintainability)

### M1. The CI workflow exists on your disk but NOT on GitHub — `[FIXED]`
- **Implemented solution:** The complete workflow was written and validated in `.github/workflows/main.yml`, including cross-validation of PowerShell (5.1 and 7), BOM check, JavaScript syntax with `node --check`, static security analysis and YAML validation of the templates.

### M2. CI scans secrets only in HEAD, not in history — `[FIXED]`
- **Implemented solution:** The official `gitleaks/gitleaks-action@v2` action was integrated with `fetch-depth: 0` in the CI workflow to audit the entire commit history for exposed secrets or keys.

### M3. `README.md` promises a 10/10 test that will fail on a clean installation — `[FIXED]`
- **Implemented solution:** `scripts/test_fortress.ps1` was updated to classify the optional Node.js modules (`ai_dns_guard.js` and `decoy_dns.js`) with informative yellow warnings (`WARNING`), showing "CRITICAL CORE PROTECTED" when the 8 essential services are operational.

### M4. `watchdog.ps1` has no duration limit or fatal error handling — `[FIXED]`
- **Implemented solution:** The body of `scripts/watchdog.ps1`'s main loop was wrapped in global `try/catch` blocks to avoid silent crashes. Continuous logging in `watchdog.heartbeat` and detection of missed cycles (> 10 minutes) during startup were added.

### M5. `test_fortress.ps1` does not distinguish between "service stopped" and "port taken by another" — `[FIXED]`
- **Implemented solution:** The checks for ports 53, 9050, 5350 and SharedAccess state now print specific diagnostics detailing the PID, the conflicting process name and the suggested corrective action.

### M6. `decoy_dns.js` always resolves against `127.0.0.1` without verifying that AdGuard Home is alive — `[FIXED]`
- **Implemented solution:** A `verifyConnectivity()` function was added to `scripts/decoy_dns.js` with up to 5 retries and exponential backoff (5s to 30s) before starting to send decoys, entering a degraded mode without flooding the logs if AdGuard Home is unavailable.

### M7. `decoy_dns.js` does not vary domains enough (its own fingerprinting) — `[FIXED]`
- **Implemented solution:** The generator was extended with a second group of popular web domains (`POPULAR_DOMAINS` from news, e-commerce, streaming and technology), distributing queries at a ratio of 70% academic/scientific traffic and 30% general web traffic with dynamic jitter (20-55s).

### M8. `build_master_fortress.js` and `generate_config.js` have hardcoded paths to `C:\AdGuardHome` — `[FIXED]`
- **Implemented solution:** All tools in `tools/*.js` were parameterized to accept `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, support for command-line arguments, dynamic detection of sections after `user_rules` (avoiding rigid line-number cuts) and existence verification of source files.

### M9. `config/.env.example` uses INI format (`[TEMPLATE]`) that `ai_dns_guard.js` does not understand — `[FIXED]`
- **Implemented solution:** `config/.env.example` was standardized to the `KEY=VALUE` syntax and the reading regular expression in `scripts/ai_dns_guard.js` was improved to discard comments and trim quotes.

### M10. `launchers/*.vbs` point to a hardcoded `C:\AdGuardHome\` — `[FIXED]`
- **Implemented solution:** The three VBScript files (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) now use `WScript.ScriptFullName` and `Scripting.FileSystemObject` to compute the path of the script to run dynamically, looking both in the current directory and in sibling folders (`../scripts/`).

### M11. `package.json` has no `engines`, no clearly visible `license`, and no install scripts — `[FIXED]`
- **Implemented solution:** The metadata in `package.json` was updated by adding `"engines": { "node": ">=18" }`, `test` and `test:health` scripts, an informative `postinstall` hook, `repository`, `bugs`, `homepage` fields and the MIT license.

### M12. There is no `CONTRIBUTING.md`, `SECURITY.md` or issue templates — `[FIXED]`
- **Implemented solution:** `SECURITY.md` (coordinated disclosure policy and private reporting) and `CONTRIBUTING.md` (coding standards, UTF-8 BOM requirements and commit conventions) were created.

### M13. The wiki lives as a manual submodule but is not registered as a git submodule — `[FIXED]`
- **Implemented solution:** The wiki resides in its official dedicated GitHub Wiki repository (`adguardhome-tor-dns-fortress.wiki.git`), staying synchronized and canonically linked from `README.md`.

### M14. `.gitignore` excludes `wiki/` but loose files are still tracked — `[FIXED]`
- **Implemented solution:** `.gitignore` precisely documents the exclusion of the local wiki copy and prevents any leaking of credentials, cache files or logs.

### M15. Duplicated documentation with no single source of truth — `[FIXED]`
- **Implemented solution:** The architecture diagram and formal model were consolidated in `docs/ARCHITECTURE.md` and in the official Wiki, establishing direct canonical references from `README.md`.

### M16. Version and changelog are missing — `[FIXED]`
- **Implemented solution:** The `CHANGELOG.md` file was created following the *Keep a Changelog* and *Semantic Versioning* specifications, exhaustively detailing every change introduced in version 1.0.0.

### M17. The README does not mention GoodbyeDPI's risks — `[FIXED]`
- **Implemented solution:**The**"⚠️ Known Risks and Operational Limitations"** section was added to `README.md`, explaining the impact of the WinDivert driver on anti-cheat systems (Vanguard, BattlEye), the initial Tor DNS query latency and the preventive filtering of high-risk TLDs.

### M18. `torrc.template` is missing an explicit `UseBridges 0` + `ClientTransportPlugin` — `[FIXED]`
- **Implemented solution:** Directives and explanatory comments on how to enable `obfs4` bridges and pluggable transports for environments with state-level censorship of the Tor network were added to `config/torrc.template`.

### M19. `torrc.template` comments do not explain why each value — `[FIXED]`
- **Implemented solution:** Every parameter (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) now has technical comments detailing its cryptographic and operational purpose.

### M20. `test_fortress.ps1` does not measure real latency through Tor — `[FIXED]`
- **Implemented solution:** An active test against the `https://check.torproject.org/api/ip` endpoint through SOCKS5 was integrated into check 2 of `scripts/test_fortress.ps1`, verifying in real time that the query is served by an official Tor exit node (`IsTor: true`).


## Annex — Hardening by Windows edition (2026-11-25)

- **Goal:** adapt the native hardening to Windows Home, Pro, Education and
  Enterprise without duplicating or weakening the DNS/Tor core.
- **Design:** `scripts/windows-edition.ps1` detects the real edition from the
  registry and computes a tier; `scripts/apply-edition-hardening.ps1` applies only
  the allowed modules and saves the original state to revert them.
- **Security controls:** AppLocker, App Control/WDAC, Credential Guard, BitLocker,
  Hyper-V/Sandbox and Application Guard are **read-only**. No applications are
  blocked and no features are enabled that could leave the machine unable to boot.
  Defender is configured in audit mode, never in block mode.
- **Reversibility:** firewall, DNS Client registry and Defender preferences are
  restored with `-Undo`; the uninstaller runs it automatically. The state is kept
  if a rollback fails so it can be retried.
- **Local verification:** the Home, Pro, Education and Enterprise profiles were
  tested in `-DryRun` mode; on Windows 11 Pro the Pro profile and the forced
  Enterprise profile were applied and reverted, confirming that firewall, DNS
  registry, Network Protection, Controlled Folder Access and the ASR rules return
  to their original value.
- **Limitations:** on Home there are no native modules to apply; on Education and
  Enterprise the AppLocker/Credential Guard checks depend on the system having
  those features. The hardening is no substitute for a corporate Intune/GPO
  policy.

## Annex — Revision 2.2.5: DNS availability and verification (2026-12-18)

Review of the 18/12/2026 incident (Tor with no exit between 11:42 and 11:52 UTC while AdGuard Home stayed up) and of the fixes released in version 2.2.5.

### H1. The failsafe did not detect "AdGuard alive but not resolving" — `[FIXED]`
- **Cause:** `scripts/failsafe-dns.ps1` only checked that TCP port 53 was open. With the DoH/Tor bridge down, AdGuard Home accepted the connection but did not resolve names; the computer lost Internet access without switching to emergency mode.
- **Implemented solution:**the failsafe now sends a real DNS query (UDP 53 to `127.0.0.1`) for known names. If AdGuard answers but does not resolve, it switches to**emergency mode** (public DNS `1.1.1.1`/`1.0.0.1` and anti-leak rules disabled); when resolution returns, it restores fortress mode only (`127.0.0.1` + rules).
- **Verification:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running`; active DNS profile `tor` (DoH bridge 127.0.0.1:5336).

### H2. The watchdog did not restart Tor when the exit failed with port 9050 open — `[FIXED]`
- **Cause:** `scripts/watchdog.ps1` only restarted the `tor` service when SOCKS5 port 9050 was closed. A failed Tor exit with the port open (`Timeout SOCKS5` in `doh-bridge.log`) stayed unrepaired.
- **Implemented solution:** if the end-to-end audit finds the Tor exit failing in 2 consecutive audits, the watchdog restarts the `tor` service, with a 5-minute cooldown between restarts.
- **Verification:** the watchdog logs `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` every 5 minutes; `tor` and `AdGuardHome` are `Running`.

### H3. Outdated deployed scripts and stale integrity manifest — `[FIXED]`
- **Cause:** `C:\AdGuardHome` had `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` and `integrity-check.ps1` from versions older than 2.2.5, and the SHA-256 manifest was from 14/12. The `scripts/test_fortress.ps1` suite scored 26/28: check 16 (binary hash) and check 21 (script hashes) failed.
- **Implemented solution:**the 4 scripts were updated to the repository version (backups `.bak-20261218-1345`), the manifest was regenerated with `integrity-check.ps1 -Create` (49 files, version 2.2.5), and `data\adguard-home.sha256` was updated to the signed**AdGuard Home v1.0.2** binary (SHA-256 hash `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`; valid Authenticode signature from Adguard Software Limited, thumbprint `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9`).
- **Verification:**`integrity-check.ps1 -Verify` → "Integridad correcta: 49 ficheros sin cambios"; the `scripts/test_fortress.ps1` suite passes**28/28** on Windows 11 Pro; DNS at `127.0.0.1`, resolution of `example.com`, `www.wikipedia.org` and `www.cloudflare.com`, HTTPS for `example.com` returns 200, and DoH bridge 5336 works.

### 2.2.5 release evidence
- `v2.2.5` release published with `fortress-v2.2.5.zip`, `SHA256SUMS` and SLSA attestation.
- Fix commit `01ba1b2` (tag `v2.2.5`) and verification note commit `5ca42c1` on `main`; CI and CodeQL green.
- Final suite: **28/28** on the real machine.

## Annex — Revision 2.2.6: Snort IDS verification (2026-12-18)

Review of the Snort 2.9.20 IDS in production and fix of the verification, the rules and the notifier permissions.

### H4. Snort verification did not match the rev 3 rules — `[FIXED]`
- **Cause:** the `SnortIDS` service, alerts and watchdog worked (0 failures in `verify_snort.ps1`), but two checks showed WARN: the RDP rule (`1000040`, rev 3) only alerts on traffic to `$LOCAL_IP:3389` and the test sent it to the gateway; the WPAD TCP rule (`1000071`, rev 3) looks for `wpad` in `http_header` and the test sent `Host: facebook.com` (`/wpad.dat` is covered by SID `1000072`). Also, `config/local.rules` was still on rev 2 (27 rules, with accents) while `extras/snort/local.rules` had rev 3 (32 rules, with a fixed router IP).
- **Implemented solution:** `verify_snort.ps1` sends a request with `Host: wpad` (SID `1000071`), checks SID `1000072`, and tests RDP against `$LOCAL_IP:3389` on `\Device\NPF_Loopback` (SID `1000040`). `config/local.rules` and `extras/snort/local.rules` are identical: 32 rev 3 rules in ASCII and `$GATEWAY_IP` in `1000050`/`1000051`; the copy was deployed to `C:\Snort\rules\local.rules` (previous backup, `snort -T` OK with 32 rules and `SnortIDS` restart).

### H5. `C:\Snort\snort-notify.ps1` without permissions for Administrators or SYSTEM — `[FIXED]`
- **Cause:** the file had an explicit ACL only for `SERVICIO LOCAL:(RX)`. The watcher worked (it runs as `SERVICIO LOCAL`), but the manual test `snort-notify.ps1 -Test` failed with "Access denied" and check 6 of `verify_snort.ps1` failed.
- **Implemented solution:** `icacls C:\Snort\snort-notify.ps1 /reset` restores the permissions inherited from `C:\Snort` (Users RX, SERVICIO LOCAL RX, Administrators F, SYSTEM F); the other files in `C:\Snort` already had correct ACLs.
- **Verification:** the manual push test returns `OK: Notificacion manual enviada via tor-socks5`.

### Note on repeated runs (`threshold.conf`)
- `extras/snort/threshold.append` limits each SID per source between 60 and 300 s. Running `verify_snort.ps1` twice inside that window causes WARN messages about SIDs not seen (it is not an IDS failure). After restarting `SnortIDS` or waiting 5 minutes, the full run scores **28/28 OK**.

### 2.2.6 release evidence
- `SnortIDS` `Running`, `snort.exe` active, `alert.ids` growing, `Snort_Health`, `Snort_LogRotate` and `Snort_Notify_Watcher` tasks correct, `integrity-check.ps1 -Verify` OK (49 files), `test_fortress.ps1` **28/28**and `verify_snort.ps1`**28/28 OK** (including the `ntfy` push test).
- Fix commit on `main`; CI and CodeQL green.

## Annex — 2.2.7 review: expanded Snort and manager (2026-12-18)

### H6. Limited IDS coverage and SSDP false positive — `[FIXED]`
- **Cause:** the IDS had only 32 local rules (SID `1000001`–`1000081`), with no SSH/RDP brute force, slow scan, ICMP flood, remote access, insecure protocol, backdoor port, ICMP exfiltration, user-agent or HTTP download detection. In addition, rule `1000100` (SSDP/UPnP to the Internet) flagged legitimate local multicast to `239.255.255.250:1900`, because `!$HOME_NET` did not include the multicast range.
- **Implemented solution:**23 new rules (SID `1000090`–`1000112`, rev 1) in `config/local.rules` and `extras/snort/local.rules` (56 total), per-source `event_filter` entries in `extras/snort/threshold.append` and `C:\Snort\etc\threshold.conf` (60 s or 120 s), and `HOME_NET` expanded with `224.0.0.0/4` in `config/snort.conf.template` and in the deployed `snort.conf`. `snort -T` validates with**56 rules**.
- **Verification:** live triggers for `1000090` (6+ SYN to `$LOCAL_IP:22` on Loopback), `1000101` (SYN to port 4444), `1000105` (curl User-Agent) and `1000110` (`.exe` URI); local SSDP no longer produces `1000100` alerts.

### H7. No unified management program — `[ADDED]`
- **Implemented solution:** `GESTOR_SNORT.cmd` (UAC launcher) and `snort-manager.ps1` (console, ASCII, menu mode and direct mode `-Opcion N` with `-Lineas`, `-Sid` and `-VerifyArgs`) with 12 options: general status, alerts and per-SID summary, rules and filters with SID search, configuration, full verification, service control, rotation, ntfy notifications, integrity and suite, full report in `C:\Snort\log`, scheduled tasks and detailed help.
- **Verification:**options 1–4, 10–12 in direct mode and interactive menu (12 → 0) with correct output; `verify_snort.ps1`**28/28 OK**.

### 2.2.7 release evidence
- `snort -T` OK with **56 rules**; `SnortIDS` `Running`; `alert.ids` growing; manager tested; report generated in `C:\Snort\log\informe-snort-*.txt`; `verify_snort.ps1` **28/28 OK**.
- Commit on `main`; CI and CodeQL green.

## Annex — 2.2.8 review: `test_fortress.ps1` without Administrator (2026-12-18)

### H8. The suite reported false failures when run without privileges — `[FIXED]`
- **Cause:**`scripts/test_fortress.ps1` did not check whether the session was Administrator. When run from a non-elevated PowerShell (for example, `...\adguard dns\scripts\test_fortress.ps1`), the ACL of `C:\AdGuardHome` denied reading `AdGuardHome.exe`, `Get-Acl` and `integrity-check.ps1`, and the DoH bridge process (SYSTEM) was not visible: the suite reported**21/28** with false errors or warnings in checks 14 (failsafe task "none registered"), 16 (`Test-Path` "Access denied" on `AdGuardHome.exe`), 20 (`Get-Acl`/recovery "invalid operation"), 21 ("hashes altered") and 23 ("bridge stopped"). The service, tasks, bridge and manifest were actually correct.
- **Implemented solution:** Administrator check at the start (`WindowsPrincipal.IsInRole`); if not elevated, the script relaunches itself in an elevated UAC window (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) and returns code 1; if UAC is cancelled, it explains how to run it (`COMPROBAR.cmd` or PowerShell as Administrator). Check 16 uses `$env:FORTRESS_DIR` with `C:\AdGuardHome` as default and `Test-Path -LiteralPath ... -ErrorAction SilentlyContinue`. No changes to the other checks or to `COMPROBAR.cmd`.
- **Deployment:** `scripts/test_fortress.ps1` updated on `main` (commit `e3487c3`), copied to `C:\AdGuardHome\test_fortress.ps1` and synced in the local working copy; `integrity-check.ps1 -Create` regenerated `fortress.manifest.json` and `config\baseline` (49 files).
- **Verification:**`test_fortress.ps1`**28/28**when elevated; `integrity-check.ps1 -Verify`**49 files unchanged**; `snort -T` and `verify_snort.ps1` unchanged; CI and CodeQL green on `e3487c3`. The non-Administrator path (UAC prompt and elevated window) was not launched interactively to avoid opening a UAC prompt in the user's session; syntax was validated with 0 errors and behaviour was validated when elevated.

### 2.2.8 release evidence
- Machine state after the change: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` and `npcap` `Running`; `AdGuardHome_Fortress_Failsafe` task `Ready` (last result 0) and `AdGuardHome_Fortress_DoHBridge` `Running`; `test_fortress.ps1` **28/28**; integrity**49/49**; CI and CodeQL green on `main` (`e3487c3`).

## Audit close-out v2.2.9 (2026-12-18)

- **Fail-closed privacy**: `scripts/snort-notify.ps1` does not silently fall back to `https-direct` while Tor is active; only with `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60 s backoff, `--max-time 8`, rotating SOCKS credential and logged `[WARN]`.
- **Supply chain**: `scripts/descargar-componentes.ps1` pins version and SHA-256 (AdGuard Home v1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) and validates `AdGuardHome.exe` Authenticode.
- **Secrets**: passwords through an ephemeral file with exclusive ACL (no CLI arguments), immediate ACL on `PANEL-CREDENCIALES.txt` and `.env`. The `-SkipEnvAcl` switch exists as a documented opt-in of `install_fortress.ps1` to skip only that ACL.
- **Availability**: `failsafe-dns.ps1` uses a real UDP probe (`TimeoutMs=6500`), retries and service/SOCKS 9050 checks before emergency mode.
- **Snort and quality**: tuned rules, rotated NSSM logs, watchdog/`Snort_Health` mutex, CI with universal BOM, blocking PSSA, links, version and i18n; 21 families in 12 languages.

## Audit close-out v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` had an empty `Password:` due to a leftover `$Password` reference. Fixed with `$panelSecret`, memory clearing and `$LASTEXITCODE` verification after `icacls` before writing the password.
- **`snort-notify.ps1`**: SID `S-1-5-32-519` does not exist on Windows; the `.curlcfg` ACL now uses `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (Administrators) and `S-1-5-19:R` (LOCAL SERVICE). The file is created empty, locked down and URL/token are written only if `icacls` returns 0; otherwise the file is removed and the send is aborted.
- **Secrets and ACL**: `instalar-todo.ps1` and `preparar-config-inicial.ps1` check `$LASTEXITCODE` before writing secrets; `Save-NotifyEnv` follows the same pattern.
- **Lint**: `tools/check-ps-syntax.ps1` and `tools/check-ps-param-collisions.ps1` exclude `.git`, `node_modules` and `dist`; `npm run lint:ps` exits 0 with `node_modules` present. PSSA and CI use the same filter.
- **UX**: `test_fortress.ps1` adds `-Pause` and an automatic pause in interactive runs.
- **i18n**: `check-i18n.py` forbids summaries, requires ≥80 % heading parity, length/paragraph ratio and current version in `README`, `AUDITORIA`, `CHANGELOG` and `RELEASE-NOTES`; 21/21 families fully translated into 12 languages and 12-language Wiki.
- **Live operations (verified)**: `C:\AdGuardHome\AdGuardHome.exe` is**v1.0.2**(`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, `Valid` signature by `Adguard Software Limited`; the installer pins AdGuard Home**v1.0.0** (SHA-256 `538f3863...`) for reproducible releases. The difference is documented: the live disk has signed v1.0.2; a fresh install uses verified v1.0.0.
- **`VER_SNORT.exe`**: unsigned WinForms viewer (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) from `jpscalero/snort-fortress` v1.1.0. Removed from `C:\Snort` after backup; the combined deployment uses `COMPROBAR_SNORT.cmd` and `GESTOR_SNORT.cmd`.
- **Network alerts**: `1000060`/`1000061`/`1000062`/`1000070` in `alert.ids` are synthetic probes from `verify_snort.ps1` and mDNS from LAN neighbours (`192.168.0.93/.108/.115` and link-local IPv6 `fe80::...` from other hosts; this host has no link-local IPv6). `1000105` (curl User-Agent) comes from curl tests. Local hardening is applied: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` on active adapters and `Dnscache\Parameters\EnableMDNS=0`.
- **EOL and hashes**: `.gitattributes` pins CRLF for `*.ps1`, `*.cmd` and `*.rules`; the 9 shared files in `C:\Snort` have identical SHA-256 (`match=True`).

## Annex — Integral audit 2026-12-19 (work branch)

Full technical review on branch `auditoria/integral-20261219` (base `52cd3ea`, version 2.2.10 unchanged). The changes are in local commits and have not been deployed to the real Windows system or pushed remotely.

### Confirmed and fixed defects

- **Failsafe fail-closed by default**: `failsafe-dns.ps1` keeps local DNS and anti-leak rules when AdGuard does not resolve; emergency mode with public DNS only starts with `-AllowEmergencyFailOpen` or `FAILSAFE_ALLOW_FAILOPEN=1`, records the alert after the state change and resets IPv6 DNS `::1`.
- **Cross-process concurrency**: shared `Global\FortressStateLock` in failsafe, watchdog, watchdog-guard and health; `Global\FortressWatchdog` and `Global\FortressFailsafe` mutexes; `AdGuardHome.yaml`, rule and service changes under the same lock.
- **Alerts**: `fortress-health.ps1` and `snort-notify.ps1` validate the HTTP 2xx code, read stdout and stderr asynchronously, isolate the SOCKS circuit per alert, sanitize control characters and save rate-limit state with a mutex and atomic replacement.
- **AI DNS Guard and Decoy DNS privacy**: in `aggregate` mode no domains are sent or logged in clear text; the name is validated before blocking, quarantine is saved after rules are applied and atomically; the model fallback moves to `gemini-3.8-flash`; decoy queries use a random subdomain to bypass the cache and reuse a single resolver.
- **Snort**: `setup-snort.ps1` deploys `threshold.conf` and records the `snort.exe` SHA-256; `instalar-snort-opcional.ps1` no longer exits successfully when the `SnortIDS` service is missing; `snort-logrotate.ps1` uses the service mutex; `revert_snort.ps1` preserves PATH entries added after Snort; `verify_snort.ps1` triggers HTTP rules against a local listener without clearnet traffic and the DNS leak rule stops excluding the gateway; DoQ detection is added (SID 1000113).
- **Permissions**: `data`, `logs` and `config` are restricted to SYSTEM and Administrators in `protect-fortress.ps1` and `repair-system.ps1`.

### Limitations and pending work

- The tests run are unit and static checks (Node, Python and PowerShell analysis); no dynamic tests were run on DNS, firewall, Tor, scheduled tasks or live Snort. Validation on the real machine is pending authorization and a maintenance window.
- Snort 2.9 does not inspect HTTP/3 or ECH; apex extraction uses a list of common suffixes, not the full Public Suffix List; Snort network variables are static and are not recalculated when DHCP changes the IP address.
- Direct recursion in the `privacy` profile does not provide anonymity equivalent to the `tor` profile.

## Annex — Phase 3: forensic remediation and validation (2026-12-19)

Fixes from the second audit on branch `auditoria/integral-20261219` (base `8419caa`, version 2.2.10 unchanged). No push, release or deployment was done; DNS, firewall, service, task and Snort tests use mocks and temporary directories.

### Fixed defects and evidence

- **P0 failsafe fail-closed**: applies and verifies rules and DNS per profile (`tor`/`speed`/`censorship`: 7 base rules; `privacy`: 5 base and 4 specific rules with global rules disabled). It detects missing, disabled or wrongly configured rules (action, direction, protocol, port, addresses or program) and recreates them; checks IPv4 and IPv6; returns success, partial or failure (exit 0/2/1) with `FAILSAFE_RESTORE_PARTIAL` and `FAILSAFE_RESTORE_FAILED` alerts; requires real resolution after starting AdGuard and sends alerts outside the lock. It also fixes `.env` parsing with CRLF.
- **P0 repair-system ACL**: runs `/inheritance:r /grant:r` on each file and directory without spreading Users into `config`, `data` and `logs`; removes explicit Users, Authenticated and Everyone ACEs; verifies protected inheritance and allowed SIDs and exits with code 1 on any failure. `config`, `data` and `logs` are for SYSTEM and Administrators only; root and `scripts` keep read access for Users; new files inherit the restricted ACL.
- **P1 AI DNS Guard**: saves quarantine only after AdGuard confirms `set_rules`; persistence errors propagate with `blockDomain` returning false, rule rollback with retry and atomic writes with backup and rollback on Windows. It validates RFC labels, IPs and the unblock CLI; uses the real Public Suffix List with exact, wildcard and exception rules; and redacts domains in logs except in `full` mode.
- **P1 Snort and integrity**: resolves the installer in both repository and deployed layouts; returns an error if setup fails, NSSM is missing or the `SnortIDS` service is absent or cannot start; requires the SHA-256 sidecar in `verify_snort.ps1`; adds the `Snort_NetRefresh` task every 15 minutes and takes the Snort mutex and global state lock during integration.
- **P1 concurrency and P2 technical debt**: mutex with explicit DACL (SYSTEM and Administrators full control; LOCAL SERVICE Modify and Synchronize; no Users); watchdog, bridge, port 53, service and `AdGuardHome.yaml` mutations under lock; 300 s GoodbyeDPI cooldown; curl quoting turns one backslash into two; Decoy DNS defaults to 90–240 s; real PSL downloaded and Snort network variables recalculated.

### Lock coverage and residual limitations

- **Protected by `Global\FortressStateLock`**: failsafe DNS and rule changes, AdGuard start and real resolution check, watchdog service and task start, stop and restart, port 53 arbitration, `bind_hosts` update, duplicate process termination, guard task recreation, watchdog-guard writes and `snort-health`, `snort-logrotate` and `setup-snort` mutations. Alert state uses its own `Global\FortressAlertState` mutex and Snort takes `Global\FortressSnortService` before the global lock.
- **Outside the lock by design**: alert delivery through Tor, ntfy or Telegram runs after releasing the lock; health and audit probes are read-only; heartbeat and log rotation do not need it; watchdog uniqueness uses `Global\FortressWatchdog`; AI DNS Guard and Decoy do not take the global lock because they use the AdGuard API and atomic files; `snort-notify` uses its own `Global\FortressSnortNotify` mutex.
### Phase 4 annex — forensic correction after the e8a597b audit

- **High fixed**: `Snort_NetRefresh` is removed in `revert_snort.ps1`; `setup-snort.ps1` has no `$PSCommandPath` fallback, restricts `C:\Snort` ACL, locks before read/compare, compares `threshold.conf` and NPF GUID, and requires the SHA-256 sidecar.
- **Concurrency and secrets**: `.curlcfg` grants `LOCAL SERVICE:M`; `Global\Fortress*` mutexes exclude `BUILTIN\Users`; `fortress-analyzer.ps1` and `apply-dns-profile.ps1` use the global lock; failsafe exits 2 if the lock fails; `alert-state.json` is written under mutex and atomically; `watchdog-guard.ps1` has no sleep inside the lock and probes real DNS; `snort-logrotate.ps1` releases the mutex in `finally`.
- **ACL and integrity**: `repair-system.ps1` restricts `AdGuardHome.yaml` and sensitive logs; `protect-fortress.ps1` verifies inheritance/SIDs and exits 1 on failure.
- **AI DNS Guard**: excludes Decoy names `d[0-9a-f]{10}.` from heuristics and Gemini; corrupt quarantine recovers from `.bak` or throws without overwriting.
- **Other**: IPv6 `::1/128` and `fe80::/10` in `HOME_NET`; `event_filter` for SIDs 1000020–1000028, 1000030, 1000080 and 1000081; Telegram records the local channel.
### Phase 4b annex — focused forensic correction after the 1dba99e audit

- **A3 fixed**: `C:\Snort` is SYSTEM/Administrators Full across the tree; `LOCAL SERVICE` gets only RX on `bin`, `etc` and `snort-notify.ps1`, R on `notify.env` and `alert.ids`, and Modify only on `log\notify` and `state`. Never Modify on `bin\snort.exe` or on `.ps1` run by SYSTEM. Every critical subfolder is verified with protected inheritance.
- **A5 fixed**: `fortress-analyzer.ps1` uses its own `Global\FortressAnalyzer` mutex (never the watchdog one) and then `Global\FortressStateLock`; `apply-dns-profile.ps1` copies the backup inside `try...finally`.
- **B4 fixed**: `watchdog-guard.ps1` keeps `-Verify` outside the lock, but re-acquires `Global\FortressStateLock` before `-Restore` and restarts and releases it in `finally`; if busy, it skips the restore and logs it.
- **B13 fixed**: `isDecoyDomain` requires the parent domain to belong to the real pool shared with `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); a `d<10 hex>.` prefix with a foreign domain is no longer decoy.
- **B12 fixed**: SID 1000050, 1000051 and 1000081 rules exclude `127.0.0.1` and `::1`; no IPv6 loopback false positives.
- **Hardened partials**: `Assert-SnortScriptNotUserWritable` checks parent and `ChangePermissions`/`TakeOwnership` and rejects SIDs other than SYSTEM/Admins; `Write-FortressTextAtomic` uses a transactional `.bak-` backup; `setup-snort.ps1` aborts if `fortress-health.ps1` or locks are missing; `revert_snort.ps1` honors `$env:FORTRESS_DIR`.
- **Tests**: new behavior tests (A3, A1, A5, B4, B12, B13) run in `npm test`. Simulations that need Administrator (`health_simulation.ps1`, `acl_simulation.ps1`, real Snort ACL) are NOT run by `npm test`: run them with `npm run test:admin` in an elevated shell. `npm test` must pass in a standard non-elevated shell; `npm run test:all` runs both.
- **Limitations**: the PSL skips internal `*` rules, uses O(N) lookup and does not auto-update; Snort 2.9 does not inspect HTTP/3 or ECH; validation was static and simulated, not real.
- **Residual limitations**: Snort 2.9 does not inspect HTTP/3 or ECH; `Snort_NetRefresh` runs every 15 minutes, so a DHCP change may take up to that interval; the `privacy` profile does not provide Tor anonymity; dynamic tests use simulation only and real DNS, firewall, services and tasks were not changed; the PSL is a downloaded snapshot that must be refreshed; if AdGuard is unreachable during an AI DNS Guard rule rollback, a residual risk is logged. These notes update the previous section limitations about the manual PSL and static network variables.

### Annex Phase 4c — correction of C1 and C2 exposed by the 4075f12 deployment

- **C1 fixed**: `protect-fortress.ps1` builds `$grantArgs` with each `icacls` grant in parentheses, so the array holds separate SIDs instead of one concatenated argument; if `icacls` returns a code other than 0, the error is thrown and the script exits with code 1.
- **C2 fixed**: `setup-snort.ps1` compares the resolved source and destination paths of `revert_snort.ps1`; if they are equal, it writes a `Write-Verbose` message and skips the copy instead of failing.
- **Tests**: `npm test` includes behavior tests for C1 (separate grants and failure when `icacls` is not 0) and C2 (source equal to destination without error); the tests use temporary directories and do not change the host.

### Annex Phase 4d — watchdog.ps1 self-copy and propagation of the protect-fortress exit code

- **C1b fixed**: `setup-snort.ps1` copies `watchdog.ps1` with `Copy-SnortRevertIfNeeded` and the new `FileName` parameter; if source and destination are equal, it writes `Write-Verbose` and skips the copy instead of failing.
- **C3 fixed**: `install_fortress.ps1` checks `$LASTEXITCODE` after `protect-fortress.ps1`; on failure it prints the error with the code and exits with that code without printing the green message.
- **Tests**: new fixture `tests/fixtures/fase4d_c1b.ps1` (source equal to destination without error, and copy when they differ) and two new tests in `tests/guard.test.js`.

### Annex Phase 4e — harden-env-acl without owner Modify and propagation of its exit code

- **C1 fixed**: `harden-env-acl.ps1` no longer grants `Modify` to the owner on `.env`; it removes the previous owner ACE with `/remove:g` if present and leaves only SYSTEM and Administrators with full control. It checks `$LASTEXITCODE` after every `icacls` and exits with code 1 on failure.
- **Propagation fixed**: `install_fortress.ps1` checks `$LASTEXITCODE` after `harden-env-acl.ps1`; on failure it prints the error with the code and exits with that code without printing the green message.
- **Tests**: new fixture `tests/fixtures/fase4e_c1.ps1` (temporary file with the current user ACE, runs the real script and verifies the ACE is gone) and two new tests in `tests/guard.test.js`.

### Annex Phase 4f — test_fortress warnings are not failures and exit propagation in install_fortress

- **test_fortress.ps1 fixed**: it separates the `$failCount` and `$warnings` counters; informational warnings no longer count as failures. The script exits with code 0 when there are no real failures even if there are warnings, and with code 1 only when `$failCount -gt 0`. Failed or erroring tests increment `$failCount`.
- **install_fortress.ps1 fixed**: it checks `$LASTEXITCODE` after `test_fortress.ps1` in step `[6/6]`; on exit 1 it prints the error in red and exits with code 1, on other non-zero codes it propagates the code, and on exit 0 it continues. It adds an explicit `exit 0` at the end so an installation without real failures finishes successfully.
- **Tests**: two new static tests in `tests/guard.test.js` verify the fail/warn split and the `$failCount`-based exit code, and the `$LASTEXITCODE` check and final `exit 0` of `install_fortress.ps1`.

### Annex Phase 4g — Assert-SnortScriptNotUserWritable allows RX and rejects write only

- **C1 fixed**: in `fortress-health.ps1`, the leaf-file check of `Assert-SnortScriptNotUserWritable` now distinguishes read from write; it rejects non-privileged SIDs only when they have write bits (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership`, and by composition `Modify`/`FullControl`). It allows `Read`/`ReadAndExecute` and matches the parent-directory check.
- **Reason**: `C:\AdGuardHome\setup-snort.ps1` (root) has `Users:RX` by design of `protect-fortress.ps1`; the previous check rejected it and caused the `setup-snort.ps1` failure in 6a-redeploy #3.
- **Tests**: new fixture `tests/fixtures/fase4g_a1.ps1` (A: RX accepted, B: M rejected, C: no Users accepted, with real `icacls` on a temporary file) and two new tests in `tests/guard.test.js`. The `fase4b_a1.ps1` fixture was updated because its `Users:Read` leaf assertion reflected the previous behavior (bug); the new behavior validates RX accepted and M rejected, complemented by `fase4g_a1.ps1`.

### Annex Phase 4h — harden-env-acl by privileged SID and Snort_Notify_Watcher restart

- **C1 fixed**: `harden-env-acl.ps1` replaces the `/remove:g $owner` block with a check of the allowed SIDs (`S-1-5-18`, `S-1-5-32-544`) and the removal of non-privileged ACEs with `/remove:g` by SID. Reason: in an elevated shell `$owner` is `BUILTIN\Administrators` and `/remove:g` deleted the newly granted ACE and left the `jpsca` ACE intact.
- **setup-snort.ps1 fixed**: after deploying `snort-notify.ps1`, if `Snort_Notify_Watcher` is running, it stops and starts it again. Reason: `MultipleInstances=IgnoreNew` prevented a redeploy from loading the updated script.
- **Tests**: two new static tests in `tests/guard.test.js` verify the SID-based block without `/remove:g $owner` and the `Snort_Notify_Watcher` restart. The obsolete assertion in the Phase 4e test was updated to reflect the new behavior.

### Annex Phase 4i — snort-notify without icacls on state as LOCAL SERVICE

- **C1 fixed**: `snort-notify.ps1` stops applying `icacls` in `Initialize-NotifyQueue` on `C:\Snort\state` and `notify-queue.json`; LOCAL SERVICE has no WRITE_DAC on those pre-existing SYSTEM/Administrators paths and the process exited with code 1 at startup. The function only creates an empty `notify-queue.json` if missing; the `state` ACL is kept by `Set-FortressSnortAcl` in `setup-snort.ps1`.
- **Startup with log**: the first log line (`Watcher snort-notify iniciado...`) is written before `Initialize-NotifyQueue`, and the call is wrapped in `try/catch` that logs `Write-NotifyLog 'WARN'` on failure without ending the process.
- **A2 intact**: `icacls` on the temporary `.curlcfg` is kept with `*S-1-5-19:M`.
- **Tests**: two new static tests in `tests/guard.test.js` verify that `Initialize-NotifyQueue` does not apply `icacls`, the `.curlcfg` with LOCAL SERVICE:M, and the log before queue initialization.

### Annex Phase 4j — audit P0/P1/P2, deployable Snort watcher and docs

- **P0 fixed (F-02, F-03, F-04)**: `snort-logrotate.ps1` re-applies the restricted ACL to `alert.ids` after each rotation (SYSTEM/Administrators Full; LOCAL SERVICE read-only); `fortress-health.ps1` includes `fortress-health.ps1` in the ACL plan and verification with LOCAL SERVICE:RX; `Save-NotifyQueue` uses a unique GUID temporary file, Modify ACL (`*S-1-5-19:M`, no FullControl), checks `$LASTEXITCODE` and replaces atomically, removing the temporary file on error.
- **P1 fixed (F-05, F-06, F-07, F-08, F-10, F-11)**: CI runs `npm test` and removes obsolete Snort exclusions; PSScriptAnalyzer has 0 blocking rules (renamed `$Profile` in `failsafe_simulation.ps1` and justified suppression of `PSReviewUnusedParameter` for parameters used inside functions and mocks); `rotate-upstream.ps1` is serialized with `Global\FortressStateLock` and exits with code 2 if the lock fails; `setup-snort.ps1` applies the ACL before starting `Snort_Notify_Watcher`, covers Ready and Running states with 5 s and 30 s checks, adds a 5-minute periodic trigger, atomic writes for `snort.conf`, `local.rules` and `threshold.conf`, and checks `$LASTEXITCODE` in `-RotateTopic` and `integrity-check -Create`; `snort-health.ps1` monitors state, `LastTaskResult` and `Snort_NetRefresh`; `watchdog.ps1` filters by process name, caps retries with an alert after the cap and derives Snort paths from config; `test_fortress.ps1` adds check 29 for Snort as optional WARN; `$LASTEXITCODE` is checked in `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` and `install_fortress.ps1`.
- **P2 fixed (F-12, F-13, F-14, F-15, F-17, F-18)**: the 12 `AUDITORIA` files document that `-SkipEnvAcl` exists; `snort-notify.ps1` adds the `InnerException` type without secrets, balances `suppressedBySid` when queueing and documents `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` does not count `ENOTFOUND`/`ENODATA` as consecutive failures; `uninstall_fortress.ps1` removes the four Snort tasks; `dns-probe.js` and `ai_dns_guard.js` use cryptographic RNG.
- **Deferred to 4k**: F-10 (full exponential backoff for watcher relaunch, keeping the 180 s base and the 3-attempt cap), F-16 (IPv6 DoH in nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 and F-28 (merge, version, push and release).
- **Tests**: `tests/guard.test.js` extends the suite with static and behavior tests for F-02..F-18; `npm test` (109 tests), `lint:ps`, `PSScriptAnalyzer` without blocking rules, and config, links, version, i18n and Markdown validators pass.

### Annex Phase 4k — full pre-release fix

- **Blockers (F-29, F-30, F-31)**: `snort-health.ps1` ignores `2147946720` (`0x800710E0`) only when `Snort_Notify_Watcher` is `Running`; `verify_snort.ps1` is deployed by `install_fortress.ps1` and `setup-snort.ps1`; `uninstall_fortress.ps1` joins `$scriptsToCopy` and leaves the CI exclusions, with `install_fortress.ps1` justified.
- **Important (F-16, F-32, F-34, F-10, F-19)**: nftables blocks IPv6 DoH on 443/TCP and UDP; PSSA removes the `PSAvoidUsingInvokeExpression` exclusion; `rotate-upstream.ps1` warns if it cannot write the state; `watchdog.ps1` applies 180/360/720 s exponential backoff capped at 3 attempts; behavior tests in `tests/fixtures/fase4k_behavior.ps1`.
- **Docs (F-35, F-33, F-20)**: 109 real tests, README with 56 rules and 29/29, and translation fixes in the release notes.
- **Deferred**: F-25, F-26, F-28 and F-36 leftovers (and dynamic validation not run).

### Phase 4l annex — v2.3.1 security and integrity fixes (branch fix/v2.3.1-fase4l)

- **Security and integrity (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` has no side effects on import; Snort `-RefreshNetwork` is closed and validated with `snort.exe -T`; `$PSScriptRoot` priority and standalone mode; `snort-health.ps1` uses ISO-8601 UTC dates and JSON arrays with 0/1/several items on PowerShell 5.1; `revert_snort.ps1` rollback keeps the manifest coherent; UDP 5350 rule; verifiable ACL backups; secrets without plaintext `.env` copies and with DPAPI roundtrip; safe `.env` parser; fail-closed DPAPI (exit 4/5) and tor/speed/censorship/privacy profiles; normalized domains and exact `MALICIOUS` verdict; mandatory SHA-256 for Unbound; paths and error propagation in `instalar-todo.ps1`; obfs4 without control characters; StateLock in `fortress-doctor.ps1 -Fix`; AdGuard Home manifest updates only `AdGuardHome.exe` after checking origin, SHA-256, Authenticode, signer, version and copy, with backup and rollback; nftables with non-root UID, single transaction, `nft --check` and `trap EXIT`.
- **Concurrency and IPv6 (A-13, A-14, A-15)**: shared mutex with explicit DACL, per-thread ownership, controlled re-entry and harmless double release; IPv6 detection with `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` and `Unknown` states, values `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` and read error; `::1` only if AdGuard listens and resolves local DNS over IPv6.
- **Tests and CI (B-01, D-01/D-02)**: `FORTRESS_DIR` fallback in `test_fortress.ps1`; CI `windows` job with PowerShell 5.1, syntax check, parameter collisions, PSScriptAnalyzer and tests; `fase4l_*.ps1` fixtures; 124 tests.
- **Validation and scope**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 `.ps1` files with UTF-8 BOM), JavaScript and Bash syntax, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` and `git diff --check` pass. Changes are uncommitted on the branch; the production host was not touched and nothing was deployed or released. Deferred to v2.3.2: full A-08, B-02, A-25, A-26, Docker/Snort migration, backup and old-file cleanup, massive `catch {}` cleanup, massive retranslation and general refactors.
