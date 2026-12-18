# 故障排查

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## 安装后无法联网

1. 检查 AdGuard 是否响应：

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. 启用跟踪运行故障保护（failsafe）：

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. 如果日志显示 `EMERGENCY MODE`，则 DNS 已切换为 `1.1.1.1` 且防泄漏规则已关闭：您的网络已恢复。请检查 AdGuard 无法启动的原因（`AdGuardHome.log`）。

## “Port 53 in use”或 AdGuard 无法启动

`SharedAccess`（ICS）会劫持该端口。安装程序会将其停用；如果某些操作重新启用了它（例如系统更新、移动热点），请再次运行：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

警告：禁用 `SharedAccess` 后，**Windows 移动热点将无法使用**。USB 网络共享仍可正常使用。

## DNS 正常工作但 `.onion` 域名无法解析

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

如果不存在端点，说明 `torrc` 中缺少 `DNSPort`。请复制 `config/torrc.template` 并重启 Tor。

## Tor 已连接但延迟极高

这是正常现象：每次冷查询都需要经过三个中继节点。请确认 AdGuard 的缓存已启用，且 `MaxCircuitDirtiness` 未设置过低（推荐值为 1800 s）。如果 ISP 对 Tor 进行限速，请在 `torrc` 中启用网桥（bridges）。

## 哨兵未启动或陷入循环重启

当缺少凭据时，看门狗（watchdog）不再重新拉起它。请检查：

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

常见原因：

| 日志中的症状 | 原因 | 解决方案 |
|---|---|---|
| `missing ADGUARD_PASSWORD` | `.env` 不存在或为空 | 从 `.env.example` 创建 `config/.env` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | 缺少密钥 | 设置密钥或配置 `AI_MODE=off` |
| `watchdog.log` 中出现 `No launcher` | 未复制 `.cmd` 文件 | 重新运行安装程序 |

## 累积了大量 `wscript.exe` 进程

这是 1.0.0 版本的缺陷：看门狗每隔 30 秒就会启动一个新的启动器，而未检查是否已有进程正在运行。2.0.0 版本通过运行中启动器检测以及 5 分钟冷却时间避免了此问题。清理残留进程：

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome 或 Edge 绕过过滤

它们启用了自带的 DoH。请应用策略并在 `chrome://policy` 中检查：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## 测试套件在诱饵检查中报告 WARNING

如果诱饵进程是由 SYSTEM 启动的，在未提权的情况下无法读取其命令行。这只是**警告（warning）**，并非真正的故障：请以管理员身份运行测试套件。

## 想要撤销所有更改

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

除非添加 `-RemoveData`，否则将保留配置、日志和备份。

## 看门狗未更新心跳（测试 13）

如果 `watchdog.heartbeat` 已有数小时或数天未更新，请检查计划任务及其运行身份：

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard 会执行 `permcheck`，可能会从目录 ACL 中移除 SYSTEM。因此看门狗必须以管理员用户账户在 S4U 模式下运行：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

如果该文件无法读写，请在提权控制台中修复其 ACL：

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

请勿再次将看门狗注册为 SYSTEM：下次启动 AdGuard 时 ACL 可能会再次将其移除。

## Wi-Fi 或 IPv6 仍在使用路由器 DNS

如果某个网卡仍保留 `192.168.0.1` 或 IPv6 DNS `fec0:...`，问题不在 AdGuard，而在网络适配器配置。请检查所有接口，包括虚拟网卡和已断开连接的网卡：

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

在**提权**控制台中重新应用故障保护：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

正确状态应为：所有带 IP 地址的非环回（non-loopback）接口的 IPv4 DNS 均为 `127.0.0.1`。如果启用了 IPv6 协议栈，请添加 `::1`，测试 17 会执行真实的 IPv6 查询。如果通过策略禁用了 IPv6（`DisabledComponents=255`），则没有可配置的 IPv6 地址，测试套件会将仅 IPv4 视为完整状态。详见：[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.zh.md)。

## DNS 自动恢复为 127.0.0.1

这是 `AdGuardHome_DNS_Failsafe` 故障保护的预期行为：只要 AdGuard 正常响应，它就会采用 `127.0.0.1`，确保系统永不丢失 DNS。这既不是泄漏，也不是测试 17 失败。

