# 🛡️ AdGuard Home + Tor DNS 隐私堡垒与本地 XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **当前版本：3.0.0** — 按**从最简单（无需计算机基础，3 次点击）到最深层技术细节**顺序编排（6 层架构、76 条规则 Snort IDS、集成 4 个 ONNX 与 8B LLM 的本地 Fortress XDR v4.5.2，以及 5 个项目 / 28 个 RFC Issue 路线图）。包含 **174 项自动化测试**与 **29/29 项实机实时校验**。

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.zh.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.zh.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![Snort IDS：76 条本地规则](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.zh.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 第 1 级 — 入门级：3 次点击轻松上手（无需 IT 基础）

### 通俗来说，这个项目能为您做什么？
1. **拦截全电脑的广告、追踪器与恶意网页**（覆盖浏览器及所有桌面程序）。
2. **向您的网络运营商（ISP）隐藏您访问的网站**，将加密的 DNS 查询经由 Tor 网络发送，同时不会拖慢您的视频、游戏或文件下载速度。
3. **自动监控并自我修复**，您也可以随时通过双击鼠标检查状态或一键完全卸载。

### 超简单安装（鼠标 3 步操作，零命令行）

1. **下载安装包：** 前往 **[Releases（最新版本 v3.0.0）](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** 并点击 `fortress-v3.0.0.zip`（或点击页面上方绿色的 **`Code` → `Download ZIP`**）。
2. **解压文件夹：** 右键点击该 ZIP 压缩包 → **`全部解压缩...`** → 点击 **`提取`**。
3. **双击 [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)：** 当 Windows 弹出是否允许更改的提示时点击 **`是`**，然后耐心等待几分钟即可。

> [!TIP]
> **从未用过 GitHub 或 PowerShell？** 请阅读 **[分步简易安装指南](docs/INSTALACION-FACIL.zh.md)** 或打开 [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt)。安装程序会自动从官方渠道下载全部组件并校验数字签名与 SHA-256 摘要，在 `http://127.0.0.1:3000` 创建管理面板，并将您的密码安全保存于 `C:\AdGuardHome\PANEL-CREDENCIALES.txt`。**Snort 与 Fortress XDR 均为可选项**（即便选择不安装，核心功能也完全正常运作）。

### 您的 5 个一键快捷按钮（无需终端窗口）

| 文件 | 双击后的作用 |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | 从零开始自动安装并配置整套环境 |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | 检查堡垒是否 100% 正常运行（**29/29 OK**） |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | 撤销全部更改并将 Windows 恢复至原始状态 |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | 校验 Snort IDS 入侵检测器（仅在您启用后使用） |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | 打开包含 12 个选项的简洁 Snort 管理菜单 |

### Windows 与网络兼容性（全自动适配）

支持通过 **Wi-Fi 或有线以太网**运行的 **Windows 10 与 Windows 11（64 位）**。安装程序会自动识别您的 Windows 版本并仅应用兼容项：

| 版本 | 应用配置 | 自动启用的防护能力 |
| :--- | :--- | :--- |
| **Home** | 基础 | 完整 DNS + Tor + Unbound + 防火墙 + 故障保护 + 看门狗 + 分析器核心 |
| **Pro** | 高级 | 包含 Home 全部能力 + 防火墙/DNS 日志、Defender 审计（ASR/NP/CFA）、App Control、BitLocker 与 Hyper-V/Sandbox |
| **Education** | 教育 | 包含 Pro 全部能力 + AppLocker、Credential Guard 与 Application Guard（只读模式） |
| **Enterprise** | 企业 | 包含 Education 全部能力 + 汇总加固报告 `edition-hardening.report.json` |

详情请参阅 [docs/EDICIONES-WINDOWS.zh.md](docs/EDICIONES-WINDOWS.zh.md) 与 [docs/DNS-ALL-INTERFACES-2026-11-28.zh.md](docs/DNS-ALL-INTERFACES-2026-11-28.zh.md)。

### 🆘 如果出现异常或无法上网怎么办？
1. **快速诊断：** 运行 `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`。
2. **10 秒内恢复原状：** 双击 [`DESINSTALAR.cmd`](DESINSTALAR.cmd)（如启用了 Snort 则同步运行 `revert_snort.ps1`）。
3. **校园网、酒店网络或 VPN 环境：** 请查阅 [docs/TROUBLESHOOTING.zh.md](docs/TROUBLESHOOTING.zh.md) 与 [docs/LIMITS.zh.md](docs/LIMITS.zh.md)。

---

## 🟡 第 2 级 — 进阶级：DNS 配置档案、隐私控制与状态核验

### 通过 PowerShell 进行高级部署（管理员权限）

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. 部署 DNS 堡垒（可选配置：tor | privacy | speed | censorship）
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2.（可选）自建递归解析器 Unbound（privacy 配置，零第三方依赖）
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3.（可选）被动式 Snort IDS（76 条规则 + 经由 Tor 的 DPAPI 告警）
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4.（可选）本地 Fortress XDR（4 个 ONNX + 按需 8B LLM + Sysmon + JA4）
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> **Linux 与加固版 Docker**（`read_only`、`cap_drop: ALL`、IPv4/IPv6 `nftables`）：请参阅 [docs/LINUX.zh.md](docs/LINUX.zh.md)。

### 哨兵隐私控制：`AI_MODE`

| 模式 | 离开本机的数据 | 主分析引擎 | 推荐场景 |
| :--- | :--- | :--- | :--- |
| `off` | **无任何数据** | 18 项本地启发式信号 | 无需 XDR 的极简防护 |
| `local` | **无外发数据**（`127.0.0.1:18443` / `11434`） | **本地 Fortress XDR（4 ONNX + 8B LLM）** | **最高级别防护 + 零云端依赖** |
| `aggregate` *（默认）* | 仅加盐 HMAC 哈希 + 统计指标 | 启发式引擎 +（若启用）本地 XDR 桥接 | 兼顾防护与隐私的日常使用 |
| `full` | 完整域名（`AI_USE_TOR=1` 时经由 Tor） | 调试阶段的深度分析 | 仅限受控测试环境 |

### 实机实时校验与 174 项自动化测试

```powershell
# 实机综合诊断（29 项校验，自动触发 UAC 提权）
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# 实时分析器（手动单次巡检；后台每分钟自动运行一次）
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# 仓库自动化测试套件（174 项测试）
npm test                   # 140 项核心、DoH 桥接、看门狗与回归测试
npm run test:ai            # 11 项 AI DNS 测试（18 项特征、基线、反馈、守护）
npm run test:admin         # 3 项 Windows 提权 ACL 与健康检查测试
npm run test:xdr           # 20 项 Fortress XDR v4.5.2 pytest 测试
npm run lint:ps            # 71 个 .ps1 脚本的语法与 UTF-8 BOM 校验
npm run validate:config    # YAML 不变量 + 隐私 + 防泄漏校验
```

独立负向测试（面向 `8.8.8.8`/`853`、`dnssec-failed.org`、真实 Tor 出口、`alert.ids` 与 SHA-256 的*零信任*核验）请参阅 [docs/VERIFICACION-CERO-CONFIANZA.zh.md](docs/VERIFICACION-CERO-CONFIANZA.zh.md)。

---

## 🟠 第 3 级 — 高级：6 层安全架构与 Snort IDS（76 条规则）

> 📖 正式设计、DNS 配置档案与 fail-closed 不变量请参阅 [docs/ARCHITECTURE.zh.md](docs/ARCHITECTURE.zh.md) 与[官方 Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)。

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 工作站（零泄漏回环）"]
        Apps["🌐 浏览器 + 应用程序<br/>（已阻断内置 DoH / WebRTC）"]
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

### 已验证的技术支柱

| 层级 | 组件 | 已验证保障 |
| :--- | :--- | :--- |
| **🧅 加固 DNS 平面** | `AdGuardHome`、`doh-tor-bridge.js`、`tor.exe`、`unbound.exe` | 4 种配置档案（`tor`、`privacy`、`speed`、`censorship`）、128 字节 *EDNS0 Padding*（RFC 8467）、`IsolateSOCKSAuth` 电路轮换、`CookieAuthentication 1`，以及 WFP 阻断 DoT `853/TCP`、DoQ `853/UDP`、mDNS `5353` 与 DoH `443` IP。 |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`、`ai_dns_features.js`、`ai_dns_baseline.js`、`ai_dns_feedback.js`、`ai_dns_llm.js` | 18 项本地信号（DGA、钓鱼/同形异义字符、TXT/NXDOMAIN 隧道、Fast-Flux、信标行为）、加盐 HMAC 缓存、分诊时严格尊重白名单、`AI_MODE=full` 之外严格脱敏，以及支持回滚的原子级隔离。 |
| **🔎 边界 Snort IDS** | `config/local.rules`、`setup-snort.ps1`、`snort-notify.ps1`、`snort-manager.ps1` | **76 条经 `snort -T` 校验的本地 ASCII 规则**（TCP/UDP/SNI DoH 绕过、DNS 隧道、`.onion` 泄漏、Cobalt Strike/Sliver/IRC C2、WinRM/WMI/SMB/Kerberos 横向移动、CertUtil/BITS/HTA/DLL/MSI LOLBins、Nmap、SSH/RDP、WPAD）、降噪 `threshold.conf`、按作用域划分的 ACL，以及经由 Tor 的 fail-closed DPAPI `ntfy` 告警。 |
| **🐕 自愈与 ACL 防护** | `watchdog.ps1`、`failsafe-dns.ps1`、`fortress-analyzer.ps1`、`protect-fortress.ps1`、`repair-system.ps1` | 分级 Watchdog v3.1、默认 fail-closed 故障保护、每 60 秒运行的分析器、53 端口安全仲裁（`IcsDnsEnabled=0`）、自动清除残留 ACE（`S-1-5-21-...`）、关闭 LLMNR/NetBIOS/WPAD/SMBv1，以及 SHA-256 + Authenticode 清单。 |

> [!IMPORTANT]
> **Snort IDS 提供两个兼容发行版：** DNS + XDR 核心在此仓库发布并内置 **76 条集成规则**；**Snort IDS** 同时拥有独立仓库（[jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)），适用于不安装 AdGuard/Tor 的独立部署。完整指南见 [SNORT_WINDOWS_INTEGRATION.zh.md](SNORT_WINDOWS_INTEGRATION.zh.md)。

### ⚠️ 已知风险与运行限制

1. **GoodbyeDPI（`WinDivert`）与反作弊/EDR：** 部分内核级反作弊程序（*Vanguard*、*EAC*、*BattlEye*）可能与 `WinDivert64.sys` 产生冲突；您可随时停止 `GoodbyeDPI`，而不会损失 Tor DNS 或 Fortress XDR 防护。
2. **Tor 冷启动延迟：** 经由 3 跳电路的首次缓存未命中耗时 `200–800 ms`；32 MB 内存乐观缓存可将重复查询降至 **0 ms**。
3. **高风险顶级域（TLD）：** `.zip`、`.mov`、`.country` 等默认被拦截；如需访问可在 AdGuard 中添加精确放行规则（`@@||ejemplo.zip^`）。

---

## 🔴 第 4 级 — 深度级：本地 Fortress XDR v4.5.2、STRIDE 模型与 5 个项目（`v3.1 → v5.0`）

### 🧬 本地 Fortress XDR（v4.5.2 — 100% 离线）

[`fortress-xdr/`](fortress-xdr/README.txt) 目录包含零云端依赖的本地 XDR 引擎完整源码（`.onnx`/`.gguf` 模型与 SQLite 数据库均在本地 `C:\FortressXDR\` 训练或下载，绝不上传至代码仓库）：

- **引擎与原生传感器：** 回环 API `127.0.0.1:18443`（256 位 Bearer 令牌）、**4 个 ONNX 引擎**（`dga_cnn`、`tunnel_lgbm`、`pe_lgbm`、`behavior_iforest`）搭配 fail-closed SHA-256 校验（`xdr_integrity.py`）、**400 条 Sigma 规则**、**惰性 YARA**（120 秒 TTL）、**原生 `wevtapi.dll` Sysmon 读取器**（零 PowerShell 子进程）、**流式 JA4**（`tshark`）、**DNS 绕过检测器**（Sysmon 3 对比 22 + `Dnscache` 缓存）、**Memscan RWX HVCI** 与抗误报**时序图谱**。
- **按需 8B LLM 与实证红队指标：** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` 结合**魔鬼代言人**共识机制、孤儿进程清理与**空闲 0 MiB 显存**（内存占用约 15–85 MB）。真实红队指标：**`0/520` 误报**、`98.64%` DGA 检出（字典型 `100%`）、`100%` 隧道/钓鱼/绕过检出以及 `20/20` 杀伤链识别。默认以 **`DRY_RUN=1`** 模式运行。

### 🗺️ 5 个专项研究项目与 28 个 RFC Issue（`#6`–`#33`）

深度研究路线图（`v3.1 → v5.0`）划分为 **5 个主题项目**、**5 个里程碑**与 **28 个技术 RFC Issue**：

| 项目 | 深度研究方向 | RFC Issues |
| :--- | :--- | :---: |
| **1. 本地 AI 与下一代 Fortress XDR** | GNN GraphSAGE ONNX、4 个 QLoRA GGUF 适配器、对抗训练 + 保形预测（Conformal Prediction）、主动学习 + 向量 RAG、ETW-TI/Sleep Mask 与可逆自动响应 | `#6`–`#11`, `#23`, `#32` |
| **2. DNS 服务器、隐私与密码学** | 多 DoH HMAC 分片、基于 Tor 的 **ODoH（RFC 9230）**、**SPKI 固定 + 后量子 `X25519MLKEM768`（RFC 10024）**、防重绑定、SMHNR + 事件日志、强制门户、ECH 与诱饵 DNS v2 | `#12`–`#19` |
| **3. Snort IDS、Suricata JA4 与下一代 NIDS** | CI 离线 PCAP 测试集、Snort↔XDR↔AdGuard 双向管道、经 Tor 更新 ET Open、**Snort 3 Win64 Npcap** 与 **Suricata 7/8 + 原生 JA4 + EVE JSON** | `#20`–`#24` |
| **4. WFP 内核、Arti Rust、反取证与 Hyper-V** | WFP `default-deny` 熔断开关、**Arti（Rust）+ Vanguards + CGO**、匿名 NTS/`sdwdate` 授时 + 被动 NCSI + 禁用 `hiberfil.sys`，以及 Hyper-V Whonix 网关 + 纯内存失忆模式 | `#25`–`#28` |
| **5. 供应链、AllSigned、Linux/OpenWrt 与质量** | `NT SERVICE`、PowerShell `AllSigned`（TPM）+ HMAC-DPAPI 清单、CycloneDX SBOM + 可复现 ZIP + OpenSSF Scorecard ≥ 9.0、模糊测试、`127.0.0.1` 仪表盘 + Prometheus 与 Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

在 GitHub 的 **Projects** 标签页中自动创建并关联这 **5 个项目**：

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

完整细节请参阅 [docs/ROADMAP-5.0.0.zh.md](docs/ROADMAP-5.0.0.zh.md)、[docs/THREAT-MODEL.zh.md](docs/THREAT-MODEL.zh.md) 与 [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)。

---

## 📁 仓库目录结构

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # 第 1 级：一键操作
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # AdGuard、Tor、Unbound、Snort（76 条规则）、PSL 模板与 .env.example
├── scripts/                    # 安装器、DoH/Tor 桥接、AI DNS Sentinel（5 模块）、Watchdog、Failsafe、Snort、Linux nftables
├── fortress-xdr/               # 本地 XDR v4.5.2 引擎（14 个 Python 模块、Sysmon XML、ONNX/QLoRA 训练、红队、20 项测试）
├── launchers/                  # 无不安全 PATH 搜索的静默 .vbs 启动器
├── extras/snort/               # 封装器、同步规则与 event_filter 过滤器（threshold.append）
├── tests/                      # 140 项守护测试 + 11 项 AI 测试 + 3 项管理员测试 + PowerShell 测试夹具
├── tools/                      # CI 校验器（i18n、链接、版本、md-quality、mermaid、YAML、PSSA、sync-github-project）
├── docker/                     # Linux 加固容器（read_only、cap_drop ALL、仅限回环）
├── docs/                       # 简易安装、架构、STRIDE 威胁模型、v5.0 路线图、限制说明（12 种语言）
├── .github/                    # 7 作业 CI、CodeQL v4（JS + Python）、SLSA 发布与 Issue/PR/RFC 模板
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 官方 Wiki 与完整文档（12 种语言，渐进式排序）

| 级别 | 仓库内文档 | Wiki 页面 | 内容说明 |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.zh.md](docs/INSTALACION-FACIL.zh.md) | [一键安装指南](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | 面向初学者的超简单分步安装 |
| 🟢 1 | [docs/EDICIONES-WINDOWS.zh.md](docs/EDICIONES-WINDOWS.zh.md) | [Windows 11 53 端口解决方案](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Windows Home/Pro/Ent 兼容性与 53 端口仲裁 |
| 🟡 2 | [docs/TROUBLESHOOTING.zh.md](docs/TROUBLESHOOTING.zh.md) | [运维手册与灾备恢复](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | 故障恢复、校园网/VPN、强制门户与日常支持 |
| 🟡 2 | [docs/ANALYZER.zh.md](docs/ANALYZER.zh.md) | [浏览器与系统加固](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | 1 分钟分析器、ECH、禁用 DoH 与局域网协议 |
| 🟠 3 | [docs/ARCHITECTURE.zh.md](docs/ARCHITECTURE.zh.md) | [架构与数据流](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6 层拓扑、DNS 配置档案、XDR 与防篡改 |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.zh.md](SNORT_WINDOWS_INTEGRATION.zh.md) | [Windows 11 原生 Snort IDS](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 条规则、Npcap + WinDivert、DPAPI/Tor `ntfy` 与管理器 |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.zh.md](docs/VERIFICACION-CERO-CONFIANZA.zh.md) | [AI 哨兵与诱饵流量](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 项 AI DNS 信号、CSPRNG 诱饵与破坏性测试 |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [本地 Fortress XDR 与 AI](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX、8B LLM、Sysmon `wevtapi.dll`、JA4、DNS 绕过与内存扫描 |
| 🔴 4 | [docs/THREAT-MODEL.zh.md](docs/THREAT-MODEL.zh.md) | [零信任核验与审计](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | STRIDE/LINDDUN 矩阵、关键资产与真实边界 |
| 🔴 4 | [docs/ROADMAP-5.0.0.zh.md](docs/ROADMAP-5.0.0.zh.md) | [路线图、研究与项目](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 个主题项目、28 个 RFC Issue（`#6`–`#33`）与 5 个里程碑 |
| 🔴 4 | [docs/LIMITS.zh.md](docs/LIMITS.zh.md) | [基准测试与性能指标](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | 透明限制、0 ms 缓存与空闲 0 MiB 显存 |

---

## 💚 支持项目与开源许可

本项目基于 [MIT 许可证](LICENSE) 100% 开源。若对您有所帮助，可通过 **[revolut.me/jpscalero](https://revolut.me/jpscalero)**（[`.github/FUNDING.yml`](.github/FUNDING.yml)）直接支持。

- **作者：** [@jpscalero](https://github.com/jpscalero)
- **项目政策：** [CHANGELOG.zh.md](CHANGELOG.zh.md) · [AUDITORIA.zh.md](AUDITORIA.zh.md) · [SECURITY.zh.md](SECURITY.zh.md) · [CONTRIBUTING.zh.md](CONTRIBUTING.zh.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
