# 🛡️ AdGuard Home + Forte della privacy DNS Tor

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **inizia con:** se la prima volta, utilizzare [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): scaricare AdGuard Home, Tor e GoodbyeDPI con controllo SHA-256, creare l'utente Panel senza visualizzare le password nella riga di comando e applicare la fortezza in un unico passaggio. Guida: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.it.md).

> **Versione attuale: 2.2.10**- chiusura di audit: Correzione `asistente-adguard.ps1` (La password del pannello è stata scritta vuota `PANEL-CREDENCIALES.txt` e ora è chiaro dalla memoria dopo un `icacls` verificato), valido l'ACL del file di tempo `.curlcfg` di `snort-notify.ps1` con ASI reali (`S-1-5-32-544` e `S-1-5-18` / `S-1-5-19`) ed esclude `node_modules` / `dist` in `lint:ps` e PSSA, aggiunge pausa interattiva a `test_fortress.ps1` Harden. `check-i18n.py` e tradurre completamente la documentazione e il Wiki a**12 lingue**. Mantiene 2.2.9 (Notifica fallita, installatore SHA-256 / Authenticode, tolleranza, 56 regole e mutex Snort).

> [!IMPORTANT]
> **Due versioni indipendenti.**Il DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) è pubblicato in questo repository.**Snort ids**ha un proprio repository e rilascio: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort gestisce**solo**(autonomo, senza AdGuard / Tor / GoodbyeDPI) o**con la fortezza** (congiunto con ntfy via Tor). La modalità viene rilevata automaticamente. Qui Snort rimane integrato con `INSTALAR-TODO.cmd` e con il rilascio di Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **massima privacy e architettura anti-censura per Windows 11 / 10:**
> Server DNS locale **AdGuard Home**Ultra-armato, 100% canalizzato attraverso**Torta SOCKS5**con evasione**GoodbyeDPI**♪, sentinel ♪**A in tempo reale**,**acqua di mare**e**orologio automatico cane**.

> [!TIP]
> 🔰 **non hai mai usato GitHub o PowerShell?**
>
> Seguire la guida di installazione facile **[per i principianti](docs/INSTALACION-FACIL.it.md)**.
> Scarica lo ZIP, eliminali ovunque e fare doppio clic
> `INSTALAR-TODO.cmd`. Scarica AdGuard Home, Tor e GoodbyeDPI, crea il tuo utente
> dal pannello e lasciare tutto funzionante. Snort e' facoltativo. Non c'è bisogno di sapere
> programma.

---

## Diagramma di architettura 🏛️

