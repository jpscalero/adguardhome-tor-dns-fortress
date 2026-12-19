# 🛡️ AdGuard Home + Tor DNS Forteca Prywatności

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **zaczyna się od:** jeśli pierwszy raz, należy użyć [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): pobierz AdGuard Home, Tor i GoodbyeDPI z SHA- 256 sprawdzić, utworzyć użytkownika Panelu bez wyświetlania haseł w linii poleceń i stosować fortecę w jednym kroku. Wytyczne: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.pl.md).

> **Aktualna wersja: 2.2.10**- zamknięcie kontroli: fix `asistente-adguard.ps1` (Hasło panelu zostało zapisane puste w `PANEL-CREDENCIALES.txt` i teraz to jest jasne z pamięci po `icacls` sprawdzone), ważne ACL pliku czasu `.curlcfg` z `snort-notify.ps1` z rzeczywistymi ASI (`S-1-5-32-544` oraz `S-1-5-18` / `S-1-5-19`) i wyłącza `node_modules` / `dist` w `lint:ps` i PSSA, dodaje interaktywną pauzę do `test_fortress.ps1` Harden. `check-i18n.py` i w pełni tłumaczenie dokumentacji i Wiki**12 języków**. Zachowuje 2.2.9 (zgłoszenie nie powiodło się, instalator SHA- 256 / Authenticode, tolerancja, 55 zasad i mutax Snort).

> [!IMPORTANT]
> **Dwa niezależne wydania.**DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) jest publikowany w tym repozytorium.**Idy chrupkie**posiada własne repozytorium i wydanie: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort działa**Tylko**(autonomiczny, bez AdGuard / Tor / GoodbyeDPI) lub**z Twierdzą** (zw ntfy przez Tor). Tryb jest automatycznie wykrywany. Tutaj Snort pozostaje zintegrowany z `INSTALAR-TODO.cmd` i z uwolnieniem Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Maksymalna prywatność i architektura antycenzuralna dla systemu Windows 11 / 10:**
> Lokalny serwer DNS **AdGuard Home**Ultraopancerzone, 100% kierowane przez**Tor SOCKS5**uchylanie się od płacenia podatków**GoodbyeDPI**, sentinel**W czasie rzeczywistym**,**wody morskiej**oraz**autoreadable pies zegarek**.

> [!TIP]
> 🔰 **nigdy nie używałeś GitHub lub PowerShell?**
>
> Podążaj za **[Łatwy przewodnik instalacyjny dla początkujących](docs/INSTALACION-FACIL.pl.md)**.
> Pobierz ZIP, odkupić je gdziekolwiek i dwukrotnie kliknij
> `INSTALAR-TODO.cmd`. Pobierz AdGuard Home, Tor i GoodbyeDPI, stwórz użytkownika
> z panelu i zostawić wszystko działa. Snort jest opcjonalny. Nie musisz wiedzieć.
> program.

---

## Diagram architektury 🏛️

