# 全接口 DNS 配置 (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**日期：** 2026-11-28
**更新：** 2026-11-30
**范围：** Windows 11、AdGuard Home + Tor + DoH/Tor 桥接器

> **当前状态：** 本机通过策略禁用了 IPv6
> （`DisabledComponents=255`），且各接口上不存在 IPv6 地址。
> 因此当前生效的配置为 IPv4 `127.0.0.1`；本文档中的 IPv6
> 说明仅在启用 IPv6 协议栈时适用。

## 问题

堡垒模式此前仅固定了 IPv4 `127.0.0.1`。Wi-Fi 保留了路由器的 DNS
（`192.168.0.1`），并且包括虚拟 Wi-Fi、蓝牙、已断开连接的适配器以及 VirtualBox host-only 适配器在内的多个接口仍保留了 IPv6 DNS 服务器 `fec0:0:0:ffff::1/2/3`。这留下了一条连接可绕过 AdGuard 进行解析的路径。

## 应用范围

**每一个至少拥有一个 IPv4 或 IPv6 地址的非回环接口**均会进行配置，即使处于断开状态也是如此。这包括：

- 以太网和 Wi-Fi。
- 虚拟和隐藏适配器，例如虚拟 Wi-Fi 接口。
- 蓝牙。
- 带有链路本地地址的已断开适配器。

每个接口将收到以下配置：

- IPv4：`127.0.0.1`（始终配置）。
- IPv6：仅当启用 IPv6 协议栈时配置为 `::1`。在 `DisabledComponents=255` 下，由于没有可用的 IPv6 地址，IPv6 保持不变。

回环伪接口被排除在外，因为它不是网络出口。没有 IP 地址的接口（WAN Miniport、Teredo 等）不会被改动。

## 变更内容

| 文件 | 变更 |
|---|---|
| `scripts/failsafe-dns.ps1` | 在每个带有 IP 的非回环接口上保留 IPv4，并在启用时添加 IPv6 `::1`；包含已断开连接的 Wi-Fi。 |
| `scripts/install_fortress.ps1` | 应用 `127.0.0.1`，若启用 IPv6 则同时应用 `::1`。 |
| `scripts/repair-system.ps1` | `-SetSystemDns` 为带有 IP 的接口应用 IPv4，并在适用时应用 IPv6。 |
| `scripts/test_fortress.ps1` | 第 17 项检查要求 IPv4 为 `127.0.0.1`；启用 IPv6 时还要求 `::1`、在 `::1:53` 上监听以及一次真实查询测试。 |

## 手动应用

在**管理员权限**控制台中执行：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

仅当 AdGuard 正常响应时，故障保护脚本才会更改 DNS。如果 AdGuard 未响应，它会进入紧急模式，以免导致设备断网。

## 验证

### 1. 各接口配置

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

预期结果：每一个带有 IP 的非回环接口在 IPv4 上显示 `127.0.0.1`，若启用 IPv6 则显示 `::1`。任何带有 IP 的接口上都不应残留 `192.168.0.1` 或 `fec0:...`。本机已禁用 IPv6，因此仅要求 IPv4 符合预期。

### 2. AdGuard 监听 IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

输出中必须出现 `127.0.0.1`，若启用 IPv6 也必须出现 `::1`；所属进程必须为 `AdGuardHome`。

### 3. 双协议真实查询

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

IPv4 查询必须在不离开本机的情况下返回 A 记录响应。IPv6 查询仅在启用 IPv6 协议栈时适用。

### 4. 完整测试套件

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

第 17 项检查必须显示 IPv4 正常，且若启用 IPv6 则 `::1` 也正常：

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## 验证结果

已于 2026-11-30 完成验证：6 个带有 IP 的非回环接口均使用 `127.0.0.1`；IPv6 已通过策略禁用，且本机无 IPv6 地址。完整测试套件在将第 17 项检查适配至该状态后以 23/23 全部通过。

## 限制

- **回环接口：** 已从配置中排除；它不是网络出口路由。
- **无 IP 的接口：** 不会改动，因为它们无法进行 DNS 解析。
- **VPN：** VPN 在连接时可能会强制应用自身的 DNS。如果发生这种情况，请检查其配置或添加显式排除项。
- **紧急模式：** 如果 AdGuard 停止响应，故障保护脚本会设置公共 IPv4 以恢复网络并禁用防泄漏规则。这是一种恢复模式，而非常态。
- **纯 IPv6 网络：** 需要启用 IPv6 且存在可达的 IPv6 上游；当前配置使用的是通过 IPv4 运行的本地 DoH/Tor 桥接器或 Tor DNSPort。
- **已禁用 IPv6：** 由于没有可用的 IPv6 地址，因此未配置 `::1`；不存在通过该协议发生的泄漏。

## 回滚

要将适配器恢复为自动获取 DNS：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

之后，如果您希望重新启用堡垒防护，请再次应用故障保护脚本并重新生成完整性清单：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
