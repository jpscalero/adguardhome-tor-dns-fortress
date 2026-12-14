# Συνεισφορά στο AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Σας ευχαριστούμε για το ενδιαφέρον σας να βελτιώσετε αυτό το έργο! Δεχόμαστε συνεισφορές που εστιάζουν στην ιδιωτικότητα, την ασφάλεια DNS, τη σταθερότητα του watchdog και τον μετριασμό της λογοκρισίας.

## Κανόνες συνεισφοράς

1. **PowerShell και κωδικοποίηση**:
   - Κάθε σενάριο PowerShell (`scripts/*.ps1`) ΠΡΕΠΕΙ να αποθηκεύεται ως **UTF-8 με BOM** (`0xEF, 0xBB, 0xBF`) για συμβατότητα με Windows PowerShell 5.1 και PowerShell Core (7+).
   - Ελέγξτε τη σύνταξη με τον αναλυτή PowerShell πριν υποβάλετε PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Διατηρήστε τη φιλοσοφία **stdlib-only** κατά την εκτέλεση (χωρίς εξωτερικές εξαρτήσεις στο `package.json` για εκτέλεση).
   - Επικυρώστε τη σύνταξη με:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Χωρίς διαρροή μυστικών**:
   - Μην κάνετε ποτέ commit κωδικούς πρόσβασης, πραγματικά bcrypt hashes, ιδιωτικές IP του δικτύου σας ή κλειδιά API.
   - Χρησιμοποιήστε μεταβλητές περιβάλλοντος ή το αρχείο `config/.env.example` ως πρότυπο.

4. **Commits και PR**:
   - Χρησιμοποιήστε Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Περιγράψτε καθαρά το πρόβλημα που λύθηκε και προσθέστε δοκιμές επαλήθευσης.

## Έλεγχοι πριν ανοίξετε PR

```powershell
# 1. Σύνταξη και ανάλυση PowerShell (εκτελείται το ίδιο στο CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Μονάδες δοκιμών του sentinel (χωρίς δίκτυο ή διαπιστευτήρια)
node --test tests/

# 3. Αμετάβλητα διαμόρφωσης
python tools/validate_fortress_config.py

# 4. Πραγματικό σύνολο δοκιμών (απαιτεί διαχειριστή και μηχάνημα με εγκατεστημένο το φρούριο)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Κανόνες έργου:

- **Δεν αφαιρείται υπάρχουσα λειτουργικότητα** χωρίς αιτιολόγηση στο PR.
- Κάθε αλλαγή σε DNS, τείχος προστασίας ή προγραμματισμένες εργασίες πρέπει να τεκμηριώνει
  το σχέδιο επαναφοράς.
- Τα σενάρια PowerShell είναι καθαρό ASCII (το Windows PowerShell 5.1 αποτυγχάνει με ορισμένους
  μη-ASCII χαρακτήρες χωρίς BOM).
- Κάθε σημαντική αλλαγή προσθέτει την καταχώρισή της στο `CHANGELOG.md`.
