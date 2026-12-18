# Rozwiązywanie problemów

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Brak Internetu po instalacji

1. Sprawdź, czy AdGuard odpowiada:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Uruchom mechanizm awaryjny (failsafe) ze śledzeniem:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Jeśli w logu widnieje `EMERGENCY MODE`, DNS jest już ustawiony na `1.1.1.1`, a
   reguły przeciw wyciekom są wyłączone: połączenie sieciowe zostało przywrócone.
   Sprawdź, dlaczego AdGuard nie uruchamia się (`AdGuardHome.log`).

## „Port 53 in use” lub AdGuard nie uruchamia się

Usługa `SharedAccess` (ICS) przejmuje ten port. Instalator ją neutralizuje; jeśli coś
ponownie ją włączy (aktualizacja, mobilny hotspot), uruchom ponownie:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Uwaga: przy wyłączonej usłudze `SharedAccess` **mobilny hotspot Windows nie
działa**. Tethering przez USB działa.

## DNS działa, ale domeny `.onion` nie działają

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Jeśli nie ma takiego punktu końcowego, w `torrc` brakuje wpisu `DNSPort`. Skopiuj
`config/torrc.template` i zrestartuj usługę Tor.

## Tor łączy się, ale opóźnienie jest bardzo wysokie

Jest to normalne: każde niebuforowane zapytanie przechodzi przez trzy węzły. Upewnij się,
że pamięć podręczna AdGuard jest aktywna oraz że wartość `MaxCircuitDirtiness` nie jest
zbyt niska (zalecana wartość to 1800 s). Jeśli dostawca internetu (ISP) ogranicza ruch Tor,
włącz mostki (bridges) w `torrc`.

## Strażnik (sentinel) nie uruchamia się lub restartuje się w pętli

Watchdog nie uruchamia go już ponownie, gdy brakuje poświadczeń. Sprawdź:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Typowe przyczyny:

| Objaw w logu | Przyczyna | Rozwiązanie |
|---|---|---|
| `missing ADGUARD_PASSWORD` | Brak pliku `.env` lub jest pusty | Utwórz `config/.env` na podstawie `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Brak klucza | Ustaw klucz lub `AI_MODE=off` |
| `No launcher` w `watchdog.log` | Pliki `.cmd` nie zostały skopiowane | Uruchom instalator ponownie |

## Wiele nagromadzonych procesów `wscript.exe`

Był to błąd wersji 1.0.0: watchdog uruchamiał nowy program startowy co 30 s bez
sprawdzania, czy poprzedni już działa. Wersja 2.0.0 zapobiega temu dzięki wykrywaniu
działającego programu startowego i 5-minutowemu okresowi odczekiwania. Aby wyczyścić
pozostałe procesy:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome lub Edge ignorują filtrowanie

Mają własny mechanizm DoH. Zastosuj zasady (policy) i sprawdź na stronie `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## Zestaw testów zgłasza WARNING przy sprawdzeniu wabika (decoy)

Jeśli wabik został uruchomiony przez konto SYSTEM, jego wiersz poleceń nie jest czytelny
bez podniesienia uprawnień. Jest to **ostrzeżenie** (warning), a nie rzeczywisty błąd:
uruchom zestaw testów jako administrator.

## Chcę cofnąć wszystkie zmiany

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Zachowuje konfigurację, logi i kopie zapasowe, chyba że dodasz flagę `-RemoveData`.

## Watchdog nie aktualizuje sygnału heartbeat (test 13)

Jeśli plik `watchdog.heartbeat` jest nieaktualny od godzin lub dni, sprawdź zadanie i jego
tożsamość:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard uruchamia `permcheck`, który może usunąć konto SYSTEM z listy ACL katalogu.
Dlatego watchdog musi działać na koncie użytkownika-administratora w trybie S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Jeśli nie można odczytać/zapisać pliku, napraw jego ACL z konsoli z podniesionymi uprawnieniami:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Nie rejestruj ponownie watchdoga jako SYSTEM: lista ACL może go usunąć przy następnym
uruchomieniu AdGuard.

## Wi-Fi lub IPv6 nadal korzystają z routera

Jeśli interfejs zachowuje adres `192.168.0.1` lub DNS IPv6 `fec0:...`, problem nie leży
w AdGuard, lecz w konfiguracji karty sieciowej. Sprawdź wszystkie interfejsy, w tym
wirtualne i rozłączone:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

