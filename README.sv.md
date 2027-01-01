# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktuell version: 3.0.0** — Enhetlig plattform för **DNS-integritet, Censurkringgående, 100 % Lokal AI/XDR och Perimetral NIDS** för Windows 11/10 (med Linux/Docker-profil): AdGuard Home + Tor SOCKS5/DNSPort + Rekursiv Unbound + GoodbyeDPI + **AI DNS Sentinel (18 signaler + baseline + feedback)** + **Fortress XDR Local v4.5.2 (4 ONNX-modeller + 8B LLM vid behov + inbyggd Sysmon `wevtapi.dll` + JA4-strömning + DNS Bypass + Memscan HVCI + Kill-Chain-graf)** + **Snort IDS (76 regler)** + Self-Healing Watchdog v3.1. **174 automatiserade tester** (`140` guard + `11` AI + `3` admin + `20` pytest XDR) och **29/29 live-kontroller**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.sv.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.sv.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.sv.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Första gången här?** Följ **[Guiden för enkel installation](docs/INSTALACION-FACIL.sv.md)** eller dubbelklicka på [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): laddar ner AdGuard Home, Tor Expert Bundle och GoodbyeDPI med verifiering av SHA-256 och Authenticode, skapar din panelanvändare utan att exponera lösenord i CLI och gör hela fästningen driftklar i ett enda steg.

> [!IMPORTANT]
> **Två kompatibla utgåvor för Snort IDS:** DNS- och XDR-kärnan publiceras här; **Snort IDS** har dessutom ett eget repository ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) för fristående distributioner. I detta repository integreras Snort med **76 verifierade regler**, DPAPI-krypterade `ntfy`-aviseringar via Tor och direkt korrelation med **Fortress XDR**.

---

## 🏛️ 6-lagersarkitektur (v3.0.0)

