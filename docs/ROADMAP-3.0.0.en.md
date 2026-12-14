# Roadmap by version: 2.0.x → 3.0.0

[English](ROADMAP-3.0.0.en.md) · [Español](ROADMAP-3.0.0.md)

> **Provisional.** Versions and their order may change; what does not change are
> the exit criteria: a version is released when its checklist is complete and
> verified, not when a date arrives.

This document plans the work **from the last published version** to 3.0.0.
`ROADMAP.md` describes the open workstreams; this file orders them by version and
gives them acceptance criteria.

## Starting point: 2.0.1

Already on `main` and published:

- Windows: AdGuard Home + Tor (DoH over SOCKS5) + DNSSEC + GoodbyeDPI, with a
  self-healing watchdog, network failsafe, AI sentinel (`AI_MODE`) and decoy.
- Production fixes: `config/.env` ACL, `.cmd`/`.vbs` launchers, verified portable
  Node, watchdog without loops.
- Professionalization: real CI (5 jobs), release with `git archive` +
  `SHA256SUMS`, issue/PR templates, `NOTICE`, 12 unit tests, config validator.
- Docker/Linux profile of the DNS+Tor core.

Known debt when closing 2.0.1:

| Topic | Detail |
|---|---|
| Release v2.0.0 | Published with an incomplete ZIP (50/62). Superseded by 2.0.1; pending deletion. |
| Release bodies | The first two inherited the title "2.0.0"; the file is already neutral. |
| `workflow_dispatch` | The manual release uses `GITHUB_REF_NAME` = branch: it would generate `fortress-main.zip`. |
| Dependabot | 4 action PRs open, CI green, unmerged. |

## Versioning policy

| Change | Version |
|---|---|
| Fix without behaviour or configuration change | **patch** (2.0.x) |
| New compatible functionality (script, check, optional profile) | **minor** (2.x.0) |
| Changes the configuration format, the scripts' contract or the installation model | **major** (3.0.0) |

Additional rules: nothing is removed without a documented migration path; every
new feature ships with its check in `scripts/test_fortress.ps1` or its test in
`tests/`.

## Summary

| Version | Goal | Exit criterion |
|---|---|---|
| **2.0.2** | Close the release's operational debt | Reliable manual release, v2.0.0 withdrawn, correct notes |
| **2.1.0** | Network and Tor hardening | Recursive profile, assisted bridges, external alerts |
| **2.2.0** | Observability without telemetry | Local panel and metrics, all on loopback |
| **2.3.0** | Real test coverage | Pester + VM integration + idempotent installer |
| **3.0.0** | Linux parity and stable contract | Unified config, systemd, signed releases and SBOM |

---

## 2.0.2 — Release debt (patch)

- [x] `workflow_dispatch` with a mandatory `version` input: it validates that the
      tag exists, checks out that tag and **refuses** to package a branch.
- [x] Release body generated from `docs/RELEASE-NOTES.md` + a
      `# Fortress DNS <tag>` header computed in the workflow (not written by hand).
- [x] Delete the `v2.0.0` release: **manual pending** with
      `gh release delete v2.0.0` (requires repository permissions).
- [ ] Merge or close the Dependabot PRs after reviewing each action's changelog
      (requires GitHub access).
- [x] CI job verifying that the release ZIP contains **every** versioned file
      (`git archive` vs `unzip -Z1`).

**Done when:** a release launched manually over `v2.0.1` produces the same ZIP and
the same checksum as the automatic one, and only one release is published.

## 2.1.0 — Network and Tor hardening (minor)

- [x] **Recursive profile with `unbound`**: resolve from the root without
      delegating to Quad9/Cloudflare. `-Profile privacy|speed|censorship` switch in
      the installer; `privacy` enables local `unbound`, `speed` keeps parallel DoH.
      **Brought forward to 2.0.2.**
- [x] **Local protocol hardening**: LLMNR, NetBIOS over TCP/IP, WPAD and SMBv1
      disabled with reversible state and `-Undo`. **Brought forward to 2.0.3.**
- [x] **Assisted bridges**: script that detects Tor blocking (bootstrap timeout)
      and offers obfs4/snowflake with `--verify-config` before applying
      (`scripts/tor-bridges.ps1`).
- [x] **Verified upstream rotation**: before switching resolvers, test the answer
      and DNSSEC; if it fails, keep the previous one
      (`scripts/rotate-upstream.ps1`).
- [x] **External alerts**: notification via `ntfy`/Telegram when the pipeline
      falls, Tor rotates circuit or the failsafe enters emergency mode (opt-in,
      with the webhook URL in `.env` and no query data;
      `scripts/fortress-alerts.ps1`).
