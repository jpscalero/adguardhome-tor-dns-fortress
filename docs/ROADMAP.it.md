# Roadmap

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Piano per versioni con criteri di uscita: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Ciò che è fatto è nel `CHANGELOG.md`. Qui solo ciò che **manca**, in ordine di impatto reale e con il motivo.

## Fase 5 — Indipendenza da terze parti

- [x] **Profilo ricorsivo con `unbound`**: risolvere dalla radice senza delegare a
      Quad9/Cloudflare. Implementato in `config/unbound.conf.template` e
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, senza log delle query).
- [x] **Selettore di profilo** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` riscrive il blocco degli upstream con
      backup, validazione e rollback.
- [x] **Rotazione pianificata degli upstream** con verifica che il nuovo risponda
      prima del cambio (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in con `UPSTREAM_ROTATION=1`).

## Fase 6 — Osservabilità senza telemetria

- [ ] Pannello locale statico (HTML + JSON) con latenza, hit, stato di Tor e
      ultimi avvisi della sentinella.
- [ ] Esportatore di metriche per Prometheus (solo locale, senza uscita).
- [x] Avvisi via `ntfy`/Telegram quando la pipeline cade o Tor cambia circuito
      (`scripts/fortress-alerts.ps1`, opt-in, senza dati delle query).

## Fase 7 — Copertura dei test

- [ ] Test degli script PowerShell con Pester (failsafe, ACL, installer
      `-DryRun`).
- [ ] Test di integrazione su macchina virtuale Windows con rete simulata.
- [ ] Verifica che `install_fortress.ps1` sia idempotente (eseguirlo due
      volte non deve duplicare attività o regole).

## Fase 8 — Ambito

- [ ] Parità Linux reale: unità `systemd` per watchdog e failsafe, senza Docker.
- [ ] Supporto di Raspberry Pi / OpenWrt come resolver di rete completa.
- [ ] Guida router: DHCP, VLAN ospiti e DNS per dispositivo.

## Idee scartate (e perché)

- **Bloccare QUIC/UDP 443**: rompe YouTube e buona parte del web moderno.
- **Doppia VPN su Tor**: aggiunge latenza senza migliorare l'anonimato reale.
- **Oscurare il traffico della sentinella**: non serve se la modalità `aggregate` evita già
  di inviare il dominio.
