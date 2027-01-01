# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Wszystkie znaczące zmiany tego projektu zostaną udokumentowane w tym pliku.

Format oparty jest na [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/), a projekt ten jest zgodny z [Semantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Wydanie 3.0.0 — Forteca DNS + Fortress XDR Local v4.5.2 + Snort 76 reguł + Kompleksowa Modernizacja

- **Zintegrowany Fortress XDR Local (`fortress-xdr/`, v4.5.2):** kompletny kod źródłowy bez ciężkich binariów/modeli w Gicie: API loopback `127.0.0.1:18443` z tokenem Bearer 256-bit, 4 silniki ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) z weryfikacją SHA-256 fail-closed (`xdr_integrity.py`), 400 reguł Sigma, leniwe YARA (TTL 120 s), natywny czytnik **Sysmon `wevtapi.dll`** bez podprocesów PowerShell (`xdr_sysmon.py`), działające `<NetworkConnect onmatch="exclude">` w `sysmon-fortress.xml`, strumieniowy sensor **JA4** (`tshark`), detektor **DNS Bypass** (Sysmon 3 vs 22 + pamięć podręczna `Dnscache` + deduplikacja 60 s), **Memscan RWX** zgodny z HVCI, **Graf Czasowy** anty-FP, ścisły filtr trwałości w rejestrze oraz **LLM 8B na żądanie** (`Foundation-Sec-8B` + Adwokat Diabła) z blokadą `_start_lock`, czyszczeniem osieroconych procesów `llama-server.exe` i **0 MiB VRAM w spoczynku**.
- **Rozszerzony AI DNS Sentinel (`scripts/ai_dns_*.js`):** nowe moduły `ai_dns_features.js` (18 sygnałów: DGA, phishing/homoglify, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (respektowana allowlista), `ai_dns_llm.js` i `ai-fortress-triage.ps1`, z mostkiem do Fortress XDR `:18443` oraz ścisłą redakcją poza trybem `AI_MODE=full`.
- **Snort IDS rozszerzony z 56 do 76 reguł (`config/local.rules`, `extras/snort/local.rules` i `threshold.append`):** 20 nowych reguł (`SID 1000114`–`1000133`) zwalidowanych przez `snort.exe -T`, obejmujących wycieki DoH TCP/UDP `443` i SNI, ponadwymiarowe zapytania DNS UDP (tunneling), serie zapytań DNS TCP, wyciek `.onion`, nowoczesne porty C2 (Cobalt Strike/Sliver/IRC), ruch boczny (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) oraz serie NTP.
- **Utwardzenie ACL i stabilność sieci:** `Grant-Acl` (`scripts/repair-system.ps1`) i `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) automatycznie usuwają rezydualne jawne wpisy ACE lokalnych kont (`S-1-5-21-...`); ulepszenia Fazy 4l, stopniowany Watchdog v3.1 oraz reaktywna rotacja w `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, dokumentacja i Plan Rozwoju:** przepływy pracy zaktualizowane do akcji Node 24 przypiętych przez SHA + **CodeQL v4 (JavaScript + Python)**, **174 testy automatyczne** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), pełna aktualizacja w 12 językach plików `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` oraz Wiki GitHuba, a także **28 zgłoszeń RFC (`#6`–`#33`)**, **5 Kamieni Milowych** i `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Wersja 2.3.0 — audyt integralny 3–4k

- **Streszczenie**: łączy fazy audytu integralnego 3, 4 i 4b–4k (ponad 12 commitów, od `1dba99e` do `87e2f21`) na bazie 2.2.10, z prywatnością fail-closed, ACL Snorta według zakresów, globalnymi blokadami bez `Users`, DoH IPv6 w nftables i dokumentacją w 12 językach.
- **Rozwiązane blokery (F-01..F-31, według kategorii)**: bezpieczeństwo i prywatność (fail-closed domyślnie, kontrola HTTP 2xx, czyszczenie nagłówków, izolacja SOCKS); współbieżność i blokady (`Global\FortressStateLock`, watchdog, analizator i failsafe); uprawnienia i wdrożenie (zweryfikowana ścisła ACL, sprawdzanie `$LASTEXITCODE`, wdrożone `verify_snort.ps1` i `uninstall_fortress.ps1`); Snort (threshold, mutex, reguły i fałszywe alarmy); oraz jakość (CI, PSSA, i18n anti-stub i walidatory).
- **Zmiany zachowania**: failsafe jest domyślnie fail-closed, a tryb awaryjny wymaga `FAILSAFE_ALLOW_FAILOPEN=1`; ACL `C:\Snort` jest stosowana według zakresów z RX na skryptach; globalne mutexy usuwają `Users`; `nftables-fortress.sh` blokuje DoH IPv6 na 443 TCP/UDP; `install_fortress.ps1` i `setup-snort.ps1` wdrażają `verify_snort.ps1` i `uninstall_fortress.ps1`; PSScriptAnalyzer ma 0 blokerów.
- **Nowe pliki**: `config/public_suffix_list.dat` (prawdziwa PSL dla strażnika) i `verify_snort.ps1` wdrożony w `C:\AdGuardHome` i `C:\Snort`.
- **Odłożone po wydaniu**: F-25 (digesty Docker), F-26 (ryzyka nieodłączne), F-36 (czyszczenie hosta) i 4k-mini-3 (4 drobne obserwacje).

## [2.2.10] - 2026- 12- 18

### Fazy 4–4j — audyt integralny, wdrażalny watcher Snorta i dokumentacja (2026-12-20)

- **Faza 4 (`1dba99e`)**: korekta forensyczna usterek audytu `e8a597b`: failsafe według profilu, ścisły ACL w `repair-system.ps1` i `protect-fortress.ps1`, IPv6 w failsafe, `event_filter` Snorta i dokumentacja 7 reguł bazowych w 12 językach.
- **Faza 4b (`4075f12`)**: korekta punktowa: osobna blokada `Global\FortressAnalyzer` oddzielona od watchdoga, `fortress-health.ps1` i obowiązkowe blokady w `setup-snort.ps1` oraz plan ACL Snorta według zakresów.
- **Faza 4c (`2cb25ea`)**: `protect-fortress.ps1` buduje argumenty `icacls` z osobnymi uprawnieniami i propaguje kod wyjścia; `setup-snort.ps1` unika samokopii `revert_snort.ps1`.
- **Faza 4d (`bfaf825`)**: samokopia `watchdog.ps1` przez `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` propaguje kod wyjścia `protect-fortress.ps1`.
- **Faza 4e (`4302a87`)**: `harden-env-acl.ps1` nie przyznaje Modify właścicielowi, usuwa jego ACE i sprawdza `$LASTEXITCODE`; `install_fortress.ps1` propaguje kod wyjścia.
- **Faza 4f (`e445c48`)**: `test_fortress.ps1` rozdziela błędy i ostrzeżenia, a jego wyjście zależy tylko od `$failCount`; `install_fortress.ps1` sprawdza wyjście i kończy jawnym `exit 0`.
- **Faza 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` zezwala na RX i odrzuca tylko uprawnienia zapisu nieuprzywilejowanych SID.
- **Faza 4h (`73c30ac`)**: `harden-env-acl.ps1` usuwa ACE według uprzywilejowanego SID i jest niezależny od podniesienia uprawnień; `setup-snort.ps1` restartuje `Snort_Notify_Watcher` po wdrożeniu zaktualizowanego skryptu.
- **Faza 4i (`7a3744f`)**: `snort-notify.ps1` nie stosuje `icacls` na `state` ani kolejce jako LOCAL SERVICE; zapisuje log startowy przed inicjalizacją kolejki i przechwytuje błąd z `WARN`.
- **Faza 4j (ta gałąź)**: poprawki P0/P1/P2 (F-02..F-15, F-17, F-18): ACL `alert.ids` po rotacji, `fortress-health.ps1` w ACL z RX, atomowa kolejka z Modify, CI z `npm test`, PSSA bez reguł blokujących, blokada w `rotate-upstream.ps1`, watcher uruchamiany po ACL z Ready/Running i triggerem 5 min, nadzór zadań Snorta, `$LASTEXITCODE` w ACL i integralności, `InnerException` bez sekretów, wyważony licznik `suppressedBySid`, `decoy_dns.js` bez liczenia `ENOTFOUND`/`ENODATA`, deinstalacja zadań Snorta i kryptograficzny RNG; dokumentacja w 12 językach i 109 testy. Odroczone do 4k: F-16, F-19, F-20, F-23..F-28 i pełny wykładniczy backoff.
- **Faza 4l (ta gałąź)**: poprawki v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 i D-01/D-02): `decoy_dns` bez efektów importu, zamknięty `-RefreshNetwork` z `snort.exe -T`, IPv6 ze stanami i skutecznym `::1`, mutex z własnością, backupy ACL i sekrety DPAPI fail-closed, selektywny manifest AdGuard Home z backupem i rollbackiem, atomowy nftables z `nft --check`, CI Windows i 124 testy. Odłożone do v2.3.2: A-08, B-02, A-25, A-26 i refaktoryzacje.
- **Faza 4k (ta gałąź)**: F-29/F-30/F-31 (wdrożenie `verify_snort.ps1` i `uninstall_fortress.ps1`, fałszywy alarm `2147946720` tylko gdy watcher Running), F-16 (DoH IPv6 w nftables), F-32 (PSSA bez wyjątku `Invoke-Expression`), F-34 (ostrzeżenia przy zapisie stanu), F-10 (wykładniczy backoff 180/360/720 s), F-19 (testy zachowania), F-33/F-35/F-20 (dokumentacja 12 języków, 56 reguł, 29/29, 109 testów). Odłożone: F-25, F-26, F-28 i F-36.