`AdGuard_Block_Outbound_DNS_UDP` 和 `AdGuard_Block_Outbound_DNS_TCP` 规则会阻止**任何**程序（`Program=Any`）访问 53 端口，包括路由器。因此 DHCP（`192.168.0.1`）无法解析；唯一可用的状态是 `127.0.0.1`。可通过以下命令检查：

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

`test-dhcp-mode.ps1` 脚本仅用于诊断：它会临时禁用 DNS 53 规则、测试 DHCP，然后**仅恢复** `127.0.0.1`、防火墙规则和计划任务。请勿将其用作永久配置。如需主动设置 DNS，请使用：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

在此网络上，即使禁用规则，路由器也会拒绝 DNS 请求，因此 DHCP 无法解析。请勿指望通过开放 53 端口来解决此问题。

## 加固后 NetBIOS 仍处于 1/2 状态

注册表中已设为 `NetbiosOptions=2`，但网络适配器在重启前可能会保留先前状态。运行 `harden-network-protocols.ps1` 并重启 Windows 即可，无需再次运行加固脚本。

## fortress.manifest.json 拒绝访问（测试 21）

清单文件不包含任何密钥，且必须在未提权状态下可读。在提权控制台中执行：

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

修改脚本后请重新生成清单文件；否则测试 21 也会因哈希过期而失败。

## Tor 被阻断：网桥（`tor-bridges.ps1`）

如果 Tor 引导（bootstrap）卡住或出口探测持续失败：

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## 告警未送达（`fortress-alerts.ps1`）

1. 检查当前状态（令牌会保持脱敏）：

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. 确认在 `config\.env` 中已设置 `ALERTS_ENABLED=1`。
3. `NTFY_URL` 仅接受 `https://` 或 `http://127.0.0.1` / `http://localhost`（外部明文 HTTP URL 会被拒绝，以确保主机元数据绝不以明文发送）。
4. 如果告警因 `rate-limited` 被跳过，说明仍处于 `ALERT_MIN_INTERVAL` 冷却期内（每个错误码默认 300 s）。

## 上游轮换已回滚（`rotate-upstream.ps1`）

如果 `rotate-upstream.ps1` 发生回滚（`data\upstream-rotation.state.json` 中 `rolledBack=true`），说明由于 `--check-config`、YAML 不变量检查或切换后 `127.0.0.1:53` 探测失败，系统已自动恢复 `.bak-rotation-*` 备份。可使用以下命令查看候选项并在不写入的情况下进行演练：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## 合法网站显示 `ERR_ADDRESS_INVALID`（例如 `netflix.com`）

Snort 以被动 IDS 模式运行，**不会**丢弃流量。如果浏览器显示 `ERR_ADDRESS_INVALID`，是因为 AdGuard Home 返回了 `0.0.0.0`——该服务在 `filtering.blocked_services.ids` 中被启用拦截，或命中了 `C:\AdGuardHome\AdGuardHome.yaml` 中的拦截规则。

1. 在 Web 管理面板（`http://127.0.0.1:3000` -> *Filters -> Blocked services* 或 *Query log*）中查看拦截原因。
2. 如有需要请解除拦截该服务，刷新 Windows DNS 缓存（`Clear-DnsClientCache`），并强制刷新页面（`Ctrl+F5`）。

## 因 32 位 DLL 或 `Npcap` 导致 `snort.exe -V` 或 `SnortIDS` 失败

