# 2026-11-28 监测和纠正堡垒

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

> 已验证端口 40、48 与 5335。

**软件包版本: `2.0.4`.**

## 结果

在**23 / 23高级**测试后完成的全套套件
ACL, Heartbeat, NetBIOS和强力DNS测试失败.

- **在此之前:** 20 / 23.
- **后:** 23号机车.
- **DNS系统:** `127.0.0.1` (AdGuard Home).
- **互联网: 通过 AdGuard / Tor `example.com` 解析操作**.
- **服务:** AdGuard Home键 SOCKS5 `9050`, DNS 原生为 Tor `5350`,
DoH `5336`桥与主动守望犬.
- **宣言:** 38个文件,再生成和可辨认.
- **NetBIOS / SMBv1: (中文(简体)).** 已禁用
网络BIOS的改变仍然充分有效。

> **重要DNS注释: 本轮开始时的**适配器
> 以太网已经有`127.0.0.1`作为DNS. 他试图回到DHCP去
> 尊重不手工设置DNS但无法安全的条件
> (`AdGuardHome_DNS_Failsafe`)重新适用,此外,规则
> `AdGuard_Block_Outbound_DNS_UDP/TCP`区块端口53,用于**任何**
> 程序。 与DHCP相比,该系统仍然没有解析。 带 `127.0.0.1`
> 工作内容。 `127.0.0.1`被保存下来,以避免破坏互联网. 他没有留下一个
> 新配置: 失败安全组织维持的状态是先前的状态。

## 基线

初步执行情况:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

阅读时也被拒绝进入 `edition-hardening.report.json` 和
来自用户账户的`fortress.manifest.json`.

## 根源和惩戒

### 1. 联合国 老心跳(第13次试验)

**原因:**那只守望的狗跑来跑去 `SYSTEM`。 。 。 。 卫报 `permcheck`
Home 启动后将 `SYSTEM` 的条目从 ACL 目录中删除, 所以
这一过程停止了写 `watchdog.heartbeat`. 此外,任务
`AdGuardHome_Fortress_Watchdog`举行.

**验证项 1**

- 在`ARCKANGEL\jpsca`账户中重新注册的监视者和守护者
`LogonType = S4U`和`RunLevel = Highest`,不作为`SYSTEM`.
- `watchdog.heartbeat`成为集团管理员的财产,
授予管理员写入并读给用户同时维护
写入系统。
- 重新启动的"守望者心跳"在最后的套房中检查了10秒和3秒.

### 2. 国家 拒绝获得宣言和报告(测试21)

**原因:** JSON诊断的ACL不包括阅读
`BUILTIN\Usuarios` 套房运行无高架.

**验证项 2**

- `takeown /A`和`icacls`配有Sids(`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`和(或) `fortress.manifest.json`,
`edition-hardening.report.json`、`network-hardening.state.json`和
(原始内容存档于2017-09-21). `watchdog.heartbeat`.
- 重新成长 `integrity-check.ps1 -Create` 38个档案.
- 宣言和报告可以在不高处阅读。

### 3个 NetBIOS未完成(测试22)

**原因:** 哈定号未能完成,因为
`network-hardening.state.json`没有给管理员写信.

**验证项 3**

- ACL 状态已更正并运行
0号出口的`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome`.
- 装配了LLMNR,WPAD,NetBIOS进入TCP / IP(1个适配器)和SMBv1服务器.
- **耳鸣:** 重启将 NetBIOS 和 SMBv1 完全启动
军人 登记状况已经对了

### 4个 脆弱DNS测试(测试4、5、6和18)

**原因:** 使用的套装 `Resolve-DnsName -QuickTimeout` 和
`nslookup -port`,它们在所有Windows版本中都不可靠,并且可以
给假阳性或阻断。

**验证项 4**

- 检查使用`Test-FortressDnsQuery` `fortress-health.ps1`:
DNS咨询、明确暂停、明确端口和RCODE。
- 试验5(`.onion`)和试验6(NXDOMAIN)使用相同的探测器.
- 试验18使用探测器对端口5335/5336,而不依赖 `nslookup`.
- 如果 DNS 是自动的,测试 17 返回 **WARN**: 这就是激活。
最后的杰出,不是堡垒的失败。 `127.0.0.1` 返回 OK 。
- 假阳性审查: 测试 1 / 3 在回路外被拒绝绑定
试验2要求确认`IsTor`的3次重试和15s的超时(第一次)
Tor电路可能需要一段时间) 测试14需要主动的故障安全测试 16
如果哈什没有测试 19 警告是否监督/监护人
禁用测试 21 表示是否仍保留 `integrity-check.ps1` 。

### 5个 作为系统的监视者和守护者

**原因:** AdGuard ACL 删除系统 守护者和监视者可以
无法写入登录 / Heartbeat 。

**验证项 5**

- `watchdog.ps1`和`install_fortress.ps1`记录用户的任务
目前(S4U,最高),当它们不是作为系统运行时.
- 《卫报》保留了高架逻辑,但不再强迫系统进入
定期安装。
- Heartbeat 在每个周期开始时写无写失败
拦住守望犬

### 6个 `repair-system.ps1`在毫无警告的情况下更改了DNS

**原因:** 附加脚本 `127.0.0.1` 每次到所有 IPv4 适配器
这是运行。 这就是为什么以太网 仍然手动后
恢复为DHCP.

**验证项 6**

