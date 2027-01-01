# 🔍 完成技术审计 -- -- 护卫堡垒

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **v3.0.0 发布说明（2027-01-01）：** 生产环境实机审计 + 完整集成**本地 Fortress XDR v4.5.2**（原生 `wevtapi.dll` Sysmon、生效的 `<NetworkConnect onmatch="exclude">`、无超时流式 JA4、清理孤儿 `llama-server.exe` 实现**空闲 0 MiB 显存**、DNS 绕过检测集成 `Dnscache` 缓存、严格持久化过滤器与图谱抗误报）、**Snort IDS 扩充至 76 条**经 `snort -T` 校验的规则、`Grant-Acl` 与 `Set-FortressPathAcl` 清除残留 ACE（`S-1-5-21-...`）、**CodeQL v4（JS + Python）**以及 **174 项自动化测试 + 29/29 项实机校验**。

> **v2.3.0 发布说明（2026-12-21）：** 阶段 3–4k 的发现 F-01..F-31 已打包进 2.3.0 版本：默认 fail-closed 故障保护、按作用域设置的 Snort ACL、无 `Users` 的全局互斥锁、nftables 中的 IPv6 DoH，以及 PSSA 0 个阻塞项。

> 历史版本：0.2.2, 2.2.6, 2.2.7, 2.2.8, 2.9.20, v2.2.9 与 v2.2.10。
> 日期:30/09/2026 最新修订:18/12/2026(v2.2.10) 校对:Buffy (Codebuff) 退休:抗重力DevOps Team 情况: **100%校正和检查**

## 总判决
所有关键结论(C1至C7)和改进(M1至M20)都已完全纠正。 PowerShell脚本有UTF-8,带有BOM编码,并通过语法监测,在PowerShell 5.1和7中误差为0. 主模板通过Tor的SOCKS5代理,100%形成DNS上游流量. 港口仲裁53的运作严格采用白色清单。 节点.js客户实施专用的HTTP代理,信号管理和备份; 3. 文件包括安全政策、业务风险和正式变更记录。

---

## 🔴 遥控飞行器(故障安装或安全)

### C1 (英语). `install_fortress.ps1`不能运行 - 没有BOM,PowerShell 5.1打破 - `[CORREGIDO]`
- **解决方案已执行:**全部PowerShell(`scripts/install_fortress.ps1`,`scripts/watchdog.ps1`,`scripts/test_fortress.ps1`)脚本被转换为**UTF-8,配有BOM**(`0xEF, 0xBB, 0xBF`). 在 `scripts` 的 GitHub Actions 任务中增加了一个 `bom-check` 步骤,该步骤会自动地值出每个承诺中信头的存在.
- **核查:** `[System.Management.Automation.Language.Parser]::ParseFile()` 成功运行在 PowerShell 5.1和PS 7没有警告和错误(0个错误)。

### C2. 主模板承诺Tor,但DNS不会通过Tor - `[CORREGIDO]`
- **解决方案已执行:** At `config/AdGuardHome.template.yaml`,所有`upstream_dns`指令都更新为明确的代理格式:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
纯文字图片在`bootstrap_dns`(`9.9.9.9`,`1.1.1.2`,`149.112.112.112`)举行,`http_proxy`(更新和列表)和`upstream_dns socks5://`(实际DNS流量)之间的区别在YAML的评论中明确记载.

### C3号线 `docs/WINDOWS_PORT_53_FIX.md`建议解除`ServiceDll`的共享访问 - 断开Windows功能 - `[CORREGIDO]`
- **解决方案已执行:**`ServiceDll = ipnathlp.dll.disabled`在`scripts/install_fortress.ps1`的变异被完全消灭. 在`docs/WINDOWS_PORT_53_FIX.md`,破坏性中性部分被删除,并起草了正式的**逆转和还原**部分,记录了Windows注册(`%SystemRoot%\System32\ipnathlp.dll`)中如何反转值,以及为什么使用老虎处理的`IcsDnsEnabled=0`是明确且非入侵的方法.

### 第4类。 `watchdog.ps1`杀死任何港口 53(AdGuardHome除外) - `[CORREGIDO]`
- **解决方案已执行:** In `scripts/watchdog.ps1`(第2.5节),执行了安全的系统过程白色清单(`AdGuardHome`,`dnscache`,`dnsched`,`wslhost`,`wslrelay`). 监督员只有在程序显然属于`SharedAccess`(ICS)或与`ipnathlp.dll`文件有关的情况下才强制拘留(`Stop-Process -Force`)。 在任何其他情况下,在不中断系统进程的情况下发布输入日志。

### C5级. `ai_dns_guard.js` 如果响应无法到达`end` - `[CORREGIDO]`,则不关闭HTTP连接
- **解决方案已执行:** 在`scripts/ai_dns_guard.js`中,`aghRequest`和`askGemini`都进行了重构,以使用专用的`http.Agent`和`https.Agent`代理,配有`keepAlive: false`和`maxSockets: 4`. `'aborted'`事件增加了读者,在所有错误/超时路径上强制销毁使用`req.destroy()`的套接字,并用`SIGINT`和`SIGTERM`标志清除处理器.

### C6型导弹。 `ai_dns_guard.js`仍持有AdGuard在`.env`-`[CORREGIDO]`的平面文字证书.
- **解决方案已执行:** A 解析更严格的环境变量,这些变量忽略了评论行(`#`和`;`),并欢呼周围的匹配. `SECURITY.md`记录了最佳安全做法,`config/.env.example`增加了相关的警告.

### C7. (法语). `torrc.template`有一个指令,没有实际效果+危险值 - `[CORREGIDO]`
- **解决方案已执行:** In `config/torrc.template`,`MaxCircuitDirtiness 600`被更新(防止大规模电路churn),`ControlPort 127.0.0.1:9051`被激活,使用`HashedControlPassword`记录认证程序,为每个参数添加详细评论,如果`TOR_CONTROL_PASSWORD`建立,则`scripts/watchdog.ps1`(`Invoke-TorNewNym`)支持被添加到一个控制形式的旋转电路中.

---

## 🟡 重要性(质量、可靠性、维护)

### M1. 工作流程 CI 存在于您的磁盘上, 但不存在于 GitHub - `[CORREGIDO]` 
- **解决方案已执行:** 完整的工作流程在`.github/workflows/main.yml`起草和验证,包括交叉验证PowerShell(5.1和7),BOM检查,JavaScript语法与`node --check`,静态安全分析和验证YAML模板.

### M2. 智商只扫描总部的秘密,而不是历史性的 `[CORREGIDO]`
- **解决方案已执行:** 官方`gitleaks/gitleaks-action@v2`与`fetch-depth: 0`合并为CI工作流程,对寻找挑战或挑战的承诺的全部历史进行审核.

### M3型车 `README.md` 承诺 A 10/ 10 在一个清洁安装中失败的测试 - `[CORREGIDO]`
- **解决方案已执行:** `scripts/test_fortress.ps1`经过更新,将基于Js的可选节点模块(`ai_dns_guard.js`和`decoy_dns.js`)与信息黄色斑点(`AVISO`)分类,在8个基本服务运行时表示"DIY CRITICAL NUCLEO".