官方 Snort 2.9.20 Win64 安装包会在 `C:\Snort\bin\` 中附带 32 位 WinPcap DLL（`wpcap.dll`、`Packet.dll`、`WanPacket.dll`、`npptools.dll`）。请运行 `scripts\setup-snort.ps1`（或将它们移动到 `C:\Snort\bin\legacy-x86-winpcap-bak\` 并将 `C:\Windows\System32\Npcap` 添加到系统 `PATH` 的最前面），同时不要改动 `WinDivert`。

如需一键验证完整的 IDS + Fortress 技术栈，请双击 `COMPROBAR_SNORT.cmd`（或运行 `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`）。

---

## 在高校、办公场所以及配合 VPN 使用 The Fortress

将 **The Fortress** 主机接入机构网络（高校校园网、*eduroam*、医院、企业办公网）或将其与 **VPN**（机构 VPN 或商业 VPN）结合使用时，本地 Windows 筛选平台（WFP）规则、Tor/`WinDivert` 隧道与虚拟网络适配器之间会产生特定交互。下文按网络层级逐一解析这些环境下断网的准确原因。

```mermaid
flowchart TD
    Net["🏫 高校/企业网络或 VPN"] --> Gate{"强制门户或 Tor/53 端口被阻断？"}
    Gate -->|"强制门户 / 登录前无互联网访问"| Fail1["⚠️ Failsafe 检测到 127.0.0.1:53 TCP 存活<br/>不会触发 EMERGENCY；防火墙阻断 :53 DHCP"]
    Gate -->|"NGFW 防火墙阻断 Tor 或 UDP :53"| Fail2["⚠️ Tor 9050 或 Unbound 5335 被阻断<br/>桥接器 5336 返回 SERVFAIL"]
    Gate -->|"Split-DNS VPN 或 Kill-Switch 已启用"| Fail3["⚠️ failsafe/analyzer 将 VPN 网卡强制设为 127.0.0.1<br/>:53/NRPT 阻断破坏内网或 Kill-Switch"]
    Gate -->|"HaGeZi 过滤规则 + GoodbyeDPI MTU"| Fail4["⚠️ filter_52 阻断 VPN 主机或 WinDivert<br/>对低 MTU VPN 数据包进行分片"]
