# Natywna integracja Snort 2.9.x IDS w systemie Windows 11 („The Fortress”)

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Status:** Zweryfikowana i działająca integracja w pasywnym trybie IDS w systemie Windows 11 Pro, bez zakłócania pracy AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) ani GoodbyeDPI (`WinDivert64.sys`).

---

## 1. Wdrożone wersje i komponenty

| Komponent | Zweryfikowana wersja / kompilacja | Ścieżka / usługa |
| :--- | :--- | :--- |
| **System operacyjny** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Host Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Usługa `GoodbyeDPI` (`Running`, współistnieje z `npcap`) |
| **AdGuard Home** | Nasłuchuje wyłącznie na `127.0.0.1:53` oraz `::1:53` (TCP/UDP) | Usługa `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | Usługa `tor` (`Running`) |

---

## 2. Mapa ścieżek, usług i zaplanowanych zadań

### Pliki repozytorium

- **Instalator i integrator Snort:** `scripts/setup-snort.ps1` (automatycznie wykrywa aktywny adapter LAN, podsieć, lokalny adres IP, bramę oraz ścieżkę NPF; obsługuje `-DryRun` i `-Undo`).
- **Szablon konfiguracji:** `config/snort.conf.template` (generuje `C:\Snort\etc\snort.conf`).
- **Wersjonowane reguły lokalne:** `config/local.rules` (27 aktywnych jednoliniowych reguł, SID `1000001`–`1000081`, wykorzystujących zmienne `$HOME_NET`, `$LOCAL_IP` i `$GATEWAY_IP`).
- **Bezpieczny obserwator powiadomień push (`ntfy`):** `scripts/snort-notify.ps1` (wdrażany do `C:\Snort\snort-notify.ps1`).
- **Rotacja logów:** `scripts/snort-logrotate.ps1` (wdrażany do `C:\Snort\snort-logrotate.ps1`).
- **Watchdog The Fortress:** `scripts/watchdog.ps1` (wdrażany do `C:\AdGuardHome\watchdog.ps1`).
- **Weryfikacja jednym kliknięciem:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Pełne wycofanie zmian:** `revert_snort.ps1`.

### Pliki produkcyjne (`C:\Snort` oraz `C:\AdGuardHome`)

- **Plik binarny Snort:** `C:\Snort\bin\snort.exe` (32-bitowe biblioteki DLL WinPcap dołączone przez instalator Snorta zostały przeniesione do `C:\Snort\bin\legacy-x86-winpcap-bak\`, aby zamiast nich ładowane były 64-bitowe biblioteki DLL Npcap).
- **Konfiguracja:** `C:\Snort\etc\snort.conf` (oryginalna kopia zapasowa w `C:\Snort\etc\snort.conf.orig`).
- **Reguły lokalne:** `C:\Snort\rules\local.rules`.
- **Preprocesory:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` oraz `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Dziennik alertów (źródło prawdy):** `C:\Snort\log\alert.ids`.
- **Zrotowane archiwa:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Konfiguracja ntfy zaszyfrowana przez DPAPI:** `C:\Snort\etc\notify.env` (lista ACL ograniczona do `SYSTEM`, `Administrators` oraz `LOCAL SERVICE` / `S-1-5-19` tylko do odczytu).
- **Dziennik obserwatora:** `C:\Snort\log\notify\snort-notify.log`.
- **Kopia zapasowa przed Snort i manifest:** `C:\AdGuardHome\backup-pre-snort\` oraz `C:\AdGuardHome\fortress.manifest.json`.

### Usługi i zaplanowane zadania

- **Usługa systemu Windows `SnortIDS`** (NSSM, `Automatic`, zależność `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Zadanie `Snort_Notify_Watcher`**: uruchamia `C:\Snort\snort-notify.ps1` przy starcie systemu na koncie o najmniejszych uprawnieniach `S-1-5-19` (`LOCAL SERVICE`, automatyczny restart po awarii, odczyt przez `FileShare.ReadWrite | Delete`, deduplikacja ogólna `20 s` / wykrywania `60 s`, limit serii 6 powiadomień push na `15 s` z grupowaniem zdarzeń).
- **Zadanie `Snort_LogRotate`**: uruchamia `C:\Snort\snort-logrotate.ps1` codziennie o `03:30` oraz co `6 h` (rotuje i kompresuje do zip plik `alert.ids`, gdy przekroczy `10 MB` lub przy użyciu `-Force`, przechowuje 14 archiwów `.zip`, usuwa przechwyty pakietów `snort.log.*` starsze niż `24 h`).
- **Zadanie `AdGuardHome_Fortress_Watchdog`**: monitoruje usługę `SnortIDS`, proces `snort.exe`, istnienie/przyrost pliku `C:\Snort\log\alert.ids` oraz proces `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Wdrażanie na nowej maszynie

1. Zainstaluj **Npcap** (z włączoną opcją *Loopback Support*, pozostawiając `WinDivert` bez zmian) oraz **Snort 2.9.x Win64** w katalogu `C:\Snort` (możesz przekazać lokalne ścieżki instalatorów przez parametry, jeśli nie są jeszcze obecne).
2. Uruchom jako administrator:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Zweryfikuj wszystko, klikając dwukrotnie **`COMPROBAR_SNORT.cmd`** (lub uruchamiając `verify_snort.ps1`).

---

## 4. Interfejsy NPF i ograniczenia systemu Windows 11

Istotne wyniki polecenia `snort -W` (wymaga obecności `C:\Windows\System32\Npcap` oraz `C:\Snort\bin` w zmiennej systemowej `PATH`):

| Rola | Typowy interfejs | Ścieżka NPF | Przeznaczenie |
| :---: | :--- | :--- | :--- |
| **Główny** | Aktywny adapter fizyczny (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **Usługa `SnortIDS`**: podsieć `<SUBRED_LAN>`, ruch wychodzący, wycieki DNS/DoT, wykrywanie w sieci LAN |
| **Opcjonalny** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **Na żądanie**: ruch `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, testy lokalne wobec `<IP_LOCAL>`) |

