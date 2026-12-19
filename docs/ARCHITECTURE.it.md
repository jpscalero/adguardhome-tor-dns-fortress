# 🏛️ Architettura di sicurezza e privacy multilivello

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Diagramma di flusso dei dati

```mermaid
flowchart TD
    subgraph Host ["💻 Host locale (Windows 11)"]
        Browser["🌐 Browser (Brave / Chrome / Firefox)"]
        Decoy["🎲 Rumore DNS esca (decoy_dns.js)"]
        Apps["📦 Applicazioni di sistema"]

        Browser -->|Richiesta UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter del traffico esca 20-55 s| AGH
        Apps -->|Richiesta UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Moduli di difesa locale"]
            Centinela["🤖 Sentinella IA (ai_dns_guard.js)<br/>• Entropia DGA di Shannon<br/>• Rilevamento beacon C2<br/>• Iniezione di regole NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Scansioni Nmap, SSH, RDP<br/>• Perdite DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Watchdog auto-riparante (watchdog.ps1)<br/>• Monitoraggio servizi (Tor, AGH, GDPI, SnortIDS)<br/>• Arbitrato della porta 53"]
            Cache["⚡ Cache RAM ottimistica<br/>• 32 MB di RAM (~100k voci)<br/>• TTL ottimistico 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitora e ripara automaticamente| AGH
        Watchdog -.->|Monitora e ripara automaticamente| TorProxy
        Watchdog -.->|Monitora e ripara automaticamente| GDPI
        Watchdog -.->|Monitora e ripara automaticamente| Snort
        Snort -->|Avvisi DPAPI via SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Livello anti-ispezione (spazio kernel)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Segmentazione TCP dei pacchetti SNI<br/>• Header Host falso<br/>• Offuscamento SNI"]
    end

    subgraph AnonymityLayer ["🧅 Livello di anonimizzazione (rete Tor)"]
        DoHBridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Gateway Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Resolver DNS nativo Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Rete esterna (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 principale + backup Cloudflare via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + DNSSEC convalidato"]
        OnionNet["🧅 Rete Tor (servizi nascosti .onion)"]
    end

    AGH -->|Loopback DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Richieste .onion| OnionDNS
    TorProxy -->|Tunnel cifrato a 3 salti| Resolvers
    OnionDNS --> OnionNet
```

---

## Principi fondamentali del progetto

### 1. Resistenza alle fughe (politica zero fuga)
* **EDNS Client Subnet (ECS) disattivato**: né il tuo IP pubblico né la subnet del tuo ISP vengono trasmessi nelle intestazioni DNS ai server di destinazione.
* **Blocco AAAA forzato**: in ambienti dove il provider o la VPN non ha un tunnel IPv6 completo, le richieste IPv6 vengono annullate subito per evitare aggiramenti di richieste DNS non instradate.
* **Refuse ANY**: le richieste di tipo `ANY` vengono rifiutate automaticamente per evitare amplificazione DNS e riconoscimento dell'infrastruttura.

### 2. Anonimizzazione multi-salto
* Nessun resolver DNS upstream conosce l'IP reale dell'utente. Tutti i pacchetti DoH passano nel circuito Tor (3 salti: Entry Guard -> Middle Relay -> Exit Relay).
* Le richieste verso server svizzeri e austriaci girano in modalità **Parallelo competitivo** (`parallel`), accettando la risposta verificata crittograficamente più veloce (DNSSEC).

### 3. Evasione dell'ispezione profonda (anti-DPI)
* **GoodbyeDPI** lavora a livello di pacchetto nel kernel di Windows tramite `WinDivert`. Frammenta l'handshake TLS iniziale e inserisce pacchetti SNI sfalsati per neutralizzare qualsiasi firewall statale, aziendale o dell'ISP che tenti di registrare le richieste o bloccare siti.

### 4. Intelligenza artificiale sentinella e traffico esca
* **`ai_dns_guard.js`**: ispeziona di continuo il registro delle richieste in memoria. Calcola l'entropia di Shannon per rilevare domini DGA (tipici del malware) e analizza la deviazione standard degli intervalli temporali per neutralizzare i beacon periodici dei trojan C2.
* **`decoy_dns.js`**: invia periodicamente richieste verso domini accademici, culturali e open source con jitter casuale per contrastare l'analisi dei profili di navigazione e la correlazione temporale del traffico.

---

## Profilo ricorsivo proprio (fase 5)

Il profilo predefinito (`tor`) usa un ponte locale così AdGuard Home non apre
connessioni DNS dirette:

```text
Applicazione -> 127.0.0.1:53 (AdGuard Home)
             -> 127.0.0.1:5336 (doh-tor-bridge.js)
             -> 127.0.0.1:9050 (Tor SOCKS5)
             -> 9.9.9.9:443 (Quad9 DoH primario) / 1.1.1.1:443 (riserva)
```

* `http_proxy` copre solo il client HTTP di AdGuard (liste, aggiornamenti);
  `dnsproxy` non supporta `socks5://` negli upstream. È il ponte a parlare con
  Tor; AdGuard usa solo loopback.
* Il ponte valida il certificato TLS (`dns.quad9.net` / `cloudflare-dns.com`),
  inoltra il bit DO, aggiunge *EDNS0 Padding* RFC 8467 e non risolve nomi fuori
  da Tor. `.onion` resta su `127.0.0.1:5350`.
* Senza riserva diretta: se il ponte cade, il DNS fallisce chiuso. Il watchdog e
  l'attività `AdGuardHome_Fortress_DoHBridge` lo rilanciano.

Il profilo `privacy` chiude la dipendenza da Quad9:

```text
Applicazione -> 127.0.0.1:53 (AdGuard Home)
             -> 127.0.0.1:5335 (Unbound ricorsivo)
             -> radice DNS -> TLD -> autoritativo
```

* **Unbound** ascolta solo su loopback, valida DNSSEC dalla radice, applica
  qname minimisation e non scrive il registro delle richieste.
* **Senza terze parti**: nessun resolver intermedio vede lo schema; solo i server
  autoritativi di ogni dominio, che fa parte della normale risoluzione Internet.
* **Costo**: più latenza a freddo (più richieste per ogni nuovo nome) e
  dipendenza dall'uscita 53/UDP. La cache di AdGuard Home assorbe ancora le
  richieste ripetute.
* **Commutazione**: `scripts/apply-dns-profile.ps1` riscrive solo il blocco
  `FORTRESS-UPSTREAM`, valida con `AdGuardHome.exe --check-config` e annulla se
  qualcosa fallisce. `-Profile tor` torna al ponte DoH; `-Profile privacy` usa
  Unbound su 5335.

## Livello anti-manipolazione

La fortezza presume che il computer possa essere compromesso da malware
opportunista, non da un attaccante con pieno controllo del kernel:

| Controllo | Script | Effetto |
|---|---|---|
| ACL di sola lettura | `protect-fortress.ps1` | Gli utenti non scrivono script, launcher o configurazione |
| Recupero dei servizi | `protect-fortress.ps1` | `sc failure` riavvia AdGuardHome, tor, GoodbyeDPI e unbound |
| Watchdog con ripetizione | `install_fortress.ps1` | Se lo terminano, l'Utilità di pianificazione lo rilancia in ≤ 5 min |
| Guardiano | `watchdog-guard.ps1` | Ogni 10 min ripara heartbeat, servizi, regole e hash |
| Integrità | `integrity-check.ps1` | Manifesto SHA256 e copia base ripristinabile |
| Firewall in ingresso | `protect-fortress.ps1` | Pannello, SOCKS, controllo, DNSPort e Unbound chiusi verso l'esterno |

Nessun controllo locale ferma un amministratore malevolo con accesso fisico;
servono a togliere le vie banali e a lasciare traccia in `guard.log`.


## Rafforzamento di rete e Tor (2.1.0)

| Componente | Script | Funzione e salvaguardie |
|---|---|---|
| Ponti Tor assistiti | `scripts/tor-bridges.ps1` | Legge `ControlPort 9051` (migrabile con `-EnsureControl`) o errori di uscita persistenti (`firstFailureAt`); applica `snowflake`/`obfs4` solo dopo `tor.exe --verify-config` e copia `.bak-bridges-*`. |
| Rotazione verificata | `scripts/rotate-upstream.ps1` | Prova risoluzione e bit DNSSEC `AD` su `5336`/`5350`/`5335` (limitato a `5335` in `privacy`), valida invarianti YAML + `--check-config` e annulla se la porta `53` fallisce. Opt-in (`UPSTREAM_ROTATION=1`). |
| Avvisi esterni opt-in | `scripts/fortress-alerts.ps1` | Invia solo macchina, livello, codice, messaggio fisso e ora UTC via `ntfy` (`https://` o loopback) o Telegram (TLS 1.2+), con rate-limit `ALERT_MIN_INTERVAL`. Senza richieste DNS. |
| Anti-fuga Linux | `scripts/linux/nftables-fortress.sh` | Tabella isolata `inet fortress` con UID numerico di Tor (`--tor-uid N`), `--dry-run` e `--check` (`nft --check -f`), senza modificare `/etc/nftables.conf` automaticamente. |

## IDS di rete passivo (Snort 2.9.x Win64)

Come livello opzionale di visibilità perimetrale su Windows 11
(`scripts/setup-snort.ps1`), **Snort 2.9.x Win64** cattura in modalità passiva
sull'interfaccia fisica LAN tramite **Npcap** (`LoopbackSupport=1`), senza
conflitto con `WinDivert` (GoodbyeDPI) e senza toccare la porta `53`:

- **Regole locali (`config/local.rules`, 27 regole `SID 1000001`–`1000081`)**:
  rilevano accesso a domini monitorati, ping ICMP in LAN, scan Nmap
  (SYN/FIN/XMAS/NULL/Payload), tentativi SSH (`:22`) e RDP (`:3389`), fughe DNS
  (`:53`) o DoT (`:853`) fuori da AdGuard/Tor, traffico di scoperta locale
  (mDNS/LLMNR/NBT-NS) e attacchi WPAD.
- **Persistenza e rotazione**: servizio `SnortIDS` via NSSM
  (`AppDirectory=C:\Snort\bin`, dipendenza `npcap`), supervisionato da
  `watchdog.ps1` e ruotato automaticamente con `scripts/snort-logrotate.ps1`.
- **Notifiche push private (`scripts/snort-notify.ps1`)**: controlla
  `C:\Snort\log\alert.ids` come account di minimo privilegio (`S-1-5-19`),
  protegge URL/token `ntfy` ad alta entropia con **DPAPI** di Windows
  (`C:\Snort\etc\notify.env`), ripulisce IP interni IPv4/IPv6, applica
  *rate-limit* con raggruppamento delle raffiche e invia preferibilmente via Tor
  SOCKS5 (`127.0.0.1:9050`).
- **Controllo e ripristino**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` e
  `revert_snort.ps1` (dettagli in
  [SNORT_WINDOWS_INTEGRATION.it.md](../SNORT_WINDOWS_INTEGRATION.it.md)).
