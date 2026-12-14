# Roadmap

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Plan nach Versionen mit Exit-Kriterien: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Was erledigt ist, steht in `CHANGELOG.md`. Hier nur das, was **fehlt**, nach realer Wirkung und mit Begründung.

## Phase 5 — Unabhängigkeit von Dritten

- [x] **Rekursives Profil mit `unbound`**: von der Wurzel auflösen, ohne an
      Quad9/Cloudflare zu delegieren. Implementiert in `config/unbound.conf.template` und
      `scripts/setup-unbound.ps1` (Loopback, DNSSEC, ohne Abfrageprotokoll).
- [x] **Profilauswahl** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` schreibt den Upstream-Block mit
      Sicherung, Validierung und Rollback neu.
- [x] **Geplante Upstream-Rotation** mit Prüfung, ob der neue Upstream antwortet,
      bevor gewechselt wird (`scripts/rotate-upstream.ps1`, DNSSEC + Rollback,
      Opt-in mit `UPSTREAM_ROTATION=1`).

## Phase 6 — Beobachtbarkeit ohne Telemetrie

- [ ] Statisches lokales Panel (HTML + JSON) mit Latenz, Hits, Tor-Status und
      letzten Sentinel-Warnungen.
- [ ] Metrik-Exporter für Prometheus (nur lokal, ohne Ausgabe).
- [x] Warnungen über `ntfy`/Telegram, wenn die Pipeline ausfällt oder Tor den Circuit wechselt
      (`scripts/fortress-alerts.ps1`, Opt-in, ohne Abfragedaten).

## Phase 7 — Testabdeckung

- [ ] Tests der PowerShell-Skripte mit Pester (Failsafe, ACL, Installer
      `-DryRun`).
- [ ] Integrationstests in einer Windows-VM mit simuliertem Netzwerk.
- [ ] Prüfung, dass `install_fortress.ps1` idempotent ist (zweimal ausführen darf
      Aufgaben und Regeln nicht duplizieren).

## Phase 8 — Umfang

- [ ] Echte Linux-Parität: `systemd`-Units für Watchdog und Failsafe, ohne Docker.
- [ ] Unterstützung von Raspberry Pi / OpenWrt als vollständiger Netzwerk-Resolver.
- [ ] Router-Leitfaden: DHCP, Gast-VLAN und DNS pro Gerät.

## Verworfene Ideen (und warum)

- **QUIC/UDP 443 blockieren**: bricht YouTube und einen großen Teil des modernen Webs.
- **Doppel-VPN über Tor**: erhöht die Latenz, ohne die echte Anonymität zu verbessern.
- **Den Sentinel-Verkehr verschleiern**: bringt nichts, wenn der Modus `aggregate` bereits
  den Domainversand verhindert.
