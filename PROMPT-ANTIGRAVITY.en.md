# Prompt for Antigravity — Full repository remediation

[English](PROMPT-ANTIGRAVITY.en.md) · [Español](PROMPT-ANTIGRAVITY.md)

Copy and paste the block below as is into Antigravity (open it in the root folder
of the `adguardhome-tor-dns-fortress` repository). The prompt is self-sufficient:
it includes context, prioritized tasks, acceptance criteria and a verification
plan.

---

## ROLE

Act as a **senior DevOps engineer and DNS security specialist**, with command of
AdGuard Home, Tor, PowerShell 5.1/7, Node.js 18+ and GitHub Actions. Your mission
is the full remediation of the repository according to the audit in `AUDITORIA.md`
(project root). Work with a production mindset: every change must be verifiable,
reversible and documented.

## CONTEXT

- Repository: `https://github.com/jpscalero/adguardhome-tor-dns-fortress` — local DNS fortress for Windows 11/10: AdGuard Home + Tor SOCKS5 + GoodbyeDPI + AI sentinel (Node.js) + decoy traffic generator + self-healing watchdog.
- The full audit is in `AUDITORIA.md`. Read it entirely before touching anything: it contains the exact evidence of each problem with lines and execution tests.
- Target audience: technical Windows users who run the installer with a dual privacy + anti-censorship purpose. All user-facing text is in Spanish; code and technical comments in English.

## GOALS BY PRIORITY

### BLOCK 1 — Critical fixes (blocking)

**T1. Repair the encoding of every `.ps1` (audit C1)**
- Convert `scripts/install_fortress.ps1`, `scripts/watchdog.ps1` and `scripts/test_fortress.ps1` to UTF-8 **with BOM**.
- Verify with the PowerShell 5.1 parser that every file parses without errors:
  ```powershell
  $t=$null; $e=$null
  [System.Management.Automation.Language.Parser]::ParseFile($f, [ref]$t, [ref]$e)
  ```
- Acceptance criterion: zero parse errors on PS 5.1 and PS 7, with intact content (only the encoding changes, not the text).

**T2. Real Tor in the DNS flow (C2)**
- In `config/AdGuardHome.template.yaml`, replace the direct DoH upstreams with AdGuard Home's explicit proxy format (supported since v0.107.20):
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
- Keep `http_proxy` (filter updates through Tor) and add a comment explaining the difference between `http_proxy` (updates) and the per-upstream proxy (DNS traffic).
- Bootstrap (`bootstrap_dns`) must keep literal IPs (9.9.9.9, 149.112.112.112) because the SOCKS proxy cannot resolve bootstrap hostnames: remove the `https://` entries from bootstrap if any exist, or keep them only if AdGuard documents support for them.
- Acceptance criterion: no DoH upstream without a proxy; valid YAML; documentary comment present.

**T3. Remove the `ServiceDll` mutation (C3)**
- In `scripts/install_fortress.ps1`, delete the line that writes `ServiceDll = ipnathlp.dll.disabled` and any reference to it.
- In `docs/WINDOWS_PORT_53_FIX.md`, remove the "Neutralization of the Background Driver" section and add a "Reversibility" section: how to restore `ServiceDll` to `%SystemRoot%\System32\ipnathlp.dll` and why the mutation is no longer recommended.
- Acceptance criterion: the installer no longer touches `ServiceDll`; the docs document rollback.

**T4. Safe watchdog: allowlist in port 53 arbitration (C4)**
- In `scripts/watchdog.ps1` (section 2.5), before `Stop-Process`, check the binary of the process that owns the port:
  - Allowed without killing: `dnsched`, `svchost` (service `dnscache`), `wslhost`, `wslrelay`, processes with `AdGuardHome` in the name.
  - Only force stop if the binary resides in `System32\ipnathlp.dll` (known ICS hijacker) or if the `SharedAccess` service is running and the PID belongs to its svchost.
  - In any other case: log with PID, name and binary path, and `continue` without killing.
- Acceptance criterion: no unconditional `Stop-Process`; decision documented in the log.

### BLOCK 2 — Reliability

**T5. Robust HTTP client in the sentinel (C5)**
- In `scripts/ai_dns_guard.js`, refactor `aghRequest` and `askGemini`:
  - `res.on('aborted', ...)` listener that destroys the request.
  - `req.on('error')` and `req.on('timeout')` already exist; make sure every path calls `req.destroy()` and leaves no dangling sockets.
  - Use `http.Agent({ keepAlive: false, maxSockets: 4 })` and close it in `process.on('SIGINT'/'SIGTERM')`.
- Acceptance criterion: `node --check` OK; no evident socket leaks; graceful shutdown.

**T6. Tor ready for circuit rotation (C7)**
- In `config/torrc.template`:
  - `MaxCircuitDirtiness 1800` (previously 180).
  - Add `ControlPort 127.0.0.1:9051` with a comment on how to generate `HashedControlPassword` (`tor --hash-password`).
  - Add a comment per directive explaining the "why" of each non-default value.
- In `scripts/watchdog.ps1`, add an optional `Invoke-TorNewNym` function (SIGNAL NEWNYM through an authenticated ControlPort) that only runs if `TOR_CONTROL_PASSWORD` is defined in the environment. Without the variable, it is silently skipped.
- Acceptance criterion: torrc with comments; optional rotation working and documented.

**T7. Watchdog resilient to silent deaths (M4)**
- Wrap the body of the `while` in a `try/catch` that records the error and continues.
- Add a heartbeat: every cycle writes `watchdog.heartbeat` with a timestamp; if the watchdog starts and detects a heartbeat older than 10 minutes, it writes a "missed cycle" warning.
- Acceptance criterion: an exception does not kill the loop; heartbeat working.

