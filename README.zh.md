# 🛡️ AdGuard Home + Tor DNS 隐私堡垒

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **当前版本：2.2.3** — 原生 **Snort 2.9.x Win64 IDS** 被动集成（`setup-snort.ps1`、通过 Tor 路由的 DPAPI `ntfy` 告警、`watchdog.ps1` 监控、`COMPROBAR_SNORT.cmd` 以及 `revert_snort.ps1`），基于 `2.2.2` 和[路线图 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.zh.md)构建。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **面向 Windows 11 / 10 的最高隐私架构与反审查规避方案：**  
> 一个经过极限加固的本地 **AdGuard Home** DNS 服务器，全程通过 **Tor SOCKS5** 隧道传输，并配备 **GoodbyeDPI** 流量规避、**实时 AI 哨兵**、**诱饵流量生成器**以及**自愈看门狗**。

> [!TIP]
> 🔰 **之前从未使用过 GitHub 或 PowerShell？**
>
> 请跟随**[新手简易安装指南](docs/INSTALACION-FACIL.zh.md)**操作。
> 指南会逐步说明需要下载什么、解压到哪里以及每一步点击哪个按钮；最后您只需双击 `INSTALAR.cmd` 即可。无需任何编程知识。

---

## 🏛️ 架构图

> 📖 *如需了解详细的威胁模型与正式安全设计，请参阅 [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.zh.md) 和[官方 Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.zh)。*

