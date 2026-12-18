# Weryfikacja i poprawki Twierdzy — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Wersja pakietu: `2.0.4`.**

## Wynik

Pełny zestaw testów zakończył się wynikiem **23/23 zaliczonych testów** po naprawieniu błędów list ACL, sygnału heartbeat, NetBIOS oraz niezawodności testów DNS.

- **Przed:** 20/23.
- **Po:** 23/23.
- **DNS systemu:** `127.0.0.1` (AdGuard Home).
- **Internet:** działa przez AdGuard/Tor; domena `example.com` jest rozwiązywana.
- **Usługi:** AdGuard Home, Tor SOCKS5 `9050`, natywny DNS Tor `5350`, most DoH `5336` oraz watchdog są aktywne.
- **Manifest:** 38 plików, wygenerowany ponownie i możliwy do odczytania.
- **NetBIOS/SMBv1:** wyłączone; oczekuje na ponowne uruchomienie systemu, aby zmiana NetBIOS stała się w pełni skuteczna.

> **Ważna uwaga dotycząca DNS:** na początku tej tury adapter Ethernet miał już ustawiony `127.0.0.1` jako serwer DNS. Podjęto próbę przywrócenia go do DHCP, aby spełnić warunek nieręcznego ustawiania DNS, ale mechanizm failsafe (`AdGuardHome_DNS_Failsafe`) zastosował go ponownie, a ponadto reguły `AdGuard_Block_Outbound_DNS_UDP/TCP` blokują port 53 dla **każdego** programu. Przy DHCP system pozostawał bez rozwiązywania nazw; z `127.0.0.1` działa poprawnie. Pozostawiono `127.0.0.1`, aby nie zerwać połączenia z Internetem. Nie pozostawiono żadnej nowej konfiguracji: był to stan zastany wcześniej, utrzymywany przez failsafe.

## Stan wyjściowy

Pierwsze uruchomienie:

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

Błędy odmowy dostępu pojawiały się również podczas odczytu plików `edition-hardening.report.json` oraz `fortress.manifest.json` z poziomu konta użytkownika.

## Przyczyny źródłowe i poprawki

### 1. Nieaktualny sygnał heartbeat (test 13)

**Przyczyna:** watchdog działał jako `SYSTEM`. Mechanizm `permcheck` w AdGuard Home usuwa wpis `SYSTEM` z listy ACL katalogu podczas uruchamiania, przez co proces nie mógł już zapisywać pliku `watchdog.heartbeat`. Ponadto zadanie `AdGuardHome_Fortress_Watchdog` było zatrzymane.

**Poprawka:**

- Watchdog oraz guard zostały ponownie zarejestrowane na koncie `ARCKANGEL\jpsca` z `LogonType = S4U` oraz `RunLevel = Highest`, a nie jako `SYSTEM`.
- Właścicielem pliku `watchdog.heartbeat` została grupa Administratorzy, z prawem zapisu dla Administratorów i odczytu dla Użytkowników, przy zachowaniu zapisu dla SYSTEM.
- Watchdog został uruchomiony ponownie; sygnał heartbeat zweryfikowano po 10 s, a następnie po 3 s w końcowym zestawie testów.

### 2. Odmowa dostępu do manifestu i raportu (test 21)

**Przyczyna:** diagnostyczne pliki JSON miały listę ACL, która nie uwzględniała prawa odczytu dla `BUILTIN\Users`; zestaw testów działa bez podniesionych uprawnień.

**Poprawka:**

- Użyto `takeown /A` oraz `icacls` z identyfikatorami SID (`*S-1-5-32-545:R`, `*S-1-5-32-544:F`, `*S-1-5-18:F`) na plikach `fortress.manifest.json`, `edition-hardening.report.json`, `network-hardening.state.json` oraz `watchdog.heartbeat`.
- Manifest wygenerowano ponownie za pomocą `integrity-check.ps1 -Create`; 38 plików.
- Manifest oraz raport można odczytać bez podnoszenia uprawnień.

### 3. Oczekujący NetBIOS (test 22)

**Przyczyna:** utwardzanie nie mogło się zakończyć, ponieważ plik `network-hardening.state.json` nie miał prawa zapisu dla Administratorów.

**Poprawka:**

- Naprawiono ACL pliku stanu i uruchomiono `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` z kodem wyjścia 0.
- Wyłączono LLMNR, WPAD, NetBIOS over TCP/IP (1 adapter) oraz serwer SMBv1.
- **Oczekujące:** ponowne uruchomienie systemu, aby NetBIOS i SMBv1 stały się w pełni skuteczne; stan rejestru jest już prawidłowy.

### 4. Podatne na błędy testy DNS (testy 4, 5, 6 i 18)

