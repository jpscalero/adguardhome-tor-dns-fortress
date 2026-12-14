# Contribuer à AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Merci de votre intérêt pour l'amélioration de ce projet ! Nous accueillons les contributions axées sur la confidentialité, la sécurité DNS, la stabilité du watchdog et l'atténuation de la censure.

## Règles de contribution

1. **PowerShell et encodage** :
   - Tout script PowerShell (`scripts/*.ps1`) DOIT être enregistré en **UTF-8 avec BOM** (`0xEF, 0xBB, 0xBF`) pour garantir la compatibilité avec Windows PowerShell 5.1 et PowerShell Core (7+).
   - Vérifiez la syntaxe avec l'analyseur PowerShell avant de soumettre une PR :
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/fichier.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)** :
   - Conservez la philosophie **stdlib-only** à l'exécution (aucune dépendance externe ajoutée au `package.json` pour l'exécution).
   - Validez la syntaxe avec :
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Aucune fuite de secrets** :
   - Ne commitez jamais de mots de passe, de hachages bcrypt réels, d'IP privées spécifiques à votre réseau ou de clés API.
   - Utilisez des variables d'environnement ou le fichier `config/.env.example` comme modèle.

4. **Commits et PR** :
   - Utilisez les Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Décrivez clairement le problème résolu et ajoutez des tests de vérification.

## Vérifications avant d'ouvrir une PR

```powershell
# 1. Syntaxe et analyse PowerShell (exécuté à l'identique en CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Tests unitaires du sentinelle (sans réseau ni identifiants)
node --test tests/

# 3. Invariants de configuration
python tools/validate_fortress_config.py

# 4. Suite réelle (nécessite un administrateur et une machine avec la forteresse installée)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Règles du projet :

- **Aucune fonctionnalité existante n'est supprimée** sans justification dans la PR.
- Tout changement touchant DNS, pare-feu ou tâches planifiées doit documenter son
  plan de retour arrière.
- Les scripts PowerShell sont en ASCII pur (Windows PowerShell 5.1 échoue avec certains
  caractères non ASCII sans BOM).
- Chaque changement pertinent ajoute son entrée dans `CHANGELOG.md`.
