# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> Μεταφρασμένη σύνοψη στα ελληνικά. Πλήρες έγγραφο στα ισπανικά/αγγλικά: [ES](README.md) · [EN](README.en.md)

Το AdGuard Home + Tor είναι ένα θωρακισμένο οχυρό ιδιωτικότητας DNS και κατά της λογοκρισίας για Windows 11/10: τοπικό DNS στο 127.0.0.1:53, DoH μέσω Tor SOCKS5, DNSSEC, GoodbyeDPI, φύλακας AI και Snort IDS.

## Περιεχόμενο

- Εγκατάσταση ενός βήματος με `INSTALAR-TODO.cmd`: λήψη AdGuard Home v1.0.0 (έλεγχος SHA-256 και Authenticode), Tor Expert Bundle 16.0.4 και GoodbyeDPI 0.2.2.
- Snort 2.9.x IDS με 55 τοπικούς κανόνες και `GESTOR_SNORT.cmd` (12 επιλογές)· οι ειδοποιήσεις ntfy λειτουργούν fail-closed μέσω Tor.
- Ασφάλεια: κανένας κωδικός στη γραμμή εντολών, περιοριστικά ACL, failsafe DNS με πραγματικό έλεγχο UDP και 28 δοκιμές στο `scripts/test_fortress.ps1`.
- Όλες οι αλλαγές 2.2.4–2.2.9 αναφέρονται στο [CHANGELOG.en.md](CHANGELOG.en.md).
