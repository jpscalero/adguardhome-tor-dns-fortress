# DNS 堡垒 - 版本注释

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> 版本说明涵盖 Tor 16.0.4、Snort 2.9.x 与端口 53。

> 此文件为发布对象提供了信息 (`body_path` 时间
> `.github/workflows/release.yml`). **仍然没有**版本编号: 和
> 工作流程计算 `# Fortaleza DNS <tag>` 并将其放得更早, 所以发布
> 新建永远不会继承上一个的编号。

基础 `2.2.2` → `2.3.0` 在 **`3.0.0`** 中演进为一体化**DNS 隐私保护、反审查规避、100% 本地 AI/XDR 与边界 NIDS**平台：`INSTALAR-TODO.cmd` 经 SHA-256 + Authenticode 校验下载 AdGuard Home、Tor 与 GoodbyeDPI，通过 API 配置管理面板且不向 CLI 暴露密码，并集成 Snort IDS（76 条规则）与本地 Fortress XDR v4.5.2。

## 3.0.0 — DNS 堡垒 + 本地 Fortress XDR v4.5.2 + Snort 76 条规则 + CI CodeQL v4

- **本地 Fortress XDR v4.5.2（`fortress-xdr/`）：** 回环 XDR 引擎（`127.0.0.1:18443`，256 位 Bearer 令牌），包含 4 个 ONNX 模型（`dga_cnn`、`tunnel_lgbm`、`pe_lgbm`、`behavior_iforest`）、fail-closed SHA-256 校验、400 条 Sigma 规则、惰性 YARA（TTL 120 秒）、**原生 `wevtapi.dll` Sysmon 读取器**、**流式 JA4（`tshark`）**、**DNS 绕过检测器**（Sysmon 3 对比 22 + `Dnscache` 缓存）、HVCI **RWX 内存扫描**、抗误报**时序图谱**，以及带孤儿进程清理与**空闲 0 MiB 显存**的**按需 8B LLM**（`Foundation-Sec-8B` + 魔鬼代言人）。
- **AI DNS Sentinel（`scripts/ai_dns_*.js`）：** 18 项本地特征（`ai_dns_features.js`）、基线（`ai_dns_baseline.js`）、白名单（`ai_dns_feedback.js`）、分诊工具（`ai-fortress-triage.ps1`）及默认采用 HMAC 隐私保护的 Fortress XDR 桥接。
- **Snort IDS 扩充至 76 条规则（`SID 1000001`–`1000133`）：** 新增 20 条经 `snort -T` 校验的 ASCII 规则（TCP/UDP/SNI DoH 绕过、DNS 隧道、`.onion` 泄漏、Cobalt Strike/Sliver/IRC C2、WinRM/WMI/SMB/Kerberos 横向移动、CertUtil/BITS/HTA/DLL/MSI LOLBins 与 NTP 突发），并在 `threshold.append` 中配置对应 `event_filter`。
- **ACL 加固与系统韧性：** `Grant-Acl` 与 `Set-FortressPathAcl` 自动清除残留显式 SID（`S-1-5-21-...`），配备分级 Watchdog v3.1 与 `doh-tor-bridge.js` 自适应电路轮换。
- **质量、CI 与文档：** **174 项测试**（`140` 项守护测试 + `11` 项 AI 测试 + `3` 项管理员测试 + `20` 项 XDR pytest 测试）、Windows + Ubuntu 7/7 CI、**CodeQL v4（JavaScript + Python）**、12 种语言全新文档、完整 v3.0.0 Wiki，以及归属 5 个里程碑（`v3.1` → `v5.0`）的 **28 项 RFC Issue（`#6`–`#33`）**。

## 2.3.0 — 综合审计 3–4k：整合发布