```

### 场景 1：仅使用 Fortress DNS 时在高校/机构网络断网

即使尚未启用任何 **VPN**，在校园 Wi-Fi 或有线网口下仍可能因以下五个具体技术原因断网：

1. **强制门户（Captive portal）闭环死锁（`Test-AdGuard53`）**：
   - `scripts/failsafe-dns.ps1` 通过向 `127.0.0.1:53` 发起 TCP 套接字检查来验证 AdGuard 健康状态（`Test-AdGuard53`），而不是解析外部域名（专门用于避免单个上游卡顿时产生误报）。
   - 由于 `AdGuardHome.exe` 在本地保持存活，failsafe **不会进入 `EMERGENCY MODE`**：它会继续在 Wi-Fi 适配器上保留 `127.0.0.1`，并保持启用 `AdGuard_Block_Outbound_DNS_UDP/TCP`（`Program=Any`）。
   - 校园网网关会拦截流量或要求通过其内部 DHCP DNS（`10.x.x.x` / `172.16.x.x`）解析认证登录门户，之后才放行出站流量。与此同时 Tor（`9050`）无法完成引导 -> `doh-tor-bridge.js`（`5336`）返回 `SERVFAIL`，而 Windows 也无法通过明文 UDP `:53` 解析门户域名，因为防火墙将其拦截了。
2. **校园防火墙阻断直连 Tor 节点或公共 DoH IP**：
   - 机构 NGFW/IPS 通常会阻断 Tor 目录/OR 端口（`9001`、`9030`、Tor TLS 指纹）以及已知的 DoH IP 地址。
   - 症状：Windows 显示“无 Internet”或连接受限；`127.0.0.1:53` 在本地有响应，但未缓存的查询超时（`AdGuardHome.yaml` 中的 `upstream_timeout: 5s` 甚至比 `doh-tor-bridge.js` 的 `12s` 超时更早触发）。
   - 修复：通过 `scripts\tor-bridges.ps1` 启用 **Tor 网桥（`snowflake` 或 `obfs4`）**，并切换到 **`censorship`** 配置档（`upstream_timeout: 10s`）。
3. **机构 TLS 检测（MITM 代理）或强制 WPAD/PAC 代理**：
   - `doh-tor-bridge.js` 会通过 SOCKS5 在固定 IP 上严格校验 `dns.quad9.net` / `cloudflare-dns.com` 的 TLS 证书。如果校园网在放行外网前强制启用 HTTPS MITM 代理，除非 Tor 网桥绕过代理，否则严格 TLS 校验会按失败关闭原则（fail-closed）中止连接。
   - 此外，`scripts/harden-network-protocols.ps1` 设置了 `AutoDetect = 0` 和 `DisableWpad = 1`：如果机构要求通过 WPAD/PAC 自动发现代理才能上网，即使 DNS 正常，浏览器也会一直卡住。
4. **使用了 `privacy` 配置档（递归 Unbound `:5335`）**：
   - `privacy` 会由 Unbound 直接向根/顶级域/权威域名服务器发送明文 `53/UDP` 查询。几乎所有校园网和公共网络都会阻断其自身 DHCP DNS 解析器之外的直接出站 `53/UDP` 流量，导致立即全部返回 `SERVFAIL`，直到切换回 `tor` 才会恢复。
5. **`GoodbyeDPI`（`WinDivert64.sys`）与 802.1X NAC 或严格中间盒（middlebox）冲突**：
   - 使用 NAC 客户端或 DPI 中间盒的网络会丢弃经过拆分 TCP `ClientHello` / TTL 欺骗的数据包，导致在 DNS 解析成功之后 HTTPS 连接静默断开（`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`）。

### 场景 2：VPN + The Fortress DNS 组合使用导致断网

在 **The Fortress** 之上启用 **VPN**（机构 VPN 如 *Cisco AnyConnect*、*Palo Alto GlobalProtect*、*FortiClient*、*OpenVPN*、*WireGuard*；或商业 VPN 如 *Mullvad*、*ProtonVPN*、*Tailscale*）可能会触发**七种相互冲突的故障机制**，从而同时切断校园内网和公共互联网：

1. **虚拟 VPN 适配器被 `failsafe-dns.ps1` 和 `fortress-analyzer.ps1` 覆写回 `127.0.0.1`**：
   - `Get-TargetAdapters`（`failsafe-dns.ps1`）与 `Get-FortressAdapters`（`fortress-analyzer.ps1`）都会匹配所有带有 IP 且名称不为 `*Loopback*` 的网卡（`Get-NetAdapter -IncludeHidden`）——这会**捕获每一个虚拟 VPN 网卡**（`Wintun`、`TAP-Windows`、`WireGuard`、`AnyConnect`、`FortiSSL`、`Tailscale`）。
   - 每隔 `1–2 分钟`，它们就会将 VPN 适配器的 DNS 改回 `127.0.0.1`（`::1`）并重新启用 `AdGuard_Block_Outbound_DNS_UDP/TCP`。
2. **Split-DNS、校园内网与 Windows NRPT 被破坏**：
   - 高校/企业 VPN 会下发私有 DNS 服务器（`10.x.x.x` / `172.16.x.x`）以及针对内部后缀（`*.uni.local`、校园门户）的 Windows **NRPT**（*名称解析策略表*）规则。
   - 一旦 VPN 适配器被强行设为 `127.0.0.1`，AdGuard 就会将这些内部主机名通过 Tor 转发给 Quad9/Cloudflare（返回 `NXDOMAIN`）。如果 Windows 通过 NRPT 将它们直接路由至 VPN 的 `53/UDP/TCP` DNS，`AdGuard_Block_Outbound_DNS_UDP/TCP`（`Program=Any`）又会静默丢弃这些数据包。许多 VPN 客户端在检测到 DNS 故障或策略被篡改后会**断开隧道或锁定所有流量**。
3. **与商业全隧道 VPN Kill-Switch / WFP 规则直接冲突**：
   - 商业 VPN 的防泄漏规则通常会阻断本地环回 DNS `127.0.0.1:53` 或非隧道数据包，而 Fortress 的 WFP 规则（`AdGuard_Block_Outbound_DNS_*`、`DOT_853`、`DOQ_853`、`DOH_IPs_*`）则会阻断 VPN 提供商的 DNS 服务器。双方防火墙互相拦截对方的 DNS（`DNS_PROBE_FINISHED_NO_INTERNET`）。
4. **VPN 网关被 `HaGeZi filter_52` 拦截**：
   - `config/AdGuardHome.template.yaml` 默认启用 **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass`（`filter_52`）**。当 VPN 客户端通过 AdGuard Home 解析其网关主机名（`vpn.university.edu` 或商业中继节点）时，该规则列表可能返回 `0.0.0.0` / `NXDOMAIN`，导致隧道无法连接或重连。
5. **Tor-over-VPN 电路重建与超时不匹配（`5s` 对 `12s`）**：
   - 切换 VPN 会改变 Windows 的默认路由，而 `tor.exe`（`9050`）仍持有绑定在旧链路上的套接字 -> Tor 必须在 VPN 隧道*内部*重建三跳电路（耗时 10–30 s）。AdGuard 的 `upstream_timeout: 5s` 会在 `doh-tor-bridge.js`（`TIMEOUT_MS = 12000`）返回应答之前超时，使查询大量返回 `SERVFAIL`。
