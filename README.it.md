# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versione attuale: 3.0.0** — Ordinata **dal livello più semplice (3 clic, senza competenze informatiche) fino al più approfondito** (Architettura a 6 livelli, Snort IDS 76 regole, Fortress XDR Locale v4.5.2 con 4 ONNX + LLM 8B e Roadmap di 5 Progetti / 28 RFC Issue). **174 test automatizzati** e **29/29 verifiche dal vivo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.it.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.it.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Regole%20Locali-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.it.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Livello 1 — Base: Inizia in 3 Clic (Senza Competenze Informatiche)

### Cosa fa questo progetto in parole semplici?
1. **Rimuove pubblicità, tracker e pagine dannose** su tutto il tuo computer (browser e programmi).
2. **Nasconde al tuo operatore Internet quali siti visiti**, inviando le query DNS cifrate tramite Tor senza rallentare video, giochi o download.
3. **Si monitora e si ripara da solo**, e puoi controllarlo o disinstallarlo in qualsiasi momento con un doppio clic.

### Installazione super semplice (3 passaggi con il mouse, zero comandi)

1. **Scarica il pacchetto:** apri **[Releases (Ultima versione v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** e fai clic su `fortress-v3.0.0.zip` (oppure premi il pulsante verde **`Code` → `Download ZIP`** in alto).
2. **Decomprimi la cartella:** fai clic con il tasto destro sul file ZIP → **`Estrai tutto...`** → premi **`Estrai`**.
3. **Fai doppio clic su [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** quando Windows chiede se consentire le modifiche, premi **`Sì`** e attendi qualche minuto.

> [!TIP]
> **Non hai mai usato GitHub né PowerShell?** Leggi la **[Guida all'Installazione Facile passo dopo passo](docs/INSTALACION-FACIL.it.md)** oppure apri [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). L'installer scarica tutto da pagine ufficiali verificando firma digitale e SHA-256, crea il tuo pannello su `http://127.0.0.1:3000` e salva la password in modo sicuro in `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort e Fortress XDR sono opzionali** (se rispondi no, tutto funziona comunque).

### I tuoi 5 pulsanti a 1 clic (senza console)

| File | Cosa fa con un doppio clic |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Installa e configura tutto automaticamente da zero |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Verifica che la fortezza sia attiva al 100 % (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Annulla tutte le modifiche e ripristina Windows esattamente com'era |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Verifica il rilevatore di intrusioni Snort IDS (solo se lo hai attivato) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Apre un menu semplice da 12 opzioni per gestire Snort |

### Compatibilità Windows e Rete (automatica)

Funziona su **Windows 10 e Windows 11 (64 bit)** tramite **Wi-Fi o cavo Ethernet**. L'installer rileva automaticamente la tua edizione di Windows e applica soltanto ciò che è compatibile:

| Edizione | Profilo applicato | Cosa attiva automaticamente |
| :--- | :--- | :--- |
| **Home** | Base | Nucleo completo DNS + Tor + Unbound + firewall + failsafe + watchdog + analizzatore |
| **Pro** | Avanzato | Tutto ciò di Home + logging firewall/DNS, audit Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox |
| **Education** | Istruzione | Tutto ciò di Pro + AppLocker, Credential Guard e Application Guard (sola lettura) |
| **Enterprise** | Aziendale | Tutto ciò di Education + report consolidato `edition-hardening.report.json` |

Dettagli in [docs/EDICIONES-WINDOWS.it.md](docs/EDICIONES-WINDOWS.it.md) e [docs/DNS-ALL-INTERFACES-2026-11-28.it.md](docs/DNS-ALL-INTERFACES-2026-11-28.it.md).

### 🆘 E se qualcosa non funziona o resto senza Internet?
1. **Diagnostica rapida:** esegui `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Tornare indietro in 10 secondi:** fai doppio clic su [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (e `revert_snort.ps1` se hai attivato Snort).
3. **Reti universitarie, hotel o VPN:** consulta [docs/TROUBLESHOOTING.it.md](docs/TROUBLESHOOTING.it.md) e [docs/LIMITS.it.md](docs/LIMITS.it.md).

---

## 🟡 Livello 2 — Intermedio: Profili DNS, Privacy e Verifica

### Distribuzione avanzata via PowerShell (Amministratore)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Fortezza DNS (profili: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opzionale) Risolutore ricorsivo proprio Unbound (profilo privacy, zero terze parti)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opzionale) Snort IDS passivo (76 regole + avvisi DPAPI via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opzionale) Fortress XDR Locale (4 ONNX + LLM 8B su richiesta + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Per **Linux e Docker** blindati (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): consulta [docs/LINUX.it.md](docs/LINUX.it.md).

### Privacy della Sentinella: `AI_MODE`

| Modalità | Cosa lascia il sistema | Motore principale | Uso consigliato |
| :--- | :--- | :--- | :--- |
| `off` | **Nulla** | 18 segnali locali euristici | Massima semplicità senza XDR |
| `local` | **Nulla** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Locale (4 ONNX + 8B LLM)** | **Massima protezione + zero cloud** |
| `aggregate` *(predefinita)* | Solo hash HMAC con sale + metriche | Euristiche + ponte locale XDR se attivo | Uso quotidiano bilanciato |
| `full` | Dominio completo (via Tor `AI_USE_TOR=1`) | Analisi approfondita in debug | Solo test controllati |

### Verifica dal vivo e 174 test automatizzati

```powershell
# Diagnostica integrale dal vivo (29 controlli, autoelevazione UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Analizzatore in tempo reale (una singola esecuzione manuale; gira ogni minuto)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suite automatizzate del repository (174 test)
npm test                   # 140 test di nucleo, ponte DoH, watchdog e regressioni
npm run test:ai            # 11 test IA DNS (18 feature, baseline, feedback, guard)
npm run test:admin         # 3 test elevati di ACL e stato su Windows
npm run test:xdr           # 20 test pytest di Fortress XDR v4.5.2
npm run lint:ps            # 71 script .ps1 con sintassi valida e BOM UTF-8
npm run validate:config    # Invarianti YAML + privacy + anti-fuga
```

Test negativi indipendenti (*Zero-Trust* contro `8.8.8.8`/`853`, `dnssec-failed.org`, uscita Tor reale, `alert.ids` e SHA-256) in [docs/VERIFICACION-CERO-CONFIANZA.it.md](docs/VERIFICACION-CERO-CONFIANZA.it.md).

---

## 🟠 Livello 3 — Avanzato: Architettura a 6 Livelli e Snort IDS (76 Regole)

> 📖 Progetto formale, profili DNS e invarianti fail-closed in [docs/ARCHITECTURE.it.md](docs/ARCHITECTURE.it.md) e nella [Wiki Ufficiale](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Workstation Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Browser + Applicazioni<br/>(DoH nativo/WebRTC disattivati)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Rumore CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 0ms cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Livello IA DNS + Fortress XDR v4.5.2 (100% Locale)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 feature · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA lazy"]
            Sensors["📡 Sensori Nativi dal Vivo<br/>Sysmon wevtapi.dll · JA4 tshark streaming<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Grafo Temporale + LLM 8B Su Richiesta<br/>Foundation-Sec-8B + Avvocato del Diavolo (0 MiB VRAM a riposo)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Resilienza e NIDS Perimetrale"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analizzatore 1 min + Guardiano 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 regole)<br/>DoH Bypass · Tunneling · C2 · Laterale · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Supervisiona e Ripara| AGH
        Watchdog -.->|Supervisiona e Ripara| Snort
    end

    subgraph Transport ["🧅 Anonimato ed Evasione DPI"]
        Bridge["🔌 Ponte DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound Ricorsivo (127.0.0.1:5335)<br/>Profilo privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Segmentazione TCP · Offuscamento SNI"]
    end

    subgraph External ["🌍 Internet / Rete Tor"]
        Resolvers["🔒 Quad9 Principale + Cloudflare Backup (DoH)<br/>+ Server Root DNSSEC (profilo privacy)"]
        Onion["🧅 Servizi Nascosti .onion"]
    end

    AGH -->|Profilo tor| Bridge
    AGH -->|Profilo privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Notifiche DPAPI via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### Pilastri Tecnici Verificati

| Livello | Componenti | Garanzie verificate |
| :--- | :--- | :--- |
| **🧅 Piano DNS Blindato** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profili (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotazione `IsolateSOCKSAuth`, `CookieAuthentication 1`, blocco WFP di DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IP DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 segnali locali (DGA, phishing/omoglifi, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC con sale, allowlist rispettata nel triage, oscuramento rigoroso fuori da `AI_MODE=full` e quarantena atomica con rollback. |
| **🔎 Snort IDS Perimetrale** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 regole locali ASCII** validate con `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, fughe `.onion`, C2 Cobalt Strike/Sliver/IRC, movimento laterale WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` anti-rumore, ACL per ambiti e avvisi `ntfy` DPAPI tramite Tor fail-closed. |
| **🐕 Autoriparazione e ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 scaglionato, failsafe fail-closed predefinito, analizzatore ogni 60 s, arbitraggio pulito della porta 53 (`IcsDnsEnabled=0`), rimozione automatica degli ACE residui (`S-1-5-21-...`), chiusura LLMNR/NetBIOS/WPAD/SMBv1 e manifest SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Due release compatibili per Snort IDS:** il nucleo DNS + XDR è pubblicato qui con **76 regole integrate**; **Snort IDS** dispone inoltre di un repository dedicato ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) per installazioni autonome senza AdGuard/Tor. Guida completa in [SNORT_WINDOWS_INTEGRATION.it.md](SNORT_WINDOWS_INTEGRATION.it.md).

### ⚠️ Rischi Noti e Limitazioni Operative

1. **GoodbyeDPI (`WinDivert`) e anticheat/EDR:** alcuni anticheat a livello kernel (*Vanguard*, *EAC*, *BattlEye*) possono entrare in conflito con `WinDivert64.sys`; puoi arrestare `GoodbyeDPI` senza perdere il DNS tramite Tor né Fortress XDR.
2. **Latenza a freddo su Tor:** il primo cache miss su 3 hop richiede `200–800 ms`; la cache ottimistica da 32 MB in RAM assorbe le ripetizioni in **0 ms**.
3. **TLD ad alto rischio:** `.zip`, `.mov`, `.country`, ecc. sono bloccati per impostazione predefinita; aggiungi eccezioni mirate (`@@||esempio.zip^`) in AdGuard se ti servono.

---

## 🔴 Livello 4 — Approfondito: Fortress XDR Locale v4.5.2, Modello STRIDE e 5 Progetti (`v3.1 → v5.0`)

### 🧬 Fortress XDR Locale (v4.5.2 — 100 % Offline)

La directory [`fortress-xdr/`](fortress-xdr/README.txt) include il codice sorgente completo del motore XDR locale senza dipendenze cloud (i modelli `.onnx`/`.gguf` e i database SQLite vengono addestrati o scaricati localmente in `C:\FortressXDR\` e mai caricati nel repository):

- **Motori e sensori nativi:** API loopback `127.0.0.1:18443` (Bearer 256-bit), **4 motori ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) con verifica SHA-256 fail-closed (`xdr_integrity.py`), **400 regole Sigma**, **YARA lazy** (TTL 120 s), lettore **Sysmon nativo `wevtapi.dll`** (zero sottoprocessi PowerShell), **JA4 in streaming** (`tshark`), rilevatore **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX HVCI** e **Grafo Temporale** anti-FP.
- **LLM 8B su richiesta e Red Team verificato:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` con consenso **Avvocato del Diavolo**, pulizia degli orfani e **0 MiB VRAM a riposo** (~15–85 MB RAM). Metriche Red Team reali: **`0/520` FP**, `98,64 %` DGA (`100 %` dizionario), `100 %` tunneling/phishing/bypass e `20/20` Kill Chain. Opera in **`DRY_RUN=1`** per impostazione predefinita.

### 🗺️ 5 Progetti Specializzati e 28 RFC Issue (`#6`–`#33`)

La roadmap di ricerca approfondita (`v3.1 → v5.0`) si articola in **5 Progetti tematici**, **5 Milestone** e **28 RFC Issue tecnici**:

| Progetto | Ambito di ricerca approfondita | Issue RFC |
| :--- | :--- | :---: |
| **1. IA Locale e Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 adattatori QLoRA GGUF, addestramento avversariale + Conformal Prediction, Active Learning + RAG vettoriale, ETW-TI/Sleep Mask e auto-risposta reversibile | `#6`–`#11`, `#23`, `#32` |
| **2. Server DNS, Privacy e Crittografia** | Sharding multi-DoH HMAC, **ODoH (RFC 9230)** su Tor, pinning **SPKI + Post-Quantistico `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Captive Portal, ECH e Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 e NIDS Next-Gen** | Suite PCAP offline in CI, pipeline bidirezionale Snort↔XDR↔AdGuard, aggiornatore ET Open via Tor, **Snort 3 Win64 Npcap** e **Suricata 7/8 + JA4 nativo + EVE JSON** | `#20`–`#24` |
| **4. Kernel WFP, Arti Rust, Anti-Forense e Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, ora anonima NTS/`sdwdate` + NCSI passivo + senza `hiberfil.sys` e gateway Hyper-V Whonix + modalità amnesica RAM-only | `#25`–`#28` |
| **5. Supply Chain, AllSigned, Linux/OpenWrt e Qualità** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + manifest HMAC-DPAPI, SBOM CycloneDX + ZIP riproducibile + OpenSSF Scorecard ≥ 9.0, fuzzing, Dashboard `127.0.0.1` + Prometheus e Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Per creare e collegare automaticamente i **5 Progetti** nella scheda **Projects** di GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Dettagli completi in [docs/ROADMAP-5.0.0.it.md](docs/ROADMAP-5.0.0.it.md), [docs/THREAT-MODEL.it.md](docs/THREAT-MODEL.it.md) e [Issue RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Struttura del Repository

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Livello 1: 1 clic
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Template AdGuard, Tor, Unbound, Snort (76 regole), PSL e .env.example
├── scripts/                    # Installer, ponte DoH/Tor, AI DNS Sentinel (5 moduli), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Motore XDR Locale v4.5.2 (14 moduli Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 test)
├── launchers/                  # Launcher silenziosi .vbs senza ricerca insicura nel PATH
├── extras/snort/               # Wrapper, regole sincronizzate e filtri event_filter (threshold.append)
├── tests/                      # 140 test guard + 11 IA + 3 admin + fixture PowerShell
├── tools/                      # Validatori CI (i18n, link, versione, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Container blindati Linux (read_only, cap_drop ALL, solo loopback)
├── docs/                       # Installazione facile, Architettura, Threat Model STRIDE, Roadmap v5.0, Limiti (12 lingue)
├── .github/                    # CI 7 job, CodeQL v4 (JS + Python), Release SLSA, template Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Ufficiale e Documentazione Completa (12 Lingue, Ordine Progressivo)

| Livello | Documento nel Repo | Pagina nella Wiki | Contenuto |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.it.md](docs/INSTALACION-FACIL.it.md) | [Guida di Installazione 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Installazione super semplice passo dopo passo per principianti |
| 🟢 1 | [docs/EDICIONES-WINDOWS.it.md](docs/EDICIONES-WINDOWS.it.md) | [Soluzione Porta 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Compatibilità Windows Home/Pro/Ent e arbitraggio porta 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.it.md](docs/TROUBLESHOOTING.it.md) | [Runbook e Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Ripristino, campus/VPN, captive portal e supporto quotidiano |
| 🟡 2 | [docs/ANALYZER.it.md](docs/ANALYZER.it.md) | [Hardening di Browser e OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | Analizzatore 1 min, ECH, DoH disattivato e protocolli LAN |
| 🟠 3 | [docs/ARCHITECTURE.it.md](docs/ARCHITECTURE.it.md) | [Architettura e Flusso dei Dati](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologia a 6 livelli, profili DNS, XDR e anti-manomissione |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.it.md](SNORT_WINDOWS_INTEGRATION.it.md) | [Snort IDS Nativo Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 regole, Npcap + WinDivert, DPAPI/Tor `ntfy` e gestore |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.it.md](docs/VERIFICACION-CERO-CONFIANZA.it.md) | [Sentinella AI e Traffico Esca](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 segnali IA DNS, Decoy CSPRNG e test distruttivi |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Locale e IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass e Memscan |
| 🔴 4 | [docs/THREAT-MODEL.it.md](docs/THREAT-MODEL.it.md) | [Verifica Zero-Trust](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matrice STRIDE/LINDDUN, asset critici e limiti reali |
| 🔴 4 | [docs/ROADMAP-5.0.0.it.md](docs/ROADMAP-5.0.0.it.md) | [Roadmap, Ricerca e Progetti](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 Progetti tematici, 28 RFC Issue (`#6`–`#33`) e 5 Milestone |
| 🔴 4 | [docs/LIMITS.it.md](docs/LIMITS.it.md) | [Benchmark e Prestazioni](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Limiti trasparenti, 0 ms cache e 0 MiB VRAM a riposo |

---

## 💚 Sostenere il Progetto e Licenza

Progetto 100 % open source sotto [Licenza MIT](LICENSE). Se ti è utile, puoi sostenerlo direttamente su **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autore:** [@jpscalero](https://github.com/jpscalero)
- **Policy:** [CHANGELOG.it.md](CHANGELOG.it.md) · [AUDITORIA.it.md](AUDITORIA.it.md) · [SECURITY.it.md](SECURITY.it.md) · [CONTRIBUTING.it.md](CONTRIBUTING.it.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