W konsoli **z uprawnieniami administratora** ponownie zastosuj failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Prawidłowy stan to `127.0.0.1` dla IPv4 na każdym interfejsie innym niż loopback
posiadającym adres IP. Jeśli stos IPv6 jest włączony, dodaj `::1`, a test 17 wykona
rzeczywiste zapytanie IPv6. Jeśli jest wyłączony przez zasady (`DisabledComponents=255`),
nie ma adresu IPv6 do skonfigurowania i zestaw testów akceptuje IPv4 jako stan kompletny.
Szczegóły: [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.pl.md).

## DNS samoczynnie wraca na 127.0.0.1

Jest to oczekiwane zachowanie mechanizmu awaryjnego `AdGuardHome_DNS_Failsafe`: jeśli
AdGuard odpowiada, ustawia on `127.0.0.1`, aby system nigdy nie pozostał bez DNS.
Nie jest to ani wyciek, ani błąd testu 17.

Reguły `AdGuard_Block_Outbound_DNS_UDP` oraz `AdGuard_Block_Outbound_DNS_TCP`
blokują port 53 dla **każdego** programu (`Program=Any`), w tym dla routera. Dlatego
DHCP (`192.168.0.1`) nie rozpoznaje nazw; jedynym działającym stanem jest
`127.0.0.1`. Sprawdź za pomocą:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Skrypt `test-dhcp-mode.ps1` służy do diagnostyki: tymczasowo wyłącza reguły DNS
dla portu 53, mierzy DHCP i **przywraca wyłącznie** `127.0.0.1`, reguły oraz
zadania. Nie używaj go jako stałej konfiguracji. Aby celowo ustawić DNS, użyj:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

W tej sieci router odrzuca ruch DNS nawet przy wyłączonych regułach, więc DHCP nie
rozpoznaje nazw. Nie otwieraj portu 53 w nadziei, że to naprawi problem.

## NetBIOS po zabezpieczeniu nadal ma wartość 1/2

Rejestr ma już ustawioną wartość `NetbiosOptions=2`, ale karta sieciowa może zachować
poprzedni stan do czasu ponownego uruchomienia. Uruchom `harden-network-protocols.ps1`
i uruchom ponownie system Windows; nie ma potrzeby ponownego uruchamiania zabezpieczania.

## Odmowa dostępu do fortress.manifest.json (test 21)

Manifest nie zawiera żadnych tajnych danych i musi być czytelny bez podnoszenia uprawnień.
W konsoli z uprawnieniami administratora:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Wygeneruj manifest ponownie po zmianie skryptów; w przeciwnym razie test 21 również
zakończy się niepowodzeniem z powodu nieaktualnego skrótu (hash).

## Tor zablokowany: mostki (`tor-bridges.ps1`)

Jeśli uruchamianie (bootstrap) sieci Tor zatrzymuje się lub testy wyjścia stale zawodzą:

```powershell
# Diagnostyka i walidacja torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Zapewnienie ControlPort 9051, jeśli brakuje w torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Próba na sucho (dry-run) i zastosowanie snowflake (lub obfs4 z -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Cofnięcie mostków
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alerty nie docierają (`fortress-alerts.ps1`)

1. Sprawdź bieżący status (tokeny pozostają zamaskowane):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Potwierdź, że w `config\.env` ustawiono `ALERTS_ENABLED=1`.
3. `NTFY_URL` akceptuje wyłącznie `https://` lub `http://127.0.0.1` / `http://localhost`
   (zewnętrzne adresy HTTP bez szyfrowania są odrzucane, aby metadane hosta nigdy nie
   były przesyłane otwartym tekstem).
4. Jeśli alert został pominięty jako `rate-limited`, oznacza to, że wciąż znajduje się w
   okresie `ALERT_MIN_INTERVAL` (domyślnie 300 s na kod zdarzenia).

## Rotacja wycofana (`rotate-upstream.ps1`)

Jeśli `rotate-upstream.ps1` wycofuje zmianę (`rolledBack=true` w
`data\upstream-rotation.state.json`), kopia zapasowa `.bak-rotation-*` została przywrócona
automatycznie, ponieważ `--check-config`, niezmiennik YAML lub test po przełączeniu
na `127.0.0.1:53` zakończył się niepowodzeniem. Sprawdź kandydatów i wykonaj próbę
na sucho bez zapisu:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Prawidłowa strona wyświetla `ERR_ADDRESS_INVALID` (np. `netflix.com`)

