# 🏛️ Säkerhets-, Integritets- och Flerskikts-XDR-arkitektur (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Arkitektur- och Dataflödesdiagram (6 Lager)

```mermaid
flowchart TD
    subgraph Host ["💻 Lokal Värd Windows 11 / 10"]
        Apps["🌐 Webbläsare + Applikationer<br/>(Egen DoH och WebRTC inaktiverade)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Dynamiskt Jitter"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM-cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 AI-försvar + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 signaler · Baseline · HMAC-feedback"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA lazy · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Temporalgraf 900s + 8B LLM<br/>Foundation-Sec-8B + Djävulens advokat"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Övervakning och NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed Failsafe<br/>+ Analysator 1 min + Väktare 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 regler)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Övervakar och Reparerar| AGH
        Watchdog -.->|Övervakar och Reparerar| Snort
    end

    subgraph Anon ["🧅 Anonymitet och Anti-DPI"]
        Bridge["🔌 DoH/Tor-brygga (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekursiv Unbound (127.0.0.1:5335)<br/>Profil privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP-fragmentering · SNI-obfuskering"]
    end

    subgraph Net ["🌍 Externt Nätverk"]
        Upstreams["🔒 Quad9 + Cloudflare DoH via Tor<br/>eller DNSSEC-rotservrar"]
        Onion["🧅 .onion-nätverket"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI-larm via Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Grundläggande Designprinciper

### 1. Zero-Leak- och Fail-Closed-policy
- **EDNS Client Subnet (ECS) inaktiverat** och `Refuse ANY` aktiverat för att förhindra förstärkningsattacker och exponering av subnät.
- **Ren hantering av port `53`:** `IcsDnsEnabled=0` neutraliserar kapning från `SharedAccess` utan att modifiera signerade Windows-DLL-filer.
- **Perimetral WFP-blockering:** utgående blockering av UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` samt kända publika DoH-IP på `443`. I `failsafe-dns.ps1` gäller *fail-closed* som standard (`FAILSAFE_ALLOW_FAILOPEN=1` endast om operatören uttryckligen väljer öppen nödfallslösning).

### 2. Flerhoppsanonymisering och Växlingsbara DNS-profiler
- **Profil `tor` (standard):** `Applikation -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 huvud / Cloudflare reserv`. Bryggan validerar TLS, tar bort `User-Agent`, lägger till *EDNS0 Padding* enligt RFC 8467 i 128 B-block och roterar kretsar enligt RFC 1929 (`IsolateSOCKSAuth`) med reaktiv nedkylning. `.onion`-frågor går direkt till `127.0.0.1:5350`.
- **Profil `privacy` (rekursiv Unbound):** `Applikation -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> DNS-rot -> TLD -> Auktoritativ`. Validerar DNSSEC lokalt, tillämpar *QNAME Minimisation*, filtrerar privata IP-adresser (`private-address:` anti-rebinding) och eliminerar alla mellanliggande tredjepartsresolvrar.
- **Atomär växling:** `scripts/apply-dns-profile.ps1` skriver endast om blocket `FORTRESS-UPSTREAM`, validerar med `AdGuardHome.exe --check-config` och återställer automatiskt vid minsta fel.

### 3. Anti-DPI-kringgående och Webbläsarintegritet
- **GoodbyeDPI (`WinDivert64.sys`)** fragmenterar den initiala TLS-handskakningen och obfuskerar SNI mot statliga eller ISP-baserade brandväggar utan att störa Snorts Npcap-drivrutin.
- **`harden-browser-privacy.ps1`** inaktiverar inbyggd DoH i Chrome, Edge, Brave och Firefox via systempolicy, isolerar cookies och blockerar direkta WebRTC-läckor.
- **`harden-network-protocols.ps1`** stänger av LLMNR, NetBIOS över TCP/IP, WPAD och SMBv1 (reversibelt med `-Undo`).

---

## Lager för DNS-AI och Fortress XDR Local (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** extraherar 18 lokala signaler för varje domän, frågetyp (`TXT`/`NULL`/`ANY`), `NXDOMAIN`-kvot och svar: Shannon-entropi, ordlistebaserad DGA, nätfiske/IDN-homoglyfer, DNS-tunneling, Fast-Flux och tidsmässig beaconing.
- **`ai_dns_baseline.js` och `ai_dns_feedback.js`** upprätthåller lokala normalitetsprofiler och en granskningsbar tillåtelselista som respekteras före eskalering till XDR.
- **`ai_dns_guard.js`** anropar `POST http://127.0.0.1:18443/v1/analyze/dns` med 256-bitars Bearer-token, maskerar domäner utanför `AI_MODE=full` och lagrar cachen för utvärderade domäner uteslutande som lokalt saltade HMAC-hashvärden.

