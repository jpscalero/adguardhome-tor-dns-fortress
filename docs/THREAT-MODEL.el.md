# 🔐 Μοντέλο Απειλών και Πίνακας STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Προστατευόμενα Κρίσιμα Στοιχεία

| Στοιχείο | Τοποθεσία | Εφαρμοσμένη προστασία | Επιπτώσεις σε παραβίαση |
| :--- | :--- | :--- | :--- |
| **Διαπιστευτήρια πίνακα AdGuard** | `C:\AdGuardHome\config\.env` | Κρυπτογράφηση Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administrators` χωρίς `Users`/AppContainer | Πλήρης έλεγχος φιλτραρίσματος και DNS upstreams |
| **Bearer Token API Fortress XDR** | `C:\FortressXDR\config\api.token` | 256-bit CSPRNG, μόνο `127.0.0.1:18443`, σύγκριση σταθερού χρόνου (`hmac.compare_digest`) | Τοπική πρόσβαση σε τηλεμετρία ή έγχυση ψευδών ερωτημάτων |
| **HMAC Salts (DNS Guard και XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256-bit εφήμερα/τοπικά· κανένα domain σε απλό κείμενο δεν αποθηκεύεται σε cache/περιστατικά | Αντιστροφή hashes domains μέσω λεξικού |
| **Μοντέλα ONNX και GGUF (XDR)** | `C:\FortressXDR\models\` | Υποχρεωτικό fail-closed μανιφέστο SHA-256 (`xdr_integrity.py`) | Δηλητηρίαση ετυμηγοριών ή κακόβουλη εκτέλεση |
| **Μυστικό topic `ntfy` Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL ανά πεδίο (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Μη εξουσιοδοτημένη λήψη μεταδεδομένων ειδοποιήσεων IDS |
| **Querylog και ζωντανή κατάσταση** | RAM (`AdGuardHome`), `data/` | `querylog` 1 ώρα στη RAM, `statistics` 24 ώρες, περιοριστική ACL σε `data/` και `logs/` | Κατάρτιση προφίλ συνηθειών περιήγησης |
| **Ταυτότητα δικτύου (δημόσια IP)** | Εκτός host | Σήραγγα Tor 3 αλμάτων + `IsolateSOCKSAuth` + αποκλεισμός άμεσου DoT/DoQ/DoH | Άμεση συσχέτιση ταυτότητας από τον ISP ή τον επιλυτή |

---

## Προφίλ Αντιπάλων και Πραγματικά Αντίμετρα

| Αντίπαλος | Δυνατότητες | Ενεργές άμυνες στην v3.0.0 |
| :--- | :--- | :--- |
| **ISP με DPI / Λογοκρισία** | Επιθεώρηση DNS `:53`, αποκλεισμός SNI/IP, κατάληψη NXDOMAIN | DoH μέσω Tor (`5336 -> 9050`), *EDNS0 Padding* 128 B, DNSSEC, GoodbyeDPI και γέφυρες `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Επιλυτής DNS τρίτων** | Καταγραφή και κατάρτιση προφίλ ερωτημάτων | Προφίλ `tor` χωρίς IP χρήστη (εναλλαγή κυκλωμάτων)· προφίλ `privacy` με **αναδρομικό Unbound** χωρίς τρίτους |
| **Τοπικό κακόβουλο λογισμικό χωρίς προνόμια** | Ανάγνωση αρχείων, παράκαμψη DNS σε κυριολεκτική IP, DGA, beaconing, έγχυση RWX | ACLs χωρίς `Users`/`S-1-5-21-...`, αποκλεισμός WFP `:53`/`:853`/IP DoH, AI DNS Sentinel (18 σήματα), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) και Snort (76 κανόνες) |
| **Επιτιθέμενος στο LAN** | Σάρωση Nmap, brute force SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | Απενεργοποιημένα LLMNR/NetBIOS/WPAD/SMBv1, εισερχόμενο firewall σε εσωτερικές θύρες και Snort IDS 76 κανόνων με ειδοποίηση μέσω Tor |
| **Prompt Injection μέσω domains/logs** | Παραποιημένα ονόματα DNS, `cmdline` ή User-Agents για εξαπάτηση του LLM 8B | Αυστηρή απομόνωση `<<< >>>` στο `xdr_llm_orchestrator.py`, επιβεβλημένο σχήμα JSON, συναίνεση με **Συνήγορο του Διαβόλου** και `DRY_RUN=1` εξ ορισμού |
| **Κακόβουλο λογισμικό με προνόμια Διαχειριστή** | Τροποποίηση σεναρίων, διακοπή υπηρεσιών ή κανόνων | Ανάκτηση `sc failure`, Watchdog + Φύλακας + Αναλυτής, μανιφέστο SHA-256 + Authenticode. **Δεν είναι ανίκητο** (δείτε [LIMITS.el.md](LIMITS.el.md) και Roadmap v4.0–v5.0) |

