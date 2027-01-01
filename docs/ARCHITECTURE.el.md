# 🏛️ Αρχιτεκτονική Ασφάλειας, Ιδιωτικότητας και Πολυεπίπεδου XDR (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Διάγραμμα Αρχιτεκτονικής και Ροής Δεδομένων (6 Επίπεδα)

```mermaid
flowchart TD
    subgraph Host ["💻 Τοπικός Υπολογιστής Windows 11 / 10"]
        Apps["🌐 Περιηγητές + Εφαρμογές<br/>(Ενσωματωμένο DoH και WebRTC απενεργοποιημένα)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Δυναμικό Jitter"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 Άμυνα ΤΝ + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 σήματα · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA lazy · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Χρονικό Γράφημα 900s + LLM 8B<br/>Foundation-Sec-8B + Συνήγορος του Διαβόλου"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Επιτήρηση και NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Αναλυτής 1 λεπτού + Φύλακας 10 λεπτών"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 κανόνες)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Επιτηρεί και Επιδιορθώνει| AGH
        Watchdog -.->|Επιτηρεί και Επιδιορθώνει| Snort
    end

    subgraph Anon ["🧅 Ανωνυμία και Αντι-DPI"]
        Bridge["🔌 Γέφυρα DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Αναδρομικός Unbound (127.0.0.1:5335)<br/>Προφίλ privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Κατάτμηση TCP · Απόκρυψη SNI"]
    end

    subgraph Net ["🌍 Εξωτερικό Δίκτυο"]
        Upstreams["🔒 Quad9 + Cloudflare DoH μέσω Tor<br/>ή Root Servers DNSSEC"]
        Onion["🧅 Δίκτυο .onion"]
    end

    AGH -->|Προφίλ tor| Bridge
    AGH -->|Προφίλ privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Ειδοποιήσεις DPAPI μέσω Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Θεμελιώδεις Αρχές Σχεδιασμού

### 1. Πολιτική Zero-Leak και Fail-Closed
- **EDNS Client Subnet (ECS) απενεργοποιημένο** και `Refuse ANY` ενεργό για την αποτροπή ενίσχυσης (amplification) και έκθεσης υποδικτύου.
- **Καθαρή διαιτησία της θύρας `53`:** το `IcsDnsEnabled=0` εξουδετερώνει την κατάληψη από το `SharedAccess` χωρίς τροποποίηση υπογεγραμμένων DLL των Windows.
- **Περιμετρικός αποκλεισμός WFP:** εξερχόμενος αποκλεισμός για UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` και γνωστές δημόσιες IP DoH στη `443`. Στο `failsafe-dns.ps1` η συμπεριφορά είναι *fail-closed* εξ ορισμού (`FAILSAFE_ALLOW_FAILOPEN=1` μόνο εάν ο διαχειριστής επιλέξει ρητά ανοικτό εφεδρικό μηχανισμό).

### 2. Ανωνυμοποίηση Πολλαπλών Αλμάτων και Εναλλάξιμα Προφίλ DNS
- **Προφίλ `tor` (προεπιλογή):** `Εφαρμογή -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> κύριο Quad9 / εφεδρικό Cloudflare`. Η γέφυρα επικυρώνει TLS, αφαιρεί το `User-Agent`, προσθέτει *EDNS0 Padding* RFC 8467 σε μπλοκ 128 B και εναλλάσσει κυκλώματα RFC 1929 (`IsolateSOCKSAuth`) με αντιδραστικό cooldown. Τα ερωτήματα `.onion` κατευθύνονται απευθείας στο `127.0.0.1:5350`.
- **Προφίλ `privacy` (αναδρομικός Unbound):** `Εφαρμογή -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> DNS Root -> TLD -> Εξουσιοδοτημένος`. Επικυρώνει DNSSEC τοπικά, εφαρμόζει *QNAME Minimisation*, φιλτράρει ιδιωτικές IP (`private-address:` anti-rebinding) και καταργεί κάθε ενδιάμεσο επιλυτή τρίτων.
- **Ατομική εναλλαγή:** το `scripts/apply-dns-profile.ps1` ξαναγράφει αποκλειστικά το μπλοκ `FORTRESS-UPSTREAM`, επικυρώνει με `AdGuardHome.exe --check-config` και επαναφέρει αυτόματα σε περίπτωση οποιουδήποτε σφάλματος.

### 3. Αποφυγή DPI και Ιδιωτικότητα Περιηγητή
- **GoodbyeDPI (`WinDivert64.sys`)** κατατέμνει το αρχικό TLS handshake και αποκρύπτει το SNI έναντι κρατικών τειχών προστασίας ή παρόχων ISP χωρίς παρεμβολή με τον οδηγό Npcap του Snort.
- **`harden-browser-privacy.ps1`** απενεργοποιεί το ενσωματωμένο DoH των Chrome, Edge, Brave και Firefox μέσω πολιτικής συστήματος, απομονώνει cookies και απενεργοποιεί άμεσες διαρροές WebRTC.
- **`harden-network-protocols.ps1`** απενεργοποιεί LLMNR, NetBIOS over TCP/IP, WPAD και SMBv1 (αναστρέψιμο με `-Undo`).

---

## Επίπεδο Τεχνητής Νοημοσύνης DNS και Fortress XDR Local (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** εξάγει 18 τοπικά σήματα για κάθε domain, τύπο ερωτήματος (`TXT`/`NULL`/`ANY`), αναλογία `NXDOMAIN` και απαντήσεις: εντροπία Shannon, DGA λεξικού, phishing/ομόγλυφα IDN, DNS tunneling, Fast-Flux και χρονικό beaconing.
- **`ai_dns_baseline.js` και `ai_dns_feedback.js`** διατηρούν τοπικά προφίλ κανονικότητας και μια ελέγξιμη allowlist που τηρείται πριν από την κλιμάκωση προς το XDR.
- **`ai_dns_guard.js`** καλεί το `POST http://127.0.0.1:18443/v1/analyze/dns` με 256-bit Bearer token, αποκρύπτει domains εκτός `AI_MODE=full` και αποθηκεύει την cache αξιολογημένων domains αποκλειστικά ως HMAC hashes με τοπικό salt.

