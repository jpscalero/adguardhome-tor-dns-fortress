# Główna mapa drogowa: DNS Fortress 2.2.1 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Zasada nadrzędna:** żadna wersja nie jest wydawana według daty w kalendarzu ani ze względów kosmetycznych; każdy kamień milowy posuwa się naprzód dopiero wtedy, gdy **każde** kryterium wyjścia ma zautomatyzowaną weryfikację CI oraz rzeczywiste testy w `scripts/test_fortress.ps1`, bez poświęcania stabilności ani zawyżania gwarancji udokumentowanych w [docs/LIMITS.en.md](LIMITS.pl.md).

## Obecny poziom bazowy (`2.2.1` na produkcji)

Obecny rdzeń już chroni płaszczyznę DNS ze zweryfikowanymi gwarancjami:

- **Utwardzony potok DNS (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, 1 h `querylog` wyłącznie w RAM, 24 h `statistics`) połączony z `doh-tor-bridge.js` (brak statycznego `User-Agent`, 128 B dopełnienia EDNS0 RFC 8467, rotacja poświadczeń RFC 1929 `IsolateSOCKSAuth`, podstawowy Quad9 + zapasowy Cloudflare) lub z **własnym rekurencyjnym Unbound** (`127.0.0.1:5335`, `private-address:` anty-rebinding, `deny-any: yes`, synchronizacja zapory zależna od profilu oraz linuksowe `--unbound-uid`).
- **Chronione sterowanie i sekrety**: obowiązkowe `CookieAuthentication 1` na porcie Tor `ControlPort 9051` (`NumEntryGuards 1`, `MaxCircuitDirtiness 600`), szyfrowanie Windows DPAPI `LocalMachine` dla `config/.env` (`protect-env-secrets.ps1`), blokowanie ruchu wychodzącego dla DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` i publicznych adresów IP DoH na porcie `443`, polityki anty-DoH i WebRTC dla Chrome/Edge/Brave/Firefox, programy uruchamiające odporne na przejęcie `PATH` oraz utwardzone kontenery Docker (`USER tor`, `cap_drop: ALL`, `read_only`).
- **Chroniący prywatność AI Sentinel i Decoy**: wywołania API Gemini tunelowane przez Tor SOCKS5 (`AI_USE_TOR=1`, fail-closed), pamięć podręczna domen wyłącznie z HMAC (`data/checked_domains.json`), kwarantanna ograniczona przez TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), audytor zewnętrznych list filtrów (`audit-filter-lists.ps1`) oraz generator ruchu pozorowanego z trójkątnym rozkładem opóźnień CSPRNG (`crypto.randomInt`).
- **Zweryfikowany łańcuch dostaw**: wszystkie akcje GitHub Actions przypięte niezmiennym skrótem commita SHA, kryptograficzne atestacje SLSA Provenance dla wydań, skanowanie **CodeQL** dla JS, sprawdzanie kolizji AST `[switch]`, walidator Mermaid w CI oraz zestaw **28 testów**.

---

## Architektura ewolucyjna w kierunku 5.0.0

```mermaid
flowchart LR
    V22["v2.2.1<br/>Rdzeń DNS+Tor+DPAPI<br/>(Obecnie)"] --> V23["v2.3.0<br/>Punkt końcowy Windows +<br/>Obserwowalność Loopback"]
    V23 --> V24["v2.4.0<br/>Zweryfikowany łańcuch dostaw +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Parytet Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Quantum"]
    V35 --> V40["v4.0.0<br/>Killswitch jądra WFP +<br/>Czas Tor + Anty-forensics"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Brama Hyper-V Whonix"]
```

---

## Podsumowanie wersji do 5.0.0

| Wersja | Główny filar | Kluczowy cel |
|---|---|---|
| **2.3.0** | Utwardzanie punktu końcowego Windows i widoczność bez telemetrii | Blokada SMHNR, monitorowanie `hosts`/proxy/zdarzeń zapory, tryb Captive Portal, panel loopback, Pester |
| **2.4.0** | Zweryfikowany łańcuch dostaw i testy adwersarialne | CycloneDX SBOM, OpenSSF Scorecard, pliki binarne GPG/SHA, fuzzing DNS, Sandbox CI |
| **3.0.0** | Natywny parytet Linux/Router i zasada najmniejszych uprawnień | Jednostki `systemd`, brama OpenWrt/VLAN, konta `NT SERVICE`, `AllSigned`, manifest HMAC |
| **3.5.0** | Rozproszona anonimowość DNS i kryptografia postkwantowa | Sharding między wieloma resolverami, ODoH RFC 9230, przypinanie SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch na poziomie jądra (WFP) i pełna ochrona antyforensyczna hosta | Ruch wychodzący `default-deny` w jądrze, synchronizacja czasu Tor/NTS, brak `hiberfil.sys`/NCSI, losowanie MAC |
| **5.0.0** | Maksymalna autonomiczna, kompartmentalizowana forteca | **Arti** (Rust) + `vanguards`, maszyna wirtualna bramy Tor Hyper-V w stylu Whonix, tryb amnezyjny wyłącznie w RAM, Linux eBPF, w 100% lokalne AI |

---

## 2.3.0 — Utwardzanie punktu końcowego Windows i obserwowalność bez telemetrii (minor)

Zamyka natywne wycieki systemu Windows wokół warstwy DNS i udostępnia w 100% lokalną widoczność bez wychodzącej telemetrii.

- [ ] **Wyłączenie funkcji Windows *Smart Multi-Homed Name Resolution (SMHNR)* i dewolucji DNS** w `scripts/harden-network-protocols.ps1`: wymuszenie `DisableSmartNameResolution = 1` i `UseDomainNameDevolution = 0` z pełnym wycofaniem `-Undo`, zatrzymujące równoległe zapytania poza pasmem przez karty Wi-Fi/Ethernet/VPN/Hyper-V.
- [ ] **Monitorowanie anty-hijack dla `hosts`, systemowego proxy/PAC oraz zdarzeń zapory w czasie rzeczywistym**:
  - Obserwowanie `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) oraz `WinHttpSettings` pod kątem cichej manipulacji poza AdGuard Home.
  - Subskrybent dziennika zdarzeń (`4946`/`4947`/`4948` oraz zdarzenia stanu usług) przywracający mechanizmy ochrony przed wyciekami w ciągu kilku sekund, zamiast czekać do 10 minut na zadanie strażnika.
