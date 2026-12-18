# Czego ta forteca NIE chroni

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Dokument technicznej uczciwości. Jeśli coś tutaj cię zaskakuje, README obiecało
więcej, niż oprogramowanie może dać. Każde ograniczenie zawiera sposób
ograniczenia ryzyka dostępny dziś w repozytorium.

## 1. Miejsce docelowe nadal cię widzi

Tor ukrywa twoje IP przed resolverem i węzłami pośrednimi, ale **strona, do
której się łączysz, identyfikuje cię tak samo**: zalogowana sesja, pliki cookie,
odcisk przeglądarki, strefa czasowa, język. Jeśli wejdziesz na pocztę przez Tora,
poczta wie, kim jesteś.

- Ograniczenie ryzyka: `scripts/harden-browser-privacy.ps1` włącza
  `privacy.resistFingerprinting` w Firefoksie (jednolity odcisk, strefa UTC i
  język en-US), izoluje pliki cookie i wyłącza WebRTC; Chrome/Edge blokują pliki
  cookie firm trzecich. Mimo to **zalogowana sesja cię identyfikuje**: używaj
  profilu bez kont do przeglądania i innego do poczty.

## 2. Resolver DoH widzi twoje zapytania (a `privacy` pokazuje je ISP)

Domyślny profil `tor` wysyła DNS do **Quad9 (`9.9.9.9`/`149.112.112.112`)** z
**Cloudflare (`1.1.1.1`/`1.0.0.1`)** jako zapasem, przez DoH przez lokalny most i
Tora (*EDNS0 Padding* RFC 8467 w blokach 128 bajtów, bez własnego nagłówka
`User-Agent` i z rotacją `IsolateSOCKSAuth`; konfigurowalne tylko do Quad9 przez
`DOH_UPSTREAMS` lub `--upstream`). Quad9/Cloudflare nie widzą twojego prawdziwego
IP i nie łączą łatwo długich sesji, ale widzą domeny pytane w tym obwodzie. Most
nie rozwiązuje nazw poza Torem i nie używa bezpośredniego zapasu: jeśli padnie,
DNS zawodzi bezpiecznie.

- Ograniczenie ryzyka wobec firm trzecich DoH: profil `privacy` z **własnym
  rekurencyjnym Unboundem** (`scripts/setup-unbound.ps1` +
  `scripts/apply-dns-profile.ps1`), który rozwiązuje od korzenia z lokalnym
  DNSSEC i nie przekazuje zapytań do żadnego dostawcy DoH. Także `.onion` przez
  `DNSPort` (bez firm trzecich).
- **Realny kompromis profilu `privacy`**: Unbound wysyła zapytania do korzenia,
  TLD i serwerów autorytatywnych bezpośrednio przez **`53/UDP` jawnym tekstem
  (bez Tora)**, więc **twój ISP i sieć pośrednia mogą widzieć pytane nazwy**
  (częściowo łagodzone przez `qname-minimisation`). Jeśli priorytetem jest
  ukrycie zapytań przed ISP, użyj profilu **`tor`**; jeśli priorytetem jest
  unikanie skoncentrowanych resolverów DoH, użyj **`privacy`**. Zmiana jest
  odwracalna.

## 3. Strażnik AI wysyła domeny do Google (tryb `full`)

`ai_dns_guard.js` pyta API Gemini, czy domena jest złośliwa. W trybie `full`
**podejrzana domena opuszcza komputer**. To największy kompromis projektu,
dlatego istnieje `AI_MODE`:

| Tryb | Co jest wysyłane | Kiedy używać |
|---|---|---|
| `off` | Nic | Maksymalna prywatność; tylko lokalne heurystyki |
| `aggregate` (domyślny) | Hash z solą apexu, entropia i statystyki beacon | Codzienne użycie |
| `local` | Nic; decyduje model lokalny na `127.0.0.1:11434` (Ollama) | Kto ma GPU/RAM |
| `full` | Pełna domena | Debugowanie lub maksymalna detekcja |

- Skutek praktyczny: w `aggregate` model nie widzi domeny, więc skuteczność
  spada. Równoważą to reguły lokalne. Z `AI_USE_TOR=1` (domyślnie włączone)
  zapytania do Gemini wychodzą przez Tor SOCKS5 (`9050`) w trybie *fail-closed*,
  aby nie pokazywać Google prawdziwego IP, a sekrety w `config/.env` można
  szyfrować w spoczynku przez `scripts/protect-env-secrets.ps1` (Windows DPAPI).

## 4. DNSSEC zależy od upstream

