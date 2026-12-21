# 🛡️ AdGuard Home + Tor DNS Απόρρητο Φρούριο

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **ξεκινά με:** εάν η πρώτη σας φορά, χρησιμοποιήστε [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): Κατεβάστε AdGuard Home, Tor και GoodbyeDPI με SHA-256 check, δημιουργήστε το χρήστη του πίνακα σας χωρίς να εμφανίσετε κωδικούς πρόσβασης στη γραμμή εντολών και εφαρμόστε το φρούριο σε ένα μόνο βήμα. Οδηγός: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.el.md) (στα Αγγλικά).

> **Τρέχουσα έκδοση: 2.2.10**- κλείσιμο του ελέγχου: fix `asistente-adguard.ps1` (ο κωδικός πρόσβασης Panel γράφτηκε κενός στο `PANEL-CREDENCIALES.txt` και τώρα είναι σαφές από τη μνήμη μετά από μια επαλήθευση `icacls`), έγκυρη ACL του αρχείου ώρας `.curlcfg` του `snort-notify.ps1` με πραγματικές ASI (`S-1-5-32-544` και `S-1-5-18` / `S-1-5-19`) και αποκλείει `node_modules` / `dist` σε `lint:ps` και PSSA, προσθέτει διαδραστική παύση στο `test_fortress.ps1` Harden. `check-i18n.py` και να μεταφράσει πλήρως την τεκμηρίωση και το Wiki σε**12 γλώσσες**. Διατηρεί 2.2.9 (αποτυχία ειδοποίησης, εγκαταστάτης SHA-256/Authenticode, ανοχή, 56 κανόνες και mutex Snort).

> [!IMPORTANT]
> **Δύο ανεξάρτητες εκδόσεις.**Το DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) δημοσιεύεται σε αυτό το χώρο αποθήκευσης.**Snortids**έχει το δικό του αποθετήριο και την απελευθέρωση: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (στα Αγγλικά). Ο Σνορτ λειτουργεί**μόνο**(αυτόνομη, χωρίς AdGuard / Tor / GoodbyeDPI) ή**με το Φρούριο** (joint με ntfy μέσω Tor). Η λειτουργία ανιχνεύεται αυτόματα. Εδώ ο Σνορτ παραμένει ενσωματωμένος με το `INSTALAR-TODO.cmd` και με την κυκλοφορία του Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Μέγιστη Αρχιτεκτονική Προστασίας Προσωπικών Δεδομένων και Καταπολέμησης της Λογοκρισίας για τα Windows 11 / 10:** (στα Αγγλικά)
> Τοπικός διακομιστής DNS **AdGuard Home**Ultra- θωρακισμένη, 100% διοχετευθεί μέσω**Tor SOCKS5**με την αποφυγή**GoodbyeDPI**, sentinel**A σε πραγματικό χρόνο**,**θαλασσινό νερό**και**autoreparable ρολόι σκύλο**.

> [!TIP]
> 🔰 **δεν έχετε χρησιμοποιήσει ποτέ GitHub ή PowerShell;**
>
> Ακολουθήστε τον οδηγό εγκατάστασης **[για αρχάριους](docs/INSTALACION-FACIL.el.md)**.
> Κατεβάστε το ZIP, αποκαλύψτε τα οπουδήποτε και κάντε διπλό κλικ
> `INSTALAR-TODO.cmd`. Κατεβάστε AdGuard Home, Tor και GoodbyeDPI, δημιουργήστε το χρήστη σας
> από το πάνελ και αφήστε τα πάντα να λειτουργούν. Ο Σνορτ είναι προαιρετικός. Δεν χρειάζεται να ξέρεις.
> πρόγραμμα.

---

## Διάγραμμα αρχιτεκτονικής 🏛️

