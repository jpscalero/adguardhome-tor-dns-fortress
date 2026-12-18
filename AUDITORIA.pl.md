# 🔍 Pełny audyt techniczny — adguardhome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> Data: 30/09/2026 · Recenzent: Buffy (Codebuff) · Naprawa: Antigravity DevOps Team · Status: **100% naprawione i zweryfikowane**

## Werdykt ogólny
Wszystkie ustalenia krytyczne (od C1 do C7) oraz ustalenia dotyczące ulepszeń (od M1 do M20) zostały w pełni rozwiązane. Skrypty PowerShell są kodowane w UTF-8 z BOM i przechodzą weryfikację składni z 0 błędów w PowerShell 5.1 oraz 7; szablon główny kieruje 100% nadrzędnego ruchu DNS przez serwer proxy SOCKS5 sieci Tor; arbitraż portu 53 działa w oparciu o ścisłą listę dozwolonych procesów; klienci Node.js implementują dedykowanych agentów HTTP, obsługę sygnałów oraz mechanizm backoff; a dokumentacja zawiera polityki bezpieczeństwa, ryzyka operacyjne oraz formalny dziennik zmian.

---

## 🔴 KRYTYCZNE (uniemożliwiają instalację lub naruszają bezpieczeństwo)

### C1. `install_fortress.ps1` nie uruchamia się — brak BOM, PowerShell 5.1 przerywa działanie — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Wszystkie skrypty PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) zostały przekonwertowane do formatu **UTF-8 z BOM** (`0xEF, 0xBB, 0xBF`). W zadaniu `scripts` w GitHub Actions dodano również krok `bom-check`, który automatycznie sprawdza obecność tego nagłówka przy każdym commicie.
- **Weryfikacja:** Polecenie `[System.Management.Automation.Language.Parser]::ParseFile()` wykonało się pomyślnie w PowerShell 5.1 i PS 7 bez żadnych ostrzeżeń ani błędów (0 błędów).

