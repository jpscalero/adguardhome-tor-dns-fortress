# 🗺️ Κύριος Οδικός Χάρτης και Βαθιά Έρευνα: Φρούριο DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Κατευθυντήρια αρχή:** καμία έκδοση δεν προχωρά για αισθητικούς λόγους ή κενές υποσχέσεις. Κάθε ορόσημο παραδίδεται μόνο όταν τα κριτήρια εξόδου του διαθέτουν αυτοματοποιημένη επαλήθευση στο CI, δοκιμές παλινδρόμησης και πραγματική ζωντανή επικύρωση (`scripts/test_fortress.ps1`), χωρίς ψευδείς εγγυήσεις εκτός του [docs/LIMITS.el.md](LIMITS.el.md).

## Τρέχουσα Παραδοθείσα Κατάσταση (`v3.0.0` πάνω στην εξέλιξη `2.2.10 → 2.3.0 → 3.0.0`)

Πάνω στη θωρακισμένη βάση που κληρονομήθηκε από τις `2.2.10` και `2.3.0`, η έκδοση **`v3.0.0`** ενοποιεί μια ενιαία αρχιτεκτονική 6 επιπέδων ήδη επιχειρησιακή και επαληθευμένη στην παραγωγή:

- **Πυρήνας DNS, Tor, Unbound και Αντι-Διαρροή:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 ώρα RAM, πραγματικό PSL), γέφυρα `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, αντιδραστική εναλλαγή), **αναδρομικός Unbound** (`privacy`, anti-rebinding), failsafe *fail-closed* εξ ορισμού, κλιμακωτός Watchdog v3.1, `ControlPort` με `CookieAuthentication 1`, DPAPI στο `.env` και αυτόματη εκκαθάριση υπολειμματικών ACE (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR Local v4.5.2:** 18 τοπικά σήματα DNS (`ai_dns_features.js`, baseline, allowlist), loopback API `127.0.0.1:18443` με 256-bit Bearer, **4 μοντέλα ONNX**, **400 κανόνες Sigma**, **YARA lazy**, **εγγενές Sysmon `wevtapi.dll`**, **JA4 σε streaming (`tshark`)**, **DNS Bypass (Sysmon 3 έναντι 22 + cache `Dnscache`)**, **Memscan RWX HVCI**, **Χρονικό Γράφημα anti-FP** και **LLM 8B κατ' απαίτηση** (`Foundation-Sec-8B` + **Συνήγορος του Διαβόλου**, καθαρισμός ορφανών διεργασιών και **0 MiB VRAM σε αδράνεια**).
- **Snort 2.9.20 Win64 IDS επεκταμένο σε 76 κανόνες:** παθητική ανίχνευση Npcap σε συνύπαρξη με WinDivert που καλύπτει διαρροές DNS/DoT/DoQ/DoH, DNS tunneling, διαρροή `.onion`, σύγχρονο C2 (Cobalt Strike/Sliver/IRC), πλευρική μετακίνηση (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), ειδοποιήσεις `ntfy` DPAPI μέσω Tor fail-closed και άμεση τροφοδότηση προς το XDR.
- **Ποιότητα και Εφοδιαστική Αλυσίδα:** **174 αυτοματοποιημένες δοκιμές** (`140` guard + `11` ΤΝ + `3` admin + `20` XDR pytest), CI 7/7 σε Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` σε πλήρες ιστορικό, τεκμηρίωση σε 12 γλώσσες και SLSA Provenance στα Releases.

---