```mermaid
flowchart TD
    subgraph Host ["💻 本地主机 (Windows 11)"]
        Browser["🌐 浏览器 (Brave / Chrome / Firefox)"]
        Decoy["🎲 诱饵 DNS 噪声 (decoy_dns.js)"]
        Apps["📦 系统应用程序"]
        
        Browser -->|DNS request UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Decoy Traffic Jitter| AGH
        Apps -->|DNS request UDP 0ms| AGH

        subgraph LocalDefense ["🧠 本地防御模块"]
            Centinela["🤖 AI 哨兵 (ai_dns_guard.js)<br/>• DGA 熵值分析<br/>• C2 信标检测"]
            Watchdog["🐕 自愈看门狗 (watchdog.ps1)<br/>• 服务监控<br/>• 53 端口仲裁"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• 被动局域网 &amp; 泄漏检测<br/>• 限频 ntfy/Tor 告警"]
            Cache["⚡ 内存乐观缓存 (32MB / 100k+ 域名)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitors and Repairs| AGH
        Watchdog -.->|Monitors and Repairs| TorProxy
        Watchdog -.->|Monitors and Repairs| GDPI
        Watchdog -.->|Monitors and Repairs| Snort
    end

    subgraph EvasionLayer ["🛡️ 抗检测层 (GoodbyeDPI)"]
        GDPI["⚡ WinDivert 驱动<br/>• TCP 分片<br/>• 伪造 Host 头<br/>• SNI 混淆"]
    end

    subgraph AnonymityLayer ["🧅 匿名层 (Tor)"]
        DoHBridge["🔌 DoH/Tor 桥接器 (127.0.0.1:5336)"]
        TorProxy["🧅 Tor 服务 (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Tor DNS 解析器 (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 外部网络 (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 主解析器 + Cloudflare 备用（经由 Tor）<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare 备用)<br/>• EDNS0 填充 + DNSSEC 验证"]
        OnionNet["🧅 Tor 网络 (.onion 隐藏服务)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion queries| OnionDNS
    TorProxy -->|Encrypted 3-Hop Tunnel| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ 主要特性

| 模块 | 功能与优势 |
| :--- | :--- |
| **🧅 全程 Tor SOCKS5 隧道** | AdGuard Home 从不直接连接互联网：它使用 Tor 的 DNSPort `127.0.0.1:5350`（推荐）或本地桥接器 `127.0.0.1:5336` 作为上游。您的 ISP 既看不到查询的域名，也看不到解析器。 |
| **📈 实时分析器** | `fortress-analyzer.ps1` 每分钟检查一次服务、UDP/TCP DNS、Tor、网络适配器、防泄漏规则、CPU/内存/磁盘以及直连泄漏。它会自动修复服务、DNS、防火墙和上游；连续失败两次后会重启 AdGuard。状态保存在 `data/analyzer-state.json`，事件记录在 `data/analyzer-events.jsonl`。 |
| **🌍 经由 Tor 的 Quad9 + Cloudflare DoH** | 桥接器优先使用 Quad9（`9.9.9.9`/`149.112.112.112`），并以 Cloudflare（`1.1.1.1`/`1.0.0.1`）作为备用，执行 TLS 验证、添加 RFC 8467 EDNS0 填充并转发 DO 位（支持配置 `DOH_UPSTREAMS`）。 |
| **⚡ 高速乐观缓存** | 32 MB 内存可容纳超过 100,000 个域名。常用域名可获得 0 ms 即时响应，并在后台静默刷新，不会造成任何用户感知延迟。 |
| **🛡️ DPI 规避（GoodbyeDPI）** | 通过内核级 TCP 数据包分片和 SNI 混淆绕过政府防火墙、ISP 深度包检测与网络审查。 |
| **🛠️ 原生 Windows 11 53 端口修复** | 内置仲裁脚本，可彻底解除 `SharedAccess` 服务（ICS / Hyper-V Default Switch）对 `0.0.0.0:53 UDP` 的抢占。 |
| **🤖 实时 AI 哨兵** | 基于 Node.js 的脚本，实时分析查询日志，计算香农熵（检测 DGA 恶意软件）并监控周期性 C2 信标。 |
| **🎲 诱饵流量生成器** | 向中立及学术站点注入带随机抖动的统计噪声查询，从而扰乱并破坏浏览习惯画像分析。 |
| **🐕 自愈看门狗** | 后台监控服务，持续监视 Tor、AdGuard Home 和 GoodbyeDPI 的运行状态，在发生故障时自动重启恢复。 |
| **🌱 自建递归解析器（Unbound）** | `privacy` 配置文件：从根服务器直接递归解析并在本地执行 DNSSEC 验证，既不委托给 Quad9 也不委托给 Cloudflare，任何第三方都无法窥见查询模式。 |
| **🔐 防篡改保护层** | 只读 ACL、服务自动恢复、每 5 分钟运行的看门狗、每 10 分钟运行的守护任务以及脚本 SHA256 清单校验。 |
| **🕵️ 浏览器隐私加固** | 为 Firefox 提供统一指纹（UTC 时区、en-US 语言环境）与隔离 Cookie；在 Chrome/Edge 中禁用第三方 Cookie 与直连 WebRTC。 |
| **🔗 本地协议加固** | 禁用 LLMNR、NetBIOS over TCP/IP、WPAD 和 SMBv1（服务端与客户端），封堵局域网名称投毒与 NTLM 中继攻击面。支持通过 `-Undo` 还原。 |
| **🪟 Windows 版本适配配置** | 自动检测 Home、Pro、Education 或 Enterprise 版本，并仅应用当前版本支持的加固项，同时不破坏 DNS/Tor 核心功能。 |
| **🔎 Snort 2.9.x Win64 IDS（可选）** | 通过 Npcap 在 `C:\Snort` 执行被动局域网检测，与 WinDivert 共存（`scripts/setup-snort.ps1`），内置 27 条本地规则（`config/local.rules`）、经由 Tor 路由的 DPAPI `ntfy` 告警（`scripts/snort-notify.ps1`）、一键校验脚本（`COMPROBAR_SNORT.cmd`）与回滚脚本（`revert_snort.ps1`）。 |

---

## 🪟 Windows 版本与以太网兼容性

安装程序会检测系统的真实 Windows 版本并自适应应用加固策略：

| 版本 | 配置文件 | 在核心之上新增的内容 |
|---|---|---|
| **Home** | 基础版 | 仅包含 DNS/Tor/防火墙/故障保护/看门狗核心组件。 |
| **Pro** | 高级版 | 防火墙日志、DNS 客户端日志、Defender 审计（ASR/NP/CFA）、App Control、BitLocker 以及只读 Hyper-V/Sandbox 状态报告。 |
| **Education** | 教育版 | 包含 Pro 的全部内容，外加 AppLocker、Credential Guard 和 Application Guard（只读）。 |
| **Enterprise** | 企业版 | 包含 Education 的全部内容，外加汇总报告 `edition-hardening.report.json`。 |

真实版本约束规则：Home 系统无法运行 Pro、Education 或 Enterprise 模块，Pro 系统也无法运行 Education/Enterprise 模块，即使手动强制指定 `-Edition` 也不例外（配置文件会自动裁剪并显示警告）。

**是否支持以太网和 Wi-Fi？** 支持。安装程序和故障保护脚本会在每一个拥有 IP 地址的非回环适配器（包括 Wi-Fi、虚拟网卡和已断开连接的适配器）上设置 IPv4 `127.0.0.1`。当 IPv6 协议栈启用时，还会同步应用 IPv6 `::1`；如果本机已通过策略禁用 IPv6（`DisabledComponents=255`），则没有需要配置的 IPv6 地址，也不会通过该协议发生泄漏。防火墙按端口（而非按网卡接口）进行阻断，AdGuard/Tor 监听在回环地址上。请注意排查特殊场景，例如强制接管 DNS 的 VPN、纯 IPv6 网络或强制门户认证（Captive Portal）。完整兼容矩阵、验证命令及上述特殊场景的处理方式请见 **[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.zh.md)**，IPv4/IPv6 DNS 变更说明见 **[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.zh.md)**。

---

## 🚀 快速部署（一键安装）

> 🔰 **首次使用？** 请参阅**[简易安装指南](docs/INSTALACION-FACIL.zh.md)**。
> 下载仓库 ZIP 压缩包，解压到 `C:\fortaleza`，然后双击 `INSTALAR.cmd`。该指南还分步介绍了如何安装 AdGuard Home、Tor 和 GoodbyeDPI。

### 简易安装（Windows，无需控制台）

1. 通过 **Code → Download ZIP** 下载本仓库，并解压到 `C:\fortaleza`。
2. 安装 AdGuard Home 并完成初始向导（创建您的用户名和密码）。
3. 将 Tor 解压到 `C:\Tor`，并（可选）将 GoodbyeDPI 解压到 `C:\GoodbyeDPI`。
4. 双击 `INSTALAR.cmd` 并按照提示操作。

如需随时检查运行状态，请双击 `COMPROBAR.cmd`。
如需撤销所有更改，请双击 `DESINSTALAR.cmd`。

### 先决条件
1. **Windows 11 或 10（64 位）**，配备 PowerShell 5.1 或 PowerShell 7+。
2. 已安装或解压至 `C:\AdGuardHome` 的 [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases)。
3. 已作为系统服务安装的 [Tor Expert Bundle](https://www.torproject.org/download/tor/)（`tor.exe --service install`）。
4. 已作为系统服务安装的 [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI)（`service_install_russia_blacklist.cmd` 或类似脚本）。
5. [Node.js](https://nodejs.org/)（可选，但建议安装，用于运行 AI 哨兵和诱饵流量生成器）。

### 自动化安装

> **在全新机器上**，请使用 `INSTALAR.cmd`（或参阅简易指南）：该高级安装脚本假设 AdGuard Home 已经通过初始向导创建了管理员账户，不会自行生成密码哈希。

以**管理员身份**打开 PowerShell 控制台并运行：

```powershell
# Clone or download the repository
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Run the automated installer
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

