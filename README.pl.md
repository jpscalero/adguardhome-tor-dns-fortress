# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Aktualna wersja: 2.2.3** — Natywna pasywna integracja **Snort 2.9.x Win64 IDS** (`setup-snort.ps1`, alerty `ntfy` kierowane przez Tor szyfrowane za pomocą DPAPI, nadzór `watchdog.ps1`, `COMPROBAR_SNORT.cmd` oraz `revert_snort.ps1`), oparta na wersji `2.2.2` oraz [Planie rozwoju 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.pl.md).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Architektura maksymalnej prywatności i omijania cenzury dla Windows 11 / 10:**  
> Ultrawzmocniony lokalny serwer DNS **AdGuard Home**, w pełni tunelowany przez **Tor SOCKS5**, z mechanizmem omijania DPI **GoodbyeDPI**, **strażnikiem AI czasu rzeczywistego**, **generatorem ruchu wabikowego** oraz **samonaprawiającym się watchdogiem**.

> [!TIP]
> 🔰 **Nie korzystałeś wcześniej z GitHuba ani PowerShella?**
>
> Postępuj zgodnie z **[prostym przewodnikiem instalacji dla początkujących](docs/INSTALACION-FACIL.pl.md)**.
> Wyjaśnia on krok po kroku, co pobrać, gdzie to rozpakować i jaki przycisk kliknąć
> na każdym etapie; na końcu wystarczy dwukrotnie kliknąć `INSTALAR.cmd`. Wiedza
> programistyczna nie jest wymagana.

---

## 🏛️ Diagram architektury

> 📖 *Szczegółowy model zagrożeń oraz formalny projekt bezpieczeństwa znajdują się w [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.pl.md) oraz w [Oficjalnej Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.pl).*

