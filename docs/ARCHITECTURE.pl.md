# 🏛️ Wielowarstwowa Architektura Bezpieczeństwa, Prywatności i XDR (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagram Architektury i Przepływu Danych (6 Warstw)

```mermaid
flowchart TD
    subgraph Host ["💻 Lokalny Host Windows 11 / 10"]
        Apps["🌐 Przeglądarki + Aplikacje<br/>(własne DoH i WebRTC wyłączone)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Dynamiczny Jitter"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 Obrona AI + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 cech · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA lazy · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Graf Czasowy 900s + LLM 8B<br/>Foundation-Sec-8B + Adwokat Diabła"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Nadzór i NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analizator 1 min + Strażnik 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 reguł)<br/>DoH Bypass · Tunneling · C2 · Ruch boczny · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Nadzoruje i Naprawia| AGH
        Watchdog -.->|Nadzoruje i Naprawia| Snort
    end

    subgraph Anon ["🧅 Anonimowość i Obejście DPI"]
        Bridge["🔌 Mostek DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekurencyjny Unbound (127.0.0.1:5335)<br/>Profil privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Fragmentacja TCP · Maskowanie SNI"]
    end

    subgraph Net ["🌍 Sieć Zewnętrzna"]
        Upstreams["🔒 Quad9 + Cloudflare DoH przez Tor<br/>lub Serwery Root DNSSEC"]
        Onion["🧅 Sieć .onion"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Powiadomienia DPAPI przez Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Podstawowe Zasady Projektowe

### 1. Polityka Zero-Leak i Fail-Closed
- **EDNS Client Subnet (ECS) wyłączony** oraz aktywne `Refuse ANY`, aby zapobiegać amplifikacji i ujawnianiu podsieci.
- **Czysty arbitraż portu `53`:** ustawienie `IcsDnsEnabled=0` neutralizuje przejmowanie portu przez `SharedAccess` bez modyfikowania podpisanych bibliotek DLL systemu Windows.
- **Brzegowa blokada WFP:** zamknięcie ruchu wychodzącego na UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` oraz znanych publicznych adresów IP DoH na porcie `443`. W `failsafe-dns.ps1` domyślnie obowiązuje zachowanie *fail-closed* (`FAILSAFE_ALLOW_FAILOPEN=1` wyłącznie na wyraźne żądanie operatora w razie potrzeby otwartego trybu awaryjnego).

### 2. Wieloskokowa Anonimizacja i Przełączalne Profile DNS
- **Profil `tor` (domyślny):** `Aplikacja -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 główny / Cloudflare zapasowy`. Mostek weryfikuje TLS, usuwa `User-Agent`, dodaje *EDNS0 Padding* RFC 8467 w blokach 128 B i rotuje obwody RFC 1929 (`IsolateSOCKSAuth`) z reaktywnym czasem schładzania. Zapytania `.onion` trafiają bezpośrednio na `127.0.0.1:5350`.
- **Profil `privacy` (rekurencyjny Unbound):** `Aplikacja -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> Root DNS -> TLD -> Serwer autorytatywny`. Waliduje DNSSEC lokalnie, stosuje *QNAME Minimisation*, odfiltrowuje prywatne adresy IP (`private-address:` przeciw DNS rebinding) i eliminuje pośredniczące resolvery firm trzecich.
- **Atomowe przełączanie:** `scripts/apply-dns-profile.ps1` przepisuje wyłącznie blok `FORTRESS-UPSTREAM`, weryfikuje konfigurację za pomocą `AdGuardHome.exe --check-config` i automatycznie wycofuje zmianę w razie jakiegokolwiek błędu.

### 3. Obejście DPI i Prywatność Przeglądarki
- **GoodbyeDPI (`WinDivert64.sys`)** fragmentuje początkowy handshake TLS i maskuje SNI wobec zapór państwowych lub dostawców ISP bez ingerencji w sterownik Npcap używany przez Snorta.
- **`harden-browser-privacy.ps1`** wyłącza wbudowane DoH w Chrome, Edge, Brave i Firefox za pomocą polityk systemowych, izoluje pliki cookie i blokuje bezpośrednie wycieki WebRTC.
- **`harden-network-protocols.ps1`** wyłącza LLMNR, NetBIOS over TCP/IP, WPAD oraz SMBv1 (odwracalnie z parametrem `-Undo`).

---

## Warstwa Sztucznej Inteligencji DNS i Lokalny Fortress XDR (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** wyodrębnia 18 lokalnych sygnałów z każdej domeny, typu zapytania (`TXT`/`NULL`/`ANY`), współczynnika `NXDOMAIN` i odpowiedzi: entropię Shannona, słownikowe DGA, phishing/homoglify IDN, DNS tunneling, Fast-Flux oraz czasowy beaconing.
- **`ai_dns_baseline.js` i `ai_dns_feedback.js`** utrzymują lokalne profile normy oraz audytowalną allowlistę respektowaną przed eskalacją do XDR.
- **`ai_dns_guard.js`** odpytuje `POST http://127.0.0.1:18443/v1/analyze/dns` z 256-bitowym tokenem Bearer, redaguje nazwy domen poza trybem `AI_MODE=full` i przechowuje pamięć podręczną ocenionych domen wyłącznie jako skróty HMAC z lokalną solą.

