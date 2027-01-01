# 🏛️ Architettura di Sicurezza, Privacy e XDR Multilivello (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagramma dell'Architettura e del Flusso Dati (6 Livelli)

```mermaid
flowchart TD
    subgraph Host ["💻 Host Locale Windows 11 / 10"]
        Apps["🌐 Browser + Applicazioni<br/>(DoH nativo e WebRTC disattivati)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + Jitter Dinamico"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 Difesa IA + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 feature · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · YARA lazy · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 vs 22) + Memscan RWX"]
            Graph["🕸️ Grafo Temporale 900s + LLM 8B<br/>Foundation-Sec-8B + Avvocato del Diavolo"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Supervisione e NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analizzatore 1 min + Guardiano 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 regole)<br/>DoH Bypass · Tunneling · C2 · Laterale · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervisiona e Ripara| AGH
        Watchdog -.->|Supervisiona e Ripara| Snort
    end

    subgraph Anon ["🧅 Anonimato e Anti-DPI"]
        Bridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Ricorsivo (127.0.0.1:5335)<br/>Profilo privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Frammentazione TCP · Offuscamento SNI"]
    end

    subgraph Net ["🌍 Rete Esterna"]
        Upstreams["🔒 Quad9 + Cloudflare DoH via Tor<br/>o Server Root DNSSEC"]
        Onion["🧅 Rete .onion"]
    end

    AGH -->|Profilo tor| Bridge
    AGH -->|Profilo privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Notifiche DPAPI via Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Principi Fondamentali di Progettazione

### 1. Politica Zero-Leak e Fail-Closed
- **EDNS Client Subnet (ECS) disattivato** e `Refuse ANY` attivo per impedire amplificazione ed esposizione della sottorete.
- **Arbitraggio pulito della porta `53`:** `IcsDnsEnabled=0` neutralizza il dirottamento di `SharedAccess` senza manipolare DLL firmate di Windows.
- **Blocco perimetrale WFP:** chiusura in uscita di UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IP DoH pubblici noti sulla `443`. In `failsafe-dns.ps1` il comportamento è *fail-closed* per impostazione predefinita (`FAILSAFE_ALLOW_FAILOPEN=1` solo se l'operatore opta esplicitamente per un fallback aperto).

### 2. Anonimizzazione Multi-Hop e Profili DNS Commutabili
- **Profilo `tor` (predefinito):** `Applicazione -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 principale / Cloudflare backup`. Il ponte valida TLS, rimuove `User-Agent`, applica *EDNS0 Padding* RFC 8467 in blocchi da 128 B e ruota i circuiti RFC 1929 (`IsolateSOCKSAuth`) con cooldown reattivo. Le query `.onion` vengono instradate direttamente verso `127.0.0.1:5350`.
- **Profilo `privacy` (Unbound ricorsivo):** `Applicazione -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> Root DNS -> TLD -> Autoritativo`. Valida DNSSEC localmente, applica *QNAME Minimisation*, filtra gli IP privati (`private-address:` anti-rebinding) ed elimina qualsiasi risolutore intermedio di terze parti.
- **Commutazione atomica:** `scripts/apply-dns-profile.ps1` riscrive unicamente il blocco `FORTRESS-UPSTREAM`, convalida con `AdGuardHome.exe --check-config` ed esegue rollback automatico in caso di errore.

### 3. Evasione Anti-DPI e Privacy del Browser
- **GoodbyeDPI (`WinDivert64.sys`)** frammenta l'handshake TLS iniziale e offusca lo SNI contro firewall statali o degli ISP senza interferire con il driver Npcap di Snort.
- **`harden-browser-privacy.ps1`** disattiva il DoH integrato di Chrome, Edge, Brave e Firefox mediante policy di sistema, isola i cookie e blocca le fughe WebRTC dirette.
- **`harden-network-protocols.ps1`** disattiva LLMNR, NetBIOS su TCP/IP, WPAD e SMBv1 (reversibile con `-Undo`).

---

## Livello di Intelligenza Artificiale DNS e Fortress XDR Locale (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** estrae 18 segnali locali su ciascun dominio, tipo di query (`TXT`/`NULL`/`ANY`), rapporto `NXDOMAIN` e risposte: entropia di Shannon, DGA da dizionario, phishing/omoglifi IDN, DNS tunneling, Fast-Flux e beaconing temporale.
- **`ai_dns_baseline.js` e `ai_dns_feedback.js`** mantengono profili locali di normalità e una allowlist verificabile rispettata prima di inoltrare all'XDR.
- **`ai_dns_guard.js`** interroga `POST http://127.0.0.1:18443/v1/analyze/dns` con token Bearer a 256 bit, oscura i domini fuori da `AI_MODE=full` e memorizza la cache dei domini valutati esclusivamente come hash HMAC con sale locale.

