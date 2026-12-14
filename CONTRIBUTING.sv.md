# Bidra till AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Tack för ditt intresse att förbättra detta projekt! Vi välkomnar bidrag som fokuserar på integritet, DNS-säkerhet, watchdog-stabilitet och censurminimering.

## Bidragsregler

1. **PowerShell och kodning**:
   - Varje PowerShell-skript (`scripts/*.ps1`) MÅSTE sparas som **UTF-8 med BOM** (`0xEF, 0xBB, 0xBF`) för kompatibilitet med Windows PowerShell 5.1 och PowerShell Core (7+).
   - Kontrollera syntaxen med PowerShell-parsern innan du skickar en PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Behåll **stdlib-only**-filosofin vid körning (inga externa beroenden som läggs till i `package.json` för körning).
   - Validera syntaxen med:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Inga hemlighetsläckor**:
   - Committa aldrig lösenord, riktiga bcrypt-hashar, privata IP-adresser för ditt nätverk eller API-nycklar.
   - Använd miljövariabler eller filen `config/.env.example` som mall.

4. **Commits och PR**:
   - Använd Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Beskriv tydligt problemet som löstes och lägg till verifieringstester.

## Kontroller innan du öppnar en PR

```powershell
# 1. PowerShell-syntax och -analys (körs likadant i CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Enhetstester för sentineln (utan nätverk eller inloggningsuppgifter)
node --test tests/

# 3. Konfigurationsinvariantar
python tools/validate_fortress_config.py

# 4. Verklig testsvit (kräver administratör och en dator med fortet installerat)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Projektregler:

- **Ingen befintlig funktionalitet tas bort** utan motivering i PR:en.
- Varje ändring som rör DNS, brandvägg eller schemalagda uppgifter måste dokumentera sin
  återställningsplan.
- PowerShell-skript är ren ASCII (Windows PowerShell 5.1 misslyckas med vissa icke-ASCII-tecken
  utan BOM).
- Varje relevant ändring lägger till sin post i `CHANGELOG.md`.
