# 🔍 Kompletny audyt techniczny - adguardome- tor- dns- forteca

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Nota wydania v3.0.0 (2027-01-01):** audyt produkcyjny na żywo + pełna integracja **Fortress XDR Local v4.5.2** (natywny Sysmon `wevtapi.dll`, działające `<NetworkConnect onmatch="exclude">`, strumieniowy JA4 bez przekroczeń czasu, czyszczenie osieroconych procesów `llama-server.exe` przy **0 MiB VRAM w spoczynku**, pamięć podręczna `Dnscache` w DNS Bypass, filtr rzeczywistej trwałości i ochrona anty-FP w grafie), rozszerzenie **Snort IDS do 76 reguł** zwalidowanych przez `snort -T`, czyszczenie rezydualnych wpisów ACE (`S-1-5-21-...`) w `Grant-Acl` i `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** oraz **174 testy automatyczne + 29/29 sprawdzeń na żywo**.

> **Nota wydania v2.3.0 (2026-12-21):** ustalenia F-01..F-31 z faz 3–4k są ujęte w wydaniu 2.3.0 z failsafe fail-closed domyślnie, ACL Snorta według zakresów, globalnymi mutexami bez `Users`, DoH IPv6 w nftables i PSSA z 0 blokerami.

> Data: 30 / 09 / 2026 · Ostatnia zmiana: 18 / 12 / 2026 (v2.2.10) · Reviser: Buffy (Codebuff) · Emerytura: Zespół Antygrawitacyjny Devops · Status: **100% Poprawiono i sprawdzono**

## Wyrok ogólny
Wszystkie wyniki krytyczne (C1 do C7) i poprawa (M1 do M20) zostały całkowicie skorygowane. Skrypty PowerShell mają UTF- 8 z kodowaniem BOM i przechodzą monitorowanie składni z 0 błędami w PowerShell 5.1 i 7. Główny szablon tworzy 100% DNS ruchu wyższego przez proxy SOCKS5 Tor. port arbitrage 53 działa ze ścisłą białą listą. Klienci Node.js wdrażają dedykowanych agentów HTTP, zarządzanie sygnałem i backup; oraz dokumentacja obejmuje politykę bezpieczeństwa, ryzyko operacyjne i formalne zmiany.

---

## KRYTYKA 🔴 (instalacja przerw lub bezpieczeństwo)

### C1. `install_fortress.ps1` nie może być uruchomiony - bez BOM, PowerShell 5.1 łamie go - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:**Wszystkie skrypty PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) zostały zamienione na**UTF- 8 z BOM** (`0xEF, 0xBB, 0xBF`). Krok `bom-check` został dodany w zadaniu `scripts` GitHub Actions, który automatycznie wycenia obecność nagłówka przy każdym commit.
- **Weryfikacja:** `[System.Management.Automation.Language.Parser]::ParseFile()` działa w trybie PowerShell 5.1 i PS 7 bez ostrzeżeń i błędów (0 błędów).

### C2. Główny szablon obiecuje Tor, ale DNS nie przechodzi przez Tor - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** W `config/AdGuardHome.template.yaml` wszystkie dyrektywy `upstream_dns` zostały zaktualizowane do wyraźnego formatu proxy:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
W `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`), a rozróżnienie pomiędzy `http_proxy` (aktualizacje i listy) i `upstream_dns socks5://` (rzeczywisty ruch DNS) zostało wyraźnie udokumentowane w uwagach YAML.

### C3. `docs/WINDOWS_PORT_53_FIX.md` zaleca wyłączenie `ServiceDll` z SharedAccess - łamie funkcje Windows - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:**Mutacja `ServiceDll = ipnathlp.dll.disabled` w `scripts/install_fortress.ps1` została całkowicie wyeliminowana. W `docs/WINDOWS_PORT_53_FIX.md` usunięto sekcję o destrukcyjnej neutralizacji i opracowano formalną sekcję**dotyczącą odwracalności i przywracania**, dokumentującą jak odwrócić wartości w rejestrze Windows (`%SystemRoot%\System32\ipnathlp.dll`) i dlaczego `IcsDnsEnabled=0` z usuwaniem tygrysów jest jasną i nieinwazyjną metodą.

### C4. `watchdog.ps1` zabija dowolny port 53 (z wyjątkiem AdGuardHome) - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** In `scripts/watchdog.ps1` (sekcja 2.5) wdrożono bezpieczną białą listę procesów systemowych (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). Strażnik wymusza zatrzymanie (`Stop-Process -Force`) tylko wtedy, gdy jest jasne, że proces należy do `SharedAccess` (ICS) lub jest powiązany z aktami `ipnathlp.dll`. W każdym innym przypadku wpis do dziennika jest wydawany bez przerywania procesów systemowych.

### C5. `ai_dns_guard.js` nie zamyka połączeń HTTP, jeśli odpowiedź nie dotrze do `end` - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** In `scripts/ai_dns_guard.js`, zarówno `aghRequest`, jak i `askGemini` zostały zrefakturowane w celu zastosowania specjalnych agentów `http.Agent` i `https.Agent` z `keepAlive: false` i `maxSockets: 4`. Do wydarzenia `'aborted'` dodano czytelniki, wymuszone niszczenie gniazd przy użyciu `req.destroy()` na wszystkich trasach błędów / timeout oraz odblokowywanie z oznakowaniem `SIGINT` i `SIGTERM`.

### C6. `ai_dns_guard.js` pozostaje z danymi tekstowymi AdGuard w `.env` - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Zastosowano parser bardziej rygorystycznych zmiennych środowiskowych, które ignorują linie komentarzy (`#` i `;`) i cheers otaczających mecze. Najlepsze praktyki w zakresie bezpieczeństwa zostały udokumentowane w `SECURITY.md`, a związane z nimi ostrzeżenie zostało dodane w `config/.env.example`.

### C7. `torrc.template` ma dyrektywę bez rzeczywistego efektu + niebezpieczne wartości - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** In `config/torrc.template`, `MaxCircuitDirtiness 600` został zaktualizowany (zapobieganie masywnemu obiegowi), `ControlPort 127.0.0.1:9051` został aktywowany, procedura uwierzytelniania została udokumentowana za pomocą `HashedControlPassword`, dodano szczegółowe komentarze dla każdego parametru oraz dodano obsługę `scripts/watchdog.ps1` (`Invoke-TorNewNym`), aby obrócić obwody o kontrolowanej formie, jeśli utworzono `TOR_CONTROL_PASSWORD`.

---

## PRZYWÓZ 🟡 (jakość, niezawodność, konserwacja)

### M1. Przepływ pracy CI istnieje na dysku, ale NIE w GitHub - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Kompletny przepływ pracy został opracowany i zatwierdzony w `.github/workflows/main.yml`, w tym krzyżowa walidacja PowerShell (5.1 i 7), kontrola BOM, składnia JavaScript z `node --check`, statyczna analiza bezpieczeństwa i walidacja szablonów YAML.

### M2. IQ skanuje tajemnice tylko w HEAD, nie historyczne - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Oficjalny `gitleaks/gitleaks-action@v2` z `fetch-depth: 0` został włączony do przepływu pracy CI w celu przeprowadzenia audytu pełnej historii zobowiązań do poszukiwania wyzwań lub wyzwań.

### M3. `README.md` Obietnice A 10 / 10 Test, że nie powiodło się w czystej instalacji - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** `scripts/test_fortress.ps1` został zaktualizowany, aby klasyfikować opcjonalne moduły bazujące na Node.js- oparte (`ai_dns_guard.js` i `decoy_dns.js`) z żółtymi kropkami informacyjnymi (`AVISO`), wskazując "DIY CRITIC NUCLEO", gdy działa 8 podstawowych usług.

