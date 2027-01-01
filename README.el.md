# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Τρέχουσα έκδοση: 3.0.0** — Ταξινομημένη **από τα πιο βασικά (3 κλικ, χωρίς γνώσεις πληροφορικής) έως τα πιο εξειδικευμένα** (Αρχιτεκτονική 6 επιπέδων, Snort IDS 76 κανόνες, Fortress XDR Local v4.5.2 με 4 ONNX + LLM 8B και Οδικός Χάρτης 5 Έργων / 28 RFC Issues). **174 αυτοματοποιημένες δοκιμές** και **29/29 ζωντανοί έλεγχοι**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.el.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.el.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.el.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Επίπεδο 1 — Βασικό: Ξεκινήστε σε 3 Κλικ (Χωρίς Γνώσεις Πληροφορικής)

### Τι κάνει αυτό το έργο με απλά λόγια;
1. **Αφαιρεί διαφημίσεις, ιχνηλάτες και κακόβουλες ιστοσελίδες** σε ολόκληρο τον υπολογιστή σας (περιηγητές και προγράμματα).
2. **Κρύβει από τον πάροχο Διαδικτύου σας ποιες ιστοσελίδες επισκέπτεστε**, στέλνοντας τα αιτήματα DNS κρυπτογραφημένα μέσω Tor χωρίς να επιβραδύνει τα βίντεο, τα παιχνίδια ή τις λήψεις σας.
3. **Παρακολουθεί και επιδιορθώνει μόνο του τη λειτουργία του**, ενώ μπορείτε να το ελέγξετε ή να το απεγκαταστήσετε ανά πάσα στιγμή με ένα διπλό κλικ.

### Υπερ-απλή εγκατάσταση (3 βήματα με το ποντίκι, μηδέν εντολές)