### 2. Fortress XDR Locale (`fortress-xdr/src/`)
- **Motori veloci su CPU (`xdr_engines.py`):** 4 modelli ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) con verifica SHA-256 obbligatoria (`xdr_integrity.py`), 400 regole Sigma con valutazione OR/`|all`/`filter` e motore YARA a caricamento lazy che rilascia la memoria dopo 120 s di inutilizzo.
- **Sensori nativi dal vivo:**
  - `xdr_sysmon.py`: lettura incrementale nativa tramite `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) su Sysmon (ID 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security e System con zero sottoprocessi PowerShell.
  - `xdr_ja4.py`: sensore TLS ClientHello in streaming continuo (`tshark -l -n -Q`) con alimentazione del grafo e rilevamento di impronte malevole o prive di SNI.
  - `xdr_dns_bypass.py`: incrocia Sysmon ID 3 (rete) con Sysmon ID 22 (DNS) e cache dell'host `Dnscache` su finestra di 300 s (deduplicazione 60 s) per rilevare connessioni dirette a IP pubblici senza risoluzione precedente.
  - `xdr_memscan.py`: scansione passiva in sola lettura (`VirtualQueryEx`) compatibile con HVCI/VBS alla ricerca di regioni private RWX/YARA in processi non JIT.
- **Correlazione e consenso LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** grafo diretto temporale di 900 s con deduplicazione anti-FP; solo dinanzi a minacce ad alto segnale avvia su richiesta `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), contrappone lo specialista all'**Avvocato del Diavolo**, rimuove automaticamente eventuali processi orfani all'avvio e scarica la GPU a **0 MiB VRAM** dopo 60 s di inattività.

---

## IDS Passivo di Rete (Snort 2.9.20 Win64 — 76 Regole)

- **Cattura non intrusiva (`scripts/setup-snort.ps1`):** Snort ascolta in modalità passiva sulla scheda NIC fisica tramite **Npcap** (`AdminOnly=1`, `checksum_mode: none`), coesistendo con `WinDivert`.
- **Copertura (`config/local.rules`, 76 regole `SID 1000001`–`1000133`):** domini monitorati HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), forza bruta SSH/RDP/SMB, fughe DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH diretto TCP/UDP `443` e SNI**, query DNS sovradimensionate (tunneling), fughe `.onion`, porte C2 moderne (Cobalt Strike/Sliver/IRC), movimento laterale (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) e scoperta LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Notifiche fail-closed e flusso verso XDR:** `snort-notify.ps1` gira sotto `LOCAL SERVICE` (`S-1-5-19`), legge credenziali cifrate con DPAPI (`C:\Snort\etc\notify.env`), sanifica gli IP interni e invia tramite Tor SOCKS5 senza fallback silenzioso; in parallelo `xdr_snort.py` acquisisce `alert.ids` nel grafo di Fortress XDR.

---

## Livello Anti-Manomissione e Autoriparazione

| Controllo | Script | Meccanismo verificato |
| :--- | :--- | :--- |
| **ACL rigorosa con pulizia dei SID** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Ereditarietà disattivata (`icacls /inheritance:r`), permessi minimi per ambiti e rimozione degli ACE espliciti residui (`S-1-5-21-...`). |
| **Lock globali senza `Users`** | `fortress-health.ps1` | Mutex separati `Global\FortressStateLock`, `Global\FortressAnalyzer` e `Global\FortressSnortService` con DACL esclusiva `SYSTEM`/`Administrators`. |
| **Supervisione multilivello** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Watchdog v3.1 scaglionato (120 s post-NEWNYM, finestra di grazia Tor 75 s), analizzatore ogni 60 s, guardiano ogni 10 min e ripristino `sc failure`. |
| **Integrità SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Manifest verificabile di script e binari (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + modelli ONNX/GGUF. |
| **Firewall in ingresso e Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Porte interne (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) chiuse verso l'esterno; tabella `inet fortress` atomica con blocco DoH IPv4/IPv6 su Linux. |
