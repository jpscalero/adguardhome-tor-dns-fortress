# Polityka bezpieczeństwa

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Obsługiwane wersje

| Wersja | Wsparcie |
|---|---|
| 2.2.x | Tak (`Latest`) |
| 2.0.x - 2.1.x | Tylko poprawki krytyczne |
| 1.x | Nie |

## Jak zgłosić podatność

Nie otwieraj publicznego zgłoszenia z możliwymi do wykorzystania szczegółami. Użyj prywatnego powiadomienia (`Security > Report a vulnerability`) i podaj kroki odtworzenia, wpływ oraz dotkniętą wersję. Odpowiadamy w ciągu około 72 godzin roboczych.

Jeśli znajdziesz wyciek DNS, obejście ACL lub wykonanie kodu, nie publikuj tego przed poprawką. Zastosuj natychmiast te środki:

1. Wyłącz przekierowanie portów routera na ten komputer.
2. Sprawdź, że `config/.env` mogą czytać tylko administratorzy i SYSTEM.
3. Uruchom `COMPROBAR.cmd` i zachowaj `logs/` przed zmianą konfiguracji.

## Zasady projektowe

- **Fail-closed domyślnie**: gdy Tor jest niedostępny, profil `tor` nie używa publicznego DNS; `fallback_dns: []`, a rozwiązywanie wychodzi przez `127.0.0.1:9050` (SOCKS5) przez lokalny mostek DoH. Po włączeniu `privacy` Unbound rozwiązuje rekurencyjnie z `qname-minimisation`.
- **Najmniejsze uprawnienia**: usługi działają na dedykowanych kontach, zadania SYSTEM uruchamiają tylko skrypty z ACL administratora, a panel nasłuchuje na `127.0.0.1`.
- **Sekrety poza Git**: `config/.env` przechowuje dane logowania i klucze; nigdy nie trafia do wersjonowania. Zmień `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` i `GEMINI_API_KEY`, jeśli podejrzewasz wyciek.

## Zakres i ograniczenia

Projekt ogranicza pasywną inwigilację i przechwytywanie DNS, ale nie jest pełną anonimowością. Poza zakresem:

- Atakujący z lokalnymi uprawnieniami administratora lub fizycznym dostępem do komputera.
- Poświadczenia ujawnione przez użytkownika (np. wklejenie `ADGUARD_PASSWORD`, `GEMINI_API_KEY` lub `TOR_CONTROL_PASSWORD` w czacie).
- Witryny łączące zalogowaną sesję z Twoją tożsamością.
- Spakowane aplikacje zachowujące dziedziczony dostęp do `data/` lub `logs/`.
- Błędy firmware routera, zewnętrzne VPN lub przeglądarki bez izolacji.

Szczegółowe ograniczenia i model zagrożeń są w `docs/LIMITS.pl.md` i `docs/THREAT-MODEL.pl.md`.

## Zobowiązanie do skoordynowanego ujawniania

- Potwierdzamy zgłoszenie w ciągu maksymalnie 3 dni roboczych.
- Przygotowujemy poprawkę i test regresji przed publikacją szczegółów.
- Podajemy autora zgłoszenia na życzenie, chyba że woli anonimowość.
- Publikujemy powiadomienie i poprawkę na licencji projektu (`LICENSE`).