> 📖 *Για λεπτομερή μοντέλο απειλής και επίσημο σχεδιασμό ασφάλειας, ελέγξτε με [docs/ARCHITECTURE.md](docs/ARCHITECTURE.el.md) και [Wiki Επίσημη](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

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

## Κύρια χαρακτηριστικά ✨

| Ενότητα | Λειτουργία και όφελος |
| :--- | :--- |
| **🧅 Σήραγγα Tor SOCKS5 Ολοκληρωμένη** | AdGuard Home δεν μιλάει με το Διαδίκτυο: χρήση Tor `127.0.0.1:5350`DNSPort (προτείνεται) ή `127.0.0.1:5336` τοπική γέφυρα ως ανάντη. Ο IPA σας δεν βλέπει τους τομείς ή τον αποφασιστικότητα. |
| **📈 Αναλυτής πραγματικού χρόνου** | `fortress-analyzer.ps1` ελέγχει κάθε λεπτό υπηρεσίες, DNS UDP / TCP, Tor, προσαρμοστές, κανόνες αντι-escape, CPU / RAM / δίσκο και άμεσες διαρροές. Μεταρρυθμίσεις υπηρεσιών, DNS, τείχος προστασίας και ανάντη μετά από δύο σφάλματα επανεκκίνηση AdGuard. Κατάσταση στο `data/analyzer-state.json` και εκδηλώσεις στο `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare χρησιμοποιώντας το Tor** | Η γέφυρα χρησιμοποιεί Primary Quad9 (`9.9.9.9` / `149.112.112.112`) με πλάτη Cloudflare (`1.1.1.1` / `1.0.0.1`), με έγκυρο πιστοποιητικό TLS, προσθέτει *EDNS0 πλακόστρωση* RFC 8467 και στέλνει το DO bit (διαμορφώσιμο με `DOH_UPSTREAMS`). |
| **⚡ Βελτιστιστής Caché υψηλής ταχύτητας** | 32 MB RAM για περισσότερους από 100.000 τομείς. Στιγμιαίες απαντήσεις σε 0 ms για επαναλαμβανόμενους τομείς, αναζωογονητική στο φόντο χωρίς λανθάνουσα συχνότητα χρήστη. |
| **🛡️ DPI (GoodbyeDPI)** | Κατάτμηση σε επίπεδο ασφαλείας των πακέτων TCP και αποβολή SNI για την αποφυγή κυβερνητικών τειχών προστασίας, βαθιά παρακολούθηση IPS και λογοκρισία. |
| **🛠️ μητρική θύρα λύσης 53 Windows 11** | Περιλαμβάνει ένα σενάριο διαιτησίας που εξουδετερώνει την αεροπειρατεία του `0.0.0.0:53 UDP` από την υπηρεσία `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinel AI σε πραγματικό χρόνο** | Το σενάριο Node.js που αναλύει το αρχείο καταγραφής ζωντανών ερωτημάτων, υπολογίζει την εντροπία της Shannon (DGA malware discovering) και παρακολουθεί τους κανονικούς φάρους C2. |
| **🎲 Γεννήτρια καθισμάτων (Decoy)** | Ενέσατε το στατιστικό θόρυβο και τυχαίες διαβουλεύσεις jitter σε ουδέτερους και ακαδημαϊκούς χώρους για να σπάσει το προφίλ των συνηθειών περιήγησης. |
| **🐕 Watchdog Αναφέρεται** | Υπηρεσία παρακολούθησης υποβάθρου που παρακολουθεί την κατάσταση των Tor, AdGuard Home και GoodbyeDPI και τους επανακινεί αυτόματα με αποτυχία. |
| **🌱 Solicitor (Unbound)** | Προφίλ `privacy`: υποχωρεί από τη ρίζα με τοπική επικύρωση DNSSEC, χωρίς εξουσιοδότηση στην Quad9 / Cloudflare. Κανένας τρίτος δεν βλέπει το πρότυπο των διαβουλεύσεων. |
| **🔐 πλάκα αντιχειρισμού** | Μια ανάγνωση-μόνο ACL, αυτόματη ανάκτηση υπηρεσιών, ρολόι σκύλο με επανάληψη κάθε 5 λεπτά, να παρακολουθήσουν κάθε 10 λεπτά και SHA256 σημάδι των σεναρίων. |
| **🕵️ Ιδιωτικότητα περιηγητή** | Firefox με ομοιόμορφο δακτυλικό αποτύπωμα (ζώνη ώρας UTC, γλώσσα en-US) και μονωμένα cookies Chrome / Edge χωρίς cookies τρίτων ή απευθείας WebRTC. |
| **🔗 τοπικά πρωτόκολλα** | Απενεργοποιεί LLMNR, NetBIOS για TCP / IP, WPAD και SMBv1 (server και client), δηλητηρίαση όνομα κλεισίματος και NTLM αναμετάδοση στο LAN. Αντιστρέψιμο με `-Undo`. |
| **🪟 Επεξεργασία προφίλ Windows** | Ανιχνεύει Home, Pro, Education ή Enterprise και εφαρμόζει μόνο την σκλήρυνση που υποστηρίζει αυτή η έκδοση χωρίς να σπάσει τον πυρήνα DNS / Tor. |
| **🔎 Snort 2.9.x Win64 IDS (προαιρετικό)**| παθητική παρακολούθηση δικτύου `C:\Snort` κομμάτι Npcap συνυπάρχουν με WinDivert (`scripts/setup-snort.ps1`),**56 τοπικούς κανόνες** (`config/local.rules`), push `ntfy` sliped χρησιμοποιώντας Tor (`scripts/snort-notify.ps1`), διαχειριστή κονσόλας (`GESTOR_SNORT.cmd`), 1 κλικ (`COMPROBAR_SNORT.cmd`) και Reversion (`revert_snort.ps1`). Επίσης ως ανεξάρτητο έργο και έκδοση: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (αυτόνομο και κοινό). |

---

## 🪟 Επεξεργασία συμβατότητας των Windows και Ethernet

Ο εγκαταστάτης ανιχνεύει την πραγματική επεξεργασία του συστήματος και προσαρμόζει τη σκλήρυνση:

| Επεξεργασία | Προφίλ | Τι να προσθέσετε στον πυρήνα |
|---|---|---|
| **Αρχική** | Βασικό | Απλά DNS / Tor / τείχος προστασίας / αποτυχία / ρολόι πυρήνα σκύλου. |
| **υπέρ** | Προχωρημένα | Μητρώο Firewall, μητρώο πελατών DNS, έλεγχος Defer (ASR / NP / CFA), Έλεγχος εφαρμογών, BitLocker και Hyper-V / Sandbox κατά την ανάγνωση. |
| **Εκπαίδευση** | Εκπαίδευση | Όλα για Pro συν AppLocker, Creative Guard και Application Guard στην ανάγνωση. |
| **Επιχείρηση** | Εταιρεία | Όλα σχετικά με την εκπαίδευση και την ενοποιημένη έκθεση `edition-hardening.report.json`. |

Οι πραγματικές εντολές έκδοσης: ένας υπολογιστής Home δεν μπορεί να τρέξει Pro ενότητες,
Εκπαίδευση ή Επιχειρήσεις και Pro δεν μπορούν να διευθύνουν αυτά της Εκπαίδευσης / Επιχειρήσεων, ή
ακόμη και αναγκάζοντας `-Edition` με το χέρι (περικοπές προφίλ και προειδοποιεί).

**Δουλεύεις για το Ethernet και το WiFi;** Ναι. Ο εγκαταστάτης και η αποτυχημένη ρύθμιση
IPv4 `127.0.0.1` για όλους τους προσαρμοστές χωρίς loopback με IP, συμπεριλαμβανομένου του WiFi,
εικονική και ασύνδετη. Το IPv6 `::1` ισχύει επίσης όταν η στοίβα IPv6 είναι
Αυτή η ομάδα είναι απενεργοποιημένη από την πολιτική.
(`DisabledComponents=255`), έτσι δεν υπάρχει διεύθυνση IPv6 για να ρυθμίσετε και όχι
Το πρωτόκολλο έχει διαρροή. Το τείχος προστασίας μπλοκ από τη θύρα (όχι από τη διασύνδεση) και
AdGuard / Tor ακούστε στο loopback. Έλεγχος ειδικών περιπτώσεων
ως VPN που επιβάλλουν DNS σας, IPv6-μόνο δίκτυα ή δέσμιες πύλες. Η μήτρα
ολοκληρωμένες, ελέγξτε εντολές και αυτές οι περιπτώσεις είναι σε
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.el.md)** και αλλαγή DNS
IPv4 / IPv6 στο **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.el.md)**.