1. **Κατεβάστε το πακέτο:** μεταβείτε στα **[Releases (Τελευταία έκδοση v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** και κάντε κλικ στο `fortress-v3.0.0.zip` (ή πατήστε το πράσινο κουμπί **`Code` → `Download ZIP`** παραπάνω).
2. **Αποσυμπιέστε τον φάκελο:** κάντε δεξί κλικ στο αρχείο ZIP → **`Εξαγωγή όλων...`** → πατήστε **`Εξαγωγή`**.
3. **Κάντε διπλό κλικ στο [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** όταν τα Windows ρωτήσουν αν επιτρέπετε να γίνουν αλλαγές, πατήστε **`Ναι`** και περιμένετε λίγα λεπτά.

> [!TIP]
> **Δεν έχετε χρησιμοποιήσει ποτέ GitHub ή PowerShell;** Διαβάστε τον **[Οδηγό Εύκολης Εγκατάστασης βήμα προς βήμα](docs/INSTALACION-FACIL.el.md)** ή ανοίξτε το [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). Ο εγκαταστάτης κατεβάζει τα πάντα από επίσημες σελίδες επαληθεύοντας ψηφιακή υπογραφή και SHA-256, δημιουργεί τον πίνακά σας στη διεύθυνση `http://127.0.0.1:3000` και αποθηκεύει με ασφάλεια τον κωδικό πρόσβασής σας στο `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Τα Snort και Fortress XDR είναι προαιρετικά** (αν πείτε όχι, όλα λειτουργούν κανονικά).

### Τα 5 κουμπιά σας με 1 κλικ (χωρίς κονσόλα)

| Αρχείο | Τι κάνει με ένα διπλό κλικ |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Εγκαθιστά και ρυθμίζει τα πάντα αυτόματα από την αρχή |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Ελέγχει ότι το φρούριο είναι 100 % ενεργό (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Αναιρεί όλες τις αλλαγές και αφήνει τα Windows ακριβώς όπως ήταν |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Επαληθεύει τον ανιχνευτή εισβολών Snort IDS (μόνο αν τον ενεργοποιήσατε) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Ανοίγει ένα απλό μενού 12 επιλογών για τη διαχείριση του Snort |

### Συμβατότητα Windows και Δικτύου (αυτόματη)

Λειτουργεί σε **Windows 10 και Windows 11 (64-bit)** μέσω **Wi-Fi ή καλωδίου Ethernet**. Ο εγκαταστάτης εντοπίζει αυτόματα την έκδοση των Windows σας και εφαρμόζει μόνο όσα είναι συμβατά:

| Έκδοση | Εφαρμοσμένο προφίλ | Τι ενεργοποιεί αυτόματα |
| :--- | :--- | :--- |
| **Home** | Βασικό | Πλήρης πυρήνας DNS + Tor + Unbound + firewall + failsafe + watchdog + αναλυτής |
| **Pro** | Προχωρημένο | Όλα τα του Home + καταγραφή firewall/DNS, έλεγχος Defender (ASR/NP/CFA), App Control, BitLocker και Hyper-V/Sandbox |
| **Education** | Εκπαίδευση | Όλα τα του Pro + AppLocker, Credential Guard και Application Guard (ανάγνωση) |
| **Enterprise** | Επιχειρήσεις | Όλα τα του Education + ενοποιημένη αναφορά `edition-hardening.report.json` |

Λεπτομέρειες στα [docs/EDICIONES-WINDOWS.el.md](docs/EDICIONES-WINDOWS.el.md) και [docs/DNS-ALL-INTERFACES-2026-11-28.el.md](docs/DNS-ALL-INTERFACES-2026-11-28.el.md).

### 🆘 Κι αν κάτι αποτύχει ή μείνω χωρίς Διαδίκτυο;
1. **Γρήγορο διαγνωστικό:** εκτελέστε `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Επιστροφή σε 10 δευτερόλεπτα:** κάντε διπλό κλικ στο [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (και `revert_snort.ps1` αν ενεργοποιήσατε το Snort).
3. **Πανεπιστημιακά δίκτυα, ξενοδοχεία ή VPN:** ανατρέξτε στα [docs/TROUBLESHOOTING.el.md](docs/TROUBLESHOOTING.el.md) και [docs/LIMITS.el.md](docs/LIMITS.el.md).

---

## 🟡 Επίπεδο 2 — Μεσαίο: Προφίλ DNS, Ιδιωτικότητα και Έλεγχος

### Προχωρημένη ανάπτυξη μέσω PowerShell (Διαχειριστής)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Φρούριο DNS (προφίλ: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Προαιρετικά) Ιδιόκτητος αναδρομικός επιλυτής Unbound (προφίλ privacy, μηδέν τρίτοι)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Προαιρετικά) Παθητικό Snort IDS (76 κανόνες + ειδοποιήσεις DPAPI μέσω Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Προαιρετικά) Fortress XDR Local (4 ONNX + LLM 8B κατ' απαίτηση + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Για **Linux και θωρακισμένο Docker** (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): συμβουλευτείτε το [docs/LINUX.el.md](docs/LINUX.el.md).

### Ιδιωτικότητα του Sentinel: `AI_MODE`

| Λειτουργία | Τι εξέρχεται από τον υπολογιστή | Κύρια μηχανή | Συνιστώμενη χρήση |
| :--- | :--- | :--- | :--- |
| `off` | **Τίποτα** | 18 τοπικά ευρετικά σήματα | Μέγιστη απλότητα χωρίς XDR |
| `local` | **Τίποτα** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Μέγιστη προστασία + μηδέν cloud** |
| `aggregate` *(προεπιλογή)* | Μόνο αλατισμένο hash HMAC + μετρικές | Ευρετικές + τοπική γέφυρα XDR αν είναι ενεργή | Ισορροπημένη καθημερινή χρήση |
| `full` | Πλήρες domain (μέσω Tor `AI_USE_TOR=1`) | Βαθιά ανάλυση κατά την αποσφαλμάτωση | Μόνο ελεγχόμενες δοκιμές |

### Ζωντανός έλεγχος και 174 αυτοματοποιημένες δοκιμές

```powershell
# Ολοκληρωμένο ζωντανό διαγνωστικό (29 έλεγχοι, αυτόματη ανύψωση UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Αναλυτής σε πραγματικό χρόνο (μία χειροκίνητη εκτέλεση· τρέχει κάθε λεπτό)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Αυτοματοποιημένες σουίτες δοκιμών του αποθετηρίου (174 δοκιμές)
npm test                   # 140 δοκιμές πυρήνα, γέφυρας DoH, watchdog και παλινδρομήσεων
npm run test:ai            # 11 δοκιμές ΤΝ DNS (18 features, baseline, feedback, guard)
npm run test:admin         # 3 υπερυψωμένες δοκιμές ACL και health στα Windows
npm run test:xdr           # 20 δοκιμές pytest του Fortress XDR v4.5.2
npm run lint:ps            # 71 σενάρια .ps1 με έγκυρη σύνταξη και BOM UTF-8
npm run validate:config    # Αναλλοίωτες ιδιότητες YAML + ιδιωτικότητα + αντι-διαρροή
```

Ανεξάρτητες αρνητικές δοκιμές (*Zero-Trust* έναντι `8.8.8.8`/`853`, `dnssec-failed.org`, πραγματική έξοδος Tor, `alert.ids` και SHA-256) στο [docs/VERIFICACION-CERO-CONFIANZA.el.md](docs/VERIFICACION-CERO-CONFIANZA.el.md).

---

## 🟠 Επίπεδο 3 — Προχωρημένο: Αρχιτεκτονική 6 Επιπέδων και Snort IDS (76 Κανόνες)

> 📖 Τυπικός σχεδιασμός, προφίλ DNS και αναλλοίωτες ιδιότητες fail-closed στο [docs/ARCHITECTURE.el.md](docs/ARCHITECTURE.el.md) και στο [Επίσημο Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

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
        Resolvers["🔒 Κύριο Quad9 + Εφεδρικό Cloudflare (DoH)<br/>+ Διακομιστές Ρίζας DNSSEC (προφίλ privacy)"]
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

### Επαληθευμένοι Τεχνικοί Πυλώνες

| Επίπεδο | Στοιχεία | Επαληθευμένες εγγυήσεις |
| :--- | :--- | :--- |
| **🧅 Θωρακισμένο Επίπεδο DNS** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 προφίλ (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), εναλλαγή `IsolateSOCKSAuth`, `CookieAuthentication 1`, αποκλεισμός WFP για DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` και IP DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 τοπικά σήματα (DGA, phishing/ομόγλυφα, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC με salt, allowlist σεβαστή στο triage, αυστηρή απόκρυψη εκτός `AI_MODE=full` και ατομική καραντίνα με επαναφορά. |
| **🔎 Περιμετρικό Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 τοπικοί κανόνες ASCII** επικυρωμένοι με `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, διαρροές `.onion`, C2 Cobalt Strike/Sliver/IRC, πλευρική μετακίνηση WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` κατά του θορύβου, ACL ανά πεδίο και ειδοποιήσεις `ntfy` DPAPI μέσω Tor fail-closed. |
| **🐕 Αυτοεπιδιόρθωση και ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Κλιμακωτός Watchdog v3.1, fail-closed failsafe εξ ορισμού, αναλυτής κάθε 60 s, καθαρή διαιτησία θύρας 53 (`IcsDnsEnabled=0`), αυτόματη εκκαθάριση υπολειμματικών ACE (`S-1-5-21-...`), κλείσιμο LLMNR/NetBIOS/WPAD/SMBv1 και μανιφέστο SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Δύο συμβατές εκδόσεις για το Snort IDS:** Ο πυρήνας DNS + XDR δημοσιεύεται εδώ με **76 ενσωματωμένους κανόνες**· το **Snort IDS** διαθέτει επίσης δικό του αποθετήριο ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) για αυτόνομες εγκαταστάσεις χωρίς AdGuard/Tor. Πλήρης οδηγός στο [SNORT_WINDOWS_INTEGRATION.el.md](SNORT_WINDOWS_INTEGRATION.el.md).

### ⚠️ Γνωστοί Κίνδυνοι και Λειτουργικοί Περιορισμοί

1. **GoodbyeDPI (`WinDivert`) και anticheats/EDRs:** ορισμένα συστήματα anti-cheat πυρήνα (*Vanguard*, *EAC*, *BattlEye*) ενδέχεται να συγκρούονται με το `WinDivert64.sys`· μπορείτε να σταματήσετε το `GoodbyeDPI` χωρίς να χάσετε το DNS μέσω Tor ούτε το Fortress XDR.
2. **Ψυχρή καθυστέρηση στο Tor:** το πρώτο cache miss μέσω 3 αλμάτων διαρκεί `200–800 ms`· η αισιόδοξη cache 32 MB στη RAM απορροφά τις επαναλήψεις σε **0 ms**.
3. **TLDs υψηλού κινδύνου:** τα `.zip`, `.mov`, `.country` κ.λπ. αποκλείονται εξ ορισμού· προσθέστε στοχευμένες εξαιρέσεις (`@@||example.zip^`) στο AdGuard εάν χρειάζεστε κάποιο.

---

## 🔴 Επίπεδο 4 — Βαθύ: Fortress XDR Local v4.5.2, Μοντέλο STRIDE και 5 Έργα (`v3.1 → v5.0`)

### 🧬 Fortress XDR Local (v4.5.2 — 100 % Offline)

Ο κατάλογος [`fortress-xdr/`](fortress-xdr/README.txt) περιλαμβάνει τον πλήρη πηγαίο κώδικα της τοπικής μηχανής XDR χωρίς εξαρτήσεις από το cloud (τα μοντέλα `.onnx`/`.gguf` και οι βάσεις SQLite εκπαιδεύονται ή κατεβαίνουν τοπικά στο `C:\FortressXDR\` και δεν ανεβαίνουν ποτέ στο αποθετήριο):

- **Μηχανές και εγγενείς αισθητήρες:** Loopback API `127.0.0.1:18443` (Bearer 256-bit), **4 μηχανές ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) με επαλήθευση SHA-256 fail-closed (`xdr_integrity.py`), **400 κανόνες Sigma**, **YARA lazy** (TTL 120 s), εγγενής αναγνώστης **Sysmon `wevtapi.dll`** (μηδέν υποδιεργασίες PowerShell), **JA4 σε streaming** (`tshark`), ανιχνευτής **DNS Bypass** (Sysmon 3 έναντι 22 + cache `Dnscache`), **Memscan RWX HVCI** και **Χρονικό Γράφημα** anti-FP.
- **LLM 8B κατ' απαίτηση και επαληθευμένο Red Team:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` με συναίνεση **Συνηγόρου του Διαβόλου**, καθαρισμό ορφανών διεργασιών και **0 MiB VRAM σε αδράνεια** (~15–85 MB RAM). Πραγματικές μετρικές Red Team: **`0/520` FP**, `98,64 %` DGA (`100 %` λεξικού), `100 %` tunneling/phishing/bypass και `20/20` Kill Chains. Λειτουργεί σε **`DRY_RUN=1`** εξ ορισμού.

### 🗺️ 5 Εξειδικευμένα Έργα και 28 RFC Issues (`#6`–`#33`)

Ο οδικός χάρτης βαθιάς έρευνας (`v3.1 → v5.0`) χωρίζεται σε **5 θεματικά Έργα**, **5 Milestones** και **28 τεχνικά RFC Issues**:

| Έργο | Εστίαση βαθιάς έρευνας | Issues RFC |
| :--- | :--- | :---: |
| **1. Τοπική ΤΝ και Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 προσαρμογείς QLoRA GGUF, adversarial training + Conformal Prediction, Active Learning + διανυσματικό RAG, ETW-TI/Sleep Mask και αναστρέψιμη αυτόματη απόκριση | `#6`–`#11`, `#23`, `#32` |
| **2. Διακομιστής DNS, Ιδιωτικότητα και Κρυπτογραφία** | Multi-DoH HMAC sharding, **ODoH (RFC 9230)** μέσω Tor, pinning **SPKI + Μετα-Κβαντικό `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Captive Portal, ECH και Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 και NIDS Next-Gen** | Offline σουίτα PCAP στο CI, αμφίδρομο pipeline Snort↔XDR↔AdGuard, ενημερωτής ET Open μέσω Tor, **Snort 3 Win64 Npcap** και **Suricata 7/8 + εγγενές JA4 + EVE JSON** | `#20`–`#24` |
| **4. Πυρήνας WFP, Arti Rust, Αντι-Εγκληματολογικά και Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, ανώνυμος χρόνος NTS/`sdwdate` + παθητικό NCSI + χωρίς `hiberfil.sys` και πύλη Hyper-V Whonix + αμνησιακή λειτουργία RAM-only | `#25`–`#28` |
| **5. Εφοδιαστική Αλυσίδα, AllSigned, Linux/OpenWrt και Ποιότητα** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + μανιφέστο HMAC-DPAPI, CycloneDX SBOM + αναπαραγώγιμο ZIP + OpenSSF Scorecard ≥ 9.0, fuzzing, Dashboard `127.0.0.1` + Prometheus και Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Για να δημιουργήσετε και να συνδέσετε αυτόματα τα **5 Έργα** στην καρτέλα **Projects** του GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Πλήρεις λεπτομέρειες στα [docs/ROADMAP-5.0.0.el.md](docs/ROADMAP-5.0.0.el.md), [docs/THREAT-MODEL.el.md](docs/THREAT-MODEL.el.md) και [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Δομή του Αποθετηρίου

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Επίπεδο 1: 1 κλικ
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Πρότυπα AdGuard, Tor, Unbound, Snort (76 κανόνες), PSL και .env.example
├── scripts/                    # Εγκαταστάτης, γέφυρα DoH/Tor, AI DNS Sentinel (5 μονάδες), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Μηχανή XDR Local v4.5.2 (14 μονάδες Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 δοκιμές)
├── launchers/                  # Αθόρυβοι εκκινητές .vbs χωρίς ανασφαλή αναζήτηση στο PATH
├── extras/snort/               # Wrappers, συγχρονισμένοι κανόνες και φίλτρα event_filter (threshold.append)
├── tests/                      # 140 δοκιμές guard + 11 ΤΝ + 3 admin + fixtures PowerShell
├── tools/                      # Επικυρωτές CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Θωρακισμένα containers Linux (read_only, cap_drop ALL, μόνο loopback)
├── docs/                       # Εύκολη εγκατάσταση, Αρχιτεκτονική, Threat Model STRIDE, Roadmap v5.0, Όρια (12 γλώσσες)
├── .github/                    # CI 7 εργασιών, CodeQL v4 (JS + Python), Release SLSA, πρότυπα Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Επίσημο Wiki και Πλήρης Τεκμηρίωση (12 Γλώσσες, Προοδευτική Σειρά)

| Επίπεδο | Έγγραφο στο Αποθετήριο | Σελίδα στο Wiki | Περιεχόμενο |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.el.md](docs/INSTALACION-FACIL.el.md) | [Οδηγός Εγκατάστασης 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Υπερ-απλή εγκατάσταση βήμα προς βήμα για αρχάριους |
| 🟢 1 | [docs/EDICIONES-WINDOWS.el.md](docs/EDICIONES-WINDOWS.el.md) | [Επίλυση Θύρας 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Συμβατότητα Windows Home/Pro/Ent και διαιτησία θύρας 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.el.md](docs/TROUBLESHOOTING.el.md) | [Runbook και Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Ανάκτηση, πανεπιστήμιο/VPN, captive portals και καθημερινή υποστήριξη |
| 🟡 2 | [docs/ANALYZER.el.md](docs/ANALYZER.el.md) | [Θωράκιση Περιηγητών και OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | Αναλυτής 1 λεπτού, ECH, απενεργοποιημένο DoH και πρωτόκολλα LAN |
| 🟠 3 | [docs/ARCHITECTURE.el.md](docs/ARCHITECTURE.el.md) | [Αρχιτεκτονική και Ροή Δεδομένων](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Τοπολογία 6 επιπέδων, προφίλ DNS, XDR και προστασία από παραποίηση |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.el.md](SNORT_WINDOWS_INTEGRATION.el.md) | [Εγγενές Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 κανόνες, Npcap + WinDivert, DPAPI/Tor `ntfy` και διαχειριστής |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.el.md](docs/VERIFICACION-CERO-CONFIANZA.el.md) | [AI Sentinel και Κίνηση Δολώματος](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 σήματα ΤΝ DNS, Decoy CSPRNG και καταστροφικές δοκιμές |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local και ΤΝ](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass και Memscan |
| 🔴 4 | [docs/THREAT-MODEL.el.md](docs/THREAT-MODEL.el.md) | [Επαλήθευση Μηδενικής Εμπιστοσύνης](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Πίνακας STRIDE/LINDDUN, κρίσιμα στοιχεία και πραγματικά όρια |
| 🔴 4 | [docs/ROADMAP-5.0.0.el.md](docs/ROADMAP-5.0.0.el.md) | [Οδικός Χάρτης, Έρευνα και Έργα](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 θεματικά Έργα, 28 RFC Issues (`#6`–`#33`) και 5 Milestones |
| 🔴 4 | [docs/LIMITS.el.md](docs/LIMITS.el.md) | [Benchmarks και Απόδοση](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Διαφανή όρια, 0 ms cache και 0 MiB VRAM σε αδράνεια |

---

## 💚 Υποστήριξη του Έργου και Άδεια

Έργο 100 % ανοικτού κώδικα υπό [Άδεια MIT](LICENSE). Εάν σας είναι χρήσιμο, μπορείτε να το υποστηρίξετε απευθείας στο **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Δημιουργός:** [@jpscalero](https://github.com/jpscalero)
- **Πολιτικές:** [CHANGELOG.el.md](CHANGELOG.el.md) · [AUDITORIA.el.md](AUDITORIA.el.md) · [SECURITY.el.md](SECURITY.el.md) · [CONTRIBUTING.el.md](CONTRIBUTING.el.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
