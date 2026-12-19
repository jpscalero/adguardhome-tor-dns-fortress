# Rozwiązywanie problemów

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Bez Internetu po instalacji

1. Sprawdź, czy AdGuard odpowiedział:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Wykonaj Defiance z znakiem:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Jeśli dziennik mówi: `MODO EMERGENCIA`, DNS jest już w `1.1.1.1` i zasady
anty-escape są wyłączone: Odzyskałeś sieć. Sprawdź dlaczego AdGuard nie jest.
Zaczyna się (`AdGuardHome.log`).

## "port 53 w użyciu" lub AdGuard nie rozpoczyna

`SharedAccess` Porwanie portu. Instalator go zneutralizuje. jeśli cokolwiek
Reaktywowany (aktualizacja, punkt dostępu mobilnego), ponownie uruchomiony:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Ostrzeżenie: z wyłączonym `SharedAccess`, * * Skrót mobilny Windows
działa. Wywrotka USB tak.

## DNS działa, ale domeny `.onion` nie

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Jeśli nie ma punktu końcowego, `torrc` nie ma `DNSPort`. Copia `config/torrc.template` i
Restart Tor.

## Tor łączy, ale opóźnienie jest wysokie

Spodziewany: Każda zimna konsultacja przekracza trzy skoki. Sprawdź to cache z
AdGuard być aktywny i że `MaxCircuitDirtiness` nie jest zbyt niski (1800 s)
wartość zalecana). Jeśli IAPA udusi Tor, aktywuje chwyty w `torrc`.

## Sentinel nie uruchamia lub nie uruchamia się ponownie z pętlą

Strażnik go nie odda, jeśli brakuje jego dokumentów. Sprawdź:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Typowe przyczyny:

| Objawy w dzienniku | Przyczyna | Rozdzielczość |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` nieobecny lub pusty | Utwórz `config/.env` z `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Klucz zaginął. | Umieść klucz lub `AI_MODE=off` |
| `Sin lanzador` w `watchdog.log` | Brak kopii `.cmd` | Uruchom instalatora ponownie |

## Wiele nagromadzonych procesów `wscript.exe`

To był błąd wersji 1.0.0: Strażnik wystrzelił nowy miotacz co 30 s bez
Sprawdź, czy był w samolocie. Wersja 2.0.0 zapobiega temu z wykryciem
Bieżący dzban i chłodzenie 5 minut. Aby usunąć pozostałe:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome lub Edge ignorować filtrowanie

