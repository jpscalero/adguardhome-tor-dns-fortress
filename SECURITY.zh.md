# 安全政策

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## 支持的版本

| 版本 | 支持 |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | 仅关键修复 |
| < 1.0   | :x:                |

## 报告漏洞

AdGuard Home DNS Fortress 项目非常重视其隐私与反审查管道的安全。

如果您发现安全漏洞、DNS 泄漏、绕过机制或凭据泄露问题：

1. **请勿**在 GitHub 上创建公开 issue。
2. 通过 [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) 私下报告漏洞，或联系仓库维护者。
3. 提供详细的复现步骤，包括 PowerShell/Node.js 版本、Windows 版本以及相关日志摘录（隐藏凭据和 IP）。

### 安全架构原则

- **无未加密 DNS 泄漏**：所有出站上游流量必须通过 Tor SOCKS5 或加密协议（DoH、DoT、DoQ）传输。
- **非破坏性 Windows 集成**：我们不禁用核心 Windows 服务，也不修改受保护的系统 DLL 映射。
- **仓库零机密**：不将任何凭据、私钥或个人令牌提交到版本控制。

## 范围

以下情况视为本项目的漏洞：

- 通过脚本或启动器执行非预期代码；
- 凭据泄露（`ADGUARD_PASSWORD`、`GEMINI_API_KEY`、哈希盐）；
- 文档声称可防止的 DNS 泄漏；
- 通过计划任务或服务提升权限；
- 由 watchdog 或 failsafe 导致的本地拒绝服务。

**范围之外**：AdGuard Home、Tor 或 GoodbyeDPI 的漏洞（请向其项目报告），以及 `docs/LIMITS.md` 中记录的配置决策。

## 支持的版本

| 版本 | 支持 |
| --- | --- |
| 2.x | 是 |
| 1.0.x | 仅关键修复 |

## 承诺

- 72 小时内确认收到。
- 在存在修复或缓解措施之前，不会创建公开 issue。
- 除非报告者另有要求，否则会署名致谢。
- 本项目以非营利方式维护，不提供担保（见 `LICENSE`）。
