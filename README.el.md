# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Τρέχουσα έκδοση: 3.0.0** — Ενιαία πλατφόρμα **Ιδιωτικότητας DNS, Παράκαμψης Λογοκρισίας, 100 % Τοπικής ΤΝ/XDR και Περιμετρικού NIDS** για Windows 11/10 (με προφίλ Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + Αναδρομικός Unbound + GoodbyeDPI + **AI DNS Sentinel (18 σήματα + baseline + feedback)** + **Fortress XDR Local v4.5.2 (4 μοντέλα ONNX + LLM 8B κατ' απαίτηση + εγγενές Sysmon `wevtapi.dll` + JA4 streaming + DNS Bypass + Memscan HVCI + Γράφημα Kill-Chain)** + **Snort IDS (76 κανόνες)** + Self-Healing Watchdog v3.1. **174 αυτοματοποιημένες δοκιμές** (`140` guard + `11` ΤΝ + `3` admin + `20` pytest XDR) και **29/29 ζωντανοί έλεγχοι**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.el.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.el.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.el.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Πρώτη φορά εδώ;** Ακολουθήστε τον **[Οδηγό εύκολης εγκατάστασης](docs/INSTALACION-FACIL.el.md)** ή κάντε διπλό κλικ στο [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): κατεβάζει το AdGuard Home, το Tor Expert Bundle και το GoodbyeDPI επαληθεύοντας SHA-256 και Authenticode, δημιουργεί τον χρήστη του πίνακα χωρίς έκθεση κωδικών πρόσβασης στο CLI και αφήνει ολόκληρο το φρούριο επιχειρησιακό σε ένα βήμα.

> [!IMPORTANT]
> **Δύο συμβατές εκδόσεις για το Snort IDS:** Ο πυρήνας DNS + XDR δημοσιεύεται εδώ· το **Snort IDS** διαθέτει επιπλέον το δικό του αποθετήριο ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) για αυτόνομες εγκαταστάσεις. Σε αυτό το αποθετήριο το Snort ενσωματώνεται με **76 επαληθευμένους κανόνες**, ειδοποιήσεις `ntfy` κρυπτογραφημένες με DPAPI μέσω Tor και άμεση συσχέτιση με το **Fortress XDR**.

---

## 🏛️ Αρχιτεκτονική 6 Επιπέδων (v3.0.0)