> 📖 *Per il modello di minaccia dettagliata e la progettazione formale di sicurezza, controllare con [docs/ARCHITECTURE.md](docs/ARCHITECTURE.it.md) e [Wiki ufficiale](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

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

## Caratteristiche principali ✨

| Modulo | Funzione e vantaggi |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 Integral** | AdGuard Home non parla con Internet: utilizzare il DNSPort di Tor `127.0.0.1:5350` (consigliato) o il ponte locale `127.0.0.1:5336` come a monte. Il tuo IPA non vede i domini o il risolutore. |
| **📈 Analizzatore in tempo reale** | `fortress-analyzer.ps1` controlla ogni minuto servizi, DNS UDP / TCP, Tor, adattatori, regole anti fuga, CPU / RAM / disco e perdite dirette. Servizi di riforma, DNS, firewall e upstream dopo due bug Reboot AdGuard. Stato a `data/analyzer-state.json` e eventi a `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare utilizzando Tor** | Il ponte utilizza Primary Quad9 (`9.9.9.9` / `149.112.112.112`) con schienale Cloudflare (`1.1.1.1` / `1.0.0.1`), con un certificato TLS valido, aggiunge *EDNS0 paving* RFC 8467 e invia il bit DO (configurabile con `DOH_UPSTREAMS`). |
| **⚡ Caché ottimista ad alta velocità** | 32 MB RAM per più di 100.000 domini. Risposte istantanee in 0 ms per domini ricorrenti, rinfrescanti in background senza latenza degli utenti. |
| **🛡️ DPI (GoodbyeDPI)** | La segmentazione del livello di sicurezza dei pacchetti TCP e l'efusazione SNI per evitare i firewall governativi, il monitoraggio profondo di IPS e la censura. |
| **🛠️ porta soluzione nativa 53 Windows 11** | Esso include uno script di arbitrato che neutralizza il dirottamento di `0.0.0.0:53 UDP` dal servizio `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinel AI in tempo reale** | Lo script Node.js che analizza il registro delle query dal vivo, calcola l'entropia di Shannon (DGA malware detection) e monitora i normali beacon C2. |
| **🎲 Seat Traffic Generator (Decoy)** | iniettare rumore statistico e consultazioni casuali di jitter a siti neutrali e accademici per rompere il profilo delle abitudini di navigazione. |
| **🐕 Watchdog segnalato** | Un servizio di monitoraggio di sfondo monitora lo stato di Tor, AdGuard Home e GoodbyeDPI e li riavvia automaticamente con il fallimento. |
| **🌱 Solicitor (Unbound)** | Profilo `privacy`: si risolve dalla radice con validazione locale DNSSEC, senza delegare a Quad9 / Cloudflare. Nessuna terza parte vede lo schema delle consultazioni. |
| **🔐 piastra anti-handling** | Una sola lettura ACL, recupero automatico di servizio, cane orologio con ripetizione ogni 5 min, guardare ogni 10 min e SHA256 segno degli script. |
| **🕵️ privacy del browser** | Firefox con un'impronta digitale uniforme (UTC fuso orario, en-US lingua) e cookie isolati Chrome / Edge senza cookie di terze parti o WebRTC diretto. |
| protocolli **🔗 locali** | Disattiva LLMNR, NetBIOS su TCP / IP, WPAD e SMBv1 (server e client), l'avvelenamento dei nomi di chiusura e il relè NTLM alla LAN. Reversibile con `-Undo`. |
| **🪟 Windows** Modifica dei profili | Rileva Home, Pro, Education o Enterprise e applica solo l'indurimento che questa edizione supporta senza rompere il nucleo DNS / Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opzionale)**| monitoraggio della rete passiva `C:\Snort` traccia Npcap coesistere con WinDivert (`scripts/setup-snort.ps1`),**56 regole locali** (`config/local.rules`), spinta `ntfy` tipped utilizzando Tor (`scripts/snort-notify.ps1`), console manager (`GESTOR_SNORT.cmd`), 1 clic (`COMPROBAR_SNORT.cmd`) e Reversione (`revert_snort.ps1`). Anche come progetto indipendente e rilascio: [Fortezza Snort](https://github.com/jpscalero/snort-fortress) (autonoma e articolazione). |

---

## 🪟 Modifica Compatibilità di Windows e Ethernet

L'installatore rileva la modifica del sistema effettivo e adatta l'indurimento:

| Modifica | Profilo | Cosa aggiungere al nucleo |
|---|---|---|
| **Home** | Base di base | Solo DNS / Tor / firewall / guasto / orologio nucleo del cane. |
| **Pro** | Avanzato | Registro di sistema Firewall, registro clienti DNS, Defer audit (ASR / NP / CFA), App Control, BitLocker e Hyper-V / Sandbox in lettura. |
| **Istruzione** | Istruzione | Tutto su Pro plus AppLocker, Creative Guard e Application Guard in lettura. |
| **Imprese** | Società | Tutto su istruzione e il rapporto consolidato `edition-hardening.report.json`. |

L'edizione reale comanda: un computer Home non può eseguire moduli Pro,
Istruzione o impresa e Pro non possono gestire quelli di istruzione / impresa, o
anche forzando `-Edition` a mano (tagli di profilo e avverte).

**Lavori per Ethernet e WiFi?** Sì. Il programma di installazione e Failsecure
IPv4 `127.0.0.1` per tutti gli adattatori non-loopback con IP, incluso WiFi,
virtuale e non collegato. IPv6 `::1` si applica anche quando il pila IPv6 è
autorizzato in questo team è disabilitato dalla politica
(`DisabledComponents=255`), quindi non c'è nessun indirizzo IPv6 da configurare e nessun
Quel protocollo sta perdendo. Il firewall blocca per porta (non per interfaccia) e
AdGuard / Tor ascolta a loopback. Verifica casi speciali
come VPN che impongono le tue reti DNS, IPv6 o portali prigionieri. La matrice
completo, controlli comandi e quei casi sono in
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.it.md)** e cambiamento DNS
IPv4 / IPv6 a **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.it.md)**.

