# 安全政策

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## 支持的版本

| 版本 | 支持 |
|---|---|
| 2.2.x | 是（`Latest`） |
| 2.0.x - 2.1.x | 仅关键修复 |
| 1.x | 否 |

## 如何报告漏洞

不要公开提交包含可利用细节的问题。请使用私下漏洞报告（`Security > Report a vulnerability`），并附上复现步骤、影响和受影响版本。我们通常会在 72 个工作小时内回复。

如果您发现 DNS 泄漏、ACL 绕过或代码执行，请在修复发布前不要公开。立即采取以下缓解措施：

1. 关闭路由器到本机的端口转发。
2. 检查 `config/.env` 仅管理员和 SYSTEM 可读。
3. 运行 `COMPROBAR.cmd` 并在更改配置前保留 `logs/`。

## 设计原则

- **默认故障关闭**：如果 Tor 不可用，`tor` 配置不使用公共 DNS；`fallback_dns: []`，解析通过本地 DoH 桥经 `127.0.0.1:9050`（SOCKS5）发出。启用 `privacy` 时，Unbound 使用 `qname-minimisation` 递归解析。
- **最小权限**：服务使用专用账户运行，SYSTEM 任务仅启动具有管理员 ACL 的脚本，面板监听 `127.0.0.1`。
- **密钥不入 Git**：`config/.env` 保存凭据和密钥，且从不纳入版本控制。如怀疑泄露，请轮换 `TOR_CONTROL_PASSWORD`、`ADGUARD_PASSWORD` 和 `GEMINI_API_KEY`。

## 范围与限制

本项目减少被动监控和 DNS 劫持，但不是绝对匿名。以下不在范围内：

- 拥有本地管理员权限或物理接触计算机的攻击者。
- 用户泄露的凭据（例如将 `ADGUARD_PASSWORD`、`GEMINI_API_KEY` 或 `TOR_CONTROL_PASSWORD` 粘贴到聊天中）。
- 将已登录会话与您的身份关联的网站。
- 保留对 `data/` 或 `logs/` 继承访问权限的打包应用。
- 路由器固件缺陷、第三方 VPN 或无隔离的浏览器。

详细限制和威胁模型见 `docs/LIMITS.zh.md` 和 `docs/THREAT-MODEL.zh.md`。

## 协调披露承诺

- 我们最多在 3 个工作日内确认收到报告。
- 我们在公布细节前准备修复和回归测试。
- 研究人员要求时我们会致谢，除非其希望匿名。
- 我们在项目许可证（`LICENSE`）下发布公告和修复。
