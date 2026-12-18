# 🔍 Sicherheitsaudit

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> Übersetzte Kurzfassung auf Deutsch. Vollständiges Dokument auf Spanisch/Englisch: [ES](AUDITORIA.md) · [EN](AUDITORIA.en.md)

Ergebnisse der vollständigen Prüfung von Release 2.2.8 und deren Behebung in 2.2.9.

## Inhalt

- Kritisch: `snort-notify.ps1` leitete bei Tor-Ausfall still auf `https-direct` um (echte IP-Leckage) und der Installer lud Binärdateien ohne Hashprüfung.
- Behoben: fail-closed Tor-Pflicht, SHA-256/Authenticode-Pins, keine CLI-Passwörter, ACL-Schutz, toleranter Failsafe mit UDP-Sonde und 6,5 s Timeout.
- Qualität: doppelte Snort-Skripte konsolidiert, 4 defekte Links korrigiert, 0 blockierende PSSA-Warnungen und 12 Sprachen in 21 Dokumentfamilien.