### M4. `watchdog.ps1` nie ma limitu czasowego lub śmiertelnego zarządzania błędami - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Ciało głównej pętli `scripts/watchdog.ps1` zamknięto w globalnych blokach `try/catch`, aby uniknąć cichych upadków. Podczas startu dodano mechanizm ciągłej rejestracji w `watchdog.heartbeat` oraz wykrywanie utraconych cykli (> 10 minut).

### M5. `test_fortress.ps1` nie rozróżnia "usługi stop" i "portu zajmowanego przez innego" - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Port sprawdza 53, 9050, 5350 i status SharedAccess drukuje teraz konkretne diagnozy ze szczegółami FIP, nazwą procesu konfliktu i sugeruje działania naprawcze.

### M6. `decoy_dns.js` zawsze rozwiązuje problem `127.0.0.1` bez sprawdzania, czy AdGuard Home żyje - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Funkcja `verifyConnectivity()` została włączona do `scripts/decoy_dns.js` z maksymalnie 5 ponownych prób i wykładniczych retreacji (od 5 do 30 lat) przed rozpoczęciem wysyłania sadzonek, wprowadzając w tryb zdegradowany bez nasycenia logarytmów, jeśli AdGuard Home był niedostępny.

### M7. `decoy_dns.js` nie zmienia wystarczająco domen (jego własne odciski palców) - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Generator został rozszerzony o drugą grupę popularnych domen internetowych (wiadomości `POPULAR_DOMAINS`, e-commerce, streaming i technologia), rozprowadzając konsultacje do stosunku 70% ruchu akademickiego i naukowego i 30% ogólnego ruchu internetowego z dynamicznym jitter (20- 55).

### M8. `build_master_fortress.js` i `generate_config.js` mają trasy do `C:\AdGuardHome` - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Wszystkie narzędzia w `tools/*.js` zostały sparametryzowane w celu wsparcia `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, obsługi argumentów linii poleceń, dynamicznego wykrywania sekcji po `user_rules` (unikanie sztywnych cięć według numerów linii) oraz weryfikacji istnienia plików źródłowych.

### M9. `config/.env.example` używa formatu INI (`[TEMPLATE]`), którego `ai_dns_guard.js` nie rozumie - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** `config/.env.example` został homogenizowany ze standardową składnią `CLAVE=VALOR`, a regularne odczytywanie wyrażenia w `scripts/ai_dns_guard.js` zostało poprawione, aby wykluczyć komentarze i wyciąć comks.

### M10. `launchers/*.vbs` celować w hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Trzy pliki VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) teraz używają `WScript.ScriptFullName` i `Scripting.FileSystemObject` do dynamicznego obliczania ścieżki skryptu, który ma być uruchomiony, przeszukiwanie zarówno w bieżącym katalogu jak i folderach siostrzanych (`../scripts/`).

### M11. `package.json` nie ma `engines`, ani dobrze widocznych `license`, ani skryptów instalacyjnych - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Metadane zostały zaktualizowane w `package.json` poprzez dodanie skryptów `"engines": { "node": ">=18" }`, `test` i `test:health`, haka informacyjnego `postinstall`, pól `repository`, `bugs`, `homepage` i licencji MIT.

### M12. `CONTRIBUTING.md`, `SECURITY.md` i szablony emisji - `[CORREGIDO]`
- Zaimplementowane rozwiązanie **: Ustanowiono** `SECURITY.md` (skoordynowana polityka w zakresie informacji informacyjnych i prywatnych sprawozdań) oraz `CONTRIBUTING.md` (standardy kodowania, wymagania UTF- 8 BOM i konwencje zobowiązań).

### M13. Wiki żyje jako podmoduł ręczny, ale nie jest zarejestrowany jako git submodule - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Wiki przebywa w swoim specjalnym oficjalnym repozytorium GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`) i pozostaje zsynchronizowany i kanonicznie połączony z `README.md`.

### M14. `.gitignore` wyklucza `wiki/`, ale również śledzić luźne pliki - `[CORREGIDO]`
- Zaimplementowane rozwiązanie **: Dokument** `.gitignore` z precyzją wyklucza lokalne kopie wiki i zapobiega wyciekowi danych uwierzytelniających, plików cache lub logowania.

### M15. Podwójne i bez unikalnego źródła prawdy - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Architektura i formalny schemat modelu został ustanowiony w `docs/ARCHITECTURE.md` i na oficjalnej Wiki i ustanowił bezpośrednie odniesienia kanoniczne z `README.md`.

### M16. brakująca wersja i zmiennokształtny - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Plik `CHANGELOG.md` został utworzony po *Keep Changelog* i *Semantic Version* specyfikacji i szczegółowo wszystkie zmiany w wersji 1.0.0.

### M17. README nie wspomina o ryzyku związanym ze stosowaniem preparatu GoodbyeDPI - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:**Sekcja**"⚠️ znane zagrożenia i granice operacyjne"** został włączony do `README.md`, wyjaśniając wpływ kierowcy WinDivert na systemy antytermiczne (Vanguard, BattleEye), początkowe opóźnienie konsultacji DNS przez Tor i filtrowanie zapobiegawcze wysokiego ryzyka TLDS.

### M18. `torrc.template` brak `UseBridges 0` wyraźne + `ClientTransportPlugin` - `[CORREGIDO]`
- Zaimplementowane rozwiązanie **: Wytyczne** oraz uwagi wyjaśniające zostały dodane w `config/torrc.template` o tym, jak aktywować mosty `obfs4` i transport łączący dla środowisk z cenzurą państwową sieci Tor.

### M19. `torrc.template` komentarze nie wyjaśniają, dlaczego każda wartość - `[CORREGIDO]`
- **Zaimplementowane rozwiązanie:** Każdy parametr (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) posiada teraz komentarze techniczne szczegółowo opisujące jego kryptograficzny i operacyjny cel.

### M20. `test_fortress.ps1` nie mierzy rzeczywistego opóźnienia za pośrednictwem Tor - `[CORREGIDO]`
-  **Odrzucony roztwór:** Został włączony do `scripts/test_fortress.ps1` badanie aktywnego punktu końcowego `https://check.torproject.org/api/ip` przez SOCKS5, sprawdzanie w czasie rzeczywistym, czy w konsultacjach uczestniczy oficjalny węzeł wyjściowy Tor (`IsTor: true`).


## Załącznik - Wzmocnienie według wydania systemu Windows (2026- 11- 25)

- **Cel:** dostosować rodzime twardnienie do Windows Home, Pro, Edukacja i
Enterprise bez podwajania lub osłabienia rdzenia DNS / Tor.
- **Projekt:** `scripts/windows-edition.ps1` wykrywa rzeczywistą edycję poprzez rejestrację
i oblicza poziom dokładności; Tylko `scripts/apply-edition-hardening.ps1`
i zapisać oryginalny status, aby odwrócić je z powrotem.
- **Kontrola bezpieczeństwa:** AppLocker, App Control / WDAC, Creative Guard,
BitLocker, Hyper- V / Sandbox i Application Guard są z **tylko czytania**. Nie wiem.
blokowanie aplikacji i funkcje umożliwiające opuszczenie sprzętu
Nie zaczynając. Obrona jest ustawiona jako tryb audytu, nigdy blokada.
- **Odwrócenie:** firewall, DNS Rejestracja klienta i bronić preferencji
są przywrócone za pomocą `-Undo` Deinstaller uruchamia go automatycznie. W
status pozostaje, jeśli rewersja zawiedzie tak, że może być ponownie przetestowane.
- **Monitoring lokalny: Profile** Dom, Pro, Edukacja i Przedsiębiorczość
przetestowany w trybie `-DryRun` w systemie Windows 11 Pro został zastosowany i odwrócił profil
Pro i wymuszony profil Enterprise, sprawdzając firewall, rejestr DNS,
Ochrona sieci, kontrolowany dostęp do folderów i zasady ASR powrót do ich
wartość pierwotna.
- **Limity:** w domu nie mają rodzimych modułów do zastosowania. w edukacji i
Kontrola ImpLocker / Creative Guard firmy zależy, że
system posiada te cechy. Hartowanie nie zastępuje polityki
Firma Intune / GPO.