---

## Distribuzione rapida 🚀 (1-Click)

> 🔰 **È la tua prima volta?**Usa**[Guida all'installazione facile](docs/INSTALACION-FACIL.it.md)**.
> Scarica lo ZIP, eliminali ovunque e fare doppio clic
> `INSTALAR-TODO.cmd`. L'installatore scarica AdGuard Home, Tor e GoodbyeDPI,
> creare l'utente del pannello e lasciare tutto funzionante. Snort e' facoltativo.

### Installazione a un passo (consigliato, Windows)

1. Scarica il repository con **Code → Scarica ZIP** e sbloccalo.
2. Fare doppio clic su `INSTALAR-TODO.cmd` e accettare l'avviso di Windows.
3. Aspetta. Alla fine vedrai il percorso utente e file Panel, `admin`
con la password (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

L'installatore scarica i programmi dalle sue pagine ufficiali, completa il suo
AdGuard Home Assistente per API (senza browser) e chiedere se si desidera Snort.
La password non è mai scritta nei registri di installazione.

### Installazione manuale (avanzata)

1. Installare AdGuard Home a `C:\AdGuardHome` e creare l'utente come assistente.
2. Unzip Tor a `C:\Tor` e, facoltativamente, GoodbyeDPI a `C:\GoodbyeDPI`.
3. Fare doppio clic su `INSTALAR.cmd` e seguire le istruzioni.

Per verificare lo stato in qualsiasi momento, fare doppio clic su `COMPROBAR.cmd`.
Per annullare le modifiche, fare doppio clic su `DESINSTALAR.cmd`.

### Requisito
1. **Windows 11 o 10 (64-bit)** con PowerShell 5.1 o PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installato o decompulso a `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installato come servizio (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installato come servizio (`service_install_russia_blacklist.cmd` o simile).
5. [Node.js](https://nodejs.org/) (opzionale ma consigliato per l'AI Sentinel e il Traffico di Fancy).

### Installazione automatizzata

> **Su un nuovo computer**, utilizzare `INSTALAR.cmd` (o guida semplice): questo programma di installazione
> avanzato presuppone che AdGuard Home abbia già creato un amministratore
> Assistente e non genera l'hash della password da solo.

Aprire una console PowerShell come amministratore  ed eseguire:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

L'installatore:
* Neutralizza la porta 53 dirottamento a Windows 11.
* Assegnare AdGuard Home esclusivamente a `127.0.0.1:53` (e `::1:53` se è abilitato IPv6).
* Copiare il modello di configurazione schermato `AdGuardHome.template.yaml` se non esiste una configurazione precedente.
* Configurare tutti gli adattatori non-loopback con IP a `127.0.0.1` aggiungere `::1` solo se il stack IPv6 è attivato.
* Rileva Windows Home / Pro / Educazione / Enterprise e applica l'indurimento che consente ogni problema.
* Applicare il profilo DNS scelto (`-Profile tor|speed|censorship|privacy`) `tor` cerca il ponte DoH / Tor e `privacy` implementa Unbound ricorrenti.
* Unificare le impronte del browser e isolare i cookie (`harden-browser-privacy.ps1`).
* Si adatta a LLMNR, NetBIOS su TCP / IP, WPAD e SMBv1 (`harden-network-protocols.ps1`).
* Blinda script, servizi e attività anti-handling (`protect-fortress.ps1`).
* Cerca il Watchdog con una ripetizione ogni 5 minuti, il suo analizzatore ogni minuto e il suo tutore ogni 10 minuti.
* Esegue la 28 check monitoring suite (e integra facoltativamente Snort ids con `-IncludeSnort` o `scripts\setup-snort.ps1`).

proprio profilo ricorsivo (opzionale, consigliato per la massima privacy):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

L'installatore accetta anche `-Profile tor|speed|privacy|censorship` se si sceglie
`privacy` senza Unbound, avvisare e utilizzare `tor`.

---

## Monitoraggio e diagnosi 🧪

Per verificare in qualsiasi momento che la fortezza funzioni al 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Uscita prevista:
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

Per controllare anche **Snort IDS** a 1 clic: fare doppio clic su `COMPROBAR_SNORT.cmd` (o `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Per gestire Snort con un menu guidato (status, avvisi, regole, configurazione, verifica, servizio, rotazione, notifiche, integrità, report e attività): fare doppio clic su `GESTOR_SNORT.cmd` (o `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Per verificare in modo indipendente (senza fare affidamento solo sui propri script) che non ci sono perdite, blocchi simulati o cache mislead - test negativi contro `8.8.8.8` / `853`, DNSSEC rotto `dnssec-failed.org`, uscita IP reale Tor, `alert.ids` live e SHA-256 integrità -, controllare [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.it.md).

---

## Analizzatore in tempo reale 📈

L'installatore registra `AdGuardHome_Fortress_Analyzer`, che esegue un ciclo
Ogni minuto. L'analizzatore controlla i servizi `AdGuardHome`, `tor` e
`GoodbyeDPI`, DNS effettivo da UDP e TCP, DNSPort 5350, bridge 5336 solo
Se YAML li utilizza, adattatori, regole anti-leaking, Heartbeat, CPU,
RAM e disco. Se qualcosa fallisce, avvia i servizi, riapplica `127.0.0.1`,
Riattiva le regole e, se il ponte impostato non risponde ma 5350 cambia
fino a `127.0.0.1:5350`. Dopo due malfunzionamenti DNS riavvia AdGuard con
raffreddamento.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Gli avvisi sono registrati a `data/analyzer-events.jsonl` e `analyzer.log`.
facoltativamente (opt-in) è possibile attivare avvisi esterni da `ntfy` o Telegram.
Dettagli e confini a [docs/ANALYZER.md](docs/ANALYZER.it.md).

## 🔎 Notizie da 2.2.4 - installazione ad un passo per i principianti

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: un doppio clic scaricare AdGuard Home, Tor Expert Bundle e GoodbyeDPI dalle loro pagine ufficiali, completare AdGuard Home API Wizard, applicare la fortezza, installare i servizi e controllare il risultato. Snort e' facoltativo e si chiede alla fine.
- Download e credenziali automatiche **(`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: scaricare e rimuovere i componenti da un modulo idempowerful (`-SoloLista`, `-Force`) e creare l'utente e la password del Pannello da `/control/install/configure`, senza un browser.
- **Password al di fuori dei registri**: `instalar-todo.log` non contiene più la password del pannello. È memorizzato solo a `C:\AdGuardHome\PANEL-CREDENCIALES.txt` e `config\.env`.
- **`LEEME-PRIMERO.txt`** con 4 passaggi di installazione all'interno del pacchetto.

## 🔎 Notizie da 2.2.8 - `test_fortress.ps1` senza amministratore

- **Test autoelevazione (`scripts/test_fortress.ps1`)**: se non è eseguito come amministratore, è ri-ristampato in una finestra elevata con UAC (`-NoExit` per preservare il risultato) e termina con il codice 1. se l'UAC viene annullato, spiega come eseguirlo (`COMPROBAR.cmd` o PowerShell come amministratore).
- **Senza falso permesso**: In precedenza, l'ACL di `C:\AdGuardHome` ha provocato "Accesso Rifiuto" ai controlli 14, 16, 20, 21 e 23 (21 / 28) anche se l'apparecchiatura era corretta. Controllare 16 utilizza `$env:FORTRESS_DIR` (per impostazione predefinita `C:\AdGuardHome`) e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Check**: `test_fortress.ps1` 28 / 28 in alto, `integrity-check.ps1 -Verify` 49 file invariati e collettore rigenerato (`-Create`). Dettaglio in `CHANGELOG.md` e `AUDITORIA.md` H8.

## 🔎 Notizie da 2.2.7 - Stronger Snort e direttore completo

-  **56 regole locali (`config/local.rules`, `extras/snort/local.rules`)**: 23 nuove regole (`SID 1000090` – `1000112`) contro la forza lorda SSH / RDP, gli scanner ICMP e l'alluvione, a distanza dall'esterno della LAN, Telnet / FTP / SMB / RDP / VNC / SSDP a Internet, backdoor / porte C2 (`1337, 4444, 4445, 6667, 31337`), alta esfiltrazione ICMP, user-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) e download `.exe` / `.ps1` / `.bat` da HTTP.
- **meno popolare**: `HOME_NET` include il multicast `224.0.0.0/4` locale Le fermate LAN SSDP / UPnP (`239.255.255.250:1900`) che marcano `1000100`. Tutti i nuovi DII hanno `event_filter` per origine (60 o 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: consolle con 12 opzioni (status, avvisi, regole e ricerca da SID, configurazione, verifica, servizio, rotazione, notifiche ntfy, integrità, report completo, compiti e assistenza dettagliata) e modalità diretta `-Opcion N` per l'automazione.
- **controllato a caldo**: `snort -T` con 56 regole, tiro effettivo di `1000090`, `1000101`, `1000105` e `1000110`, responsabile testato e `verify_snort.ps1` 28 / 28.

## 🔎 Notizie da 2.2.3 - Snort 2.9.x Win64 IDS nativi

- **Automated (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x configurare Win64 in modalità passiva sull'adattatore LAN fisico tramite**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), coesistenza con `WinDivert` (GoodbyeDPI) senza interferire con la porta `53`.
-  **27 regole locali (`SID 1000001` – `1000081`)**: rilevano domini monitorati, pings CRI su LAN, scansioni Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) e RDP (`:3389`), DNS / DoT fuori AdGuard / Tor traffico mDNS / LLMNR / NBT-NS e attacchi WPAD.
- **servizio persistente, spinta DPAPI / Tor e rotazione (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` servizio, monitoraggio automatico a Watchdog, `alert.ids` rotazione e `ntfy` informazioni con DPAPI cipher via Tor SOCKS5 (`127.0.0.1:9050`) con *tasso-limitazione* e sanificazione interna dell'IP.
- **controllo 1-click e versione chiara**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) e `revert_snort.ps1`. Una guida completa a [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.it.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ New 2.2.0 - Catena crittografica e di alimentazione

- **Bridge DoH / Tor senza stampa + *EDNS0 pavimentazione* (`scripts/doh-tor-bridge.js`)**: rimuove l'unico `User-Agent`, riempie i pacchetti DNS con 128 byte (RFC 8467) e ruota i circuiti SOCKS5 ogni 10 minuti con `IsolateSOCKSAuth`.
- **Control `9051` autenticato (`CookieAuthentication 1`)**: bloccare richieste locali non private a Tor mentre `watchdog.ps1` e `tor-bridges.ps1` autenticano automaticamente tramite cookie / password.
- **Anti-bypass DoQ (`853/UDP`) e DoH (`443`)**: regole coordinate a Windows Firewall e `nftables` (e temporaneamente disabilitate da `failsafe-dns.ps1` in emergenza).
- **`.env` Segreti con Windows DPAPI (`scripts/protect-env-secrets.ps1`)** e `ai_dns_guard.js` a consultazioni Gemini indirizzate da Tor SOCKS5 (`AI_USE_TOR=1`, *non chiuso*).
- **Integrity Authenticode + CI /**armata Rilasciare: firma la validazione su binari critici, azioni impostate da SHA immutabile,**CodeQL**JS e**SLSA Provenance** in releases.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Notizie da 2.1.0 - Caricamento di rete e Tor

- **Puente Tor assistito (`scripts/tor-bridges.ps1`)**: rileva il blocco Tor
`ControlPort 9051` (migrazione potente con `-EnsureControl`) o malfunzionamenti
e applicando `snowflake` o `obfs4` dopo la convalida con
Copia `tor.exe --verify-config` e `.bak-bridges-*`. Reversibile con `-Undo`.
- **Ritiro a monte (`scripts/rotate-upstream.ps1`)** verificato: Test
risoluzione e DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` e
`127.0.0.1:5335` prima di cambiare domanda `UPSTREAM_ROTATION=1` a
`config/.env` (attività giornaliera `AdGuardHome_Fortress_UpstreamRotate` al 04: 00),
Valido invariato YAML + `--check-config` e reset automatico se non eseguito
dopo il controllo della porta 53.
- **Exterior opt-in (`scripts/fortress-alerts.ps1`)**: notificare a `ntfy`
(`https://` o `http://127.0.0.1` / `localhost`) o Telegramma (TLS 1.2 +) se
o Failsafe entra in emergenza. Basta inviare attrezzature, livello,
codice, messaggio impostato e ora UTC (mai domini o richieste) con un
Frequenza `ALERT_MIN_INTERVAL`.
- **Anti-perdita di Linux con `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` con Tor Numeric UID (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` e `--status`.

Tasti opzionali aggiunti a `config/.env` (migrati automaticamente da
installatore senza sovrascrivere i valori esistenti): `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` e `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Rischi noti e limiti operativi

Prima di schierare la fortezza in ambienti di produzione o stazioni di gioco quotidiane, si considerano i seguenti aspetti tecnici:

1. **Impatto di GoodbyeDPI / WinDivert su Anticheats e EDRs**:
   - GoodbyeDPI utilizza il driver di filtraggio a livello kernel [WinDivert](https://reqrypt.org/windivert.html).
   - Alcuni moderni sistemi di videogame anti-trappola (es. *Vandard*, *Easy Anti-Cheat*, *BattlEye*) o le soluzioni EDR aziendali possono rilevare la presenza o l'iniezione di pacchetti WinDivert come attività anormale o conflitti di ganci. Se si verificano incompatibilità, è possibile interrompere o disinstallare il servizio GoodbyeDPI senza compromettere la risoluzione DNS locale di Tor.
2. Latenza di risoluzione DNS iniziale **di Tor**:
   - Le consultazioni DNS che attraversano i tre salti della rete Tor sperimentano una tipica latenza tra **200 ms e 800 ms** alla prima consultazione (cache miss).
   - Tuttavia, con **Caché Optimist a RAM**(32 MB / 100.000 + logs), le consultazioni di dominio post-comune vengono risolte istantaneamente a**0 ms**, rinfrescanti sullo sfondo senza penalizzare l'esperienza di navigazione dell'utente.
3. **TLDS ad alto rischio (`.zip`, `.mov`, ecc.) Blocco di prevenzione**:
   - La configurazione predefinita blocca i domini utilizzando TLDS spesso associati a campagne di filtrazione e di supianto di estensione di file (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`, ecc.). Se si deve avere accesso a un sito aziendale legittimo sotto questi TLD, è possibile aggiungere una regola di eccezione a `Filtros -> Reglas personalizadas` sulla AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **Università e reti aziendali, portali prigionieri e VPN**:
   - Nel campus o nelle aziende, il Failsecure vede il porto locale `127.0.0.1:53` vivo e mantiene una porta esterna `53` bloccata mentre una *Split-DNS* o una *Kill-Switch* con WFP e con `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Vedere la diagnosi dettagliata e come vivere o mettere in pausa con [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.it.md#utilizzare-presso-università-luoghi-di-lavoro-e-con-vpn) in modo pulito.

---

## 📁 Struttura del repository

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

## 📚 Wiki Documentazione ufficiale e completa

Tutta la documentazione tecnica completa è disponibile presso **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Ufficiale**:

* 📖 **[Manuale completo di Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Filosofia, modello di minaccia, diagrammi e configurazione completa.
* 🏛️ **[Architettura e flusso dati](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Schema di sequenza temporanea, cache ottimizzata RAM e ciclo di pacchetto.
* La crittografia 🔒 **[DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Catena di fiducia (KSK / ZSK / RSIG) e neutralizzazione del rapimento da parte di ISP.
* 🛠️ **[Soluzione finale Port 53 a Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` ingegneria inversa, uso `IcsDnsEnabled` e arbitrato socket.
* 🤖 **[Sentinel AI e Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: algoritmo Entropy di Shannon per DGA, C2 beacon e jitter casuale (20-55s).
* 🎯 **[Elenchi di realtà e Feds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Elenco delle liste attive, sintassi avanzata e feed dinamici (URLhaus / ThreatFox).
* 🌐 **[Navigazione e](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypled Customer Hello (ECH), disattivazione di LLMNR, NetBIOS e WPAD su Windows.
* 🔎 **[Snort 2.9.x IDS Nativo di Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Integrazione passiva con Npcap e WinDivert, 56 regole locali, console manager, avvisi `ntfy` utilizzando Tor e reversion.
* 📡 **[Integrazione in Router e dispositivi mobili](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Protezione per l'intera LAN (TV intelligenti, mobile, console) e VPN mobile (WireGuard / Tailscale).
* ⚡ **[Benchmarks e Performance Test](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Affidati a 0 ms con cache ottimistica, impatto della memoria (± 180 MB) e script di test.
* 🚨 **[Operativo e Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Procedure di manutenzione, rotazione di Tor e playbook con incidente.
* Reti universitari 🏫 **[, VPN e](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connecting Cortes: Una diagnosi completa del campus (*eduroam*), portali prigionieri, VPN + DNS e altri tagli di rete.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 test indipendenti e distruttivi per dimostrare che tutta la protezione agisce davvero.

---

## 💚 Support Project (Rivoluzione)

Il progetto è e continuerà ad essere open source sotto licenza MIT. Se dipende da te
utile, puoi dare direttamente al mio account Revolut, senza negozi, licenze
e ordini per mezzo di:

**https://revolut.me/jpscalero**

Il pulsante **Sponsor** di GitHub utilizza il link indicato al
[`.github/FUNDING.yml`](.github/FUNDING.yml). Niente passerella, niente carro,
o informazioni del cliente: La donazione è fatta a Revolut e questo repository non è
Non ottiene niente.

## 🧭 Canali ufficiali (tutti a GitHub)

| Cosa? | Dove? |
|---|---|
| Codice e documentazione | Questo repository e [`docs/`](docs/) |
| Carico | [Reazioni](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Sostegno comunitario | [Problemi](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Contributi | [Revolut](https://revolut.me/jpscalero) |

Nessun sito web esterno: copertura, documentazione tecnica e sviluppi
vivono alle versioni di Readme, `docs/` e GitHub.

## Autore 👤
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## Licenza e Politiche 📄
* **Licenza:** Patente MIT. Vedere il file [LICENSE](LICENSE) per maggiori dettagli.
* **Storia delle modifiche**: Controlla [CHANGELOG.md](CHANGELOG.it.md).
* **Sicurezza e** Reporting: Controlla [SECURITY.md](SECURITY.it.md).
* **Guida al contributo**: Controlla [CONTRIBUTING.md](CONTRIBUTING.it.md).

---

## 🧭 Stato e fasi del progetto

| Fase | Contenuto | Stato |
|---|---|---|
| 1. Professionalizzazione | Reactual CI (PowerShell, Node, config, secrets, docs), problemi e modelli PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Correzioni di produzione | Rete Failsecure, `config/.env` ACL, SHA256 portatile Nodo, `.cmd` / `.vbs` pitcher e senza loop | ✅ |
| 3. Privacy e indurimento | `AI_MODE`, Isolamento circuito Tor, Firewall 853 / mDNS, DoH browser, Suite di 27 test | ✅ |
| 4. Operazione | Disinstallatore con rollback, test non di rete, `-DryRun` all'installatore, profilo Docker / Linux + `nftables` | ✅ |
| 5. Indipendenza e protezione | Unbound recursive, profili DNS, rotazione controllata, ponti Tor, avvisi opt-in, strato anti-handling e integrità SHA256 | ✅ |

## 🔒 Sentinel privacy: AI   Modalità

Il sentinel ha bisogno di vedere domini per rilevare DGA e beatoning, e questo è male con
La promessa della privacy. `AI_MODE` fa un impegno esplicito:

| Modalità | Cosa c'è con l'attrezzatura | Rilevazione | Uso consigliato |
|---|---|---|---|
| `off` | Niente. | Euristica locale | Massima privacy |
| `local` | Niente (modello a `127.0.0.1:11434`) | Modello locale | con sufficiente GpU / RAM |
| `aggregate` *(default)* | Cestino con sale + entropia, lunghezza e TLD | Media | Uso quotidiano |
| `full` | Dominio completo a Gemini | Alto | Depurazione |

## Verifica di 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Verifica 2026-11-28:** è stato corretto il battito cardiaco / ACL del cane da orologio,
> accesso a molteplici, eccezionali NetBIOS e rafforzamento dei test DNS.
> Risultati finali: **23 / 23**. Rapporto completo, cause root e confini DNS
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.it.md).
>
> Con le regole anti-escape di oggi, DNS non risolve e
> lo stato funzionale è `127.0.0.1` e il Failsecure lo mantiene. Non disattivare
> Failsecure o aprire la porta 53 senza rivedere il modello di minaccia.

## 🆘 Se qualcosa fallisce

1. **Senza Internet dopo un cambiamento**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **senza risoluzione generale**: La modalità di emergenza `failsafe.log` lascia pubblici DNS.
3. **Torna a** completamente: `scripts\uninstall_fortress.ps1` (conserva i dati tranne `-RemoveData`).
4. Una guida completa a [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.it.md).

## Documentazione 📚

| Documento | Contenuto |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.it.md) | Installazione da zero per principianti |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.it.md) | Home / Pro / Formazione / Impresa, moduli e Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.it.md) | Progettazione e flusso dei dati |
| [docs/LIMITS.md](docs/LIMITS.it.md) | Cosa NON protegge la fortezza |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.it.md) | Modello sottile |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.it.md) | Sfide e soluzioni tipiche |
| [docs/ANALYZER.md](docs/ANALYZER.it.md) | Analizzatore e riparazioni in tempo reale |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.it.md) | Piena architettura Roadmap (`2.2.1 → 5.0.0`) con criteri di uscita |
| [docs/LINUX.md](docs/LINUX.it.md) | Profilo Linux / Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.it.md) | Integrazione naturale di Snort 2.9.x Win64 IDS, regole locali, avvisi Tor / `ntfy`, controllo 1-click e resversione |
