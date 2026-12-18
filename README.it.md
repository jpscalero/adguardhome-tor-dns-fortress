# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versione attuale: 2.2.3** — Integrazione nativa passiva di **Snort 2.9.x Win64 IDS** (`setup-snort.ps1`, avvisi `ntfy` cifrati con DPAPI instradati via Tor, supervisione `watchdog.ps1`, `COMPROBAR_SNORT.cmd` e `revert_snort.ps1`), basata sulla `2.2.2` e sulla [Roadmap 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.it.md).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Architettura di Massima Privacy ed Evasione Anti-Censura per Windows 11 / 10:**  
> Un server DNS locale **AdGuard Home** ultra-blindato, interamente canalizzato attraverso **Tor SOCKS5**, con evasione **GoodbyeDPI**, una **sentinella IA in tempo reale**, un **generatore di traffico esca** e un **watchdog autoriparante**.

> [!TIP]
> 🔰 **Non hai mai usato GitHub o PowerShell prima d'ora?**
>
> Segui la **[guida all'installazione facile per principianti](docs/INSTALACION-FACIL.it.md)**.
> Ti indica cosa scaricare, dove estrarlo e quale pulsante premere in ogni
> passaggio; alla fine devi solo fare doppio clic su `INSTALAR.cmd`. Non è richiesta
> alcuna conoscenza di programmazione.

---

## 🏛️ Diagramma dell'architettura

> 📖 *Per il modello di minaccia dettagliato e la progettazione formale della sicurezza, consulta [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.it.md) e la [Wiki Ufficiale](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.it).*

```mermaid
flowchart TD
    subgraph Host ["💻 Host Locale (Windows 11)"]
        Browser["🌐 Browser (Brave / Chrome / Firefox)"]
        Decoy["🎲 Rumore DNS Esca (decoy_dns.js)"]
        Apps["📦 Applicazioni di Sistema"]
        
        Browser -->|Richiesta DNS UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter Traffico Esca| AGH
        Apps -->|Richiesta DNS UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Moduli di Difesa Locale"]
            Centinela["🤖 Sentinella IA (ai_dns_guard.js)<br/>• Analisi Entropia DGA<br/>• Rilevamento Beacon C2"]
            Watchdog["🐕 Watchdog Autoriparante (watchdog.ps1)<br/>• Supervisione Servizi<br/>• Arbitraggio Porta 53"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Rilevamento Passivo LAN &amp; Leak<br/>• Avvisi ntfy/Tor con Rate-Limit"]
            Cache["⚡ Cache Ottimistica RAM (32MB / 100k+ domini)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitora e Ripara| AGH
        Watchdog -.->|Monitora e Ripara| TorProxy
        Watchdog -.->|Monitora e Ripara| GDPI
        Watchdog -.->|Monitora e Ripara| Snort
    end

    subgraph EvasionLayer ["🛡️ Livello Anti-Ispezione (GoodbyeDPI)"]
        GDPI["⚡ Driver WinDivert<br/>• Segmentazione TCP<br/>• Header Host Fittizio<br/>• Offuscamento SNI"]
    end

    subgraph AnonymityLayer ["🧅 Livello di Anonimizzazione (Tor)"]
        DoHBridge["🔌 Bridge DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Servizio Tor (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Risolutore DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Rete Esterna (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primario + Cloudflare fallback via Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare fallback)<br/>• EDNS0 Padding + DNSSEC validato"]
        OnionNet["🧅 Rete Tor (Servizi Nascosti .onion)"]
    end

    AGH -->|Loopback DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Query .onion| OnionDNS
    TorProxy -->|Tunnel Cifrato a 3 Hop| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Funzionalità principali

| Modulo | Funzione e vantaggio |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 completo** | AdGuard Home non comunica mai direttamente con Internet: utilizza il DNSPort di Tor `127.0.0.1:5350` (consigliato) o il bridge locale `127.0.0.1:5336` come upstream. Il tuo ISP non vede né i domini né il risolutore. |
| **📈 Analizzatore in tempo reale** | `fortress-analyzer.ps1` controlla ogni minuto servizi, DNS UDP/TCP, Tor, schede di rete, regole anti-leak, CPU/RAM/disco e leak diretti. Ripara servizi, DNS, firewall e upstream; dopo due errori riavvia AdGuard. Stato in `data/analyzer-state.json`, eventi in `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH via Tor** | Il bridge usa Quad9 come primario (`9.9.9.9`/`149.112.112.112`) con fallback su Cloudflare (`1.1.1.1`/`1.0.0.1`), valida TLS, aggiunge EDNS0 Padding RFC 8467 e inoltra il bit DO (`DOH_UPSTREAMS` configurabile). |
| **⚡ Cache ottimistica ad alta velocità** | 32 MB di RAM per oltre 100.000 domini. Risposte istantanee a 0 ms per i domini ricorrenti, aggiornate in background senza latenza percepibile dall'utente. |
| **🛡️ Evasione DPI (GoodbyeDPI)** | Segmentazione a livello kernel dei pacchetti TCP e offuscamento SNI per aggirare firewall governativi, deep packet inspection (DPI) degli ISP e censura. |
| **🛠️ Fix nativo porta 53 per Windows 11** | Include lo script di arbitraggio che neutralizza il dirottamento della porta `0.0.0.0:53 UDP` da parte del servizio `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinella IA in tempo reale** | Script Node.js che analizza il log delle query in tempo reale, calcola l'entropia di Shannon (rilevamento malware DGA) e vigila su beacon C2 periodici. |
| **🎲 Generatore di traffico esca** | Inietta rumore statistico e query casuali con jitter verso siti neutrali e accademici per impedire la profilazione delle abitudini di navigazione. |
| **🐕 Watchdog autoriparante** | Servizio supervisore in background che controlla lo stato di Tor, AdGuard Home e GoodbyeDPI, riavviandoli automaticamente in caso di guasto. |
| **🌱 Risolutore ricorsivo proprio (Unbound)** | Profilo `privacy`: risolve dalla root con validazione DNSSEC locale, senza delegare né a Quad9 né a Cloudflare. Nessuna terza parte vede il pattern delle query. |
| **🔐 Livello anti-manomissione** | ACL in sola lettura, ripristino automatico dei servizi, watchdog ripetuto ogni 5 min, guardiano ogni 10 min e un manifest SHA256 degli script. |
| **🕵️ Privacy del browser** | Firefox con fingerprint uniforme (fuso orario UTC, locale en-US) e cookie isolati; Chrome/Edge senza cookie di terze parti né WebRTC diretto. |
| **🔗 Hardening dei protocolli locali** | Disabilita LLMNR, NetBIOS su TCP/IP, WPAD e SMBv1 (server e client), chiudendo gli attacchi di name poisoning e NTLM relay sulla LAN. Reversibile con `-Undo`. |
| **🪟 Profili per edizione di Windows** | Rileva Home, Pro, Education o Enterprise e applica solo l'hardening supportato da quell'edizione, senza compromettere il core DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opzionale)** | Ispezione passiva della LAN in `C:\Snort` tramite Npcap in coesistenza con WinDivert (`scripts/setup-snort.ps1`), 27 regole locali (`config/local.rules`), avvisi `ntfy` cifrati con DPAPI instradati via Tor (`scripts/snort-notify.ps1`), verificatore 1-clic (`COMPROBAR_SNORT.cmd`) e rollback (`revert_snort.ps1`). |

---

## 🪟 Compatibilità per edizione di Windows ed Ethernet

L'installer rileva l'edizione reale del sistema e adatta l'hardening:

| Edizione | Profilo | Cosa aggiunge rispetto al core |
|---|---|---|
| **Home** | Base | Solo il core DNS/Tor/firewall/failsafe/watchdog. |
| **Pro** | Avanzato | Logging del firewall, logging del Client DNS, audit di Defender (ASR/NP/CFA), App Control, BitLocker e report in sola lettura per Hyper-V/Sandbox. |
| **Education** | Education | Tutto ciò che è in Pro più AppLocker, Credential Guard e Application Guard, in sola lettura. |
| **Enterprise** | Enterprise | Tutto ciò che è in Education più il report consolidato `edition-hardening.report.json`. |

Regola dell'edizione reale: una macchina Home non può eseguire moduli Pro, Education o Enterprise, e una Pro non può eseguire quelli Education/Enterprise, nemmeno forzando `-Edition` manualmente (il profilo viene ridimensionato e viene mostrato un avviso).

**Funziona su Ethernet e Wi-Fi?** Sì. L'installer e il failsafe impostano IPv4 `127.0.0.1` su tutte le schede non-loopback dotate di IP, comprese quelle Wi-Fi, virtuali e disconnesse. Anche IPv6 `::1` viene applicato quando lo stack IPv6 è abilitato; su questa macchina è disabilitato da policy (`DisabledComponents=255`), quindi non c'è alcun indirizzo IPv6 da configurare e nessun leak tramite quel protocollo. Il firewall blocca per porta (non per interfaccia) e AdGuard/Tor restano in ascolto su loopback. Verifica i casi speciali come VPN che forzano il proprio DNS, reti solo IPv6 o captive portal. La matrice completa, i comandi di verifica e questi casi si trovano in **[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.it.md)** e la modifica DNS IPv4/IPv6 in **[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.it.md)**.

---

## 🚀 Distribuzione rapida (1 clic)

> 🔰 **Prima volta qui?** Usa la **[guida all'installazione facile](docs/INSTALACION-FACIL.it.md)**.
> Scarica lo ZIP del repository, estrailo in `C:\fortaleza` e fai doppio clic su
> `INSTALAR.cmd`. La guida spiega anche come installare AdGuard Home, Tor e
> GoodbyeDPI passo dopo passo.

### Installazione facile (Windows, senza console)

1. Scarica il repository con **Code → Download ZIP** ed estrailo in
   `C:\fortaleza`.
2. Installa AdGuard Home e completa la sua procedura guidata (crea utente e password).
3. Estrai Tor in `C:\Tor` e, facoltativamente, GoodbyeDPI in `C:\GoodbyeDPI`.
4. Fai doppio clic su `INSTALAR.cmd` e segui le istruzioni.

Per verificare lo stato in qualsiasi momento, fai doppio clic su `COMPROBAR.cmd`.
Per annullare le modifiche, fai doppio clic su `DESINSTALAR.cmd`.

### Prerequisiti
1. **Windows 11 o 10 (64-bit)** con PowerShell 5.1 o PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installato o estratto in `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installato come servizio (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installato come servizio (`service_install_russia_blacklist.cmd` o simile).
5. [Node.js](https://nodejs.org/) (opzionale ma consigliato per la Sentinella IA e il Traffico Esca).

### Installazione automatizzata

> **Su una macchina nuova**, usa `INSTALAR.cmd` (o la guida facile): questo installer
> avanzato presuppone che AdGuard Home abbia già un amministratore creato nella sua
> procedura guidata e non genera l'hash della password autonomamente.

Apri una console PowerShell come **Amministratore** ed esegui:

```powershell
# Clona o scarica il repository
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Esegui l'installer automatizzato
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

L'installer:
* Neutralizza il dirottamento della porta 53 su Windows 11.
* Associa AdGuard Home esclusivamente a `127.0.0.1:53` (e `::1:53` se IPv6 è abilitato).
* Copia il modello di configurazione blindato `AdGuardHome.template.yaml` se non esiste una configurazione precedente.
* Indirizza ogni scheda non-loopback con un IP verso `127.0.0.1`; aggiunge `::1` solo se lo stack IPv6 è abilitato.
* Rileva Windows Home/Pro/Education/Enterprise e applica l'hardening consentito da ciascuna edizione.
* Applica il profilo DNS scelto (`-Profile tor|speed|censorship|privacy`); `tor` registra il bridge DoH/Tor e `privacy` distribuisce Unbound ricorsivo.
* Uniforma il fingerprint del browser e isola i cookie (`harden-browser-privacy.ps1`).
* Disabilita LLMNR, NetBIOS su TCP/IP, WPAD e SMBv1 (`harden-network-protocols.ps1`).
* Blinda script, servizi e attività contro le manomissioni (`protect-fortress.ps1`).
* Registra il Watchdog con ripetizione ogni 5 minuti, l'analizzatore ogni minuto e il suo guardiano ogni 10.
* Esegue la suite di verifica a 28 controlli (e facoltativamente integra Snort IDS con `-IncludeSnort` o `scripts\setup-snort.ps1`).

Profilo ricorsivo proprio (opzionale, consigliato per la massima privacy):

```powershell
# Lo ZIP ufficiale di Unbound viene scaricato separatamente e se ne verifica lo SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Ritorno al profilo DoH su Tor (bridge locale 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

L'installer accetta anche `-Profile tor|speed|privacy|censorship`; se scegli `privacy` senza aver distribuito Unbound, avvisa e utilizza `tor`.

---

## 🧪 Verifica e diagnostica

Per verificare in qualsiasi momento che la fortezza sia attiva al 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Output previsto:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzato
   Hardening edizione: 7 modulo(i), 0 avviso(i)

[1] Porta 53 UDP associata esclusivamente ad AdGuard Home... OK
[2] Tunnel Tor SOCKS5 in ascolto e uscita anonima (127.0.0.1:9050)... OK
[3] Porta DNS nativa di Tor in ascolto (UDP 127.0.0.1:5350)... OK
[4] Risoluzione DNS locale su 127.0.0.1:53 (github.com)... (159ms) OK
[5] Risoluzione nativa di domini Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Blocco attivo di telemetria e domini a rischio (NXDOMAIN)... OK
[7] Servizio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Sentinella IA per rilevamento DGA/C2 (ai_dns_guard.js)... OK
[9] Generatore di traffico esca anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralizzazione del dirottamento porta 53 (SharedAccess/ICS)... OK
[11] Permessi di config\.env limitati (nessun Users/AppContainer)... OK
[12] Regole anti-leak DoT 853 e mDNS 5353 attive... OK
[13] Heartbeat recente del watchdog (< 120 s)... OK
[14] Attività pianificata failsafe registrata... OK
[15] DoH del browser disabilitato da policy (Chrome/Edge)... OK
[16] Integrità del binario AdGuardHome (hash registrato)... OK
[17] DNS reale di Windows punta alla fortezza su IPv4 (IPv6 ::1 se abilitato)... OK
[18] Profilo DNS attivo (bridge DoH/Tor o Unbound)... OK
[19] Watchdog con ripetizione e guardiano anti-manomissione registrati... OK
[20] Directory protetta e servizi con ripristino automatico... OK
[21] Integrità degli script e porte sensibili chiuse verso l'esterno... OK
[22] LLMNR, NetBIOS, WPAD e SMBv1 disabilitati (rete locale)... OK
[23] Upstream DNS sicuro e AdGuard senza connessioni DNS dirette... OK
[24] Profilo privacy senza risolutore di terze parti nel percorso... OK
[25] Avvisi esterni opt-in (ntfy/Telegram) senza dati sulle query... OK
[26] Tor con uscita diretta o bridge obfs4/snowflake... OK
[27] Rotazione upstream verificata con deriva zero... OK
[28] Hardening v2.2 (ControlPort autenticato, DoQ 853/UDP, IP DoH)... OK

==========================================================
   ✅ TUTTI I TEST SUPERATI (28/28): FORTEZZA 100% ATTIVA
==========================================================
```

Per verificare anche **Snort IDS** in 1 clic: fai doppio clic su `COMPROBAR_SNORT.cmd` (oppure esegui `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Per avere una prova indipendente (senza affidarsi solo ai controlli interni) che non ci siano leak DNS, blocchi fittizi o illusioni da cache obsoleta — inclusi test negativi verso `8.8.8.8`/`853`, DNSSEC non valido (`dnssec-failed.org`), verifica dell'uscita Tor in tempo reale, crescita dei pacchetti in `alert.ids` e controlli SHA-256 — consulta [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.it.md).

---

## 📈 Analizzatore in tempo reale

L'installer registra `AdGuardHome_Fortress_Analyzer`, che esegue un ciclo ogni minuto. L'analizzatore controlla i servizi `AdGuardHome`, `tor` e `GoodbyeDPI`, il DNS reale su UDP e TCP, il DNSPort 5350, il bridge 5336 solo se lo YAML lo utilizza, le schede di rete, le regole anti-leak, l'heartbeat, la CPU, la RAM e il disco. Se qualcosa fallisce avvia i servizi, riapplica `127.0.0.1`, riabilita le regole e, se il bridge configurato non risponde ma la porta 5350 sì, commuta l'upstream su `127.0.0.1:5350`. Dopo due errori DNS riavvia AdGuard con un tempo di cooldown.

```powershell
# Un passaggio manuale (l'attività pianificata lo esegue già ogni minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Stato, eventi e log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Gli avvisi vengono registrati in `data/analyzer-events.jsonl` e `analyzer.log`; facoltativamente (opt-in) puoi abilitare gli avvisi esterni tramite `ntfy` o Telegram. Dettagli e limiti in [docs/ANALYZER.en.md](docs/ANALYZER.it.md).

## 🔎 Novità nella 2.2.3 — Snort 2.9.x Win64 IDS nativo

- **Distribuzione automatizzata (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: configura Snort 2.9.x Win64 in modalità passiva sulla scheda LAN fisica tramite **Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coesistendo in modo pulito con `WinDivert` (GoodbyeDPI) senza toccare la porta `53`.
- **27 regole locali (`SID 1000001`–`1000081`)**: rilevano domini monitorati, ping ICMP nella LAN, scansioni Nmap (SYN/FIN/XMAS/NULL/Payload), tentativi di connessione SSH (`:22`) e RDP (`:3389`), leak DNS/DoT al di fuori di AdGuard/Tor, traffico di discovery mDNS/LLMNR/NBT-NS e attacchi WPAD.
- **Servizio persistente, push DPAPI/Tor e rotazione (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: servizio NSSM `SnortIDS`, autoriparazione del Watchdog, rotazione di `alert.ids` e avvisi `ntfy` cifrati con DPAPI instradati tramite Tor SOCKS5 (`127.0.0.1:9050`) con rate-limiting e sanitizzazione degli IP interni.
- **Verifica 1-clic e rollback pulito**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) e `revert_snort.ps1`. Guida tecnica completa in [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.it.md).

```powershell
# Anteprima o installazione di Snort IDS integrato con The Fortress (Amministratore)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Verifica Snort + The Fortress o rimuovi in modo pulito solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Novità nella 2.2.0 — Hardening crittografico e supply chain

- **Bridge DoH senza fingerprint + EDNS0 Padding (`scripts/doh-tor-bridge.js`)**: rimuove l'header statico `User-Agent`, riempie i pacchetti DNS in blocchi da 128 byte (RFC 8467) e ruota le credenziali SOCKS5 `IsolateSOCKSAuth` ogni 10 minuti.
- **Tor `ControlPort 9051` autenticato (`CookieAuthentication 1`)**: impedisce l'accesso locale non privilegiato al controllo di Tor mentre `watchdog.ps1` e `tor-bridges.ps1` si autenticano automaticamente tramite cookie/password.
- **Blocco anti-bypass per DoQ (`853/UDP`) e IP DoH pubblici (`443`)**: applicato tramite Windows Firewall e `nftables` (e disattivato/riattivato in modo pulito da `failsafe-dns.ps1` durante il fallback di emergenza).
- **Crittografia DPAPI per i segreti di `.env` (`scripts/protect-env-secrets.ps1`)** e query verso l'IA Gemini incanalate via Tor (`AI_USE_TOR=1`, fail-closed).
- **Verifica binaria Authenticode + CI/Release blindate**: controlli sulla firma dei binari nel manifest SHA-256, GitHub Actions immutabili fissate per SHA, scansione JS con **CodeQL** e attestazioni di rilascio **SLSA Provenance**.

```powershell
# Ispeziona lo stato o cifra i segreti di config\.env con Windows DPAPI (Amministratore)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Novità nella 2.1.0 — Hardening della rete e di Tor

- **Bridge Tor assistiti (`scripts/tor-bridges.ps1`)**: rileva il blocco di Tor tramite `ControlPort 9051` (migrazione idempotente con `-EnsureControl`) o errori persistenti in uscita, e applica `snowflake` o `obfs4` dopo aver validato con `tor.exe --verify-config` e salvato un backup `.bak-bridges-*`. Reversibile con `-Undo`.
- **Rotazione upstream verificata (`scripts/rotate-upstream.ps1`)**: testa risoluzione e DNSSEC (bit `AD`) su `127.0.0.1:5336`, `127.0.0.1:5350` e `127.0.0.1:5335` prima della commutazione; richiede `UPSTREAM_ROTATION=1` in `config/.env` (attività giornaliera `AdGuardHome_Fortress_UpstreamRotate` alle 04:00), valida le invarianti YAML + `--check-config` ed esegue automaticamente il rollback se il controllo post-commutazione della porta 53 fallisce.
- **Avvisi esterni opt-in (`scripts/fortress-alerts.ps1`)**: notifica tramite `ntfy` (`https://` o `http://127.0.0.1`/`localhost`) o Telegram (TLS 1.2+) quando la pipeline cade o il failsafe entra in modalità di emergenza. Invia solo host, livello, codice, messaggio fisso e timestamp UTC (mai domini o query), limitato per frequenza da `ALERT_MIN_INTERVAL`.
- **Regole anti-leak Linux con `nftables` (`scripts/linux/nftables-fortress.sh`)**: tabella isolata `inet fortress` che utilizza l'UID numerico di Tor (`--tor-uid N`), `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` e `--status`.

Chiavi opt-in aggiunte a `config/.env` (migrate automaticamente dall'installer senza sovrascrivere i valori esistenti): `UPSTREAM_ROTATION`, `UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` e `ALERT_MIN_INTERVAL`.

```powershell
# Controllo bridge Tor e validazione torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verifica rotazione upstream / dry-run (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Stato avvisi esterni opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Rischi noti e limitazioni operative

Prima di distribuire la fortezza in ambienti di produzione o su macchine usate quotidianamente per il gaming, tieni presenti i seguenti aspetti tecnici:

1. **Impatto di GoodbyeDPI / WinDivert su anti-cheat ed EDR**:
   - GoodbyeDPI utilizza il driver di filtraggio dei pacchetti a livello kernel [WinDivert](https://reqrypt.org/windivert.html).
   - Alcuni moderni sistemi anti-cheat per videogiochi (ad es. *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) o soluzioni EDR aziendali possono rilevare la presenza o l'iniezione di pacchetti di WinDivert come attività anomala o conflitto di hook. Se riscontri incompatibilità, puoi mettere in pausa o disinstallare il servizio GoodbyeDPI senza influire sulla risoluzione DNS locale tramite Tor.
2. **Latenza iniziale nella risoluzione DNS via Tor**:
   - Le query DNS che attraversano i tre hop della rete Tor subiscono una latenza tipica compresa tra **200 ms e 800 ms** alla prima interrogazione (cache miss).
   - Tuttavia, grazie alla **cache ottimistica in RAM** (32 MB / oltre 100.000 record), le query successive per i domini frequenti ricevono risposta istantanea in **0 ms**, aggiornandosi in background senza penalizzare l'esperienza di navigazione.
3. **Blocco preventivo di TLD ad alto rischio (`.zip`, `.mov`, ecc.)**:
   - La configurazione predefinita blocca i domini che usano TLD frequentemente associati a campagne di phishing e camuffamento di estensioni di file (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, ecc.). Se hai bisogno di raggiungere un sito aziendale legittimo sotto questi TLD, puoi aggiungere una regola di eccezione in `Filters -> Custom rules` nel pannello web di AdGuard Home (ad es. `@@||example.zip^`).
4. **Reti universitarie / aziendali, captive portal e VPN**:
   - Nelle reti di campus o aziendali, il failsafe rileva `127.0.0.1:53` TCP attivo e mantiene bloccata la porta `53` in uscita, mentre una VPN Split-DNS o un VPN Kill-Switch entra in collisione con le regole WFP e con `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Consulta la diagnosi completa, le modalità di coesistenza e la procedura pulita di pausa temporanea in [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.it.md).

---

## 📁 Struttura del repository

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configurazione master blindata di AdGuard Home
│   ├── torrc.template                # Configurazione blindata del servizio Tor
│   ├── unbound.conf.template         # Risolutore ricorsivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Template passivo Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 27 regole IDS locali (Nmap, SSH, RDP, leak DNS, WPAD, mDNS)
│   └── .env.example                 # Variabili d'ambiente e credenziali di esempio
├── scripts/
│   ├── install_fortress.ps1         # Installer automatizzato per Windows 11/10
│   ├── test_fortress.ps1            # Suite di verifica integrità e diagnostica
│   ├── watchdog.ps1                 # Watchdog di supervisione e autoripristino (include SnortIDS)
│   ├── setup-snort.ps1              # Integrazione passiva Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrato con DPAPI via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotazione e archiviazione di C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizzatore in tempo reale, stato e riparazioni
│   ├── windows-edition.ps1          # Rilevamento Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversibile per edizione
│   ├── ai_dns_guard.js              # Sentinella IA per il rilevamento di minacce e DGA
│   ├── decoy_dns.js                 # Generatore di traffico esca e offuscamento
│   ├── setup-unbound.ps1            # Installa il risolutore ricorsivo (hash verificato)
│   ├── apply-dns-profile.ps1        # Profili tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotazione upstream verificata con DNSSEC e rollback
│   ├── tor-bridges.ps1              # Bridge obfs4/snowflake con --verify-config e ControlPort
│   ├── fortress-alerts.ps1          # Avvisi esterni opt-in via ntfy/Telegram (nessun dato query)
│   ├── doh-tor-bridge.js            # Bridge DNS-over-HTTPS su SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servizi, watchdog, firewall, integrità
│   ├── watchdog-guard.ps1           # Riavvia il watchdog e ripara regole/servizi
│   ├── integrity-check.ps1          # Manifest SHA256 e ripristino
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme e cookie isolati
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 disabilitati
│   └── linux/nftables-fortress.sh   # Regole anti-leak nftables per Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Avvio silenzioso in background per il Watchdog
│   ├── start_ai_guard.vbs           # Avvio silenzioso per la Sentinella IA
│   └── start_decoy.vbs              # Avvio silenzioso per il Traffico Esca
├── docs/
│   ├── ARCHITECTURE.md              # Documentazione tecnica e modello di minaccia
│   ├── EDICIONES-WINDOWS.md         # Matrice per edizione e comportamento Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Spiegazione approfondita del fix per SharedAccess
├── tools/                           # Script di utilità per migrazione e hardening avanzato
│   ├── build_master_fortress.js     # Generatore di configurazione unificata
│   ├── apply_full_frontier_hardening.js # Ottimizzatore TLS locale e log amnesici
│   ├── apply_maximum_hardening.js   # Iniettore Bogus NXDOMAIN e protezione TTL
│   ├── apply_server_security_privacy.js # Restrizioni di rete privata e rate limiting
│   └── update_adguard_settings.js   # Aggiornatore selettivo per regole e bootstrap
├── COMPROBAR_SNORT.cmd              # Verifica 1-clic per Snort IDS + The Fortress
├── verify_snort.ps1                 # Suite completa di verifica Snort IDS
├── revert_snort.ps1                 # Rollback pulito di Snort senza toccare AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guida tecnica completa per Snort 2.9.x su Windows 11
├── CHANGELOG.md                     # Registro dettagliato delle versioni e dei fix
├── CONTRIBUTING.md                  # Guida ai contributi e standard di codifica
├── SECURITY.md                      # Policy di sicurezza e segnalazione vulnerabilità
├── .gitignore                       # Protezione rigorosa di credenziali, log e chiavi
├── LICENSE                          # Licenza MIT
└── package.json                     # Metadati del progetto
```

---

## 📚 Wiki ufficiale e documentazione completa

Tutta la documentazione tecnica esaustiva è disponibile nella **[Wiki Ufficiale su GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[Manuale Master della Fortezza (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard.it)**: filosofia, modello di minaccia, diagrammi e configurazione completa.
* 🏛️ **[Architettura e flusso dei dati](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.it)**: diagramma di sequenza temporale, cache ottimistica RAM e ciclo del pacchetto.
* 🔒 **[Crittografia DNSSEC e Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica.it)**: catena di fiducia (KSK/ZSK/RRSIG) e neutralizzazione del dirottamento ISP.
* 🛠️ **[La soluzione definitiva alla porta 53 di Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11.it)**: reverse engineering di `ipnathlp.dll`, uso di `IcsDnsEnabled` e arbitraggio dei socket.
* 🤖 **[Sentinella IA e traffico esca](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo.it)**: algoritmo dell'entropia di Shannon per DGA, beacon C2 e jitter casuale (20-55s).
* 🎯 **[Blocklist e feed di minacce](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia.it)**: elenco delle liste attive, sintassi avanzata e feed dinamici (URLhaus/ThreatFox).
* 🌐 **[Hardening del browser e del sistema](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas.it)**: Encrypted Client Hello (ECH), disabilitazione di LLMNR, NetBIOS e WPAD su Windows.
* 🔎 **[Snort 2.9.x IDS nativo su Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11.it)**: integrazione passiva Npcap/WinDivert, 27 regole locali, avvisi `ntfy` via Tor e rollback.
* 📡 **[Integrazione su router e dispositivi mobili](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles.it)**: protezione per l'intera LAN (smart TV, telefoni, console) e VPN mobile (WireGuard/Tailscale).
* ⚡ **[Benchmark e test delle prestazioni](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento.it)**: latenza 0 ms con la cache ottimistica, impatto sulla memoria (< 180 MB) e script di test.
* 🚨 **[Runbook operativo e Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery.it)**: procedure di manutenzione, rotazione di Tor e playbook di incidente.
* 🏫 **[Reti universitarie, VPN e interruzioni Internet](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red.it)**: diagnosi approfondita su Wi-Fi di campus (*eduroam*), captive portal, collisioni VPN + DNS e tutti gli scenari di interruzione.
* 🔍 **[Verifica Zero-Trust (Dimostra che tutto funziona)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias.it)**: 8 test indipendenti negativi e distruttivi che dimostrano l'applicazione delle regole a livello di pacchetto.

---

## 💚 Supporta il progetto (Revolut)

Il progetto è e rimarrà open source sotto licenza MIT. Se lo trovi utile, puoi
donare direttamente al mio account Revolut, senza negozi, licenze o ordini di
mezzo:

**https://revolut.me/jpscalero**

Il pulsante **Sponsor** di GitHub utilizza il link dichiarato in
[`.github/FUNDING.yml`](.github/FUNDING.yml). Non c'è alcun gateway di pagamento
proprietario, nessun carrello e nessun dato cliente: la donazione avviene su Revolut
e questo repository non riceve nulla.

## 🧭 Canali ufficiali (tutti su GitHub)

| Cosa | Dove |
|---|---|
| Codice e documentazione | Questo repository e [`docs/`](docs/) |
| Download | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Supporto della community | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Donazioni | [Revolut](https://revolut.me/jpscalero) |

Non esiste alcun sito web esterno: la landing page, la documentazione tecnica e
le novità vivono nel README, in `docs/` e nelle release di GitHub.

## 👤 Autore
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licenza e policy
* **Licenza**: Licenza MIT. Consulta il file [LICENSE](LICENSE) per i dettagli.
* **Changelog**: Consulta [CHANGELOG.md](CHANGELOG.it.md).
* **Sicurezza e segnalazioni**: Consulta [SECURITY.en.md](SECURITY.it.md).
* **Guida ai contributi**: Consulta [CONTRIBUTING.en.md](CONTRIBUTING.it.md).

---

## 🧭 Stato e fasi del progetto

| Fase | Contenuto | Stato |
|---|---|---|
| 1. Professionalizzazione | CI reale (PowerShell, Node, config, segreti, doc), template issue e PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Fix per la produzione | Failsafe di rete, ACL `config/.env`, Node portatile con SHA256, launcher `.cmd`/`.vbs` e watchdog senza loop | ✅ |
| 3. Privacy e hardening | `AI_MODE`, isolamento dei circuiti Tor, firewall 853/mDNS, DoH del browser, suite a 27 test | ✅ |
| 4. Operatività | Disinstallatore con rollback, test senza rete, `-DryRun` nell'installer, profilo Docker/Linux + `nftables` | ✅ |
| 5. Indipendenza e protezione | Unbound ricorsivo, profili DNS, rotazione verificata, bridge Tor, avvisi opt-in, livello anti-manomissione e integrità SHA256 | ✅ |

## 🔒 Privacy della sentinella: AI_MODE

La sentinella deve vedere i domini per rilevare DGA e beaconing, e questo entra
in conflitto con la promessa di privacy. `AI_MODE` rende esplicito il compromesso:

| Modalità | Cosa esce dalla macchina | Rilevamento | Uso consigliato |
|---|---|---|---|
| `off` | Nulla | Euristiche locali | Massima privacy |
| `local` | Nulla (modello su `127.0.0.1:11434`) | Modello locale | Con GPU/RAM sufficienti |
| `aggregate` *(predefinito)* | Hash con salt + entropia, lunghezza e TLD | Medio | Uso quotidiano |
| `full` | Dominio completo verso Gemini | Alto | Debug |

## 🧪 Verifica

```powershell
# Suite completa (richiede privilegi di amministratore)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Test unitari della sentinella (senza rete, senza admin, senza credenziali)
node --test tests/

# Invarianti di configurazione (YAML + garanzie di privacy)
python tools/validate_fortress_config.py
```

> **Verifica 2026-11-28:** l'heartbeat/ACL del watchdog, l'accesso al manifest, la
> voce NetBIOS in sospeso e la robustezza dei test DNS sono stati corretti. Risultato
> finale: **23/23**. Report completo, cause principali e limiti DNS in
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.it.md).
>
> Con le attuali regole anti-leak, il DNS automatico (DHCP) non risolve; lo stato
> funzionale è `127.0.0.1` e il failsafe lo mantiene tale. Non disabilitare il
> failsafe né aprire la porta 53 senza riesaminare il modello di minaccia.

## 🆘 Se qualcosa non funziona

1. **Nessuna connessione Internet dopo una modifica**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Nessuna risoluzione affatto**: controlla `failsafe.log`; la modalità di emergenza lascia attivo un DNS pubblico.
3. **Ripristina tutto**: `scripts\uninstall_fortress.ps1` (conserva i dati a meno che non si usi `-RemoveData`).
4. Guida completa in [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.it.md).

## 📚 Documentazione

| Documento | Contenuto |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.it.md) | Installazione da zero per principianti |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.it.md) | Home/Pro/Education/Enterprise, moduli ed Ethernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.it.md) | Progettazione e flusso dei dati |
| [docs/LIMITS.en.md](docs/LIMITS.it.md) | Cosa NON protegge la fortezza |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.it.md) | Modello di minaccia |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.it.md) | Guasti tipici e soluzioni |
| [docs/ANALYZER.en.md](docs/ANALYZER.it.md) | Analizzatore in tempo reale e riparazioni |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.it.md) | Roadmap architetturale completa (`2.2.1 → 5.0.0`) con criteri di uscita |
| [docs/LINUX.en.md](docs/LINUX.it.md) | Profilo Linux/Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.it.md) | Integrazione nativa di Snort 2.9.x Win64 IDS, regole locali, avvisi Tor/`ntfy`, verifica 1-clic e rollback |

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