## Załącznik - Przegląd 2.2.5: Dostępność i weryfikacja DNS (2026- 12- 18)

Przegląd incydentu 18 / 12 / 2026 42 i 11: 52 UTC z live AdGuard Home) i korekty opublikowane w wersji 2.2.5.

### H1. Safe nie wykrył "AdGuard żywy, ale nierozwiązany" - `[CORREGIDO]`
- **Przyczyna:** `scripts/failsafe-dns.ps1` Okazało się, że port 53 / TCP był otwarty. z DoH / Most Tor w dół, AdGuard Home zaakceptował połączenie, ale nie rozwiązał nazwy. Sprzęt był bez Internetu bez aktywacji trybu awaryjnego.
- **Zaimplementowane rozwiązanie:** Fixsecurity robi prawdziwe DNS (UDP 53 do `127.0.0.1`) konsultacje znanych nazw. Jeśli AdGuard odpowiada, ale nie rozwiązuje, przejść do trybu awaryjnego  (publiczne DNS `1.1.1.1` / `1.0.0.1` i zasady anty-escape wyłączone). ponownie rozwiązać, przywrócić tylko tryb twierdzy (zasady `127.0.0.1` +).
- **Weryfikacja:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Aktywny profil DNS `tor` (most DoH 127.0.0.1: Rozporządzenie Parlamentu Europejskiego i Rady (UE, Euratom) nr 966 / 2012 z dnia 25 października 2012 r. w sprawie zasad finansowych mających zastosowanie do budżetu ogólnego Unii oraz uchylające rozporządzenie Rady (WE, Euratom) nr 1605 / 2002 (Dz.U. L 298 z 26.10.2012, s. 1).

### H2. Watchdog nie zresetował Tor, jeśli wyjście nie powiodło się przy otwartym porcie 9050 - `[CORREGIDO]`
- **Przyczyna:** `scripts/watchdog.ps1` tylko zresetować `tor` usługi raz SOCKS5 9050 port został zamknięty. Jesień Tor z otwartym portem (`Timeout SOCKS5` at `doh-bridge.log`) pozostawał niezmieniony.
- **Zaimplementowane rozwiązanie:**, jeśli audyt końcowy wykryje wyjście Tor przy 2 kolejnych audytach, pies obserwacyjny ponownie uruchamia usługę `tor` z 5-minutowym odczekaniem między ponownym uruchomieniem.
- **Weryfikacja:** nagrywa `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` co 5 minut; `tor` i `AdGuardHome` jako `Running`.

### H3. Zaawansowane skrypty niezaktualizowane i wielorakie - `[CORREGIDO]`
- **Przyczyna:** `C:\AdGuardHome` jeśli `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` oraz `integrity-check.ps1` w wersjach przed 2.2.5, a manifest SHA- 256 wynosił 14 / 12. W `scripts/test_fortress.ps1` Apartament dał 26 / 28: Brak 16 (hash binarny) i 21 (hash skryptowy).
- **Zaimplementowane rozwiązanie:**został zaktualizowany do wersji repozytorium (kopie `.bak-20261218-1345`), manifest z `integrity-check.ps1 -Create` (49 plików, 2.2.5) został zregenerowany, a `data\adguard-home.sha256` został zaktualizowany do podpisanego binarnego**AdGuard Home v1.0.2** (Hash SHA- 256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Authenticode podpis ważny z Adcare Software Limited, `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9` print).
- **Weryfikacja:**`integrity-check.ps1 -Verify` → "Poprawna integralność: 49 niezmienionych plików "`scripts/test_fortress.ps1` Suite da**28 / 28** at Windows 11 Pro DNS at `127.0.0.1`, `example.com`, `www.wikipedia.org` i `www.cloudflare.com` rozdzielczość, `example.com` HTTPS z kodem 200 i DoH 5336 mostek operacyjny.

### Dowód wersji 2.2.5
- Wydanie `v2.2.5` opublikowane z `fortress-v2.2.5.zip`, `SHA256SUMS` i SLSA opieki.
- Zgłoszenie `01ba1b2` korekta (znacznik `v2.2.5`) i commit `5ca42c1` Nota weryfikacyjna do `main` CI i CodeQL na zielono.
- Ostatni apartament: **28 / 28** na rzeczywistym sprzęcie.

## Załącznik - Przegląd 2.2.6: Monitorowanie IDS Snort (2026- 12- 18)

Przegląd ODS Snort 2.9.20 produkcji i korekty weryfikacji, zasad i pozwoleń datora.

### H4. Weryfikacja Snorta nie zbiegła się z przepisami Rev 3 - `[CORREGIDO]`
- **Przyczyna:** obsługa `SnortIDS`, alarmy i pies zegarek pracował (0 `verify_snort.ps1` nieprawidłowości), ale dwa kontrole dały AVSO: Zasada PROW (`1000040`, Rev 3) tylko zaalarmować ruch `$LOCAL_IP:3389` A test wysłał ich do drzwi łącznika. W WPAD TCP (`1000071`, Rev 3) zasada szuka `wpad` at `http_header` i wysłany test `Host: facebook.com` (`/wpad.dat` pokrycie `1000072` SID). Poza tym, `config/local.rules` pozostawał na Rev 2 (27 zasad z akcentami), `extras/snort/local.rules` miał Rev 3 (32 zasady ze stałym routerem IP).
-  **Odrzucony roztwór:** `verify_snort.ps1` wysłać wniosek `Host: wpad` (SID) `1000071`), sprawdza SID `1000072` i PROW w porównaniu z `$LOCAL_IP:3389` w `\Device\NPF_Loopback` (SID) `1000040`). `config/local.rules` oraz `extras/snort/local.rules` są identyczne: 32 Rev 3 zasady w ASCII i `$GATEWAY_IP` w `1000050` / `1000051` i kopie zostały rozmieszczone w `C:\Snort\rules\local.rules` (przed wycofaniem, `snort -T` OK z 32 zasadami i ponowne uruchomienie `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` bez pozwolenia dla Administratorów i SYSTEMU - `[CORREGIDO]`
- **Przyczyna:** plik miał wyraźny ACL tylko dla `SERVICIO LOCAL:(RX)`. Obserwator pracował (uruchomić jako `SERVICIO LOCAL`) ale `snort-notify.ps1 -Test` test ręczny nie powiódł się z "Odrzuconym dostępem" oraz `verify_snort.ps1`6 czeków dało FAIL.
- **Zaimplementowane rozwiązanie:** `icacls C:\Snort\snort-notify.ps1 /reset` odzyskuje odziedziczone zezwolenia od `C:\Snort` (użytkownicy RX, obsługa LOCAL RX, administratorzy F, SYSTEM F) Inne pliki `C:\Snort` mają już prawidłowe ACL.
- **Weryfikacja:** manualny test push zwraca `OK: Notificacion manual enviada via tor-socks5`.

### Nota powtarzająca (`threshold.conf`)
- `extras/snort/threshold.append` ogranicza każdy SID do 60-300 s. Aby uruchomić `verify_snort.ps1` dwa razy wewnątrz tego okna powoduje niewidoczne SID AVIDOS (nie jest to błąd IRS). Po ponownym uruchomieniu `SnortIDS` lub odczekać 5 minut, pełne przejście z **28 / 28 OK**.

### Dowód wersji 2.2.6
- `SnortIDS` `Running`, aktywa `snort.exe`, wzrost `alert.ids`, zatrudnienie `Snort_Health`, `Snort_LogRotate` i `Snort_Notify_Watcher` To prawda. `integrity-check.ps1 -Verify` OK (49 plików), `test_fortress.ps1` **28 / 28**i `verify_snort.ps1`**28 / 28 OK** (w tym test push) `ntfy`).
- Zgłoszenie korekty w `main` CI i CodeQL na zielono.

