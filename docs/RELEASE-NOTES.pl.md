# Fortress DNS — informacje o wydaniu

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Ten plik zasila treść wydania (`body_path` w
> `.github/workflows/release.yml`). Jest utrzymywany **bez numeru wersji**:
> przepływ pracy oblicza `# Fortress DNS <tag>` i dopisuje go na początku, więc
> nowe wydanie nigdy nie dziedziczy poprzedniego numeru.

Podstawa `2.2.2` oraz poprawka **`2.2.3`**: natywna pasywna integracja **Snort 2.9.x Win64 IDS** (`scripts/setup-snort.ps1`, 27 reguł w `config/local.rules`, obserwator powiadomień DPAPI/Tor `snort-notify.ps1`, rotacja logów `snort-logrotate.ps1`, monitoring `watchdog.ps1`, 1-kliknięciowy `COMPROBAR_SNORT.cmd` i wycofanie zmian `revert_snort.ps1`).

## 2.2.3 — Natywny Snort 2.9.x Win64 IDS w systemie Windows 11

- **Zautomatyzowana konfiguracja i sparametryzowane reguły (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: pasywne przechwytywanie na fizycznym adapterze LAN przez Npcap współistniejące z `WinDivert` (GoodbyeDPI), z 27 regułami (`SID 1000001`–`1000081`) obejmującymi monitorowane domeny, ICMP, skanowania Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, wycieki DNS/DoT, mDNS/LLMNR/NBT-NS oraz WPAD.
- **Trwałość, alerty i operacje (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: usługa NSSM `SnortIDS`, powiadomienia push `ntfy` szyfrowane przez DPAPI i kierowane przez Tor SOCKS5 z ograniczaniem częstotliwości i oczyszczaniem adresów IP, automatyczna rotacja `alert.ids`, weryfikacja jednym kliknięciem oraz czyste wycofanie zmian.

## 2.2.2 — Zweryfikowany AdGuard Home v1.0.0 i czysty test Failsafe

- **Oficjalne wdrożenie AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: automatycznie instaluje lub aktualizuje `AdGuardHome.exe` do wersji `v1.0.0` z weryfikacją SHA-256, walidacją `--check-config` oraz wycofaniem zmian bez naruszania `AdGuardHome.yaml` ani `.env`, a także podnosi wersję w Dockerze do `adguard/adguardhome:v1.0.0`.
- **Poprawka testu 14 zaplanowanego zadania Failsafe**: rejestruje `-AtStartup` + `-RepetitionDuration`, uruchamia `AdGuardHome_Fortress_Failsafe` podczas instalacji i obsługuje kod `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) w `scripts/test_fortress.ps1`, dzięki czemu świeże instalacje przechodzą `28/28`.

## 2.2.1 — Kompleksowe poprawki błędów i mapa drogowa 5.0.0

- **Działający profil `privacy` / Unbound**: automatyczna koordynacja zapory dla poszczególnych profili w skryptach Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) oraz obsługa `--unbound-uid` w systemie Linux (`nftables-fortress.sh`).
- **Utwardzanie AdGuard / Unbound / Tor / Brave**: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, w Unbound `private-address:` przeciw rebindingowi + `deny-any: yes`, w Torze `NumEntryGuards 1` + `MaxCircuitDirtiness 600` oraz korporacyjne zasady DoH/WebRTC dla **Brave**.
- **Strażnik AI i wabik (*Decoy*)**: `checked_domains.json` wyłącznie z HMAC i 24-godzinnym TTL (zero historii domen w postaci jawnego tekstu), wygasająca kwarantanna (`ai_quarantine.json`, `--list-blocked`, `--unblock`), `scripts/audit-filter-lists.ps1` oraz taktowanie wabika przez `crypto.randomInt`.
- **Programy uruchamiające i Docker**: usunięto niebezpieczne awaryjne odwołanie do gołego `PATH` ze skryptów `.cmd`/`.vbs`; Docker działa jako `USER tor` z `cap_drop: ALL`, `read_only`, `no-new-privileges` i przypiętym obrazem `adguard/adguardhome:v0.107.80`.
- **Dokumentacja i mapa drogowa**: `SECURITY.md` w całości po hiszpańsku, `.gitattributes`, oczyszczona GitHub Wiki bez `ipnathlp.dll.disabled` oraz nowy plik [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.pl.md) zastępujący starsze pliki mapy drogowej.

## 2.2.0 — Utwardzanie kryptograficzne, prywatność DoH/Tor i łańcuch dostaw

- **Mostek DoH/Tor (`scripts/doh-tor-bridge.js`)**: usuwa statyczny `User-Agent`,
  dodaje 128-bajtowe dopełnienie RFC 8467 EDNS0 Padding (`--padding-block`) oraz
  rotuje poświadczenia RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **Chroniony `ControlPort 9051` (`config/torrc.template`, `tor-bridges.ps1`,
  `watchdog.ps1`)**: domyślnie włączone `CookieAuthentication 1` z
  automatycznym uwierzytelnianiem ciasteczkiem/hasłem przez
  `Get-FortressTorAuthCommand`.
- **Blokowanie ominięć DoQ / adresów IP DoH (`install_fortress.ps1`,
  `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
  `uninstall_fortress.ps1`, `nftables-fortress.sh`)**: blokuje `853/UDP` oraz
  bezpośredni ruch TCP/UDP `443` do znanych adresów IP publicznych resolverów DoH.
- **Sekrety `.env` DPAPI (`scripts/protect-env-secrets.ps1`) i AI kierowane przez Tor
  (`scripts/ai_dns_guard.js`)**: ochrona w spoczynku przez `DPAPI:<base64>`
  (`LocalMachine`) oraz tunelowanie `AI_USE_TOR=1` w trybie *fail-closed* dla
  wywołań API Gemini.
- **Integralność Authenticode (`scripts/integrity-check.ps1`) i łańcuch dostaw CI**:
  kontrole SHA-256 + Authenticode na krytycznych plikach binarnych, GitHub
  Actions przypięte przez SHA, analiza JS **CodeQL**, atestacje wydania
  **SLSA Provenance** oraz walidacja diagramów Mermaid w CI.
- **Zestaw 28 testów**: dodaje test 28 (uwierzytelnianie `ControlPort` oraz
  reguły `DOQ_853` / `DOH_IPs`).

## 2.1.0 — Utwardzanie sieci i Tora

- **Wspomagane mostki Tor (`scripts/tor-bridges.ps1`)**: inspekcja rozruchu
  przez `ControlPort 9051` (`-EnsureControl`) i utrwalanie `firstFailureAt`;
  stosuje `snowflake` lub `obfs4` dopiero po `tor.exe --verify-config` z
  wycofaniem przez `-Undo`.
- **Zweryfikowana rotacja serwerów nadrzędnych (`scripts/rotate-upstream.ps1`)**:
  opcjonalna (`UPSTREAM_ROTATION=1`, codzienne zadanie
  `AdGuardHome_Fortress_UpstreamRotate` o 04:00), sondowanie DNSSEC (`AD`),
  ścisłe niezmienniki YAML, `--check-config` i automatyczne wycofanie w razie
  awarii portu 53.
- **Opcjonalne alerty zewnętrzne (`scripts/fortress-alerts.ps1`)**: `ntfy`
  (`https://` lub loopback) oraz Telegram (TLS 1.2+), wysyłające wyłącznie
  host/poziom/kod/czas UTC, bez danych zapytań i z ograniczaniem częstotliwości
  `ALERT_MIN_INTERVAL`.
- **Ochrona przed wyciekami w Linuksie (`scripts/linux/nftables-fortress.sh`)**:
  odizolowana tabela `inet fortress` używająca numerycznego UID Tora
  (`--tor-uid N`), `--dry-run` oraz `--check`.
- **Zestaw 27 testów**: dodaje testy 24–27 (`privacy`, opcjonalne alerty,
  mostki/węzeł wyjściowy Tor oraz rotacja bez dryfu konfiguracji).

## Poprawka 2.0.6 — poczta opuszcza serwer DNS

- **Wycofano kanał e-mail:** usunięto `alert-email.ps1`, konfigurację SMTP oraz
  wiadomości `.eml`. Poczta to osobne zagadnienie; analizator zapisuje swoje
  alerty w `data/analyzer-events.jsonl` i `analyzer.log`.
- **Analizator:** znika `-NoEmail`; testy, naprawy i stan JSON pozostają bez
  zmian.
- **Zestaw testów:** nadal 23 testy.

## Poprawka 2.0.5 — analizator i prywatna poczta e-mail

- **Analizator czasu rzeczywistego:** zadanie `AdGuardHome_Fortress_Analyzer` co
  minutę; stan `data/analyzer-state.json`, zdarzenia `data/analyzer-events.jsonl`
  i dziennik `analyzer.log`. Naprawia usługi, DNS, zaporę i serwer nadrzędny;
  restartuje AdGuard po dwóch niepowodzeniach i pozostawia ślad każdej naprawy.
- **Opcjonalny mostek 5336:** wymagany tylko wtedy, gdy deklaruje go YAML.
  Bieżący profil używa DNSPort Tora `127.0.0.1:5350`; uszkodzony starszy mostek
  nie blokuje już watchdoga ani testu 23.
- **Prywatna poczta e-mail:** SMTP TLS z hasłem DPAPI i lokalny plik `.eml` z
  prywatną listą ACL. `config/alert-email.json` jest poza Gitem; bez serwera
  SMTP, nadawcy i odbiorcy nie ma wysyłki zewnętrznej, powstaje tylko lokalna
  wiadomość. Pakiet nie zawiera żadnych poświadczeń ani kont.
- **Zestaw testów:** nadal 23 testy; test 23 akceptuje 5350 lub mostek zależnie
  od skonfigurowanego serwera nadrzędnego.

## Poprawka 2.0.4 — weryfikacja i domknięcie

Pełny zestaw wrócił do wyniku **23/23** w systemie Windows 11. Naprawiono sygnał
życia i ACL watchdoga, dostęp do manifestu, zaległy element NetBIOS oraz testy
mogące dawać fałszywe trafienia. Wszystkie dowody znajdują się w
[`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.pl.md).

- **Końcowy DNS:** `127.0.0.1`. Przetestowano DHCP z otwartymi regułami przeciw
  wyciekom i router `192.168.0.1` odrzucił zapytania; mechanizm awaryjny
  (*failsafe*) utrzymuje `127.0.0.1`, aby nie przerwać połączenia z Internetem.
- **Skrypty:** doraźne łatki skonsolidowano w `repair-system.ps1`;
  `test-dhcp-mode.ps1` pozostaje jako narzędzie diagnostyczne z automatycznym
  przywracaniem.
- **Testy:** zestaw zwraca kod wyjścia 1 w przypadku jakiegokolwiek błędu lub
  ostrzeżenia; zaostrzono testy zewnętrznego nasłuchu, ruchu wyjściowego Tor,
  aktywnego trybu failsafe, skrótów oraz manifestu.

## Najważniejsze funkcje

- **Własny resolver rekurencyjny (Unbound)**: profil `privacy`, który rozwiązuje
  nazwy od korzenia z lokalnym DNSSEC, bez Quad9 ani Cloudflare. Żaden podmiot
  trzeci nie widzi wzorca zapytań. Wymaga pobrania oficjalnego archiwum ZIP
  Unbound i weryfikacji jego SHA256; instalator nie pobiera plików binarnych w
  ciemno.
- **Mostek DoH/Tor**: AdGuard Home komunikuje się z `127.0.0.1:5336`; mostek
  (`doh-tor-bridge.js`) wychodzi przez `127.0.0.1:9050` do Quad9 DoH. Eliminuje
  to wyciek powodowany przez `http_proxy`, które nie obejmuje DNS z dnsproxy.
  Brak bezpośredniego trybu zapasowego; jeśli mostek padnie, DNS przestaje
  działać w trybie *fail-closed*.
- **Przełączalne profile DNS**: `tor` (domyślny), `speed`, `censorship` i
  `privacy`. Blok `FORTRESS-UPSTREAM` jest przepisywany z kopią zapasową,
  walidacją `--check-config` i automatycznym wycofaniem zmian. Starsze pliki YAML
  bez znaczników są migrowane z zachowaniem filtrów, użytkowników i pozostałych
  kluczy.
- **Warstwa przeciw manipulacjom**: ACL tylko do odczytu, automatyczne
  odzyskiwanie usług, watchdog powtarzany co 5 minut, strażnik co 10 minut,
  reguły przychodzące dla panelu/SOCKS/control/DNSPort/Unbound oraz manifest
  SHA256 z przywracaniem skryptów.
- **Prywatność przeglądarki**: Firefox z jednolitym odciskiem palca (strefa
  czasowa UTC, ustawienia regionalne en-US), izolowanymi ciasteczkami i
  wyłączonym WebRTC; Chrome/Edge bez ciasteczek firm trzecich ani bezpośredniego
  WebRTC. Odwracalne.
- **Utwardzone protokoły lokalne**: LLMNR, NetBIOS over TCP/IP, WPAD i SMBv1
  (serwer i klient) wyłączone, z odwracalnym stanem i flagą `-Undo`. Zamyka to
  zatruwanie nazw i ataki NTLM relay w sieci LAN.
- **Niezawodne wydanie 2.0.2**: `workflow_dispatch` wymaga istniejącego tagu,
  pobiera dokładnie ten tag, odrzuca gałęzie, oblicza tytuł i weryfikuje, czy
  archiwum ZIP zawiera każdy wersjonowany plik. Zadanie CI powtarza to
  porównanie przy każdym wypchnięciu.
- **Zestaw 23 testów**: obejmuje mostek i brak bezpośrednich połączeń DNS z
  AdGuard.

## Instalacja

```powershell
# Z poziomu PowerShell uruchomionego jako administrator
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Profil rekurencyjny (opcjonalny, zalecany, jeśli prywatność jest priorytetem):

```powershell
# 1. Pobierz oficjalne archiwum ZIP Unbound dla Windows i oblicz jego skrót
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Wdróż resolver (tylko loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Włącz profil i uruchom ponownie AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Aby wrócić do profilu DoH-przez-Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Aktualizacja z wersji 2.0.1 / 2.0.2 / 2.0.3

1. Skopiuj `config/.env` (nie zgub go).
2. Uruchom instalator; zachowuje on istniejący `AdGuardHome.yaml`, chyba że użyto `-Force`.
3. Dodaj `DNS_PROFILE=tor` do swojego `.env` (lub pozwól profilowi go zapisać).
   Instalator automatycznie migruje blok DNS i rejestruje mostek.
4. Uruchom `scripts\protect-fortress.ps1`, aby zastosować ACL, strażnika i
   manifest integralności.
5. Uruchom ponownie komputer i zweryfikuj zestawem 23 testów.
6. Jeśli aktualizujesz z wersji 2.0.2 lub 2.0.3, uruchom
   `scripts\harden-network-protocols.ps1` oraz `scripts\repair-system.ps1`
   (instalator kopiuje i stosuje utwardzanie automatycznie).
7. Uruchom ponownie komputer, aby sfinalizować zmiany NetBIOS/SMBv1; uruchom
   zestaw testów ponownie i wymagaj kodu wyjścia 0 przy wyniku 23/23.

## Weryfikacja pakietu

Archiwum ZIP jest generowane za pomocą `git archive`, a przepływ pracy porównuje
je z `git ls-tree -r --name-only <tag>`: jeśli brakuje pliku lub jest dodatkowy
plik, wydanie kończy się błędem. Zweryfikuj jego integralność:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Historia pakietowania

- **2.0.6** — prywatna poczta wycofana z projektu DNS; analizator i zestaw 23/23
  bez zmian funkcjonalnych.
- **2.0.5** — analizator czasu rzeczywistego, prywatna poczta SMTP/DPAPI z
  lokalnym `.eml`, opcjonalny mostek 5336 i test 23 dostosowany do serwera
  nadrzędnego 5350.
- **2.0.4** — pełna weryfikacja 23/23, ACL/heartbeat, manifest, NetBIOS i ścisłe
  testy; skonsolidowana naprawa. Końcowy DNS `127.0.0.1` zatwierdzony po
  potwierdzeniu, że router odrzuca DHCP-DNS.
- **2.0.3** — poprawka bezpieczeństwa dla protokołów lokalnych (LLMNR, NetBIOS,
  WPAD i SMBv1) oraz mostek DoH/Tor zamykający wyciek DNS z dnsproxy, z testami
  22 i 23 w zestawie.
- **2.0.2** — wydanie ręczne walidowane po tagu, obliczana treść, archiwum ZIP
  porównane z wersjonowanym drzewem i domknięty dług techniczny z 2.0.1 (poza
  usunięciem `v2.0.0`, co wymaga uprawnień do repozytorium).
- **2.0.1** — archiwum ZIP dla 2.0.0 wyszło niekompletne (50 z 62 plików),
  ponieważ przepływ pracy kopiował katalogi z ręcznej listy. Teraz używa
  `git archive`.
- **2.0.0** — pierwsze wydanie z mechanizmem failsafe, `AI_MODE` i profilem
  Docker.

---

## Aktualizacja v2.2.9

To tłumaczenie opiera się na wersji 2.2.3 z lokalnej kopii zapasowej. Zmiany 2.2.4–2.2.9 (instalator z weryfikacją SHA-256/Authenticode, powiadomienia Snort fail-closed przez Tor, tolerancyjny failsafe DNS, 55 reguł Snort i 12 języków) opisano w [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
