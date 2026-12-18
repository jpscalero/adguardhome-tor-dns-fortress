# 解决问题

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## 安装后没有互联网

1. 请检查access-date=中的日期值 (帮助) AdGuard回应:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. 以符号执行失败安全:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. 如果日志上写着 `MODO EMERGENCIA`DNS已经到了 `1.1.1.1` 和规则
反逃脱取消: 你恢复了网络 查查为什么AdGuard不是
开始(`AdGuardHome.log`).

## "使用中的53号港"或AdGuard不启动

`SharedAccess` (ICS)劫持港口. 安装器会使其失效. 如果有的话
恢复运行(更新,移动接入点),重新运行:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

警告: 已禁用 `SharedAccess`, * * 窗口移动快捷键
工作* * 工作* 工作* 工作* 工作* 工作* 工作* 工作* USB小费有

## DNS 工作但 `.onion` 域不可用

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

如果没有终点,`torrc`就没有`DNSPort`. 科皮亚 `config/torrc.template`和
重开Tor.

## Tor 连接,但时间很长

预期: 每一次寒冷的咨询都跨越三个跳跃. 检查缓存从
AdGuard 活动,`MaxCircuitDirtiness`并不太低(1800 s)
建议的数值)。 如果IAPA掐死Tor,激活`torrc`的网格.

## 监视器不以循环启动或重启动

监督员不给他回 如果他的证书不见了。 检查:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

典型原因:

| 日志上的症状 | 原因 | 决议 |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` 缺席或空 | 创建 `config/.env` 从 `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | 钥匙不见了 | 把钥匙或者 `AI_MODE=off` |
| `Sin lanzador` 时间 `watchdog.log` | 无副本 `.cmd` | 再次运行安装器 |

## 许多累积 `wscript.exe` 进程

这是1.0版的bug: 监督员每30秒推出一个新的投手
看看他飞机上有没有 2.0.0版本通过检测防止这种情况
目前投手和冷却5分钟. 清除其余的:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome 或 Edge 忽略过滤

