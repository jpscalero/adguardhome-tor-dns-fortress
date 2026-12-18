# 按 Windows 版本与以太网的兼容性说明

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

本文档说明在 **Windows 家庭版（Home）、专业版（Pro）、教育版（Education）和企业版（Enterprise）** 上会启用哪些堡垒（fortress）模块、每个版本会跳过哪些内容，以及当设备通过**以太网网线**而非 Wi-Fi 连接时各项功能是否都能正常工作。

> **摘要：** 在所有版本上，DNS/Tor/防火墙/故障保护（failsafe）/看门狗（watchdog）核心完全相同。不同之处在于其上可附加的 Windows 原生安全加固模块。家庭版保持基础配置文件；专业版、教育版和企业版会增加审计模块和检查项，但绝不会自动拦截应用程序。

---

## 1. 如何检测系统版本

安装程序会从 Windows 注册表中读取真实版本并计算对应的配置文件：

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

检测依据包括：

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`、`DisplayVersion`、`CurrentBuildNumber` 和 `UBR`
- `[Environment]::Is64BitOperatingSystem`

可识别的版本如下：

| Windows 版本 | 常见 EditionID | 配置文件 | 层级（Tier） |
|---|---|---|---|
| 家庭版 / Core / 单语言版 | `Core`、`CoreN`、`CoreSingleLanguage`、`CoreCountrySpecific` | Home | 1 |
| 专业版 | `Professional`、`ProfessionalN` | Pro | 2 |
| 专业工作站版 | `ProfessionalWorkstation` | Pro | 2 |
| 专业教育版 | `ProfessionalEducation` | Pro | 2 |
| 教育版 | `Education`、`EducationN` | Education | 3 |
| 企业版 | `Enterprise`、`EnterpriseN` | Enterprise | 4 |
| 企业版 LTSC | `EnterpriseS`、`EnterpriseSN` | Enterprise | 4 |
| IoT 企业版 | `IoTEnterprise`、`IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`、`ServerDatacenter` 等 | Enterprise | 4（非官方支持） |
| 未知版本 | — | Home（最低配置） | 1 |

`Windows 10` 和 `Windows 11` 通过内部版本号（build，`22000` 及以上为 Windows 11）区分。版本号（`22H2`、`23H2`、`24H2`、`26H2`...）仅作显示用途，不会改变配置文件：起决定作用的是系统版本和系统的实际能力。

### 强制指定配置文件

在测试或受控安装场景中，可以手动请求特定的配置文件：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

强制指定**不会凭空造出系统不具备的能力**：如果将 Windows 家庭版强制指定为 Enterprise，家庭版不支持的模块仍然会被跳过。强制配置文件仅决定会尝试启用哪些可用模块。

此外，请求的配置文件**绝不会超出真实版本的上限**：有效 `Tier` 会被裁剪为检测到的层级，且配置文件会显示为 `Enterprise (forced, limited to Advanced)`。这样即使手动传入参数，每台机器也会阻止运行不属于该版本的配置文件：

| 真实版本 | 可运行的配置文件 | 会被裁剪的配置文件 |
|---|---|---|
| Home | Home（基础） | Pro、Education 和 Enterprise |
| Pro | Home 和 Pro（最高 Advanced） | Education 和 Enterprise |
| Education | Home、Pro 和 Education（最高 Education） | Enterprise |
| Enterprise | 全部（最高 Enterprise） | — |

如需在不做任何更改的情况下进行检查：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

在 Home、Pro 或 Education 机器上，输出将显示 `EnterpriseReport: Not available on this Windows edition`，并在配置文件头部显示被裁剪后的 `Tier`。

---

## 2. 模块矩阵

图例：✅ 已应用或已检查；— 已跳过。

| 模块 | Home | Pro | Education | Enterprise | 作用 |
|---|:---:|:---:|:---:|:---:|---|
| **DNS/Tor 核心** | ✅ | ✅ | ✅ | ✅ | AdGuard Home、Tor SOCKS5、DoH、`.onion` DNSPort、过滤规则、缓存、防泄漏防火墙、故障保护、看门狗、浏览器 DoH 及 `.env` ACL。 |
| **防火墙日志记录** | — | ✅ | ✅ | ✅ | 在域/专用/公用配置文件上启用被拦截数据包的日志记录。 |
| **DNS 客户端日志记录** | — | ✅ | ✅ | ✅ | 启用 `Microsoft-Windows-DNS-Client/Operational` 通道用于诊断。 |
| **审计模式下的 Defender** | — | ✅ | ✅ | ✅ | 以**审计（audit）**模式启用 ASR、网络保护（Network Protection）和受控文件夹访问（Controlled Folder Access），不拦截应用程序。 |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | 检查活动的 `.cip` 策略；不作修改。 |
| **BitLocker** | — | ✅ | ✅ | ✅ | 检查加密状态；不启用 BitLocker 或生成密钥。 |
| **Hyper-V / 沙盒（Sandbox）** | — | ✅ | ✅ | ✅ | 检查这些功能是否可用；不安装它们。 |
| **AppLocker** | — | — | ✅ | ✅ | 检查服务与策略；不拦截应用程序。 |
| **Credential Guard** | — | — | ✅ | ✅ | 检查 VBS/Credential Guard；不修改启动配置。 |
| **Application Guard** | — | — | ✅ | ✅ | 检查该功能是否已安装；不启用它。 |
| **企业版报告** | — | — | — | ✅ | 生成包含所有状态及审计信息的 `edition-hardening.report.json`。 |

### 为什么家庭版不包含专业版模块

这并非人为限制：Windows 家庭版不包含本地组策略编辑器（`gpedit.msc`）、AppLocker、Credential Guard、完整版 BitLocker、Hyper-V 或 Windows 沙盒（Windows Sandbox），也不支持与专业版/企业版相同覆盖范围的 Defender ASR 规则。堡垒核心并不依赖上述任何组件，因此家庭版配合基础配置文件即可完美运行。

### 为什么专业版不包含 AppLocker 或 Credential Guard

Microsoft 将 AppLocker 和 Credential Guard 保留给**教育版和企业版**。专业版确实具备 App Control/WDAC、BitLocker、Hyper-V、沙盒以及审计模式下的 ASR/NP/CFA 规则；因此其配置文件为“Advanced（高级）”，而非“Enterprise（企业）”。

受控文件夹访问（Controlled Folder Access）在家庭版中也存在，但为了不改变家庭版的基础配置，其审计模块仅从专业版及以上版本开始启用。在任何版本上都不会以拦截模式启用该功能。

### 实际应用了哪些更改

- **防火墙日志记录**：修改 `LogBlocked` 和最大日志大小。原始值会保存下来以便执行 `-Undo`。
- **DNS 客户端日志记录**：启用一个事件通道。之前是否处于激活状态会被保存以便执行 `-Undo`。
- **审计模式下的 Defender**：如果 Defender 处于激活状态，则以 `AuditMode` 添加 ASR 规则，以审计模式（`2`）启用网络保护，并以审计模式（`2`）启用受控文件夹访问。**不会**将任何项设为拦截模式。
- **AppLocker、App Control/WDAC、Credential Guard、BitLocker、Hyper-V、沙盒和 Application Guard**：只读检查。仅报告其状态，不做修改。
- **企业版报告**：JSON 文件，包含配置文件、已应用模块、已跳过模块、检测读数和警告信息。

---

## 3. 各版本的差异

### Windows 家庭版 — 基础配置文件（Basic）

- 完整核心：本地 DNS、Tor、DoH、`.onion`、过滤规则、防火墙、故障保护、看门狗、浏览器 DoH 和凭据 ACL。
- 不含 Windows 审计模块。
- 这是家用设备的推荐配置文件：系统变更面更小，同时具备完全相同的 DNS 保障。

### Windows 专业版 — 高级配置文件（Advanced）

- 包含家庭版的全部内容。
- 防火墙和 DNS 客户端日志记录，用于诊断拦截情况。
- 不带拦截的 Defender 审计（ASR/NP/CFA）。
- App Control/WDAC、BitLocker 和 Hyper-V/沙盒检查。

### Windows 教育版 — 教育版配置文件（Education）

- 包含专业版的全部内容。
- AppLocker、Credential Guard 和 Application Guard 检查。
- 适用于已部署应用程序策略的教育机构设备。

### Windows 企业版 — 企业版配置文件（Enterprise）

- 包含教育版的全部内容。
- 汇总的 `edition-hardening.report.json` 报告。
- 显示高级审计及各项能力的状态。
- 不会自动启用 AppLocker/WDAC/Credential Guard：在企业环境中，这类策略必须通过 Intune/GPO 进行部署并事先充分测试。

### 特殊版本

- **专业工作站版（Pro for Workstations）**：就堡垒而言，其能力与专业版相同。
- **专业教育版（Pro Education）**：按专业版处理；不保证具备 AppLocker/Credential Guard。
- **企业版 LTSC / IoT 企业版**：使用 Enterprise 配置文件；部分可选功能（如 Application Guard、Microsoft Store）可能未安装，报告中会将其显示为 `not found`。
- **Windows Server**：会被检测为 Enterprise，但本项目面向桌面版 Windows 10/11 设计，不保证 GoodbyeDPI 及桌面模块可用。

---

## 4. 如何应用与还原

安装程序会自动调用：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

如需预览其将执行的操作而不做任何实际更改：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

如果您更希望仅安装核心组件而不触及原生加固，请使用 `install_fortress.ps1 -SkipEditionHardening`。简易安装程序默认不跳过此步骤：在家庭版上没有额外模块，而在专业版/企业版上会以审计模式应用。

如需还原防火墙、DNS 客户端和 Defender 更改：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

原始状态保存在：

```text
C:\AdGuardHome\edition-hardening.state.json
```

机器可读的报告保存在：

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` 也会自动运行 `-Undo`。如果有任何更改无法还原，它会保留状态文件以便重试并给出警告。

