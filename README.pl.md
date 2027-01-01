# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktualna wersja: 3.0.0** — Uporządkowana **od najprostszych kroków (3 kliknięcia, bez znajomości informatyki) do najgłębszych warstw** (Architektura 6 warstw, Snort IDS 76 reguł, Fortress XDR Local v4.5.2 z 4 ONNX + LLM 8B oraz Roadmapa 5 Projektów / 28 zgłoszeń RFC). **174 testy automatyczne** oraz **29/29 sprawdzeń na żywo**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.pl.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.pl.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![IDS: Snort 76 Rules](https://img.shields.io/badge/Snort%20IDS-76%20Regu%C5%82%20Lokalnych-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.pl.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Poziom 1 — Podstawowy: Start w 3 Kliknięciach (Bez Wiedzy Informatycznej)

### Co robi ten projekt w prostych słowach?
1. **Usuwa reklamy, trackery i złośliwe strony** na całym komputerze (w przeglądarkach i programach).
2. **Ukrywa przed Twoim operatorem Internetu, jakie strony odwiedzasz**, wysyłając zaszyfrowane zapytania DNS przez sieć Tor bez spowalniania filmów, gier ani pobierania.
3. **Sam się nadzoruje i naprawia**, a w każdej chwili możesz go sprawdzić lub całkowicie odinstalować jednym podwójnym kliknięciem.

### Super prosta instalacja (3 kroki myszą, zero poleceń)