- [x] Anti-leak rules for the Linux profile (`nftables`) equivalent to the Windows
      ones, with `--dry-run` and `--check`
      (`scripts/linux/nftables-fortress.sh`).

**Done when (2.1.0 evidence):** suite expanded to 27 checks (check 24 validates
`PROFILE=privacy` with no third parties; checks 25–27 validate opt-in alerts,
direct/bridged Tor exit and drift-free rotation), rotation verified on a
temporary copy with `--check-config` and rollback, alerts validated against a
local HTTP listener for `ntfy` and a Telegram mock with rate-limiting
(`ALERT_MIN_INTERVAL`), and `nftables` validated with `bash -n` and
`--dry-run --tor-uid`. Not verified on this host: live `privacy` (Unbound not
installed) and live external Telegram delivery.

## 2.2.0 — Observability without telemetry (minor)

- [ ] **Static local panel** (`dashboard/index.html`) served on loopback: latency,
      hits, Tor state, latest sentinel alert. No external requests, no CDN, no
      remote fonts.
- [ ] **Metrics exporter** in Prometheus format written by the watchdog
      (`data/metrics.prom`), consumable only from `127.0.0.1`.
- [ ] Configurable rotation and retention of `watchdog.log`, `failsafe.log`,
      `ai_guard.log` and configuration backups (today: accumulated `.bak` files).
- [ ] `scripts/fortress-status.ps1` command that summarizes everything in one table
      to paste into an issue.

**Done when:** the panel works with the network disconnected and generates no
outbound connection (verifiable in `Get-NetTCPConnection`).

## 2.3.0 — Real test coverage (minor)

- [ ] **Pester** for the PowerShell scripts: failsafe (all three branches), `.env`
      ACL, installer and uninstaller `-DryRun`.
- [ ] **Idempotent installer**: running it twice does not duplicate tasks, rules or
      launchers (automatic test on a clean VM).
- [ ] **VM integration**: a Windows image in CI that installs the fortress, runs
      the 23-check suite and publishes the result.
- [ ] Docker profile tests with `docker compose config` in CI (without starting
      containers) and `AdGuardHome.yaml` validation with the real binary.

**Done when:** the integration suite runs on every PR and the installer passes the
double-execution test.

## 3.0.0 — Linux parity and stable contract (major)

### Unified configuration

- [ ] Replace the three templates (`AdGuardHome.template.yaml`,
      `torrc.template`, `docker/AdGuardHome.yaml`) with a single
      `fortress.yaml` + generator (`tools/render_config.js`) that produces each
      platform's configuration.
- [ ] **Migrator** `tools/migrate_to_v3.ps1` that reads the current configuration
      and generates the equivalent `fortress.yaml`, with a prior backup.
- [ ] Schema versioning (`schema_version` of its own) and validation in CI.

### Operating system parity

- [ ] Native Linux without Docker: `systemd` units for watchdog and failsafe,
      `nftables` rules and checks equivalent to the Windows suite.
- [ ] Raspberry Pi / OpenWrt as a whole-network resolver (DHCP, guest VLAN,
      per-device DNS).
- [ ] Explicitly document which features are Windows-only and why.

### Supply chain

- [ ] **Signed** releases (cosign/sigstore) in addition to `SHA256SUMS`.
- [ ] **SBOM** (CycloneDX) generated in the workflow and attached to the release.
- [ ] Binary integrity verification (`AdGuardHome.exe`, `tor.exe`) against the
      vendor-published hash, not just the local hash.
- [ ] Script that checks for new AdGuard Home and Tor versions and opens an issue
      automatically.

### Contract

- [ ] Stable, documented interfaces for the scripts (parameters, exit codes,
      files they write).
- [ ] Deprecation policy: warning during a full minor before removing any option;
      the `.vbs` files remain as compatible wrappers.
- [ ] `docs/UPGRADE-3.0.md` with the path from 2.x.

**Done when:** a clean installation on Windows and another on Linux produce the
same verifiable behaviour, the releases are signed and there is a tested upgrade
guide from 2.0.x.

---

## Out of scope for 3.0.0 (and why)

| Idea | Reason |
|---|---|
| Desktop graphical interface (GUI) | Duplicates AdGuard's panel without adding security; high maintenance. |
| Blocking QUIC/UDP 443 | Breaks YouTube and much of the modern web. |
| Double VPN over Tor | Adds latency without improving real anonymity. |
| Mobile app | The goal is the home network; the client adds no privacy. |
| Purpose-trained AI model | Cost and bias with no measurable gain over heuristics + hash. |

## How this document is updated

1. Every release moves its block to `CHANGELOG.md` and marks it here as done.
2. If a task changes version, the reason is noted in the commit.
3. Dates are not promised: ordering is by dependencies and impact.