Mają swoje własne. DoH. Zastosuj politykę i sprawdź w `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## W apartamencie jest napisane, że AVSO na wabiku.

Jeśli wabik został uruchomiony przez system, jego linia dowodzenia nie jest czytelna bez elewacji. To...
A **zawiadomienie**To nie jest prawdziwy robak. uruchomić apartament jako administrator.

## Chcę wszystko cofnąć.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Zachowaj konfigurację, logi i kopie zapasowe, chyba że dodasz `-RemoveData`.

## Zegarek nie aktualizuje rytmu serca (Test 13)

Jeśli `watchdog.heartbeat` ma godziny lub dni, sprawdź zadanie i jego tożsamość:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard prowadzi `permcheck`, który może usunąć SYSTEM z katalogu ACL.
Dlatego stróż powinien działać z kontem zarządzającym w S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Jeśli plik nie może być odczytywany / zapisywany, należy naprawić ACL z podniesioną konsolą:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Nie rejestruj psa jako SYSTEMU: ACL może usunąć go w
Następny początek AdGuard.

## WiFi lub IPv6 nadal korzystać z routera

Jeśli interfejs zachowuje `192.168.0.1` lub IPv6 `fec0:...` DNS, problem nie
Jest w AdGuard, ale w konfiguracji adaptera. Sprawdź wszystkie
interfejsy, w tym interfejsy wirtualne i zdalne:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

W górnej konsoli , ponownie zastosować bezpieczną:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Właściwym stanem jest `127.0.0.1` dla IPv4 we wszystkich interfejsach
Nie-pętla z adresem IP. Jeśli sterta IPv6 jest włączona, dodaj `::1` i
Kontrola 17 przeprowadza rzeczywiste konsultacje z IPv6. Jeśli wyłączone przez
policy (`DisabledComponents=255`), nie ma adresu IPv6 do skonfigurowania i
Suite akceptuje IPv4 jako kompletny status. Szczegóły:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.pl.md).

## DNS tylko do 127.0.0.1

To spodziewany występ `AdGuardHome_DNS_Failsafe`: Tak.
AdGuard odpowiedział, przyjął `127.0.0.1` tak, że system nie zabrakło DNS. Nie.
Wyciek lub awaria testu 17.

`AdGuard_Block_Outbound_DNS_UDP` oraz
Port bloku `AdGuard_Block_Outbound_DNS_TCP` 53 dla **jakiegokolwiek**
program (`Program=Any`) w tym router. Dlatego DHCP (`192.168.0.1`) nie
rozwiązania; Jedynym statusem funkcjonalnym jest `127.0.0.1`. Sprawdź pod adresem:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

W `test-dhcp-mode.ps1` skrypt jest diagnozą: tymczasowo dezaktywuje
DNS 53, DHCP środki i **przywrócić tylko** `127.0.0.1`, zasady i
zadania. Nie używaj go jako stałej konfiguracji. Aby naprawić kształt DNS
Celowe zastosowanie:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

W tej sieci router odrzuca DNS nawet bez zasad, więc
DHCP nie rozwiązuje. Nie otwieraj portu 53 i miej nadzieję, że go naprawisz.

## NetBIOS pozostaje na 1 / 2 po utwardzeniu

Rejestr jest już w `NetbiosOptions=2`, ale adapter może zachować
poprzedni status do ponownego uruchomienia. `harden-network-protocols.ps1` oraz
Reboot Windows Nie trzeba ponownie uruchomić hartowanie.

## Odrzucony dostęp do fortress.manifest.json (test 21)

Manifest nie zawiera tajemnic i powinien być odczytywany bez uniesienia. A
wysoka konsola:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regeneruje manifest po zmianie skryptów; W przeciwnym razie, test 21 również
Nieudany przez przestarzały hasz.

## Zamknięty Tor: mosty (`tor-bridges.ps1`)

Jeśli bootstrap Tor zostanie zablokowany lub wyjście nie wytrzyma:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Wpisy niezapowiedziane (`fortress-alerts.ps1`)

1. Zaznacz bieżący stan (bez wyświetlania symboli):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Sprawdź to. `ALERTS_ENABLED=1` jest w `config\.env`.
3. `NTFY_URL` akceptuje tylko `https://` lub `http://127.0.0.1` / `http://localhost`
(Zewnętrzne adresy URL HTTP są odrzucane, aby uniknąć filtrowania nazwy urządzenia do
Oczywiście).
4. W przypadku pominięcia wpisu `rate-limited`Jest w oknie.
`ALERT_MIN_INTERVAL` (domyślnie 300 s na kod).

## Obrót odwrócony (`rotate-upstream.ps1`)

Jeśli `rotate-upstream.ps1` kwestionuje zmiany (`rolledBack=true` at
`data\upstream-rotation.state.json`), kopia zapasowa została automatycznie przywrócona
`.bak-rotation-*` ponieważ `--check-config`, niektóre YaML lub
DNS później sonda w `127.0.0.1:53`. Sprawdź kandydatów i symulować bez
napisz:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Prawidłowa strona pokazuje `ERR_ADDRESS_INVALID` (p. 3) e. g `netflix.com`)

