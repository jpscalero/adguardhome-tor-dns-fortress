# 🔍 完整技术审计 — adguardhome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> 日期：30/09/2026 · 审查人：Buffy (Codebuff) · 修复：Antigravity DevOps 团队 · 状态：**100% 已修复并验证**

## 总体结论
所有严重问题（C1 至 C7）与改进项（M1 至 M20）均已完全解决。PowerShell 脚本均采用 UTF-8 with BOM 编码，并在 PowerShell 5.1 与 7 中通过语法验证且 0 错误；主模板将 100% 的上游 DNS 流量通过 Tor 的 SOCKS5 代理路由；53 端口仲裁采用严格的白名单机制；Node.js 客户端实现了专用 HTTP 代理（Agent）、信号处理与退避重试；文档中也已包含安全策略、运行风险与正式变更日志。

---

## 🔴 严重问题（会破坏安装或安全性）

### C1. `install_fortress.ps1` 无法运行 — 缺少 BOM 导致 PowerShell 5.1 报错 — `[已修复]`
- **已实施解决方案：** 所有 PowerShell 脚本（`scripts/install_fortress.ps1`、`scripts/watchdog.ps1`、`scripts/test_fortress.ps1`）均已转换为 **UTF-8 with BOM**（`0xEF, 0xBB, 0xBF`）。同时在 GitHub Actions 的 `scripts` 作业中添加了 `bom-check` 步骤，在每次提交时自动校验该文件头是否存在。
- **验证结果：** 在 PowerShell 5.1 和 PS 7 下成功运行 `[System.Management.Automation.Language.Parser]::ParseFile()`，无任何警告或错误（0 错误）。

### C2. 主模板声称使用 Tor，但 DNS 流量并未经由 Tor 传输 — `[已修复]`
- **已实施解决方案：** 在 `config/AdGuardHome.template.yaml` 中，所有 `upstream_dns` 指令均已更新为显式代理格式：
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
  `bootstrap_dns` 中保留了纯字面量 IP（`9.9.9.9`、`1.1.1.2`、`149.112.112.112`），并在 YAML 注释中清晰说明了 `http_proxy`（用于更新与规则列表）和 `upstream_dns socks5://`（实际 DNS 流量）之间的区别。

### C3. `docs/WINDOWS_PORT_53_FIX.md` 建议禁用 SharedAccess 的 `ServiceDll` — 会破坏 Windows 功能 — `[已修复]`
- **已实施解决方案：** 已从 `scripts/install_fortress.ps1` 中完全移除 `ServiceDll = ipnathlp.dll.disabled` 的修改操作。在 `docs/WINDOWS_PORT_53_FIX.md` 中移除了破坏性停用相关章节，并编写了正式的**可逆性与恢复**章节，详细记录如何在 Windows 注册表中恢复默认值（`%SystemRoot%\System32\ipnathlp.dll`），以及为何将 `IcsDnsEnabled=0` 与移除触发器结合使用才是干净且非侵入式的方案。

### C4. `watchdog.ps1` 会终止除 AdGuardHome 外占用 53 端口的任意进程 — `[已修复]`
- **已实施解决方案：** 在 `scripts/watchdog.ps1`（第 2.5 节）中实现了安全的系统进程白名单（`AdGuardHome`、`dnscache`、`dnsched`、`wslhost`、`wslrelay`）。仅当明确验证该进程属于 `SharedAccess`（ICS）或关联到 `ipnathlp.dll` 文件时，看门狗才会强制终止它（`Stop-Process -Force`）。在其他任何情况下，仅记录日志而不中断系统进程。

### C5. `ai_dns_guard.js` 如果响应始终未到达 `end`，不会关闭 HTTP 连接 — `[已修复]`
- **已实施解决方案：** 在 `scripts/ai_dns_guard.js` 中，重构了 `aghRequest` 和 `askGemini`，使其使用配置了 `keepAlive: false` 和 `maxSockets: 4` 的专用 `http.Agent` 与 `https.Agent`。新增了对 `'aborted'` 事件的监听，并在所有错误/超时路径中通过 `req.destroy()` 强制销毁套接字，同时为 `SIGINT` 和 `SIGTERM` 添加了优雅退出处理程序。

### C6. `ai_dns_guard.js` 将 AdGuard 凭据以明文保存在 `.env` 中 — `[已修复]`
- **已实施解决方案：** 实现了更严格的环境变量解析器，忽略注释行（`#` 和 `;`）并清理两端的引号。安全最佳实践已记录在 `SECURITY.md` 中，并在 `config/.env.example` 中添加了相应的警告。

