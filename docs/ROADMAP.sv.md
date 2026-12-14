# Färdplan

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Plan per version med utgångskriterier: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Det som är gjort finns i `CHANGELOG.md`. Här bara det som **saknas**, efter verklig påverkan och med skäl.

## Fas 5 — Oberoende av tredje part

- [x] **Rekursiv profil med `unbound`**: lösa från roten utan att delegera till
      Quad9/Cloudflare. Implementerat i `config/unbound.conf.template` och
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, utan frågelogg).
- [x] **Profilväljare** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` skriver om upstream-blocket med
      säkerhetskopia, validering och rollback.
- [x] **Schemalagd upstream-rotation** med kontroll att den nya svarar
      före bytet (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in med `UPSTREAM_ROTATION=1`).

## Fas 6 — Observerbarhet utan telemetri

- [ ] Statisk lokal panel (HTML + JSON) med latens, träffar, Tor-status och
      senaste larm från sentineln.
- [ ] Metrikexportör för Prometheus (endast lokalt, utan utgående trafik).
- [x] Larm via `ntfy`/Telegram när pipelinen faller eller Tor byter krets
      (`scripts/fortress-alerts.ps1`, opt-in, utan frågedata).

## Fas 7 — Testtäckning

- [ ] Tester av PowerShell-skripten med Pester (failsafe, ACL, installeraren
      `-DryRun`).
- [ ] Integrationstester i en virtuell Windows-maskin med simulerat nätverk.
- [ ] Kontroll att `install_fortress.ps1` är idempotent (två körningar
      får inte duplicera uppgifter eller regler).

## Fas 8 — Omfattning

- [ ] Verklig Linux-paritet: `systemd`-enheter för watchdog och failsafe, utan Docker.
- [ ] Stöd för Raspberry Pi / OpenWrt som resolver för hela nätverket.
- [ ] Routerguide: DHCP, gäst-VLAN och DNS per enhet.

## Förkastade idéer (och varför)

- **Blockera QUIC/UDP 443**: bryter YouTube och en stor del av moderna webben.
- **Dubbel VPN över Tor**: ökar latensen utan att förbättra den verkliga anonymiteten.
- **Dölja sentinelns trafik**: hjälper inte om läget `aggregate` redan undviker att
  skicka domänen.