安装程序将执行以下操作：
* 消除 Windows 11 上的 53 端口抢占问题。
* 将 AdGuard Home 专门绑定到 `127.0.0.1:53`（若启用了 IPv6，则同时绑定 `::1:53`）。
* 若先前不存在配置文件，则复制加固后的配置模板 `AdGuardHome.template.yaml`。
* 将所有具有 IP 地址的非回环网卡指向 `127.0.0.1`；仅在启用 IPv6 协议栈时添加 `::1`。
* 检测 Windows Home/Pro/Education/Enterprise 版本，并应用对应版本允许的加固项。
* 应用所选 DNS 配置文件（`-Profile tor|speed|censorship|privacy`）；`tor` 会注册 DoH/Tor 桥接器，`privacy` 会部署递归 Unbound。
* 规范化浏览器指纹并隔离 Cookie（`harden-browser-privacy.ps1`）。
* 禁用 LLMNR、NetBIOS over TCP/IP、WPAD 和 SMBv1（`harden-network-protocols.ps1`）。
* 加固脚本、服务与计划任务以防篡改（`protect-fortress.ps1`）。
* 注册每 5 分钟重复执行一次的 Watchdog、每分钟运行一次的分析器以及每 10 分钟运行一次的守护任务。
* 运行 28 项完整验证套件（并可通过 `-IncludeSnort` 或 `scripts\setup-snort.ps1` 可选集成 Snort IDS）。

自建递归配置文件（可选，推荐用于追求极致隐私的场景）：