### Faza 3 — korekta kryminalistyczna i walidacja (2026-12-19)

- **Failsafe i ACL**: reguły sprawdzane według profilu i konfiguracji, DNS IPv4/IPv6 ze stanami sukcesu, częściowym i błędu, alerty poza blokadą, rzeczywiste rozwiązanie po starcie AdGuarda, parsowanie CRLF `.env` i ścisłe sprawdzone ACL w `repair-system.ps1` dla `config`, `data` i `logs`.
- **AI DNS Guard, Snort i współbieżność**: kwarantanna po `set_rules` z rollbackiem i zapisem atomowym, walidacja RFC i prawdziwa PSL, ukryte logi, instalacja Snorta w obu układach z jawnym błędem bez usługi, obowiązkowy sidecar SHA-256, `Snort_NetRefresh` co 15 minut, mutex z jawną DACL i cooldown GoodbyeDPI.
- **Dług techniczny i testy**: poprawione cytowanie curl, cichszy Decoy DNS (domyślnie 90–240 s), dynamiczne zmienne sieciowe Snorta i 59 testów Node z symulacjami AI Guard, failsafe, mutexu, ACL i układów Snorta w `tests/fixtures`.

### Sprostowanie (zamknięty audyt)

-  **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Napisałem `Password:` puste, ponieważ linia 164 nadal używała `$Password` (wyeliminowana z migracji do `-InputFile`). Teraz użyj `$panelSecret`, wyczyścić zmienną do pamięci tuż po zapisaniu pliku i sprawdzić `$LASTEXITCODE` po `icacls` (jeśli ACL zawiedzie, usuń plik i przerwij pisanie hasła).
- **`scripts/snort-notify.ps1`**: Zastąpione nieistniejące `S-1-5-32-519` SID `S-1-5-32-544:F` (Administratorzy) w ACL `.curlcfg` plik czasu. Plik jest tworzony pusty, z `icacls` i tylko URL / token jeśli `$LASTEXITCODE` 0. W przeciwnym razie zostanie usunięte i zwrócone `acl-failed`. `Save-NotifyEnv` również weryfikuje ACL przed napisaniem `notify.env`.
- **`scripts/instalar-todo.ps1` i `scripts/preparar-config-inicial.ps1`**: Każdy telefon do `icacls` o efemerycznych plikach lub `.env` sprawdza `$LASTEXITCODE` przed napisaniem tajemnic.
- **`tools/check-ps-syntax.ps1` i `tools/check-ps-param-collisions.ps1`**: wykluczają `.git`, `node_modules` i `dist`, a zatem `npm run lint:ps` zwraca 0 z zainstalowanymi zależnościami. IQ stosuje ten sam filtr do parseus, BOM i PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: nowy `-Pause` parametr i automatyczna przerwa końcowa przy interaktywnych egzekucjach (na zewnątrz `COMPROBAR.cmd` / npm) do przeczytania podsumowania 28 / 28 przed zamknięciem okna.
- **`tools/check-i18n.py` anti- stub**: Zakaz znaków skróconych, wymaga sekcji Parity `##` (≥ 80%), długości i faktycznych akapitów w porównaniu z hiszpańskim oraz sprawdza, czy `README`, `AUDITORIA`, `CHANGELOG` i `RELEASE-NOTES` zostały ogłoszone z bieżącą wersją we wszystkich 12 językach.
-  **Pełne tłumaczenia**: Zastąpiono 36 abstraktów `de` / `el` / `sv` przez pełne tłumaczenia 12 rodzin i up- to- date warianty `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` mrożone w 2.2.3 `README.en.md` zaleca `INSTALAR-TODO.cmd`; `AUDITORIA*.md` zaktualizowane do v2.2.10.
- **Wiki**: 12 kompletnych języków dla wszystkich stron technicznych (bez 22 linii streszczenie okładki) z wybranym paskiem, Syrenka i ważnych linków wewnętrznych.
- **Parity and operation**: `.gitattributes` zestawy `*.ps1`, `*.cmd` oraz `*.rules` w CRLF oraz `C:\Snort`Sha- 256 Hash pasuje w 100% do Rep. `VER_SNORT.exe` (Visor WinForms `jpscalero/snort-fortress` v1.1.0, bez podpisu) został wycofany z `C:\Snort` po zatrzymaniu i udokumentowaniu. Reformowany kolektor `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (poprawny znak Adcare Software Limited) i udokumentować różnicę z instalatorem pin v1.0.0.

## [2.2.9] - 2026- 12- 18

### Sprostowanie (bezpieczeństwo i prywatność)

- **`scripts/snort-notify.ps1` nie powiodło się - zamknięte**: z Active `ViaTor` już nie sprawia, że `https-direct` cichy spadek (rzeczywisty IP przecieka do `ntfy`). Bezpośrednie wysyłanie wymaga wyraźnego `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Jeśli Tor zawiedzie, `[WARN]` z kodem i nierozstrzygniętych zdarzeń z ograniczoną reattempt (`--max-time 8`), Socks randomizowane credilentical (`IsolateSOCKSAuth`) i 60 g chłodzenie są rejestrowane z wybitnym kodem i zdarzeniem. `config/.env.example` dokument `SNORT_NTFY_STRICT_TOR=1`.
- **Instalator zweryfikowany kryptograficznie (`scripts/descargar-componentes.ps1`)**: Zgłoszone wersje i SHA- 256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) oraz Authenticode zatwierdzanie `AdGuardHome.exe` (`Adguard Software Limited`) jędrniejsze przed wycofaniem lub rozmieszczaniem wszelkich rozbieżności następuje aborcja z kodem 1.
- **Zero ukrytych poleceń online**: `instalar-todo.ps1`, `asistente-adguard.ps1` oraz `preparar-config-inicial.ps1` otrzymują efemeryczne hasło plików z ACL `SYSTEM` / `Administradores` zniszczone w `finally`. `PANEL-CREDENCIALES.txt` oraz `.env` urodziły się z ograniczonym ACL. Usuwa `-SkipEnvAcl`.
- Stabilność **(`scripts/failsafe-dns.ps1`)**: rzeczywiste UDP DNS z `TimeoutMs=6500` (większe niż `upstream_timeout`), kilka rund z `ProbeAttempts` / `ProbeDelaySeconds` i dodatkowe sprawdzenie usługi i SOCKS 9050 przed otwarciem zasad antyescape.
- **Snort united**: `1000103` (`dsize:>512`) oraz `1000110` - `1000112` (`pcre` związane z rzeczywistym rozszerzeniem) zasady `snort-logrotate.ps1` purga logowanie NSSM (zachowuje 10) i uszkodzony `snort-notify.log` mutaks `Global\FortressSnortService` pomiędzy `watchdog.ps1` oraz `snort-health.ps1` `setup-snort.ps1` rejestry `Snort_Health` oraz `AdminOnly=1` at Npcap `extras/snort/*` są `scripts/` opakowania `verify_snort.ps1` oraz `snort-manager.ps1` zrównane z `jpscalero/snort-fortress` v1.1.0.
- **CI i PSSA**: Universal BOM UTF- 8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` 0, `tools/check-version.py`, `tools/check-links.py` oraz `tools/check-i18n.py` zintegrowane.
- **Dokumentacja:**Zarejestrowane linki (`ROADMAP`, `LIMITS`), wersja spójna 2.2.9 i**obejmują 12 języków** w 21 rodzinach dokumentalnych i w Wiki.

## [2.2.8] - 2026- 12- 18

### Korekta

- **`scripts/test_fortress.ps1` bez administratora produkował fałszywe błędy (commit `e3487c3`)**: Po uruchomieniu z niepodniesionej konsoli PowerShell, chroniony ACL `C:\AdGuardHome` nie przeczytał i nie skonsultował się z "Odrzucony dostęp" i Suite oznaczone 21 / 28, nawet jeśli sprzęt był w porządku (AVSO przy kontroli 14 "Niebezpieczne zadanie" bez wykrywalnych zadań). ERROR przy sprawdzeniu 16, jak sprawdzają `AdGuardHome.exe` ERROR przy kontroli 20 w `Get-Acl` / odzysk FAILED przy kontroli 21 z "zmienione otwory" FAILED przy kontroli 23 z "most stop"). Teraz skrypt sprawdza, czy działa jako Administrator (`WindowsPrincipal.IsInRole`), a jeśli nie, ponownie reaguje w uniesione okno z UAC (`Start-Process -Verb RunAs`, `-NoExit`, aby zachować wyjście) i kończy się kodem 1. w przypadku anulowania elewacji oznacza użycie jako administratora `COMPROBAR.cmd` lub PowerShell. Sprawdź 16 wykorzystuje `$env:FORTRESS_DIR` (domyślnie `C:\AdGuardHome`) i `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`, aby uniknąć aborcji za zgodą. Brak zmian w innych kontrolach i `COMPROBAR.cmd`.

### Sprawdź

- **Sprzęt realny (2026- 12- 18)**: z wysokim scenariuszem, `test_fortress.ps1`**28 / 28**oraz `integrity-check.ps1 -Verify`**49 niezmienionych plików** `integrity-check.ps1 -Create` regenerowane `fortress.manifest.json` oraz `config\baseline` po uruchomieniu `C:\AdGuardHome\test_fortress.ps1`. CI i CodeQL zielone w `main` (`e3487c3`).

## [2.2.7] - 2026- 12- 18

### Dodano

- **23 nowe przepisy lokalne (`SID 1000090` - `1000112` Rev (1)**: Siła brutto SSH (`1000090`) i RDP (`1000091`), wspólne skanowanie portów (`1000092`), SYN (`1000093`) i Flood ICMP (`1000094`) przeciwko chronionej maszynie, zdalny dostęp z zewnątrz LAN (`1000095`); Wydatki na Internet: Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP / UPnP (`1000100`) i VNC (`1000104`); port wsteczny / C2 wychodzący (`1000101`) i innings (`1000102`); wysoki (`1000103`); użytkownicy `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) i `Go-http-client` (`1000109`); Pobiera `.exe` (`1000110`), `.ps1` (`1000111`) i `.bat` (`1000112`) przez HTTP. Ogółem:**55 zasad** w `config/local.rules` i `extras/snort/local.rules`.
- **Snort IDS Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: program konsoli z 12 opcjami (status, alarmy, zasady i wyszukiwanie według SID, konfiguracja, weryfikacja, serwis, rotacja, ntfy powiadomienia, integralność, pełne sprawozdanie, zadania i szczegółowa pomoc) oraz `-Opcion N` bezpośrednio z `-Lineas`, `-Sid` oraz `-VerifyArgs`.
- **Filtry przeciwhałasowe dla nowych zasad**: `extras/snort/threshold.append` i `C:\Snort\etc\threshold.conf` ograniczają każde nowe IAD według źródła (60 g dla `1000090` - `1000095`, 120 g dla `1000096` - `1000112`).
- **Multicast lokalne na `HOME_NET`**: `config/snort.conf.template` używa `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` tak, że LAN SSDP / UPnP nie pokrywa się z `!$HOME_NET` i nie oznacza reguły `1000100`.

