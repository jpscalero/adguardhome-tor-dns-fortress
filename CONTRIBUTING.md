# Contribuir a AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

¡Gracias por tu interés en mejorar este proyecto! Agradecemos contribuciones enfocadas en privacidad, seguridad DNS, estabilidad del watchdog y mitigación de censura.

## Reglas de Contribución

1. **PowerShell y Codificación**:
   - Todo script de PowerShell (`scripts/*.ps1`) DEBE guardarse en formato **UTF-8 con BOM** (`0xEF, 0xBB, 0xBF`) para garantizar compatibilidad con Windows PowerShell 5.1 y PowerShell Core (7+).
   - Verifica la sintaxis con el parser de PowerShell antes de enviar un PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/archivo.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Mantén la filosofía **stdlib-only** en runtime (sin dependencias externas añadidas al `package.json` para ejecución).
   - Valida la sintaxis con:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Sin Fuga de Secretos**:
   - Nunca hagas commit de contraseñas, hashes bcrypt reales, IPs privadas específicas de tu red o claves API.
   - Utiliza variables de entorno o el archivo `config/.env.example` como plantilla.

4. **Commits y PRs**:
   - Usa Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Describe con claridad el problema resuelto y añade pruebas de verificación.

## Comprobaciones antes de abrir un PR

```powershell
# 1. Sintaxis y analisis de PowerShell (en CI se ejecuta igual)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Tests unitarios del centinela (sin red ni credenciales)
node --test tests/

# 3. Invariantes de configuracion
python tools/validate_fortress_config.py

# 4. Suite real (requiere administrador y equipo con la fortaleza instalada)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Reglas del proyecto:

- **No se elimina funcionalidad existente** sin justificarlo en el PR.
- Todo cambio que toque DNS, firewall o tareas programadas debe documentar su
  plan de vuelta atrás.
- Los scripts PowerShell son ASCII puro (Windows PowerShell 5.1 falla con ciertos
  caracteres no ASCII sin BOM).
- Cada cambio relevante añade su entrada en `CHANGELOG.md`.