Snort pracuje w pasywnych IDS, a **nie blokuje stron internetowych**. Jeśli przeglądarka wyświetla `ERR_ADDRESS_INVALID`, AdGuard Home odpowiada `0.0.0.0`, ponieważ usługa pojawia się w `filtering.blocked_services.ids` lub regule blokowania `C:\AdGuardHome\AdGuardHome.yaml`.

1. Sprawdź, która zasada blokuje je na panelu internetowym (`http://127.0.0.1:3000` - > *Filters - >* lub  Consultation Record).
2. Wycofaj odpowiednią usługę z  Zamknięte usługi i czyść pamięci podręcznej Windows DNS (`Clear-DnsClientCache`) i ponownie z `Ctrl+F5`.

## `snort.exe -V` lub `SnortIDS` nie udaje się z DLs x86 lub `Npcap`

Oficjalny instalator Snort 2.9.20 Win64 zawiera 32- bitowe DLs Winphoel (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) wewnątrz `C:\Snort\bin\`. Uruchom `scripts\setup-snort.ps1` (lub przenieś je do `C:\Snort\bin\legacy-x86-winpcap-bak\` i dodaj `C:\Windows\System32\Npcap` do systemu `PATH`) bez dotykania `WinDivert`.

Aby sprawdzić cały stos, kliknij dwukrotnie na `COMPROBAR_SNORT.cmd` (lub `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Wykorzystanie na uniwersytetach, miejscach pracy i z VPN

Podłączenie chronionego sprzętu z **Forteca** do sieci instytucjonalnej (kampus uniwersytecki, *eduroam*, szpital, biuro) lub połączenie z **VPN** (instytucjonalny lub komercyjny) wprowadza specyficzne interakcje pomiędzy lokalnymi firewallami WFP, tunelami Tor / WinDivert i wirtualnymi adapterami. Jeśli stracisz Internet w tych scenariuszach, oto dokładna warstwa diagnostyczna po pelerynie.

```mermaid
flowchart TD
    Red["🏫 Sieć uniwersytecka / VPN"] --> Gate{"Portal przechwytujący czy blokada Tor/53?"}
    Gate -->|"Portal przechwytujący / brak wcześniejszego Internetu"| Fail1["⚠️ Failsafe widzi aktywny 127.0.0.1:53 TCP<br/>Nie przechodzi w EMERGENCY; firewall blokuje :53 DHCP"]
    Gate -->|"Firewall NGFW blokuje Tor lub UDP :53"| Fail2["⚠️ Tor 9050 lub Unbound 5335 zablokowany<br/>Most 5336 zwraca SERVFAIL"]
    Gate -->|"VPN split-DNS lub aktywny kill-switch"| Fail3["⚠️ failsafe/analyzer wymuszają 127.0.0.1 na karcie VPN<br/>Blokada :53/NRPT psuje intranet lub kill-switch"]
    Gate -->|"Filtr HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 blokuje host VPN lub WinDivert fragmentuje pakiety przy niskim MTU"]
```

### Scenariusz 1: Internetowe cięcie na uniwersytecie / centrum tylko przy użyciu DNS twierdzy

Mimo że **i** są nadal włączone bez VPN, często można stracić połączenie łącząc się z centrum WiFi lub kablem z pięciu konkretnych powodów technicznych:

1. Portal wewnętrzny **dołączony do pętli zamkniętej (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` sprawdza, czy AdGuard żyje, otwierając gniazdo TCP dla `127.0.0.1:53` (`Test-AdGuard53`) i nie rozwiązuje rzeczywistych domen (dokładnie w celu uniknięcia fałszywie dodatnich, jeśli tylko źródło zasilania nie zadziała).
   - Ponieważ `AdGuardHome.exe` pozostaje aktywny lokalnie, **nie wchodzi do `MODO EMERGENCIA`**: utrzymuje `127.0.0.1` w adapterze Wi- Fi i aktywuje `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - Ruter kampusu przechwytuje lub wymaga użycia swojego wewnętrznego DNS DHCP (`10.x.x.x` / `172.16.x.x`) do przekierowania do portalu logowania i cięcia ruchu do Internetu aż do uwierzytelniania. Wynik: Tor (`9050`) nie może ukończyć *bootstrap*, `doh-tor-bridge.js` (`5336`) zwraca `SERVFAIL` i Windows nie może rozwiązać portalu przez UDP `:53` podczas blokowania przez Firewall.
2. **Zapory uniwersyteckie, które blokują bezpośrednie węzły lub publiczne** Tor DoH:
   - Wiele kempingów używa firewall NFW / IPS, które blokują porty TLS Tor lub wydruki (`9001`, `9030`, Tor) i blokują zdjęcia publiczne DoH.
   - Objawy: Windows wskazuje ograniczony dostęp lub *bez* Dostęp do Internetu Słucha `127.0.0.1:53`, ale bez cumowania konsultacje wygasają (`upstream_timeout: 5s` w `AdGuardHome.yaml` wygasa jeszcze przed `12s` z mostu `doh-tor-bridge.js`).
   - roztwór: aktywowane mosty **(`snowflake` lub `obfs4`)**z `scripts\tor-bridges.ps1` i użyj profilu**`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS (institutional proxy MITM) lub WPAD / PAC**:
   -  `doh-tor-bridge.js` ściśle ważny z certyfikatem TLS serwera DoH zdalny (`dns.quad9.net`, `cloudflare-dns.com`) przez DoH a Stałe zdjęcia na SOCKS5. Jeśli centrum wymusza proxy HTTPS z własnym certyfikatem przed opuszczeniem lub przechwyceniem SSL bez funkcjonalnego mostu Tor, połączenie TLS nie zostanie zamknięte.
   - Ponadto `scripts/harden-network-protocols.ps1` ustawia `AutoDetect = 0` i `DisableWpad = 1`: jeśli centrum wymaga automatycznego odkrycia WPAD / PAC, aby dać przeglądarkom wyjście HTTP / HTTPS, nawigacja sieciowa zostanie zablokowana nawet jeśli DNS odpowiedziało.
4. **Stosowanie `privacy` (Unbound rekursywne `:5335`)** profil:
   - W `privacy` profil oczyszcza bezpośrednie DNS (`53/UDP`) konsultacje Unbound do root / TLD / autorytatywne serwery. Prawie wszystkie sieci publiczne i uniwersyteckie blokują ruch do `53/UDP` port, który nie idzie do własnego wewnętrznego serwera DNS, co prowadzi do całkowitej `SERVFAIL` i powrót do `tor` profil.
5. **`GoodbyeDPI` (`WinDivert64.sys`) interferencja z NAC 802.1X lub OSP ściśle**:
   - Jeśli centrum korzysta z monitoringu dostępu do sieci (*Nac*), portali 802.1X lub centrali  wrażliwych na rozdrobnienie `ClientHello` / obsługę TTL, `GoodbyeDPI` może uzyskać wszystkie połączenia HTTPS powieszone (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) nawet jak działa DNS.

### Scenariusz 2: Internetowe cięcie przy użyciu VPN + Forteca DNS

Po uruchomieniu **VPN** (uniwersytet jako *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard* lub handlowych jako *Mullvad Przewodniczący*, *PrononVPN*, *Skala*) powyżej **Forteca**mogą zderzyć się**siedem mechanizmów jednocześnie** i wyciąć intranet centrum i Internet:

1. **VPN wirtualny adapter porwania przez `failsafe-dns.ps1` oraz `fortress-analyzer.ps1`**:
   - Oba `Get-TargetAdapters` (`failsafe-dns.ps1`) `Get-FortressAdapters` (`fortress-analyzer.ps1`) wykaz wszystkich adapterów (`Get-NetAdapter -IncludeHidden`) z IP i bez nazwy `*Loopback*` Co? **zawiera wirtualną kartę VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Każdy `1–2 minutos` przepisze DNS z wirtualnego interfejsu VPN zwracając go do `127.0.0.1` (i `::1`) i reaktywuje `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split- DNS Rupture, University Intranet i Windows NRPT zasady**:
   - Uniwersytet VPN zwykle wstrzykiwać wewnętrzne prywatne DNS (`10.x.x.x` / `172.16.x.x`) i **NRPT** (*Nazwa tabeli polityki rozdzielczej*) do rozwiązywania wewnętrznych domen (`*.uni.local`, biblioteki, kampus) przez tunel.
   - Wciskając `127.0.0.1` do adaptera VPN, AdGuard wysyła te wewnętrzne nazwy Tor do Quad9 / Cloudflare, zwracając `NXDOMAIN`. A jeśli Windows próbuje użyć tabeli NRPT do DNS VPN IP przez UDP / TCP `:53`, reguła `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) blokuje je po cichu. Wielu klientów VPN korporacyjnych wykrywa DNS i **obsługi zamknąć tunel lub zablokować całą sieć dla bezpieczeństwa**.
3. **Konflikt frontowy z handlem *Kill- Switch* / WFP VPN (Mull- Tunnel)**:
   - Klienci VPN z ochroną *anty- DNS- wyciek* przez firewall jakikolwiek ruch do `127.0.0.1:53` lub z tunelu, podczas gdy The Fortress 's rules (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) blokować wszelkie próby korzystania z DNS dostawcy VPN. Oba baterie nie przechodzą konsultacji DNS: całkowita utrata łączności (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Zamknięty listą `HaGeZi filter_52`**:
   - Domyślnie uruchomiono listę `config/AdGuardHome.template.yaml` **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)**. Jeśli VPN próbuje rozwiązać domenę swojego wybiegu (`vpn.universidad.edu` lub serwerów komercyjnych) za pośrednictwem AdGuard Home, lista ta może zwrócić `0.0.0.0` / `NXDOMAIN` i uniemożliwić połączenie lub ponowne połączenie tunelu.
5. **Odbudowa obwodów Tor nad VPN i timeout (`5s` vs. `12s`)**:
   - Po wstaniu lub upadku VPN zmienia domyślną tabelę ścieżki systemu Windows. Aktywne obwody `tor.exe` (`9050`) tracą swoją ścieżkę fizyczną i muszą renegocjować 3 *przeskoki do* z tunelu VPN. Podczas tych 10-30 sekund - lub jeśli VPN ma wysoki opóźnienie - `5s` timeout w AdGuard (`upstream_timeout: 5s`) zmniejsza popyt przed `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) kończy, zalewa `SERVFAIL`.