### M4. (英语). M4. `watchdog.ps1`没有时间限制或致命错误管理 - `[CORREGIDO]`
- **已执行的解决方案:** 身体状况 `scripts/watchdog.ps1`其主循环被封装为全局 `try/catch` 块来避免无声的坠落。 持续登记机制 `watchdog.heartbeat` 在启动时增加了丢失周期(> 10分钟)。

### M5. (英语). `test_fortress.ps1`不区分"停止服务"和"被他人占用的港口"——`[CORREGIDO]`
- **解决方案已执行:** 端口检查 53、9050、5350和共享准入状态现在打印出具体诊断材料,详细介绍FIP、冲突进程名称和建议的纠正行动。

### M6. (英语). M6. `decoy_dns.js`总是在不核实AdGuard Home还活着的情况下解决`127.0.0.1`问题——`[CORREGIDO]`
- **解决方案已执行:** 该`verifyConnectivity()`特性在开始发送苗苗前,被并入`scripts/decoy_dns.js`,最多5次重试和指数退缩(5至30秒),在没有AdGuard Home的情况下进入退化模式,不饱和日志.

### M7. (英语). `decoy_dns.js`没有足够多的域(他自己的指纹) - `[CORREGIDO]`
- **解决方案已执行:** 生成器被扩展为第二组流行的网络域(`POPULAR_DOMAINS`新闻,电子商务,流媒体和技术),以70%的学术和科学流量和30%的一般网络流量与动态热量(20-55s)的比例分发咨询.

### M8. (英语). `build_master_fortress.js`和`generate_config.js`有通往`C:\AdGuardHome`-`[CORREGIDO]`的硬核路线.
- **解决方案已执行:** 在`tools/*.js`的所有工具都进行了参数化,以支持`process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`,命令行参数支持,在`user_rules`后动态段检测(避免按行号进行刚性剪切)以及验证源文件的存在.

### M9. (英语). `config/.env.example`使用`ai_dns_guard.js`不明白的INI(`[TEMPLATE]`)格式 - `[CORREGIDO]`
- **解决方案已执行:** `config/.env.example`被与`CLAVE=VALOR`标准语法同化,`scripts/ai_dns_guard.js`的正则读音被改进以排除注释和剪切comks.

### M10 (英语). `launchers/*.vbs` 目标为硬核 `C:\AdGuardHome\` - `[CORREGIDO]`
- **解决方案已执行:** 三个VBScript文件(`start_ai_guard.vbs`,`start_decoy.vbs`,`start_watchdog.vbs`)现在使用`WScript.ScriptFullName`和`Scripting.FileSystemObject`来动态计算要运行的脚本路径,同时搜索当前目录和姐妹文件夹(`../scripts/`).

### M11 (英语). `package.json`没有`engines`,也没有能见度良好的`license`,或者安装脚本 - `[CORREGIDO]`
- **解决方案已执行:** 元数据在`package.json`更新,增加了`"engines": { "node": ">=18" }`,`test`和`test:health`脚本,`postinstall`信息钩,`repository`字段,`bugs`,`homepage`和MIT许可证.

### M12 (英语). 无 `CONTRIBUTING.md`, `SECURITY.md`和发行模板 - `[CORREGIDO]`
- **解决方案已执行: 制定了** `SECURITY.md`(协调外联和私人报告政策)和`CONTRIBUTING.md`(编码标准、UTF-8 BOM要求和承诺公约)。

### M13. 维基人作为一个手动的子模块生活,但没有注册为git子模块 - `[CORREGIDO]`
- **解决方案已执行:** 维基居住于其专用的官方库GitHub Wiki(`adguardhome-tor-dns-fortress.wiki.git`)中,并且与`README.md`保持同步和神通联系.

### M14 (英语). `.gitignore`不包括`wiki/`,但他们也追踪松散的文件 - `[CORREGIDO]`
- **解决方案已执行:** `.gitignore`文档精确地排除了维基的本地拷贝,并防止任何证书,缓存文件或登录的泄露.

### M15. 双重和没有独特的真相来源 `[CORREGIDO]`
- **解决方案已执行:** 建筑和正式模型图在`docs/ARCHITECTURE.md`和官方维基上建立,并建立了来自`README.md`的直接教条参考.

### M16 (英语). 缺少版本和更改日志 - `[CORREGIDO]`
- **解决方案已执行:** `CHANGELOG.md`文件是在*Keep to Changelog*和*语义版本*规格之后创建的,并详细列出了对1.0.0版本的所有修改.

### M17. 研究中未提及下列风险: GoodbyeDPI - `[CORREGIDO]`
- **解决方案已执行:** **部分"⚠️已知风险和操作极限"**被并入`README.md`,解释WinDivert驱动程序对反热系统(万卫,BattleEye)的影响,Tor进行DNS咨询的初始间隔,以及高风险TLDS的预防性过滤.

### M18 (英语). `torrc.template` 缺少 `UseBridges 0` 明确 + `ClientTransportPlugin` - `[CORREGIDO]`
- **解决方案已执行: 在`config/torrc.template`增加了**准则和解释性评论,说明如何启动`obfs4`桥梁和可连接的交通,以适应国家审查Tor网络的环境.

### M19 (英语). `torrc.template` 注释没有解释为什么每个值 - `[CORREGIDO]`
- **解决方案已执行:** 每个参数(`NumEntryGuards`,`ConnectionPadding`,`EnforceDistinctSubnets`,`AvoidDiskWrites`,`SafeLogging`)现在都有技术评论,详细说明其密码学和操作目的.

### M20 (英语). `test_fortress.ps1`不通过Tor-`[CORREGIDO]`测量实际延迟.
-  **被拒绝的解决方案:** 它被整合到 `scripts/test_fortress.ps1` 活动终点测试 `https://check.torproject.org/api/ip` 结束 SOCKS5,实时检查是否有正式Tor输出节点参加咨询(`IsTor: true`).


## 附件 - 按Windows(2026-11-25)发行的硬化版本

- **目标:** 将本地硬化适应于 Windows Home, Pro, Education and
企业不加倍或削弱DNS / Tor核心.
- **设计:** `scripts/windows-edition.ps1` 通过登记发现实际编辑
并计算一个等级; `scripts/apply-edition-hardening.ps1` 仅适用于
并保存原始状态以将它们反转。
- **安全控制:** AppLocker, App Control / WDAC, 创意卫士,
BitLocker,Hyper-V / Sandbox和应用程序守护器来自**只读**. 我不知道,你觉得呢?
屏蔽可留下设备的应用程序和功能
没有开始。 防守被设定为审计模式 绝不是封锁
- **可逆转性:** 防火墙、DNS客户注册和捍卫偏好
用 `-Undo` 恢复 desinstaller 自动运行。 那个
如果重置失败, 状态仍然不变, 以便重新测试 。
- **当地监测:**简介 家庭、职业、教育和企业
应用了Windows 11 Pro 的 `-DryRun` 模式测试,并反转了配置文件
Pro和强制企业简介,检查防火墙,DNS注册,
网络保护、受控文件夹访问和 ASR 规则返回到它们
原始价值。
- **限制: 家中的**没有本地模块可以应用. 教育和教育
企业的ImpLocker / Creative Guard 检查取决于
系统具有这些特性。 硬化不会取代政策
腾讯/GPO公司.

