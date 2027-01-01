# Forteca DNS - notatki do wersji

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Ten plik karmi ciało wydania (`body_path` at
> `.github/workflows/release.yml`). **pozostaje bez** numer wersji: oraz
> workflow oblicza `# Fortaleza DNS <tag>` i umieszcza go wcześniej, więc wydanie
> nowy nigdy nie dziedziczy liczby poprzedniego.

Baza `2.2.2` → `2.3.0` rozwinięta w wersji **`3.0.0`** w zunifikowaną platformę **Prywatności DNS, Obejścia Cenzury, w 100% Lokalnego AI/XDR i Brzegowego NIDS**: `INSTALAR-TODO.cmd` pobiera AdGuard Home, Tor oraz GoodbyeDPI z weryfikacją SHA-256 + Authenticode, konfiguruje panel przez API bez ujawniania haseł w CLI oraz integruje Snort IDS (76 reguł) i Fortress XDR Local v4.5.2.

## 3.0.0 — Forteca DNS + Fortress XDR Local v4.5.2 + Snort 76 reguł + CI CodeQL v4

- **Fortress XDR Local v4.5.2 (`fortress-xdr/`):** silnik XDR loopback (`127.0.0.1:18443`, Bearer 256-bit) z 4 modelami ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), weryfikacją SHA-256 fail-closed, 400 regułami Sigma, leniwym YARA (TTL 120 s), natywnym czytnikiem **Sysmon `wevtapi.dll`**, **strumieniowym JA4 (`tshark`)**, detektorem **DNS Bypass** (Sysmon 3 vs 22 + pamięć podręczna `Dnscache`), **Memscan RWX** HVCI, **Grafem Czasowym** anty-FP oraz **LLM 8B na żądanie** (`Foundation-Sec-8B` + Adwokat Diabła) z czyszczeniem osieroconych procesów i **0 MiB VRAM w spoczynku**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 sygnałów lokalnych (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlista (`ai_dns_feedback.js`), triaż (`ai-fortress-triage.ps1`) oraz mostek do Fortress XDR z domyślną prywatnością HMAC.
- **Snort IDS rozszerzony do 76 reguł (`SID 1000001`–`1000133`):** +20 reguł ASCII zwalidowanych przez `snort -T` (obejście DoH TCP/UDP/SNI, DNS tunneling, wyciek `.onion`, C2 Cobalt Strike/Sliver/IRC, ruch boczny WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI oraz serie NTP) z filtrami `event_filter` w `threshold.append`.
- **Utwardzenie ACL i odporność:** usuwanie rezydualnych jawnych SID (`S-1-5-21-...`) w `Grant-Acl` i `Set-FortressPathAcl`, stopniowany Watchdog v3.1 oraz reaktywna rotacja w `doh-tor-bridge.js`.
- **Jakość, CI i dokumentacja:** **174 testy** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), CI 7/7 na Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, odnowiona dokumentacja w 12 językach, pełna Wiki v3.0.0 oraz **28 zgłoszeń RFC (`#6`–`#33`)** w 5 Kamieniach Milowych (`v3.1` → `v5.0`).

## 2.3.0 — audyt integralny 3–4k: wydanie skonsolidowane