```powershell
# The official Unbound ZIP is downloaded separately and its SHA256 is verified
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Back to the DoH-over-Tor profile (local bridge 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

安装程序同样支持 `-Profile tor|speed|privacy|censorship` 参数；如果您选择了 `privacy` 但尚未部署 Unbound，它会发出警告并回退使用 `tor`。

---

## 🧪 验证与诊断

如需随时验证堡垒是否处于 100% 正常防护状态：

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

预期输出：
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Advanced
   Edition hardening: 7 module(s), 0 warning(s)

[1] Port 53 UDP bound exclusively to AdGuard Home... OK
[2] Tor SOCKS5 tunnel listening and anonymous exit (127.0.0.1:9050)... OK
[3] Tor native DNS port listening (UDP 127.0.0.1:5350)... OK
[4] Local DNS resolution on 127.0.0.1:53 (github.com)... (159ms) OK
[5] Native Tor .onion domain resolution (Virtual IP 10.x.x.x)... OK
[6] Active blocking of telemetry and risky domains (NXDOMAIN)... OK
[7] GoodbyeDPI service (Anti-DPI / WinDivert)... OK
[8] AI Sentinel for DGA/C2 detection (ai_dns_guard.js)... OK
[9] Anti-fingerprinting decoy traffic generator (decoy_dns.js)... OK
[10] Neutralization of port 53 hijacking (SharedAccess/ICS)... OK
[11] Restricted config\.env permissions (no Users/AppContainer)... OK
[12] Active DoT 853 and mDNS 5353 anti-leak rules... OK
[13] Recent watchdog heartbeat (< 120 s)... OK
[14] Failsafe scheduled task registered... OK
[15] Browser DoH disabled by policy (Chrome/Edge)... OK
[16] AdGuardHome binary integrity (registered hash)... OK
[17] Real Windows DNS points to the fortress over IPv4 (IPv6 ::1 if enabled)... OK
[18] Active DNS profile (DoH/Tor bridge or Unbound)... OK
[19] Watchdog with repeat and anti-tampering guard registered... OK
[20] Protected directory and services with automatic recovery... OK
[21] Script integrity and sensitive ports closed to the outside... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 disabled (local network)... OK
[23] Secure upstream DNS and AdGuard with no direct DNS connections... OK
[24] Privacy profile without third-party resolver in the path... OK
[25] Opt-in external alerts (ntfy/Telegram) without query data... OK
[26] Tor direct exit or obfs4/snowflake bridges... OK
[27] Verified upstream rotation with zero drift... OK
[28] v2.2 hardening (authenticated ControlPort, DoQ 853/UDP, DoH IPs)... OK

==========================================================
   ✅ ALL TESTS PASSED (28/28): FORTRESS 100% ACTIVE
==========================================================
```

如需一键验证 **Snort IDS**：请双击 `COMPROBAR_SNORT.cmd`（或运行 `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`）。

如需不依赖内部检查的独立验证，证明不存在 DNS 泄漏、虚假拦截或陈旧缓存假象——包括针对 `8.8.8.8`/`853` 的反向测试、DNSSEC 破坏测试（`dnssec-failed.org`）、实时 Tor 出口验证、`alert.ids` 数据包增长验证以及 SHA-256 校验——请参阅 [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.zh.md)。

---

## 📈 实时分析器

安装程序会注册 `AdGuardHome_Fortress_Analyzer`，每分钟执行一个检查周期。分析器会检查 `AdGuardHome`、`tor` 和 `GoodbyeDPI` 服务、UDP 和 TCP 上的真实 DNS 解析、DNSPort 5350、（仅当 YAML 使用时）5336 桥接器、网络适配器、防泄漏规则、心跳、CPU、内存和磁盘。若发现异常，它会自动启动服务、重新应用 `127.0.0.1`、重新启用防火墙规则；如果配置的桥接器无响应而 5350 正常，则将上游切换至 `127.0.0.1:5350`。连续两次 DNS 失败后，会在冷却间隔内重启 AdGuard。

```powershell
# A manual pass (the scheduled task already does it every minute)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# State, events and log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

告警信息会记录到 `data/analyzer-events.jsonl` 和 `analyzer.log`；您也可以按需（opt-in）启用通过 `ntfy` 或 Telegram 发送的外部告警。详细机制与限制请参阅 [docs/ANALYZER.en.md](docs/ANALYZER.zh.md)。

## 🔎 2.2.3 版本新特性 — 原生 Snort 2.9.x Win64 IDS

- **自动化部署（`scripts/setup-snort.ps1`、`config/snort.conf.template`、`config/local.rules`）**：通过 **Npcap**（`LoopbackSupport=1`、`checksum_mode: none`）在物理局域网适配器上以被动模式配置 Snort 2.9.x Win64，在不触碰 `53` 端口的前提下与 `WinDivert`（GoodbyeDPI）完美共存。
- **27 条本地规则（`SID 1000001`–`1000081`）**：检测受监控域名、局域网 ICMP ping、Nmap 扫描（SYN/FIN/XMAS/NULL/Payload）、SSH（`:22`）与 RDP（`:3389`）连接尝试、绕过 AdGuard/Tor 的 DNS/DoT 泄漏、mDNS/LLMNR/NBT-NS 发现流量以及 WPAD 攻击。
- **持久化服务、DPAPI/Tor 推送与日志轮转（`scripts/watchdog.ps1`、`scripts/snort-notify.ps1`、`scripts/snort-logrotate.ps1`）**：基于 NSSM 的 `SnortIDS` 服务、Watchdog 自动自愈、`alert.ids` 日志轮转，以及经由 Tor SOCKS5（`127.0.0.1:9050`）路由、使用 DPAPI 加密且带限频和内网 IP 脱敏的 `ntfy` 告警。
- **一键检查与干净回滚**：提供 `COMPROBAR_SNORT.cmd`（`verify_snort.ps1`）和 `revert_snort.ps1`。完整技术指南见 [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.zh.md)。

```powershell
# Preview or install Snort IDS integrated with The Fortress (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Verify Snort + The Fortress or cleanly remove only Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ 2.2.0 版本新特性 — 加密加固与供应链安全

