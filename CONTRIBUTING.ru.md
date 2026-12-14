# Участие в AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Спасибо за интерес к улучшению этого проекта! Мы приветствуем вклад, связанный с конфиденциальностью, безопасностью DNS, стабильностью watchdog и противодействием цензуре.

## Правила участия

1. **PowerShell и кодировка**:
   - Каждый скрипт PowerShell (`scripts/*.ps1`) ДОЛЖЕН сохраняться в **UTF-8 с BOM** (`0xEF, 0xBB, 0xBF`) для совместимости с Windows PowerShell 5.1 и PowerShell Core (7+).
   - Проверьте синтаксис с помощью парсера PowerShell перед отправкой PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Сохраняйте философию **stdlib-only** во время выполнения (никаких внешних зависимостей, добавляемых в `package.json` для выполнения).
   - Проверьте синтаксис:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Без утечек секретов**:
   - Никогда не коммитьте пароли, реальные хеши bcrypt, приватные IP вашей сети или ключи API.
   - Используйте переменные окружения или файл `config/.env.example` как шаблон.

4. **Коммиты и PR**:
   - Используйте Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Чётко опишите решённую проблему и добавьте проверочные тесты.

## Проверки перед открытием PR

```powershell
# 1. Синтаксис и анализ PowerShell (в CI выполняется так же)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Юнит-тесты стража (без сети и учётных данных)
node --test tests/

# 3. Инварианты конфигурации
python tools/validate_fortress_config.py

# 4. Реальный набор тестов (требует администратора и машины с установленной крепостью)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Правила проекта:

- **Существующая функциональность не удаляется** без обоснования в PR.
- Любое изменение, затрагивающее DNS, брандмауэр или запланированные задачи, должно
  документировать план отката.
- Скрипты PowerShell — чистый ASCII (Windows PowerShell 5.1 не работает с некоторыми
  не-ASCII символами без BOM).
- Каждое значимое изменение добавляет запись в `CHANGELOG.md`.
