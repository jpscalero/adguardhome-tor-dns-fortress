# Plan rozwoju

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> Plan według wersji z kryteriami wyjścia: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

To, co zrobione, jest w `CHANGELOG.md`. Tutaj tylko to, czego **brakuje**, według rzeczywistego wpływu i z uzasadnieniem.

## Faza 5 — Niezależność od stron trzecich

- [x] **Profil rekurencyjny z `unbound`**: rozwiązywanie od korzenia bez delegowania do
      Quad9/Cloudflare. Zaimplementowano w `config/unbound.conf.template` i
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, bez logu zapytań).
- [x] **Selektor profilu** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` przepisuje blok upstreamów z
      kopią zapasową, walidacją i rollbackiem.
- [x] **Zaplanowana rotacja upstreamów** z weryfikacją, że nowy odpowiada
      przed zmianą (`scripts/rotate-upstream.ps1`, DNSSEC + rollback,
      opt-in z `UPSTREAM_ROTATION=1`).

## Faza 6 — Obserwowalność bez telemetrii

- [ ] Statyczny panel lokalny (HTML + JSON) z opóźnieniem, trafieniami, stanem Tora i
      ostatnimi alertami sentinela.
- [ ] Eksporter metryk dla Prometheusa (tylko lokalnie, bez wyjścia).
- [x] Alerty przez `ntfy`/Telegram, gdy pipeline padnie lub Tor zmieni obwód
      (`scripts/fortress-alerts.ps1`, opt-in, bez danych zapytań).

## Faza 7 — Pokrycie testami

- [ ] Testy skryptów PowerShell z Pester (failsafe, ACL, instalator
      `-DryRun`).
- [ ] Testy integracyjne w maszynie wirtualnej Windows z symulowaną siecią.
- [ ] Weryfikacja, że `install_fortress.ps1` jest idempotentny (dwukrotne
      uruchomienie nie może duplikować zadań ani reguł).

## Faza 8 — Zakres

- [ ] Rzeczywista parzystość z Linuksem: jednostki `systemd` dla watchdog i failsafe, bez Dockera.
- [ ] Wsparcie Raspberry Pi / OpenWrt jako resolvera całej sieci.
- [ ] Przewodnik po routerze: DHCP, VLAN gości i DNS na urządzenie.

## Odrzucone pomysły (i dlaczego)

- **Blokowanie QUIC/UDP 443**: psuje YouTube i dużą część nowoczesnego internetu.
- **Podwójny VPN przez Tor**: dodaje opóźnienie bez poprawy rzeczywistej anonimowości.
- **Ukrywanie ruchu sentinela**: nic nie daje, jeśli tryb `aggregate` już zapobiega
  wysyłaniu domeny.
