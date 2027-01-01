# Snort 2.9.x ids 的原生融合到 Windows 11 ("要塞")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> 参考版本：v2.2.10、v2.2.9、v1.1.0，以及 AdGuard Home v1.0.2。

> **状态:**在被动的IDS模式下,在不干扰AdGuard Home(`127.0.0.1:53` / `::1:53`),Tor SOCKS5(`127.0.0.1:9050`)和GoodbyeDPI(`WinDivert64.sys`)的情况下,在Windows 11 Pro上控制并运行集成.

> **专供 Snort 使用的仓库和重新印发:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)(释放`v1.0.0`,`snort-fortress-v1.0.0.zip`包件). 您的 `INSTALAR_SNORT.cmd` 安装器以两种自动可探测的方式工作:
>
> - **自治(仅以 Snort):**不需要AdGuard Home,Tor和GoodbyeDPI. 通过HTTPS发出的ntfy通知和23次检查(`verify_snort.ps1 -Standalone`)监测.
> - **联合(与要塞):** ntfy by Tor 有直接HTTPS备份,datchdog备份 / `C:\AdGuardHome\backup-pre-snort` 复数和28个检查.
>
> 此文档描述整合到"堡垒"(Fortress The Snort Forress)寄存器中包含完整的导线两种方式.

---

## 1. 联合国 访问和组件

| 构成部分 | 版本/ 构建检查 | 路线/服务 |
| :--- | :--- | :--- |
| **操作系统** | 微软视窗11 Pro `10.0.26300` (64位数) | 主机窗口 |
| **鼻音标识** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) (中文(简体)). | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) (中文(简体)). | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSM 系统** | `2.24-101-g897c7ad`(64 位) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** Q   Z Z Z | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI`服务(`Running`,与`npcap`共存). |
| **AdGuard Home** | 请只听 `127.0.0.1:53` 和 `::1:53` (TCP / UDP) | `AdGuardHome` 服务`Running`) |
| **托尔** | SOCKS5 `127.0.0.1:9050` · `9051` 控制 • DNSPort `5350` | `tor` 服务`Running`) |

---

## 2. 国家 路线图、服务和计划任务

### 仓库中的文件

- **Snort 安装器和集成器:** `scripts/setup-snort.ps1`(自发活动局域网适配器,子网络,本地IP,NPF网关和路径)支持`-DryRun`和`-Undo`.
- **配置模板:** `config/snort.conf.template` (基因组) `C:\Snort\etc\snort.conf`).
- **版本化本地规则：** `config/local.rules` 与 `extras/snort/local.rules`（同一套 **76 条 ASCII 规则**，SID `1000001`–`1000133`，使用 `$HOME_NET`、`$LOCAL_IP` 与 `$GATEWAY_IP` 变量；包含用于 `/wpad.dat` 的 `1000072`、用于 DoQ 的 `1000113`，以及 `v3.0.0` 新增的 20 条规则 `1000114`–`1000133`，覆盖 DoH 绕过、DNS 隧道、`.onion` 泄漏、现代 C2、横向移动与 LOLBins）。
- **监视器推进安全性(O)`ntfy`):** `scripts/snort-notify.ps1` (部署在 `C:\Snort\snort-notify.ps1`).
- **日志旋转:** `scripts/snort-logrotate.ps1` (部署在 `C:\Snort\snort-logrotate.ps1`).
- **堡垒的守望者:** `scripts/watchdog.ps1` (部署在 `C:\AdGuardHome\watchdog.ps1`).
- **1 点击检查:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`. (中文(简体)).
- **鼻音管理器:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12个选项): 状态、警报、规则、配置、核查、服务、旋转、通知、完整性、报告、任务和帮助)。
- **完整回归:** `revert_snort.ps1` (英语).

### 生产中的文件(A)`C:\Snort` 和 `C:\AdGuardHome`)