- **无指纹 DoH 桥接器 + EDNS0 填充（`scripts/doh-tor-bridge.js`）**：移除静态 `User-Agent` 请求头，将 DNS 数据包填充至 128 字节块（RFC 8467），并每 10 分钟轮换一次 SOCKS5 `IsolateSOCKSAuth` 凭据。
- **经认证的 Tor `ControlPort 9051`（`CookieAuthentication 1`）**：防止非特权本地进程访问 Tor 控制端口，而 `watchdog.ps1` 和 `tor-bridges.ps1` 会自动通过 cookie/密码完成认证。
- **DoQ（`853/UDP`）与公共 DoH IP（`443`）防绕过阻断**：通过 Windows 防火墙和 `nftables` 强制执行（并在紧急回退期间由 `failsafe-dns.ps1` 干净地切换开关）。
- **`.env` 机密信息的 DPAPI 加密（`scripts/protect-env-secrets.ps1`）** 以及经由 Tor 隧道传输的 Gemini AI 查询（`AI_USE_TOR=1`，故障安全关闭）。
- **Authenticode 二进制校验 + 加固 CI/发布流程**：在 SHA-256 清单中加入二进制签名检查、不可变 SHA 固定的 GitHub Actions、**CodeQL** JS 扫描以及 **SLSA Provenance** 发布证明。

```powershell
# Inspect status or encrypt config\.env secrets with Windows DPAPI (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ 2.1.0 版本新特性 — 网络与 Tor 加固

- **辅助 Tor 网桥（`scripts/tor-bridges.ps1`）**：通过 `ControlPort 9051`（使用 `-EnsureControl` 进行幂等迁移）或持续的出口连接失败来检测 Tor 封锁，并在通过 `tor.exe --verify-config` 验证及保存 `.bak-bridges-*` 备份后应用 `snowflake` 或 `obfs4` 网桥。支持通过 `-Undo` 还原。
- **已验证的上游轮换（`scripts/rotate-upstream.ps1`）**：在切换前先探测 `127.0.0.1:5336`、`127.0.0.1:5350` 和 `127.0.0.1:5335` 的解析与 DNSSEC（`AD` 位）可用性；需在 `config/.env` 中启用 `UPSTREAM_ROTATION=1`（每日 04:00 运行任务 `AdGuardHome_Fortress_UpstreamRotate`），校验 YAML 不变量与 `--check-config`，并在切换后 53 端口检查失败时自动回滚。
- **可选外部告警（`scripts/fortress-alerts.ps1`）**：当流水线中断或故障保护进入紧急模式时，通过 `ntfy`（`https://` 或 `http://127.0.0.1`/`localhost`）或 Telegram（TLS 1.2+）发送通知。仅发送主机、级别、代码、固定消息和 UTC 时间戳（绝不包含域名或查询内容），并受 `ALERT_MIN_INTERVAL` 限频控制。
- **基于 `nftables` 的 Linux 防泄漏规则（`scripts/linux/nftables-fortress.sh`）**：使用 Tor 的数字 UID（`--tor-uid N`）建立隔离的 `inet fortress` 表，支持 `--dry-run`、`--check`（`nft --check -f`）、`--apply`、`--remove` 和 `--status`。

新增至 `config/.env` 的可选（opt-in）配置键（由安装程序自动迁移且不覆盖现有值）：`UPSTREAM_ROTATION`、`UPSTREAM_CANDIDATES`、`ALERTS_ENABLED`、`NTFY_URL`、`NTFY_TOKEN`、`TELEGRAM_BOT_TOKEN`、`TELEGRAM_CHAT_ID` 和 `ALERT_MIN_INTERVAL`。

