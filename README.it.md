# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Versione attuale: 3.0.0** — Piattaforma unificata di **Privacy DNS, Evasione Anticensura, IA/XDR 100% Locale e NIDS Perimetrale** per Windows 11/10 (con profilo Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + Unbound Ricorsivo + GoodbyeDPI + **AI DNS Sentinel (18 segnali + baseline + feedback)** + **Fortress XDR Locale v4.5.2 (4 modelli ONNX + LLM 8B su richiesta + Sysmon nativo `wevtapi.dll` + JA4 streaming + DNS Bypass + Memscan HVCI + Grafo Kill-Chain)** + **Snort IDS (76 regole)** + Self-Healing Watchdog v3.1. **174 test automatizzati** (`140` guard + `11` IA + `3` admin + `20` pytest XDR) e **29/29 verifiche dal vivo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.it.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.it.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Regole%20Locali-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.it.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Prima volta qui?** Segui la **[Guida di installazione facile](docs/INSTALACION-FACIL.it.md)** oppure fai doppio clic su [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): scarica AdGuard Home, Tor Expert Bundle e GoodbyeDPI verificando SHA-256 e Authenticode, crea il tuo utente del pannello senza esporre password nella CLI e rende operativa l'intera fortezza in un unico passaggio.

> [!IMPORTANT]
> **Due release compatibili per Snort IDS:** il nucleo DNS + XDR è pubblicato qui; **Snort IDS** dispone inoltre di un repository dedicato ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) per distribuzioni autonome. In questo repository Snort è integrato con **76 regole verificate**, notifiche `ntfy` cifrate con DPAPI tramite Tor e correlazione diretta con **Fortress XDR**.

---

## 🏛️ Architettura a 6 Livelli (v3.0.0)

