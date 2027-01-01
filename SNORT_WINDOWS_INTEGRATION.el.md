# Ιθαγενής ενσωμάτωση του Snort 2.9.x ids στα Windows 11 ("Το Φρούριο")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Κατάσταση:** Ελεγχόμενη και λειτουργική ενσωμάτωση σε παθητική λειτουργία IDS στα Windows 11 Pro χωρίς να παρεμβαίνει με AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) και GoodbyeDPI (`WinDivert64.sys`).

> Αποθετήριο **και Επανέκδοση αφιερωμένη στο Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (κυκλοφόρηση `v1.0.0`, `snort-fortress-v1.0.0.zip` πακέτο). Ο εγκαταστάτης `INSTALAR_SNORT.cmd` λειτουργεί με δύο τρόπους που είναι αυτόματα ανιχνεύσιμοι:
>
> - Αυτόνομη **(μόνο για τοnorύγχος):** δεν απαιτεί AdGuard Home, Tor και GoodbyeDPI. ntfy κοινοποιήσεις από HTTPS και 23 έλεγχος (`verify_snort.ps1 -Standalone`) παρακολούθηση.
> - **Joint (με το Φρούριο):** ntfy από Tor με απευθείας HTTPS backup, datchdog backup / `C:\AdGuardHome\backup-pre-snort` πολλαπλή και 28 check check check.
>
> Αυτό το έγγραφο περιγράφει την ενσωμάτωση στο φρούριο The Snort Fortress αποθετήριο περιέχει τον πλήρη οδηγό και τους δύο τρόπους.

---

## 1. Επισκέψεις και συστατικά στοιχεία Unfolded

