# Παρακολούθηση και διόρθωση του φρουρίου - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Έκδοση πακέτου: `2.0.4`.**

## Αποτέλεσμα

Η πλήρης σουίτα ολοκληρώθηκε σε **23 / 23 προηγμένα** δοκιμές μετά τη διόρθωση
Αποτυχημένα ACL, Heartbeat, NetBIOS και ισχυρά τεστ DNS.

- **Πριν από:** 20 / 23.
- **μετά:** 23 / 23.
- Σύστημα DNS **:** `127.0.0.1` (AdGuard Home).
- **Internet: Λειτουργεί** μέσω AdGuard / Tor `example.com` επιλύει.
- Υπηρεσίες **:** AdGuard Home, Tor SOCKS5 `9050`, DNS εγγενές στην Tor `5350`,
DoH `5336` γέφυρα και ενεργό σκυλί ρολόι.
- Μανιφέστο **:** 38 αρχεία, αναγεννημένα και ευανάγνωστα.
- **NetBIOS / SMBv1:** απενεργοποιημένο μια επαναφορά παραμένει εκκρεμής για
Η αλλαγή του NetBIOS παραμένει πλήρως αποτελεσματική.

> **Σημαντική σημείωση DNS:** στην αρχή αυτού του γύρου ο προσαρμογέας
> Το Ethernet είχε ήδη το `127.0.0.1` ως DNS. Προσπαθούσε να επιστρέψει στο DHCP.
> σέβονται την κατάσταση της μη χειροκίνητης ρύθμισης DNS, αλλά αποτυγχάνουν
> (`AdGuardHome_DNS_Failsafe`) εκ νέου εφαρμογή και, επιπλέον, κανόνες
> `AdGuard_Block_Outbound_DNS_UDP/TCP` θύρα μπλοκ 53 για **οποιαδήποτε**
> πρόγραμμα. με DHCP, το σύστημα παρέμεινε χωρίς ανάλυση. με `127.0.0.1`
> έργα. Το `127.0.0.1` διατηρήθηκε για να αποφευχθεί το σπάσιμο του Διαδικτύου. Δεν άφησε ένα
> νέες ρυθμίσεις: Ήταν η προϋπάρχουσα κατάσταση που διατηρεί το Failsecure.

## Βασική γραμμή

Αρχική εφαρμογή:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

Η πρόσβαση απορρίφθηκε επίσης καθώς διάβαζαν `edition-hardening.report.json` και
`fortress.manifest.json` από λογαριασμό χρήστη.

## ριζικά αίτια και διορθώσεις

### 1. Παλαιός καρδιακός παλμός (Δοκιμή 13)

**Αιτία: Ο σκύλος του** διοικήθηκε ως `SYSTEM`. `permcheck` του AdGuard
Το σπίτι αφαιρεί την καταχώρηση του `SYSTEM` από τον κατάλογο ACL μετά την έναρξη, έτσι
Ότι η διαδικασία σταμάτησε να γράφει `watchdog.heartbeat`. Επιπλέον, το έργο
Η `AdGuardHome_Fortress_Watchdog` κρατήθηκε.

Διορθωτικό **:** (στα Αγγλικά)

- Watchdog και Guardian Εγγραφή με `ARCKANGEL\jpsca` λογαριασμό με
`LogonType = S4U` και `RunLevel = Highest`, όχι ως `SYSTEM`.
- `watchdog.heartbeat` έγινε ιδιοκτησία του ομίλου Διαχειριστές και
γράψτε στους Διαχειριστές και διαβάστε στους χρήστες διατηρώντας
γράψτε για το SYSTEM.
- Επανέναρξη Watchdog Heartbeat ελέγχεται σε 10 s και στη συνέχεια 3 s στην τελική σουίτα.

### 2. Απόρριψη πρόσβασης στο μανιφέστο και αναφορά (δοκιμή 21)

**Αιτία:** Η διάγνωση JSON είχε ACL που δεν περιλαμβάνει ανάγνωση για
`BUILTIN\Usuarios` Η σουίτα τρέχει χωρίς ανύψωση.

Διορθωτικό **:** (στα Αγγλικά)

- `takeown /A` και `icacls` με Sids (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) και `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` και
`watchdog.heartbeat`.
- Αναπτύχθηκε με αρχεία `integrity-check.ps1 -Create` 38.
- Το μανιφέστο και η αναφορά μπορούν να διαβαστούν χωρίς ανύψωση.