### 2. Fortress XDR Local (`fortress-xdr/src/`)
- **Snabba CPU-motorer (`xdr_engines.py`):** 4 ONNX-modeller (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) med obligatorisk SHA-256-verifiering (`xdr_integrity.py`), 400 Sigma-regler med OR/`|all`/`filter`-utvärdering samt en fördröjt laddad (lazy) YARA-motor som frigör minne efter 120 s inaktivitet.
- **Inbyggda live-sensorer:**
  - `xdr_sysmon.py`: inbyggd inkrementell läsning via `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) av Sysmon (ID 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security och System med noll PowerShell-underprocesser.
  - `xdr_ja4.py`: kontinuerligt strömmande TLS ClientHello-sensor (`tshark -l -n -Q`) med matning till grafen och detektion av skadliga fingeravtryck eller avsaknad av SNI.
  - `xdr_dns_bypass.py`: korsrefererar Sysmon ID 3 (nätverk) mot Sysmon ID 22 (DNS) och värdens `Dnscache` i ett 300 s-fönster (60 s deduplicering) för att upptäcka direkta anslutningar till publika IP-adresser utan föregående namnuppslagning.
  - `xdr_memscan.py`: passiv skrivskyddad skanning (`VirtualQueryEx`) kompatibel med HVCI/VBS som söker privata RWX/YARA-regioner i icke-JIT-processer.
- **Korrelation och LLM-konsensus (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** riktad temporalgraf på 900 s med anti-FP-deduplicering; endast vid högsignalhot startas `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`) vid behov, ställer specialisten mot **Djävulens advokat**, städar kvarlämnade processer automatiskt vid start och avlastar GPU:n till **0 MiB VRAM** efter 60 s inaktivitet.

---

## Passiv Nätverks-IDS (Snort 2.9.20 Win64 — 76 Regler)

- **Icke-påträngande insamling (`scripts/setup-snort.ps1`):** Snort lyssnar i passivt läge på det fysiska nätverkskortet via **Npcap** (`AdminOnly=1`, `checksum_mode: none`) i samexistens med `WinDivert`.
- **Täckning (`config/local.rules`, 76 regler `SID 1000001`–`1000133`):** övervakade HTTP/DNS/SNI-domäner, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP/SMB brute force, DNS-läckor `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **direkt DoH TCP/UDP `443` och SNI**, överstora DNS-frågor (tunneling), `.onion`-läckor, moderna C2-portar (Cobalt Strike/Sliver/IRC), lateral rörelse (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) och lokal nätverksupptäckt (mDNS/LLMNR/NBT-NS/WPAD).
- **Fail-closed-aviseringar och matning till XDR:** `snort-notify.ps1` körs under `LOCAL SERVICE` (`S-1-5-19`), läser DPAPI-krypterade inloggningsuppgifter (`C:\Snort\etc\notify.env`), sanerar interna IP-adresser och skickar via Tor SOCKS5 utan tyst fallback; parallellt matar `xdr_snort.py` in `alert.ids` i Fortress XDR-grafen.

---

## Lager för Manipulationsskydd och Självläkning

| Kontroll | Skript | Verifierad mekanism |
| :--- | :--- | :--- |
| **Strikt ACL med SID-rensning** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Inaktiverat arv (`icacls /inheritance:r`), minimala behörigheter per omfång och rensning av kvarvarande explicita ACE:er (`S-1-5-21-...`). |
| **Globala lås utan `Users`** | `fortress-health.ps1` | Separata mutex `Global\FortressStateLock`, `Global\FortressAnalyzer` och `Global\FortressSnortService` med exklusiv DACL för `SYSTEM`/`Administrators`. |
| **Övervakning i flera nivåer** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Stegvis Watchdog v3.1 (120 s efter NEWNYM, 75 s respittid för Tor), analysator var 60:e s, väktare var 10:e minut och återhämtning via `sc failure`. |
| **Integritet SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Verifierbart manifest över skript och binärer (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + ONNX/GGUF-modeller. |
| **Inkommande Brandvägg och Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Interna portar (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) stängda utifrån; atomär `inet fortress`-tabell med IPv4/IPv6-DoH-blockering i Linux. |