```mermaid
flowchart TD
    subgraph Host ["💻 Host lokalny (Windows 11)"]
        Browser["🌐 Przeglądarka (Brave / Chrome / Firefox)"]
        Decoy["🎲 Szum DNS wabika (decoy_dns.js)"]
        Apps["📦 Aplikacje systemowe"]
        
        Browser -->|Żądanie DNS UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Ruch wabikowy z jitterem| AGH
        Apps -->|Żądanie DNS UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Lokalne moduły obronne"]
            Centinela["🤖 Strażnik AI (ai_dns_guard.js)<br/>• Analiza entropii DGA<br/>• Wykrywanie beaconów C2"]
            Watchdog["🐕 Samonaprawiający się Watchdog (watchdog.ps1)<br/>• Nadzór nad usługami<br/>• Arbitraż portu 53"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Pasywna inspekcja LAN i detekcja wycieków<br/>• Alerty ntfy/Tor z limitem szybkości"]
            Cache["⚡ Optymistyczna pamięć podręczna RAM (32MB / 100k+ domen)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitoruje i naprawia| AGH
        Watchdog -.->|Monitoruje i naprawia| TorProxy
        Watchdog -.->|Monitoruje i naprawia| GDPI
        Watchdog -.->|Monitoruje i naprawia| Snort
    end

    subgraph EvasionLayer ["🛡️ Warstwa antyinspekcyjna (GoodbyeDPI)"]
        GDPI["⚡ Sterownik WinDivert<br/>• Segmentacja TCP<br/>• Fałszywy nagłówek Host<br/>• Obfuskacja SNI"]
    end

    subgraph AnonymityLayer ["🧅 Warstwa anonimizacji (Tor)"]
        DoHBridge["🔌 Mostek DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Usługa Tor (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Resolver DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Sieć zewnętrzna (DNS-over-HTTPS)"]
        Resolvers["🔒 Główny Quad9 + zapasowy Cloudflare przez Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (zapasowy Cloudflare)<br/>• Wypełnienie EDNS0 + walidacja DNSSEC"]
        OnionNet["🧅 Sieć Tor (usługi ukryte .onion)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Zapytania .onion| OnionDNS
    TorProxy -->|Szyfrowany tunel 3-skokowy| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Główne funkcje

| Moduł | Funkcja i korzyści |
| :--- | :--- |
| **🧅 Pełny tunel Tor SOCKS5** | AdGuard Home nigdy nie komunikuje się bezpośrednio z Internetem: jako upstream wykorzystuje DNSPort Tora `127.0.0.1:5350` (zalecane) lub lokalny mostek `127.0.0.1:5336`. Twój dostawca Internetu nie widzi ani domen, ani resolvera. |
| **📈 Analizator czasu rzeczywistego** | `fortress-analyzer.ps1` co minutę sprawdza usługi, DNS UDP/TCP, Tora, karty sieciowe, reguły antywyciekowe, CPU/RAM/dysk oraz bezpośrednie wycieki. Naprawia usługi, DNS, zaporę sieciową i upstream; po dwóch awariach restartuje AdGuarda. Stan zapisywany jest w `data/analyzer-state.json`, a zdarzenia w `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH przez Tor** | Mostek używa jako głównego Quad9 (`9.9.9.9`/`149.112.112.112`) z zapasowym Cloudflare (`1.1.1.1`/`1.0.0.1`), waliduje TLS, dodaje wypełnienie EDNS0 zgodnie z RFC 8467 i przekazuje bit DO (konfigurowalne przez `DOH_UPSTREAMS`). |
| **⚡ Szybka pamięć podręczna optymistyczna** | 32 MB pamięci RAM na ponad 100 000 domen. Natychmiastowe odpowiedzi 0 ms dla powtarzających się domen, odświeżane w tle bez opóźnień odczuwalnych dla użytkownika. |
| **🛡️ Omijanie DPI (GoodbyeDPI)** | Segmentacja pakietów TCP na poziomie jądra oraz obfuskacja SNI w celu obejścia zapór rządowych, głębokiej inspekcji pakietów (DPI) u ISP oraz cenzury. |
| **🛠️ Natywna poprawka portu 53 dla Windows 11** | Zawiera skrypt arbitrażu neutralizujący przejmowanie portu `0.0.0.0:53 UDP` przez usługę `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Strażnik AI czasu rzeczywistego** | Skrypt Node.js analizujący dziennik zapytań na żywo, obliczający entropię Shannona (wykrywanie złośliwego oprogramowania DGA) i monitorujący okresowe beacony C2. |
| **🎲 Generator ruchu wabikowego** | Wstrzykuje szum statystyczny oraz losowe zapytania z jitterem do neutralnych i akademickich witryn, aby utrudnić profilowanie nawyków przeglądania. |
| **🐕 Samonaprawiający się watchdog** | Usługa nadzorująca działająca w tle, monitorująca stan usług Tor, AdGuard Home oraz GoodbyeDPI i automatycznie je restartująca w razie awarii. |
| **🌱 Własny resolver rekurencyjny (Unbound)** | Profil `privacy`: rozwiązuje nazwy od serwerów głównych (root) z lokalną walidacją DNSSEC, bez delegowania do Quad9 ani Cloudflare. Żadna strona trzecia nie widzi wzorca zapytań. |
| **🔐 Warstwa antymanipulacyjna** | Listy kontroli dostępu (ACL) tylko do odczytu, automatyczne odzyskiwanie usług, watchdog powtarzany co 5 min, strażnik co 10 min oraz manifest SHA256 skryptów. |
| **🕵️ Prywatność przeglądarki** | Firefox z ujednoliconym odciskiem palca (strefa czasowa UTC, ustawienia regionalne en-US) i izolowanymi plikami cookie; Chrome/Edge bez plików cookie podmiotów trzecich i bezpośredniego WebRTC. |
| **🔗 Wzmocnienie protokołów lokalnych** | Wyłącza LLMNR, NetBIOS over TCP/IP, WPAD oraz SMBv1 (serwer i klient), zamykając wektory zatruwania nazw i ataków NTLM relay w sieci LAN. Odwracalne flagą `-Undo`. |
| **🪟 Profile edycji systemu Windows** | Wykrywa edycję Home, Pro, Education lub Enterprise i stosuje wyłącznie wzmocnienia obsługiwane przez daną edycję, bez naruszania rdzenia DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opcjonalnie)** | Pasywna inspekcja LAN w `C:\Snort` poprzez Npcap współistniejący z WinDivert (`scripts/setup-snort.ps1`), 27 lokalnych reguł (`config/local.rules`), alerty `ntfy` kierowane przez Tor i szyfrowane za pomocą DPAPI (`scripts/snort-notify.ps1`), weryfikator 1-kliknięciem (`COMPROBAR_SNORT.cmd`) oraz wycofanie zmian (`revert_snort.ps1`). |

---

## 🪟 Zgodność z edycjami systemu Windows i interfejsem Ethernet

Instalator wykrywa rzeczywistą edycję systemu i dopasowuje poziom wzmocnienia:

| Edycja | Profil | Co dodaje ponad rdzeń |
|---|---|---|
| **Home** | Podstawowy | Wyłącznie rdzeń DNS/Tor/zapora/failsafe/watchdog. |
| **Pro** | Zaawansowany | Rejestrowanie zapory, rejestrowanie klienta DNS, audyt Defender (ASR/NP/CFA), App Control, BitLocker oraz raportowanie Hyper-V/Sandbox tylko do odczytu. |
| **Education** | Education | Wszystko z wersji Pro oraz AppLocker, Credential Guard i Application Guard w trybie tylko do odczytu. |
| **Enterprise** | Enterprise | Wszystko z wersji Education oraz skonsolidowany raport `edition-hardening.report.json`. |

Zasady dotyczące rzeczywistej edycji: maszyna z wersją Home nie może uruchamiać modułów Pro, Education ani Enterprise, a wersja Pro nie może uruchamiać modułów Education/Enterprise — nawet po ręcznym wymuszeniu `-Edition` (profil zostanie przycięty i wyświetlony zostanie komunikat ostrzegawczy).

**Czy działa przez Ethernet i Wi-Fi?** Tak. Instalator oraz failsafe ustawiają
adres IPv4 `127.0.0.1` na każdej karcie sieciowej niebędącej pętlą zwrotną (non-loopback) posiadającej adres IP, w tym na kartach Wi-Fi,
wirtualnych i rozłączonych. Adres IPv6 `::1` jest również stosowany, gdy stos IPv6 jest
włączony; na tej maszynie jest on wyłączony przez zasady systemowe
(`DisabledComponents=255`), więc nie ma adresu IPv6 do skonfigurowania ani wycieku
przez ten protokół. Zapora blokuje ruch według portu (a nie według interfejsu), a
AdGuard/Tor nasłuchują na pętli zwrotnej (loopback). Sprawdź przypadki szczególne, takie jak sieci VPN wymuszające
własny DNS, sieci wyłącznie IPv6 lub portale przechwytujące (captive portals). Pełna macierz,
polecenia weryfikacyjne oraz opis tych przypadków znajdują się w
**[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.pl.md)**, a opis zmiany DNS IPv4/IPv6 w
**[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.pl.md)**.

---

## 🚀 Szybkie wdrożenie (1 kliknięcie)

> 🔰 **Pierwszy raz tutaj?** Skorzystaj z **[prostego przewodnika instalacji](docs/INSTALACION-FACIL.pl.md)**.
> Pobierz archiwum ZIP repozytorium, rozpakuj je do `C:\fortaleza` i kliknij dwukrotnie
> `INSTALAR.cmd`. Przewodnik wyjaśnia również krok po kroku, jak zainstalować AdGuard Home, Tor oraz
> GoodbyeDPI.

### Prosta instalacja (Windows, bez konsoli)

1. Pobierz repozytorium za pomocą **Code → Download ZIP** i rozpakuj je do
   `C:\fortaleza`.
2. Zainstaluj AdGuard Home i ukończ jego kreator konfiguracji (utwórz użytkownika i hasło).
3. Rozpakuj Tor do `C:\Tor` oraz opcjonalnie GoodbyeDPI do `C:\GoodbyeDPI`.
4. Kliknij dwukrotnie `INSTALAR.cmd` i postępuj zgodnie z instrukcjami.

Aby w dowolnym momencie sprawdzić stan, kliknij dwukrotnie `COMPROBAR.cmd`.
Aby cofnąć wprowadzone zmiany, kliknij dwukrotnie `DESINSTALAR.cmd`.

### Wymagania wstępne
1. **Windows 11 lub 10 (64-bitowy)** z PowerShell 5.1 lub PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) zainstalowany lub rozpakowany w `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) zainstalowany jako usługa (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) zainstalowany jako usługa (`service_install_russia_blacklist.cmd` lub podobna).
5. [Node.js](https://nodejs.org/) (opcjonalny, ale zalecany dla Strażnika AI oraz Ruchu wabikowego).

### Instalacja automatyczna

> **Na nowym komputerze** użyj `INSTALAR.cmd` (lub prostego przewodnika): ten zaawansowany
> instalator zakłada, że w AdGuard Home utworzono już administratora podczas pracy
> kreatora i sam nie generuje skrótu hasła.

Otwórz konsolę PowerShell jako **Administrator** i uruchom:

```powershell
# Clone or download the repository
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Run the automated installer
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Instalator wykonuje następujące czynności:
* Neutralizuje przejmowanie portu 53 w systemie Windows 11.
* Wiąże AdGuard Home wyłącznie z adresem `127.0.0.1:53` (oraz `::1:53`, jeśli włączono IPv6).
* Kopiuje wzmocniony szablon konfiguracji `AdGuardHome.template.yaml`, jeśli nie istnieje wcześniejsza konfiguracja.
* Kieruje każdą kartę sieciową niebędącą pętlą zwrotną posiadającą adres IP na `127.0.0.1`; dodaje `::1` tylko wtedy, gdy stos IPv6 jest włączony.
* Wykrywa wersję Windows Home/Pro/Education/Enterprise i stosuje wzmocnienia dopuszczane przez daną edycję.
* Stosuje wybrany profil DNS (`-Profile tor|speed|censorship|privacy`); `tor` rejestruje mostek DoH/Tor, a `privacy` wdraża rekurencyjny serwer Unbound.
* Normalizuje odcisk palca przeglądarki i izoluje pliki cookie (`harden-browser-privacy.ps1`).
* Wyłącza LLMNR, NetBIOS over TCP/IP, WPAD oraz SMBv1 (`harden-network-protocols.ps1`).
* Zabezpiecza skrypty, usługi i zadania przed manipulacją (`protect-fortress.ps1`).
* Rejestruje Watchdoga z powtarzaniem co 5 minut, analizator co minutę oraz jego strażnika co 10 minut.
* Uruchamia 28-elementowy zestaw testów weryfikacyjnych (oraz opcjonalnie integruje Snort IDS za pomocą `-IncludeSnort` lub `scripts\setup-snort.ps1`).

Własny profil rekurencyjny (opcjonalny, zalecany dla maksymalnej prywatności):

```powershell
# The official Unbound ZIP is downloaded separately and its SHA256 is verified
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Back to the DoH-over-Tor profile (local bridge 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Instalator akceptuje również parametr `-Profile tor|speed|privacy|censorship`; jeśli wybierzesz
`privacy` bez wcześniejszego wdrożenia Unbound, wyświetli ostrzeżenie i użyje profilu `tor`.

---

## 🧪 Weryfikacja i diagnostyka

Aby w dowolnym momencie sprawdzić, czy twierdza działa w 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Oczekiwany wynik:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Advanced
   Edition hardening: 7 module(s), 0 warning(s)

[1] Port 53 UDP bound exclusively to AdGuard Home... OK
[2] Tor SOCKS5 tunnel listening and anonymous exit (127.0.0.1:9050)... OK
[3] Tor native DNS port listening (UDP 127.0.0.1:5350)... OK
[4] Local DNS resolution on 127.0.0.1:53 (github.com)... (159ms) OK
[5] Native Tor .onion domain resolution (Virtual IP 10.x.x.x)... OK
[6] Active blocking of telemetry and risky domains (NXDOMAIN)... OK
[7] GoodbyeDPI service (Anti-DPI / WinDivert)... OK
[8] AI Sentinel for DGA/C2 detection (ai_dns_guard.js)... OK
[9] Anti-fingerprinting decoy traffic generator (decoy_dns.js)... OK
[10] Neutralization of port 53 hijacking (SharedAccess/ICS)... OK
[11] Restricted config\.env permissions (no Users/AppContainer)... OK
[12] Active DoT 853 and mDNS 5353 anti-leak rules... OK
[13] Recent watchdog heartbeat (< 120 s)... OK
[14] Failsafe scheduled task registered... OK
[15] Browser DoH disabled by policy (Chrome/Edge)... OK
[16] AdGuardHome binary integrity (registered hash)... OK
[17] Real Windows DNS points to the fortress over IPv4 (IPv6 ::1 if enabled)... OK
[18] Active DNS profile (DoH/Tor bridge or Unbound)... OK
[19] Watchdog with repeat and anti-tampering guard registered... OK
[20] Protected directory and services with automatic recovery... OK
[21] Script integrity and sensitive ports closed to the outside... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 disabled (local network)... OK
[23] Secure upstream DNS and AdGuard with no direct DNS connections... OK
[24] Privacy profile without third-party resolver in the path... OK
[25] Opt-in external alerts (ntfy/Telegram) without query data... OK
[26] Tor direct exit or obfs4/snowflake bridges... OK
[27] Verified upstream rotation with zero drift... OK
[28] v2.2 hardening (authenticated ControlPort, DoQ 853/UDP, DoH IPs)... OK

==========================================================
   ✅ ALL TESTS PASSED (28/28): FORTRESS 100% ACTIVE
==========================================================
```

Aby zweryfikować również **Snort IDS** jednym kliknięciem: kliknij dwukrotnie `COMPROBAR_SNORT.cmd` (lub uruchom `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Aby uzyskać niezależny dowód (bez polegania wyłącznie na testach wewnętrznych) potwierdzający brak wycieków DNS, pozornych blokad lub złudzeń wynikających z przestarzałej pamięci podręcznej — w tym testy negatywne wobec `8.8.8.8`/`853`, uszkodzonego DNSSEC (`dnssec-failed.org`), weryfikację wyjścia Tor na żywo, przyrostu pakietów w `alert.ids` oraz weryfikację sum SHA-256 — zobacz [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.pl.md).

---

## 📈 Analizator czasu rzeczywistego

Instalator rejestruje zadanie `AdGuardHome_Fortress_Analyzer`, które wykonuje cykl
co minutę. Analizator sprawdza usługi `AdGuardHome`, `tor` oraz `GoodbyeDPI`,
rzeczywiste rozwiązywanie DNS po UDP i TCP, port DNSPort 5350, mostek 5336 tylko wtedy, gdy plik YAML
z niego korzysta, karty sieciowe, reguły antywyciekowe, sygnał heartbeat, CPU, RAM oraz dysk. Jeśli coś
zawiedzie, uruchamia usługi, ponownie stosuje `127.0.0.1`, ponownie włącza reguły i, jeśli
skonfigurowany mostek nie odpowiada, ale port 5350 działa, przełącza upstream na
`127.0.0.1:5350`. Po dwóch błędach DNS restartuje AdGuarda z okresem wyciszenia (cooldown).

```powershell
# A manual pass (the scheduled task already does it every minute)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# State, events and log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Alerty są zapisywane w `data/analyzer-events.jsonl` oraz `analyzer.log`;
opcjonalnie (opt-in) możesz włączyć zewnętrzne alerty za pośrednictwem `ntfy` lub Telegrama.
Szczegóły i ograniczenia w [docs/ANALYZER.en.md](docs/ANALYZER.pl.md).

## 🔎 Nowości w wersji 2.2.3 — Natywny Snort 2.9.x Win64 IDS

- **Automatyczne wdrożenie (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: konfiguruje Snort 2.9.x Win64 w trybie pasywnym na fizycznej karcie LAN poprzez **Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), współistniejąc bezproblemowo z `WinDivert` (GoodbyeDPI) bez ingerencji w port `53`.
- **27 lokalnych reguł (`SID 1000001`–`1000081`)**: wykrywają monitorowane domeny, pakiety ICMP ping w sieci LAN, skanowania Nmap (SYN/FIN/XMAS/NULL/Payload), próby połączeń SSH (`:22`) i RDP (`:3389`), wycieki DNS/DoT poza AdGuard/Tor, ruch wykrywania mDNS/LLMNR/NBT-NS oraz ataki WPAD.
- **Trwała usługa, powiadomienia push DPAPI/Tor i rotacja (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: usługa NSSM `SnortIDS`, samonaprawa Watchdog, rotacja `alert.ids` oraz alerty `ntfy` szyfrowane za pomocą DPAPI i kierowane przez Tor SOCKS5 (`127.0.0.1:9050`) z ograniczaniem szybkości (rate-limiting) i sanityzacją wewnętrznych adresów IP.
- **Sprawdzenie jednym kliknięciem i czyste wycofanie**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) oraz `revert_snort.ps1`. Pełny przewodnik techniczny znajduje się w [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pl.md).

```powershell
# Preview or install Snort IDS integrated with The Fortress (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Verify Snort + The Fortress or cleanly remove only Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Nowości w wersji 2.2.0 — Wzmocnienie kryptograficzne i łańcuch dostaw

- **Mostek DoH bez odcisku palca + wypełnienie EDNS0 (`scripts/doh-tor-bridge.js`)**: usuwa statyczny nagłówek `User-Agent`, uzupełnia pakiety DNS do bloków 128-bajtowych (RFC 8467) i rotuje poświadczenia SOCKS5 `IsolateSOCKSAuth` co 10 minut.
- **Uwierzytelniony port `ControlPort 9051` Tora (`CookieAuthentication 1`)**: zapobiega nieuprzywilejowanemu dostępowi lokalnemu do sterowania Torem, podczas gdy `watchdog.ps1` i `tor-bridges.ps1` uwierzytelniają się automatycznie za pomocą pliku cookie lub hasła.
- **Blokowanie obejść dla DoQ (`853/UDP`) oraz publicznych adresów IP DoH (`443`)**: egzekwowane w Zaporze systemu Windows oraz `nftables` (i czysto przełączane przez `failsafe-dns.ps1` podczas awaryjnego trybu zapasowego).
- **Szyfrowanie DPAPI dla sekretów `.env` (`scripts/protect-env-secrets.ps1`)** oraz zapytania Gemini AI tunelowane przez Tor (`AI_USE_TOR=1`, fail-closed).
- **Weryfikacja binarna Authenticode + wzmocnione CI/Release**: sprawdzanie podpisów binarnych w manifeście SHA-256, niezmienne GitHub Actions przypięte do SHA, skanowanie JS za pomocą **CodeQL** oraz atestacje wydań **SLSA Provenance**.

```powershell
# Inspect status or encrypt config\.env secrets with Windows DPAPI (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Nowości w wersji 2.1.0 — Wzmocnienie sieci i Tora

- **Wspomagane mostki Tora (`scripts/tor-bridges.ps1`)**: wykrywają blokowanie Tora
  przez `ControlPort 9051` (idempotentna migracja za pomocą `-EnsureControl`) lub
  uporczywe błędy wyjścia, a następnie stosują `snowflake` lub `obfs4` po walidacji
  za pomocą `tor.exe --verify-config` i zapisaniu kopii zapasowej `.bak-bridges-*`.
  Odwracalne za pomocą `-Undo`.
- **Zweryfikowana rotacja upstreamów (`scripts/rotate-upstream.ps1`)**: sprawdza
  rozwiązywanie nazw i DNSSEC (bit `AD`) na `127.0.0.1:5336`, `127.0.0.1:5350` oraz
  `127.0.0.1:5335` przed przełączeniem; wymaga ustawienia `UPSTREAM_ROTATION=1` w
  `config/.env` (codzienne zadanie `AdGuardHome_Fortress_UpstreamRotate` o 04:00),
  waliduje niezmienniki YAML + `--check-config` i automatycznie wycofuje zmiany, jeśli
  test portu 53 po przełączeniu zakończy się niepowodzeniem.
- **Zewnętrzne alerty opt-in (`scripts/fortress-alerts.ps1`)**: powiadamiają przez
  `ntfy` (`https://` lub `http://127.0.0.1`/`localhost`) lub Telegram (TLS 1.2+),
  gdy potok przestaje działać lub failsafe przechodzi w tryb awaryjny. Wysyłają wyłącznie hosta,
  poziom, kod, stały komunikat i znacznik czasu UTC (nigdy domen ani zapytań),
  z limitem częstotliwości określonym przez `ALERT_MIN_INTERVAL`.
- **Reguły antywyciekowe dla Linuksa z `nftables` (`scripts/linux/nftables-fortress.sh`)**:
  odizolowana tabela `inet fortress` używająca numerycznego UID Tora (`--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` oraz `--status`.

Klucze opt-in dodane do `config/.env` (migrowane automatycznie przez instalator
bez nadpisywania istniejących wartości): `UPSTREAM_ROTATION`, `UPSTREAM_CANDIDATES`,
`ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`,
`TELEGRAM_CHAT_ID` oraz `ALERT_MIN_INTERVAL`.

```powershell
# Tor bridges check and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Upstream rotation verification / dry-run (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Opt-in external alerts status
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Znane ryzyka i ograniczenia operacyjne

Przed wdrożeniem twierdzy w środowiskach produkcyjnych lub na komputerach używanych na co dzień do gier
należy wziąć pod uwagę następujące kwestie techniczne:

1. **Wpływ GoodbyeDPI / WinDivert na systemy anti-cheat oraz EDR**:
   - GoodbyeDPI korzysta ze sterownika filtrowania pakietów na poziomie jądra [WinDivert](https://reqrypt.org/windivert.html).
   - Niektóre nowoczesne systemy anti-cheat w grach (np. *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) lub korporacyjne rozwiązania EDR mogą wykryć obecność albo wstrzykiwanie pakietów WinDivert jako anomalną aktywność lub konflikty haków (hooks). W przypadku wystąpienia niezgodności możesz wstrzymać lub odinstalować usługę GoodbyeDPI bez wpływu na lokalne rozwiązywanie DNS przez Tora.
2. **Początkowe opóźnienie rozwiązywania DNS przez Tor**:
   - Zapytania DNS przechodzące przez trzy skoki sieci Tor mają typowe opóźnienie wynoszące **od 200 ms do 800 ms** przy pierwszym zapytaniu (cache miss).
   - Jednak dzięki **optymistycznej pamięci podręcznej RAM** (32 MB / 100 000+ rekordów) kolejne zapytania o częste domeny są obsługiwane natychmiastowo w **0 ms**, odświeżając się w tle bez pogarszania komfortu przeglądania sieci.
3. **Prewencyjne blokowanie domen najwyższego poziomu wysokiego ryzyka (`.zip`, `.mov` itd.)**:
   - Domyślna konfiguracja blokuje domeny wykorzystujące TLD często kojarzone z kampaniami phishingowymi oraz podszywaniem się pod rozszerzenia plików (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream` itd.). Jeśli musisz uzyskać dostęp do legalnej witryny firmowej pod takimi TLD, możesz dodać regułę wyjątku w sekcji `Filters -> Custom rules` w panelu WWW AdGuard Home (np. `@@||example.zip^`).
4. **Sieci uniwersyteckie / korporacyjne, portale przechwytujące i VPN-y**:
   - W sieciach kampusowych lub firmowych failsafe widzi działający port TCP `127.0.0.1:53` i utrzymuje zablokowany ruch wychodzący na porcie `53`, podczas gdy VPN ze Split-DNS lub funkcją VPN Kill-Switch wchodzi w kolizję z regułami WFP oraz `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Pełną diagnostykę, tryby współistnienia oraz czystą procedurę tymczasowego wstrzymania znajdziesz w [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.pl.md).

---

## 📁 Struktura repozytorium

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Hardened AdGuard Home master configuration
│   ├── torrc.template                # Hardened Tor service configuration
│   ├── unbound.conf.template         # Recursive resolver: loopback only + DNSSEC
│   ├── snort.conf.template           # Passive Snort 2.9.x Win64 template (checksum_mode: none)
│   ├── local.rules                   # 27 local IDS rules (Nmap, SSH, RDP, DNS leaks, WPAD, mDNS)
│   └── .env.example                 # Environment variables and sample credentials
├── scripts/
│   ├── install_fortress.ps1         # Automated installer for Windows 11/10
│   ├── test_fortress.ps1            # Health and diagnostic verification suite
│   ├── watchdog.ps1                 # Supervision and self-recovery watchdog (includes SnortIDS)
│   ├── setup-snort.ps1              # Passive Snort 2.9.x Win64 + Npcap + NSSM integration
│   ├── snort-notify.ps1             # DPAPI-encrypted ntfy push watcher via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotation and archiving for C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Real-time analyzer, state and repairs
│   ├── windows-edition.ps1          # Home/Pro/Education/Enterprise detection
│   ├── apply-edition-hardening.ps1  # Reversible hardening per edition
│   ├── ai_dns_guard.js              # AI sentinel for threat and DGA detection
│   ├── decoy_dns.js                 # Decoy traffic generator and obfuscation
│   ├── setup-unbound.ps1            # Installs the recursive resolver (verified hash)
│   ├── apply-dns-profile.ps1        # tor / speed / censorship / privacy profiles
│   ├── rotate-upstream.ps1          # Verified upstream rotation with DNSSEC and rollback
│   ├── tor-bridges.ps1              # obfs4/snowflake bridges with --verify-config and ControlPort
│   ├── fortress-alerts.ps1          # Opt-in external alerts via ntfy/Telegram (no query data)
│   ├── doh-tor-bridge.js            # DNS-over-HTTPS bridge over SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, services, watchdog, firewall, integrity
│   ├── watchdog-guard.ps1           # Revives the watchdog and repairs rules/services
│   ├── integrity-check.ps1          # SHA256 manifest and restoration
│   ├── harden-browser-privacy.ps1   # Uniform fingerprint and isolated cookies
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 disabled
│   └── linux/nftables-fortress.sh   # Linux nftables anti-leak rules (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Silent background launcher for the Watchdog
│   ├── start_ai_guard.vbs           # Silent launcher for the AI Sentinel
│   └── start_decoy.vbs              # Silent launcher for the Decoy Traffic
├── docs/
│   ├── ARCHITECTURE.md              # Technical documentation and threat model
│   ├── EDICIONES-WINDOWS.md         # Per-edition matrix and Ethernet behaviour
│   └── WINDOWS_PORT_53_FIX.md       # In-depth explanation of the SharedAccess fix
├── tools/                           # Utility scripts for migration and advanced hardening
│   ├── build_master_fortress.js     # Unified configuration builder
│   ├── apply_full_frontier_hardening.js # Local TLS optimizer and amnesic logs
│   ├── apply_maximum_hardening.js   # Bogus NXDOMAIN and TTL protection injector
│   ├── apply_server_security_privacy.js # Private network restrictions and rate limiting
│   └── update_adguard_settings.js   # Selective updater for rules and bootstraps
├── COMPROBAR_SNORT.cmd              # One-click check for Snort IDS + The Fortress
├── verify_snort.ps1                 # Comprehensive Snort IDS verification suite
├── revert_snort.ps1                 # Clean Snort rollback without touching AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Complete technical guide for Snort 2.9.x on Windows 11
├── CHANGELOG.md                     # Detailed log of versions and fixes
├── CONTRIBUTING.md                  # Contribution guide and coding standards
├── SECURITY.md                      # Security policy and vulnerability reporting
├── .gitignore                       # Strict protection of credentials, logs and keys
├── LICENSE                          # MIT License
└── package.json                     # Project metadata
```

---

## 📚 Oficjalna Wiki i pełna dokumentacja

Cała wyczerpująca dokumentacja techniczna jest dostępna w **[Oficjalnej Wiki na GitHubie](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[Podręcznik główny twierdzy (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard.pl)**: filozofia, model zagrożeń, diagramy i pełna konfiguracja.
* 🏛️ **[Architektura i przepływ danych](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.pl)**: diagram sekwencji czasowej, optymistyczna pamięć podręczna RAM i cykl pakietów.
* 🔒 **[Kryptografia DNSSEC i Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica.pl)**: łańcuch zaufania (KSK/ZSK/RRSIG) i neutralizacja przejęć ISP.
* 🛠️ **[Definitywna poprawka portu 53 w Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11.pl)**: inżynieria wsteczna `ipnathlp.dll`, użycie `IcsDnsEnabled` i arbitraż gniazd.
* 🤖 **[Strażnik AI i ruch wabikowy](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo.pl)**: algorytm entropii Shannona dla DGA, beacony C2 i losowy jitter (20–55 s).
* 🎯 **[Listy blokowania i kanały zagrożeń](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia.pl)**: katalog aktywnych list, zaawansowana składnia i dynamiczne kanały (URLhaus/ThreatFox).
* 🌐 **[Wzmocnienie przeglądarek i systemu](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas.pl)**: Encrypted Client Hello (ECH), wyłączenie LLMNR, NetBIOS i WPAD w systemie Windows.
* 🔎 **[Natywny Snort 2.9.x IDS w Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11.pl)**: pasywna integracja Npcap/WinDivert, 27 lokalnych reguł, alerty `ntfy` przez Tor oraz wycofanie zmian.
* 📡 **[Integracja z routerem i urządzeniami mobilnymi](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles.pl)**: ochrona całej sieci LAN (Smart TV, telefony, konsole) oraz mobilnego VPN (WireGuard/Tailscale).
* ⚡ **[Benchmarki i testy wydajności](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento.pl)**: opóźnienie 0 ms z pamięcią optymistyczną, zużycie pamięci (< 180 MB) i skrypty testowe.
* 🚨 **[Runbook operacyjny i przywracanie po awarii](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery.pl)**: procedury konserwacji, rotacja Tora i scenariusze reagowania na incydenty.
* 🏫 **[Sieci uniwersyteckie, VPN-y i awarie Internetu](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red.pl)**: głęboka diagnostyka w sieciach Wi-Fi kampusowych (*eduroam*), portale przechwytujące, kolizje VPN + DNS i wszystkie scenariusze awarii.
* 🔍 **[Weryfikacja Zero-Trust (Udowodnij, że wszystko działa)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias.pl)**: 8 niezależnych testów negatywnych i destrukcyjnych potwierdzających egzekwowanie reguł na poziomie pakietów.

---

## 💚 Wsparcie projektu (Revolut)

Projekt jest i pozostanie otwartoźródłowy na licencji MIT. Jeśli uważasz go za
przydatny, możesz przekazać darowiznę bezpośrednio na moje konto Revolut, bez sklepów, licencji
ani pośredników:

**https://revolut.me/jpscalero**

Przycisk **Sponsor** na GitHubie używa linku zadeklarowanego w pliku
[`.github/FUNDING.yml`](.github/FUNDING.yml). Nie ma żadnej własnej bramki płatności,
koszyka ani danych klientów: darowizna odbywa się w serwisie Revolut, a to repozytorium
nie otrzymuje żadnych danych.

## 🧭 Oficjalne kanały (wszystkie na GitHubie)

| Co | Gdzie |
|---|---|
| Kod i dokumentacja | To repozytorium oraz [`docs/`](docs/) |
| Pliki do pobrania | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Wsparcie społeczności | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Darowizny | [Revolut](https://revolut.me/jpscalero) |

Nie istnieje żadna zewnętrzna strona internetowa: strona główna, dokumentacja techniczna oraz
aktualności znajdują się w pliku README, w katalogu `docs/` oraz w wydaniach (Releases) na GitHubie.

## 👤 Autor
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licencja i zasady
* **Licencja**: Licencja MIT. Szczegóły znajdują się w pliku [LICENSE](LICENSE).
* **Lista zmian**: Zobacz [CHANGELOG.md](CHANGELOG.pl.md).
* **Bezpieczeństwo i zgłoszenia**: Zobacz [SECURITY.en.md](SECURITY.pl.md).
* **Przewodnik współtworzenia**: Zobacz [CONTRIBUTING.en.md](CONTRIBUTING.pl.md).

---

## 🧭 Status projektu i etapy

| Etap | Zakres | Status |
|---|---|---|
| 1. Profesjonalizacja | Rzeczywiste CI (PowerShell, Node, konfiguracja, sekrety, dokumentacja), szablony zgłoszeń i PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Poprawki produkcyjne | Sieciowy failsafe, ACL dla `config/.env`, przenośny Node z SHA256, programy uruchamiające `.cmd`/`.vbs` oraz watchdog bez pętli | ✅ |
| 3. Prywatność i wzmocnienie | `AI_MODE`, izolacja obwodów Tor, zapora 853/mDNS, DoH w przeglądarce, zestaw 27 testów | ✅ |
| 4. Operacje | Deinstalator z wycofaniem zmian, testy bez dostępu do sieci, `-DryRun` w instalatorze, profil Docker/Linux + `nftables` | ✅ |
| 5. Niezależność i ochrona | Rekurencyjny Unbound, profile DNS, zweryfikowana rotacja, mostki Tor, alerty opt-in, warstwa antymanipulacyjna i integralność SHA256 | ✅ |

## 🔒 Prywatność strażnika: AI_MODE

Strażnik musi widzieć domeny, aby wykrywać DGA i beaconing, co koliduje
z obietnicą prywatności. `AI_MODE` jawnie określa ten kompromis:

| Tryb | Co opuszcza maszynę | Wykrywanie | Zalecane użycie |
|---|---|---|---|
| `off` | Nic | Lokalne heurystyki | Maksymalna prywatność |
| `local` | Nic (model pod `127.0.0.1:11434`) | Lokalny model | Przy wystarczającym GPU/RAM |
| `aggregate` *(domyślny)* | Skrót z solą + entropia, długość i TLD | Średnie | Codzienne użycie |
| `full` | Pełna domena do Gemini | Wysokie | Debugowanie |

## 🧪 Weryfikacja

```powershell
# Full suite (requires administrator)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Sentinel unit tests (no network, no admin, no credentials)
node --test tests/

# Configuration invariants (YAML + privacy guarantees)
python tools/validate_fortress_config.py
```

> **Weryfikacja 2026-11-28:** naprawiono sygnał heartbeat/ACL watchdoga, dostęp do manifestu,
> oczekujący element NetBIOS oraz niezawodność testów DNS. Wynik końcowy:
> **23/23**. Pełny raport, przyczyny źródłowe oraz ograniczenia DNS znajdują się w
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.pl.md).
>
> Przy obecnych regułach antywyciekowych automatyczny DNS (DHCP) nie rozwiązuje nazw;
> stanem funkcjonalnym jest `127.0.0.1`, a failsafe utrzymuje go w tym miejscu. Nie wyłączaj
> failsafe ani nie otwieraj portu 53 bez wcześniejszego przeglądu modelu zagrożeń.

## 🆘 Jeśli coś zawiedzie

1. **Brak Internetu po wprowadzeniu zmiany**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Brak jakiegokolwiek rozwiązywania nazw**: sprawdź `failsafe.log`; tryb awaryjny pozostawia włączony publiczny DNS.
3. **Wycofaj wszystkie zmiany**: `scripts\uninstall_fortress.ps1` (zachowuje dane, chyba że użyjesz `-RemoveData`).
4. Pełny przewodnik znajduje się w [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.pl.md).

## 📚 Dokumentacja

| Dokument | Zawartość |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.pl.md) | Instalacja od podstaw dla początkujących |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.pl.md) | Home/Pro/Education/Enterprise, moduły i Ethernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.pl.md) | Projekt i przepływ danych |
| [docs/LIMITS.en.md](docs/LIMITS.pl.md) | Przed czym twierdza NIE chroni |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.pl.md) | Model zagrożeń |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.pl.md) | Typowe awarie i ich naprawa |
| [docs/ANALYZER.en.md](docs/ANALYZER.pl.md) | Analizator czasu rzeczywistego i naprawy |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.pl.md) | Pełny plan rozwoju architektury (`2.2.1 → 5.0.0`) z kryteriami wyjścia |
| [docs/LINUX.en.md](docs/LINUX.pl.md) | Profil Linux/Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pl.md) | Natywna integracja Snort 2.9.x Win64 IDS, reguły lokalne, alerty Tor/`ntfy`, weryfikacja 1-kliknięciem i wycofanie zmian |

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