### 3. Υπόλοιπο NetBIOS (δοκιμή 22)

**Αιτία:** η Hardening δεν ήταν σε θέση να ολοκληρώσει επειδή
`network-hardening.state.json` δεν είχε καμία εγγραφή για τους διαχειριστές.

Διορθωτικό **:** (στα Αγγλικά)

- Η κατάσταση ACL διορθώθηκε και εκτελέστηκε
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` με έξοδο 0.
- Fitted LLMNR, WPAD, NetBIOS σε TCP / IP (1 προσαρμογέα) και SMBv1 server.
- Σκουλαρίκια **:** Επανεκκίνηση για να έχουν NetBIOS και SMBv1 εντελώς
Στρατιωτικό προσωπικό Το καθεστώς εγγραφής είναι ήδη σωστό.

### 4. Εύθραυστες δοκιμές DNS (δοκιμές 4, 5, 6 και 18)

**Αιτία:** Η σουίτα χρησιμοποίησε `Resolve-DnsName -QuickTimeout` και
`nslookup -port`, είναι αναξιόπιστα σε όλες τις εκδόσεις των Windows και θα μπορούσε
να δώσει ψευδώς θετική ή απόφραξη.

Διορθωτικό **:** (στα Αγγλικά)

- Οι έλεγχοι χρησιμοποιούν `Test-FortressDnsQuery` `fortress-health.ps1`:
πραγματική διαβούλευση DNS, σαφή χρονικό όριο, ρητή θύρα και RCODE.
- Η δοκιμή 5 (`.onion`) και η δοκιμή 6 (NXDOMAIN) χρησιμοποιούν τον ίδιο καθετήρα.
- Η δοκιμή 18 χρησιμοποιεί τον καθετήρα κατά της θύρας 5335 / 5336, χωρίς να βασίζεται σε `nslookup`.
- Δοκιμή 17 επιστρέφει **WARN** εάν το DNS είναι αυτόματο: Αυτή είναι η ενεργοποίηση.
Τελική εκκρεμότητα, όχι αποτυχία του φρουρίου. με `127.0.0.1` επιστρέφει OK.
- Επανεξέταση ψευδώς θετικών: Δοκιμή 1 / 3 απορριφθέντες δεσμοί εκτός loopback
Η δοκιμή 2 απαιτεί να επιβεβαιωθεί `IsTor` με 3 επαναληπτικές και χρονικό όριο 15 s (πρώτο
Το κύκλωμα Tor μπορεί να διαρκέσει λίγο) Δοκιμή 14 απαιτεί μια ενεργή δοκιμή Failsafe 16
ειδοποίησε αν το Hash στερείται δοκιμής 19 προειδοποιεί εάν φύλακας / κηδεμόνας είναι
Απενεργοποιημένη δοκιμή 21 δείχνει εάν `integrity-check.ps1` παραμένει.

### 5. Φρουρός και φύλακας ως σύστημα

**Αιτία:** AdGuard ACL αφαιρεί το σύστημα Ο φύλακας και το ρολόι θα μπορούσε
τρέχει από την άδεια για να γράψετε σύνδεση / Heartbeat.

Διορθωτικό **:** (στα Αγγλικά)

- `watchdog.ps1` και `install_fortress.ps1` εγγραφές εργασίες με τους χρήστες
προς το παρόν (S4U, Highest) όταν δεν εκτελούνται ως SYSTEM.
- Η Guardian διατηρεί τη λογική της ανύψωσης, αλλά δεν αναγκάζει πλέον το σύστημα σε
τακτική εγκατάσταση.
- Ο καρδιακός παλμός γράφεται στην αρχή κάθε κύκλου Χωρίς αποτυχία εγγραφής
Σταματήστε το σκυλί ρολόι.

### 6. `repair-system.ps1` αλλάζει DNS χωρίς προειδοποίηση

**Αιτία: Το σενάριο** προσάρτησε το `127.0.0.1` σε όλους τους προσαρμοστές IPv4 κάθε φορά
Αυτό έγινε. Αυτός ήταν ο λόγος που η Ethernet παρέμεινε χειροκίνητη μετά
Μια αποκατάσταση στο DHCP.

Διορθωτικό **:** (στα Αγγλικά)

- Νέα παράμετρος `-SetSystemDns`. Χωρίς αυτό, το σενάριο **δεν παίζει το** DNS και να αφήσει
Ένα μήνυμα στο ημερολόγιο.
- Η τελική ενεργοποίηση πρέπει να είναι ρητή:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Ο εγκαταστάτης συνεχίζει να ρυθμίζει το `127.0.0.1` ως μέρος της εγκατάστασης. Αυτό είναι δικό του.
Η αναμενόμενη συμπεριφορά του φρουρίου.

### 7. Το αυτόματο DNS δεν είναι εφικτό με κανόνες αντι-αποφυγής.

Στοιχεία **:** μετά `Set-DnsClientServerAddress -ResetServerAddresses`,
Η διεπαφή παρέμεινε σε `192.168.0.1` και DHCP ενεργοποιημένη αλλά:

- Ο `Resolve-DnsName example.com` πέρασε την ώρα του αναμονής.
- Ο `Resolve-DnsName example.com -Server 192.168.0.1` πέρασε επίσης το χρόνο του.
- Ο `Resolve-DnsName example.com -Server 9.9.9.9` πέρασε επίσης το χρόνο του.
- `Resolve-DnsName example.com -Server 127.0.0.1` επέστρεψε
  `104.20.23.154`.
- Η καταγραφή του Failsafe εμφανίζεται στις 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

Το `AdGuard_Block_Outbound_DNS_UDP` και
`AdGuard_Block_Outbound_DNS_TCP` έχουν `Program = Any`, `RemoteAddress = Any`
Και `RemotePort = 53` μπλοκάρουν όλα τα DNS αλλά το loopback που παρακολουθεί ο AdGuard.
Γι' αυτό η λειτουργική κατάσταση είναι `127.0.0.1`. Το Failsafe
`AdGuardHome_DNS_Failsafe` (εκτός από `AdGuardHome_Fortress_Failsafe`, ότι
Επαναλάβετε κάθε λίγα λεπτά.

Απόφαση **:** δεν απενεργοποιεί ότι Failsafe ή ανοικτή θύρα 53 χωρίς αναθεώρηση
Η προστασία της ιδιωτικής ζωής θα άφηνε το σύστημα χωρίς ανάλυση ή θα επέτρεπε διαρροή.

### 8. Δοκιμή DHCP ελέγχου (17: 48)

`test-dhcp-mode.ps1` εκτελέστηκε με αυτόματη αποκατάσταση στο `finally`:

- Ο `AdGuardHome_DNS_Failsafe`, ο Φύλακας και ο Φρουρός έχουν σταματήσει.
- Το `AdGuard_Block_Outbound_DNS_UDP/TCP` απενεργοποιήθηκε προσωρινά.
- Το Ethernet παρέμεινε στο DHCP με το DNS `192.168.0.1`.
- Το TCP 53 του Roulter απάντησε `True`, αλλά οι διαβουλεύσεις με το DNS ήταν
Η **απέρριψε την** (`REFUSED`).
- Το σύστημα και το HTTPS απέτυχαν. το σενάριο αποκατέστησε κανόνες, εργασίες και
`127.0.0.1` αμέσως.
- Ο χρήστης ενέκρινε ρητά την τελική κατάσταση `127.0.0.1`.

Συμπέρασμα: ο δρομολογητής δεν προσφέρει χρησιμοποιήσιμο DNS· Το DHCP δεν μπορεί να λύσει στο
Αυτό το δίκτυο χωρίς αλλαγή του δρομολογητή ή δυνατότητα άμεσης δημόσιας DNS. Η πολιτεία
`127.0.0.1` είναι το εγκεκριμένο και μόνο λειτουργικό.

## Αλλαγές χώρου αποθήκευσης

| Φικέρο | Αλλαγή |
|---|---|
| `scripts/test_fortress.ps1` | Δοκιμές 1 / 3 / 14 / 16 / 19 / 21 χωρίς ψευδώς θετικό Τίμιο WRNA στο Δοκιμαστικό 17 |
| `scripts/watchdog.ps1` | Guardian με το χρήστη S4U όταν δεν είναι το σύστημα επαληθευμένο υπάρχον καρδιακό παλμό |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` και `set-adguard-upstreams.js` ρολόι με το χρήστη S4U |
| `scripts/repair-system.ps1` | Ενοποιημένο: ACL, κανόνες εισερχόμενα 3000 / 9050, εργασίες S4U, σκλήρυνση, DNS και πολλαπλή. `-SetSystemDns` σταθερό `127.0.0.1` Χωρίς τη σημαία δεν αγγίζει το DNS |
| `scripts/test-dhcp-mode.ps1` | DHCP διάγνωση με αυτόματη αποκατάσταση δεν είναι μια τακτική εκτέλεση |
| `docs/VERIFICACION-2026-11-28.md` | Το έγγραφο αυτό |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Παραπομπές και διάγνωση |