6. **Podwójne rozdrobnienie przez `GoodbyeDPI` + MTU zredukowane z VPN**:
   - Tunele takie jak WireGuard (`MTU ~1420`) lub OpenVPN / IPsec (`MTU 1280–1380`) redukują obciążenie IP. Jeśli `GoodbyeDPI` (`WinDivert`) fragmentuje nagłówek TCP lub TTL do już zamkniętego połączenia ruchu lub interfejsu, sesje HTTPS są zamrożone po rozwiązaniu DNS.
7. **Prywatny asortyment z `VirtualAddrNetworkIPv4 10.192.0.0/10` z Tor**:
   - W `config/torrc.template`, Tor mapia `.onion` w `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Jeżeli sieć uniwersytecka lub pula DHCP VPN przydzieli zdjęcia w tym samym segmencie, nastąpi konflikt routingu z ruchem lokalnym / VPN.

### Specyficzna diagnoza w środowisku uniwersyteckim lub z VPN

Uruchom te komendy na **PowerShell jako Administrator**, aby zobaczyć dokładnie, co odcina sieć:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Jak rozwiązać i bezpiecznie działać na uniwersytecie / VPN

#### Wariant A: Życie z AdGuard + Tor (VPN University Split- DNS lub sieci z cenzurą)

1. Jeśli VPN nie podłączy się, sprawdź protokół konsultacyjny (`http://127.0.0.1:3000`) i dodaj do zasad *Custom Rules* priorytet dla domeny VPN, jeśli `HaGeZi filter_52` go blokuje:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. Zakres timeout idzie w górę, zmieniając profil `censorship` (`upstream_timeout: 10s`) i, jeśli kampus blokuje Tor bezpośrednio, aktywuje mosty `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Jeśli strony internetowe HTTPS są powieszone z aktywowanym lub eduroan VPN podczas rozwiązywania DNS, tymczasowo zatrzymać tylko `GoodbyeDPI` (tunel DNS o Tor pozostaje nienaruszony):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Jeżeli intranet lub VPN wykorzystuje zakres `10.192.0.0/10`, `VirtualAddrNetworkIPv4` w `%APPDATA%\tor\torrc` (lub `C:\AdGuardHome\tor\torrc`) a `172.16.0.0/12` i ponownie uruchamia `tor`.

