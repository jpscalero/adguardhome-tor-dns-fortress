# Naturalna integracja Snort 2.9.x id do systemu Windows 11 ("Twierdza")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Status:** Sterowana i operacyjna integracja w trybie pasywnego IDS do systemu Windows 11 Pro bez ingerencji AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) oraz GoodbyeDPI (`WinDivert64.sys`).

> **Repozytorium i ponowne wydanie dedykowane Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (zwolnienie `v1.0.0`, `snort-fortress-v1.0.0.zip` Paczka). Twój `INSTALAR_SNORT.cmd` Instalator działa na dwa sposoby, które są automatycznie wykrywalne:
>
> - Autonomiczny **(tylko Snort):** nie wymaga AdGuard Home, Tor i GoodbyeDPI. ntfy powiadomień przez HTTPS i 23 kontroli (`verify_snort.ps1 -Standalone`) monitorowania.
> - **Joint (z twierdzą):** ntfy przez Tor z bezpośrednim backup HTTPS, backup datchdog / `C:\AdGuardHome\backup-pre-snort` kolektor i 28 sprawdzonych.
>
> Niniejszy dokument opisuje integrację z The Fortress The Snort Fortress repozytorium zawiera kompletny przewodnik w obie strony.

---

## 1. Wizyty i elementy rozłożone