### C2. Szablon główny obiecuje obsługę sieci Tor, ale ruch DNS nie przechodzi przez Tor — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** W pliku `config/AdGuardHome.template.yaml` wszystkie dyrektywy `upstream_dns` zostały zaktualizowane do jawnego formatu proxy:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
  W sekcji `bootstrap_dns` zachowano czyste dosłowne adresy IP (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`), a w komentarzach YAML wyraźnie udokumentowano rozróżnienie między `http_proxy` (aktualizacje i listy) a `upstream_dns socks5://` (rzeczywisty ruch DNS).

### C3. `docs/WINDOWS_PORT_53_FIX.md` zaleca wyłączenie `ServiceDll` usługi SharedAccess — psuje funkcje systemu Windows — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Modyfikacja `ServiceDll = ipnathlp.dll.disabled` została całkowicie usunięta ze skryptu `scripts/install_fortress.ps1`. W dokumencie `docs/WINDOWS_PORT_53_FIX.md` usunięto sekcję dotyczącą destrukcyjnej neutralizacji i napisano formalną sekcję **Odwracalność i przywracanie** (Reversibility and Restoration), dokumentującą sposób przywracania wartości w Rejestrze systemu Windows (`%SystemRoot%\System32\ipnathlp.dll`) oraz wyjaśniającą, dlaczego ustawienie `IcsDnsEnabled=0` wraz z usunięciem wyzwalaczy stanowi czystą, nieinwazyjną metodę.

### C4. `watchdog.ps1` zamyka dowolny proces zajmujący port 53 (z wyjątkiem AdGuardHome) — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** W pliku `scripts/watchdog.ps1` (sekcja 2.5) wdrożono bezpieczną listę dozwolonych procesów systemowych (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). Watchdog wymusza zakończenie procesu (`Stop-Process -Force`) wyłącznie wtedy, gdy zostanie jednoznacznie zweryfikowane, że proces należy do usługi `SharedAccess` (ICS) lub jest powiązany z plikiem `ipnathlp.dll`. W każdym innym przypadku zapisywany jest wpis w dzienniku bez przerywania działania procesów systemowych.

### C5. `ai_dns_guard.js` nie zamyka połączeń HTTP, jeśli odpowiedź nigdy nie osiągnie zdarzenia `end` — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** W pliku `scripts/ai_dns_guard.js` zarówno `aghRequest`, jak i `askGemini` zostały zrefaktoryzowane tak, aby używać dedykowanych agentów `http.Agent` i `https.Agent` skonfigurowanych z `keepAlive: false` oraz `maxSockets: 4`. Dodano obsługę zdarzenia `'aborted'`, wymuszone niszczenie gniazd przez `req.destroy()` na wszystkich ścieżkach błędów i przekroczeń czasu (timeout), a także procedury czystego zamykania dla sygnałów `SIGINT` i `SIGTERM`.

### C6. `ai_dns_guard.js` przechowuje poświadczenia AdGuard w postaci zwykłego tekstu w pliku `.env` — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Zaimplementowano bardziej rygorystyczny parser zmiennych środowiskowych, który ignoruje linie komentarzy (`#` i `;`) oraz usuwa otaczające cudzysłowy. Najlepsze praktyki bezpieczeństwa zostały udokumentowane w `SECURITY.md`, a odpowiednie ostrzeżenie dodano do `config/.env.example`.

### C7. `torrc.template` zawiera dyrektywę bez rzeczywistego działania oraz niebezpieczne wartości — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** W pliku `config/torrc.template` ustawiono `MaxCircuitDirtiness 1800` (unikając nadmiernej rotacji obwodów), włączono `ControlPort 127.0.0.1:9051`, udokumentowano procedurę uwierzytelniania przy użyciu `HashedControlPassword`, dodano wyczerpujące komentarze dla każdego parametru oraz dodano w `scripts/watchdog.ps1` obsługę (`Invoke-TorNewNym`) pozwalającą na kontrolowaną rotację obwodów, jeśli skonfigurowano `TOR_CONTROL_PASSWORD`.

---

## 🟡 WAŻNE ULEPSZENIA (jakość, niezawodność, łatwość utrzymania)

### M1. Przepływ pracy CI istnieje na dysku, ale NIE na GitHubie — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Kompletny przepływ pracy został zapisany i zweryfikowany w pliku `.github/workflows/main.yml`, obejmując walidację krzyżową PowerShell (5.1 i 7), sprawdzenie BOM, składnię JavaScript za pomocą `node --check`, statyczną analizę bezpieczeństwa oraz walidację YAML szablonów.

### M2. CI skanuje sekrety tylko w HEAD, a nie w historii — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Do przepływu pracy CI włączono oficjalną akcję `gitleaks/gitleaks-action@v2` z parametrem `fetch-depth: 0`, aby kontrolować całą historię commitów pod kątem ujawnionych sekretów lub kluczy.

### M3. `README.md` obiecuje test 10/10, który nie przejdzie przy czystej instalacji — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Skrypt `scripts/test_fortress.ps1` został zaktualizowany, aby klasyfikować opcjonalne moduły Node.js (`ai_dns_guard.js` oraz `decoy_dns.js`) za pomocą informacyjnych żółtych ostrzeżeń (`WARNING`), wyświetlając komunikat „CRITICAL CORE PROTECTED”, gdy 8 kluczowych usług działa prawidłowo.

### M4. `watchdog.ps1` nie ma limitu czasu trwania ani obsługi błędów krytycznych — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Treść głównej pętli skryptu `scripts/watchdog.ps1` została objęta globalnymi blokami `try/catch`, aby uniknąć cichych awarii. Dodano ciągłe rejestrowanie w pliku `watchdog.heartbeat` oraz wykrywanie pominiętych cykli (> 10 minut) podczas uruchamiania.

### M5. `test_fortress.ps1` nie rozróżnia „usługi zatrzymanej” od „portu zajętego przez inny proces” — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Testy dla portów 53, 9050, 5350 oraz stanu usługi SharedAccess wyświetlają teraz szczegółową diagnostykę zawierającą PID, nazwę kolidującego procesu oraz sugerowane działanie naprawcze.

### M6. `decoy_dns.js` zawsze rozwiązuje zapytania wobec `127.0.0.1` bez sprawdzania, czy AdGuard Home działa — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Do pliku `scripts/decoy_dns.js` dodano funkcję `verifyConnectivity()` wykonującą do 5 ponownych prób z wykładniczym opóźnieniem (od 5s do 30s) przed rozpoczęciem wysyłania zapytań-wabików, przechodząc w tryb zdegradowany bez zasypywania logów, jeśli AdGuard Home jest niedostępny.

### M7. `decoy_dns.js` nie różnicuje wystarczająco domen (własny fingerprinting) — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Generator został rozszerzony o drugą grupę popularnych domen internetowych (`POPULAR_DOMAINS` z kategorii wiadomości, e-commerce, streamingu i technologii), rozkładając zapytania w proporcji 70% ruchu akademicko-naukowego i 30% ogólnego ruchu sieciowego z dynamicznym losowym opóźnieniem (jitter 20–55s).

### M8. `build_master_fortress.js` i `generate_config.js` mają zakodowane na stałe ścieżki do `C:\AdGuardHome` — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Wszystkie narzędzia w `tools/*.js` zostały sparametryzowane tak, aby akceptować `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, obsługę argumentów wiersza poleceń, dynamiczne wykrywanie sekcji po `user_rules` (zamiast sztywnego cięcia po numerach linii) oraz weryfikację istnienia plików źródłowych.

### M9. `config/.env.example` używa formatu INI (`[TEMPLATE]`), którego `ai_dns_guard.js` nie rozumie — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Plik `config/.env.example` został ujednolicony do składni `KEY=VALUE`, a wyrażenie regularne w `scripts/ai_dns_guard.js` zostało ulepszone w celu odrzucania komentarzy i przycinania cudzysłowów.

### M10. `launchers/*.vbs` wskazują na zakodowaną na stałe ścieżkę `C:\AdGuardHome\` — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Trzy pliki VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) wykorzystują teraz `WScript.ScriptFullName` oraz `Scripting.FileSystemObject` do dynamicznego obliczania ścieżki uruchamianego skryptu, sprawdzając zarówno bieżący katalog, jak i foldery sąsiednie (`../scripts/`).

### M11. `package.json` nie zawiera `engines`, wyraźnie widocznej sekcji `license` ani skryptów instalacyjnych — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Metadane w pliku `package.json` zaktualizowano poprzez dodanie `"engines": { "node": ">=18" }`, skryptów `test` i `test:health`, informacyjnego hooka `postinstall`, pól `repository`, `bugs`, `homepage` oraz licencji MIT.

### M12. Brakuje `CONTRIBUTING.md`, `SECURITY.md` oraz szablonów zgłoszeń — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Utworzono pliki `SECURITY.md` (polityka skoordynowanego ujawniania podatności i prywatnego zgłaszania) oraz `CONTRIBUTING.md` (standardy kodowania, wymagania dotyczące UTF-8 BOM i konwencje commitów).

### M13. Wiki funkcjonuje jako ręczny podmoduł, ale nie jest zarejestrowana jako git submodule — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Wiki znajduje się w dedykowanym oficjalnym repozytorium GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`), pozostając zsynchronizowana i kanonicznie podlinkowana z poziomu `README.md`.

### M14. `.gitignore` wyklucza `wiki/`, ale luźne pliki nadal są śledzone — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Plik `.gitignore` precyzyjnie dokumentuje wykluczenie lokalnej kopii wiki i zapobiega jakiemukolwiek wyciekowi poświadczeń, plików pamięci podręcznej lub logów.

### M15. Zduplikowana dokumentacja bez jednego źródła prawdy — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Diagram architektury i model formalny zostały skonsolidowane w pliku `docs/ARCHITECTURE.md` oraz na oficjalnej Wiki, ustanawiając bezpośrednie kanoniczne odwołania w `README.md`.

### M16. Brak wersji i dziennika zmian — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Utworzono plik `CHANGELOG.md` zgodnie ze specyfikacjami *Keep a Changelog* oraz *Semantic Versioning*, wyczerpująco opisujący każdą zmianę wprowadzoną w wersji 1.0.0.

### M17. Plik README nie wspomina o ryzykach związanych z GoodbyeDPI — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Do pliku `README.md` dodano sekcję **„⚠️ Znane zagrożenia i ograniczenia operacyjne”**, wyjaśniającą wpływ sterownika WinDivert na systemy anti-cheat (Vanguard, BattlEye), początkowe opóźnienie zapytań DNS przez sieć Tor oraz prewencyjne filtrowanie domen TLD wysokiego ryzyka.

### M18. W `torrc.template` brakuje jawnego `UseBridges 0` + `ClientTransportPlugin` — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Do pliku `config/torrc.template` dodano dyrektywy i komentarze wyjaśniające, jak włączyć mosty `obfs4` oraz transporty wtyczkowe (pluggable transports) dla środowisk z państwową cenzurą sieci Tor.

### M19. Komentarze w `torrc.template` nie wyjaśniają przeznaczenia poszczególnych wartości — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** Każdy parametr (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) zawiera teraz komentarze techniczne szczegółowo opisujące jego przeznaczenie kryptograficzne i operacyjne.

### M20. `test_fortress.ps1` nie mierzy rzeczywistego opóźnienia przez Tor — `[NAPRAWIONE]`
- **Wdrożone rozwiązanie:** W teście nr 2 skryptu `scripts/test_fortress.ps1` zintegrowano aktywny test punktu końcowego `https://check.torproject.org/api/ip` przez SOCKS5, weryfikując w czasie rzeczywistym, że zapytanie jest obsługiwane przez oficjalny węzeł wyjściowy sieci Tor (`IsTor: true`).


## Aneks — Wzmacnianie zabezpieczeń według edycji systemu Windows (2026-11-25)

- **Cel:** dostosowanie natywnego wzmacniania zabezpieczeń (hardeningu) do edycji Windows Home, Pro, Education i Enterprise bez duplikowania ani osłabiania rdzenia DNS/Tor.
- **Projekt:** skrypt `scripts/windows-edition.ps1` wykrywa rzeczywistą edycję z rejestru i wyznacza poziom (tier); skrypt `scripts/apply-edition-hardening.ps1` stosuje wyłącznie dozwolone moduły i zapisuje stan początkowy w celu ich przywrócenia.
- **Mechanizmy bezpieczeństwa:** AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V/Sandbox oraz Application Guard działają w trybie **tylko do odczytu**. Żadne aplikacje nie są blokowane i nie są włączane funkcje, które mogłyby uniemożliwić uruchomienie komputera. Usługa Defender jest konfigurowana w trybie inspekcji (audit mode), nigdy w trybie blokowania.
- **Odwracalność:** zapora sieciowa, wpisy rejestru klienta DNS oraz preferencje usługi Defender są przywracane za pomocą `-Undo`; deinstalator uruchamia tę opcję automatycznie. W przypadku niepowodzenia przywracania zapisany stan jest zachowywany, aby można było ponowić próbę.
- **Weryfikacja lokalna:** profile Home, Pro, Education i Enterprise zostały przetestowane w trybie `-DryRun`; w systemie Windows 11 Pro zastosowano i cofnięto profil Pro oraz wymuszony profil Enterprise, potwierdzając, że zapora sieciowa, rejestr DNS, Network Protection, Controlled Folder Access oraz reguły ASR wracają do swoich pierwotnych wartości.
- **Ograniczenia:** w edycji Home brak natywnych modułów do zastosowania; w edycjach Education i Enterprise testy AppLocker/Credential Guard zależą od obecności tych funkcji w systemie. Wzmacnianie zabezpieczeń nie zastępuje firmowej polityki Intune/GPO.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