**T8. Decoy with initial verification and variation (M6 + M7)**
- In `scripts/decoy_dns.js`:
  - On startup, check that `127.0.0.1` resolves (query `wikipedia.org`); if it fails, retry with exponential backoff (5s→10s→20s, max 5 attempts) and then enter degraded mode (log only, no queries) until the watchdog relaunches it.
  - Mix the academic pool with varied popular domains: add a second `POPULAR_DOMAINS` array (20-30 domains from news, streaming, shopping, sports) and choose 70% from the academic pool / 30% from the popular one, rotating the seed hourly.
- Acceptance criterion: no error flood if AGH is down; diversified pool.

### BLOCK 3 — CI and repository

**T9. Real and complete CI (M1 + M2)**
- Commit the existing `.github/workflows/main.yml` workflow (it is only in the working tree now; on `origin/main` it is empty) and extend it:
  - `bom-check` job: fails if any `scripts/*.ps1` lacks a BOM (reads the first 3 bytes and checks for `EF BB BF`).
  - `secrets-history` job: step with `gitleaks/gitleaks-action@v2` scanning the whole history.
  - `validate-code` job: keep `node --check` + PowerShell parser (also add PS 7 via `shell: pwsh`).
  - `config-integrity` job: keep YAML validation of the templates.
- Acceptance criterion: workflow on the remote, README badge green after the push.

**T10. Package metadata (M11)**
- `package.json`: add `"engines": { "node": ">=18" }`, a `"postinstall"` script that prints a warning to run the installer as admin (it does not run it automatically), and `"repository"`/`"bugs"`/`"homepage"` pointing to the repo.

**T11. Wiki submodule (M13 + M14)**
- Decision: register `wiki/` as an official submodule:
  ```
  git submodule add https://github.com/jpscalero/adguardhome-tor-dns-fortress.wiki.git wiki
  ```
- If that breaks something, accepted alternative: delete the local copy and document in the `README` that the wiki lives only on GitHub.

**T12. Documentation without duplication (M15 + M16 + M17)**
- Create `CHANGELOG.md` (Keep a Changelog format) with entries for every fix in this remediation.
- In `README.md`, add a "⚠️ Known risks" section: WinDivert/GoodbyeDPI can trigger anti-cheats and corporate EDRs; Tor slows DNS resolution (~200-800ms on the first query); the blocked TLDs (`.zip`, `.mov`) can break very rare legitimate sites.
- The canonical Mermaid diagram stays in `docs/ARCHITECTURE.md`; the README links to it instead of duplicating it.

### BLOCK 4 — Tools

**T13. Parameterize tools/ (M8 + M10)**
- `tools/*.js`: replace the hardcoded `C:\AdGuardHome` with `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`.
- `launchers/*.vbs`: compute the script path relative to the location of the `.vbs` itself (use `WScript.ScriptFullName` + `FileSystemObject`), without hardcoding `C:\AdGuardHome`.
- `build_master_fortress.js`: make it idempotent — if the source file does not exist, a clear error; if it exists, generate output verifying that the resulting YAML parses (use `js-yaml` as a devDependency or basic indentation validation).
- Acceptance criterion: no hardcoded paths outside the defaults; tools runnable from any directory.

## CONSTRAINTS

1. **Do not break what works**: `watchdog.ps1` and `test_fortress.ps1` must keep parsing and running identically on PS 7 apart from the requested fixes.
2. **Do not touch the filter lists or `user_rules`** of the template: they are the author's product decisions.
3. **Do not introduce npm runtime dependencies** (the project is stdlib-only on purpose). `devDependencies` allowed only for build tools.
4. **Atomic commits** per block, Conventional Commits format in neutral Spanish (`fix(installer): ...`, `feat(tor): ...`, `docs(audit): ...`).
5. Every modified file must keep the existing comment style and structure.

## VERIFICATION PLAN (run it at the end and paste the output in your reply)

```powershell
# 1. PS 5.1 and PS 7 syntax
Get-ChildItem scripts/*.ps1 | ForEach-Object {
  $t=$null; $e=$null
  [System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$t, [ref]$e)
  "$($_.Name): $($e.Count) errors"
}
# 2. JS syntax
Get-ChildItem scripts/*.js, tools/*.js | ForEach-Object { node --check $_.FullName }
# 3. Valid YAML
python3 -c "import yaml; yaml.safe_load(open('config/AdGuardHome.template.yaml'))"
# 4. BOM present
Get-ChildItem scripts/*.ps1 | ForEach-Object {
  $b = [System.IO.File]::ReadAllBytes($_.FullName)[0..2]
  "$($_.Name): BOM=$([System.Text.Encoding]::UTF8.GetString($b) -eq [char]0xFEFF)"
}
# 5. Local gitleaks (if installed)
gitleaks detect --source . -v --redact
# 6. Project suite on a machine with the fortress deployed
powershell -File scripts/test_fortress.ps1
```

## DELIVERABLES

1. All files fixed according to T1-T13.
2. New `CHANGELOG.md` with every change.
3. Updated `AUDITORIA.md`: mark every finding as `[FIXED]` with the commit that resolves it.
4. Full output of the verification plan.
5. Final executive summary: what was fixed, what remains pending and why.

Start by reading `AUDITORIA.md` in full, then the affected files, and run the
blocks in order (1 → 4). If something requires a product decision (not a technical
one), stop and ask instead of assuming.