### 2. Fortress XDR Local (`fortress-xdr/src/`)
- **Szybkie silniki CPU (`xdr_engines.py`):** 4 modele ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) z obowiązkową weryfikacją SHA-256 (`xdr_integrity.py`), 400 reguł Sigma z obsługą OR/`|all`/`filter` oraz leniwie ładowany silnik YARA zwalniający pamięć po 120 s bezczynności.
- **Natywne sensory na żywo:**
  - `xdr_sysmon.py`: natywny przyrostowy odczyt przez `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) dla dzienników Sysmon (ID 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security i System przy zerowej liczbie podprocesów PowerShell.
  - `xdr_ja4.py`: ciągły strumieniowy sensor TLS ClientHello (`tshark -l -n -Q`) zasilający graf i wykrywający złośliwe odciski palców lub brak SNI.
  - `xdr_dns_bypass.py`: koreluje Sysmon ID 3 (sieć) z Sysmon ID 22 (DNS) oraz pamięcią podręczną hosta `Dnscache` w oknie 300 s (deduplikacja 60 s), wykrywając bezpośrednie połączenia z publicznymi adresami IP bez wcześniejszego zapytania DNS.
  - `xdr_memscan.py`: pasywne skanowanie tylko do odczytu (`VirtualQueryEx`) zgodne z HVCI/VBS, poszukujące prywatnych obszarów pamięci RWX/YARA w procesach innych niż JIT.
- **Korelacja i konsensus LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** skierowany graf czasowy o oknie 900 s z deduplikacją anty-FP; wyłącznie przy zagrożeniach wysokiego sygnału uruchamia na żądanie `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), konfrontuje ocenę specjalisty z **Adwokatem Diabła**, przy starcie automatycznie usuwa osierocone procesy i zwalnia GPU do **0 MiB VRAM** po 60 s bezczynności.

---

## Pasywny Sieciowy IDS (Snort 2.9.20 Win64 — 76 Reguł)

- **Nieinwazyjne przechwytywanie (`scripts/setup-snort.ps1`):** Snort nasłuchuje pasywnie na fizycznej karcie NIC przez **Npcap** (`AdminOnly=1`, `checksum_mode: none`), współistniejąc z `WinDivert`.
- **Pokrycie (`config/local.rules`, 76 reguł `SID 1000001`–`1000133`):** monitorowane domeny HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), brute-force SSH/RDP/SMB, wycieki DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **bezpośredni DoH TCP/UDP `443` i SNI**, ponadwymiarowe zapytania DNS (tunneling), wycieki `.onion`, współczesne porty C2 (Cobalt Strike/Sliver/IRC), ruch boczny (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) oraz wykrywanie w sieci LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Powiadomienia fail-closed i zasilanie XDR:** `snort-notify.ps1` działa na koncie `LOCAL SERVICE` (`S-1-5-19`), odczytuje poświadczenia zaszyfrowane DPAPI (`C:\Snort\etc\notify.env`), sanityzuje wewnętrzne adresy IP i wysyła alerty przez Tor SOCKS5 bez cichego fallbacku; równolegle `xdr_snort.py` pobiera `alert.ids` do grafu Fortress XDR.

---

## Warstwa Antymanipulacyjna i Samonaprawa

| Mechanizm kontroli | Skrypt | Zweryfikowane działanie |
| :--- | :--- | :--- |
| **Ścisła ACL z czyszczeniem SID** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Wyłączone dziedziczenie (`icacls /inheritance:r`), minimalne uprawnienia według zakresów oraz usuwanie rezydualnych jawnych wpisów ACE (`S-1-5-21-...`). |
| **Globalne blokady bez `Users`** | `fortress-health.ps1` | Oddzielne mutexy `Global\FortressStateLock`, `Global\FortressAnalyzer` i `Global\FortressSnortService` z DACL ograniczoną wyłącznie do `SYSTEM`/`Administrators`. |
| **Wielopoziomowy nadzór** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Stopniowany Watchdog v3.1 (120 s po NEWNYM, 75 s karencji Tor), analizator co 60 s, strażnik co 10 min oraz odzyskiwanie usług `sc failure`. |
| **Integralność SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Weryfikowalny manifest skryptów i binariów (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) oraz modeli ONNX/GGUF. |
| **Zapora przychodząca i Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Porty wewnętrzne (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) zamknięte od strony sieci zewnętrznej; atomowa tabela `inet fortress` z blokadą DoH IPv4/IPv6 w systemie Linux. |