> 📖 Progetto formale, invarianti fail-closed e flussi completi in [docs/ARCHITECTURE.it.md](docs/ARCHITECTURE.it.md) e nella [Wiki Ufficiale](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Workstation Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Browser + Applicazioni<br/>(DoH nativo/WebRTC bloccati)"]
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

---

## ✨ Pilastri Tecnici di v3.0.0

| Livello | Componenti | Garanzie verificate |
| :--- | :--- | :--- |
| **🧅 Piano DNS Blindato** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profili (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotazione `IsolateSOCKSAuth`, `CookieAuthentication 1`, blocco WFP di DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IP DoH `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 segnali locali (DGA, phishing/omoglifi, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), cache HMAC con sale, allowlist rispettata nel triage, oscuramento rigoroso fuori da `AI_MODE=full` e quarantena atomica con rollback. |
| **🧬 Fortress XDR Locale v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | API loopback `127.0.0.1:18443` con Bearer 256-bit, **4 motori ONNX**, **400 regole Sigma**, **YARA lazy** (TTL 120 s), lettore **Sysmon nativo `wevtapi.dll`** (zero sottoprocessi PowerShell), **JA4 streaming** (`tshark`), rilevatore **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX** compatibile HVCI, **Grafo Temporale** anti-FP e **LLM 8B su richiesta** con consenso **Avvocato del Diavolo**, pulizia automatica dei processi orfani e **0 MiB VRAM a riposo**. |
| **🔎 Snort IDS Perimetrale** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 regole locali ASCII** validate con `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, fughe `.onion`, C2 Cobalt Strike/Sliver/IRC, movimento laterale WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` anti-rumore, ACL per ambiti e avvisi `ntfy` DPAPI tramite Tor fail-closed. |
| **🐕 Autoriparazione e Hardening** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Watchdog v3.1 scaglionato, failsafe fail-closed per impostazione predefinita, analizzatore ogni 60 s, arbitraggio sicuro della porta 53 (`IcsDnsEnabled=0`), rimozione automatica degli ACE residui (`S-1-5-21-...`), chiusura LLMNR/NetBIOS/WPAD/SMBv1, manifest SHA-256 + Authenticode e profili per edizione di Windows. |
| **🔬 Qualità, CI e Supply Chain** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 test automatizzati**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` su cronologia completa + Docs/12 lingue/Mermaid/link), **CodeQL v4 (JavaScript + Python)** e Release con **SLSA Build Provenance**. |

---

## 🚀 Distribuzione Rapida (Windows 11 / 10)

### Opzione A — Installazione automatica con 1 doppio clic (consigliata)

1. Scarica il pacchetto verificato da [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (oppure `git clone`).
2. Decomprimi e fai doppio clic su [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. La procedura guidata scarica i componenti verificando **SHA-256 + Authenticode**, configura AdGuard Home via API senza esporre password nella CLI (`PANEL-CREDENCIALES.txt` viene creato direttamente con ACL ristretta), distribuisce la fortezza e chiede se desideri integrare Snort IDS.

### Opzione B — Distribuzione avanzata via PowerShell (Amministratore)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Fortezza DNS (profili: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opzionale) Risolutore ricorsivo proprio Unbound (profilo privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opzionale) Snort IDS passivo (76 regole + ntfy DPAPI via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opzionale) Fortress XDR Locale (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Per Linux (Docker blindato `read_only` + `nftables` anti-fuga IPv4/IPv6): consulta [docs/LINUX.it.md](docs/LINUX.it.md).

---

## 🧬 Fortress XDR Locale (v4.5.2)

La directory [`fortress-xdr/`](fortress-xdr/README.txt) include il codice sorgente completo del motore XDR locale senza dipendenze cloud (i modelli binari `.onnx`/`.gguf` e i database SQLite vengono addestrati o scaricati localmente in `C:\FortressXDR\` tramite gli script in `fortress-xdr/training/` e `xdr_intel_updater.py`, mai caricati nel repository):

- **Latenza e risorse verificate in produzione:** daemon ~15–85 MB RAM a riposo, inferenza ONNX < 10 ms su CPU, **0 MiB VRAM a riposo** (l'LLM `Foundation-Sec-8B` si carica solo su richiesta quando un evento supera `LLM_MIN_CPU_SCORE` o attiva una Kill Chain, e si scarica automaticamente dopo 60 s di inattività con pulizia dei processi orfani).
- **Red Team verificato (LLM reale):** `0/520` falsi positivi, `98,64%` rilevamento DGA (`100%` dizionario), `100%` DNS tunneling, `100%` phishing, `100%` DNS Bypass, `20/20` Kill Chain e `20/20` consenso con Avvocato del Diavolo.
- **Modalità sicura predefinita (`DRY_RUN=1`):** esegue audit, correla e genera avvisi e incidenti senza bloccare processi critici né interrompere la connettività DNS.
- **Integrità fail-closed:** `xdr_integrity.py` verifica lo SHA-256 di ogni modello `.onnx` e `.gguf` rispetto al manifest prima di caricarlo.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Regole Locali)

Integrazione passiva tramite **Npcap** in coesistenza con `WinDivert` (GoodbyeDPI) senza toccare la porta `53`. Nella `v3.0.0` il set di [`config/local.rules`](config/local.rules) passa da **56 a 76 regole verificate** con `snort -T`:

- **Anti-fuga DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** rileva fughe UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **DoH diretto TCP/UDP `443`** verso Cloudflare/Google/Quad9/OpenDNS, SNI DoH pubblico, query DNS UDP sovradimensionate (`dsize:>200`, tunneling) e fughe `.onion` fuori da Tor.
- **C2, Backdoor e Movimento Laterale (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** scansioni Nmap (SYN/FIN/XMAS/NULL/Payload), forza bruta SSH/RDP/SMB, porte C2 classiche e moderne (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) e Kerberos/LDAP (`88/389/636`).
- **LOLBins, Download Pericolosi e LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, attacchi WPAD (`/wpad.dat`), User-Agent `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, download HTTP `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` e raffiche NTP (`:123`).

Dettagli completi, gestore interattivo (`GESTOR_SNORT.cmd`), validazione (`COMPROBAR_SNORT.cmd`) e rimozione (`revert_snort.ps1`) in [SNORT_WINDOWS_INTEGRATION.it.md](SNORT_WINDOWS_INTEGRATION.it.md).

---

## 🪟 Compatibilità per Edizione di Windows e Rete

| Edizione | Profilo applicato | Copertura automatica |
| :--- | :--- | :--- |
| **Home** | Base | Nucleo DNS/Tor/Unbound/firewall/failsafe/watchdog/analizzatore |
| **Pro** | Avanzato | Tutto ciò di Home + logging firewall/DNS Client, audit Defender (ASR/NP/CFA), App Control, BitLocker e Hyper-V/Sandbox |
| **Education** | Istruzione | Tutto ciò di Pro + AppLocker, Credential Guard e Application Guard (sola lettura) |
| **Enterprise** | Aziendale | Tutto ciò di Education + report consolidato `edition-hardening.report.json` |

Funziona su **Ethernet, Wi-Fi e schede virtuali**: tutti gli adattatori non-loopback con IP impostano IPv4 `127.0.0.1` (e `::1` quando lo stack IPv6 è attivo). Consulta [docs/EDICIONES-WINDOWS.it.md](docs/EDICIONES-WINDOWS.it.md) e [docs/DNS-ALL-INTERFACES-2026-11-28.it.md](docs/DNS-ALL-INTERFACES-2026-11-28.it.md).

---

## 🧪 Verifica, Diagnostica e Suite di Test

```powershell
# Diagnostica integrale dal vivo (29 controlli, autoelevazione UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Diagnostica Snort IDS e gestore a 12 opzioni
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Analizzatore in tempo reale (una singola esecuzione manuale)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Suite automatizzate del repository (174 test)
npm test                   # 140 test di nucleo, ponte DoH, watchdog e regressioni
npm run test:ai            # 11 test IA DNS (feature, baseline, feedback, guard)
npm run test:admin         # 3 test elevati di ACL e stato su Windows
npm run test:xdr           # 20 test pytest di Fortress XDR v4.5.2
npm run lint:ps            # 71 script .ps1 con sintassi valida e BOM UTF-8
npm run validate:config    # Invarianti YAML + privacy + anti-fuga
```

Test negativi indipendenti (*Zero-Trust* contro `8.8.8.8`/`853`, `dnssec-failed.org`, uscita Tor reale, `alert.ids` e integrità SHA-256) in [docs/VERIFICACION-CERO-CONFIANZA.it.md](docs/VERIFICACION-CERO-CONFIANZA.it.md).

---

## 🔒 Privacy della Sentinella: `AI_MODE`

| Modalità | Cosa lascia il sistema | Motore principale | Uso consigliato |
| :--- | :--- | :--- | :--- |
| `off` | **Nulla** | Euristiche locali + 18 feature | Privacy assoluta senza XDR |
| `local` | **Nulla** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Locale (4 ONNX + 8B LLM)** | **Massima protezione + zero cloud** |
| `aggregate` *(predefinita)* | Solo hash HMAC con sale + metriche statistiche | Euristiche + XDR locale se attivo | Uso quotidiano bilanciato |
| `full` | Dominio completo (tramite Tor se `AI_USE_TOR=1`) | Analisi approfondita in debug | Solo test controllati |

---

## 🗺️ Roadmap Generale e Ricerca Approfondita (`v3.1 → v5.0`)

La ricerca approfondita per l'evoluzione del progetto è organizzata in **5 Milestone** e **28 RFC Issue tecnici (`#6`–`#33`)** su GitHub articolati su 6 direttrici:

- **IA e Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GNN GraphSAGE ONNX sul grafo temporale, 4 adattatori QLoRA GGUF firmati, addestramento avversariale + Conformal Prediction, Active Learning + RAG vettoriale locale, rilevamento avanzato di iniezione (Sleep Mask / NTDLL) e auto-risposta graduale reversibile.
- **Server DNS e Crittografia (`area:dns-privacy`, `#12`–`#19`):** Sharding multi-DoH HMAC con circuiti Tor disgiunti, **ODoH (RFC 9230)** su Tor, pinning **SPKI + TLS Post-Quantistico `X25519MLKEM768` (RFC 10024)**, anti-rebinding sul ponte DoH, chiusura SMHNR + sorveglianza Event Log 4946–4948, Captive Portal con chiusura forzata automatica, ECH end-to-end e traffico esca DNS di 2ª generazione.
- **Snort IDS e NIDS Next-Gen (`area:snort-ids`, `#20`–`#24`):** Batteria PCAP offline per le 76+ regole, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) con JA4 nativo + EVE JSON → XDR**, correlazione bidirezionale Snort ↔ XDR ↔ AdGuard e aggiornatore di feed comunitari via Tor con `snort -T` fail-closed.
- **Kernel, Anti-Forense e Compartimentazione (`area:kernel-hardening`, `#25`–`#28`):** Killswitch WFP `default-deny`, motore **Arti (Rust) + Vanguards + CGO**, ora anonima NTS/`sdwdate` + NCSI passivo + senza `hiberfil.sys`, e gateway Hyper-V stile Whonix + profilo amnesico RAM-only.
- **Supply Chain e Osservabilità (`area:supply-chain` / `area:observability`, `#29`–`#33`):** Account `NT SERVICE`, PowerShell `AllSigned` + manifest HMAC-DPAPI, SBOM CycloneDX + build riproducibili + OpenSSF Scorecard ≥ 9.0, fuzzing continuo DNS/SOCKS5/XDR, Dashboard Web loopback `127.0.0.1` + Prometheus e parità Linux `systemd` + eBPF + OpenWrt VLAN.

Consulta tutti i dettagli in [docs/ROADMAP-5.0.0.it.md](docs/ROADMAP-5.0.0.it.md), nelle [Issue RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) e nella pagina Wiki [Roadmap, Ricerca e Progetti](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Per sincronizzare la bacheca GitHub Projects v2 con le 28 issue dopo aver autorizzato `gh auth refresh -s project,read:project`, usa `tools/sync-github-project.ps1`.

---

## ⚠️ Rischi Noti e Limitazioni Operative

1. **GoodbyeDPI (`WinDivert`) e anticheat/EDR:** alcuni anticheat a livello kernel (*Vanguard*, *EAC*, *BattlEye*) possono entrare in conflitto con `WinDivert64.sys`; puoi arrestare `GoodbyeDPI` senza perdere il DNS tramite Tor né Fortress XDR.
2. **Latenza a freddo su Tor:** il primo cache miss su 3 hop richiede `200–800 ms`; la cache ottimistica da 32 MB in RAM assorbe le ripetizioni in **0 ms**.
3. **TLD ad alto rischio:** `.zip`, `.mov`, `.country`, ecc. sono bloccati per impostazione predefinita; aggiungi eccezioni mirate (`@@||esempio.zip^`) se ti servono.
4. **Reti universitarie, captive portal e VPN:** consulta [docs/TROUBLESHOOTING.it.md](docs/TROUBLESHOOTING.it.md) e la mappa dei limiti reali in [docs/LIMITS.it.md](docs/LIMITS.it.md).

---

## 📁 Struttura del Repository

```text
adguardhome-tor-dns-fortress/
├── config/                     # Template AdGuard, Tor, Unbound, Snort (76 regole), PSL e .env.example
├── scripts/                    # Installer, ponte DoH/Tor, AI DNS Sentinel (5 moduli), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Motore XDR Locale v4.5.2 (14 moduli Python, Sysmon XML, training ONNX/QLoRA, Red Team, 20 test)
├── launchers/                  # Launcher silenziosi .vbs senza ricerca insicura nel PATH
├── extras/snort/               # Wrapper, regole sincronizzate e filtri event_filter (threshold.append)
├── tests/                      # 140 test guard + 11 IA + 3 admin + fixture PowerShell
├── tools/                      # Validatori CI (i18n, link, versione, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Container blindati Linux (read_only, cap_drop ALL, solo loopback)
├── docs/                       # Architettura, Threat Model STRIDE, Roadmap v5.0, Limiti, Guide (12 lingue)
├── .github/                    # CI 7 job, CodeQL v4 (JS + Python), Release SLSA, template Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Distribuzione 1-Click verificata tramite SHA-256 e Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Wiki Ufficiale e Documentazione (12 Lingue)

Tutta la documentazione enciclopedica aggiornata alla **v3.0.0** è disponibile nella **[Wiki Ufficiale su GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Documento nel Repo | Pagina nella Wiki | Contenuto |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.it.md](docs/INSTALACION-FACIL.it.md) | [Guida di Installazione 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Distribuzione passo dopo passo per principianti ed esperti |
| [docs/ARCHITECTURE.it.md](docs/ARCHITECTURE.it.md) | [Architettura e Flusso dei Dati](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologia a 6 livelli, profili DNS, XDR e anti-manomissione |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Locale e IA](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon nativo, JA4 streaming, DNS Bypass e Memscan |
| [SNORT_WINDOWS_INTEGRATION.it.md](SNORT_WINDOWS_INTEGRATION.it.md) | [Snort IDS Nativo Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 regole, Npcap + WinDivert, DPAPI/Tor `ntfy` e gestore |
| [docs/THREAT-MODEL.it.md](docs/THREAT-MODEL.it.md) | [Verifica Zero-Trust](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Matrice STRIDE/LINDDUN, asset e test distruttivi |
| [docs/ROADMAP-5.0.0.it.md](docs/ROADMAP-5.0.0.it.md) | [Roadmap, Ricerca e Progetti](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC Issue (`#6`–`#33`) e 5 Milestone (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.it.md](docs/TROUBLESHOOTING.it.md) | [Runbook e Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Ripristino, campus/VPN e diagnostica forense |
| [docs/LIMITS.it.md](docs/LIMITS.it.md) | [Benchmark e Prestazioni](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Cosa protegge, cosa resta fuori ambito e metriche reali |
| [docs/ANALYZER.it.md](docs/ANALYZER.it.md) | [Sentinella IA e Traffico Esca](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | Analizzatore 1 min, entropia DGA, baseline e decoy |
| [docs/WINDOWS_PORT_53_FIX.it.md](docs/WINDOWS_PORT_53_FIX.it.md) | [Soluzione Porta 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Neutralizzazione reversibile di `SharedAccess` / ICS |

---

## 🆘 Se Qualcosa Non Funziona

1. **Nessuna connessione Internet dopo una modifica:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Verificare stato e riparazioni automatiche:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Controllare la salute dell'XDR locale:** interrogare `GET http://127.0.0.1:18443/v1/health` con il token Bearer in `C:\FortressXDR\config\api.token`.
4. **Ripristinare completamente:** `scripts\uninstall_fortress.ps1` (conserva i dati salvo `-RemoveData`) e `revert_snort.ps1` per Snort.

---

## 💚 Sostenere il Progetto e Licenza

Progetto 100% open source sotto [Licenza MIT](LICENSE). Se ti è utile, puoi sostenerlo direttamente su **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autore:** [@jpscalero](https://github.com/jpscalero)
- **Policy:** [CHANGELOG.it.md](CHANGELOG.it.md) · [AUDITORIA.it.md](AUDITORIA.it.md) · [SECURITY.it.md](SECURITY.it.md) · [CONTRIBUTING.it.md](CONTRIBUTING.it.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