> 📖 *Dla szczegółowego modelu zagrożenia i formalnego projektu bezpieczeństwa, sprawdź z [docs/ARCHITECTURE.md](docs/ARCHITECTURE.pl.md) i [Wiki Official](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Lokalny host (Windows 11)"]
        Browser["🌐 Przeglądarka (Brave / Chrome / Firefox)"]
        Decoy["🎲 Szum DNS wabika (decoy_dns.js)"]
        Apps["📦 Aplikacje systemowe"]

        Browser -->|Zapytanie UDP/TCP 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter ruchu wabika 20-55 s| AGH
        Apps -->|Zapytanie UDP/TCP 0 ms| AGH

        subgraph LocalDefense ["🧠 Lokalne moduły obrony"]
            Centinela["🤖 Strażnik AI (ai_dns_guard.js)<br/>• Entropia DGA Shannona<br/>• Wykrywanie beaconów C2<br/>• Wstrzykiwanie reguł NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Skanowanie Nmap, SSH, RDP<br/>• Wycieki DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Samonaprawiający watchdog (watchdog.ps1)<br/>• Monitor usług (Tor, AGH, GDPI, SnortIDS)<br/>• Arbitraż portu 53"]
            Cache["⚡ Optymistyczny cache RAM<br/>• 32 MB RAM (~100 tys. wpisów)<br/>• Optymistyczny TTL 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitoruje i naprawia automatycznie| AGH
        Watchdog -.->|Monitoruje i naprawia automatycznie| TorProxy
        Watchdog -.->|Monitoruje i naprawia automatycznie| GDPI
        Watchdog -.->|Monitoruje i naprawia automatycznie| Snort
        Snort -->|Powiadomienia DPAPI przez SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Warstwa antyinspekcji (przestrzeń jądra)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• Segmentacja TCP pakietów SNI<br/>• Fałszywy nagłówek Host<br/>• Zaciemnianie SNI"]
    end

    subgraph AnonymityLayer ["🧅 Warstwa anonimizacji (sieć Tor)"]
        DoHBridge["🔌 Most DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Brama Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Natywny resolver DNS Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Sieć zewnętrzna (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 główny + zapasowy Cloudflare przez Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + zweryfikowany DNSSEC"]
        OnionNet["🧅 Sieć Tor (usługi ukryte .onion)"]
    end

    AGH -->|Pętla DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Zapytania .onion| OnionDNS
    TorProxy -->|Zaszyfrowany tunel 3 przeskoków| Resolvers
    OnionDNS --> OnionNet
```

---

## Główne cechy ✨

| Moduł | Funkcja i korzyści |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 Integral** | AdGuard Home nie rozmawia z Internetem: używać DNSPort Tor `127.0.0.1:5350` (zalecany) lub lokalnego mostu `127.0.0.1:5336` jako źródła. Twój IPA nie widzi domen ani rozwiązania. |
| **📈 Analizator czasu rzeczywistego** | `fortress-analyzer.ps1` sprawdza usługi każdej minuty, DNS UDP / TCP, Tor, adaptery, zasady antyescape, CPU / RAM / dysk i bezpośrednie przecieki. Reformuje usługi, DNS, firewall i upstream po dwóch błędów Reboot AdGuard. Stan na `data/analyzer-state.json` i wydarzenia w `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare przy użyciu Tor** | Most wykorzystuje podstawowy Quad9 (`9.9.9.9` / `149.112.112.112`) z oparciem Cloudflare (`1.1.1.1` / `1.0.0.1`), z ważnym certyfikatem TLS, dodaje *EDNS0 do nawierzchni* RFC 8467 i przesyła bit DO (konfigurowalny z `DOH_UPSTREAMS`). |
| **⚡ Optimist Caché** | 32 MB RAM dla ponad 100 000 domen. Chwilowe odpowiedzi w 0 ms dla powtarzających się domen, odświeżające w tle bez latencji użytkownika. |
| **🛡️ DPI (GoodbyeDPI)** | Segmentacja poziomu bezpieczeństwa pakietów TCP i wycieku SNI w celu uniknięcia rządowych firewalli, głębokiego monitorowania IPS i cenzury. |
| **🛠️ natywny port rozwiązań 53 Windows 11** | Zawiera skrypt arbitrażowy, który neutralizuje porwanie `0.0.0.0:53 UDP` przez usługę `SharedAccess` (Domyślny przełącznik ICS / Hyper- V). |
| **🤖 Sentinel AI w czasie rzeczywistym** | Skrypt Node.js, który analizuje dziennik zapytań na żywo, oblicza entropię Shannon (wykrywanie złośliwego oprogramowania DGA) i monitoruje regularne nadajniki C2. |
| **🎲 Seat Traffic Generator (Decoy)** | Wprowadzić statystyczny szum i losowe konsultacje jitter do neutralnych i naukowych stron, aby przerwać profil nawyków przeglądania. |
| **🐕 Zgłasza się następujące informacje:** | Usługa monitoringu tła monitorująca status Tor, AdGuard Home i GoodbyeDPI i automatycznie inicjująca je z niepowodzeniem. |
| **🌱 Solicitor (Unbound)** | Profil `privacy`: ustępuje od początku z lokalnej walidacji DNSSEC, bez przekazania do Quad9 / Cloudflare. Żadna ze stron trzecich nie widzi struktury konsultacji. |
| **🔐 antymanipulacyjna płyta** | Read- only ACL, automatyczne odzyskiwanie usług, pies z powtarzaniem co 5 min, oglądać co 10 min i SHA256 znak skryptów. |
|  **🕵️ prywatność przeglądarki**  | Firefox z jednolitym odciskiem palca (strefa czasowa UTC, język en- US) i izolowane ciasteczka Chrome / Edge bez plików cookie firm trzecich lub bezpośrednie WebRTC. |
| **🔗 Lokalne protokoły** | Dezaktywuje LLMNR, NetBIOS o TCP / IP, WPAD i SMBv1 (serwer i klient), zamykając zatrucie nazwą i przenoszenie NTLM w sieci LAN. Odwracalne z `-Undo`. |
| **🪟 Okna** Edytuj profile | Wykrywa Home, Pro, Edukacja lub Przedsiębiorczość i stosuje tylko twardnienie, które ta edycja wspiera bez złamania rdzenia DNS / Tor. |
| **🔎 Snort 2.9.x Win64 IDS (opcjonalne)**| bierny monitoring sieci `C:\Snort` tor Npcap współistniejący z WinDivert (`scripts/setup-snort.ps1`),**55 lokalnych zasad** (`config/local.rules`), pchnięcie `ntfy` z końcówką przy użyciu Tor (`scripts/snort-notify.ps1`), menedżer konsoli (`GESTOR_SNORT.cmd`), 1 kliknięcie (`COMPROBAR_SNORT.cmd`) i Reversion (`revert_snort.ps1`). Również jako niezależny projekt i wydanie: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (autonomiczne i wspólne). |

---

## 🪟 Edycja kompatybilności systemu Windows i Ethernet

Instalator wykrywa rzeczywistą edycję systemu i dostosowuje twardnienie:

| Edycja | Profil | Co dodać do rdzenia |
|---|---|---|
| **Spis treści** | Podstawowe | Tylko DNS / Tor / firewall / failure / watch dog core. |
| **Pro** | Zaawansowane | Firewall Registry, DNS Customer Registry, Defer Audit (ASR / NP / CFA), App Control, BitLocker i Hyper- V / Sandbox podczas czytania. |
| **Edukacja** | Edukacja | Wszystko o Pro plus AppLocker, Creative Guard i Application Guard w czytaniu. |
| **Enterprise** | Przedsiębiorstwo | Wszystko o edukacji i `edition-hardening.report.json` Raport skonsolidowany. |

Rzeczywiste polecenie wydania: komputer domowy nie może uruchamiać modułów Pro,
Edukacja lub Przedsiębiorczość i Pro nie mogą prowadzić edukacji / Przedsiębiorczość, lub
nawet zmuszanie `-Edition` ręcznie (cięcia profilu i ostrzega).

**Pracujesz dla Ethernet i WiFi?** Tak. Instalator i Fixsecurity fix
IPv4 `127.0.0.1` dla wszystkich adapterów nonloopback z IP, w tym WiFi,
wirtualne i niepołączone. IPv6 `::1` stosuje się również, gdy stos IPv6 jest
autoryzowany w tej drużynie jest wyłączony przez politykę
(`DisabledComponents=255`), więc nie ma adresu IPv6 do skonfigurowania i nie
Ten protokół przecieka. Bloki zapory przez port (nie przez interfejs) i
AdGuard / Tor słuchać w pętli. Sprawdzić przypadki specjalne
jako VPN, które narzucają swoje DNS, IPv6 - tylko sieci lub portale wewnętrzne. Matryca
kompletne, sprawdź polecenia i te przypadki są w
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.pl.md)** i zmiana DNS
IPv4 / IPv6 w **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.pl.md)**.