- [ ] **Czasowy tryb Captive Portal (`scripts/captive-portal.ps1 -Minutes 5`)**: bezpieczne tymczasowe obejście do logowania w sieciach Wi-Fi w hotelach/na lotniskach z obowiązkowym twardym timerem automatycznej blokady (niemożliwym do zostawienia otwartym) oraz czystym opróżnieniem gniazd/pamięci podręcznej przy ponownym uzbrojeniu.
- [ ] **Obserwowalność wyłącznie na interfejsie loopback (`127.0.0.1` ściśle)**:
  - `scripts/fortress-status.ps1` (`npm run status`): natychmiastowy podgląd stanu opóźnień `53`/`5336`/`9050`, stanu sekretów DPAPI, stanu zapory profilu, podsumowania kwarantanny AI i audytu list filtrów.
  - Statyczny panel HTML+JSON oraz opcjonalny eksporter loopback Prometheus (`METRICS_PORT` powiązany ściśle z `127.0.0.1`).
- [ ] **Zestaw testów Pester i idempotentność instalatora**: zautomatyzowane testy CI dla `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor`/`privacy`), `-DryRun` oraz kolejnych uruchomień `install_fortress.ps1` weryfikujących brak duplikatów zadań i reguł.

**Kryteria wyjścia (2.3.0):** SMHNR oraz proxy/hosts zweryfikowane w `test_fortress.ps1` (**32/32**), przetestowane automatyczne ponowne uzbrojenie `captive-portal.ps1`, panel i metryki powiązane wyłącznie z `127.0.0.1` oraz zestaw Pester na zielono w CI (`windows-latest`).

