# Roadmap

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Plan by version with exit criteria: [ROADMAP-3.0.0.en.md](ROADMAP-3.0.0.en.md).

What is done lives in `CHANGELOG.md`. Here only what is **missing**, ordered by
real impact and with its reason.

## Phase 5 — Independence from third parties

- [x] **Recursive profile with `unbound`**: resolve from the root without
      delegating to Quad9/Cloudflare. Implemented in `config/unbound.conf.template`
      and `scripts/setup-unbound.ps1` (loopback, DNSSEC, no query log).
- [x] **Profile selector** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` rewrites the upstream block with backup,
      validation and rollback.
- [x] **Scheduled upstream rotation** with verification that the new one answers
      before switching (`scripts/rotate-upstream.ps1`, DNSSEC + rollback, opt-in
      via `UPSTREAM_ROTATION=1`).

## Phase 6 — Observability without telemetry

- [ ] Static local panel (HTML + JSON) with latency, hits, Tor state and the
      latest sentinel alerts.
- [ ] Metrics exporter for Prometheus (local only, no egress).
- [x] Alerts via `ntfy`/Telegram when the pipeline falls or Tor rotates circuit
      (`scripts/fortress-alerts.ps1`, opt-in, no query data).

## Phase 7 — Test coverage

- [ ] Pester tests for the PowerShell scripts (failsafe, ACL, `-DryRun`
      installer).
- [ ] Integration tests in a Windows VM with a simulated network.
- [ ] Verification that `install_fortress.ps1` is idempotent (running it twice
      must not duplicate tasks or rules).

## Phase 8 — Scope

- [ ] Real Linux parity: `systemd` units for watchdog and failsafe, without Docker.
- [ ] Raspberry Pi / OpenWrt support as a whole-network resolver.
- [ ] Router guide: DHCP, guest VLAN and per-device DNS.

## Discarded ideas (and why)

- **Blocking QUIC/UDP 443**: breaks YouTube and much of the modern web.
- **Double VPN over Tor**: adds latency without improving real anonymity.
- **Obfuscating the sentinel traffic**: adds nothing if `aggregate` mode already
  avoids sending the domain.