## Załącznik - Przegląd 2.2.7: Rozbudowa i zarządzanie (2026- 12- 18)

### H6. Ograniczony i fałszywy pozytywny zasięg SSDP - `[CORREGIDO]`
- **Przyczyna:** IRS miało tylko 32 lokalne przepisy (SID `1000001` - `1000081`), bez wykrycia siły brutto SSH / PROW, powolne skanowanie, Flood ICMP, zdalne dostęp, niebezpieczne protokoły, tylne porty, eksfiltracja ICMP, user-agents i pobieranie HTTP. W `1000100` Reguła (SSDP / UPnP) oznaczała również legalny lokalny multicast `239.255.255.250:1900`, jako `!$HOME_NET` nie obejmował zakresu wieloośrodkowego.
-  **Odrzucony roztwór:**23 nowe zasady (SID) `1000090` – `1000112` Rev. 1) `config/local.rules` oraz `extras/snort/local.rules` (ogółem 56) `event_filter` według pochodzenia `extras/snort/threshold.append` oraz `C:\Snort\etc\threshold.conf` (60 s lub 120 s) oraz `HOME_NET` zwiększenie `224.0.0.0/4` w `config/snort.conf.template` oraz `snort.conf` rozmieszczone. `snort -T` z**56 zasad**.
- **Weryfikacja:** rzeczywisty pożar z `1000090` (6 + SYN do `$LOCAL_IP:22` w Loopback), `1000101` (SYN do portu 4444), `1000105` (User- Agent curl) i `1000110` (URI `.exe`) nie generuje już alarmów `1000100`.

### H7. Bez jednolitego programu zarządzania - `[AÑADIDO]`
-  **Odrzucony roztwór:** `GESTOR_SNORT.cmd` (dzban z UAC) oraz `snort-manager.ps1` (konsola, ASCII, menu i tryb bezpośredni) `-Opcion N` z `-Lineas`, `-Sid` oraz `-VerifyArgs`) z 12 opcjami: ogólny status, wpisy i podsumowanie SID, zasady i filtry z wyszukiwaniem SID, konfiguracją, pełną weryfikacją, monitorowaniem usług, rotacją, powiadomieniami ntfy, integralność i Suite, kompletny raport `C:\Snort\log` oraz szczegółowej pomocy.
- **Weryfikacja:**opcje 1- 4, 10- 12 bezpośrednie i interaktywne menu (12 → 0) z poprawnym wyjściem; `verify_snort.ps1`**28 / 28 OK**.

### Dowód wersji 2.2.7
- `snort -T` OK z **56 zasadami** `SnortIDS` `Running` `alert.ids` raportem hodowlanym sporządzonym przez `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 OK**.
- Uruchomić w `main` CI i CodeQL na zielono.

## Załącznik - Przegląd 2.2.8: `test_fortress.ps1` bez administratora (2026- 12- 18)

### H8. Apartament popełnił błędy podczas biegu bez przywilejów - `[CORREGIDO]`
- **Przyczyna:**`scripts/test_fortress.ps1` nie sprawdził, czy sesja była Administratorem. W `C:\AdGuardHome` ACL odmówił odczytu `AdGuardHome.exe`, `Get-Acl` oraz `integrity-check.ps1` oraz DoH (SYSTEM) Proces mostowy nie był widoczny jako niepodniesiony PowerShell (na przykład: `...\adguard dns\scripts\test_fortress.ps1`). Apartament dał**21 / 28** z fałszywymi błędami lub ostrzeżeniami w kontrolach 14 (zadanie "No Registered"), 16 (`Test-Path` z "Odrzuconym dostępem" w `AdGuardHome.exe`), 20 (`Get-Acl` / Odzysk z "Nieprawidłową Operacją"), 21 ("zmienionymi haszami") i 23 ("zatrzymanym mostem"). Służba, zadania, most i manifest były rzeczywiście słuszne.
- **Zaimplementowane rozwiązanie:** Manager 's check at first (`WindowsPrincipal.IsInRole`) Jeśli nie jest wysoki, skrypt zostanie ponownie zwolniony do wysokiego okna z UAC (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) i zwrócony kod 1. W przypadku anulowania UAC należy podać jako administratora za pomocą `COMPROBAR.cmd` lub PowerShell. Sprawdź 16 używa `$env:FORTRESS_DIR` z `C:\AdGuardHome` domyślnie i `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. Brak zmian w pozostałych kontrolach i `COMPROBAR.cmd`.
- **Wdrożenie:** `scripts/test_fortress.ps1` zaktualizowane do `main` (commit `e3487c3`), skopiowany do `C:\AdGuardHome\test_fortress.ps1` i zsynchronizowane do lokalnych kopii roboczych. `integrity-check.ps1 -Create` regenerowane `fortress.manifest.json` oraz `config\baseline` (49 plików).
- **Weryfikacja:**`test_fortress.ps1`**28 / 28**wysokie `integrity-check.ps1 -Verify`**49 niezmienione pliki** `snort -T` i `verify_snort.ps1` niezmienione CI i CodeQL zielone w `e3487c3`. Ścieżka bez administratora (UAC i wysokie okno) nie została uruchomiona interaktywnie, aby uniknąć otwarcia UAC na sesji użytkownika. Składnia z 0 błędami i wysoką wydajnością została potwierdzona.

### Dowód wersji 2.2.8
- Status sprzętu po zmianie: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` oraz `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (ostatni wynik 0) oraz `AdGuardHome_Fortress_DoHBridge` `Running` zadanie `test_fortress.ps1` **28 / 28** **49 / 49** integralność CI oraz CodeQL zielone w `main` (`e3487c3`).

## Zamknięcie kontroli v2.2.9 (2026- 12- 18)

