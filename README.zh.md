# 🛡️ AdGuard Home + Tor DNS 隐私堡垒与本地 XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **当前版本：3.0.0** — 面向 Windows 11/10（附 Linux/Docker 配置）的**DNS 隐私保护、反审查规避、100% 本地 AI/XDR 与边界 NIDS**一体化平台：AdGuard Home + Tor SOCKS5/DNSPort + 递归 Unbound + GoodbyeDPI + **AI DNS Sentinel（18 项特征 + 基线 + 反馈）** + **本地 Fortress XDR v4.5.2（4 个 ONNX 模型 + 按需加载 8B LLM + 原生 `wevtapi.dll` Sysmon + 流式 JA4 + DNS 绕过检测 + HVCI 内存扫描 + 杀伤链图谱）** + **Snort IDS（76 条规则）** + 自愈 Watchdog v3.1。包含 **174 项自动化测试**（`140` 项守护测试 + `11` 项 AI 测试 + `3` 项管理员测试 + `20` 项 XDR pytest 测试）以及 **29/29 项实机实时校验**。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.zh.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.zh.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![Snort IDS：76 条本地规则](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.zh.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **初次使用？** 请按照**[简易安装指南](docs/INSTALACION-FACIL.zh.md)**操作，或直接双击 [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)：安装向导将在校验 SHA-256 与 Authenticode 数字签名后自动下载 AdGuard Home、Tor Expert Bundle 与 GoodbyeDPI，在不向 CLI 暴露密码的情况下创建管理面板用户，并一步到位完成整套堡垒部署。

> [!IMPORTANT]
> **Snort IDS 提供两个兼容发行渠道：** DNS + XDR 核心在此仓库发布；**Snort IDS** 同时维护独立仓库（[jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)）用于独立部署。在本仓库中，Snort 已完整集成 **76 条经校验规则**、经由 Tor 发送的 DPAPI 加密 `ntfy` 通知，以及与 **Fortress XDR** 的直接关联分析。

---

## 🏛️ 六层架构（v3.0.0）