- 新建 `-SetSystemDns` 参数. 没有它, **脚本不会播放** DNS 并离开
日志上留言
- 最后激活应明确:
(原始内容存档于2017-09-21). `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- 安装器不断设置`127.0.0.1`作为安装的一部分. 这是他的
堡垒的预期行为.

### 7个 自动 DNS 不可行 反逃逸规则

**证据: 在`Set-DnsClientServerAddress -ResetServerAddresses`之后的**,
界面仍位于 `192.168.0.1` 和 DHCP 激活,但:

- `Resolve-DnsName example.com`花了他的等待时间.
- `Resolve-DnsName example.com -Server 192.168.0.1`也花了他的时间.
- `Resolve-DnsName example.com -Server 9.9.9.9`也花了他的时间.
- `Resolve-DnsName example.com -Server 127.0.0.1` 返回
  `104.20.23.154`.
- Failsafe的日志显示在 17: 40岁:
(原始内容存档于2017-09-21). `Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` 和
`AdGuard_Block_Outbound_DNS_TCP` 已经 `Program = Any`, `RemoteAddress = Any`
和`RemotePort = 53` 他们屏蔽了所有的DNS 但AdGuard出席的回路
这就是为什么功能状态是`127.0.0.1`. 安全无虞
`AdGuardHome_DNS_Failsafe`(不包括`AdGuardHome_Fortress_Failsafe`,即
每几分钟重新申请一次。

**决定:**未经审查不关闭无保障港或开放港53
这样做将使该系统无法解决或允许泄漏。

### 8. 联合国 控制 DHCP 测试(17: 第48次会议

`test-dhcp-mode.ps1` 运行时自动恢复 `finally`:

- `AdGuardHome_DNS_Failsafe`,"卫报"和"守望者"被暂停.
- `AdGuard_Block_Outbound_DNS_UDP/TCP`被暂时关闭。
- 以太网仍保留DHCP和DNS `192.168.0.1`.
- Roulter的TCP 53对`True`作出了答复,但DNS磋商
**拒绝了**(`REFUSED`).
- 系统与 HTTPS 失败 。 脚本恢复规则、任务和
`127.0.0.1` 马上
- 用户明确批准了最终地位`127.0.0.1`.

结论: 路由器不提供可用的DNS; DHCP 无法解决 。
此网络无需更改路由器或允许直接公开 DNS 。 国家
`127.0.0.1`是经过批准的,只有功能.

## 仓库更改

| 菲塞罗 | 变动 |
|---|---|
| `scripts/test_fortress.ps1` | 4 / 5 / 6 / 18 测试 测试 1 / 2 / 3 / 14 / 16 / 19 / 21 无假阳性 WRNA在测试 17 |
| `scripts/watchdog.ps1` | S4U 用户的守护者, 当系统未验证已存在的 Heartbeat 时 |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`,`fortress-doctor.ps1`,`repair-system.ps1`,`dns-probe.js`和`set-adguard-upstreams.js` 手表与用户S4U |
| `scripts/repair-system.ps1` | 合并: ACL,规则3000 / 9050,任务S4U,硬化,DNS和多重. `-SetSystemDns` 固定 `127.0.0.1` 没有旗帜不会碰DNS |
| `scripts/test-dhcp-mode.ps1` | 自动修复的DHCP诊断不是常规运行 |
| `docs/VERIFICACION-2026-11-28.md` | 该文件 |
| `README.md`,`CHANGELOG.md`,`docs/TROUBLESHOOTING.md` | 参考资料和诊断 |

在`C:\AdGuardHome`部署的副本: `test_fortress.ps1`,(美国)
`fortress-health.ps1`,`watchdog.ps1`和`repair-system.ps1`. 星洲网. A的补丁
只取消了使用; DHCP诊断只存在于寄存器中,没有
复制到运行。

## 最后证据

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

套房现在返回 **考试 0,只有 `$passed -eq $total`**. 任意
`FAILED`或`WARN` 生产 **EXIT 1** 这样CI或一个脚本不能
作为成功来玩 一个不完整的套房。 `repair-system.ps1` 也出来
与 **第1节** 如果AdGuard在修复后没有解决。

复制的命令:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

在[test-final-20261128.txt](test-final-20261128.txt)和
`C:\AdGuardHome\data\test-final-20261128.txt` (英语).

## 限制和下一步

1. **重新启动窗口** 以完成 NetBIOS / SMBv1 。 套房已经读过
右侧状态,但适配器可以保留 NetBIOS 以重新启动。
2. **使用时不运行** `test-dhcp-mode.ps1`: 已失效
临时反逃逸规则衡量 DHCP. 是自动的 它恢复了
但这不是制作剧本 最后的DNS会刻意设定
与 `repair-system.ps1 -SetSystemDns`.
3. **没有替代计划,不要关闭`AdGuardHome_DNS_Failsafe`**: 这是他的
这使得DNS在`127.0.0.1` 与AdGuard响应.
4. **日志, 由 AdGuard 编写:** `C:\AdGuardHome\AdGuardHome.log` 保留投入
旧的和现在的服务不写在那里 它不影响套房。 若为
要求服务诊断,审查`log.file`配置.
5. **GitHub: (英语). 在`main`分部发表的**
`github.com/jpscalero/adguardhome-tor-dns-fortress` 带
2.0.4. (中文(简体)). 没有创建或自动发布标签 。

## 仓库和出版物

- 退休情况: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`,`main`分支).
- 状态: 发布于`main`,承诺版本2.0.4. 包括
以前在树上等待的堡垒的改变。
- 没有创建或自动发布标签 。 GitHub 的释放是用
工作流程 `release.yml` 当运入已有标签时。

## 如何反转

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

返回前,导出一份副本 `AdGuardHome.yaml` 和 `config\.env`.
宣言不取代数据的备份。
