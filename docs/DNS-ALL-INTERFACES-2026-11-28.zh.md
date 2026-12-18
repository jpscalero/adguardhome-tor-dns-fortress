# 所有接口的 DNS (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**日期:** 2026-11-28 (英语).
**更新:** 2026-11-30 (英语).
**范围:** Windows 11, AdGuard Home + Tor + DoH / 托尔桥

> **当前状态:** 此计算机被策略禁用 IPv6
> (`DisabledComponents=255`),接口没有IPv6地址. 用于
> 活动配置为 IPv4 `127.0.0.1`; IPv6 指令
> 此文档仅在启用 IPv6 堆栈时才适用 。

## 问题

堡垒只设置了IPv4 `127.0.0.1`. WIFI 保存了 DNS 从
路由器(`192.168.0.1`)和几个接口,包括虚拟WiFi,
蓝牙 断开的适配器和VirtualBox唯一的旅店适配器
他们拿着Ipv6 `fec0:0:0:ffff::1/2/3` DNS 留下一条路
连接可以在AdGuard之外解决.

## 适用范围

* * 所有接口至少有一个
或 IPv6 * * 地址,即使它们断开。 这包括:

- 以太网与无线网.
- 虚拟和隐藏的适配器,如虚拟WiFi接口.
- 蓝牙.
- 与 Link-local 方向连接的适配器.

每个接口都收到:

- IPv4: (英语). `127.0.0.1`(总是).
- IPv6: (英语). `::1` 只有在 IPv6 堆栈被启用的情况下. 与
`DisabledComponents=255`不碰IPv6,因为没有地址可用.

循环回路伪界面被排除在外,因为它不是网络输出. 该
没有IP地址的接口(WAN Miniport,Teredo等)不被触摸.

## 变动

| 菲塞罗 | 变动 |
|---|---|
| `scripts/failsafe-dns.ps1` | 维护 IPv4 与 IP 的不启动接口, 并添加 IPv6 `::1` 如果启用,则包括免费Wi-Fi。 |
| `scripts/install_fortress.ps1` | 应用`127.0.0.1`,如果启用IPv6,则应用`::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns`将IPv4并酌情将IPv6应用于IP接口. |
| `scripts/test_fortress.ps1` | 测试 17 需要 IPv4 `127.0.0.1` 带有 IPv6 启用功能,还需要 `::1`, 听 `::1:53` 和实际协商. |

## 手动应用

在操纵台上 **高档**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

如果AdGuard响应, 故障安全只会改变 DNS 。 如果阿德盖德不回答
进入紧急模式,以避免设备没有网络。

## 核查

### 1. 联合国 接口配置

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

预期结果: 每个有 IP 的接口都显示 `127.0.0.1`
IPv4,如果启用IPv6,则使用`::1`. `192.168.0.1`和
`fec0:...`在一个IP接口. 这台IPv6电脑也坏了
这只需要IPv4.

### 2. 国家 AdGuard 在 IPv6 监听

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1`应该出现,如果IPv6已经激活,`::1`也应该出现. 进程
业主应为`AdGuardHome`.

### 3个 与两项议定书进行的再实际协商

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

IPv4咨询应在不离开设备的情况下返回A回复. 该
IPv6 检查仅在启用 IPv6 堆栈时才适用 。

### 4个 全套套装

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

检查 17 应显示 IPv4 为正确, 如果启用 IPv6,
还有 `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## 测试结果

请检查access-date=中的日期值 (帮助) 2026-11-30: 使用 IP 的 6 个接口
`127.0.0.1` IPv6被政治禁用,没有IPv6地址
团队。 整个套房通过23 / 23,并有17个调整的支票
状态。

## 限制

- **循环:** 不包括在配置中。 这不是一个出口路线。
- 没有IP的 **接口:**无法触摸,因为它们无法解决.
- **VPN: (英语).** a VPN可以通过连接执行自己的DNS. 如果是这样,我们必须
审查您的设置或添加一个明确的排除。
- **紧急模式:** 如果 AdGuard 停止响应, 失败安全设置 IPv4
公开检索网络并取消反逃逸规则。 就是这样
康复,不是正常状态。
- **仅限IPv6网络:** 需要启用 IPv6 和可访问 IPv6 上游
当前配置文件使用 DoH / Tor local 或 Tor DNSPort 桥用于 IPv4.
- **IPv6 已禁用:**没有配置`::1`,因为没有方向
可使用的IPv6 无法逃脱协议.

## 回归

要将适配器返回自动 DNS:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

那么,如果你要维护堡垒, 请再次应用故障保险
重现诚信宣言:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