- **Zamknięte** prywatność: `scripts/snort-notify.ps1` nie ma cichego Fallback do `https-direct` Active Tor `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60 's Backoff, `--max-time 8`, obrotowe Socks i zbudowany `[WARN]`.
- **Łańcuch dostaw:** `scripts/descargar-componentes.ps1` ustawia wersję i SHA- 256 (AdGuard Home v1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) i Authenticode ważne od `AdGuardHome.exe`.
- **Tajemnice**: hasła przez plik tymczasowy z wyłącznym ACL (bez argumentów CLI), natychmiastowy ACL na `PANEL-CREDENCIALES.txt` i `.env`. Przełącznik `-SkipEnvAcl` istnieje jako udokumentowana opcja `install_fortress.ps1`, aby pominąć tylko ten ACL.
- **Dostępność:** `failsafe-dns.ps1` wykorzystuje faktyczne sondy UDP (`TimeoutMs=6500`), przywracania i kontroli serwisowej / SOCKS 9050 przed wypadkiem.
- **Smurit i jakość**: dostrojone zasady, obracane dzienniki NSSM, pies patrolowy / `Snort_Health`, CI z uniwersalnym BOM, PSSA bloker, linki, wersja i i18N 21 rodzin w 12 językach.

## (2026 - 12- 18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` zawiera `Password:` puste w odniesieniu do `$Password`. Retygowanie `$panelSecret`, klirens pamięci i monitorowanie `$LASTEXITCODE` po `icacls` przed zapisaniem hasła.
- **`snort-notify.ps1`**: W `S-1-5-32-519` SID nie istnieje w systemie Windows. `.curlcfg`ACL używa teraz `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (Administratorzy) oraz `S-1-5-19:R` (LOCAL SERVICE). Plik zostanie utworzony pusty i miękki i zapisze tylko adres URL / token jeśli `icacls` zwraca 0. Jeśli spudłujesz, pozbądź się i zrób aborcję.
- **Tajemnice i ACL**: `instalar-todo.ps1` oraz `preparar-config-inicial.ps1` kontrola `$LASTEXITCODE` przed napisaniem sekretów. `Save-NotifyEnv` zastosowanie tego samego wzoru.
- **Lint**: `tools/check-ps-syntax.ps1` oraz `tools/check-ps-param-collisions.ps1` wyłączenie `.git`, `node_modules` oraz `dist`. `npm run lint:ps` wychodzi z 0 z `node_modules` Obecny. PSSA i CI używają tego samego filtra.
- **UX**: `test_fortress.ps1` dodaje `-Pause` i automatyczną pauzę w interaktywnych egzekucjach.
- **i18n**: `check-i18n.py` zakazuje podsumowań, wymaga parytetu sekcyjnego ≥ 80%, stosunek długości / akapity i bieżąca wersja w `README`, `AUDITORIA`, `CHANGELOG` i `RELEASE-NOTES`. 21 / 21 rodzin w pełni przetłumaczone na 12 języków, a Wiki na 12 języków.
- Operacja na żywo **(zweryfikowana)**: `C:\AdGuardHome\AdGuardHome.exe` es**v1.0.2**(`--version`), SHA- 256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, firma `Valid` de `Adguard Software Limited` AdGuard Home**v1.0.0** (SHA- 256 `538f3863...`) dla sworznia redukcyjnego. Różnica jest udokumentowana: na dysku są podpisane v1.0.2 Nowa instalacja wykorzystuje sprawdzone v1.0.0.
- **`VER_SNORT.exe`**: Niepodpisane WinForms (`FileVersion 0.0.0.0`, SHA- 256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) od `jpscalero/snort-fortress` v1.1.1.1.. Wycofał się. `C:\Snort` za jego plecami. `COMPROBAR_SNORT.cmd` oraz `GESTOR_SNORT.cmd` są wykorzystywane do wspólnego rozmieszczenia.
- **Ostrzeżenia sieciowe:** `1000060` / `1000061` / `1000062` / `1000070` obserwowane w `alert.ids` są syntetycznymi sonami `verify_snort.ps1` i mDNS z sąsiadami LAN (`192.168.0.93/.108/.115` i Link- lokalne IPv6 `fe80::...` z innego sprzętu). Host nie ma IPv6 Link- local). `1000105` (User- Agent `curl`) odpowiada testom z `curl`. Utwardzanie lokalne jest stosowane: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` w aktywnych adapterach oraz `Dnscache\Parameters\EnableMDNS=0`.
- **EOL i Hash**: `.gitattributes` określa CRLF dla `*.ps1`, `*.cmd` oraz `*.rules` 9 plików udostępnianych z `C:\Snort` mają identyczne SHA- 256 (`match=True`).

## Załącznik — Audyt integralny 2026-12-19 (gałąź robocza)

Pełny przegląd techniczny na gałęzi `auditoria/integral-20261219` (baza `52cd3ea`, wersja 2.2.10 bez zmian). Zmiany znajdują się w lokalnych commitach i nie zostały wdrożone w rzeczywistym systemie Windows ani opublikowane zdalnie.

### Potwierdzone i naprawione usterki

- **Failsafe domyślnie fail-closed**: `failsafe-dns.ps1` utrzymuje lokalny DNS i reguły anti-leak, gdy AdGuard nie rozwiązuje; tryb awaryjny z publicznym DNS uruchamia się tylko z `-AllowEmergencyFailOpen` lub `FAILSAFE_ALLOW_FAILOPEN=1`, zapisuje alert po zmianie stanu i resetuje DNS IPv6 `::1`.
- **Współbieżność między procesami**: wspólna blokada `Global\FortressStateLock` w failsafe, watchdog, watchdog-guard i health; mutexy `Global\FortressWatchdog` i `Global\FortressFailsafe`; zmiany `AdGuardHome.yaml`, reguł i usług pod tą samą blokadą.
- **Alerty**: `fortress-health.ps1` i `snort-notify.ps1` sprawdzają kod HTTP 2xx, czytają stdout i stderr asynchronicznie, izolują obwód SOCKS dla każdego wysłania, czyszczą znaki kontrolne i zapisują stan rate limit pod mutexem z atomowym zastąpieniem.
- **AI DNS Guard i Decoy DNS**: w trybie `aggregate` domeny nie są wysyłane ani logowane jawnie; nazwa jest walidowana przed blokadą, kwarantanna jest zapisywana po regułach i atomowo; model zapasowy to `gemini-3.8-flash`; zapytania decoy używają losowej subdomeny omijającej cache i wspólnego resolvera.
- **Snort**: `setup-snort.ps1` wdraża `threshold.conf` i zapisuje SHA-256 `snort.exe`; `instalar-snort-opcional.ps1` nie kończy się sukcesem bez usługi `SnortIDS`; `snort-logrotate.ps1` używa mutexa usługi; `revert_snort.ps1` zachowuje późniejsze wpisy PATH; `verify_snort.ps1` testuje reguły HTTP na lokalnym listenerze bez ruchu clearnet; reguła wycieku DNS nie wyklucza już bramy; dodano regułę DoQ 1000113.
- **Uprawnienia**: `data`, `logs` i `config` są ograniczone do SYSTEM i Administratorów w `protect-fortress.ps1` i `repair-system.ps1`.

### Ograniczenia i zadania otwarte

- Uruchomione testy są jednostkowe i statyczne (Node, Python i analiza PowerShell); nie wykonano testów dynamicznych DNS, zapory, Tor, zadań harmonogramu ani Snort na żywo. Walidacja na rzeczywistym komputerze czeka na zgodę i okno serwisowe.
- Snort 2.9 nie analizuje HTTP/3 ani ECH; ekstrakcja apex używa listy popularnych sufiksów, a nie pełnej Public Suffix List; zmienne sieciowe Snort są statyczne i nie są przeliczane przy zmianie IP przez DHCP.
- Bezpośrednia rekurencja w profilu `privacy` nie zapewnia anonimowości równoważnej profilowi `tor`.

## Załącznik — Faza 3: korekta kryminalistyczna i walidacja (2026-12-19)

Poprawki z drugiego audytu na gałęzi `auditoria/integral-20261219` (baza `8419caa`, wersja 2.2.10 bez zmian). Nie wykonano push, release ani wdrożenia; testy DNS, zapory, usług, zadań i Snorta korzystają z symulacji z mockami i katalogami tymczasowymi.

### Naprawione defekty i dowody