## Εξελικτική Αρχιτεκτονική (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Τρέχουσα<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Πίνακας"]
    V31 --> V35["v3.5.0<br/>Multi-DoH Sharding<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP Killswitch + Snort 3<br/>Suricata JA4 + Αντι-Εγκληματολογικά"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + Τοπικό SOC"]
```

---

## Χάρτης Milestones και 28 RFC Issues στο GitHub

Όλοι οι άξονες βαθιάς έρευνας έχουν καταχωριστεί ως **28 RFC Issues (`#6`–`#33`)** ομαδοποιημένα σε **5 Milestones** και συγχρονίσιμα με το GitHub Projects v2 μέσω του `tools/sync-github-project.ps1`:

| Milestone | Κύρια εστίαση | Περιλαμβανόμενα RFC Issues |
| :--- | :--- | :--- |
| **`v3.1.0`** | ΤΝ/XDR Νέας Γενιάς, Pipeline Snort↔XDR, SMHNR και Παρατηρησιμότητα Loopback | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Κατανεμημένη Ανωνυμία DNS, ODoH RFC 9230, Μετα-Κβαντική Κρυπτογραφία και ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | WFP Killswitch στον Πυρήνα, Snort 3 / Suricata 7–8 JA4 και Αντι-Εγκληματολογικά | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Ελάχιστα Προνόμια (`AllSigned` / `NT SERVICE`), Εφοδιαστική Αλυσίδα SLSA/SBOM και Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Αμνησιακή Λειτουργία, ETW-TI και Αυτόματη Απόκριση | `#10`–`#11`, `#26`, `#28` |

---

## 1. Άξονας ΤΝ, Μηχανική Μάθηση και Fortress XDR Local (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) στο Χρονικό Γράφημα:** βαθμολόγηση ετερογενών υπογραφημάτων `Process -> Domain -> IP -> ASN -> JA4 -> Registry` σε CPU (< 8 ms, < 15 MB) για εντοπισμό αργών εκστρατειών και συντονισμένων DGA πριν από την οπλοποίησή τους.
- [ ] **(`#7` · v3.1.0) Μεταγλώττιση και υπογραφή 4 πραγματικών προσαρμογέων QLoRA GGUF:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` και `lora-devil-advocate` ενεργοποιήσιμων εν θερμώ μέσω `POST /lora-adapters` με 0 MiB VRAM σε αδράνεια και ντετερμινισμό JSON >= 99 %.
- [ ] **(`#8` · v3.1.0) Adversarial Training και Βαθμονόμηση Conformal:** θωράκιση των 4 ONNX έναντι adversarial DGA λεξικού/Markov και κλιμάκωση στο LLM αποκλειστικά στη βαθμονομημένη ζώνη αβεβαιότητας (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Active Learning Κλειστού Βρόχου + Υβριδικό RAG (BM25 + ONNX Embeddings):** αξιοποίηση του ανθρώπινου triage (`ai-fortress-triage.ps1`) με HMAC salt και τοπική σημασιολογική αναζήτηση στο `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) Συσχέτιση ETW-TI / AMSI και Ανίχνευση Υπεκφεύγουσας Έγχυσης:** ανίχνευση μνήμης `MEM_PRIVATE` RX χωρίς υποστήριξη δίσκου (*Sleep Mask*), επαλήθευση ανάγνωσης του `ntdll.dll` και συμβάντα Sysmon ID 7 χωρίς διατάραξη του HVCI.
- [ ] **(`#11` · v5.0.0) Μηχανή Διαβαθμισμένης Αναστρέψιμης Αυτόματης Απόκρισης (`XDR_RESPONSE_LEVEL=0..3`):** προσωρινή καραντίνα DNS στο AdGuard, αποκλεισμός IP μέσω WFP και αναστρέψιμη αναστολή με απαραβίαστη allowlist κρίσιμων διεργασιών και κουμπί `xdr-unblock-all`.

---

## 2. Άξονας Ασφάλειας και Ιδιωτικότητας Διακομιστή DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) Κλείσιμο SMHNR, DNS Devolution και Επιτήρηση Event Log 4946–4948:** ορισμός `DisableSmartNameResolution=1`, `UseDomainNameDevolution=0` (αναστρέψιμο με `-Undo`) και επιδιόρθωση παραποιήσεων των `hosts`, Proxy/PAC ή Firewall σε < 5 s.
- [ ] **(`#17` · v3.1.0) Προσωρινή Λειτουργία για Captive Portals (`captive-portal.ps1`):** ελεγχόμενο άνοιγμα προς την πύλη DHCP με υποχρεωτικό αυστηρό χρονοδιακόπτη αυτόματου κλεισίματος και εκκαθάριση caches/sockets.
- [ ] **(`#12` · v3.5.0) Ντετερμινιστικό Multi-Resolver Sharding (HMAC + Ξένα Κυκλώματα Tor):** κατανομή domains `eTLD+1` μεταξύ Quad9, Mullvad, DNS.SB, Wikimedia και LibreDNS σε ανεξάρτητα κυκλώματα Tor για εξάλειψη του μοναδικού σημείου παρατήρησης.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) και Αξιολόγηση ODoQ μέσω Tor:** κρυπτογράφηση HPKE που διαχωρίζει Relay και Target + προσαρμοστικό padding κατά του *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) SPKI Pinning + Μετα-Κβαντική Διαπραγμάτευση TLS (`X25519MLKEM768` / RFC 10024):** fail-closed απόρριψη μη καρφιτσωμένων πιστοποιητικών CA και υβριδική ανταλλαγή ML-KEM-768 κατά του *"harvest now, decrypt later"*.
- [ ] **(`#15` · v3.5.0) Anti-Rebinding DNS και Εξομαλυμένη Cache στο `doh-tor-bridge.js`:** αποκλεισμός δυαδικών απαντήσεων με ιδιωτικές IP για δημόσια domains στο προφίλ `tor` και εξομάλυνση της περιοδικότητας TTL.
- [ ] **(`#18` · v3.5.0) End-to-End Encrypted Client Hello (ECH) και Δυναμική Λίστα DoH/DoQ:** πλήρης διέλευση εγγραφών `HTTPS/SVCB` και επαληθευμένη ενημέρωση αποκλεισμένων IP DoH IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) Decoy DNS 2ης Γενιάς:** συσχετισμένες συνεδρίες ιστού + CDN, κιρκάδιο προφίλ ημέρας/νύχτας και μοναδικό seed CSPRNG ανά host.

