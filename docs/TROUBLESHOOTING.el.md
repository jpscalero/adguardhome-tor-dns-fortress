# Επίλυση προβλημάτων

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Χωρίς Internet μετά την εγκατάσταση

1. Ελέγξτε ότι ο AdGuard απάντησε:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Εκτέλεση Αποτυχίας με υπογραφή:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Αν το ημερολόγιο λέει `MODO EMERGENCIA`, το DNS είναι ήδη στο `1.1.1.1` και κανόνες
Το αντι-escape είναι κλειστό: Πήρες πίσω το δίκτυο. Δες γιατί δεν είναι ο AdGuard.
Έναρξη (`AdGuardHome.log`).

## "Θύρα 53 σε χρήση" ή AdGuard δεν ξεκινά

Αεροπειρατεία λιμένα `SharedAccess` (ICS). Ο εγκαταστάτης το εξουδετερώνει. σε οτιδήποτε
Επανενεργοποιήθηκε (ενημέρωση, σημείο κινητής πρόσβασης), επανεκκίνηση:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Προειδοποίηση: με το `SharedAccess` απενεργοποιημένο, * * Συντόμευση κινητού Windows
έργα * *. Το σήμα USB το έκανε.

## Έργα DNS αλλά `.onion` τομείς δεν

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Αν δεν υπάρχει τελικό σημείο, `torrc` δεν έχει `DNSPort`. Copia `config/torrc.template` και
Επανεκκίνηση Τορ.

## Το Tor συνδέεται αλλά η λανθάνουσα λανθάνουσα κατάσταση είναι υψηλή

Αναμενόμενο: Κάθε ψυχρή διαβούλευση διασχίζει τρία άλματα. Ελέγξτε ότι cache από
AdGuard είναι ενεργό και ότι `MaxCircuitDirtiness` δεν είναι πολύ χαμηλό (1800 s)
τη συνιστώμενη τιμή). Αν ο IAPA στραγγαλίσει τον Tor, ενεργοποιεί πλέγματα στο `torrc`.

## Ο αποστολέας δεν ξεκινά ούτε επανεκκινεί με βρόχο

Ο φύλακας δεν του δίνει πίσω αν λείπουν τα διαπιστευτήριά του. Έλεγχος:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Τυπικές αιτίες:

| Συμπτώματα κατά την καταγραφή | Αιτία | Ανάλυση |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` απουσία ή κενό | Δημιουργία `config/.env` από `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Το κλειδί λείπει. | Βάλτε το κλειδί ή `AI_MODE=off` |
| `Sin lanzador` στο `watchdog.log` | Δεν υπάρχουν αντίγραφα του `.cmd` | Εκτέλεση του εγκαταστάτη ξανά |

## Πολλές συσσωρευμένες διεργασίες `wscript.exe`

Ήταν ο κοριός της έκδοσης 1.0.0: Το watchdog ξεκίνησε μια νέα στάμνα κάθε 30 s χωρίς
Ελέγξτε αν υπάρχει κάποιος στην πτήση του. Έκδοση 2.0.0 αποτρέπει αυτό με την ανίχνευση της
Τρέχουσα στάμνα και ψύξη 5 λεπτών. Για να καθαρίσετε αυτούς που απομένουν:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Το Chrome ή το Edge αγνοεί το φιλτράρισμα

