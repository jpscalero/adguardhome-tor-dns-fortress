# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktualna wersja: 3.0.0** — Zunifikowana platforma **Prywatności DNS, Obejścia Cenzury, w 100% Lokalnego AI/XDR oraz Brzegowego NIDS** dla systemu Windows 11/10 (z profilem Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + Rekurencyjny Unbound + GoodbyeDPI + **AI DNS Sentinel (18 sygnałów + baseline + feedback)** + **Fortress XDR Local v4.5.2 (4 modele ONNX + LLM 8B na żądanie + natywny Sysmon `wevtapi.dll` + strumieniowy JA4 + DNS Bypass + Memscan HVCI + Graf Kill-Chain)** + **Snort IDS (76 reguł)** + Samonaprawczy Watchdog v3.1. **174 testy automatyczne** (`140` guard + `11` AI + `3` admin + `20` pytest XDR) oraz **29/29 sprawdzeń na żywo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.pl.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.pl.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Regu%C5%82%20Lokalnych-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.pl.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Pierwszy raz tutaj?** Skorzystaj z **[Przewodnika łatwej instalacji](docs/INSTALACION-FACIL.pl.md)** lub kliknij dwukrotnie [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): pobiera AdGuard Home, Tor Expert Bundle oraz GoodbyeDPI z weryfikacją SHA-256 i Authenticode, tworzy użytkownika panelu bez ujawniania haseł w CLI i uruchamia całą fortecę w jednym kroku.

> [!IMPORTANT]
> **Dwa kompatybilne wydania dla Snort IDS:** rdzeń DNS + XDR publikowany jest tutaj; **Snort IDS** posiada dodatkowo własne repozytorium ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) dla samodzielnych wdrożeń. W tym repozytorium Snort jest zintegrowany z **76 zweryfikowanymi regułami**, powiadomieniami `ntfy` szyfrowanymi DPAPI przez Tor oraz bezpośrednią korelacją z **Fortress XDR**.

---

## 🏛️ Architektura 6 Warstw (v3.0.0)

