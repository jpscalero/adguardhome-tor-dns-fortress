# DNS φρούριο - σημειώσεις έκδοσης

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Αυτό το αρχείο τροφοδοτεί το σώμα της έκδοσης (`body_path` στο
> `.github/workflows/release.yml`). Διατηρείται **χωρίς αριθμό έκδοσης**: το
> workflow υπολογίζει το `# Fortaleza DNS <tag>` και το προτάσσει, ώστε μια νέα
> έκδοση να μην κληρονομεί ποτέ τον αριθμό της προηγούμενης.

Βάση `2.2.2` → `2.3.0` που εξελίχθηκε στην **`3.0.0`** σε μια ενιαία πλατφόρμα **Ιδιωτικότητας DNS, Παράκαμψης Λογοκρισίας, 100 % Τοπικής ΤΝ/XDR και Περιμετρικού NIDS**: το `INSTALAR-TODO.cmd` κατεβάζει AdGuard Home, Tor και GoodbyeDPI με SHA-256 + Authenticode, ρυθμίζει τον πίνακα μέσω API χωρίς έκθεση κωδικών στο CLI και ενσωματώνει Snort IDS (76 κανόνες) και Fortress XDR Local v4.5.2.

## 3.0.0 — Φρούριο DNS + Fortress XDR Local v4.5.2 + Snort 76 κανόνες + CI CodeQL v4

- **Fortress XDR Local v4.5.2 (`fortress-xdr/`):** τοπική μηχανή XDR loopback (`127.0.0.1:18443`, 256-bit Bearer) με 4 μοντέλα ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), fail-closed επαλήθευση SHA-256, 400 κανόνες Sigma, YARA lazy (TTL 120 s), εγγενή αναγνώστη **Sysmon `wevtapi.dll`**, **JA4 σε streaming (`tshark`)**, ανιχνευτή **DNS Bypass** (Sysmon 3 έναντι 22 + cache `Dnscache`), **Memscan RWX** HVCI, **Χρονικό Γράφημα** anti-FP και **LLM 8B κατ' απαίτηση** (`Foundation-Sec-8B` + Συνήγορος του Διαβόλου) με καθαρισμό ορφανών διεργασιών και **0 MiB VRAM σε αδράνεια**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 τοπικά σήματα (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), triage (`ai-fortress-triage.ps1`) και γέφυρα προς το Fortress XDR με ιδιωτικότητα HMAC εξ ορισμού.
- **Snort IDS επεκταμένο σε 76 κανόνες (`SID 1000001`–`1000133`):** +20 κανόνες ASCII επικυρωμένοι με `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, διαρροή `.onion`, C2 Cobalt Strike/Sliver/IRC, πλευρική μετακίνηση WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI και ριπές NTP) με φίλτρα `event_filter` στο `threshold.append`.
- **Θωράκιση ACL και ανθεκτικότητα:** εκκαθάριση υπολειμματικών ρητών SID (`S-1-5-21-...`) στα `Grant-Acl` και `Set-FortressPathAcl`, κλιμακωτός Watchdog v3.1 και αντιδραστική εναλλαγή στο `doh-tor-bridge.js`.
- **Ποιότητα, CI και τεκμηρίωση:** **174 δοκιμές** (`140` guard + `11` ΤΝ + `3` admin + `20` XDR pytest), CI 7/7 σε Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, ανανεωμένη τεκμηρίωση σε 12 γλώσσες, πλήρες Wiki v3.0.0 και **28 RFC Issues (`#6`–`#33`)** σε 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — ολοκληρωμένος έλεγχος 3–4k: ενοποιημένη έκδοση