> 📖 Τυπικός σχεδιασμός, αναλλοίωτες ιδιότητες fail-closed και πλήρεις ροές στο [docs/ARCHITECTURE.el.md](docs/ARCHITECTURE.el.md) και στο [Επίσημο Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Σταθμός Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Περιηγητές + Εφαρμογές<br/>(Εγγενές DoH/WebRTC αποκλεισμένα)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Θόρυβος CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 0ms cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Επίπεδο ΤΝ DNS + Fortress XDR v4.5.2 (100% Τοπικό)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 σήματα · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA lazy"]
            Sensors["📡 Εγγενείς Αισθητήρες σε Πραγματικό Χρόνο<br/>Sysmon wevtapi.dll · JA4 tshark streaming<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Χρονικό Γράφημα + LLM 8B Κατ' Απαίτηση<br/>Foundation-Sec-8B + Συνήγορος του Διαβόλου (0 MiB VRAM αδράνεια)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Ανθεκτικότητα και Περιμετρικό NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Αναλυτής 1 λεπτού + Φύλακας 10 λεπτών"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 κανόνες)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Επιτηρεί και Επιδιορθώνει| AGH
        Watchdog -.->|Επιτηρεί και Επιδιορθώνει| Snort
    end

    subgraph Transport ["🧅 Ανωνυμία και Αποφυγή DPI"]
        Bridge["🔌 Γέφυρα DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Αναδρομικός Unbound (127.0.0.1:5335)<br/>Προφίλ privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Κατάτμηση TCP · Απόκρυψη SNI"]
    end

    subgraph External ["🌍 Διαδίκτυο / Δίκτυο Tor"]
        Resolvers["🔒 Κύριο Quad9 + Εφεδρικό Cloudflare (DoH)<br/>+ Root Servers DNSSEC (προφίλ privacy)"]
        Onion["🧅 Κρυφές Υπηρεσίες .onion"]
    end

    AGH -->|Προφίλ tor| Bridge
    AGH -->|Προφίλ privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Ειδοποιήσεις DPAPI μέσω Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Τεχνικοί Πυλώνες της v3.0.0

| Επίπεδο | Στοιχεία | Επαληθευμένες εγγυήσεις |
| :--- | :--- | :--- |
| **🧅 Θωρακισμένο Επίπεδο DNS** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 προφίλ (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), εναλλαγή `IsolateSOCKSAuth`, `CookieAuthentication 1`, αποκλεισμός WFP για DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` και IP DoH στη `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 τοπικά σήματα (DGA, phishing/ομόγλυφα, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC με salt, allowlist σεβαστή στο triage, αυστηρή απόκρυψη εκτός `AI_MODE=full` και ατομική καραντίνα με επαναφορά (rollback). |
| **🧬 Fortress XDR Local v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | Loopback API `127.0.0.1:18443` με 256-bit Bearer, **4 μηχανές ONNX**, **400 κανόνες Sigma**, **YARA lazy** (TTL 120 s), εγγενής αναγνώστης **Sysmon `wevtapi.dll`** (μηδέν υποδιεργασίες PowerShell), **JA4 streaming** (`tshark`), ανιχνευτής **DNS Bypass** (Sysmon 3 έναντι 22 + cache `Dnscache`), **Memscan RWX** συμβατό με HVCI, **Χρονικό Γράφημα** anti-FP και **LLM 8B κατ' απαίτηση** με συναίνεση **Συνηγόρου του Διαβόλου**, αυτόματο καθαρισμό ορφανών διεργασιών και **0 MiB VRAM σε αδράνεια**. |
| **🔎 Περιμετρικό Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 τοπικοί κανόνες ASCII** επικυρωμένοι με `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, διαρροές `.onion`, C2 Cobalt Strike/Sliver/IRC, πλευρική μετακίνηση WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` κατά του θορύβου, ACL ανά πεδίο και ειδοποιήσεις `ntfy` DPAPI μέσω Tor fail-closed. |
| **🐕 Αυτοεπιδιόρθωση και Θωράκιση** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Κλιμακωτός Watchdog v3.1, fail-closed failsafe εξ ορισμού, αναλυτής κάθε 60 s, ασφαλής διαιτησία θύρας 53 (`IcsDnsEnabled=0`), αυτόματη εκκαθάριση υπολειμματικών ACE (`S-1-5-21-...`), κλείσιμο LLMNR/NetBIOS/WPAD/SMBv1, μανιφέστο SHA-256 + Authenticode και προφίλ ανά έκδοση Windows. |
| **🔬 Ποιότητα, CI και Εφοδιαστική Αλυσίδα** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 αυτοματοποιημένες δοκιμές**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` πλήρους ιστορικού + Docs/12 γλώσσες/Mermaid/σύνδεσμοι), **CodeQL v4 (JavaScript + Python)** και εκδόσεις με **SLSA Build Provenance**. |

---

## 🚀 Γρήγορη Ανάπτυξη (Windows 11 / 10)

### Επιλογή Α — Αυτόματη εγκατάσταση με 1 διπλό κλικ (συνιστάται)

1. Κατεβάστε το επαληθευμένο πακέτο από τα [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (ή εκτελέστε `git clone`).
2. Αποσυμπιέστε και κάντε διπλό κλικ στο [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. Ο οδηγός κατεβάζει τα στοιχεία επαληθεύοντας **SHA-256 + Authenticode**, ρυθμίζει το AdGuard Home μέσω API χωρίς έκθεση κωδικών στο CLI (το `PANEL-CREDENCIALES.txt` δημιουργείται με περιοριστική ACL), αναπτύσσει το φρούριο και ρωτά αν επιθυμείτε ενσωμάτωση του Snort IDS.

### Επιλογή Β — Προχωρημένη ανάπτυξη μέσω PowerShell (Διαχειριστής)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Φρούριο DNS (προφίλ: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Προαιρετικά) Ιδιόκτητος αναδρομικός επιλυτής Unbound (προφίλ privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Προαιρετικά) Παθητικό Snort IDS (76 κανόνες + ntfy DPAPI μέσω Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Προαιρετικά) Fortress XDR Local (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Για Linux (θωρακισμένο Docker `read_only` + `nftables` κατά διαρροών IPv4/IPv6): συμβουλευτείτε το [docs/LINUX.el.md](docs/LINUX.el.md).

---

## 🧬 Fortress XDR Local (v4.5.2)

Ο κατάλογος [`fortress-xdr/`](fortress-xdr/README.txt) περιλαμβάνει τον πλήρη πηγαίο κώδικα της τοπικής μηχανής XDR χωρίς εξαρτήσεις από το cloud (τα δυαδικά μοντέλα `.onnx`/`.gguf` και οι βάσεις SQLite εκπαιδεύονται ή κατεβαίνουν τοπικά στο `C:\FortressXDR\` μέσω των σεναρίων σε `fortress-xdr/training/` και `xdr_intel_updater.py`, και δεν ανεβαίνουν ποτέ στο αποθετήριο):

- **Επαληθευμένη καθυστέρηση και πόροι παραγωγής:** δαίμονας ~15–85 MB RAM σε αδράνεια, συμπερασμός ONNX < 10 ms σε CPU, **0 MiB VRAM σε αδράνεια** (το LLM `Foundation-Sec-8B` φορτώνει μόνο κατ' απαίτηση όταν ένα συμβάν υπερβαίνει το `LLM_MIN_CPU_SCORE` ή ενεργοποιεί μια Kill Chain, και αποφορτώνεται αυτόματα μετά από 60 s αδράνειας με καθαρισμό ορφανών διεργασιών).
- **Επαληθευμένο Red Team (πραγματικό LLM):** `0/520` ψευδώς θετικά, `98,64 %` ανίχνευση DGA (`100 %` λεξικού), `100 %` DNS tunneling, `100 %` phishing, `100 %` DNS Bypass, `20/20` Kill Chains και `20/20` συναίνεση με Συνήγορο του Διαβόλου.
- **Ασφαλής λειτουργία εξ ορισμού (`DRY_RUN=1`):** ελέγχει, συσχετίζει και παράγει ειδοποιήσεις και περιστατικά χωρίς να μπλοκάρει κρίσιμες διεργασίες ούτε να διακόπτει τη συνδεσιμότητα DNS.
- **Ακεραιότητα fail-closed:** το `xdr_integrity.py` επαληθεύει το SHA-256 κάθε μοντέλου `.onnx` και `.gguf` έναντι του μανιφέστου πριν από τη φόρτωσή τους.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Τοπικοί Κανόνες)

Παθητική ενσωμάτωση μέσω **Npcap** που συνυπάρχει με το `WinDivert` (GoodbyeDPI) χωρίς να αγγίζει τη θύρα `53`. Στην `v3.0.0` το σύνολο του [`config/local.rules`](config/local.rules) αυξάνεται από **56 σε 76 κανόνες επικυρωμένους** με `snort -T`:

- **Κατά διαρροών DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** ανιχνεύει διαρροές UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **άμεσο DoH TCP/UDP `443`** προς Cloudflare/Google/Quad9/OpenDNS, δημόσιο DoH SNI, υπερμεγέθη ερωτήματα DNS UDP (`dsize:>200`, tunneling) και διαρροή `.onion` εκτός Tor.
- **C2, Backdoors και Πλευρική Μετακίνηση (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** σαρώσεις Nmap (SYN/FIN/XMAS/NULL/Payload), επιθέσεις ωμής βίας SSH/RDP/SMB, κλασικές και σύγχρονες θύρες C2 (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) και Kerberos/LDAP (`88/389/636`).
- **LOLBins, Επικίνδυνες Λήψεις και LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, επιθέσεις WPAD (`/wpad.dat`), User-Agents `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, λήψεις HTTP `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` και ριπές NTP (`:123`).

Πλήρεις λεπτομέρειες, διαδραστικός διαχειριστής (`GESTOR_SNORT.cmd`), επικύρωση (`COMPROBAR_SNORT.cmd`) και επαναφορά (`revert_snort.ps1`) στο [SNORT_WINDOWS_INTEGRATION.el.md](SNORT_WINDOWS_INTEGRATION.el.md).

---

## 🪟 Συμβατότητα ανά Έκδοση Windows και Δίκτυο

| Έκδοση | Εφαρμοσμένο προφίλ | Αυτόματη κάλυψη |
| :--- | :--- | :--- |
| **Home** | Βασικό | Πυρήνας DNS/Tor/Unbound/firewall/failsafe/watchdog/αναλυτής |
| **Pro** | Προχωρημένο | Όλα τα του Home + καταγραφή firewall/DNS Client, έλεγχος Defender (ASR/NP/CFA), App Control, BitLocker και Hyper-V/Sandbox |
| **Education** | Εκπαίδευση | Όλα τα του Pro + AppLocker, Credential Guard και Application Guard (ανάγνωση) |
| **Enterprise** | Επιχειρήσεις | Όλα τα του Education + ενοποιημένη αναφορά `edition-hardening.report.json` |

Λειτουργεί σε **Ethernet, Wi-Fi και εικονικούς προσαρμογείς**: όλοι οι μη-loopback προσαρμογείς με IP ορίζουν IPv4 `127.0.0.1` (και `::1` όταν η στοίβα IPv6 είναι ενεργή). Συμβουλευτείτε τα [docs/EDICIONES-WINDOWS.el.md](docs/EDICIONES-WINDOWS.el.md) και [docs/DNS-ALL-INTERFACES-2026-11-28.el.md](docs/DNS-ALL-INTERFACES-2026-11-28.el.md).

---

## 🧪 Έλεγχος, Διαγνωστικά και Σουίτα Δοκιμών

```powershell
# Ολοκληρωμένος ζωντανός έλεγχος (29 έλεγχοι, αυτόματη ανύψωση UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Διαγνωστικά Snort IDS και διαχειριστής 12 επιλογών
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Αναλυτής σε πραγματικό χρόνο (μία χειροκίνητη εκτέλεση)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Αυτοματοποιημένες σουίτες δοκιμών αποθετηρίου (174 δοκιμές)
npm test                   # 140 δοκιμές πυρήνα, γέφυρας DoH, watchdog και παλινδρομήσεων
npm run test:ai            # 11 δοκιμές ΤΝ DNS (features, baseline, feedback, guard)
npm run test:admin         # 3 υπερυψωμένες δοκιμές ACL και health στα Windows
npm run test:xdr           # 20 δοκιμές pytest του Fortress XDR v4.5.2
npm run lint:ps            # 71 σενάρια .ps1 με έγκυρη σύνταξη και BOM UTF-8
npm run validate:config    # Αναλλοίωτες ιδιότητες YAML + ιδιωτικότητα + αντι-διαρροή
```

Ανεξάρτητες αρνητικές δοκιμές (*Zero-Trust* έναντι `8.8.8.8`/`853`, `dnssec-failed.org`, πραγματική έξοδος Tor, `alert.ids` και ακεραιότητα SHA-256) στο [docs/VERIFICACION-CERO-CONFIANZA.el.md](docs/VERIFICACION-CERO-CONFIANZA.el.md).

---

## 🔒 Ιδιωτικότητα του Sentinel: `AI_MODE`

| Λειτουργία | Τι εξέρχεται από το σύστημα | Κύρια μηχανή | Συνιστώμενη χρήση |
| :--- | :--- | :--- | :--- |
| `off` | **Τίποτα** | Τοπικές ευρετικές + 18 σήματα | Απόλυτη ιδιωτικότητα χωρίς XDR |
| `local` | **Τίποτα** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Μέγιστη προστασία + μηδέν cloud** |
| `aggregate` *(προεπιλογή)* | Μόνο hash HMAC με salt + στατιστικές μετρικές | Ευρετικές + τοπικό XDR αν είναι ενεργό | Ισορροπημένη καθημερινή χρήση |
| `full` | Πλήρες domain (μέσω Tor αν `AI_USE_TOR=1`) | Βαθιά ανάλυση κατά την αποσφαλμάτωση | Μόνο ελεγχόμενες δοκιμές |

---

## 🗺️ Κύριος Οδικός Χάρτης και Βαθιά Έρευνα (`v3.1 → v5.0`)

Η σε βάθος έρευνα εξέλιξης του έργου οργανώνεται σε **5 Milestones** και **28 τεχνικά RFC Issues (`#6`–`#33`)** στο GitHub, καλύπτοντας 6 άξονες:

- **ΤΝ και Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GNN GraphSAGE ONNX πάνω στο χρονικό γράφημα, 4 υπογεγραμμένοι προσαρμογείς QLoRA GGUF, adversarial training + Conformal Prediction, Active Learning + τοπικό διανυσματικό RAG, προηγμένη ανίχνευση έγχυσης (Sleep Mask / NTDLL) και διαβαθμισμένη αναστρέψιμη αυτόματη απόκριση.
- **Διακομιστής DNS και Κρυπτογραφία (`area:dns-privacy`, `#12`–`#19`):** Multi-DoH HMAC sharding με ξένα μεταξύ τους κυκλώματα Tor, **ODoH (RFC 9230)** μέσω Tor, **SPKI pinning + Μετα-Κβαντικό TLS `X25519MLKEM768` (RFC 10024)**, anti-rebinding στη γέφυρα DoH, κλείσιμο SMHNR + επιτήρηση Event Log 4946–4948, Captive Portal με αυστηρό αυτόματο κλείσιμο, end-to-end ECH και Decoy DNS 2ης γενιάς.
- **Snort IDS και NIDS Νέας Γενιάς (`area:snort-ids`, `#20`–`#24`):** Offline σουίτα PCAP για τους 76+ κανόνες, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) με εγγενές JA4 + EVE JSON → XDR**, αμφίδρομη συσχέτιση Snort ↔ XDR ↔ AdGuard και ενημερωτής κοινοτικών ροών μέσω Tor με fail-closed `snort -T`.
- **Πυρήνας, Αντι-Εγκληματολογικά και Διαμερισματοποίηση (`area:kernel-hardening`, `#25`–`#28`):** WFP `default-deny` killswitch, μηχανή **Arti (Rust) + Vanguards + CGO**, ανώνυμος χρόνος NTS/`sdwdate` + παθητικό NCSI + χωρίς `hiberfil.sys`, και πύλη Hyper-V τύπου Whonix + αμνησιακό προφίλ RAM-only.
- **Εφοδιαστική Αλυσίδα και Παρατηρησιμότητα (`area:supply-chain` / `area:observability`, `#29`–`#33`):** Λογαριασμοί `NT SERVICE`, PowerShell `AllSigned` + μανιφέστο HMAC-DPAPI, CycloneDX SBOM + αναπαραγώγιμες κατασκευές + OpenSSF Scorecard ≥ 9.0, συνεχές fuzzing DNS/SOCKS5/XDR, τοπικός Web Dashboard `127.0.0.1` + Prometheus και ισοτιμία Linux `systemd` + eBPF + OpenWrt VLAN.

Δείτε όλες τις λεπτομέρειες στο [docs/ROADMAP-5.0.0.el.md](docs/ROADMAP-5.0.0.el.md), στα [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) και στη σελίδα Wiki [Οδικός Χάρτης, Έρευνα και Έργα](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Για συγχρονισμό του πίνακα GitHub Projects v2 με τα 28 issues μετά την εξουσιοδότηση `gh auth refresh -s project,read:project`, χρησιμοποιήστε το `tools/sync-github-project.ps1`.

---

## ⚠️ Γνωστοί Κίνδυνοι και Λειτουργικοί Περιορισμοί

1. **GoodbyeDPI (`WinDivert`) και anticheats/EDRs:** ορισμένα συστήματα anti-cheat πυρήνα (*Vanguard*, *EAC*, *BattlEye*) ενδέχεται να συγκρούονται με το `WinDivert64.sys`· μπορείτε να σταματήσετε το `GoodbyeDPI` χωρίς να χάσετε το DNS μέσω Tor ούτε το Fortress XDR.
2. **Ψυχρή καθυστέρηση στο Tor:** το πρώτο cache miss μέσω 3 αλμάτων διαρκεί `200–800 ms`· η αισιόδοξη cache 32 MB στη RAM απορροφά τις επαναλήψεις σε **0 ms**.
3. **TLDs υψηλού κινδύνου:** τα `.zip`, `.mov`, `.country` κ.λπ. αποκλείονται εξ ορισμού· προσθέστε στοχευμένες εξαιρέσεις (`@@||example.zip^`) εάν χρειάζεστε κάποιο.
4. **Πανεπιστημιακά δίκτυα, captive portals και VPNs:** ανατρέξτε στο [docs/TROUBLESHOOTING.el.md](docs/TROUBLESHOOTING.el.md) και στον χάρτη πραγματικών ορίων στο [docs/LIMITS.el.md](docs/LIMITS.el.md).

---

## 📁 Δομή του Αποθετηρίου

```text
adguardhome-tor-dns-fortress/
├── config/                     # Πρότυπα AdGuard, Tor, Unbound, Snort (76 κανόνες), PSL και .env.example
├── scripts/                    # Εγκαταστάτης, γέφυρα DoH/Tor, AI DNS Sentinel (5 μονάδες), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Μηχανή Fortress XDR Local v4.5.2 (14 μονάδες Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 δοκιμές)
├── launchers/                  # Αθόρυβοι εκκινητές .vbs χωρίς ανασφαλή αναζήτηση στο PATH
├── extras/snort/               # Wrappers, συγχρονισμένοι κανόνες και φίλτρα event_filter (threshold.append)
├── tests/                      # 140 δοκιμές guard + 11 ΤΝ + 3 admin + fixtures PowerShell
├── tools/                      # Επικυρωτές CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Θωρακισμένα containers Linux (read_only, cap_drop ALL, μόνο loopback)
├── docs/                       # Αρχιτεκτονική, Threat Model STRIDE, Roadmap v5.0, Όρια, Οδηγοί (12 γλώσσες)
├── .github/                    # CI 7 εργασιών, CodeQL v4 (JS + Python), Release SLSA, πρότυπα Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Ανάπτυξη 1-Click επαληθευμένη με SHA-256 και Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Επίσημο Wiki και Τεκμηρίωση (12 Γλώσσες)

Ολόκληρη η εγκυκλοπαιδική τεκμηρίωση ενημερωμένη στην **v3.0.0** φιλοξενείται στο **[Επίσημο Wiki του GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Έγγραφο στο Αποθετήριο | Σελίδα στο Wiki | Περιεχόμενο |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.el.md](docs/INSTALACION-FACIL.el.md) | [Οδηγός Εγκατάστασης 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Βήμα προς βήμα ανάπτυξη για αρχάριους και προχωρημένους |
| [docs/ARCHITECTURE.el.md](docs/ARCHITECTURE.el.md) | [Αρχιτεκτονική και Ροή Δεδομένων](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Τοπολογία 6 επιπέδων, προφίλ DNS, XDR και προστασία από παραποίηση |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local και ΤΝ](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, εγγενές Sysmon, JA4 streaming, DNS Bypass και Memscan |
| [SNORT_WINDOWS_INTEGRATION.el.md](SNORT_WINDOWS_INTEGRATION.el.md) | [Εγγενές Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 κανόνες, Npcap + WinDivert, DPAPI/Tor `ntfy` και διαχειριστής |
| [docs/THREAT-MODEL.el.md](docs/THREAT-MODEL.el.md) | [Επαλήθευση Μηδενικής Εμπιστοσύνης](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Πίνακας STRIDE/LINDDUN, κρίσιμα στοιχεία και καταστροφικές δοκιμές |
| [docs/ROADMAP-5.0.0.el.md](docs/ROADMAP-5.0.0.el.md) | [Οδικός Χάρτης, Έρευνα και Έργα](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC Issues (`#6`–`#33`) και 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.el.md](docs/TROUBLESHOOTING.el.md) | [Runbook και Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Ανάκτηση, πανεπιστήμιο/VPN και εγκληματολογικά διαγνωστικά |
| [docs/LIMITS.el.md](docs/LIMITS.el.md) | [Benchmarks και Απόδοση](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Τι προστατεύει, τι μένει εκτός πεδίου και πραγματικές μετρικές |
| [docs/ANALYZER.el.md](docs/ANALYZER.el.md) | [AI Sentinel και Κίνηση Δολώματος](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | Αναλυτής 1 λεπτού, εντροπία DGA, baseline και decoy |
| [docs/WINDOWS_PORT_53_FIX.el.md](docs/WINDOWS_PORT_53_FIX.el.md) | [Επίλυση Θύρας 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Αναστρέψιμη εξουδετέρωση του `SharedAccess` / ICS |

---

## 🆘 Εάν Κάτι Αποτύχει

1. **Χωρίς Διαδίκτυο μετά από αλλαγή:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Έλεγχος κατάστασης και αυτόματων επιδιορθώσεων:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Έλεγχος υγείας τοπικού XDR:** ερώτημα `GET http://127.0.0.1:18443/v1/health` με το Bearer token από το `C:\FortressXDR\config\api.token`.
4. **Πλήρης επαναφορά:** `scripts\uninstall_fortress.ps1` (διατηρεί τα δεδομένα εκτός εάν δοθεί `-RemoveData`) και `revert_snort.ps1` για το Snort.

---

## 💚 Υποστήριξη του Έργου και Άδεια

Έργο 100 % ανοικτού κώδικα υπό [Άδεια MIT](LICENSE). Εάν σας είναι χρήσιμο, μπορείτε να το υποστηρίξετε απευθείας στο **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Δημιουργός:** [@jpscalero](https://github.com/jpscalero)
- **Πολιτικές:** [CHANGELOG.el.md](CHANGELOG.el.md) · [AUDITORIA.el.md](AUDITORIA.el.md) · [SECURITY.el.md](SECURITY.el.md) · [CONTRIBUTING.el.md](CONTRIBUTING.el.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