- **Streszczenie**: wydanie 2.3.0 łączy fazy 3, 4 i 4b–4k audytu integralnego (ponad 12 commitów) i publikuje poprawki F-01..F-31: prywatność fail-closed, uprawnienia według zakresów, współbieżność z globalnymi blokadami, wzmocniony Snort, DoH IPv6 w nftables, zweryfikowane wdrożenie i dokumentacja w 12 językach.
- **Naprawione błędy (pogrupowane)**: bezpieczeństwo i prywatność (bez cichego fallbacku, walidacja HTTP 2xx, czyszczenie i izolacja SOCKS); failsafe i blokady (fail-closed, globalne mutexy, oddzielny watchdog i analizator); ACL i wdrożenie (ścisła ACL, `$LASTEXITCODE`, `verify_snort.ps1` i `uninstall_fortress.ps1` kopiowane przez `install_fortress.ps1` i `setup-snort.ps1`); Snort (threshold, mutex, dopracowane reguły i fałszywy `2147946720` ignorowany tylko przy działającym watcherze); jakość (CI, PSSA z 0 blokerami, i18n anti-stub i walidatory).
- **Istotne zmiany zachowania**: failsafe fail-closed domyślnie (`FAILSAFE_ALLOW_FAILOPEN=1` dla trybu awaryjnego); ACL `C:\Snort` według zakresów; blokady `Global\` bez `Users`; `nftables-fortress.sh` blokuje DoH IPv6 na 443 TCP/UDP; wdrożenie kopiuje `verify_snort.ps1` i `uninstall_fortress.ps1`; PSScriptAnalyzer bez blokerów.
- **Uwagi aktualizacyjne**: host zachowuje wersję 2.2.10 pliku `integrity-check.ps1` i wdrożonych skryptów; następne wdrożenie zsynchronizuje 2.3.0 i wygeneruje manifest na nowo. Nowe pliki: `config/public_suffix_list.dat` i wdrożony `verify_snort.ps1`. Nadal odłożone: F-25 (digesty Docker), F-26 (ryzyka nieodłączne), F-36 (czyszczenie) i 4k-mini-3 (4 drobne obserwacje).

## 2.2.10 - zamknięcie kontroli: Hasło panelu, tymczasowe ACL i pełne tłumaczenia

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` już pisze rzeczywiste hasło (`$panelSecret`), oczyszcza pamięć i pisze tylko po zweryfikowaniu `icacls` Jeśli ACL zawiedzie, wyczyść plik i przerwać.
- **`snort-notify.ps1`**: `.curlcfg` ACL z rzeczywistymi SID (`S-1-5-32-544` zamiast nieistniejących `S-1-5-32-519`), stworzony pusty, opancerzony i zweryfikowany `$LASTEXITCODE` przed napisaniem mandatów `notify.env` Jak również.
- **`lint:ps`**: wyłącza `.git`, `node_modules` oraz `dist` CI dostosowuje parseus, BOM i PSSA z tym samym filtrem.
- **`test_fortress.ps1`**: przerwa końcowa z interaktywnymi egzekucjami oraz `-Pause` parametr.
- **i18N real**: `check-i18n.py` blokuje streszczenia i wymaga parytetu sekcji, długości i wersji. 12 rodzin w pełni przetłumaczone na 12 języków i pełne Wiki na 12 języków.
- **Działanie**: Hashs SHA- 256 100% identyczny między re i `C:\Snort` (`.gitattributes`-set EOL CRLF) Odrzucony i udokumentowany `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 podpisane udokumentowane przeciwko pin v1.0.0 Manifest regrown.

## 2.2.10 - pełna kontrola: Zamknięta prywatność, zweryfikowany instalator i 12 języków

- **Snort powiadamia o nieudanym zamknięciu**: z Tor aktywny nie ma cichego upadku `https-direct` Tylko z `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Retring z `--max-time 8`, obrotowe Socks credilential, 60 's ochłodzenie i `[WARN]` zawsze rysowane.
- **Kontrolowane** instalator: Zestaw SHA- 256 AdGuard Home v1.0.0, Tor 16.0.4 i GoodbyeDPI 0.2.2 Obowiązkowe Authenticode od `AdGuardHome.exe`Sygnatariusz "Fatalna porażka" z kodem 1.
- **Tajemnice poza** CLI: elektroniczne hasła plików z wyłącznym i zniszczone ACL w `finally` Natychmiastowe ograniczenie ACL `PANEL-CREDENCIALES.txt` oraz `.env`.
- **Tolerant**: rzeczywista sonda DNS UDP z 6,5 s timeout, przywracanie i kontrola serwisowa / SOCKS przed otwarciem zasad antyescape.
- **Snort united**: 55 dostrojonych zasad, rotacja dziennika NSSM i `snort-notify.log`, pies / `Snort_Health`, `verify_snort.ps1` i `snort-manager.ps1` dostosowane do `snort-fortress` v1.1.1.g
- **Jakość:** CI z uniwersalnym BOM, blokowanie PSSA, sprawdzanie wersji, linki i i18N 21 rodzin dokumentalnych w 12 językach i zaktualizowane Wiki.