- **Σύνοψη**: η έκδοση 2.3.0 συγκεντρώνει τις φάσεις 3, 4 και 4b–4k του ολοκληρωμένου ελέγχου (πάνω από 12 commits) και δημοσιεύει τις διορθώσεις F-01..F-31: ιδιωτικότητα fail-closed, άδειες ανά πεδία, ταυτοχρονισμός με καθολικά κλειδώματα, ενισχυμένο Snort, DoH IPv6 στο nftables, επαληθευμένη ανάπτυξη και τεκμηρίωση σε 12 γλώσσες.
- **Διορθωμένα σφάλματα (ομαδοποιημένα)**: ασφάλεια και ιδιωτικότητα (χωρίς σιωπηλό fallback, επικύρωση HTTP 2xx, καθαρισμός και απομόνωση SOCKS)· failsafe και κλειδώματα (fail-closed, καθολικά mutex, ξεχωριστά watchdog και αναλυτής)· ACL και ανάπτυξη (αυστηρό ACL, `$LASTEXITCODE`, τα `verify_snort.ps1` και `uninstall_fortress.ps1` αντιγράφονται από τα `install_fortress.ps1` και `setup-snort.ps1`)· Snort (threshold, mutex, ρυθμισμένοι κανόνες και ψευδές `2147946720` που αγνοείται μόνο με ενεργό watcher)· ποιότητα (CI, PSSA με 0 μπλοκαρίσματα, i18n κατά σκελετών και επικυρωτές).
- **Σημαντικές αλλαγές συμπεριφοράς**: failsafe fail-closed εξ ορισμού (`FAILSAFE_ALLOW_FAILOPEN=1` για έκτακτη ανάγκη)· ACL του `C:\Snort` ανά πεδία· κλειδώματα `Global\` χωρίς `Users`· το `nftables-fortress.sh` μπλοκάρει DoH IPv6 σε 443 TCP/UDP· η ανάπτυξη αντιγράφει τα `verify_snort.ps1` και `uninstall_fortress.ps1`· PSScriptAnalyzer χωρίς μπλοκαρίσματα.
- **Σημειώσεις αναβάθμισης**: ο host διατηρεί την έκδοση 2.2.10 του `integrity-check.ps1` και των αναπτυγμένων scripts· η επόμενη ανάπτυξη συγχρονίζει την 2.3.0 και αναδημιουργεί το μανιφέστο. Νέα αρχεία: `config/public_suffix_list.dat` και αναπτυγμένο `verify_snort.ps1`. Εξακολουθούν να εκκρεμούν: F-25 (digests Docker), F-26 (εγγενείς κίνδυνοι), F-36 (καθαρισμός) και 4k-mini-3 (4 μικρές παρατηρήσεις).

## 2.2.10 - κλείσιμο ελέγχου: Κωδικός πίνακα, προσωρινό ACL και πλήρεις μεταφράσεις

- **`asistente-adguard.ps1`**: Το `PANEL-CREDENCIALES.txt` γράφει ήδη τον πραγματικό κωδικό πρόσβασης (`$panelSecret`), καθαρίζει τη μνήμη και γράφει μόνο μετά από ένα επαληθευμένο `icacls` Αν αποτύχει το ACL, καθαρίζει το αρχείο και ματαιώνει.
- **`snort-notify.ps1`**: `.curlcfg` ACL με πραγματικές SID (`S-1-5-32-544` αντί για ανύπαρκτη `S-1-5-32-519`), δημιουργήθηκε άδειο, θωρακισμένο και επαληθεύτηκε με `$LASTEXITCODE` πριν από τη συγγραφή διαπιστευτηρίων `notify.env`, καθώς και.
- **`lint:ps`**: Εξαιρείται η `.git`, η `node_modules` και η `dist` CI ευθυγραμμίζουν τον παρσέα, την BOM και την PSSA με το ίδιο φίλτρο.
- **`test_fortress.ps1`**: τελική παύση με διαδραστικές εκτελέσεις και παράμετρο `-Pause`.
- **i18N πραγματικό**: Το `check-i18n.py` μπλοκάρει περιλήψεις και απαιτεί ισοτιμία τμημάτων, μήκους και έκδοσης. 12 οικογένειες μεταφράστηκαν πλήρως σε 12 γλώσσες και συμπληρώνουν το Wiki σε 12 γλώσσες.
- **Επιχείρηση**: Hashes SHA-256 100% πανομοιότυπο μεταξύ εκ νέου και `C:\Snort` (`.gitattributes`-set EOL CRLF) Απορριφθέν και τεκμηριωμένο `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0 υπογεγραμμένο τεκμηριώνεται κατά καρφίτσα v1.0 Αναπτυσσόμενο μανιφέστο.

## 2.2.10 - πλήρης έλεγχος: Αποτυχία κλειστού απορρήτου, επαληθευμένος εγκαταστάτης και 12 γλώσσες