6. **双重分片（`GoodbyeDPI` + 较低的 VPN MTU）**：
   - WireGuard（`MTU ~1420`）和 OpenVPN/IPsec（`MTU 1280–1380`）会缩小有效载荷大小。将其与 `WinDivert` 的 TCP 头部拆分/窗口篡改叠加，会导致 TLS 握手卡死（`ERR_CONNECTION_TIMED_OUT`）。
7. **与 Tor `VirtualAddrNetworkIPv4 10.192.0.0/10` 发生子网冲突**：
   - 在 `config/torrc.template` 中，Tor 将 `.onion` 服务映射到 `10.192.0.0/10`（`10.192.0.0`–`10.255.255.255`）。如果校园网或 VPN 地址池在此范围内分配地址，路由就会与 Tor 的虚拟子网冲突。

### 高校或 VPN 环境下的诊断步骤

在**提权 PowerShell（管理员）**中运行以下命令：

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### 安全运行与修复方案

#### 方案 A：保持 AdGuard + Tor 运行并共存（Split-DNS 校园 VPN 或受限 Wi-Fi）

1. 在 AdGuard *自定义过滤规则*（`http://127.0.0.1:3000`）中将机构 VPN 网关加入白名单，避免被 `HaGeZi filter_52` 拦截：
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. 切换到 `censorship` 配置档（`upstream_timeout: 10s`），并在 Tor 中继节点被阻断时启用 `snowflake` 网桥：
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. 如果在校园 Wi-Fi 或 VPN 下 DNS 正常但 HTTPS 页面卡死，可仅暂停 `GoodbyeDPI`（DNS over Tor 仍保持运行）：
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. 如果机构 LAN/VPN 使用 `10.192.0.0/10`，请将 `%APPDATA%\tor\torrc`（或 `C:\AdGuardHome\tor\torrc`）中的 `VirtualAddrNetworkIPv4` 修改为 `172.16.0.0/12` 并重启 `tor`。

#### 方案 B：干净地临时暂停（强制门户、强制 WPAD/PAC 或不兼容的 Kill-Switch VPN）

> **重要提示：** 仅运行 `failsafe-dns.ps1 -Restore` 是不够的，因为 `AdGuardHome_Fortress_Analyzer`（1 分钟）、`AdGuardHome_Fortress_Failsafe`（2 分钟）、`AdGuardHome_Fortress_Watchdog`（5 分钟）和 `AdGuardHome_Fortress_Guard`（10 分钟）会在几分钟内自动恢复 `127.0.0.1` 和防火墙规则。

**1. 在认证或使用不兼容的 VPN 时干净地暂停 The Fortress：**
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

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. 完成后重新启用 The Fortress（通过强制门户登录或断开 VPN 后）：**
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
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## 断网原因扩展目录

除高校和 VPN 环境外，下表涵盖了在此技术栈下 Windows 11/10 出现完全或部分断网的所有其他已知原因：