| Składnik | Kontrola wersji / budowy | Trasa / Serwis |
| :--- | :--- | :--- |
| **System operacyjny** | Microsoft Windows 11 Pro `10.0.26300` (64- bit) | Host Windows |
| **Idy chrupkie** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64- bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Usługa `GoodbyeDPI` (`Running`, współistnieje z `npcap`) |
| **AdGuard Home** | Słuchać wyłącznie `127.0.0.1:53` i `::1:53` (TCP / UDP) | Usługa `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · `9051` Control · DNSPort `5350` | Usługa `tor` (`Running`) |

---

## 2. Plan działania, usługi i zaplanowane zadania

### Pliki w repozytorium

- Instalator i integrator **Snort:** `scripts/setup-snort.ps1` (autodetect active LAN adapter, podsieć, lokalny IP, brama i ścieżka NPF) obsługuje `-DryRun` i `-Undo`).
- **Konfiguracja szablonu:** `config/snort.conf.template` (generuje `C:\Snort\etc\snort.conf`).
- **Wersjonowane reguły lokalne:** `config/local.rules` oraz `extras/snort/local.rules` (ten sam zestaw **76 reguł** w ASCII, SID `1000001`–`1000133`, ze zmiennymi `$HOME_NET`, `$LOCAL_IP` i `$GATEWAY_IP`; zawiera `1000072` dla `/wpad.dat`, `1000113` dla DoQ oraz 20 reguł `v3.0.0` `1000114`–`1000133` przeciw obejściu DoH, DNS tunnelingowi, wyciekowi `.onion`, współczesnemu C2, ruchowi bocznemu i LOLBins).
- **Watcher push bezpieczne (`ntfy`):** `scripts/snort-notify.ps1` (rozmieszczona w `C:\Snort\snort-notify.ps1`).
- **Rotacja dziennika:** `scripts/snort-logrotate.ps1` (rozmieszczona w `C:\Snort\snort-logrotate.ps1`).
- **Watchdog z Fortecy:** `scripts/watchdog.ps1` (rozmieszczona w `C:\AdGuardHome\watchdog.ps1`).
- **1-kliknięcie sprawdzone:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Snort Manager:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 opcji: status, wpisy, zasady, konfigurację, weryfikację, obsługę, rotację, powiadomienia, integralność, sprawozdanie, zadania i pomoc).
- **Kompletne odwrócenie:** `revert_snort.ps1`.

### Pliki w produkcji (`C:\Snort` i `C:\AdGuardHome`)

- **binarny Snort:** `C:\Snort\bin\snort.exe` (Winphood x86 DLS zawarte w pakiecie Snort zostały przeniesione do `C:\Snort\bin\legacy-x86-winpcap-bak\` do załadowania Npcap'S DLS x64).
- **Konfiguracja:** `C:\Snort\etc\snort.conf` (oryginalne oparcie w `C:\Snort\etc\snort.conf.orig`).
- **Zasady lokalne:** `C:\Snort\rules\local.rules`.
- **Preprocesory:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` i `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Dziennik wpisów (źródło prawdy):** `C:\Snort\log\alert.ids`.
- **Plik kompresji rotacji:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Szyfrowanie DPAPI ntfy:** `C:\Snort\etc\notify.env` (ACL ograniczone do `SYSTEM`, `Administradores` i `SERVICIO LOCAL` / `S-1-5-19`).
- **Dziennik obserwatora:** `C:\Snort\log\notify\snort-notify.log`.
- **Emerytura i kolekcja:** `C:\AdGuardHome\backup-pre-snort\` oraz `C:\AdGuardHome\fortress.manifest.json`.

### Zaplanowane usługi i zadania

- **Usługa Windows `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **`Snort_Notify_Watcher`**: uruchom `C:\Snort\snort-notify.ps1` przy starcie z minimalnymi uprawnieniami `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, automatyczny reset z wadą, czytanie z `FileShare.ReadWrite | Delete`, powielanie `20 s` General `60 s` 6 wysyłek w `15 s` z grupowaniem zdarzeń).
- **Badanie `Snort_LogRotate`**: uruchomić `C:\Snort\snort-logrotate.ps1` do `03:30` i co `6 h` (złamanie i kompres `alert.ids` As it surpasses `10 MB` lub `-Force`, zachowuje 14 `.zip` pliki i czystki `snort.log.*` > `24 h` połowy).
- **Badanie `AdGuardHome_Fortress_Watchdog`**: monitorowanie `SnortIDS`, `snort.exe` proces, `C:\Snort\log\alert.ids` istnienie / wzrost oraz `snort-notify.ps1` (`Snort_Notify_Watcher`) proces.

---

## 3. Umieszczenie w nowym zespole

1. Zainstaluj **Npcap** (z *Loopback Support* aktywowane bez `WinDivert`) i **Snort 2.9.x Win64** w `C:\Snort` (możesz przekazać lokalnych instalatorów za pomocą parametru, jeśli są obecnie nieobecne).
2. Jest administratorem:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Sprawdź wszystkie za pomocą podwójnego kliknięcia **`COMPROBAR_SNORT.cmd`** (lub uruchom `verify_snort.ps1`).

---

## 4. Interfejsy NPF i ograniczenia dotyczące systemu Windows 11

Ważna lista `snort -W` (wymaga `C:\Windows\System32\Npcap` i `C:\Snort\bin` w systemie `PATH`):

| Rola | Typowy interfejs | Trasa NPF | Stosowanie |
| :---: | :--- | :--- | :--- |
| **Main**| Aktywny adapter fizyczny (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Usługa `SnortIDS`**: `<SUBRED_LAN>` podsieć, ruch zlecony na zewnątrz, DNS / DoT przecieki, odkrycie sieci LAN |
| **Opcjonalne**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Zapotrzebowanie**: `127.0.0.1` ruch (AdGuard `127.0.0.1:53`, Tor `9050`, lokalne testy przeciw `<IP_LOCAL>`) |

### Dokumentowane uwagi i ograniczenia techniczne

1.  **32- bitowe DLL na oficjalnym instalatorze Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` plama `snort.exe` oraz `lib\` 64 bity, ale łącznie `wpcap.dll`, `Packet.dll`, `WanPacket.dll` oraz `npptools.dll` w 32 bitach wewnątrz `C:\Snort\bin\`. Aby umieścić je z powrotem na `legacy-x86-winpcap-bak\` i umieścić przed `C:\Windows\System32\Npcap` w `PATH` oraz `AppEnvironmentExtra`, Snort ładuje prawdziwe dls x64 z Npcap (`1.89`) bez zmian `WinDivert`.
2.  **Suma kontrolna offload w NIC Windows:** W `snort.conf.template` liczba `config checksum_mode: none` tak, że wychodzące pakiety złowione przez Npcap przed pobraniem sumy kontrolnej przez sprzęt nie są wykluczone przez Snort.
3. **Loopback Traffic (`127.0.0.1`) i auto- połączenia z `<IP_LOCAL>`:** Na Windows, połączenia z własnego hosta do `127.0.0.1` lub jego własny IP krążą przez `\Device\NPF_Loopback` i nie przechodzą przez fizycznego NIC. Fizyczny adapter jest priorytetowo traktowany w ciągłej obsłudze, aby uniknąć ciągłego hałasu z `decoy_dns.js` / `doh-tor-bridge.js` i uniknąć ograniczenia z `alert.ids`. Aby natychmiast sprawdzić lukę:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. Tryb Promiscuo w WiFi (802.11 Tryb zarządzany):z Npcap o Wi- Fi (`Dot11Support=0`), Snort łapie faktyczny ruch ze stron trzecich wmulticast / Roadcast / peleryna 2z LAN (sprawdzone z modelami) mDNS IPv4 / IPv6 z innych urządzeń sieci lokalnej do `224.0.0.251:5353` / `ff02::fb:5353`). W trybie Wi- Fi w trybie infrastrukturalnym bez monitora trybu lub kabla Ethernet, oprogramowanie firmowe 802.11 wyrzuca unikast przeznaczony wyłącznie do innych LAN MAC.
5. **Interakcje z systemem Windows Firewall (WFP) i AdGuard Home:**
   - Reguły `AdGuard_Block_Outbound_DNS_UDP/TCP` blokują konsultacje wychodzące WFP DNS przed dotarciem do sterownika Npcap LWF. Snort działa jako drugi czujnik, jeśli firewall został wyłączony lub uniknięty.
   - AdGuard Home blokuje ustanowione domeny zwracając `0.0.0.0` do DNS (`127.0.0.1:53`); Jeśli klient próbuje IP- bezpośrednio HTTP / HTTPS z monitorowaniem `Host` lub SNI, Snort wykrywa go nawet z aktywnym `GoodbyeDPI`.


6. **Multicast local at `HOME_NET` (2.2.7):** `HOME_NET` obejmuje `224.0.0.0/4` oraz LAN i `127.0.0.1/32`. W ten sposób SSDP / UPnP i mDNS sieci LAN nie pokrywają się z `!$HOME_NET` i przestają oznaczać ostrzeżenia "do Internetu" (zasada `1000100`). podejrzane wielonarodowe natężenie ruchu nadal podlega szczególnym zasadom.

---

## 5. Podsumowanie Reguł w `config/local.rules` (76 reguł)

| SID | Protokół / Przepływ | Opis / komunikat |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` i TLS SNI `443` (`1000006` - `1000009`) | Dostęp do `facebook` (HTTP / SNI / DNS) i domen monitoringu (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) i na zewnątrz |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) i zamiatanie sieci LAN |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (tylko do maszyny chronionej) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) oraz `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) poza Tor i próba na zewnątrz portów wewnętrznych Forteca (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Gist force SSH (`22`) i RDP (`3389`) z 6 SYN / 60 s, wspólne skanowanie portów (8 / 5 s), SYN sweep (25 / 10 s) i ICMP powódź (20 / 5 s) z `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` i `$HOME_NET ->!$HOME_NET` | Zdalny dostęp z zewnątrz sieci LAN (`21,22,23,445,3389`) i Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) i VNC (`5900`) do Internetu |
| `1000100`–`1000103` | UDP `1900`, TCP back door, ICMP | SSDP / UPnP do Internetu (wyłączając lokalny multicast), połączenia do portów typu back-door / C2 (`1337,4444,4445,6667,31337`), dostęp do Internetu do tych portów oraz eksfiltrację ICMP (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | Agenci User- `curl`, `wget`, PowerShell, `python-requests` i `Go-http-client` `.exe`, `.ps1` i `.bat` pobierają pliki HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Możliwy wyciek DNS-over-QUIC (`853/UDP`) poza siecią Tor |
| `1000114`–`1000117` | TCP/UDP `443` do adresów IP DoH i SNI TLS | Bezpośredni wyciek DoH TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) oraz przez SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Ponadwymiarowe zapytanie DNS UDP (`dsize:>200`, tunneling), zewnętrzna seria DNS TCP (10/30 s) oraz możliwy wyciek `.onion` poza siecią Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Połączenia wychodzące/przychodzące na typowe porty C2 (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) oraz kanał IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Zewnętrzne | Ruch boczny WinRM (`5985/5986`), WMI/RPC (`135`), skanowanie/brute-force SMB (`445`, 6/30 s) oraz zewnętrzny dostęp do Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | LOLBins HTTP (`CertUtil`, `Microsoft BITS`, stagery `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), pobieranie `.dll`/`.msi` przez HTTP oraz seria NTP (`15/60 s`) |

