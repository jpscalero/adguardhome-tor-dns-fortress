# Contribuir para a AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

Obrigado pelo seu interesse em melhorar este projeto! Agradecemos contribuições focadas em privacidade, segurança de DNS, estabilidade do watchdog e mitigação de censura.

## Regras de contribuição

1. **PowerShell e codificação**:
   - Todos os scripts de PowerShell (`scripts/*.ps1`) DEVEM ser guardados em **UTF-8 com BOM** (`0xEF, 0xBB, 0xBF`) para garantir compatibilidade com o Windows PowerShell 5.1 e o PowerShell Core (7+).
   - Verifique a sintaxe com o analisador de PowerShell antes de enviar um PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/ficheiro.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - Mantenha a filosofia **stdlib-only** em tempo de execução (sem dependências externas adicionadas ao `package.json` para execução).
   - Valide a sintaxe com:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **Sem fuga de segredos**:
   - Nunca faça commit de palavras-passe, hashes bcrypt reais, IPs privados específicos da sua rede ou chaves de API.
   - Utilize variáveis de ambiente ou o ficheiro `config/.env.example` como modelo.

4. **Commits e PRs**:
   - Utilize Conventional Commits (`fix(...)`, `feat(...)`, `docs(...)`, `test(...)`).
   - Descreva claramente o problema resolvido e adicione testes de verificação.

## Verificações antes de abrir um PR

```powershell
# 1. Sintaxe e análise de PowerShell (executado da mesma forma na CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. Testes unitários do sentinela (sem rede nem credenciais)
node --test tests/

# 3. Invariantes de configuração
python tools/validate_fortress_config.py

# 4. Suite real (requer administrador e uma máquina com a fortaleza instalada)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Regras do projeto:

- **Não se remove funcionalidade existente** sem justificação no PR.
- Todas as alterações que toquem em DNS, firewall ou tarefas agendadas devem documentar o
  seu plano de reversão.
- Os scripts de PowerShell são ASCII puro (o Windows PowerShell 5.1 falha com certos
  caracteres não ASCII sem BOM).
- Cada alteração relevante adiciona a sua entrada em `CHANGELOG.md`.