- **摘要**：2.3.0 版本整合综合审计阶段 3、4 和 4b–4k（超过 12 个提交），发布修复 F-01..F-31：fail-closed 隐私保护、按作用域的权限、带全局锁的并发控制、加固的 Snort、nftables 中的 IPv6 DoH、经过验证的部署以及 12 种语言的文档。
- **修复的缺陷（分组）**：安全与隐私（无静默回退、HTTP 2xx 校验、清理与 SOCKS 隔离）；failsafe 与锁（fail-closed、全局互斥锁、独立的 watchdog 和分析器）；ACL 与部署（严格 ACL、`$LASTEXITCODE`、由 `install_fortress.ps1` 和 `setup-snort.ps1` 复制 `verify_snort.ps1` 与 `uninstall_fortress.ps1`）；Snort（threshold、mutex、优化规则以及仅在 watcher 运行时忽略的伪 `2147946720`）；质量（CI、PSSA 0 个阻塞项、防存根 i18n 与校验器）。
- **重要行为变更**：failsafe 默认 fail-closed（紧急模式使用 `FAILSAFE_ALLOW_FAILOPEN=1`）；`C:\Snort` 的 ACL 按作用域应用；`Global\` 锁移除 `Users`；`nftables-fortress.sh` 阻止 443 TCP/UDP 的 IPv6 DoH；部署会复制 `verify_snort.ps1` 和 `uninstall_fortress.ps1`；PSScriptAnalyzer 无阻塞项。
- **升级说明**：主机上的 `integrity-check.ps1` 和已部署脚本仍为 2.2.10 版本；下次部署会同步 2.3.0 并重新生成清单。新文件：`config/public_suffix_list.dat` 和已部署的 `verify_snort.ps1`。仍延期：F-25（Docker 摘要）、F-26（固有风险）、F-36（清理）和 4k-mini-3（4 项次要观察）。

## 2.2.10 - 结束审计: 面板密码、临时ACL和完整的翻译

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt`已经写出了实际的密码(`$panelSecret`),清除内存,只有在经过核实的`icacls`发生ACL故障后才能写出,清除文件并中止.
- **`snort-notify.ps1`**: `.curlcfg` ACL 具有实际的SID(`S-1-5-32-544` 而不是不存在的`S-1-5-32-519`),在写出凭据前创建了空的,装甲的,并与`$LASTEXITCODE`进行核查的`notify.env` 也.
- **`lint:ps`**: 不包括 `.git`, `node_modules` 和 `dist` CI 将 parseus, BOM 和 PSSA 与相同的过滤器对齐.
- **`test_fortress.ps1`**: 使用交互式处决和`-Pause`参数进行最后暂停。
- **i18N 真实**: `check-i18n.py` 块式摘要,要求各节、长度和版本对等。 12户全译为12种语言,维基语全译为12种语言.
- **行动**: Hashes SHA-256 与 `C:\Snort`(`.gitattributes`-set EOL CRLF)100%相同 拒绝并记录了 `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 与 pin v1.0.0 重生宣言的签名.

## 2.2.10 - 全面审计: 未关闭的隐私、 已核实的安装器和12种语言

- **Snort 通知失败 - 关闭**数字: Tor 活动时没有静默的退缩到 `https-direct` 刚刚 `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`。 。 。 。 重试中 `--max-time 8`轮换 SOCKS 凭据,60's冷却和 `[WARN]` 总是画画。
- **控制**安装器: SHA-256设定为AdGuard Home v1.0.0,Tor 16.0.4和GoodbyeDPI 0.2.2 强制Authenticode 从`AdGuardHome.exe`的签字人Fatal失效,编码为1.
- **外边的秘密** CLI: 高尔夫球员: 带有独家文件密码的电子文件密码, 已销毁 ACL `finally` 立即限制ACL `PANEL-CREDENCIALES.txt` 和 `.env`.
- **不安全 宽容**: 实际的UDP DNS探测器,在打开反逃逸规则之前,有6.5s的超时,重试和服务检查 / SOCKS.
- **鼻音统一**数字: 55 调制规则,NSSM和 `snort-notify.log` 木质旋转, 哑巴表狗 / `Snort_Health`, `verify_snort.ps1` 和 `snort-manager.ps1` 与 `snort-fortress` v1.1.1.g. (中文(简体)).
- **质量**: CI带有通用BOM,PSSA屏蔽,版本检查,链接和i18N 21 个纪录片家庭,使用12种语言并更新了Wiki.

## 2.2.9 - `test_fortress.ps1`提升自身并停止犯错误

- **测试自动化(`scripts/test_fortress.ps1`)**: 如果在没有管理员许可的情况下运行,请检查角色(`WindowsPrincipal.IsInRole`),并用UAC(`Start-Process -Verb RunAs`,`-NoExit`以保存输出)重新发射到一个更高的窗口中. 如果取消UAC,请注明使用`COMPROBAR.cmd`或PowerShell作为管理员. 此前,`C:\AdGuardHome`的ACL在14号,16号,20号,21号和23号(21/28号)检查中,即使设备正常,也引发了"拒绝访问"和虚假的失误.
- **检查16个更安全的**: 使用`$env:FORTRESS_DIR`(默认为`C:\AdGuardHome`)和`Test-Path -LiteralPath... -ErrorAction SilentlyContinue`避免经允许堕胎.
- **审计和变更日志**数字: 发现 H8 在 `AUDITORIA.md` / `AUDITORIA.en.md` 和记录更正 `CHANGELOG.md` / `CHANGELOG.en.md`.
- **检查**: `test_fortress.ps1`**28 / 28**高,`integrity-check.ps1 -Verify`**49 不变的** 绿色与`integrity-check.ps1 -Create` CI和CodeQL重制的多版和底版.

## 2.2.8 - 更强大的鼻涕虫和完整的管理者

-  **55项地方规则(`config/local.rules`, `extras/snort/local.rules`)** 数字: 23条新规则(`SID 1000090` – `1000112` 对于SSH/RDP总力,ICMP扫描和洪水,从局域网外远程接入,Telnet/FTP/SMB/RDP/VNC/SSDP进入互联网,后门端口/C2(`1337, 4444, 4445, 6667, 31337`),大型 ICMP 过滤,用户代理(`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`)和下载 `.exe` / `.ps1` / `.bat` 由HTTP编辑.
- **减 Faked 阳性**: `HOME_NET`包括当地多播的`224.0.0.0/4`和LAN SSDP/UPnP(`239.255.255.250:1900`)停止标记`1000100`. 为所有 DII 新建 `event_filter` 过滤器.
- **鼻音管理器(`GESTOR_SNORT.cmd`,`snort-manager.ps1`)**: 12个选项菜单(状态,提醒,规则和SID的搜索,配置,验证,服务,旋转,ntfy通知,完整性,完整报告,任务和详细帮助)和直接模式`-Opcion N`.

## 2.2.7 - 采用第3修订版规则进行鼻涕监测

- **`verify_snort.ps1`**: 在Loopback(`SID 1000040`)对`$LOCAL_IP:3389`进行RDP测试,将`Host: wpad`发送到`SID 1000071`,并检查`SID 1000072`(`/wpad.dat` at `http_uri`).
- **统一规则(`config/local.rules`,`extras/snort/local.rules`)**: 32 Rev 3规则在ASCII与`$GATEWAY_IP`,而不是固定路由器IP.

## 2.2.6 - Tor故障时不削减DNS

- **故障安全 实际DNS探测器(`scripts/failsafe-dns.ps1`)**: 请检查access-date=中的日期值 (帮助) AdGuard Home不仅打开端口53,而且解决了真名(UDP 53到`127.0.0.1`). 如果响应但未解答(DoH / Tor bridge),激活了带有公共DNS(`1.1.1.1` / `1.0.0.1`)的紧急模式,禁用禁放规则. 独自返回`127.0.0.1`并重新启动规则.
- **如果输出失败, 监视犬重新编程 Tor (Watchdog Rettarts Tor)`scripts/watchdog.ps1`)**数字: 在Tor Fall退出后进行了2次审计(即使港口9050仍未关闭),重新设置 `tor` 在重启之间等待5分钟的服务。

## 2.2.5 - 为初学者一步安装

- **A单双击(`INSTALAR-TODO.cmd`,`scripts/instalar-todo.ps1`)**: 配属UAC的投手运行8步,从其官方页面下载AdGuard Home,Tor Expert Bundy和GoodbyeDPI,应用要塞,安装服务并检查结果. Snort是可选的 而且她最后还在想 如果缺少, 请显示向导, 不要错过 。
- **自动组件和证书(`scripts/descargar-componentes.ps1`,`scripts/asistente-adguard.ps1`)**: 由`/control/install/configure`对组件(`-SoloLista`,`-Force`)进行独家下载和提取,用户创建和面板密码则不使用浏览器.
- **外部密码** 日志: `instalar-todo.log` 不再包含小组的密码。 仅存 `C:\AdGuardHome\PANEL-CREDENCIALES.txt` 和 `config\.env`.
- **`LEEME-PRIMERO.txt`**有4个安装步骤,`scripts/instalar-snort-opcional.ps1`有`extras/snort/`.

## 2.2.4 - 鼻音2.9.x Win64 Windows 11 的 IDS 原产地

-  **参数部署和规则 `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)** 数字: 通过物理NIC进行被动检测 Npcap 与 `WinDivert` (GoodbyeDPI)有27条规则(. `SID 1000001` – `1000081` 对于被监测域,ICMP,Nmap(SYN / FIN / XMas / NULL / 有效载荷),SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS 和 WPAD.
- **持久性、通知和操作性`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**数字: NSM 系统 `SnortIDS` 服务, `ntfy` 信息为 DPAPI 使用 Tor 的密码 SOCKS5 与 *费率限制* 和IP消毒, `alert.ids` 旋转, 1 点击套件并完成还原 。

## 2.2.3 - AdGuard Home v1.0.0 未经虚假通知而核实的安全性任务

- **靴子官员AdGuard Home `v1.0.0`(`scripts/bootstrap-adguard-home.ps1`,`INSTALAR.cmd`,`docker/docker-compose.yml`)**: 自动下载或更新`AdGuardHome.exe`到`v1.0.0`,方法是检查他的官方SHA-256(带有回滚和`--check-config`而不触碰`AdGuardHome.yaml`和`.env`),并将多克的图像更新到`adguard/adguardhome:v1.0.0`.
- **检查14(`AdGuardHome_Fortress_Failsafe`)**更正: 增加`-AtStartup` + `-RepetitionDuration`扳机,安装时首先发射火力,并在`scripts/test_fortress.ps1`管理`267011`(`SCHED_S_TASK_HAS_NOT_RUN`),在首次安装时实现`28/28`.

## 2.2.2 - 全面纠正错误和路线图 5.0.0

- **简介 `privacy`非冲突防火墙操作**: Windows中的自动配置设置(`setup-unbound.ps1`,`apply-dns-profile.ps1`,`failsafe-dns.ps1`,`watchdog-guard.ps1`,`fortress-analyzer.ps1`),并在Linux(`nftables-fortress.sh`)中支持`--unbound-uid`.
- **担保/ Unbound / 托尔 /**亮点: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` 反螺旋和 `deny-any: yes` 规则 Unbound, `NumEntryGuards 1` 和 `MaxCircuitDirtiness 600` 在Tor和反DoH / WebRTC 策略中**勇敢点** 与 Chrome / 边缘 / Firefox 。
- **Sentinel AI和** 见者: `data/checked_domains.json`以24小时TTL(带清晰域)保持HMAC散列,临时隔离(`data/ai_quarantine.json`,`--list-blocked`,`--unblock`),新的`scripts/audit-filter-lists.ps1`和`decoy_dns.js`与`crypto.randomInt`.
- **发射装置和多克**数字: 被拒绝 `PATH` 盲目搜索 `.cmd` / `.vbs` 投筒容器 `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` 和 `adguard/adguardhome:v0.107.80`.
- **文件和路线图**数字: 统一西班牙语 `SECURITY.md`, `.gitattributes`GitHub 的维基百科,没有 `ipnathlp.dll.disabled` 新建 [ROADMAP-5.0.0.md](ROADMAP-5.0.0.zh.md) 以替换旧的路线图。

## 2.2.1 - 加密涂层, DoH /托尔隐私和供应链

- **桥 DoH / Tor(`scripts/doh-tor-bridge.js`)**: 没有`User-Agent`头,
*EDNS0 铺设* 128字节区块(`--padding-block`(见RFC 8467)和
RFC 1929定期轮换(`IsolateSOCKSAuth`,`--circuit-rotation-ms`).
- * `ControlPort 9051`保护(`config/torrc.template`,`tor-bridges.ps1`,
`watchdog.ps1`) * *: `CookieAuthentication 1` 默认带有支持
使用 `Get-FortressTorAuthCommand` 自动 cookie / 密码.
- * 反通道封锁 DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh`) * *: `853/UDP` 和
`443` TCP / UDP 直接提供给已知公众 DoH 决议。
- * * `.env` 与 DPAPI (`scripts/protect-env-secrets.ps1`双子座通过
托尔(Tor)`scripts/ai_dns_guard.js`* * *: 休息保护 `DPAPI:<base64>`
(`LocalMachine`)和`AI_USE_TOR=1` *未能为双子座API呼叫关闭*.
- **完整性 Authenticode(`scripts/integrity-check.ps1`)和供应链 CI**:
SHA-256 向有检查的二进制批量
Authenticode, GitHub Actions 由不可改变的SHA设定, **CodeQL** 分析,
**SLSA 验证** 在释放站和人工智能美人鱼验证器。
- **28号套房** 检查: 增加第28项`ControlPort` 认证和
`DOQ_853` / `DOH_IPs` 规则)。

## 2.2.0 - 网络和托尔连接

- **协助Puente Tor(`scripts/tor-bridges.ps1`)**数字: 靴子夹读取
由 `ControlPort 9051` (`-EnsureControl`和通过 `firstFailureAt` 持久性
应用 `snowflake` 或 `obfs4` 通过更早与 `tor.exe --verify-config` 和
与还原 `-Undo`.
- **上游退休(`scripts/rotate-upstream.ps1`)**核实: 选入
(`UPSTREAM_ROTATION=1`,每日任务 `AdGuardHome_Fortress_UpstreamRotate` 改为
04点: 00),DNSSEC(`AD`),严格的YAML变体,`--check-config`
在53号口自动回滚
- **外部选择(E)`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://`或回环)和Telegram(TLS 1.2 +)只使用设备/级别/代码/小时
UTC时没有查询和`ALERT_MIN_INTERVAL`冷却数据.
- **AntiLinux(`scripts/linux/nftables-fortress.sh`)**泄漏: 表格
堡垒` por UID numérico de Tor (`-tor-uid N `), `-干燥运行的` y `-检查 '.
- **27号套房** 检查: 增加24-27张支票(`privacy`,选择进入警报,
bridge / 输出 Tor和非驱动旋转).

## Plate 2. 2.1.0 - 电子邮件从 DNS 服务器中退出

- **退休邮轮:** 已删除 `alert-email.ps1`, 配置
SMTP和 `.eml` 留言。 邮件是另外一回事 分析师
记录他在`data/analyzer-events.jsonl`和`analyzer.log`的警报.
- **分析器:** 失踪 `-NoEmail` 和
JSON的地位依然不变.
- **套房:**仍为23张支票。

## 2.0.6页 - 分析器和私人邮件

- **实时分析器:** 任务 `AdGuardHome_Fortress_Analyzer` 每一次
分钟 `data/analyzer-state.json`状态, `data/analyzer-events.jsonl`事件
日志 `analyzer.log`。 。 。 。 改革服务、DNS、防火墙和上游重启
两次故障后护卫,并留下每次修复的痕迹.
- 可选 **大桥 5336:**只有在YAML声明的情况下才需要. 简介
目前使用 Tor DNSPort 软件 `127.0.0.1:5350` 一座断裂的遗迹桥不再有障碍
监视者检查23号
- **私人邮件:** SMTP 带DPAPI的TLS 带ACL的当地`.eml`
兵马. `config/alert-email.json`在Git外面,没有SMTP服务器,
发件人和收件人没有外部发送,只有本地消息. 我不知道,你觉得呢?
包件中不包括任何信贷或账户。
- **套房:**仍为23张支票. 23号接受5350或桥
根据上游设置.

## 2.0.5板块 -- -- 核查和关闭

完整套房返回Windows 11上的**23 / 23**. 心跳被纠正了
监督、获得宣言、杰出的网络BIOS和测试
他们可以给假阳性。 整个证据在
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.zh.md) (英语).

- **DNS 最终:** `127.0.0.1`。 。 。 。 DHCP测试了反逃逸规则,
`192.168.0.1`路由器拒绝了协商。 失败安全保留 `127.0.0.1`
以免破坏互联网
- **脚本:** 单用途补丁已合并为
`repair-system.ps1` `test-dhcp-mode.ps1`作为诊断
自动恢复。
- **试验:** 套件改革 1号出口,任何缺陷或警告t
加紧检查外部束缚, Tor输出, Faisafe激活,
并显示。

## 最重要的东西

- **自己的复发器(Unbound)**: `privacy` 配置文件从
根与本地的DNSSEC,没有Quad9或Cloudflare. 没有第三个看到模式
咨询。 需要下载 ZIP 的官方 Unbound 并验证其
SHA256 安装器不以盲脸下载二进制.
- **大桥 DoH / Tor**: AdGuard Home与`127.0.0.1:5336`会谈 桥梁
(`doh-tor-bridge.js`)升格为`127.0.0.1:9050`到Quad9DoH. 改革
生产`http_proxy`,但不包括Dnsproxy DNS。 无
如果桥塌了 DNS就关门了
- **可切换 DNS 配置文件**: `tor`(默认情况下)、`speed`、`censorship`和
(原始内容存档于2017-09-21). `privacy`. `FORTRESS-UPSTREAM`区块被重写为背心,
`--check-config`和自动回滚验证. 旧的YAML没有
通过保存过滤器、用户和其他密钥来迁移标记。
- **防排板**: 未读 ACL, 从
服务,每5分钟看狗 每隔10分钟看狗
即将出台的小组/SOCKS/控制/DNSPort规则 Unbound 和SHA256 多种
与脚本修复。
- **浏览器隐私**数字: 带有统一指纹的火狐(时区)
UTC, 语言在 -US), 隔热饼干和已禁用的 WebRTC Chrome / Edge 无
第三方饼干和直接WebRTC。 不可逆转.
- **Harden 本地协议**: LLMNR, NetBIOS 关于 TCP / IP, WPAD 和
SMBv1(服务器和客户端)具有可逆状态和`-Undo`的禁用.
关闭名称中毒和NTLM回到局域网.
- **发布2.0.2 可靠**: `workflow_dispatch` 需要一个已有的标签, 是否
精确的退出、 拒绝分支、 计算标题并验证 ZIP
包含所有版本文件。 一个CI工作重复了这个比较
在每一个推。
- **23号套房** 检查: 包括桥梁和无桥梁
AdGuard DNS直接连接.

