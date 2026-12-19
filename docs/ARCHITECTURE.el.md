# 🏛️ Πολυεπίπεδη αρχιτεκτονική ασφάλειας και ιδιωτικότητας

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Διάγραμμα ροής δεδομένων

```mermaid
flowchart TD
    subgraph Host ["💻 Τοπικός κεντρικός υπολογιστής (Windows 11)"]
        Browser["🌐 Πρόγραμμα περιήγησης (Brave / Chrome / Firefox)"]
        Decoy["🎲 Θόρυβος δολώματος DNS (decoy_dns.js)"]
        Apps["📦 Εφαρμογές συστήματος"]

        Browser -->|Αίτημα UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter κίνησης δολώματος 20-55 s| AGH
        Apps -->|Αίτημα UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Τοπικές μονάδες άμυνας"]
            Centinela["🤖 Φύλακας AI (ai_dns_guard.js)<br/>• Εντροπία DGA Shannon<br/>• Ανίχνευση σημάτων C2<br/>• Έγχυση κανόνων NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Σαρώσεις Nmap, SSH, RDP<br/>• Διαρροές DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Αυτοθεραπευόμενος watchdog (watchdog.ps1)<br/>• Παρακολούθηση υπηρεσιών (Tor, AGH, GDPI, SnortIDS)<br/>• Διαιτησία θύρας 53"]
            Cache["⚡ Αισιόδοξη μνήμη cache RAM<br/>• 32 MB RAM (~100k εγγραφές)<br/>• Αισιόδοξο TTL 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Παρακολουθεί και επισκευάζει αυτόματα| AGH
        Watchdog -.->|Παρακολουθεί και επισκευάζει αυτόματα| TorProxy
        Watchdog -.->|Παρακολουθεί και επισκευάζει αυτόματα| GDPI
        Watchdog -.->|Παρακολουθεί και επισκευάζει αυτόματα| Snort
        Snort -->|Ειδοποιήσεις DPAPI μέσω SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Επίπεδο κατά επιθεώρησης (χώρος πυρήνα)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Κατάτμηση TCP πακέτων SNI<br/>• Ψεύτικη κεφαλίδα Host<br/>• Συσκότιση SNI"]
    end

    subgraph AnonymityLayer ["🧅 Επίπεδο ανωνυμοποίησης (δίκτυο Tor)"]
        DoHBridge["🔌 Γέφυρα DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Πύλη Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Εγγενής resolver DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Εξωτερικό δίκτυο (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 κύριο + Cloudflare εφεδρικό μέσω Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + επικυρωμένο DNSSEC"]
        OnionNet["🧅 Δίκτυο Tor (κρυφές υπηρεσίες .onion)"]
    end

    AGH -->|Βρόχος DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Ερωτήματα .onion| OnionDNS
    TorProxy -->|Κρυπτογραφημένη σήραγγα 3 αλμάτων| Resolvers
    OnionDNS --> OnionNet
```

---

## Θεμελιώδεις αρχές σχεδιασμού

### 1. Αντοχή σε διαρροές (πολιτική μηδενικής διαρροής)
* **EDNS Client Subnet (ECS) απενεργοποιημένο**: ούτε η δημόσια IP σου ούτε το υποδίκτυο του ISP σου μεταδίδονται στις κεφαλίδες DNS προς τους προορισμούς.
* **Αναγκαστικός αποκλεισμός AAAA**: σε περιβάλλοντα όπου ο πάροχος ή το VPN δεν έχει πλήρη σήραγγα IPv6, τα αιτήματα IPv6 ακυρώνονται αμέσως για να μην παρακάμπτονται μη δρομολογημένα DNS αιτήματα.
* **Refuse ANY**: τα αιτήματα τύπου `ANY` απορρίπτονται αυτόματα για να αποτραπεί ενίσχυση DNS και αναγνώριση υποδομής.

### 2. Ανωνυμοποίηση πολλαπλών αλμάτων
* Κανένας upstream resolver DNS δεν γνωρίζει την πραγματική IP του χρήστη. Όλα τα πακέτα DoH περνούν από το κύκλωμα Tor (3 άλματα: Entry Guard -> Middle Relay -> Exit Relay).
* Τα αιτήματα προς ελβετικούς και αυστριακούς διακομιστές εκτελούνται σε λειτουργία **Ανταγωνιστικού παραλληλισμού** (`parallel`), δεχόμενα την ταχύτερη κρυπτογραφικά επικυρωμένη απάντηση (DNSSEC).

### 3. Παράκαμψη βαθιάς επιθεώρησης (anti-DPI)
* Το **GoodbyeDPI** εργάζεται σε επίπεδο πακέτου στον πυρήνα των Windows μέσω `WinDivert`. Τεμαχίζει την αρχική χειραψία TLS και εισάγει μετατοπισμένα πακέτα SNI για να εξουδετερώσει κάθε τείχος κράτους, επιχείρησης ή ISP που προσπαθεί να καταγράψει αιτήματα ή να μπλοκάρει ιστότοπους.