---

## 🚀 ταχεία ανάπτυξη (1-Click)

> 🔰 **Είναι η πρώτη σας φορά;**Χρησιμοποιήστε**[Easy Installation Guide](docs/INSTALACION-FACIL.el.md)**.
> Κατεβάστε το ZIP, αποκαλύψτε τα οπουδήποτε και κάντε διπλό κλικ
> `INSTALAR-TODO.cmd`. Ο εγκαταστάτης κατεβάζει AdGuard Home, Tor και GoodbyeDPI,
> δημιουργήστε το χρήστη του πίνακα σας και αφήστε τα πάντα να λειτουργούν. Ο Σνορτ είναι προαιρετικός.

### Εγκατάσταση σε ένα βήμα (προτείνεται, Windows)

1. Κατεβάστε το αποθετήριο με τον κωδικό **→ Κατεβάστε το ZIP** και αποκαλύψτε το.
2. Κάντε διπλό κλικ στο `INSTALAR-TODO.cmd` και δεχθείτε την ειδοποίηση των Windows.
3. Περίμενε. Στο τέλος θα δείτε τον πίνακα, το χρήστη `admin` και τη διαδρομή αρχείων
με τον κωδικό πρόσβασης (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

Ο εγκαταστάτης κατεβάζει τα προγράμματα από τις επίσημες σελίδες του, ολοκληρώνοντας το
AdGuard Home Βοηθός για API (χωρίς browser) και ask αν θέλετε Snort.
Ο κωδικός πρόσβασης δεν γράφεται ποτέ στα αρχεία καταγραφής εγκατάστασης.

### Χειροκίνητη εγκατάσταση (προηγούμενη)

1. Εγκαταστήστε το AdGuard Home στο `C:\AdGuardHome` και δημιουργήστε το χρήστη σας ως βοηθό σας.
2. Unzip Tor στο `C:\Tor` και, προαιρετικά, GoodbyeDPI στο `C:\GoodbyeDPI`.
3. Κάντε διπλό κλικ στο `INSTALAR.cmd` και ακολουθήστε τις οδηγίες.

Για να ελέγξετε την κατάσταση οποιαδήποτε στιγμή, κάντε διπλό κλικ στο `COMPROBAR.cmd`.
Για να αναιρέσει τις αλλαγές, κάντε διπλό κλικ στο `DESINSTALAR.cmd`.

### Απαίτηση
1. **Windows 11 ή 10 (64-bit)** με PowerShell 5.1 ή PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) εγκατεστημένη ή αποσυναρμολογημένη στο `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) εγκατεστημένο ως υπηρεσία (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) εγκατεστημένο ως υπηρεσία (`service_install_russia_blacklist.cmd` ή παρόμοια).
5. [κόμβος.js](https://nodejs.org/) (προαιρετικό αλλά συνιστάται για το AI Sentinel και Fancy Traffic).

### Αυτοματοποιημένη εγκατάσταση

> **Σε έναν νέο υπολογιστή**, χρησιμοποιήστε `INSTALAR.cmd` (ή εύκολο οδηγό): αυτός ο εγκαταστάτης
> προχωρημένα υποθέτει ότι AdGuard Home έχει ήδη έναν διαχειριστή που δημιουργήθηκε στο
> Βοηθός και δεν παράγει τον κωδικό πρόσβασης hash από μόνη της.

Ανοίξτε μια κονσόλα PowerShell ως **Διαχειριστής** και τρέξτε:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Ο εγκαταστάτης:
* Εξουδετερώνει το λιμάνι 53 αεροπειρατεία στα Windows 11.
* Ορισμός AdGuard Home αποκλειστικά σε `127.0.0.1:53` (και `::1:53` αν είναι ενεργοποιημένη η IPv6).
* Αντιγραφή του θωρακισμένου προτύπου ρυθμίσεων `AdGuardHome.template.yaml` αν δεν υπάρχουν προηγούμενες ρυθμίσεις.
* Ρυθμίστε όλους τους προσαρμογείς χωρίς loopback με IP στο `127.0.0.1` προσθέστε `::1` μόνο αν ενεργοποιηθεί η στοίβα IPv6.
* Ανιχνεύει τα Windows Home / Pro / Εκπαίδευση / Enterprise και εφαρμόζει τη σκλήρυνση που επιτρέπει κάθε έκδοση.
* Εφαρμόστε το επιλεγμένο προφίλ DNS (`-Profile tor|speed|censorship|privacy`) `tor` ψάχνει το DoH / Tor γέφυρα και `privacy` αναπτύσσει επαναλαμβανόμενη Unbound.
* Ενοποιήστε το αποτύπωμα του προγράμματος περιήγησης και απομονώστε τα cookies (`harden-browser-privacy.ps1`).
* Ταιριάζει LLMNR, NetBIOS σε TCP / IP, WPAD και SMBv1 (`harden-network-protocols.ps1`).
* Blinda scripts, υπηρεσίες και καθήκοντα κατά του χειρισμού (`protect-fortress.ps1`).
* Ψάχνει το Watchdog με επανάληψη κάθε 5 λεπτά, τον αναλυτή του κάθε λεπτό και τον κηδεμόνα του κάθε 10 λεπτά.
* Τρέχει την 28 σουίτα παρακολούθησης ελέγχου (και ενσωματώνει προαιρετικά Snort ids με `-IncludeSnort` ή `scripts\setup-snort.ps1`).

Ίδιο αναδρομικό προφίλ (προαιρετικό, συνιστάται για μέγιστη προστασία της ιδιωτικής ζωής):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Ο εγκαταστάτης δέχεται επίσης `-Profile tor|speed|privacy|censorship` αν επιλέξετε
`privacy` χωρίς Unbound, ενημερώστε και χρησιμοποιήστε το `tor`.

---

## Παρακολούθηση και διάγνωση 🧪

Για να ελέγξετε ανά πάσα στιγμή ότι το φρούριο λειτουργεί στο 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Αναμενόμενη έξοδος:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (29/29): FORTALEZA 100% ACTIVA
==========================================================
```

