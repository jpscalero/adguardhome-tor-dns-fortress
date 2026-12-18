# 🛠️ Felsökning

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

> Översatt sammanfattning på svenska. Fullständigt dokument på spanska/engelska: [ES](TROUBLESHOOTING.md) · [EN](TROUBLESHOOTING.en.md)

Vanliga problem och säker återställning (fullständig guide i [TROUBLESHOOTING.en.md](TROUBLESHOOTING.en.md)).

## Innehåll

- Port 53 upptagen: kontrollera `SharedAccess`/ICS; se `WINDOWS_PORT_53_FIX.md`.
- DNS-fel: `scripts/failsafe-dns.ps1 -DryRun -Trace` kontrollerar tjänst, UDP-sond och Tor SOCKS 9050 innan regler ändras.
- Tor långsamt eller blockerat: använd broar i `config/torrc` och starta om `scripts/watchdog.ps1`.

## Användning på universitet, på jobbet och med VPN

På universitet, arbetsplatser eller med VPN öppnar failsafe DNS anti-läckagereglerna först efter flera misslyckade UDP-rundor och kontroll av tjänst och SOCKS 9050; återställ med `scripts/failsafe-dns.ps1 -Restore`.
