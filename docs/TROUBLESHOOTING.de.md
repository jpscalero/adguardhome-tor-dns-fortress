# 🛠️ Fehlerbehebung

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

> Übersetzte Kurzfassung auf Deutsch. Vollständiges Dokument auf Spanisch/Englisch: [ES](TROUBLESHOOTING.md) · [EN](TROUBLESHOOTING.en.md)

Häufige Probleme und sichere Wiederherstellung.

## Inhalt

- Port 53 belegt: `SharedAccess`/ICS prüfen; Details in `docs/WINDOWS_PORT_53_FIX.md`.
- DNS-Fehler: `scripts/failsafe-dns.ps1 -DryRun -Trace` prüft Dienst, UDP-Sonde und Tor-SOCKS 9050 vor jeder Regeländerung.
- Tor langsam oder blockiert: Bridges in `config/torrc` nutzen und `scripts/watchdog.ps1` neu starten.

## Nutzung in Universitäten, Firmen und mit VPN

In Universitäten, Firmen oder mit VPN schaltet der Failsafe DNS die Anti-Leak-Regeln erst nach mehreren erfolglosen UDP-Runden und Prüfung von Dienst und SOCKS 9050 frei; zurück mit `scripts/failsafe-dns.ps1 -Restore`.
