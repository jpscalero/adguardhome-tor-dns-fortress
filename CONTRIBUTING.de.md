# Zu AdGuard Home DNS Fortress beitragen

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Vielen Dank für Ihr Interesse, dieses Projekt zu verbessern! Wir freuen uns über Beiträge zu Datenschutz, DNS-Sicherheit, Watchdog-Stabilität und Zensurminimierung.

## Beitragsregeln

1. **PowerShell und Kodierung**:
   - Jedes PowerShell-Skript (`scripts/*.ps1`) MUSS als **UTF-8 mit BOM** (`0xEF, 0xBB, 0xBF`) gespeichert werden, um die Kompatibilität mit Windows PowerShell 5.1 und PowerShell Core (7+) zu gewährleisten.
   - Prüfen Sie die Syntax vor dem Einreichen einer PR mit dem PowerShell-Parser:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/datei.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Behalten Sie die **stdlib-only**-Philosophie zur Laufzeit bei (keine externen Abhängigkeiten, die für die Ausführung zu `package.json` hinzugefügt werden).
   - Validieren Sie die Syntax mit:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Keine Geheimnislecks**:
   - Committen Sie niemals Passwörter, echte bcrypt-Hashes, private IPs Ihres Netzwerks oder API-Schlüssel.
   - Verwenden Sie Umgebungsvariablen oder die Datei `config/.env.example` als Vorlage.

4. **Commits und PRs**:
   - Verwenden Sie Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Beschreiben Sie klar das gelöste Problem und fügen Sie Verifikationstests hinzu.

## Prüfungen vor dem Öffnen einer PR

```powershell
# 1. PowerShell-Syntax und -Analyse (läuft in CI identisch)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Unit-Tests des Sentinels (ohne Netzwerk, ohne Anmeldedaten)
node --test tests/

# 3. Konfigurationsinvarianten
python tools/validate_fortress_config.py

# 4. Echte Suite (erfordert Administrator und ein Gerät mit installierter Fortress)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Projektregeln:

- **Keine bestehende Funktionalität wird entfernt**, ohne sie in der PR zu begründen.
- Jede Änderung an DNS, Firewall oder geplanten Aufgaben muss ihren
  Rollback-Plan dokumentieren.
- PowerShell-Skripte sind reines ASCII (Windows PowerShell 5.1 scheitert ohne BOM an
  bestimmten Nicht-ASCII-Zeichen).
- Jede relevante Änderung fügt ihren Eintrag in `CHANGELOG.md` hinzu.