Έχουν το δικό τους DoH. Εφαρμογή πολιτικής και έλεγχος στο `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## Η σουίτα λέει AVSO στον έλεγχο δόλωμα

Αν το δόλωμα εκτοξεύτηκε από το SYSTEM, η γραμμή εντολών του δεν είναι ευανάγνωστη χωρίς ανύψωση. Είναι.
Ένα **ειδοποίηση**, δεν είναι ένα πραγματικό σφάλμα: Τρέξε τη σουίτα ως διαχειριστής.

## Θέλω να τα διορθώσω όλα.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Διατήρηση ρυθμίσεων, αρχείων καταγραφής και αντιγράφων ασφαλείας εκτός εάν προσθέσετε `-RemoveData`.

## Ο σκύλος ρολόι δεν ενημερώνει τον καρδιακό ρυθμό (Δοκιμή 13)

Εάν το `watchdog.heartbeat` έχει ώρες ή ημέρες, ελέγξτε την εργασία και την ταυτότητά του:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard τρέχει ένα `permcheck` που μπορεί να αφαιρέσει το σύστημα από τον κατάλογο ACL.
Αυτός είναι ο λόγος για τον οποίο ο παρατηρητής θα πρέπει να τρέξει με το λογαριασμό χρήστη διαχείρισης στο S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Αν το αρχείο δεν μπορεί να διαβαστεί / να γραφτεί, διορθώστε το ACL σας με μια υπερυψωμένη κονσόλα:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Μην επανακαταχωρήσετε το σκυλί ρολόι ως SYSTEM: Το ACL μπορεί να το αφαιρέσει στο
επόμενη αρχή του AdGuard.

## Wi-Fi ή IPv6 συνεχίζουν να χρησιμοποιούν το router

Εάν μια διασύνδεση διατηρεί `192.168.0.1` ή ένα IPv6 `fec0:...` DNS, το πρόβλημα δεν
Είναι στο AdGuard αλλά στις ρυθμίσεις του προσαρμογέα. Ελέγξτε όλα
διεπαφές, συμπεριλαμβανομένων εικονικών και απομακρυσμένων διεπαφών:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Σε μια υπερυψωμένη κονσόλα , εφαρμόστε ξανά το Αποτυχία:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Η σωστή κατάσταση είναι `127.0.0.1` για το IPv4 σε όλες τις διεπαφές
Χωρίς επιστροφή με διεύθυνση IP. Αν ενεργοποιηθεί η στοίβα IPv6, προσθέστε το `::1` και
Έλεγχος 17 κάνει μια πραγματική διαβούλευση με IPv6. Αν απενεργοποιηθεί από
πολιτική (`DisabledComponents=255`), δεν υπάρχει διεύθυνση IPv6 για τη ρύθμιση και
Σουίτα δέχεται IPv4 ως πλήρη κατάσταση. Λεπτομέρειες:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.el.md).

## DNS πίσω μόνο σε 127.0.0.1

Είναι η αναμενόμενη απόδοση του Failsafe `AdGuardHome_DNS_Failsafe`: Ναι.
Το AdGuard απάντησε, υιοθέτησε το `127.0.0.1` έτσι ώστε το σύστημα να μην εξαντληθεί από το DNS. Όχι.
Διαρροή ή δυσλειτουργία της δοκιμής 17.

Το `AdGuard_Block_Outbound_DNS_UDP` και
Θύρα πτέρυγας `AdGuard_Block_Outbound_DNS_TCP` 53 για **οποιοδήποτε**
πρόγραμμα (`Program=Any`) συμπεριλαμβανομένου του δρομολογητή. Αυτός είναι ο λόγος που DHCP (`192.168.0.1`) δεν
τις λύσεις· Η μόνη λειτουργική κατάσταση είναι η `127.0.0.1`. Έλεγχος με:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Το σενάριο `test-dhcp-mode.ps1` είναι μια διάγνωση: Προσωρινές απενεργοποιήσεις
DNS 53, DHCP μέτρα και **αποκατάσταση μόνο** `127.0.0.1`, κανόνες και
εργασίες. Μην το χρησιμοποιείς σαν μόνιμη διαμόρφωση. Για να διορθώσετε το σχήμα DNS
σκόπιμα χρησιμοποιεί:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

Σε αυτό το δίκτυο ο δρομολογητής απορρίπτει DNS ακόμα και με τους κανόνες off, έτσι
Το DHCP δεν λύνει. Μην ανοίξεις τη θύρα 53 και ελπίζεις να τη φτιάξεις.

## Το NetBIOS παραμένει στο 1 / 2 μετά τη σκλήρυνση

Το μητρώο είναι ήδη στο `NetbiosOptions=2`, αλλά ο προσαρμογέας μπορεί να διατηρήσει το
προηγούμενη κατάσταση μέχρι την επανεκκίνηση. `harden-network-protocols.ps1` και
Επανεκκίνηση των Windows Δεν χρειάζεται να εκτελέσετε εκ νέου τη σκλήρυνση.

## Απορρίπτεται η πρόσβαση στο φρούριο.manifest.json (δοκιμή 21)

Το μανιφέστο δεν περιέχει μυστικά και πρέπει να διαβάζεται χωρίς ανύψωση. Α
υψηλή κονσόλα:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

ανανεώνει το μανιφέστο μετά την αλλαγή σεναρίων. Διαφορετικά, δοκιμή 21 καθώς και
Αποτυχία από ξεπερασμένο χασίς.

## Κλειστό Tor: γέφυρες (`tor-bridges.ps1`)

Αν η παγίδα του Tor μπλοκαριστεί ή η έξοδος αποτύχει επίμονα:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Άφικτες καταχωρίσεις (`fortress-alerts.ps1`)

1. Έλεγχος της τρέχουσας κατάστασης (χωρίς ενδείξεις εμφάνισης):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Ελέγξτε ότι `ALERTS_ENABLED=1` είναι σε `config\.env`.
3. Η `NTFY_URL` δέχεται μόνο `https://` ή `http://127.0.0.1` / `http://localhost`
(Εξωτερικά URL HTTP απορρίπτονται για να αποφευχθεί το φιλτράρισμα του ονόματος του εξοπλισμού σε
Φυσικά).
4. Αν μια ειδοποίηση παραλείφθηκε με `rate-limited`, είναι μέσα στο παράθυρο
`ALERT_MIN_INTERVAL` (κατά προεπιλογή 300 s ανά κωδικό).