---

## 6. Wyniki walidacji

| # | Badanie obowiązkowe | Wynik | Dowody |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` i `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 wymienione interfejsy NPF (adapter fizyczny + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Zasada ICMP (`ping` przy drzwiach) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` zarejestrowany w `C:\Snort\log\alert.ids` |
| 3b | Zasady Nmap (SYN, FIN, XMAS, NULL, Payload) i SSH `:22` | **PASS** | `SID 1000020`, `1000030` zwolniony przez gniazdo TCP przy `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` wystrzelony do adaptera fizycznego (`alert.ids`) przy użyciu L2 z `wpcap.dll` |
| 3c | Zasada PROW (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` zwolniony przez gniazdo TCP do `$LOCAL_IP:3389` przechwytywane w `\Device\NPF_Loopback` (połączenia z samym gospodarzem nie przekraczają fizycznego NIC) |
| 3d | Domeny monitorowania (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` wystrzelone przy użyciu HTTP TCP `:80` i `SID 1000002` (DNS UDP `:53`) w Loopback |
| 3e | Fuga DNS (`:53`) i DoT (`:853`) | **PASS** | Firewall WFP blokuje oczyszczenie gniazda UDP `:53` przed osiągnięciem fizycznego adaptera. `SID 1000050`, `1000051` i `1000080` zweryfikowane w `alert.ids` przy użyciu `wpcap.dll` |
| 3f | Lokalne odkrycie i WPAD | **PASS** |  `SID 1000060` (mDNS odpowiedzialność), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` w `http_header`) oraz `SID 1000072` (WPAD `/wpad.dat` w `http_uri`) `alert.ids`  |
| 4 | Tryb prawdopodobny / ruch inny niż LAN | **PASS (granica 802.11)** | Multicast pits mDNS IPv4 / IPv6 od pasywnie złowionych osób trzecich Unicast 802.11 wśród osób trzecich ograniczonych przez oprogramowanie firmowe autoFi bez trybu monitora |
| 5 | `C:\Snort\log\alert.ids` i rotacja | **PASS** | `alert.ids` aktywowany i rosnący podczas testowania `snort-logrotate.ps1` (`ExitCode: 0`) i zweryfikowany skompresowany plik `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | Serwis Windows stały i Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`) po tym jak `Stop-Service SnortIDS -Force`, `watchdog.ps1` odzyskał go w**4 s** i zarejestrował `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (pliki `49`) |
| 7 | Bezpieczne powiadomienia (`ntfy`) | **PASS** | ręczny test (`snort-notify.ps1 -Test`) i rzeczywiste wpisy dostarczone przy użyciu `tor-socks5` (z bezpośrednim backup HTTPS) Farmy ograniczone do 6 przesyłek / `15 s` i `20 s` / `60 s` przez SID; Retiered internal pics (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Współistnienie z twierdzą i opóźnieniem | **PASS**| `test_fortress.ps1`**28 / 28 OK**i `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS lokalne `40 ms` (bez pamięci podręcznej) / `1 ms` (pamięci podręcznej) Tor `223 ms` wyjście |

> **Nota powtarzająca:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) ogranicza każdy SID według pochodzenia z 60 do 300 g. Jeśli `verify_snort.ps1` jest uruchomiony ponownie wewnątrz tego okna, niektóre SID nie są zarejestrowane, a czek pokazuje AVSO. Odczekać 5 minut lub zresetować `SnortIDS` dla jasnego przejścia.

---

## 7. ntfy Secure Channel Management and Topic Rotation

Wysoka entropia randomizowana (`fortress-snort-<32 hex>`) jest zaszyfrowana **DPAPI (`LocalMachine`)** w `C:\Snort\etc\notify.env` i nigdy nie jest zapisywana w logowaniu lub kodzie źródłowym.

- **Sprawdź obecny URL subskrypcji** (tylko administrator, aby dodać kanał do aplikacji mobilnej `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Obróć temat kryptycznie** (generuje nową 128- bitową refigurę `notify.env` i ponownie uruchamia obserwatora):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Wyślij ręcznie Test:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Kierownik Snort (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

program konsoli z menu do obsługi Snort bez przypominania komend. W `GESTOR_SNORT.cmd` wzniesienie zamówień miotacza (UAC) i otwiera `snort-manager.ps1`. Obsługuje również tryb automatyzacji bezpośredniej:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Opcja | Funkcja | Szczegóły |
| :---: | :--- | :--- |
| 1 | Ogólne | Usługi, proces `snort.exe` (PID, uptime, CPU, pamięć), `alert.ids`, 24-godzinne alarmy, zadania, zegarek, powiadomienia, rotacja i konfiguracja |
| 2 | wpisy | SID (top 15) i ostatnie ostrzeżenia N z godziną, SID, protokołem i pochodzeniem → filtr docelowy `-Sid` i `-Lineas` |
| 3 | Reguły i filtry | 76 reguł (SID, rewizja, protokół, komunikat), filtry `event_filter` w `threshold.conf` oraz wyszukiwanie reguły po SID |
| 4 | Konfiguracja | Zmienne sieciowe, `checksum_mode`, `logdir`, `detection`, zawiera, 17 preprocesorów, pliki serwisowe i kluczowe |
| 5 | Weryfikacja | Uruchom `verify_snort.ps1` (kompletny, bez ntfy, bez Loopbacka lub z `-TestRecovery`) |
| 6 | Usługa | Zobacz status, start, stop lub reset `SnortIDS` |
| 7 | Obrót | `alert.ids` status, `log\archive` archiwa i `snort.log.*` połowy `snort-logrotate.ps1 -Force` |
| 8 | Powiadomienia | Status obserwatora, ostatnie linie rejestracji, test push, zobacz temat lub obróć temat |
| 9 | Integralność | `integrity-check.ps1 -Verify` lub `test_fortress.ps1` |
| 10 | Sprawozdanie | Genera `C:\Snort\log\informe-snort-<fecha>.txt` ze statusem, alarmami, przepisami, filtrami, konfiguracją, zadaniami i powiadomieniami |
| 11 | Zadania | `Snort_*` i `AdGuardHome_Fortress_*` ze statusem, wydajnością końcową, wynikami i kolejną wydajnością |
| 12 | Pomoc | Szczegółowy przewodnik po opcjach, plikach, zasadach, filtrach i rozwiązywaniu problemów |

> Menedżer odczytuje tylko status i wpisy w opcjach informacyjnych. Opcje 5- 10 uruchamiają rzeczywiste działania (sprawdzanie, obsługa, rotacja, pchnięcie ntfy, integralność i raport). W przypadku powtórzenia kontroli w ciągu 5 minut, `event_filter` może podać AVIDOS.

---

## 9. Pełne cofnięcie

Aby odinstalować integrację Snorta (usługi, zadania, proces obserwatora, dodane wejścia `PATH`, folder `C:\Snort` i przywrócić `watchdog.ps1` + `fortress.manifest.json`) bez dotykania `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` i `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Aktualizacja v2.2.9

- `scripts/snort-notify.ps1` jest zamknięty `SNORT_NTFY_VIA_TOR=1` (bez bezpośredniego awaryjnego, ale `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) z retard przez Tor, obrotowe SOCKS i backoff 60 s.
- `scripts/snort-logrotate.ps1` purga login NSSM (zachowuje 10) i uszkodzony `snort-notify.log` `scripts/snort-health.ps1` i `scripts/watchdog.ps1` współdzielą `Global\FortressSnortService` mutax.
- `1000103` (`dsize:>512`) oraz `1000110` - `1000112` (`pcre` dołączone do rzeczywistego rozszerzenia) normy zatwierdzone `snort -T`; `extras/snort/*.ps1` są `scripts/` opakowania `verify_snort.ps1` oraz `snort-manager.ps1` dopasowanie `jpscalero/snort-fortress` v1.1.1.0.

## Aktualizacja v2.2.10

- **`snort-notify.ps1`**: ACL `.curlcfg` plik tymczasowy z poprawnymi ASI (`S-1-5-18`, `S-1-5-32-544` oraz `S-1-5-19`) Jest stworzony pusty i oczyszczony `icacls` zweryfikowane przez `$LASTEXITCODE` i tylko wtedy są napisane URL / token. Plik zostaje usunięty z `finally`.
- **`VER_SNORT.exe`**: Wizor WINforms `jpscalero/snort-fortress` v1.1.0 (bez Authenticode oraz `FileVersion 0.0.0.0`) nie są wspólnie rozmieszczane w `C:\Snort`. Emerytura i retencja z zewnętrznym oparciem. Stosowanie `COMPROBAR_SNORT.cmd` lub `GESTOR_SNORT.cmd` Jeśli chcesz dostać Visor, dostać go od `snort-fortress` Wypuścić.
- **Legitymacyjne ostrzeżenia**: `1000060` (mDNS Irev4 / Irev6 od sąsiadów, takich jak `.93`, `.108`, `.115` lub miejscowe `fe80::...`), `1000061` / `1000062` / `1000070` podczas `verify_snort.ps1` (sondy testowe `.247`) i `1000105` (User- Agent) `curl` w testach) są oczekiwanymi wykrywaniami i nieprawidłowościami IRS. Host nie emituje LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` in active i `Dnscache\Parameters\EnableMDNS=0`.
-  **Parity**: `.gitattributes` Naprawiono `*.ps1`, `*.cmd` oraz `*.rules` w CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` oraz `rules\local.rules` mają SHA- 256 identyczne z repozytorium.

## Aktualizacja v3.0.0 — 76 Reguł, Korelacja XDR i Plan Rozwoju Snort 3 / Suricata

- **+20 nowych reguł (`SID 1000114`–`1000133`) zwalidowanych przez `snort -T`:** pasywne wykrywanie obejścia DoH TCP/UDP `443` i SNI, DNS tunnelingu UDP/TCP, wycieku `.onion`, współczesnych portów C2 (Cobalt Strike/Sliver/IRC), ruchu bocznego WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) oraz serii NTP z dedykowanymi wpisami `event_filter` w `extras/snort/threshold.append`.
- **Integracja z Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` pobiera `C:\Snort\log\alert.ids` w czasie rzeczywistym i koreluje alerty NIDS ze zdarzeniami Sysmon, JA4 oraz DNS w grafie łańcuchów Kill Chain.
- **Czyszczenie rezydualnych ACE w ACL według zakresów:** `Set-FortressPathAcl` w `scripts/fortress-health.ps1` usuwa również każdy rezydualny jawny SID (`S-1-5-21-...`) przed wywołaniem `Assert-FortressSnortAcl`.
- **Udokumentowana ewolucja (Zgłoszenia `#20`–`#24`):** zestaw PCAP offline w CI, dwukierunkowy pipeline Snort ↔ XDR ↔ AdGuard, aktualizator reguł społecznościowych przez Tor, współistnienie **Snort 3 Win64 Npcap** oraz **Suricata 7/8 (Linux/Gateway) z natywnym JA4 + EVE JSON**.
