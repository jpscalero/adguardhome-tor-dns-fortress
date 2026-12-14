# Współtworzenie AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Dziękujemy za zainteresowanie ulepszaniem tego projektu! Witamy wkład skupiony na prywatności, bezpieczeństwie DNS, stabilności watchdog i ograniczaniu cenzury.

## Zasady współtworzenia

1. **PowerShell i kodowanie**:
   - Każdy skrypt PowerShell (`scripts/*.ps1`) MUSI być zapisany w **UTF-8 z BOM** (`0xEF, 0xBB, 0xBF`), aby zapewnić zgodność z Windows PowerShell 5.1 i PowerShell Core (7+).
   - Sprawdź składnię parserem PowerShell przed wysłaniem PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/plik.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Zachowaj filozofię **stdlib-only** w czasie działania (bez zewnętrznych zależności dodawanych do `package.json` na potrzeby wykonania).
   - Sprawdź składnię za pomocą:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Bez wycieków sekretów**:
   - Nigdy nie commituj haseł, prawdziwych hashy bcrypt, prywatnych adresów IP Twojej sieci ani kluczy API.
   - Używaj zmiennych środowiskowych lub pliku `config/.env.example` jako szablonu.

4. **Committowanie i PR**:
   - Używaj Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Jasno opisz rozwiązany problem i dodaj testy weryfikacyjne.

## Kontrole przed otwarciem PR

```powershell
# 1. Składnia i analiza PowerShell (w CI uruchamiane identycznie)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Testy jednostkowe sentinela (bez sieci i danych uwierzytelniających)
node --test tests/

# 3. Niezmienniki konfiguracji
python tools/validate_fortress_config.py

# 4. Rzeczywisty zestaw testów (wymaga administratora i komputera z zainstalowaną fortecą)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Zasady projektu:

- **Nie usuwa się istniejącej funkcjonalności** bez uzasadnienia w PR.
- Każda zmiana dotycząca DNS, zapory lub zaplanowanych zadań musi dokumentować
  plan wycofania.
- Skrypty PowerShell są czystym ASCII (Windows PowerShell 5.1 nie radzi sobie z niektórymi
  znakami spoza ASCII bez BOM).
- Każda istotna zmiana dodaje wpis w `CHANGELOG.md`.