| Συστατικό | Έκδοση / Έλεγχος κατασκευής | Διαδρομή / Υπηρεσία |
| :--- | :--- | :--- |
| Λειτουργικό σύστημα  | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Υποδοχή παραθύρων |
| **Σνορτ ιντς** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI` υπηρεσία (`Running`, συνυπάρχει με `npcap`) |
| **AdGuard Home** | Ακούστε αποκλειστικά `127.0.0.1:53` και `::1:53` (TCP / UDP) | `AdGuardHome` υπηρεσία (`Running`) |
| **Το** | SOCKS5 `127.0.0.1:9050` · `9051` Έλεγχος · DNSPort `5350` | `tor` υπηρεσία (`Running`) |

---

## 2. Χάρτης πορείας, υπηρεσίες και προγραμματισμένες εργασίες

### Αρχεία στο χώρο αποθήκευσης

- **Snort εγκαταστάτης και ολοκληρωτής:** `scripts/setup-snort.ps1` (αυτόματη ανίχνευση ενεργού προσαρμογέα LAN, υποδίκτυο, τοπική IP, πύλη NPF και διαδρομή) υποστηρίζει `-DryRun` και `-Undo`).
- **Πρότυπο ρύθμισης:** `config/snort.conf.template` (δημιουργεί `C:\Snort\etc\snort.conf`).
- **Τοπικοί κανόνες με έλεγχο έκδοσης:** `config/local.rules` και `extras/snort/local.rules` (το ίδιο σύνολο **76 κανόνων** σε ASCII, SID `1000001`–`1000133`, με μεταβλητές `$HOME_NET`, `$LOCAL_IP` και `$GATEWAY_IP`· περιλαμβάνει `1000072` για `/wpad.dat`, `1000113` για DoQ και τους 20 κανόνες `v3.0.0` `1000114`–`1000133` κατά DoH bypass, DNS tunneling, διαρροής `.onion`, σύγχρονου C2, πλευρικής μετακίνησης και LOLBins).
- **Παρατηρητής ώθηση ασφαλή (`ntfy`):** `scripts/snort-notify.ps1` (αναπτύσσεται στο `C:\Snort\snort-notify.ps1`).
- **Περιστροφή καταγραφής:** `scripts/snort-logrotate.ps1` (αναπτύσσεται στο `C:\Snort\snort-logrotate.ps1`).
- **Watchdog από το φρούριο:** `scripts/watchdog.ps1` (αναπτύσσεται στο `C:\AdGuardHome\watchdog.ps1`).
- Έλεγχος **1 κλικ:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Διευθυντής Σνορτ:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 επιλογές: κατάσταση, καταχωρίσεις, κανόνες, διαμόρφωση, επαλήθευση, υπηρεσία, εναλλαγή, κοινοποιήσεις, ακεραιότητα, έκθεση, καθήκοντα και βοήθεια).
- **πλήρης επαναφορά:** `revert_snort.ps1`.

### Αρχεία στην παραγωγή (`C:\Snort` και `C:\AdGuardHome`)

- **δυαδικό Snort:** `C:\Snort\bin\snort.exe` (Το Winpchap x86 DLS που περιλαμβάνεται στο πακέτο Snort έχουν μεταφερθεί στο `C:\Snort\bin\legacy-x86-winpcap-bak\` για να φορτώσουν το DLS x64 του Npcap).
- **Configure:** `C:\Snort\etc\snort.conf` (αρχική πλάτη σε `C:\Snort\etc\snort.conf.orig`).
- **Τοπικοί κανόνες:** `C:\Snort\rules\local.rules`.
- **Προεπεξεργαστές:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` και `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Ημερολόγιο ειδοποιήσεων (πηγή αλήθειας):** `C:\Snort\log\alert.ids`.
- **Συμπιεσμένο αρχείο περιστροφής:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Κρυπτογράφηση DPAPI του ntfy:** `C:\Snort\etc\notify.env` (ACL περιορίζεται σε `SYSTEM`, `Administradores` και `SERVICIO LOCAL` / `S-1-5-19`).
- **Log από τον παρατηρητή:** `C:\Snort\log\notify\snort-notify.log`.
- **Συνταξιοδότηση και πολλαπλή:** `C:\AdGuardHome\backup-pre-snort\` και `C:\AdGuardHome\fortress.manifest.json`.

### Προγραμματισμένες υπηρεσίες και εργασίες

- **Υπηρεσία Windows `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Task `Snort_Notify_Watcher`**: εκτελέστε `C:\Snort\snort-notify.ps1` κατά την εκκίνηση με τα ελάχιστα δικαιώματα `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, αυτόματη επαναφορά με δυσλειτουργία, ανάγνωση με `FileShare.ReadWrite | Delete`, επικάλυψη `20 s` Γενικά `60 s` 6 αποστολές σε `15 s` με ομαδοποίηση των γεγονότων).
- Δοκιμή **`Snort_LogRotate`**: εκτελέστε `C:\Snort\snort-logrotate.ps1` καθημερινά σε `03:30` και κάθε `6 h` (σπασμένη και συμπιέζοντας `alert.ids` καθώς ξεπερνά `10 MB` ή με `-Force`, διατηρεί 14 `.zip` αρχεία και καθαρίζει `snort.log.*` > `24 h` αλιεύματα).
- Δοκιμή **`AdGuardHome_Fortress_Watchdog`**: παρακολούθηση `SnortIDS`, `snort.exe` διαδικασία, `C:\Snort\log\alert.ids` ύπαρξη / ανάπτυξη και `snort-notify.ps1` (`Snort_Notify_Watcher`) διαδικασία.

---

## 3. Ανάπτυξη σε μια νέα ομάδα

1. Εγκαταστήστε το **Npcap** (με *Loopback Support* ενεργοποιημένο χωρίς `WinDivert`) και το **Snort 2.9.x Win64** στο `C:\Snort` (μπορείτε να περάσετε τους τοπικούς εγκαταστάτες με παράμετρο αν είναι απών).
2. Τρέχει ως Διαχειριστής:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Ελέγξτε όλα με διπλό κλικ **`COMPROBAR_SNORT.cmd`** (ή τρέξτε `verify_snort.ps1`).

---

## 4. Διεπαφές NPF και περιορισμοί στα Windows 11

Σημαντικός κατάλογος `snort -W` (απαιτεί `C:\Windows\System32\Npcap` και `C:\Snort\bin` στο σύστημα `PATH`):

| Ρόλος | Τυπική διεπαφή | Διαδρομή NPF | Χρήση |
| :---: | :--- | :--- | :--- |
| **Κύριο**| Ενεργός φυσικός προσαρμοστής (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Υπηρεσία `SnortIDS`**: `<SUBRED_LAN>` υποδίκτυο, εξωτερική ανάθεση κυκλοφορίας, DNS / DoT διαρροές, ανακάλυψη LAN |
| **Προαιρετικό**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Υπό ζήτηση**: `127.0.0.1` κυκλοφορία (AdGuard `127.0.0.1:53`, Tor `9050`, τοπικές δοκιμές κατά `<IP_LOCAL>`) |

### Τεκμηριωμένες τεχνικές σημειώσεις και περιορισμοί

1.  **32-bit DLLs στον επίσημο εγκαταστάτη Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` Ινστάλα `snort.exe` και `lib\` 64 bits αλλά περιλαμβάνει `wpcap.dll`, `Packet.dll`, `WanPacket.dll` και `npptools.dll` στα 32 bits μέσα `C:\Snort\bin\`. Για να τα βάλω πίσω `legacy-x86-winpcap-bak\` και να θέσει πριν `C:\Windows\System32\Npcap` μέσα `PATH` και `AppEnvironmentExtra`, Snort φορτώνει το πραγματικό dls x64 από Npcap (`1.89`) αμετάβλητο `WinDivert`.
2. **Checksum offload στα NIC Windows:** Σε `snort.conf.template` εικόνα `config checksum_mode: none` έτσι ώστε τα εξερχόμενα πακέτα που αλιεύονται από Npcap πριν από τη λήψη του checksum από το υλικό δεν αποκλείονται από Snort.
3. **Loopback Traffic (`127.0.0.1`) και αυτόματες συνδέσεις με `<IP_LOCAL>`:** Στα Windows, οι συνδέσεις από τον δικό του υπολογιστή στο `127.0.0.1` ή το δικό του IP κυκλοφορούν μέσω `\Device\NPF_Loopback` και δεν περνούν από το φυσικό NIC. Ο φυσικός προσαρμογέας έχει προτεραιότητα σε συνεχή υπηρεσία για την αποφυγή συνεχούς θορύβου από `decoy_dns.js` / `doh-tor-bridge.js` και για την αποφυγή περιορισμού από `alert.ids`. Για να επιθεωρήσετε loopback αμέσως:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Λειτουργία Promiscuo στο WiFi (802.11 Managed Mode):**με Npcap για Wi-Fi (`Dot11Support=0`), Snort αλιεύει πραγματική κυκλοφορία από τρίτους στο**multicast / Roadcast / ακρωτήριο 2** του LAN (ελεγγμένο με μοντέλα) mDNS IPv4 / IPv6 από άλλο τοπικό εξοπλισμό δικτύου σε `224.0.0.251:5353` / `ff02::fb:5353`). Στο Wi-Fi σε λειτουργία υποδομής χωρίς το *Mode Monitor* ή το καλώδιο Ethernet, το firmware 802.11 απορρίπτει το unicast που προορίζεται αποκλειστικά για άλλα LAN MACs.
5. **Αλληλεπίδραση με Windows Firewall (WFP) και AdGuard Home:**
   - Οι κανόνες `AdGuard_Block_Outbound_DNS_UDP/TCP` μπλοκάρουν τις εξερχόμενες διαβουλεύσεις WFP DNS πριν φτάσουν στον οδηγό Npcap LWF. Ο Σνορτ λειτουργεί ως δεύτερος ανιχνευτής αν το τείχος προστασίας απενεργοποιήθηκε ή διαφύγει.
   - AdGuard Home μπλοκ καθιερώνονται τομείς με την επιστροφή `0.0.0.0` σε DNS (`127.0.0.1:53`)· Εάν ένας πελάτης δοκιμάσει απευθείας το IP HTTP / HTTPS με την παρακολούθηση `Host` ή SNI, ο Σνορτ το ανιχνεύει ακόμα και με ενεργό `GoodbyeDPI`.


6. **Multicast τοπική στο `HOME_NET` (2.2.7):** `HOME_NET` περιλαμβάνει `224.0.0.0/4` καθώς και το LAN και `127.0.0.1/32`. Έτσι το SSDP / UPnP και το mDNS του LAN δεν συμπίπτουν με το `!$HOME_NET` και σταματούν τις ειδοποιήσεις σήμανσης "στο Διαδίκτυο" (κανόνας `1000100`). Η ύποπτη κυκλοφορία πολλαπλών εκπομπών εξακολουθεί να καλύπτεται από ειδικούς κανόνες.

---

## 5. Περίληψη των κανόνων στο `config/local.rules` (76 κανόνες)

| SID | Πρωτόκολλο / Ροή | Περιγραφή / μήνυμα |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` και TLS SNI `443` (`1000006` - `1000009`) | Πρόσβαση σε `facebook` (HTTP / SNI / DNS) και τομείς παρακολούθησης (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) και εξωτερικό ping |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) και σάρωση LAN |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (μόνο στην προστατευόμενη μηχανή) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) και `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) έξω από Tor και μια εξωτερική προσπάθεια σε εσωτερικούς λιμένες Φρούριο (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Δύναμη Gist SSH (`22`) και RDP (`3389`) με 6 SYN / 60 s, κοινή σάρωση θύρας (8 / 5 s), σάρωση SYN (25 / 10 s) και πλημμύρα ICMP (20 / 5 s) με `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` και `$HOME_NET ->!$HOME_NET` | Απομακρυσμένη πρόσβαση εκτός του LAN (`21,22,23,445,3389`) και του Telnet (`23`), του FTP (`21`), του SMB (`445`), του RDP (`3389`) και του VNC (`5900`) στο Διαδίκτυο |
| `1000100`–`1000103` | UDP `1900`, TCP πίσω πόρτα, ICMP | SSDP / UPnP στο Διαδίκτυο (εξαιρουμένων των τοπικών multicast), συνδέσεις με backdoor / C2 θύρες (`1337,4444,4445,6667,31337`), πρόσβαση στο Internet σε αυτές τις θύρες και ICMP exbirlation (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | `curl`, `wget`, PowerShell, `python-requests` και `Go-http-client` `.exe`, `.ps1` και `.bat` λήψεις από HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Πιθανή διαρροή DNS-over-QUIC (`853/UDP`) εκτός Tor |
| `1000114`–`1000117` | TCP/UDP `443` προς IP DoH και TLS SNI | Άμεση διαρροή DoH TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) και μέσω SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Υπερμεγέθες ερώτημα DNS UDP (`dsize:>200`, tunneling), εξωτερική ριπή DNS TCP (10/30 s) και πιθανή διαρροή `.onion` εκτός Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Εξερχόμενες/εισερχόμενες συνδέσεις σε συνήθεις θύρες C2 (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) και κανάλι IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Εξωτερικό | Πλευρική μετακίνηση WinRM (`5985/5986`), WMI/RPC (`135`), σάρωση/brute force SMB (`445`, 6/30 s) και εξωτερική πρόσβαση σε Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | HTTP LOLBins (`CertUtil`, `Microsoft BITS`, stagers `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), λήψεις `.dll`/`.msi` μέσω HTTP και ριπή NTP (`15/60 s`) |