---

## 2.4.0 — Zweryfikowany łańcuch dostaw, fuzzing i integracja z Sandboxem (minor)

Rozszerza zaufanie do pochodzenia plików binarnych stron trzecich poprzez deterministyczne pakowanie i ciągły fuzzing adwersarialny.

- [ ] **Kryptograficzny bootstrapper plików binarnych (`scripts/bootstrap-binaries.ps1`)**: zautomatyzowana weryfikacja **podpisu GPG projektu Tor** (Tor Expert Bundle), weryfikacja **Node.js `SHASUMS256.txt.sig`** oraz przypięte podpisane skróty dla AdGuard Home, Unbound i GoodbyeDPI (fail-closed przy jakiejkolwiek niezgodności).
- [ ] **CycloneDX SBOM + deterministyczne powtarzalne kompilacje**: generowanie `fortress-vX.Y.Z.sbom.json` w `release.yml`, tworzenie deterministycznych archiwów ZIP ze znormalizowanymi znacznikami czasu (`SOURCE_DATE_EPOCH`) i kanonicznym porządkiem oraz publikacja z atestacjami SLSA Provenance.
- [ ] **OpenSSF Scorecard + podpisane commity/tagi**: integracja Scorecard w CI (cel `>= 8.5`), wymuszenie przepływu pracy z podpisanymi tagami/commitami Git i regułami ochrony gałęzi `main`.
- [ ] **Fuzzer parsera DNS i dopełnienia RFC 8467**: ciągły zestaw testów fuzzingowych (`fuzz-dns.js`) obciążający `doh-tor-bridge.js` zniekształconymi nagłówkami DNS, cyklicznymi wskaźnikami kompresji, długościami brzegowymi i uszkodzonymi ramkami SOCKS5.
- [ ] **Integracja end-to-end Windows Sandbox (`.wsb`) / maszyny wirtualnej CI + formalny STRIDE/LINDDUN**:
  - Powtarzalna piaskownica `.wsb` wykonująca *instalację → `test_fortress.ps1` → deinstalację → sprawdzenie czystego stanu*.
  - Rozbudowa [docs/THREAT-MODEL.en.md](THREAT-MODEL.pl.md) o formalną macierz **STRIDE / LINDDUN** łączącą każde zagrożenie z jego identyfikatorem automatycznego testu.

**Kryteria wyjścia (2.4.0):** zero niezweryfikowanych pobrań plików binarnych, powtarzalny ZIP zweryfikowany w CI (`zip1.sha256 == zip2.sha256`), `npm run test:fuzz` bez awarii oraz podpisany SBOM dołączony do wydań (Releases).

---

## 3.0.0 — Natywny parytet Linux, zasada najmniejszych uprawnień i podpisywanie kodu (major)

Przekształca fortecę w platformę wielosystemową ze ścisłą separacją uprawnień i wymuszonym podpisywaniem wykonywanych skryptów.

- [ ] **Natywny parytet Linux (`systemd`, bez wymogu Docker)**:
  - Jednostki w piaskownicy (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) dla `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` oraz `fortress-decoy`.
  - Natywny arbitraż `systemd-resolved` (`DNSStubListener=no`) oraz ścisła integracja z `scripts/linux/nftables-fortress.sh` (`--tor-uid` i `--unbound-uid`).
- [ ] **Profil Brama LAN / OpenWrt / Raspberry Pi**:
  - Wdrożenie brzegowej zapory DNS dla sieci domowych/biurowych: przezroczysty `DNAT` na porcie `53` w sieciach VLAN gościnnych/IoT/głównych, aby zamknięte urządzenia (Smart TV, telefony, konsole) nie mogły omijać filtrowania.