## Αντιστροφή περιστροφής (`rotate-upstream.ps1`)

Εάν οι προκλήσεις `rotate-upstream.ps1` αλλάξουν (`rolledBack=true` στο
`data\upstream-rotation.state.json`), το αντίγραφο ασφαλείας αποκαταστάθηκε αυτόματα
`.bak-rotation-*` επειδή `--check-config`, κάποια YAML ή
Το DNS αργότερα ερευνά στο `127.0.0.1:53`. Έλεγχος υποψηφίων και προσομοίωση χωρίς
γράψτε:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Μια νόμιμη ιστοσελίδα δείχνει `ERR_ADDRESS_INVALID` (p. 3) ε. ζ `netflix.com`)

Το Snort λειτουργεί σε παθητικές σελίδες IDS και **δεν** μπλοκ. Εάν ο περιηγητής εμφανίζει `ERR_ADDRESS_INVALID`, AdGuard Home ανταποκρίνεται `0.0.0.0` επειδή η υπηρεσία εμφανίζεται σε `filtering.blocked_services.ids` ή έναν κανόνα αποκλεισμού `C:\AdGuardHome\AdGuardHome.yaml`.

1. Ελέγξτε ποιος κανόνας τους μπλοκάρει στον πίνακα ιστού (`http://127.0.0.1:3000` - > *Filters - >* ή  Εγγραφή Διαβούλευσης).
2. Αποσύρετε την αντίστοιχη υπηρεσία από την  Κλειστές Υπηρεσίες και εκκαθαρίστε τα Windows DNS cache (`Clear-DnsClientCache`) και επαναφόρτωση με `Ctrl+F5`.

## `snort.exe -V` ή `SnortIDS` αποτύχει με DLs x86 ή `Npcap`

Ο επίσημος εγκαταστάτης Snort 2.9.20 Win64 περιλαμβάνει 32-bit Winpchap DLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) μέσα `C:\Snort\bin\`. Εκτέλεση `scripts\setup-snort.ps1` (ή μετακίνησή τους σε `C:\Snort\bin\legacy-x86-winpcap-bak\` και προσθήκη `C:\Windows\System32\Npcap` στο σύστημα `PATH`) χωρίς να αγγίζετε `WinDivert`.

Για να ελέγξετε ολόκληρο το σωρό με 1 κλικ, κάντε διπλό κλικ στο `COMPROBAR_SNORT.cmd` (ή `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Χρήση σε πανεπιστήμια, χώρους εργασίας και με VPN

Συνδέοντας έναν προστατευμένο εξοπλισμό με **Το Φρούριο** σε ένα θεσμικό δίκτυο (πανεπιστημιακή πανεπιστημιούπολη, *eduroam*, νοσοκομείο, γραφείο) ή συνδυάζοντας με ένα **VPN** (θεσμική ή εμπορική) εισάγει συγκεκριμένες αλληλεπιδράσεις μεταξύ των τοπικών WFP firewall, Tor / WinDivert σήραγγες και εικονικούς προσαρμοστές. Αν χάσετε το Διαδίκτυο σε αυτά τα σενάρια, εδώ είναι ένα ακριβές στρώμα διάγνωσης από κάπα.

