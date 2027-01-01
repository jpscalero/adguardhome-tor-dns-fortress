# 更改日志

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

> 历史记录：Snort 2.9.x，端口 4444，版本 2.0.7。

该项目的所有显著变化都将记录在本文件中。

该格式基于[Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/),本项目坚持[语义版](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### 3.0.0 版本 — DNS 堡垒 + 本地 Fortress XDR v4.5.2 + Snort 76 条规则 + 全面革新

- **集成离线本地 Fortress XDR（`fortress-xdr/`，v4.5.2）：** 完整源代码入库且不含大体积二进制/模型文件：带 256 位 Bearer 认证的回环 API `127.0.0.1:18443`、4 个 ONNX 引擎（`dga_cnn`、`tunnel_lgbm`、`pe_lgbm`、`behavior_iforest`）及 fail-closed SHA-256 校验（`xdr_integrity.py`）、400 条 Sigma 规则、惰性 YARA（TTL 120 秒）、无 PowerShell 子进程的**原生 `wevtapi.dll` Sysmon 读取器**（`xdr_sysmon.py`）、`sysmon-fortress.xml` 中生效的 `<NetworkConnect onmatch="exclude">`、**流式 JA4 传感器**（`tshark`）、**DNS 绕过检测器**（Sysmon 3 对比 22 + `Dnscache` 缓存 + 60 秒去重）、兼容 HVCI 的 **RWX 内存扫描**、抗误报**时序图谱**、严格的注册表持久化过滤器，以及带 `_start_lock` 锁、自动清理孤儿 `llama-server.exe` 进程且**空闲 0 MiB 显存**的**按需 8B LLM**（`Foundation-Sec-8B` + 魔鬼代言人）。
- **增强型 AI DNS Sentinel（`scripts/ai_dns_*.js`）：** 新增 `ai_dns_features.js`（18 项特征：DGA、钓鱼/同形异义字符、隧道、Fast-Flux、信标行为）、`ai_dns_baseline.js`、`ai_dns_feedback.js`（尊重白名单）、`ai_dns_llm.js` 与 `ai-fortress-triage.ps1`，对接 Fortress XDR `:18443` 并在非 `AI_MODE=full` 模式下严格脱敏。
- **Snort IDS 从 56 条扩充至 76 条规则（`config/local.rules`、`extras/snort/local.rules` 与 `threshold.append`）：** 新增 20 条经 `snort.exe -T` 校验的规则（`SID 1000114`–`1000133`），覆盖 TCP/UDP `443` 与 SNI DoH 泄漏、超大 UDP DNS 查询（隧道）、TCP DNS 突发、`.onion` 泄漏、现代 C2 端口（Cobalt Strike/Sliver/IRC）、横向移动（WinRM `5985/5986`、WMI/RPC `135`、SMB `445`、Kerberos/LDAP）、LOLBins（`CertUtil`、`BITS`、`HTA`/`VBS`、`.dll`/`.msi`）与 NTP 突发。
- **ACL 加固与网络稳定性：** `Grant-Acl`（`scripts/repair-system.ps1`）与 `Set-FortressPathAcl`（`scripts/fortress-health.ps1`）自动清除本地账户的残留显式 ACE（`S-1-5-21-...`）；整合阶段 4l 改进、分级 Watchdog v3.1 与 `doh-tor-bridge.js` 自适应轮换。
- **CI/CD、CodeQL v4、文档与路线图：** 工作流升级至按 SHA 锁定的 Node 24 Actions + **CodeQL v4（JavaScript + Python）**、**174 项自动化测试**（`140` 项守护测试 + `11` 项 AI 测试 + `3` 项管理员测试 + `20` 项 XDR pytest 测试）、12 种语言全面更新 `README`、`ARCHITECTURE`、`THREAT-MODEL`、`ROADMAP-5.0.0`、`SNORT_WINDOWS_INTEGRATION`、`AUDITORIA`、`RELEASE-NOTES` 与 GitHub Wiki，并建立 **28 项 RFC Issue（`#6`–`#33`）**、**5 个里程碑**及 `tools/sync-github-project.ps1`。

## [2.3.0] - 2026-12-21

### 2.3.0 版本 — 综合审计 3–4k

- **执行摘要**：在 2.2.10 基线上整合综合审计阶段 3、4 及 4b–4k（超过 12 个提交，从 `1dba99e` 到 `87e2f21`），包含 fail-closed 隐私保护、按作用域设置的 Snort ACL、无 `Users` 的全局锁、nftables 中的 IPv6 DoH，以及 12 种语言的文档。
- **已解决的阻塞项（F-01..F-31，按类别）**：安全与隐私（默认 fail-closed、HTTP 2xx 校验、头部清理、SOCKS 隔离）；并发与锁（`Global\FortressStateLock`、watchdog、分析器和 failsafe）；权限与部署（已验证的严格 ACL、检查 `$LASTEXITCODE`、部署 `verify_snort.ps1` 和 `uninstall_fortress.ps1`）；Snort（threshold、mutex、规则和误报）；以及质量（CI、PSSA、防存根 i18n 与校验器）。
- **行为变更**：failsafe 默认 fail-closed，紧急模式需要 `FAILSAFE_ALLOW_FAILOPEN=1`；`C:\Snort` 的 ACL 按作用域应用，脚本仅授予 RX；全局互斥锁移除 `Users`；`nftables-fortress.sh` 阻止 443 TCP/UDP 的 IPv6 DoH；`install_fortress.ps1` 和 `setup-snort.ps1` 会部署 `verify_snort.ps1` 与 `uninstall_fortress.ps1`；PSScriptAnalyzer 保持 0 个阻塞项。
- **新文件**：`config/public_suffix_list.dat`（供哨兵使用的真实 PSL）以及部署到 `C:\AdGuardHome` 和 `C:\Snort` 的 `verify_snort.ps1`。
- **发布后延期项**：F-25（Docker 摘要）、F-26（固有风险）、F-36（主机清理）和 4k-mini-3（4 项次要观察）。

## [2.2.10] - 2026-12-18

### 阶段 4–4j — 综合审计、可部署的 Snort watcher 与文档 (2026-12-20)

- **阶段 4 (`1dba99e`)**：修复审计 `e8a597b` 缺陷的取证纠正：按配置的 failsafe、`repair-system.ps1` 与 `protect-fortress.ps1` 的严格 ACL、failsafe 中的 IPv6、Snort `event_filter`，以及 12 种语言的 7 条基础规则文档。
- **阶段 4b (`4075f12`)**：定向纠正：独立的 `Global\FortressAnalyzer` 锁与 watchdog 分离，`setup-snort.ps1` 强制要求 `fortress-health.ps1` 和锁，以及按范围的 Snort ACL 计划。
- **阶段 4c (`2cb25ea`)**：`protect-fortress.ps1` 用独立授权构建 `icacls` 参数并传播退出码；`setup-snort.ps1` 避免 `revert_snort.ps1` 自复制。
- **阶段 4d (`bfaf825`)**：通过 `Copy-SnortRevertIfNeeded -FileName` 自复制 `watchdog.ps1`；`install_fortress.ps1` 传播 `protect-fortress.ps1` 的退出码。
- **阶段 4e (`4302a87`)**：`harden-env-acl.ps1` 不向所有者授予 Modify，移除其 ACE 并检查 `$LASTEXITCODE`；`install_fortress.ps1` 传播退出码。
- **阶段 4f (`e445c48`)**：`test_fortress.ps1` 分离失败与警告，其退出仅取决于 `$failCount`；`install_fortress.ps1` 检查其退出并以显式 `exit 0` 结束。
- **阶段 4g (`81e22e5`)**：`Assert-SnortScriptNotUserWritable` 允许 RX，仅拒绝非特权 SID 的写权限。
- **阶段 4h (`73c30ac`)**：`harden-env-acl.ps1` 按特权 SID 移除 ACE，且与提权无关；`setup-snort.ps1` 在部署更新脚本后重启 `Snort_Notify_Watcher`。
- **阶段 4i (`7a3744f`)**：`snort-notify.ps1` 不以 LOCAL SERVICE 对 `state` 或队列执行 `icacls`；在初始化队列前写入启动日志，并以 `WARN` 捕获失败。
- **阶段 4j（本分支）**：P0/P1/P2 修复（F-02..F-15、F-17、F-18）：轮换后的 `alert.ids` ACL、`fortress-health.ps1` 以 RX 纳入 ACL、带 Modify 的原子队列、CI 使用 `npm test`、PSSA 无阻塞规则、`rotate-upstream.ps1` 加锁、ACL 后启动 watcher（Ready/Running 与 5 分钟触发器）、Snort 任务监控、ACL 与完整性中的 `$LASTEXITCODE`、不含秘密的 `InnerException`、平衡的 `suppressedBySid`、`decoy_dns.js` 不计 `ENOTFOUND`/`ENODATA`、卸载 Snort 任务和密码学 RNG；12 种语言文档与 109 项测试。推迟到 4k：F-16、F-19、F-20、F-23..F-28 以及完整指数退避。
- **阶段 4l（本分支）**：v2.3.1 修复（A-01、A-02、A-04、A-05、A-06、A-07、A-09、A-10、A-11、A-13、A-14、A-15、A-17、A-18、A-19、A-20、A-21、A-22、A-23、A-24、B-01 和 D-01/D-02）：`decoy_dns` 导入无副作用，`-RefreshNetwork` 使用 `snort.exe -T` 封闭校验，IPv6 状态与有效 `::1`，mutex 所有权，ACL 备份和 DPAPI fail-closed 密钥，选择性 AdGuard Home manifest 含备份与回滚，nftables 原子事务与 `nft --check`，Windows CI 和 124 项测试。推迟至 v2.3.2：A-08、B-02、A-25、A-26 及重构。
- **阶段 4k（本分支）**：F-29/F-30/F-31（部署 `verify_snort.ps1` 与 `uninstall_fortress.ps1`，仅在 watcher Running 时忽略 `2147946720`），F-16（nftables 中的 IPv6 DoH），F-32（PSSA 移除 `Invoke-Expression` 排除），F-34（写状态失败时警告），F-10（180/360/720 秒指数退避），F-19（行为测试），F-33/F-35/F-20（12 种语言文档、56 条规则、29/29、109 项测试）。延期：F-25、F-26、F-28 与 F-36。


### 第三阶段 — 取证修复与验证（2026-12-19）

- **Failsafe 与 ACL**：按配置文件和规则配置进行校验，IPv4/IPv6 DNS 支持成功、部分成功和失败状态，锁外告警，启动 AdGuard 后真实解析，修复 `.env` 的 CRLF 解析，并在 `repair-system.ps1` 中严格校验 `config`、`data` 和 `logs` 的 ACL。
- **AI DNS Guard、Snort 与并发**：在 `set_rules` 成功后保存隔离列表并支持回滚与原子写入，RFC 校验和真实 PSL，日志脱敏，两种布局安装 Snort 且缺少服务时明确报错，强制 SHA-256 sidecar，每 15 分钟运行 `Snort_NetRefresh`，显式 DACL 互斥锁及 GoodbyeDPI 冷却。
- **技术债与测试**：修复 curl 引号转义，降低 Decoy DNS 噪音（默认 90–240 秒），动态 Snort 网络变量，以及 `tests/fixtures` 中覆盖 AI Guard、failsafe、互斥锁、ACL 和 Snort 布局模拟的 59 项 Node 测试。

### 已更正(已结束审计)

- **`scripts/asistente-adguard.ps1`**: (中文(简体)). `PANEL-CREDENCIALES.txt` I写`Password:`空,因为164号线仍然使用`$Password`(从迁移到`-InputFile`). 现在使用`$panelSecret`,在写入文件后将变量清除为内存,并在`icacls`后检查`$LASTEXITCODE`(如果ACL失败,删除文件并在写入密码前中止).
- **`scripts/snort-notify.ps1`**: Q: 在`.curlcfg`时间文件的ACL中,将已不存在的`S-1-5-32-519` SID替换为`S-1-5-32-544:F`(管理员). 文件是空的,有`icacls`,如果`$LASTEXITCODE`为0,则只有URL/令牌. 否则,删除并归还`acl-failed`. `Save-NotifyEnv`在写作`notify.env`之前还验证ACL.
- **`scripts/instalar-todo.ps1`和`scripts/preparar-config-inicial.ps1`**: 任何给`icacls`的关于麻风档案的电话,或`.env`在写秘密之前检查`$LASTEXITCODE`.
- **`tools/check-ps-syntax.ps1`和`tools/check-ps-param-collisions.ps1`**: 它们排除了`.git`,`node_modules`和`dist`,因此`npm run lint:ps`返回0与安装的依赖关系. IQ对剖析器,BOM和PSScriptAnalyzer应用同样的滤波器.
- **`scripts/test_fortress.ps1`**: Q: 新的 `-Pause` 参数和在交互执行时自动最后暂停(在 `COMPROBAR.cmd` / npm 之外)在升起窗口关闭前读取28 / 28 摘要.
- **`tools/check-i18n.py` 反积分**: 禁止简要标记,要求部分对等`##`(≥80%),长度和实际段落与西班牙语对齐,并检查`README`,`AUDITORIA`,`CHANGELOG`和`RELEASE-NOTES`已经用所有12种语言的当前版本发布广告.
-  **完全翻译** 数字: 替换36份摘要 `de` / `el` / `sv` 12个家庭的全译本和最新变体 `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` 2.2.3冻结 `README.en.md` 建议 `INSTALAR-TODO.cmd`; `AUDITORIA*.md` 更新为v2.2.10.
- **维基**数字: 所有技术网页(无22行摘要封面)有12种完整的语言,并有选定的栏目,美人鱼和有效内部链接.
- **对等与操作**: `.gitattributes`将`*.ps1`,`*.cmd`和`*.rules`设置在CRLF和`C:\Snort`的SHA-256哈谢斯与Rep100%匹配. `VER_SNORT.exe`(Visor WinForms of `jpscalero/snort-fortress` v1.1.0,未签名)在支持和文档后退出了`C:\Snort`. 与 `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (Adcare Software Limited 的有效标志) 进行多面化改造,并用安装器 pin v1.0.0.

## [2.2.9] - 2026-12-18

### 更正(安全和隐私)

- **`scripts/snort-notify.ps1`失败 - 关闭的**: 与主动`ViaTor`不再使`https-direct`无声回落(实际IP泄露给`ntfy`). 直接发送需要明确 `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` 如果托尔失败,有代码的`[WARN]`和有有限重试的未决事件(`--max-time 8`),Socks随机化的证书(`IsolateSOCKSAuth`)和60g冷却的注册有未决代码和事件. `config/.env.example`文件`SNORT_NTFY_STRICT_TOR=1`.
- **加密验证安装器(`scripts/descargar-componentes.ps1`)**: 报告版本和SHA-256(AdGuard Home v1.0.0,Tor Expert Bundy 16.0.4,GoodbyeDPI 0.2.2)和Authenticode验证`AdGuardHome.exe`(`Adguard Software Limited`)事务所在退出或部署任何与代码1不一致的中止之前,先撤销或部署.
- **0 隐藏在线命令**: `instalar-todo.ps1`, `asistente-adguard.ps1` 和 `preparar-config-inicial.ps1` 获得带有 ACL 的 ephemeral 文件密码 `SYSTEM` / `Administradores` 销毁时间 `finally`. `PANEL-CREDENCIALES.txt` 和 `.env` 出生于受限制的ACL. 它会删除 `-SkipEnvAcl`.
- **稳定(`scripts/failsafe-dns.ps1`)**: 实际使用`TimeoutMs=6500`(比`upstream_timeout`)的UDP DNS,在开启反逃逸规则前,使用`ProbeAttempts` / `ProbeDelaySeconds`和额外服务检查和SOCKS 9050的几轮.
- **鼻音统一**: `1000103` (`dsize:>512`和 `1000110` - `1000112` (`pcre` (以实际延长为准) `snort-logrotate.ps1` purga 登录NSSM(保留 10) 并断开 `snort-notify.log` 变种 `Global\FortressSnortService` 介于 `watchdog.ps1` 和 `snort-health.ps1` `setup-snort.ps1` 登记册 `Snort_Health` 和 `AdminOnly=1` 时间 Npcap `extras/snort/*` 已经 `scripts/` 包装 `verify_snort.ps1` 和 `snort-manager.ps1` 与 `jpscalero/snort-fortress` v1.1.0 (英语).
- **CI和PSSA**: 通用BOM UTF-8,`PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` 0,`tools/check-version.py`,`tools/check-links.py`和`tools/check-i18n.py`集成.
- **文档**数字: 反应链接(E)`ROADMAP`, `LIMITS`),一致性版本2.2.9和**覆盖 12** 21个文献系和维基语系的语言。

## [2.2.8] - 2026-12-18

### 已更正

- **`scripts/test_fortress.ps1` 没有管理员就会产生假错误(承诺) `e3487c3`)**编号: 当从未连接处运行时 PowerShell 操纵台, `C:\AdGuardHome`'被保护的ACL没有读取并咨询到"拒绝访问",即使设备还行(AVSO在检查14"故障安全任务"时没有检测到任务),也标记了21/28的套件. 检查时出现错误 `AdGuardHome.exe` 检查 20 时出错 `Get-Acl` / 回收故障在检查21时加上"换坑"在检查23时加上"停桥"). 现在脚本检查是否以管理员身份运行(N)`WindowsPrincipal.IsInRole`),如果不是,则重新反应到一个与UAC(`Start-Process -Verb RunAs`, `-NoExit` 以代码 1 结尾。 如果海拔被取消,请使用 `COMPROBAR.cmd` 或 PowerShell 担任行政长官。 检查16种用途 `$env:FORTRESS_DIR` (默认) `C:\AdGuardHome`和(或) `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` 避免经允许堕胎。 其他支票和 `COMPROBAR.cmd`.

### 检查

- **实际设备(2026-12-18)**数字: 有高剧本, `test_fortress.ps1`**28 / 28**和 `integrity-check.ps1 -Verify`**49个未更改的文件** `integrity-check.ps1 -Create` 重生成 `fortress.manifest.json` 和 `config\baseline` 部署后 `C:\AdGuardHome\test_fortress.ps1`。 。 。 。 CI 和 CodeQL 绿色在 `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### 已添加

-  **23项新的地方规则(`SID 1000090` – `1000112` 订正(1)**数字: SSH 毛额 `1000090`)和RDP(`1000091`),常见端口扫描(`1000092`),SYN(英语: `1000093` 和洪水综合防治方案(ICMP) `1000094` 与受保护的机器相对应,从局域网以外远程进入(`1000095` ·; 因特网支出,按Telnet分列 `1000096`),FTP (中文(简体)). `1000097`),SMB (中文(简体)). `1000098`),区域发展方案(`1000099`), SSDP / UPnP (英语: `1000100`)和VNC(英语: `1000104` ·; 后门端口 / C2 退出(`1000101`)和innings(英语: `1000102` ·; 高(`1000103` ·; 用户 `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108` 和 `Go-http-client` (`1000109` ·; 下载 `.exe` (`1000110`), `.ps1` (`1000111` 和 `.bat` (`1000112`),由HTTP编写. 共计:**55条** 输入 `config/local.rules` 和 `extras/snort/local.rules`.
- **Snort IDS管理器(`GESTOR_SNORT.cmd`,`snort-manager.ps1`)**: 控制台程序有12个选项(状态,警报,规则和SID的搜索,配置,验证,服务,旋转,ntfy通知,完整性,完整报告,任务和详细帮助),`-Opcion N`直接与`-Lineas`,`-Sid`和`-VerifyArgs`.
- **新的**规则的防噪过滤器: `extras/snort/threshold.append`和`C:\Snort\etc\threshold.conf`按来源限制每个新的IAD(`1000090` - `1000095`60克,`1000096` - `1000112`120克).
- **本地多播时间 `HOME_NET`**: `config/snort.conf.template` 用途 `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` 使局域网SSDP/UPnP不与 `!$HOME_NET` 而不标记 `1000100` 规则。

### 已更正

- **假阳性SSDP/UPnP**: `1000100`规则标志着当地交通前往`239.255.255.250:1900`. 通过将`224.0.0.0/4`包括在`HOME_NET`中,停止提醒合法的多播.

### 检查

- 生产中的**Snort 2.9.20 (2026-12-18)**: `snort -T` OK 与**55 规则**; `SnortIDS` `Running`和据报实际射击`1000090`(SSH 毛力于Loopback),`1000101`(第4444号港),`1000105`(用户-代理卷曲)和`1000110`(下载)`.exe`; 当地SSDP不再产生`1000100`警报; `verify_snort.ps1`**28 / 28 OK**和直接测试管理器(选项1-4,10-12),并带有交互式菜单.

## [2.2.6] - 2026-12-18

### 已更正

- **Snort 使用Rev 3(`verify_snort.ps1`)**规则进行监控: HTTP测试与`Host: wpad`一起发送请求,以激活`1000071` SID(`content:"wpad"; http_header`),检查`1000072` SID(`/wpad.dat` at `http_uri`),并将RDP(`1000040`)测试移动到Loopback,以`$LOCAL_IP:3389`作为规则的实际目的地. 在之前,RDP是针对网关和WPAD用`Host: facebook.com`进行测试的,因此在规则起作用的同时,两次检查都给了AVSO.
- **统一本地规则(`config/local.rules`,`extras/snort/local.rules`)**: 两本在ASCII都有相同的32 rev3规则,并在DNS(`1000050` / `1000051`)中使用了`$GATEWAY_IP`逃生规则而不是固定IP. `scripts/setup-snort.ps1`和`scripts/instalar-snort-opcional.ps1`安装了相同的设定.

### 检查

- **Snort 2.9.20生产(2026-12-18)**: `SnortIDS`服务(`Automatic`,`Running`),`snort.exe`启动,`alert.ids`增长,`Snort_Health`,`Snort_LogRotate`和`Snort_Notify_Watcher`任务正确,`integrity-check.ps1 -Verify` OK(49个文件)和`verify_snort.ps1`**28/28 OK**. `C:\Snort\snort-notify.ps1`的继承许可被恢复(只允许`SERVICIO LOCAL`和屏蔽手动推力测试).

## [2.2.5] - 2026-12-18

### 已更正

- 带有实际分辨率探测器的**Falesafe DNS(`scripts/failsafe-dns.ps1`)**: 除了检查AdGuard Home打开端口53(TCP)外,还要对已知名称进行真正的DNS(UDP 53至`127.0.0.1`)咨询. 如果AdGuard回应但不解(DoH / Tor bridge),则移动到**紧急模式**(公共DNS `1.1.1.1` / `1.0.0.1`和防漏规则),以避免设备离开互联网. 再次,只恢复要塞模式(`127.0.0.1` + rules). 此前,Tor与AdGuard一起活下来的坠落使得DNS没有反应,电脑没有互联网,也没有启动任何紧急情况.
- **通过失败输出重新启动托尔(`scripts/watchdog.ps1`)**: 如果一个端到端的审计在连续2次审计中检测到Tor的输出(尽管SOCKS5 9050端口仍然开放),则以5分钟的等待时间重新设置`tor`服务在重新启动之间. 只有在9050号港口关闭时才重新启用。

### 检查

- **实际设备(2026-12-18)**数字: 该 `scripts/test_fortress.ps1` 套房达**28 / 28**。 。 。 。 之前版本之后的重新部署脚本(Q)`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`更新了SHA-256号卫星。 `integrity-check.ps1 -Create` (49份文件)已重新生成, `data\adguard-home.sha256` 更新到签名的二进制 AdGuard Home v1.0.2 (中文(简体)). DNS, HTTPS, Tor, (英语). DoH 桥梁和监视器在运行中测试。

## [2.2.4] - 2026-12-14

### 已添加

- **一阶安装(`INSTALAR-TODO.cmd`)**: 为初学者。 下载
AdGuard Home,Tor和GoodbyeDPI从其官方网页,完成
助理 AdGuard Home 由API(没有浏览器),应用要塞,
安装服务并检查结果。 鼻涕是可选的,
临终问讯.
- **`scripts/descargar-componentes.ps1`**: Q: 下载并解压 AdGuard Home,
Tor Expert Bundle and GoodbyeDPI. (原始内容存档于2019-03-09). 无力支持`-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: Q: 创建面板的用户和密码
使用 `/control/install/configure` 并保留证书
(原始内容存档于2017-09-21). `C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: Q: 运行全部八步并写入
(原始内容存档于2017-09-21). `instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**和**`extras\snort\`**编号: 整合
只有已经安装时才会吸 如果它不见了,他们会显示 向导,他们不会错过。
- **`LEEME-PRIMERO.txt`**: Q: 四步简介 内包。

### 已更改

- `SECURITY`,`CONTRIBUTING`,`docs/ROADMAP`的杰出译名.
10种语言的`docs/THREAT-MODEL`和`docs/LINUX`被纳入寄存器.

### 警卫

- 密码 **面板不再写入** 安装日志
(`instalar-todo.log`) (中文(简体)). 仅存 `PANEL-CREDENCIALES.txt` 时间
(原始内容存档于2017-09-21). `config\.env`.

## [2.2.3] - 2026-12-14

### 已添加

-  **Snort2.9.x的土著融合 Win64 Windows 11 的IDS(密码) `config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - 在被动式IDS模式中通过Npcap(`LoopbackSupport=1`,`checksum_mode: none`)在局域网物理适配器上退休,与`WinDivert`(GoodbyeDPI),`AdGuardHome`(`127.0.0.1:53`)和`tor`(`127.0.0.1:9050`)并存.
  - 监控域的27条本地规则(`SID 1000001` – `1000081`),局域网中的CMI,Nmap扫描仪(SYN / FIN / XMAS / NULL / 有效载荷),SSH(`:22`),RDP(`:3389`),AdGuard / Tor以外的DNS / DoT,本地发现(mDNS / LLMNR / NBT-NS)和攻击WPAD.
  - `SnortIDS`与NSSM持续服务,`scripts/watchdog.ps1`的监测和自恢复,自动日志旋转(`snort-logrotate.ps1`),1击凭单(`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`)和干净的重置(`revert_snort.ps1`).
  - 附加的按键通知 DPAPI (`LocalMachine`)和高 en `ntfy` 主题通过 Tor SOCKS5 (`snort-notify.ps1`与 *费率限额* (20 s / 60 s by SID and raffle top) 和内部IPv4 / IPv6 IQ 消毒.

## [2.2.2] - 2026-12-02

### 已添加

- **诱饵 AdGuard Home `v1.0.0` 经SHA-256(`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**数字: 下载或自动更新 `AdGuardHome.exe` 改为: `v1.0.0` 通过验证其官方SHA-256散列,备份/回滚和检查 `--check-config` 没有触摸 `AdGuardHome.yaml`, `.env` 和 `data/`.

### 已更改

- **Docker更新为AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: 将`adguard/adguardhome:v0.107.80`标签更新到`adguard/adguardhome:v1.0.0`和当地的`fortress-tor:2.2.2`图像.

### 已更正

- **False`AVISO`在`AdGuardHome_Fortress_Failsafe`的14次检查(`scripts/install_fortress.ps1`,`INSTALAR.cmd`,`scripts/test_fortress.ps1`)**: 以3650天的`-RepetitionDuration`记录`-AtStartup`,安装后运行`AdGuardHome_Fortress_Failsafe`以`SYSTEM`验证第一次运行,并在检查14时管理`267011`(`SCHED_S_TASK_HAS_NOT_RUN`),如果出现实际故障,显示十六进制代码.

## [2.2.1] - 2026-12-01

### 已更正

-  **有配置的防火墙 `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)** 数字: 修正输出块 `53/UDP+TCP` 关于 `unbound.exe` 在激活或检查递归配置文件时 `privacy`,通过按配置调整规则(`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` 和 `--unbound-uid` 输入 `nftables`).
- **勇者斗恶龙政策和隐私(`scripts/harden-browser-doh.ps1`,`scripts/harden-browser-privacy.ps1`,`scripts/test_fortress.ps1`)**: 将`DnsOverHttpsMode=off`,`BlockThirdPartyCookies=1`和`WebRtcIPHandlingPolicy`扩展为勇敢(`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **模板的填充 AdGuard Home 和 Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)** 数字: 已失效 `hostsfile_enabled` 和 `handle_ddr`, `statistics.interval` (单位:千美元) `24h` 并增加反拒绝(`private-address:`), `deny-any: yes`, `harden-large-queries: yes` 和 `harden-short-bufsize: yes` 输入 Unbound.
- 指定的**Tor `torrc`(`config/torrc.template`,`docker/torrc`)**: `NumEntryGuards 1`(236号提案),`MaxCircuitDirtiness 600`(10分钟与`IsolateSOCKSAuth`)以及被`LearnCircuitBuildTimeout`忽略退出`CircuitBuildTimeout 10`.
- **带有明确和隔离的TTL的哨兵AI(`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` 只存储 `hmac:` 带有盐和 TTL 24 h (迁移继承的文件) 和 `blockDomain()` 管理过期的密封检疫(`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **外聘审计员名单(`scripts/audit-filter-lists.ps1`)**: 检查了`data/filters`的过滤缓存,以检测`$dnsrewrite`注射或出乎意料的`@@`例外.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: 将`Math.random()`替换为`crypto.randomInt`,其三角分布附在焦距上.
- **无风险`PATH`劫持投手(`launchers/*.cmd`,`launchers/*.vbs`)**: 移除`PATH`的不安全回落到`node`,只寻找绝对信任(公平封闭)路线.
- **多克小费(`docker/Dockerfile.tor`,`docker/docker-compose.yml`,`docker/AdGuardHome.yaml`,`docker/README.en.md`)**: 增加`USER tor`,`cap_drop: ALL`,`no-new-privileges:true`,`read_only: true`,`adguard/adguardhome:v0.107.80`和`fortress-tor:2.2.1`.
-  **文档一致性和行尾 `.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` 低氟化烃/低氟化烃确定剂, `SECURITY.md` 完全用西班牙语、诚实的文献记录 `privacy` (流量) `53/UDP` 和 `Quad9 + Cloudflare` (可配置为 `DOH_UPSTREAMS` gitHub 维基百科中消除变异的同步 `ServiceDll`.

### 已更改

-  **新路线图统一到 `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)** 数字: 替换并删除旧的 `docs/ROADMAP*.md` 和 `docs/ROADMAP-3.0.0*.md`,加强所有里程碑和退出标准 `2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### 已添加

- **高级隐私 DoH / Tor(`scripts/doh-tor-bridge.js`)**桥:
`User-Agent` 身份识别头的退休,加上*EDNS0铺设*
(RFC 8467, 128字节 `--padding-block`减轻损失
TLS / HTTP2 软件包大小分析和定期证书旋转
SOCKS5 RFC 1929(`IsolateSOCKSAuth`,`--circuit-rotation-ms`,10分钟).
- * 强制性认证 `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`, 存档副本.
`scripts/watchdog.ps1`) * *: `CookieAuthentication 1` 默认和帮助者
`Get-FortressTorAuthCommand` 共享(密码或十六进制饼干)
通过 `-EnsureControl`.
- * 公众-Bypass LoQ和 DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, 存档副本.
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, 存档副本.
`scripts/linux/nftables-fortress.sh`* * *: 添加清晰块
DNS-over-QUIC (中文(简体)).`853/UDP`)和端口 `443` TCP / UDP 直接转到 DoH 决议
有关Windows防火墙和`nftables`的公共信息.
- * * DPAPI 秘密数字 `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`* * *: 剩余数字
敏感密钥(`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, 提醒符和
`TOR_CONTROL_PASSWORD`)与`DPAPI:<base64>`(`LocalMachine`),可解译为:
飞行 PowerShell 还有Node.js.
- **托尔给双子座打电话`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` 默认进入 `generativelanguage.googleapis.com:443` 打开
SOCKS5 `127.0.0.1:9050`在*故障闭塞的*模式(没有直接泄露至清除).
- **核查 Authenticode 二进制(`scripts/integrity-check.ps1`)**:
SHA-256宣言目前监测`AdGuardHome.exe`,`node.exe`,
`unbound.exe`,`goodbyedpi.exe`,`WinDivert64.sys`和`tor.exe` 与他们的
状态和签名指纹 Authenticode.
- * GitHub(`.github/workflows/*.yml`,
`tools/check-mermaid.js`* * *: 全部 GitHub Actions 由承诺设定 SHA
不可改变,SLSA 释放时在空间站进行验证加密
(`actions/attest-build-provenance`),静态分析 **CodeQL** (单位:千美元)
CI中的JavaScript和自动图维特美人鱼.
- **套件扩充为28张检查(`scripts/test_fortress.ps1`)**: 添加
检查 28 (`ControlPort` 认证 + `DOQ_853` / `DOH_IPs` 规则)。

## [2.1.0] - 2026-12-01

### 已添加

- **完整的双语文献**: 镜像(`*.en.md`) 来源
使用 `[English](X.en.md) · [Español](X.md)` 选择器的文档,同时维护
作为主要语言的西班牙语.
- **协助Puente Tor(`scripts/tor-bridges.ps1`)**数字: 检测 Tor 块
读取 `status/bootstrap-phase` 由 `ControlPort 9051` (移徙)
与 `-EnsureControl`或持续故障(`firstFailureAt`),以及
在`tor.exe --verify-config`之后应用`snowflake`或`obfs4`,副本
`.bak-bridges-*`和与`-Undo`重置.
- **上游退休(`scripts/rotate-upstream.ps1`)**核实: 测试
决议和 DNSSEC (位数) `AD`时 `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
时间 `.env` 输入 `privacy` 仅限于 `5335`) (中文(简体)). 选入(E)`UPSTREAM_ROTATION=1`),
每日任务 `AdGuardHome_Fortress_UpstreamRotate` (04个: 00,系统),.
严格YAML变体,`--check-config`和自动回滚.
- * * 选入(`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`) * *: `ntfy` (`https://` 或
`http://127.0.0.1` / `localhost`)和Telegram(TLS 1.2 +)作为输油管的下降,
电路断裂或无保险进入紧急状态 只要发送设备,水平,
代码、 设置消息和时间 UTC(从未查询), 并有速率限制
(原始内容存档于2017-09-21). `ALERT_MIN_INTERVAL`.
- **Linux反逃逸规则(`scripts/linux/nftables-fortress.sh`)**: 图表
隔离 `inet fortress` 由 Tor 数字 UID 编辑(`id -u` 或 `--tor-uid N`),
`--dry-run`,`--check`(`nft --check -f`),`--apply`,`--remove`和`--status`.
- **套件扩充为27张支票(`scripts/test_fortress.ps1`)**: 添加
24-27次检查(无第三方的`privacy`,不询问的选入警报,出/桥)
托和旋转而不漂移).
- * CI(`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`* * *: AST 参数碰撞探测
`[switch]`,`$scriptsToCopy`,`bash -n` / `shellcheck` Q Q.
在 Linux 脚本和版本一致性中 (`package.json` / `CHANGELOG` / `README`).

### 已更正

- 将 `2.1.0` 完全整合到 `2.0.7` 稳定补丁
(DoH / HTTP2 桥, A 哨, Decoy, 分析器, 医生, YAML 发电机).
和 Docker)在空的`.env`密钥中更多`Get-FortressEnvValue`校正,
`$check`在`tor-bridges.ps1`的碰撞和单传写
(原始内容存档于2017-09-21). `rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01 (中文(简体)).

### 已更正

- **HTTP / 2桥在`scripts/doh-tor-bridge.js`**的多重性和稳定性:
重用 `ClientHttp2Session` 会话由分辨率激活
同时握手(`connectingPromise`),在
在 `withCallerTimeout` 之后的背景,以避免掉落
`unhandledRejection`,将DoH答复中的ID DNS交易正常化
cacked(RFC 8484),支持不关闭插座而不关闭插座的管道 TCP
`SERVFAIL` 个人并用安全背心写 `doh-bridge-status.json`
在Windows上的文件块之前。
- **网络保护、模型和面板 `scripts/ai_dns_guard.js`**:
正在装入 `.env` 转移前 `AGH_PORT` (`3000`),使用页眉
`x-goog-api-key`,始终适用 `heuristicVerdict` 到错误或超时
网络到双子座(通过关闭 `'SAFE'` 绕行),自动切换到
型号(`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`如果
API返回`HTTP 404`,暂停扫描31分钟到`HTTP 401/403/429`和
减少`querylog`的时间品牌,以避免虚假的C2正面.
- **在`scripts/decoy_dns.js`**的反凸和环保护: 限制
内部解析到 `tries: 1`, 用断路器保持循环活动
在AdGuard / Tor 缓慢时5分钟,修正部署的`BASE_DIR`,以及
保护`decoy-status.json`在Windows上的原子写法.
- **`.cmd`和`.vbs`(`launchers/*`)**投手: 修正覆盖
存储模式下的 `FORTRESS_DIR`, 将 CRLF 线端正常化并统一
弗朗索瓦·贝斯克里普特代表团 `.cmd` 带便携式 `node\node.exe` 下级 `SYSTEM`.
- * `scripts/watchdog.ps1`的无空缓存和假阳性自愈,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` 和 `scripts/failsafe-dns.ps1` * *:
如果无则每60 / 120 秒删除无条件 `Clear-DnsClientCache`
赔偿,`5350`与`.onion`作为`5336`桥启用.
(防止虚假退化和保存 `5336` 除外 `-AllowUpstreamFallback`),
将关于 Tor 的超时时间扩展至 12 s, 并在 `443` 进行输出检查(如果有)
节点拒绝 `80` 并期望在 `AdGuardHome` 有效停止前
写入 `AdGuardHome.yaml`.
- * 与ACL、监护者和安装者的一致性(`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1`* * *: 更新宣言
因为它已经存在,尽管`-SkipProtection`(避免重置
),继续读取S4U at `data` / `logs`,创建屏蔽规则
直接为 `AdGuardHome.exe` 的 `443`, 删除双重且只继承的任务
在 `privacy` 配置中启动 `unbound` 。
- * 假冒阳性诊断`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) * *: `Get-FortressProcessList` 总是返回
一个阵列(PowerShell 5.1,一个进程未磨损,`.Count`)
数值 `$null`),医生只分析最后15分钟的日志
(和从现在的桥开始)而不是前一天的错误.
- * 充电新代码(`install_fortress.ps1`,
`protect-fortress.ps1`* * *: 在重新发射前先停桥
(`-MultipleInstances IgnoreNew`忽略启动) 诵读守望犬,
用空ACL诱导和固定根元素.
- **默认双子座模型**: `gemini-3.5-flash-lite` (有背风)
自动改为 `gemini-2.5-flash-lite` 在此之前 `HTTP 404`).
- **Docker简介和YAML生成器(`docker/*`,`tools/*.js`)**: 添加
`healthcheck` 时间 `doh-bridge` 开始前的侧车 `adguardhome`维修
`tools/generate_config.js` 上层 YAML 分区
和 `tools/build_master_fortress.js`(无双键)以及防止
`tools/apply_*.js`和`tools/update_adguard_settings.js`注射靴子或
Tor以外的公共上游地区。

## [2.0.6] - 2026-11-30

### 已删除

- **私人邮轮**: `scripts/alert-email.ps1`, 存档副本.
SMTP和 `.eml` 生成。 电子邮件是另外一回事
DNS 服务器 分析器将警报留在
`data/analyzer-events.jsonl` 和 `analyzer.log`. (中文(简体)).

### 已更改

- **分析器(`scripts/fortress-analyzer.ps1`)**: 删除参数
`-NoEmail`和邮件通道的所有依赖关系. 赔偿、地位
事情不会改变
- **软件包版本**: `2.0.6`.

## [2.0.5] - 2026-11-30

### 已添加

- **实时分析器(`scripts/fortress-analyzer.ps1`)**: 每个
JSON状态、JSONL事件和旋转日志 检查服务,
DNS UDP / TCP, Tor Socks / DNSPort, 适配器, 防脱落规则, 心跳,
CPU,RAM,碟片,IPv6和AdGuard的直接连接. 改革服务;
DNS、防火墙和升级; 两次冷故障后重启AdGuard.
- **私人邮件(`scripts/alert-email.ps1`)**: 带有 TLS 和密码的 SMTP
DPAPI, 本地的 `.eml` 信件, 带有私人 ACL 和免费 Git 配置
(原始内容存档于2017-09-21). `config/alert-email.json`. 没有 SMTP / 收件人, 账户不会被发明:
该频道已就绪,本地`.eml`可用交付.
- **文 件 (续)`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**数字: 操作,
状态,修复,SMTP配置,边界和隐私模型.

### 已更改

- **可选桥 5336**数字: 监察者, `fortress-health.ps1` 和
检查 23 仅要求 `AdGuardHome.yaml` 声明为
上流处. 当前配置文件(`127.0.0.1:5350`) 不再生成错误
AdGuard对一座断裂的遗迹桥的验证也没有受阻.
- **测试 `AdGuardHome_Fortress_Analyzer`**: 每一分钟在S4U注册,
隐藏着一个独特的实例和5分钟的限制。 它被消灭在
解内置.
- **软件包版本**: `2.0.5`.

### 已更正

- **DNS IPv4 / IPv6 在所有**接口中: 不安全、安装器和
`repair-system.ps1` 将 `127.0.0.1` 固定在全部非循环适配器中
IP,包括WiFi,虚拟和离线. 仅在堆积时添加 `::1`
IPv6已启动; 使用 `DisabledComponents=255` 您不会触摸 IPv6 并且有
这是协议 IPv6 (英语). `fec0:...` DNS 仍为
隐藏接口 。
- **扩展**试验17: 要求 IPv4 `127.0.0.1`, IPv6 `::1`, 听
在`::1:53`的AdGuard和IPv6的实际咨询. 仍然是一套
23张支票

### 文档

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: Q: 范围,命令
通过接口检查、边界和修改DNS。
- 为Wi-Fi和IPv6读取和查找最新故障。

## [2.0.4] - 2026-11-28

全面监测Windows 11的要塞并纠正故障
这阻止了23 / 23.

### 已添加

- **记录核查`docs/VERIFICACION-2026-11-28.md`)**数字: 基准线
20 / 23, 根源, 变化, 最终证据 23 / 23和已知边界.
- **DNS音效坚固,配有**套件: 试验4、5、6和18的使用
`Test-FortressDnsQuery` 具有明确的超时、端口和RCODE, 而不是
`Resolve-DnsName -QuickTimeout` / `nslookup -port`. (中文(简体)).
- **综合赔偿(`repair-system.ps1`)**: ACL, 约束规则
3000 / 9050, 任务S4U, 硬化, 活动 DNS 和 多重 。
- **DHCP诊断(`test-dhcp-mode.ps1`)**: DHCP 规则
暂时停用,永远恢复`127.0.0.1`.
- **哈登测试**数字: 测试 1 / 3 在回环外被拒绝绑定 测试 2
要求确认 `IsTor` 测试 14 需要主动的无保障测试 16 警告
Hash 缺失 测试 19 警告 如果守望狗/监护人 被禁用 测试
21 通知`integrity-check.ps1`是否仍然存在。 套装改革
任何故障/战争 `repair-system.ps1` 如果 DNS 否, 则退出 1
就是这样。

### 已更改

- **监视犬和**守护神在今天的用户注册在S4U/Hest,以及
作为系统,因为Adguard的 `permcheck` 从ACL中删除系统.
- **`repair-system.ps1`**仅使用`-SetSystemDns`更改系统DNS.
之前把他关起来了 `127.0.0.1` 在每次运行。
-  **安装器复制** `fortress-health.ps1`,`fortress-doctor.ps1`,
`dns-probe.js`和`set-adguard-upstreams.js`,并登记表
经常账户。
- **测试 17** 如果DNS是自动的,则返回WRNA: 这就是激活。
最后的杰出,不是堡垒的失败。

### 已更正

- **心跳老(试验13)**: `watchdog.heartbeat` ACL和
活跃的看狗新鲜的心脏跳动时间为晚上10-22时.
- * 拒绝进入`fortress.manifest.json`和
`edition-hardening.report.json`(第21次试验)*: 用户读取ACL和
重现宣言(38文件).
- **NetBIOS待决(测试22)**: `network-hardening.state.json` 有写
为管理员服务 `harden-network-protocols.ps1` ExIT 0 (英语). 需求
重启总效果。

### 已修复

- 自动 DNS (DHCP) 启动规则时不解决
`AdGuard_Block_Outbound_DNS_UDP/TCP`(方案=任意,远程端口=53)状态
功能是`127.0.0.1`和`AdGuardHome_DNS_Failsafe`保存. 才不会呢
没有其他计划就停机
- 受控 DHCP 测试确认 `192.168.0.1` 路由器拒绝
DNS 即使有开放防火墙用户批准状态
最终 `127.0.0.1`.
- **软件包版本**: `2.0.4`.
- 最后套房: **23 / 23**. (中文(简体)). 在`main`分部发表
`github.com/jpscalero/adguardhome-tor-dns-fortress` 带
2.0.4. (中文(简体)). 没有创建或自动发布标签 。

## [2.0.3] - 2026-11-26

安全盘: 关闭名称的发现和 SMBv1, 路径
地方网络中毒等级及资质审核.

### 已添加

- * * 装入本地协议
[`scripts/harden-network-protocols.ps1`] *: LLMNR 已禁用
(`EnableMulticast=0`),TCP/IP NetBIOS适用于所有适配器
(`NetbiosOptions=2`)、WPAD(`AutoDetect=0`和`DisableWpad=1`)和SMBv1
(服务器和客户端) `mrxsmb10`) (中文(简体)). 保存原始状态于
`network-hardening.state.json` 并转售给 `-Undo` `-DryRun` 样本
州无动于物.
- **启动装置(`docs/INSTALACION-FACIL.md`)**: 步骤向导
对于从未使用过GitHub的人, PowerShell 链接为
下载,SmartScreen的警告和基本解决问题.
- **双击安装器(`INSTALAR.cmd`)**: 独自起来,准备
用户创建于 AdGuard Home助理, 生成 `config\.env`,
缺失时下载可移植节点, 请应用配置并启动
服务。 它包括日常护理的`COMPROBAR.cmd`和`DESINSTALAR.cmd`.
-  **22号套房检查** 数字: 核实 LLMNR, WPAD NetBIOS和SMBv1. (英语).
-  **DoH-Over-Tor桥(`scripts/doh-tor-bridge.js`)** 数字: 监听 DNS 时
`127.0.0.1:5336`(UDP/TCP),并通过DoH发送到Quad9
`127.0.0.1:9050`,验证 TLS 并发送 DO 位.
AdGuard Home不再直接向互联网开放DNS.
- **成套测试 23**数字: 核实桥梁及其听众
AdGuard在53 / 443 / 853号没有直接建立连接.

### 已更改

- **安装器:** 新 `-SkipNetworkHardening` 修改器硬化
网络在浏览器隐私后被应用. DNS 简介
进入`tor`并记录`AdGuardHome_Fortress_DoHBridge`任务
每5分钟重复一次 `-SkipUnbound` 目前仅省略 Unbound,而不是
DNS简介.
- **Uninstaller:** Q: 网络收紧并取消其地位
(原始内容存档于2017-09-21). `-RemoveData`.
- **测试套件**数字: 21至23次检查(22次当地网络检查,23次)
DoH / Tor桥和直接泄漏).
- **软件包版本**: `2.0.3`.

### 已更正

- **由 Fanga DNS 编辑 。 `http_proxy`**: AdGuard Home 只应用 `http_proxy` 联合国
HTTP客户端. `dnsproxy`在上游不支持`socks5://`,所以
DoH直奔四方9 / 云芙蕾. 现在的`tor`,`speed`和
`censorship`瞄准本地桥 `127.0.0.1:5336` 该桥是唯一一座
他在说话 `127.0.0.1:9050`。 。 。 。 无直接倒计时: 如果桥塌了,
DNS的关闭。 DNSSEC在Quad9和`.onion`保持5350有效.
- **错误 `Resolve-DnsName -Port`**: PowerShell 5.1没有这个参数. 该
Unbound(`setup-unbound.ps1`)和现在使用的套件检查
`nslookup -port=...`,也区分了服务器的实际响应.

### 移徙说明

- 第一次运行大约一个早期的 `AdGuardHome.yaml` 迁移块
DNS: NS. 保留过滤器、用户和其他密钥,创建备份并与之有效
(原始内容存档于2017-09-21). `--check-config`. 如果桥在5336不听话,则简介不适用.
- NetBIOS和SMBv1可能需要重新启动以完成修改.
无法操作的 SMBv1 打破非常旧的设备(Windows XP / 2003 和一些NAS):
使用情况 `harden-network-protocols.ps1 -Undo` 回来。

## [2.0.2] - 2026-11-25 (中文(简体)).

业务债务结算2.0.1和第五阶段跃进: 堡垒和
它不依赖第三方解决者,更好地抵制当地的操纵.

### 已添加

- * 重复解决方案本身(`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`) * *: Unbound 仅在 `127.0.0.1:5335`,
从根中解析, 有效 DNSSEC 有信心的RFC 5011和
写入查询日志。 安装者验证了官方ZIP的SHA256和
记录服务或任务; 劳伦斯先生 `-Undo`退出.
- **DNS简介(`scripts/apply-dns-profile.ps1`)**: `privacy`(重复)
),`speed`(DoH)和`censorship`(DoH,有超时状态).
- 敌对网络。 只重写 `FORTRESS-UPSTREAM` 块,
创建备份, 与 `--check-config` 有效, 如果您错过了 。 新设
在`config/.env`的`DNS_PROFILE`.
- **防排斗篷(`scripts/protect-fortress.ps1`)**: 独家ACL
用户阅读脚本/ 投手和独家访问
系统/管理员从`config`、`data`和`logs`自动回收
AdGuardHome、Tor、GoodbyeDPI和无约束监督,每5分钟重复一次;
输入防火墙规则为3000,9050,9051,5350和5335.
- **守望者守护者(E)`scripts/watchdog-guard.ps1`)**数字: 每10分钟
检查Heartbeat, 背诵看狗的任务 如果它不见了, 开始
服务,激活反逃逸规则,恢复修改后的脚本.
- **SHA256(`scripts/integrity-check.ps1`)**完整性: 数份和基准份数
从脚本和二进制 `-Create`, `-Verify` 和 `-Restore`。 。 。 。 如果一个
变了
- **浏览器隐私(`scripts/harden-browser-privacy.ps1`)**: 火花
与 `privacy.resistFingerprinting` (UTC 时区,语言用 -US),
禁用饼干和WERTC; Chrome / 没有饼干的边缘
 并带有 DoH 展开 可用 `-Undo`.
- **21号套房** 检查: 递归配置、强化任务、ACL和
恢复服务、廉正和规则。
- **CI 软件包**数字: 任务比较 `git archive` 与 `git ls-files` 这样
一个不完整的 ZIP 将永远不再发布。

### 已更改

- **发布(`release.yml`)**: `workflow_dispatch` 需要一个 `vX.Y.Z` 标记
已存在的、 进行精确的检查、 拒绝分支、 计算标题
`# Fortaleza DNS <tag>`和在出版前验证ZIP内容.
- **安装器:** 新的 `-Profile`, `-SkipUnbound` 修改器,
`-SkipProtection`和`-SkipBrowserPrivacy` 守望犬登记在
退休后和监护人一起展示
- **Uninstaller:** Q: 尊重保护、浏览器隐私和Unbound,以及
删除新的条目规则。
- **软件包版本:** `2.0.2`.

### 已更正

- **发行债务2.0.1**: 手动释放无法再装入
`main`分支或从上一个版本继承标题
从`docs/RELEASE-NOTES.md`带实际标记.

### 移徙说明

- 什么都没放出来 默认配置文件仍然是 `speed` 和
退休情况: `scripts\setup-unbound.ps1 -PackagePath <zip>` 之后
(原始内容存档于2017-09-21). `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- 释放 `v2.0.0` 应在 GitHub 上手动删除(`gh release delete v2.0.0`).
仓库许可证是必需的,不从工作流程中自动化。


- **全权证书准备(`scripts/preparar-config-inicial.ps1`)**: 拿着
创建和注入的 bcrypt 散列 AdGuard Home助手
Harden模板不要求用户编辑YAML或生成散列.
- **自动服务(`scripts/instalar-servicios.ps1`)**: 和
启动 AdGuard Home, Tor, 如果有的话, 启动 GoodbyeDPI. 如果 GoodbyeDPI 时
这太糟了
- **窗口编辑配置文件(E)`scripts/windows-edition.ps1`)**数字: 探测器
家庭、职业、工作站、职业教育、教育、企业、职业技术培训中心,
IoT和Server指定一个等级,并决定应用哪个硬化模块.
- **逐项硬化(`scripts/apply-edition-hardening.ps1`)**数字: 应用
防火墙登记册、DNS客户登记册和捍卫者审计(ASR/NP/CAF)
在 Pro 或 更多 检查 AppLocker, App Control, Creative Guard,
bitLocker, Hyper-V / Sandbox 和应用程序守护器而不启用它们; 生成
`edition-hardening.report.json` 并保持可逆状态
(原始内容存档于2017-09-21). `edition-hardening.state.json`. 承认`-DryRun`,`-Undo`和`-Edition`.
- **发行文件(`docs/EDICIONES-WINDOWS.md`)**: 完整矩阵
通过编辑,以太网的解释和特殊案例(IPv6-只,门户)
Captivates, VPN, 虚拟适配器).

### 已更改

- **`install_fortress.ps1`**: Q: 新建 `-EditionProfile` 和
`-SkipEditionHardening` 安装器显示已找到的配置文件, 复制
DoH 之后编辑脚本并应用匹配的硬化
浏览器.
- **`install_fortress.ps1`**: Q: 新的 `-SkipDiagnostics` 修改器
启动后容易安装者运行最后检查
服务,而不是更早。
- **探测套件(`scripts/test_fortress.ps1`)**: 显示如何
窗口和编辑硬化摘要而不修改检查
已添加检查 17, 该检查为 IPv4 DNS
视窗指向 `127.0.0.1` 在活动物理适配器中。
- **Uninstaller(`scripts/uninstall_fortress.ps1`)**: 恭敬坚固
在删除数据之前使用 `apply-edition-hardening.ps1 -Undo` 编辑。

### 已更正

- **模块 Fage 通过强制编辑配置文件**: `-Edition Enterprise` 时间
Pro团队启动了企业号报告 在家里可以启动
防火墙登记、DNS客户端和同一报告,因为这些
模块已声明 `Available = $true`,只查看请求的级别。
现在实际版本总是会剪切请求的配置文件(`Tier` 从未超过
`DetectedTier`)和每个模块也检查发现的层次,所以一个
家庭队不经营任何职业,职业 任何关于教育,没有他们
两个企业报告。 版面上的强制配置
显示为 `(forzado, limitado a …)`,并带有明显的通知。
- **在**控制台的腐蚀口音和符号: 视窗 PowerShell 5.1
他用 OEM 代码页和显示的套件来写 `T?nel`,
头部为`Resoluci?n`和`???`. 新的帮手
`scripts/console-utf8.ps1` 修正进程 UTF-8 输出并充电
所有剧本,所以`COMPROBAR.cmd` 现在直接处决
正确显示重音和屏蔽而不触及配置
系统。
- **管理检查 `.cmd`**: `fltmc filters` 用于
地点 `net session`在Windows之家,这是不可靠的。
- **BOM UTF-8 进入 PowerShell** 脚本: 将标题添加到 5
没有的脚本 现在CI在每次运行时都会验证
- Firefox **DoH (`harden-browser-doh.ps1`)**: `policies.json` 已写入
没有BOM, a `.fortress-bak` 在更改和 `-Undo`
恢复该副本或只删除 `DNSOverHTTPS`而不删除其他政策。
- **服务`instalar-servicios.ps1`)**: AdGuard Home 从它的安装
如果 Tor, AdGuard 或 GoodbyeDPI 曾经
并且可以肯定地重复。
- **文档**数字: Readme的模型输出 16
实际检查,解析者描述与
诱饵的模板和通知被记录为`AVISO`,而不是`FAILED`。

## [2.0.1] - 2026-11-24

### 已更正

- **不完全释放包**: 工作流程复制了带有 a 的文件夹
手动列表和 ZIP 2.0.0 发布时没有 `docker/` 和 `.github/`
(50个条目62). 现在我们用 `git archive`,这正好坑
经典文件, 不能忘记任何东西 。

## [2.0.0] - 2026-11-24

整合生产,改进生产与生产校正.
隐私未定。 没有删除任何内容: 整个1.0的事情还在工作。

### 已添加

- **不安全网络`scripts/failsafe-dns.ps1`)**数字: 每两分钟检查一次
用TCP探测器到端口53。 恢复`127.0.0.1`和反逃逸规则,如果
AdGuard回应后转移到应急(公共DNS和不规则).
永远不要踩上外星人DNS到要塞,支持`-DryRun`,`-Trace`和`-Restore`.
- **秘密的退休(`scripts/harden-env-acl.ps1`)**: 删除继承
从 `config/.env` 中,只保留系统、管理员和所有者,并保存
最初的ACL与`-Restore`.
- **节点可移植性可核查(`scripts/bootstrap-node-portable.ps1`)**: 下载
官方ZIP,检查SHA256对 `SHASUMS256.txt` 让它留在
`<fortress>\node`不碰寄存器(防止MSI1603错误).
- **罗布斯特投手**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs`和`ocultar_decoy.vbs`解析路线和`node.exe`
手提式,也当表狗运行 作为系统。
- **DoH 已禁用的浏览器(E)`scripts/harden-browser-doh.ps1`)**编号: 政策
由Chrome,Edge和Firefox产生,以免AdGuard Home与`-Undo`一起跳跃.
- **`AI_MODE`在**哨兵: `off`、`local`(阿拉马)、`aggregate`(与
盐默认)和`full`. 在`aggregate`,域从不退出球队.
- **扩展防漏规则**数字: 853 / TCP (中文(简体)).DoT)和5353 / 统一发展计划
(mDNS)以及53 / UDP和53 / TCP.
- **套房 16张**支票: `.env` ACL,规则853 / mDNS,新鲜度
心跳,失败安全任务,DoH政策和二进制完整性.
- **Uninstaller(`scripts/uninstall_fortress.ps1`)**: 功课、规矩
DNS、政策和反腐败法 `-DryRun` 和 `-RemoveData` 选项。
- **无网络试验(`tests/*.test.js`)**: en,上,信标,
本地笔迹和弹性 `node --test`.
- **CI 真实**: PowerShell 工作流程(语法+) PSScriptAnalyzer),节点
(语法+测试),配置变量, gitleaks,动作林和
马克唐林特 用`SHA256SUMS`标记自动释放.
- **模板**数字: 错误和升级问题, PR模板, `CODEOWNERS`,
`dependabot.yml`,第三方`NOTICE`和`docs/LIMITS.md`.
- **profile Docker / Linux** in `docker/`(AdGuard Home + Tor)和`docs/LINUX.md`.

### 已更改

- **没有监视器** 重新启动循环: 核查证书和 `AI_MODE`
在启动哨兵之前,探测飞行投手并施用
5分钟冷却。 消除 `wscript` 过程中发现的渗漏
生产(188个工艺)。
- **`install_fortress.ps1`**: Q: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, 副本
新脚本的注册、无担保和`.env`的ACL
安装结束。
- **`torrc.template`**: Q: 位于`SocksPort`和`ClientUseIPv6 0`的`IsolateSOCKSAuth`
以避免无声电路超时。
- **套间**数字: 从10到16次检查和最新标题。

### 已更正

- **密读跳蚤**: 从`config/.env`继承的ACL包括a
应用程序容器SID(`S-1-15-3-...`)并允许读取
双子座和小组的密码 包装应用程序。
- **无哨兵** 全权证书: 不再归为无限循环通知
等五分钟
- **`AI_MODE=aggregate` 无** 代码: 属于当地高血压而不是
失败。

## [1.0.0] - 2026-09-30

### 已添加
- **隧道托尔 SOCKS5 由上游(`AdGuardHome.template.yaml`)**数字: 将所有 DNS 的上游请求严格导向 Tor 本地 SOCKS5 代理(E)`[https://...] socks5://127.0.0.1:9050`),确保 DoH 解析从不观察实际IP地址。
- **扩展诊断套件至10个测试(`scripts/test_fortress.ps1`)**: 自动端口监测 53 UDP,代理机SOCKS5 Tor(9050),Tor本土DNS(5350),本地分辨率,`.onion`虚拟IP映射,dGA/遥测块,GoodbyeDPI驱动程序,A哨电,诱饵生成器和共享访问状态.
- **守望者的心跳和复原力(`scripts/watchdog.ps1`)**: 中央环路保护免受`watchdog.heartbeat`文件的非控制例外,以审计丢失的周期和Tor电路旋转支持(`SIGNAL NEWNYM`在端口9051通过`TOR_CONTROL_PASSWORD`).
- **初步核查和联合座位库(`scripts/decoy_dns.js`)**: 初步监测`127.0.0.1`与指数回流的连接和混合池的交通多样化(70%的学术/30%的流行网络流量),以缓解指纹识别.
-  **仓库政策** 数字: 增编 `SECURITY.md` 采用负责任的披露程序, `CONTRIBUTING.md` 与BOM和TypeScript / JavaScript stdlib的UTF-8编码标准.
- **可翻转文档**数字: 新设 `docs/WINDOWS_PORT_53_FIX.md` 一节详细列出恢复 Windows 原始配置的步骤和 `SharedAccess` 服务。

### 已更改
- **便携式参数(`tools/*.js`和`launchers/*.vbs`)**: 用`process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`替换`C:\AdGuardHome`硬码路,用`FileSystemObject`在所有VBScript无声投手中进行动态路解析.
- **托尔优化(T)`config/torrc.template`)**: `MaxCircuitDirtiness 1800` 设置(30分钟以避免电路过长), `ControlPort 127.0.0.1:9051` 能够, `HashedControlPassword` 加密指令、反审查(`UseBridges`并记录所有指示。
- **包代号(`package.json`)**: `"engines": { "node": ">=18" }`的定义,检查脚本,`postinstall`的信息通知,链接到寄存器,bug和自动页面.
- **安全港口仲裁 53(`scripts/watchdog.ps1`)**: 为避免基本操作系统服务意外结束,白单列出授权流程(`dnscache`,`svchost`,`wslhost`,`wslrelay`和`AdGuardHome`).
- **被盗的HTTP客户端(`scripts/ai_dns_guard.js`)**: 专用的HTTP / HTTPS 代理(`keepAlive: false`,`maxSockets: 4`),在连接或超时故障时强制销毁套接字,并捕获`SIGINT` / `SIGTERM` 信号以进行倾斜关闭.

### 已更正
- **UTF-8 与 BOM 一起在 PowerShell** 脚本: 改划 `install_fortress.ps1`, `watchdog.ps1` 和 `test_fortress.ps1` 将 UTF-8 改为 BOM (`0xEF, 0xBB, 0xBF`) 格式,解决 Windows 的屏蔽合成错误 PowerShell 5.1.
- **消除具有破坏性的 `ServiceDll`**数字: 修改 `ServiceDll = ipnathlp.dll.disabled` 通过一个清晰的 `IcsDnsEnabled=0`- 解决和处置未退化的老虎。
- **加工 `.env`**: 改进环境变量正则表达式的解析,以省略数值中的注释和明确引用.