Snort działa w pasywnym trybie IDS i **nie** odrzuca ruchu. Jeśli przeglądarka wyświetla
`ERR_ADDRESS_INVALID`, AdGuard Home zwraca `0.0.0.0`, ponieważ dana usługa jest włączona
w sekcji `filtering.blocked_services.ids` lub pasuje do reguły blokującej w
`C:\AdGuardHome\AdGuardHome.yaml`.

1. Sprawdź przyczynę blokady w panelu WWW (`http://127.0.0.1:3000` -> *Filtry -> Zablokowane usługi* lub *Dziennik zapytań*).
2. W razie potrzeby odblokuj usługę, wyczyść pamięć podręczną DNS systemu Windows (`Clear-DnsClientCache`) i wymuś pełne przeładowanie strony (`Ctrl+F5`).

## `snort.exe -V` lub `SnortIDS` kończy się błędem z powodu 32-bitowych bibliotek DLL lub `Npcap`

Oficjalny instalator Snort 2.9.20 Win64 dostarcza 32-bitowe biblioteki DLL WinPcap (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) w katalogu `C:\Snort\bin\`. Uruchom `scripts\setup-snort.ps1` (lub przenieś je do `C:\Snort\bin\legacy-x86-winpcap-bak\` i dodaj `C:\Windows\System32\Npcap` na początku zmiennej systemowej `PATH`) bez naruszania `WinDivert`.

Aby zweryfikować cały stos IDS + Fortress jednym kliknięciem, kliknij dwukrotnie `COMPROBAR_SNORT.cmd` (lub uruchom `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Korzystanie z The Fortress na uczelniach, w miejscach pracy oraz z VPN

Podłączenie hosta **The Fortress** do sieci instytucjonalnej (kampus uczelniany, *eduroam*, szpital, sieć firmowa) lub połączenie go z siecią **VPN** (instytucjonalną lub komercyjną) wywołuje określone interakcje między lokalnymi regułami Windows Filtering Platform (WFP), tunelami Tor/`WinDivert` oraz wirtualnymi kartami sieciowymi. Poniżej znajduje się dokładna analiza warstwa po warstwie, gdy w takich środowiskach zanika dostęp do Internetu.

```mermaid
flowchart TD
    Net["🏫 Sieć uczelniana / korporacyjna lub VPN"] --> Gate{"Captive portal lub blokada Tor/53?"}
    Gate -->|"Captive portal / Brak Internetu przed logowaniem"| Fail1["⚠️ Failsafe widzi aktywne TCP 127.0.0.1:53<br/>NIE uruchamia EMERGENCY; zapora blokuje :53 DHCP"]
    Gate -->|"Zapora NGFW blokuje Tor lub UDP :53"| Fail2["⚠️ Zablokowany Tor 9050 lub Unbound 5335<br/>Mostek 5336 zwraca SERVFAIL"]
    Gate -->|"Aktywny Split-DNS VPN lub Kill-Switch"| Fail3["⚠️ failsafe/analyzer wymuszają 127.0.0.1 na karcie VPN<br/>Blokada :53/NRPT psuje intranet lub Kill-Switch"]
    Gate -->|"Filtr HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 blokuje hosta VPN lub WinDivert<br/>fragmentuje pakiety VPN o niskim MTU"]
```

### Scenariusz 1: Brak Internetu na uczelni / w instytucji przy użyciu samego Fortress DNS

Nawet gdy **żaden VPN** nie jest jeszcze aktywny, dostęp do Internetu w uczelnianym Wi-Fi lub sieci przewodowej może zaniknąć z pięciu konkretnych powodów technicznych:

1. **Zakleszczenie w pętli zamkniętej przez captive portal (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` weryfikuje stan AdGuard poprzez test gniazda TCP pod adresem `127.0.0.1:53` (`Test-AdGuard53`), a nie poprzez rozwiązywanie domen zewnętrznych (celowo, aby uniknąć fałszywych alarmów, gdy pojedynczy serwer nadrzędny zawiesi się).
   - Ponieważ proces `AdGuardHome.exe` nadal działa lokalnie, failsafe **NIE wchodzi w tryb `EMERGENCY MODE`**: utrzymuje `127.0.0.1` na karcie Wi-Fi oraz pozostawia włączone reguły `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - Brama sieci kampusowej przechwytuje lub wymaga użycia wewnętrznego DNS z DHCP (`10.x.x.x` / `172.16.x.x`), aby rozwiązać adres portalu logowania przed zezwoleniem na ruch wychodzący. Tymczasem Tor (`9050`) nie może się uruchomić -> `doh-tor-bridge.js` (`5336`) zwraca `SERVFAIL`, a Windows nie może rozwiązać adresu portalu przez zwykłe UDP `:53`, ponieważ blokuje je zapora.
2. **Zapora kampusowa blokująca bezpośrednie węzły Tor lub publiczne adresy IP DoH**:
   - Instytucjonalne zapory NGFW/IPS często blokują porty katalogowe/OR sieci Tor (`9001`, `9030`, odciski palców TLS sieci Tor) oraz znane adresy IP serwerów DoH.
   - Objaw: Windows pokazuje ograniczony dostęp lub *Brak Internetu*; `127.0.0.1:53` odpowiada lokalnie, lecz niebuforowane zapytania przekraczają limit czasu (`upstream_timeout: 5s` w `AdGuardHome.yaml` wygasa nawet przed upływem limitu `12s` w `doh-tor-bridge.js`).
   - Rozwiązanie: włącz **mostki Tor (`snowflake` lub `obfs4`)** za pomocą `scripts\tor-bridges.ps1` i przełącz się na profil **`censorship`** (`upstream_timeout: 10s`).
3. **Instytucjonalna inspekcja TLS (proxy MITM) lub obowiązkowe proxy WPAD/PAC**:
   - `doh-tor-bridge.js` rygorystycznie weryfikuje certyfikat TLS względem `dns.quad9.net` / `cloudflare-dns.com` na stałych adresach IP przez SOCKS5. Jeśli sieć kampusowa wymusza proxy HTTPS MITM przed dostępem do sieci zewnętrznej, ścisła weryfikacja TLS kończy się bezpiecznym odrzuceniem połączenia, chyba że mostki Tor ominą to proxy.
   - Ponadto `scripts/harden-network-protocols.ps1` ustawia `AutoDetect = 0` i `DisableWpad = 1`: jeśli instytucja wymaga automatycznego wykrywania WPAD/PAC do dostępu do sieci WWW, przeglądarki będą się zawieszać nawet wtedy, gdy DNS działa.
4. **Korzystanie z profilu `privacy` (rekurencyjny Unbound `:5335`)**:
   - Profil `privacy` wysyła bezpośrednie, nieszyfrowane zapytania `53/UDP` z Unbound do głównych (root), TLD i autorytatywnych serwerów nazw. Praktycznie wszystkie sieci kampusowe i publiczne blokują bezpośredni wychodzący ruch `53/UDP` poza własnymi serwerami DNS z DHCP, co powoduje natychmiastowe całkowite `SERVFAIL` aż do powrotu na profil `tor`.
5. **Konflikt `GoodbyeDPI` (`WinDivert64.sys`) z 802.1X NAC lub rygorystycznymi urządzeniami pośredniczącymi (middlebox)**:
   - Sieci wykorzystujące agenty NAC lub urządzenia DPI odrzucające dzielenie pakietu TCP `ClientHello` / manipulacje TTL mogą po cichu zrywać połączenia HTTPS (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) tuż po pomyślnym rozwiązaniu nazwy DNS.

### Scenariusz 2: Brak Internetu podczas łączenia VPN + The Fortress DNS

Włączenie sieci **VPN** (instytucjonalnej, takiej jak *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard*; lub komercyjnej, takiej jak *Mullvad*, *ProtonVPN*, *Tailscale*) na warstwie **The Fortress** może uruchomić **siedem kolidujących ze sobą mechanizmów awarii**, które odcinają zarówno intranet uczelniany, jak i publiczny Internet:

1. **Wirtualna karta VPN nadpisywana z powrotem na `127.0.0.1` przez `failsafe-dns.ps1` i `fortress-analyzer.ps1`**:
   - Zarówno `Get-TargetAdapters` (`failsafe-dns.ps1`), jak i `Get-FortressAdapters` (`fortress-analyzer.ps1`) dopasowują wszystkie karty (`Get-NetAdapter -IncludeHidden`) posiadające adres IP i nienazywające się `*Loopback*` — co **obejmuje każdą wirtualną kartę sieciową VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Co `1–2 minuty` nadpisują one DNS karty VPN z powrotem na `127.0.0.1` (`::1`) i ponownie włączają `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Uszkodzenie Split-DNS, intranetu uczelnianego oraz reguł Windows NRPT**:
   - Uczelniane/korporacyjne sieci VPN dostarczają prywatne serwery DNS (`10.x.x.x` / `172.16.x.x`) oraz reguły Windows **NRPT** (*Name Resolution Policy Table*) dla wewnętrznych sufiksów domen (`*.uni.local`, portale uczelniane).
   - Gdy karta VPN zostanie wymuszona na `127.0.0.1`, AdGuard przekazuje te wewnętrzne nazwy hostów przez Tor do Quad9/Cloudflare (`NXDOMAIN`). Jeśli Windows kieruje je przez NRPT bezpośrednio do DNS `53/UDP/TCP` sieci VPN, reguła `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) po cichu je odrzuca. Wielu klientów VPN wykrywa błąd DNS lub manipulację zasadami i **zrywa tunel albo blokuje cały ruch**.