- **P0 failsafe fail-closed**: stosuje i weryfikuje reguły oraz DNS według profilu (`tor`/`speed`/`censorship`: 7 reguł bazowych; `privacy`: 5 bazowych i 4 specyficzne przy wyłączonych regułach globalnych). Wykrywa reguły brakujące, wyłączone lub błędnie skonfigurowane (akcja, kierunek, protokół, port, adresy lub program) i tworzy je ponownie; sprawdza IPv4 i IPv6; zwraca sukces, częściowy wynik lub błąd (kod 0/2/1) z alertami `FAILSAFE_RESTORE_PARTIAL` i `FAILSAFE_RESTORE_FAILED`; wymaga rzeczywistego rozwiązania po starcie AdGuarda i wysyła alerty poza blokadą. Poprawia też parsowanie `.env` z CRLF.
- **P0 ACL repair-system**: stosuje `/inheritance:r /grant:r` dla każdego pliku i katalogu bez propagowania Users do `config`, `data` i `logs`; usuwa jawne ACE Users, Authenticated i Everyone; weryfikuje chronione dziedziczenie i dozwolone SID-y oraz kończy się kodem 1 przy błędzie. `config`, `data` i `logs` należą tylko do SYSTEM i Administratorów; katalog główny i `scripts` zachowują odczyt dla Users; nowe pliki dziedziczą ograniczoną ACL.
- **P1 AI DNS Guard**: zapisuje kwarantannę dopiero po potwierdzeniu `set_rules` przez AdGuarda; błędy zapisu są propagowane, `blockDomain` zwraca fałsz, reguły są wycofywane z ponowieniem, a zapis atomowy ma kopię i rollback w Windows. Waliduje etykiety RFC, adresy IP i CLI odblokowania; używa prawdziwej Public Suffix List z regułami dokładnymi, wildcard i wyjątkami oraz ukrywa domeny w logach poza trybem `full`.
- **P1 Snort i integralność**: znajduje instalator w układzie repozytorium i wdrożonym; zwraca błąd, gdy setup zawiedzie, brakuje NSSM lub usługa `SnortIDS` nie istnieje albo nie startuje; wymaga pliku sidecar SHA-256 w `verify_snort.ps1`; dodaje zadanie `Snort_NetRefresh` co 15 minut i przejmuje mutex Snorta oraz globalną blokadę podczas integracji.
- **P1 współbieżność i P2 dług techniczny**: mutex z jawną DACL (SYSTEM i Administratorzy pełna kontrola; LOCAL SERVICE Modify i Synchronize; bez Users); zmiany watchdoga, mostu, portu 53, usług i `AdGuardHome.yaml` pod blokadą; cooldown GoodbyeDPI 300 s; cytowanie curl zamienia jeden ukośnik na dwa; Decoy DNS domyślnie 90–240 s; pobrana prawdziwa PSL i dynamiczne zmienne sieciowe Snorta.

### Pokrycie blokady i ograniczenia szczątkowe

- **Chronione przez `Global\FortressStateLock`**: zmiany DNS i reguł failsafe, start AdGuarda i sprawdzenie rzeczywistego rozwiązania, start, stop i restart usług oraz zadań watchdoga, arbitraż portu 53, aktualizacja `bind_hosts`, zamykanie duplikatów, odtwarzanie zadania strażnika, zapisy watchdog-guard oraz zmiany `snort-health`, `snort-logrotate` i `setup-snort`. Stan alertów używa własnego mutexu `Global\FortressAlertState`, a Snort przejmuje `Global\FortressSnortService` przed globalną blokadą.
- **Poza blokadą celowo**: wysyłka alertów przez Tor, ntfy lub Telegram odbywa się po zwolnieniu blokady; sondy zdrowia i audytu są tylko do odczytu; heartbeat i rotacja logów jej nie potrzebują; unikalność watchdoga zapewnia `Global\FortressWatchdog`; AI DNS Guard i Decoy nie biorą globalnej blokady, bo używają API AdGuarda i plików atomowych; `snort-notify` używa własnego mutexu `Global\FortressSnortNotify`.
### Załącznik faza 4 — korekta forensyczna po audycie e8a597b

- **Wysokie naprawione**: `Snort_NetRefresh` jest usuwane w `revert_snort.ps1`; `setup-snort.ps1` bez fallbacku `$PSCommandPath`, ograniczona ACL na `C:\Snort`, blokady przed odczytem/porównaniem, porównanie `threshold.conf` i GUID NPF, obowiązkowy sidecar SHA-256.
- **Współbieżność i sekrety**: `.curlcfg` przyznaje `LOCAL SERVICE:M`; mutexy `Global\Fortress*` bez `BUILTIN\Users`; `fortress-analyzer.ps1` i `apply-dns-profile.ps1` używają globalnej blokady; failsafe kończy się kodem 2 przy błędzie blokady; `alert-state.json` pod mutexem i atomowo; `watchdog-guard.ps1` bez oczekiwania w blokadzie i z rzeczywistą sondą DNS; `snort-logrotate.ps1` zwalnia mutex w `finally`.
- **ACL i integralność**: `repair-system.ps1` ogranicza `AdGuardHome.yaml` i wrażliwe logi; `protect-fortress.ps1` weryfikuje dziedziczenie/SID i kończy się kodem 1 przy błędzie.
- **AI DNS Guard**: wyklucza nazwy Decoy `d[0-9a-f]{10}.` z heurystyk i Gemini; uszkodzona kwarantanna jest odzyskiwana z `.bak` lub zgłasza błąd bez nadpisywania.
- **Inne**: IPv6 `::1/128` i `fe80::/10` w `HOME_NET`; `event_filter` dla SID 1000020–1000028, 1000030, 1000080 i 1000081; Telegram rejestruje kanał lokalny.
### Załącznik faza 4b — skoncentrowana korekta forensyczna po audycie 1dba99e