`enable_dnssec: true` sprawia, że AdGuard Home oznacza jako błędne odpowiedzi bez
prawidłowej walidacji, ale **walidację wykonuje resolver powyżej**. W profilu
`tor` walidują Quad9/Cloudflare; most tylko przekazuje bit DO i odpowiedzi bez
zmian. W profilu `privacy` Unbound waliduje DNSSEC lokalnie od korzenia. Test
w zestawie: `dnssec-failed.org` musi być odrzucony.

## 5. Wycieki, których forteca nie kontroluje

- **Własny DoH przeglądarki**: Chrome, Edge i Firefox mogą włączyć własny DoH i
  ominąć AdGuarda. Ograniczenie w `scripts/harden-browser-doh.ps1`.
- **Aplikacje z wbudowanym DNS**: część klientów (gry, komercyjne VPN-y, niektóre
  programy bezpieczeństwa) rozwiązuje nazwy sama. Reguły zapory blokują `53/UDP`,
  `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` i port `443` TCP/UDP
  bezpośrednio do znanych publicznych resolverów DoH (`1.1.1.1`, `8.8.8.8`,
  `9.9.9.9`, `94.140.14.14` itd.), ale nie obejmują nieznanych usług DoH za
  proxy lub dowolną domeną na `443`.
- **IPv6**: z `aaaa_disabled: true` unika się wycieków przez AAAA, kosztem
  usług tylko IPv6. Jeśli stos IPv6 jest włączony, DNS IPv6 jest ustawiony na
  `::1` na interfejsach innych niż loopback z IP; z `DisabledComponents=255`
  konfiguruje się tylko IPv4 i nie ma adresów IPv6, które mogłyby wyciec.
  Opisano w `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Opóźnienie i anonimowość się kłócą

Każde zimne zapytanie przechodzi trzy skoki Tora, zanim dotrze do DoH. Zmierzone
na prawdziwym komputerze: 200-500 ms na zimno, 2-3 ms z pamięci podręcznej,
`google 204` w 0,2-0,5 s. Jeśli ktoś obiecuje „natychmiastowy i anonimowy DNS”,
kłamie w jednej z tych rzeczy.

## 7. Nie ma ochrony przed przejętym komputerem

Jeśli jest malware z uprawnieniami administratora, **może** wyłączyć watchdoga,
reguły zapory i usługę: administrator ma ostatnie słowo. Ta forteca chroni
**warstwę DNS**, nie zastępuje EDR.

- Wdrożone ograniczenie (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
  `integrity-check.ps1`): ACL tylko do odczytu, automatyczne przywracanie usług,
  watchdog co 5 minut, strażnik co 10 minut, reguły wejściowe i manifest SHA256
  z przywracaniem. Podnosi koszt i zamyka proste drogi; nie zatrzyma atakującego
  z pełną kontrolą nad jądrem.
- `scripts/harden-network-protocols.ps1` wyłącza LLMNR, NetBIOS po TCP/IP, WPAD
  i SMBv1: zamyka zatruwanie nazw i relay NTLM w sieci LAN. Nie chroni, jeśli
  router jest przejęty.
- **Pasywna inspekcja Snort IDS (`scripts/setup-snort.ps1`)**: wykrywa skany,
  dostępy SSH/RDP, wycieki DNS/DoT i ruch mDNS/LLMNR/WPAD na karcie fizycznej,
  ale **działa w trybie pasywnym IDS (alert, bez blokowania inline)**; w Wi-Fi
  bez *Monitor Mode* firmware 802.11 odrzuca ruch unicast między innymi
  komputerami w LAN, a ruch `127.0.0.1` idzie przez `\Device\NPF_Loopback`.
- Co daje rdzeń: strażnik wykrywa DGA i beaconing, a failsafe nie pozwala, by
  awaria zostawiła cię bez sieci.

## 8. Znane skutki uboczne

- Wyłączony `SharedAccess` (potrzebny, by zwolnić port 53) **psuje mobilny punkt
  dostępowy Windows**. Tethering USB nadal działa.
- Portale przechwytujące (hotele, lotniska, kampusy) i VPN-y niezgodne z
  blokowaniem `:53` / *Kill-Switch* mogą odciąć sieć do czasu chwilowej pauzy
  fortecy (zadania nadzorcze + `scripts/failsafe-dns.ps1 -Restore`); procedura
  krok po kroku jest w
  [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.pl.md#korzystanie-z-the-fortress-na-uczelniach-w-miejscach-pracy-oraz-z-vpn).
- Przy aktywnym `safe_search` wyszukiwania są filtrowane z założenia.

## 9. Zakres prawny

To oprogramowanie omija cenzurę i chroni prywatność DNS. Za jego użycie odpowiada
osoba, która je instaluje, a w niektórych krajach omijanie kontroli sieciowych
jest regulowane. Nie ma żadnej gwarancji: patrz `LICENSE`.