```powershell
# Tor bridges check and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Upstream rotation verification / dry-run (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Opt-in external alerts status
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ 已知风险与运行限制

在生产环境或日常游戏主机上部署堡垒前，请了解以下技术细节：

1. **GoodbyeDPI / WinDivert 对反作弊系统与 EDR 的影响**：
   - GoodbyeDPI 使用内核级数据包过滤驱动 [WinDivert](https://reqrypt.org/windivert.html)。
   - 部分现代游戏反作弊系统（例如 *Vanguard*、*Easy Anti-Cheat*、*BattlEye*）或企业级 EDR 解决方案可能会将 WinDivert 数据包的存在或注入识别为异常活动或 Hook 冲突。如遇兼容性问题，您可以暂停或卸载 GoodbyeDPI 服务，这不会影响经由 Tor 的本地 DNS 解析。
2. **Tor 首次 DNS 解析延迟**：
   - 经由 Tor 网络三跳节点的 DNS 查询在首次请求（缓存未命中）时，典型延迟为 **200 ms 至 800 ms**。
   - 不过得益于**乐观内存缓存**（32 MB / 100,000+ 条记录），后续对常用域名的查询将在 **0 ms** 内即时返回，并在后台静默刷新，不会影响浏览体验。
3. **高风险顶级域名（`.zip`、`.mov` 等）的预防性拦截**：
   - 默认配置会拦截常用于钓鱼活动及文件扩展名伪装的顶级域名（`.zip`、`.mov`、`.country`、`.kim`、`.gdn`、`.stream` 等）。如果您需要访问使用此类顶级域名的合法企业网站，可以在 AdGuard Home 网页管理面板的 `Filters -> Custom rules` 中添加例外规则（例如 `@@||example.zip^`）。
4. **高校/企业网络、强制门户认证（Captive Portal）与 VPN**：
   - 在校园网或企业网络中，当分流 VPN（Split-DNS VPN）或 VPN Kill-Switch 与 WFP 规则及 `failsafe-dns.ps1` / `fortress-analyzer.ps1` 发生冲突时，故障保护会检测到 TCP `127.0.0.1:53` 存活并持续阻断出站 `53` 端口。完整诊断、共存模式以及干净的临时暂停流程请参阅 [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.zh.md)。

---

## 📁 仓库结构

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Hardened AdGuard Home master configuration
│   ├── torrc.template                # Hardened Tor service configuration
│   ├── unbound.conf.template         # Recursive resolver: loopback only + DNSSEC
│   ├── snort.conf.template           # Passive Snort 2.9.x Win64 template (checksum_mode: none)
│   ├── local.rules                   # 27 local IDS rules (Nmap, SSH, RDP, DNS leaks, WPAD, mDNS)
│   └── .env.example                 # Environment variables and sample credentials
├── scripts/
│   ├── install_fortress.ps1         # Automated installer for Windows 11/10
│   ├── test_fortress.ps1            # Health and diagnostic verification suite
│   ├── watchdog.ps1                 # Supervision and self-recovery watchdog (includes SnortIDS)
│   ├── setup-snort.ps1              # Passive Snort 2.9.x Win64 + Npcap + NSSM integration
│   ├── snort-notify.ps1             # DPAPI-encrypted ntfy push watcher via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotation and archiving for C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Real-time analyzer, state and repairs
│   ├── windows-edition.ps1          # Home/Pro/Education/Enterprise detection
│   ├── apply-edition-hardening.ps1  # Reversible hardening per edition
│   ├── ai_dns_guard.js              # AI sentinel for threat and DGA detection
│   ├── decoy_dns.js                 # Decoy traffic generator and obfuscation
│   ├── setup-unbound.ps1            # Installs the recursive resolver (verified hash)
│   ├── apply-dns-profile.ps1        # tor / speed / censorship / privacy profiles
│   ├── rotate-upstream.ps1          # Verified upstream rotation with DNSSEC and rollback
│   ├── tor-bridges.ps1              # obfs4/snowflake bridges with --verify-config and ControlPort
│   ├── fortress-alerts.ps1          # Opt-in external alerts via ntfy/Telegram (no query data)
│   ├── doh-tor-bridge.js            # DNS-over-HTTPS bridge over SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, services, watchdog, firewall, integrity
│   ├── watchdog-guard.ps1           # Revives the watchdog and repairs rules/services
│   ├── integrity-check.ps1          # SHA256 manifest and restoration
│   ├── harden-browser-privacy.ps1   # Uniform fingerprint and isolated cookies
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 disabled
│   └── linux/nftables-fortress.sh   # Linux nftables anti-leak rules (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Silent background launcher for the Watchdog
│   ├── start_ai_guard.vbs           # Silent launcher for the AI Sentinel
│   └── start_decoy.vbs              # Silent launcher for the Decoy Traffic
├── docs/
│   ├── ARCHITECTURE.md              # Technical documentation and threat model
│   ├── EDICIONES-WINDOWS.md         # Per-edition matrix and Ethernet behaviour
│   └── WINDOWS_PORT_53_FIX.md       # In-depth explanation of the SharedAccess fix
├── tools/                           # Utility scripts for migration and advanced hardening
│   ├── build_master_fortress.js     # Unified configuration builder
│   ├── apply_full_frontier_hardening.js # Local TLS optimizer and amnesic logs
│   ├── apply_maximum_hardening.js   # Bogus NXDOMAIN and TTL protection injector
│   ├── apply_server_security_privacy.js # Private network restrictions and rate limiting
│   └── update_adguard_settings.js   # Selective updater for rules and bootstraps
├── COMPROBAR_SNORT.cmd              # One-click check for Snort IDS + The Fortress
├── verify_snort.ps1                 # Comprehensive Snort IDS verification suite
├── revert_snort.ps1                 # Clean Snort rollback without touching AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Complete technical guide for Snort 2.9.x on Windows 11
├── CHANGELOG.md                     # Detailed log of versions and fixes
├── CONTRIBUTING.md                  # Contribution guide and coding standards
├── SECURITY.md                      # Security policy and vulnerability reporting
├── .gitignore                       # Strict protection of credentials, logs and keys
├── LICENSE                          # MIT License
└── package.json                     # Project metadata
```

