# Contributing to AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Thank you for your interest in improving this project! We welcome contributions
focused on privacy, DNS security, watchdog stability and censorship mitigation.

## Contribution Rules

1. **PowerShell and Encoding**:
   - Every PowerShell script (`scripts/*.ps1`) MUST be saved as **UTF-8 with BOM** (`0xEF, 0xBB, 0xBF`) to guarantee compatibility with Windows PowerShell 5.1 and PowerShell Core (7+).
   - Check the syntax with the PowerShell parser before submitting a PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Keep the **stdlib-only** philosophy at runtime (no external dependencies added to `package.json` for execution).
   - Validate the syntax with:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **No Secret Leaks**:
   - Never commit passwords, real bcrypt hashes, private IPs specific to your network or API keys.
   - Use environment variables or the `config/.env.example` file as a template.

4. **Commits and PRs**:
   - Use Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Describe clearly the problem solved and add verification tests.

## Checks before opening a PR

```powershell
# 1. PowerShell syntax and analysis (the same runs in CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Sentinel unit tests (no network, no credentials)
node --test tests/

# 3. Configuration invariants
python tools/validate_fortress_config.py

# 4. Real suite (requires administrator and a machine with the fortress installed)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Project rules:

- **No existing functionality is removed** without justifying it in the PR.
- Every change touching DNS, firewall or scheduled tasks must document its
  rollback plan.
- PowerShell scripts are pure ASCII (Windows PowerShell 5.1 fails with certain
  non-ASCII characters without a BOM).
- Every relevant change adds its entry to `CHANGELOG.md`.