### Uwagi techniczne i udokumentowane ograniczenia

1. **32-bitowe biblioteki DLL w oficjalnym instalatorze Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instaluje 64-bitowe pliki `snort.exe` i `lib\`, jednak umieszcza 32-bitowe biblioteki `wpcap.dll`, `Packet.dll`, `WanPacket.dll` i `npptools.dll` w `C:\Snort\bin\`. Przeniesienie ich do `legacy-x86-winpcap-bak\` oraz umieszczenie `C:\Windows\System32\Npcap` na początku zmiennej `PATH` i w `AppEnvironmentExtra` zapewnia, że Snort ładuje właściwe 64-bitowe biblioteki DLL Npcap (`1.89`) bez naruszania `WinDivert`.
2. **Odciążanie sum kontrolnych na kartach sieciowych Windows:** Szablon `snort.conf.template` ustawia `config checksum_mode: none`, aby pakiety wychodzące przechwycone przez Npcap przed sprzętowym wyliczeniem sum kontrolnych nie były po cichu odrzucane przez Snorta.
3. **Ruch pętli zwrotnej (`127.0.0.1`) oraz połączenia własne do `<IP_LOCAL>`:** W systemie Windows połączenia z samego hosta na adres `127.0.0.1` lub jego własny adres IP przechodzą przez `\Device\NPF_Loopback`, a nie przez fizyczną kartę sieciową. Usługa działająca w tle obserwuje adapter fizyczny, aby uniknąć ciągłego szumu z `decoy_dns.js` / `doh-tor-bridge.js` oraz rywalizacji o dostęp do `alert.ids`. Aby zbadać ruch loopback na żądanie:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Tryb promiscuous w sieci Wi-Fi (tryb zarządzany 802.11):** Z użyciem Npcap na karcie Wi-Fi (`Dot11Support=0`) Snort pasywnie przechwytuje rzeczywisty ruch **multicast/broadcast/warstwy 2** innych urządzeń w sieci LAN (zweryfikowane na podstawie ramek mDNS IPv4/IPv6 innych urządzeń kierowanych na `224.0.0.251:5353` / `ff02::fb:5353`). W trybie infrastruktury 802.11 bez trybu Monitor Mode lub przewodowego połączenia Ethernet oprogramowanie układowe Wi-Fi odrzuca ruch unicast zaadresowany wyłącznie do innych adresów MAC w sieci LAN.
5. **Interakcja z Zaporą systemu Windows (WFP) oraz AdGuard Home:**
   - Reguły `AdGuard_Block_Outbound_DNS_UDP/TCP` blokują wychodzący ruch DNS na warstwie WFP, zanim dotrze on do sterownika LWF Npcap; Snort służy jako druga warstwa wykrywania na wypadek wyłączenia lub obejścia zapory.
   - AdGuard Home blokuje skonfigurowane domeny, zwracając `0.0.0.0` na poziomie DNS (`127.0.0.1:53`); jeśli klient spróbuje nawiązać bezpośrednie połączenia HTTP/HTTPS po adresie IP z monitorowanym nagłówkiem `Host` lub SNI, Snort nadal je wykryje, nawet przy aktywnym `GoodbyeDPI`.

---

## 5. Podsumowanie reguł w `config/local.rules`

| SID | Protokół / przepływ | Opis / komunikat |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP (`any`, `53`, `80,443,8080`) | Dostęp do `facebook` (HTTP/SNI/DNS) oraz monitorowanych domen (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) oraz zewnętrzne żądania ping |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, ładunek `Nmap`) oraz skanowania sieci LAN |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"` (`content:"wpad"; nocase;`) |
| `1000080`–`1000081` | TCP | Wycieki DoT (`853`) poza siecią Tor oraz zewnętrzne skanowania wewnętrznych portów Fortress (`3000,5335,5336,5350,9050,9051`) |