#### Wariant B: Czysty czas (wewnętrzne portale, WPAD)

> **Ważne:** Nie wystarczy uruchomić `failsafe-dns.ps1 -Restore`, ponieważ `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) i `AdGuardHome_Fortress_Guard` (10 min) zadania przywróciłyby `127.0.0.1` i firewall zasady automatycznie po kilku minutach.

**1. Pożycz twierdzy do uwierzytelnienia wewnętrznego portalu lub wykorzystania niekompatybilnych korporacyjnych VPN:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Reaktywować całą twierdzę po ukończeniu (po przejściu przez wewnętrzny portal lub odłączeniu VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Dodatkowy katalog potencjalnych cięć w połączeniach internetowych

Oprócz scenariuszy uniwersyteckich i VPN poniższa tabela obejmuje wszystkie inne znane awarie, które mogą całkowicie lub częściowo pozostawić sprzęt bez dostępu do Internetu:

| Uzasadnienie | Typowe objawy | Rozpoznanie rozległe | Rozdzielczość |
|---|---|---|---|
| **Hotel / lotnisko / pociąg wewnętrzny portal**| Wi- Fi mówi "Połączony bez Internetu" Przeglądarka nie otwiera strony dostępu HTTPS lub stron internetowych. | `failsafe-dns.ps1` widzi `127.0.0.1:53` żywego i blokuje UDP `:53` do DHCP routera. | Tymczasowe uruchomienie opcji**B (Clean template)** z poprzedniej sekcji w celu uwierzytelnienia portalu i ponownego aktywacji później. |
| **Fold System Watch (NTP / CMOS / dual- boot)**| Prawie**wszystkie domeny** nie powiodły się (`SERVFAIL`) i Tor nie kończy bootstrap nawet jeśli sieć fizyczna ma wyjście. | Sprawdzić czas `Get-Date` oraz `w32tm /query /status`. Tor odrzuca konsensus poza oknem i DNSSEC (`enable_dnssec: true`) unieważnić ważność `RRSIG` Podpisy. | Synchronizuj ręcznie (`w32tm /resync /force` lub Windows Time Regulations) i resetuj `tor` i `AdGuardHome`. |
| **Profil `privacy` (Unbound `5335`) w ISP / router filtrujący `:53` wychodzący** | Podczas przechodzenia do `-Profile privacy` cała nawigacja jest stracona na raz. at `tor` Wracaj. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` odchodzi: Sieć skrótów UDP / TCP `:53` bezpośrednio z Unbound. | Powrót do `tor` profil: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Network IPv6- lub RDNSS `fec0:...` z `aaaa_disabled: true`** | Sieci mobilne lub kampus dual- stop przydzielają tylko funkcjonalny serwer IPv6 lub inny serwer DHCPv6. | `Get-DnsClientServerAddress -AddressFamily IPv6` wyświetla błędy ścieżki operatora DNS lub IPv4 w `Get-NetRoute`. | W sieciach z rzeczywistym rodzimym i nieoperacyjnym stosem IPv6, sprawdź `ClientUseIPv6` w `torrc` i `aaaa_disabled` w `AdGuardHome.yaml`, lub zatrzymaj z opcją B. |
| **Szybki przełącznik WiFi ↔ Ethernet / USB Dock lub** Hibernation Awake | Po wznowieniu pracy laptopa lub zajęciu adaptera Ethernet USB- C (`Ethernet 2`), wszystko daje czas dla 30- 90 s lub nie rozwiązuje. | `watchdog.ps1` tylko synchronizuje `bind_hosts` dla `Wi-Fi` i `Ethernet` verbatim alias i poprzednie sesje TCP / TLS Tor i `doh-tor-bridge.js` są zawieszone. | `Restart-Service tor -Force`, reset `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` i `brave://restart` / `chrome://restart`. |
| **Most DoH / Tor `5336` zatrzymane lub nasycone** | `AdGuardHome` odpowiada na `:53` TCP, ale każde niezamówione zapytanie zwraca `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` nie powiodło się lub `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` pokazuje kolejne błędy TLS / SOCKS5. | Biegnij `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` lub ręcznie resetować `AdGuardHome_Fortress_DoHBridge`. |
| **Ręczne zamknięcie / rozbicie `AdGuardHome` przed uruchomieniem Secure (okno 2 min)** | Nawigacja nagle odcięta po zatrzymaniu AdGuard ręcznie. | `Get-Service AdGuardHome` jest `Stopped`, natomiast `AdGuard_Block_Outbound_DNS_UDP/TCP` pozostaje w `Enabled=True`. | Start `Start-Service AdGuardHome` lub uruchomić `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` natychmiast. |
|  **Niezgodność z `GoodbyeDPI` z EDR, antycheats lub IPS**  | `Resolve-DnsName github.com -Server 127.0.0.1` działa, ale przeglądarka nie działa z `ERR_CONNECTION_RESET` lub nieskończony ładunek. | Poprzez zatrzymanie usługi `GoodbyeDPI` strona ładuje się natychmiast. | `Stop-Service GoodbyeDPI -Force` (jeśli cięcie trwa z resetem, ustaw tryb pracy lub utrzymaj DNS / Tor bez `WinDivert`). |
| **Fałszywy blok selektywny (`ERR_ADDRESS_INVALID` / HaGeZi / Sentinel AI list)** | Jedna lub więcej konkretnych uzasadnionych stron przestaje się otwierać z częściowym upadkiem. | W `http://127.0.0.1:3000` (*Rejestr konsultacji*) domena została zablokowana (`0.0.0.0` przez `blocked_services` lub reguła `ai_dns_guard.js`). | Odblokuj usługę lub dodaj wyjątek `@@||dominio^$important` i uruchom `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Strażnik wlotowy Tor upadł lub udusił** | Tor `Running` oraz `9050`Słucha, ale... `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/`Jest źle i źle. | `scripts\tor-bridges.ps1 -Check` zgłasza trwałą awarię wyjściową lub stagnację bootstrap. | Obróć obwód lub aktywuj most `snowflake` / `obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero Trust Check (sprawdź, czy nie ma nic fałszywego)

Jeśli chcesz sprawdzić empirycznie i niezależnie (poza `test_fortress.ps1` i `verify_snort.ps1`), że firewall blokuje rzeczywiste przecieki do `8.8.8.8` / `853`, że DNSSEC odrzucił `dnssec-failed.org`, że Tor zmienia wyjście IP bez użycia IPS, że `alert.ids` i że Watchdog resuscytować usługi, które zostały utracone w mniej niż `40 s`, po 8 testach **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.pl.md)**.