```mermaid
flowchart TD
    Red["🏫 Πανεπιστημιακό δίκτυο / VPN"] --> Gate{"Captive portal ή αποκλεισμός Tor/53;"}
    Gate -->|"Captive portal / χωρίς προηγούμενο internet"| Fail1["⚠️ Το failsafe βλέπει ενεργό 127.0.0.1:53 TCP<br/>Δεν περνά σε EMERGENCY· το firewall αποκλείει :53 DHCP"]
    Gate -->|"Το firewall NGFW αποκλείει Tor ή UDP :53"| Fail2["⚠️ Tor 9050 ή Unbound 5335 αποκλεισμένο<br/>Η γέφυρα 5336 επιστρέφει SERVFAIL"]
    Gate -->|"VPN split-DNS ή ενεργό kill-switch"| Fail3["⚠️ failsafe/analyzer επιβάλλουν 127.0.0.1 στην κάρτα VPN<br/>Ο αποκλεισμός :53/NRPT σπάει το intranet ή το kill-switch"]
    Gate -->|"Φίλτρο HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 αποκλείει διακομιστή VPN ή WinDivert κατακερματίζει πακέτα με χαμηλό MTU"]
```

### Σενάριο 1: Διακοπή Διαδικτύου στο πανεπιστήμιο / κέντρο χρησιμοποιώντας μόνο το DNS του φρουρίου

Παρόλο που οι **και** έχουν ακόμα ενεργοποιηθεί χωρίς VPN, είναι σύνηθες να χάνεται η σύνδεση με το WiFi ή το καλώδιο ενός κέντρου για πέντε συγκεκριμένους τεχνικούς λόγους:

1. **πύλη δέσμευσης που συνδέεται με κλειστό βρόχο (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` ελέγχει εάν AdGuard είναι ζωντανός ανοίγοντας μια υποδοχή TCP σε `127.0.0.1:53` (`Test-AdGuard53`), και δεν λύνει πραγματικές περιοχές (ακριβώς για να αποφύγει ψευδώς θετική, αν μόνο ένα ανάντη αποτύχει).
   - Δεδομένου ότι το `AdGuardHome.exe` παραμένει τοπικά ενεργό, το **Failsecure δεν εισάγει το `MODO EMERGENCIA`**: διατηρεί το `127.0.0.1` στον προσαρμογέα Wi-Fi και διατηρεί ενεργοποιημένο το `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - Ο δρομολογητής της πανεπιστημιούπολης υποκλέψει ή απαιτεί τη χρήση του εσωτερικού DNS DHCP (`10.x.x.x` / `172.16.x.x`) για να ανακατευθύνει στην δικτυακή πύλη σύνδεσης και να μειώσει την κυκλοφορία στο Διαδίκτυο μέχρι την ταυτοποίηση. Αποτέλεσμα: Το Tor (`9050`) δεν μπορεί να ολοκληρώσει το *bootstrap*, `doh-tor-bridge.js` (`5336`) επιστρέφει το `SERVFAIL` και τα Windows δεν μπορούν να λύσουν την πύλη από το UDP `:53` ενώ μπλοκάρονται από το Firewall.
2. **University firewalls που μπλοκάρουν απευθείας κόμβους ή δημόσιο** Tor DoH:
   - Πολλές πανεπιστημιουπόλεις χρησιμοποιούν NFW / IPS firewalls που μπλοκάρουν τις θύρες TLS του Tor ή εκτυπώσεις (`9001`, `9030`, κατάλογοι Tor) και μπλοκάρουν τις δημόσιες εικόνες DoH.
   - Τα συμπτώματα: Τα Windows υποδεικνύουν περιορισμένη πρόσβαση ή *χωρίς* Πρόσβαση στο Internet Η `127.0.0.1:53` ακούει αλλά οι μη καλυμμένες διαβουλεύσεις λήγουν (`upstream_timeout: 5s` στο `AdGuardHome.yaml` λήγει ακόμη και πριν `12s` από τη γέφυρα `doh-tor-bridge.js`).
   - διάλυμα: ενεργοποιημένες γέφυρες **(`snowflake` ή `obfs4`)**με `scripts\tor-bridges.ps1` και χρησιμοποιήστε το προφίλ**`censorship`** (`upstream_timeout: 10s`).
3. **Επιθεώρηση TLS (θεσμικός πληρεξούσιος MITM) ή WPAD / PAC**:
   - `doh-tor-bridge.js` ισχύει αυστηρά με το πιστοποιητικό εξυπηρετητή TLS DoH τηλεχειριστήριο (`dns.quad9.net`, `cloudflare-dns.com`) από DoH μια σταθερή εικόνες σε SOCKS5. Εάν το κέντρο αναγκάζει έναν διαμεσολαβητή HTTPS με δικό του πιστοποιητικό πριν από την αναχώρηση ή παρεμβαίνει SSL χωρίς λειτουργική γέφυρα Tor, η σύνδεση TLS αποτυγχάνει.
   - Επίσης, `scripts/harden-network-protocols.ps1` θέτει `AutoDetect = 0` και `DisableWpad = 1`: εάν το κέντρο απαιτεί την αυτόματη ανακάλυψη WPAD / PAC για να δώσει έξοδο HTTP / HTTPS σε προγράμματα περιήγησης, η πλοήγηση ιστού θα μπλοκαριστεί ακόμα και αν το DNS απάντησε.
4. **Χρησιμοποιώντας `privacy` (Unbound αναδρομικό `:5335`)** προφίλ:
   - Το προφίλ `privacy` κάνει σαφείς άμεσες διαβουλεύσεις DNS (`53/UDP`) από Unbound στη ρίζα / TLD / εξουσιοδοτημένους διακομιστές. Σχεδόν όλα τα δημόσια και πανεπιστημιακά δίκτυα μπλοκάρουν την κυκλοφορία προς τη θύρα `53/UDP` που δεν πηγαίνει στο δικό τους εσωτερικό διακομιστή DNS, οδηγώντας στο συνολικό `SERVFAIL` και πίσω στο προφίλ `tor`.
5. **`GoodbyeDPI` (`WinDivert64.sys`) παρεμβολή στην NAC 802.1X ή στην αυστηρή** ΔΣΜ:
   - Εάν το κέντρο χρησιμοποιεί παρακολούθηση πρόσβασης δικτύου (*Nac*), 802.1X πύλες ή *middlebox* ευαίσθητο στο `ClientHello` TLS κατακερματισμός / χειρισμός TTL, `GoodbyeDPI` μπορεί να πάρει όλες τις συνδέσεις HTTPS κρεμασμένο (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) ακόμη και όταν λειτουργεί DNS.

### Σενάριο 2: Διακοπή Διαδικτύου χρησιμοποιώντας ένα VPN + φρούριο DNS

Όταν ενεργοποιεί a **VPN** (Πανεπιστήμιο *Cisco οποιοδήποτε πλαίσιο*, *Πάλο Άλτο GlobalProtect*, *Προσομοιωτή FortiClient*, *OpenVPN*, *Καλώδιο Guard* και ή εμπορική όπως *Μαλβάδα*, *ΠρόνονVPN*, *Κλίμακα ουράς*) ανωτέρω **Το φρούριο**μπορούν να συγκρουστούν.**επτά μηχανισμοί ταυτόχρονα** και να κόψει τόσο το ενδοδίκτυο του κέντρου όσο και το Διαδίκτυο:

1. **VPN εικονική πειρατεία προσαρμογέα από `failsafe-dns.ps1` και `fortress-analyzer.ps1`**:
   - Και οι δύο `Get-TargetAdapters` (`failsafe-dns.ps1`) ως `Get-FortressAdapters` (`fortress-analyzer.ps1`) απαριθμούν όλους τους προσαρμοστές (`Get-NetAdapter -IncludeHidden`) με IP και χωρίς όνομα `*Loopback*`, τι **περιλαμβάνει εικονική κάρτα** VPN (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Κάθε `1–2 minutos` ξαναγράφει το DNS από την εικονική διεπαφή VPN επιστρέφοντάς το στο `127.0.0.1` (και `::1`) και ενεργοποιεί εκ νέου το `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS Rupture, University Intranet και Windows NRPT κανόνες**:
   - Το Πανεπιστήμιο VPN συνήθως εγχέει ένα εσωτερικό ιδιωτικό DNS (`10.x.x.x` / `172.16.x.x`) και **NRPT** (*Πίνακας Ανάλυσης ονομάτων*) για την επίλυση εσωτερικών τομέων (`*.uni.local`, βιβλιοθήκες, πανεπιστημιούπολη) μέσω της σήραγγας.
   - Με την επιβολή `127.0.0.1` στον προσαρμογέα VPN, AdGuard στέλνει αυτά τα εσωτερικά ονόματα από Tor σε Quad9 / Cloudflare, επιστροφή `NXDOMAIN`. Και αν τα Windows προσπαθήσουν να χρησιμοποιήσουν τον πίνακα NRPT στην IP του DNS VPN από το UDP / TCP `:53`, ο κανόνας `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) τους εμποδίζει ήσυχα. Πολλοί εταιρικοί πελάτες VPN ανιχνεύουν το DNS και το **να χειρίζονται το κλείσιμο της σήραγγας ή να μπλοκάρουν ολόκληρο το δίκτυο για την ασφάλεια**.
3. **Εμπρόσθια σύγκρουση με το εμπορικό *Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - Οι πελάτες VPN με προστασία *anti-DNS-leak* με τείχος προστασίας οποιαδήποτε κυκλοφορία σε `127.0.0.1:53` ή έξω από τη σήραγγα, ενώ οι κανόνες του Φρουρίου (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) μπλοκάρουν κάθε προσπάθεια χρήσης του DNS του παρόχου VPN. Και οι δύο μπαταρίες δεν περνούν τις διαβουλεύσεις DNS: συνολική απώλεια συνδεσιμότητας (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Κλειστό από τη λίστα `HaGeZi filter_52`**:
   - Η λίστα `config/AdGuardHome.template.yaml` **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** έχει ενεργοποιηθεί από προεπιλογή. Αν ο VPN προσπαθήσει να λύσει τον τομέα της πασαρέλας του (`vpn.universidad.edu` ή εμπορικών διακομιστών) μέσω του AdGuard Home, ο εν λόγω κατάλογος μπορεί να επιστρέψει το `0.0.0.0` / `NXDOMAIN` και να αποτρέψει τη σύνδεση ή επανασύνδεση της σήραγγας.
5. **Rebuilding Tor κυκλώματα πάνω από VPN και χρονόμετρα (`5s` vs. `12s`)**:
   - Όταν σηκωθείτε ή πέσετε ο VPN αλλάζει τον πίνακα προεπιλεγμένων διαδρομών των Windows. Τα ενεργά κυκλώματα του `tor.exe` (`9050`) χάνουν τη φυσική τους πορεία και πρέπει να επαναδιαπραγματευτούν 3 *άλματα σε* από τη σήραγγα VPN. Κατά τη διάρκεια αυτών των 10-30 δευτερολέπτων - ή εάν το VPN έχει υψηλή λανθάνουσα ισχύ - το χρονικό όριο `5s` στο AdGuard (`upstream_timeout: 5s`) μειώνει τη ζήτηση πριν το `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) τελειώνει, πλημμυρίζοντας με `SERVFAIL`.
6. **Διπλός κατακερματισμός από `GoodbyeDPI` + MTU μειώνεται από VPN**:
   - Tunes όπως το WireGuard (`MTU ~1420`) ή το OpenVPN / IPsec (`MTU 1280–1380`) μειώνουν το ωφέλιμο φορτίο IP. Εάν το `GoodbyeDPI` (`WinDivert`) θραύσει το TCP ή την κεφαλίδα TTL σε μια ήδη ενσωματωμένη μεταγωγή κυκλοφορίας ή διεπαφής, οι συνεδρίες HTTPS παγώνουν μετά το διάλυμα DNS.
7. **Μια ιδιωτική σειρά με `VirtualAddrNetworkIPv4 10.192.0.0/10` από Tor**:
   - Στο `config/torrc.template`, το Tor mapia `.onion` στο `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Εάν το πανεπιστημιακό δίκτυο ή η δεξαμενή DHCP του VPN εκχωρήσουν φωτογραφίες στο ίδιο τμήμα, θα υπάρξει σύγκρουση δρομολόγησης με την τοπική κυκλοφορία / VPN.

### Ειδική διάγνωση σε πανεπιστημιακό περιβάλλον ή με VPN

Εκτέλεση αυτών των εντολών στο **PowerShell ως** Διαχειριστής για να δείτε ακριβώς τι κόβει το δίκτυο:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Πώς να λύσει και να λειτουργήσει με ασφάλεια στο πανεπιστήμιο / VPN

#### Επιλογή Α: Ζώντας με AdGuard + Tor (VPN University Split-DNS ή δίκτυο με λογοκρισία)

1. Εάν το VPN αποτύχει να συνδεθεί, ελέγξτε το Αρχείο Διαβούλευσης (`http://127.0.0.1:3000`) και προσθέστε στο *Custom Rules* μια εξαίρεση προτεραιότητας για τον τομέα VPN σας εάν το `HaGeZi filter_52` μπλοκάρει:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. Το εύρος του χρονικού ορίου ανεβαίνει με την αλλαγή στο προφίλ `censorship` (`upstream_timeout: 10s`) και, αν η πανεπιστημιούπολη μπλοκάρει το Tor άμεσα, ενεργοποιεί γέφυρες `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Εάν οι ιστοσελίδες HTTPS κρεμαστούν με ενεργοποιημένη ή eduroan VPN κατά την επίλυση DNS, προσωρινά σταματά μόνο `GoodbyeDPI` (η σήραγγα DNS για Tor παραμένει άθικτη):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Εάν το ενδοδίκτυο ή το VPN χρησιμοποιεί το εύρος `10.192.0.0/10`, `VirtualAddrNetworkIPv4` στο `%APPDATA%\tor\torrc` (ή `C:\AdGuardHome\tor\torrc`) ένα `172.16.0.0/12` και επανεκκινεί το `tor`.

#### Επιλογή Β: Καθαρός χρόνος (αιχμάλωτες πύλες, WPAD)

> **Σημαντικό:** Δεν είναι αρκετό για να τρέξει `failsafe-dns.ps1 -Restore`, επειδή `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) και `AdGuardHome_Fortress_Guard` (10 min) εργασίες θα αποκαταστήσει `127.0.0.1` και firewall κανόνες αυτόματα μετά από λίγα λεπτά.

**1. Δανεισμός του φρουρίου για την πιστοποίηση της δέσμιας πύλης ή χρήση μη συμβατών εταιρικών VPN:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Επανενεργοποιήστε ολόκληρο το φρούριο μετά την ολοκλήρωση (μετά τη διέλευση της πύλης αιχμαλωσίας ή την αποσύνδεση του VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Πρόσθετος κατάλογος πιθανών περικοπών σύνδεσης στο Internet

Εκτός από τα σενάρια πανεπιστημίων και VPN, ο ακόλουθος πίνακας καλύπτει όλες τις άλλες γνωστές αποτυχίες που είναι ικανές να εγκαταλείψουν πλήρως ή εν μέρει τον εξοπλισμό χωρίς πρόσβαση στο διαδίκτυο:

| Αιτία του Δικαστηρίου | Τυπικά συμπτώματα | Εκτεταμένη διάγνωση | Ανάλυση |
|---|---|---|---|
| **Hotel / αεροδρόμιο / τρένο σε αιχμαλωσία πύλη**| Το Wi-Fi λέει "Συνδέεται χωρίς το Διαδίκτυο" Το πρόγραμμα περιήγησης δεν ανοίγει τη σελίδα πρόσβασης HTTPS ή ιστοσελίδες. | `failsafe-dns.ps1` βλέπει `127.0.0.1:53` ζωντανός και μπλοκ UDP `:53` στο DHCP του δρομολογητή. | Για να εκτελέσετε προσωρινά το**Option B (Καθαρό Πρότυπο)** από την προηγούμενη ενότητα για να επικυρώσετε την πύλη και να ενεργοποιήσετε ξανά αργότερα. |
| **Fold Σύστημα ρολόι (NTP / CMOS / διπλή-boot)**| Σχεδόν**όλα τα πεδία** αποτυγχάνουν (`SERVFAIL`) και Tor δεν τελειώνει το bootstrap ακόμη και αν το φυσικό δίκτυο έχει μια έξοδο. | Ελέγξτε την ώρα με `Get-Date` και `w32tm /query /status`. Η Tor απορρίπτει τη συναίνεση εκτός παραθύρου και η DNSSEC (`enable_dnssec: true`) ακυρώνει τις έγκυρες υπογραφές `RRSIG`. | Συγχρονίστε χειροκίνητα (`w32tm /resync /force` ή ρυθμίσεις ώρας των Windows) και επαναφέρετε `tor` και `AdGuardHome`. |
| **Προφίλ `privacy` (Unbound `5335`) στο φίλτρο ISP / δρομολογητή `:53` που εξέρχεται** | Όταν περνάτε στο `-Profile privacy` όλη η πλοήγηση χάνεται αμέσως. Στο `tor` έλα πίσω. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` παραιτείται του χρόνου: Το δίκτυο συντομεύσεων UDP / TCP `:53` απευθείας από το Unbound. | Επιστροφή στο προφίλ `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart` (στα Αγγλικά). |
| **Δίκτυο μόνο IPv6- ή RDNSS `fec0:...` με `aaaa_disabled: true`** | Τα κινητά δίκτυα ή η πανεπιστημιούπολη διπλής στάσης εκχωρούν μόνο λειτουργικό IPv6 ή άλλο διακομιστή DHCPv6. | `Get-DnsClientServerAddress -AddressFamily IPv6` εμφανίζει σφάλματα διαδρομής του χειριστή DNS ή IPv4 στο `Get-NetRoute`. | Σε δίκτυα με μια πραγματικά εγγενή και μη λειτουργική IPv6, ελέγξτε `ClientUseIPv6` σε `torrc` και `aaaa_disabled` σε `AdGuardHome.yaml`, ή παύση με επιλογή Β. |
| **Γρήγορη Switch WiFi ↔ Ethernet / USB Dock ή** Hibernation Awaking | Μετά την επαναλειτουργία του φορητού υπολογιστή ή την κατάσχεση ενός προσαρμογέα Ethernet USB-C (`Ethernet 2`), όλα δίνουν χρονικό όριο για 30-90 s ή δεν λύνει. | `watchdog.ps1` συγχρονίζει μόνο `bind_hosts` για `Wi-Fi` και `Ethernet` πλήρη ψευδώνυμα και προηγούμενες συνεδρίες TCP / TLS Tor και `doh-tor-bridge.js` είναι κρεμασμένα. | `Restart-Service tor -Force`, επαναφορά `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` και `brave://restart` / `chrome://restart` εργασία. |
| **Γέφυρα DoH / Tor `5336` σταμάτησε ή κορεσμένα** | Η `AdGuardHome` απαντά στο `:53` TCP αλλά κάθε μη κεκαλυμμένο ερώτημα επιστρέφει `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` αποτυγχάνει ή `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` εμφανίζει διαδοχικά σφάλματα TLS / SOCKS5. | Εκτέλεση `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` ή χειροκίνητη επαναφορά `AdGuardHome_Fortress_DoHBridge`. |
| **Χειροκίνητο κλείσιμο / συντριβή του `AdGuardHome` πριν από την εκτέλεση Αποτυχία (2 λεπτά παράθυρο)** | Η πλοήγηση ξαφνικά κόπηκε μετά τη στάση του AdGuard με το χέρι. | `Get-Service AdGuardHome` είναι `Stopped` ενώ `AdGuard_Block_Outbound_DNS_UDP/TCP` παραμένει στο `Enabled=True`. | Ξεκινήστε `Start-Service AdGuardHome` ή εκτελέστε `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` αμέσως. |
| **Ασυμβατότητα με `GoodbyeDPI` με EDR, αντικείμενα ή IPS** | Το `Resolve-DnsName github.com -Server 127.0.0.1` λειτουργεί αλλά ο περιηγητής αποτυγχάνει με `ERR_CONNECTION_RESET` ή άπειρο φορτίο. | Σταματώντας την υπηρεσία `GoodbyeDPI` η σελίδα φορτώνει αμέσως. | `Stop-Service GoodbyeDPI -Force` (αν η περικοπή επιμένει με επαναφορά, ρύθμιση λειτουργίας σε λειτουργία ή διατήρηση DNS / Tor χωρίς `WinDivert`). |
| **Ψευδής επιλεκτικός αποκλεισμός (`ERR_ADDRESS_INVALID` / HaGeZi / Sentinel AI lists)** | Μία ή περισσότερες συγκεκριμένες νόμιμες τοποθεσίες σταματούν να ανοίγουν με μερική πτώση. | Σε `http://127.0.0.1:3000` (*Εγγραφή των διαβουλεύσεων*) τομέα έχει μπλοκαριστεί (`0.0.0.0` από `blocked_services` ή κανόνα `ai_dns_guard.js`). | Ξεμπλοκάρετε την υπηρεσία ή προσθέστε εξαίρεση `@@||dominio^$important` και εκτελέστε `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Ο φύλακας εισόδου του Tor πέφτει ή στραγγαλίζεται από** | Ο Tor είναι `Running` και ο `9050` ακούει αλλά ο `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` είναι κακός και κακός. | `scripts\tor-bridges.ps1 -Check` αναφέρει μόνιμη αποτυχία εξόδου ή στάσιμη παγίδα μποτών. | Περιστροφή κυκλώματος ή ενεργοποίηση `snowflake` / `obfs4` γέφυρα: `scripts\tor-bridges.ps1 -Apply snowflake -Restart` (στα Αγγλικά). |

---

## Μηδέν έλεγχος εμπιστοσύνης (ελέγξτε ότι δεν υπάρχει τίποτα λάθος)

Αν θέλετε να ελέγξετε εμπειρικά και ανεξάρτητα (πέραν `test_fortress.ps1` και `verify_snort.ps1`) ότι το τείχος προστασίας μπλοκάρει πραγματικές διαρροές σε `8.8.8.8` / `853` ότι DNSSEC απέρριψε `dnssec-failed.org` ότι Tor αλλάζει την IP εξόδου σας χωρίς να χρησιμοποιεί IPS σας, ότι `alert.ids` και ότι το Watchdog επαναλειτουργεί υπηρεσίες που έχουν χαθεί σε λιγότερο από `40 s`, μετά τις 8 δοκιμές **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.el.md)**.