- [ ] **Wirtualne konta usługowe Windows (`NT SERVICE\...`)**: przeniesienie mostka DoH, Decoy i AI Sentinel z tokenów `SYSTEM`/użytkownika interaktywnego do ściśle ograniczonych identyfikatorów SID usług z listami ACL o najmniejszych uprawnieniach na `data\` i `logs\`.
- [ ] **Wykonywanie `AllSigned` + manifest podpisany HMAC-DPAPI**:
  - Udostępnienie lokalnego certyfikatu do podpisywania kodu (`New-FortressSigningCert` z nieeksportowalnym kluczem prywatnym DPAPI/TPM) do podpisywania wdrożonych plików `.ps1` i zastąpienia `-ExecutionPolicy Bypass` przez `-ExecutionPolicy AllSigned` we wszystkich zaplanowanych zadaniach.
  - Uwierzytelnianie `fortress.manifest.json` za pomocą klucza **HMAC-SHA256 chronionego przez DPAPI**, aby nawet oportunistyczny proces administratora nie mógł niezauważenie ponownie obliczyć skrótów zmodyfikowanych skryptów.
- [ ] **Ujednolicony deklaratywny schemat v3**: wersjonowany kontrakt `fortress.config.json` umożliwiający bezstratne aktualizacje w systemach Windows i Linux.

**Kryteria wyjścia (3.0.0):** demony pomocnicze nigdy nie działają niepotrzebnie jako `SYSTEM`, zero niepodpisanych zadań `.ps1` w Harmonogramie zadań Windows, zweryfikowane wdrożenia Linux/OpenWrt oraz bezstratna migracja z `2.x`.

---

## 3.5.0 — Rozproszona anonimowość DNS, ODoH i kryptografia postkwantowa (minor)

Eliminuje pojedynczego obserwatora po stronie upstream i chroni sesje DoH przed przyszłym deszyfrowaniem kwantowym.

- [ ] **Deterministyczny sharding między wieloma resolverami**: spójne dzielenie domen za pomocą HMAC z solą między wiele niezależnych jurysdykcji (Quad9 Szwajcaria, Mullvad Szwecja, DNS.SB Niemcy, Wikimedia, AdGuard, LibreDNS) przez rozłączne obwody Tor, tak aby **żaden pojedynczy dostawca DoH** nigdy nie zobaczył pełnego profilu przeglądania.
- [ ] **Oblivious DoH (ODoH — RFC 9230) przez Tor**: zapytania DNS szyfrowane end-to-end za pomocą HPKE wewnątrz `doh-tor-bridge.js`, trasowane przez oddzielne serwery przekaźnikowe i docelowe ODoH (przekaźnik widzi jedynie węzeł wyjściowy Tor bez treści zapytania; cel widzi jedynie zapytanie bez powiązania z nadawcą lub obwodem).
- [ ] **Kryptograficzne przypinanie SPKI + hybrydowy postkwantowy TLS (`X25519MLKEM768`)**:
  - Przypinanie głównego i zapasowego skrótu SHA-256 SPKI na każdy upstream w celu powstrzymania fałszywych urzędów certyfikacji (CA) lub skompromitowanych węzłów wyjściowych Tor.
  - Preferowanie hybrydowej postkwantowej wymiany kluczy wszędzie tam, gdzie jest obsługiwana przez Node/OpenSSL, przeciwko atakom typu *„zbierz teraz, odszyfruj później”*.
- [ ] **Ochrona anty-rebinding na poziomie mostka + rozprzężona pamięć podręczna TTL z jitterem**: odrzucanie prywatnych adresów IP RFC1918/ULA zwracanych dla domen publicznych nawet w trybie `tor` oraz wygładzanie czasów optymistycznego odświeżania pamięci podręcznej w warstwie mostka.
- [ ] **Realistyczny Decoy 2. generacji**: dobowe krzywe aktywności, realistyczne serie ruchu (*domena strony + rzeczywiste podzasoby CDN*) oraz kryptograficzne inicjowanie PRNG dla każdej instalacji, aby każdy węzeł fortecy emitował unikalną sygnaturę ruchu.

**Kryteria wyjścia (3.5.0):** zautomatyzowane testy RFC 9230 ODoH oraz testy negatywne przypinania SPKI, zweryfikowana ochrona anty-rebinding w mostku i sharding między wieloma dostawcami z zerową widocznością dla pojedynczego dostawcy.

---

## 4.0.0 — Izolacja sieciowa w jądrze (WFP), czas Tor i ochrona antyforensyczna (major)

Zamyka cały stos sieciowy wewnątrz jądra systemu Windows oraz eliminuje kanały boczne i wektory trwałości śladów kryminalistycznych.

- [ ] **Killswitch Windows Filtering Platform (WFP) na poziomie jądra**:
  - Odwracalna, opcjonalna polityka wychodząca WFP **`default-deny`**: odrzuca cały ruch wychodzący poza loopback z wyjątkiem `tor.exe` (lub jawnie ograniczonego `Unbound` w `privacy`), ruchu DNS na loopback (`53`) oraz jawnej listy dozwolonych podpisanych aplikacji.
  - Zapobiega ucieczce przeglądarek, telemetrii lub złośliwego oprogramowania przez literały IP, wbudowane serwery proxy lub niestandardowe porty DoH.
- [ ] **Anonimowa synchronizacja zegara bez wycieków (`sdwdate` / NTS przez Tor)**:
  - Wyłączenie otwartej synchronizacji `time.windows.com` i wyznaczanie zaufanego czasu (kluczowego dla Tor/TLS/DNSSEC) na podstawie mediany nagłówków HTTPS `Date` w rozłącznych obwodach Tor lub uwierzytelnionego **Network Time Security (NTS)**.
- [ ] **Tłumienie telemetrii NCSI i pełna ochrona antyforensyczna hosta**:
  - Przełączenie sond Windows **NCSI** (`msftconnecttest.com`) w tryb pasywny/lokalny, aby karty sieciowe nigdy nie wysyłały sygnałów przy połączeniu.
  - Wyłączenie hibernacji (`hiberfil.sys` zawiera zrzuty pamięci RAM, w tym `querylog` w pamięci), włączenie `ClearPageFileAtShutdown = 1`, weryfikacja statusu BitLocker TPM+PIN oraz weryfikacja **losowania adresów MAC Wi-Fi** per SSID w zestawie testów.
- [ ] **Kontrola WebRTC / QUIC dla poszczególnych procesów i opcjonalny wewnętrzny serwer DoT/DoH**: szczegółowe zabezpieczenia przed wyciekami WebRTC/QUIC oraz opcjonalny lokalny punkt końcowy DoT (`853`) / DoH (`443`) podpisany przez lokalne CA dla nowoczesnych klientów mobilnych w sieci LAN.

**Kryteria wyjścia (4.0.0):** przechwytywanie pakietów na fizycznej karcie NIC dowodzi zera otwartych ramek DNS, NTP lub NCSI poza siecią Tor przy włączonym WFP; zweryfikowany brak `hiberfil.sys` i artefaktów kryminalistycznych na dysku.

---

## 5.0.0 — Maksymalna autonomiczna forteca: Arti (Rust), Vanguards i brama Hyper-V w stylu Whonix (major)

Kulminacja architektoniczna zaprojektowana tak, aby wytrzymać nawet kompromitację przestrzeni użytkownika na stacji roboczej hosta, łącząca bezpieczeństwo pamięci, fizyczną/wirtualną kompartmentalizację i zerową zależność od chmury.

- [ ] **Silnik Tor nowej generacji w Rust (`Arti`) + `vanguards`**:
  - Modularna migracja z napisanego w C `tor.exe` do bezpiecznego pamięciowo demona **Arti** w języku Rust od projektu Tor z natywną izolacją strumieni oraz obroną warstwy obwodów `vanguards` przed odkrywaniem strażników i atakami czasowymi typu Sybil.
- [ ] **Kompartmentalizowana brama Tor Hyper-V / WSL2 (`Fortress-Gateway VM`, model Whonix)**:
  - Zautomatyzowana brama linuksowa mikro-VM izolująca Tor/Arti + `nftables` + AdGuard Home + mostek DoH/ODoH.
  - Stacja robocza Windows łączy się wyłącznie z wewnętrznym przełącznikiem wirtualnym bez **żadnej fizycznej trasy karty NIC do Internetu**: nawet jeśli złośliwe oprogramowanie lub skompromitowana przeglądarka ominie lokalne mechanizmy kontroli Windows, fizycznie nie posiada żadnej ścieżki sieciowej omijającej maszynę wirtualną bramy Tor.
- [ ] **Efemeryczny profil amnezyjny wyłącznie w pamięci RAM (`Amnesic Profile`)**:
  - Uruchamia pamięci podręczne, `checked_domains`, `ai_quarantine`, konfigurację środowiska uruchomieniowego i dzienniki całkowicie wewnątrz zaszyfrowanego wolumenu RAMDisk z **zerową liczbą zapisów na SSD/NVMe** oraz kryptograficznym zerowaniem kluczy przy zamykaniu.
- [ ] **Wymuszanie Linux eBPF / LSM + lokalny AI Sentinel bez chmury**:
  - Filtry jądra `eBPF` per-cgroup/UID blokujące ukrytą eksfiltrację DNS/DoH/ICMP w systemie Linux nawet ze skompromitowanych binarnych programów użytkownika.
  - W pełni działający offline silnik DGA i sygnalizowania C2 wykonujący skwantowane wnioskowanie lokalne (ONNX / Ollama loopback < 300 MB RAM) z zerową transmisją zewnętrznych metadanych lub skrótów.
- [ ] **Kompleksowy zestaw certyfikacyjny v5.0 (ponad 60 testów + audyt zewnętrzny)**:
  - Audyt na żywo end-to-end obejmujący izolację Hyper-V, politykę jądra WFP, Arti/vanguards, ODoH, przypinanie SPKI, losowanie MAC, synchronizację czasu Tor, brak zapisów na dysku oraz integralność `AllSigned` + HMAC.

**Kryteria wyjścia (5.0.0):** powtarzalna odporność na obejście względem nieuprzywilejowanych procesów hosta i skompromitowanych przeglądarek w izolacji Hyper-V + WFP; weryfikacja braku zapisów na dysku w trybie amnezyjnym; zero zewnętrznych wywołań otwartym tekstem ani obowiązkowych wywołań chmurowych; zestaw **60/60** na zielono w systemach Windows i Linux.

---

## Pomysły ocenione i odrzucone (lub ściśle ograniczone)

- **Bezwarunkowe globalne blokowanie `443/UDP` (całego ruchu QUIC)**: psuje działanie YouTube, HTTP/3 i legalnych wideokonferencji. Od wersji `2.2.x` **`443/UDP` jest blokowane wyłącznie dla znanych publicznych adresów IP DoH** obok `853/UDP` (DoQ); polityka QUIC per aplikacja pojawi się w `4.0.0`.
- **Podwójny komercyjny VPN na Torze bez kompartmentalizacji**: zwiększa opóźnienia i wprowadza scentralizowany punkt zaufania bez poprawy anonimowości względem 3-skokowych obwodów Tor.
- **Modyfikowanie chronionych mapowań systemowych bibliotek DLL systemu Windows (`ServiceDll` / `ipnathlp.dll.disabled`)**: narusza [SECURITY.en.md](../SECURITY.en.md) i psuje się przy aktualizacjach Windows Update. Arbitraż portu `53` korzysta ściśle z natywnych ustawień DNS `SharedAccess` (`IcsDnsEnabled = 0`) lub z kompartmentalizacji WFP/Hyper-V.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