> 📖 Formalny projekt, niezmienniki fail-closed i pełne przepływy danych opisano w [docs/ARCHITECTURE.pl.md](docs/ARCHITECTURE.pl.md) oraz w [Oficjalnej Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Stacja robocza Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Przeglądarki + Aplikacje<br/>(natywne DoH/WebRTC zablokowane)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Szum CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 0ms cache| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Warstwa AI DNS + Fortress XDR v4.5.2 (100% Lokalnie)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 cech · Baseline · Feedback HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · YARA lazy"]
            Sensors["📡 Natywne Sensory na Żywo<br/>Sysmon wevtapi.dll · JA4 tshark streaming<br/>DNS Bypass (ID 3 vs 22) · Memscan RWX HVCI"]
            Graph["🕸️ Graf Czasowy + LLM 8B na Żądanie<br/>Foundation-Sec-8B + Adwokat Diabła (0 MiB VRAM w spoczynku)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Odporność i Brzegowy NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Analizator 1 min + Strażnik 10 min"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 reguł)<br/>DoH Bypass · Tunneling · C2 · Ruch boczny · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Nadzoruje i Naprawia| AGH
        Watchdog -.->|Nadzoruje i Naprawia| Snort
    end

    subgraph Transport ["🧅 Anonimowość i Obejście DPI"]
        Bridge["🔌 Mostek DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Rekurencyjny Unbound (127.0.0.1:5335)<br/>Profil privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Segmentacja TCP · Maskowanie SNI"]
    end

    subgraph External ["🌍 Internet / Sieć Tor"]
        Resolvers["🔒 Quad9 Główny + Cloudflare Zapasowy (DoH)<br/>+ Serwery Root DNSSEC (profil privacy)"]
        Onion["🧅 Usługi Ukryte .onion"]
    end

    AGH -->|Profil tor| Bridge
    AGH -->|Profil privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Powiadomienia DPAPI przez Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ Filary Techniczne v3.0.0

| Warstwa | Komponenty | Zweryfikowane gwarancje |
| :--- | :--- | :--- |
| **🧅 Opancerzona Płaszczyzna DNS** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profile (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotacja `IsolateSOCKSAuth`, `CookieAuthentication 1`, blokada WFP dla DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` oraz adresów IP DoH na porcie `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 sygnałów lokalnych (DGA, phishing/homoglify, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), pamięć podręczna HMAC z solą, respektowanie allowlisty podczas triażu, ścisła redakcja poza `AI_MODE=full` oraz atomowa kwarantanna z rollbackiem. |
| **🧬 Fortress XDR Local v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | API loopback `127.0.0.1:18443` z tokenem Bearer 256-bit, **4 silniki ONNX**, **400 reguł Sigma**, **leniwe YARA** (TTL 120 s), natywny czytnik **Sysmon `wevtapi.dll`** (zero podprocesów PowerShell), **strumieniowy JA4** (`tshark`), detektor **DNS Bypass** (Sysmon 3 vs 22 + pamięć podręczna `Dnscache`), **Memscan RWX** zgodny z HVCI, **Graf Czasowy** anty-FP oraz **LLM 8B na żądanie** z konsensusem **Adwokat Diabła**, automatycznym czyszczeniem procesów osieroconych i **0 MiB VRAM w spoczynku**. |
| **🔎 Brzegowy Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 lokalnych reguł ASCII** zwalidowanych przez `snort -T` (obejście DoH TCP/UDP/SNI, tunneling DNS, wycieki `.onion`, C2 Cobalt Strike/Sliver/IRC, ruch boczny WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` redukujący szum, ACL według zakresów oraz powiadomienia `ntfy` DPAPI przez Tor w trybie fail-closed. |
| **🐕 Samonaprawa i Hardening** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Stopniowany Watchdog v3.1, domyślny failsafe fail-closed, analizator co 60 s, bezpieczny arbitraż portu 53 (`IcsDnsEnabled=0`), automatyczne czyszczenie rezydualnych wpisów ACE (`S-1-5-21-...`), wyłączenie LLMNR/NetBIOS/WPAD/SMBv1, manifest SHA-256 + Authenticode oraz profile według edycji Windows. |
| **🔬 Jakość, CI i Supply Chain** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 testy automatyczne**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` na pełnej historii + Docs/12 języków/Mermaid/linki), **CodeQL v4 (JavaScript + Python)** oraz wydania z **SLSA Build Provenance**. |

---

## 🚀 Szybkie Wdrożenie (Windows 11 / 10)

### Opcja A — Automatyczna instalacja jednym podwójnym kliknięciem (zalecana)

1. Pobierz zweryfikowany pakiet ze strony [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (lub wykonaj `git clone`).
2. Rozpakuj archiwum i kliknij dwukrotnie [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. Kreator pobiera komponenty z weryfikacją **SHA-256 + Authenticode**, konfiguruje AdGuard Home przez API bez ujawniania haseł w CLI (`PANEL-CREDENCIALES.txt` powstaje od razu z restrykcyjną ACL), wdraża fortecę i pyta, czy chcesz zintegrować Snort IDS.

### Opcja B — Zaawansowane wdrożenie przez PowerShell (Administrator)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Forteca DNS (profile: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opcjonalnie) Własny rekurencyjny resolver Unbound (profil privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opcjonalnie) Pasywny Snort IDS (76 reguł + ntfy DPAPI przez Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opcjonalnie) Fortress XDR Local (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Dla systemu Linux (utwardzony Docker `read_only` + `nftables` przeciw wyciekom IPv4/IPv6): zobacz [docs/LINUX.pl.md](docs/LINUX.pl.md).

---

## 🧬 Fortress XDR Local (v4.5.2)

Katalog [`fortress-xdr/`](fortress-xdr/README.txt) zawiera kompletny kod źródłowy lokalnego silnika XDR bez żadnych zależności od chmury (binarne modele `.onnx`/`.gguf` oraz bazy SQLite są trenowane lub pobierane lokalnie do `C:\FortressXDR\` przez skrypty w `fortress-xdr/training/` i `xdr_intel_updater.py` — nigdy nie trafiają do repozytorium):

- **Zweryfikowane opóźnienia i zasoby w produkcji:** daemon zużywa ~15–85 MB RAM w spoczynku, inferencja ONNX < 10 ms na CPU, **0 MiB VRAM w spoczynku** (model LLM `Foundation-Sec-8B` ładuje się wyłącznie na żądanie, gdy zdarzenie przekroczy `LLM_MIN_CPU_SCORE` lub uruchomi Kill Chain, a po 60 s bezczynności automatycznie zwalnia pamięć wraz z czyszczeniem osieroconych procesów).
- **Zweryfikowany Red Team (rzeczywisty LLM):** `0/520` fałszywych alarmów, `98,64%` wykrywalności DGA (`100%` słownikowego), `100%` DNS tunneling, `100%` phishing, `100%` DNS Bypass, `20/20` łańcuchów Kill Chain oraz `20/20` konsensusu z Adwokatem Diabła.
- **Domyślny tryb bezpieczny (`DRY_RUN=1`):** audytuje, koreluje i generuje alerty oraz incydenty bez blokowania procesów krytycznych i bez zrywania łączności DNS.
- **Integralność fail-closed:** `xdr_integrity.py` weryfikuje sumę SHA-256 każdego modelu `.onnx` i `.gguf` względem manifestu przed jego załadowaniem.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 Reguł Lokalnych)

Pasywna integracja przez **Npcap**, współistniejąca z `WinDivert` (GoodbyeDPI) bez ingerencji w port `53`. W wersji `v3.0.0` zestaw w [`config/local.rules`](config/local.rules) rośnie z **56 do 76 reguł zweryfikowanych** za pomocą `snort -T`:

- **Ochrona przed wyciekami DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** wykrywa wycieki UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **bezpośredni DoH TCP/UDP `443`** do Cloudflare/Google/Quad9/OpenDNS, publiczne SNI DoH, ponadwymiarowe zapytania DNS UDP (`dsize:>200`, tunneling) oraz wycieki `.onion` poza siecią Tor.
- **C2, Backdoory i Ruch Boczny (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** skanowania Nmap (SYN/FIN/XMAS/NULL/Payload), ataki brute-force SSH/RDP/SMB, klasyczne i współczesne porty C2 (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) oraz Kerberos/LDAP (`88/389/636`).
- **LOLBins, Niebezpieczne Pobierania i LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, ataki WPAD (`/wpad.dat`), nagłówki User-Agent `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, pobieranie przez HTTP plików `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` oraz serie zapytań NTP (`:123`).

Pełne szczegóły, interaktywny menedżer (`GESTOR_SNORT.cmd`), walidacja (`COMPROBAR_SNORT.cmd`) i cofnięcie zmian (`revert_snort.ps1`) opisano w [SNORT_WINDOWS_INTEGRATION.pl.md](SNORT_WINDOWS_INTEGRATION.pl.md).

---

## 🪟 Zgodność z Edycjami Systemu Windows i Siecią

| Edycja | Zastosowany profil | Automatyczne pokrycie |
| :--- | :--- | :--- |
| **Home** | Podstawowy | Rdzeń DNS/Tor/Unbound/firewall/failsafe/watchdog/analizator |
| **Pro** | Zaawansowany | Wszystko z Home + logowanie zapory/klienta DNS, audyt Defender (ASR/NP/CFA), App Control, BitLocker oraz Hyper-V/Sandbox |
| **Education** | Edukacyjny | Wszystko z Pro + AppLocker, Credential Guard i Application Guard (tylko odczyt) |
| **Enterprise** | Korporacyjny | Wszystko z Education + zbiorczy raport `edition-hardening.report.json` |

Działa przez **Ethernet, Wi-Fi oraz karty wirtualne**: wszystkie aktywne karty niebędące loopback z adresem IP ustawiają IPv4 `127.0.0.1` (oraz `::1`, gdy stos IPv6 jest aktywny). Zobacz [docs/EDICIONES-WINDOWS.pl.md](docs/EDICIONES-WINDOWS.pl.md) oraz [docs/DNS-ALL-INTERFACES-2026-11-28.pl.md](docs/DNS-ALL-INTERFACES-2026-11-28.pl.md).

---

## 🧪 Weryfikacja, Diagnostyka i Zestaw Testów

```powershell
# Kompleksowa diagnostyka na żywo (29 sprawdzeń, samopodniesienie UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Diagnostyka Snort IDS oraz menedżer z 12 opcjami
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Analizator czasu rzeczywistego (pojedynczy przebieg ręczny)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Zautomatyzowane zestawy testów repozytorium (174 testy)
npm test                   # 140 testów rdzenia, mostka DoH, watchdoga i regresji
npm run test:ai            # 11 testów AI DNS (cechy, baseline, feedback, guard)
npm run test:admin         # 3 testy z uprawnieniami administratora (ACL i stan w Windows)
npm run test:xdr           # 20 testów pytest dla Fortress XDR v4.5.2
npm run lint:ps            # 71 skryptów .ps1 z poprawną składnią i BOM UTF-8
npm run validate:config    # Niezmienniki YAML + prywatność + ochrona przed wyciekami
```

Niezależne testy negatywne (*Zero-Trust* wobec `8.8.8.8`/`853`, `dnssec-failed.org`, rzeczywistego wyjścia Tor, `alert.ids` i integralności SHA-256) opisano w [docs/VERIFICACION-CERO-CONFIANZA.pl.md](docs/VERIFICACION-CERO-CONFIANZA.pl.md).

---

## 🔒 Prywatność Strażnika: `AI_MODE`

| Tryb | Co opuszcza komputer | Główny silnik | Zalecane zastosowanie |
| :--- | :--- | :--- | :--- |
| `off` | **Nic** | Lokalne heurystyki + 18 cech | Absolutna prywatność bez XDR |
| `local` | **Nic** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Maksymalna ochrona + zero chmury** |
| `aggregate` *(domyślny)* | Wyłącznie skrót HMAC z solą + metryki statystyczne | Heurystyki + lokalny XDR, jeśli aktywny | Zrównoważone codzienne użycie |
| `full` | Pełna domena (przez Tor, jeśli `AI_USE_TOR=1`) | Głęboka analiza w trybie debugowania | Wyłącznie kontrolowane testy |

---

## 🗺️ Główny Plan Rozwoju i Badania Zaawansowane (`v3.1 → v5.0`)

Pogłębione badania nad rozwojem projektu podzielono na **5 Kamieni Milowych (Milestones)** oraz **28 technicznych zgłoszeń RFC (`#6`–`#33`)** na GitHubie obejmujących 6 obszarów:

- **AI i Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GNN GraphSAGE ONNX na grafie czasowym, 4 podpisane adaptery QLoRA GGUF, trening adwersarialny + Conformal Prediction, Active Learning + lokalny wektorowy RAG, zaawansowane wykrywanie wstrzykiwania (Sleep Mask / NTDLL) oraz stopniowa odwracalna autoreakcja.
- **Serwer DNS i Kryptografia (`area:dns-privacy`, `#12`–`#19`):** Sharding multi-DoH HMAC z rozłącznymi obwodami Tor, **ODoH (RFC 9230)** przez Tor, przypinanie **SPKI + postkwantowy TLS `X25519MLKEM768` (RFC 10024)**, anti-rebinding w mostku DoH, zamknięcie SMHNR + monitoring Event Log 4946–4948, tryb Captive Portal z twardym samozamknięciem, ECH end-to-end oraz ruch wabikowy DNS 2. generacji.
- **Snort IDS i NIDS nowej generacji (`area:snort-ids`, `#20`–`#24`):** Zestaw PCAP offline dla 76+ reguł, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/Gateway) z natywnym JA4 + EVE JSON → XDR**, dwukierunkowa korelacja Snort ↔ XDR ↔ AdGuard oraz aktualizator zestawów społecznościowych przez Tor z walidacją `snort -T` fail-closed.
- **Jądro, Antyforensyka i Kompartmentalizacja (`area:kernel-hardening`, `#25`–`#28`):** Killswitch WFP `default-deny`, silnik **Arti (Rust) + Vanguards + CGO**, anonimowy czas NTS/`sdwdate` + pasywne NCSI + brak `hiberfil.sys` oraz brama Hyper-V w stylu Whonix + profil amnezyjny RAM-only.
- **Supply Chain i Obserwowalność (`area:supply-chain` / `area:observability`, `#29`–`#33`):** Konta `NT SERVICE`, PowerShell `AllSigned` + manifest HMAC-DPAPI, SBOM CycloneDX + powtarzalne kompilacje + OpenSSF Scorecard ≥ 9.0, ciągły fuzzing DNS/SOCKS5/XDR, lokalny Web Dashboard na `127.0.0.1` + Prometheus oraz pełna zgodność Linux `systemd` + eBPF + OpenWrt VLAN.

Pełny opis znajduje się w [docs/ROADMAP-5.0.0.pl.md](docs/ROADMAP-5.0.0.pl.md), w [Zgłoszeniach RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) oraz na stronie Wiki [Plan rozwoju, badania i projekty](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Aby zsynchronizować tablicę GitHub Projects v2 z 28 zgłoszeniami po autoryzacji `gh auth refresh -s project,read:project`, użyj `tools/sync-github-project.ps1`.

---

## ⚠️ Znane Zagrożenia i Ograniczenia Operacyjne

1. **GoodbyeDPI (`WinDivert`) a systemy anticheat/EDR:** niektóre systemy anticheat w trybie jądra (*Vanguard*, *EAC*, *BattlEye*) mogą kolidować z `WinDivert64.sys`; usługę `GoodbyeDPI` można zatrzymać bez utraty DNS przez Tor ani Fortress XDR.
2. **Zimne opóźnienie w sieci Tor:** pierwsze chybienie pamięci podręcznej przez 3 węzły trwa `200–800 ms`; optymistyczna pamięć podręczna 32 MB w RAM obsługuje powtórzenia w **0 ms**.
3. **Domena najwyższego poziomu (TLD) wysokiego ryzyka:** `.zip`, `.mov`, `.country` itd. są domyślnie blokowane; dodaj punktowe wyjątki (`@@||przyklad.zip^`), jeśli któregoś potrzebujesz.
4. **Sieci uczelniane, portale przechwytujące i VPN:** sprawdź [docs/TROUBLESHOOTING.pl.md](docs/TROUBLESHOOTING.pl.md) oraz mapę rzeczywistych granic ochrony w [docs/LIMITS.pl.md](docs/LIMITS.pl.md).

---

## 📁 Struktura Repozytorium

```text
adguardhome-tor-dns-fortress/
├── config/                     # Szablony AdGuard, Tor, Unbound, Snort (76 reguł), PSL i .env.example
├── scripts/                    # Instalator, mostek DoH/Tor, AI DNS Sentinel (5 modułów), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Lokalny silnik XDR v4.5.2 (14 modułów Pythona, Sysmon XML, trening ONNX/QLoRA, Red Team, 20 testów)
├── launchers/                  # Ciche uruchamiacze .vbs bez niebezpiecznego wyszukiwania w PATH
├── extras/snort/               # Wrappery, zsynchronizowane reguły oraz filtry event_filter (threshold.append)
├── tests/                      # 140 testów guard + 11 AI + 3 admin + fixtures PowerShell
├── tools/                      # Walidatory CI (i18n, linki, wersje, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Utwardzone kontenery Linux (read_only, cap_drop ALL, wyłącznie loopback)
├── docs/                       # Architektura, Threat Model STRIDE, Roadmap v5.0, Ograniczenia, Poradniki (12 języków)
├── .github/                    # CI 7 zadań, CodeQL v4 (JS + Python), Release SLSA, szablony Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Wdrożenie 1-Click z weryfikacją SHA-256 i Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Oficjalna Wiki i Dokumentacja (12 Języków)

Cała encyklopedyczna dokumentacja zaktualizowana do **v3.0.0** dostępna jest w **[Oficjalnej Wiki na GitHubie](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Dokument w repozytorium | Strona na Wiki | Zawartość |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.pl.md](docs/INSTALACION-FACIL.pl.md) | [Przewodnik instalacji 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Wdrożenie krok po kroku dla początkujących i zaawansowanych |
| [docs/ARCHITECTURE.pl.md](docs/ARCHITECTURE.pl.md) | [Architektura i przepływ danych](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologia 6 warstw, profile DNS, XDR i ochrona przed manipulacją |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local i AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, natywny Sysmon, strumieniowy JA4, DNS Bypass i Memscan |
| [SNORT_WINDOWS_INTEGRATION.pl.md](SNORT_WINDOWS_INTEGRATION.pl.md) | [Natywny Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 reguł, Npcap + WinDivert, `ntfy` DPAPI/Tor i menedżer |
| [docs/THREAT-MODEL.pl.md](docs/THREAT-MODEL.pl.md) | [Weryfikacja Zero-Trust](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Macierz STRIDE/LINDDUN, zasoby i testy niszczące |
| [docs/ROADMAP-5.0.0.pl.md](docs/ROADMAP-5.0.0.pl.md) | [Plan rozwoju, badania i projekty](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 zgłoszeń RFC (`#6`–`#33`) i 5 Kamieni Milowych (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.pl.md](docs/TROUBLESHOOTING.pl.md) | [Runbook i odzyskiwanie po awarii](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Odzyskiwanie, sieci uczelniane/VPN i diagnostyka kryminalistyczna |
| [docs/LIMITS.pl.md](docs/LIMITS.pl.md) | [Benchmarki i wydajność](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Co chroni, co pozostaje poza zakresem oraz rzeczywiste metryki |
| [docs/ANALYZER.pl.md](docs/ANALYZER.pl.md) | [Strażnik AI i ruch wabikowy](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | Analizator 1 min, entropia DGA, baseline i decoy |
| [docs/WINDOWS_PORT_53_FIX.pl.md](docs/WINDOWS_PORT_53_FIX.pl.md) | [Rozwiązanie problemu portu 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Odwracalna neutralizacja `SharedAccess` / ICS |

---

## 🆘 Jeśli Coś Zawiedzie

1. **Brak Internetu po zmianie:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Sprawdzenie stanu i automatycznych napraw:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Sprawdzenie zdrowia lokalnego XDR:** odpytaj `GET http://127.0.0.1:18443/v1/health` z tokenem Bearer z `C:\FortressXDR\config\api.token`.
4. **Pełne cofnięcie wdrożenia:** `scripts\uninstall_fortress.ps1` (zachowuje dane, chyba że użyjesz `-RemoveData`) oraz `revert_snort.ps1` dla Snorta.

---

## 💚 Wsparcie Projektu i Licencja

Projekt w 100% open source na [Licencji MIT](LICENSE). Jeśli jest dla Ciebie pomocny, możesz wesprzeć go bezpośrednio pod adresem **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Polityki:** [CHANGELOG.pl.md](CHANGELOG.pl.md) · [AUDITORIA.pl.md](AUDITORIA.pl.md) · [SECURITY.pl.md](SECURITY.pl.md) · [CONTRIBUTING.pl.md](CONTRIBUTING.pl.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