## 2.2.9 - `test_fortress.ps1` podnosi się i przestaje popełniać błędy

- **Badanie autoelewacji (`scripts/test_fortress.ps1`)**: jeśli działa bez zgody administratora, sprawdź rolę (`WindowsPrincipal.IsInRole`) i ponownie uruchomić w wysokie okno z UAC (`Start-Process -Verb RunAs`, `-NoExit` w celu zachowania wydajności). Jeśli UAC jest anulowane, należy podać za pomocą `COMPROBAR.cmd` lub PowerShell jako administrator. Wcześniej, `C:\AdGuardHome`ACL sprowokowało "Odrzucony dostęp" i fałszywe błędy przy kontrolach 14, 16, 20, 21 i 23 (21 / 28), nawet jeśli sprzęt był w porządku.
- **Sprawdź 16 bezpieczniejsze**: podanie `$env:FORTRESS_DIR` (domyślnie `C:\AdGuardHome`) oraz `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` aby uniknąć aborcji za zgodą.
- **Audyt i Changelog**: znaleziono H8 w `AUDITORIA.md` / `AUDITORIA.en.md` oraz udokumentowana korekta `CHANGELOG.md` / `CHANGELOG.en.md`.
- **Sprawdź**: `test_fortress.ps1`**28 / 28**wysokie, `integrity-check.ps1 -Verify`**49 bez zmian** i kopie kolektora i podstawy regenerowane z `integrity-check.ps1 -Create` CI i CodeQL na zielono.

## 2.2.8 - Silniejszy Snort i kompletny menedżer

- **55 lokalnych zasad (`config/local.rules`, `extras/snort/local.rules`)**: 23 nowe zasady (`SID 1000090` - `1000112`) dotyczące siły brutto SSH / RDP, skanowania i powodzi ICMP, zdalnego dostępu z zewnątrz sieci LAN, Telnet / FTP / SMB / RDP / VNC / SSDP do Internetu, portów domofonowych / C2 (`1337, 4444, 4445, 6667, 31337`), dużej eksfiltracji ICMP, czynników użytkowych (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) oraz pobierania `.exe` / `.ps1` / `.bat` przez HTTP.
- **Mniej fałszywie pozytywny**: `HOME_NET` zawiera lokalny multicast `224.0.0.0/4` oraz LAN SSDP / UPnP (`239.255.255.250:1900`) zaprzestać znakowania `1000100`. Nowy `event_filter` filtry dla wszystkich DII.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: 12 menu opcji (status, wpisy, zasady i wyszukiwanie według SID, konfiguracja, weryfikacja, serwis, rotacja, ntfy powiadomienia, integralność, pełne sprawozdanie, zadania i szczegółowa pomoc) i tryb bezpośredni `-Opcion N`.

## 2.2.7 - Monitoring nieszczelności za pomocą przepisów Rev 3

