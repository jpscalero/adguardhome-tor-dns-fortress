# Master map: DNS 2.2.4 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> Zasada przewodnia **:** Żadna wersja nie jest publikowana według daty lub kosmetyków Każdy kamień milowy postępuje tylko jako **wszystkie** jego kryteria wyjściowe mają automatyczne CI i rzeczywiste Suite (`scripts/test_fortress.ps1`) sprawdzić, bez poświęcania stabilności lub obietnice fałszywych gwarancji w [docs/LIMITS.md](LIMITS.pl.md).

## Aktualny status (baza produkcyjna `2.2.4`)

Obecny rdzeń rozwiązuje obecnie płaszczyznę DNS z zweryfikowanymi gwarancjami:

-  **pancerzone DNS (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 godzina pamięci RAM, `statistics` 24 h) podłączone do mostu `doh-tor-bridge.js` (`User-Agent` Emerytura *EDNS0 bruk* RFC 8467 przy 128 B, RFC 1929 rotacja `IsolateSOCKSAuth`, Podstawowa kopia zapasowa Quad9 + Cloudflare) lub **Unbound Emerytura** (`127.0.0.1:5335`, anty-zaprzeczanie `private-address:`, `deny-any: yes`, automatyczna firewall i obsługa Linuksa `--unbound-uid`).
-  **Harden monitoring i tajemnice**: `CookieAuthentication 1` wymagane w Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), szyfrowanie DPAPI `LocalMachine` w `config/.env` (`protect-env-secrets.ps1`), blokada antybypasowa DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` oraz IPS DoH w `443`, Chrome / Edge / Brave / Firefox bez DoH lub bezpośrednie WebRTC, miotacze bez niebezpiecznych patrzeć w górę `PATH` i utwardzone pojemniki Docker (`USER tor`, `cap_drop: ALL`, `read_only`).
-  **A i prywatny znak**: konsultacje z Gemini tunelizowane przez Tor SOCKS5 (`AI_USE_TOR=1`), HMAC (`data/checked_domains.json`), tymczasowa kwarantanna TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), zewnętrzne listy uzdrowiciel (`audit-filter-lists.ps1`) i generator wabików z CSPRNG (`crypto.randomInt`) i rozkład trójkątny.
- IDS **z wyświetlacza**: Snort 2.9.x Win64 w trybie pasywnym (`2.2.3`, 27 rules, `SnortIDS` service, `ntfy` alerts via Tor, rotation and reversion) oraz instalacja z jednym podwójnym kliknięciem (`2.2.4`, `INSTALAR-TODO.cmd`, oficjalne pobieranie i pomoc API AdGuard).
- **łańcucha dostaw zweryfikowane**: wszystkie GitHub Actions utworzone przez niezmienne SHA, SLSA Provenance cryptographic atstation Reforms, **CodeQL** JS, AST detection of `[switch]` collisions, Mermaid validator i **Suite 28** checks.

---

## Architektura ewolucyjna o 5.0.0

```mermaid
flowchart LR
    V22["v2.2.4<br/>DNS+Tor+DPAPI+Snort<br/>(Actual)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>Observabilidad Loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + Reproducible +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Paridad Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Cuántico"]
    V35 --> V40["v4.0.0<br/>WFP Kernel Killswitch +<br/>Hora Tor + Anti-Forense"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Pasarela Hyper-V Whonix"]
```

---

## Streszczenie wersji do 5.0.0

| Wersja | Główny filar | Główny cel |
|---|---|---|
| **2.3.0** | punkt końcowy Okna i widoczność bez cmentarza | SMHNR, monitoring `hosts` / proxy, Portal powodujący, Panel Loopback, Pester |
| **2.4.0** | Kontrolowany łańcuch dostaw i testy ekstremalne | SBOM Cyclone DX, Scheduard, GPG / SHA binaria, rozmyte, Sandbox CI |
| **3.0.0** | Linux / Ruster Parity i Minimalny przywilej | `systemd`, VLAN / OpenWrt Units, `NT SERVICE`, konta `AllSigned`, kolektor HMAC |
| **3.5.0** | Redystrybucja DNS i kryptografii postkwantowej | Wielofunkcyjne ostrzenie, ODOH RFC 9230, przypinanie SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch z jądra (WFP) i kompletny host antykryminalistyczny | `default-deny` pocięte w jądro, godzina przez Tor / NTS, bez `hiberfil.sys` / NCSI, MAC randomizowane |
| **5.0.0** | Maksymalna autonomiczna forteca przedziałów | **Arti** (Rust) + `vanguards` silnik, izolowany typ nośnika Hyper- V Whonix, tylko RAM, eBPF Linux, 100% lokalny |

---

## 2.3.0 - punkt końcowy Okna i widoczność bez telemetrów (drobne)

Zamknij natywne przecieki, które Windows sam przynosi DNS i dać lokalną widoczność 100% bez wysyłania poza telemetrię.

- [ ] ***Smart Multi- Homed Name Resolution (SMHNR)* and DNS** back at `scripts/harden-network-protocols.ps1`: ustawić `DisableSmartNameResolution = 1` i `UseDomainNameDevolution = 0` z pełną rewersją poprzez `-Undo`, unikając cichych równoległych konsultacji poza główną ścieżką, ponieważ współistnieją z Wi- Fi, Ethernet, VPN lub Hyper- V.
- [ ] **Anty-`hosts` porwanie, działanie systemu Proxy i Firewall w czasie rzeczywistym**:
  - Do wykrywania nieautoryzowanych modyfikacji w `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) i `WinHttpSettings`.
  - Abonent Event Log light (ID `4946` / `4947` / `4948` i zmiany statusu usługi), aby przywrócić zasady antyescape w sekundach zamiast czekać 10 minut na Guardiana.