- **A3 naprawione**: `C:\Snort` ma SYSTEM/Administratorzy Full w całym drzewie; `LOCAL SERVICE` otrzymuje tylko RX na `bin`, `etc` i `snort-notify.ps1`, R na `notify.env` i `alert.ids`, oraz Modify tylko na `log\notify` i `state`. Nigdy Modify na `bin\snort.exe` ani na `.ps1` uruchamianych przez SYSTEM. Każdy krytyczny podkatalog jest weryfikowany z chronionym dziedziczeniem.
- **A5 naprawione**: `fortress-analyzer.ps1` używa własnego mutexu `Global\FortressAnalyzer` (nigdy watchdog) i potem `Global\FortressStateLock`; `apply-dns-profile.ps1` kopiuje backup w `try...finally`.
- **B4 naprawione**: `watchdog-guard.ps1` trzyma `-Verify` poza blokadą, ale odzyskuje `Global\FortressStateLock` przed `-Restore` i restartami oraz zwalnia w `finally`; gdy zajęta, pomija przywracanie i loguje.
- **B13 naprawione**: `isDecoyDomain` wymaga, by domena nadrzędna należała do prawdziwej puli współdzielonej z `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); prefiks `d<10 hex>.` z obcą domeną nie jest już decoy.
- **B12 naprawione**: reguły SID 1000050, 1000051 i 1000081 wykluczają `127.0.0.1` i `::1`; bez fałszywych trafień loopback IPv6.
- **Częściowo wzmocnione**: `Assert-SnortScriptNotUserWritable` sprawdza katalog nadrzędny, `ChangePermissions`/`TakeOwnership` i odrzuca SID inne niż SYSTEM/Admins; `Write-FortressTextAtomic` używa transakcyjnego backupu `.bak-`; `setup-snort.ps1` przerywa, gdy brak `fortress-health.ps1` lub blokad; `revert_snort.ps1` respektuje `$env:FORTRESS_DIR`.
- **Testy**: nowe testy zachowania (A3, A1, A5, B4, B12, B13) są w `npm test`. Symulacje wymagające Administratora (`health_simulation.ps1`, `acl_simulation.ps1`, rzeczywista ACL Snorta) NIE są w `npm test`: uruchamiaj `npm run test:admin` w podniesionej powłoce. `npm test` musi przechodzić w zwykłej niepodniesionej powłoce; `npm run test:all` uruchamia oba.
- **Ograniczenia**: PSL pomija wewnętrzne reguły `*`, wyszukuje w O(N) i nie aktualizuje się automatycznie; Snort 2.9 nie analizuje HTTP/3 ani ECH; walidacja statyczna i symulowana, nie rzeczywista.
- **Ograniczenia szczątkowe**: Snort 2.9 nie analizuje HTTP/3 ani ECH; `Snort_NetRefresh` działa co 15 minut, więc zmiana DHCP może czekać do tego interwału; profil `privacy` nie daje anonimowości Tor; testy dynamiczne są symulacjami i nie zmieniono prawdziwego DNS, zapory, usług ani zadań; PSL to pobrana migawka wymagająca odświeżania; jeśli AdGuard jest niedostępny podczas rollbacku reguł AI DNS Guard, ryzyko szczątkowe trafia do logu. Te uwagi aktualizują wcześniejsze ograniczenia o ręcznej PSL i statycznych zmiennych sieciowych.

### Aneks Fazy 4c — poprawka C1 i C2 ujawnionych przez wdrożenie 4075f12

- **C1 poprawione**: `protect-fortress.ps1` buduje `$grantArgs` z każdym nadaniem `icacls` w nawiasach, więc tablica zawiera oddzielne SID-y zamiast jednego sklejonego argumentu; jeśli `icacls` zwróci kod różny od 0, zgłaszany jest błąd, a skrypt kończy się kodem 1.
- **C2 poprawione**: `setup-snort.ps1` porównuje rozwiązane ścieżki źródła i celu dla `revert_snort.ps1`; gdy są równe, zapisuje `Write-Verbose` i pomija kopiowanie zamiast kończyć się błędem.
- **Testy**: `npm test` zawiera testy zachowania C1 (oddzielne nadania i błąd przy `icacls` różnym od 0) oraz C2 (źródło równe celowi bez błędu); testy używają katalogów tymczasowych i nie zmieniają hosta.

### Aneks Fazy 4d — samokopiowanie watchdog.ps1 i propagacja kodu wyjścia protect-fortress

- **C1b poprawione**: `setup-snort.ps1` kopiuje `watchdog.ps1` za pomocą `Copy-SnortRevertIfNeeded` i nowego parametru `FileName`; gdy źródło i cel są równe, zapisuje `Write-Verbose` i pomija kopiowanie zamiast kończyć się błędem.
- **C3 poprawione**: `install_fortress.ps1` sprawdza `$LASTEXITCODE` po `protect-fortress.ps1`; przy błędzie wyświetla błąd z kodem i kończy się tym kodem bez wypisywania zielonego komunikatu.
- **Testy**: nowy fixture `tests/fixtures/fase4d_c1b.ps1` (źródło równe celowi bez błędu i kopia, gdy się różnią) oraz dwa nowe testy w `tests/guard.test.js`.

### Aneks Fazy 4e — harden-env-acl bez Modify dla właściciela i propagacja jego kodu wyjścia

- **C1 poprawione**: `harden-env-acl.ps1` nie nadaje już właścicielowi `Modify` na `.env`; usuwa wcześniejszy ACE właściciela przez `/remove:g`, jeśli istnieje, i pozostawia tylko SYSTEM oraz Administrators z pełną kontrolą. Sprawdza `$LASTEXITCODE` po każdym `icacls` i kończy się kodem 1 przy błędzie.
- **Propagacja poprawiona**: `install_fortress.ps1` sprawdza `$LASTEXITCODE` po `harden-env-acl.ps1`; przy błędzie wyświetla błąd z kodem i kończy się tym kodem bez wypisywania zielonego komunikatu.
- **Testy**: nowy fixture `tests/fixtures/fase4e_c1.ps1` (plik tymczasowy z ACE bieżącego użytkownika, uruchamia prawdziwy skrypt i sprawdza, że ACE znika) oraz dwa nowe testy w `tests/guard.test.js`.

### Aneks Fazy 4f — ostrzeżenia test_fortress nie są błędem i propagacja exit w install_fortress

- **test_fortress.ps1 poprawione**: rozdziela liczniki `$failCount` i `$warnings`; ostrzeżenia informacyjne nie są już liczone jako błąd. Skrypt kończy się kodem 0, gdy nie ma prawdziwych błędów, nawet przy ostrzeżeniach, a kodem 1 tylko gdy `$failCount -gt 0`. Nieudane lub błędne testy zwiększają `$failCount`.
- **install_fortress.ps1 poprawione**: sprawdza `$LASTEXITCODE` po `test_fortress.ps1` w kroku `[6/6]`; przy exit 1 pokazuje błąd na czerwono i kończy się kodem 1, przy innych kodach różnych od 0 propaguje kod, a przy exit 0 kontynuuje. Dodaje jawne `exit 0` na końcu, aby instalacja bez prawdziwych błędów zakończyła się powodzeniem.
- **Testy**: dwa nowe testy statyczne w `tests/guard.test.js` sprawdzają podział fail/warn i kod wyjścia oparty na `$failCount` oraz sprawdzanie `$LASTEXITCODE` i końcowe `exit 0` w `install_fortress.ps1`.

### Aneks Fazy 4g — Assert-SnortScriptNotUserWritable dopuszcza RX i odrzuca tylko write

- **C1 poprawione**: w `fortress-health.ps1` sprawdzenie pliku liścia w `Assert-SnortScriptNotUserWritable` rozróżnia teraz odczyt od zapisu; odrzuca SID-y nieuprzywilejowane tylko gdy mają bity zapisu (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership` oraz przez złożenie `Modify`/`FullControl`). Dopuszcza `Read`/`ReadAndExecute` i jest zgodne ze sprawdzeniem katalogu nadrzędnego.
- **Powód**: `C:\AdGuardHome\setup-snort.ps1` (katalog główny) ma `Users:RX` z założenia `protect-fortress.ps1`; poprzednie sprawdzenie je odrzucało i powodowało błąd `setup-snort.ps1` w 6a-redeploy #3.
- **Testy**: nowy fixture `tests/fixtures/fase4g_a1.ps1` (A: RX akceptowane, B: M odrzucane, C: bez Users akceptowane, z prawdziwym `icacls` na pliku tymczasowym) oraz dwa nowe testy w `tests/guard.test.js`. Fixture `fase4b_a1.ps1` zaktualizowano, ponieważ jego asercja `Users:Read` na liściu odzwierciedlała poprzednie zachowanie (błąd); nowe zachowanie weryfikuje RX akceptowane i M odrzucane, uzupełnione przez `fase4g_a1.ps1`.

### Aneks Fazy 4h — harden-env-acl według uprzywilejowanych SID i restart Snort_Notify_Watcher

- **C1 poprawione**: `harden-env-acl.ps1` zastępuje blok `/remove:g $owner` sprawdzeniem dozwolonych SID-ów (`S-1-5-18`, `S-1-5-32-544`) i usuwaniem ACE nieuprzywilejowanych przez `/remove:g` według SID. Powód: w podniesionej powłoce `$owner` to `BUILTIN\Administratorzy`, a `/remove:g` usuwało właśnie przyznane ACE i pozostawiało nietknięte ACE `jpsca`.
- **setup-snort.ps1 poprawione**: po wdrożeniu `snort-notify.ps1`, jeśli `Snort_Notify_Watcher` działa, zatrzymuje go i uruchamia ponownie. Powód: `MultipleInstances=IgnoreNew` uniemożliwiało redeployowi wczytanie zaktualizowanego skryptu.
- **Testy**: dwa nowe testy statyczne w `tests/guard.test.js` sprawdzają blok oparty na SID bez `/remove:g $owner` oraz restart `Snort_Notify_Watcher`. Przestarzała asercja testu Fazy 4e została zaktualizowana, aby odzwierciedlać nowe zachowanie.

### Aneks Fazy 4i — snort-notify bez icacls na state jako LOCAL SERVICE

- **C1 poprawione**: `snort-notify.ps1` przestaje stosować `icacls` w `Initialize-NotifyQueue` na `C:\Snort\state` i `notify-queue.json`; LOCAL SERVICE nie ma WRITE_DAC na tych istniejących ścieżkach SYSTEM/Administratorzy, a proces kończył się kodem 1 przy starcie. Funkcja tworzy tylko pusty `notify-queue.json`, jeśli go brak; ACL `state` utrzymuje `Set-FortressSnortAcl` w `setup-snort.ps1`.
- **Start z logiem**: pierwszy wiersz logu (`Watcher snort-notify iniciado...`) jest zapisywany przed `Initialize-NotifyQueue`, a wywołanie jest w `try/catch`, który loguje `Write-NotifyLog 'WARN'` przy błędzie, bez kończenia procesu.
- **A2 nietknięte**: `icacls` na tymczasowym `.curlcfg` pozostaje z `*S-1-5-19:M`.
- **Testy**: dwa nowe testy statyczne w `tests/guard.test.js` sprawdzają, że `Initialize-NotifyQueue` nie stosuje `icacls`, `.curlcfg` z LOCAL SERVICE:M oraz log przed inicjalizacją kolejki.