Για να ελέγξετε επίσης **Snort IDS** στο 1 κλικ: Κάντε διπλό κλικ στο `COMPROBAR_SNORT.cmd` (ή `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Για τη διαχείριση του Snort με ένα καθοδηγούμενο μενού (κατάσταση, καταχωρίσεις, κανόνες, διαμόρφωση, επαλήθευση, υπηρεσία, περιστροφή, ειδοποιήσεις, ακεραιότητα, αναφορά και καθήκοντα): Κάντε διπλό κλικ στο `GESTOR_SNORT.cmd` (ή `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Για την ανεξάρτητη επαλήθευση (χωρίς να βασίζονται μόνο στα δικά τους σενάρια) ότι δεν υπάρχουν διαρροές, προσομοιώσεις μπλοκ ή παραπλάνηση cache - αρνητικές δοκιμές κατά `8.8.8.8` / `853`, DNSSEC σπασμένα `dnssec-failed.org`, πραγματική έξοδος IP Tor, `alert.ids` ζωντανά και SHA-256 ακεραιότητα -, ελέγξτε [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.el.md).

---

## 📈 Αναλυτής πραγματικού χρόνου

Ο εγκαταστάτης καταχωρεί το `AdGuardHome_Fortress_Analyzer`, το οποίο τρέχει έναν κύκλο
Κάθε λεπτό. Ο αναλυτής ελέγχει τις υπηρεσίες `AdGuardHome`, `tor` και
`GoodbyeDPI`, πραγματικό DNS από UDP και TCP, DNSPort 5350, γέφυρα 5336 μόνο
Αν η YAML τα χρησιμοποιεί, προσαρμοστές, κανόνες κατά της διαρροής, καρδιακό παλμό, CPU,
RAM και δίσκος. Αν κάτι αποτύχει, ξεκινήστε τις υπηρεσίες σας, εφαρμόστε εκ νέου `127.0.0.1`,
Επανενεργοποιεί τους κανόνες και, αν το σύνολο γέφυρα δεν απαντήσει, αλλά 5350 κάνει, αλλάζει το
Προς τα πάνω στο `127.0.0.1:5350`. Μετά από δύο δυσλειτουργίες DNS επανεκκινεί AdGuard με
ψύξη.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Οι καταχωρίσεις καταχωρούνται στις `data/analyzer-events.jsonl` και `analyzer.log`.
προαιρετικά (opt-in) μπορείτε να ενεργοποιήσετε εξωτερικές προειδοποιήσεις από `ntfy` ή Telegram.
Λεπτομέρειες και όρια στο [docs/ANALYZER.md](docs/ANALYZER.el.md).

## 🔎 Νέα από 2.2.4 - εγκατάσταση σε ένα βήμα για αρχάριους

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: ένα διπλό κλικ κατεβάστε AdGuard Home, Tor Expert Bundle και GoodbyeDPI από τις επίσημες σελίδες τους, πλήρη API Wizard AdGuard Home, εφαρμόστε το φρούριο, εγκαταστήστε τις υπηρεσίες και ελέγξτε το αποτέλεσμα. Η Σνορτ είναι προαιρετική και αναρωτιέται στο τέλος.
- **Αυτόματες Λήψεις και Εντολές (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: κατεβάστε και αφαιρέστε τα εξαρτήματα από μια idempowerful μορφή (`-SoloLista`, `-Force`) και δημιουργήστε το χρήστη και τον κωδικό πρόσβασης του πίνακα από `/control/install/configure`, χωρίς browser.
- **Κωδικός πρόσβασης έξω από τα αρχεία καταγραφής**: Το `instalar-todo.log` δεν περιέχει πλέον τον κωδικό πρόσβασης του πίνακα. Αποθηκεύεται μόνο σε `C:\AdGuardHome\PANEL-CREDENCIALES.txt` και `config\.env`.
- **`LEEME-PRIMERO.txt`** με 4 βήματα εγκατάστασης μέσα στο πακέτο.

## 🔎 Νέα από 2.2.8 - `test_fortress.ps1` χωρίς διαχειριστή

- **Δοκιμή αυτομόλησης (`scripts/test_fortress.ps1`)**: αν δεν εκτελείται ως Διαχειριστής, επανακυκλοφορείται σε ένα υπερυψωμένο παράθυρο με UAC (`-NoExit` για τη διατήρηση του αποτελέσματος) και τελειώνει με τον κωδικό 1. εάν το UAC ακυρωθεί, εξηγήστε πώς να το εκτελέσετε (`COMPROBAR.cmd` ή PowerShell ως Διαχειριστής).
- **Χωρίς ψευδή άδεια**: νωρίτερα, η ACL της `C:\AdGuardHome` προκάλεσε "Απορρίπτεται η πρόσβαση" στους ελέγχους 14, 16, 20, 21 και 23 (21 / 28) ακόμα και αν ο εξοπλισμός ήταν σωστός. Έλεγχος 16 χρησιμοποιεί `$env:FORTRESS_DIR` (από προεπιλογή `C:\AdGuardHome`) και `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Έλεγχος**: `test_fortress.ps1` 28 / 28 σε υψηλά, `integrity-check.ps1 -Verify` 49 αμετάβλητα αρχεία και αναγεννημένη πολλαπλή (`-Create`). Λεπτομέρεια σε `CHANGELOG.md` και `AUDITORIA.md` H8.

## 🔎 Νέα από 2.2.7 - Ισχυρότερη Snort και πλήρης διευθυντής

- **56 τοπικοί κανόνες (`config/local.rules`, `extras/snort/local.rules`)**: 23 νέοι κανόνες (`SID 1000090` – `1000112`) κατά SSH / RDP ακαθάριστη δύναμη, ICMP σαρωτές και πλημμύρα, απομακρυσμένη από έξω από το LAN, Telnet / FTP / SMB / RDP / VNC / SSDP στο Διαδίκτυο, backdoor / C2 θύρες (`1337, 4444, 4445, 6667, 31337`), υψηλή ICMP διείσδυση, user-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) και κατεβάζει `.exe` / `.ps1` / `.bat` από HTTP.
- **Λιγότερο Faked θετική**: `HOME_NET` περιλαμβάνει το τοπικό multicast `224.0.0.0/4` Το LAN SSDP / UPnP (`239.255.255.250:1900`) σταματά τη σήμανση `1000100`. Όλα τα νέα DII έχουν `event_filter` κατά καταγωγή (60 ή 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: πρόγραμμα κονσόλας με 12 επιλογές (κατάσταση, ειδοποιήσεις, κανόνες και αναζήτηση από SID, διαμόρφωση, επαλήθευση, υπηρεσία, περιστροφή, ειδοποιήσεις ntfy, ακεραιότητα, πλήρη αναφορά, εργασίες και λεπτομερή βοήθεια) και `-Opcion N` απευθείας λειτουργία για αυτοματοποίηση.
- **ζεστό ελέγχεται**: `snort -T` με 56 κανόνες, πραγματικά γυρίσματα του `1000090`, `1000101`, `1000105` και `1000110`, δοκιμασμένος διαχειριστής και `verify_snort.ps1` 28 / 28.

## 🔎 Ειδήσεις από 2.2.3 - Snort 2.9.x Win64 IDS εγγενές

- **Automated (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x ρυθμίστε Win64 σε παθητική λειτουργία στον φυσικό προσαρμογέα LAN μέσω**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), συνυπάρχουν με `WinDivert` (GoodbyeDPI) χωρίς να παρεμβαίνουν στην θύρα `53`.
- **27 τοπικοί κανόνες (`SID 1000001` – `1000081`)**: ανιχνεύουν παρακολουθούνται domains, CRI pings στο LAN, Nmap scans (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) και RDP (`:3389`), DNS / DoT εκτός AdGuard / Tor traffic mDNS / LLMNR / NBT-NS και επιθέσεις WPAD.
- **επίμονη υπηρεσία, ώθηση DPAPI / Tor και περιστροφή (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` υπηρεσία, αυτόματη παρακολούθηση σε Watchdog, `alert.ids` περιστροφή και `ntfy` πληροφορίες με DPAPI κρυπτογράφηση μέσω Tor SOCKS5 (`127.0.0.1:9050`) με *ποσοστό-περιορισμός* και εσωτερική αποξήρανση IP.
- **1-κλικ έλεγχος και σαφής έκδοση**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) και `revert_snort.ps1`. Ένας πλήρης οδηγός για [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.el.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Νέα 2.2.0 - Κρυπτογραφική και εφοδιαστική αλυσίδα

- **Γέφυρα DoH / Tor χωρίς εκτύπωση + *EDNS0 πλακόστρωση* (`scripts/doh-tor-bridge.js`)**: αφαιρεί τα μοναδικά `User-Agent`, γεμίζει πακέτα DNS με 128 bytes (RFC 8467) και περιστρέφεται τα κυκλώματα SOCKS5 κάθε 10 λεπτά με `IsolateSOCKSAuth`.
- **Έλεγχος `9051` επικυρωμένο (`CookieAuthentication 1`)**: Αποκλείστε τα τοπικά μη προνομιούχα ερωτήματα για να Tor ενώ `watchdog.ps1` και `tor-bridges.ps1` αυτόματα επαληθεύονται με cookie / κωδικό πρόσβασης.
- **Anti-bypass DoQ (`853/UDP`) και δημόσιο DoH (`443`)**: συντονισμένοι κανόνες στα Windows Firewall και `nftables` (και προσωρινά απενεργοποιημένοι από το `failsafe-dns.ps1` σε περίπτωση έκτακτης ανάγκης).
- **`.env` Μυστικά με Windows DPAPI (`scripts/protect-env-secrets.ps1`)** και `ai_dns_guard.js` σε Gemini διαβουλεύσεις δρομολογήθηκε από Tor SOCKS5 (`AI_USE_TOR=1`, *απέτυχε-κλειστό*).
- **Ακεραιότητα Authenticode + CI /**θωρακισμένη απελευθέρωση: υπογραφή επικύρωσης σε κρίσιμα δυαδικά, ενέργειες που ορίζονται από αμετάβλητη SHA,**CodeQL**JS και**SLSA Provenance** σε εκδόσεις.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Νέα από 2.1.0 - Δίκτυο και Tor Loading

- **Puente Tor hided (`scripts/tor-bridges.ps1`)**: ανιχνεύει το φραγμό Tor
`ControlPort 9051` (αδύναμη μετανάστευση με `-EnsureControl`) ή δυσλειτουργίες
και εφαρμογή `snowflake` ή `obfs4` μετά την επικύρωση με
`tor.exe --verify-config` και `.bak-bridges-*` αντίγραφα. Αντιστρέψιμο με `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** επαληθεύεται: Δοκιμή
ανάλυση και DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` και
`127.0.0.1:5335` πριν από την αλλαγή της ζήτησης `UPSTREAM_ROTATION=1`
`config/.env` (καθημερινή εργασία `AdGuardHome_Fortress_UpstreamRotate` στις 04: 00),
Έγκυρο αμετάβλητο YAML + `--check-config` και αυτόματη επαναφορά αν απέτυχε
μετά τον έλεγχο θύρας 53.
- **Εξωτερική opt-in (`scripts/fortress-alerts.ps1`)**: ειδοποίησε σχετικά με το `ntfy`
(`https://` ή `http://127.0.0.1` / `localhost`) ή Τηλεγράφημα (TLS 1.2 +) εάν
Ο αγωγός πέφτει ή το Failsafe μπαίνει σε κατάσταση έκτακτης ανάγκης. Απλά στείλε εξοπλισμό, επίπεδο,
κωδικός, ορισμός μηνύματος και ώρα UTC (ποτέ τομείς ή έρευνες) με
Συχνότητα `ALERT_MIN_INTERVAL`.
- **Διαρροή κατά του Linux με `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` με Tor Numeric UID (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` και `--status`.

Προαιρετικά πλήκτρα που προστίθενται στο `config/.env` (μετανάστευση αυτόματα από
εγκαταστάτης χωρίς αντικατάσταση υφιστάμενων τιμών: `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` και `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Γνωστοί κίνδυνοι και όρια λειτουργίας

Πριν από την ανάπτυξη του φρουρίου σε περιβάλλοντα παραγωγής ή σε ημερήσιους σταθμούς παιχνιδιού, πρέπει να λαμβάνονται υπόψη οι ακόλουθες τεχνικές πτυχές:

1. **Επίδραση του GoodbyeDPI / WinDivert στις αντιφάσεις και EDRs**:
   - Το GoodbyeDPI χρησιμοποιεί τον οδηγό φιλτραρίσματος σε επίπεδο πυρήνα [WinDivert](https://reqrypt.org/windivert.html).
   - Μερικά σύγχρονα συστήματα αντιπαγίδων βιντεοπαιχνιδιών (π.χ. *Vandard*, *Easy Anti-Cheat*, *BattlEye*) ή εταιρικές λύσεις EDR μπορούν να ανιχνεύσουν την παρουσία ή την ένεση των πακέτων WinDivert ως μη φυσιολογική δραστηριότητα ή σύγκρουση αγκίστρων. Εάν βιώσετε ασυμβατότητες, μπορείτε να διακόψετε ή να απεγκαταστήσετε την υπηρεσία GoodbyeDPI χωρίς να επηρεάσει την τοπική ανάλυση DNS από Tor.
2. **Αρχική ανάλυση Latency DNS από τον Tor**:
   - Οι διαβουλεύσεις DNS που διέρχονται από τα τρία άλματα του δικτύου Tor βιώνουν μια τυπική καθυστέρηση μεταξύ **200 ms και 800 ms** κατά την πρώτη διαβούλευση (cache Miss).
   - Παρ' όλα αυτά, με το **Caché Optimist στο RAM**(32 MB / 100.000 + logs), μετά από κοινές διαβουλεύσεις τομέα επιλύονται ακαριαία στο**0 ms**, αναζωογονητικό στο φόντο χωρίς να τιμωρεί την εμπειρία περιήγησης του χρήστη.
3. **TLDS υψηλού κινδύνου (`.zip`, `.mov`, κλπ.)** προληπτικό αποκλεισμό:
   - Οι προεπιλεγμένες ρυθμίσεις μπλοκ domains που χρησιμοποιούν TLDS συχνά σχετίζονται με το phying και τις εκστρατείες επέκτασης αρχείων suplanting (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, κ.λπ.). Εάν πρέπει να έχετε πρόσβαση σε κάποια νόμιμη εταιρική ιστοσελίδα κάτω από αυτές τις TLDs, μπορείτε να προσθέσετε έναν κανόνα εξαίρεσης στο `Filtros -> Reglas personalizadas` στο AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **Πανεπιστήμιο και εταιρική δίκτυα, δέσμιες πύλες και VPNs**:
   - Σε πανεπιστημιούπολη ή εταιρείες, το Failsecure βλέπει το τοπικό λιμάνι `127.0.0.1:53` ζωντανό και κρατά μια εξωτερική θύρα `53` κλειδωμένη ενώ ένα *Split-DNS* ή ένα *Kill-Switch* με WFP και με `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Δείτε λεπτομερή διάγνωση και πώς να ζήσουν ή παύση με [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.el.md#χρήση-σε-πανεπιστήμια-χώρους-εργασίας-και-με-vpn) καθαρά.

---

## Δομή αποθετηρίου 📁

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 56 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Επίσημη και πλήρης τεκμηρίωση

Όλα τα πλήρη τεχνικά έγγραφα είναι διαθέσιμα στο **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officer**:

* 📖 **[Ολοκληρωμένο κύριο εγχειρίδιο της Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Φιλοσοφία, μοντέλο απειλής, διαγράμματα και πλήρης διαμόρφωση.
* 🏛️ **[Αρχιτεκτονική και ροή δεδομένων](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Προσωρινό διάγραμμα ακολουθίας, αισιόδοξη μνήμη RAM και κύκλος πακέτων.
* 🔒 **[κρυπτογραφία DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Αλυσίδα εμπιστοσύνης (KSK / ZSK / RSIG) και εξουδετέρωση της απαγωγής από ISPs.
* 🛠️ **[Τελική Θύρα 53 στα Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` αντίστροφη μηχανική, `IcsDnsEnabled` χρήση και διαιτησία υποδοχή.
* 🤖 **[Sentinel AI και Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Αλγόριθμος Entropy της Shannon για DGA, φάρους C2 και τυχαία jitter (20-55s).
* 🎯 **[λίστες ακινήτων και Feds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Κατάλογος ενεργών καταλόγων, προηγμένων συντακτικών και δυναμικών τροφών (URLhaus / ThireFox).
* 🌐 **[Πλοήγηση και](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypled Customer Hello (ECH), απενεργοποίηση LLMNR, NetBIOS και WPAD στα Windows.
* 🔎 **[Snort 2.9.x IDS Native στα Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Παθητική ενσωμάτωση με Npcap και WinDivert, 56 τοπικούς κανόνες, διαχειριστή κονσόλας, ειδοποιήσεις `ntfy` χρησιμοποιώντας Tor και reversion.
* 📡 **[Ενσωμάτωση σε Router και κινητές συσκευές](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Προστασία για ολόκληρο το LAN (Smart TVs, κινητό, κονσόλες) και κινητό VPN (WireGuard / Tailscale).
* ⚡ **[benchmarks και δοκιμές απόδοσης](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Δάνειο σε 0 ms με αισιόδοξη cache, αντίκτυπο μνήμης (< 180 MB) και σενάρια δοκιμών.
* 🚨 **[Λειτουργία και ανάκτηση καταστροφών](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Διαδικασίες συντήρησης, περιστροφή Tor και playbooks με περιστατικό.
* 🏫 **[Πανεπιστημιακά Δίκτυα, VPN και](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Σύνδεση Κορτές: Πλήρης διάγνωση πανεπιστημιούπολης (*eduroam*), πύλες αιχμαλώτων, VPN + DNS και άλλες περικοπές δικτύου.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 ανεξάρτητες και καταστροφικές δοκιμές για να αποδείξει ότι όλη η προστασία πραγματικά ενεργεί.

---

## Σχέδιο υποστήριξης 💚 (Επανάσταση)

Το έργο είναι και θα συνεχίσει να είναι ανοιχτού κώδικα με άδεια MIT. Αν εξαρτάται από σένα
χρήσιμο, μπορείτε να δώσετε απευθείας στο λογαριασμό μου Revolut, χωρίς καταστήματα, άδειες
και εντολές με μέσα:

**https://revolut.me/jpscalero**

Το κουμπί **Sponsor** του GitHub χρησιμοποιεί το σύνδεσμο που αναφέρεται στο
[`.github/FUNDING.yml`](.github/FUNDING.yml). Χωρίς πασαρέλα, χωρίς καρότσι,
ή πληροφορίες πελατών: Η δωρεά γίνεται στο Revolut και αυτό το αποθετήριο δεν είναι
Δεν παίρνει τίποτα.

## 🧭 Επίσημα κανάλια (όλα στο GitHub)

| Τι; | Πού; |
|---|---|
| Κωδικός και τεκμηρίωση | Αυτό το αποθετήριο και [`docs/`](docs/) |
| Φορτία | [Αντιδράσεις](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Κοινοτική στήριξη | [Ζητήματα](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Επιδοτήσεις | [Επαναστάτης](https://revolut.me/jpscalero) |

Καμία εξωτερική ιστοσελίδα: κάλυψη, τεχνική τεκμηρίωση και εξελίξεις
Μένουν στο Readme, `docs/` και τις κυκλοφορίες του GitHub.

## Συγγραφέας 👤
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## Άδεια και Πολιτικές 📄
*  **Άδεια**: Άδεια MIT. Δείτε το αρχείο [LICENSE](LICENSE) για περισσότερες λεπτομέρειες.
* **Ιστορία του** Αλλαγές: Ελέγξτε [CHANGELOG.md](CHANGELOG.el.md).
* **Ασφάλεια και** Αναφορά: Ελέγξτε [SECURITY.md](SECURITY.el.md).
* **Οδηγός συμβολής:** Ελέγξτε [CONTRIBUTING.md](CONTRIBUTING.el.md).

---

## Κατάσταση και φάσεις έργου 🧭

| Φάση | Περιεχόμενο | Κατάσταση |
|---|---|---|
| 1. Επαγγελματίες | Reactual CI (PowerShell, κόμβος, config, μυστικά, έγγραφα), ζητήματα και πρότυπα δημοσίων σχέσεων, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Διόρθωση παραγωγής | Αποτυχία δικτύου, `config/.env` ACL, SHA256 φορητός κόμβος, `.cmd` / `.vbs` στάμνα και χωρίς βρόχους | ✅ |
| 3. Ιδιωτικότητα και σκλήρυνση | `AI_MODE`, Tor απομόνωση κυκλωμάτων, Firewall 853/mDNS, DoH browser, Σουίτα 27 δοκιμών | ✅ |
| 4. Λειτουργία | Απεγκατάσταση με rollback, μη-δικτύων δοκιμών, `-DryRun` στον εγκαταστάτη, Docker / Linux προφίλ + `nftables` | ✅ |
| 5. Ανεξαρτησία και προστασία | Unbound αναδρομικά, DNS προφίλ, ελεγχόμενη περιστροφή, Tor γέφυρες, alpt-in ειδοποιήσεις, αντιχειριστήριο στρώμα και ακεραιότητα SHA256 | ✅ |

## 🔒 Sentinel ιδιωτικό απόρρητο: Λειτουργία AI

Ο φρουρός πρέπει να δει τομείς για να εντοπίσει DGA και beatoning, και αυτό είναι κακό με
Η υπόσχεση της ιδιωτικότητας. Η `AI_MODE` αναλαμβάνει ρητή δέσμευση:

| Λειτουργία | Τι τρέχει με τον εξοπλισμό; | Ανίχνευση | Συνιστώμενη χρήση |
|---|---|---|---|
| `off` | Τίποτα. | Τοπική ευαισθητοποίηση | Μέγιστη ιδιωτικότητα |
| `local` | Τίποτα (μοντέλο στο `127.0.0.1:11434`) | Τοπικό μοντέλο | με επαρκή GpU / RAM |
| `aggregate` *(προκαθορισμένο)* | Hash με αλάτι + εντροπία, μήκος και TLD | Μέση | Ημερήσια χρήση |
| `full` | Πλήρες πεδίο στους Δίδυμους | Υψηλό | Αποβολή |

## Επαλήθευση 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **επαλήθευση 2026-11-28:** έχουν διορθωθεί ο καρδιακός ρυθμός / ACL του σκύλου ρολόι,
> piρόσβαση σε piολλαpiλή, εξέχουσα NetBIOS και ενίσχυση των δοκιμών DNS.
> Τελικό αποτέλεσμα: **23 / 23**. Πλήρης αναφορά, ριζικά αίτια και όρια DNS
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.el.md).
>
> Με τους σημερινούς κανόνες κατά της διαφυγής, το DNS δεν λύνει και
> λειτουργική κατάσταση είναι `127.0.0.1` και η Αποτυχία διατηρεί. Μην απενεργοποιήσετε
> Αποτυχία ή άνοιγμα θύρας 53 χωρίς αναθεώρηση του μοντέλου απειλής.

## 🆘 Αν κάτι αποτύχει

1. **Χωρίς Internet μετά από** αλλαγή: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Χωρίς Γενική Ανάλυση**: Επανεξέταση `failsafe.log` κατάσταση έκτακτης ανάγκης αφήσει DNS δημόσια.
3. **Επιστροφή σε εντελώς**: `scripts\uninstall_fortress.ps1` (διατηρεί δεδομένα εκτός `-RemoveData`).
4. Ένας πλήρης οδηγός για [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.el.md).

## Τεκμηρίωση 📚

| Έγγραφο | Περιεχόμενο |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.el.md) | Εγκατάσταση από μηδέν για αρχάριους |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.el.md) | Home / Pro / Εκπαίδευση / Επιχειρήσεις, ενότητες και Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.el.md) | Σχεδιασμός και ροή δεδομένων |
| [docs/LIMITS.md](docs/LIMITS.el.md) | Τι ΔΕΝ προστατεύει το φρούριο |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.el.md) | Μοντέλο απειλής |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.el.md) | Τυπικές προκλήσεις και λύση |
| [docs/ANALYZER.md](docs/ANALYZER.el.md) | Αναλυτής σε πραγματικό χρόνο και επισκευές |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.el.md) | Πλήρης αρχιτεκτονική Χάρτης πορείας (`2.2.1 → 5.0.0`) με κριτήρια εξόδου |
| [docs/LINUX.md](docs/LINUX.el.md) | Προφίλ Linux / Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.el.md) | Φυσική ενσωμάτωση του Snort 2.9.x Win64 IDS, τοπικούς κανόνες, ειδοποιήσεις Tor / `ntfy`, 1-κλικ έλεγχος και αναστροφή |