3. **Bezpośrednia kolizja z funkcjami Kill-Switch / regułami WFP komercyjnych VPN typu Full-Tunnel**:
   - Reguły przeciw wyciekom komercyjnych VPN często blokują lokalny DNS na pętli zwrotnej `127.0.0.1:53` lub pakiety spoza tunelu, podczas gdy reguły WFP The Fortress (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) blokują serwery DNS dostawcy VPN. Obie zapory wzajemnie odrzucają swój ruch DNS (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Punkt końcowy VPN zablokowany przez `HaGeZi filter_52`**:
   - `config/AdGuardHome.template.yaml` domyślnie włącza listę **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)**. Gdy klient VPN rozwiązuje nazwę swojej bramy (`vpn.university.edu` lub komercyjne przekaźniki) przez AdGuard Home, ta lista może zwrócić `0.0.0.0` / `NXDOMAIN` i zablokować nawiązanie lub ponowne połączenie tunelu.
5. **Przebudowa obwodów Tor-over-VPN i niezgodność limitów czasu (`5s` vs `12s`)**:
   - Przełączenie VPN zmienia trasę domyślną systemu Windows, podczas gdy `tor.exe` (`9050`) utrzymuje gniazda powiązane z poprzednim łączem -> Tor musi odbudować 3-węzłowe obwody *wewnątrz* tunelu VPN (10–30 s). Parametr `upstream_timeout: 5s` w AdGuard wygasa, zanim `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) zwróci odpowiedź, zalewając zapytania błędami `SERVFAIL`.
6. **Podwójna fragmentacja (`GoodbyeDPI` + niższe MTU sieci VPN)**:
   - WireGuard (`MTU ~1420`) oraz OpenVPN/IPsec (`MTU 1280–1380`) zmniejszają rozmiar ładunku (payload). Połączenie tego z dzieleniem nagłówków TCP i manipulacją oknem przez `WinDivert` powoduje zawieszanie się uzgodnień TLS (`ERR_CONNECTION_TIMED_OUT`).
7. **Kolizja podsieci z `VirtualAddrNetworkIPv4 10.192.0.0/10` sieci Tor**:
   - W `config/torrc.template` Tor mapuje usługi `.onion` w zakresie `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). Jeśli sieć kampusowa lub pula adresów VPN przydziela adresy z tego zakresu, routing koliduje z wirtualną podsiecią Tor.

### Diagnostyka w środowiskach uczelnianych lub VPN

Uruchom poniższe polecenia w **PowerShell z uprawnieniami administratora**:

```powershell
# 1. Sprawdzenie DNS przypisanego do każdego interfejsu (w tym ukrytych kart/VPN)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Sprawdzenie instytucjonalnych reguł NRPT i tras domyślnych
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Sprawdzenie logów mostka DoH/Tor, analizatora i mechanizmu failsafe
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Wyizolowanie, czy problem dotyczy DNS, węzła wyjściowego Tor, czy TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Bezpieczna obsługa i procedury naprawcze

#### Opcja A: Współistnienie z aktywnym AdGuard + Tor (uczelniany VPN Split-DNS lub cenzurowane Wi-Fi)

1. Dodaj bramę instytucjonalnego VPN do listy dozwolonych w AdGuard w sekcji *Własne reguły filtrowania* (`http://127.0.0.1:3000`), aby `HaGeZi filter_52` nigdy jej nie blokował:
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. Przełącz się na profil `censorship` (`upstream_timeout: 10s`) i włącz mostki `snowflake`, jeśli przekaźniki Tor są zablokowane:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Jeśli strony HTTPS zawieszają się w uczelnianym Wi-Fi lub przez VPN mimo działającego DNS, zatrzymaj wyłącznie `GoodbyeDPI` (DNS przez Tor pozostaje aktywny):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Jeśli instytucjonalna sieć LAN/VPN używa zakresu `10.192.0.0/10`, zmień `VirtualAddrNetworkIPv4` w `%APPDATA%\tor\torrc` (lub `C:\AdGuardHome\tor\torrc`) na `172.16.0.0/12` i zrestartuj `tor`.

#### Opcja B: Czysta pauza tymczasowa (captive portal, obowiązkowy WPAD/PAC lub niezgodny VPN z Kill-Switch)