---

## 📚 官方 Wiki 与完整文档

所有详尽的技术文档均已收录在**[官方 GitHub Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)** 中：

* 📖 **[堡垒总手册（wiki-adguard）](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard.zh)**：设计理念、威胁模型、架构图与完整配置说明。
* 🏛️ **[架构与数据流](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.zh)**：时序图、乐观内存缓存与数据包生命周期。
* 🔒 **[DNSSEC 密码学与 Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica.zh)**：信任链（KSK/ZSK/RRSIG）与消除 ISP 劫持。
* 🛠️ **[Windows 11 53 端口终极修复](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11.zh)**：`ipnathlp.dll` 逆向分析、`IcsDnsEnabled` 的使用及套接字仲裁。
* 🤖 **[AI 哨兵与诱饵流量](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo.zh)**：面向 DGA 的香农熵算法、C2 信标检测与随机抖动（20-55 秒）。
* 🎯 **[拦截列表与威胁情报源](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia.zh)**：启用列表目录、高级语法与动态情报源（URLhaus/ThreatFox）。
* 🌐 **[浏览器与系统加固](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas.zh)**：Encrypted Client Hello（ECH）、在 Windows 上禁用 LLMNR、NetBIOS 与 WPAD。
* 🔎 **[Windows 11 原生 Snort 2.9.x IDS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11.zh)**：Npcap/WinDivert 被动集成、27 条本地规则、经由 Tor 发送 `ntfy` 告警与回滚方法。
* 📡 **[路由器与移动设备集成](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles.zh)**：全屋局域网防护（智能电视、手机、游戏主机）及移动 VPN（WireGuard/Tailscale）。
* ⚡ **[基准测试与性能测试](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento.zh)**：乐观缓存实现的 0 ms 延迟、内存占用（< 180 MB）与测试脚本。
* 🚨 **[运维手册与灾难恢复](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery.zh)**：维护流程、Tor 节点轮换与应急处置预案。
* 🏫 **[高校网络、VPN 与断网故障排查](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red.zh)**：校园 Wi-Fi（*eduroam*）、强制门户认证、VPN 与 DNS 冲突及各类断网场景深度排查。
* 🔍 **[零信任验证（证明一切有效）](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias.zh)**：8 项独立反向及破坏性测试，实证数据包级强制执行效果。

---

## 💚 支持项目（Revolut）

本项目基于 MIT 许可证开源，并将永久保持开源。如果您觉得它对您有所帮助，可以直接向我的 Revolut 账户捐助，中间没有任何商店、授权或订单环节：

**https://revolut.me/jpscalero**

GitHub 的 **Sponsor** 按钮使用的是 [`.github/FUNDING.yml`](.github/FUNDING.yml) 中声明的链接。本项目没有自建支付网关、购物车或客户数据收集：捐助完全在 Revolut 上完成，本仓库不会收取任何额外信息。