### Korekta

- **Fałszywy wynik SSDP / UPnP**: Reguła `1000100` oznaczała ruch lokalny do `239.255.255.250:1900`. poprzez włączenie `224.0.0.0/4` do `HOME_NET` przestań ostrzegać legalny multicast.

### Sprawdź

-  **Snort 2.9.20 w produkcji (2026- 12- 18)**: `snort -T` OK z**55 zasad**; `SnortIDS` `Running` i zgłoszone rzeczywiste strzelanie `1000090` (siła całkowita SSH w Loopback), `1000101` (port 4444), `1000105` (User- agent curl) oraz `1000110` (pobierz) `.exe`); lokalny SSDP nie generuje już ostrzeżeń `1000100`; `verify_snort.ps1`**28 / 28 OK** i bezpośrednio przetestowany menedżer (opcje 1- 4, 10- 12) oraz z interaktywnym menu.

## [2.2.6] - 2026- 12- 18

### Korekta

- Monitorowanie **Snort za pomocą zasad Rev 3 (`verify_snort.ps1`)**: Test HTTP wysyła z `Host: wpad` wniosek o uruchomienie `1000071` SID (`content:"wpad"; http_header`), sprawdza `1000072` SID (`/wpad.dat` w `http_uri`) i przenosi test RDP (`1000040`) do Loopback przeciwko `$LOCAL_IP:3389`, który jest rzeczywistym miejscem przeznaczenia reguły. Wcześniej RDP było testowane na bramie i WPAD z `Host: facebook.com`, więc oba kontrole dały AVSO podczas pracy zasad.
- **Ujednolicone przepisy lokalne (`config/local.rules`, `extras/snort/local.rules`)**: oba egzemplarze mają te same 32 rev3 zasady w ASCII i stosowania `$GATEWAY_IP` w DNS (`1000050` / `1000051`) zasady ucieczki zamiast stałego IP. `scripts/setup-snort.ps1` oraz `scripts/instalar-snort-opcional.ps1` zainstalować ten sam zestaw.

### Sprawdź

- Produkcja **Snort 2.9.20 (2026- 12- 18)**: Usługa `SnortIDS` (`Automatic`, `Running`), aktywowana `snort.exe`, rosnąca `alert.ids`, `Snort_Health`, `Snort_LogRotate` i `Snort_Notify_Watcher` zadania poprawne, `integrity-check.ps1 -Verify` OK (49 plików) i `verify_snort.ps1`**28 / 28 OK**. Odziedziczone zezwolenia `C:\Snort\snort-notify.ps1` zostały przywrócone (tylko `SERVICIO LOCAL` i zablokowany ręczny test push).

## [2.2.5] - 2026- 12- 18

### Korekta

- **Niebezpieczne DNS z sondą rozdzielczości (`scripts/failsafe-dns.ps1`)**: oraz sprawdzić, czy AdGuard Home otwiera port 53 (TCP), robi prawdziwy DNS (UDP 53 do `127.0.0.1`) konsultacje ze znanymi nazwami. Jeśli AdGuard odpowiada, ale nie rozwiązuje (DoH / Most Tor), przejdź do**tryb awaryjny** (publiczne DNS `1.1.1.1` / `1.0.0.1` i zasady antyprzeciekowe), aby uniknąć pozostawiania sprzętu bez Internetu. ponownie przywrócić tylko tryb fortecy (`127.0.0.1` + zasady). Wcześniej, upadek Tor z AdGuard żywy opuścił DNS bez odpowiedzi i komputer bez Internetu bez awaryjnego aktywowane.
- **Reinicjowanie Tor przez nieudany wynik (`scripts/watchdog.ps1`)**: jeśli audyt końcowy wykryje wyjście Tor przy 2 kolejnych audytach (chociaż port SOCKS5 9050 pozostaje otwarty), zresetuj usługę `tor` z 5-minutowym odczekaniem między ponownym uruchomieniem. Po ponownym uruchomieniu tylko jeśli port 9050 został zamknięty.

### Sprawdź

- **Sprzęt realny (2026- 12- 18)**: W `scripts/test_fortress.ps1` Suite da**28 / 28**. Przesunięto skrypty po wcześniejszych wersjach (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) zostały zaktualizowane, SHA- 256 z `integrity-check.ps1 -Create` (49 plików) został zregenerowany i `data\adguard-home.sha256` został zaktualizowany do podpisanego binarnego AdGuard Home v1.0.2 DNS, HTTPS, Tor, DoH Most i strażnik testowane w eksploatacji.

## [2.2.4] - 2026- 12- 14

### Dodano

- **Instalacja jednostopniowa (`INSTALAR-TODO.cmd`)**: dla początkujących. Pobierz
AdGuard Home, Tor i GoodbyeDPI z ich oficjalnych stron, kompletne
Asystent AdGuard Home przez API (bez przeglądarki), stosować fortecę,
zainstalować usługi i sprawdzić wynik. Snort jest opcjonalny i
Pytanie na końcu.
- **`scripts/descargar-componentes.ps1`**: pobieranie i dekompresja AdGuard Home,
Tor Expert Bundle i GoodbyeDPI. Niepotężne obsługuje `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: tworzy użytkownika i hasło panelu
z `/control/install/configure` i utrzymuje referencje na
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: uruchomić wszystkie 8 kroków i zapisać
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**i**`extras\snort\`**: integracja
Snort tylko jeśli jest już zainstalowany. Jeśli zaginęła, pokazali przewodnika i nie chybili.
- **`LEEME-PRIMERO.txt`**: 4 krok krótki wewnątrz pakietu.

### Zmieniono

- Wybitne tłumaczenia `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` i `docs/LINUX` w 10 językach są włączone do repozytorium.

### Bezpieczeństwo

- Hasło panelu **nie jest już zapisywane w dziennikach instalacji**
(`instalar-todo.log`). Pozostaje tylko w `PANEL-CREDENCIALES.txt` oraz
`config\.env`.

## [2.2.3] - 2026- 12- 14

### Dodano

-  **Integracja rodzima Snort 2.9.x Win64 IDS w systemie Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Emerytura w trybie pasywnego IDS na adapter fizyczny LAN za pośrednictwem Npcap (`LoopbackSupport=1`, `checksum_mode: none`), współistniejący z `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) i `tor` (`127.0.0.1:9050`).
  - 27 lokalnych zasad (`SID 1000001` - `1000081`) dla monitorowanych domen, CMI w LAN, skanery Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT poza AdGuard / Tor, lokalne odkrycie (mDNS / LLMNR / NBT-NS) i atakuje WPAD.
  - Utrzymująca się obsługa `SnortIDS` z NSSM, monitorowanie i samoodzyskiwanie w `scripts/watchdog.ps1`, automatyczna rotacja dziennika (`snort-logrotate.ps1`), 1-klikowy voucher (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) i czysta rewersja (`revert_snort.ps1`).
  - Incified push notifications with DPAPI (`LocalMachine`) and high entropy `ntfy` topic through Tor SOCKS5 (`snort-notify.ps1`) with *rate- limit* (20 s / 60 s by SID and loft top) and internal IPv4 / IPv6 IQ sanitisation.