> 📖 Formell design, fail-closed-invarianter och kompletta dataflöden i [docs/ARCHITECTURE.sv.md](docs/ARCHITECTURE.sv.md) samt i den [Officiella Wikin](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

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

---

## ✨ Tekniska pelare i v3.0.0

| Lager | Komponenter | Verifierade garantier |
| :--- | :--- | :--- |
| **🧅 Härdat DNS-plan** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profiler (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotation med `IsolateSOCKSAuth`, `CookieAuthentication 1`, WFP-blockering av DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` samt kända DoH-IP på `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 lokala signaler (DGA, nätfiske/homoglyfer, TXT/NXDOMAIN-tunneling, Fast-Flux, beaconing), saltad HMAC-cache, respekterad tillåtelselista vid triage, strikt maskering utanför `AI_MODE=full` samt atomär karantän med återställning (rollback). |
| **🧬 Fortress XDR Local v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | Loopback-API `127.0.0.1:18443` med 256-bitars Bearer, **4 ONNX-motorer**, **400 Sigma-regler**, **YARA lazy** (TTL 120 s), inbyggd **Sysmon-läsare `wevtapi.dll`** (noll PowerShell-underprocesser), **JA4-strömning** (`tshark`), **DNS Bypass**-detektor (Sysmon 3 mot 22 + `Dnscache`), HVCI-kompatibel **Memscan RWX**, anti-FP **Temporalgraf** samt **8B LLM vid behov** med konsensus via **Djävulens advokat**, automatisk städning av kvarlämnade processer och **0 MiB VRAM i viloläge**. |
| **🔎 Perimetral Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 lokala ASCII-regler** validerade med `snort -T` (DoH-bypass TCP/UDP/SNI, DNS-tunneling, `.onion`-läckor, C2 Cobalt Strike/Sliver/IRC, lateral rörelse WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), brusdämpande `threshold.conf`, omfångsbaserad ACL och fail-closed DPAPI-krypterade `ntfy`-larm via Tor. |
| **🐕 Självläkning och Härdning** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Stegvis Watchdog v3.1, fail-closed failsafe som standard, analysator var 60:e s, säker port 53-hantering (`IcsDnsEnabled=0`), automatisk rensning av kvarvarande ACE:er (`S-1-5-21-...`), avstängning av LLMNR/NetBIOS/WPAD/SMBv1, SHA-256 + Authenticode-manifest samt profiler per Windows-utgåva. |
| **🔬 Kvalitet, CI och Leveranskedja** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 automatiserade tester**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` på full historik + Docs/12 språk/Mermaid/länkar), **CodeQL v4 (JavaScript + Python)** samt utgåvor med **SLSA Build Provenance**. |

---

## 🚀 Snabbdistribution (Windows 11 / 10)

### Alternativ A — Automatisk installation med 1 dubbelklick (rekommenderas)

1. Ladda ner det verifierade paketet från [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (eller kör `git clone`).
2. Packa upp och dubbelklicka på [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. Guiden laddar ner komponenter med kontroll av **SHA-256 + Authenticode**, konfigurerar AdGuard Home via API utan att exponera lösenord i CLI (`PANEL-CREDENCIALES.txt` skapas med strikt ACL), driftsätter fästningen och frågar om du vill integrera Snort IDS.

### Alternativ B — Avancerad distribution via PowerShell (Administratör)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS-fästning (profiler: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Valfritt) Egen rekursiv resolver Unbound (profil privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Valfritt) Passiv Snort IDS (76 regler + DPAPI ntfy via Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Valfritt) Fortress XDR Local (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> För Linux (härdad `read_only`-Docker + läckageskyddande IPv4/IPv6-`nftables`): se [docs/LINUX.sv.md](docs/LINUX.sv.md).

---

## 🧬 Fortress XDR Local (v4.5.2)

Katalogen [`fortress-xdr/`](fortress-xdr/README.txt) innehåller den fullständiga källkoden till den lokala XDR-motorn helt utan molnberoenden (binära modeller `.onnx`/`.gguf` och SQLite-databaser tränas eller hämtas lokalt till `C:\FortressXDR\` via skripten i `fortress-xdr/training/` och `xdr_intel_updater.py`, och laddas aldrig upp i repositoryt):

- **Verifierad latens och resursförbrukning i produktion:** bakgrundstjänst ~15–85 MB RAM i viloläge, ONNX-inferens < 10 ms på CPU, **0 MiB VRAM i viloläge** (LLM-modellen `Foundation-Sec-8B` laddas endast vid behov när en händelse överskrider `LLM_MIN_CPU_SCORE` eller utlöser en Kill Chain, och avlastas automatiskt efter 60 s inaktivitet med rensning av kvarlämnade processer).
- **Verifierat Red Team-resultat (riktig LLM):** `0/520` falska positiver, `98,64 %` DGA-detektion (`100 %` ordlistebaserad), `100 %` DNS-tunneling, `100 %` nätfiske, `100 %` DNS Bypass, `20/20` Kill Chains och `20/20` konsensus med Djävulens advokat.
- **Säkert standardläge (`DRY_RUN=1`):** granskar, korrelerar och skapar larm samt incidenter utan att blockera kritiska processer eller bryta DNS-anslutningen.
- **Fail-closed-integritet:** `xdr_integrity.py` verifierar SHA-256-hashvärdet för varje `.onnx`- och `.gguf`-modell mot manifestet innan den laddas.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Lokala Regler)

Passiv integration via **Npcap** som samexisterar med `WinDivert` (GoodbyeDPI) utan att röra port `53`. I `v3.0.0` växer regeluppsättningen i [`config/local.rules`](config/local.rules) från **56 till 76 regler validerade** med `snort -T`:

- **DNS/DoT/DoQ/DoH-läckageskydd (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** upptäcker UDP/TCP `:53`-läckor, DoT `:853/TCP`, DoQ `:853/UDP`, **direkt DoH TCP/UDP `443`** mot Cloudflare/Google/Quad9/OpenDNS, publik DoH-SNI, överstora UDP DNS-frågor (`dsize:>200`, tunneling) och `.onion`-läckor utanför Tor.
- **C2, Bakdörrar och Lateral Rörelse (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** Nmap-skanningar (SYN/FIN/XMAS/NULL/Payload), brute force mot SSH/RDP/SMB, klassiska och moderna C2-portar (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) samt Kerberos/LDAP (`88/389/636`).
- **LOLBins, Farliga Nedladdningar och LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, WPAD-attacker (`/wpad.dat`), User-Agents `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, HTTP-nedladdningar av `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` och NTP-skurar (`:123`).

Fullständiga detaljer, interaktiv hanterare (`GESTOR_SNORT.cmd`), validering (`COMPROBAR_SNORT.cmd`) och återställning (`revert_snort.ps1`) finns i [SNORT_WINDOWS_INTEGRATION.sv.md](SNORT_WINDOWS_INTEGRATION.sv.md).

---

## 🪟 Kompatibilitet per Windows-utgåva och Nätverk

| Utgåva | Tillämpad profil | Automatisk täckning |
| :--- | :--- | :--- |
| **Home** | Bas | Kärnan med DNS/Tor/Unbound/brandvägg/failsafe/watchdog/analysator |
| **Pro** | Avancerad | Allt från Home + loggning för brandvägg/DNS-klient, Defender-granskning (ASR/NP/CFA), App Control, BitLocker samt Hyper-V/Sandbox |
| **Education** | Utbildning | Allt från Pro + AppLocker, Credential Guard och Application Guard (skrivskyddad granskning) |
| **Enterprise** | Företag | Allt från Education + konsoliderad rapport `edition-hardening.report.json` |

Fungerar över **Ethernet, Wi-Fi och virtuella nätverkskort**: alla icke-loopback-adaptrar med IP får IPv4 `127.0.0.1` (samt `::1` när IPv6-stacken är aktiv). Se [docs/EDICIONES-WINDOWS.sv.md](docs/EDICIONES-WINDOWS.sv.md) och [docs/DNS-ALL-INTERFACES-2026-11-28.sv.md](docs/DNS-ALL-INTERFACES-2026-11-28.sv.md).

---

## 🧪 Verifiering, Diagnostik och Testsvit

```powershell
# Fullständig live-diagnostik (29 kontroller, automatisk UAC-upphöjning)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Diagnostik för Snort IDS och menyhanterare med 12 alternativ
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Realtidsanalysator (en manuell körning)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Repositoryts automatiserade testsviter (174 tester)
npm test                   # 140 tester för kärna, DoH-brygga, watchdog och regressioner
npm run test:ai            # 11 DNS-AI-tester (features, baseline, feedback, guard)
npm run test:admin         # 3 upphöjda ACL- och hälsotester på Windows
npm run test:xdr           # 20 pytest-tester för Fortress XDR v4.5.2
npm run lint:ps            # 71 .ps1-skript med giltig syntax och UTF-8 BOM
npm run validate:config    # YAML-invarianter + integritet + läckageskydd
```

Oberoende negativa tester (*Zero-Trust* mot `8.8.8.8`/`853`, `dnssec-failed.org`, verklig Tor-utgång, `alert.ids` och SHA-256-integritet) beskrivs i [docs/VERIFICACION-CERO-CONFIANZA.sv.md](docs/VERIFICACION-CERO-CONFIANZA.sv.md).

---

## 🔒 Integritetslägen för Sentinel: `AI_MODE`

| Läge | Vad som lämnar datorn | Huvudmotor | Rekommenderad användning |
| :--- | :--- | :--- | :--- |
| `off` | **Ingenting** | Lokala heuristiker + 18 signaler | Absolut integritet utan XDR |
| `local` | **Ingenting** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Maximalt skydd + noll moln** |
| `aggregate` *(standard)* | Endast saltad HMAC-hash + statistiska mått | Heuristiker + lokal XDR om aktiv | Balanserad daglig användning |
| `full` | Fullständigt domännamn (via Tor om `AI_USE_TOR=1`) | Djupanalys vid felsökning | Endast kontrollerade tester |

---

## 🗺️ Övergripande Roadmap och Djupforskning (`v3.1 → v5.0`)

Den djupgående utvecklingsforskningen för projektet är strukturerad i **5 Milestones** och **28 tekniska RFC-ärenden (`#6`–`#33`)** på GitHub över 6 spår:

- **AI och Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GraphSAGE ONNX GNN på temporalgrafen, 4 signerade QLoRA GGUF-adaptrar, adversariell träning + Conformal Prediction, Active Learning + lokal vektor-RAG, avancerad injektionsdetektion (Sleep Mask / NTDLL) och stegvis reversibel auto-respons.
- **DNS-server och Kryptografi (`area:dns-privacy`, `#12`–`#19`):** Multi-DoH HMAC-sharding med disjunkta Tor-kretsar, **ODoH (RFC 9230)** över Tor, **SPKI-pinning + Postkvant-TLS `X25519MLKEM768` (RFC 10024)**, anti-rebinding i DoH-bryggan, SMHNR-stängning + övervakning av Event Log 4946–4948, Kaptiv portal med hård autostängning, ECH end-to-end samt 2:a generationens Decoy DNS.
- **Snort IDS och Nästa Generations NIDS (`area:snort-ids`, `#20`–`#24`):** Offline PCAP-testsvit för de 76+ reglerna, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) med inbyggd JA4 + EVE JSON → XDR**, dubbelriktad korrelation Snort ↔ XDR ↔ AdGuard samt uppdaterare för community-flöden via Tor med fail-closed `snort -T`.
- **Kärna, Anti-forensik och Kompartmentalisering (`area:kernel-hardening`, `#25`–`#28`):** WFP `default-deny` killswitch, **Arti (Rust) + Vanguards + CGO**-motor, anonym tidssynk NTS/`sdwdate` + passiv NCSI + utan `hiberfil.sys`, samt Whonix-liknande Hyper-V-gateway + amnestisk RAM-only-profil.
- **Leveranskedja och Observerbarhet (`area:supply-chain` / `area:observability`, `#29`–`#33`):** `NT SERVICE`-konton, PowerShell `AllSigned` + HMAC-DPAPI-manifest, CycloneDX SBOM + reproducerbara byggen + OpenSSF Scorecard ≥ 9.0, kontinuerlig fuzzing av DNS/SOCKS5/XDR, lokal webbpanel på `127.0.0.1` + Prometheus samt Linux-paritet med `systemd` + eBPF + OpenWrt VLAN.

Se fullständiga detaljer i [docs/ROADMAP-5.0.0.sv.md](docs/ROADMAP-5.0.0.sv.md), bland [RFC-ärendena](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) och på wikisidan [Roadmap, Forskning och Projekt](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). För att synkronisera GitHub Projects v2-tavlan med de 28 ärendena efter `gh auth refresh -s project,read:project`, använd `tools/sync-github-project.ps1`.

---

## ⚠️ Kända Risker och Driftsbegränsningar

1. **GoodbyeDPI (`WinDivert`) och anti-cheat/EDR:** vissa kärnbaserade anti-cheat-system (*Vanguard*, *EAC*, *BattlEye*) kan hamna i konflikt med `WinDivert64.sys`; du kan stoppa `GoodbyeDPI` utan att förlora DNS över Tor eller Fortress XDR.
2. **Kall latens i Tor:** en första cache-miss över 3 hopp tar `200–800 ms`; den optimistiska RAM-cachen på 32 MB hanterar upprepade förfrågningar på **0 ms**.
3. **Högrisk-TLD:er:** `.zip`, `.mov`, `.country` m.fl. blockeras som standard; lägg till riktade undantag (`@@||exempel.zip^`) vid behov.
4. **Universitetsnätverk, kaptiva portaler och VPN:** se [docs/TROUBLESHOOTING.sv.md](docs/TROUBLESHOOTING.sv.md) samt översikten av faktiska gränser i [docs/LIMITS.sv.md](docs/LIMITS.sv.md).

---

## 📁 Repositorystruktur

```text
adguardhome-tor-dns-fortress/
├── config/                     # Mallar för AdGuard, Tor, Unbound, Snort (76 regler), PSL och .env.example
├── scripts/                    # Installerare, DoH/Tor-brygga, AI DNS Sentinel (5 moduler), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Lokal XDR-motor v4.5.2 (14 Python-moduler, Sysmon XML, ONNX/QLoRA-träning, Red Team, 20 tester)
├── launchers/                  # Tysta .vbs-startare utan osäker PATH-sökning
├── extras/snort/               # Wrappers, synkroniserade regler och event_filter (threshold.append)
├── tests/                      # 140 guard-tester + 11 AI + 3 admin + PowerShell-fixtures
├── tools/                      # CI-validatorer (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Härdade Linux-containrar (read_only, cap_drop ALL, endast loopback)
├── docs/                       # Arkitektur, STRIDE Threat Model, Roadmap v5.0, Begränsningar, Guider (12 språk)
├── .github/                    # 7-jobbs CI, CodeQL v4 (JS + Python), SLSA Release, Issue/PR/RFC-mallar
├── INSTALAR-TODO.cmd           # 1-klicksdistribution verifierad med SHA-256 och Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Officiell Wiki och Dokumentation (12 Språk)

Hela den encyklopediska dokumentationen uppdaterad till **v3.0.0** finns i den **[Officiella GitHub-wikin](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Dokument i Repositoryt | Sida i Wikin | Innehåll |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.sv.md](docs/INSTALACION-FACIL.sv.md) | [1-klicks installationsguide](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Steg-för-steg-distribution för nybörjare och avancerade användare |
| [docs/ARCHITECTURE.sv.md](docs/ARCHITECTURE.sv.md) | [Arkitektur och Dataflöde](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6-lagerstopologi, DNS-profiler, XDR och manipulationsskydd |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local och AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, 8B LLM, inbyggd Sysmon, JA4-strömning, DNS Bypass och Memscan |
| [SNORT_WINDOWS_INTEGRATION.sv.md](SNORT_WINDOWS_INTEGRATION.sv.md) | [Inbyggd Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 regler, Npcap + WinDivert, DPAPI/Tor `ntfy` och hanterare |
| [docs/THREAT-MODEL.sv.md](docs/THREAT-MODEL.sv.md) | [Zero-Trust-verifiering](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | STRIDE/LINDDUN-matris, skyddade tillgångar och destruktiva tester |
| [docs/ROADMAP-5.0.0.sv.md](docs/ROADMAP-5.0.0.sv.md) | [Roadmap, Forskning och Projekt](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC-ärenden (`#6`–`#33`) och 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.sv.md](docs/TROUBLESHOOTING.sv.md) | [Runbook och Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Återställning, campus/VPN och forensisk felsökning |
| [docs/LIMITS.sv.md](docs/LIMITS.sv.md) | [Benchmarks och Prestanda](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Vad som skyddas, vad som ligger utanför omfattningen och verkliga mätvärden |
| [docs/ANALYZER.sv.md](docs/ANALYZER.sv.md) | [AI Sentinel och Lockbetestrafik](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 1-minutsanalysator, DGA-entropi, baseline och decoy |
| [docs/WINDOWS_PORT_53_FIX.sv.md](docs/WINDOWS_PORT_53_FIX.sv.md) | [Lösning för Port 53 i Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Reversibel neutralisering av `SharedAccess` / ICS |

---

## 🆘 Om Något Går Fel

1. **Inget internet efter en ändring:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Granska status och automatiska reparationer:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Kontrollera lokal XDR-hälsa:** anropa `GET http://127.0.0.1:18443/v1/health` med Bearer-token från `C:\FortressXDR\config\api.token`.
4. **Fullständig återställning:** `scripts\uninstall_fortress.ps1` (behåller data om inte `-RemoveData` anges) samt `revert_snort.ps1` för Snort.

---

## 💚 Stöd Projektet och Licens

100 % öppen källkod under [MIT-licensen](LICENSE). Om du har nytta av projektet kan du stödja det direkt på **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Skapare:** [@jpscalero](https://github.com/jpscalero)
- **Policyer:** [CHANGELOG.sv.md](CHANGELOG.sv.md) · [AUDITORIA.sv.md](AUDITORIA.sv.md) · [SECURITY.sv.md](SECURITY.sv.md) · [CONTRIBUTING.sv.md](CONTRIBUTING.sv.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