---

## Συνοπτικός Πίνακας STRIDE / LINDDUN

| Κατηγορία | Συγκεκριμένη απειλή | Υλοποιημένο αντίμετρο | Επαλήθευση |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Κατάληψη DNS/WPAD/LLMNR στο LAN ή πλαστογράφηση απάντησης DNS | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Αλλοίωση σεναρίων `.ps1`, μοντέλων ONNX/GGUF ή `AdGuardHome.exe` | ACLs χωρίς `Users` και υπολειμματικά SID, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Σιωπηλή διαγραφή αρχείων καταγραφής ή διακοπή αισθητήρων | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, περιστρεφόμενο `alert.ids` | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Διαρροή ερωτημάτων DNS, `.onion`, μυστικών CLI ή πραγματικής IP στο `ntfy` | Failsafe fail-closed, DPAPI, εφήμερα αρχεία χωρίς μυστικά CLI, `snort-notify.ps1` fail-closed μέσω Tor, HMAC hashes με salt | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Κατάληψη θύρας 53 (`SharedAccess`), πτώση κυκλωμάτων Tor ή διαρροή VRAM | `IcsDnsEnabled=0`, κλιμακωτός Watchdog v3.1, φραγμένο cooldown `doh-tor-bridge.js`, καθαρισμός ορφανών `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Εγγραφή σε σενάρια που εκτελούνται από εργασίες `SYSTEM` ή `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, εκκαθάριση υπολειμματικών ACE στα `Grant-Acl` και `Set-FortressPathAcl`, `ControlPort` με `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Ιδία Επιφάνεια Επίθεσης του Έργου

1. **Προγραμματισμένες εργασίες υπό `SYSTEM`:** απαιτούν απόλυτη ακεραιότητα του φακέλου εγκατάστασης· μετριάζεται με προστατευμένες ACLs χωρίς κληρονομικότητα, εκκαθάριση μη προνομιούχων SIDs και εξέλιξη προς `AllSigned` + λογαριασμούς `NT SERVICE` (Issue `#29`).
2. **Θύρες loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** προσβάσιμες μόνο από `127.0.0.1` και αποκλεισμένες στο εισερχόμενο firewall· το XDR API (`18443`) απαιτεί 256-bit Bearer token και το `ControlPort` (`9051`) απαιτεί cookie.
3. **Εξάρτηση από εξωτερικά δυαδικά:** το `descargar-componentes.ps1` κλειδώνει hashes SHA-256 και επικυρώνει Authenticode· το `fortress-xdr` επικυρώνει το SHA-256 κάθε μοντέλου `.onnx` και `.gguf` πριν από τον συμπερασμό.

---

## Υποθέσεις και Εκτός Πεδίου Εφαρμογής

- **Υποθέσεις:** ο υπολογιστής δεν είναι παραβιασμένος σε επίπεδο πυρήνα/UEFI κατά την εγκατάσταση, ο λογαριασμός διαχειριστή ανήκει αποκλειστικά στον κάτοχο και το ρολόι συστήματος είναι αξιόπιστο για DNSSEC/TLS.
- **Εκτός πεδίου εφαρμογής στην v3.0.0:** ανωνυμία έναντι ιστοτόπων όπου ο χρήστης συνδέεται με προσωπικό λογαριασμό, παγκόσμιος αντίπαλος με συσχέτιση άκρου-προς-άκρο σε ολόκληρο το δίκτυο Tor, ή κακόβουλο λογισμικό με προνόμια πυρήνα (αντιμετωπίζεται εν μέρει στον Οδικό Χάρτη v4.0 WFP και v5.0 Hyper-V Whonix· δείτε [LIMITS.el.md](LIMITS.el.md)).
