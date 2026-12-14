# Contribuire ad AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Grazie per il tuo interesse nel migliorare questo progetto! Accogliamo con favore contributi incentrati su privacy, sicurezza DNS, stabilità del watchdog e mitigazione della censura.

## Regole di contribuzione

1. **PowerShell e codifica**:
   - Ogni script PowerShell (`scripts/*.ps1`) DEVE essere salvato in **UTF-8 con BOM** (`0xEF, 0xBB, 0xBF`) per garantire la compatibilità con Windows PowerShell 5.1 e PowerShell Core (7+).
   - Verifica la sintassi con il parser di PowerShell prima di inviare una PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Mantieni la filosofia **stdlib-only** a runtime (nessuna dipendenza esterna aggiunta a `package.json` per l'esecuzione).
   - Convalida la sintassi con:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Nessuna fuga di segreti**:
   - Non committare mai password, hash bcrypt reali, IP privati specifici della tua rete o chiavi API.
   - Usa variabili d'ambiente o il file `config/.env.example` come modello.

4. **Commit e PR**:
   - Usa Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Descrivi chiaramente il problema risolto e aggiungi test di verifica.

## Controlli prima di aprire una PR

```powershell
# 1. Sintassi e analisi di PowerShell (eseguita allo stesso modo in CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Test unitari della sentinella (senza rete né credenziali)
node --test tests/

# 3. Invarianti di configurazione
python tools/validate_fortress_config.py

# 4. Suite reale (richiede amministratore e una macchina con la fortezza installata)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Regole del progetto:

- **Nessuna funzionalità esistente viene rimossa** senza giustificazione nella PR.
- Ogni modifica che tocchi DNS, firewall o attività pianificate deve documentare il proprio
  piano di rollback.
- Gli script PowerShell sono ASCII puro (Windows PowerShell 5.1 fallisce con alcuni
  caratteri non ASCII senza BOM).
- Ogni modifica rilevante aggiunge la propria voce in `CHANGELOG.md`.
