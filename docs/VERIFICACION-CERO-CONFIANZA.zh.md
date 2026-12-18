# 零信任验证：证明一切真实有效

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

为了 100% 确认**堡垒（The Fortress）**确实在真实网络流量上执行保护，而不仅仅是打印绿色对勾或返回陈旧的缓存应答，请将仓库测试套件与下面这 **8 项独立、实证且具破坏性的测试** 结合起来，在**提权的 PowerShell（管理员）**窗口中运行。

---

## 0. 自动化基线 + 实时崩溃恢复测试

首先运行两个内置验证套件，并将 `-TestRecovery` 传递给 `verify_snort.ps1`，从而故意停止 `SnortIDS` 并计时观察直到看门狗（Watchdog）将其重新拉起：

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

然后运行下方的 **8 项独立检查**，在不单独依赖内部断言的情况下验证物理强制执行效果。

---

## 1. 防火墙反向证明：尝试 DNS 泄漏（必须失败）

如果 Windows Filtering Platform (WFP) 规则确实处于活动状态，任何直接出站的 DNS、DoT 或公共 DoH 尝试都**必须失败**：

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **这证明了什么：** 确认 `AdGuard_Block_Outbound_DNS_UDP`、`AdGuard_Block_Outbound_DOT_853` 和 `AdGuard_Block_Outbound_DOH_IPs_TCP` 已在内核中主动强制执行。如果 `8.8.8.8` 返回了 A 记录，则说明存在开放的泄漏路径。

---

## 2. 53 端口独占所有权及 AdGuardHome 零直接外连

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **这证明了什么：** 排除了 `SharedAccess`（`svchost.exe`）劫持 IPv4 `:53` 的可能，并证明 `AdGuardHome.exe` 严格仅通过回环地址（`127.0.0.1:5336` 或 `5350`）发送查询，从不直接向第三方 IP 发起连接。

---

## 3. Tor 出口盲测证明、实时 `.onion` 解析与外部 DNS 泄漏预言机

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

此外，在浏览器中打开 **`https://dnsleaktest.com`**（*Extended test*）或 **`https://ipleak.net`**：
* **这证明了什么：** `check.torproject.org` 必须返回 `"IsTor":true` 且出口 IP 与您的 ISP IP 不同；`.onion` 查询必须返回 `10.192.x.x` 合成 IP（`AutomapHostsOnResolve`）；并且外部泄漏检测站点绝不能显示您的 ISP DNS 解析器或家庭 IP。

---

## 4. 绕过缓存、实时 DNSSEC 验证失败与主动规则拦截

由于乐观 RAM 缓存会在 `0 ms` 内应答重复域名，因此请使用无法从缓存伪造的查询进行测试：

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* 打开 `http://127.0.0.1:3000` -> **Query log**：验证该随机子域名刚刚通过 `127.0.0.1:5336` 解析，且 `use-application-dns.net` 已被拦截。如果 `dnssec-failed.org` 返回了 IP 地址，则说明 DNSSEC 验证未强制执行。

---

## 5. 验证浏览器无法通过内置 DoH 绕过 Windows DNS

* 在 **Chrome / Edge / Brave** 中：打开 `chrome://policy`、`edge://policy` 或 `brave://policy`，确认 `DnsOverHttpsMode` 显示为 **`off`**。
* 在 **Firefox** 中：打开 `about:config`，验证 `network.trr.mode` 设置为 `0` 或 `5`。

---

## 6. 实时后台进程、并行内核驱动（`Npcap` + `WinDivert`）与活动日志

```powershell
# Active Node daemons (AI Sentinel, Decoy DNS and DoH/Tor Bridge)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Kernel drivers coexisting without conflict
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Fresh timestamps proving real ongoing execution
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **这证明了什么：** `npcap` 和 `WinDivert` 均必须显示为 `Running`；`decoy.log` 必须每 `20–55 s` 记录一次新活动，且 `watchdog.heartbeat` 的修改时间距今必须保持在 `< 120 s` 以内。

---

## 7. 实时 Snort IDS 抓包、`alert.ids` 字节增长与 DPAPI/Tor 推送测试

不要仅仅依赖 `SnortIDS` 显示 `Running`：请生成新的真实线路流量并确认精确的字节增长及加密推送投递：

```powershell
$log = 'C:\Snort\log\alert.ids'
$before = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Real ICMP ping to default gateway (triggers SID 1000010 on the physical adapter)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$after = (Get-Item $log).Length
Write-Host "alert.ids: $before -> $after bytes"
Get-Content $log -Tail 5

# Confirm DPAPI ciphertext inside notify.env (no plaintext secret) and trigger live ntfy push
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **这证明了什么：** `alert.ids` 在磁盘上立即增长并带有当前时间戳，`notify.env` 存储以 `DPAPI:`（`LocalMachine`）为前缀的密文，且您的手机会收到通过 Tor SOCKS5 发送的测试告警。

---

## 8. 破坏性自愈与 SHA-256 密码学完整性测试

```powershell
# 1) Verify SHA-256 hashes of all deployed scripts/binaries against fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Compare AdGuardHome.exe hash against baseline record
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Manually kill SnortIDS and watch watchdog.log recover it automatically (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* 在 **30–40 秒**内，`watchdog.log` 必须记录该服务中断并自动重启 `SnortIDS`（按 `Ctrl+C` 退出 `-Wait`）。您也可以对 `Stop-Service tor -Force` 执行相同的破坏性测试，并观察 `watchdog.ps1` 在两次 `9050` 探测失败后将其恢复。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