他们有自己的 DoH应用政治和检查 `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## 套房说AVSO在诱饵检查

如果诱饵是System发射的 它的指令线没有高空是无法辨认的 这是
**通知**, 不是真正的错误: 以管理员身份运行套房。

## 我想把一切都弄得一团糟

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

保持配置、日志和备份,除非您添加 `-RemoveData`.

## 守望犬没有更新心跳(第13次测试)

如果 `watchdog.heartbeat` 有小时或天数, 请检查任务及其身份:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard运行一个`permcheck`,可以从ACL目录中删除System.
因此,监督员应该与S4U的管理用户账户运行:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

如果文件无法读/ 写入, 请用高调控制台修正您的ACL:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

不要把表狗重新登记为系统: ACL 可以在
接下来是AdGuard。

## WiFi 或 IPv6 继续使用路由器

如果一个接口保存了 `192.168.0.1` 或 IPv6 `fec0:...` DNS,则问题不会
它在AdGuard,但在适配器的配置中. 检查所有
接口,包括虚拟和远程接口:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

在提升的 **控制台** 中,再次应用失败安全:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

右侧状态是 `127.0.0.1` 在所有接口的 IPv4
没有IP地址 如果启用 IPv6 堆栈,请添加 `::1` 和
请检查date=中的日期值 (帮助) Check 17 does a reactly conference to IPv6. 如果被禁用为
政策(`DisabledComponents=255`),没有IPv6地址可以配置和
套件接受IPv4为完整状态. 细节:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.zh.md) (英语).

## DNS 仅返回到 127.0.0.1

这是Failsafe的预期表现 `AdGuardHome_DNS_Failsafe`对
AdGuard回应,采用`127.0.0.1`,以免系统耗尽DNS. 没有
试验17的泄漏或故障。

`AdGuard_Block_Outbound_DNS_UDP` 和
`AdGuard_Block_Outbound_DNS_TCP` 块端口 53 **任何**
程序(`Program=Any`)包括路由器. 这就是为什么DHCP(`192.168.0.1`)不
决心; 唯一的功能状态是`127.0.0.1`. 请检查:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

`test-dhcp-mode.ps1`剧本是一个诊断: 暂时停用
DNS 53、DHCP措施 **只恢复** `127.0.0.1`规则和
任务。 别用它作为永久配置. 修复 DNS 形状
故意使用:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

在这个网络上,路由器拒绝 DNS 即使规则关闭,所以
DHCP不解决. 不要打开53号港口 希望能修好

## NetBIOS 硬化后仍为 1 / 2

寄存器已经在`NetbiosOptions=2`了 但适配器可以保存
上一个状态直到重新启动。 `harden-network-protocols.ps1` 和
重新启动 Windows 无需重运行硬化 。

## 拒绝进入要塞。

宣言中没有任何秘密,应当不加提升地阅读。 A级
高控制台:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

更改脚本后重现宣言; 否则,试验21也
以过时散列失败.

## 封闭的托尔:桥梁(`tor-bridges.ps1`)

如果 Tor 的靴子被卡住或输出持续失败:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## 未到达警报(`fortress-alerts.ps1`)

1. 检查当前状态(不显示符号):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. 检查一下 `ALERTS_ENABLED=1` 处于 `config\.env`.
3. `NTFY_URL`只接受`https://`或`http://127.0.0.1`/`http://localhost`.
(拒绝外部HTTP URL以避免将设备名称过滤到
当然
4. 如果使用 `rate-limited` 省略了提醒, 它就在窗口内
`ALERT_MIN_INTERVAL`(默认每码300s).

## 反转旋转(`rotate-upstream.ps1`)

如果 `rotate-upstream.ps1` 质疑变化(`rolledBack=true` at
`data\upstream-rotation.state.json`),自动恢复备份
`.bak-rotation-*`是因为`--check-config`,一些YAML或
DNS后来在`127.0.0.1:53`进行探测. 检查候选人并模拟无
写:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## 一个合法网站显示`ERR_ADDRESS_INVALID`(p. 3)e. (中文(简体)). g `netflix.com`).

Snort在被动式IDS中工作,**不使用**屏蔽网页. 如果浏览器显示`ERR_ADDRESS_INVALID`,则AdGuard Home正在响应`0.0.0.0`,因为服务出现在`filtering.blocked_services.ids`或一个`C:\AdGuardHome\AdGuardHome.yaml`阻断规则中.

1. 请检查web 面板上设置什么规则(`http://127.0.0.1:3000` - > *过滤器 - >* 或 ** 咨询记录)。
2. 从**闭塞服务中撤回相应的服务,并清理Windows DNS缓存(`Clear-DnsClientCache`),再用`Ctrl+F5`重新装入.

## `snort.exe -V` 或 `SnortIDS` 与 DLs x86 或 `Npcap` 失败

官方Snort 2.9.20 Win64安装器包括`C:\Snort\bin\`内部的32位Winpchap DL(`wpcap.dll`,`Packet.dll`,`WanPacket.dll`,`npptools.dll`). 运行`scripts\setup-snort.ps1`(或移动到`C:\Snort\bin\legacy-x86-winpcap-bak\`,并在系统`PATH`中加入`C:\Windows\System32\Npcap`)而不触摸`WinDivert`.

要检查整个堆积在1点击,双击`COMPROBAR_SNORT.cmd`(或`powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## 在大学、工作场所和VPN的使用

连接受保护的设备 **堡垒** 进入机构网络(大学校园, *埃杜兰*医院、办公室)或与 **虚拟网络** (机构或商业)引入了粮食署当地防火墙之间的具体互动,Tor / WinDivert 隧道和虚拟适配器。如果你在这些假想中失去互联网, 这里有一个精确的诊断层 披风。

```mermaid
flowchart TD
    Red["🏫 Red Universitaria / VPN"] --> Gate{"¿Portal cautivo o bloqueo Tor/53?"}
    Gate -->|"Portal cautivo / Sin internet previo"| Fail1["⚠️ Failsafe ve 127.0.0.1:53 TCP vivo<br/>No pasa a EMERGENCIA; Firewall bloquea :53 DHCP"]
    Gate -->|"Firewall NGFW bloquea Tor o UDP :53"| Fail2["⚠️ Tor 9050 o Unbound 5335 bloqueados<br/>Puente 5336 devuelve SERVFAIL"]
    Gate -->|"VPN Split-DNS o Kill-Switch activa"| Fail3["⚠️ failsafe/analyzer fuerzan 127.0.0.1 en NIC VPN<br/>Bloqueo :53/NRPT rompe intranet o Kill-Switch"]
    Gate -->|"Filtro HaGeZi + GoodbyeDPI MTU"| Fail4["⚠️ filter_52 bloquea host VPN o WinDivert<br/>fragmenta paquetes con MTU bajo"]
```

### 设想1: 在大学/中心只使用堡垒的 DNS 网络剪切

尽管**和**仍然在没有VPN的情况下被激活,但由于5个具体的技术原因,通过连接到中心的WiFi或电缆而失去连接是很常见的:

1. **紧贴闭环的封存门户(Q)`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1`通过打开一个TCP套接字到`127.0.0.1:53`(`Test-AdGuard53`)来检查AdGuard是否还活着,并且不解决实际域(精确地说,如果只有上游故障,则避免假阳性).
   - 由于`AdGuardHome.exe`仍然在当地活动,**无保障号没有进入`MODO EMERGENCIA`**: 在Wi-Fi适配器中保持`127.0.0.1`,并保持`AdGuard_Block_Outbound_DNS_UDP/TCP`(`Program=Any`)的激活.
   - 校园路由器拦截或需要使用其内部的DNS DHCP(`10.x.x.x` / `172.16.x.x` 重新定向到登录的网络门户,将互联网的流量削减到认证。 `9050`) 无法完成 *拖带*, `doh-tor-bridge.js` (`5336` 返回 `SERVFAIL` 而 Windows 无法通过 UDP 解析门户 `:53` 被防火墙挡住
2. **大学防火墙 阻断直接节点或公共** Tor DoH:
   - 许多校园使用NFW / IPS防火墙屏蔽Tor的TLS端口或打印(`9001`,`9030`,Tor目录),并屏蔽DoH公共图片.
   - 症状: Windows 表示访问有限或 *无* 因特网接入 `127.0.0.1:53` 倾听,但非蛋糕性咨询到期(`upstream_timeout: 5s` 时间 `AdGuardHome.yaml` 过期甚至于 `12s` 从 `doh-tor-bridge.js` (原始内容存档于2018-09-25). Bridge).
   - 解决方案: 激活 **桥梁(`snowflake` 或 `obfs4`)** 与 `scripts\tor-bridges.ps1` 并使用配置文件 **`censorship`** (`upstream_timeout: 10s`).
3. **检查 TLS(机构代理MITM)或 WPAD /常设咨询委员会**:
   - `doh-tor-bridge.js`与服务器TLS证书DoH远程(`dns.quad9.net`,`cloudflare-dns.com`)在SOCKS5上由DoH a固定图片严格有效. 如果中心用自己的证书强制一个HTTPS代理,然后离开或干扰没有功能的Tor桥的SSL,则TLS连接失败.
   - 另外,`scripts/harden-network-protocols.ps1`设定了`AutoDetect = 0`和`DisableWpad = 1`: 如果中心要求WPAD / PAC 自动发现器将 HTTP / HTTPS 输出给浏览器,即使DNS响应,网页导航也会被屏蔽.
4. **使用 `privacy` (Unbound递归 `:5335`)** profile:
   - `privacy`配置文件从Unbound到root / TLD / 权威服务器都明确了DNS(`53/UDP`)协商. 几乎所有公共和大学的网络都阻断了通往`53/UDP`端口的交通,而该端口并没有前往自己的内部DNS服务器,从而导致`SERVFAIL`的总和,并回到`tor`的剖面.
5. **`GoodbyeDPI`(`WinDivert64.sys`)干扰NAC 802.1X或TSO严格**:
   - 如果中心使用网络访问监测(*Nac*),802.1X门户或*中间箱*敏感于`ClientHello` TLS破碎/TTL处理,`GoodbyeDPI`即使在DNS工作时也能获得所有HTTPS连接挂载(`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`).

### 设想2: 使用 VPN + 堡垒 DNS 的网络剪切

当激活 a **虚拟网络** (大学为 *Cisco AnyConnect 游戏*, *Palo Alto 全球保护组织*, *堡垒*, *打开VPN*, *线导* 或商业 *穆尔瓦德*, *PrononVPN 计划*, *缩放* 页:1 **堡垒** 它们会碰撞 **7个机制同时进行** 并切断中心的内联网和互联网:

1. **VPN 虚拟适配器劫持 `failsafe-dns.ps1` 和 `fortress-analyzer.ps1`**:
   - 两者 `Get-TargetAdapters` (`failsafe-dns.ps1` 作为 `Get-FortressAdapters` (`fortress-analyzer.ps1`)列出所有适配器(`Get-NetAdapter -IncludeHidden`)带有IP且无名称 `*Loopback*`,怎样 **包括 VPN 虚拟卡** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - 每个`1–2 minutos`通过返回到`127.0.0.1`(和`::1`)并重新启动`AdGuard_Block_Outbound_DNS_UDP/TCP`从VPN虚拟界面重写DNS.
2. **Split-DNS Rupture,大学内联网和Windows NRPT规则**:
   - 大学VPN通常会注入一个内部私有的DNS(`10.x.x.x` / `172.16.x.x`)和**NRPT**(*名称解析政策表*),通过隧道解决内部域(`*.uni.local`,库,校园).
   - 通过强迫`127.0.0.1`进入VPN适配器,AdGuard将这些内部名称由Tor发送到Quad9 / Cloudflare,返回`NXDOMAIN`. 而如果Windows试图用UDP/TCP `:53`在DNS VPN IP上使用NRPT表,则`AdGuard_Block_Outbound_DNS_UDP/TCP`(`Program=Any`)规则悄悄地阻挡它们. 许多企业VPN客户检测到DNS和**处理关闭隧道或封锁整个网络,用于**安全.
3. **与商业冲突 *杀技* /粮食计划署VPN(Mill-Tunnel)**:
   - 有保护的VPN客户 *反DNS漏层* 通过防火墙 任何流量到 `127.0.0.1:53` 或出隧道时,要塞的规则(`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*` 阻止任何使用VPN供应商的DNS的尝试。 `DNS_PROBE_FINISHED_NO_INTERNET`).
4. **名单结束 `HaGeZi filter_52`**:
   - 该 `config/AdGuardHome.template.yaml` 列表 **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** 默认已激活。如果 VPN 试图解决其 catwalk 域(`vpn.universidad.edu` 或商业服务器) AdGuard Home,该列表可以返回 `0.0.0.0` / `NXDOMAIN` 并阻止隧道连接或重新连接。
5. **在VPN和超时(`5s` vs. `12s`)**: (中文(简体)).
   - 当升降时,VPN会改变Windows默认路径表. `tor.exe`(`9050`)的主动电路失去物理路径,不得不重新谈判3个*从VPN隧道跳跃进入*. 在这10-30秒内——或者如果VPN有很高的耐久性——AdGuard(`upstream_timeout: 5s`)的`5s`超时在`doh-tor-bridge.js`(`TIMEOUT_MS = 12000`)结束前将需求削减,与`SERVFAIL`一起淹没.
6. **由 `GoodbyeDPI` + MTU 从 VPN** 减少:
   - 电线盾(WireGuard) 等图`MTU ~1420`) 或 OpenVPN / IPsec (英语:`MTU 1280–1380`减少IP有效载荷。 `GoodbyeDPI` (`WinDivert`) 碎片 TCP 或 TTL 头到已封装的流量或接口切换上, HTTPS 会话在 DNS 解决方案后被冻结.
7. **与来自Tor**的`VirtualAddrNetworkIPv4 10.192.0.0/10`的私人范围:
   - 在`config/torrc.template`,Tor Mapia `.onion`在`10.192.0.0/10`(`10.192.0.0` - `10.255.255.255`). 如果大学网络或VPN的DHCP池在同一段指定图片,则线路会与当地交通/VPN发生冲突.

### 在大学环境中或用VPN进行具体诊断

在 **PowerShell 以** 管理员身份运行这些命令, 以查看到底什么是切换网络:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### 如何在大学/VPN安全解决和操作

#### 备选案文A: 与AdGuard + Tor(VPN University Split-DNS或有审查的网络)共同生活.

1. 如果 VPN 无法连接, 请检查咨询记录 (`http://127.0.0.1:3000`), 并在 *自定义规则* 中添加一个优先例外, 如果 `HaGeZi filter_52` 屏蔽的话:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. 超时范围通过更改为 `censorship` (`upstream_timeout: 10s`) 剖面, 如果校园区块 Tor 直接激活 `snowflake` 桥:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. 如果HTTPS网站在解析 DNS 时被挂载在激活或 eduroan VPN 上,则暂时只停止 `GoodbyeDPI`(关于Tor的DNS隧道仍然完好):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. 如果内联网或VPN使用`10.192.0.0/10`范围,则`VirtualAddrNetworkIPv4`位于`%APPDATA%\tor\torrc`(或`C:\AdGuardHome\tor\torrc`)一个`172.16.0.0/12`并重新启动`tor`.

#### 备选案文B: 清洁时间(封顶门户,WPAD)

> 重要 **:** 跑还不够 `failsafe-dns.ps1 -Restore`,因为 `AdGuardHome_Fortress_Analyzer` (1分钟), `AdGuardHome_Fortress_Failsafe` (2分钟), `AdGuardHome_Fortress_Watchdog` (5分钟)和 `AdGuardHome_Fortress_Guard` (10分钟)任务将恢复 `127.0.0.1` 和防火墙在几分钟后自动规则。

**1. 联合国 借出堡垒来认证被扣押的门户或使用不兼容的公司VPN:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. 国家 完成后恢复整个堡垒(通过俘虏门户或断开VPN后):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## 可能减少因特网连接的其他目录

除了大学和VPN的情景外,下表还涵盖了能够完全或部分离开设备而无法上网的所有其他已知故障:

| 法院事由 | 典型症状 | 诊断程度 | 决议 |
|---|---|---|---|
| **酒店/机场/列车专用门户** | Wi-Fi表示"连接无互联网",浏览器不打开HTTPS访问页面或网站. | `failsafe-dns.ps1`看到`127.0.0.1:53`活着,将UDP `:53`阻塞到路由器的DHCP上. | 从上一个科临时运行**选项B(Clean Template)**,以认证该门户,并在稍后重新激活. |
| **Fold系统监视器(NTP / CMOS / 双启动)** | 几乎**所有**域失败(`SERVFAIL`),Tor即使物理网络有输出,也不完成靴子陷阱. | 检查时间与`Get-Date`和`w32tm /query /status`. Tor拒绝窗口外的共识,DNSSEC(`enable_dnssec: true`)无效有效的`RRSIG`签名. | 手动同步(S)`w32tm /resync /force` 或 Windows 时间调整)和重置 `tor` 和 `AdGuardHome`. |
| **简介 `privacy`(Unbound `5335`)在ISP/路由器过滤 `:53`出局** | 路过时 `-Profile privacy` 所有导航同时丢失 。 `tor` 回来 | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` 退出时间: UDP/技术方案 `:53` 快捷键网络直接从 Unbound. | 回到 `tor` 简介: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart` (英语). |
| **网络 IPv6 或 RDNSS `fec0:...` 与 `aaaa_disabled: true`** | 移动网络或双站校园只分配功能性的IPv6或其他DHCPv6服务器. | `Get-DnsClientServerAddress -AddressFamily IPv6`在`Get-NetRoute`显示操作员DNS或IPv4路径错误. | 在有实际本地和非操作IPv6堆栈的网络中,检查 `ClientUseIPv6` 时间 `torrc` 和 `aaaa_disabled` 时间 `AdGuardHome.yaml`,或暂停选项B。 |
| **快速切换无线网络 ↔ 以太网/ USB 停靠点或** 休眠 | 恢复笔记本电脑或扣押以太网USB-C(`Ethernet 2`)适配器,万物给出30-90 s的超时或者不解. | `watchdog.ps1`只同步`bind_hosts`的`Wi-Fi`和`Ethernet`的逐字记录化名,以及Tor和`doh-tor-bridge.js`以前的TCP/TLS会话被挂起. | `Restart-Service tor -Force`,重置`AdGuardHome_Fortress_DoHBridge`,`Clear-DnsClientCache`和`brave://restart` / `chrome://restart`任务. |
| **桥 DoH / Tor `5336` 停止或饱和** | `AdGuardHome`响应`:53` TCP,但每个非蛋糕查询返回`SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336`失败或`Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30`显示连续的TLS / SOCKS5错误. | 运行 `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once`或手动重置 `AdGuardHome_Fortress_DoHBridge`. |
| **手动关闭/ 崩溃 `AdGuardHome` 运行失败安全(2分钟窗口)前** | 导航在停靠AdGuard后突然手动切断. | `Get-Service AdGuardHome`是`Stopped`,而`AdGuard_Block_Outbound_DNS_UDP/TCP`则留在`Enabled=True`. | 立即启动`Start-Service AdGuardHome`或运行`powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **与 `GoodbyeDPI` 与 EDR, 谷热或 IPS** 的不兼容性 | `Resolve-DnsName github.com -Server 127.0.0.1` 工作但浏览器失败 `ERR_CONNECTION_RESET` 或无限负载。 | 通过停止服务 `GoodbyeDPI` 页面随即加载。 | `Stop-Service GoodbyeDPI -Force`(如果切口持续使用重置,在服务中设置模式或维护没有`WinDivert`的DNS / Tor). |
| **假选择性块(`ERR_ADDRESS_INVALID` / HaGeZi / Sentinel AI列表)** | 一个或多个混凝土合法场地因部分倒塌而停止开放. | 单位 `http://127.0.0.1:3000` (*磋商记录*)域名被屏蔽(`0.0.0.0` 由 `blocked_services` 规则 `ai_dns_guard.js`). | 解除屏蔽服务或添加例外 `@@||dominio^$important`并运行 `Clear-DnsClientCache` + `Ctrl+F5`. |
| **托尔的入室警卫掉下来或被勒死** | 托尔的`Running`和`9050`的听觉,但`curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/`的坏和坏. | `scripts\tor-bridges.ps1 -Check`报告持续输出失败或靴子停滞. | 旋转电路或激活 `snowflake` / `obfs4` 桥: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## 零信任检查(检查是否没有虚假)

如果想从经验角度和独立地检查(超过 `test_fortress.ps1` 和 `verify_snort.ps1` 防火墙会堵住漏水 `8.8.8.8` / `853` 那个 DNSSEC 被拒绝 `dnssec-failed.org` Tor 不使用您的 IPS 更改输出 IP, 即 `alert.ids` 并且监视犬恢复服务 已经损失的不到 `40 s` 在8次试验之后, **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.zh.md)**.
