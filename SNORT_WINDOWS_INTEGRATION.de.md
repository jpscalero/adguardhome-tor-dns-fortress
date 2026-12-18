# 🛡️ Snort IDS Integration unter Windows 11

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> Übersetzte Kurzfassung auf Deutsch. Vollständiges Dokument auf Spanisch/Englisch: [ES](SNORT_WINDOWS_INTEGRATION.md) · [EN](SNORT_WINDOWS_INTEGRATION.en.md)

Nativer Snort 2.9.x Win64 IDS-Schutz, der mit WinDivert (GoodbyeDPI) über Npcap koexistiert.

## Inhalt

- 55 lokale Regeln in `config/local.rules` (SSH/RDP-Bruteforce, Scans, ICMP-Flood, Backdoor-Ports, Malware-Downloads); Validierung mit `snort -T`.
- `GESTOR_SNORT.cmd` und `snort-manager.ps1` bieten 12 Menüoptionen; `verify_snort.ps1` prüft Regeln, Dienst und Benachrichtigungen.
- `snort-notify.ps1` arbeitet fail-closed über Tor (opt-in `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`); `snort-health.ps1` und `watchdog.ps1` teilen ein Mutex; Snort hat ein eigenes Repository `jpscalero/snort-fortress`.
