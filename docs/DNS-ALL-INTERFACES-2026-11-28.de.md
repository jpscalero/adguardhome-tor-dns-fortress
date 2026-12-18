# 🌐 DNS auf allen Schnittstellen

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

> Übersetzte Kurzfassung auf Deutsch. Vollständiges Dokument auf Spanisch/Englisch: [ES](DNS-ALL-INTERFACES-2026-11-28.md) · [EN](DNS-ALL-INTERFACES-2026-11-28.en.md)

Änderung vom 28.11.2026: AdGuard Home lauscht auf allen lokalen Schnittstellen.

## Inhalt

- Der Dienst bindet an 127.0.0.1:53 und die LAN-Adresse; Firewall-Regeln beschränken LAN-Zugriffe.
- Der Watchdog prüft die Bindung und stellt sie bei Bedarf wieder her.
