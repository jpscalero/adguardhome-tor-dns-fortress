# Τροποποίηση log

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Όλες οι αξιοσημείωτες αλλαγές σε αυτό το έργο θα τεκμηριώνονται σε αυτό το αρχείο.

Η μορφή βασίζεται σε [Κρατήστε σε Changelog](https://keepachangelog.com/es-ES/1.0.0/), και αυτό το έργο τηρεί [Semantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Έκδοση 3.0.0 — Φρούριο DNS + Fortress XDR Local v4.5.2 + Snort 76 κανόνες + Ολοκληρωμένη Ανανέωση

- **Ενσωματωμένο Fortress XDR Local (`fortress-xdr/`, v4.5.2):** πλήρης πηγαίος κώδικας χωρίς βαριά δυαδικά/μοντέλα στο Git: loopback API `127.0.0.1:18443` με 256-bit Bearer, 4 μηχανές ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) με fail-closed επαλήθευση SHA-256 (`xdr_integrity.py`), 400 κανόνες Sigma, YARA lazy (TTL 120 s), εγγενής αναγνώστης **Sysmon `wevtapi.dll`** χωρίς υποδιεργασίες PowerShell (`xdr_sysmon.py`), επιχειρησιακό `<NetworkConnect onmatch="exclude">` στο `sysmon-fortress.xml`, αισθητήρας **JA4 σε streaming** (`tshark`), ανιχνευτής **DNS Bypass** (Sysmon 3 έναντι 22 + cache `Dnscache` + αποδιπλοποίηση 60 s), **Memscan RWX** συμβατό με HVCI, **Χρονικό Γράφημα** anti-FP, αυστηρό φίλτρο επιμονής στο μητρώο και **LLM 8B κατ' απαίτηση** (`Foundation-Sec-8B` + Συνήγορος του Διαβόλου) με κλείδωμα `_start_lock`, καθαρισμό ορφανών `llama-server.exe` και **0 MiB VRAM σε αδράνεια**.
- **Επεκταμένο AI DNS Sentinel (`scripts/ai_dns_*.js`):** νέες μονάδες `ai_dns_features.js` (18 σήματα: DGA, phishing/ομόγλυφα, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (σεβαστή allowlist), `ai_dns_llm.js` και `ai-fortress-triage.ps1`, με γέφυρα προς το Fortress XDR `:18443` και αυστηρή απόκρυψη εκτός `AI_MODE=full`.
- **Snort IDS επεκταμένο από 56 σε 76 κανόνες (`config/local.rules`, `extras/snort/local.rules` και `threshold.append`):** 20 νέοι κανόνες (`SID 1000114`–`1000133`) επικυρωμένοι με `snort.exe -T` που καλύπτουν διαρροές DoH TCP/UDP `443` και SNI, υπερμεγέθη ερωτήματα DNS UDP (tunneling), ριπές DNS TCP, διαρροή `.onion`, σύγχρονες θύρες C2 (Cobalt Strike/Sliver/IRC), πλευρική μετακίνηση (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) και ριπές NTP.
- **Θωράκιση ACL και σταθερότητα δικτύου:** τα `Grant-Acl` (`scripts/repair-system.ps1`) και `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) εκκαθαρίζουν αυτόματα υπολειμματικές ρητές ACE τοπικών λογαριασμών (`S-1-5-21-...`)· βελτιώσεις Φάσης 4l, κλιμακωτός Watchdog v3.1 και αντιδραστική εναλλαγή στο `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, τεκμηρίωση και Οδικός Χάρτης:** workflows ενημερωμένα σε ενέργειες Node 24 καρφιτσωμένες κατά SHA + **CodeQL v4 (JavaScript + Python)**, **174 αυτοματοποιημένες δοκιμές** (`140` guard + `11` ΤΝ + `3` admin + `20` XDR pytest), πλήρης ανανέωση σε 12 γλώσσες των `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` και του GitHub Wiki, συν **28 RFC Issues (`#6`–`#33`)**, **5 Milestones** και `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Έκδοση 2.3.0 — ολοκληρωμένος έλεγχος 3–4k

- **Σύνοψη**: ενοποιεί τις φάσεις του ολοκληρωμένου ελέγχου 3, 4 και 4b–4k (πάνω από 12 commits, από `1dba99e` έως `87e2f21`) πάνω στη βάση 2.2.10, με ιδιωτικότητα fail-closed, ACL του Snort ανά πεδία, καθολικά κλειδώματα χωρίς `Users`, DoH IPv6 στο nftables και τεκμηρίωση σε 12 γλώσσες.
- **Επιλυμένα μπλοκαρίσματα (F-01..F-31, ανά κατηγορία)**: ασφάλεια και ιδιωτικότητα (fail-closed εξ ορισμού, έλεγχος HTTP 2xx, καθαρισμός κεφαλίδων, απομόνωση SOCKS)· ταυτοχρονισμός και κλειδώματα (`Global\FortressStateLock`, watchdog, αναλυτής και failsafe)· άδειες και ανάπτυξη (επαληθευμένο αυστηρό ACL, έλεγχος `$LASTEXITCODE`, ανάπτυξη `verify_snort.ps1` και `uninstall_fortress.ps1`)· Snort (threshold, mutex, κανόνες και ψευδείς συναγερμοί)· και ποιότητα (CI, PSSA, i18n κατά σκελετών και επικυρωτές).
- **Αλλαγές συμπεριφοράς**: το failsafe είναι fail-closed εξ ορισμού και η έκτακτη ανάγκη απαιτεί `FAILSAFE_ALLOW_FAILOPEN=1`· το ACL του `C:\Snort` εφαρμόζεται ανά πεδία με RX στα scripts· τα καθολικά mutex αφαιρούν το `Users`· το `nftables-fortress.sh` μπλοκάρει DoH IPv6 σε 443 TCP/UDP· τα `install_fortress.ps1` και `setup-snort.ps1` αναπτύσσουν τα `verify_snort.ps1` και `uninstall_fortress.ps1`· το PSScriptAnalyzer μένει με 0 μπλοκαρίσματα.
- **Νέα αρχεία**: `config/public_suffix_list.dat` (πραγματικό PSL για τον φύλακα) και `verify_snort.ps1` αναπτυγμένο σε `C:\AdGuardHome` και `C:\Snort`.
- **Μετεγκαθυστερημένα μετά την έκδοση**: F-25 (digests Docker), F-26 (εγγενείς κίνδυνοι), F-36 (καθαρισμός host) και 4k-mini-3 (4 μικρές παρατηρήσεις).

## [2.2.10] - 2026-12-18

### Φάσεις 4–4j — ολοκληρωμένος έλεγχος, watcher Snort έτοιμο για ανάπτυξη και τεκμηρίωση (2026-12-20)

- **Φάση 4 (`1dba99e`)**: δικαστική διόρθωση των ελαττωμάτων του ελέγχου `e8a597b`: failsafe ανά προφίλ, αυστηρό ACL στα `repair-system.ps1` και `protect-fortress.ps1`, IPv6 στο failsafe, `event_filter` Snort και τεκμηρίωση των 7 βασικών κανόνων σε 12 γλώσσες.
- **Φάση 4b (`4075f12`)**: στοχευμένη διόρθωση: ξεχωριστή κλειδαριά `Global\FortressAnalyzer` ανεξάρτητη από το watchdog, υποχρεωτικά `fortress-health.ps1` και κλειδαριές στο `setup-snort.ps1`, και σχέδιο ACL Snort ανά πεδίο.
- **Φάση 4c (`2cb25ea`)**: το `protect-fortress.ps1` δημιουργεί ορίσματα `icacls` με ξεχωριστές παραχωρήσεις και μεταδίδει τον κωδικό εξόδου· το `setup-snort.ps1` αποφεύγει την αυτοαντιγραφή του `revert_snort.ps1`.
- **Φάση 4d (`bfaf825`)**: αυτοαντιγραφή του `watchdog.ps1` μέσω `Copy-SnortRevertIfNeeded -FileName`· το `install_fortress.ps1` μεταδίδει τον κωδικό εξόδου του `protect-fortress.ps1`.
- **Φάση 4e (`4302a87`)**: το `harden-env-acl.ps1` δεν δίνει Modify στον ιδιοκτήτη, αφαιρεί το ACE του και ελέγχει `$LASTEXITCODE`· το `install_fortress.ps1` μεταδίδει τον κωδικό εξόδου.
- **Φάση 4f (`e445c48`)**: το `test_fortress.ps1` διαχωρίζει αποτυχίες και προειδοποιήσεις, και η έξοδός του εξαρτάται μόνο από `$failCount`· το `install_fortress.ps1` ελέγχει την έξοδο και τελειώνει με ρητό `exit 0`.
- **Φάση 4g (`81e22e5`)**: το `Assert-SnortScriptNotUserWritable` επιτρέπει RX και απορρίπτει μόνο δικαιώματα εγγραφής μη προνομιούχων SID.
- **Φάση 4h (`73c30ac`)**: το `harden-env-acl.ps1` αφαιρεί ACE κατά προνομιούχο SID και είναι ανεξάρτητο από την ανύψωση· το `setup-snort.ps1` επανεκκινεί το `Snort_Notify_Watcher` μετά την ανάπτυξη του ενημερωμένου σεναρίου.
- **Φάση 4i (`7a3744f`)**: το `snort-notify.ps1` δεν εφαρμόζει `icacls` σε `state` ή στην ουρά ως LOCAL SERVICE· γράφει το αρχείο εκκίνησης πριν την αρχικοποίηση της ουράς και καταγράφει την αποτυχία με `WARN`.
- **Φάση 4j (αυτός ο κλάδος)**: διορθώσεις P0/P1/P2 (F-02..F-15, F-17, F-18): ACL του `alert.ids` μετά την περιστροφή, `fortress-health.ps1` στο ACL με RX, ατομική ουρά με Modify, CI με `npm test`, PSSA χωρίς κανόνες αποκλεισμού, κλειδαριά στο `rotate-upstream.ps1`, εκκίνηση watcher μετά το ACL με Ready/Running και έναυσμα 5 λεπτών, παρακολούθηση εργασιών Snort, `$LASTEXITCODE` σε ACL και ακεραιότητα, `InnerException` χωρίς μυστικά, εξισορροπημένο `suppressedBySid`, `decoy_dns.js` χωρίς μέτρηση `ENOTFOUND`/`ENODATA`, αφαίρεση εργασιών Snort και κρυπτογραφικό RNG· τεκμηρίωση σε 12 γλώσσες και 109 δοκιμές. Αναβολή στο 4k: F-16, F-19, F-20, F-23..F-28 και πλήρες εκθετικό backoff.
- **Φάση 4l (αυτός ο κλάδος)**: διορθώσεις v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 και D-01/D-02): `decoy_dns` χωρίς παρενέργειες εισαγωγής, κλειστό `-RefreshNetwork` με `snort.exe -T`, IPv6 με καταστάσεις και ενεργό `::1`, mutex με ιδιοκτησία, backup ACL και μυστικά DPAPI fail-closed, επιλεκτικό manifest AdGuard Home με backup και rollback, ατομικό nftables με `nft --check`, CI Windows και 124 δοκιμές. Αναβολή για v2.3.2: A-08, B-02, A-25, A-26 και ανακατασκευές.
- **Φάση 4k (αυτός ο κλάδος)**: F-29/F-30/F-31 (ανάπτυξη `verify_snort.ps1` και `uninstall_fortress.ps1`, ψευδές θετικό `2147946720` μόνο με watcher Running), F-16 (DoH IPv6 στο nftables), F-32 (PSSA χωρίς εξαίρεση `Invoke-Expression`), F-34 (προειδοποιήσεις κατά την εγγραφή κατάστασης), F-10 (εκθετικό backoff 180/360/720 s), F-19 (δοκιμές συμπεριφοράς), F-33/F-35/F-20 (έγγραφα 12 γλώσσες, 56 κανόνες, 29/29, 109 δοκιμές). Αναβολή: F-25, F-26, F-28 και F-36.


### Φάση 3 — διορθώσεις και επαλήθευση (2026-12-19)

- **Failsafe και ACL**: έλεγχος κανόνων ανά προφίλ και ρύθμιση, DNS IPv4/IPv6 με καταστάσεις επιτυχίας, μερικής και αποτυχίας, ειδοποιήσεις εκτός κλειδώματος, πραγματική επίλυση μετά την εκκίνηση AdGuard, ανάγνωση CRLF του `.env` και αυστηρές επαληθευμένες ACL στο `repair-system.ps1` για `config`, `data` και `logs`.
- **AI DNS Guard, Snort και ταυτοχρονισμός**: καραντίνα μετά το `set_rules` με rollback και ατομική εγγραφή, επικύρωση RFC και πραγματική PSL, αποκρυμμένα logs, εγκατάσταση Snort και στις δύο διατάξεις με ρητό σφάλμα χωρίς υπηρεσία, υποχρεωτικό sidecar SHA-256, `Snort_NetRefresh` κάθε 15 λεπτά, mutex με ρητή DACL και cooldown GoodbyeDPI.
- **Τεχνικό χρέος και δοκιμές**: διόρθωση quoting curl, λιγότερος θόρυβος Decoy DNS (90–240 s προεπιλογή), δυναμικές μεταβλητές δικτύου Snort και 59 δοκιμές Node με προσομοιώσεις AI Guard, failsafe, mutex, ACL και διατάξεων Snort στο `tests/fixtures`.

### Διορθώθηκε (κλειστός έλεγχος)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Έγραψα `Password:` άδειο επειδή η γραμμή 164 εξακολουθούσε να χρησιμοποιεί `$Password` (εξαλειφθεί από τη μετανάστευση στο `-InputFile`). Τώρα χρησιμοποιήστε `$panelSecret`, καθαρίστε τη μεταβλητή στη μνήμη αμέσως μετά την εγγραφή του αρχείου και ελέγξτε `$LASTEXITCODE` μετά `icacls` (αν η ACL αποτύχει, διαγράψτε το αρχείο και εγκαταλείψετε πριν γράψετε τον κωδικό πρόσβασης).
- **`scripts/snort-notify.ps1`**: Αντικατέστησε το ανύπαρκτο `S-1-5-32-519` SID από το `S-1-5-32-544:F` (Διοικητικοί) στο ACL του αρχείου ώρας `.curlcfg`. Το αρχείο δημιουργήθηκε κενό, με `icacls` και μόνο URL / ενδεικτικό αν `$LASTEXITCODE` είναι 0. Διαφορετικά, διαγράφεται και επιστρέφει `acl-failed`. `Save-NotifyEnv` επαληθεύει επίσης ACL πριν από την εγγραφή `notify.env`.
- **`scripts/instalar-todo.ps1` και `scripts/preparar-config-inicial.ps1`**: Οποιαδήποτε κλήση στο `icacls` σχετικά με εφήμερα αρχεία ή `.env` ελέγχει `$LASTEXITCODE` πριν από την εγγραφή μυστικών.
- **`tools/check-ps-syntax.ps1` και `tools/check-ps-param-collisions.ps1`**: αποκλείουν `.git`, `node_modules` και `dist` και έτσι η `npm run lint:ps` επιστρέφει 0 με εγκατεστημένες εξαρτήσεις. Το IQ εφαρμόζει το ίδιο φίλτρο σε παρσέους, BOM και PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: νέα παράμετρος `-Pause` και αυτόματη τελική παύση σε διαδραστικές εκτελέσεις (εκτός `COMPROBAR.cmd` / npm) για να διαβάσετε την περίληψη 28 / 28 πριν κλείσει το υπερυψωμένο παράθυρο.
- **`tools/check-i18n.py` anti-stub**: Απαγόρευση των συνοπτικών σημάτων, απαιτεί ενότητα ισοτιμίας `##` (≥ 80%), μήκους και πραγματικών παραγράφων έναντι των ισπανικών και ελέγχει ότι `README`, `AUDITORIA`, `CHANGELOG` και `RELEASE-NOTES` έχουν διαφημιστεί με την τρέχουσα έκδοση και στις 12 γλώσσες.
- **Πλήρης μεταφράσεις**: Αντικαταστάθηκε 36 Abstracts `de` / `el` / `sv` από πλήρεις μεταφράσεις των 12 οικογενειών και ενημερωμένες παραλλαγές `fr` / `zh` / `ru` / `pt` / `pl` / ZQAQZ / `it` / `ar` κατεψυγμένα σε 2.2.3. `README.en.md` συνιστά `INSTALAR-TODO.cmd`; `AUDITORIA*.md` ενημέρωση σε v2.2.10.
- **Wiki**: 12 πλήρεις γλώσσες για όλες τις τεχνικές σελίδες (χωρίς συνοπτική κάλυψη 22 γραμμών) με select bar, Γοργόνα και έγκυρους εσωτερικούς συνδέσμους.
- **Παρότητα και λειτουργία**: Η `.gitattributes` θέτει `*.ps1`, `*.cmd` και `*.rules` στο CRLF και το Hashes SHA-256 της `C:\Snort` ταιριάζει 100% με το Rep. `VER_SNORT.exe` (Visor WinForms of `jpscalero/snort-fortress` v1.1.0, χωρίς υπογραφή) αποσύρθηκε από `C:\Snort` μετά από backstopping και έγγραφο. Μεταρρυθμισμένη πολλαπλή με `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (επικυρωμένο σήμα της Adcare Software Limited) και να τεκμηριώσετε τη διαφορά με μια καρφίτσα εγκαταστάτη v1.0.0.

## [2.2.9] - 2026-12-18

### Διορθώθηκε (ασφάλεια και ιδιωτικότητα)

- Το **`scripts/snort-notify.ps1` απέτυχε - έκλεισε το**: με ενεργό `ViaTor` δεν κάνει πλέον `https-direct` σιωπηλή επιστροφή (πραγματική IP διαρροή σε `ntfy`). Η άμεση αποστολή απαιτεί ρητή `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Αν η Tor αποτύχει, `[WARN]` με κωδικό και εκκρεμή γεγονότα με περιορισμένη reattempt (`--max-time 8`), Κάλτσες τυχαιοποιημένη credential (`IsolateSOCKSAuth`) και 60 g cooldown είναι καταχωρημένα με έναν εξαιρετικό κώδικα και γεγονός. `config/.env.example` έγγραφο `SNORT_NTFY_STRICT_TOR=1`.
- **Κρυπτογραφημένα επαληθευμένος εγκαταστάτης (`scripts/descargar-componentes.ps1`)**: Αναφερθείσες εκδόσεις και SHA-256 (AdGuard Home v1.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) και Authenticode επικύρωση της `AdGuardHome.exe` (`Adguard Software Limited`) φίρμα πριν από την απόσυρση ή την ανάπτυξη τυχόν αποβολές διαφορών με τον κωδικό 1.
- **Zero Κρυμμένες online εντολές**: `instalar-todo.ps1`, `asistente-adguard.ps1` και `preparar-config-inicial.ps1` δίνεται ένας κωδικός πρόσβασης εφήμερου αρχείου με ACL `SYSTEM` / `Administradores` καταστραφεί στο `finally`. `PANEL-CREDENCIALES.txt` και `.env` γεννιούνται με περιορισμένη ACL. Αφαιρεί το `-SkipEnvAcl`.
- **Σταθερότητα (`scripts/failsafe-dns.ps1`)**: πραγματικό UDP DNS με `TimeoutMs=6500` (αγοραστής από `upstream_timeout`), αρκετούς γύρους με `ProbeAttempts` / `ProbeDelaySeconds` και επιπλέον έλεγχο υπηρεσιών και SOCKS 9050 πριν από το άνοιγμα αντι-escape κανόνες.
- **Σνορτ ενοποιημένη**: `1000103` (`dsize:>512`) και `1000110` - `1000112` (`pcre` Δεσμευμένοι σε πραγματικούς κανόνες παράτασης `snort-logrotate.ps1` Σύνδεση purga NSSM (συντηρεί 10) και έσπασε `snort-notify.log` βουμπέλη `Global\FortressSnortService` μεταξύ `watchdog.ps1` και `snort-health.ps1` `setup-snort.ps1` Μητρώα `Snort_Health` και `AdminOnly=1` σε Npcap `extras/snort/*` είναι `scripts/` Περιτυλίγματα `verify_snort.ps1` και `snort-manager.ps1` ευθυγραμμισμένο με `jpscalero/snort-fortress` v1.1.0.
- **CI και PSSA**: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` στο 0, `tools/check-version.py`, `tools/check-links.py` και `tools/check-i18n.py` ενσωματωμένα.
- **Τεκμηρίωση**: Reacted links (`ROADMAP`, `LIMITS`), συνεπείς εκδόσεις 2.2.9 και**καλύπτουν 12 γλώσσες** στις 21 οικογένειες ντοκιμαντέρ και στο Wiki.

## [2.2.8] - 2026-12-18

### Διορθώθηκε

- **`scripts/test_fortress.ps1` χωρίς διαχειριστή παρήγαγε ψευδή σφάλματα (commit `e3487c3`)**: Όταν τρέχεις από ένα ανυψωμένο PowerShell κονσόλα, `C:\AdGuardHome`Η προστατευμένη ACL απέτυχε να διαβάσει και να συμβουλευτεί την "Απορρίπτεται η πρόσβαση" και η Σουίτα σημείωσε 21 / 28 ακόμα και αν ο εξοπλισμός ήταν εντάξει (AVSO στο check 14 "Failsecure task" χωρίς ανιχνεύσιμες εργασίες). ΣΦΑΛΜΑ κατά τον έλεγχο 16 όπως ελέγχουν `AdGuardHome.exe` ΣΦΑΛΜΑ κατά τον έλεγχο 20 στο `Get-Acl` / ανάκτηση απέτυχε κατά τον έλεγχο 21 με "διαμορφωμένο λάκκους" απέτυχε κατά τον έλεγχο 23 με "διακοπή γέφυρα"). Τώρα το σενάριο ελέγχει αν εκτελείται ως Διαχειριστής (`WindowsPrincipal.IsInRole`) και αν όχι, αναπαράγεται σε υπερυψωμένο παράθυρο με UAC (`Start-Process -Verb RunAs`, `-NoExit` για τη διατήρηση της εξόδου) και τελειώνει με τον κωδικό 1. σε περίπτωση ακύρωσης της ανύψωσης, αναφέρεται η χρήση `COMPROBAR.cmd` ή PowerShell ως Διαχειριστής. Έλεγχος 16 χρήσεων `$env:FORTRESS_DIR` (από προεπιλογή) `C:\AdGuardHome`) και `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` για να αποφευχθεί η έκτρωση με άδεια. Καμία μεταβολή σε άλλους ελέγχους και `COMPROBAR.cmd`.

### Έλεγχος

- **Πραγματικός εξοπλισμός (2026-12-18)**: με υψηλό σενάριο, `test_fortress.ps1`**28 / 28**και `integrity-check.ps1 -Verify`**49 αμετάβλητα αρχεία** `integrity-check.ps1 -Create` αναγεννήθηκε `fortress.manifest.json` και `config\baseline` μετά την ανάπτυξη `C:\AdGuardHome\test_fortress.ps1`. CI και CodeQL πράσινο στο `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Προστέθηκε

-  **23 νέοι τοpiικοί κανόνε (`SID 1000090` – `1000112` Αναθ. (1)**: SSH ακαθάριστη δύναμη (`1000090`) και ΣΠΑ (`1000091`), κοινή σάρωση θύρας (`1000092`), SYN (`1000093`) και το Flood ICMP (`1000094`) έναντι της προστατευόμενης μηχανής, απομακρυσμένη πρόσβαση από έξω από το LAN (`1000095`), Διαθέσιμες δαπάνες του Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), ΣΠΑ (`1000099`), SSDP / UPnP (`1000100`) και VNC (`1000104`), πίσω θύρα / C2 εξερχόμενη (`1000101`) και τις περιόδους (`1000102`), υψηλή (`1000103`), χρήστες `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) και `Go-http-client` (`1000109`), λήψεις `.exe` (`1000110`), `.ps1` (`1000111`) και `.bat` (`1000112`) από HTTP. Σύνολο:**55 κανόνες** μέσα `config/local.rules` και `extras/snort/local.rules`.
- **Διευθυντής IDS Snort (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: πρόγραμμα κονσόλας με 12 επιλογές (κατάσταση, ειδοποιήσεις, κανόνες και αναζήτηση από SID, διαμόρφωση, επαλήθευση, υπηρεσία, περιστροφή, ειδοποιήσεις ntfy, ακεραιότητα, πλήρης αναφορά, εργασίες και λεπτομερή βοήθεια) και `-Opcion N` απευθείας με `-Lineas`, `-Sid` και `-VerifyArgs`.
- **Φίλτρα κατά του θορύβου για νέους κανόνες**: `extras/snort/threshold.append` και `C:\Snort\etc\threshold.conf` περιορίζουν κάθε νέα IAD ανά πηγή (60 g για `1000090` - `1000095`, 120 g για `1000096` - `1000112`).
- **Multicast τοπική στο `HOME_NET`**: Το `config/snort.conf.template` χρησιμοποιεί το `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` έτσι ώστε το LAN SSDP / UPnP να μην συμπίπτει με το `!$HOME_NET` και να μην σηματοδοτεί τον κανόνα `1000100`.

### Διορθώθηκε

- **Ψευδώς θετική SSDP / UPnP**: Ο κανόνας `1000100` σηματοδότησε τοπική κίνηση προς `239.255.255.250:1900`. Συμπεριλαμβανομένης της `224.0.0.0/4` στη `HOME_NET`, σταματήστε να ειδοποιείτε το νόμιμο multicast.

### Έλεγχος

- **Snort 2.9.20 στην παραγωγή (2026-12-18)**: `snort -T` OK με**55 κανόνες**`SnortIDS` `Running` και δηλώθηκαν τα πραγματικά γυρίσματα του `1000090` (μειωμένη δύναμη SSH στο Loopback), του `1000101` (λιμάνι 4444), του `1000105` (με μπούκλα χρήστη) και του `1000110` (με φορτίο) `.exe`· Το τοπικό SSDP δεν δημιουργεί πλέον σήματα `1000100`· `verify_snort.ps1`**28 / 28 OK** και άμεσα δοκιμασμένος διαχειριστής (επιλογές 1-4, 10-12) και με διαδραστικό μενού.

## [2.2.6] - 2026-12-18

### Διορθώθηκε

- **Snort παρακολούθηση με Rev 3 (`verify_snort.ps1`)** κανόνες: Η δοκιμή HTTP στέλνει μια αίτηση με `Host: wpad` για να ενεργοποιήσει το `1000071` SID (`content:"wpad"; http_header`), ελέγχει το `1000072` SID (`/wpad.dat` στο `http_uri`) και μετακινεί το RDP (`1000040`) δοκιμής για Loopback έναντι `$LOCAL_IP:3389`, που είναι ο πραγματικός προορισμός του κανόνα. Πριν, το RDP δοκιμάστηκε κατά της πύλης και το WPAD με το `Host: facebook.com`, οπότε και οι δύο έλεγχοι έδωσαν AVSO ενώ οι κανόνες λειτούργησαν.
- **Ενοποιημένοι τοπικοί κανόνες (`config/local.rules`, `extras/snort/local.rules`)**: και τα δύο αντίγραφα έχουν τους ίδιους κανόνες 32 rev3 στο ASCII και χρησιμοποιούν `$GATEWAY_IP` σε DNS (`1000050` / `1000051`) κανόνες διαφυγής αντί για ένα σταθερό IP. `scripts/setup-snort.ps1` και `scripts/instalar-snort-opcional.ps1` εγκαθιστούν το ίδιο σύνολο.

### Έλεγχος

- **Snort 2.9.20 παραγωγή (2026-12-18)**: `SnortIDS` υπηρεσία (`Automatic`, `Running`), `snort.exe` ενεργοποιημένη, `alert.ids` αυξάνεται, `Snort_Health`, `Snort_LogRotate` και `Snort_Notify_Watcher` εργασίες σωστό, `integrity-check.ps1 -Verify` OK (49 αρχεία) και `verify_snort.ps1`**28 / 28 OK**. Οι κληρονομικές άδειες `C:\Snort\snort-notify.ps1` αποκαταστάθηκαν (επιτρέπονται μόνο `SERVICIO LOCAL` και μπλοκάρονται χειροκίνητη δοκιμή ώθησης).

## [2.2.5] - 2026-12-18

### Διορθώθηκε

- **Failsafe DNS με πραγματικό καθετήρα ανάλυσης (`scripts/failsafe-dns.ps1`)**: καθώς και τον έλεγχο ότι AdGuard Home ανοίγει θύρα 53 (TCP), κάνει μια πραγματική DNS (UDP 53 να `127.0.0.1`) διαβούλευση των γνωστών ονομάτων. Αν το AdGuard απαντήσει αλλά δεν λύσει (DoH / Tor bridge), μετακινήστε στο**κατάσταση έκτακτης ανάγκης** (δημόσια DNS `1.1.1.1` / `1.0.0.1` και κανόνες κατά της διαρροής) έτσι ώστε να αποφευχθεί η έξοδος από τον εξοπλισμό χωρίς το Διαδίκτυο. Για άλλη μια φορά, επαναφέρετε μόνο τη λειτουργία του φρουρίου (`127.0.0.1` + κανόνες). Πριν, μια πτώση του Tor με τον AdGuard ζωντανό άφησε το DNS χωρίς ανταπόκριση και τον υπολογιστή χωρίς το Internet χωρίς να ενεργοποιηθεί έκτακτης ανάγκης.
- **Επανέναρξη της Tor με αποτυχημένη έξοδο (`scripts/watchdog.ps1`)**: εάν ένας τελικός έλεγχος ανιχνεύσει την έξοδο της Tor σε 2 συνεχόμενους ελέγχους (αν και η θύρα SOCKS5 9050 παραμένει ανοικτή), επαναφέρετε την υπηρεσία `tor` με μια αναμονή 5 λεπτών μεταξύ της επανεκκίνησης. Μόλις ξεκίνησε εκ νέου μόνο αν το λιμάνι 9050 ήταν κλειστό.

### Έλεγχος

- **Πραγματικός εξοπλισμός (2026-12-18)**: Το `scripts/test_fortress.ps1` Suite da**28 / 28**. Αναδιατυπωμένα σενάρια που ακολούθησαν προηγούμενες εκδόσεις (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) ενημερώθηκαν, η SHA-256 με `integrity-check.ps1 -Create` (49 αρχεία) αναγεννήθηκε και η `data\adguard-home.sha256` ενημερώθηκε στο υπογεγραμμένο δυαδικό AdGuard Home v1.02. DNS, HTTPS, Tor, DoH γέφυρα και ρολόι δοκιμαστεί σε λειτουργία.

## [2.2.4] - 2026-12-14

### Προστέθηκε

- **Ένα βήμα εγκατάστασης (`INSTALAR-TODO.cmd`)**: για αρχάριους. Λήψη
AdGuard Home, Tor και GoodbyeDPI από τις επίσημες σελίδες τους, πλήρης
Βοηθός του AdGuard Home από API (χωρίς πρόγραμμα περιήγησης), εφαρμόζει φρούριο,
εγκαταστήστε τις υπηρεσίες και ελέγξτε το αποτέλεσμα. Snort είναι προαιρετική και
Ερώτηση στο τέλος.
- **`scripts/descargar-componentes.ps1`**: λήψη και αποσυμπίεση AdGuard Home,
Tor Expert Bundle και GoodbyeDPI. Αδύναμο υποστηρίζει `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: δημιουργεί το χρήστη και τον κωδικό πρόσβασης του πίνακα
με `/control/install/configure` και κρατά τα διαπιστευτήρια στο
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: εκτελέστε και τα 8 βήματα και γράψτε
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**και**`extras\snort\`**: ενσωμάτωση
Σνορτ μόνο αν είναι ήδη εγκατεστημένο. Αν λείπει, δείχνουν τον οδηγό και δεν αστοχούν.
- **`LEEME-PRIMERO.txt`**: 4 βήμα σύντομο εσωτερικό πακέτο.

### Αλλαγή

- Οι εξαιρετικές μεταφράσεις των `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` και `docs/LINUX` σε 10 γλώσσες ενσωματώνονται στο αποθετήριο.

### Ασφάλεια

- Ο κωδικός πρόσβασης του πίνακα **δεν είναι πλέον γραμμένος στα αρχεία καταγραφής εγκατάστασης**
(`instalar-todo.log`). Παραμένει μόνο στο `PANEL-CREDENCIALES.txt` και στο
`config\.env`.

## [2.2.3] - 2026-12-14

### Προστέθηκε

- **Native ενσωμάτωση του Snort 2.9.x Win64 IDS στα Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Συνταξιοδότηση σε παθητική λειτουργία IDS στον φυσικό προσαρμογέα LAN μέσω Npcap (`LoopbackSupport=1`, `checksum_mode: none`), συνυπάρχουν με `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) και `tor` (`127.0.0.1:9050`).
  - 27 τοπικούς κανόνες (`SID 1000001` – `1000081`) για τους παρακολουθούνται τομείς, CMI σε LAN, Nmap σαρωτές (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT εκτός AdGuard / Tor, τοπική ανακάλυψη (mDNS / LLMNR / NBT-NS) και επιθέσεις WPAD.
  - `SnortIDS` επίμονη υπηρεσία με NSSM, παρακολούθηση και αυτο-ανάκτηση σε `scripts/watchdog.ps1`, αυτόματη περιστροφή καταγραφής (`snort-logrotate.ps1`), 1-click κουπόνι (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) και καθαρή αναστροφή (`revert_snort.ps1`).
  - Εντοπισμένες ειδοποιήσεις ώθησης με DPAPI (`LocalMachine`) και υψηλής εντροπίας `ntfy` θέμα μέσω Tor SOCKS5 (`snort-notify.ps1`) με *ποσοστό-limit* (20 s / 60 s από SID και raffle κορυφή) και εσωτερική IPv4 / IPv6 IQ απολυμαντικό.

## [2.2.2] - 2026-12-02

### Προστέθηκε

- **Bootstrap AdGuard Home `v1.0.0` επαληθεύτηκε από SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: κατεβάστε ή ενημερώστε αυτόματα το `AdGuardHome.exe` σε `v1.0.0` επικυρώνοντας το επίσημο hash του SHA-256, κάντε back up / rollback και ελέγξτε το `--check-config` χωρίς να αγγίξετε το `AdGuardHome.yaml`, το `.env` και το `data/`.

### Αλλαγή

- **Docker ενημερώθηκε σε AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: ενημερώνει την ετικέτα `adguard/adguardhome:v0.107.80` σε `adguard/adguardhome:v1.0.0` και την τοπική εικόνα `fortress-tor:2.2.2`.

### Διορθώθηκε

- **False`AVISO` σε `AdGuardHome_Fortress_Failsafe` 14 check (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Καταγράψτε το `-AtStartup` με 3650 ημέρες `-RepetitionDuration`, εκτελέστε το `AdGuardHome_Fortress_Failsafe` μετά την εγκατάσταση για να επικυρώσετε την πρώτη εκτέλεση ως `SYSTEM`, και διαχειριστείτε το `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) κατά τον έλεγχο 14 που δείχνει τον δεκαεξαδικό κώδικα αν υπήρξε πραγματική δυσλειτουργία.

## [2.2.1] - 2026-12-01

### Διορθώθηκε

- **Firewall με προφίλ `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: διορθώνει το μπλοκ εξόδου `53/UDP+TCP` για `unbound.exe` ενώ ενεργοποιεί ή ελέγχει το αναδρομικό προφίλ `privacy`, προσαρμόζοντας τους κανόνες ανά προφίλ (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` και `--unbound-uid` σε `nftables`).
- **Αντι-DoH πολιτικές και ιδιωτικότητα για Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Επέκταση `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` και `WebRtcIPHandlingPolicy` σε Γενναίο (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **Συμπλήρωση προτύπων AdGuard Home και Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: απενεργοποιημένος `hostsfile_enabled` και `handle_ddr`, `statistics.interval` α `24h` και προσθέτει αντιαρνητικό (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` και `harden-short-bufsize: yes` μέσα Unbound.
- **Tor `torrc` όπως ορίζεται (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Πρόταση 236), `MaxCircuitDirtiness 600` (10 λεπτά με `IsolateSOCKSAuth`) και απόσυρση από `CircuitBuildTimeout 10` αγνοείται από `LearnCircuitBuildTimeout`.
- **Sentinel AI με καθαρό και σε καραντίνα TTL (`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` αποθηκεύει μόνο `hmac:` λάκκους με αλάτι και TTL 24 h (μετανάστευση κληρονομικά αρχεία) και `blockDomain()` διαχειρίζεται σφραγισμένη καραντίνα με λήξη (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- Ελεγκτής Εξωτερικής Λίστας **(`scripts/audit-filter-lists.ps1`)**: επιθεωρημένες κρύπτες φίλτρου στο `data/filters` για την ανίχνευση ενέσεων `$dnsrewrite` ή απρόσμενων εξαιρέσεων `@@`.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: Αντικατέστησε το `Math.random()` με το `crypto.randomInt` με τριγωνική κατανομή προσαρτημένη στο jitter.
- **Χωρίς κίνδυνο `PATH` αεροπειρατεία pitchπτης (`launchers/*.cmd`, `launchers/*.vbs`)**: αφαιρεί την ανασφαλή επιστροφή στο `node` στο `PATH` και ψάχνει μόνο για την απόλυτη εμπιστοσύνη (δίκαιο-κλειστό) διαδρομές.
- **Docker tipping (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: προσθέτει `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` και `fortress-tor:2.2.1`.
- **Ντοκιμαντέρ συνοχή και τέλος γραμμής (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` για LF / CRLF determinists, `SECURITY.md` πλήρως στα ισπανικά, ειλικρινή τεκμηρίωση του `privacy` (root traffic) `53/UDP` και `Quad9 + Cloudflare` (διαμορφώσιμο από `DOH_UPSTREAMS`) και συγχρονισμό του Wiki του GitHub εξαλείφοντας τη μετάλλαξη `ServiceDll`.

### Αλλαγή

-  **Νέος χάρτης πορείας `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: υποκαθιστά και απομακρύνει τα παλαιά `docs/ROADMAP*.md` και `docs/ROADMAP-3.0.0*.md`, ενίσχυση όλων των ορόσημων και κριτηρίων εξόδου (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Προστέθηκε

- **Προηγμένη ιδιωτικότητα του DoH / Tor (`scripts/doh-tor-bridge.js`)** γέφυρα:
Συνταξιοδότηση Κεφαλίδας Αναγνώρισης `User-Agent`, προστέθηκε *EDNS0 πλακόστρωση*
(RFC 8467 στα 128 bytes με `--padding-block`) για τον μετριασμό
TLS / HTTP2 ανάλυση μεγέθους πακέτου και τακτική εναλλαγή διαπιστευτηρίων
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 λεπτά).
- * * Υποχρεωτική ταυτοποίηση σε `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`) * *: `CookieAuthentication 1` από προεπιλογή και βοηθός
Μετοχή `Get-FortressTorAuthCommand` (κωδικός πρόσβασης ή δεκαεξαδικό cookie) με
Ισχυρή μετανάστευση μέσω `-EnsureControl`.
- * * Δημόσιο -Bypass LoQ και DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`) * *: προσθέτει σαφή μπλοκ του
DNS-over-QUIC (`853/UDP`) και λιμένας `443` TCP / UDP απευθείας στην ανάλυση DoH
πληροφορίες σχετικά με τα Windows Firewall και `nftables`.
- * * DPAPI εικόνα των μυστικών στο `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`) *: αριθμός σε ηρεμία
ευαίσθητα πλήκτρα (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, σημεία συναγερμού και
`TOR_CONTROL_PASSWORD`) με `DPAPI:<base64>` (`LocalMachine`), μπορούν να αποκρυπτογραφηθούν σε
πτήση από PowerShell και Node.js.
- **κλήση από Rye AI σε Δίδυμους από Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` από προεπιλογή σε `generativelanguage.googleapis.com:443` σε
SOCKS5 `127.0.0.1:9050` σε *Αποτυχία-κλειστή λειτουργία* (χωρίς άμεση διαρροή για να καθαρίσει).
- **Επαλήθευση Authenticode σε δυαδικά (`scripts/integrity-check.ps1`)**:
Το μανιφέστο SHA-256 παρακολουθεί σήμερα `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` και `tor.exe` με τους
κατάσταση και δακτυλικό αποτύπωμα υπογραφής Authenticode.
- * * Supply Chain Security στο GitHub (`.github/workflows/*.yml`,
`tools/check-mermaid.js`) * *: όλα τα GitHub Actions που καθορίζονται από δέσμευση SHA
αμετάβλητη, Κρυπτογραφική ατραξιόν SLSA
(`actions/attest-build-provenance`), στατική ανάλυση **CodeQL** για
JavaScript και Auto Διάγραμμα Valtifier Γοργόνα σε CI.
- **Suite διευρύνθηκε σε 28 ελέγχους (`scripts/test_fortress.ps1`)**: προσθέτει
έλεγχος 28 (`ControlPort` επικυρωμένο + `DOQ_853` / `DOH_IPs` κανόνες).

## [2.1.0] - 2026-12-01

### Προστέθηκε

- **πλήρης δίγλωσση τεκμηρίωση**: κάτοπτρο (`*.en.md`) από
τεκμηρίωση με τον επιλογέα `[English](X.en.md) · [Español](X.md)` κατά τη διατήρηση
Τα ισπανικά ως κύρια γλώσσα.
- **Puente Tor hided (`scripts/tor-bridges.ps1`)**: ανιχνεύει το φραγμό Tor
ανάγνωση `status/bootstrap-phase` από `ControlPort 9051` (αδύναμη μετανάστευση
με `-EnsureControl`) ή μόνιμη δυσλειτουργία (`firstFailureAt`), και
εφαρμογή `snowflake` ή `obfs4` μετά `tor.exe --verify-config`, αντίγραφα
`.bak-bridges-*` και επαναφορά με `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** επαληθεύεται: Δοκιμή
Ανάλυση και DNSSEC (bit `AD`) στο `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
στο `.env` στο `privacy` που περιορίζεται στο `5335`). opt-in (`UPSTREAM_ROTATION=1`),
καθημερινή εργασία `AdGuardHome_Fortress_UpstreamRotate` (04: 00, ΣΥΣΤΗΜΑ),
αυστηρές μεταβλητές YAML, `--check-config` και αυτόματη αναστροφή.
- * * opt-in (`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`) * *: `ntfy` (`https://` ή
`http://127.0.0.1` / `localhost`) και Telegram (TLS 1.2 +) καθώς ο αγωγός πέφτει,
Το χαλασμένο κύκλωμα ή το Failsafe είναι επείγον. Απλά στείλε εξοπλισμό, επίπεδο,
κωδικός, ορισμός μηνύματος και ώρα UTC (ποτέ ερωτήματα) με όριο επιτοκίου
`ALERT_MIN_INTERVAL`.
- **Linux anti-escape κανόνες (`scripts/linux/nftables-fortress.sh`)**: Πίνακας
Μεμονωμένο `inet fortress` από τον Tor Numeric UID (`id -u` ή `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` και `--status`.
- **Suite διευρύνθηκε σε 27 ελέγχους (`scripts/test_fortress.ps1`)**: προσθέτει
24-27 έλεγχοι (`privacy` χωρίς τρίτους, opt-in ειδοποιήσεις χωρίς έρευνες, έξοδο / γέφυρες
Τορ και περιστροφή χωρίς ολίσθηση).
- * * Προληπτικοί έλεγχοι στο CI (`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`) * *: AST ανίχνευση συγκρούσεων παραμέτρων
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
σε σενάρια Linux και συνέπεια έκδοσης (`package.json` / `CHANGELOG` / `README`).

### Διορθώθηκε

- Πλήρης ενσωμάτωση `2.1.0` σε `2.0.7` μπαλώματα σταθερότητας
(DoH / γέφυρα HTTP2, ένα φρουρό, Decoy, αναλυτής, γιατρός, γεννήτριες YAML)
και Docker) περισσότερη διόρθωση `Get-FortressEnvValue` σε άδεια πλήκτρα `.env`,
Σύγκρουση `$check` στο `tor-bridges.ps1` και μονό πέρασμα γραφής
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Διορθώθηκε

- **Πολλαπλασιασμός και σταθερότητα της γέφυρας HTTP / 2 στο `scripts/doh-tor-bridge.js`**:
Επαναχρησιμοποιεί τις συνεδρίες `ClientHttp2Session` ενεργοποιημένες με ανάλυση με
Ταυτόχρονες χειραψίες (`connectingPromise`), εξουδετερώνει τις καθυστερημένες απορρίψεις στο
φόντο μετά το `withCallerTimeout` για να αποφευχθεί η πτώση
`unhandledRejection`, ομαλοποιεί το ID συναλλαγών DNS στις απαντήσεις DoH
cackled (RFC 8484), υποστηρίζει σωληνώσεις TCP χωρίς να κλείσει την υποδοχή πριν από ένα
`SERVFAIL` άτομο και γράφει `doh-bridge-status.json` με ασφαλή πλάτη
πριν μπλοκ αρχείων στα Windows.
- **Network protection, model and panel at `scripts/ai_dns_guard.js`**:
Φόρτωση `.env` πριν από τη μεταφορά `AGH_PORT` (`3000` από προεπιλογή), χρήση κεφαλίδας
`x-goog-api-key`, πάντα εφαρμόστε `heuristicVerdict` σε λάθη ή χρονικά διαστήματα
δίκτυο στους Δίδυμους (με κλείσιμο της παράκαμψης `'SAFE'`), διακόπτη αυτόματα σε
μοντέλο (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) εάν
API επιστρέφει `HTTP 404`, παύση σάρωση 31 λεπτά σε `HTTP 401/403/429` και
Επαναλειτουργεί τις μάρκες χρόνου `querylog` για την αποφυγή ψευδών C2 θετική.
- **Anti-cascade και προστασία βρόχου σε `scripts/decoy_dns.js`**: όρια
εσωτερική ανάλυση σε `tries: 1`, διατηρεί το βρόχο ενεργό με διακόπτη κυκλώματος
5 λεπτά ως AdGuard / Tor είναι αργή, διορθώνει `BASE_DIR` αναπτυχθεί και
προστατεύει την ατομική γραφή του `decoy-status.json` στα Windows.
- **`.cmd` και `.vbs` (`launchers/*`)** κανάτα: διορθώνει την αντικατάσταση του
`FORTRESS_DIR` σε λειτουργία αποθετηρίου, ομαλοποιεί τις καταλήξεις γραμμής CRLF και ενοποιεί
Η αντιπροσωπεία VBScript στην `.cmd` με φορητή `node\node.exe` υπό την `SYSTEM`.
- * * Undepended cache και ψευδώς θετική αυτοθεραπεία σε `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` και `scripts/failsafe-dns.ps1` * *:
αφαιρεί άνευ όρων `Clear-DnsClientCache` κάθε 60 / 120 s αν δεν υπήρχε
Επαναστάσεις, `5350` με `.onion` ως `5336` γέφυρα ενεργοποιείται
(πρόληψη της ψευδούς αποδόμησης και διατήρηση του `5336` εκτός του `-AllowUpstreamFallback`),
Επέκταση χρονικών ορίων για Tor σε 12 s με έλεγχο εξόδου στο `443` αν
κόμβος απορρίπτει `80` και αναμένει αποτελεσματική στάση του `AdGuardHome` πριν
Γράψε `AdGuardHome.yaml`.
- * * Συνοχή με ACLs, κηδεμόνας και εγκαταστάτης (`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1`) *: ενημέρωση του μανιφέστου
Όπως ήδη υπάρχει, αν και `-SkipProtection` (αποφύγετε τις ανατροπές της
), συνεχίζει να διαβάζει S4U στο `data` / `logs`, δημιουργεί κανόνες αποκλεισμού
άμεσα `443` για `AdGuardHome.exe`, αφαιρεί διπλή και μόνο κληρονομικές εργασίες
ξεκινά `unbound` στο προφίλ `privacy`.
- * * Faked θετική διάγνωση (`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) * *: `Get-FortressProcessList` επιστρέφει πάντα
μια συστοιχία (στο PowerShell 5.1 μια ενιαία διαδικασία ήταν unuped και `.Count`
Αξία `$null`), και ο γιατρός αναλύει μόνο τα τελευταία 15 λεπτά καταγραφής
(και από την τρέχουσα έναρξη γέφυρας) αντί για λάθη προηγούμενης ημέρας.
- * * Επαναφόρτιση του νέου κώδικα (`install_fortress.ps1`,
`protect-fortress.ps1`) * *: Σταματήστε τη γέφυρα πριν την επανεκκίνηση
(`-MultipleInstances IgnoreNew` αγνοείται startup), απαγγέλλει ρολόι σκύλο,
sentinel και δέλεαρ και να καθορίσει τα ριζικά στοιχεία με άδεια ACL.
- **Gemini μοντέλο από προεπιλογή**: `gemini-3.5-flash-lite` (με πλάτη)
αυτόματο σε `gemini-2.5-flash-lite` πριν `HTTP 404`).
- **Docker Προφίλ και YAML γεννήτριες (`docker/*`, `tools/*.js`)**: προσθέτει
`healthcheck` σε `doh-bridge` sidecar πριν από την έναρξη `adguardhome`, επισκευές
η διαμέριση τμήματος άνω επιπέδου YAML στο `tools/generate_config.js`
και `tools/build_master_fortress.js` (χωρίς διπλά πλήκτρα) και αποτρέπει
`tools/apply_*.js` και `tools/update_adguard_settings.js` εγχύσεις ή
δημόσια ανάντη έξω από το Tor.

## [2.0.6] - 2026-11-30

### Εξαλείφθηκε

- **Private Mail Canal**: `scripts/alert-email.ps1`,
SMTP και `.eml` γενιά. Το email είναι ξεχωριστό θέμα.
DNS server Ο αναλυτής αφήνει τις ειδοποιήσεις στο
`data/analyzer-events.jsonl` και `analyzer.log`.

### Αλλαγή

- **Αναλυτής (`scripts/fortress-analyzer.ps1`)**: αφαιρεί την παράμετρο
`-NoEmail` και όλες οι εξαρτήσεις του καναλιού αλληλογραφίας. Επαναστάσεις, κατάσταση
και τα γεγονότα δεν αλλάζουν.
- **έκδοση συσκευασίας**: `2.0.6` (στα Αγγλικά).

## [2.0.5] - 2026-11-30

### Προστέθηκε

- **Αναλυτής πραγματικού χρόνου (`scripts/fortress-analyzer.ps1`)**: κάθε
λεπτά με κατάσταση JSON, γεγονότα JSONL και περιστροφικό ημερολόγιο. Υπηρεσίες ελέγχου,
DNS UDP / TCP, Τορ Κάλτσες / DNSPort, προσαρμοστές, κανόνες κατά της διαρροής, Heartbeat,
CPU, RAM, δίσκος, IPv6 και απευθείας συνδέσεις του AdGuard. Υπηρεσίες μεταρρυθμίσεων,
DNS, τείχος προστασίας και αναβάθμιση· Επανεκκίνηση AdGuard μετά από δύο ψυχρές δυσλειτουργίες.
- **Ιδιωτικό ταχυδρομείο (`scripts/alert-email.ps1`)**: SMTP με TLS και κωδικό πρόσβασης
DPAPI, τοπικό μήνυμα `.eml` με ιδιωτική ACL και ελεύθερη διαμόρφωση Git
`config/alert-email.json`. Χωρίς SMTP / παραλήπτη ένας λογαριασμός δεν εφευρέθηκε:
Το κανάλι είναι έτοιμο και το τοπικό `.eml` είναι διαθέσιμο.
- **Τεκμηρίωση (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: λειτουργία,
κατάσταση, επισκευές, διαμόρφωση SMTP, όρια και μοντέλο απορρήτου.

### Αλλαγή

- **Προαιρετική γέφυρα 5336**: ο φύλακας, `fortress-health.ps1` και
Έλεγχος 23 απαιτείται μόνο εάν `AdGuardHome.yaml` δηλώνει ως
Προς τα πάνω. Το τρέχον προφίλ (`127.0.0.1:5350`) δεν δημιουργεί πλέον ένα σφάλμα
Ούτε η επικύρωση από τον AdGuard μιας σπασμένης γέφυρας κληροδότησης θα μπλοκαριστεί.
- Δοκιμή **`AdGuardHome_Fortress_Analyzer`**: εγγραφή κάθε λεπτό στο S4U,
κρυμμένο με ένα μοναδικό παράδειγμα και ένα όριο πέντε λεπτών. Αποκλείεται.
Απεγκατάσταση.
- **έκδοση συσκευασίας**: `2.0.5` (στα Αγγλικά).

### Διορθώθηκε

- **DNS IPv4 / IPv6 σε όλες τις διεπαφές**: Failsafe, εγκαταστάτης και
`repair-system.ps1` fix `127.0.0.1` σε όλους τους προσαρμογείς χωρίς loopback με
IP, συμπεριλαμβανομένου του WiFi, εικονική και offline. Προσθήκη `::1` μόνο αν η στοίβα
Η IPv6 έχει ενεργοποιηθεί. με `DisabledComponents=255` δεν αγγίζετε το IPv6 και υπάρχουν
Αυτό είναι πρωτόκολλο. IPv6 `fec0:...` DNS που παρέμεινε στο
Κρυμμένες διασυνδέσεις.
- **Εκτεταμένη δοκιμή** 17: απαίτηση IPv4 `127.0.0.1`, IPv6 `::1`, ακούστε
AdGuard στο `::1:53` και μια πραγματική διαβούλευση από IPv6. Παραμένει μια σουίτα
23 επιταγές.

### Τεκμηρίωση

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: εύρος, εντολές
έλεγχος, όρια και αναθεώρηση του DNS μέσω διασύνδεσης.
- Readme και troublehooting μέχρι σήμερα για Wi-Fi και IPv6.

## [2.0.4] - 2026-11-28

Πλήρης παρακολούθηση του οχυρού στα Windows 11 και διόρθωση των δυσλειτουργιών
Αυτό εμπόδισε τις 23 / 23.

### Προστέθηκε

- **Έγγραφο επαλήθευσης (`docs/VERIFICACION-2026-11-28.md`)**: βασική γραμμή
20 / 23, ριζικά αίτια, αλλαγές, τελικά αποδεικτικά στοιχεία 23 / 23 και γνωστά όρια.
- **DNS ακούγεται ισχυρή με** Σουίτα: Δοκιμή 4, 5, 6 και 18 χρήση
`Test-FortressDnsQuery` με σαφή χρονικό όριο, θύρα και RCODE, αντί
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Ενοποιημένη Επαναφορά (`repair-system.ps1`)**: ACL, εισερχόμενοι κανόνες
3000 / 9050, εργασίες S4U, σκλήρυνση, ένα ενεργό DNS και πολλαπλή.
- **DHCP διάγνωση (`test-dhcp-mode.ps1`)**: DHCP με τους κανόνες
Προσωρινή απενεργοποιημένη και πάντα επαναφορά `127.0.0.1`.
- **δοκιμή Harden**: Δοκιμή 1 / 3 απορριφθέντες δεσμοί εκτός της δοκιμής loopback 2
απαιτεί να επιβεβαιώσει `IsTor` δοκιμή 14 απαιτεί μια ενεργή Failsafe δοκιμή 16 προειδοποιεί εάν
Hash λείπει Test 19 προειδοποιεί αν ο σκύλος ρολόι / κηδεμόνας είναι απενεργοποιημένο Test
21 ειδοποιήστε εάν η `integrity-check.ps1` παραμείνει. Το Suite Reforms Exlt 1 με
Οποιαδήποτε αποτυχία / προειδοποίηση `repair-system.ps1` μεταρρυθμίζει εξόδους 1 αν DNS αριθ.
Αυτό είναι.

### Αλλαγή

- **Watchdog και** Guardian είναι εγγεγραμμένοι με τον σημερινό χρήστη στο S4U / Highest, και
ως SYSTEM, επειδή το `permcheck` του AdGuard αφαιρεί το SYSTEM από το ACL.
- **`repair-system.ps1`** αλλάζει μόνο το σύστημα DNS με `-SetSystemDns`
νωρίτερα να τον βάλει σε `127.0.0.1` σε κάθε διαδρομή.
-  **αντίγραφο** εγκατάστασης `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` και `set-adguard-upstreams.js`, και να καταχωρήσετε το ρολόι με
Τρέχων λογαριασμός.
- **Δοκιμή 17** επιστρέφει WRNA εάν DNS είναι αυτόματη: Αυτή είναι η ενεργοποίηση.
Τελική εκκρεμότητα, όχι αποτυχία του φρουρίου.

### Διορθώθηκε

- **Καρδιακός παλμός (Δοκιμή 13)**: `watchdog.heartbeat` ACL και
ενεργό ρολόι σκυλί φρέσκο καρδιά χτυπά στις 10-22 μ.μ.
- * * Η πρόσβαση απορρίπτεται σε `fortress.manifest.json` και
`edition-hardening.report.json` (Δοκιμή 21) * *: Ανάγνωση ACL χρήστη και
Αναπτύχθηκε μανιφέστο (38 αρχεία).
- **NetBIOS σε αναμονή (δοκιμή 22)**: `network-hardening.state.json` με γραφή
για τους διαχειριστές `harden-network-protocols.ps1` EXIT 0. Απαιτεί
Επανεκκίνηση για πλήρη αποτελεσματικότητα.

### Σημειώσεις

- Αυτόματο DNS (DHCP) δεν λύνει ενώ οι κανόνες ενεργοποιούνται
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Πρόγραμμα = Οποιαδήποτε, απομακρυσμένη θύρα = 53) κατάσταση
λειτουργικό είναι `127.0.0.1` και `AdGuardHome_DNS_Failsafe` το διατηρεί. Να μην είσαι
Απενεργοποίηση χωρίς εναλλακτικό σχέδιο.
- Η ελεγχόμενη δοκιμή DHCP επιβεβαίωσε ότι ο δρομολογητής `192.168.0.1` απορρίπτει
DNS ακόμη και με μια ανοικτή κατάσταση χρήστη τείχους προστασίας εγκεκριμένη
Τελική `127.0.0.1`.
- **έκδοση συσκευασίας**: `2.0.4` (στα Αγγλικά).
- Τελική σουίτα: **23 / 23**. Δημοσιεύθηκε στο `main` υποκατάστημα του
`github.com/jpscalero/adguardhome-tor-dns-fortress` με το
2.0.4. Καμία ετικέτα δεν δημιουργήθηκε ή κυκλοφόρησε αυτόματα.

## [2.0.3] - 2026-11-26

Πινακίδα ασφαλείας: κλείστε την ανακάλυψη των ονομάτων και SMBv1, οι λεωφόροι
Κατηγορίες δηλητηρίασης και εξουσιοδότησης σε τοπικά δίκτυα.

### Προστέθηκε

- * * Φόρτωση τοπικών πρωτοκόλλων
(`scripts/harden-network-protocols.ps1`) * *: Απενεργοποίηση LLMNR
(`EnableMulticast=0`), TCP / IP NetBIOS για όλους τους προσαρμοστές
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` και `DisableWpad=1`) και SMBv1
(server και πελάτης `mrxsmb10`). Αποθήκευση της αρχικής κατάστασης στο
`network-hardening.state.json` και μεταπωλήθηκε με δείγμα `-Undo` `-DryRun`
Η πολιτεία χωρίς να αγγίξει τίποτα.
- **Εγκατάσταση αρχάριου (`docs/INSTALACION-FACIL.md`)**: βήμα ένα οδηγό
βήμα για εκείνους που δεν έχουν χρησιμοποιήσει ποτέ GitHub, PowerShell και Tor με συνδέσεις προς
λήψη, προειδοποιήσεις SmartScreen και βασική επίλυση προβλημάτων.
- **Διπλό κλικ εγκαταστάτη (`INSTALAR.cmd`)**: Σηκώνεται μόνος, προετοιμάζει το
ο χρήστης που δημιουργήθηκε στο βοηθό του AdGuard Home, δημιουργεί `config\.env`,
Λήψη φορητού κόμβου αν λείπει, εφαρμογή των ρυθμίσεων και έναρξη του
υπηρεσίες. Περιλαμβάνει `COMPROBAR.cmd` και `DESINSTALAR.cmd` για καθημερινή φροντίδα.
- **Suite 22 έλεγχος**: επαληθεύει LLMNR, WPAD NetBIOS και SMBv1.
- **DoH-Over-Tor Bridge (`scripts/doh-tor-bridge.js`)**: Ακούστε DNS στο
`127.0.0.1:5336` (UDP / TCP) και να το στείλετε στο Quad9 από DoH μέσω
`127.0.0.1:9050`, επικύρωση TLS και αποστολή του bit DO.
AdGuard Home δεν ανοίγει πλέον DNS απευθείας στο Διαδίκτυο.
- **Suite Test 23**: επαληθεύει τη γέφυρα και τους ακροατές της και ότι
Το AdGuard δεν έχει απευθείας εγκατεστημένες συνδέσεις στο 53 / 443 / 853.

### Αλλαγή

- **εγκαταστάτης:** νέος τροποποιητής `-SkipNetworkHardening` Hardening
Το δίκτυο εφαρμόζεται μετά την ιδιωτικότητα του προγράμματος περιήγησης. Το προφίλ DNS από
ελάττωμα περνά στο `tor` και καταγράφει `AdGuardHome_Fortress_DoHBridge` εργασία
με επανάληψη κάθε 5 λεπτά. `-SkipUnbound` αυτή τη στιγμή παραλείπει μόνο Unbound, όχι το
Προφίλ DNS.
- **Απεγκαταστάτης:** avive network αυστηροποίηση και διαγραφή της κατάστασής τους με
`-RemoveData`.
- **Test Suite**: από 21 έως 23 έλεγχοι (22 τοπικό δίκτυο, 23)
DoH / Tor γέφυρα και άμεσες διαρροές).
- **έκδοση συσκευασίας**: `2.0.3` (στα Αγγλικά).

### Διορθώθηκε

- **Fanga DNS από `http_proxy`**: AdGuard Home μόνο εφαρμογή `http_proxy` στην
Πελάτης HTTP. `dnsproxy` δεν υποστηρίζει `socks5://` σε ανάντη, έτσι
DoH πήγε κατ 'ευθείαν στο Quad9 / Cloudfrare. Τώρα το `tor`, `speed` και
`censorship` στόχος τοπική γέφυρα `127.0.0.1:5336` Η γέφυρα είναι η μόνη
Μιλάει στον `127.0.0.1:9050`. Χωρίς άμεση υποχώρηση: εάν η γέφυρα πέσει,
Το DNS έκλεισε. DNSSEC παραμένει έγκυρη σε Quad9 και `.onion` σε 5350.
- **Bug `Resolve-DnsName -Port`**: Το PowerShell 5.1 δεν έχει αυτή την παράμετρο. Η
Unbound (`setup-unbound.ps1`) και Suite έλεγχοι τώρα χρήση
`nslookup -port=...`, που διακρίνει επίσης την πραγματική απάντηση από το διακομιστή.

### Σημειώσεις μετανάστευσης

- Το πρώτο τρέξιμο για μια προηγούμενη `AdGuardHome.yaml` μεταναστεύει το μπλοκ
Εντάξει. διατηρεί φίλτρα, χρήστες και άλλα κλειδιά, δημιουργεί αντίγραφα ασφαλείας και ισχύει με
`--check-config`. Αν η γέφυρα δεν ακούει στο 5336, το προφίλ δεν ισχύει.
- Το NetBIOS και το SMBv1 μπορούν να απαιτήσουν εκ νέου έναρξη για την ολοκλήρωση της αλλαγής.
Unabling SMBv1 σπάει πολύ παλιό εξοπλισμό (Windows XP / 2003 και μερικά NAS):
Χρησιμοποιήστε `harden-network-protocols.ps1 -Undo` για να πάρετε πίσω.

## [2.0.2] - 2026-11-25

Λήξη λειτουργίας χρέους 2.0.1 και στάδιο 5 άλμα: το φρούριο και
Δεν εξαρτάται από έναν τρίτο που αποφασίζει και αντιστέκεται καλύτερα στην τοπική χειραγώγηση.

### Προστέθηκε

- * * Επαναληπτική λύση η ίδια (`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`) * *: Unbound ακούει μόνο σε `127.0.0.1:5335`,
επιλύεται από τη ρίζα, έγκυρη DNSSEC με άγκυρα εμπιστοσύνης RFC 5011 και
γράψτε το Ημερολόγιο των ερωτημάτων. Ο εγκαταστάτης επαληθεύει το SHA256 του επίσημου ZIP και
υπηρεσία καταγραφής ή εργασία· Ο κ. `-Undo` αποσύρθηκε.
- **DNS Προφίλ (`scripts/apply-dns-profile.ps1`)**: `privacy` (αναδρομική)
), `speed` (DoH) και `censorship` (DoH με χρονικά όρια)
για εχθρικά δίκτυα). Επαναγράψτε μόνο το μπλοκ `FORTRESS-UPSTREAM`,
δημιουργία αντιγράφων ασφαλείας, έγκυρη με `--check-config` και avire αν χάσετε. Νέο
`DNS_PROFILE` στο `config/.env`.
- **Αντιχειριστήριο (`scripts/protect-fortress.ps1`)**: Σόλο ACL
ανάγνωση χρήστη σε σενάρια / στάμνα και αποκλειστική πρόσβαση σε
ΣΥΣΤΗΜΑ / Διαχειριστές σε `config`, `data` και `logs` αυτόματη ανάκτηση από
AdGuardHome, tor, GoodbyeDPI και χωρίς περιορισμούς ρολόι με επανάληψη κάθε 5 λεπτά?
Το τείχος προστασίας εισόδου ισχύει για 3000, 9050, 9051, 5350 και 5335.
- **Watchdog Guardian (`scripts/watchdog-guard.ps1`)**: κάθε 10 λεπτά
Ελέγξτε Heartbeat, απαγγείλετε την εργασία του σκύλου ρολόι αν χαθεί, αρχίζει
υπηρεσίες, επανενεργοποιεί τους κανόνες αντι-escape και αποκαθιστά τροποποιημένα σενάρια.
- **SHA256 (`scripts/integrity-check.ps1`)** ακεραιότητα: πολλαπλά και βασικά αντίγραφα
από τα σενάρια και το δυαδικό `-Create`, `-Verify` και `-Restore`. Η σουίτα αποτυγχάνει
Αυτό είναι αλλαγή.
- **απορρήτου του προγράμματος περιήγησης (`scripts/harden-browser-privacy.ps1`)**: Firefox
με `privacy.resistFingerprinting` (ζώνη ώρας UTC, γλώσσα σε -US),
απομόνωση των cookies και των αναπήρων WERTC· Chrome / άκρη χωρίς cookies από
και με την επέκταση DoH. Ανθεκτικό με `-Undo`.
- **Σουίτα με 21** ελέγχους: αναδρομικό προφίλ, ενισχυμένες εργασίες, ACL και
Ανάκτηση υπηρεσιών, ακεραιότητα και κανόνες.
- **πακέτο CI**: εργασία που συγκρίνει `git archive` με `git ls-files` έτσι ώστε
ένα ημιτελές ZIP δεν θα δημοσιευθεί ποτέ ξανά.

### Αλλαγή

- **απελευθέρωση (`release.yml`)**: `workflow_dispatch` απαιτεί μια ετικέτα `vX.Y.Z`
ένα υπάρχον, κάνει ακριβή έλεγχο, απορρίπτει υποκαταστήματα, υπολογίζει τον τίτλο
`# Fortaleza DNS <tag>` και επαληθεύει το περιεχόμενο ZIP πριν από τη δημοσίευση.
- **εγκαταστάτης:** νέοι τροποποιητές `-Profile`, `-SkipUnbound`,
`-SkipProtection` και `-SkipBrowserPrivacy` Το ρολόι του σκύλου καταχωρηθεί με
Η σύνταξη και ο κηδεμόνας πάνε με την επίδειξη.
- **Απεγκαταστάτης:** προστασία, ιδιωτικότητα του προγράμματος περιήγησης και Unbound, και
καταργεί νέους κανόνες εισόδου.
- **έκδοση πακέτου:** `2.0.2` (στα Αγγλικά).

### Διορθώθηκε

- **Αποδέσμευση χρέους 2.0.1**: η χειροκίνητη απελευθέρωση δεν μπορεί πλέον να συσκευάσει το
`main` υποκατάστημα ή να κληρονομήσει τον τίτλο από την προηγούμενη έκδοση
από `docs/RELEASE-NOTES.md` με πραγματική ετικέτα.

### Σημειώσεις μετανάστευσης

- Τίποτα δεν έχει διαγραφεί. Το προεπιλεγμένο προφίλ παραμένει `speed` και
Συνταξιοδότηση: `scripts\setup-unbound.ps1 -PackagePath <zip>` και μετά
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Η έκδοση `v2.0.0` πρέπει να διαγραφεί χειροκίνητα στο GitHub (`gh release delete v2.0.0`).
Απαιτούνται άδειες αποθήκευσης και δεν είναι αυτοματοποιημένες από τη ροή εργασίας.


- Προετοιμασία της εντολής **(`scripts/preparar-config-inicial.ps1`)**: Πάρε.
το hash κρυπτογράφησης που δημιουργεί και εγχέει το βοηθό AdGuard Home
Harden πρότυπο χωρίς να ζητήσει από το χρήστη να επεξεργαστεί YAML ή να δημιουργήσει hashes.
- **Αυτόματες υπηρεσίες (`scripts/instalar-servicios.ps1`)**: και
Έναρξη AdGuard Home, Tor και, αν είναι διαθέσιμο, GoodbyeDPI. Εάν GoodbyeDPI
Αυτό είναι κακό.
- **Προφίλ επεξεργασίας παραθύρων (`scripts/windows-edition.ps1`)**: ανιχνεύει
Αρχική σελίδα, Pro, Pro για τις θέσεις εργασίας, Pro Εκπαίδευση, Εκπαίδευση, Επιχειρήσεις, LTSC,
Οι IoT και Server ορίζουν μια βαθμίδα και αποφασίζουν ποιες μονάδες σκλήρυνσης εφαρμόζονται.
- **Hardening ανά έκδοση (`scripts/apply-edition-hardening.ps1`)**: Εφαρμόζεται
Μητρώο Firewall, μητρώο πελατών DNS και έλεγχος Defender (ASR / NP / CFA)
σε Pro ή περισσότερο Έλεγχος AppLocker, Έλεγχος εφαρμογών, Creative Guard,
BitLocker, Hyper-V / Sandbox και φρουρά εφαρμογών χωρίς να τους επιτρέπουν? παράγει
`edition-hardening.report.json` και διατηρεί αναστρέψιμη κατάσταση στο
`edition-hardening.state.json`. Παραδέξου το `-DryRun`, `-Undo` και `-Edition`.
- **τεκμηρίωση έκδοσης (`docs/EDICIONES-WINDOWS.md`)**: πλήρης μήτρα
με επεξεργασία, επεξήγηση Ethernet και ειδικές περιπτώσεις (μόνο IPv6, πύλες)
Captivates, VPN, εικονικοί προσαρμοστές).

### Αλλαγή

- **`install_fortress.ps1`**: νέα `-EditionProfile` και
`-SkipEditionHardening` Ο εγκαταστάτης εμφανίζει το προφίλ που βρέθηκε, αντιγράφει το
Επεξεργασία σεναρίων και εφαρμογή ταίριασμα μετά DoH από
Περιηγητές.
- **`install_fortress.ps1`**: νέος τροποποιητής `-SkipDiagnostics` για
εύκολος τελικός έλεγχος εγκατάστασης μετά την έναρξη
υπηρεσίες, και όχι νωρίτερα.
- **Probe Suite (`scripts/test_fortress.ps1`)**: δείχνει πώς
Περίληψη σκλήρυνσης παραθύρων και επεξεργασίας χωρίς τροποποίηση ελέγχων
υπάρχουσα προσθήκη ελέγχου 17, που ελέγχει ότι το πραγματικό IPv4 DNS
Τα Windows δείχνουν `127.0.0.1` σε ενεργούς φυσικούς προσαρμογείς.
- **Απεγκαταστάτης (`scripts/uninstall_fortress.ps1`)**: σέβεται τη σκλήρυνση
επεξεργασία με `apply-edition-hardening.ps1 -Undo` πριν τη διαγραφή δεδομένων.

### Διορθώθηκε

- **Module Fage αναγκάζοντας ένα προφίλ επεξεργασίας**: `-Edition Enterprise` στο
Μια ομάδα Pro ενεργοποίησε την έκθεση Enterprise και στο σπίτι θα μπορούσε να ενεργοποιήσει το
Καταγραφή τείχους προστασίας, πελάτης DNS και η ίδια αναφορά, επειδή αυτά
οι μονάδες δήλωσαν `Available = $true` και εξέτασαν μόνο την αιτούμενη βαθμίδα.
Τώρα η πραγματική έκδοση κόβει πάντα το ζητούμενο προφίλ (`Tier` ποτέ δεν ξεπερνάει
`DetectedTier`) και κάθε ενότητα ελέγχει επίσης τη βαθμίδα που βρέθηκαν, έτσι ώστε ένα
Η ομάδα μας δεν διευθύνει τίποτα Pro, Pro τίποτα σχετικά με την εκπαίδευση και κανένας από αυτούς
Δύο αναφορά Εντερπράιζ. Το αναγκαστικό προφίλ πάνω από την έκδοση
δείχνει ως `(forzado, limitado a …)` με μια ορατή ειδοποίηση.
- **Διεφθαρμένες αποχρώσεις και σύμβολα στην κονσόλα**: Windows PowerShell 5.1
Έγραψε με τη σελίδα κώδικα cOem και η Σουίτα έδειξε `T?nel`,
`Resoluci?n` και `???` στην επικεφαλίδα. Ο νέος βοηθός
`scripts/console-utf8.ps1` διορθώνει την έξοδο UTF-8 της διαδικασίας και φορτίζεται από
όλα τα σενάρια, έτσι `COMPROBAR.cmd` και άμεσες εκτελέσεις τώρα
οθόνη προεκτάσεις και ασπίδα σωστά χωρίς να αγγίζουν τη διαμόρφωση του
σύστημα.
- Έλεγχος διαχείρισης **στο `.cmd`**: Το `fltmc filters` χρησιμοποιείται με
θέση `net session`Αυτό είναι αναξιόπιστο στο Windows Home.
- **BOM UTF-8 σε σενάρια PowerShell**: πρόσθεσε την επικεφαλίδα στο πέντε
Σενάρια που δεν τα είχαν και ο πληροφοριοδότης τα ελέγχει σε κάθε διαδρομή.
- Firefox **DoH (`harden-browser-doh.ps1`)**: το `policies.json` είναι γραμμένο
χωρίς BOM, ένα `.fortress-bak` αντίγραφα διατηρούνται πριν από την αλλαγή και `-Undo`
επαναφορά του αντιγράφου ή αφαίρεση μόνο `DNSOverHTTPS` χωρίς διαγραφή άλλων πολιτικών.
- **Υπηρεσίες (`instalar-servicios.ps1`)**: AdGuard Home εγκαθιστά από το
ο ίδιος φάκελος και το σενάριο δεν αποτυγχάνει πλέον εάν Tor, AdGuard ή GoodbyeDPI ήταν
και μπορεί να επαναληφθεί με βεβαιότητα.
- **Τεκμηρίωση**: Η παραγωγή μοντέλου του Readme αντανακλά 16
οι πραγματικοί έλεγχοι, η περιγραφή των απολυτών συμπίπτει με
Το πρότυπο και η ειδοποίηση του δολώματος τεκμηριώνονται ως `AVISO`, και όχι ως `FAILED`.

## [2.0.1] - 2026-11-24

### Διορθώθηκε

- **Μη ολοκληρωμένη απελευθέρωση πακέτο**: Η ροή εργασίας αντέγραψε φακέλους με ένα
χειροκίνητη λίστα και ZIP 2.0.0 βγήκε χωρίς `docker/` και `.github/`
(50 συμμετοχές από 62). Τώρα θα χρησιμοποιήσουμε το `git archive`, αυτό ακριβώς προκαλεί το
αρχεία και δεν μπορεί να ξεχαστεί τίποτα.

## [2.0.0] - 2026-11-24

Ενοποίηση της παραγωγής και βελτιωμένες διορθώσεις παραγωγής και παραγωγής
Η ιδιωτική ζωή είναι εξαιρετική. Τίποτα δεν διαγράφεται: Το όλο θέμα με το 1,0 δουλεύει ακόμα.

### Προστέθηκε

- **Αποτυχία δικτύου (`scripts/failsafe-dns.ps1`)**: έλεγχος κάθε δύο λεπτά
με ανιχνευτή TCP στη θύρα 53. Επαναφέρει `127.0.0.1` και κανόνες κατά της αποδιοπομπίας εάν
AdGuard απάντησε και μετακινήθηκε σε περίπτωση έκτακτης ανάγκης (δημόσια DNS και off κανόνες) διαφορετικά.
Ποτέ μην πατήσετε σε ένα ξένο DNS στο φρούριο και την υποστήριξη `-DryRun`, `-Trace` και `-Restore`.
- **Συνταξιοδότηση μυστικών (`scripts/harden-env-acl.ps1`)**: αφαιρεί την κληρονομιά
από `config/.env`, αφήστε μόνο το σύστημα, διαχειριστές και τον ιδιοκτήτη, και να αποθηκεύσετε
Η αρχική ACL με `-Restore`.
- Ο φορητός κόμβος **επαληθεύτηκε (`scripts/bootstrap-node-portable.ps1`)**: λήψη
το επίσημο ZIP, ελέγχει το SHA256 έναντι του `SHASUMS256.txt` και το αφήνει στο
`<fortress>\node` χωρίς να αγγίζετε το μητρώο (προλαμβάνει το σφάλμα MSI του 1603).
- **Robuster κανάτα**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` και `ocultar_decoy.vbs` λύνουν διαδρομές και `node.exe`
φορητή, επίσης όταν ο σκύλος ρολόι τρέχει τους ως SYSTEM.
- **DoH του disabled browser (`scripts/harden-browser-doh.ps1`)**: πολιτικές
από Chrome, Edge και Firefox έτσι ώστε AdGuard Home με `-Undo` δεν άλμα.
- **`AI_MODE` στον φρουρό**: `off`, `local` (Olama), `aggregate` (απόσταση με
αλάτι εξ ορισμού) και `full`. Στο `aggregate` ο τομέας δεν βγαίνει ποτέ από την ομάδα.
- **Επέκταση των κανόνων κατά της διαρροής**: 853 / TCP (DoT) και 5353 / UDP
(mDNS) καθώς και 53 / UDP και 53 / TCP.
- **Σουίτα με 16** ελέγχους: `.env` ACL, κανόνες 853/mDNS, φρεσκάδα
Heartbeat, Αποτυχημένη εργασία, DoH πολιτικές και δυαδική ακεραιότητα.
- **Απεγκαταστάτης (`scripts/uninstall_fortress.ps1`)**: Αναίρεση εργασίας, κανόνες,
DNS, πολιτικές και ACL με `-DryRun` και `-RemoveData` προαιρετική.
- **Ενότητα χωρίς δοκιμές δικτύου (`tests/*.test.js`)**: Εντροπία, απεξ, σήμα,
τοπικός γραφικός χαρακτήρας και ευκρίνεια με `node --test`.
- **CI πραγματικό**: Ροή εργασίας PowerShell (συντακτικό + PSScriptAnalyzer), κόμβος
(σύνταξη + δοκιμές), αμετάβλητα διαμόρφωσης, gitleaks, actionlint και
Μαρκντάουνλιντ. Αυτόματη απελευθέρωση με ετικέτα `SHA256SUMS`.
- **πρότυπα**: προβλήματα σφαλμάτων και αναβάθμισης, πρότυπο δημοσίων σχέσεων, `CODEOWNERS`,
`dependabot.yml`, τρίτος `NOTICE` και `docs/LIMITS.md`.
- **Προφίλ Docker / Linux** σε `docker/` (AdGuard Home + Tor) και `docs/LINUX.md`.

### Αλλαγή

- **Watchdog χωρίς** εκ νέου βρόχους: Έλεγχος διαπιστευτηρίων και `AI_MODE`
πριν από την έναρξη του φρουρού, ανιχνεύστε τον ιπτάμενο στάμνο και εφαρμόστε ένα
5 λεπτά ψύξης. Εξαλείφει τη διαρροή από τις διαδικασίες `wscript` που παρατηρούνται στο
παραγωγή (188 διεργασίες).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, αντίγραφα
των νέων σεναρίων, εγγραφή αποτυχιών και ACL του `.env` σε
τέλος της εγκατάστασης.
- **`torrc.template`**: `IsolateSOCKSAuth` στο `SocksPort` και `ClientUseIPv6 0`
για την αποφυγή των αθόρυβων διαλειμμάτων κυκλώματος.
- **Σουίτα**: από 10 έως 16 επιταγές και ενημερωμένη κεφαλίδα.

### Διορθώθηκε

- **Μυστική ανάγνωση ψύλλο**: Η ACL κληρονόμησε από `config/.env` συμπεριέλαβε ένα
Συσκευασία εφαρμογής SID (`S-1-15-3-...`) και επιτρέπεται να διαβάσετε το
Οι Δίδυμοι και ο κωδικός πρόσβασης του πάνελ σε πακέτα εφαρμογών.
- **Sentinel χωρίς** διαπιστευτήρια: δεν υποβιβάζεται πλέον σε ένα άπειρο βρόχο ειδοποιεί
και περίμενε πέντε λεπτά.
- **`AI_MODE=aggregate` χωρίς κωδικό**: Η τοπική ευαισθητοποίηση αντί της
Απέτυχε.

## [1.0.0] - 2026-09-30

### Προστέθηκε
- Σήραγγα **Tor SOCKS5 by Upstream (`AdGuardHome.template.yaml`)**: Αυστηρή δρομολόγηση όλων των αιτήσεων DNS ανάντη στο τοπικό διαμεσολαβητή SOCKS5 της Tor (`[https://...] socks5://127.0.0.1:9050`), εξασφαλίζοντας ότι DoH επιλύει ποτέ δεν παρατηρεί την πραγματική διεύθυνση IP.
- **εκτεταμένη διαγνωστική σουίτα σε 10 δοκιμές (`scripts/test_fortress.ps1`)**: Αυτοματοποιημένη παρακολούθηση θύρας 53 UDP, proxy SOCKS5 Tor (9050), Tor εγγενές DNS (5350), τοπική ανάλυση, `.onion` εικονική IP χαρτογράφηση, dGA / μπλοκ τηλεμετρίας, οδηγός GoodbyeDPI, ένα sentinel, γεννήτρια παραπλάνησης και κατάσταση κοινής πρόσβασης.
- **Heartbeat και ανθεκτικότητα στο Watchdog (`scripts/watchdog.ps1`)**: Κεντρικός βρόχος προστατευμένος από μη ελεγχόμενες εξαιρέσεις με το αρχείο `watchdog.heartbeat` για τον έλεγχο χαμένων κύκλων και την υποστήριξη περιστροφής κυκλωμάτων Tor (`SIGNAL NEWNYM` στη θύρα 9051 μέσω `TOR_CONTROL_PASSWORD`).
- **αρχική μονάδα επαλήθευσης και κοινής θέσης (`scripts/decoy_dns.js`)**: Αρχική παρακολούθηση της συνδεσιμότητας `127.0.0.1` με εκθετική αντιστάθμιση και διαφοροποίηση της κυκλοφορίας με μικτή δεξαμενή (70% ακαδημαϊκή / 30% δημοφιλής διαδικτυακή κυκλοφορία) για τον μετριασμό των δακτυλικών αποτυπωμάτων.
- **Πολιτικές Αποθετηρίου**: Προσθήκη `SECURITY.md` με υπεύθυνη διαδικασία αποκάλυψης και `CONTRIBUTING.md` με πρότυπα κωδικοποίησης UTF-8 με BOM και TypeScript / JavaScript stdlib.
- **Τεκμηρίωση αναστρέψιμες**: Νέα ενότητα `docs/WINDOWS_PORT_53_FIX.md` που περιγράφει τα βήματα για την αποκατάσταση των αρχικών ρυθμίσεων των Windows και της υπηρεσίας `SharedAccess`.

### Αλλαγή
- **Φορητή παράμετρος (`tools/*.js` και `launchers/*.vbs`)**: Αντικατάσταση των `C:\AdGuardHome` Hardcoded Roads από την `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` και δυναμική ανάλυση Roads από την `FileSystemObject` σε όλες τις σιωπηλές στάμνες VBScript.
- **Βελτιστοποίηση Τορ (`config/torrc.template`)**: `MaxCircuitDirtiness 1800` ρύθμιση (30 λεπτά για την αποφυγή υπερβολικής circuit churn), `ControlPort 127.0.0.1:9051` ενεργοποίηση, `HashedControlPassword` οδηγίες κρυπτογράφησης, αντι-censorship (`UseBridges`) και τεκμηρίωση όλων των οδηγιών.
- **Μεθοδιστικές συσκευασίες (`package.json`)**: Ορισμός του `"engines": { "node": ">=18" }`, ελέγξτε σενάρια, ειδοποίηση πληροφοριών στο `postinstall`, συνδέσεις με αποθετήριο, σφάλματα και αυτόματη σελίδα.
- **Ασφαλής Λιμενική Διαιτησία 53 (`scripts/watchdog.ps1`)**: Λευκός κατάλογος εξουσιοδοτημένων διαδικασιών (`dnscache`, `svchost`, `wslhost`, `wslrelay` και `AdGuardHome`) για την αποφυγή τυχαίων λήξεων βασικών υπηρεσιών λειτουργικού συστήματος.
- **Κλεμμένος πελάτης HTTP (`scripts/ai_dns_guard.js`)**: Αφιερωμένοι πράκτορες HTTP / HTTPS (`keepAlive: false`, `maxSockets: 4`), αναγκαστική καταστροφή των υποδοχών με αποβολές σύνδεσης ή χρονισμού και σύλληψη της σήμανσης `SIGINT` / `SIGTERM` για ακάλυπτη διακοπή λειτουργίας.

### Διορθώθηκε
- **UTF-8 Κωδικοποίηση με BOM σε PowerShell** Σενάρια: Μετατροπή `install_fortress.ps1`, `watchdog.ps1` και `test_fortress.ps1` σε UTF-8 με μορφή BOM (`0xEF, 0xBB, 0xBF`), επίλυση του συνθετικού σφάλματος αποκλεισμού στα Windows PowerShell 5.1.
- **Αποβολή της καταστροφικής μετάλλαξης του `ServiceDll`**: Η τροποποίηση του `ServiceDll = ipnathlp.dll.disabled` στον εγκαταστάτη εξαλείφθηκε με την υιοθέτηση μιας ξεκάθαρης λύσης με βάση το `IcsDnsEnabled=0` και την απόρριψη μη υποβαθμισμένων τίγρεων.
- **Επεξεργασία `.env`**: Βελτιωμένη ανάλυση των κανονικών εκφράσεων των μεταβλητών περιβάλλοντος για να παραλείψετε σχόλια και σαφείς εισαγωγικές τιμές.
