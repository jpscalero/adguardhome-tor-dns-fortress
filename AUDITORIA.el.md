# 🔍 Έλεγχος ασφαλείας

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> Μεταφρασμένη σύνοψη στα ελληνικά. Πλήρες έγγραφο στα ισπανικά/αγγλικά: [ES](AUDITORIA.md) · [EN](AUDITORIA.en.md)

Αποτελέσματα του πλήρους ελέγχου της έκδοσης 2.2.8 και οι διορθώσεις στην 2.2.9.

## Περιεχόμενο

- Κρίσιμο: το `snort-notify.ps1` έκανε σιωπηλή επιστροφή σε `https-direct` όταν αποτύγχανε το Tor (διαρροή πραγματικής IP) και ο εγκαταστάτης λάμβανε δυαδικά χωρίς έλεγχο hash.
- Διορθώθηκε: υποχρεωτικό fail-closed Tor, καρφίτσες SHA-256/Authenticode, χωρίς κωδικούς CLI, προστασία ACL, ανεκτικό failsafe με σόντα UDP και 6,5 s.
- Ποιότητα: ενοποίηση διπλών scripts Snort, 4 σπασμένοι σύνδεσμοι, 0 αποκλειστικές προειδοποιήσεις PSSA και 12 γλώσσες σε 21 οικογένειες εγγράφων.