- **二进制 Snort:** `C:\Snort\bin\snort.exe`(Snort包中包含的Winpchap x86 DLS)已移至`C:\Snort\bin\legacy-x86-winpcap-bak\`,以装载Npcap的DLS x64.
- **配置:** `C:\Snort\etc\snort.conf` (原始内容存档于`C:\Snort\etc\snort.conf.orig`).
- **本地规则:** `C:\Snort\rules\local.rules` (英语).
- **预处理器:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` 和 `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **警告日志(真相来源):** `C:\Snort\log\alert.ids` (英语).
- **压缩旋转文件:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **加密 DPAPI的ntfy:** `C:\Snort\etc\notify.env`(ACL限于`SYSTEM`,`Administradores`和`SERVICIO LOCAL`/`S-1-5-19`).
- **监视器的日志:** `C:\Snort\log\notify\snort-notify.log`.
- **退休和多次:** `C:\AdGuardHome\backup-pre-snort\` 和 `C:\AdGuardHome\fortress.manifest.json`. (中文).

### 排定的服务和任务

- **Windows Services `SnortIDS`**(NSSM,`Automatic`,`npcap`,`AppDirectory=C:\Snort\bin`): 1.

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **任务 `Snort_Notify_Watcher`**: 在启动时运行 `C:\Snort\snort-notify.ps1`, 拥有最小权限 `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, 自动重置有故障, 用 `FileShare.ReadWrite | Delete` 读取, 重复 `20 s` General `60 s` 6 在 `15 s` 的货运, 将事件分组).
- **测试 `Snort_LogRotate`**: 每天运行`C:\Snort\snort-logrotate.ps1`至`03:30`和每个`6 h`(在超过`10 MB`或用`-Force`时中断和压缩`alert.ids`,保存14个`.zip`文件,并清除`snort.log.*` > `24 h`渔获量).
- **测试 `AdGuardHome_Fortress_Watchdog`**: 监测`SnortIDS`,`snort.exe`进程,`C:\Snort\log\alert.ids`存在/生长和`snort-notify.ps1`(`Snort_Notify_Watcher`)进程.

---

## 3个 部署到新小组

1. 安装**Npcap**(使用*Loopback Support*激活而无需`WinDivert`)和**Snort 2.9.x Win64**在`C:\Snort`(如果目前没有,您可以通过参数通过本地安装器).
2. 他担任署长:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. 用双击**`COMPROBAR_SNORT.cmd`**(或运行`verify_snort.ps1`)来检查所有.

---

## 4个 Windows 11的NPF接口和限制

`snort -W`的重要列表(在系统`PATH`需要`C:\Windows\System32\Npcap`和`C:\Snort\bin`):

