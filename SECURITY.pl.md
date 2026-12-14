# Polityka bezpieczeństwa

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Obsługiwane wersje

| Wersja | Obsługa |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Tylko poprawki krytyczne |
| < 1.0   | :x:                |

## Zgłaszanie podatności

Projekt AdGuard Home DNS Fortress bardzo poważnie traktuje bezpieczeństwo swojego potoku prywatności i przeciwdziałania cenzurze.

Jeśli odkryjesz podatność bezpieczeństwa, wyciek DNS, mechanizm obejścia lub ujawnienie danych uwierzytelniających:

1. **NIE** otwieraj publicznego zgłoszenia na GitHubie.
2. Zgłoś podatność prywatnie przez [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) lub kontaktując się z opiekunem repozytorium.
3. Podaj szczegółowe kroki reprodukcji, w tym wersję PowerShell/Node.js, kompilację Windows i odpowiednie fragmenty logów (dane uwierzytelniające i adresy IP zanonimizowane).

### Zasady architektury bezpieczeństwa

- **Brak niezaszyfrowanych wycieków DNS**: cały ruch wychodzący do upstreamów musi być tunelowany przez Tor SOCKS5 lub protokoły szyfrowane (DoH, DoT, DoQ).
- **Nieniszcząca integracja z Windows**: nie wyłączamy podstawowych usług Windows ani nie zmieniamy mapowań chronionych bibliotek DLL systemu.
- **Zero sekretów w repozytorium**: żadne dane uwierzytelniające, klucze prywatne ani osobiste tokeny nie są commitowane do kontroli wersji.

## Zakres

Za podatności tego projektu uznaje się:

- niepożądane wykonanie kodu przez skrypty lub launchery;
- ujawnienie danych uwierzytelniających (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, sól hasha);
- wycieki DNS, których zapobieganie deklaruje dokumentacja;
- eskalację uprawnień z zaplanowanych zadań lub usług;
- lokalną odmowę usługi wywołaną przez watchdog lub failsafe.

**Poza zakresem**: podatności AdGuard Home, Tor lub GoodbyeDPI (zgłoś je ich projektom) oraz decyzje konfiguracyjne udokumentowane w `docs/LIMITS.md`.

## Obsługiwane wersje

| Wersja | Obsługa |
| --- | --- |
| 2.x | Tak |
| 1.0.x | Tylko poprawki krytyczne |

## Zobowiązania

- Potwierdzenie odbioru w ciągu 72 godzin.
- Publiczne zgłoszenie nie zostanie otwarte, dopóki nie istnieje poprawka lub mitygacja.
- Zgłaszający jest wymieniany, chyba że poprosi o inaczej.
- Projekt jest utrzymywany non-profit i bez gwarancji (zob. `LICENSE`).