## [2.2.2] - 2026- 12- 02

### Dodano

- **Bootstrap AdGuard Home `v1.0.0` zweryfikowany przez SHA- 256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: pobierać lub automatycznie aktualizować `AdGuardHome.exe` do `v1.0.0` poprzez walidację jego oficjalnego shash-256, back up / rollback i sprawdzić `--check-config` bez dotykania `AdGuardHome.yaml`, `.env` i `data/`.

### Zmieniono

- **Docker zaktualizowany do AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: aktualizuje etykietę `adguard/adguardhome:v0.107.80` do `adguard/adguardhome:v1.0.0` i lokalnego obrazu `fortress-tor:2.2.2`.

### Korekta

- **Fałsz`AVISO` at `AdGuardHome_Fortress_Failsafe`14 kontroli (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Zapis `-AtStartup` z 3650 dniem `-RepetitionDuration`Biegnij! `AdGuardHome_Fortress_Failsafe` po zainstalowaniu w celu potwierdzenia pierwszego uruchomienia jako `SYSTEM`i zarządzać `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) przy kontroli 14 pokazującej kod szesnastkowy, jeśli doszło do rzeczywistej awarii.

## [2.2.1] - 2026- 12- 01

### Korekta

- Firewall **z profilem `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: koryguje blok wyjściowy `53/UDP+TCP` o `unbound.exe` podczas aktywacji lub sprawdzania profilu rekursywnego `privacy`, dostosowując zasady według profilu (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` i `--unbound-uid` w `nftables`).
- **Polityka antydoH i prywatność dla dzielnych (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Rozszerz `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` oraz `WebRtcIPHandlingPolicy` Odważnie (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **Wypełnianie wzorów AdGuard Home oraz Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: wyłączony `hostsfile_enabled` oraz `handle_ddr`, `statistics.interval` a `24h` I dodaje zaprzeczanie! `private-address:`), `deny-any: yes`, `harden-large-queries: yes` oraz `harden-short-bufsize: yes` w Unbound.
- **Tor `torrc`, jak określono (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (wniosek 236), `MaxCircuitDirtiness 600` (10 min z `IsolateSOCKSAuth`) i wycofanie się z `CircuitBuildTimeout 10` ignorowane przez `LearnCircuitBuildTimeout`.
- **Sentinel AI z wyraźną i kwarantanną TTL (`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` Tylko sklepy `hmac:` doły z solą i TTL 24 h (migracja odziedziczonych plików) i `blockDomain()` zarządza zamkniętą kwarantanną z wygaśnięciem (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Audytor listy zewnętrznej (`scripts/audit-filter-lists.ps1`)**: sprawdzone bufory filtrów `data/filters` wykrywanie `$dnsrewrite` wstrzyknięcia lub nieoczekiwane `@@` wyjątków.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: zastąpił `Math.random()` `crypto.randomInt` trójkątnym rozdziałem dołączonym do jittera.
- **Brak ryzyka `PATH` porywacz miotaczy (`launchers/*.cmd`, `launchers/*.vbs`)**: usuwa niebezpieczne awaryjne do `node` at `PATH` i szuka tylko absolutnej pewności siebie (fair-closed) tras.
- **Wywrotka (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: dodaje `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` oraz `fortress-tor:2.2.1`.
-  **Spójność dokumentacji i zakończenia linii (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` dla wyznaczników LF / CRLF, `SECURITY.md` w pełni w języku hiszpańskim, uczciwej dokumentacji `privacy` (ruch root) `53/UDP` oraz `Quad9 + Cloudflare` (konfigurowalny przez `DOH_UPSTREAMS`) i synchronizacji Wiki GitHuba poprzez wyeliminowanie mutacji `ServiceDll`.

### Zmieniono

-  **Nowy plan `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: zastępuje i usuwa stare `docs/ROADMAP*.md` oraz `docs/ROADMAP-3.0.0*.md` wzmocnienie wszystkich etapów i kryteriów wyjścia (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026- 12- 01

### Dodano

- **Zaawansowana prywatność DoH / Tor (`scripts/doh-tor-bridge.js`)** most:
Emerytura `User-Agent` Nagłówek identyfikacyjny, dodany *EDNS0 bruk*
(RFC 8467 przy 128 bajtach z `--padding-block`) w celu złagodzenia
Analiza wielkości pakietu TLS / HTTP2 i regularna rotacja referencji
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * * Obowiązkowe uwierzytelnienie w `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`) * *: `CookieAuthentication 1` domyślnie i helper
Udział `Get-FortressTorAuthCommand` (hasło lub plik cookie szesnastkowy) z
potężna migracja przez `-EnsureControl`.
- * * Public -Bypass LoQ i DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`) dodaje jasny blok
DNS- over- QUIC (`853/UDP`) i port `443` TCP / UDP bezpośrednio do rozdzielczości DoH
publiczne informacje o systemie Windows Firewall i `nftables`.
- * * DPAPI postać tajemnic w `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`) * *: figura w spoczynku
wrażliwe klawisze (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, znaki ostrzegawcze i
`TOR_CONTROL_PASSWORD`) z `DPAPI:<base64>` (`LocalMachine`),
lot PowerShell oraz Node.js.
- Połączenie **z Rye AI do Gemini przez Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` domyślnie na `generativelanguage.googleapis.com:443` na
SOCKS5 `127.0.0.1:9050` w *Zamknięte* tryb (bez bezpośredniego przecieku do oczyszczenia).
- **Weryfikacja Authenticode w binarkach (`scripts/integrity-check.ps1`)**:
Manifest SHA- 256 monitoruje obecnie `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` i `tor.exe`
status i podpis palca Authenticode.
- * * Bezpieczeństwo łańcucha dostaw w GitHub (`.github/workflows/*.yml`,
`tools/check-mermaid.js`) wszystkie GitHub Actions ustawione przez commit SHA
niezmienny, SLSA Provenance kryptograficzna atstation w wydaniach
(`actions/attest-build-provenance`), analiza statyczna **CodeQL**
JavaScript i Auto Diagram Valtifier Syrenka w CI.
- **Suite rozszerzony do 28 kontroli (`scripts/test_fortress.ps1`)**: dodaje
sprawdź 28 (zasady `ControlPort` uwierzytelnione + `DOQ_853` / `DOH_IPs`).

## [2.1.0] - 2026- 12- 01

### Dodano

- **pełna dwujęzyczna dokumentacja**: lusterko (`*.en.md`) z
dokumentacja z selektorem `[English](X.en.md) · [Español](X.md)` przy jednoczesnym utrzymaniu
Hiszpański jako główny język.
- **Pomoc dla Puente Tor (`scripts/tor-bridges.ps1`)**: wykrywa blok Tor
czytanie `status/bootstrap-phase` przez `ControlPort 9051` (idempower migration
z `-EnsureControl`) lub uporczywym uszkodzeniem (`firstFailureAt`), oraz
zastosowanie `snowflake` lub `obfs4` po `tor.exe --verify-config`, kopie
`.bak-bridges-*` i rewersja `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** zweryfikowane: Badanie
Rozdzielczość i DNSSEC (bit `AD`) w `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
w `.env` w `privacy` zastrzeżonym dla `5335`). opt- in (`UPSTREAM_ROTATION=1`),
`AdGuardHome_Fortress_UpstreamRotate` (04: 00, SYSTEM),
surowi invarianci YaML, `--check-config` i automatyczny powrót.
- * * opt- in (`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`) * *: `ntfy` (`https://` lub
`http://127.0.0.1` / `localhost`) i Telegram (TLS 1.2 +) w miarę spadku rurociągu,
Tor przerwany obwód lub Hairsafe wchodzi w stan awaryjny. Wyślij sprzęt, poziom,
kod, ustawiona wiadomość i czas UTC (nigdy nie zapytania) z limitem rate-
`ALERT_MIN_INTERVAL`.
- **Linux anty-escape zasady (`scripts/linux/nftables-fortress.sh`)**: Tabela
Izolowane `inet fortress` przez Tor Numeryczny UID (`id -u` lub `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` i `--status`.
- **Suite rozszerzony do 27 kontroli (`scripts/test_fortress.ps1`)**: dodaje
24- 27 kontroli (`privacy` bez osób trzecich, opt-in wpisy bez dochodzenia, wyjście / mosty
Tor i obrót bez dryfu).
- * * Kontrole zapobiegawcze w CI (`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`) Wykrywanie AST kolizji parametrów
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
w skryptach Linuksa i konsystencji wersji (`package.json` / `CHANGELOG` / `README`).

### Korekta

- Pełna integracja produktu `2.1.0` z plastrami stabilności produktu `2.0.7`
(Most DoH / HTTP2, Sentinel, Decoy, analizator, doktor, generatory YAML)
i Docker) więcej poprawek `Get-FortressEnvValue` w pustych klawiszach `.env`,
Zderzenie `$check` na `tor-bridges.ps1` i pojedyncze przelotowe pisanie
`rotate-upstream.ps1`.

## [2.0.7] - 2026- 12- 01

### Korekta

- **Mnożenie i stabilność mostu HTTP / 2 w `scripts/doh-tor-bridge.js`**:
Ponownie wykorzystuje sesje `ClientHttp2Session` aktywowane przez rozdzielczość
jednoczesne uściski dłoni (`connectingPromise`), neutralizuje późne odrzucenie w
tło po `withCallerTimeout`, aby uniknąć upadku
`unhandledRejection`, normalizuje ID transakcji DNS w odpowiedzi DoH
kackowana (RFC 8484), obsługuje pipeling TCP bez zamykania gniazda przed
`SERVFAIL` indywidualny i pisze `doh-bridge-status.json` z bezpiecznym oparciem
przed blokami plików w systemie Windows.
- **Ochrona sieci, model i panel `scripts/ai_dns_guard.js`**:
Wczytywanie `.env` przed przeniesieniem `AGH_PORT` (domyślnie `3000`), użyj nagłówka
`x-goog-api-key`, zawsze stosować `heuristicVerdict` do błędów lub timeout
sieć do Gemini (zamykając bajpas `'SAFE'`), przełącz automatycznie na
model (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`), jeżeli
API zwraca `HTTP 404`, stop skanowanie 31 minut do `HTTP 401/403/429` i
Zredukuje marki czasu `querylog`, aby uniknąć fałszywych C2 dodatnich.
- **Ochrona przeciwkaskadowa i pętla przy `scripts/decoy_dns.js`**: limity
wewnętrzna rozdzielczość do `tries: 1`, utrzymuje pętlę aktywną z wyłącznikiem
5 minut AdGuard / Tor są wolne, poprawki `BASE_DIR` rozmieszczonych i
chroni zapis atomowy `decoy-status.json` w systemie Windows.
- **`.cmd` i `.vbs` (`launchers/*`)**: naprawia nadpisanie
`FORTRESS_DIR` w trybie repozytorium, normalizuje zakończenia linii CRLF i jednoczy
Delegacja VBScript do `.cmd` z przenośnym `node\node.exe` pod `SYSTEM`.
- * * Unemptied cache and false positive autoherection at `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` i `scripts/failsafe-dns.ps1` * *:
usuwa bezwarunkowe `Clear-DnsClientCache` co 60 / 120 s, jeśli nie było
Reparacje, `5350` z `.onion` jako most `5336` jest aktywowany
(zapobieganie fałszywej degradacji i zachowanie `5336` z wyjątkiem `-AllowUpstreamFallback`),
Rozwiń timeout o Tor do 12 s z kontrolą wyjścia w `443` jeśli
węzeł odrzuca `80` i oczekuje skutecznego zatrzymania `AdGuardHome` przed
pisać `AdGuardHome.yaml`.
- * * Spójność z ACL, opiekunem i instalatorem (`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1`) * *: aktualizacja manifestu
jak już istnieje choć `-SkipProtection` (unikanie rewersji
), kontynuuje czytanie S4U w `data` / `logs`, tworzy zasady blokowania
bezpośrednio `443` dla `AdGuardHome.exe`, usuwa podwójne i tylko odziedziczone zadania
uruchamia `unbound` w profilu `privacy`.
- * * Fałszywa pozytywna diagnoza (`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) * *: `Get-FortressProcessList` zawsze powraca
tablica (w PowerShell 5.1 rozłupano jeden proces i `.Count`
Wartość `$null`), a lekarz tylko analizuje ostatnie 15 minut dziennika
(i od początku obecnego mostu) zamiast błędów z poprzedniego dnia.
- * * Odzyskanie nowego kodu (`install_fortress.ps1`,
`protect-fortress.ps1`) zatrzymać most przed ponownym uruchomieniem
(`-MultipleInstances IgnoreNew` ignorowane startup), recytuje oglądać psa,
sentinel i zwabić i naprawić pierwiastki korzeniowe z pustym ACL.
- Model **Gemini domyślnie**: `gemini-3.5-flash-lite` (z oparciem)
automatyczne do `gemini-2.5-flash-lite` przed `HTTP 404`).
- **Profil dokerów i generatory YaML (`docker/*`, `tools/*.js`)**: dodaje
`healthcheck` przy boku `doh-bridge` przed uruchomieniem `adguardhome`, naprawy
przegroda górnej części YAML w `tools/generate_config.js`
i `tools/build_master_fortress.js` (bez podwójnych kluczy) i zapobiega
`tools/apply_*.js` i `tools/update_adguard_settings.js` do wstrzykiwań
publicznie na zewnątrz Tor.

## [2.0.6] - 2026- 11- 30

### Wyeliminowane

- **Prywatny kanał pocztowy**: `scripts/alert-email.ps1`,
SMTP i `.eml` pokolenia. E-mail to osobna sprawa.
Serwer DNS Analizator zostawia wpisy na
`data/analyzer-events.jsonl` oraz `analyzer.log`.

### Zmieniono

- **Analyzer (`scripts/fortress-analyzer.ps1`)**: usuwa parametr
`-NoEmail` i wszystkie zależności kanału pocztowego. Reparacje, status
i wydarzenia się nie zmieniają.
- **Wersja pakietu:** `2.0.6`.

## [2.0.5] - 2026- 11- 30

### Dodano

- **Analizator czasu rzeczywistego (`scripts/fortress-analyzer.ps1`)**: każdy
minuty ze statusem JSON, wydarzeniami JSONL i dziennikiem obrotowym. usługi czekowe,
DNS UDP / TCP, Tor Socks / DNSPort, adaptery, zasady antyprzeciekowe, Heartbeat,
CPU, RAM, dysk, IPv6 i bezpośrednie połączenia AdGuard. Reformy usług,
DNS, firewall i upgrade; Uruchom AdGuard po dwóch zimnych wadach.
- **Poczta prywatna (`scripts/alert-email.ps1`)**: SMTP z TLS i hasłem
DPAPI, lokalna wiadomość `.eml` z prywatnym ACL i bezpłatną konfiguracją Git
`config/alert-email.json`. Bez SMTP / odbiorcy konto nie jest wymyślone:
Kanał jest gotowy i lokalne `.eml` dostępne dostawy.
- Dokumentacja **(`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: działanie,
status, naprawy, konfiguracja SMTP, granice i model prywatności.

### Zmieniono

- **Most fakultatywny 5336**: strażnik, `fortress-health.ps1` i
Sprawdź 23 wymaga tylko, jeśli `AdGuardHome.yaml` oświadcza jako
Do góry. Aktualny profil (`127.0.0.1:5350`) nie generuje już błędu
Ani też potwierdzenie przez AdGuard złamanego mostu nie jest zablokowane.
- **Badanie `AdGuardHome_Fortress_Analyzer`**: rejestracja każdej minuty w S4U,
ukryty z unikalną instancją i pięciominutowym limitem. Jest eliminowana w
Odinstaluj.
- **Wersja pakietu:** `2.0.5`.

### Korekta

- **DNS IPv4 / IPv6 we wszystkich interfejsach**: Bezpieczny, instalujący i
`repair-system.ps1` fix `127.0.0.1` we wszystkich adapterach bez pętli
IP, w tym WiFi, wirtualne i offline. Dodaj `::1` tylko jeśli stos
IPv6 został aktywowany; z `DisabledComponents=255` nie dotykać IPv6 i są
To jest protokół. IPv6 `fec0:...` DNS, które pozostały w
Ukryte interfejsy.
- **Rozszerzony** Test 17: popyt IPv4 `127.0.0.1`, IPv6 `::1`, słuchać
AdGuard w `::1:53` i faktyczne konsultacje IPv6. pozostaje apartament
23 czeki.

### Dokumentacja

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: zakres, polecenia
sprawdzanie, granice i odwzorowanie DNS według interfejsu.
- Readme i rozwiązywanie problemów dla Wi- Fi i IPv6.

## [2.0.4] - 2026- 11- 28

Kompleksowe monitorowanie fortu w systemie Windows 11 i korekcja nieprawidłowości
To uniemożliwiło 23 / 23.

### Dodano

- **Weryfikacja udokumentowana (`docs/VERIFICACION-2026-11-28.md`)**: linia bazowa
20 / 23, przyczyny, zmiany, ostateczne dowody 23 / 23 i znane granice.
- Dźwięk **DNS z zestawem** Suite: Badanie 4, 5, 6 i 18
`Test-FortressDnsQuery` z wyraźnym timeout, port i RCODE, zamiast
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- Skonsolidowane wynagrodzenie **(`repair-system.ps1`)**: ACL, zasady przylotu
3000 / 9050, zadania S4U, hartowanie, aktywny DNS i kolektor.
- **Diagnoza DHCP (`test-dhcp-mode.ps1`)**: DHCP z zasadami
Tymczasowe wyłączenie i zawsze przywracanie `127.0.0.1`.
- **Harden Test**: Badanie 1 / 3 odrzucono wiązania poza badaniem pętli 2
wymaga potwierdzenia `IsTor` Test 14 wymaga aktywnego testu bezpieczeństwa 16 ostrzega, jeśli
Brak hasza Test 19 ostrzega, jeśli pies / opiekun zegarek są wyłączone Test
Należy powiadomić o pozostaniu `integrity-check.ps1`. Apartament Reformuje Exlt 1 z
Wszelkie niespełnione / WARN `repair-system.ps1` Reformuje Wychodzi 1, jeśli DNS nie
To jest to.

### Zmieniono

- **Straż i** Guardian są zarejestrowane w dzisiejszych użytkowników na S4U / Najwyższy, i
jako SYSTEM, ponieważ `permcheck` AdGuard usuwa SYSTEM z ACL.
- **`repair-system.ps1`** zmienia tylko system DNS z `-SetSystemDns`
wcześniej umieścić go w `127.0.0.1` na każdym biegu.
- Instalator  kopiuje `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` i `set-adguard-upstreams.js`, i zarejestrować zegarek z
Rachunek bieżący.
- **Test 17** zwraca WRNA, jeśli DNS są automatyczne: To aktywacja.
Ostatnie wybitne, a nie porażka fortecy.

### Korekta

- **Stary rytm serca (Test 13)**: `watchdog.heartbeat` ACL oraz
aktywny zegarek pies świeże bicie serca o 22-22
- * * Brak dostępu do `fortress.manifest.json` i
`edition-hardening.report.json` (Test 21) * *: Odczyt użytkownika ACL i
Zregenerowany manifest (38 plików).
- **NetBIOS oczekujący (test 22)**: `network-hardening.state.json` z napisem
dla administratorów `harden-network-protocols.ps1` EXIT 0. Wymaga
Restart dla całkowitej skuteczności.

### Uwagi

- Automatyczne DNS (DHCP) nie rozwiązuje podczas uruchamiania zasad
Status `AdGuard_Block_Outbound_DNS_UDP/TCP` (Program = Jakakolwiek, RemotePort = 53)
Funkcjonalne jest `127.0.0.1` i `AdGuardHome_DNS_Failsafe` utrzymuje go. Nie być
dezaktywować bez alternatywnego planu.
- Kontrolowany test DHCP potwierdził, że router `192.168.0.1` odrzuca
DNS nawet z otwartym firewall użytkownik zatwierdzony status
końcowy `127.0.0.1`.
- **Wersja pakietu:** `2.0.4`.
- Ostatni apartament: **23 / 23**. Opublikowany w `main` oddział
`github.com/jpscalero/adguardhome-tor-dns-fortress`
2.0.4. Żaden znacznik nie został automatycznie utworzony lub zwolniony.

## [2.0.3] - 2026- 11- 26

Tablica zabezpieczająca: zamknąć odkrycie nazw i SMBv1, aleje
Klasy zatrucia i rozliczania mandatów w lokalnych sieciach.

### Dodano

- * * Wczytywanie lokalnych protokołów
(`scripts/harden-network-protocols.ps1`) * *: LLMNR wyłączone
(`EnableMulticast=0`), TCP / IP NetBIOS dla wszystkich adapterów
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` i `DisableWpad=1`) i SMBv1
(serwer i klient `mrxsmb10`). Zapisz oryginalny status w
`network-hardening.state.json` i odsprzedać próbkę `-Undo` `-DryRun`
Stan bez dotykania niczego.
- **Instalacja dla początkujących (`docs/INSTALACION-FACIL.md`)**: krok przewodnika
krok dla tych, którzy nigdy nie używali GitHub, PowerShell i Tor z linkami do
pobierz, ostrzeżenia SmartScreen i podstawowe rozwiązania problemów.
- **Instalator klikający dwukrotnie (`INSTALAR.cmd`)**: Wstaje sam, przygotowuje
user created at AdGuard Homeasystent, generuje `config\.env`,
Pobierz węzeł przenośny jeśli brakuje, zastosuj konfigurację i uruchom
usługi. Zawiera on `COMPROBAR.cmd` i `DESINSTALAR.cmd` do codziennej opieki.
-  **Apartament 22 sprawdzić**: weryfikuje LLMNR, WPAD NetBIOS i SMBv1.
-  **DoH- Over- Tor Bridge (`scripts/doh-tor-bridge.js`)**: Słuchaj DNS w
`127.0.0.1:5336` (UDP / TCP) i wysłać do Quad9 przez DoH
`127.0.0.1:9050`, potwierdzanie TLS i wysyłanie bit DO.
AdGuard Home nie otwiera DNS bezpośrednio do Internetu.
- **Test Suite 23**: weryfikuje most i jego słuchaczy i że
AdGuard nie ma bezpośrednich połączeń przy 53 / 443 / 853.

### Zmieniono

- **Instalator:** nowy modyfikator `-SkipNetworkHardening` Hardening
sieć jest stosowana po prywatności przeglądarki. Profil DNS
defekt przechodzi do `tor` i loguje `AdGuardHome_Fortress_DoHBridge` zadanie
z powtarzaniem co 5 minut. `-SkipUnbound` obecnie pomija tylko Unbound, a nie
Profil DNS.
- **Uninstaller:** zaostrzanie sieci i usuwanie ich statusu
`-RemoveData`.
- **Zestaw testowy**: od 21 do 23 kontroli (22 sieci lokalne, 23
DoH / Most Tor i bezpośrednie wycieki).
- **Wersja pakietu:** `2.0.3`.

### Korekta

- **Fanga DNS by `http_proxy`**: AdGuard Home stosuje wyłącznie `http_proxy`
Klient HTTP. `dnsproxy` nie obsługuje `socks5://` w górę rzeki, więc
DoH udał się prosto do Quad9 / Cloudfrare. Teraz `tor`, `speed` i
`censorship` docelowy lokalny most `127.0.0.1:5336` Tylko most
On mówi do `127.0.0.1:9050`. Brak bezpośrednich awarii: Jeśli most spadnie,
DNS zamknięte. DNSSEC pozostaje ważne w Quad9 i `.onion` na 5350.
- **Błąd `Resolve-DnsName -Port`**: PowerShell 5.1 nie ma tego parametru. W
Kontrole Unbound (`setup-unbound.ps1`) i Suite teraz używać
`nslookup -port=...`, który również odróżnia rzeczywistą odpowiedź od serwera.

### Uwagi dotyczące migracji

- Pierwszy bieg o wcześniejszym `AdGuardHome.yaml` migruje blok
DNS: przechowuje filtry, użytkowników i inne klucze, tworzy kopię zapasową i jest poprawny z
`--check-config`. Jeśli most nie słucha na 5336, profil nie ma zastosowania.
- NetBIOS i SMBv1 mogą wymagać wznowienia w celu zakończenia zmiany.
Wyłączony SMBv1 łamie bardzo stary sprzęt (Windows XP / 2003 i niektóre NAS):
podanie `harden-network-protocols.ps1 -Undo` by wrócić.

## [2.0.2] - 2026- 11- 25

Zamykanie zadłużenia operacyjnego o wartości 2.0.1 i 5 etapu: twierdza i
Nie zależy to od rozwiązania przez osoby trzecie i lepiej opiera się lokalnej manipulacji.

### Dodano

- * * samo powtarzalne rozwiązanie (`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`) * *: Unbound słyszy tylko w `127.0.0.1:5335`,
rozwiązuje z korzenia, ważne DNSSEC z kotwicą zaufania RFC 5011 i
pisać dziennik zapytań. Instalator weryfikuje SHA256 oficjalnego ZIP oraz
usługi lub zadania związane z nagraniem; Panie `-Undo` wycofane.
- **Profile DNS (`scripts/apply-dns-profile.ps1`)**: `privacy` (rekursywne)
), `speed` (DoH) i `censorship` (DoH z timeout
dla wrogich sieci). Tylko przepisz `FORTRESS-UPSTREAM` blok,
utworzyć kopię zapasową, ważną z `--check-config` i revere jeśli nie trafisz. Nowy
`DNS_PROFILE` w `config/.env`.
- **Peleryna przeciwzbrylająca (`scripts/protect-fortress.ps1`)**: Solo ACL
czytanie przez użytkownika w skryptach / miotaczach i wyłączny dostęp do
SYSTEM / Administratory do automatycznego odzyskiwania `config`, `data` i `logs`
AdGuardHome, tor, GoodbyeDPI i straż przybrzeżna z powtarzaniem co 5 minut;
Zapory wejściowe na 3000, 9050, 9051, 5350 i 5335.
- **Strażnik (`scripts/watchdog-guard.ps1`)**: co 10 minut
Sprawdź Heartbeat, recytuj zadanie obserwuj psa, jeśli zniknie, zaczyna
usługi, reaktywuje zasady anty-escape i przywraca zmienione skrypty.
- Integralność **SHA256 (`scripts/integrity-check.ps1`)**: Kopie kolektora i podstawy
z skryptów i binarnych `-Create`, `-Verify` i `-Restore`. Apartament zawiedzie, jeśli
To jakaś zmiana.
- Prywatność przeglądarki **(`scripts/harden-browser-privacy.ps1`)**: Firefox
`privacy.resistFingerprinting` (strefa czasowa UTC, język w -USA),
izolacja wyłączonych plików cookie i WERTC; Chrome / Edge bez plików cookie z
 oraz DoH Rozszerz. Odwracalne `-Undo`.
- **Apartament z 21** kontrole: profil rekursywny, wzmocnione zadania, ACL i
Odzyskiwanie usług, integralność i zasady.
- Opakowanie **CI**: zadanie, które porównuje `git archive` z `git ls-files` tak, że
niekompletny ZIP nigdy nie zostanie opublikowany ponownie.

### Zmieniono

- **Release (`release.yml`)**: `workflow_dispatch` wymaga znacznika `vX.Y.Z`
istniejący, robi dokładne wymeldowanie, odrzuca gałęzie, oblicza tytuł
`# Fortaleza DNS <tag>` i weryfikuje zawartość ZIP przed publikacją.
- **Instalator:** nowe modyfikatory `-Profile`, `-SkipUnbound`,
`-SkipProtection` oraz `-SkipBrowserPrivacy` Pies jest zarejestrowany
Emerytura i opiekun idą na pokaz.
- **Uninstaller:** ochrona, prywatność przeglądarki i Unbound, oraz
usuwa nowe zasady wprowadzania.
- **Wersja pakietu:** `2.0.2`.

### Korekta

- **Dług zabezpieczający 2.0.1**: ręczne zwolnienie nie może już pakować
`main` gałąź lub odziedziczyć tytuł z poprzedniej wersji
od `docs/RELEASE-NOTES.md` z prawdziwym znacznikiem.

### Uwagi dotyczące migracji

- Nic nie zostało ugaszone. Domyślny profil pozostaje `speed` i
Emerytura: `scripts\setup-unbound.ps1 -PackagePath <zip>` i po
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Wydanie `v2.0.0` należy ręcznie usunąć w GitHub (`gh release delete v2.0.0`).
Wymagane są pozwolenia na pracę i nie są one zautomatyzowane z obiegu pracy.


- **Przygotowanie składników odżywczych (`scripts/preparar-config-inicial.ps1`)**: Weź
hasz bcrypt, który tworzy i wstrzykuje asystenta AdGuard Home
Harden szablon bez prośby użytkownika o edycję YAML lub generowanie hash.
- **Automatyczne usługi (`scripts/instalar-servicios.ps1`)**: oraz
Start AdGuard Home, Tor i, jeśli jest dostępny, GoodbyeDPI. Jeśli GoodbyeDPI
To źle.
- **Windows Edytuj profile (`scripts/windows-edition.ps1`)**: wykrywa
Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC,
IoT i Server przypisują poziom dokładności i decydują, które moduły utwardzające są stosowane.
- **Hardening by issue (`scripts/apply-edition-hardening.ps1`)**: stosować
Rejestr firewall, rejestr klienta DNS i audyt obrońcy (ASR / NP / CFA)
w Pro lub więcej Sprawdź AppLocker, Kontrola aplikacji, Creative Guard,
BitLocker, Hyper- V / Sandbox i Application Guard bez ich możliwości; generuje
`edition-hardening.report.json` i utrzymuje stan odwracalny
`edition-hardening.state.json`. Przyznaj `-DryRun`, `-Undo` oraz `-Edition`.
- Dokumentacja wydania **(`docs/EDICIONES-WINDOWS.md`)**: kompletna matryca
przez edycję, wyjaśnienie Ethernet i specjalne przypadki (tylko IPv6-, portale)
Aptivates, VPN, wirtualne adaptery).

### Zmieniono

- **`install_fortress.ps1`**: nowy `-EditionProfile` oraz
`-SkipEditionHardening` Instalator pokazuje znaleziony profil, kopiuje
Edytuj skrypty i stosuj dopasowanie twardnienie po DoH z
przeglądarek.
- **`install_fortress.ps1`**: nowy `-SkipDiagnostics` modyfikator
Łatwy instalator uruchom kontrolę końcową po uruchomieniu
usług, a nie wcześniej.
- **Probe Suite (`scripts/test_fortress.ps1`)**: pokazuje jak
Okna i edycja podsumowania hartowania bez zmiany kontroli
istniejące dodaje check 17, który sprawdza, że rzeczywisty IPv4 DNS
Windows wskazuje na `127.0.0.1` w aktywnych adapterach fizycznych.
- **Odinstalator (`scripts/uninstall_fortress.ps1`)**: zatwardzenie
edycja za pomocą `apply-edition-hardening.ps1 -Undo` przed usunięciem danych.

### Korekta

- **Moduł Fage poprzez wymuszenie profilu edycji**: `-Edition Enterprise` at
Zespół Pro aktywował raport Enterprise i w Home może aktywować
rejestracja firewall, klient DNS i ten sam raport, ponieważ te
moduły zadeklarowane jako `Available = $true` i tylko spojrzały na żądany poziom.
Teraz rzeczywista edycja zawsze tnie wymagany profil (`Tier` nigdy nie przewyższa
`DetectedTier`) i każdy moduł sprawdza również poziom wykryty, więc
Home Team nie prowadzi nic Pro, Pro nic o edukacji i żadnej z nich
Dwa raporty Enterprise. Profil wymuszony nad edycją
wyświetla jako `(forzado, limitado a …)` z widocznym powiadomieniem.
- Uszkodzone akcenty i symbole **w konsoli**: Windows PowerShell 5.1
Pisał za pomocą strony kodu OEM i Suite pokazany `T?nel`,
`Resoluci?n` i `???` w nagłówku. Nowy pomocnik
`scripts/console-utf8.ps1` naprawia wyjście UTF- 8 z procesu i ładowane z
wszystkie skrypty, więc `COMPROBAR.cmd` i bezpośrednie egzekucje teraz
wyświetlanie akcentów i ekranów poprawnie bez dotykania konfiguracji
system.
- Kontrola zarządzania **w `.cmd`**: `fltmc filters` jest
miejsce `net session`, które jest niewiarygodne w Windows Home.
- **BOM UTF- 8 in PowerShell** skrypty: dodano nagłówek do pięciu
Skrypty, które ich nie miały, a CI sprawdza je teraz na każdym biegu.
- Firefox **DoH (`harden-browser-doh.ps1`)**: `policies.json` jest napisane
bez BOM przed zmianą zachowywane są kopie `.fortress-bak` i `-Undo`
przywrócić kopię lub usunąć tylko `DNSOverHTTPS` bez usuwania innych zasad.
- **Services (`instalar-servicios.ps1`)**: AdGuard Home instaluje z jego
własny folder i skrypt nie zawiedzie, jeśli Tor, AdGuard lub GoodbyeDPI
i może być powtórzony z pewnością.
- **Dokumentacja:** Wyjście modelu Readme odbija 16
rzeczywiste kontrole, opis rozwiązań zbiega się z
szablon i zawiadomienie o wabiku są udokumentowane jako `AVISO`, a nie jako `FAILED`.

## [2.0.1] - 2026- 11- 24

### Korekta

- **Pakiet niekompletnego wydania**: Workflow kopiowane foldery z
manualna lista i ZIP 2.0.0 pojawiły się bez `docker/` i `.github/`
(50 pozycji z 62). Teraz używamy `git archive`, to dokładnie pasuje do
Przejrzałem pliki i nie mogę o niczym zapomnieć.

## [2.0.0] - 2026- 11- 24

Konsolidacja produkcji oraz ulepszone korekty produkcji i produkcji
Prywatność wybitna. Nie skreśla się: To całe 1.0.0 nadal działa.

### Dodano

- Sieć **(`scripts/failsafe-dns.ps1`)**: Sprawdzić co dwie minuty
z sondą TCP do portu 53. Przywraca `127.0.0.1` i zasady antyescape, jeśli
AdGuard odpowiedział i przeniósł się do awaryjnego (publiczne DNS i off rules) inaczej.
Nigdy nie nadepnąć na obcych DNS do twierdzy i wspierać `-DryRun`, `-Trace` i `-Restore`.
- **Emerytura tajemnic (`scripts/harden-env-acl.ps1`)**: usuwa dziedziczenie
od `config/.env`, zostawić tylko SYSTEM, Administratorzy i właściciel, i zapisać
Oryginalny ACL z `-Restore`.
- **Węzeł zweryfikowany (`scripts/bootstrap-node-portable.ps1`)**: pobierz
oficjalny ZIP, sprawdza SHA256 kontra `SHASUMS256.txt` i pozostawia go na
`<fortress>\node` bez dotykania rejestru (zapobiega błędom MSI 1603).
- **Robuster**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` i `ocultar_decoy.vbs` rozwiązują trasy i `node.exe`
przenośne, również gdy pies zegarek prowadzi je jako SYSTEM.
- **DoH przeglądarki niepełnosprawnej (`scripts/harden-browser-doh.ps1`)**: polityki
z Chrome, Edge i Firefox tak, aby AdGuard Home z `-Undo` nie skakać.
- **`AI_MODE` at** wartownik: `off`, `local` (Olama), `aggregate` (hash with
Domyślnie) i `full`. W `aggregate` domena nigdy nie wychodzi z zespołu.
- **Zasady antyprzecieku**: 853 / TCP (DoT) i 5353 / UDP
(mDNS) oraz 53 / UDP i 53 / TCP.
- **Apartament z 16** kontrole: `.env` ACL, reguły 853 / mDNS, świeżość
Heartbeat, Secure zadanie, polityka DoH i integralność binarna.
- **Odinstalator (`scripts/uninstall_fortress.ps1`)**: Rozwiąż pracę domową, zasady,
DNS, polityki i ACL z `-DryRun` i `-RemoveData` opcjonalne.
- **Unitarne bez testów sieciowych (`tests/*.test.js`)**: entropia, apex, beaconing,
lokalne pismo i heurystyka z `node --test`.
- **CI prawdziwe**: PowerShell przepływ pracy (składnia + PSScriptAnalyzer), Węzeł
(składnia + testy), zmienni konfiguracji, gitleaks, actionlint i
Markdownlint. Automatyczne zwolnienie za pomocą znacznika `SHA256SUMS`.
- **Szablony:** problemy błędów i aktualizacji, szablon PR, `CODEOWNERS`,
`dependabot.yml`, strona trzecia `NOTICE` i `docs/LIMITS.md`.
- **Profil Docker / Linux** w `docker/` (AdGuard Home + Tor) oraz `docs/LINUX.md`.

### Zmieniono

- **Watchdog bez** pętle ponownego uruchomienia: sprawdzanie mandatów oraz `AI_MODE`
przed rozpoczęciem wartownika, wykryć latający dzban i zastosować
5 minut chłodzenia. Eliminuje wyciek z procesów `wscript` obserwowany w
produkcja (188 procesów).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, kopie
nowych skryptów, rejestracji niezabezpieczonych i ACL `.env` do
koniec instalacji.
- **`torrc.template`**: `IsolateSOCKSAuth` at `SocksPort` oraz `ClientUseIPv6 0`
aby uniknąć przerw w obwodach.
- **Apartament**: od 10 do 16 kontroli i aktualny nagłówek.

### Korekta

- **Tajne czytanie pchły**: ACL odziedziczone po `config/.env` w tym
Kontener do aplikacji SID (`S-1-15-3-...`) i pozwala na przeczytanie
Gemini i hasło Panelu do spakowanych aplikacji.
- **Sentinel bez uprawnień**: nie przenosi się już do nieskończonej pętli notyfikować
i czekać pięć minut.
- **`AI_MODE=aggregate` bez kodu**: spada do miejscowej heurystyki zamiast
Nie udało się.

## [1.0.0] - 2026- 09- 30

### Dodano
- **Tunel SOCKS5 przez Upstream (`AdGuardHome.template.yaml`)**: Ściśle przekierowując wszystkie żądania DNS do lokalnego Tor SOCKS5 Proxy (`[https://...] socks5://127.0.0.1:9050`), zapewnienie, że DoH rozwiązuje nigdy nie przestrzegać rzeczywistego adresu IP.
- **rozszerzony zestaw diagnostyczny do 10 testów (`scripts/test_fortress.ps1`)**: Automatyczne monitorowanie portów 53 UDP, proxy SOCKS5 Tor (9050), Tor rodzime DNS (5350), rozdzielczość lokalna, `.onion` wirtualne mapowanie IP, dGA / blok telemetrii, sterownik GoodbyeDPI, Sentinel, generator wabików i status SharedAccess.
- **Heartbeat and Resilence at Watchdog (`scripts/watchdog.ps1`)**: Pętla centralna chroniona przed niekontrolowanymi wyjątkami `watchdog.heartbeat` plik do audytu utracone cykle i obsługa rotacji obwodu Tor (`SIGNAL NEWNYM` w porcie 9051 przez `TOR_CONTROL_PASSWORD`).
- Weryfikacja wstępna **i wspólny basen (`scripts/decoy_dns.js`)**: Wstępne monitorowanie połączeń `127.0.0.1` z wykładniczym backupem i dywersyfikacją ruchu z mieszaną pulą (70% akademicki / 30% popularnego ruchu web) w celu zmniejszenia pobierania odcisków palców.
-  **Polityka sprawozdawcza**: Dodatek `SECURITY.md` z procedurą odpowiedzialnego ujawniania informacji oraz `CONTRIBUTING.md` ze standardem kodowania UTF- 8 z BOM i TypeScript / JavaScript stdlib.
- **Dokumentacja odwracalności:** Nowa sekcja `docs/WINDOWS_PORT_53_FIX.md`, która określa kroki w celu przywrócenia oryginalnej konfiguracji systemu Windows i usługi `SharedAccess`.

### Zmieniono
- Parametr przenośny **(`tools/*.js` i `launchers/*.vbs`)**: Zastąpienie `C:\AdGuardHome` Hardcode Roads przez `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` i dynamicznej rozdzielczości Dróg `FileSystemObject` na wszystkich VBScript ciche miotacze.
- **Optymalizacja toru (`config/torrc.template`)**: `MaxCircuitDirtiness 1800` ustawienie (30 minut w celu uniknięcia nadmiernego zatkania obwodu), `ControlPort 127.0.0.1:9051` umożliwiające, `HashedControlPassword` instrukcje szyfrowania, antycenzurę (`UseBridges`) oraz dokumentację wszystkich dyrektyw.
- Metodates opakowań **(`package.json`)**: Definicja `"engines": { "node": ">=18" }`, skrypty kontrolne, ogłoszenie informacyjne w `postinstall`, linki do repozytorium, błędy i autopage.
- **Bezpieczna arbitraż portów 53 (`scripts/watchdog.ps1`)**: Biała lista procesów autoryzowanych (`dnscache`, `svchost`, `wslhost`, `wslrelay` oraz `AdGuardHome`) w celu uniknięcia przypadkowych zakończeń podstawowych usług systemu operacyjnego.
- **Skradziony klient HTTP (`scripts/ai_dns_guard.js`)**: dedykowanych agentów HTTP / HTTPS (`keepAlive: false`, `maxSockets: 4`), przymusowe niszczenie gniazda z podłączeniem lub timeout poronienia i przechwytywanie `SIGINT` / `SIGTERM` sygnalizacja zamknięcia z końcówką.

### Korekta
- **UTF- 8 Kodyfikacja z BOM w PowerShell** Skrypty: Konwersja `install_fortress.ps1`, `watchdog.ps1` oraz `test_fortress.ps1` do UTF- 8 z BOM (`0xEF, 0xBB, 0xBF`) format, rozwiązanie problemu blokowania błędu syntetycznego w systemie Windows PowerShell 5.1.
- **Eliminacja mutacji niszczącej `ServiceDll`**: Zmiana `ServiceDll = ipnathlp.dll.disabled` do instalatora został usunięty przez przyjęcie jasne `IcsDnsEnabled=0`- rozwiązanie i usuwanie tygrysów niedojrzałych.
-  **Przetwarzanie `.env`**: Ulepszony parser regularnych wyrażeń zmiennych środowiskowych, aby pominąć komentarze i jasne cytaty w wartościach.
