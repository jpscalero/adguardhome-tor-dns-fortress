# To NIE chroni tej fortecy

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

Dokument technicznej szczerości. Jeśli coś cię zaskoczy, Readme cię dopadnie.
sprzedane więcej niż oprogramowanie może dać. Każda granica obejmuje ograniczenie
dostępne dziś w repozytorium.

## 1. Ostateczny cel ciągle cię widzi.

Tor ukrywa twój IP przed determinatorami i pośrednikami, ale * *
To, że się połączysz, identyfikuje cię jako * *: logowanie, pliki cookie, odciski palców
przeglądarka, strefa czasowa, język. Jeśli dostaniesz się do swojego maila z Tor, e-mail wie
Kim jesteś.

- Łagodzenie: Aktywacja `scripts/harden-browser-privacy.ps1`
`privacy.resistFingerprinting` w Firefox (jednolity odcisk palca, strefa czasowa)
UTC i język w -US), izoluje pliki cookie i wyłącza WebRTC. Chrome / Edge block
ciasteczka osób trzecich. Jednak, **sesja wstępna identyfikuje Cię**: podanie
bez kont do przeglądania i inny profil dla poczty.

## 2. W DoH zdecydowany widzi swoje zapytania (i `privacy` Ujawnia je IAPA)

Domyślny profil `tor` wysyła DNS do **Quad9 (`9.9.9.9` / `149.112.112.112`)**
z oparciem **Cloudflare (`1.1.1.1` / `1.0.0.1`)** by DoH through local bridge
i Tor (z *EDNS0 brukiem* RFC 8467 w 128 blokach bajtów bez nagłówka)
`User-Agent` unikalny i `IsolateSOCKSAuth` obrót konfigurowalny tylko do Quad9 przez
`DOH_UPSTREAMS` lub `--upstream`). Quad9 / Cloudfrare nie widzi Twojego rzeczywistego IP lub odnośnika
łatwe długie sesje, ale obserwują dziedziny konsultowane w tym
Obwód. Most nie rozwiązuje nazw poza Torem i nie używa bezpośredniego odwrotu: Tak.
Nie żyje, DNS jest zamknięte.

- środki łagodzące dla osób trzecich DoH: Profil `privacy` z rekursywnym Unbound
własne * * (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), że
z korzenia z lokalnym DNSSEC i nie przekazuje do żadnego dostawcy DoH.
Również `.onion` przez `DNSPort` (bez osób trzecich).
-  **Rzeczywiste zobowiązanie profilowe `privacy`**: Unbound prowadzenie konsultacji z
root, TLD i autorytatywny bezpośrednio przez **`53/UDP` w jasny (bez Tor)**,
tak, aby **Twoja IAPA i sieć pośrednicząca mogła obserwować nazwy, z którymi skonsultowano**
(częściowo atenuowany przez `qname-minimisation`) Jeśli Twój priorytet jest do ukrycia
Skorzystaj z profilu **`tor`**. jeśli twoim priorytetem jest unikanie
Zagęszczone roztwory DoH należy stosować **`privacy`**. Zmiana jest odwracalna.

## 3. Sentinel AI wysyła domeny do Google (tryb `full`)

`ai_dns_guard.js` Sprawdź API Gemini, aby potwierdzić, czy domena jest
To źle. W `full` **tryb podejrzane domeny opuścić** sprzęt. To on.
większe zaangażowanie projektowe i dlatego `AI_MODE` istnieje:

| Tryb | Co zostało wysłane | Kiedy stosować |
|---|---|---|
| `off` | Nic. | Maksymalna prywatność tylko miejscowa heurystyka |
| `aggregate` (domyślnie) | Hash z solą wierzchołkową, entropią i latarnią statystyczną | Stosowanie raz na dobę |
| `local` | Nic. decyduje o modelu lokalnym w `127.0.0.1:11434` (Olama) | Ktokolwiek ma GPU / RAM |
| `full` | Pełna domena | Dedukcja lub maksymalne wykrycie |

- Zachowanie praktyczne: w modelu `aggregate` nie widzi domeny, jak również
Że wskaźnik sukcesu spada. Jest rekompensowane przez lokalne zasady. z `AI_USE_TOR=1`
(wartość niewykonania zobowiązania), wnioski Gemini pochodzą z Tor SOCKS5 (`9050`)
w trybie *zamkniętym*, aby uniknąć ujawnienia rzeczywistego IP do Google i tajemnic na
`config/.env` można kodować w spoczynku za pomocą `scripts/protect-env-secrets.ps1`
(Windows DPAPI).

## 4. DNSSEC zależy od źródła