| 作用 | 典型接口 | NPF 路线 | 使用 |
| :---: | :--- | :--- | :--- |
| **主要**| 主动物理适配器(`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**服务 `SnortIDS`**: `<SUBRED_LAN>`子网络,外包流量,DNS/DoT泄漏,局域网发现 |
| **可选**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**需求**: `127.0.0.1` 交通(阿德卫德) `127.0.0.1:53`键 `9050`,针对 `<IP_LOCAL>`) |

### 有文件记载的技术说明和制约因素

1.  **官方Snort安装器的32位DLLs 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` 因斯塔拉语Name `snort.exe` 和 `lib\` 64位但包含 `wpcap.dll`, `Packet.dll`, `WanPacket.dll` 和 `npptools.dll` 在32位数内 `C:\Snort\bin\` 。 。 。 。 把他们放回去 `legacy-x86-winpcap-bak\` 并放在前面 `C:\Windows\System32\Npcap` 输入 `PATH` 和 `AppEnvironmentExtra` 中, Snort 装入真实的 dls x64 从 Npcap (`1.89` 不变 `WinDivert`.
2. NIC Windows的 **校验和卸载:** In `snort.conf.template` 图中的`config checksum_mode: none`,这样在硬件下载校验和之前被Npcap抓获的外传包就不会被Snort排除.
3. **循环交通`127.0.0.1`自动连接到 `<IP_LOCAL>`:** 在 Windows 上,从主机连接到 `127.0.0.1` 或自己的IP通过 `\Device\NPF_Loopback` 并且不通过物理NIC。 物理适配器在连续服务中优先,以避免来自 `decoy_dns.js` / `doh-tor-bridge.js` 避免来自 `alert.ids`。 。 。 。 立即检查回转:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4.  **WiFi的Promiscuo Mode(802.11 管理模式):**与 Npcap 关于Wi-Fi(`Dot11Support=0`),Snort捕获到第三方的实际流量**多播/路播/披风2** (与模型核对) mDNS IPv4 / IPv6 从其它本地网络设备到 `224.0.0.251:5353` / `ff02::fb:5353`) (中文(简体)). 在无线无线基础设施模式下 *模式监视器* 或以太网电缆,固件802.11 专门供其他局域网MAC使用的独播装置。
5. **与Windows防火墙(粮食计划署)和 AdGuard Home:**
   - 该 `AdGuard_Block_Outbound_DNS_UDP/TCP` 规则阻止粮食署在达成 Npcap LWF 驱动程序。 如果防火墙被禁用或隐藏, Snort 充当第二个探测器 。
   - AdGuard Home块通过返回`0.0.0.0`到DNS(`127.0.0.1:53`)来建立域; 如果一个客户端通过监控`Host`或SNI来直接尝试IP-Directly HTTP / HTTPS,Snort甚至用活动`GoodbyeDPI`来检测.


6. **本地多播时间 `HOME_NET` (2.2.7):** `HOME_NET` 包括 `224.0.0.0/4` 以及局域网和 `127.0.0.1/32`。 。 。 。 因此,SSDP/UPnP和 mDNS 区域网与 `!$HOME_NET` 并停止标记“互联网”警报(`1000100` 规则)。 可疑的多广播交通仍然适用具体规则。

---

## 5. `config/local.rules` 规则摘要（76 条规则）

| 小岛屿发展中国家 | 议定书/流量 | 描述/ 信件 |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`),UDP `53`和TLS SNI `443` (`1000006` - `1000009`) (中文(简体)). | 访问 `facebook` (HTTP / SNI / DNS)和监测领域(`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | 政府间谈判委员会(`itype:8`) | `"Haciendo ping entre equipos de la red"`(`$HOME_NET -> $HOME_NET`)和外打 |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN、FIN、XMAS、NULL、有效载荷) `Nmap`)和局域网扫描 |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"`(只对受保护的机器) |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`,`5355`,`[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) (中文(简体)). |
| `1000070`–`1000072` | UDP 服务器 `[53,5353,5355,137]` / TCP 常规程序 `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP)和 `1000072` `content:"/wpad.dat"; http_uri` (技术方案) |
| `1000080`–`1000081` | TCP 主题 | Fuga DoT(`853`)在Tor外,外在试图在内部港口要塞(`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP/ICMP - > `$LOCAL_IP` | Gist Force SSH(`22`)和RDP(`3389`)配有6 SYN / 60 s,常见的端口扫描(8 / 5 s),SYN扫描(25 / 10 s)和ICMP洪水(20 / 5 s)配有`detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP`和`$HOME_NET ->!$HOME_NET` | 从局域网(`21,22,23,445,3389`)和Telnet(`23`)、FTP(`21`)、SMB(`445`)、RDP(`3389`)和VNC(`5900`)以外远程接入互联网 |
| `1000100`–`1000103` | UDP 服务器 `1900`, TCP 后门, ICMP | SSDP/UPnP到互联网(不包括本地多播),连接到后门/C2端口(`1337,4444,4445,6667,31337`),这些端口的互联网进入和ICMP过滤(`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) (中文(简体)). | 用户代理 `curl`, `wget`, PowerShell, `python-requests` 和 `Go-http-client` `.exe`, `.ps1` 和 `.bat` HTTP 下载 |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Tor 之外的疑似 DNS-over-QUIC（`853/UDP`）泄漏 |
| `1000114`–`1000117` | 指向 DoH IP 的 TCP/UDP `443` 及 TLS SNI | TCP/UDP `443` 直连 DoH 泄漏（Cloudflare/Google/Quad9/OpenDNS）及 SNI 泄漏（`dns.google`、`cloudflare-dns.com`、NextDNS、AdGuard、OpenDNS） |
| `1000118`–`1000120` | UDP/TCP `53` | 超大 UDP DNS 查询（`dsize:>200`，隧道）、外部 TCP DNS 突发（10/30 秒）及 Tor 之外的疑似 `.onion` 泄漏 |
| `1000121`–`1000123` | TCP C2 / IRC | 常见 C2 端口出站/入站连接（`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver）及 IRC C2 信道（`NICK`/`JOIN`/`PRIVMSG`） |
| `1000124`–`1000127` | 局域网/外部 TCP | WinRM（`5985/5986`）与 WMI/RPC（`135`）横向移动、SMB（`445`，6/30 秒）扫描/爆破及外部访问 Kerberos/LDAP（`88,389,636`） |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | HTTP LOLBins（`CertUtil`、`Microsoft BITS`、`.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf` 载荷）、HTTP 下载 `.dll`/`.msi` 及 NTP 突发（`15/60 秒`） |

---

## 6个 审定结果

| # | 强制性测试 | 结果 | 证据 |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V`和`snort -W` | **辅助人员** | `Version 2.9.20-WIN64 GRE (Build 82)` → 10个列出的NPF接口(物理适配器 + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **辅助人员** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3个a | 审委会规则`ping` (在门口) | **辅助人员** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` 注册于 `C:\Snort\log\alert.ids` |
| 3b | Nmap 规则(SYN、FIN、XMAS、NULL、有效载荷)和SSH `:22` | **辅助人员** | `SID 1000020`, `1000030` TCP 套接字发射 `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` 射入物理适配器(`alert.ids`)使用L2为 `wpcap.dll` |
| 联合国 | RDP规则(`:3389`) | **辅助人员** | `SID 1000040`: `"Intento de conexión RDP"` TCP 套接字发射到 `$LOCAL_IP:3389` 被俘地点: `\Device\NPF_Loopback` (连接主机本身不会跨越物理NIC). |
| 第3款d项 | 监测领域(`facebook`、`instagram`、`tiktok`、`pastebin.com`) | **辅助人员** | `SID 1000001`,`1000003`,`1000004`,`1000005`在Loopback使用HTTP TCP `:80`和`SID 1000002`(DNS UDP `:53`)发射. |
| 3个e | Fuga DNS (法语)`:53`和 DoT (`:853`) | **辅助人员** | 粮食计划署的防火墙街区清除UDP `:53` 在到达物理适配器前插座 。 `SID 1000050`, `1000051` 和 `1000080` 经核实 `alert.ids` 使用 `wpcap.dll` |
| 3f | 当地发现和WPAD | **辅助人员** |  `SID 1000060` (mDNS 负债), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD 联合民主党, `SID 1000071` (WPAD `Host: wpad` 输入 `http_header` 和(或) `SID 1000072` (WPAD `/wpad.dat` 输入 `http_uri` 登记在 `alert.ids`  |
| 4 | 除局域网外的精确模式/流量 | **PASS(限额802.11)** | 多播坑 mDNS IPv4 / IPv6 来自被动捕捉到的第三方 Unicast 802.11 在第三方中受AutoFi 固件限制,无监视模式 |
| 5 | `C:\Snort\log\alert.ids` 和旋转 | **辅助人员** | `alert.ids`在测试`snort-logrotate.ps1`(`ExitCode: 0`)时激活并生长,并验证了`C:\Snort\log\archive\alert-*.ids.zip`压缩文件. |
| 6 | Windows 服务持久和监视 | **辅助人员**| `SnortIDS`(`Automatic`,`Running`)在`Stop-Service SnortIDS -Force`之后,`watchdog.ps1`在**4 s**重获并注册了`SNORT_RESTART`. `integrity-check.ps1 -Verify` OK(`49` 文件) 存档副本 |
| 7 | 安全推进通知(`ntfy`) | **辅助人员** | 手动测试(`snort-notify.ps1 -Test`)以及使用`tor-socks5`(有直接的HTTPS备份)农场发送的实际警报,由SID限定为6批货物/`15 s`和`20 s`/`60 s`; 重新分级的内部图片(`LAN(.xxx)`,`LAN-IPv6`) |
| 8 | 与堡垒共存 | **辅助人员**| `test_fortress.ps1`**28 / 28 问好**和 `verify_snort.ps1`**28 / 28 问好** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS 当地 `40 ms` (无缓存) / `1 ms` (缓存) Tor `223 ms` 产出 |

> **重复注释:** `C:\Snort\etc\threshold.conf`(`extras/snort/threshold.append`)按原产地限制每个SID从60克到300克. 如果`verify_snort.ps1`再次在该窗口内运行,则一些SID没有注册,检查显示AVSO. 等待5分钟或重置`SnortIDS`,以明确通过.

---

## 7个 ntfy 安全频道管理和主题旋转

高 en随机化主题(`fortress-snort-<32 hex>`)与**DPAPI(`LocalMachine`)**在`C:\Snort\etc\notify.env`加密,从未用登录码或源码写入.

- **检查当前** 订阅 URL(只有管理员,将频道添加到 `ntfy` 移动应用中):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **密码旋转主题**(生成新的128位重构 `notify.env`并重新启动监视器):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **发送手动测试:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. 联合国 鼻音管理器(N)`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

用菜单操作 Snort 控制台程序而不回顾命令 。 `GESTOR_SNORT.cmd`投手订购高架(UAC)并打开`snort-manager.ps1`. 它还支持直接自动化模式:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| 选项 | 函数 | 细节 |
| :---: | :--- | :--- |
| 1 | 常规 | 服务, `snort.exe` 进程(pID, uptime, CPU, 内存), `alert.ids`, 24小时提醒, 任务, 监视狗, 通知, 旋转和配置 |
| 2 | 提示 | SID(Top 15)和带有小时,SID,协议和原产地→目的地过滤器`-Sid`和`-Lineas`的最终N提示 |
| 3 | 规则和过滤器 | 全部 76 条规则（SID、版本、协议、消息）、`threshold.conf` 中的 `event_filter` 过滤器以及按 SID 检索单条规则 |
| 4 | 配置 | 网络变量, `checksum_mode`, `logdir`, `detection` 包括17个预处理器, 服务和关键文件 |
| 5 | 核查 | 运行 `verify_snort.ps1`(完成, 没有 ntfy, 没有循环或带 `-TestRecovery`) |
| 6 | 服务 | 查看状态、 开始、 停止或重设 `SnortIDS` |
| 7 | 旋转 | `alert.ids` 状态, `log\archive` 档案和档案 `snort.log.*` 渔获量运行 `snort-logrotate.ps1 -Force` |
| 8 | 通知 | 观察者状态,注册的最后一行,测试推,查看话题或旋转话题 |
| 9 | 诚信 | `integrity-check.ps1 -Verify` 和/或(或) `test_fortress.ps1` |
| 10 | 报告 | 吉纳拉 `C:\Snort\log\informe-snort-<fecha>.txt` 包含状态、提醒、规则、过滤器、配置、任务和通知 |
| 11 | 任务 | `Snort_*`和`AdGuardHome_Fortress_*`具有状态,最终性能,结果和下一次性能. |
| 12 | 帮助 | 选项、文件、规则、过滤器和解决问题的详细指南 |

> 管理器只在信息选项中读取状态和提醒。 选项 5- 10 运行实际动作(检查、 服务、 旋转、 推) ntfy如果你在5分钟内重复检查, `event_filter` 可以给AVIDOS。

---

## 9. 国家 完全还原

到Uninstall Snort的集成干净(服务,任务,监视器过程,添加了`PATH`输入,`C:\Snort`文件夹并恢复`watchdog.ps1` + `fortress.manifest.json`)而不触碰`AdGuardHome`,`tor`,`GoodbyeDPI`,`WinDivert`和`Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## 更新 v2.2.9

- `scripts/snort-notify.ps1`与`SNORT_NTFY_VIA_TOR=1`(除`SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`外没有直接倒置)的故障关闭,由Tor,旋转SOCKS和60s的后置.
- `scripts/snort-logrotate.ps1` purga登录NSSM(保存10)和破损的`snort-notify.log` `scripts/snort-health.ps1`和`scripts/watchdog.ps1`共享`Global\FortressSnortService` mutex.
- `1000103`(`dsize:>512`)和`1000110`-`1000112`(`pcre`,附在实际延长后)标准经`snort -T`验证; 2. `extras/snort/*.ps1`是`scripts/`包装机`verify_snort.ps1`和`snort-manager.ps1`匹配`jpscalero/snort-fortress` v1.1.1.0.

## 更新 v2.2.10

- **`snort-notify.ps1`**编号: 中间线 `.curlcfg` 带有有效 ASIs 的临时文件 (`S-1-5-18`, `S-1-5-32-544` 和 `S-1-5-19`虚空和纯洁 `icacls` 经核查 `$LASTEXITCODE` 然后只写 URL / 符号 。 文件从 `finally`.
- **`VER_SNORT.exe`**: Q: `jpscalero/snort-fortress` v1.1.0的WINforms Visor(不含Authenticode并与`FileVersion 0.0.0.0`)不联合部署到`C:\Snort`. 退休和留职 与外部后卫。 使用`COMPROBAR_SNORT.cmd`或`GESTOR_SNORT.cmd` 如果想要获得Visor,请从`snort-fortress`发布中获取.
-  **合法警报**: `1000060` (mDNS 邻居Irev4 / Irev6 `.93`, `.108`, `.115` 或当地 `fe80::...`), `1000061` / `1000062` / `1000070` 期间 `verify_snort.ps1` (测试探测器来自 `.247` 和 `1000105` (用户代理) `curl` (d) 预测IRS的检测和无功能。 主机不会发射 LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` 正在和 `Dnscache\Parameters\EnableMDNS=0`.
-  **均等**: `.gitattributes` 固定 `*.ps1`, `*.cmd` 和 `*.rules` 在CRLF中, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` 和 `rules\local.rules` 把SHA-256与寄存器完全相同

## 更新 v3.0.0 — 76 条规则、XDR 关联分析与 Snort 3 / Suricata 路线图

- **新增 20 条经 `snort -T` 校验的规则（`SID 1000114`–`1000133`）：** 被动检测 TCP/UDP `443` 及 SNI DoH 绕过、UDP/TCP DNS 隧道、`.onion` 泄漏、现代 C2 端口（Cobalt Strike/Sliver/IRC）、WinRM/WMI/SMB/Kerberos 横向移动、LOLBins（`CertUtil`、`BITS`、`HTA`/`VBS`、`.dll`/`.msi`）以及 NTP 突发，并在 `extras/snort/threshold.append` 中配备专用 `event_filter`。
- **与 Fortress XDR v4.5.2 集成：** `fortress-xdr/src/xdr_snort.py` 实时采集 `C:\Snort\log\alert.ids`，并在杀伤链图谱中将 NIDS 告警与 Sysmon、JA4 和 DNS 事件进行关联分析。
- **按作用域 ACL 清除残留 ACE：** `scripts/fortress-health.ps1` 中的 `Set-FortressPathAcl` 在执行 `Assert-FortressSnortAcl` 前会自动移除任何残留的显式 SID（`S-1-5-21-...`）。
- **已规划演进方向（Issues `#20`–`#24`）：** CI 离线 PCAP 回归测试集、Snort ↔ XDR ↔ AdGuard 双向联动管线、经由 Tor 的社区规则更新器、**Snort 3 Win64 Npcap** 共存支持，以及带原生 JA4 + EVE JSON 的 **Suricata 7/8（Linux/网关）**。
