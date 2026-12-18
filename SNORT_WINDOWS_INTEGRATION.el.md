# 🛡️ Ενσωμάτωση Snort IDS στα Windows 11

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> Μεταφρασμένη σύνοψη στα ελληνικά. Πλήρες έγγραφο στα ισπανικά/αγγλικά: [ES](SNORT_WINDOWS_INTEGRATION.md) · [EN](SNORT_WINDOWS_INTEGRATION.en.md)

Εγγενές Snort 2.9.x Win64 IDS που συνυπάρχει με WinDivert (GoodbyeDPI) μέσω Npcap.

## Περιεχόμενο

- 55 τοπικοί κανόνες στο `config/local.rules` (brute force SSH/RDP, σαρώσεις, ICMP flood, πόρτες backdoor, κακόβουλες λήψεις)· επικύρωση με `snort -T`.
- `GESTOR_SNORT.cmd` και `snort-manager.ps1` προσφέρουν 12 επιλογές· το `verify_snort.ps1` ελέγχει κανόνες, υπηρεσία και ειδοποιήσεις.
- Το `snort-notify.ps1` λειτουργεί fail-closed μέσω Tor (opt-in `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`)· `snort-health.ps1` και `watchdog.ps1` μοιράζονται mutex· το Snort έχει δικό του αποθετήριο `jpscalero/snort-fortress`.