`enable_dnssec: true` sprawia, że AdGuard Home oznacza jako złe odpowiedzi
bez ważnej walidacji, ale walidacja **jest dokonywana przez górną rozdzielczość**. W
Profil `tor` waliduje Quad9 / CloudFlare; most wysyła tylko bit DO i
Odpowiedzi bez dotykania ich. W `privacy` profil, Unbound ważne DNSSEC
Lokalne z korzeni. Badanie obejmujące: `dnssec-failed.org` powinien być
odrzucono.

## 5. Fumps, że fort nie kontroluje

- **DoH przeglądarki własnej**: Chrome, Edge i Firefox mogą aktywować własne
DoH i pomiń AdGuard. Łagodzenie `scripts/harden-browser-doh.ps1`.
- **** wbudowane aplikacje DNS: niektórzy klienci (gry, komercyjne VPN,
niektóre oprogramowanie bezpieczeństwa) rozwiązać niezależnie. Zasady firewalla
`53/UDP`, `53/TCP`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` oraz
Port `443` TCP / UDP bezpośrednio do znanej publicznej rozdzielczości DoH
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14` itp.), ale nie obejmują
Usługi DoH nieznane po arbitralnym proxy lub domeny w `443`.
- **IPv6**: z `aaaa_disabled: true` uniknąć wycieku przez AAAA kosztem
rozbijanie usług tylko IPv6. Jeśli sterta IPv6 zostanie aktywowana, DNS IPv6 będzie
umieszcza na `::1` na interfejsach typu no-loopback z IP; z
`DisabledComponents=255` ustawia tylko IPv4 i nie ma adresów IPv6, które
może być wyciek. Dokumentowane `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6. Walka z latencją i anonimowością

Każda zimna konsultacja przekracza trzy skoki Tor przed dotarciem do DoH. Pomiar przy
faktyczne wyposażenie: 200- 500 m zimno, 2-3 m cache, `google 204` 0,2- 0,5 g. Tak.
Ktoś obiecuje "Natychmiast i anonimowe DNS", że leży na jednym z nich.

## 7. Brak ochrony przed zaangażowanym gospodarzem

Jeśli istnieje złośliwe oprogramowanie z uprawnieniami administratora, **może** Wyłącz
pies zegarek, firewall zasady i obsługa: administrator ma ostatni
słowo. Ta forteca chroni **Peleryna DNS**, nie zastępuje EDR.

- Zaimplementowana likwidacja (`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`): Nieprzeczytany ACL, automatyczne odzyskiwanie
obsługa, pies z powtarzaniem co 5 minut, strażnik co 10 minut,
Przychodzące zasady i manifest SHA256 z przywróceniem. Pożyczka i zamknięcie
szlaki trywialne; Nie zatrzymuje napastnika z pełną kontrolą nad jądrem.
- `scripts/harden-network-protocols.ps1` deaktywuje LLMNR, NetBIOS o TCP / IP,
WPAD oraz SMBv1: Bliskie zatrucie i przekaźniki NTLM do sieci LAN.
To nie chroni, jeśli router jest zaangażowany.
- **Pasywne monitorowanie za pomocą identyfikatorów Snort (`scripts/setup-snort.ps1`)**: wykrywa
skany, dostęp SSH / RDP, DNS / DoT i ruch mDNS / LLMNR / WPAD
Fizyczny adapter, ale **działa w trybie pasywnego IDS (alert, nie blokuje inline)**
w Wi- Fi bez trybu monitora **, firmware 802.11 wyrzucić unicast ruchu pomiędzy
inne urządzenia LAN i ruch `127.0.0.1` krąży przez `\Device\NPF_Loopback`.
- Co to za rdzeń? Sentinel wykrywa DGA i beaconing, i Peasafe
Trzymaj się od tego z daleka.

## 8. Znane działania niepożądane

- `SharedAccess` wyłączone (niezbędne do wolnego portu 53) * *
Punkt dostępu mobilnego Windows * *. Wywrotka USB nadal działa.
- portale wewnętrzne (hotele, lotniska, kampus uniwersytecki) i VPN
niezgodne z blokadą `:53` / *Kill- Switch* może wyciąć sieć do
Tymczasowe wstrzymanie twierdzy (zadania monitorujące + `scripts/failsafe-dns.ps1 -Restore`)
Sprawdź procedurę kroku w [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.pl.md#wykorzystanie-na-uniwersytetach-miejscach-pracy-i-z-vpn).
- Po uruchomieniu `safe_search`, wyszukiwanie wycieka z projektu.

## 9. Zakres prawny

To oprogramowanie zapobiega cenzury i chroni prywatność DNS. Stosowanie
a w niektórych krajach ucieczka
kontrola sieci jest regulowana. Brak zabezpieczenia: Patrz `LICENSE`.