Αντίγραφα που αναπτύχθηκαν στο `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` και `repair-system.ps1`. Τα έμπλαστρα
μόνο η χρήση απομακρύνθηκε· DHCP διάγνωση ζει μόνο στο χώρο αποθήκευσης και δεν
αντίγραφα στο τρέξιμο.

## Τελικές αποδείξεις

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

Η Σουίτα επιστρέφει τώρα **εξέταση 0 μόνο αν `$passed -eq $total`**. Οποιαδήποτε
`FAILED` ή `WARN` παραγωγής **EXIT 1** έτσι ώστε CI ή ένα σενάριο δεν μπορεί
Παίξτε ως επιτυχία μια ελλιπή σουίτα. Το `repair-system.ps1` βγαίνει επίσης
με το **EXIT 1** αν το AdGuard δεν λύσει μετά την επισκευή.

Εντολή αναπαραγωγής:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Αναχώρηση αποθηκεύεται στο [test-final-20261128.txt](test-final-20261128.txt) και στο
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Όρια και επόμενα βήματα

1. **Επανεκκίνηση Windows** για την ολοκλήρωση NetBIOS / SMBv1. Η σουίτα ήδη διαβάζει.
σωστή κατάσταση, αλλά ο προσαρμογέας μπορεί να διατηρήσει το NetBIOS μέχρι την επανεκκίνηση.
2. **Μην τρέχετε** `test-dhcp-mode.ps1` κατά τη χρήση: απενεργοποιημένος
Προσωρινοί κανόνες για τη μέτρηση της DHCP. Είναι αυτόματο...
Αλλά αυτό δεν είναι σενάριο παραγωγής. Το τελικό DNS θα οριστεί σκόπιμα
με `repair-system.ps1 -SetSystemDns`.
3. **Μην απενεργοποιήσετε το `AdGuardHome_DNS_Failsafe`** χωρίς εναλλακτικό σχέδιο: Αυτό είναι δικό του.
Αυτό κρατά το DNS στο `127.0.0.1` καθώς το AdGuard απαντά.
4. **Σύνδεση AdGuard:** `C:\AdGuardHome\AdGuardHome.log` διατηρεί τις εισόδους
Παλιά και επί του παρόντος υπηρεσία δεν γράφει εκεί Δεν επηρεάζει τη σουίτα. Εάν
απαιτούν τη διάγνωση υπηρεσιών, αναθεώρηση των ρυθμίσεων `log.file`.
5. **GitHub:** δημοσιεύθηκε στο `main` υποκατάστημα του
`github.com/jpscalero/adguardhome-tor-dns-fortress` με το
2.0.4. Καμία ετικέτα δεν δημιουργήθηκε ή κυκλοφόρησε αυτόματα.

## Αποθετήριο και δημοσίευση

- Συνταξιοδότηση: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, υποκατάστημα `main`).
- Κατάσταση: δημοσιεύθηκε στο `main` με τη δέσμευση της έκδοσης 2.0.4. περιλαμβάνει
προηγούμενες αλλαγές στο φρούριο που εκκρεμούσαν στο δέντρο.
- Καμία ετικέτα δεν δημιουργήθηκε ή κυκλοφόρησε αυτόματα. Η απελευθέρωση του GitHub δημιουργείται με
η ροή εργασίας `release.yml` όταν αποστέλλεται σε μια υπάρχουσα ετικέτα.

## Πώς να Αντιστρέψετε

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Πριν την επιστροφή, εξάγετε ένα αντίγραφο των `AdGuardHome.yaml` και `config\.env`.
Το μανιφέστο δεν αντικαθιστά ένα αντίγραφο ασφαλείας των δεδομένων.