### Załącznik Faza 4j — audyt P0/P1/P2, wdrażalny watcher Snorta i dokumentacja

- **P0 naprawione (F-02, F-03, F-04)**: `snort-logrotate.ps1` ponownie stosuje ograniczony ACL do `alert.ids` po każdej rotacji (SYSTEM/Administratorzy Full; LOCAL SERVICE tylko odczyt); `fortress-health.ps1` uwzględnia `fortress-health.ps1` w planie i weryfikacji ACL z LOCAL SERVICE:RX; `Save-NotifyQueue` używa unikalnego pliku tymczasowego z GUID, ACL Modify (`*S-1-5-19:M`, bez FullControl), sprawdza `$LASTEXITCODE` i zastępuje atomowo, usuwając plik tymczasowy przy błędzie.
- **P1 naprawione (F-05, F-06, F-07, F-08, F-10, F-11)**: CI uruchamia `npm test` i usuwa przestarzałe wykluczenia Snorta; PSScriptAnalyzer ma 0 reguł blokujących (zmieniono `$Profile` w `failsafe_simulation.ps1` i uzasadniono wyciszenie `PSReviewUnusedParameter` dla parametrów używanych w funkcjach i mockach); `rotate-upstream.ps1` jest serializowany przez `Global\FortressStateLock` i kończy z kodem 2, jeśli blokada się nie powiedzie; `setup-snort.ps1` stosuje ACL przed uruchomieniem `Snort_Notify_Watcher`, obsługuje stany Ready i Running z weryfikacją po 5 s i 30 s, dodaje okresowy trigger co 5 minut, atomowy zapis `snort.conf`, `local.rules` i `threshold.conf` oraz sprawdza `$LASTEXITCODE` w `-RotateTopic` i `integrity-check -Create`; `snort-health.ps1` pilnuje stanu, `LastTaskResult` i `Snort_NetRefresh`; `watchdog.ps1` filtruje po nazwie procesu, ogranicza próby z alertem po limicie i pobiera ścieżki Snorta z konfiguracji; `test_fortress.ps1` dodaje test 29 Snorta jako opcjonalne OSTRZEŻENIE; `$LASTEXITCODE` jest sprawdzany w `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` i `install_fortress.ps1`.
- **P2 naprawione (F-12, F-13, F-14, F-15, F-17, F-18)**: 12 plików `AUDITORIA` dokumentuje istnienie `-SkipEnvAcl`; `snort-notify.ps1` dodaje typ `InnerException` bez sekretów, równoważy `suppressedBySid` przy kolejkowaniu i dokumentuje `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` nie liczy `ENOTFOUND`/`ENODATA` jako kolejnych błędów; `uninstall_fortress.ps1` usuwa cztery zadania Snorta; `dns-probe.js` i `ai_dns_guard.js` używają kryptograficznego RNG.
- **Odroczone do 4k**: F-10 (pełny wykładniczy backoff przy wznawianiu watchera, z bazą 180 s i limitem 3 prób), F-16 (IPv6 DoH w nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 i F-28 (merge, wersja, push i release).
- **Testy**: `tests/guard.test.js` rozszerza zestaw o testy statyczne i behawioralne dla F-02..F-18; `npm test` (109 testy), `lint:ps`, `PSScriptAnalyzer` bez reguł blokujących i walidatory konfiguracji, linków, wersji, i18n i Markdown przechodzą.

### Załącznik Faza 4k — pełna korekta przed wydaniem

- **Blokujące (F-29, F-30, F-31)**: `snort-health.ps1` ignoruje `2147946720` (`0x800710E0`) tylko gdy `Snort_Notify_Watcher` jest `Running`; `verify_snort.ps1` wdrażają `install_fortress.ps1` i `setup-snort.ps1`; `uninstall_fortress.ps1` wchodzi do `$scriptsToCopy` i znika z wyjątków CI, z uzasadnionym `install_fortress.ps1`.
- **Ważne (F-16, F-32, F-34, F-10, F-19)**: nftables blokuje DoH IPv6 na 443/TCP i UDP; PSSA usuwa wyjątek `PSAvoidUsingInvokeExpression`; `rotate-upstream.ps1` ostrzega, gdy nie może zapisać stanu; `watchdog.ps1` stosuje wykładniczy backoff 180/360/720 s z limitem 3 prób; testy zachowania w `tests/fixtures/fase4k_behavior.ps1`.
- **Dokumentacja (F-35, F-33, F-20)**: 109 rzeczywistych testów, README z 56 regułami i 29/29 oraz poprawki tłumaczeń w notach wydania.
- **Odłożone**: F-25, F-26, F-28 i pozostałości F-36 (oraz nieuruchomiona walidacja dynamiczna).

### Załącznik Faza 4l — poprawki bezpieczeństwa i integralności v2.3.1 (gałąź fix/v2.3.1-fase4l)

- **Bezpieczeństwo i integralność (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` bez efektów ubocznych przy imporcie; zamknięty `-RefreshNetwork` Snorta z walidacją `snort.exe -T`; priorytet `$PSScriptRoot` i tryb standalone; `snort-health.ps1` z datami ISO-8601 UTC i tablicami JSON 0/1/wielu elementów w PowerShell 5.1; rollback `revert_snort.ps1` bez niespójnego manifestu; reguła UDP 5350; weryfikowalne kopie ACL; sekrety bez jawnych kopii `.env` i z DPAPI roundtrip; bezpieczny parser `.env`; DPAPI fail-closed (kod wyjścia 4/5) i profile tor/speed/censorship/privacy; znormalizowane domeny i dokładny werdykt `MALICIOUS`; obowiązkowy SHA-256 dla Unbound; ścieżki i błędy w `instalar-todo.ps1`; obfs4 bez znaków sterujących; StateLock w `fortress-doctor.ps1 -Fix`; manifest AdGuard Home aktualizowany tylko dla `AdGuardHome.exe` po weryfikacji źródła, SHA-256, Authenticode, podpisującego, wersji i kopii, z backupem i rollbackiem; nftables z UID innym niż root, pojedynczą transakcją, `nft --check` i `trap EXIT`.
- **Współbieżność i IPv6 (A-13, A-14, A-15)**: wspólny mutex z jawnym DACL, własnością wątku, kontrolowanym ponownym wejściem i bezpiecznym podwójnym zwolnieniem; wykrywanie IPv6 ze stanami `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` i `Unknown`, wartościami `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` i błędem odczytu; `::1` tylko gdy AdGuard nasłuchuje i rozwiązuje lokalny DNS przez IPv6.
- **Testy i CI (B-01, D-01/D-02)**: fallback `FORTRESS_DIR` w `test_fortress.ps1`; zadanie CI `windows` z PowerShell 5.1, sprawdzaniem składni, kolizji parametrów, PSScriptAnalyzer i testami; fixtures `fase4l_*.ps1`; 124 testy.
- **Walidacja i zakres**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 plików `.ps1` z BOM UTF-8), składnia JavaScript i Bash, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` oraz `git diff --check` zaliczone. Zmiany niezacommitowane na gałęzi, host produkcyjny nietknięty, bez wdrożenia i publikacji. Odłożone do v2.3.2: pełne A-08, B-02, A-25, A-26, migracja Docker/Snort, czyszczenie backupów i starych plików, masowe czyszczenie `catch {}`, masowe tłumaczenie i ogólne refaktoryzacje.
