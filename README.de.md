# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> Übersetzte Kurzfassung auf Deutsch. Vollständiges Dokument auf Spanisch/Englisch: [ES](README.md) · [EN](README.en.md)

AdGuard Home + Tor ist eine gehärtete DNS-Privatsphäre- und Anti-Zensur-Festung für Windows 11/10: lokales DNS auf 127.0.0.1:53, DoH über Tor SOCKS5, DNSSEC, GoodbyeDPI, KI-Wächter und Snort IDS.

## Inhalt

- Ein-Schritt-Installation mit `INSTALAR-TODO.cmd`: lädt AdGuard Home v1.0.0 (SHA-256 und Authenticode signiert von Adguard Software Limited), Tor Expert Bundle 16.0.4 und GoodbyeDPI 0.2.2.
- Snort 2.9.x IDS mit 55 lokalen Regeln und `GESTOR_SNORT.cmd` (12 Optionen); ntfy-Benachrichtigungen laufen fail-closed über Tor.
- Sicherheit: keine Passwörter in der Kommandozeile, restriktive ACLs, DNS-Failsafe mit echter UDP-Prüfung und 28 Tests in `scripts/test_fortress.ps1`.
- Alle Änderungen 2.2.4–2.2.9 stehen im [CHANGELOG.en.md](CHANGELOG.en.md).