---

## Szybkie wdrażanie 🚀 (1- Click)

> 🔰 **To twój pierwszy raz?**Stosowanie**[Łatwy przewodnik instalacyjny](docs/INSTALACION-FACIL.pl.md)**.
> Pobierz ZIP, odkupić je gdziekolwiek i dwukrotnie kliknij
> `INSTALAR-TODO.cmd`. Instalator pobiera AdGuard Home, Tor i GoodbyeDPI,
> tworzyć użytkownika Panela i pozostawić wszystko działa. Snort jest opcjonalny.

### Instalacja na etapie (zalecane, Windows)

1. Pobierz repozytorium **Kod → Pobierz ZIP** i odkupić.
2. Kliknij dwukrotnie `INSTALAR-TODO.cmd` i zaakceptować zawiadomienie Windows.
3. Czekaj. Na końcu zobaczysz Panel, użytkownika `admin` i ścieżkę pliku
z hasłem (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

Instalator pobiera programy ze swoich oficjalnych stron, zakończyć swoje
AdGuard Home Asystent API (bez przeglądarki) i zapytaj, czy chcesz Snort.
Hasło nigdy nie jest zapisane w dziennikach instalacji.

### Instalacja ręczna (zaawansowana)

1. Zainstaluj AdGuard Home w `C:\AdGuardHome` i utwórz swojego użytkownika jako asystenta.
2. Rozpocząć Tor na `C:\Tor` i opcjonalnie GoodbyeDPI na `C:\GoodbyeDPI`.
3. Kliknij dwukrotnie `INSTALAR.cmd` i postępuj zgodnie z instrukcjami.

Aby sprawdzić stan w każdej chwili, kliknij dwukrotnie `COMPROBAR.cmd`.
Aby cofnąć zmiany, kliknij dwukrotnie `DESINSTALAR.cmd`.

### Wymóg
1. **Windows 11 lub 10 (64- bit)** z PowerShell 5.1 lub PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) zainstalowany lub zdekompilowany w `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) zainstalowany jako usługa (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) zainstalowany jako usługa (`service_install_russia_blacklist.cmd` lub podobne).
5. [Node.js](https://nodejs.org/) (nieobowiązkowe, ale zalecane dla SI Sentinel i Fancy Traffic).

### Instalacja automatyczna

> **Na nowy** komputer, wykorzystanie `INSTALAR.cmd` (lub łatwy przewodnik): ten instalator
> zaawansowany zakłada, że AdGuard Home ma już administratora utworzonego na jego
> Asystent i nie generuje hasła hash samodzielnie.

Otwórz PowerShell konsola jako **Administrator** i uruchomić:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Instalator:
* Neutralizuje porto 53 porwanie w systemie Windows 11.
* Przypisz AdGuard Home wyłącznie `127.0.0.1:53` (i `::1:53`, jeśli IPv6 jest włączona).
* Kopiuj szablon konfiguracyjny ekranowany `AdGuardHome.template.yaml`, jeśli nie istnieje poprzednia konfiguracja.
* Konfiguracja wszystkich adapterów nonloopback z IP na `127.0.0.1` dodaj `::1` tylko wtedy, gdy sterta IPv6 jest aktywowana.
* Wykrywa Windows Home / Pro / Education / Enterprise i stosuje twardnienie, które pozwala na każdy problem.
* Zastosuj wybrany profil DNS (`-Profile tor|speed|censorship|privacy`) `tor` wyszukuje mostek DoH / Tor i `privacy` rozstawia ponownie Unbound.
* Unifikacja odcisków palców przeglądarki i wyodrębnienie plików cookie (`harden-browser-privacy.ps1`).
* Dopasowuje LLMNR, NetBIOS do TCP / IP, WPAD i SMBv1 (`harden-network-protocols.ps1`).
* Skrypty Blinda, usługi i zadania antymanipulacyjne (`protect-fortress.ps1`).
* Przeszukuje Watchdoga powtarzając raz na 5 minut, jego analizator co minutę i jego opiekun co 10 minut.
* Uruchomiono 28 pakiet monitorujący (i opcjonalnie integruje identyfikatory Snort z `-IncludeSnort` lub `scripts\setup-snort.ps1`).

Własny profil rekursywny (opcjonalny, zalecany dla maksymalnej prywatności):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Instalator akceptuje również `-Profile tor|speed|privacy|censorship` jeśli wybierzesz
`privacy` bez Unbound, należy powiadomić i stosować `tor`.

---

## Monitorowanie i diagnoza 🧪

Aby sprawdzić w każdej chwili, że twierdza funkcjonuje w 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Oczekiwane wyjście:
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
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

Aby sprawdzić również **Snort IDS** 1 kliknięcie: `COMPROBAR_SNORT.cmd` (lub `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Zarządzanie Snortem z menu z przewodnikiem (status, wpisy, zasady, konfiguracja, weryfikacja, obsługa, rotacja, powiadomienia, integralność, sprawozdanie i zadania): `GESTOR_SNORT.cmd` (lub `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Aby niezależnie sprawdzić (bez polegania tylko na własnych skryptach), że nie ma przecieków, symulowane bloki lub pamięci podręcznej - negatywne testy przeciwko `8.8.8.8` / `853`, DNSSEC złamane `dnssec-failed.org`, rzeczywiste wyjście IP Tor, `alert.ids` na żywo i SHA- 256 integralność -, sprawdź [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.pl.md).

---

## 📈 Analizator czasu rzeczywistego

Instalator rejestruje `AdGuardHome_Fortress_Analyzer`, który prowadzi cykl
Co minutę. Analizator sprawdza usługi `AdGuardHome`, `tor` i
`GoodbyeDPI`, faktyczny DNS UDP i TCP, DNSPort 5350, tylko most 5336
Jeśli YAML ich używa, adaptery, zasady antyprzecieku, rytm serca, CPU,
RAM i dysk. Jeśli coś zawiedzie, uruchom usługi, ponownie zastosuj `127.0.0.1`,
Reaktywuje zasady i, jeśli ustawiony most nie odpowiada, ale 5350 tak, zmienia
Do `127.0.0.1:5350`. Po dwóch awarii DNS ponownie uruchamia AdGuard
chłodzenie.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Wpisy są rejestrowane w `data/analyzer-events.jsonl` i `analyzer.log`.
opcjonalnie (opt- in) można włączyć zewnętrzne ostrzeżenia za pomocą `ntfy` lub Telegram.
Szczegóły i granice w [docs/ANALYZER.md](docs/ANALYZER.pl.md).

## 🔎 Aktualności z 2.2.4 - instalacja na etapie dla początkujących

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: dwukrotnie kliknij pobrać AdGuard Home, Tor Expert Bundle i GoodbyeDPI z ich oficjalnych stron, zakończyć AdGuard Home API Wizard, zastosować fortecę, zainstalować usługi i sprawdzić wynik. Snort jest opcjonalna i zastanawia się nad końcem.
- **Automatyczne pobieranie i zapisywanie (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: pobrać i usunąć składniki z postaci idemotive (`-SoloLista`, `-Force`) i utworzyć użytkownika i hasło Panelu przez `/control/install/configure`bez przeglądarki.
- **Hasło na zewnątrz** dzienniki: `instalar-todo.log` nie zawiera już hasła Panelu. Jest przechowywany tylko w `C:\AdGuardHome\PANEL-CREDENCIALES.txt` oraz `config\.env`.
- **`LEEME-PRIMERO.txt`** z 4 etapami montażu wewnątrz pakietu.

## Wiadomości 🔎 z 2.2.8 - `test_fortress.ps1` bez administratora

- **Badanie autoelewacji (`scripts/test_fortress.ps1`)**: jeśli nie jest uruchomiony jako Administrator, jest ponownie zwolniony do wysokiego okna z UAC (`-NoExit` aby zachować wynik) i kończy się kodem 1. w przypadku anulowania UAC, wyjaśnij jak go uruchomić (`COMPROBAR.cmd` lub PowerShell).
- **Bez fałszu** pozwolenie: wcześniej, `C:\AdGuardHome`ACL sprowokowało "Odrzucony dostęp" przy kontrolach 14, 16, 20, 21 i 23 (21 / 28), nawet jeśli sprzęt był prawidłowy. Sprawdź 16 zastosowań `$env:FORTRESS_DIR` (domyślnie `C:\AdGuardHome`) oraz `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Sprawdź**: `test_fortress.ps1` 28 / 28 w wysokości, `integrity-check.ps1 -Verify` 49 niezmienionych plików i kolektora regenerowanego (`-Create`). Szczegóły `CHANGELOG.md` oraz `AUDITORIA.md` H8.

## 🔎 Aktualności z 2.2.7 - Silniejszy Snort i kompletny menedżer

- **55 lokalnych zasad (`config/local.rules`, `extras/snort/local.rules`)**: 23 nowe zasady (`SID 1000090` - `1000112`) wobec siły brutto SSH / RDP, skanerów ICMP i powodzi, zdalnych z zewnątrz sieci LAN, Telnet / FTP / SMB / RDP / VNC / SSDP do Internetu, portów Backdoor / C2 (`1337, 4444, 4445, 6667, 31337`), wysokiej eksfiltracji ICMP, czynników użytkowych (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) i obciążeń downloads `.exe` / `.ps1` / `.bat` przez HTTP.
- **Mniej fałszywie dodatni**: `HOME_NET` zawiera lokalny multicast `224.0.0.0/4`. LAN SSDP / UPnP (`239.255.255.250:1900`) przestaje oznaczać `1000100`. Wszystkie nowe DII posiadają `event_filter` ze względu na pochodzenie (60 lub 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: program konsoli z 12 opcjami (status, alarmy, zasady i wyszukiwanie według SID, konfiguracja, weryfikacja, serwis, rotacja, ntfy powiadomienia, integralność, pełne sprawozdanie, zadania i szczegółowa pomoc) oraz `-Opcion N` tryb bezpośredni do automatyzacji.
- **sprawdzone na gorąco**: `snort -T` z 55 zasad, rzeczywiste strzelanie `1000090`, `1000101`, `1000105` oraz `1000110`, testowanego kierownika i `verify_snort.ps1` 28 / 28.

## 🔎 Aktualności z 2.2.3 - Snort 2.9.x Win64 IDS rodzimy

- **Automated (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x skonfigurować Win64 w trybie pasywnym na fizyczny adapter LAN poprzez**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), współistniejący z `WinDivert` (GoodbyeDPI) bez ingerencji w port `53`.
- **27 lokalnych zasad (`SID 1000001` - `1000081`)**: wykrywają monitorowane domeny, pingi CRI w LAN, skany Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) i RDP (`:3389`), DNS / DoT poza ADGuard / Tor ruchu mDNS / LLMNR / NBT-NS i atakuje WPAD.
- Utrzymująca się obsługa **, pchnij DPAPI / Tor i obrót (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: Usługa NSSM `SnortIDS`, automatyczne monitorowanie w Watchdog, `alert.ids` rotacyjny i `ntfy` informacji z DPAPI szyfrem przez Tor SOCKS5 (`127.0.0.1:9050`) z *ograniczenia* i wewnętrznych IP sanitarizacji.
- **Sprawdzanie i czyszczenie wersji 1- kliknij**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) oraz `revert_snort.ps1`. Kompletny przewodnik po [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pl.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Nowy 2.2.0 - Łańcuch kryptograficzny i dostaw

- **Most DoH / Tor bez druku + *EDNS0 bruk* (`scripts/doh-tor-bridge.js`)**: usuwa unikalny `User-Agent`, wypełnia pakiety DNS 128 bajtów (RFC 8467) i obraca SOCKS5 obwody co 10 minut z `IsolateSOCKSAuth`.
- **Control `9051` uwierzytelniony (`CookieAuthentication 1`)**: blokowanie lokalnych nieuprzywilejowanych zapytań do Tor podczas gdy `watchdog.ps1` i `tor-bridges.ps1` automatycznie uwierzytelniają przez cookie / hasło.
- **Przeciw bypassowi DoQ (`853/UDP`) i publicznie DoH (`443`)**: skoordynowane zasady w systemie Windows Firewall i `nftables` (i tymczasowo wyłączone przez `failsafe-dns.ps1` w nagłych przypadkach).
- **`.env` Tajemnice z Windows DPAPI (`scripts/protect-env-secrets.ps1`)** oraz `ai_dns_guard.js` konsultacje z Gemini prowadzone przez Tor SOCKS5 (`AI_USE_TOR=1`, *nieskuteczne - zamknięte*).
- Integralność **Authenticode + CI /**release pancerny: podpisywanie walidacji w krytycznych bilardach, działania ustalone przez niezmienne SHA,**CodeQL**JS i**SLSA Provenance** w wydaniach.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## Wiadomości 🛡️ z 2.1.0 - Wczytywanie sieci i tor

- **Pomoc dla Puente Tor (`scripts/tor-bridges.ps1`)**: wykrywa blok Tor
`ControlPort 9051` (idempower migration with `-EnsureControl`) lub nieprawidłowości
i stosowanie `snowflake` lub `obfs4` po walidacji
Kopie `tor.exe --verify-config` i `.bak-bridges-*`. Odwracalne z `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** zweryfikowane: Badanie
rozdzielczość i DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` i
`127.0.0.1:5335` przed zmianą popytu `UPSTREAM_ROTATION=1` w
`config/.env` (zadanie dzienne `AdGuardHome_Fortress_UpstreamRotate` w 04:00
Ważne bez zmian YAML + `--check-config` i automatycznie resetować jeśli nie powiodło się
po sprawdzeniu portu 53.
- **Opt- in zewnętrzny (`scripts/fortress-alerts.ps1`)**: o `ntfy`
(`https://` lub `http://127.0.0.1` / `localhost`) lub Telegram (TLS 1.2 +), jeżeli
Gazociąg się zawali, albo Hairsafe trafi w stan zagrożenia. Wyślij sprzęt, poziom,
kod, ustawić wiadomość i czas UTC (nigdy domeny lub zapytań) z
`ALERT_MIN_INTERVAL` częstotliwość.
- **Przeciek przeciw Linuksowi `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` z Tor Numeryczny UID (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` i `--status`.

Opcjonalne klucze dodawane do `config/.env` (automatycznie migrowane przez
instalator bez nadpisywania istniejących wartości): `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` i `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## Znane zagrożenia i granice operacyjne ⚠️

Przed umieszczeniem twierdzy w środowisku produkcyjnym lub w codziennych playstacjach należy uwzględnić następujące aspekty techniczne:

1. **Wpływ GoodbyeDPI / WinDivert w sprawie antycheatów i EDR**:
   - GoodbyeDPI używa sterownika filtrującego [WinDivert](https://reqrypt.org/windivert.html).
   - Niektóre nowoczesne systemy antypułapki gry wideo (np. *Vandard Przewodniczący*, *Easy Anti- Cheat*, *BattlEye*) lub rozwiązania firmy EDR mogą wykryć obecność lub wstrzyknięcie WinDivert pakiety jako nieprawidłowa działalność lub haki konfliktu. Jeśli wystąpią niezgodności, można wstrzymać lub odblokować GoodbyeDPI usługa bez wpływu na miejscową rozdzielczość DNS przez Tor.
2. **Początkowy czas trwania rozdzielczości DNS wg Tor**:
   - Konsultacje DNS przechodzące przez trzy przeskoki sieci Tor doświadczają typowego opóźnienia pomiędzy **200 ms i 800 ms** podczas pierwszej konsultacji (cache miss).
   - Niemniej jednak, z **Caché Optimist w RAM**(32 MB / 100,000 + logi), po wspólnych konsultacji domen są natychmiast rozwiązywane na**0 ms**, orzeźwiające w tle bez karania doświadczenia użytkownika przeglądania.
3. **TLDS wysokiego ryzyka (`.zip`, `.mov`itd.)** blokada prewencyjna:
   - Domyślne bloki konfiguracyjne wykorzystujące domeny TLDS często związane z plikiem phying i rozszerzeniem plików susaving (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream` itp.). Jeśli musisz mieć dostęp do jakiejś legalnej strony korporacyjnej pod tymi TLD, możesz dodać zasadę wyjątku do `Filtros -> Reglas personalizadas` na AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **Sieci uniwersyteckie i korporacyjne, portale wewnętrzne i VPN**:
   - W kampusie lub firmach, Suicurity widzi port lokalny `127.0.0.1:53` żywy i utrzymuje port poza `53` zablokowany podczas *Split- DNS* lub *Kill- Switch* z WFP i `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Zobacz szczegółowe diagnozy i jak żyć lub zatrzymać się z [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.pl.md#wykorzystanie-na-uniwersytetach-miejscach-pracy-i-z-vpn) czysto.

---

## 📁 Struktura repozytorium

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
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

## 📚 Wiki Oficjalna i kompletna dokumentacja

Pełna dokumentacja techniczna dostępna jest na **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officer**:

* 📖 **[Kompleksowy Podręcznik Master Fortaleza (wikiadcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Filozofia, model zagrożenia, diagramy i pełna konfiguracja.
* 🏛️ **[Architektura i przepływ danych](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Schemat sekwencji czasowej, RAM optymistyczny cache i cykl pakietów.
* 🔒 **[kryptografia DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Łańcuch zaufania (KSK / ZSK / RSIG) i neutralizacja porwania przez dostawców usług internetowych.
* 🛠️ **[Ostateczny port 53 rozwiązanie w Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` inverse engineering, `IcsDnsEnabled` use and socket disordisation.
* 🤖 **[Sentinel AI i Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Algorytm Entropii Shannon dla DGA, nadajników C2 i przypadkowego jittera (20- 55).
* 🎯 **[Realty Lists i federalnych](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Katalog aktywnych list, zaawansowanych składni i dynamicznych kanałów (URLhaus / ThreateFox).
* 🌐 **[Navigation and](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Szyfrowany Klient Hello (ECH), dezaktywacja LLMNR, NetBIOS i WPAD w systemie Windows.
* 🔎 **[Snort 2.9.x IDS Native to Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Pasywna integracja z Npcap i WinDivert, 55 lokalnych zasad, menedżer konsoli, alarmy `ntfy` za pomocą Tor i rewersja.
* 📡 **[Integracja z urządzeniami Router i Mobile](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Ochrona całej sieci LAN (inteligentne telewizory, telefony komórkowe, konsole) i mobilne VPN (WireGuard / Tailscale).
* ⚡ **[Wartości odniesienia i badania wydajności](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Pożyczka w 0 ms z optymistycznym cache, wpływ pamięci (< 180 MB) i skrypty testowe.
* 🚨 **[Odzysk operacyjny i awaryjny](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Procedury konserwacyjne, rotacja Tor i podręczniki z incydentem.
* 🏫 **[University Networks, VPN i](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connecting Cortes: Kompletna diagnoza kampusu (*eduram*), portale wewnętrzne, VPN + DNS i inne cięcia sieciowe.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 niezależnych i destrukcyjnych testów, aby udowodnić, że cała ochrona rzeczywiście działa.

---

## 💚 Projekt wsparcia (rewolucja)

Projekt jest i będzie nadal otwarty na licencji MIT. Jeśli to zależy od ciebie
przydatne, można dać bezpośrednio na moje konto Revolut, bez sklepów, licencji
oraz zamówień za pomocą środków:

**https://revolut.me/jpscalero**

GitHub Sponsor **Przycisk** wykorzystuje link podany w
[`.github/FUNDING.yml`](.github/FUNDING.yml). Bez wybiegu, bez wózka,
lub informacje o kliencie: Darowizna jest w Revolut, a to repozytorium nie jest
Nic nie dostanie.

## Oficjalne kanały 🧭 (wszystkie w GitHub)

| Co? | Gdzie |
|---|---|
| Kod i dokumentacja | To repozytorium i [`docs/`](docs/) |
| Ładunki | [Reakcje](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Wsparcie wspólnotowe | [Kwestie](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Dotacje | [Rewolta](https://revolut.me/jpscalero) |

Brak zewnętrznej strony internetowej: pokrycie, dokumentacja techniczna i rozwój
Mieszkają w Readme, `docs/` i wydania GitHuba.

## 👤 Autor
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Licencja i polityka
* **Licencja:** Licencja MIT. Patrz [LICENCJA](LICENSE) więcej szczegółów.
* **Historia** Zmiany: Sprawdź [CHANGELOG.md](CHANGELOG.pl.md).
* **Bezpieczeństwa i** Sprawozdawczość: Sprawdź [SECURITY.md](SECURITY.pl.md).
* **Przewodnik po składkach**: Sprawdź [CONTRIBUTING.md](CONTRIBUTING.pl.md).

---

## Status i fazy projektu 🧭

| Faza | Zawartość | Państwo |
|---|---|---|
| 1. Profesjonalizacja | Rzeczywiste CI (PowerShell, Node, config, secrets, docs), wydania i wzory PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Korekty produkcji | Bezpieczny w sieci, `config/.env` ACL, węzeł przenośny SHA256, dzbanek `.cmd` / `.vbs` i bez pętli | ✅ |
| 3. Prywatność i hartowanie | `AI_MODE`, izolacja toru, Firewall 853 / mDNS, przeglądarka DoH, Suite z 27 testów | ✅ |
| 4. Działanie | Uninstaller z rollback, testy niesieciowe, `-DryRun` u instalatora, Profil Docker / Linux + `nftables` | ✅ |
| 5. Niezależność i ochrona | Unbound rekursywne, profile DNS, sprawdzona rotacja, mosty Tor, alarmy optyczne, warstwa antymanipulacyjna i integralność SHA256 | ✅ |

## 🔒 Prywatność Sentinel: Tryb AI _

Strażnik musi zobaczyć domeny do wykrywania DGA i bicia, a to jest złe z
Obietnica prywatności. `AI_MODE` wyraźnie zobowiązuje się:

| Tryb | Co to za sprzęt? | Wykrywanie | Zalecane stosowanie |
|---|---|---|---|
| `off` | Nic. | Miejscowa heurystyka | Maksymalna prywatność |
| `local` | Nic (model w `127.0.0.1:11434`) | Model lokalny | z wystarczającym GpU / RAM |
| `aggregate` *(domyślnie)* | Hash z solą + entropia, długość i TLD | Średnia | Stosowanie raz na dobę |
| `full` | Pełna domena do Gemini | Wysoki | Degeneracja |

## Weryfikacja 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Weryfikacja 2026- 11- 28:** zostało skorygowane bicie serca / ACL psa obserwatora,
> dostęp do kolektora, wybitnych NetBIOS i wzmocnienie testów DNS.
> Wynik końcowy: **23 / 23**. Pełny raport, przyczyny i granice DNS
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.pl.md).
>
> Z dzisiejszych zasad anty-escape, DNS nie rozwiązuje i
> status funkcjonalny jest `127.0.0.1`, a zabezpieczenie zachowuje go. Nie wyłączać
> Bezpieczny lub otwarty port 53 bez zmiany modelu zagrożenia.

## 🆘 Jeśli coś zawiedzie

1. **Bez Internetu po** zmiana: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Bez ogólnej rezolucji**: Przegląd `failsafe.log` tryb awaryjny upublicznia DNS.
3. **Powrót do całkowicie**: `scripts\uninstall_fortress.ps1` (zachowuje dane z wyjątkiem `-RemoveData`).
4. Kompletny przewodnik po [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.pl.md).

## Dokumentacja 📚

| Dokument | Zawartość |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.pl.md) | Instalacja od zera dla początkujących |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.pl.md) | Strona główna / Pro / Edukacja / Przedsiębiorczość, moduły i Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.pl.md) | Projektowanie i przepływ danych |
| [docs/LIMITS.md](docs/LIMITS.pl.md) | Co NIE chroni twierdzy |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.pl.md) | Model zagrożenia |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.pl.md) | Typowe wyzwania i rozwiązanie |
| [docs/ANALYZER.md](docs/ANALYZER.pl.md) | Analizator czasu rzeczywistego i naprawy |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.pl.md) | Pełna architektura Plan działania (`2.2.1 → 5.0.0`) z kryteriami wyjściowymi |
| [docs/LINUX.md](docs/LINUX.pl.md) | Profil Linux / Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.pl.md) | Naturalna integracja Snort 2.9.x Win64 IDS, lokalne zasady, Tor / `ntfy` alerty, 1-kliknięcie check i rewersja |