- Η ειδοποίηση **Snort απέτυχε -κλειστό**: με Tor ενεργό δεν υπάρχει σιωπηλή επιστροφή στο `https-direct` μόνο με `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Επανέναρξη με `--max-time 8`, περιστροφικό κάλτσα credential, 60's cooldown και `[WARN]` πάντα τραβήχτηκε.
- **Ελεγχόμενος εγκαταστάτης**: SHA-256 set for AdGuard Home v1.0, Tor 16.0.4 and GoodbyeDPI 0.2.2 Υποχρεωτική Authenticode από την υπογράφουσα αποτυχία `AdGuardHome.exe` με κωδικό 1.
- **Μυστικά έξω από το** CLI: Ηλεκτρονικοί κωδικοί πρόσβασης αρχείων με αποκλειστικό και κατεστραμμένο ACL στο `finally` Άμεση περιοριστική ACL σε `PANEL-CREDENCIALES.txt` και `.env`.
- **Failsafe ανεκτικό**: πραγματικό ανιχνευτή UDP DNS με 6,5 s του χρονικού ορίου, reattemps και τον έλεγχο υπηρεσιών / SOCKS πριν από το άνοιγμα των κανόνων αντι-escape.
- **Σνορτ ενοποιημένο**: 55 συντονισμένοι κανόνες, NSSM και `snort-notify.log` log περιστροφή, σκυλί ρολόι mutex / `Snort_Health`, `verify_snort.ps1` και `snort-manager.ps1` ευθυγραμμισμένα με `snort-fortress` v1.1.1.g.
- **Ποιότητα**: CI με καθολική BOM, PSSA μπλοκάρισμα, έλεγχος έκδοσης, συνδέσμους και i18N 21 οικογένειες ντοκιμαντέρ σε 12 γλώσσες και ενημέρωση Wiki.

## 2.2.9 - Η `test_fortress.ps1` ανυψώνεται και σταματά να κάνει λάθη

- **Δοκιμή αυτομόλησης (`scripts/test_fortress.ps1`)**: εάν εκτελείται χωρίς την άδεια του Διαχειριστή, ελέγξτε το ρόλο (`WindowsPrincipal.IsInRole`) και επανεκκίνηση σε ένα υπερυψωμένο παράθυρο με UAC (`Start-Process -Verb RunAs`, `-NoExit` για τη διατήρηση της εξόδου). Εάν το UAC ακυρωθεί, αναφέρατε τη χρήση του `COMPROBAR.cmd` ή του PowerShell ως Διαχειριστή. Πριν, η ACL της `C:\AdGuardHome` προκάλεσε "Απορρίφθηκε η πρόσβαση" και ψευδή σφάλματα στους ελέγχους 14, 16, 20, 21 και 23 (21 / 28) ακόμα και αν ο εξοπλισμός ήταν εντάξει.
- **Έλεγχος 16 ασφαλέστερη**: χρήση `$env:FORTRESS_DIR` (από προεπιλογή `C:\AdGuardHome`) και `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` για την αποφυγή εκτρώσεων με άδεια.
- Έλεγχος **και Changelog**: βρέθηκε H8 στο `AUDITORIA.md` / `AUDITORIA.en.md` και τεκμηριωμένη διόρθωση στο `CHANGELOG.md` / `CHANGELOG.en.md`.
- **Έλεγχος**: `test_fortress.ps1`**28 / 28**υψηλό, `integrity-check.ps1 -Verify`**49 αμετάβλητο** και πολλαπλά και βασικά αντίγραφα αναγεννημένα με `integrity-check.ps1 -Create` CI και CodeQL σε πράσινο χρώμα.

## 2.2.8 - Ισχυρότερη Snort και πλήρης διαχειριστής

- **55 τοπικοί κανόνες (`config/local.rules`, `extras/snort/local.rules`)**: 23 νέοι κανόνες (`SID 1000090` – `1000112`) για SSH / RDP ακαθάριστη δύναμη, ICMP σαρώσεις και πλημμύρα, απομακρυσμένη πρόσβαση από το εξωτερικό του LAN, Telnet / FTP / SMB / RDP / VNC / SSDP στο Διαδίκτυο, backdoor ports / C2 (`1337, 4444, 4445, 6667, 31337`), μεγάλες ICMP διείσδυσης, user-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) και λήψεις `.exe` / `.ps1` / `.bat` από HTTP.
- **Λιγότερο Faked θετική**: Το `HOME_NET` περιλαμβάνει το τοπικό multicast `224.0.0.0/4` και το LAN SSDP / UPnP (`239.255.255.250:1900`) stop marking `1000100`. Νέα φίλτρα `event_filter` για όλα τα DIIs.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: 12 επιλογές μενού (κατάσταση, ειδοποιήσεις, κανόνες και αναζήτηση από SID, διαμόρφωση, επαλήθευση, υπηρεσία, περιστροφή, ειδοποιήσεις ntfy, ακεραιότητα, πλήρης αναφορά, εργασίες και λεπτομερή βοήθεια) και άμεση λειτουργία `-Opcion N`.

## 2.2.7 - Παρακολούθηση Snort με κανόνες Rev 3

- **`verify_snort.ps1`**: Δοκιμή RDP σε `$LOCAL_IP:3389` στο Loopback (`SID 1000040`), στείλτε `Host: wpad` για `SID 1000071` και ελέγξτε `SID 1000072` (`/wpad.dat` στο `http_uri`).
- **Ενοποιημένοι κανόνες (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 κανόνες στο ASCII με `$GATEWAY_IP` αντί του σταθερού δρομολογητή IP.

## 2.2.6 - DNS χωρίς περικοπές όταν η Tor αποτύχει

- **Αποτυχία με πραγματικό καθετήρα DNS (`scripts/failsafe-dns.ps1`)**: ελέγξτε ότι το AdGuard Home δεν ανοίγει μόνο τη θύρα 53 αλλά επίσης επιλύει τα πραγματικά ονόματα (UDP 53 σε `127.0.0.1`). Αν αποκριθεί αλλά δεν λύσει (DoH / Tor γέφυρα), ενεργοποιημένη κατάσταση έκτακτης ανάγκης με το δημόσιο DNS (`1.1.1.1` / `1.0.0.1`) και τους κανόνες κατά της διαρροής απενεργοποιημένο. Αποσύροντας πίσω στο `127.0.0.1` μόνο και ενεργοποιεί εκ νέου τους κανόνες.
- **Watchdog επανεκκινεί Tor αν η έξοδος του αποτύχει (`scripts/watchdog.ps1`)**: μετά από 2 ελέγχους που ακολούθησαν με την έξοδο της πτώσης Tor (ακόμα και αν η θύρα 9050 παραμένει ανοιχτή), επαναρυθμίστε την υπηρεσία `tor` με 5 λεπτά αναμονής μεταξύ επανεκκινήσεων.

## 2.2.5 - Εγκατάσταση σε ένα βήμα για αρχάριους

- **Ένα διπλό κλικ (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: Μια στάμνα με UAC τρέχει 8 βήματα, κατεβάστε AdGuard Home, Tor Expert Bundy και GoodbyeDPI από τις επίσημες σελίδες της, εφαρμόστε το φρούριο, εγκαταστήστε τις υπηρεσίες και ελέγξτε το αποτέλεσμα. Η Σνορτ είναι προαιρετική και αναρωτιέται στο τέλος. Αν λείπει, δείξε τον οδηγό και μην αστοχήσεις.
- **Αυτόματα εξαρτήματα και διαπιστευτήρια (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: idempotent download and extract of components (`-SoloLista`, `-Force`) and user creation and panel password by `/control/install/configure`, without browser.
- **Κωδικός πρόσβασης έξω από τα αρχεία καταγραφής**: Το `instalar-todo.log` δεν περιέχει πλέον τον κωδικό πρόσβασης του πίνακα. Μένει μόνο στο `C:\AdGuardHome\PANEL-CREDENCIALES.txt` και `config\.env`.
- **`LEEME-PRIMERO.txt`** με 4 βήματα εγκατάστασης και `scripts/instalar-snort-opcional.ps1` με `extras/snort/`.

## 2.2.4 - Σνορτ 2.9.x Win64 IDS εγγενές στα Windows 11

- **Παράμετρος ανάπτυξη και κανόνες (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: παθητική ανίχνευση στο φυσικό NIC μέσω Npcap συνυπάρχουν με `WinDivert` (GoodbyeDPI) με 27 κανόνες (`SID 1000001` – `1000081`) για παρακολουθούνται τομείς, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS και WPAD.
- **Διαμονή, ειδοποιήσεις και λειτουργία (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` υπηρεσία, `ntfy` πληροφορίες με DPAPI κρυπτογράφημα χρησιμοποιώντας Tor SOCKS5 με *ποσοστό-περιορισμός* και IP εξυγίανση, `alert.ids` περιστροφή, 1-κλικ σουίτα και πλήρη αναστροφή.

