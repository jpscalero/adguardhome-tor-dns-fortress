# 🛡️ Snort IDS-integration i Windows 11

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> Översatt sammanfattning på svenska. Fullständigt dokument på spanska/engelska: [ES](SNORT_WINDOWS_INTEGRATION.md) · [EN](SNORT_WINDOWS_INTEGRATION.en.md)

Inbyggt Snort 2.9.x Win64 IDS som samexisterar med WinDivert (GoodbyeDPI) via Npcap.

## Innehåll

- 55 lokala regler i `config/local.rules` (SSH/RDP-bruteforce, skanningar, ICMP-flöden, backdoor-portar, skadliga nedladdningar); validering med `snort -T`.
- `GESTOR_SNORT.cmd` och `snort-manager.ps1` ger 12 menyval; `verify_snort.ps1` kontrollerar regler, tjänst och aviseringar.
- `snort-notify.ps1` kör fail-closed över Tor (opt-in `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`); `snort-health.ps1` och `watchdog.ps1` delar en mutex; Snort har eget arkiv `jpscalero/snort-fortress`.