1. **Pobierz pakiet:** wejdź na stronę **[Releases (Najnowsza wersja v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** i kliknij `fortress-v3.0.0.zip` (albo użyj zielonego przycisku **`Code` → `Download ZIP`** powyżej).
2. **Rozpakuj folder:** kliknij prawym przyciskiem myszy na plik ZIP → **`Wyodrębnij wszystkie...`** → kliknij **`Wyodrębnij`**.
3. **Kliknij dwukrotnie [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** gdy system Windows zapyta, czy zezwolić na zmiany, kliknij **`Tak`** i poczekaj kilka minut.

> [!TIP]
> **Nigdy wcześniej nie używałeś GitHuba ani PowerShella?** Przeczytaj **[Przewodnik Łatwej Instalacji krok po kroku](docs/INSTALACION-FACIL.pl.md)** albo otwórz [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). Instalator pobiera wszystkie komponenty z oficjalnych stron, weryfikując podpis cyfrowy oraz SHA-256, tworzy Twój panel pod adresem `http://127.0.0.1:3000` i bezpiecznie zapisuje hasło w `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort i Fortress XDR są opcjonalne** (jeśli wybierzesz „Nie”, cała reszta działa tak samo).

### Twoje 5 przycisków 1-kliknięcia (bez konsoli)

| Plik | Co robi po podwójnym kliknięciu |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Instaluje i konfiguruje wszystko automatycznie od zera |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Sprawdza, czy forteca działa w 100 % (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Cofa wszystkie zmiany i przywraca Windows dokładnie do poprzedniego stanu |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Sprawdza system wykrywania włamań Snort IDS (tylko jeśli go włączyłeś) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Otwiera proste menu z 12 opcjami do zarządzania Snortem |

### Zgodność z Windows i Siecią (automatyczna)

Działa w **Windows 10 oraz Windows 11 (64-bit)** przez **Wi-Fi lub kabel Ethernet**. Instalator automatycznie wykrywa Twoją edycję systemu Windows i stosuje wyłącznie zgodne mechanizmy:

| Edycja | Zastosowany profil | Co włącza automatycznie |
| :--- | :--- | :--- |
| **Home** | Podstawowy | Pełny rdzeń DNS + Tor + Unbound + firewall + failsafe + watchdog + analizator |
| **Pro** | Zaawansowany | Wszystko z Home + logowanie zapory/DNS, audyt Defender (ASR/NP/CFA), App Control, BitLocker oraz Hyper-V/Sandbox |
| **Education** | Edukacyjny | Wszystko z Pro + AppLocker, Credential Guard i Application Guard (tylko odczyt) |
| **Enterprise** | Korporacyjny | Wszystko z Education + zbiorczy raport `edition-hardening.report.json` |

Szczegóły w [docs/EDICIONES-WINDOWS.pl.md](docs/EDICIONES-WINDOWS.pl.md) i [docs/DNS-ALL-INTERFACES-2026-11-28.pl.md](docs/DNS-ALL-INTERFACES-2026-11-28.pl.md).

### 🆘 Co zrobić, jeśli coś zawiedzie lub stracę Internet?
1. **Szybka diagnostyka:** uruchom `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Powrót w 10 sekund:** kliknij dwukrotnie [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (oraz `revert_snort.ps1`, jeśli aktywowałeś Snort).
3. **Sieci uczelniane, hotele lub VPN:** sprawdź [docs/TROUBLESHOOTING.pl.md](docs/TROUBLESHOOTING.pl.md) i [docs/LIMITS.pl.md](docs/LIMITS.pl.md).

---

## 🟡 Poziom 2 — Średniozaawansowany: Profile DNS, Prywatność i Weryfikacja

### Zaawansowane wdrożenie przez PowerShell (Administrator)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. Forteca DNS (profile: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Opcjonalnie) Własny rekurencyjny resolver Unbound (profil privacy, zero stron trzecich)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Opcjonalnie) Pasywny Snort IDS (76 reguł + alerty DPAPI przez Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Opcjonalnie) Fortress XDR Local (4 ONNX + LLM 8B na żądanie + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Dla **Linuxa i utwardzonego Dockera** (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): zobacz [docs/LINUX.pl.md](docs/LINUX.pl.md).

### Prywatność Strażnika: `AI_MODE`

| Tryb | Co opuszcza komputer | Główny silnik | Zalecane zastosowanie |
| :--- | :--- | :--- | :--- |
| `off` | **Nic** | 18 lokalnych sygnałów heurystycznych | Maksymalna prostota bez XDR |
| `local` | **Nic** (`127.0.0.1:18443` / `11434`) | **Fortress XDR Local (4 ONNX + 8B LLM)** | **Maksymalna ochrona + zero chmury** |
| `aggregate` *(domyślny)* | Tylko skrót HMAC z solą + metryki | Heurystyki + lokalny mostek XDR, jeśli aktywny | Zrównoważone codzienne użycie |
| `full` | Pełna domena (przez Tor `AI_USE_TOR=1`) | Głęboka analiza w trybie debugowania | Wyłącznie kontrolowane testy |

### Weryfikacja na żywo i 174 testy automatyczne

```powershell
# Kompleksowa diagnostyka na żywo (29 sprawdzeń, samopodniesienie UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Analizator czasu rzeczywistego (pojedynczy przebieg ręczny; uruchamia się co minutę)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Zautomatyzowane zestawy testów repozytorium (174 testy)
npm test                   # 140 testów rdzenia, mostka DoH, watchdoga i regresji
npm run test:ai            # 11 testów AI DNS (18 cech, baseline, feedback, guard)
npm run test:admin         # 3 testy z uprawnieniami administratora (ACL i stan w Windows)
npm run test:xdr           # 20 testów pytest dla Fortress XDR v4.5.2
npm run lint:ps            # 71 skryptów .ps1 z poprawną składnią i BOM UTF-8
npm run validate:config    # Niezmienniki YAML + prywatność + ochrona przed wyciekami
```

Niezależne testy negatywne (*Zero-Trust* wobec `8.8.8.8`/`853`, `dnssec-failed.org`, rzeczywistego wyjścia Tor, `alert.ids` i SHA-256) w [docs/VERIFICACION-CERO-CONFIANZA.pl.md](docs/VERIFICACION-CERO-CONFIANZA.pl.md).

---

## 🟠 Poziom 3 — Zaawansowany: Architektura 6 Warstw i Snort IDS (76 Reguł)

> 📖 Formalny projekt, profile DNS i niezmienniki fail-closed w [docs/ARCHITECTURE.pl.md](docs/ARCHITECTURE.pl.md) oraz w [Oficjalnej Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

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

### Zweryfikowane Filary Techniczne

| Warstwa | Komponenty | Zweryfikowane gwarancje |
| :--- | :--- | :--- |
| **🧅 Opancerzona Płaszczyzna DNS** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 profile (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 B (RFC 8467), rotacja `IsolateSOCKSAuth`, `CookieAuthentication 1`, blokada WFP dla DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` oraz adresów IP DoH na porcie `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 sygnałów lokalnych (DGA, phishing/homoglify, tunneling TXT/NXDOMAIN, Fast-Flux, beaconing), pamięć podręczna HMAC z solą, respektowanie allowlisty podczas triażu, ścisła redakcja poza `AI_MODE=full` oraz atomowa kwarantanna z rollbackiem. |
| **🔎 Brzegowy Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 lokalnych reguł ASCII** zwalidowanych przez `snort -T` (obejście DoH TCP/UDP/SNI, tunneling DNS, wycieki `.onion`, C2 Cobalt Strike/Sliver/IRC, ruch boczny WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` redukujący szum, ACL według zakresów oraz powiadomienia `ntfy` DPAPI przez Tor w trybie fail-closed. |
| **🐕 Samonaprawa i ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Stopniowany Watchdog v3.1, domyślny failsafe fail-closed, analizator co 60 s, czysty arbitraż portu 53 (`IcsDnsEnabled=0`), automatyczne czyszczenie rezydualnych wpisów ACE (`S-1-5-21-...`), wyłączenie LLMNR/NetBIOS/WPAD/SMBv1 oraz manifest SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Dwa kompatybilne wydania dla Snort IDS:** rdzeń DNS + XDR publikowany jest tutaj z **76 zintegrowanymi regułami**; **Snort IDS** posiada dodatkowo własne repozytorium ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) dla samodzielnych instalacji bez AdGuard/Tor. Pełny przewodnik w [SNORT_WINDOWS_INTEGRATION.pl.md](SNORT_WINDOWS_INTEGRATION.pl.md).

### ⚠️ Znane Zagrożenia i Ograniczenia Operacyjne

1. **GoodbyeDPI (`WinDivert`) a systemy anticheat/EDR:** niektóre systemy anticheat w trybie jądra (*Vanguard*, *EAC*, *BattlEye*) mogą kolidować z `WinDivert64.sys`; usługę `GoodbyeDPI` można zatrzymać bez utraty DNS przez Tor ani Fortress XDR.
2. **Zimne opóźnienie w sieci Tor:** pierwsze chybienie pamięci podręcznej przez 3 węzły trwa `200–800 ms`; optymistyczna pamięć podręczna 32 MB w RAM obsługuje powtórzenia w **0 ms**.
3. **Domena najwyższego poziomu (TLD) wysokiego ryzyka:** `.zip`, `.mov`, `.country` itd. są domyślnie blokowane; dodaj punktowe wyjątki (`@@||przyklad.zip^`) w AdGuardzie, jeśli któregoś potrzebujesz.

---

## 🔴 Poziom 4 — Ekspercki: Fortress XDR Local v4.5.2, Model STRIDE i 5 Projektów (`v3.1 → v5.0`)

### 🧬 Fortress XDR Local (v4.5.2 — 100 % Offline)

Katalog [`fortress-xdr/`](fortress-xdr/README.txt) zawiera kompletny kod źródłowy lokalnego silnika XDR bez żadnych zależności od chmury (modele `.onnx`/`.gguf` oraz bazy SQLite są trenowane lub pobierane lokalnie do `C:\FortressXDR\` i nigdy nie trafiają do repozytorium):

- **Natywne silniki i sensory:** API loopback `127.0.0.1:18443` (Bearer 256-bit), **4 silniki ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) z weryfikacją SHA-256 fail-closed (`xdr_integrity.py`), **400 reguł Sigma**, **leniwe YARA** (TTL 120 s), natywny czytnik **Sysmon `wevtapi.dll`** (zero podprocesów PowerShell), **strumieniowy JA4** (`tshark`), detektor **DNS Bypass** (Sysmon 3 vs 22 + pamięć podręczna `Dnscache`), **Memscan RWX HVCI** i **Graf Czasowy** anty-FP.
- **LLM 8B na żądanie i zweryfikowany Red Team:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` z konsensusem **Adwokat Diabła**, czyszczeniem osieroconych procesów i **0 MiB VRAM w spoczynku** (~15–85 MB RAM). Rzeczywiste metryki Red Team: **`0/520` FP**, `98,64 %` DGA (`100 %` słownikowe), `100 %` tunneling/phishing/bypass oraz `20/20` łańcuchów Kill Chain. Domyślnie działa w trybie **`DRY_RUN=1`**.

### 🗺️ 5 Wyspecjalizowanych Projektów i 28 Zgłoszeń RFC (`#6`–`#33`)

Pogłębiona mapa rozwoju (`v3.1 → v5.0`) dzieli się na **5 Projektów tematycznych**, **5 Kamieni Milowych** oraz **28 technicznych zgłoszeń RFC**:

| Projekt | Zakres pogłębionych badań | Zgłoszenia RFC |
| :--- | :--- | :---: |
| **1. Lokalne AI i Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 adaptery QLoRA GGUF, trening adwersarialny + Conformal Prediction, Active Learning + wektorowy RAG, ETW-TI/Sleep Mask i odwracalna autoreakcja | `#6`–`#11`, `#23`, `#32` |
| **2. Serwer DNS, Prywatność i Kryptografia** | Sharding multi-DoH HMAC, **ODoH (RFC 9230)** przez Tor, przypinanie **SPKI + postkwantowe `X25519MLKEM768` (RFC 10024)**, anty-rebinding, SMHNR + Event Log, Captive Portal, ECH i Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 i NIDS Next-Gen** | Zestaw PCAP offline w CI, dwukierunkowy potok Snort↔XDR↔AdGuard, aktualizator ET Open przez Tor, **Snort 3 Win64 Npcap** oraz **Suricata 7/8 + natywne JA4 + EVE JSON** | `#20`–`#24` |
| **4. Kernel WFP, Arti Rust, Anty-Forensyka i Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, anonimowy czas NTS/`sdwdate` + pasywne NCSI + brak `hiberfil.sys` oraz brama Hyper-V Whonix + tryb amnezyjny RAM-only | `#25`–`#28` |
| **5. Łańcuch Dostaw, AllSigned, Linux/OpenWrt i Jakość** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + manifest HMAC-DPAPI, SBOM CycloneDX + powtarzalny ZIP + OpenSSF Scorecard ≥ 9.0, fuzzing, Dashboard `127.0.0.1` + Prometheus oraz Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Aby automatycznie utworzyć i powiązać **5 Projektów** w zakładce **Projects** na GitHubie:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Pełne szczegóły w [docs/ROADMAP-5.0.0.pl.md](docs/ROADMAP-5.0.0.pl.md), [docs/THREAT-MODEL.pl.md](docs/THREAT-MODEL.pl.md) oraz w [Zgłoszeniach RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Struktura Repozytorium

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Poziom 1: 1 kliknięcie
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Szablony AdGuard, Tor, Unbound, Snort (76 reguł), PSL i .env.example
├── scripts/                    # Instalator, mostek DoH/Tor, AI DNS Sentinel (5 modułów), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Lokalny silnik XDR v4.5.2 (14 modułów Pythona, Sysmon XML, trening ONNX/QLoRA, Red Team, 20 testów)
├── launchers/                  # Ciche uruchamiacze .vbs bez niebezpiecznego wyszukiwania w PATH
├── extras/snort/               # Wrappery, zsynchronizowane reguły oraz filtry event_filter (threshold.append)
├── tests/                      # 140 testów guard + 11 AI + 3 admin + fixtures PowerShell
├── tools/                      # Walidatory CI (i18n, linki, wersje, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Utwardzone kontenery Linux (read_only, cap_drop ALL, wyłącznie loopback)
├── docs/                       # Łatwa instalacja, Architektura, Threat Model STRIDE, Roadmap v5.0, Ograniczenia (12 języków)
├── .github/                    # CI 7 zadań, CodeQL v4 (JS + Python), Release SLSA, szablony Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Oficjalna Wiki i Pełna Dokumentacja (12 Języków, Układ Progresywny)

| Poziom | Dokument w Repo | Strona na Wiki | Zawartość |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.pl.md](docs/INSTALACION-FACIL.pl.md) | [Przewodnik Instalacji 1-Click](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Super prosta instalacja krok po kroku dla początkujących |
| 🟢 1 | [docs/EDICIONES-WINDOWS.pl.md](docs/EDICIONES-WINDOWS.pl.md) | [Rozwiązanie Portu 53 Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Zgodność z Windows Home/Pro/Ent i arbitraż portu 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.pl.md](docs/TROUBLESHOOTING.pl.md) | [Runbook i Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Odzyskiwanie, sieci uczelniane/VPN, portale przechwytujące i wsparcie |
| 🟡 2 | [docs/ANALYZER.pl.md](docs/ANALYZER.pl.md) | [Hardening Przeglądarek i OS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | Analizator 1 min, ECH, wyłączone DoH i protokoły LAN |
| 🟠 3 | [docs/ARCHITECTURE.pl.md](docs/ARCHITECTURE.pl.md) | [Architektura i Przepływ Danych](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | Topologia 6 warstw, profile DNS, XDR i ochrona przed manipulacją |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.pl.md](SNORT_WINDOWS_INTEGRATION.pl.md) | [Natywny Snort IDS Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 reguł, Npcap + WinDivert, `ntfy` DPAPI/Tor i menedżer |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.pl.md](docs/VERIFICACION-CERO-CONFIANZA.pl.md) | [Strażnik AI i Ruch Przynętowy](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 sygnałów AI DNS, Decoy CSPRNG i testy niszczące |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR Local i AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass i Memscan |
| 🔴 4 | [docs/THREAT-MODEL.pl.md](docs/THREAT-MODEL.pl.md) | [Weryfikacja Zero-Trust](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Macierz STRIDE/LINDDUN, kluczowe zasoby i rzeczywiste granice |
| 🔴 4 | [docs/ROADMAP-5.0.0.pl.md](docs/ROADMAP-5.0.0.pl.md) | [Roadmapa, Badania i Projekty](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 Projektów tematycznych, 28 zgłoszeń RFC (`#6`–`#33`) i 5 Kamieni Milowych |
| 🔴 4 | [docs/LIMITS.pl.md](docs/LIMITS.pl.md) | [Benchmarki i Wydajność](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Przejrzyste ograniczenia, 0 ms cache i 0 MiB VRAM w spoczynku |

---

## 💚 Wsparcie Projektu i Licencja

Projekt w 100 % open source na [Licencji MIT](LICENSE). Jeśli jest dla Ciebie pomocny, możesz wesprzeć go bezpośrednio pod adresem **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Autor:** [@jpscalero](https://github.com/jpscalero)
- **Polityki:** [CHANGELOG.pl.md](CHANGELOG.pl.md) · [AUDITORIA.pl.md](AUDITORIA.pl.md) · [SECURITY.pl.md](SECURITY.pl.md) · [CONTRIBUTING.pl.md](CONTRIBUTING.pl.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
