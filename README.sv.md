# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktuell version: 3.0.0** — Ordnad **från det enklaste (3 klick, utan datorkunskaper) till det djupaste** (6-lagersarkitektur, Snort IDS med 76 regler, Fortress XDR Local v4.5.2 med 4 ONNX + 8B LLM samt Roadmap med 5 Projekt / 28 RFC-ärenden). **174 automatiserade tester** och **29/29 live-kontroller**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.sv.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.sv.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.sv.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Nivå 1 — Grundläggande: Kom Igång på 3 Klick (Utan Datorkunskaper)

### Vad gör det här projektet med enkla ord?
1. **Tar bort reklam, spårare och skadliga webbsidor** i hela din dator (webbläsare och program).
2. **Döljer för din internetoperatör vilka webbsidor du besöker**, genom att skicka DNS-frågorna krypterat via Tor utan att göra dina videor, spel eller nedladdningar långsammare.
3. **Övervakar och reparerar sig själv**, och du kan kontrollera eller avinstallera allt när som helst med ett dubbelklick.

### Superenkel installation (3 steg med musen, noll kommandon)

1. **Ladda ner paketet:** gå in på **[Releases (Senaste version v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** och klicka på `fortress-v3.0.0.zip` (eller klicka på den gröna knappen **`Code` → `Download ZIP`** ovan).
2. **Packa upp mappen:** högerklicka på ZIP-filen → **`Extrahera alla...`** → klicka på **`Extrahera`**.
3. **Dubbelklicka på [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** när Windows frågar om du tillåter ändringar, klicka på **`Ja`** och vänta några minuter.

> [!TIP]
> **Har du aldrig använt GitHub eller PowerShell förut?** Läs **[Guiden för enkel installation steg för steg](docs/INSTALACION-FACIL.sv.md)** eller öppna [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). Installeraren laddar ner allt från officiella sidor med verifiering av digital signatur och SHA-256, skapar din kontrollpanel på `http://127.0.0.1:3000` och sparar ditt lösenord säkert i `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort och Fortress XDR är valfria** (om du svarar nej fungerar allt ändå).

### Dina 5 1-klicksknappar (utan konsol)

| Fil | Vad den gör med ett dubbelklick |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Installerar och konfigurerar allt automatiskt från grunden |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Kontrollerar att fästningen är 100 % aktiv (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Återställer alla ändringar och lämnar Windows exakt som tidigare |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Verifierar intrångsdetektorn Snort IDS (endast om du aktiverade den) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Öppnar en enkel meny med 12 alternativ för att hantera Snort |

### Kompatibilitet med Windows och Nätverk (automatisk)

Fungerar på **Windows 10 och Windows 11 (64-bitars)** via **Wi-Fi eller Ethernet-kabel**. Installeraren känner automatiskt av din Windows-utgåva och tillämpar endast det som stöds:

| Utgåva | Tillämpad profil | Vad som aktiveras automatiskt |
| :--- | :--- | :--- |
| **Home** | Bas | Komplett kärna med DNS + Tor + Unbound + brandvägg + failsafe + watchdog + analysator |
| **Pro** | Avancerad | Allt från Home + loggning av brandvägg/DNS, Defender-granskning (ASR/NP/CFA), App Control, BitLocker och Hyper-V/Sandbox |
| **Education** | Utbildning | Allt från Pro + AppLocker, Credential Guard och Application Guard (skrivskyddad) |
| **Enterprise** | Företag | Allt från Education + konsoliderad rapport `edition-hardening.report.json` |

Detaljer finns i [docs/EDICIONES-WINDOWS.sv.md](docs/EDICIONES-WINDOWS.sv.md) och [docs/DNS-ALL-INTERFACES-2026-11-28.sv.md](docs/DNS-ALL-INTERFACES-2026-11-28.sv.md).

### 🆘 Och om något går fel eller jag tappar internet?
1. **Snabbdiagnostik:** kör `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Återställ på 10 sekunder:** dubbelklicka på [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (och `revert_snort.ps1` om du aktiverade Snort).
3. **Universitetsnätverk, hotell eller VPN:** se [docs/TROUBLESHOOTING.sv.md](docs/TROUBLESHOOTING.sv.md) och [docs/LIMITS.sv.md](docs/LIMITS.sv.md).

---

## 🟡 Nivå 2 — Medel: DNS-profiler, Integritet och Verifiering

### Avancerad distribution via PowerShell (Administratör)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS-fästning (profiler: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Valfritt) Egen rekursiv resolver Unbound (profil privacy, noll tredje part)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Valfritt) Passiv Snort IDS (76 regler + DPAPI-larm via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Valfritt) Fortress XDR Local (4 ONNX + 8B LLM vid behov + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> För **Linux och härdad Docker** (`read_only`, `cap_drop: ALL`, IPv4/IPv6-`nftables`): se [docs/LINUX.sv.md](docs/LINUX.sv.md).

### Integritetslägen för Sentinel: `AI_MODE`

| Läge | Vad som lämnar datorn | Huvudmotor | Rekommenderad användning |
| :--- | :--- | :--- | :--- |
| `off` | **Ingenting** | 18 lokala heuristiska signaler | Maximal enkelhet utan XDR |
| `local` | **Ingenting** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Maximalt skydd + noll moln** |
| `aggregate` *(standard)* | Endast saltad HMAC-hash + mått | Heuristiker + lokal XDR-brygga om aktiv | Balanserad daglig användning |
| `full` | Fullständigt domännamn (via Tor `AI_USE_TOR=1`) | Djupanalys vid felsökning | Endast kontrollerade tester |

### Live-verifiering och 174 automatiserade tester

```powershell
# Fullständig live-diagnostik (29 kontroller, automatisk UAC-upphöjning)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Realtidsanalysator (en manuell körning; körs varje minut)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Repositoryts automatiserade testsviter (174 tester)
npm test                   # 140 tester för kärna, DoH-brygga, watchdog och regressioner
npm run test:ai            # 11 DNS-AI-tester (18 features, baseline, feedback, guard)
npm run test:admin         # 3 upphöjda ACL- och hälsotester på Windows
npm run test:xdr           # 20 pytest-tester för Fortress XDR v4.5.2
npm run lint:ps            # 71 .ps1-skript med giltig syntax och UTF-8 BOM
npm run validate:config    # YAML-invarianter + integritet + läckageskydd
```

Oberoende negativa tester (*Zero-Trust* mot `8.8.8.8`/`853`, `dnssec-failed.org`, verklig Tor-utgång, `alert.ids` och SHA-256) finns i [docs/VERIFICACION-CERO-CONFIANZA.sv.md](docs/VERIFICACION-CERO-CONFIANZA.sv.md).

---

## 🟠 Nivå 3 — Avancerad: 6-lagersarkitektur och Snort IDS (76 Regler)

> 📖 Formell design, DNS-profiler och fail-closed-invarianter i [docs/ARCHITECTURE.sv.md](docs/ARCHITECTURE.sv.md) och i den [Officiella Wikin](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Arbetsstation Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Webbläsare + Applikationer<br/>(Inbyggd DoH/WebRTC blockerade)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG-brus + Jitter"]
        Apps -->|UDP/TCP 53 0ms cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM-cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 DNS-AI-lager + Fortress XDR v4.5.2 (100% Lokalt)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 signaler · Baseline · HMAC-feedback"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA lazy"]
            Sensors["📡 Inbyggda Live-sensorer<br/>Sysmon wevtapi.dll · JA4 tshark-strömning<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Temporalgraf + 8B LLM Vid Behov<br/>Foundation-Sec-8B + Djävulens advokat (0 MiB VRAM viloläge)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Motståndskraft och Perimetral NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed Failsafe<br/>+ Analysator 1 min + Väktare 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 regler)<br/>DoH Bypass · Tunneling · C2 · Lateral · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Övervakar och Reparerar| AGH
        Watchdog -.->|Övervakar och Reparerar| Snort
    end

    subgraph Transport ["🧅 Anonymitet och DPI-kringgående"]
        Bridge["🔌 DoH/Tor-brygga (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekursiv Unbound (127.0.0.1:5335)<br/>Profil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP-segmentering · SNI-obfuskering"]
    end

    subgraph External ["🌍 Internet / Tor-nätverket"]
        Resolvers["🔒 Quad9 Huvud + Cloudflare Reserv (DoH)<br/>+ DNSSEC-rotservrar (profil privacy)"]
        Onion["🧅 Dolda .onion-tjänster"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|DPAPI-larm via Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### Verifierade Tekniska Pelare

| Lager | Komponenter | Verifierade garantier |
| :--- | :--- | :--- |
| **🧅 Härdat DNS-plan** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profiler (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotation `IsolateSOCKSAuth`, `CookieAuthentication 1`, WFP-blockering av DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` och DoH-IP `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 lokala signaler (DGA, nätfiske/homoglyfer, TXT/NXDOMAIN-tunneling, Fast-Flux, beaconing), saltad HMAC-cache, respekterad tillåtelselista vid triage, strikt maskering utanför `AI_MODE=full` och atomär karantän med återställning. |
| **🔎 Perimetral Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 lokala ASCII-regler** validerade med `snort -T` (DoH-bypass TCP/UDP/SNI, DNS-tunneling, `.onion`-läckor, C2 Cobalt Strike/Sliver/IRC, lateral rörelse WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), brusdämpande `threshold.conf`, omfångsbaserad ACL och fail-closed DPAPI-larm `ntfy` via Tor. |
| **🐕 Självläkning och ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Stegvis Watchdog v3.1, fail-closed failsafe som standard, analysator var 60:e s, ren port 53-hantering (`IcsDnsEnabled=0`), automatisk rensning av kvarvarande ACE:er (`S-1-5-21-...`), stängning av LLMNR/NetBIOS/WPAD/SMBv1 samt SHA-256 + Authenticode-manifest. |

> [!IMPORTANT]
> **Två kompatibla utgåvor för Snort IDS:** DNS + XDR-kärnan publiceras här med **76 integrerade regler**; **Snort IDS** har dessutom ett eget repository ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) för fristående installationer utan AdGuard/Tor. Fullständig guide finns i [SNORT_WINDOWS_INTEGRATION.sv.md](SNORT_WINDOWS_INTEGRATION.sv.md).

### ⚠️ Kända Risker och Driftsbegränsningar

1. **GoodbyeDPI (`WinDivert`) och anti-cheat/EDR:** vissa kärnbaserade anti-cheat-system (*Vanguard*, *EAC*, *BattlEye*) kan hamna i konflikt med `WinDivert64.sys`; du kan stoppa `GoodbyeDPI` utan att förlora DNS över Tor eller Fortress XDR.
2. **Kall latens i Tor:** en första cache-miss över 3 hopp tar `200–800 ms`; den optimistiska RAM-cachen på 32 MB hanterar upprepade förfrågningar på **0 ms**.
3. **Högrisk-TLD:er:** `.zip`, `.mov`, `.country` m.fl. blockeras som standard; lägg till riktade undantag (`@@||exempel.zip^`) i AdGuard vid behov.

---

## 🔴 Nivå 4 — Djupgående: Fortress XDR Local v4.5.2, STRIDE-modell och 5 Projekt (`v3.1 → v5.0`)

### 🧬 Fortress XDR Local (v4.5.2 — 100 % Offline)

Katalogen [`fortress-xdr/`](fortress-xdr/README.txt) innehåller den fullständiga källkoden till den lokala XDR-motorn utan molnberoenden (modellerna `.onnx`/`.gguf` och SQLite-databaserna tränas eller hämtas lokalt till `C:\FortressXDR\` och laddas aldrig upp i repositoryt):

- **Motorer och inbyggda sensorer:** Loopback-API `127.0.0.1:18443` (256-bitars Bearer), **4 ONNX-motorer** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) med fail-closed SHA-256-verifiering (`xdr_integrity.py`), **400 Sigma-regler**, **YARA lazy** (TTL 120 s), inbyggd **Sysmon-läsare `wevtapi.dll`** (noll PowerShell-underprocesser), **JA4-strömning** (`tshark`), **DNS Bypass**-detektor (Sysmon 3 mot 22 + `Dnscache`-cache), **Memscan RWX HVCI** och anti-FP **Temporalgraf**.
- **8B LLM vid behov och verifierat Red Team:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` med konsensus via **Djävulens advokat**, städning av kvarlämnade processer och **0 MiB VRAM i viloläge** (~15–85 MB RAM). Verkliga Red Team-mätvärden: **`0/520` FP**, `98,64 %` DGA (`100 %` ordlistebaserad), `100 %` tunneling/nätfiske/bypass och `20/20` Kill Chains. Körs i **`DRY_RUN=1`** som standard.

### 🗺️ 5 Specialiserade Projekt och 28 RFC-ärenden (`#6`–`#33`)

Den djupgående forskningskartan (`v3.1 → v5.0`) delas in i **5 tematiska Projekt**, **5 Milestones** och **28 tekniska RFC-ärenden**:

| Projekt | Djupforskningsfokus | RFC-ärenden |
| :--- | :--- | :---: |
| **1. Lokal AI och Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 QLoRA GGUF-adaptrar, adversariell träning + Conformal Prediction, Active Learning + vektor-RAG, ETW-TI/Sleep Mask och reversibel auto-respons | `#6`–`#11`, `#23`, `#32` |
| **2. DNS-server, Integritet och Kryptografi** | Multi-DoH HMAC-sharding, **ODoH (RFC 9230)** över Tor, pinning **SPKI + Postkvant `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, Kaptiv Portal, ECH och Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 och NIDS Next-Gen** | Offline PCAP-svit i CI, dubbelriktad pipeline Snort↔XDR↔AdGuard, ET Open-uppdaterare via Tor, **Snort 3 Win64 Npcap** och **Suricata 7/8 + inbyggd JA4 + EVE JSON** | `#20`–`#24` |
| **4. Kernel WFP, Arti Rust, Anti-forensik och Hyper-V** | WFP `default-deny` Killswitch, **Arti (Rust) + Vanguards + CGO**, anonym tid NTS/`sdwdate` + passiv NCSI + utan `hiberfil.sys` och Whonix Hyper-V-gateway + amnestiskt RAM-only-läge | `#25`–`#28` |
| **5. Leveranskedja, AllSigned, Linux/OpenWrt och Kvalitet** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + HMAC-DPAPI-manifest, CycloneDX SBOM + reproducerbar ZIP + OpenSSF Scorecard ≥ 9.0, fuzzing, Dashboard `127.0.0.1` + Prometheus och Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

För att automatiskt skapa och länka de **5 Projekten** under fliken **Projects** på GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Fullständiga detaljer finns i [docs/ROADMAP-5.0.0.sv.md](docs/ROADMAP-5.0.0.sv.md), [docs/THREAT-MODEL.sv.md](docs/THREAT-MODEL.sv.md) och [RFC-ärenden](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Repositorystruktur

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Nivå 1: 1 klick
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Mallar för AdGuard, Tor, Unbound, Snort (76 regler), PSL och .env.example
├── scripts/                    # Installerare, DoH/Tor-brygga, AI DNS Sentinel (5 moduler), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Lokal XDR-motor v4.5.2 (14 Python-moduler, Sysmon XML, ONNX/QLoRA-träning, Red Team, 20 tester)
├── launchers/                  # Tysta .vbs-startare utan osäker PATH-sökning
├── extras/snort/               # Wrappers, synkroniserade regler och event_filter (threshold.append)
├── tests/                      # 140 guard-tester + 11 AI + 3 admin + PowerShell-fixtures
├── tools/                      # CI-validatorer (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Härdade Linux-containrar (read_only, cap_drop ALL, endast loopback)
├── docs/                       # Enkel installation, Arkitektur, STRIDE Threat Model, Roadmap v5.0, Begränsningar (12 språk)
├── .github/                    # 7-jobbs CI, CodeQL v4 (JS + Python), SLSA Release, Issue/PR/RFC-mallar
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Officiell Wiki och Fullständig Dokumentation (12 Språk, Progressiv Ordning)

| Nivå | Dokument i Repositoryt | Sida i Wikin | Innehåll |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.sv.md](docs/INSTALACION-FACIL.sv.md) | [1-klicks installationsguide](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Superenkel steg-för-steg-installation för nybörjare |
| 🟢 1 | [docs/EDICIONES-WINDOWS.sv.md](docs/EDICIONES-WINDOWS.sv.md) | [Lösning Port 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Kompatibilitet Windows Home/Pro/Ent och port 53-hantering |
| 🟡 2 | [docs/TROUBLESHOOTING.sv.md](docs/TROUBLESHOOTING.sv.md) | [Runbook och Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Återställning, campus/VPN, kaptiva portaler och daglig support |
| 🟡 2 | [docs/ANALYZER.sv.md](docs/ANALYZER.sv.md) | [Härdning av Webbläsare och OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | 1-minutsanalysator, ECH, inaktiverad DoH och LAN-protokoll |
| 🟠 3 | [docs/ARCHITECTURE.sv.md](docs/ARCHITECTURE.sv.md) | [Arkitektur och Dataflöde](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6-lagerstopologi, DNS-profiler, XDR och manipulationsskydd |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.sv.md](SNORT_WINDOWS_INTEGRATION.sv.md) | [Inbyggd Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 regler, Npcap + WinDivert, DPAPI/Tor `ntfy` och hanterare |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.sv.md](docs/VERIFICACION-CERO-CONFIANZA.sv.md) | [AI Sentinel och Lockbetestrafik](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 DNS-AI-signaler, CSPRNG-decoy och destruktiva tester |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local och AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, 8B LLM, Sysmon `wevtapi.dll`, JA4, DNS Bypass och Memscan |
| 🔴 4 | [docs/THREAT-MODEL.sv.md](docs/THREAT-MODEL.sv.md) | [Zero-Trust-verifiering](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | STRIDE/LINDDUN-matris, skyddade tillgångar och verkliga gränser |
| 🔴 4 | [docs/ROADMAP-5.0.0.sv.md](docs/ROADMAP-5.0.0.sv.md) | [Roadmap, Forskning och Projekt](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 tematiska Projekt, 28 RFC-ärenden (`#6`–`#33`) och 5 Milestones |
| 🔴 4 | [docs/LIMITS.sv.md](docs/LIMITS.sv.md) | [Benchmarks och Prestanda](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Transparenta gränser, 0 ms cache och 0 MiB VRAM i viloläge |

---

## 💚 Stöd Projektet och Licens

100 % öppen källkod under [MIT-licensen](LICENSE). Om du har nytta av projektet kan du stödja det direkt på **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Skapare:** [@jpscalero](https://github.com/jpscalero)
- **Policyer:** [CHANGELOG.sv.md](CHANGELOG.sv.md) · [AUDITORIA.sv.md](AUDITORIA.sv.md) · [SECURITY.sv.md](SECURITY.sv.md) · [CONTRIBUTING.sv.md](CONTRIBUTING.sv.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