---

## 5. 通过以太网连接时一切都正常工作吗？

**是的。** 堡垒核心在以太网网线连接下的工作方式与在 Wi-Fi 下完全相同。没有任何功能依赖无线网卡：

| 组件 | 对以太网的依赖 |
|---|---|
| AdGuard Home | 监听 `127.0.0.1:53` 和 `::1:53`；不依赖物理接口。 |
| Tor SOCKS5 | 监听 `127.0.0.1:9050`；流量通过当前活动连接发出，无论以太网还是 Wi-Fi。 |
| Tor DNSPort | 监听 `127.0.0.1:5350`；解析 `.onion` 域名，不依赖网络接口。 |
| 防泄漏防火墙 | 拦截出站端口 53/UDP、53/TCP、853/TCP 和 5353/UDP；适用于所有接口。 |
| 故障保护（Failsafe） | 配置所有活动的物理网卡，包含以太网。 |
| 看门狗（Watchdog） | 如果启用了局域网服务，会在本地 IP 同步中包含 `Ethernet`。 |
| GoodbyeDPI | 工作在 WinDivert 层面；不区分以太网和 Wi-Fi。 |
| 浏览器 DoH | 属于浏览器策略；不依赖网络类型。 |

### 安装程序如何配置以太网

1. 使用 `Get-NetAdapter` 枚举状态为 `Up` 的网卡。
2. 排除看起来属于虚拟/Hyper-V 的网卡。
3. 在每个活动的物理网卡上将 IPv4 DNS 设置为 `127.0.0.1`。
4. 清空 DNS 缓存。
5. 故障保护每两分钟检查一次，如果 DHCP 或 VPN 修改了 DNS，会将其重新设回 `127.0.0.1`。