## 安装

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

动作配置文件(可选的, 如果您的优先权是隐私, 建议):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

要回到Tor的 DoH 简介: `apply-dns-profile.ps1 -Profile tor -Restart` (英语).

## 从2.0.4/2.0.2/2.0.3更新

1. 复制 `config/.env`(不丢失) 。
2. 执行安装器; 保留已有 `AdGuardHome.yaml` 不过 `-Force`.
3. 将 `DNS_PROFILE=tor` 添加到您的 `.env` (或让配置文件写入) 。 该
安装者迁移 DNS 块并自动登录桥.
4. 运行 `scripts\protect-fortress.ps1` 应用 ACL, 守护者和
正直宣言.
5. 重启23点的套房
6. 如果从2.0.2或2.0.3升级,请运行
`scripts\harden-network-protocols.ps1`和`scripts\repair-system.ps1`
(安装器目前复制并应用硬化).
7. 重启以完成 NetBIOS / SMBv1 重运行套件和需求
0号出口 23 / 23.

## 软件包验证

ZIP与 `git archive` 生成,工作流程与
`git ls-tree -r --name-only <tag>`数字: 如果文件缺少或保留,请释放
失败。 检查他的正直:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## 包装历史

- **2.0.6** - 从DNS项目分析器和套件中提取私人邮件
无功能变化.
- **2.0.5** - 实时分析器,SMTP / DPAPI 带有`.eml`的私人邮件.
当地,可选 5336座桥和23座经上游5350改造的检查.
- **2.0.4** - 全面核查 23 / 23, ACL / 心跳, 多元, NetBIOS和
严格测试 退休。 DNS 最终 `127.0.0.1` 于
检查路由器是否拒绝 DHCP- DNS 。
- **2.0.3** - 本地协议安全补丁(LLMNR,NetBIOS,WPAD)
和 SMBv1 及 DoH / Tor 桥 关闭 dnsproxy DNS 泄漏
检查22和23套房。
- **2.0.2** - 通过标记验证的释放手册,计算体,ZIP比较
带有版本树和2.0.1的关闭债务(除清除外) `v2.0.0`,
需要存储权限)。
- **2.0.1** - 2.0.0 ZIP不完整(62个文件中的50个),因为
工作流程复制带有手动列表的文件夹 。 现在使用 `git archive`.
- **2.0.0** - 首次发行,配有Failsecurity,`AI_MODE`和Docker profile.