> 📖 正式架构设计、fail-closed 不变量及完整数据流请参阅 [docs/ARCHITECTURE.zh.md](docs/ARCHITECTURE.zh.md) 与[官方 Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)。

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 工作站（零泄漏回环）"]
        Apps["🌐 浏览器 + 应用程序<br/>（已禁用内置 DoH / WebRTC）"]
        Decoy["🎲 诱饵 DNS (decoy_dns.js)<br/>CSPRNG 噪声 + 动态抖动"]
        Apps -->|UDP/TCP 53 0ms 缓存| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB 内存缓存 · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 AI DNS 防御层 + Fortress XDR v4.5.2（100% 本地）"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 项特征 · 基线 · HMAC 反馈"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 个 ONNX (DGA/Tunnel/PE/Behavior) · 400 条 Sigma · 惰性 YARA"]
            Sensors["📡 原生实时传感器<br/>Sysmon wevtapi.dll · 流式 JA4 tshark<br/>DNS 绕过检测 (ID 3 对比 22) · Memscan RWX HVCI"]
            Graph["🕸️ 时序图谱 + 按需 8B LLM<br/>Foundation-Sec-8B + 魔鬼代言人（空闲 0 MiB 显存）"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 韧性保障与边界 NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed 故障保护<br/>+ 1 分钟分析器 + 10 分钟守护任务"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 条规则)<br/>DoH 绕过 · 隧道 · C2 · 横向移动 · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|监控并自愈| AGH
        Watchdog -.->|监控并自愈| Snort
    end

    subgraph Transport ["🧅 匿名化与反 DPI 规避"]
        Bridge["🔌 DoH/Tor 桥接器 (127.0.0.1:5336)<br/>EDNS0 128B 填充 · IsolateSOCKSAuth"]
        Unbound["🌱 递归 Unbound (127.0.0.1:5335)<br/>privacy 配置 · QNAME 最小化 · 防重绑定"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP 分段 · SNI 混淆"]
    end

    subgraph External ["🌍 互联网 / Tor 网络"]
        Resolvers["🔒 Quad9 主用 + Cloudflare 备用 (DoH)<br/>+ DNSSEC 根服务器（privacy 配置）"]
        Onion["🧅 .onion 隐藏服务"]
    end

    AGH -->|tor 配置| Bridge
    AGH -->|privacy 配置| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|经由 Tor 的 DPAPI 告警| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

---

## ✨ v3.0.0 技术支柱

| 层级 | 组件 | 已验证保障 |
| :--- | :--- | :--- |
| **🧅 加固 DNS 平面** | `AdGuardHome`、`doh-tor-bridge.js`、`tor.exe`、`unbound.exe` | 4 种配置档案（`tor`、`privacy`、`speed`、`censorship`）、128 字节 *EDNS0 Padding*（RFC 8467）、`IsolateSOCKSAuth` 电路轮换、`CookieAuthentication 1`，以及 WFP 阻断 DoT `853/TCP`、DoQ `853/UDP`、mDNS `5353` 与常见公共 DoH `443` IP。 |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`、`ai_dns_features.js`、`ai_dns_baseline.js`、`ai_dns_feedback.js`、`ai_dns_llm.js` | 18 项本地特征（DGA、钓鱼/同形异义字符、TXT/NXDOMAIN 隧道、Fast-Flux、信标行为）、加盐 HMAC 缓存、分诊时严格尊重白名单、`AI_MODE=full` 之外严格脱敏以及支持回滚的原子隔离机制。 |
| **🧬 本地 Fortress XDR v4.5.2** | `fortress-xdr/src/*.py`、`sysmon-fortress.xml` | 仅监听回环 `127.0.0.1:18443` 并采用 256 位 Bearer 令牌认证、**4 个 ONNX 推理引擎**、**400 条 Sigma 规则**、**惰性 YARA**（120 秒 TTL）、**原生 `wevtapi.dll` Sysmon 读取器**（零 PowerShell 子进程）、**流式 JA4**（`tshark`）、**DNS 绕过检测器**（Sysmon ID 3 对比 22 + `Dnscache` 缓存）、兼容 HVCI 的 **RWX 内存扫描**、抗误报**时序图谱**，以及支持**魔鬼代言人**共识机制、自动清理孤儿进程且**空闲 0 MiB 显存**的**按需 8B LLM**。 |
| **🔎 边界 Snort IDS** | `config/local.rules`、`setup-snort.ps1`、`snort-notify.ps1`、`snort-manager.ps1` | **76 条经 `snort -T` 校验的本地 ASCII 规则**（TCP/UDP/SNI DoH 绕过、DNS 隧道、`.onion` 泄漏、Cobalt Strike/Sliver/IRC C2、WinRM/WMI/SMB/Kerberos 横向移动、CertUtil/BITS/HTA/DLL/MSI LOLBins、Nmap、SSH/RDP、WPAD）、降噪 `threshold.conf`、按作用域划分的 ACL，以及经由 Tor 的 fail-closed DPAPI `ntfy` 告警。 |
| **🐕 自愈与系统加固** | `watchdog.ps1`、`failsafe-dns.ps1`、`fortress-analyzer.ps1`、`protect-fortress.ps1`、`repair-system.ps1` | 分级 Watchdog v3.1、默认 fail-closed 故障保护、每 60 秒运行的分析器、53 端口安全仲裁（`IcsDnsEnabled=0`）、自动清除残留 ACE（`S-1-5-21-...`）、关闭 LLMNR/NetBIOS/WPAD/SMBv1、SHA-256 + Authenticode 清单，以及按 Windows 版本适配的安全配置。 |
| **🔬 质量、CI 与供应链** | `.github/workflows/*.yml`、`tests/`、`tools/` | **174 项自动化测试**、7/7 CI 流水线（Windows PS 5.1 + Ubuntu Node + 配置校验 + 发布归档 + 全历史 `gitleaks` + 12 种语言文档/Mermaid/链接校验）、**CodeQL v4（JavaScript + Python）**以及带 **SLSA Build Provenance** 证明的发行版。 |

---

## 🚀 快速部署（Windows 11 / 10）

### 方案 A — 一键双击自动安装（推荐）

1. 从 [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) 下载已校验的发行包（或执行 `git clone`）。
2. 解压后双击 [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)。
3. 安装向导会在验证 **SHA-256 + Authenticode** 后自动下载组件，通过 API 配置 AdGuard Home 且不在 CLI 暴露密码（`PANEL-CREDENCIALES.txt` 创建时即带受限 ACL），完成堡垒部署并询问是否集成 Snort IDS。

### 方案 B — 通过管理员 PowerShell 进行高级部署

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. 部署 DNS 堡垒（可选配置：tor | privacy | speed | censorship）
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2.（可选）部署自建递归解析器 Unbound（privacy 配置）
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3.（可选）部署被动式 Snort IDS（76 条规则 + 经由 Tor 的 DPAPI ntfy）
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4.（可选）部署本地 Fortress XDR（Sysmon + ONNX + JA4 + API 18443）
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Linux 部署方案（`read_only` 加固 Docker + 防 IPv4/IPv6 泄漏 `nftables`）：请参阅 [docs/LINUX.zh.md](docs/LINUX.zh.md)。

---

## 🧬 本地 Fortress XDR（v4.5.2）

[`fortress-xdr/`](fortress-xdr/README.txt) 目录包含无任何云端依赖的本地 XDR 引擎完整源代码（`.onnx`/`.gguf` 二进制模型与 SQLite 数据库均通过 `fortress-xdr/training/` 脚本与 `xdr_intel_updater.py` 在本地 `C:\FortressXDR\` 训练或下载，绝不提交至代码仓库）：

- **生产环境实测延迟与资源占用：** 守护进程空闲时约占用 15–85 MB 内存，CPU 端 ONNX 推理 < 10 ms，**空闲时显存占用 0 MiB**（`Foundation-Sec-8B` LLM 仅在事件分值超过 `LLM_MIN_CPU_SCORE` 或触发杀伤链时按需加载，并在空闲 60 秒后自动卸载且清理孤儿进程）。
- **真实 LLM 红队演练结果：** `0/520` 误报、`98.64%` DGA 检出率（字典型 `100%`）、`100%` DNS 隧道检出、`100%` 钓鱼域名检出、`100%` DNS 绕过检出、`20/20` 杀伤链完整识别及 `20/20` 魔鬼代言人共识校验通过。
- **默认安全模式（`DRY_RUN=1`）：** 执行审计、关联分析并生成告警与安全事件，但不会阻断关键系统进程或破坏 DNS 连通性。
- **Fail-closed 完整性校验：** `xdr_integrity.py` 在加载任何 `.onnx` 与 `.gguf` 模型之前，都会强制对照清单验证 SHA-256 摘要。

---

## 🔎 Snort 2.9.20 Win64 IDS（76 条本地规则）

通过 **Npcap** 实现被动式旁路集成，与 `WinDivert`（GoodbyeDPI）和平共存且完全不触碰 `53` 端口。在 `v3.0.0` 中，[`config/local.rules`](config/local.rules) 的规则集从 **56 条扩充至 76 条**，并全部通过 `snort -T` 校验：

- **DNS/DoT/DoQ/DoH 防泄漏（`1000050`–`1000051`、`1000080`、`1000113`–`1000120`）：** 检测 UDP/TCP `:53` 泄漏、DoT `:853/TCP`、DoQ `:853/UDP`、直连 Cloudflare/Google/Quad9/OpenDNS 的 **TCP/UDP `443` DoH**、公共 DoH SNI、超大 UDP DNS 查询（`dsize:>200`，隧道特征）以及 Tor 之外的 `.onion` 泄漏。
- **C2、后门与横向移动（`1000020`–`1000040`、`1000090`–`1000104`、`1000121`–`1000127`）：** Nmap 扫描（SYN/FIN/XMAS/NULL/Payload）、SSH/RDP/SMB 暴力破解、经典与现代 C2 端口（`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`）、IRC C2（`NICK/JOIN/PRIVMSG`）、WinRM（`5985/5986`）、WMI/RPC（`135`）及 Kerberos/LDAP（`88/389/636`）。
- **LOLBins、危险下载与局域网发现（`1000060`–`1000072`、`1000105`–`1000112`、`1000128`–`1000133`）：** mDNS/LLMNR/NBT-NS、WPAD 攻击（`/wpad.dat`）、`curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client` User-Agent、HTTP 下载 `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` 文件以及 NTP（`:123`）突发流量。

完整说明、交互式管理器（`GESTOR_SNORT.cmd`）、校验工具（`COMPROBAR_SNORT.cmd`）和回滚脚本（`revert_snort.ps1`）请参阅 [SNORT_WINDOWS_INTEGRATION.zh.md](SNORT_WINDOWS_INTEGRATION.zh.md)。

---

## 🪟 Windows 版本与网络适配兼容性

| 版本 | 应用配置 | 自动覆盖范围 |
| :--- | :--- | :--- |
| **Home** | 基础 | 核心 DNS/Tor/Unbound/防火墙/故障保护/看门狗/分析器 |
| **Pro** | 高级 | 包含 Home 全部能力 + 防火墙/DNS Client 日志、Defender 审计（ASR/NP/CFA）、App Control、BitLocker 与 Hyper-V/Sandbox |
| **Education** | 教育 | 包含 Pro 全部能力 + AppLocker、Credential Guard 与 Application Guard（只读审计） |
| **Enterprise** | 企业 | 包含 Education 全部能力 + 汇总报告 `edition-hardening.report.json` |

全面兼容 **Ethernet、Wi-Fi 与虚拟网卡**：所有带 IP 的非回环网卡均固定配置 IPv4 `127.0.0.1`（启用 IPv6 协议栈时同步配置 `::1`）。请参阅 [docs/EDICIONES-WINDOWS.zh.md](docs/EDICIONES-WINDOWS.zh.md) 与 [docs/DNS-ALL-INTERFACES-2026-11-28.zh.md](docs/DNS-ALL-INTERFACES-2026-11-28.zh.md)。

---

## 🧪 校验、诊断与测试套件

```powershell
# 实机综合诊断（29 项校验，自动触发 UAC 提权）
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Snort IDS 诊断工具与 12 项功能管理器
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# 实时分析器（手动执行单次巡检）
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# 仓库自动化测试套件（共 174 项测试）
npm test                   # 140 项核心、DoH 桥接、Watchdog 与回归测试
npm run test:ai            # 11 项 AI DNS 测试（特征、基线、反馈、守护）
npm run test:admin         # 3 项 Windows 提权 ACL 与健康检查测试
npm run test:xdr           # 20 项 Fortress XDR v4.5.2 pytest 测试
npm run lint:ps            # 71 个 .ps1 脚本的语法与 UTF-8 BOM 校验
npm run validate:config    # YAML 不变量 + 隐私 + 防泄漏校验
```

独立负向测试（面向 `8.8.8.8`/`853`、`dnssec-failed.org`、真实 Tor 出口、`alert.ids` 及 SHA-256 完整性的*零信任*验证）请参阅 [docs/VERIFICACION-CERO-CONFIANZA.zh.md](docs/VERIFICACION-CERO-CONFIANZA.zh.md)。

---

## 🔒 哨兵隐私控制：`AI_MODE`

| 模式 | 离开本机的数据 | 主分析引擎 | 推荐场景 |
| :--- | :--- | :--- | :--- |
| `off` | **无任何数据** | 本地启发式规则 + 18 项特征 | 无需 XDR 的绝对隐私场景 |
| `local` | **无外发数据**（`127.0.0.1:18443` / `11434`） | **本地 Fortress XDR（4 ONNX + 8B LLM）** | **最高级别防护 + 零云端依赖** |
| `aggregate` *（默认）* | 仅加盐 HMAC 哈希 + 统计指标 | 启发式引擎 +（若启用）本地 XDR | 兼顾防护与隐私的日常使用 |
| `full` | 完整域名（`AI_USE_TOR=1` 时走 Tor） | 调试场景下的深度分析 | 仅限受控测试环境 |

---

## 🗺️ 主路线图与深度研究（`v3.1 → v5.0`）

项目演进的深度研究已按 6 大方向拆分为 **5 个里程碑（Milestones）**与 **28 项技术 RFC Issue（`#6`–`#33`）**：

- **AI 与 Fortress XDR（`area:ai-xdr`，`#6`–`#11`）：** 基于时序图谱的 GraphSAGE ONNX 图神经网络、4 个已签名 QLoRA GGUF 适配器、对抗训练 + 保形预测（Conformal Prediction）、主动学习 + 本地向量 RAG、高级内存注入检测（Sleep Mask / NTDLL）以及可逆分级自动响应。
- **DNS 服务器与密码学（`area:dns-privacy`，`#12`–`#19`）：** 基于独立 Tor 电路的 HMAC 多 DoH 分片、基于 Tor 的 **ODoH（RFC 9230）**、**SPKI 固定 + 后量子 TLS `X25519MLKEM768`（RFC 10024）**、DoH 桥接器防重绑定、关闭 SMHNR + 监控事件日志 4946–4948、带强制自动关闭倒计时的强制门户模式、端到端 ECH 与第二代诱饵 DNS。
- **Snort IDS 与下一代 NIDS（`area:snort-ids`，`#20`–`#24`）：** 覆盖 76+ 规则的离线 PCAP 测试集、**Snort 3 Win64 Npcap**、**具备原生 JA4 + EVE JSON → XDR 的 Suricata 7/8（Linux/网关）**、Snort ↔ XDR ↔ AdGuard 双向关联，以及经由 Tor 下载并以 `snort -T` fail-closed 校验的社区规则更新器。
- **内核、反取证与强隔离（`area:kernel-hardening`，`#25`–`#28`）：** WFP `default-deny` 内核断网开关、**Arti（Rust）+ Vanguards + CGO** 引擎、NTS/`sdwdate` 匿名授时 + 被动 NCSI + 禁用 `hiberfil.sys`，以及类 Whonix Hyper-V 隔离网关 + 纯内存失忆模式。
- **供应链与可观测性（`area:supply-chain` / `area:observability`，`#29`–`#33`）：** `NT SERVICE` 虚拟服务账号、PowerShell `AllSigned` + HMAC-DPAPI 清单、CycloneDX SBOM + 可复现构建 + OpenSSF Scorecard ≥ 9.0、DNS/SOCKS5/XDR 持续模糊测试、回环 `127.0.0.1` 本地 Web 仪表盘 + Prometheus，以及 Linux `systemd` + eBPF + OpenWrt VLAN 对等能力。

完整规划请参阅 [docs/ROADMAP-5.0.0.zh.md](docs/ROADMAP-5.0.0.zh.md)、[RFC Issues 列表](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) 以及 Wiki 页面 [路线图、研究与项目看板](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos)。在授权 `gh auth refresh -s project,read:project` 后，可运行 `tools/sync-github-project.ps1` 将全部 28 项 Issue 同步至 GitHub Projects v2 看板。

---

## ⚠️ 已知风险与运行限制

1. **GoodbyeDPI（`WinDivert`）与反作弊/EDR 冲突：** 部分内核级反作弊程序（*Vanguard*、*EAC*、*BattlEye*）可能与 `WinDivert64.sys` 产生冲突；您可以随时停止 `GoodbyeDPI` 服务，而不会影响 Tor DNS 与 Fortress XDR 正常运行。
2. **Tor 冷启动延迟：** 经由 3 跳电路的首次缓存未命中耗时约 `200–800 ms`；32 MB 内存乐观缓存可将重复查询响应降至 **0 ms**。
3. **高风险顶级域（TLD）：** `.zip`、`.mov`、`.country` 等默认被拦截；如需访问特定站点，请添加精确放行规则（`@@||ejemplo.zip^`）。
4. **校园网、强制门户与 VPN 环境：** 请查阅 [docs/TROUBLESHOOTING.zh.md](docs/TROUBLESHOOTING.zh.md) 以及 [docs/LIMITS.zh.md](docs/LIMITS.zh.md) 中列明的实际防护边界。

---

## 📁 仓库目录结构

```text
adguardhome-tor-dns-fortress/
├── config/                     # AdGuard、Tor、Unbound、Snort（76 条规则）、PSL 模板与 .env.example
├── scripts/                    # 安装脚本、DoH/Tor 桥接、AI DNS Sentinel（5 模块）、Watchdog、Failsafe、Snort、Linux nftables
├── fortress-xdr/               # 本地 XDR v4.5.2 引擎（14 个 Python 模块、Sysmon XML、ONNX/QLoRA 训练、红队脚本、20 项测试）
├── launchers/                  # 无不安全 PATH 搜索的静默 .vbs 启动器
├── extras/snort/               # 封装脚本、同步规则与 event_filter 过滤器（threshold.append）
├── tests/                      # 140 项守护测试 + 11 项 AI 测试 + 3 项管理员测试 + PowerShell 测试夹具
├── tools/                      # CI 校验器（i18n、链接、版本、Markdown 质量、Mermaid、YAML、PSSA、sync-github-project）
├── docker/                     # Linux 加固容器（read_only、cap_drop ALL、仅限回环）
├── docs/                       # 架构、STRIDE 威胁模型、v5.0 路线图、能力边界与指南（12 种语言）
├── .github/                    # 7 作业 CI、CodeQL v4（JS + Python）、SLSA 发布与 Issue/PR/RFC 模板
├── INSTALAR-TODO.cmd           # 经 SHA-256 与 Authenticode 校验的一键部署脚本
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 官方 Wiki 与文档（12 种语言）

已全面更新至 **v3.0.0** 的百科全书级文档托管于 **[GitHub 官方 Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**：

| 仓库内文档 | Wiki 页面 | 内容说明 |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.zh.md](docs/INSTALACION-FACIL.zh.md) | [一键安装指南](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | 面向新手与进阶用户的分步部署指南 |
| [docs/ARCHITECTURE.zh.md](docs/ARCHITECTURE.zh.md) | [架构与数据流](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 六层拓扑、DNS 配置档案、XDR 与防篡改机制 |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [本地 Fortress XDR 与 AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX、8B LLM、原生 Sysmon、流式 JA4、DNS 绕过与内存扫描 |
| [SNORT_WINDOWS_INTEGRATION.zh.md](SNORT_WINDOWS_INTEGRATION.zh.md) | [Windows 11 原生 Snort IDS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 条规则、Npcap + WinDivert、DPAPI/Tor `ntfy` 与管理器 |
| [docs/THREAT-MODEL.zh.md](docs/THREAT-MODEL.zh.md) | [零信任验证与审计](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | STRIDE/LINDDUN 矩阵、关键资产与破坏性测试 |
| [docs/ROADMAP-5.0.0.zh.md](docs/ROADMAP-5.0.0.zh.md) | [路线图、研究与项目看板](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 项 RFC Issue（`#6`–`#33`）与 5 个里程碑（`v3.1` → `v5.0`） |
| [docs/TROUBLESHOOTING.zh.md](docs/TROUBLESHOOTING.zh.md) | [运维手册与灾备恢复](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | 故障恢复、校园网/VPN 及取证诊断 |
| [docs/LIMITS.zh.md](docs/LIMITS.zh.md) | [基准测试与性能指标](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | 防护范围、边界说明与真实性能数据 |
| [docs/ANALYZER.zh.md](docs/ANALYZER.zh.md) | [AI 哨兵与诱饵流量](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 1 分钟分析器、DGA 熵值、基线与诱饵流量 |
| [docs/WINDOWS_PORT_53_FIX.zh.md](docs/WINDOWS_PORT_53_FIX.zh.md) | [Windows 11 53 端口冲突修复](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | 可逆解除 `SharedAccess` / ICS 占用 |

---

## 🆘 故障应急处理

1. **变更后无法上网：** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **查看运行状态与自动修复记录：** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **检查本地 XDR 健康状态：** 使用 `C:\FortressXDR\config\api.token` 中的 Bearer 令牌请求 `GET http://127.0.0.1:18443/v1/health`。
4. **完全卸载并回滚：** 运行 `scripts\uninstall_fortress.ps1`（默认保留数据，除非指定 `-RemoveData`），Snort 请运行 `revert_snort.ps1`。

---

## 💚 支持项目与开源许可

本项目基于 [MIT 许可证](LICENSE) 100% 开源。若项目对您有所帮助，可通过 **[revolut.me/jpscalero](https://revolut.me/jpscalero)**（[`.github/FUNDING.yml`](.github/FUNDING.yml)）直接支持作者。

- **作者：** [@jpscalero](https://github.com/jpscalero)
- **项目文档与政策：** [CHANGELOG.zh.md](CHANGELOG.zh.md) · [AUDITORIA.zh.md](AUDITORIA.zh.md) · [SECURITY.zh.md](SECURITY.zh.md) · [CONTRIBUTING.zh.md](CONTRIBUTING.zh.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