## 2.2.3 - AdGuard Home v1.0 επαληθεύεται και Failsafe εργασία χωρίς ψευδή ειδοποίηση

- **Bootstrap επίσημο AdGuard Home `v1.0.2` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: αυτόματα κατεβάστε ή ενημερώστε `AdGuardHome.exe` σε `v1.0.0` ελέγχοντας την επίσημη SHA-256 (με επιστροφή και `--check-config` χωρίς να αγγίξετε `AdGuardHome.yaml` και `.env`) και ενημερώστε την εικόνα Docker σε `adguard/adguardhome:v1.0.0`.
- **Έλεγχος 14 (`AdGuardHome_Fortress_Failsafe`)** διόρθωση: Προσθέτει `-AtStartup` + `-RepetitionDuration` σκανδάλη, πυρκαγιές πρώτη εκτέλεση κατά την εγκατάσταση και διαχειρίζεται `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) στο `scripts/test_fortress.ps1` για την επίτευξη `28/28` στην πρώτη εγκατάσταση.

## 2.2.2 - Συνολική διόρθωση σφαλμάτων και χάρτης πορείας 5.0.0

- **Προφίλ `privacy` λειτουργία χωρίς σύγκρουση τείχος προστασίας**: Αυτόματη ρύθμιση προφίλ στα Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) και υποστήριξη `--unbound-uid` στο Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-reeling και `deny-any: yes` κανόνες σε Unbound, `NumEntryGuards 1` και `MaxCircuitDirtiness 600` σε Tor και αντι-DoH / WebRTC πολιτικές για**Brave** με Chrome / Edge / Firefox.
- **Sentinel AI και** Βλ.: `data/checked_domains.json` κρατά HMAC hashes με 24 ώρες TTL (με σαφείς τομείς), προσωρινή καραντίνα (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), νέα `scripts/audit-filter-lists.ps1` και `decoy_dns.js` με `crypto.randomInt`.
- **Εκτοξευτές και Docker**: Απορρίφθηκε `PATH` τυφλή αναζήτηση από `.cmd` / `.vbs` δοχεία κανάτας με `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` και `adguard/adguardhome:v0.107.80`.
- **Τεκμηρίωση και χάρτης πορείας**: Ενοποιημένο ισπανικό `SECURITY.md`, `.gitattributes`, το Wiki του GitHub χωρίς `ipnathlp.dll.disabled` και νέο [ROADMAP-5.0.0.md](ROADMAP-5.0.0.el.md) για να αντικαταστήσει παλιούς χάρτες πορείας.

## 2.2.1 - Κρυπτογραφική επίστρωση, DoH / Tor ιδιωτικότητα και εφοδιαστική αλυσίδα

- **Γέφυρα DoH / Tor (`scripts/doh-tor-bridge.js`)**: Χωρίς κεφαλίδα `User-Agent`,
*EDNS0 πλακόστρωση* σε 128 bytes μπλοκ (`--padding-block`, RFC 8467) και
Περιοδική περιστροφή RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * * `ControlPort 9051` προστατεύεται (`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1`) * *: `CookieAuthentication 1` εξ ορισμού με την υποστήριξη
Αυτόματο cookie / κωδικός πρόσβασης χρησιμοποιώντας `Get-FortressTorAuthCommand`.
- * * Αντι-παράβαση αποκλεισμού DoQ / IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh`) *: `853/UDP` και
`443` TCP / UDP άμεσα σε γνωστή δημόσια ανάλυση DoH.
- * * `.env` μυστικά με DPAPI (`scripts/protect-env-secrets.ps1`) και Δίδυμοι μέσω
Τορ (`scripts/ai_dns_guard.js`) * *: Αποκατάσταση προστασίας με `DPAPI:<base64>`
(`LocalMachine`) και `AI_USE_TOR=1` *απέτυχε να κλείσει* για κλήσεις API Διδύμων.
- **Ακεραιότητα Authenticode (`scripts/integrity-check.ps1`) και αλυσίδα εφοδιασμού CI**:
SHA-256 πολλαπλή επεκταθεί σε κρίσιμα δυαδικά με έλεγχο
Authenticode, GitHub Actions που ορίζεται από αμετάβλητη SHA, **CodeQL** ανάλυση,
**SLSA Provenance** atstation in releases and Mermaid validator in CI.
- **Σουίτα με 28** ελέγχους: προσθέτει τον έλεγχο 28 (`ControlPort` επικυρωμένο και
`DOQ_853` / `DOH_IPs` κανόνες).