> **Ważne:** Samo uruchomienie `failsafe-dns.ps1 -Restore` nie wystarczy, ponieważ zadania `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) oraz `AdGuardHome_Fortress_Guard` (10 min) w ciągu kilku minut automatycznie przywrócą `127.0.0.1` i reguły zapory.

**1. Czyste wstrzymanie The Fortress na czas uwierzytelniania lub korzystania z niezgodnego VPN:**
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

# Przywrócenie automatycznego DNS DHCP na kartach i wyłączenie reguł WFP przeciw wyciekom
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Tylko jeśli sieć uczelniana wymaga automatycznego wykrywania proxy WPAD / PAC:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Ponowne uzbrojenie The Fortress po zakończeniu (po zalogowaniu w captive portal lub po rozłączeniu VPN):**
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
# Jeśli wcześniej uruchomiono network -Undo:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Rozszerzony katalog przyczyn przerw w dostępie do Internetu

Poza środowiskami uczelnianymi i VPN poniższa tabela obejmuje wszystkie pozostałe znane przyczyny całkowitej lub częściowej utraty Internetu w systemie Windows 11/10 z tym stosem:

| Przyczyna przerwy | Typowy objaw | Dokładna diagnoza | Rozwiązanie |
|---|---|---|---|
| **Captive portal (hotel, lotnisko, pociąg, szpital)** | Wi-Fi pokazuje „Połączono, brak internetu”; strona logowania nigdy się nie otwiera. | `failsafe-dns.ps1` widzi otwarty port TCP `127.0.0.1:53` i utrzymuje blokadę `:53/UDP` w stronę serwera DHCP routera. | Użyj **Opcji B (Czysta pauza tymczasowa)** powyżej, aby się zalogować, a następnie ponownie uzbrój ochronę. |
| **Rozsynchronizowanie zegara systemowego (zablokowany NTP / rozładowana bateria CMOS / dual-boot)** | Prawie **wszystkie** domeny zwracają `SERVFAIL`, a Tor odmawia uruchomienia mimo działającego łącza. | Sprawdź `Get-Date` oraz `w32tm /query /status`. Tor odrzuca przesunięte znaczniki czasu konsensusu, a DNSSEC (`enable_dnssec: true`) traktuje prawidłowe podpisy `RRSIG` jako wygasłe. | Wymuś synchronizację czasu (`w32tm /resync /force` lub ustawienia Data i godzina w Windows) i zrestartuj `tor` oraz `AdGuardHome`. |
| **Profil `privacy` (Unbound `5335`) zablokowany przez filtr `:53` operatora/sieci publicznej** | Internet znika natychmiast po przełączeniu na `-Profile privacy`, działa na profilu `tor`. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` przekracza limit czasu, ponieważ bezpośredni ruch wychodzący `53/UDP` jest blokowany wyżej w sieci. | Wróć do profilu `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Sieci wyłącznie IPv6 lub fałszywy RDNSS (`fec0:...`) vs `aaaa_disabled: true`** | Tethering mobilny lub sieć kampusowa wyłącznie IPv6 zapewnia łączność tylko IPv6 albo narzuca DNS IPv6 operatora. | `Get-DnsClientServerAddress -AddressFamily IPv6` pokazuje obcy serwer DNS lub brakuje domyślnej trasy IPv4 w `Get-NetRoute`. | Sprawdź `ClientUseIPv6` w `torrc` oraz `aaaa_disabled` w `AdGuardHome.yaml`, albo tymczasowo wstrzymaj ochronę przez Opcję B. |
| **Uśpienie/hibernacja lub przełączenie Wi-Fi <-> stacja dokująca USB/tethering (`Wi-Fi 2`, `Ethernet 2`)** | Po wybudzeniu lub zmianie karty sieciowej zapytania wiszą przez 30–90 s lub ciągle zawodzą. | `watchdog.ps1` synchronizuje `bind_hosts` tylko dla dosłownych aliasów `Wi-Fi` i `Ethernet`, a nieaktualne gniazda TCP/HTTP2 pozostają otwarte w Tor i `doh-tor-bridge.js`. | `Restart-Service tor -Force`, zrestartuj `AdGuardHome_Fortress_DoHBridge`, uruchom `Clear-DnsClientCache` oraz `brave://restart` / `chrome://restart`. |
| **Mostek DoH/Tor `5336` wyłączony lub zablokowany w kolejce** | `AdGuardHome` odpowiada na TCP `:53`, ale wszystkie niebuforowane domeny zwracają `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` kończy się błędem lub `C:\AdGuardHome\doh-bridge.log` pokazuje powtarzające się błędy SOCKS5/TLS. | Uruchom `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` lub zrestartuj `AdGuardHome_Fortress_DoHBridge`. |
| **Ręczne/nieoczekiwane zatrzymanie `AdGuardHome` w 2-minutowym oknie failsafe** | Przeglądanie stron przestaje działać tuż po zatrzymaniu AdGuard do czasu uruchomienia kolejnego cyklu failsafe. | `Get-Service AdGuardHome` ma stan `Stopped`, podczas gdy reguły `AdGuard_Block_Outbound_DNS_UDP/TCP` pozostają włączone. | Uruchom `Start-Service AdGuardHome` lub wywołaj `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **`GoodbyeDPI` niezgodny z EDR, systemem anti-cheat lub rygorystycznym DPI operatora** | `Resolve-DnsName github.com -Server 127.0.0.1` kończy się sukcesem, jednak przeglądarki zawieszają się (`ERR_CONNECTION_RESET`). | Zatrzymanie `GoodbyeDPI` natychmiast przywraca ładowanie stron. | `Stop-Service GoodbyeDPI -Force` (utrzymuje aktywną pełną ochronę DNS-over-Tor). |
| **Selektywne fałszywe blokady (`ERR_ADDRESS_INVALID` / HaGeZi / Strażnik AI)** | Wybrane prawidłowe usługi lub sieci CDN nie ładują się, podczas gdy inne działają. | Sprawdź *Dziennik zapytań* pod adresem `http://127.0.0.1:3000` pod kątem `0.0.0.0` (`blocked_services`) lub dynamicznych reguł kwarantanny z `ai_dns_guard.js`. | Odblokuj usługę lub dodaj `@@||domain^$important`, a następnie uruchom `Clear-DnsClientCache` i `Ctrl+F5`. |
| **Martwy węzeł wejściowy Tor (Entry Guard) lub ograniczanie ruchu przez ISP** | Usługa `tor` ma stan `Running` na porcie `9050`, lecz `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` wielokrotnie zawodzi. | `scripts\tor-bridges.ps1 -Check` zgłasza ciągłe błędy wyjścia (exit). | Zmień obwody (`SIGNAL NEWNYM`) lub włącz `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Weryfikacja Zero-Trust (dowód, że nic nie jest symulowane)

Aby empirycznie i niezależnie zweryfikować (poza `test_fortress.ps1` i `verify_snort.ps1`), że zapora sieciowa blokuje rzeczywiste wycieki na `8.8.8.8`/`853`, DNSSEC odrzuca `dnssec-failed.org`, Tor faktycznie tuneluje ruch poza Twojego operatora ISP, plik `alert.ids` rośnie bajt po bajcie na prawdziwych ramkach, a Watchdog przywraca zatrzymane usługi w `< 40 s`, wykonaj 8 testów opisanych w **[VERIFICACION-CERO-CONFIANZA.en.md](VERIFICACION-CERO-CONFIANZA.pl.md)**.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