---

## 6. Wyniki walidacji

| # | Wymagany test | Wynik | Zaobserwowany dowód |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` oraz `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · wylistowano 10 interfejsów NPF (adapter fizyczny + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `27 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Reguła ICMP (`ping` do bramy) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` zapisane w `C:\Snort\log\alert.ids` |
| 3b | Reguły Nmap (SYN, FIN, XMAS, NULL, Payload) i SSH `:22` | **PASS** | `SID 1000020`, `1000030` wyzwolone przez gniazdo TCP na `\Device\NPF_Loopback`; `SID 1000020`–`1000027`, `1000030`, `1000081` wyzwolone na adapterze fizycznym (`alert.ids`) poprzez ramki L2 `wpcap.dll` |
| 3c | Reguła RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` wyzwolone przez gniazdo TCP na adapterze fizycznym i Loopback |
| 3d | Monitorowane domeny (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` wyzwolone przez HTTP TCP `:80` oraz `SID 1000002` (DNS UDP `:53`) na Loopback |
| 3e | Wycieki DNS (`:53`) i DoT (`:853`) | **PASS** | Zapora WFP blokuje wychodzące gniazdo UDP `:53` przed dotarciem do adaptera fizycznego; `SID 1000050`, `1000051` i `1000080` zweryfikowane w `alert.ids` przez `wpcap.dll` |
| 3f | Wykrywanie lokalne i WPAD | **PASS** | `SID 1000060` (pasywny mDNS w sieci LAN), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` oraz `SID 1000071` (WPAD UDP/TCP) zapisane w `alert.ids` |
| 4 | Tryb promiscuous / ruch LAN innych urządzeń | **PASS (limit 802.11)** | Ramki multicast mDNS IPv4/IPv6 innych urządzeń przechwycone pasywnie; ruch unicast 802.11 innych urządzeń ograniczony przez firmware Wi-Fi bez trybu Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` i rotacja | **PASS** | Plik `alert.ids` aktywny i rosnący podczas testów; zweryfikowano `snort-logrotate.ps1` (`ExitCode: 0`) oraz archiwum zip `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | Trwała usługa Windows i Watchdog | **PASS** | `SnortIDS` (`Automatic`, `Running`); po wykonaniu `Stop-Service SnortIDS -Force`, `watchdog.ps1` przywrócił ją w **4 s** i zapisał `SNORT_RESTART`; `integrity-check.ps1 -Verify` OK (`49` plików) |
| 7 | Bezpieczne powiadomienia push (`ntfy`) | **PASS** | Test ręczny (`snort-notify.ps1 -Test`) oraz rzeczywiste alerty dostarczone przez `tor-socks5` (z zapasowym bezpośrednim HTTPS); limit serii 6 wysłań/`15 s` i `20 s`/`60 s` na SID; wewnętrzne adresy IP zanonimizowane (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Współistnienie z The Fortress i opóźnienia | **PASS** | `test_fortress.ps1` **28/28 OK** oraz `verify_snort.ps1` **28/28 OK**; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` w stanie `Running`; lokalny DNS `40 ms` (bez pamięci podręcznej) / `1 ms` (z pamięci podręcznej); wyjście Tor `223 ms` |

---

## 7. Zarządzanie bezpiecznym kanałem ntfy i rotacja tematu

Losowy temat o wysokiej entropii (`fortress-snort-<32 hex>`) jest szyfrowany przy użyciu **DPAPI (`LocalMachine`)** w pliku `C:\Snort\etc\notify.env` i nigdy nie jest zapisywany w logach ani w kodzie źródłowym.

- **Wyświetlenie bieżącego adresu URL subskrypcji** (tylko administrator, w celu subskrypcji w aplikacji mobilnej `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Kryptograficzna rotacja tematu** (generuje nowy 128-bitowy temat, ponownie szyfruje `notify.env` i restartuje obserwatora):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Wysłanie ręcznego testowego powiadomienia push:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Pełne wycofanie zmian

Aby czysto usunąć integrację Snort (usługi, zaplanowane zadania, proces obserwatora, dodane wpisy w `PATH`, folder `C:\Snort` oraz przywrócić oryginalne pliki `watchdog.ps1` + `fortress.manifest.json`) bez naruszania `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` ani `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