### 2. Fortress XDR Local (`fortress-xdr/src/`)
- **Γρήγορες μηχανές CPU (`xdr_engines.py`):** 4 μοντέλα ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) με υποχρεωτική επαλήθευση SHA-256 (`xdr_integrity.py`), 400 κανόνες Sigma με αξιολόγηση OR/`|all`/`filter` και μηχανή YARA καθυστερημένης φόρτωσης (lazy) που αποδεσμεύει μνήμη μετά από 120 s αδράνειας.
- **Εγγενείς αισθητήρες σε πραγματικό χρόνο:**
  - `xdr_sysmon.py`: εγγενής αυξητική ανάγνωση μέσω `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) σε Sysmon (IDs 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security και System με μηδέν υποδιεργασίες PowerShell.
  - `xdr_ja4.py`: αισθητήρας TLS ClientHello σε συνεχή ροή (`tshark -l -n -Q`) με τροφοδότηση του γραφήματος και ανίχνευση κακόβουλων αποτυπωμάτων ή απουσίας SNI.
  - `xdr_dns_bypass.py`: διασταυρώνει Sysmon ID 3 (δίκτυο) με Sysmon ID 22 (DNS) και την cache του host `Dnscache` σε παράθυρο 300 s (αποδιπλοποίηση 60 s) για ανίχνευση απευθείας συνδέσεων σε δημόσια IP χωρίς προηγούμενη επίλυση.
  - `xdr_memscan.py`: παθητική σάρωση μόνο ανάγνωσης (`VirtualQueryEx`) συμβατή με HVCI/VBS για εντοπισμό ιδιωτικών περιοχών RWX/YARA σε μη-JIT διεργασίες.
- **Συσχέτιση και συναίνεση LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** κατευθυνόμενο χρονικό γράφημα 900 s με αποδιπλοποίηση anti-FP· μόνο σε απειλές υψηλού σήματος εκκινεί κατ' απαίτηση το `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), αντιπαραβάλλει τον ειδικό με τον **Συνήγορο του Διαβόλου**, καθαρίζει αυτόματα ορφανές διεργασίες κατά την εκκίνηση και αποφορτώνει τη GPU σε **0 MiB VRAM** μετά από 60 s αδράνειας.

---

## Παθητικό IDS Δικτύου (Snort 2.9.20 Win64 — 76 Κανόνες)

- **Μη παρεμβατική σύλληψη (`scripts/setup-snort.ps1`):** το Snort ακούει σε παθητική λειτουργία στη φυσική NIC μέσω **Npcap** (`AdminOnly=1`, `checksum_mode: none`), συνυπάρχοντας με το `WinDivert`.
- **Κάλυψη (`config/local.rules`, 76 κανόνες `SID 1000001`–`1000133`):** επιτηρούμενα domains HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), brute force SSH/RDP/SMB, διαρροές DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **άμεσο DoH TCP/UDP `443` και SNI**, υπερμεγέθη ερωτήματα DNS (tunneling), διαρροή `.onion`, σύγχρονες θύρες C2 (Cobalt Strike/Sliver/IRC), πλευρική μετακίνηση (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) και ανακάλυψη LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Ειδοποιήσεις fail-closed και τροφοδότηση στο XDR:** το `snort-notify.ps1` εκτελείται υπό `LOCAL SERVICE` (`S-1-5-19`), διαβάζει διαπιστευτήρια κρυπτογραφημένα με DPAPI (`C:\Snort\etc\notify.env`), εξυγιαίνει εσωτερικές IP και αποστέλλει μέσω Tor SOCKS5 χωρίς σιωπηλό fallback· παράλληλα το `xdr_snort.py` εισάγει το `alert.ids` στο γράφημα του Fortress XDR.

---

## Επίπεδο Αντι-Παραποίησης και Αυτοεπιδιόρθωσης

| Έλεγχος | Σενάριο | Επαληθευμένος μηχανισμός |
| :--- | :--- | :--- |
| **Αυστηρή ACL με εκκαθάριση SIDs** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Απενεργοποιημένη κληρονομικότητα (`icacls /inheritance:r`), ελάχιστα δικαιώματα ανά πεδίο και εκκαθάριση υπολειμματικών ρητών ACE (`S-1-5-21-...`). |
| **Καθολικά κλειδώματα χωρίς `Users`** | `fortress-health.ps1` | Ξεχωριστά mutex `Global\FortressStateLock`, `Global\FortressAnalyzer` και `Global\FortressSnortService` με αποκλειστική DACL `SYSTEM`/`Administrators`. |
| **Πολυεπίπεδη επιτήρηση** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Κλιμακωτός Watchdog v3.1 (120 s μετά από NEWNYM, περίοδος χάριτος Tor 75 s), αναλυτής κάθε 60 s, φύλακας κάθε 10 λεπτά και ανάκτηση `sc failure`. |
| **Ακεραιότητα SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Επαληθεύσιμο μανιφέστο σεναρίων και δυαδικών (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + μοντέλων ONNX/GGUF. |
| **Εισερχόμενο Firewall και Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Εσωτερικές θύρες (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) κλειστές προς τα έξω· ατομικός πίνακας `inet fortress` με αποκλεισμό DoH IPv4/IPv6 στο Linux. |