---

## 6. Αποτελέσματα επικύρωσης

| # | Υποχρεωτική δοκιμή | Αποτέλεσμα | Στοιχεία |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` και `snort -W` | **ΔΙΑΒΑΣΗ** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 καταχωρημένες διεπαφές NPF (φυσικός προσαρμοστής + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **ΔΙΑΒΑΣΗ** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3α | Κανόνας ICMP (`ping` στην πόρτα) | **ΔΙΑΒΑΣΗ** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` καταχωρηθεί με `C:\Snort\log\alert.ids` |
| 3β | Κανόνες Nmap (SYN, FIN, XMAS, NULL, Payload) και SSH `:22` | **ΔΙΑΒΑΣΗ** | `SID 1000020`, `1000030` που εκτοξεύεται από την υποδοχή TCP στο `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` που εκτοξεύεται στο φυσικό προσαρμογέα (`alert.ids`) χρησιμοποιώντας L2 με `wpcap.dll` |
| 3γ | Κανόνας RDP (`:3389`) | **ΔΙΑΒΑΣΗ** | `SID 1000040`: `"Intento de conexión RDP"` που εκτοξεύεται από την υποδοχή TCP στο `$LOCAL_IP:3389` που αιχμαλωτίζεται στο `\Device\NPF_Loopback` (συνδέσεις με τον ίδιο τον ξενιστή δεν διασχίζουν φυσική NIC) |
| 3δ | Τομείς παρακολούθησης (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **ΔΙΑΒΑΣΗ** | `SID 1000001`, `1000003`, `1000004`, `1000005` πυροβόλησε χρησιμοποιώντας HTTP TCP `:80` και `SID 1000002` (DNS UDP `:53`) στο Loopback |
| 3ε | Fuga DNS (`:53`) και DoT (`:853`) | **ΔΙΑΒΑΣΗ** | Firewall WFP μπλοκ σαφής υποδοχή UDP `:53` πριν φτάσετε στο φυσικό προσαρμογέα. `SID 1000050`, `1000051` και `1000080` επαληθεύονται σε `alert.ids` χρησιμοποιώντας `wpcap.dll` |
| 3στ | Τοπική ανακάλυψη και WPAD | **ΔΙΑΒΑΣΗ** |  `SID 1000060` (mDNS ευθύνης), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` μέσα `http_header`) και `SID 1000072` (WPAD `/wpad.dat` μέσα `http_uri`) `alert.ids`  |
| 4 | Διακριτικός τρόπος / κίνηση εκτός LAN | **PASS (όριο 802.11)** | Multicast pits mDNS IPv4 / IPv6 από παθητικά αλιεύονται τρίτα μέρη Unicast 802.11 μεταξύ τρίτων που περιορίζονται από autoFi firmware χωρίς λειτουργία παρακολούθησης |
| 5 | `C:\Snort\log\alert.ids` και περιστροφή | **ΔΙΑΒΑΣΗ** | `alert.ids` ενεργοποιήθηκε και αυξάνεται κατά τη διάρκεια της δοκιμής `snort-logrotate.ps1` (`ExitCode: 0`) και επαληθεύτηκε `C:\Snort\log\archive\alert-*.ids.zip` συμπιεσμένο αρχείο |
| 6 | Υπηρεσία Windows επίμονη και Watchdog | **ΔΙΑΒΑΣΗ**| `SnortIDS` (`Automatic`, `Running`) μετά την `Stop-Service SnortIDS -Force`, η `watchdog.ps1` την επανέκτησε στα**4 s** και κατέγραψε `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (αρχεία `49`) |
| 7 | Ασφαλείς ειδοποιήσεις ώθησης (`ntfy`) | **ΔΙΑΒΑΣΗ** | Χειροκίνητη δοκιμή (`snort-notify.ps1 -Test`) και πραγματικές προειδοποιήσεις που παραδίδονται χρησιμοποιώντας `tor-socks5` (με απευθείας υποστήριξη HTTPS) Farms που περιορίζονται σε 6 αποστολές / `15 s` και `20 s` / `60 s` από SID? Διαχωρισμένες εσωτερικές εικόνες (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Συνύπαρξη με το Φρούριο και τη Λήθη | **ΔΙΑΒΑΣΗ**| `test_fortress.ps1`**28 / 28 OK**και `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS τοπική `40 ms` (χωρίς cache) / `1 ms` (cache) Tor `223 ms` έξοδος |

> **Σημείωση επανάληψης:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) περιορίζει κάθε SID κατά την προέλευση από 60 έως 300 g. Αν το `verify_snort.ps1` εκτελείται ξανά μέσα σε αυτό το παράθυρο, κάποια SID δεν είναι καταχωρημένα και ο έλεγχος εμφανίζει AVSO. Περιμένετε 5 λεπτά ή επαναφέρετε `SnortIDS` για ένα σαφές πέρασμα.

---

## 7. ntfy Ασφαλής διαχείριση καναλιών και περιστροφή θέματος

Το θέμα υψηλής εντροπίας (`fortress-snort-<32 hex>`) κρυπτογραφείται με **DPAPI (`LocalMachine`)** στο `C:\Snort\etc\notify.env` και δεν γράφεται ποτέ σε σύνδεση ή πηγαίο κώδικα.

- **Ελέγξτε το τρέχον URL συνδρομής** (μόνο Διαχειριστής, για να προσθέσετε το κανάλι στην εφαρμογή κινητού `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Περιστροφή του θέματος κρυπτογραφικά** (δημιουργεί ένα νέο 128-bit εκ νέου διαμόρφωση `notify.env` και επανεκκινεί τον παρατηρητή):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Αποστολή χειροκίνητη δοκιμή:** (στα Αγγλικά)

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Διευθυντής Snort (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

πρόγραμμα κονσόλας με μενού για λειτουργία Snort χωρίς ανάκληση εντολών. Η κανάτα `GESTOR_SNORT.cmd` παραγγέλνει ανύψωση (UAC) και ανοίγει `snort-manager.ps1`. Υποστηρίζει επίσης λειτουργία άμεσης αυτοματοποίησης:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Επιλογή | Συνάρτηση | Λεπτομέρεια |
| :---: | :--- | :--- |
| 1 | Γενικά | Υπηρεσίες, `snort.exe` διαδικασία (pID, uptime, CPU, μνήμη), `alert.ids`, 24 ώρες ειδοποιήσεις, εργασίες, σκύλος ρολόι, ειδοποιήσεις, περιστροφή και διαμόρφωση |
| 2 | καταχωρίσεις | SID (top 15) και τις τελικές ειδοποιήσεις N με ώρα, SID, πρωτόκολλο και προέλευση → φίλτρο προορισμού `-Sid` και `-Lineas` |
| 3 | Κανόνες και φίλτρα | Οι 76 κανόνες (SID, αναθεώρηση, πρωτόκολλο, μήνυμα), τα `event_filter` στο `threshold.conf` και αναζήτηση ενός κανόνα ανά SID |
| 4 | Configure | Οι μεταβλητές δικτύου, `checksum_mode`, `logdir`, `detection`, περιλαμβάνουν, 17 προεπεξεργαστές, υπηρεσίες και βασικά αρχεία |
| 5 | Επαλήθευση | Εκτέλεση `verify_snort.ps1` (πλήρης, χωρίς ntfy, χωρίς Loopback ή με `-TestRecovery`) |
| 6 | Υπηρεσία | Βλέπε κατάσταση, έναρξη, διακοπή ή επαναφορά `SnortIDS` |
| 7 | Περιστροφή | Η κατάσταση `alert.ids`, τα αρχεία `log\archive` και `snort.log.*` αλιεύουν `snort-logrotate.ps1 -Force` |
| 8 | Κοινοποιήσεις | Κατάσταση παρατηρητή, τελευταίες γραμμές εγγραφής, test push, δείτε το θέμα ή περιστρέψτε το θέμα |
| 9 | Ακεραιότητα | `integrity-check.ps1 -Verify` και / ή `test_fortress.ps1` |
| 10 | Έκθεση | Genera `C:\Snort\log\informe-snort-<fecha>.txt` με κατάσταση, ειδοποιήσεις, κανόνες, φίλτρα, ρυθμίσεις, εργασίες και ειδοποιήσεις |
| 11 | Καθήκοντα | `Snort_*` και `AdGuardHome_Fortress_*` με κατάσταση, τελική απόδοση, αποτέλεσμα και επόμενη απόδοση |
| 12 | Βοήθεια | Αναλυτικός οδηγός για επιλογές, αρχεία, κανόνες, φίλτρα και επίλυση προβλημάτων |

> Ο διαχειριστής διαβάζει μόνο την κατάσταση και τις ειδοποιήσεις στις επιλογές πληροφοριών. Επιλογές 5-10 εκτελέστε πραγματικές ενέργειες (έλεγχος, υπηρεσία, περιστροφή, ώθηση ntfy, ακεραιότητα και αναφορά). Εάν επαναλάβετε τον έλεγχο μέσα σε 5 λεπτά, το `event_filter` μπορεί να δώσει AVIDOS.

---

## 9. Πλήρης επαναφορά

Για να απεγκαταστήσετε την ενσωμάτωση του Snort καθαρά (υπηρεσίες, εργασίες, διαδικασία παρακολούθησης, προστέθηκε `PATH` εισόδους, `C:\Snort` φάκελος και επαναφορά `watchdog.ps1` + `fortress.manifest.json`) χωρίς να αγγίζετε `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` και `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Ενημέρωση v2.2.9

- `scripts/snort-notify.ps1` Fail-closed με `SNORT_NTFY_VIA_TOR=1` (χωρίς άμεση επιστροφή, αλλά `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) με καθυστέρηση από Tor, περιστροφικές SOCKS και αντιγράφων ασφαλείας των 60 s.
- `scripts/snort-logrotate.ps1` purga σύνδεση NSSM (συντηρεί 10) και σπασμένα `snort-notify.log` `scripts/snort-health.ps1` και `scripts/watchdog.ps1` μοιράζονται το `Global\FortressSnortService` mutex.
- `1000103` (`dsize:>512`) και `1000110` - `1000112` (`pcre` επισυνάπτεται σε πραγματική επέκταση) πρότυπα επικυρωμένα με `snort -T`? `extras/snort/*.ps1` είναι `scripts/` περιτυλίγματα `verify_snort.ps1` και `snort-manager.ps1` αγώνα `jpscalero/snort-fortress` v1.1.0.

## Ενημέρωση v2.2.10

- **`snort-notify.ps1`**: ACL του προσωρινού αρχείου `.curlcfg` με έγκυρες ASI (`S-1-5-18`, `S-1-5-32-544` και `S-1-5-19`) Δημιουργείται άδειο και εξαγνισμένο με `icacls` επαληθεύεται από `$LASTEXITCODE` και μόνο τότε είναι γραμμένο URL / token. Το αρχείο διαγράφεται από το `finally`.
- **`VER_SNORT.exe`**: Το WINforms Visor του `jpscalero/snort-fortress` v1.1.0 (χωρίς Authenticode και με `FileVersion 0.0.0.0`) δεν χρησιμοποιείται από κοινού στο `C:\Snort`. Συνταξιοδότηση και διατήρηση με εξωτερική πλάτη. Χρησιμοποιήστε `COMPROBAR_SNORT.cmd` ή `GESTOR_SNORT.cmd` Εάν επιθυμείτε να πάρετε το Visor, πάρτε το από την έκδοση `snort-fortress`.
-  **Δικαιολογημένες καταχωρίσεις**: `1000060` (mDNS Irev4 / Irev6 από γείτονες ως `.93`, `.108`, `.115` ή τοπικά `fe80::...`), `1000061` / `1000062` / `1000070` κατά τη διάρκεια `verify_snort.ps1` (διερευνητές δοκιμών από `.247`) και `1000105` (Πράκτορας χρήστη) `curl` στις δοκιμές) αναμένονται ανιχνεύσεις και μη δυσλειτουργίες του IRS. Ο ξενιστής δεν εκπέμπει. LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` εν ενεργεία και `Dnscache\Parameters\EnableMDNS=0`.
- **ισοτιμία**: `.gitattributes` Σταθερά `*.ps1`, `*.cmd` και `*.rules` σε CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` και `rules\local.rules` έχουν SHA-256 πανομοιότυπα με το αποθετήριο.

## Ενημέρωση v3.0.0 — 76 Κανόνες, Συσχέτιση XDR και Οδικός Χάρτης Snort 3 / Suricata

- **+20 νέοι κανόνες (`SID 1000114`–`1000133`) επικυρωμένοι με `snort -T`:** παθητική ανίχνευση παράκαμψης DoH TCP/UDP `443` και SNI, DNS tunneling UDP/TCP, διαρροής `.onion`, σύγχρονων θυρών C2 (Cobalt Strike/Sliver/IRC), πλευρικής μετακίνησης WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) και ριπών NTP, με ειδικά `event_filter` στο `extras/snort/threshold.append`.
- **Ενσωμάτωση με το Fortress XDR v4.5.2:** το `fortress-xdr/src/xdr_snort.py` εισάγει το `C:\Snort\log\alert.ids` σε πραγματικό χρόνο και συσχετίζει τις ειδοποιήσεις NIDS με συμβάντα Sysmon, JA4 και DNS στο γράφημα Kill Chains.
- **Εκκαθάριση υπολειμματικών ACE σε ACL ανά πεδίο:** το `Set-FortressPathAcl` στο `scripts/fortress-health.ps1` αφαιρεί επίσης κάθε υπολειμματικό ρητό SID (`S-1-5-21-...`) πριν εκτελέσει το `Assert-FortressSnortAcl`.
- **Τεκμηριωμένη εξέλιξη (Issues `#20`–`#24`):** offline σουίτα PCAP στο CI, αμφίδρομο pipeline Snort ↔ XDR ↔ AdGuard, ενημερωτής κοινοτικών κανόνων μέσω Tor, συνύπαρξη **Snort 3 Win64 Npcap** και **Suricata 7/8 (Linux/Gateway) με εγγενές JA4 + EVE JSON**.