**Przyczyna:** zestaw testów używał `Resolve-DnsName -QuickTimeout` oraz `nslookup -port`, które działają niespójnie w różnych wersjach systemu Windows i mogły dawać wyniki fałszywie dodatnie lub zawieszenia.

**Poprawka:**

- Sprawdzenia korzystają z `Test-FortressDnsQuery` z `fortress-health.ps1`: prawdziwe zapytanie DNS, jawny limit czasu, jawny port oraz kod RCODE.
- Test 5 (`.onion`) i test 6 (`NXDOMAIN`) używają tej samej sondy.
- Test 18 używa tej sondy względem portu 5335/5336, bez polegania na `nslookup`.
- Test 17 zwraca **WARN**, jeśli DNS jest automatyczny: jest to oczekująca aktywacja końcowa, a nie awaria twierdzy. Z `127.0.0.1` zwraca OK.
- Przegląd wyników fałszywie dodatnich: testy 1/3 odrzucają powiązania poza adresem loopback; test 2 wymaga potwierdzenia `IsTor` przy 3 próbach i limicie czasu 15 s (pierwszy obwód Tor może zająć chwilę); test 14 wymaga aktywnego failsafe; test 16 ostrzega, jeśli brakuje skrótu hash; test 19 ostrzega, jeśli watchdog/guard są wyłączone; test 21 ostrzega, jeśli brakuje `integrity-check.ps1`.

### 5. Watchdog i guard jako SYSTEM

**Przyczyna:** lista ACL AdGuard usuwa konto SYSTEM; guard i watchdog mogły pozostać bez uprawnień do zapisywania logów/heartbeat.

**Poprawka:**

- `watchdog.ps1` i `install_fortress.ps1` rejestrują zadania z bieżącym użytkownikiem (S4U, Highest), gdy nie działają jako SYSTEM.
- Guard zachowuje logikę podnoszenia uprawnień, ale nie wymusza już konta SYSTEM podczas zwykłej instalacji.
- Sygnał heartbeat jest zapisywany na początku każdego cyklu; błąd zapisu nie zatrzymuje watchdoga.

### 6. `repair-system.ps1` zmieniał DNS bez ostrzeżenia

**Przyczyna:** skrypt przypinał `127.0.0.1` na każdym adapterze IPv4 przy każdym uruchomieniu. Z tego powodu Ethernet pozostawał ustawiony ręcznie po przywróceniu DHCP.

**Poprawka:**

- Nowy parametr `-SetSystemDns`. Bez niego skrypt **nie dotyka DNS** i zostawia komunikat w dzienniku.
- Końcowa aktywacja musi być jawna: `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Instalator nadal przypina `127.0.0.1` w ramach instalacji; jest to oczekiwane zachowanie twierdzy.

### 7. Automatyczny DNS nie działa przy regułach zapobiegających wyciekom

**Dowód:** po wykonaniu `Set-DnsClientServerAddress -ResetServerAddresses` interfejs pozostał na `192.168.0.1` z aktywnym DHCP, ale:

- `Resolve-DnsName example.com` przekroczyło limit czasu.
- `Resolve-DnsName example.com -Server 192.168.0.1` również przekroczyło limit czasu.
- `Resolve-DnsName example.com -Server 9.9.9.9` również przekroczyło limit czasu.
- `Resolve-DnsName example.com -Server 127.0.0.1` zwróciło `104.20.23.154`.
- Dziennik failsafe pokazał o 17:40: `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

Reguły `AdGuard_Block_Outbound_DNS_UDP` i `AdGuard_Block_Outbound_DNS_TCP` mają ustawienia `Program = Any`, `RemoteAddress = Any` oraz `RemotePort = 53`; blokują cały ruch DNS z wyjątkiem pętli zwrotnej (loopback), na której nasłuchuje AdGuard. Dlatego stanem funkcjonalnym jest `127.0.0.1`. Mechanizm failsafe `AdGuardHome_DNS_Failsafe` (inny niż `AdGuardHome_Fortress_Failsafe`, który jest wyłączony) stosuje go ponownie co kilka minut.

**Decyzja:** nie wyłączać tego failsafe ani nie otwierać portu 53 bez przeglądu prywatności; zrobienie tego pozbawiłoby system rozwiązywania nazw lub umożliwiło wycieki.

### 8. Kontrolowany test DHCP (17:48)

Uruchomiono `test-dhcp-mode.ps1` z automatycznym przywracaniem w bloku `finally`:

- Wstrzymano `AdGuardHome_DNS_Failsafe`, guarda oraz watchdoga.
- Tymczasowo wyłączono `AdGuard_Block_Outbound_DNS_UDP/TCP`.
- Ethernet pozostawiono na DHCP z DNS `192.168.0.1`.
- Port TCP 53 routera odpowiedział `True`, ale zapytania DNS zostały **odrzucone** (`REFUSED`).
- System oraz HTTPS przestały działać; skrypt natychmiast przywrócił reguły, zadania oraz `127.0.0.1`.
- Użytkownik wyraźnie zatwierdził końcowy stan `127.0.0.1`.

