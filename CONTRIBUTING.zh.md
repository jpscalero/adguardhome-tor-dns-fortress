# 为 AdGuard Home DNS Fortress 做贡献

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

感谢您有兴趣改进这个项目！我们欢迎围绕隐私、DNS 安全、watchdog 稳定性和反审查的贡献。

## 贡献规则

1. **PowerShell 与编码**：
   - 所有 PowerShell 脚本（`scripts/*.ps1`）必须保存为 **UTF-8 带 BOM**（`0xEF, 0xBB, 0xBF`），以确保与 Windows PowerShell 5.1 和 PowerShell Core（7+）兼容。
   - 提交 PR 前使用 PowerShell 解析器检查语法：
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**：
   - 运行时保持 **仅标准库** 的理念（不要为执行向 `package.json` 添加外部依赖）。
   - 使用以下命令验证语法：
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **无机密泄露**：
   - 切勿提交密码、真实的 bcrypt 哈希、你网络专用的私有 IP 或 API 密钥。
   - 使用环境变量或 `config/.env.example` 文件作为模板。

4. **提交与 PR**：
   - 使用 Conventional Commits（`fix(...)`、`feat(...)`、`docs(...)`、`test(...)`）。
   - 清楚描述已解决的问题并添加验证测试。

## 打开 PR 前的检查

```powershell
# 1. PowerShell 语法与分析（CI 中执行相同内容）
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. 哨兵单元测试（无网络、无凭据）
node --test tests/

# 3. 配置不变量
python tools/validate_fortress_config.py

# 4. 真实测试套件（需要管理员权限和已安装堡垒的机器）
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

项目规则：

- **不得删除现有功能**，除非在 PR 中说明理由。
- 任何涉及 DNS、防火墙或计划任务的更改都必须记录回滚计划。
- PowerShell 脚本为纯 ASCII（Windows PowerShell 5.1 在没有 BOM 时无法处理某些非 ASCII 字符）。
- 每项相关更改都要在 `CHANGELOG.md` 中添加条目。