- **`verify_snort.ps1`**: Badanie PROW na `$LOCAL_IP:3389` w Loopback (`SID 1000040`), send `Host: wpad` zamiast `SID 1000071` i sprawdzić `SID 1000072` (`/wpad.dat` at `http_uri`).
- **Zasady ujednolicone (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 zasady w ASCII z `$GATEWAY_IP` zamiast stałego IP routera.

## 2.2.6 - DNS bez cięć w przypadku awarii Tor

- **jest zabezpieczony za pomocą sondy DNS (`scripts/failsafe-dns.ps1`)**: Sprawdź, czy AdGuard Home nie tylko otwiera port 53, ale także rozwiązuje prawdziwe nazwy (UDP 53 do `127.0.0.1`). Jeśli odpowiedź, ale nie rozwiązać (DoH / Most Tor), aktywowany tryb awaryjny z publicznych DNS (`1.1.1.1` / `1.0.0.1`) i zasady antyprzeciekowe wyłączone. Powrót do `127.0.0.1` sam i reaktywuje zasady.
- **Watchdog Restarts Tor, jeśli jego wyjście się nie powiedzie (`scripts/watchdog.ps1`)**: po 2 audytach po wyjściu z Tor jesień (nawet jeśli port 9050 pozostaje otwarty), zresetować `tor` obsługa z 5 minut oczekiwania między ponownym uruchomieniem.

## 2.2.5 - Instalacja dla początkujących

- **Jedno podwójne kliknięcie (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: miotacz z UAC wykonuje 8 kroków, pobierz AdGuard Home, Tor Expert Bundy i GoodbyeDPI z jego oficjalnych stron, zastosowanie twierdzy, zainstalować usługi i sprawdzić wynik. Snort jest opcjonalny i zastanawia się nad końcem. Jeśli brakuje, pokaż przewodnika i nie spudłować.
- **Automatyczne komponenty i referencje (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: idemstrong pobieranie i ekstrakcja komponentów (`-SoloLista`, `-Force`) oraz tworzenie użytkownika i hasło panelu przez `/control/install/configure`, bez przeglądarki.
- **Hasło na zewnątrz** dzienniki: `instalar-todo.log` nie zawiera już hasła Panelu. Pozostaje tylko w `C:\AdGuardHome\PANEL-CREDENCIALES.txt` oraz `config\.env`.
- **`LEEME-PRIMERO.txt`** z 4 etapami instalacyjnymi i `scripts/instalar-snort-opcional.ps1` z `extras/snort/`.

## 2.2.4 - Snort 2.9.x Win64 IDS natywny do systemu Windows 11

- **Parametered Deployment and Rules (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: pasywne wykrywanie w fizycznym NIC poprzez Npcap współistniejące z `WinDivert` (GoodbyeDPI) z 27 zasadami (`SID 1000001` - `1000081`) dla monitorowanych domen, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS i WPAD.
- Trwałość, powiadomienia i działanie **(`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` service, `ntfy` information with DPAPI cipher using Tor SOCKS5 with *rate- limitation* and IP sanitisation, `alert.ids` rotation, 1- click suite and complete reversion.

## 2.2.3 - AdGuard Home v1.0.0 zweryfikowane i bezpieczne zadanie bez fałszywych powiadomień

- **Urzędnik Bootstrap AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: automatycznie pobrać lub zaktualizować `AdGuardHome.exe` do `v1.0.0` sprawdzając jego oficjalny SHA- 256 (z rollback i `--check-config` bez dotykania `AdGuardHome.yaml` oraz `.env`) i zaktualizować obraz Dockera do `adguard/adguardhome:v1.0.0`.
- **Sprawdź 14 (`AdGuardHome_Fortress_Failsafe`)** korekta: dodaje wyzwalacz `-AtStartup` + `-RepetitionDuration`, uruchamia po raz pierwszy podczas instalacji i zarządza `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) w `scripts/test_fortress.ps1`, aby osiągnąć `28/28` w pierwszej instalacji.

## 2.2.2 - Ogólna korekta błędów i plan działania 5.0.0

-  **Profil `privacy` bezkonfliktowa obsługa zapory**: Automatyczne ustawianie profilu w systemie Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) i wsparcie `--unbound-uid` w Linuksie (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` przeciwzbrylania i `deny-any: yes` zasady Unbound, `NumEntryGuards 1` oraz `MaxCircuitDirtiness 600` w polityce Tor i anty-DoH / WebRTC dla**Dzielny** z Chrome / Edge / Firefox.
- **Sentinel AI oraz** Widzący: `data/checked_domains.json` utrzymuje haszcze HMAC z 24-godzinnym TTL (z wyraźnymi domenami), tymczasowa kwarantanna (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), nowy `scripts/audit-filter-lists.ps1` oraz `decoy_dns.js` z `crypto.randomInt`.
- **Wyrzutnie i dokujący**: Odrzucone `PATH` ślepo `.cmd` / `.vbs` Pojemniki na dzbanki `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` oraz `adguard/adguardhome:v0.107.80`.
- Dokumentacja **i plan działania**: Unified Spanish `SECURITY.md`, `.gitattributes`, GitHub 's Wiki bez `ipnathlp.dll.disabled` i nowy [ROADMAP-5.0.0.md](ROADMAP-5.0.0.pl.md) do zastąpienia starych map drogowych.

## 2.2.1 - Powłoka kryptograficzna, DoH / Tor, prywatność i łańcuch dostaw

- **Most DoH / Tor (`scripts/doh-tor-bridge.js`)**: Bez `User-Agent` nagłówek,
*EDNS0 bruk* w 128 blokach bajtów (`--padding-block`, RFC 8467) oraz
RFC 1929 okresowa rotacja (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * * `ControlPort 9051` chroniony (`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1`) * *: `CookieAuthentication 1` domyślnie z obsługą
Automatyczne pliki cookie / hasło za pomocą `Get-FortressTorAuthCommand`.
- * * Blokada antybypass DoQ / IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh`) * *: `853/UDP` oraz
`443` TCP / UDP bezpośrednio do znanej publicznej rozdzielczości DoH.
- * * `.env` z DPAPI (`scripts/protect-env-secrets.ps1`) i Gemini poprzez
Tor (`scripts/ai_dns_guard.js`) * *: Ochrona odpoczynku z `DPAPI:<base64>`
(`LocalMachine`) oraz `AI_USE_TOR=1` *nie udało się zamknąć* dla telefonów API Gemini.
- Integralność **Authenticode (`scripts/integrity-check.ps1`) i łańcuch dostaw CI**:
SHA- 256 kolektor rozszerzony na krytyczne binaria z kontrolą
Authenticode, GitHub Actions set by immable SHA, **CodeQL** analysis,
**SLSA Provenance** station in releases and Mermaid validator in CI.
- **Apartament z 28** kontrole: dodaje czek 28 (`ControlPort` uwierzytelnione oraz
Zasady `DOQ_853` / `DOH_IPs`).

## 2.2.0 - Sieć i połączenie Tor

- **Pomoc dla Puente Tor (`scripts/tor-bridges.ps1`)**: czytanie bootstrap
przez `ControlPort 9051` (`-EnsureControl`) i przez uporczywość `firstFailureAt`
zastosowanie `snowflake` lub `obfs4` poprzez walidację wcześniej za pomocą `tor.exe --verify-config` oraz
z Reversion `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** zweryfikowane: opt- in
(`UPSTREAM_ROTATION=1`, codzienne zadanie `AdGuardHome_Fortress_UpstreamRotate` do
04: 00), DNSSEC (`AD`), surowi invarianci YaML, `--check-config`
i automatyczny powrót do portu 53.
- **Opt- in zewnętrzny (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` lub pętla) i Telegram (TLS 1.2 +) tylko sprzęt / poziom / kod / godzina
UTC bez zapytania i danych chłodniczych `ALERT_MIN_INTERVAL`.
- Wyciek **AntiLinux (`scripts/linux/nftables-fortress.sh`)**: tabela
Forteca ` por UID numérico de Tor (` -- tor- uid N `), ` -- dry- run ` y ` -- check ".
- **Apartament z 27** kontrole: dodaje 24- 27 kontroli (`privacy`, opt- in alerts,
mostek / wyjście Tor i obrót zwrotny).

## Płyta 2.1.0 - E-mail wychodzi z serwera DNS

- **Emerytalny kanał pocztowy:** skreśla się `alert-email.ps1`, konfiguracja
Wiadomości SMTP i `.eml`. Poczta to osobna sprawa. Analizator
rejestruje swoje wpisy na stronie: `data/analyzer-events.jsonl` oraz `analyzer.log`.
- **Analizator:** ubytek `-NoEmail` oraz
Status JSON nadal jest taki sam.
- **Apartament:** pozostaje na 23 kontrolach.

## Parch 2.0.6 - analizator i prywatna poczta

- **Analizator czasu rzeczywistego:** zadanie `AdGuardHome_Fortress_Analyzer` co
stan `data/analyzer-state.json`, zdarzenia `data/analyzer-events.jsonl`
i log `analyzer.log`. Reformuje usługi, DNS, firewall i reboot
AdGuard po dwóch wadach i zostawia ślad każdej naprawy.
- Opcjonalnie **Bridge 5336:** jest wymagany tylko wtedy, gdy YAML to deklaruje. Profil
obecnie przy użyciu Tor DNSPort `127.0.0.1:5350` Połamany most nie blokuje już
Watchdog i sprawdź 23.
- **Poczta prywatna:** TLS SMTP DPAPI i lokalne `.eml` z ACL
Szeregowy. `config/alert-email.json` jest na zewnątrz Git bez serwera SMTP,
Nadawca i odbiorca nie mają zewnętrznej dostawy, tylko wiadomości lokalne. Nie wiem.
nie zawiera kredytu ani rachunku w pakiecie.
- **Apartament:** pozostaje 23 kontrole. 23 akceptuje 5350 lub most
Według planu.

## Płyta 2.0.5 - weryfikacja i zamknięcie

Kompletny apartament powrócił do **23 / 23** na Windows 11. The Heartbeat został poprawiony
i ACL stróża, dostęp do manifestu, wybitnych NetBIOS i testów
Że mogą dać fałszywie pozytywny wynik. Wszystkie dowody są w:
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.pl.md).

- **DNS final:** `127.0.0.1`. DHCP zostało przetestowane z zasady anty-escape otwarte i
W `192.168.0.1` router odrzucił konsultacje. Niebezpieczne utrzymanie `127.0.0.1`
tak, aby nie przełamać Internetu.
- **Skrypty:** systemy transdermalne przeznaczone do jednorazowego użytku
`repair-system.ps1` `test-dhcp-mode.ps1` pozostaje diagnozą
automatyczna renowacja.
- **Badania:** Suite Reformuje wyjście 1 z dowolnym błędem lub ostrzeżeniem
zaostrzyć kontrole zewnętrznych wiązań, wyjście Tor, aktywowane Haisafe,
I jawnie.

## Najważniejsza rzecz.

- Rekursor własny **(Unbound)**: Profil `privacy`
Korzeń z lokalnym DNSSEC bez Quad9 lub Cloudflare. Nikt trzeci nie widzi wzoru.
Konsultacje. Wymaga pobrania oficjalnego ZIP Unbound i zweryfikować jego
SHA256 Instalator nie pobiera binarnych z niewidomą twarzą.
- **Most DoH / Tor**: AdGuard Home rozmowy z `127.0.0.1:5336` most
(`doh-tor-bridge.js`) idzie w górę `127.0.0.1:9050` do Quad9 DoH. Reformy
produkcja `http_proxy`, która nie obejmuje DNS proxy. Bez
Bezpośrednie odwrócenie się, jeśli most upadnie, DNS jest zamknięte.
- **Przełączalne profile DNS**: `tor` (domyślnie), `speed`, `censorship` oraz
`privacy`. W `FORTRESS-UPSTREAM` blok jest przepisywany z oparciem,
`--check-config` oraz automatyczną walidację zwrotną. Stary YAML bez
markery są migrowane przez utrzymywanie filtrów, użytkowników i innych kluczy.
- **Płyta przeciwzbrylająca**: Nieprzeczytany ACL, automatyczne odzyskiwanie z
obsługa, pies z powtarzaniem co 5 minut, strażnik co 10 minut,
Reguły przychodzące dla kolektora panela / SOCKS / Control / DNSPort / Unbound i SHA256
z przywróceniem skryptu.
- **Prywatność przeglądarki:** Firefox z jednolitym odciskiem palca (strefa czasowa)
UTC, język w -US), izolowane pliki cookie i wyłączone WebRTC Chrome / Edge bez
pliki cookie stron trzecich i bezpośrednie WebRTC. Odwracalne.
- **Utwardzone protokoły lokalne**: LLMNR, NetBIOS o TCP / IP, WPAD oraz
SMBv1 (serwer i klient) wyłączone ze statusem odwracalnym i `-Undo`.
Zamknij zatrucie nazwą i NTLM z powrotem na LAN.
- Uwolnienie **2.0.2 Niezawodne**: `workflow_dispatch` wymaga istniejącego znacznika,
dokładne zameldowanie, odrzuca oddziały, oblicza tytuł i weryfikuje, że ZIP
zawiera wszystkie wersje plików. Praca CI powtarza to porównanie
Za każdym razem.
- **Apartament z 23** kontrole: obejmuje most i brak
AdGuard DNS bezpośrednie połączenia.

## Instalacja

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Profil aktywny (opcjonalny, zalecany, jeśli priorytetem jest prywatność):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Aby wrócić do profilu DoH przez Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Aktualizacja z 2.0.4 / 2.0.2 / 2.0.3

1. Kopiuj `config/.env` (nie przegrywaj).
2. Wykonanie instalacji; zachowuje istniejące `AdGuardHome.yaml`, ale `-Force`.
3. Dodaj `DNS_PROFILE=tor` do swojego `.env` (lub pozwól zapisać profil). W
instalator przenosi blok DNS i automatycznie loguje most.
4. Uruchom `scripts\protect-fortress.ps1`, aby zastosować ACL, Guardian i
Manifest integralności.
5. Zrestartować i sprawdzić w 23- punktowym apartamencie.
6. Jeśli uaktualnisz z 2.0.2 lub 2.0.3, uruchom
`scripts\harden-network-protocols.ps1` i `scripts\repair-system.ps1`
(Instalator obecnie kopiuje i stosuje twardnienie).
7. Restart do zakończenia NetBIOS / SMBv1 Rerun Suite i żądanie
Wyjście 0 z 23 / 23.

## Weryfikacja opakowania

ZIP jest generowane z `git archive`, a przepływ pracy porównuje z
`git ls-tree -r --name-only <tag>`: jeśli plik brakuje lub pozostaje, zwolnić
Nie udało się. Sprawdź jego uczciwość:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Rodzaj opakowania

- **2.0.6** - Wycofanie prywatnej poczty z analizera projektu DNS i Suite
Żadnych zmian funkcjonalnych.
- **2.0.5** - analizator czasu rzeczywistego, SMTP / DPAPI prywatny mail z `.eml`
lokalne, opcjonalne 5336 most i 23 kontroli dostosowane do 5350 w górę rzeki.
- **2.0.4** - pełna weryfikacja 23 / 23, ACL / Heartbeat, kolektor, NetBIOS i
Surowe testy na emeryturze. DNS końcowy `127.0.0.1` zatwierdzony po
Sprawdź, czy router odrzuca DHCP-DNS.
- **2.0.3** - lokalny system zabezpieczeń (LLMNR, NetBIOS, WPAD
oraz SMBv1) oraz most DoH / Tor w celu zamknięcia wycieku DNS z dnsproxy
Sprawdza 22 i 23 apartament.
- **2.0.2** - instrukcja wydania potwierdzona znacznikiem, ciało obliczone, ZIP porównane
z wytłoczonym drzewem i zamkniętym długiem 2.0.1 (z wyjątkiem oczyszczenia `v2.0.0`,
wymagać pozwolenia na leczenie).
- **2.0.1** - 2.0.0 ZIP był niekompletny (50 z 62 plików), ponieważ
workflow kopiowane foldery z ręczną listą. Teraz użyj `git archive`.
- **2.0.0** - pierwsze wydanie z profilem `AI_MODE` i Docker.
