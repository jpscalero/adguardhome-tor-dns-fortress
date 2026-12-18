# Dziennik zmian

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Wszystkie istotne zmiany w tym projekcie będą dokumentowane w tym pliku.

Format opiera się na [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
a projekt stosuje się do [Semantycznego Wersjonowania](https://semver.org/spec/v2.0.0.html).

## [2.2.3] - 2026-12-14

### Dodano

- **Natywna integracja Snort 2.9.x Win64 IDS w systemie Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Pasywne przechwytywanie IDS na fizycznym adapterze LAN przez Npcap (`LoopbackSupport=1`, `checksum_mode: none`), współistniejące z `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) i `tor` (`127.0.0.1:9050`).
  - 27 lokalnych reguł (`SID 1000001`–`1000081`) obejmujących monitorowane domeny, pakiety ICMP ping w sieci LAN, skanowania Nmap (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`), RDP (`:3389`), wychodzące wycieki DNS/DoT poza AdGuard/Tor, lokalne protokoły wykrywania (mDNS/LLMNR/NBT-NS) oraz ataki WPAD.
  - Trwała usługa systemu Windows `SnortIDS` zarządzana przez NSSM, samonaprawiające monitorowanie w `scripts/watchdog.ps1`, automatyczna rotacja logów (`snort-logrotate.ps1`), weryfikacja jednym kliknięciem (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) oraz czyste wycofywanie zmian (`revert_snort.ps1`).
  - Monitor powiadomień push `ntfy` o wysokiej entropii chroniony za pomocą DPAPI (`LocalMachine`) i kierowany przez Tor SOCKS5 (`snort-notify.ps1`) z ograniczaniem liczby powiadomień na SID, grupowaniem serii zdarzeń oraz oczyszczaniem punktów końcowych IPv4/IPv6.

## [2.2.2] - 2026-12-02

### Dodano

- **Instalator AdGuard Home `v1.0.0` weryfikowany przez SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: automatycznie instaluje lub aktualizuje `AdGuardHome.exe` do wersji `v1.0.0` po zweryfikowaniu oficjalnej sumy kontrolnej SHA-256 wydania, zachowując `AdGuardHome.yaml`, `.env` oraz `data/` w nienaruszonym stanie wraz z walidacją `--check-config` i mechanizmem wycofywania zmian.

### Zmieniono

- **Stos Docker zaktualizowany do AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: podbija przypiętą wersję `adguard/adguardhome:v0.107.80` do `adguard/adguardhome:v1.0.0` oraz `fortress-tor:2.2.2`.

### Naprawiono

- **Fałszywe ostrzeżenie `WARNING` w sprawdzeniu 14 zaplanowanego zadania Failsafe (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: dodaje `-AtStartup` oraz 3650-dniowy parametr `-RepetitionDuration` do `AdGuardHome_Fortress_Failsafe`, uruchamia jego pierwsze wykonanie podczas instalacji i jawnie obsługuje kod `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) w sprawdzeniu 14, raportując szesnastkowe kody wyjścia przy rzeczywistych awariach.

## [2.2.1] - 2026-12-01

### Naprawiono

- **Zgodność zapory sieciowej dla profilu `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: zapobiega blokowaniu `unbound.exe` w trybie rekurencyjnym przez globalne reguły wychodzące na porcie 53, przełączając reguły zależne od profilu (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` oraz linuksowe `--unbound-uid`).
- **Zasady przeglądarki Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: wymusza `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` oraz `WebRtcIPHandlingPolicy` w ścieżce `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`.
- **Utwardzanie szablonów AdGuard Home i Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: wyłącza `hostsfile_enabled` oraz `handle_ddr`, skraca `statistics.interval` do `24h`, a w Unbound dodaje ochronę przed DNS rebinding (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` i `harden-short-bufsize: yes`.
- **Wyrównanie ustawień domyślnych Tora (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min zsynchronizowane z `IsolateSOCKSAuth`), usunięcie ignorowanego nadpisania `CircuitBuildTimeout 10`.
- **Pamięć podręczna wyłącznie z HMAC i kwarantanna TTL w AI Sentinel (`scripts/ai_dns_guard.js`)**: przechowuje solone skróty HMAC z 24-godzinnym wygasaniem w `data/checked_domains.json` (automatycznie migrując starsze tablice w postaci zwykłego tekstu) oraz wymusza ograniczone wygasające blokady (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Audytor zewnętrznych list filtrów (`scripts/audit-filter-lists.ps1`)**: sprawdza zapisane w pamięci podręcznej listy podmiotów trzecich w `data/filters` pod kątem nieoczekiwanych wstrzyknięć `$dnsrewrite` lub nadpisań listy dozwolonych `@@`.
- **Losowe opóźnienia CSPRNG dla ruchu pozorowanego (`scripts/decoy_dns.js`)**: zastępuje `Math.random()` funkcją `crypto.randomInt` z rozkładem trójkątnym czasu.
- **Programy uruchamiające odporne na przejęcie PATH (`launchers/*.cmd`, `launchers/*.vbs`)**: rezygnuje ze zwykłego wyszukiwania `node` / `node.exe` w PATH na rzecz zaufanych bezwzględnych ścieżek instalacji (fail-closed).
- **Utwardzony stos Docker (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: dodaje `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, przypiętą wersję `adguard/adguardhome:v0.107.80` oraz `fortress-tor:2.2.1`.
- **Rzetelność dokumentacji, EOL i synchronizacja GitHub Wiki (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: deterministyczne końce linii LF/CRLF w `.gitattributes`, wyłącznie hiszpańskojęzyczny `SECURITY.md`, jawna dokumentacja ekspozycji wobec ISP w trybie `privacy` (`53/UDP`) oraz serwerów nadrzędnych `Quad9 + Cloudflare` (`DOH_UPSTREAMS`), a także synchronizacja Wiki usuwająca niebezpieczne modyfikacje `ServiceDll`.

### Zmieniono

- **Nowa ujednolicona mapa drogowa do wersji `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: usuwa przestarzałe pliki `docs/ROADMAP*.md` i `docs/ROADMAP-3.0.0*.md` oraz planuje każdy poziom bezpieczeństwa z weryfikowalnymi kryteriami ukończenia (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Dodano

- **Utwardzona prywatność mostka DoH/Tor (`scripts/doh-tor-bridge.js`)**: usunięto
  unikalny odcisk palca `User-Agent`, dodano dopełnienie EDNS0 zgodnie z RFC 8467
  w blokach 128-bajtowych (`--padding-block`) w celu zamaskowania długości zapytań
  wewnątrz TLS/HTTP2 oraz dodano okresową rotację poświadczeń SOCKS5 zgodnie
  z RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, domyślnie 10 min).
- **Obowiązkowe uwierzytelnianie na porcie `ControlPort 9051` Tora (`config/torrc.template`,
  `scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
  `scripts/watchdog.ps1`)**: domyślnie włączone `CookieAuthentication 1`,
  współdzielona funkcja pomocnicza `Get-FortressTorAuthCommand` (hasło lub plik cookie
  w formacie szesnastkowym) oraz idempotentna migracja przez `-EnsureControl`.
- **Blokowanie obejść dla DoQ i publicznych adresów IP DoH (`scripts/install_fortress.ps1`,
  `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
  `scripts/linux/nftables-fortress.sh`)**: blokuje wychodzący ruch DNS-over-QUIC
  (`853/UDP`) oraz bezpośredni ruch TCP/UDP `443` do znanych publicznych adresów IP
  resolverów DoH zarówno w zaporze Windows Firewall, jak i w `nftables`.
- **Szyfrowanie DPAPI dla tajnych danych w `config/.env` (`scripts/protect-env-secrets.ps1`,
  `scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`)**: chroni w spoczynku
  `ADGUARD_PASSWORD`, `GEMINI_API_KEY`, tokeny alertów oraz `TOR_CONTROL_PASSWORD`
  za pomocą `DPAPI:<base64>` (`LocalMachine`), w sposób przezroczysty odszyfrowywany
  przez PowerShell i Node.js.
- **Wywołania Gemini kierowane przez Tor w AI Sentinel (`scripts/ai_dns_guard.js`)**:
  domyślnie włączone `AI_USE_TOR=1` tuneluje `generativelanguage.googleapis.com:443`
  przez Tor SOCKS5 (`127.0.0.1:9050`) w trybie fail-closed (zero przełączania na zwykły internet).
- **Weryfikacja podpisów Authenticode (`scripts/integrity-check.ps1`)**: manifest
  integralności SHA-256 obejmuje teraz `AdGuardHome.exe`, `node.exe`,
  `unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` i `tor.exe` wraz ze statusem
  Authenticode oraz odciskami palca podpisujących.
- **Bezpieczeństwo łańcucha dostaw na GitHubie (`.github/workflows/*.yml`,
  `tools/check-mermaid.js`)**: przypięto każdą akcję GitHub Action do niezmiennych
  skrótów SHA zatwierdzeń, dodano atestacje pochodzenia kompilacji SLSA do wydań
  (`actions/attest-build-provenance`), włączono skanowanie kodu JavaScript przez **CodeQL**
  oraz dodano automatyczną walidację składni Mermaid w CI.
- **Zestaw 28 testów (`scripts/test_fortress.ps1`)**: dodaje test 28 weryfikujący
  uwierzytelnianie `ControlPort` oraz reguły zapobiegające obejściom `DOQ_853` / `DOH_IPs`.

## [2.1.0] - 2026-12-01

### Dodano

- **Wspomagane mostki Tor (`scripts/tor-bridges.ps1`)**: wykrywa blokowanie Tora
  poprzez odczyt `status/bootstrap-phase` przez `ControlPort 9051` (idempotentna
  migracja z `-EnsureControl`) lub trwałe błędy zakończenia (`firstFailureAt`),
  a następnie stosuje `snowflake` lub `obfs4` po uruchomieniu `tor.exe --verify-config`,
  zapisując kopię zapasową `.bak-bridges-*` i obsługując `-Undo`. Dodaje `-TorrcPath`
  do testowania na kopiach tymczasowych oraz ścisłą walidację linii `obfs4` (`cert=`).
- **Zweryfikowana rotacja serwerów nadrzędnych (`scripts/rotate-upstream.ps1`)**: testuje
  rozwiązywanie nazw i DNSSEC (bit `AD`) przed przełączeniem między kandydatami
  na pętli zwrotnej (`5336`, `5350`, `5335` lub `UPSTREAM_CANDIDATES` w `.env`;
  ograniczone do `5335` w trybie `privacy`). Funkcja opcjonalna (`UPSTREAM_ROTATION=1`),
  codzienne zaplanowane zadanie `AdGuardHome_Fortress_UpstreamRotate` (04:00, SYSTEM),
  niezmienniki YAML przed zapisem, `--check-config` oraz automatyczne wycofywanie,
  jeśli test portu 53 po przełączeniu zakończy się niepowodzeniem.
- **Opcjonalne alerty zewnętrzne (`scripts/fortress-alerts.ps1`,
  `scripts/fortress-health.ps1`)**: powiadomienia przez `ntfy` (tylko `https://`
  lub `http://127.0.0.1`/`localhost`) oraz Telegram (wymuszony TLS 1.2+ w PowerShell 5.1),
  gdy potok ulegnie awarii lub failsafe przejdzie w tryb awaryjny. Wysyła wyłącznie
  hosta, poziom, kod, stały komunikat i znacznik czasu UTC (nigdy zapytań DNS),
  z ograniczaniem częstotliwości przez `ALERT_MIN_INTERVAL`.
- **Reguły przeciw wyciekom dla systemu Linux (`scripts/linux/nftables-fortress.sh`)**:
  izolowana tabela `inet fortress` wykorzystująca numeryczne UID Tora (`id -u` lub
  `--tor-uid N`), z flagami `--dry-run`, `--check` (`nft --check -f`), `--apply`,
  `--remove`, `--status` oraz wskazówkami dotyczącymi trwałości bez automatycznego
  edytowania `/etc/nftables.conf`.
- **Zestaw rozszerzony do 27 testów (`scripts/test_fortress.ps1`)**: dodaje testy
  24–27 (`privacy` bez podmiotów trzecich, opcjonalne alerty bez danych zapytań,
  wyjście Tor bezpośrednie lub przez mostek oraz rotację serwerów nadrzędnych bez dryfu).
- **Zapobiegawcze kontrole CI (`tools/check-ps-param-collisions.ps1` i
  `.github/workflows/main.yml`)**: wykrywanie przez AST kolizji zmiennych i parametrów
  przełączników, `bash -n`/`shellcheck` dla skryptów powłoki Linux, spójność wersji
  (`package.json` / `CHANGELOG.md` / `README*.md`) oraz pokrycie skryptów wdrożeniowych
  w `$scriptsToCopy`.

### Naprawiono

- **`scripts/tor-bridges.ps1`**: naprawiono kolizję lokalnego `$check` z `[switch]$Check`
  (`$configCheck`), brakującą walidację ścieżki w `-Undo`/`-Apply`, sprawdzanie
  rzeczywistego stanu usługi w `-Restart` oraz nieprzerywające ostrzeżenie w `-Apply ... -DryRun`,
  gdy brakuje pliku binarnego transportu.
- **`scripts/rotate-upstream.ps1`**: przepisano `Set-DnsListKey` w jednym przebiegu
  (naprawia duplikację `dns:`/`upstream_dns:`), wprowadzono zwięzły diff `-DryRun`
  (maks. 40 linii), zmieniono nazwę `$profile` -> `$dnsProfile` i utrwalono diagnostyczny
  stan wycofania (`verified=false`).
- **`scripts/watchdog.ps1`, `scripts/install_fortress.ps1`,
  `scripts/uninstall_fortress.ps1`**: okres wyciszenia (cooldown) dla rejestrowania
  zdarzeń `TOR_PORT_DOWN`, idempotentna migracja 7 opcjonalnych kluczy w `config/.env`
  z zachowaniem list ACL i istniejących wartości oraz usunięcie zadania
  `AdGuardHome_Fortress_UpstreamRotate` i plików stanu z wersji 2.1.0 podczas deinstalacji.

### Migracja i weryfikacja

- **Aktualizacja z wersji 2.0.x**: uruchom ponownie `scripts/install_fortress.ps1`
  jako Administrator (lub skopiuj nowe skrypty, zarejestruj zadanie
  `AdGuardHome_Fortress_UpstreamRotate` i wygeneruj ponownie manifest poleceniem
  `integrity-check.ps1 -Create`); brakujące klucze opcjonalne zostaną dopisane do
  `config/.env` bez zmiany istniejących poświadczeń.
- **Przeprowadzone testy**: zestaw 27 testów, rotacja na kopii tymczasowej (YAML
  ze znacznikami i bez znaczników oraz odrzucanie nieprawidłowego kandydata
  `127.0.0.1:59999`), lokalny nasłuchiwacz HTTP dla `ntfy` + lokalna makieta Telegrama
  (weryfikacja `ALERTS_ENABLED=0`, odrzucania zwykłego zewnętrznego HTTP oraz
  `ALERT_MIN_INTERVAL`), `tor-bridges.ps1` (`-VerifyConfig`, `-EnsureControl`,
  `-Apply`, `-Undo -DryRun`), `bash -n`, `node --test tests/`,
  `validate_fortress_config.py` oraz `markdownlint-cli2`.
- **Znane ograniczenia**: dostarczanie na żywo do zewnętrznych serwerów Telegrama
  nie było testowane (zweryfikowano na lokalnej makiecie HTTP); profil `privacy` na
  żywo nie był testowany, ponieważ Unbound nie jest zainstalowany na hoście lokalnym.

## [2.0.6] - 2026-11-30

### Dodano

- **Dwujęzyczna dokumentacja**: angielskie odbicie całej dokumentacji
  (`README.en.md`, `SECURITY.en.md`, `CONTRIBUTING.en.md`, `AUDITORIA.en.md`,
  `PROMPT-ANTIGRAVITY.en.md`, `CHANGELOG.en.md`, `docker/README.en.md` oraz pliki
  `docs/*.en.md`), z selektorem języka na górze każdego dokumentu.
  Język hiszpański pozostaje językiem podstawowym; żaden plik nie został usunięty ani przemianowany.

### Usunięto

- **Prywatny kanał e-mail**: wycofano `scripts/alert-email.ps1`, konfigurację SMTP
  oraz generowanie plików `.eml`. Poczta e-mail to sprawa odrębna od serwera DNS;
  analizator zapisuje swoje alerty w `data/analyzer-events.jsonl` oraz w `analyzer.log`.

### Zmieniono

- **Analizator (`scripts/fortress-analyzer.ps1`)**: usunięto parametr `-NoEmail`
  oraz wszelkie zależności od kanału e-mail. Naprawy, stan i zdarzenia nie ulegają zmianie.
- **Wersja pakietu**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Dodano

- **Analizator czasu rzeczywistego (`scripts/fortress-analyzer.ps1`)**: cykl co minutę
  ze stanem JSON, zdarzeniami JSONL i rotowanym logiem. Sprawdza usługi, DNS UDP/TCP,
  Tor SOCKS/DNSPort, adaptery, reguły przeciw wyciekom, puls (heartbeat), CPU, RAM, dysk,
  IPv6 oraz bezpośrednie połączenia AdGuarda. Naprawia usługi, DNS, zaporę sieciową
  oraz serwer nadrzędny; restartuje AdGuarda po dwóch awariach z okresem wyciszenia.
- **Prywatna poczta e-mail (`scripts/alert-email.ps1`)**: SMTP z TLS i hasłem chronionym
  przez DPAPI, lokalna wiadomość `.eml` z prywatną listą ACL oraz konfiguracja poza
  Git w `config/alert-email.json`. Bez SMTP/odbiorcy nie jest wymyślane żadne konto:
  kanał jest gotowy, a dostępnym sposobem dostarczenia jest lokalny plik `.eml`.
- **Dokumentacja (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: działanie, stan,
  naprawy, konfiguracja SMTP, ograniczenia i model prywatności.

### Zmieniono

- **Opcjonalny mostek 5336**: watchdog, `fortress-health.ps1` oraz test 23 wymagają go
  tylko wtedy, gdy `AdGuardHome.yaml` deklaruje go jako serwer nadrzędny. W bieżącym
  profilu (`127.0.0.1:5350`) uszkodzony starszy mostek nie generuje już błędu ani nie
  blokuje walidacji AdGuarda.
- **Zadanie `AdGuardHome_Fortress_Analyzer`**: rejestrowane co minutę w trybie S4U,
  ukryte, z pojedynczą instancją i pięciominutowym limitem czasu. Jest usuwane przez deinstalator.
- **Wersja pakietu**: `2.0.5`.

### Naprawiono

- **DNS IPv4/IPv6 na wszystkich interfejsach**: failsafe, instalator oraz `repair-system.ps1`
  ustawiają `127.0.0.1` na każdym adapterze niebędącym pętlą zwrotną z adresem IP, w tym
  Wi-Fi, wirtualnych i rozłączonych. Dodają `::1` tylko wtedy, gdy stos IPv6 jest włączony;
  przy `DisabledComponents=255` IPv6 nie jest dotykane i nie dochodzi do wycieku przez ten
  protokół. Pozostawione na ukrytych interfejsach serwery DNS IPv6 `fec0:...` są usuwane.
- **Rozszerzony test 17**: wymaga IPv4 `127.0.0.1`, IPv6 `::1`, AdGuarda nasłuchującego
  na `::1:53` oraz rzeczywistego zapytania IPv6. Zestaw nadal liczy 23 testy.

### Dokumentacja

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: zakres, polecenia weryfikacyjne,
  ograniczenia oraz wycofanie zmian DNS dla poszczególnych interfejsów.
- Zaktualizowano README i sekcję rozwiązywania problemów dla Wi-Fi oraz IPv6.

## [2.0.4] - 2026-11-28

Pełna weryfikacja twierdzy w systemie Windows 11 oraz naprawa usterek, które
uniemożliwiały osiągnięcie wyniku 23/23.

### Dodano

- **Udokumentowana weryfikacja (`docs/VERIFICACION-2026-11-28.md`)**: poziom bazowy 20/23,
  przyczyny źródłowe, zmiany, końcowe dowody 23/23 oraz znane ograniczenia.
- **Niezawodna sonda DNS w zestawie testów**: testy 4, 5, 6 i 18 wykorzystują
  `Test-FortressDnsQuery` z jawnym limitem czasu, portem i RCODE zamiast
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Skonsolidowana naprawa (`repair-system.ps1`)**: ACL, reguły przychodzące 3000/9050,
  zadania S4U, utwardzanie, aktywne oczekiwanie na DNS i manifest.
- **Diagnostyka DHCP (`test-dhcp-mode.ps1`)**: sprawdza DHCP przy tymczasowo
  wyłączonych regułach i zawsze przywraca `127.0.0.1`.
- **Zaostrzone testy**: testy 1/3 odrzucają powiązania poza pętlą zwrotną; test 2 wymaga
  potwierdzenia `IsTor`; test 14 wymaga aktywnego mechanizmu failsafe; test 16 ostrzega,
  gdy brakuje skrótu; test 19 ostrzega, gdy watchdog/guard są wyłączone; test 21 ostrzega,
  gdy brakuje `integrity-check.ps1`. Zestaw zwraca kod wyjścia 1 przy dowolnym FAILED/WARN;
  `repair-system.ps1` zwraca kod wyjścia 1, jeśli DNS nie jest gotowy.

### Zmieniono

- **Watchdog i guard** są rejestrowane z bieżącym użytkownikiem w trybie S4U/Highest,
  a nie jako SYSTEM, ponieważ `permcheck` AdGuarda usuwa konto SYSTEM z listy ACL.
- **`repair-system.ps1`** zmienia systemowy DNS wyłącznie z flagą `-SetSystemDns`;
  wcześniej przypinał `127.0.0.1` przy każdym uruchomieniu.
- **Instalator** kopiuje `fortress-health.ps1`, `fortress-doctor.ps1`, `dns-probe.js`
  oraz `set-adguard-upstreams.js` i rejestruje watchdoga z bieżącym kontem.
- **Test 17** zwraca WARN, jeśli DNS jest ustawiony na automatyczny: to oczekująca
  aktywacja końcowa, a nie awaria twierdzy.

### Naprawiono

- **Nieaktualny puls (test 13)**: lista ACL pliku `watchdog.heartbeat` oraz aktywne
  zadanie watchdoga; świeży puls co 10-22 s.
- **Odmowa dostępu do `fortress.manifest.json` i `edition-hardening.report.json`
  (test 21)**: lista ACL z prawem odczytu dla grupy Użytkownicy (Users) i wygenerowany
  ponownie manifest (38 plików).
- **Oczekujący NetBIOS (test 22)**: `network-hardening.state.json` z prawem zapisu dla
  Administratorów; `harden-network-protocols.ps1` zwraca kod 0. Do pełnej skuteczności
  wymaga ponownego uruchomienia komputera.

### Uwagi

- Automatyczny DNS (DHCP) nie rozwiązuje nazw, gdy aktywne są reguły
  `AdGuard_Block_Outbound_DNS_UDP/TCP` (Program=Any, RemotePort=53); stanem funkcjonalnym
  jest `127.0.0.1`, a `AdGuardHome_DNS_Failsafe` utrzymuje tę wartość. Nie wolno go wyłączać
  bez alternatywnego planu.
- Kontrolowany test DHCP potwierdził, że router `192.168.0.1` odrzuca zapytania DNS nawet
  przy otwartej zaporze; użytkownik zatwierdził końcowy stan `127.0.0.1`.
- **Wersja pakietu**: `2.0.4`.
- Zestaw końcowy: **23/23**. Opublikowano w gałęzi `main` repozytorium
  `github.com/jpscalero/adguardhome-tor-dns-fortress` wraz z zatwierdzeniem wersji 2.0.4.
  Nie utworzono automatycznie żadnego tagu ani wydania.

## [2.0.3] - 2026-11-26

Łatka bezpieczeństwa: zamyka wykrywanie nazw oraz SMBv1 — klasyczne ścieżki
zatruwania (poisoning) i przekazywania poświadczeń (credential relay) w sieciach lokalnych.

### Dodano

- **Utwardzanie protokołów lokalnych (`scripts/harden-network-protocols.ps1`)**: wyłącza
  LLMNR (`EnableMulticast=0`), NetBIOS przez TCP/IP na wszystkich adapterach
  (`NetbiosOptions=2`), WPAD (`AutoDetect=0` i `DisableWpad=1`) oraz SMBv1
  (serwer i klient `mrxsmb10`). Zapisuje pierwotny stan w `network-hardening.state.json`
  i cofa zmiany za pomocą `-Undo`; `-DryRun` pokazuje stan bez wprowadzania żadnych zmian.
- **Instalacja dla początkujących (`docs/INSTALACION-FACIL.md`)**: przewodnik krok po kroku
  dla osób, które nigdy nie używały GitHuba, PowerShella ani Tora, z linkami do pobrania,
  ostrzeżeniami SmartScreen i podstawowym rozwiązywaniem problemów.
- **Instalator uruchamiany podwójnym kliknięciem (`INSTALAR.cmd`)**: sam podnosi uprawnienia,
  przygotowuje użytkownika utworzonego w kreatorze AdGuard Home, generuje `config\.env`,
  pobiera przenośną wersję Node, jeśli jej brakuje, stosuje konfigurację i uruchamia usługi.
  Zawiera pliki `COMPROBAR.cmd` i `DESINSTALAR.cmd` do codziennego użytku.
- **Test 22 w zestawie**: weryfikuje LLMNR, WPAD, NetBIOS oraz SMBv1.
- **Mostek DoH-over-Tor (`scripts/doh-tor-bridge.js`)**: nasłuchuje zapytań DNS na
  `127.0.0.1:5336` (UDP/TCP) i wysyła je do Quad9 przez DoH za pośrednictwem
  `127.0.0.1:9050`, walidując certyfikat TLS i przekazując bit DO.
  AdGuard Home nie otwiera już bezpośrednich połączeń DNS z internetem.
- **Test 23 w zestawie**: weryfikuje mostek, jego nasłuchiwacze oraz brak nawiązanych
  bezpośrednich połączeń AdGuarda na porty 53/443/853.

### Zmieniono

- **Instalator**: nowy przełącznik `-SkipNetworkHardening`; utwardzanie sieciowe jest
  stosowane po ochronie prywatności przeglądarek. Domyślnym profilem DNS staje się `tor`
  i rejestrowane jest zadanie `AdGuardHome_Fortress_DoHBridge` z powtarzaniem co 5 minut.
  `-SkipUnbound` pomija teraz tylko Unbound, a nie cały profil DNS.
- **Deinstalator**: cofa utwardzanie sieciowe i usuwa jego plik stanu z flagą `-RemoveData`.
- **Zestaw testów**: rozszerza się z 21 do 23 testów (22 sieć lokalna, 23 mostek DoH/Tor
  i bezpośrednie wycieki).
- **Wersja pakietu**: `2.0.3`.

### Naprawiono

- **Wyciek DNS przez `http_proxy`**: AdGuard Home stosuje `http_proxy` wyłącznie dla
  swojego klienta HTTP. `dnsproxy` nie obsługuje `socks5://` w serwerach nadrzędnych,
  więc zapytania DoH trafiały bezpośrednio do Quad9/Cloudflare. Teraz profile `tor`,
  `speed` oraz `censorship` wskazują na lokalny mostek `127.0.0.1:5336`; mostek jest
  jedynym elementem komunikującym się z `127.0.0.1:9050`. Brak bezpośredniego trybu
  zapasowego: jeśli mostek padnie, DNS przestaje odpowiadać (fail-closed). DNSSEC jest
  nadal walidowany w Quad9, a domeny `.onion` na porcie 5350.
- **Błąd `Resolve-DnsName -Port`**: PowerShell 5.1 nie posiada tego parametru. Sprawdzenia
  Unbound (`setup-unbound.ps1`) oraz zestaw testów używają teraz `nslookup -port=...`,
  które dodatkowo rozróżnia rzeczywistą odpowiedź serwera.

### Uwagi dotyczące migracji

- Pierwsze uruchomienie na wcześniejszym pliku `AdGuardHome.yaml` migruje blok DNS:
  zachowuje filtry, użytkowników i pozostałe klucze, tworzy kopię zapasową i waliduje
  ją przez `--check-config`. Jeśli mostek nie nasłuchuje na porcie 5336, profil nie
  zostaje zastosowany.
- NetBIOS i SMBv1 mogą wymagać ponownego uruchomienia, aby zmiana była pełna. Wyłączenie
  SMBv1 powoduje brak kompatybilności z bardzo starymi maszynami (Windows XP/2003 i niektórymi
  NAS): użyj `harden-network-protocols.ps1 -Undo`, aby cofnąć zmianę.

## [2.0.2] - 2026-11-25

Zamknięcie długu operacyjnego wersji 2.0.1 i skok do Fazy 5: twierdza nie zależy już
od zewnętrznego resolvera i lepiej opiera się lokalnej manipulacji.

### Dodano

- **Własny resolver rekurencyjny (`config/unbound.conf.template`,
  `scripts/setup-unbound.ps1`)**: Unbound nasłuchuje wyłącznie na `127.0.0.1:5335`,
  rozwiązuje nazwy od serwerów głównych (root), waliduje DNSSEC z kotwicą zaufania
  RFC 5011 i nie zapisuje logu zapytań. Instalator weryfikuje sumę SHA256 oficjalnego
  archiwum ZIP i rejestruje usługę lub zadanie; `-Undo` usuwa je.
- **Profile DNS (`scripts/apply-dns-profile.ps1`)**: `privacy` (własny rekurencyjny),
  `speed` (równoległe DoH przez Tor) oraz `censorship` (DoH z długimi limitami czasu
  dla wrogich sieci). Przepisuje wyłącznie blok `FORTRESS-UPSTREAM`, tworzy kopię
  zapasową, waliduje przez `--check-config` i cofa zmiany w razie niepowodzenia.
  Nowy parametr `DNS_PROFILE` w `config/.env`.
- **Warstwa ochrony przed manipulacją (`scripts/protect-fortress.ps1`)**: listy ACL tylko
  do odczytu dla grupy Użytkownicy (Users) na skryptach/programach uruchamiających oraz
  wyłączny dostęp SYSTEM/Administratorzy do `config`, `data` i `logs`; automatyczne
  odzyskiwanie AdGuardHome, tor, GoodbyeDPI i unbound; watchdog z powtarzaniem co 5 minut;
  reguły przychodzące zapory sieciowej dla portów 3000, 9050, 9051, 5350 i 5335.
- **Strażnik watchdoga (`scripts/watchdog-guard.ps1`)**: co 10 minut sprawdza puls,
  odtwarza zadanie watchdoga, jeśli zniknie, uruchamia usługi, ponownie włącza reguły
  przeciw wyciekom oraz przywraca zmodyfikowane skrypty.
- **Integralność SHA256 (`scripts/integrity-check.ps1`)**: manifest i kopia bazowa
  skryptów oraz plików binarnych; `-Create`, `-Verify` oraz `-Restore`. Zestaw testów
  kończy się niepowodzeniem, jeśli zmienił się którykolwiek skrót.
- **Prywatność przeglądarek (`scripts/harden-browser-privacy.ps1`)**: Firefox z
  `privacy.resistFingerprinting` (strefa czasowa UTC, język en-US), izolacją plików
  cookie i wyłączonym WebRTC; Chrome/Edge bez plików cookie podmiotów trzecich, bez
  bezpośredniego WebRTC i z wyłączonym DoH. Odwracalne za pomocą `-Undo`.
- **Zestaw 21 testów**: profil rekurencyjny, wzmocnione zadania, listy ACL i odzyskiwanie
  usług, integralność oraz reguły przychodzące.
- **CI pakietu**: zadanie porównujące `git archive` z `git ls-files`, aby niekompletne
  archiwum ZIP nigdy więcej nie mogło zostać opublikowane.

### Zmieniono

- **Wydanie (`release.yml`)**: `workflow_dispatch` wymaga istniejącego tagu `vX.Y.Z`,
  pobiera dokładnie ten tag, odrzuca gałęzie, wylicza tytuł `# Fortress DNS <tag>`
  i weryfikuje zawartość archiwum ZIP przed publikacją.
- **Instalator**: nowe przełączniki `-Profile`, `-SkipUnbound`, `-SkipProtection` oraz
  `-SkipBrowserPrivacy`; watchdog jest rejestrowany z powtarzaniem, a do wdrożenia
  dodawany jest strażnik (guard).
- **Deinstalator**: cofa ochronę, prywatność przeglądarek oraz Unbound i usuwa nowe
  reguły przychodzące.
- **Wersja pakietu**: `2.0.2`.

### Naprawiono

- **Dług wydania 2.0.1**: ręczne wydanie nie może już spakować gałęzi `main` ani
  odziedziczyć tytułu poprzedniej wersji; treść jest generowana z `docs/RELEASE-NOTES.md`
  z rzeczywistym tagiem.

### Uwagi dotyczące migracji

- Nic nie jest usuwane. Domyślnym profilem pozostaje `speed`; aby przełączyć się na
  tryb rekurencyjny: `scripts\setup-unbound.ps1 -PackagePath <zip>`, a następnie
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Wydanie `v2.0.0` należy usunąć ręcznie na GitHubie (`gh release delete v2.0.0`);
  wymaga to uprawnień repozytorium i nie jest zautomatyzowane w przepływie pracy.


- **Przygotowanie poświadczeń (`scripts/preparar-config-inicial.ps1`)**: pobiera skrót
  bcrypt tworzony przez kreator AdGuard Home i wstrzykuje go do utwardzonego szablonu,
  bez proszenia użytkownika o edytowanie YAML czy generowanie skrótów.
- **Automatyczne usługi (`scripts/instalar-servicios.ps1`)**: rejestruje i uruchamia
  AdGuard Home, Tora oraz, jeśli jest dostępny, GoodbyeDPI. Jeśli brakuje GoodbyeDPI,
  wyświetla ostrzeżenie i kontynuuje.
- **Profile według edycji systemu Windows (`scripts/windows-edition.ps1`)**: wykrywa
  Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC, IoT i
  Server; przypisuje poziom i decyduje, które moduły utwardzania zostaną zastosowane.
- **Utwardzanie według edycji (`scripts/apply-edition-hardening.ps1`)**: stosuje
  logowanie zapory sieciowej, logowanie klienta DNS oraz audyt Defender (ASR/NP/CFA) w wersji
  Pro lub wyższej; sprawdza AppLocker, App Control, Credential Guard, BitLocker,
  Hyper-V/Sandbox i Application Guard bez ich włączania; generuje
  `edition-hardening.report.json` oraz zapisuje odwracalny stan w
  `edition-hardening.state.json`. Obsługuje `-DryRun`, `-Undo` oraz `-Edition`.
- **Dokumentacja edycji (`docs/EDICIONES-WINDOWS.md`)**: pełna macierz według edycji,
  wyjaśnienie dotyczące sieci Ethernet oraz przypadków specjalnych (tylko IPv6, portale
  uwierzytelniające, VPN, adaptery wirtualne).

### Zmieniono

- **`install_fortress.ps1`**: nowe przełączniki `-EditionProfile` oraz `-SkipEditionHardening`;
  instalator wyświetla wykryty profil, kopiuje skrypty edycji i stosuje odpowiednie
  utwardzanie po wyłączeniu DoH w przeglądarkach.
- **`install_fortress.ps1`**: nowy przełącznik `-SkipDiagnostics`, dzięki któremu prosty
  instalator uruchamia końcowe sprawdzenie po uruchomieniu usług, a nie przed nim.
- **Zestaw diagnostyczny (`scripts/test_fortress.ps1`)**: wyświetla profil systemu Windows
  oraz podsumowanie utwardzania edycji bez zmiany istniejących testów; dodaje test 17,
  który weryfikuje, czy rzeczywisty IPv4 DNS systemu Windows wskazuje na `127.0.0.1` na
  aktywnych adapterach fizycznych.
- **Deinstalator (`scripts/uninstall_fortress.ps1`)**: cofa utwardzanie edycji za pomocą
  `apply-edition-hardening.ps1 -Undo` przed usunięciem danych.

### Naprawiono

- **Wyciek modułów przy wymuszaniu profilu edycji**: `-Edition Enterprise` na maszynie Pro
  włączał raport Enterprise, a na Home mógł włączyć logowanie zapory sieciowej, logowanie
  klienta DNS i ten sam raport, ponieważ te moduły deklarowały `Available = $true` i
  patrzyły wyłącznie na żądany poziom. Teraz rzeczywista edycja zawsze przycina żądany
  profil (`Tier` nigdy nie przekracza `DetectedTier`), a każdy moduł sprawdza również
  wykryty poziom, więc maszyna Home nie uruchamia niczego z Pro, Pro niczego z Education,
  a żadna z nich raportu Enterprise. Profil wymuszony powyżej edycji wyświetla się jako
  `(forced, limited to …)` z widocznym ostrzeżeniem.
- **Zniekształcone znaki diakrytyczne i symbole w konsoli**: Windows PowerShell 5.1 zapisywał
  ze stroną kodową OEM i zestaw testów wyświetlał `T?nel`, `Resoluci?n` oraz `???` w
  nagłówku. Nowy skrypt pomocniczy `scripts/console-utf8.ps1` ustawia wyjście UTF-8 dla
  procesu i jest ładowany z każdego skryptu, dzięki czemu `COMPROBAR.cmd` oraz bezpośrednie
  uruchomienia poprawnie pokazują znaki diakrytyczne i symbol tarczy, bez naruszania konfiguracji systemu.
- **Sprawdzanie uprawnień administratora w plikach `.cmd`**: używane jest `fltmc filters`
  zamiast `net session`, które bywa zawodne w systemie Windows Home.
- **UTF-8 BOM w skryptach PowerShell**: dodano nagłówek do pięciu skryptów, którym go
  brakowało, a CI weryfikuje go teraz przy każdym uruchomieniu.
- **DoH w Firefoksie (`harden-browser-doh.ps1`)**: plik `policies.json` jest zapisywany
  bez BOM, przed jego modyfikacją zachowywana jest kopia `.fortress-bak`, a `-Undo`
  przywraca tę kopię lub usuwa wyłącznie `DNSOverHTTPS`, nie naruszając innych zasad.
- **Usługi (`instalar-servicios.ps1`)**: AdGuard Home jest instalowany z własnego folderu,
  a skrypt nie kończy się już błędem, jeśli Tor, AdGuard lub GoodbyeDPI były już uruchomione;
  można go bezpiecznie powtarzać.
- **Dokumentacja**: przykładowe wyjście w README odzwierciedla rzeczywiste 16 testów,
  opis resolvera zgadza się z szablonem, a ostrzeżenie o ruchu pozorowanym jest dokumentowane
  jako `WARNING`, a nie jako `FAILED`.

## [2.0.1] - 2026-11-24

### Naprawiono

- **Niekompletny pakiet wydania**: przepływ pracy kopiował foldery z ręcznej listy i plik
  ZIP dla wersji 2.0.0 wyszedł bez `docker/` oraz `.github/` (50 wpisów z 62). Teraz
  używa `git archive`, które pakuje dokładnie pliki objęte kontrolą wersji i nie może
  niczego pominąć.

## [2.0.0] - 2026-11-24

Konsolidacja poprawek sprawdzonych w produkcji oraz zaległych ulepszeń prywatności.
Nic nie zostaje usunięte: wszystko z wersji 1.0.0 nadal działa.

### Dodano

- **Sieciowy failsafe (`scripts/failsafe-dns.ps1`)**: sprawdzenie co dwie minuty za pomocą
  sondy TCP na port 53. Przywraca `127.0.0.1` oraz reguły przeciw wyciekom, jeśli AdGuard
  odpowiada, i przełącza w tryb awaryjny (publiczny DNS i wyłączone reguły), jeśli nie
  odpowiada. Nigdy nie nadpisuje DNS obcego dla twierdzy i obsługuje `-DryRun`, `-Trace`
  oraz `-Restore`.
- **Utwardzanie tajnych danych (`scripts/harden-env-acl.ps1`)**: usuwa dziedziczenie z
  `config/.env`, pozostawia wyłącznie SYSTEM, Administratorów oraz właściciela i zapisuje
  pierwotną listę ACL do przywrócenia za pomocą `-Restore`.
- **Zweryfikowana przenośna wersja Node (`scripts/bootstrap-node-portable.ps1`)**: pobiera
  oficjalne archiwum ZIP, sprawdza sumę SHA256 z `SHASUMS256.txt` i umieszcza je w
  `<fortress>\node` bez naruszania rejestru (unika błędu MSI 1603).
- **Niezawodne programy uruchamiające**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
  `ocultar_guardia.vbs` oraz `ocultar_decoy.vbs` rozwiązują ścieżki i przenośny plik
  `node.exe`, także gdy watchdog uruchamia je jako SYSTEM.
- **Wyłączony DoH w przeglądarkach (`scripts/harden-browser-doh.ps1`)**: zasady dla Chrome,
  Edge i Firefox, aby nie omijały AdGuard Home, z opcją `-Undo`.
- **`AI_MODE` w strażniku (sentinel)**: `off`, `local` (Ollama), `aggregate` (solony skrót,
  domyślnie) oraz `full`. W trybie `aggregate` domena nigdy nie opuszcza maszyny.
- **Rozszerzone reguły przeciw wyciekom**: blokowanie wychodzącego ruchu 853/TCP (DoT)
  oraz 5353/UDP (mDNS), oprócz 53/UDP i 53/TCP.
- **Zestaw 16 testów**: lista ACL dla `.env`, reguły 853/mDNS, świeżość pulsu, zadanie
  failsafe, zasady DoH oraz integralność plików binarnych.
- **Deinstalator (`scripts/uninstall_fortress.ps1`)**: cofa zadania, reguły, DNS, zasady
  oraz listę ACL, z flagą `-DryRun` i opcjonalną flagą `-RemoveData`.
- **Testy jednostkowe bez sieci (`tests/*.test.js`)**: entropia, apex, sygnalizowanie
  (beaconing), redakcja danych oraz lokalne heurystyki z użyciem `node --test`.
- **Prawdziwe CI**: przepływ pracy PowerShell (składnia + PSScriptAnalyzer), Node (składnia +
  testy), niezmienniki konfiguracji, gitleaks, actionlint oraz markdownlint. Automatyczne
  wydanie według tagu z plikiem `SHA256SUMS`.
- **Szablony**: zgłoszenia błędów i ulepszeń, szablon PR, `CODEOWNERS`, `dependabot.yml`,
  plik podmiotów trzecich `NOTICE` oraz `docs/LIMITS.md`.
- **Profil Docker/Linux** w `docker/` (AdGuard Home + Tor) oraz `docs/LINUX.md`.

### Zmieniono

- **Watchdog bez pętli ponownego uruchamiania**: sprawdza poświadczenia i `AI_MODE` przed
  uruchomieniem strażnika (sentinel), wykrywa działające w locie programy uruchamiające
  i stosuje 5-minutowy okres wyciszenia. Usuwa wyciek procesów `wscript` zaobserwowany
  w produkcji (188 procesów).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, kopiowanie nowych
  skryptów, rejestracja zadania failsafe oraz listy ACL dla `.env` na końcu instalacji.
- **`torrc.template`**: `IsolateSOCKSAuth` na `SocksPort` oraz `ClientUseIPv6 0`, aby uniknąć
  cichych przekroczeń limitu czasu obwodów.
- **Zestaw testów**: z 10 do 16 testów oraz zaktualizowany nagłówek.

### Naprawiono

- **Wyciek odczytu tajnych danych**: dziedziczona lista ACL pliku `config/.env` zawierała
  SID kontenera aplikacji (`S-1-15-3-...`) i pozwalała spakowanym aplikacjom odczytywać
  klucz Gemini oraz hasło panelu.
- **Strażnik (sentinel) bez poświadczeń**: nie jest już uruchamiany ponownie w nieskończonej
  pętli; ostrzega raz i czeka pięć minut.
- **`AI_MODE=aggregate` bez klucza**: przełącza się na lokalne heurystyki zamiast kończyć
  się błędem.

## [1.0.0] - 2026-09-30

### Dodano
- **Tunel Tor SOCKS5 dla każdego serwera nadrzędnego (`AdGuardHome.template.yaml`)**: ścisłe kierowanie wszystkich wychodzących zapytań DNS do lokalnego proxy SOCKS5 Tora (`[https://...] socks5://127.0.0.1:9050`), gwarantujące, że resolvery DoH nigdy nie poznają rzeczywistego źródłowego adresu IP.
- **Zestaw diagnostyczny rozszerzony do 10 testów (`scripts/test_fortress.ps1`)**: automatyczna weryfikacja portu 53 UDP, proxy Tor SOCKS5 (9050), natywnego DNS Tora (5350), lokalnego rozwiązywania nazw, mapowania wirtualnych adresów IP `.onion`, blokowania telemetrii/DGA, sterownika GoodbyeDPI, strażnika AI, generatora ruchu pozorowanego oraz stanu usługi SharedAccess.
- **Puls (heartbeat) i odporność w watchdogu (`scripts/watchdog.ps1`)**: główna pętla chroniona przed nieobsłużonymi wyjątkami wraz z plikiem `watchdog.heartbeat` do audytu pominiętych cykli oraz obsługą rotacji obwodów Tora (`SIGNAL NEWNYM` na porcie 9051 przez `TOR_CONTROL_PASSWORD`).
- **Weryfikacja początkowa i mieszana pula w ruchu pozorowanym (`scripts/decoy_dns.js`)**: początkowe sprawdzenie łączności z `127.0.0.1` z wykładniczym wycofywaniem (exponential backoff) oraz dywersyfikacja ruchu za pomocą mieszanej puli (70% ruchu akademickiego / 30% popularnego ruchu sieciowego) w celu ograniczenia profilowania (fingerprinting).
- **Zasady repozytorium**: dodanie `SECURITY.md` z procedurą odpowiedzialnego zgłaszania podatności oraz `CONTRIBUTING.md` ze standardami kodowania UTF-8 z BOM oraz stdlib TypeScript/JavaScript.
- **Dokumentacja odwracalności**: nowa sekcja w `docs/WINDOWS_PORT_53_FIX.md` opisująca szczegółowo kroki przywrócenia oryginalnej konfiguracji systemu Windows oraz usługi `SharedAccess`.

### Zmieniono
- **Przenośna parametryzacja (`tools/*.js` i `launchers/*.vbs`)**: zastąpienie zakodowanych na sztywno ścieżek `C:\AdGuardHome` wyrażeniem `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` oraz dynamicznym rozwiązywaniem ścieżek za pomocą `FileSystemObject` we wszystkich cichych programach uruchamiających VBScript.
- **Optymalizacja Tora (`config/torrc.template`)**: dostosowanie `MaxCircuitDirtiness 1800` (30 minut w celu uniknięcia nadmiernej rotacji obwodów), włączenie `ControlPort 127.0.0.1:9051`, instrukcje szyfrowania `HashedControlPassword`, konfiguracja mostków przeciwcenzurowych (`UseBridges`) oraz dokumentacja każdej dyrektywy.
- **Metadane pakietu (`package.json`)**: definicja `"engines": { "node": ">=18" }`, skrypty sprawdzające, informacyjne ostrzeżenie `postinstall`, linki do repozytorium, zgłoszeń błędów i strony głównej.
- **Bezpieczny arbitraż portu 53 (`scripts/watchdog.ps1`)**: lista dozwolonych autoryzowanych procesów (`dnscache`, `svchost`, `wslhost`, `wslrelay`, `AdGuardHome`), aby uniknąć przypadkowego zakończenia kluczowych usług systemu operacyjnego.
- **Niezawodny klient HTTP (`scripts/ai_dns_guard.js`)**: dedykowane agenty HTTP/HTTPS (`keepAlive: false`, `maxSockets: 4`), wymuszone niszczenie gniazd przy przerwaniu połączenia lub przekroczeniu limitu czasu oraz przechwytywanie sygnałów `SIGINT`/`SIGTERM` w celu uporządkowanego zamknięcia.

### Naprawiono
- **Kodowanie UTF-8 z BOM w skryptach PowerShell**: konwersja `install_fortress.ps1`, `watchdog.ps1` i `test_fortress.ps1` do UTF-8 z BOM (`0xEF, 0xBB, 0xBF`), naprawiająca blokujący błąd składni w Windows PowerShell 5.1.
- **Usunięcie destrukcyjnej mutacji `ServiceDll`**: usunięto modyfikację `ServiceDll = ipnathlp.dll.disabled` z instalatora, przyjmując czyste rozwiązanie oparte na `IcsDnsEnabled=0` oraz usunięciu wyzwalacza bez uszkadzania komponentów systemu.
- **Przetwarzanie `.env`**: ulepszenie parsera wyrażeń regularnych dla zmiennych środowiskowych w celu pomijania komentarzy oraz czyszczenia cudzysłowów w wartościach.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