手动检查：

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

如果以太网网卡显示的 DNS 为 `127.0.0.1`，说明 DNS 流量正在通过堡垒处理。

### 需要注意的特殊情况

1. **仅虚拟网卡处于活动状态**（Hyper-V、VPN、Docker、WSL）：安装程序会排除虚拟网卡。如果没有状态为 `Up` 的物理网卡，则不会自动配置 DNS。请插上网线或手动配置 DNS。
2. **带有强制门户（Captive Portal）或 802.1X 认证的以太网**：在您完成认证前，DNS 可能已被设置为 `127.0.0.1`。如果认证门户页面无法加载，请先断开并重新连接；随后故障保护会恢复配置。您也可以运行 `COMPROBAR.cmd` 查看当前状态。
3. **IPv6**：安装程序配置的是 IPv4 DNS（`127.0.0.1`）。AdGuard 同时监听在 `::1`，但 Windows 不会自动将 `::1` 作为 IPv6 DNS 接收。在**纯 IPv6** 网络中，您必须手动添加：
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   在常规双栈网络中，IPv4 可正常工作，且防火墙规则会拦截直连的 IPv6 DNS 请求，因此不会发生泄漏。
4. **路由器自行下发 DNS**：安装程序只修改**本台电脑**的 DNS，不会修改路由器的 DNS。局域网内的其他设备仍将继续使用路由器的 DNS。若要保护整个局域网，需要让路由器指向 AdGuard Home；这超出了本仓库的范围。
5. **同时使用多张网卡**（以太网 + Wi-Fi）：所有活动的物理网卡都会配置该 DNS。两者不会冲突：它们都指向同一个本地 AdGuard 实例。
6. **第三方 VPN**：故障保护作用于物理网卡；VPN 的虚拟网卡会被排除在外。如果 VPN 修改了物理网卡的 DNS 并且此时 AdGuard 有响应，由于防泄漏规则拦截外部 DNS，故障保护会将其改回 `127.0.0.1`。如果您希望 VPN 也使用 AdGuard，请同时将 VPN 的 DNS 设置为 `127.0.0.1`。

---

## 6. 常见问题

**家庭版会损失隐私功能吗？** 不会。它缺少的是家庭版自身不具备的 Windows 原生安全加固模块（AppLocker、Credential Guard、BitLocker、Hyper-V 等），但保留了完整的 DNS/Tor/防火墙/故障保护/看门狗核心。

**企业版对堡垒来说更安全吗？** 它增加了审计能力和可见性，但不会提高 DNS 匿名性。匿名性取决于 Tor 和 AdGuard 的配置，而这在所有版本上都是完全相同的。

**企业版上会自动启用 AppLocker 吗？** 不会自动启用，仅检查其状态。在没有经过测试的策略情况下启用 AppLocker 可能会导致程序无法打开。

**我可以同时使用以太网和 Wi-Fi 吗？** 可以。两个活动的物理网卡都会指向 `127.0.0.1`；本地 DNS 流量始终会到达 AdGuard。

**切换网络时看门狗会修改 `bind_hosts` 中的 IP 吗？** 仅当您在 `AdGuardHome.yaml` 的 `bind_hosts` 中手动添加了局域网 IP 时才会修改。默认情况下模板仅监听回环地址，不需要进行 IP 同步。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