### 4. Φρουρός AI και κίνηση δόλωμα
* **`ai_dns_guard.js`**: ελέγχει συνεχώς το αρχείο αιτημάτων στη μνήμη. Υπολογίζει την εντροπία Shannon για να βρει domains DGA (τυπικά κακόβουλου λογισμικού) και αναλύει την τυπική απόκλιση των χρονικών διαστημάτων για να εξουδετερώσει περιοδικά beacon trojan C2.
* **`decoy_dns.js`**: στέλνει περιοδικά αιτήματα σε ακαδημαϊκά, πολιτιστικά και open source domains με τυχαίο jitter για να εμποδίσει ανάλυση προφίλ περιήγησης και χρονική συσχέτιση κίνησης.

---

## Ίδιο αναδρομικό προφίλ (φάση 5)

Το προεπιλεγμένο προφίλ (`tor`) χρησιμοποιεί τοπική γέφυρα ώστε το AdGuard Home
να μην ανοίγει άμεσες συνδέσεις DNS:

```text
Εφαρμογή -> 127.0.0.1:53 (AdGuard Home)
         -> 127.0.0.1:5336 (doh-tor-bridge.js)
         -> 127.0.0.1:9050 (Tor SOCKS5)
         -> 9.9.9.9:443 (Quad9 DoH κύριο) / 1.1.1.1:443 (εφεδρικό)
```

* Το `http_proxy` καλύπτει μόνο τον HTTP client του AdGuard (λίστες,
  ενημερώσεις)· το `dnsproxy` δεν υποστηρίζει `socks5://` στα upstreams. Η
  γέφυρα μιλά με το Tor· το AdGuard χρησιμοποιεί μόνο loopback.
* Η γέφυρα επικυρώνει το πιστοποιητικό TLS (`dns.quad9.net` /
  `cloudflare-dns.com`), προωθεί το bit DO, προσθέτει *EDNS0 Padding* RFC 8467
  και δεν λύνει ονόματα εκτός Tor. Το `.onion` μένει στο `127.0.0.1:5350`.
* Χωρίς άμεσο εφεδρικό: αν πέσει η γέφυρα, το DNS αποτυγχάνει κλειστά. Το
  watchdog και η εργασία `AdGuardHome_Fortress_DoHBridge` την επανεκκινούν.

Το προφίλ `privacy` κλείνει την εξάρτηση από το Quad9:

```text
Εφαρμογή -> 127.0.0.1:53 (AdGuard Home)
         -> 127.0.0.1:5335 (αναδρομικό Unbound)
         -> ρίζα DNS -> TLD -> authoritative
```

* Το **Unbound** ακούει μόνο σε loopback, επικυρώνει DNSSEC από τη ρίζα,
  εφαρμόζει qname minimisation και δεν γράφει αρχείο αιτημάτων.
* **Χωρίς τρίτους**: κανένας ενδιάμεσος resolver δεν βλέπει το μοτίβο· μόνο οι
  authoritative servers κάθε domain, που είναι μέρος της κανονικής επίλυσης στο
  Διαδίκτυο.
* **Κόστος**: μεγαλύτερη καθυστέρηση σε κρύα cache (πολλά αιτήματα ανά νέο όνομα)
  και εξάρτηση από την έξοδο 53/UDP. Η cache του AdGuard Home απορροφά ακόμη τα
  επαναλαμβανόμενα αιτήματα.
* **Εναλλαγή**: το `scripts/apply-dns-profile.ps1` ξαναγράφει μόνο το block
  `FORTRESS-UPSTREAM`, επικυρώνει με `AdGuardHome.exe --check-config` και
  επιστρέφει αν κάτι αποτύχει. `-Profile tor` γυρίζει στη γέφυρα DoH·
  `-Profile privacy` χρησιμοποιεί Unbound στο 5335.

## Επίπεδο κατά της παραποίησης

Το φρούριο υποθέτει ότι ο υπολογιστής μπορεί να παραβιαστεί από ευκαιριακό
κακόβουλο λογισμικό, όχι από επιτιθέμενο με πλήρη έλεγχο του πυρήνα:

| Έλεγχος | Σκριπτ | Αποτέλεσμα |
|---|---|---|
| ACL μόνο ανάγνωσης | `protect-fortress.ps1` | Οι χρήστες δεν γράφουν σκριπτ, launchers ή ρυθμίσεις |
| Επαναφορά υπηρεσιών | `protect-fortress.ps1` | Το `sc failure` επανεκκινεί AdGuardHome, tor, GoodbyeDPI και unbound |
| Watchdog με επανάληψη | `install_fortress.ps1` | Αν το σκοτώσουν, ο Χρονοπρογραμματιστής το επανεκκινεί σε ≤ 5 min |
| Φρουρός | `watchdog-guard.ps1` | Κάθε 10 min επιδιορθώνει heartbeat, υπηρεσίες, κανόνες και hashes |
| Ακεραιότητα | `integrity-check.ps1` | Manifest SHA256 και επαναφερόμενο βασικό αντίγραφο |
| Τείχος εισόδου | `protect-fortress.ps1` | Panel, SOCKS, control, DNSPort και Unbound κλειστά προς τα έξω |