---

## 3. Άξονας Snort IDS και NIDS Νέας Γενιάς (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Επέκταση Κανόνων + Offline Σουίτα PCAP στο CI:** προφίλ (`strict`/`balanced`/`soc-hunt`), ανίχνευση ARP/DHCP spoofing και 100 % αυτοματοποιημένη επαλήθευση ενεργοποίησης με δοκιμαστικά PCAP χωρίς επαφή με το δίκτυο.
- [ ] **(`#23` · v3.1.0) Αμφίδρομο Pipeline Snort ↔ Fortress XDR ↔ AdGuard:** απόδοση κάθε ειδοποίησης `alert.ids` στο αντίστοιχο `PID` + διεργασία + ιστορικό DNS μέσω Sysmon ID 3 και επισύναψη της ετυμηγορίας XDR στις ειδοποιήσεις `ntfy`.
- [ ] **(`#24` · v3.1.0) Ενημερωτής Κοινοτικών Κανόνων (ET Open / Community) μέσω Tor:** επαληθευμένη λήψη μέσω SOCKS5, υποχρεωτική επικύρωση `snort.exe -T` σε προσωρινό αντίγραφο και αυτόματο rollback σε ανωμαλίες.
- [ ] **(`#21` · v4.0.0) Μετάβαση/Συνύπαρξη με Snort 3 (Win64 Npcap):** πολυνηματική μηχανή, σύγχρονοι επιθεωρητές DNS/TLS, scripting Lua και άμεση έξοδος `alert_json` προς το XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) με Εγγενές JA4 και EVE JSON → XDR:** σύλληψη `AF_PACKET`, `ja4-fingerprints: yes`, κανόνες TLS χωρίς SNI και συνδετήρας `xdr_suricata_eve.py`.

---