## 🧭 官方渠道（均托管于 GitHub）

| 内容 | 地址 |
|---|---|
| 代码与文档 | 本仓库及 [`docs/`](docs/) |
| 下载 | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| 社区支持 | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| 捐助 | [Revolut](https://revolut.me/jpscalero) |

本项目没有外部独立网站：项目主页、技术文档与更新动态均位于本 README、`docs/` 目录以及 GitHub Releases 中。

## 👤 作者
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 许可证与政策
* **许可证**：MIT License。详情请见 [LICENSE](LICENSE) 文件。
* **更新日志**：请见 [CHANGELOG.md](CHANGELOG.zh.md)。
* **安全与漏洞报告**：请见 [SECURITY.en.md](SECURITY.zh.md)。
* **贡献指南**：请见 [CONTRIBUTING.en.md](CONTRIBUTING.zh.md)。

---

## 🧭 项目状态与阶段

| 阶段 | 内容 | 状态 |
|---|---|---|
| 1. 工程化规范 | 真实 CI（PowerShell、Node、配置、密钥、文档）、Issue 与 PR 模板、`NOTICE`、`docs/LIMITS.md` | ✅ |
| 2. 生产级修复 | 网络故障保护、`config/.env` ACL、带 SHA256 校验的便携版 Node、`.cmd`/`.vbs` 启动器以及无死循环看门狗 | ✅ |
| 3. 隐私与加固 | `AI_MODE`、Tor 链路隔离、853/mDNS 防火墙、浏览器 DoH 管控、27 项测试套件 | ✅ |
| 4. 运维能力 | 带回滚的卸载程序、无网络测试、安装器 `-DryRun` 模式、Docker/Linux 配置 + `nftables` | ✅ |
| 5. 独立性与防篡改 | 递归 Unbound、DNS 配置文件、已验证轮换、Tor 网桥、可选告警、防篡改层与 SHA256 完整性校验 | ✅ |

## 🔒 哨兵隐私：AI_MODE

哨兵需要查看域名以检测 DGA 和信标通信，但这与隐私承诺之间存在权衡。`AI_MODE` 明确界定了这一取舍：

| 模式 | 离开本机的数据 | 检测能力 | 推荐用途 |
|---|---|---|---|
| `off` | 无任何数据 | 本地启发式规则 | 极致隐私 |
| `local` | 无任何数据（模型运行于 `127.0.0.1:11434`） | 本地模型 | GPU/内存充足时 |
| `aggregate` *(默认)* | 加盐哈希 + 熵值、长度与顶级域名 | 中等 | 日常使用 |
| `full` | 向 Gemini 发送完整域名 | 高 | 调试排查 |

## 🧪 验证

```powershell
# Full suite (requires administrator)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Sentinel unit tests (no network, no admin, no credentials)
node --test tests/

# Configuration invariants (YAML + privacy guarantees)
python tools/validate_fortress_config.py
```

> **2026-11-28 验证记录：** 已修复看门狗心跳/ACL、清单访问、待处理的 NetBIOS 检查项以及 DNS 测试健壮性。最终结果：**23/23**。完整报告、根因分析与 DNS 限制请见 [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.zh.md)。
>
> 在当前防泄漏规则下，自动（DHCP）DNS 无法解析；正常功能状态为 `127.0.0.1`，且故障保护会将其维持在该地址。在未重新审视威胁模型之前，请勿禁用故障保护或开放 53 端口。

## 🆘 出现故障时

1. **更改后无法上网**：`powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **完全无法解析域名**：查看 `failsafe.log`；紧急模式会恢复公共 DNS。
3. **完全回滚所有更改**：`scripts\uninstall_fortress.ps1`（除非指定 `-RemoveData`，否则保留数据）。
4. 完整故障排查指南见 [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.zh.md)。

## 📚 文档

| 文档 | 内容 |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.zh.md) | 面向新手的从零开始安装指南 |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.zh.md) | Home/Pro/Education/Enterprise 各版本、模块与以太网行为 |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.zh.md) | 系统设计与数据流 |
| [docs/LIMITS.en.md](docs/LIMITS.zh.md) | 堡垒不提供保护的边界说明 |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.zh.md) | 威胁模型 |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.zh.md) | 典型故障与修复方法 |
| [docs/ANALYZER.en.md](docs/ANALYZER.zh.md) | 实时分析器与自动修复 |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.zh.md) | 完整架构路线图（`2.2.1 → 5.0.0`）及退出标准 |
| [docs/LINUX.en.md](docs/LINUX.zh.md) | Linux/Docker 配置文件 |

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md)。