## 2.2.0 - Σύνδεση δικτύου και τορ

- **Puente Tor hided (`scripts/tor-bridges.ps1`)**: Αναγνώριση παπουτσιών
από `ControlPort 9051` (`-EnsureControl`) και από την επιμονή `firstFailureAt`
εφαρμογή `snowflake` ή `obfs4` επικυρώνοντας νωρίτερα με `tor.exe --verify-config` και
με Reversion `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** επαληθεύεται: opt-in
(`UPSTREAM_ROTATION=1`, καθημερινή εργασία `AdGuardHome_Fortress_UpstreamRotate` για
04: 00), DNSSEC (`AD`), αυστηρές μεταβλητές YAML, `--check-config`
και αυτόματη επαναφορά στη θύρα 53.
- **Εξωτερική opt-in (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` ή loopback) και Telegram (TLS 1.2 +) μόνο εξοπλισμός / επίπεδο / κωδικός / ώρα
UTC χωρίς ερωτηματικά και στοιχεία ψύξης `ALERT_MIN_INTERVAL`.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`)** διαρροή: τραπέζι
φρούριο ` por UID numérico de Tor (` --tor-uid N `), ` -- dry-run ` y ` --check '.
- **Σουίτα με 27** ελέγχους: προσθέτει 24-27 ελέγχους (`privacy`, alpt-in alerts,
γέφυρα / έξοδο Tor και μη συρόμενη περιστροφή).

## Πλάκα 2.1.0 - Το email βγαίνει από το διακομιστή DNS

- Κανάλι αλληλογραφίας **: Οι** διαγράφονται `alert-email.ps1`, ρυθμίσεις
SMTP και `.eml` μηνύματα. Η αλληλογραφία είναι ξεχωριστό θέμα. Ο αναλυτής
Καταγράψτε τις ειδοποιήσεις του στο `data/analyzer-events.jsonl` και στο `analyzer.log`.
- **Αναλυτής:** εξαφανίζεται `-NoEmail` και
Η κατάσταση του JSON παραμένει η ίδια.
- **Σουίτα:** παραμένει σε 23 ελέγχους.

## Parch 2.0.6 - αναλυτής και ιδιωτική αλληλογραφία

- **αναλυτής πραγματικού χρόνου:** εργασία `AdGuardHome_Fortress_Analyzer` κάθε
λεπτά `data/analyzer-state.json` κατάσταση, `data/analyzer-events.jsonl` εκδηλώσεις
και log `analyzer.log`. Υπηρεσίες μεταρρυθμίσεων, DNS, firewall και Upstream Reboot
AdGuard μετά από δύο δυσλειτουργίες και αφήνει ίχνη κάθε επισκευής.
- Προαιρετική γέφυρα **5336: Το** απαιτείται μόνο αν το δηλώσει η YAML. Το προφίλ
Αυτή τη στιγμή χρησιμοποιώντας Tor DNSPort `127.0.0.1:5350` Μια σπασμένη γέφυρα κληρονομιάς δεν μπλοκάρει πλέον
Επιτηρητής και έλεγχος 23.
- **Ιδιωτικό ταχυδρομείο:** SMTP TLS με DPAPI και τοπική `.eml` με ACL
Στρατιώτη. `config/alert-email.json` είναι έξω Git χωρίς διακομιστή SMTP,
Ο αποστολέας και ο παραλήπτης δεν έχουν εξωτερική παράδοση, μόνο τοπικό μήνυμα. Δεν ξέρω.
δεν περιλαμβάνει πίστωση ή λογαριασμό στο πακέτο.
- **Σουίτα:** παραμένει 23 έλεγχοι. Το 23 δέχεται 5350 ή τη γέφυρα
Σύμφωνα με το στημένο ρεύμα.

## Πινακίδα 2.0.5 - επαλήθευση και κλείσιμο

Η πλήρης σουίτα επέστρεψε στο **23 / 23** στα Windows 11. Ο καρδιακός παλμός διορθώθηκε.
και ACL του φύλακα, πρόσβαση σε μανιφέστο, εκκρεμή NetBIOS και δοκιμές
Ότι θα μπορούσαν να δώσουν λάθος θετικό. Όλα τα στοιχεία είναι στο
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.el.md).

- **DNS τελικό:** `127.0.0.1`. DHCP δοκιμάστηκε με κανόνες αντι-escape ανοικτή και
Ο δρομολογητής `192.168.0.1` απέρριψε τις διαβουλεύσεις. Αποτυχία διατήρησης `127.0.0.1`
για να μην σπάσει το διαδίκτυο.
- **Σενάρια:** έμπλαστρα μιας χρήσης έχουν ενοποιηθεί σε
`repair-system.ps1` `test-dhcp-mode.ps1` παραμένει ως διάγνωση με
αυτόματη αποκατάσταση.
- **Δοκιμασίες:** Σουίτα Μεταρρυθμίσεις εξόδους 1 με οποιαδήποτε Flaw ή προειδοποίηση t
συσφίγγοντας τους ελέγχους των εξωτερικών δεσμών, Tor εξόδου, Failsafe ενεργοποιημένη,
και δηλώστε.

## Το πιο σημαντικό πράγμα

- Αναδρομέας του **(Unbound)**: Προφίλ `privacy` που επιλύεται από
Η ρίζα με το τοπικό DNSSEC χωρίς Quad9 ή Cloudflare. Κανένας τρίτος δεν βλέπει το μοτίβο.
Διαβούλευση. Απαιτεί τη λήψη του επίσημου Unbound της ZIP και την επαλήθευση του
SHA256 Ο εγκαταστάτης δεν κατεβάζει δυαδικό με τυφλό πρόσωπο.
- Γέφυρα **DoH / Tor**: AdGuard Home συνομιλίες με `127.0.0.1:5336` τη γέφυρα
(`doh-tor-bridge.js`) ανεβαίνει `127.0.0.1:9050` σε Quad9 DoH. Μεταρρυθμίσεις
παραγωγή `http_proxy`, που δεν καλύπτει το dnsproxy DNS. Χωρίς
Αν η γέφυρα πέσει, το DNS είναι κλειστό.
- **Switchable DNS Προφίλ**: `tor` (από προεπιλογή), `speed`, `censorship` και
`privacy`. Το μπλοκ `FORTRESS-UPSTREAM` ξαναγράφεται με πλάτη,
`--check-config` και αυτόματη rollback επικύρωση. Το παλιό YAML χωρίς
Οι δείκτες μεταναστεύουν κρατώντας φίλτρα, χρήστες και άλλα κλειδιά.
- **Αντιχειριστήριο πλάκα**: Μη αναγνωσμένη ACL, αυτόματη ανάκτηση από
υπηρεσίες, ρολόι με επανάληψη κάθε 5 λεπτά, φρουρά κάθε 10 λεπτά,
Εισερχόμενοι κανόνες για την πολλαπλή πίνακα / SOCKS / Control / DNSPort / Unbound και SHA256
με αποκατάσταση σεναρίου.
- **ιδιωτικό απόρρητο προγράμματος περιήγησης**: Firefox με ομοιόμορφο αποτύπωμα (ζώνη ώρας)
UTC, γλώσσα σε -US), μονωμένα cookies και απενεργοποιημένα WebRTC Chrome / Edge χωρίς
cookies τρίτων και απευθείας WebRTC. Αντιστρέψιμη.
- **Harden τοπικά πρωτόκολλα**: LLMNR, NetBIOS για TCP / IP, WPAD και
SMBv1 (server και client) απενεργοποιημένο με αναστρέψιμη κατάσταση και `-Undo`.
Κλείστε το όνομα δηλητηρίαση και NTLM πίσω στο LAN.
- **απελευθέρωση 2.0.2 Αξιόπιστη**: `workflow_dispatch` απαιτεί μια υπάρχουσα ετικέτα, κάνει
ακριβή checkout, απορρίπτει υποκαταστήματα, υπολογίζει τον τίτλο και επαληθεύει ότι ZIP
περιέχει όλα τα εκδοθέντα αρχεία. Μια εργασία CI επαναλαμβάνει αυτή τη σύγκριση
Σε κάθε ώθηση.
- **Σουίτα με 23** ελέγχους: περιλαμβάνει γέφυρα και απουσία
AdGuard DNS απευθείας συνδέσεις.

## Εγκατάσταση

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Ενεργητικό προφίλ (προαιρετικό, συνιστάται εάν η προτεραιότητά σας είναι η ιδιωτικότητα):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Για να επιστρέψετε στο προφίλ DoH από τον Tor: `apply-dns-profile.ps1 -Profile tor -Restart` (στα Αγγλικά).

## Ενημέρωση από 2.0.4 / 2.0.2 / 2.0.3

1. Αντιγραφή `config/.env` (μην χάσετε).
2. Εκτέλεση του εγκαταστάτη· διατηρεί την υπάρχουσα `AdGuardHome.yaml` αλλά `-Force`.
3. Προσθέστε `DNS_PROFILE=tor` στο `.env` σας (ή αφήστε το προφίλ να γράψει). Η
ο εγκαταστάτης μεταναστεύει το μπλοκ DNS και αυτόματα καταγράφει τη γέφυρα.
4. Εκτέλεση `scripts\protect-fortress.ps1` για εφαρμογή ACL, Guardian και
Ένα μανιφέστο ακεραιότητας.
5. Κάντε επανεκκίνηση και ελέγξτε με τη σουίτα 23 σημείων.
6. Εάν κάνετε αναβάθμιση από 2.0.2 ή 2.0.3, τρέξτε
`scripts\harden-network-protocols.ps1` και `scripts\repair-system.ps1`
(Ο εγκαταστάτης αντιγράφει αυτή τη στιγμή και εφαρμόζει τη σκλήρυνση).
7. Επανεκκίνηση για ολοκλήρωση NetBIOS / SMBv1 Rerun Suite και ζήτηση
Έξοδος 0 με 23 / 23.

## Επαλήθευση συσκευασίας

Το ZIP παράγεται με `git archive` και η ροή εργασίας συγκρίνει με
`git ls-tree -r --name-only <tag>`: εάν ένα αρχείο λείπει ή παραμένει, αποδεσμεύστε
Απέτυχε. Ελέγξτε την ακεραιότητά του:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Ιστορικό συσκευασίας

- **2.0.6** - Απόσυρση ιδιωτικής αλληλογραφίας από τον αναλυτή έργων DNS και Suite
Καμία λειτουργική αλλαγή.
- **2.0.5** - αναλυτής πραγματικού χρόνου, SMTP / DPAPI ιδιωτική αλληλογραφία με `.eml`
τοπική, προαιρετική γέφυρα 5336 και 23 έλεγχος προσαρμοσμένο σε 5350 ανάντη.
- **2.0.4** - πλήρης επαλήθευση 23 / 23, ACL / Heartbeat, πολλαπλή, NetBIOS και
αυστηρούς ελέγχους Συνταξιοδότησης. DNS τελικό `127.0.0.1` εγκριθεί μετά
Ελέγξτε ότι ο δρομολογητής απορρίπτει το DHCP-DNS.
- **2.0.3** - patch ασφαλείας τοπικών πρωτοκόλλων (LLMNR, NetBIOS, WPAD
και SMBv1) και DoH / Tor γέφυρα για να κλείσει dnsproxy DNS διαρροή με
ελέγχει 22 και 23 της σουίτας.
- **2.0.2** - εγχειρίδιο απελευθέρωσης επικυρωμένο με ετικέτα, υπολογισμένο σώμα, ZIP σύγκριση
με δέντρο έκδοσης και κλειστό χρέος 2.0.1 (εκτός από την εκκαθάριση `v2.0.0`,
απαιτείται άδεια αποθήκευσης).
- **2.0.1** - η 2.0.0 ZIP ήταν ελλιπής (50 από 62 αρχεία) επειδή η
Η ροή εργασίας αντέγραψε φακέλους με μια χειροκίνητη λίστα. Τώρα χρησιμοποίησε το `git archive`.
- **2.0.0** - πρώτη κυκλοφορία με Failsecure, `AI_MODE` και Docker προφίλ.