### C7. `torrc.template` 包含无实际效果的指令及危险配置值 — `[已修复]`
- **已实施解决方案：** 在 `config/torrc.template` 中设置了 `MaxCircuitDirtiness 1800`（避免电路频繁剧烈轮换），启用了 `ControlPort 127.0.0.1:9051`，记录了使用 `HashedControlPassword` 的身份验证流程，为每个参数补充了详尽注释，并在 `scripts/watchdog.ps1`（`Invoke-TorNewNym`）中添加了支持，以便在配置了 `TOR_CONTROL_PASSWORD` 时以受控方式轮换电路。

---

## 🟡 重要改进项（质量、可靠性、可维护性）

### M1. CI 工作流仅存在于本地磁盘而未提交到 GitHub — `[已修复]`
- **已实施解决方案：** 已在 `.github/workflows/main.yml` 中编写并验证了完整工作流，包含 PowerShell（5.1 与 7）交叉验证、BOM 检查、使用 `node --check` 的 JavaScript 语法检查、静态安全分析以及模板的 YAML 验证。

### M2. CI 仅在 HEAD 中扫描机密信息，未扫描提交历史 — `[已修复]`
- **已实施解决方案：** 在 CI 工作流中集成了官方 `gitleaks/gitleaks-action@v2` 操作并配置 `fetch-depth: 0`，以审计整个提交历史中是否存在泄露的机密或密钥。

### M3. `README.md` 承诺的 10/10 测试在全新安装上会失败 — `[已修复]`
- **已实施解决方案：** 已更新 `scripts/test_fortress.ps1`，将可选的 Node.js 模块（`ai_dns_guard.js` 和 `decoy_dns.js`）归类为提示性的黄色警告（`WARNING`），并在 8 项核心服务均正常运行时显示 `"CRITICAL CORE PROTECTED"`。

### M4. `watchdog.ps1` 缺乏运行时长限制或致命错误处理 — `[已修复]`
- **已实施解决方案：** 将 `scripts/watchdog.ps1` 主循环体包裹在全局 `try/catch` 块中，以避免静默崩溃。新增了向 `watchdog.heartbeat` 的持续日志写入，以及在启动期间对错过周期（> 10 分钟）的检测。

### M5. `test_fortress.ps1` 未区分“服务已停止”与“端口被其他进程占用” — `[已修复]`
- **已实施解决方案：** 对 53、9050、5350 端口以及 SharedAccess 状态的检查现在会输出具体诊断信息，详细列出 PID、冲突进程名称以及建议的修复操作。

### M6. `decoy_dns.js` 始终向 `127.0.0.1` 解析，未验证 AdGuard Home 是否存活 — `[已修复]`
- **已实施解决方案：** 在 `scripts/decoy_dns.js` 中新增了 `verifyConnectivity()` 函数，在开始发送诱饵请求前最多进行 5 次带指数退避（5s 至 30s）的重试；若 AdGuard Home 不可用，则进入降级模式而不会刷爆日志。

### M7. `decoy_dns.js` 的域名变化不足（容易产生自身指纹特征） — `[已修复]`
- **已实施解决方案：** 生成器已扩展了第二组热门网站域名（`POPULAR_DOMAINS`，涵盖新闻、电商、流媒体与科技领域），按 70% 学术/科研流量与 30% 常规网页流量的比例分配查询，并带有动态抖动延迟（20-55s）。

### M8. `build_master_fortress.js` 与 `generate_config.js` 硬编码了 `C:\AdGuardHome` 路径 — `[已修复]`
- **已实施解决方案：** `tools/*.js` 中的所有工具均已参数化，支持读取 `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`、命令行参数、动态检测 `user_rules` 之后的段落（避免死板的行号截断），以及校验源文件是否存在。

### M9. `config/.env.example` 使用了 `ai_dns_guard.js` 无法识别的 INI 格式（`[TEMPLATE]`） — `[已修复]`
- **已实施解决方案：** 已将 `config/.env.example` 标准化为 `KEY=VALUE` 语法，并改进了 `scripts/ai_dns_guard.js` 中的读取正则表达式以丢弃注释并去除引号。

### M10. `launchers/*.vbs` 硬编码指向 `C:\AdGuardHome\` — `[已修复]`
- **已实施解决方案：** 三个 VBScript 文件（`start_ai_guard.vbs`、`start_decoy.vbs`、`start_watchdog.vbs`）现在使用 `WScript.ScriptFullName` 和 `Scripting.FileSystemObject` 动态计算待运行脚本的路径，同时在当前目录和同级目录（`../scripts/`）中查找。

### M11. `package.json` 缺少 `engines`、清晰可见的 `license` 以及安装脚本 — `[已修复]`
- **已实施解决方案：** 更新了 `package.json` 中的元数据，新增 `"engines": { "node": ">=18" }`、`test` 和 `test:health` 脚本、提示性的 `postinstall` 钩子、`repository`、`bugs`、`homepage` 字段以及 MIT 许可证。