Κανένας τοπικός έλεγχος δεν σταματά κακόβουλο διαχειριστή με φυσική πρόσβαση·
αφαιρούν τις απλές οδούς και αφήνουν ίχνος στο `guard.log`.


## Σκλήρυνση δικτύου και Tor (2.1.0)

| Συστατικό | Σκριπτ | Λειτουργία και εγγυήσεις |
|---|---|---|
| Υποβοηθούμενες γέφυρες Tor | `scripts/tor-bridges.ps1` | Διαβάζει `ControlPort 9051` (μεταναστεύσιμο με `-EnsureControl`) ή επίμονες αποτυχίες εξόδου (`firstFailureAt`)· εφαρμόζει `snowflake`/`obfs4` μόνο μετά από `tor.exe --verify-config` και αντίγραφο `.bak-bridges-*`. |
| Επαληθευμένη εναλλαγή | `scripts/rotate-upstream.ps1` | Δοκιμάζει επίλυση και bit DNSSEC `AD` σε `5336`/`5350`/`5335` (μόνο `5335` σε `privacy`), ελέγχει αναλλοίωτα YAML + `--check-config` και επιστρέφει αν αποτύχει η θύρα `53`. Opt-in (`UPSTREAM_ROTATION=1`). |
| Προαιρετικές εξωτερικές ειδοποιήσεις | `scripts/fortress-alerts.ps1` | Στέλνει μόνο μηχάνημα, επίπεδο, κωδικό, σταθερό μήνυμα και ώρα UTC μέσω `ntfy` (`https://` ή loopback) ή Telegram (TLS 1.2+), με rate-limit `ALERT_MIN_INTERVAL`. Χωρίς αιτήματα DNS. |
| Anti-leak Linux | `scripts/linux/nftables-fortress.sh` | Απομονωμένος πίνακας `inet fortress` με αριθμητικό UID του Tor (`--tor-uid N`), `--dry-run` και `--check` (`nft --check -f`), χωρίς αυτόματη επεξεργασία του `/etc/nftables.conf`. |

## Παθητικό δικτυακό IDS (Snort 2.9.x Win64)

Ως προαιρετικό επίπεδο περιμετρικής ορατότητας στα Windows 11
(`scripts/setup-snort.ps1`), το **Snort 2.9.x Win64** καταγράφει παθητικά στη
φυσική διεπαφή LAN μέσω **Npcap** (`LoopbackSupport=1`), χωρίς σύγκρουση με το
`WinDivert` (GoodbyeDPI) και χωρίς να αγγίζει τη θύρα `53`:

- **Τοπικοί κανόνες (`config/local.rules`, 27 κανόνες `SID 1000001`–`1000081`)**:
  ανιχνεύουν πρόσβαση σε εποπτευόμενα domains, ICMP ping στο LAN, σαρώσεις Nmap
  (SYN/FIN/XMAS/NULL/Payload), απόπειρες SSH (`:22`) και RDP (`:3389`), διαρροές
  DNS (`:53`) ή DoT (`:853`) εκτός AdGuard/Tor, κίνηση τοπικής ανακάλυψης
  (mDNS/LLMNR/NBT-NS) και επιθέσεις WPAD.
- **Επιμονή και εναλλαγή**: υπηρεσία `SnortIDS` μέσω NSSM
  (`AppDirectory=C:\Snort\bin`, εξάρτηση `npcap`), με εποπτεία από `watchdog.ps1`
  και αυτόματη εναλλαγή με `scripts/snort-logrotate.ps1`.
- **Ιδιωτικές ειδοποιήσεις push (`scripts/snort-notify.ps1`)**: παρακολουθεί το
  `C:\Snort\log\alert.ids` ως λογαριασμός ελάχιστων δικαιωμάτων (`S-1-5-19`),
  προστατεύει το URL/token `ntfy` υψηλής εντροπίας με Windows **DPAPI**
  (`C:\Snort\etc\notify.env`), καθαρίζει εσωτερικές IP IPv4/IPv6, εφαρμόζει
  *rate-limit* με ομαδοποίηση ριπών και στέλνει κατά προτίμηση μέσω Tor SOCKS5
  (`127.0.0.1:9050`).
- **Έλεγχος και επιστροφή**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` και
  `revert_snort.ps1` (λεπτομέρειες στο
  [SNORT_WINDOWS_INTEGRATION.el.md](../SNORT_WINDOWS_INTEGRATION.el.md)).