## 4. Άξονας Πυρήνα, Αντι-Εγκληματολογικών και Μέγιστης Διαμερισματοποίησης (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Εγγενές Killswitch στον Πυρήνα Windows Filtering Platform (WFP `default-deny`):** αναστρέψιμο sublayer που επιτρέπει αποκλειστικά loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` και υπογεγραμμένη allowlist διεργασιών.
- [ ] **(`#27` · v4.0.0) Ανώνυμος Χρόνος (NTS / `sdwdate` μέσω Tor), Παθητικό NCSI και Αντι-Εγκληματολογικά:** κατάργηση μη κρυπτογραφημένου NTP (`time.windows.com`) και ανιχνεύσεων NCSI, απενεργοποίηση `hiberfil.sys`, ενεργοποίηση `ClearPageFileAtShutdown` και έλεγχος τυχαιοποίησης MAC Wi-Fi.
- [ ] **(`#26` · v5.0.0) Μηχανή Tor σε Rust (`Arti` 2.x) + Εγγενές `Vanguards` + Κρυπτογράφηση CGO:** memory-safe backend `-TorEngine arti` με εγγενή προστασία έναντι ανακάλυψης Entry Guards.
- [ ] **(`#28` · v5.0.0) Διαμερισματοποιημένη Πύλη Hyper-V τύπου Whonix + Αμνησιακό Προφίλ RAM-Only:** απομονωμένη micro-VM πύλη χωρίς άμεση φυσική διαδρομή από τα Windows και κρυπτογραφημένος τόμος RAM με μηδέν εγγραφές σε SSD/NVMe.

---

## 5. Άξονας Εφοδιαστικής Αλυσίδας, Ελάχιστων Προνομίων και Παρατηρησιμότητας (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Τοπικός Web Dashboard Zero-Telemetry (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** ενιαία οπτική κονσόλα με έλεγχο ταυτότητας Bearer (καθυστερήσεις DNS/Tor, ONNX/LLM/VRAM, γράφημα Kill-Chain και ειδοποιήσεις Snort) με 0 εξωτερικές συνδέσεις.
- [ ] **(`#29` · v4.5.0) Εικονικοί Λογαριασμοί `NT SERVICE`, Σενάρια `AllSigned` (TPM/DPAPI) και Μανιφέστο HMAC-SHA256:** κατάργηση του `-ExecutionPolicy Bypass` από προγραμματισμένες εργασίες και θωράκιση του μανιφέστου έναντι κακόβουλης αναδημιουργίας.
- [ ] **(`#30` · v4.5.0) Επαλήθευση GPG Tor + Node SHASUMS + CycloneDX SBOM + Αναπαραγώγιμες Κατασκευές + OpenSSF Scorecard ≥ 9.0:** ντετερμινιστική συσκευασία bit-προς-bit με πιστοποίηση SLSA και επισυναπτόμενο SBOM σε κάθε Release.
- [ ] **(`#31` · v4.5.0) Συνεχές Fuzzing (DNS / SOCKS5 / XDR API) και End-to-End CI σε Windows Sandbox (`.wsb`):** 10.000+ κακοσχηματισμένα πακέτα και καθαρός κύκλος εγκατάσταση → επαλήθευση → απεγκατάσταση.
- [ ] **(`#33` · v4.5.0) Εγγενής Ισοτιμία Linux (`systemd` Hardened + eBPF/LSM) και Πύλη OpenWrt/VLAN:** διαφανής σύλληψη `DNAT :53` ανά VLAN (Κύριο, Επισκέπτες, IoT/Smart TV) και απομόνωση ανά `cgroup`/`UID`.

---

## Απορριφθείσες ή Οριοθετημένες Αποφάσεις εκ Σχεδιασμού

- **Τυφλός καθολικός αποκλεισμός QUIC `443/UDP`:** διακόπτει το HTTP/3 και νόμιμες βιντεοκλήσεις· αποκλείεται μόνο η `443/UDP` προς γνωστές δημόσιες IP DoH και η `853/UDP` (DoQ), αφήνοντας τον λεπτομερή έλεγχο ανά διεργασία για το WFP (`#25`).
- **Διπλό εμπορικό VPN πάνω από Tor χωρίς διαμερισματοποίηση:** προσθέτει έναν κεντρικό τρίτο πάροχο και καθυστέρηση χωρίς να υπερτερεί του κυκλώματος Tor 3 αλμάτων + Sharding/ODoH.
- **Παραποίηση υπογεγραμμένων DLL των Windows (`ServiceDll` / `ipnathlp.dll.disabled`):** απορρίφθηκε μόνιμα για λόγους ασφάλειας και σταθερότητας μετά το Windows Update.