Wniosek: router nie zapewnia użytecznego serwera DNS; DHCP nie może rozwiązywać nazw w tej sieci bez zmiany konfiguracji routera lub zezwolenia na bezpośredni publiczny DNS. Stan `127.0.0.1` jest zatwierdzony i jako jedyny działa poprawnie.

## Zmiany w repozytorium

| Plik | Zmiana |
|---|---|
| `scripts/test_fortress.ps1` | Prawdziwa sonda DNS w testach 4/5/6/18; testy 1/2/3/14/16/19/21 bez wyników fałszywie dodatnich; rzetelne WARN w teście 17 |
| `scripts/watchdog.ps1` | Guard z użytkownikiem S4U, gdy nie działa jako SYSTEM; weryfikacja istniejącego sygnału heartbeat |
| `scripts/install_fortress.ps1` | Kopiuje `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` i `set-adguard-upstreams.js`; watchdog z użytkownikiem S4U |
| `scripts/repair-system.ps1` | Skonsolidowany: ACL, reguły przychodzące 3000/9050, zadania S4U, utwardzanie, oczekiwanie na DNS i manifest. `-SetSystemDns` przypina `127.0.0.1`; bez tej flagi nie dotyka DNS |
| `scripts/test-dhcp-mode.ps1` | Diagnostyka DHCP z automatycznym przywracaniem; nie stanowi części zwykłego środowiska wykonawczego |
| `docs/VERIFICACION-2026-11-28.md` | Ten dokument |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Odnośniki i diagnostyka |

Wdrożone kopie w `C:\AdGuardHome`: `test_fortress.ps1`, `fortress-health.ps1`, `watchdog.ps1` oraz `repair-system.ps1`. Jednorazowe poprawki zostały usunięte; diagnostyka DHCP znajduje się wyłącznie w repozytorium i nie jest kopiowana do środowiska wykonawczego.

## Dowody końcowe

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

Zestaw testów zwraca teraz **kod wyjścia 0 tylko wtedy, gdy `$passed -eq $total`**. Każdy wynik `FAILED` lub `WARN` powoduje **kod wyjścia 1**, dzięki czemu CI lub skrypt nie może zinterpretować niepełnego zestawu jako sukcesu. `repair-system.ps1` również kończy działanie z **kodem wyjścia 1**, jeśli AdGuard nie rozwiązuje nazw po naprawie.

Odtworzone polecenie:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Wynik zapisany w [test-final-20261128.txt](test-final-20261128.txt) oraz w `C:\AdGuardHome\data\test-final-20261128.txt`.

## Ograniczenia i kolejne kroki

1. **Uruchom ponownie system Windows**, aby sfinalizować zmiany NetBIOS/SMBv1. Zestaw testów odczytuje już prawidłowy stan, ale adapter może utrzymywać NetBIOS do czasu ponownego uruchomienia.
2. **Nie uruchamiaj** `test-dhcp-mode.ps1` w godzinach pracy: tymczasowo wyłącza on reguły zapobiegające wyciekom w celu pomiaru DHCP. Przywraca ustawienia automatycznie, ale nie jest to skrypt produkcyjny. Docelowy DNS ustawia się celowo za pomocą `repair-system.ps1 -SetSystemDns`.
3. **Nie wyłączaj `AdGuardHome_DNS_Failsafe`** bez alternatywnego planu: to on utrzymuje DNS na `127.0.0.1`, dopóki AdGuard odpowiada.
4. **Dziennik AdGuard:** `C:\AdGuardHome\AdGuardHome.log` przechowuje stare wpisy, a bieżąca usługa już tam nie zapisuje; nie ma to wpływu na zestaw testów. Jeśli potrzebujesz diagnostyki usługi, przejrzyj konfigurację `log.file`.
5. **GitHub:** opublikowano w gałęzi `main` repozytorium `github.com/jpscalero/adguardhome-tor-dns-fortress` wraz z commitem wersji 2.0.4. Nie utworzono automatycznie żadnego tagu ani wydania (release).

## Repozytorium i publikacja

- Zdalne repozytorium: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git` (`origin`, gałąź `main`).
- Stan: opublikowano w `main` z commitem wersji 2.0.4; zawiera poprzednie zmiany twierdzy, które oczekiwały w drzewie roboczym.
- Nie utworzono automatycznie żadnego tagu ani wydania. Wydanie GitHub jest generowane przez przepływ pracy `release.yml` po uruchomieniu go dla istniejącego tagu.

## Jak wycofać zmiany

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Przed wycofaniem zmian wyeksportuj kopię plików `AdGuardHome.yaml` oraz `config\.env`; manifest nie zastępuje kopii zapasowej danych.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