- [ ] Tryb czasowy **dla przyczyn (`scripts/captive-portal.ps1 -Minutes 5`)**: Bezpieczna przerwa, która ma być uwierzytelniona w sieci hoteli, lotnisk lub pociągów z wymaganym czasem autoreaktywacji (niemożliwe do zapomnienia otwartej twierdzy) i purga z dala od gniazd / pamięci podręcznej w pobliżu.
- [ ] Monitorowanie Loopback **bez telemetrii (wyłącznie `127.0.0.1`)**:
  - `scripts/fortress-status.ps1` (`npm run status`): Chwilowe podsumowanie opóźnienia `53` / `5336` / `9050`, tajny status DPAPI, zasady profilu, ostatni status Sentinel AI i audyt filtrów.
  - Local Static Panel HTML + JSON i Prometeus Meter Exporter Opcjonalne Loopback (`METRICS_PORT` w `127.0.0.1`, nigdy nie narażone na LAN).
- [ ] **Suite Pester + monitorowanie** moc: Automatyczne badania `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` i podwójny bieg `install_fortress.ps1` bez powielania zadań i zasad.

Kryteria wyjściowe **(2.3.0):** SMHNR i proxy / hosts monitorowane w `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` testowane z auto- rzeczywiste zamknięcie, Panel / Prometheus sprawdzone tylko w `127.0.0.1` i Pester Suite Green in CI (`windows-latest`).

---

## 2.4.0 - Zgłoszony łańcuch dostaw, rozmyta i rzeczywista integracja (nieznaczna)

Rozszerzenie zaufania pochodzenia z zewnętrznych bilardów na rozmnażanie i ciągłe badania niepożądane.

- [ ] **Unified cryptografic binary (`scripts/bootstrap-binaries.ps1`)** pobierz i sprawdź: oficjalna kontrola podpisu **GPG w Tor Project** (Tor Expert Bundle), `SHASUMS256.txt.sig` oficjalna **Node.js** i podpisane wielorakie haski / podpisy dla AdGuard Home, Unbound i GoodbyeDPI (przerwa w trybie zamkniętym, jeśli jakikolwiek znak zawiedzie).
- [ ] **SBOM CyclooneDX + redukcyjne redukcje**: generuj `fortress-vX.Y.Z.sbom.json` at `release.yml`, opakowanie ZIP z datą zamówienia i kanoniki (`SOURCE_DATE_EPOCH`) dla bit- a- bit `SHA256` monitorowanie i publikowanie obu artefaktów z SLSA Provenance atstation.
- [ ] **OpenSSF Scheduard + zobowiązania i podpisane znaczniki**: zintegrować Scheduard z CI z celem `>= 8.5`, dokumentem przepływu podpisu SSH / GPG wymaganym dla zasad utrzymania i ochrony w `main`.
- [ ] **Fuzing parsera DNS i walenie RFC 8467**: Akumulator automatyczny (`fuzz-dns.js`) poprzez uwolnienie tysięcy wadliwych pakietów DNS, cyklicznych wskazówek, długości granic i skorumpowanych SOCKS5 pętle `doh-tor-bridge.js`.
- [ ] **Isolated integration into Windows Sandbox (`.wsb`) / VM from CI + STRIDE formal**:
  - Environment `.wsb` Reduble, który działa w pełnym cyklu *zainstalować → `test_fortress.ps1` → Odinstaluj → sprawdzić czysty status*.
  - Aktualizacja [docs/THREAT-MODEL.md](THREAT-MODEL.pl.md) formalną matrycą **STRIDE / LINDDUN** poprzez powiązanie każdego zagrożenia bezpośrednio z identyfikatorem testu Suite.