## 附件 - 订正2.2.5: DNS的可用性和核查(2026-12-18)

18 / 12 / 2026事件回顾(或11间无端: 第42和11条: 52 UTC用直播的AdGuard Home)和2.2.5版本发布的更正.

### H1. (英语). Failsafe没有检测到"AdGuard活着但还没有解决" - `[CORREGIDO]`
- **原因:** `scripts/failsafe-dns.ps1` 只发现端口 53 / TCP 已打开 。 与 DoH 托尔桥下, AdGuard Home 接受连接,但没有解析名称。 这些设备没有互联网,也没有启动紧急模式。
- **解决方案已执行:**Failsecurity对已知名称进行了真正的DNS(UDP 53至`127.0.0.1`)咨询. 如果AdGuard回应但不解答,则通过**紧急模式**(公共DNS `1.1.1.1` / `1.0.0.1`和反逃逸规则已禁用). 再次解决,只恢复要塞模式(`127.0.0.1` + rules).
- **核查:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` 活动 DNS 配置 `tor` （DoH 桥 127.0.0.1:5336）。

### H2. 如果出口失败, 端口9050 打开, 监视犬没有重设 Tor - `[CORREGIDO]` 
- **原因:** `scripts/watchdog.ps1` 只重设 `tor` 服务一次 SOCKS5 9050港口关闭. 带有开放端口的秋季 Tor(`Timeout SOCKS5` 时间 `doh-bridge.log`)保持不变。
- **解决方案已执行:** 如果一个端到端的审计在连续2次审计中检测到Tor的输出,守望犬会在重启之间以5分钟的等待重启`tor`服务.
- **核查:** 狗表记录 `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` 每5分钟; `tor` 和 `AdGuardHome` 作为 `Running`.

### H3. 未更新和多种老式廉政高级脚本 -- `[CORREGIDO]`
- **原因:** `C:\AdGuardHome` 有过 `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` 和 `integrity-check.ps1` 在2.2.5之前的版本中,SHA-256宣言是14/12。 该 `scripts/test_fortress.ps1` 套房给予26/28: 检查 16 (二元散列) 和检查 21 (字迹散列) 丢失 。
- **解决方案已执行:**更新到寄存器版本(`.bak-20261218-1345`复制件),重新生成带有`integrity-check.ps1 -Create`(49个文件,2.2.5)的宣言,并将`data\adguard-home.sha256`更新到签名的二进制**AdGuard Home v1.0.2**(Hash SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Authenticode签名有效来自Adcare软件有限责任公司,`32C54BF90362116E5EFE7219DABD1A5FCA64C7B9`打印).
- **核查:**`integrity-check.ps1 -Verify` → "纠正廉洁: 49个未更改的文件" `scripts/test_fortress.ps1` 套房达**28 / 28** 于 Windows 11 Pro DNS 访问 `127.0.0.1`, `example.com`, `www.wikipedia.org` 和 `www.cloudflare.com` 决议, `example.com` HTTPS 编码为 200 和 DoH 5336号行动桥

### 2.2.5版本的证据
- 发布`v2.2.5`与`fortress-v2.2.5.zip`,`SHA256SUMS`和SLSA的关照.
- 提交 `01ba1b2` 更正(补正) `v2.2.5`) 和承诺 `5ca42c1` 核查说明 `main` CI 和 CodeQL 在绿色。
- 最后套房: 关于实际设备的**28 / 28**.

## 附件 - 订正2.2.6: Snort IDS监测(2026-12-18)

审查ODS Snort 2.9.20的生产情况,并更正钓鱼机的核查、规则和许可证。

### H4. Snort的核查与Rev 3规则不相吻合 -- `[CORREGIDO]`
- **原因:** 服务 `SnortIDS`,警报和监视狗工作(0) `verify_snort.ps1` 但两次检查给了AVSO: RDP规则(`1000040`, Rev 3)只提醒流量 `$LOCAL_IP:3389` 测试把他们送到了连接门 该 WPAD TCP (`1000071`, Rev 3) 规则寻找 `wpad` 时间 `http_header` 并发送测试 `Host: facebook.com` (`/wpad.dat` 覆盖范围 `1000072` (原始内容存档于2018-09-21). SID. 还有, `config/local.rules` 保留在Rev 2(27条带口音的规则),而 `extras/snort/local.rules` 有 Rev 3(32 条带固定路由器 IP) 。
-  **被拒绝的解决方案:** `verify_snort.ps1` 向您发送请求 `Host: wpad` (自定义) `1000071`),检查SID `1000072` 与RDP相对 `$LOCAL_IP:3389` 输入 `\Device\NPF_Loopback` (自定义) `1000040`). `config/local.rules` 和 `extras/snort/local.rules` 相同之处: 32 Rev 3 规则,ASCII和 `$GATEWAY_IP` 输入 `1000050` / `1000051` 已部署副本 `C:\Snort\rules\local.rules` (退后一点, `snort -T` 有32条规则可以重新启动 `SnortIDS`).

### H5 (英语). `C:\Snort\snort-notify.ps1` 未经管理员和系统许可 `[CORREGIDO]`
- **原因:** 文件有明确的 ACL 只用于 `SERVICIO LOCAL:(RX)`。 。 。 。 值班员工作(作为 `SERVICIO LOCAL`不过 `snort-notify.ps1 -Test` 手动测试以“ 拒绝访问” 失败, `verify_snort.ps1`6张支票给了FAIL.
- **解决方案已执行:** `icacls C:\Snort\snort-notify.ps1 /reset`从`C:\Snort`(RX用户,LOCAL RX服务,F管理员,System F)手中重新获得了继承的许可证. 其他`C:\Snort`文件已经有正确的ACL.
- **核查:** 手动驱动测试返回 `OK: Notificacion manual enviada via tor-socks5`.

### 重复说明(`threshold.conf`)
- `extras/snort/threshold.append`按原产地将每个SID限制在60至300s之间. 在那个窗口内运行两次 `verify_snort.ps1` 会导致SID AVIDOS(不是 IRS 错误) 。 在重新启动`SnortIDS`或等待5分钟后,与**28 / 28 OK**完成通过.

### 2.2.6版本的证据
-  `SnortIDS` `Running`, `snort.exe` 资产, `alert.ids` 增长、就业 `Snort_Health`, `Snort_LogRotate` 和 `Snort_Notify_Watcher` 没错 `integrity-check.ps1 -Verify` 好(49个文件), `test_fortress.ps1` **28/28**和 `verify_snort.ps1`**28 / 28 问好** (包括推力测试). `ntfy`).
- 于 `main` CI 和 CodeQL 在绿色。

## 附件 - 订正2.2.7: 扩展和管理(2026-12-18)

### H6. H. 有限和虚假的SSDP正面报道----`[CORREGIDO]`
- **原因:** 国税局只有32条地方规则(SID) `1000001` - `1000081`),没有检测SSH / RDP毛力,慢扫描,洪水ICMP,远程访问,不安全协议,后门端口,ICMP过滤,用户代理和HTTP下载. 该 `1000100` (SSDP/UPnP)规则也标记了合法的本地多播到 `239.255.255.250:1900`,作为 `!$HOME_NET` 不包括多播范围。
-  **被拒绝的解决方案:**23条新规则(SID) `1000090` – `1000112` 第1次修订本 `config/local.rules` 和 `extras/snort/local.rules` (共计56个) `event_filter` 按来源分列 `extras/snort/threshold.append` 和 `C:\Snort\etc\threshold.conf` (60秒或120秒)和 `HOME_NET` 随 `224.0.0.0/4` 输入 `config/snort.conf.template` 和 `snort.conf` 已部署。 `snort -T` 与**56条**.
- **核查:** 实际发射 `1000090` (6 + SYN 改为 `$LOCAL_IP:22` 在圆环, `1000101` (SYN改为第4444号港口), `1000105` (用户-代理卷轴)和 `1000110` (乌拉圭) `.exe`当地SSDP不再生成 `1000100` 警报

### H7. (英语). 没有统一管理方案-`[AÑADIDO]`
-  **被拒绝的解决方案:** `GESTOR_SNORT.cmd` (pitcher with UAC)和 (英语). `snort-manager.ps1` (主机、ASCII、菜单和直接模式) `-Opcion N` 与 `-Lineas`, `-Sid` 和 `-VerifyArgs` 有12个选项: 一般状态、警报和SID摘要、规则和过滤器,包括SID搜索、配置、完整核查、服务监测、旋转、通知 ntfy 完整和完整的报告 `C:\Snort\log` 和详细的援助。
- **核查:**选项1-4、10-12 直接互动菜单(12) → 0) 输出正确; `verify_snort.ps1`**28 / 28 问好**.

### 2.2.7版本的证据
- `snort -T` 可以吗 **56条** `SnortIDS` `Running` `alert.ids` 生成的不断增长的测试管理器报告 `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 问好**.
- 开始 `main` CI 和 CodeQL 在绿色。

