# 🛠️ Αντιμετώπιση προβλημάτων

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

> Μεταφρασμένη σύνοψη στα ελληνικά. Πλήρες έγγραφο στα ισπανικά/αγγλικά: [ES](TROUBLESHOOTING.md) · [EN](TROUBLESHOOTING.en.md)

Συχνά προβλήματα και ασφαλής επαναφορά (πλήρης οδηγός στο [TROUBLESHOOTING.en.md](TROUBLESHOOTING.en.md)).

## Περιεχόμενο

- Πόρτα 53 κατειλημμένη: ελέγξτε `SharedAccess`/ICS· δείτε το `WINDOWS_PORT_53_FIX.md`.
- Σφάλματα DNS: το `scripts/failsafe-dns.ps1 -DryRun -Trace` ελέγχει υπηρεσία, σόντα UDP και Tor SOCKS 9050 πριν αλλάξει κανόνες.
- Αργό ή μπλοκαρισμένο Tor: χρησιμοποιήστε γέφυρες στο `config/torrc` και επανεκκινήστε το `scripts/watchdog.ps1`.

## Χρήση σε πανεπιστήμια, εταιρείες και με VPN

Σε πανεπιστήμια, εταιρείες ή με VPN το failsafe DNS ανοίγει τους κανόνες anti-leak μόνο μετά από αρκετούς αποτυχημένους γύρους UDP και έλεγχο υπηρεσίας και SOCKS 9050· επαναφορά με `scripts/failsafe-dns.ps1 -Restore`.