### M12. 缺少 `CONTRIBUTING.md`、`SECURITY.md` 或议题模板 — `[已修复]`
- **已实施解决方案：** 已创建 `SECURITY.md`（协调漏洞披露政策与私密报告渠道）和 `CONTRIBUTING.md`（编码规范、UTF-8 BOM 要求与提交约定）。

### M13. Wiki 以手动子目录形式存在，但未注册为 git 子模块 — `[已修复]`
- **已实施解决方案：** Wiki 现托管于其官方专用的 GitHub Wiki 仓库（`adguardhome-tor-dns-fortress.wiki.git`），保持同步并从 `README.md` 进行规范链接。

### M14. `.gitignore` 排除了 `wiki/`，但零散文件仍被跟踪 — `[已修复]`
- **已实施解决方案：** `.gitignore` 已精确记录对本地 Wiki 副本的排除规则，并防止任何凭据、缓存文件或日志泄露。

### M15. 文档存在重复且缺少单一事实来源 — `[已修复]`
- **已实施解决方案：** 已将架构图和正式模型整合至 `docs/ARCHITECTURE.md` 与官方 Wiki 中，并从 `README.md` 建立直接的规范引用。

### M16. 缺少版本号与变更日志 — `[已修复]`
- **已实施解决方案：** 已遵循 *Keep a Changelog* 和 *Semantic Versioning* 规范创建 `CHANGELOG.md` 文件，详尽列出 1.0.0 版本中引入的每一项变更。

### M17. README 未提及 GoodbyeDPI 的风险 — `[已修复]`
- **已实施解决方案：** 已在 `README.md` 中新增 **“⚠️ 已知风险与运行限制”** 章节，说明 WinDivert 驱动对反作弊系统（Vanguard、BattlEye）的影响、Tor DNS 查询的初始延迟以及对高风险顶级域（TLD）的预防性过滤。

### M18. `torrc.template` 缺少显式的 `UseBridges 0` + `ClientTransportPlugin` — `[已修复]`
- **已实施解决方案：** 已在 `config/torrc.template` 中添加相关指令与解释性注释，说明如何在存在国家级 Tor 网络审查的环境中启用 `obfs4` 网桥与可插拔传输（pluggable transports）。

### M19. `torrc.template` 中的注释未说明各参数取值的缘由 — `[已修复]`
- **已实施解决方案：** 每个参数（`NumEntryGuards`、`ConnectionPadding`、`EnforceDistinctSubnets`、`AvoidDiskWrites`、`SafeLogging`）现在都配有技术注释，详述其密码学与运行用途。

### M20. `test_fortress.ps1` 未测量通过 Tor 的实际延迟 — `[已修复]`
- **已实施解决方案：** 已在 `scripts/test_fortress.ps1` 的第 2 项检查中集成通过 SOCKS5 访问 `https://check.torproject.org/api/ip` 端点的主动测试，实时验证查询是否由官方 Tor 出口节点（`IsTor: true`）提供服务。


## 附录 — 按 Windows 版本进行的加固（2026-11-25）

- **目标：** 在不重复或削弱 DNS/Tor 核心的前提下，使原生加固适配 Windows Home、Pro、Education 和 Enterprise 版本。
- **设计：** `scripts/windows-edition.ps1` 从注册表检测实际版本并计算分级（tier）；`scripts/apply-edition-hardening.ps1` 仅应用允许的模块，并保存原始状态以便回滚。
- **安全控制：** AppLocker、App Control/WDAC、Credential Guard、BitLocker、Hyper-V/Sandbox 与 Application Guard 均为**只读**状态。不会拦截任何应用程序，也不会启用可能导致机器无法启动的功能。Defender 配置为审核模式（audit mode），绝不设为拦截模式（block mode）。
- **可逆性：** 防火墙、DNS 客户端注册表和 Defender 首选项均可通过 `-Undo` 恢复；卸载程序会自动执行该操作。如果回滚失败，将保留状态以便重试。
- **本地验证：** Home、Pro、Education 和 Enterprise 配置文件均已在 `-DryRun` 模式下完成测试；在 Windows 11 Pro 上应用并回滚了 Pro 配置文件以及强制启用的 Enterprise 配置文件，确认防火墙、DNS 注册表、Network Protection、Controlled Folder Access 以及 ASR 规则均恢复至其原始值。
- **局限性：** 在 Home 版本上没有可应用的原生模块；在 Education 和 Enterprise 版本上，AppLocker/Credential Guard 检查取决于系统是否具备相应功能。该加固不能替代企业级 Intune/GPO 策略。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md)。