Kryteria wyjściowe **(2.4.0):** 0 pobrań bez kontroli kryptograficznych, DIY Reductible Building (`zip1.sha256 == zip2.sha256`), Fusing Without Crashes at `npm run test:fuzz` i SBOM podpisane dołączone do wydania.

---

## 3.0.0 - Linux prawdziwy parytet, minimalny przywilej i kod podpisany (główny)

Przekształca twierdzę w wielosystemową platformę ze ścisłym oddzieleniem przywilejów i monitoringiem wydajności rodzimej.

- [ ] **Parity Linuksa (`systemd` bez Dockera)**:
  - Harden services (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) for `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` i `fortress-decoy`.
  - `systemd-resolved` (`DNSStubListener=no`) wsparcie rodzime i automatyczna integracja z `scripts/linux/nftables-fortress.sh` (`--tor-uid` i `--unbound-uid`).
- [ ] **Profil Brama LAN / OpenWert / Malina Pi**:
  - Retirement as local DNS perimetral sieci firewalls: przezroczyste przechwytywanie (`DNAT` port `53` do AdGuard Home przy bramie) przez VLAN (główny, gość, IoT / Smart TV) uniemożliwiające zamknięcie urządzeń przed użyciem własnego DNS.
- [ ] **Konta usług wirtualnych w systemie Windows (`NT SERVICE\...`)**: usunąć DoH, Decoy i Sentinel AI most z `SYSTEM` lub interaktywny użytkownik do minimalnych kont usług uprzywilejowania z wyłącznym dostępem ACL `data\` / `logs\`.
- [ ] **Wykonanie `AllSigned` + podpisane HMAC- DPAP**:
  - Zabezpieczyć lokalny certyfikat podpisu (`New-FortressSigningCert`) generator z prywatnym kluczem chronionym przez DPAPI / TPM non-export, aby podpisać wszystkie `.ps1` na wyświetlaczu i zastąpić `-ExecutionPolicy Bypass` `-ExecutionPolicy AllSigned` dla wszystkich zaplanowanych zadań.
  - Zastąpić płaski `fortress.manifest.json` uwierzytelnionym kolektorem **HMAC- SHA256**, którego klucz jest chroniony w lokalnym magazynie DPAPI / LSA, zapobiegając ponownemu wcieleniu kolektora po zmianie skryptu.
- [ ] ****: `fortress.config.json` System raportowany / rozszerzony system automatycznej migracji między wersjami bez utraty zasad i tajemnic.

Kryteria wyjściowe **(3.0.0):** Brak procesu pomocniczego działa jako `SYSTEM` bez potrzeby, zero niepodpisanych skryptów w ramach zaplanowanych zadań Windows, parytet funkcjonalny zweryfikowany na Ubuntu / Debian / OpenWert i przetestowany automatyczną migrację z `2.x`.

---

## 3.5.0 - Redystrybucja anonimatu DNS, ODOH i kryptografii postkwantowej (moll)

Eliminuje unikalny punkt obserwacyjny z góry rzeki i chroni sesje DoH przed przyszłym przechwytywaniem i rozszyfrowaniem kwantowym.

- [ ] **Sharing Multideterminator Multi- Resolution**: Zwracanie każdej domeny konsekwentnie poprzez użycie HMAC z solą do rotacyjnego zestawu środków rozdzielczych w niezależnych jurysdykcjach (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard i LibreDNS) przy użyciu obwodów Tor w podziale na dostawców tak, że **nie będzie miał unikalnej rozdzielczości** do kształtu wszystkich konsultacji.
- [ ] **Zamknięte DoH (OdoH - RFC 9230) powyżej Tor**: `doh-tor-bridge.js` obsługa szyfrowania end-to@-@ end HpKE do celu przechodzącego przez inny przekaźnik OdoH (relaks widzi wyjście obwodu Tor, ale nie konsultuje się z nimi) Cel oznacza konsultację, ale nie zna przekaźnika wejścia i obwodu).
- [ ] **Pinning SPKI cryptographic + Post- kwantowy TLS (`X25519MLKEM768`)** negocjacje:
  - Wypełnianie SPKI SHA- 256 (podstawowe + kopie zapasowe) wydruków każdego DoH / ODOH w górę rzeki, aby zneutralizować nieprawidłowe funkcjonowanie CA i węzłów.
  - Wymagają postkwantowej hybrydowej wymiany, jak tylko wersja Node / OpenSSL obsługuje go pokonać model *"harvel teraz, odszyfrować później"*.
- [ ] **Ochrona reinkarnująca na mostku DoH + cache z presetem z** Jitter:
  - Analizować każdą odpowiedź binarną na `doh-tor-bridge.js` pod profilem `tor` i wykluczyć prywatne zdjęcia (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) zwracane do domen publicznych.
  - Dodaj lekką warstwę pamięci podręcznej zmiękczoną na mostku, aby uniknąć filtrowania do rozdzielczości początkowej dokładnej częstotliwości TTL optymalnej pamięci podręcznej.
- [ ] **Realista DNS DIY z drugiej generacji**: modele aktywności według zakresu czasowego (Night Rest vs. Day Farms), sekwencje skorelowane (*strona internetowa + rzeczywisty CDN +* subresources) i trwałe ziarna kryptograficzne maszyny, aby usunąć odciski współdzielone przez użytkowników fortu.

Kryteria wyjściowe **(3.5.0):** Unit Test RFC 9230 (OdoH) + SPKI przypinające negatywne (zmienione odrzucenie zaświadczenia), anty-zwijanie zweryfikowane na moście DoH i multi- dostawca bez unikalnego punktu zaufania.

---

## 4.0.0 - Izolacja sieci przez Kernel (WFP), bezpieczna i antysądowa godzina (poważna)

Zabezpieczyć cały samolot sieciowy wokół DNS wewnątrz jądra systemu Windows i usunąć wtórny wyciek i kryminalistycznych kanałów ściekowych.

- [ ] **Killswitch rodzimej Kernel Windows Filtering Platform (WFP)**:
  - Opcjonalny i odwracalny moduł jądra / WFP z polityką **`default-deny` Retiring**: blokuje cały ruch z pętli, ale `tor.exe` (lub `Unbound` wyraźne `privacy`), port loopback `53` i ścisłą listę podpisanych lub autoryzowanych aplikacji.
  - Uniemożliwia przeglądarkom, telemetrii lub złośliwym oprogramowaniem używanie literalnych zdjęć, wbudowanego proxy lub DoH w niestandardowych portach bez przechodzenia przez dozwolony tunel.
- [ ] **Nieznane nieujawnione godziny (`sdwdate` / NTS powyżej Tor)**:
  - Retiring clear- cut konsultacji z `time.windows.com` i synchronizacji zegara (krytyczne dla Tor i TLS / DNSSEC) przy użyciu średniej kryptograficznej nagłówka `Date` HTTPS z niezależnych obwodów Tor lub za pomocą **NTS (Network Time Security)** drogą autoryzowaną.
- [ ] **Network Sound Removal (`NCSI`) i pełne antyśledcze dokręcanie**:
  - Pass **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) do weryfikatora pasywnego lub lokalnego, tak aby system Windows nie filtrował każdego połączenia Wi- Fi / kablowego przed wysłaniem przeglądarki.
  - Dezaktywować hibernację (`powercfg /hibernate off` - > usuwa `hiberfil.sys`, gdzie pamięć z querylog jest przekształcana w RAM), aktywować `ClearPageFileAtShutdown = 1`, BitLocker szyfrowania zweryfikowane z TPM + ochrony PIN i sprawdzić **losowo Mac przez sieć Wi- Fi** w Suite.
- [ ] **Granular Control WebRTC / QUIC / HTTp3 i opcjonalne lokalne TLS**:
  - Skrót STUN / TURN i QUIC UDP / 443 można skonfigurować za pomocą przeglądarki / procesu bez przerywania autoryzowanych połączeń wideo, jak również punktów końcowych DNS- upper- TLS (`853`) / DNS- upper HTTPS (`443`) z opcjonalnym lokalnym CA dla aplikacji mobilnych lub przeglądarek LAN.

Kryteria wyjściowe **(4.0.0):** przechwytywanie pakietów w adapterze fizycznym (`pcap` / Network Monitor) pokazujące zero wyraźnych wyjść DNS, NTP i NCSI z aktywnym WFP. audyt antysądowy bez przecieku `hiberfil.sys` i RAM na dysk.

---

## 5.0.0 - Maksymalna autonomiczna twierdza: Arti (Rust), Vanguards i Hyper- V Passage

Produkcja architektoniczna mająca na celu przeciwstawienie się nawet zobowiązaniom w przestrzeni użytkownika systemu hosta z bezpieczeństwem pamięci, fizycznym / wirtualnym podziałem i całkowitą autonomią wolną od chmur.

- [ ] Nowoczesny silnik testowy **przy ruście (`Arti`) + ochrona `vanguards`**:
  - Migracja modułowa z `tor.exe` (C) do **Arti** (oficjalna implementacja w Rust memory- safe z projektu Tor) z naturalną izolacją obwodów przepływu / aplikacji i ochroną warstwy `vanguards` przed monitorowaniem i tymczasowymi atakami Sybil.
- [ ] **Spartmentalizowane przejście Hyper- V / WSL2 Style Whonix (`Fortress-Gateway VM`)**:
  - Automatyczny wyświetlacz dedykowanego wiosła Linuksa z mostem Tor / Arti + `nftables` + AdGuard Home i DoH / OdoH.
  - Maszyna robocza systemu Windows łączy się tylko z wewnętrznym przełącznikiem wirtualnym bez bezpośrednich drzwi łączących z fizycznym routerem: Mimo, że zaangażowany napastnik lub przeglądarka przegapi lokalne zasady w systemie Windows, **fizycznie nie ma ścieżki internetowej poza bramą VM Tor**.
- [ ] **Tylko RAM-amnezja (`Amnesic Profile`)** profil:
  - Możliwość uruchomienia wszystkich komponentów stanu (cachés, `checked_domains`, `ai_quarantine`, żywa konfiguracja, dzienniki efemerowe) do tymczasowego zaszyfrowanego wolumenu RAM z zerem tekstu **w SSD / NVMe** i niszczenie kryptograficzne klawiszy efemerycznych podczas wyłączania komputera.
- [ ] **Isolation eBPF / LSM at Linux and local A Rye (Zero- Cloud)**:
  - W Linuksie filtr `eBPF` przez *cgroup / UID* zapobiega tajnej ekfiltracji dNS / DoH / ICMP nawet w przypadku manipulowanych binarników.
  - Silnik detekcji sygnałów DGA i C2 oparty na ilościowym lokalnym wniosku (pętla ONNX / Olama, < 300 MB RAM) i stosunku entropii / n- gramów bez wysyłania metadanych lub hash poza maszynę.
- [ ] **Kompleksowa certyfikacja v5.0 (60 + kontrole i niezależny audyt)**:
  - Pełny monitoring na żywo Suite obejmujący izolację Hyper- V, polityki WFP w jądrze, Arti / Vangardes, OdoH, SPKI przypinanie, rotacja MAC, anonimowy czas, dysk i integralności HMAC- AllSigned.

Kryteria wyjściowe **(5.0.0):** Redukcyjna demonstracja oporności obejścia z nieuprzywilejowanego procesu użytkownika i z dedykowanej przeglądarki w przedziałach Hyper- V + WFP pamięci ceramicznej w trybie testowanym amnezyjnie; 0 jasne nakłady i wymagane zależności od chmury Suite **60 / 60** zielony z Windows i Linux.

---

## Pomysły ocenione i odrzucone (lub wymienione według projektu)

- **Blokowanie QUIC (`443/UDP`) globalnie bez rozróżnienia na proces / IP**: Degrade YouTube, HTTP / 3 i legalne rozmowy wideo. W `2.2.x` Blokujemy **`443/UDP` tylko do zdjęć DoH informacje publiczne** i `853/UDP` (DOQ) wybrać monitorowanie przez aplikacji przybywa do `4.0.0`.
- **Podwójne komercyjne VPN na Tor bez przedziałów**: dodaje latencję i centralną powierzchnię zaufania bez poprawy anonimowości do obwodu 3-leapt Tor.
- **Handle DLL chronione przed systemem (`ServiceDll` / `ipnathlp.dll.disabled`)**: To narusza [SECURITY.md](../SECURITY.pl.md)Zasady i prowadzi do złamań po aktualizacji systemu Windows. W `53` Arbitraż portu odbywa się wyłącznie za pośrednictwem konfiguracji rodzimej (`IcsDnsEnabled = 0`) lub podział WFP / Hyper- V.