## 附件 - 订正2.2.8: 没有管理员的`test_fortress.ps1`(2026-12-18)

### H8. 套房在无特权运行时犯了错误 -- `[CORREGIDO]`
- **原因:**`scripts/test_fortress.ps1` 未检查会议是否为署长。 该 `C:\AdGuardHome` ACL 拒绝阅读 `AdGuardHome.exe`, `Get-Acl` 和 `integrity-check.ps1` 与 DoH (SYSTEM)桥梁过程没有作为未连接的显示 PowerShell (例如, `...\adguard dns\scripts\test_fortress.ps1`) (中文(简体)). 套房给了**21 / 28** 在支票14中存在错误或警告(失窃的"无注册"任务),16(`Test-Path` 与“拒绝访问”放在 `AdGuardHome.exe`), 20 (`Get-Acl` / 以"无效操作"恢复,21("修改的散列车")和23("停桥"). 服务、任务、桥梁和宣言实际上是正确的。
- **解决方案已执行:**管理器在一开始的检查(`WindowsPrincipal.IsInRole`)如果不高,脚本将重新放入一个带有UAC(`Start-Process -Verb RunAs`,`-NoExit`,`-File $PSCommandPath`)的提升窗口,并返回代码1. 如果取消UAC,请注明使用`COMPROBAR.cmd`或PowerShell作为管理员. 请检查access-date=中的日期值 (帮助) 16 默认使用 `$env:FORTRESS_DIR`与 `C:\AdGuardHome`,默认使用 `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. 其他支票和`COMPROBAR.cmd`没有变化。
- **部署:** `scripts/test_fortress.ps1` 更新到 `main` (承诺) `e3487c3`,复制到 `C:\AdGuardHome\test_fortress.ps1` 并与本地工作副本同步。 `integrity-check.ps1 -Create` 重生成 `fortress.manifest.json` 和 `config\baseline` (49个档案).
- **核查:**`test_fortress.ps1`**28 / 28**高档 `integrity-check.ps1 -Verify`**49 不变** 文件 `snort -T` 和 `verify_snort.ps1` 无改动的CI和 CodeQL 绿色在 `e3487c3`。 。 。 。 没有管理员的路径(UAC和高窗口)没有交互启动,以避免在用户会话中打开UAC. 0错误和性能高的语法得到了验证.

### 2.2.8版本的证据
- 更换后设备的状况: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` 和 `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (最后结果0)和 `AdGuardHome_Fortress_DoHBridge` `Running` 任务 `test_fortress.ps1` **28 / 28** **49 / 49** 完整性 CI 和 CodeQL 绿色在 `main` (`e3487c3`).

## 审计终结 v2.2.9 (2026-12-18)

- **未关闭** 隐私: `scripts/snort-notify.ps1` 没有沉默的退缩者 `https-direct` 仅使用活动托尔 `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`。 。 。 。 60号后退 `--max-time 8`旋转袜子并建造 `[WARN]`.
- **供应链**: `scripts/descargar-componentes.ps1` 套装版本和SHA-256(AdGuard Home v1.0.0, Tor 16.0.4, (英语). GoodbyeDPI 0.2.2和0.2.2. 运输 Authenticode 有效的从 `AdGuardHome.exe`.
- **秘诀**：通过临时文件设置独占 ACL 的密码（无 CLI 参数），立即为 `PANEL-CREDENCIALES.txt` 和 `.env` 设置 ACL。`-SkipEnvAcl` 开关作为 `install_fortress.ps1` 的文档化 opt-in 存在，仅跳过该 ACL。
- **可用性**: `failsafe-dns.ps1` 使用实际UDP(`TimeoutMs=6500`探测器 重试 服务检查 / SOCKS 9050 在紧急情况前
- **刺激和质量**数字: 调制规则,旋转NSSM日志,mutex表狗 / `Snort_Health`,CI有通用BOM,PSSA阻塞器,链接,版本以及12种语言的i18N 21个家庭.

## 审计结束v2.2.10(2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` 包含 `Password:` 剩余引用为空 `$Password`。 。 。 。 即将退休 `$panelSecret`记忆清理和监测 `$LASTEXITCODE` 之后 `icacls` 在写密码之前。
- **`snort-notify.ps1`**: Q: `S-1-5-32-519` SID在Windows上并不存在. `.curlcfg`的ACL现在使用`S-1-5-18:F`(SYSTEM),`S-1-5-32-544:F`(管理者)和`S-1-5-19:R`(LOCAL SERVICE). 该文件将被创建为空和软,只有在 `icacls` 返回 0 时才写 URL/ 令牌. 失手则除而堕胎.
- **秘密和反腐败法**: `instalar-todo.ps1` 和 `preparar-config-inicial.ps1` 检查 `$LASTEXITCODE` 在写秘密之前 `Save-NotifyEnv` 应用相同的模式。
- **林特语Name**: `tools/check-ps-syntax.ps1` 和 `tools/check-ps-param-collisions.ps1` 排除 `.git`, `node_modules` 和 `dist`. `npm run lint:ps` 出来与0与 `node_modules` 现在。 PSSA和CI使用相同的过滤器.
- **UX**: (中文(简体)). `test_fortress.ps1`增加`-Pause`,互动处决自动暂停.
- **i18n (韩语)**: `check-i18n.py` 禁止摘要, 要求分区等值 80%, 长度比 / 段落和当前版本 `README`, `AUDITORIA`, `CHANGELOG` 和 `RELEASE-NOTES`。 。 。 。 21 / 21个家庭全译为12种语言,维基语录为12种语言.
- **现场操作（已验证）**：`C:\AdGuardHome\AdGuardHome.exe` 为 **v1.0.2**（`--version`），SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`，`Valid` 签名来自 `Adguard Software Limited`；安装器与 Docker 均固定同一已验证版本 **v1.0.2**（amd64 SHA-256 `3ebb7126f159271870586c591a5506225f9e3aeea933b3b9a21f0a00cf13c04a`）。
- **`VER_SNORT.exe`**：来自 `jpscalero/snort-fortress` v1.1.0 的未签名 WinForms 查看器（`FileVersion 0.0.0.0`，SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`）已备份并从 `C:\Snort` 移除；联合部署使用 `COMPROBAR_SNORT.cmd` 和 `GESTOR_SNORT.cmd`，Snort 规则覆盖端口 42、4444 与 5336。
- **网络警报**: `1000060` / `1000061` / `1000062` / `1000070` 观测到 `alert.ids` 是人工合成的 `verify_snort.ps1` 和 mDNS 来自局域网邻国的`192.168.0.93/.108/.115` 和链接本地IPv6 `fe80::...` 其他设备)。 主机没有IPv6 Link-local). `1000105` (用户代理) `curl`与测试对应 `curl`。 。 。 。 应用本地硬化: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` 在活动适配器和 `Dnscache\Parameters\EnableMDNS=0`.
- **EOL和哈谢斯**: `.gitattributes` 设定 CRLF 用于 `*.ps1`, `*.cmd` 和 `*.rules` 共享的9份文件 `C:\Snort` 具有相同的SHA-256(`match=True`).

## 附录 — 2026-12-19 综合审计（工作分支）

在分支 `auditoria/integral-20261219` 上完成全面技术审查（基线 `52cd3ea`，版本 2.2.10 未变更）。更改位于本地提交中，尚未部署到真实 Windows 系统，也未推送到远程。

### 已确认并修复的缺陷

- **默认 fail-closed 的 failsafe**：`failsafe-dns.ps1` 在 AdGuard 无法解析时保留本地 DNS 和防泄漏规则；带公共 DNS 的紧急模式仅在 `-AllowEmergencyFailOpen` 或 `FAILSAFE_ALLOW_FAILOPEN=1` 时启用，在状态变更后发送告警并重置 IPv6 DNS `::1`。
- **跨进程并发**：在 failsafe、watchdog、watchdog-guard 和 health 中共享 `Global\FortressStateLock`；使用 `Global\FortressWatchdog` 和 `Global\FortressFailsafe` 互斥锁；`AdGuardHome.yaml`、规则和服务的修改均在同一锁下进行。
- **告警**：`fortress-health.ps1` 和 `snort-notify.ps1` 校验 HTTP 2xx 状态码，异步读取 stdout 和 stderr，为每次发送隔离 SOCKS 电路，清理控制字符，并在互斥锁下以原子替换保存限流状态。
- **AI DNS Guard 与 Decoy DNS**：在 `aggregate` 模式下不会以明文发送或记录域名；封禁前校验域名，规则应用后再以原子方式保存隔离区；备用模型改为 `gemini-3.8-flash`；诱饵查询使用随机子域绕过缓存并复用单一解析器。
- **Snort**：`setup-snort.ps1` 部署 `threshold.conf` 并记录 `snort.exe` 的 SHA-256；缺少 `SnortIDS` 服务时 `instalar-snort-opcional.ps1` 不再成功退出；`snort-logrotate.ps1` 使用服务互斥锁；`revert_snort.ps1` 保留之后添加的 PATH 项；`verify_snort.ps1` 通过本地监听器测试 HTTP 规则而无需外网流量；DNS 泄漏规则不再排除网关；新增 DoQ 规则 1000113。
- **权限**：`protect-fortress.ps1` 和 `repair-system.ps1` 将 `data`、`logs` 和 `config` 限制为 SYSTEM 和 Administrators。

### 限制与待办事项

- 已执行的测试为单元测试和静态检查（Node、Python 和 PowerShell 分析）；未对 DNS、防火墙、Tor、计划任务或实时 Snort 执行动态测试。真实机器上的验证需要授权和维护窗口。
- Snort 2.9 不检查 HTTP/3 和 ECH；apex 提取使用常见后缀列表而非完整 Public Suffix List；Snort 网络变量为静态值，DHCP 更改 IP 时不会重新计算。
- `privacy` 配置文件的直接递归不提供与 `tor` 配置文件同等的匿名性。

## 附录 — 第三阶段：取证修复与验证（2026-12-19）

针对分支 `auditoria/integral-20261219`（基线 `8419caa`，版本 2.2.10 不变）第二次审计的修复。未推送、发布或部署；DNS、防火墙、服务、计划任务和 Snort 测试均使用模拟、mock 和临时目录。

### 已修复缺陷与证据

- **P0 failsafe 故障关闭**：按配置文件应用并验证规则和 DNS（`tor`/`speed`/`censorship` 使用 7 条基础规则；`privacy` 使用 5 条基础规则和 4 条专用规则，并关闭全局规则）。检测缺失、禁用或配置错误的规则（动作、方向、协议、端口、地址或程序）并重新创建；检查 IPv4 和 IPv6；返回成功、部分成功或失败（退出码 0/2/1），并发送 `FAILSAFE_RESTORE_PARTIAL` 和 `FAILSAFE_RESTORE_FAILED` 告警；启动 AdGuard 后要求真实解析，并在释放锁后发送告警。同时修复 `.env` 的 CRLF 解析。
- **P0 repair-system ACL**：逐个文件和目录应用 `/inheritance:r /grant:r`，不把 Users 传播到 `config`、`data` 和 `logs`；移除 Users、Authenticated 和 Everyone 的显式 ACE；校验受保护继承和允许的 SID，任何失败返回代码 1。`config`、`data` 和 `logs` 仅允许 SYSTEM 和管理员；根目录和 `scripts` 保留 Users 读取权限；新文件继承受限 ACL。
- **P1 AI DNS Guard**：仅在 AdGuard 确认 `set_rules` 后保存隔离列表；持久化错误向上传播，`blockDomain` 返回假，规则回滚带重试，Windows 原子写入带备份和回滚。校验 RFC 标签、IP 和解封 CLI；使用真实 Public Suffix List 的精确、通配和例外规则；除 `full` 模式外对日志中的域名进行脱敏。
- **P1 Snort 与完整性**：在仓库和部署两种布局中定位安装脚本；setup 失败、缺少 NSSM、`SnortIDS` 服务不存在或无法启动时返回错误；`verify_snort.ps1` 强制校验 SHA-256 sidecar；新增每 15 分钟运行的 `Snort_NetRefresh` 任务，并在集成期间获取 Snort 互斥锁和全局状态锁。
- **P1 并发与 P2 技术债**：使用显式 DACL 的互斥锁（SYSTEM 和管理员完全控制；LOCAL SERVICE 具有 Modify 与 Synchronize；不含 Users）；watchdog、桥接、53 端口、服务和 `AdGuardHome.yaml` 的修改均在锁内；GoodbyeDPI 冷却 300 秒；curl 引号转义把单反斜杠变为双反斜杠；Decoy DNS 默认 90–240 秒；下载真实 PSL 并动态重算 Snort 网络变量。

### 锁覆盖范围与剩余限制

- **由 `Global\FortressStateLock` 保护**：failsafe 的 DNS 和规则变更、启动 AdGuard 与真实解析检查、watchdog 服务和任务的启动、停止与重启、53 端口仲裁、`bind_hosts` 更新、重复进程终止、守护任务重建、watchdog-guard 写入，以及 `snort-health`、`snort-logrotate` 和 `setup-snort` 的变更。告警状态使用独立互斥锁 `Global\FortressAlertState`，Snort 在获取全局锁前先获取 `Global\FortressSnortService`。
- **按设计不进入全局锁**：通过 Tor、ntfy 或 Telegram 发送告警在释放锁后执行；健康和审计探测只读；心跳与日志轮转不需要该锁；watchdog 的唯一性由 `Global\FortressWatchdog` 保证；AI DNS Guard 和 Decoy 使用 AdGuard API 与原子文件，因此不获取全局锁；`snort-notify` 使用自己的 `Global\FortressSnortNotify` 互斥锁。
### 第 4 阶段附录 — e8a597b 审计后的取证修复

- **高危已修复**：`revert_snort.ps1` 移除 `Snort_NetRefresh`；`setup-snort.ps1` 取消 `$PSCommandPath` 回退，限制 `C:\Snort` ACL，读取/比较前加锁，比较 `threshold.conf` 与 NPF GUID，强制 SHA-256 sidecar。
- **并发与机密**：`.curlcfg` 授予 `LOCAL SERVICE:M`；`Global\Fortress*` 互斥量排除 `BUILTIN\Users`；`fortress-analyzer.ps1` 和 `apply-dns-profile.ps1` 使用全局锁；failsafe 加锁失败时退出码为 2；`alert-state.json` 在互斥量下原子写入；`watchdog-guard.ps1` 锁内无等待并执行真实 DNS 探测；`snort-logrotate.ps1` 在 `finally` 中释放互斥量。
- **ACL 与完整性**：`repair-system.ps1` 限制 `AdGuardHome.yaml` 和敏感日志；`protect-fortress.ps1` 校验继承/SID，失败时退出码为 1。
- **AI DNS Guard**：从启发式和 Gemini 中排除 Decoy 名称 `d[0-9a-f]{10}.`；损坏的隔离区从 `.bak` 恢复或抛错且不覆盖。
- **其他**：`HOME_NET` 增加 IPv6 `::1/128` 和 `fe80::/10`；为 SID 1000020–1000028、1000030、1000080、1000081 增加 `event_filter`；Telegram 记录本地通道。
### 第 4b 阶段附录 — 1dba99e 审计后的针对性取证修复

- **A3 已修复**：`C:\Snort` 整棵树为 SYSTEM/Administrators Full；`LOCAL SERVICE` 仅在 `bin`、`etc` 和 `snort-notify.ps1` 获得 RX，在 `notify.env` 和 `alert.ids` 获得 R，仅在 `log\notify` 和 `state` 获得 Modify。绝不对 `bin\snort.exe` 或 SYSTEM 运行的 `.ps1` 授予 Modify。每个关键子目录都验证继承已保护。
- **A5 已修复**：`fortress-analyzer.ps1` 使用自己的 mutex `Global\FortressAnalyzer`（从不使用 watchdog 的），然后使用 `Global\FortressStateLock`；`apply-dns-profile.ps1` 将备份复制放入 `try...finally`。
- **B4 已修复**：`watchdog-guard.ps1` 让 `-Verify` 留在锁外，但在 `-Restore` 和重启前重新获取 `Global\FortressStateLock` 并在 `finally` 释放；锁被占用时跳过恢复并记录。
- **B13 已修复**：`isDecoyDomain` 要求父域名属于与 `decoy_dns.js` 共享的真实池（`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`）；前缀 `d<10 hex>.` 加外部域名不再视为 decoy。
- **B12 已修复**：SID 1000050、1000051、1000081 规则排除 `127.0.0.1` 和 `::1`；无 IPv6 loopback 误报。
- **部分加固**：`Assert-SnortScriptNotUserWritable` 检查父目录、`ChangePermissions`/`TakeOwnership` 并拒绝 SYSTEM/Admins 之外的 SID；`Write-FortressTextAtomic` 使用事务式 `.bak-` 备份；`setup-snort.ps1` 在缺少 `fortress-health.ps1` 或锁时中止；`revert_snort.ps1` 遵循 `$env:FORTRESS_DIR`。
- **测试**：新的行为测试（A3、A1、A5、B4、B12、B13）包含在 `npm test`。需要管理员权限的模拟（`health_simulation.ps1`、`acl_simulation.ps1`、真实 Snort ACL）不在 `npm test` 中：请在提升的 shell 中运行 `npm run test:admin`。`npm test` 必须在普通非提升 shell 中通过；`npm run test:all` 运行两者。
- **限制**：PSL 跳过内部 `*` 规则，O(N) 查找且不自动更新；Snort 2.9 不检查 HTTP/3 和 ECH；验证为静态和模拟，非真实环境。
- **剩余限制**：Snort 2.9 不检查 HTTP/3 和 ECH；`Snort_NetRefresh` 每 15 分钟运行一次，因此 DHCP 变更最多需等待该间隔；`privacy` 配置不提供 Tor 级别的匿名性；动态测试仅限模拟，未修改真实 DNS、防火墙、服务或任务；PSL 是下载的快照，需要定期更新；AI DNS Guard 回滚规则时若 AdGuard 不可用，剩余风险会记录到日志。本节更新了上一节关于手动 PSL 和静态网络变量的限制说明。

### 附录 阶段 4c — 修复 4075f12 部署暴露的 C1 和 C2

- **C1 已修复**：`protect-fortress.ps1` 在构建 `$grantArgs` 时给每个 `icacls` 授权加括号，使数组包含独立的 SID，而不是一个拼接参数；如果 `icacls` 返回非 0 代码，则抛出错误并以代码 1 退出。
- **C2 已修复**：`setup-snort.ps1` 比较 `revert_snort.ps1` 解析后的源路径和目标路径；如果相同，则写入 `Write-Verbose` 消息并跳过复制，而不是失败。
- **测试**：`npm test` 包含 C1（独立授权及 `icacls` 非 0 时明确失败）和 C2（源等于目标时不报错）的行为测试；测试使用临时目录，不修改主机。

### 附录 阶段 4d — watchdog.ps1 自复制与 protect-fortress 退出码传播

- **C1b 已修复**：`setup-snort.ps1` 使用 `Copy-SnortRevertIfNeeded` 和新参数 `FileName` 复制 `watchdog.ps1`；如果源与目标相同，则写入 `Write-Verbose` 并跳过复制，而不是失败。
- **C3 已修复**：`install_fortress.ps1` 在 `protect-fortress.ps1` 之后检查 `$LASTEXITCODE`；若失败，则显示带退出码的错误并以该码退出，不打印绿色消息。
- **测试**：新增 fixture `tests/fixtures/fase4d_c1b.ps1`（源等于目标时不报错，不同时执行复制）以及 `tests/guard.test.js` 中的两个新测试。

### 附录 阶段 4e — harden-env-acl 不再授予所有者 Modify 并传播其退出码

- **C1 已修复**：`harden-env-acl.ps1` 不再在 `.env` 上授予所有者 `Modify`；如存在旧的 owner ACE，则用 `/remove:g` 移除，只保留 SYSTEM 和 Administrators 的完全控制。每次 `icacls` 后检查 `$LASTEXITCODE`，失败时以代码 1 退出。
- **传播已修复**：`install_fortress.ps1` 在 `harden-env-acl.ps1` 后检查 `$LASTEXITCODE`；失败时显示带退出码的错误并以该码退出，不打印绿色消息。
- **测试**：新增 fixture `tests/fixtures/fase4e_c1.ps1`（临时文件含当前用户的 ACE，运行真实脚本并验证 ACE 消失）以及 `tests/guard.test.js` 中的两个新测试。

### 附录 阶段 4f — test_fortress 的警告不是失败以及 install_fortress 中的 exit 传播

- **test_fortress.ps1 已修复**：分离 `$failCount` 和 `$warnings` 计数器；信息性警告不再计为失败。没有真实失败时即使有警告也以代码 0 退出，仅当 `$failCount -gt 0` 时以代码 1 退出。失败或出错的测试会递增 `$failCount`。
- **install_fortress.ps1 已修复**：在步骤 `[6/6]` 中检查 `test_fortress.ps1` 之后的 `$LASTEXITCODE`；exit 1 时以红色显示错误并以代码 1 退出，其他非零代码则传播该代码，exit 0 时继续。在末尾添加显式 `exit 0`，确保没有真实失败的安装成功结束。
- **测试**：`tests/guard.test.js` 中新增两个静态测试，验证 fail/warn 分离和基于 `$failCount` 的退出码，以及 `install_fortress.ps1` 的 `$LASTEXITCODE` 检查和末尾 `exit 0`。

### 附录 阶段 4g — Assert-SnortScriptNotUserWritable 允许 RX 且只拒绝 write

- **C1 已修复**：在 `fortress-health.ps1` 中，`Assert-SnortScriptNotUserWritable` 的叶子文件检查现在区分读取与写入；仅当非特权 SID 具有写入位时才拒绝（`Write`、`Delete`、`DeleteSubdirectoriesAndFiles`、`ChangePermissions`、`TakeOwnership`，以及组合的 `Modify`/`FullControl`）。允许 `Read`/`ReadAndExecute`，与父目录检查保持一致。
- **原因**：`C:\AdGuardHome\setup-snort.ps1`（根目录）按 `protect-fortress.ps1` 的设计具有 `Users:RX`；旧检查拒绝它，导致 6a-redeploy #3 中 `setup-snort.ps1` 失败。
- **测试**：新增 fixture `tests/fixtures/fase4g_a1.ps1`（A：接受 RX，B：拒绝 M，C：无 Users 接受，使用真实 `icacls` 操作临时文件）以及 `tests/guard.test.js` 中的两个新测试。已更新 fixture `fase4b_a1.ps1`，因为其对叶子文件 `Users:Read` 的断言反映了旧行为（缺陷）；新行为验证接受 RX 并拒绝 M，由 `fase4g_a1.ps1` 补充。

### 附录 阶段 4h — harden-env-acl 按特权 SID 处理以及重启 Snort_Notify_Watcher

- **C1 已修复**：`harden-env-acl.ps1` 将 `/remove:g $owner` 块替换为对允许的 SID（`S-1-5-18`、`S-1-5-32-544`）的检查，并按 SID 使用 `/remove:g` 移除非特权 ACE。原因：在提升的 shell 中 `$owner` 是 `BUILTIN\Administrators`，`/remove:g` 会删除刚授予的 ACE，而使 `jpsca` 的 ACE 保持原样。
- **setup-snort.ps1 已修复**：部署 `snort-notify.ps1` 后，如果 `Snort_Notify_Watcher` 正在运行，则停止并重新启动它。原因：`MultipleInstances=IgnoreNew` 使重新部署无法加载更新后的脚本。
- **测试**：`tests/guard.test.js` 中新增两个静态测试，验证不含 `/remove:g $owner` 的按 SID 块以及 `Snort_Notify_Watcher` 的重启。阶段 4e 测试中的过时断言已更新以反映新行为。

### 附录 阶段 4i — snort-notify 不再以 LOCAL SERVICE 对 state 执行 icacls

- **C1 已修复**：`snort-notify.ps1` 在 `Initialize-NotifyQueue` 中不再对 `C:\Snort\state` 和 `notify-queue.json` 执行 `icacls`；LOCAL SERVICE 对这些由 SYSTEM/Administrators 拥有的既有路径没有 WRITE_DAC，进程启动时会以代码 1 退出。该函数仅在缺失时创建空的 `notify-queue.json`；`state` 的 ACL 由 `setup-snort.ps1` 中的 `Set-FortressSnortAcl` 维护。
- **启动即写日志**：第一条日志行（`Watcher snort-notify iniciado...`）在 `Initialize-NotifyQueue` 之前写入，且调用位于 `try/catch` 中，失败时记录 `Write-NotifyLog 'WARN'` 而不终止进程。
- **A2 保持不变**：保留对临时 `.curlcfg` 的 `icacls`，使用 `*S-1-5-19:M`。
- **测试**：`tests/guard.test.js` 新增两个静态测试，验证 `Initialize-NotifyQueue` 不执行 `icacls`、`.curlcfg` 使用 LOCAL SERVICE:M，以及日志在队列初始化之前写入。

### 附录 阶段 4j — 审计 P0/P1/P2、可部署的 Snort watcher 与文档

- **已修复 P0（F-02、F-03、F-04）**：`snort-logrotate.ps1` 在每次轮换后重新对 `alert.ids` 应用受限 ACL（SYSTEM/Administrators Full；LOCAL SERVICE 只读）；`fortress-health.ps1` 将 `fortress-health.ps1` 纳入 ACL 计划与验证（LOCAL SERVICE:RX）；`Save-NotifyQueue` 使用带 GUID 的唯一临时文件、Modify ACL（`*S-1-5-19:M`，非 FullControl）、检查 `$LASTEXITCODE` 并原子替换，出错时清理临时文件。
- **已修复 P1（F-05、F-06、F-07、F-08、F-10、F-11）**：CI 执行 `npm test` 并移除过时的 Snort 排除项；PSScriptAnalyzer 为 0 条阻塞规则（在 `failsafe_simulation.ps1` 中重命名 `$Profile`，并对函数和 mock 中使用的参数合理抑制 `PSReviewUnusedParameter`）；`rotate-upstream.ps1` 使用 `Global\FortressStateLock` 串行化，锁失败时以代码 2 退出；`setup-snort.ps1` 在启动 `Snort_Notify_Watcher` 前应用 ACL，覆盖 Ready 和 Running 状态并在 5 秒和 30 秒后验证，添加 5 分钟周期触发器，原子写入 `snort.conf`、`local.rules` 和 `threshold.conf`，并在 `-RotateTopic` 和 `integrity-check -Create` 后检查 `$LASTEXITCODE`；`snort-health.ps1` 监控状态、`LastTaskResult` 和 `Snort_NetRefresh`；`watchdog.ps1` 按进程名过滤，限制重试次数并在达到上限后告警，从配置推导 Snort 路径；`test_fortress.ps1` 添加第 29 项 Snort 检查作为可选警告；`setup-unbound.ps1`、`protect-fortress.ps1`、`protect-env-secrets.ps1` 和 `install_fortress.ps1` 检查 `$LASTEXITCODE`。
- **已修复 P2（F-12、F-13、F-14、F-15、F-17、F-18）**：12 个 `AUDITORIA` 文件记录 `-SkipEnvAcl` 仍然存在；`snort-notify.ps1` 在不泄露秘密的情况下添加 `InnerException` 类型，入队时平衡 `suppressedBySid`，并记录 `SNORT_NTFY_STRICT_TOR`；`decoy_dns.js` 不将 `ENOTFOUND`/`ENODATA` 计为连续失败；`uninstall_fortress.ps1` 移除四个 Snort 任务；`dns-probe.js` 和 `ai_dns_guard.js` 使用密码学 RNG。
- **推迟到 4k**：F-10（watcher 重启的完整指数退避，保留 180 秒基线和 3 次尝试上限）、F-16（nftables 中的 IPv6 DoH）、F-19、F-20、F-23、F-24、F-25、F-26、F-27 和 F-28（merge、版本、push 和 release）。
- **测试**：`tests/guard.test.js` 为 F-02..F-18 增加静态和行为测试；`npm test`（109 项测试）、`lint:ps`、无阻塞规则的 `PSScriptAnalyzer` 以及配置、链接、版本、i18n 和 Markdown 验证器均通过。

### 附录 阶段 4k — 发布前全面修正

- **阻断项（F-29、F-30、F-31）**：`snort-health.ps1` 仅在 `Snort_Notify_Watcher` 为 `Running` 时忽略 `2147946720`（`0x800710E0`）；`verify_snort.ps1` 由 `install_fortress.ps1` 和 `setup-snort.ps1` 部署；`uninstall_fortress.ps1` 加入 `$scriptsToCopy` 并移出 CI 排除列表，`install_fortress.ps1` 仍保留并说明原因。
- **重要项（F-16、F-32、F-34、F-10、F-19）**：nftables 在 443/TCP 和 UDP 上阻断 IPv6 DoH；PSSA 移除 `PSAvoidUsingInvokeExpression` 排除；`rotate-upstream.ps1` 写状态失败时发出警告；`watchdog.ps1` 应用 180/360/720 秒指数退避，最多 3 次重试；行为测试位于 `tests/fixtures/fase4k_behavior.ps1`。
- **文档（F-35、F-33、F-20）**：109 项实际测试，README 改为 56 条规则与 29/29，并修正版本说明翻译。
- **延期**：F-25、F-26、F-28 与残留 F-36（动态验证未执行）。

### 附录 阶段 4l — v2.3.1 安全与完整性修复（分支 fix/v2.3.1-fase4l）

- **安全与完整性（A-01、A-02、A-04、A-05、A-06、A-07、A-09、A-10、A-11、A-17、A-18、A-19、A-20、A-21、A-22、A-23、A-24）**：`decoy_dns.js` 导入时无副作用；Snort `-RefreshNetwork` 封闭流程并使用 `snort.exe -T` 校验；`$PSScriptRoot` 路径优先及独立模式；`snort-health.ps1` 在 PowerShell 5.1 下使用 ISO-8601 UTC 日期和 0/1/多项的 JSON 数组；`revert_snort.ps1` 回滚不留下不一致的 manifest；UDP 5350 规则；可验证的 ACL 备份；密钥不保留明文 `.env` 副本并进行 DPAPI 往返校验；安全的 `.env` 解析器；DPAPI fail-closed（退出码 4/5）以及 tor/speed/censorship/privacy 配置；域名规范化与精确 `MALICIOUS` 判定；Unbound 强制 SHA-256；`instalar-todo.ps1` 路径与错误传播；obfs4 拒绝控制字符；`fortress-doctor.ps1 -Fix` 使用 StateLock；AdGuard Home manifest 在验证来源、SHA-256、Authenticode、签名者、版本和复制结果后仅更新 `AdGuardHome.exe`，含备份与回滚；nftables 拒绝 root UID，单一事务，`nft --check` 与 `trap EXIT`。
- **并发与 IPv6（A-13、A-14、A-15）**：共享 mutex 使用显式 DACL、线程所有权、受控重入和安全双重释放；IPv6 检测包含 `Disabled`、`EnabledNoConnectivity`、`Operational`、`Partial` 和 `Unknown` 状态，处理 `0`、`0x20`、`255`、`-1`、`0xFFFFFFFF`、`null` 和读取错误；仅当 AdGuard 监听并可通过 IPv6 解析本地 DNS 时才添加 `::1`。
- **测试与 CI（B-01、D-01/D-02）**：`test_fortress.ps1` 中 `FORTRESS_DIR` 回退；CI `windows` 任务使用 PowerShell 5.1、语法检查、参数冲突检查、PSScriptAnalyzer 和测试；`fase4l_*.ps1` fixtures；124 项测试。
- **验证与范围**：`npm test`（124/124）、`npm run test:admin`、`npm run lint:ps`（66 个带 UTF-8 BOM 的 `.ps1` 文件）、JavaScript 与 Bash 语法、`validate:config`、`check:version`、`check:i18n`、`check:md`、`check:links` 和 `git diff --check` 全部通过。更改未提交，保留在分支上；未触碰生产主机，未部署或发布。推迟至 v2.3.2：完整 A-08、B-02、A-25、A-26、Docker/Snort 迁移、备份和旧文件清理、批量 `catch {}` 清理、批量翻译和通用重构。