| 断网原因 | 典型症状 | 精确诊断 | 解决方案 |
|---|---|---|---|
| **强制门户（酒店、机场、火车、医院）** | Wi-Fi 显示“已连接，无 Internet”；登录门户始终无法弹出。 | `failsafe-dns.ps1` 检测到 TCP `127.0.0.1:53` 处于打开状态，从而持续阻断发往路由器 DHCP 的 `:53/UDP`。 | 使用上方的**方案 B（干净地临时暂停）**完成登录，然后重新启用防护。 |
| **系统时钟漂移（NTP 被阻断 / CMOS 电池耗尽 / 双系统）** | 尽管链路正常，几乎**所有**域名都返回 `SERVFAIL`，且 Tor 拒绝完成引导。 | 检查 `Get-Date` 和 `w32tm /query /status`。Tor 会拒绝偏差过大的共识时间戳，且 DNSSEC（`enable_dnssec: true`）会将有效的 `RRSIG` 签名判定为已过期。 | 强制同步时钟（`w32tm /resync /force` 或 Windows 日期和时间设置）并重启 `tor` 和 `AdGuardHome`。 |
| **`privacy` 配置档（Unbound `5335`）被 ISP/公共 `:53` 过滤阻断** | 切换到 `-Profile privacy` 后立即断网，切回 `tor` 正常。 | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` 超时，因为上游直接出站的 `53/UDP` 被阻断。 | 切回 `tor`：`powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`。 |
| **纯 IPv6 网络或异常 RDNSS（`fec0:...`）与 `aaaa_disabled: true` 冲突** | 手机热点或纯 IPv6 校园网仅提供 IPv6 连通性，或强制下发 ISP 的 IPv6 DNS。 | `Get-DnsClientServerAddress -AddressFamily IPv6` 显示外部 DNS，或 `Get-NetRoute` 中缺少 IPv4 默认路由。 | 检查 `torrc` 中的 `ClientUseIPv6` 与 `AdGuardHome.yaml` 中的 `aaaa_disabled`，或通过方案 B 临时暂停。 |
| **睡眠/休眠或 Wi-Fi <-> USB 扩展坞/热点切换（`Wi-Fi 2`、`Ethernet 2`）** | 唤醒或切换网卡后，查询卡顿 30–90 s 或持续失败。 | `watchdog.ps1` 仅对字面别名为 `Wi-Fi` 和 `Ethernet` 的接口同步 `bind_hosts`，且 Tor 与 `doh-tor-bridge.js` 中保留了陈旧的 TCP/HTTP2 套接字。 | 执行 `Restart-Service tor -Force`，重启 `AdGuardHome_Fortress_DoHBridge`，运行 `Clear-DnsClientCache` 并在浏览器执行 `brave://restart` / `chrome://restart`。 |
| **DoH/Tor 桥接器 `5336` 宕机或队列积压** | `AdGuardHome` 在 `:53` TCP 正常响应，但所有未缓存域名都返回 `SERVFAIL`。 | `Test-NetConnection 127.0.0.1 -Port 5336` 失败，或 `C:\AdGuardHome\doh-bridge.log` 出现重复的 SOCKS5/TLS 错误。 | 运行 `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` 或重启 `AdGuardHome_Fortress_DoHBridge`。 |
| **在 2 分钟 failsafe 窗口期内手动/意外停止 `AdGuardHome`** | AdGuard 停止后浏览立即中断，直到下一个 failsafe 周期运行才恢复。 | `Get-Service AdGuardHome` 为 `Stopped`，而 `AdGuard_Block_Outbound_DNS_UDP/TCP` 仍处于启用状态。 | 运行 `Start-Service AdGuardHome` 或触发 `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`。 |
| **`GoodbyeDPI` 与 EDR、反作弊或严格 ISP DPI 不兼容** | `Resolve-DnsName github.com -Server 127.0.0.1` 成功，但浏览器卡死（`ERR_CONNECTION_RESET`）。 | 停止 `GoodbyeDPI` 后网页加载立即恢复。 | 执行 `Stop-Service GoodbyeDPI -Force`（完整保留 DNS-over-Tor 保护）。 |
| **选择性误拦截（`ERR_ADDRESS_INVALID` / HaGeZi / AI 哨兵）** | 个别合法服务或 CDN 无法加载，其他网站正常。 | 在 `http://127.0.0.1:3000` 查看 *Query log* 中是否出现 `0.0.0.0`（`blocked_services`）或来自 `ai_dns_guard.js` 的动态隔离规则。 | 解除拦截该服务或添加 `@@||domain^$important`，然后运行 `Clear-DnsClientCache` 并按 `Ctrl+F5`。 |
| **Tor 入口守卫节点失效或 ISP 限速** | `tor` 在 `9050` 端口处于 `Running`，但 `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` 屡次失败。 | `scripts\tor-bridges.ps1 -Check` 报告持续性的出口失败。 | 轮换电路（`SIGNAL NEWNYM`）或启用 `snowflake`/`obfs4`：`scripts\tor-bridges.ps1 -Apply snowflake -Restart`。 |

---

## 零信任验证（证明一切非伪造）

若要以实证且独立的方式验证（除 `test_fortress.ps1` 和 `verify_snort.ps1` 之外），防火墙确实拦截真实的 `8.8.8.8`/`853` 泄漏、DNSSEC 确实拒绝 `dnssec-failed.org`、Tor 确实将流量隧道化脱离您的 ISP、`alert.ids` 确实随真实数据帧逐字节增长，且看门狗确实在 `< 40 s` 内拉起被终止的服务，请按 **[VERIFICACION-CERO-CONFIANZA.en.md](VERIFICACION-CERO-CONFIANZA.zh.md)** 中的 8 项测试逐步验证。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
