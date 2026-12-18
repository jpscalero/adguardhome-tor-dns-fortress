# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> Översatt sammanfattning på svenska. Fullständigt dokument på spanska/engelska: [ES](README.md) · [EN](README.en.md)

AdGuard Home + Tor är en härdad DNS-integritets- och anticensurfästning för Windows 11/10: lokalt DNS på 127.0.0.1:53, DoH över Tor SOCKS5, DNSSEC, GoodbyeDPI, AI-vakt och Snort IDS.

## Innehåll

- Ettstegsinstallation med `INSTALAR-TODO.cmd`: hämtar AdGuard Home v1.0.0 (SHA-256 och Authenticode kontrollerade), Tor Expert Bundle 16.0.4 och GoodbyeDPI 0.2.2.
- Snort 2.9.x IDS med 55 lokala regler och `GESTOR_SNORT.cmd` (12 alternativ); ntfy-aviseringar går fail-closed över Tor.
- Säkerhet: inga lösenord i kommandoraden, restriktiva ACL:er, DNS-failsafe med riktig UDP-sond och 28 tester i `scripts/test_fortress.ps1`.
- Alla ändringar 2.2.4–2.2.9 finns i [CHANGELOG.en.md](CHANGELOG.en.md).
