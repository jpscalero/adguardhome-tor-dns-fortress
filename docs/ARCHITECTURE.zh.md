# 🏛️ 多层安全、隐私与本地 XDR 架构（v3.0.0）

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## 架构与数据流图（6 层）

```mermaid
flowchart TD
    subgraph Host ["💻 Windows 11 / 10 本地主机"]
        Apps["🌐 浏览器 + 应用程序<br/>（已禁用内置 DoH 与 WebRTC）"]
        Decoy["🎲 诱饵 DNS (decoy_dns.js)<br/>CSPRNG + 动态抖动"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB 内存缓存 · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 AI 防御 + Fortress XDR v4.5.2（回环）"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 项特征 · 基线 · HMAC 反馈"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 个 ONNX · 400 条 Sigma · 惰性 YARA · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS 绕过检测 (3 对比 22) + Memscan RWX"]
            Graph["🕸️ 900s 时序图谱 + 8B LLM<br/>Foundation-Sec-8B + 魔鬼代言人"]
            Sentinel <-->|256 位 Bearer 令牌| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 监控与 NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Fail-Closed 故障保护<br/>+ 1 分钟分析器 + 10 分钟守护任务"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 条规则)<br/>DoH 绕过 · 隧道 · C2 · 横向移动 · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|监控并自愈| AGH
        Watchdog -.->|监控并自愈| Snort
    end

    subgraph Anon ["🧅 匿名化与反 DPI"]
        Bridge["🔌 DoH/Tor 桥接器 (127.0.0.1:5336)<br/>EDNS0 128B 填充 · IsolateSOCKSAuth"]
        Unbound["🌱 递归 Unbound (127.0.0.1:5335)<br/>privacy 配置 · 防重绑定"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>TCP 分片 · SNI 混淆"]
    end

    subgraph Net ["🌍 外部网络"]
        Upstreams["🔒 经由 Tor 的 Quad9 + Cloudflare DoH<br/>或 DNSSEC 根服务器"]
        Onion["🧅 .onion 网络"]
    end

    AGH -->|tor 配置| Bridge
    AGH -->|privacy 配置| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|经由 Tor 的 DPAPI 告警| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## 核心设计原则

### 1. 零泄漏（Zero-Leak）与 Fail-Closed 策略
- **禁用 EDNS Client Subnet（ECS）**并启用 `Refuse ANY`，防止 DNS 放大攻击与客户端子网信息暴露。
- **53 端口洁净仲裁：** 通过设置 `IcsDnsEnabled=0` 消除 `SharedAccess` 对端口 `53` 的抢占，绝不修改已签名的 Windows 系统 DLL。
- **WFP 边界阻断：** 阻断出站 UDP/TCP `53`、DoT `853/TCP`、DoQ `853/UDP`、mDNS `5353` 以及 `443` 端口上的已知公共 DoH IP。`failsafe-dns.ps1` 默认采用 *fail-closed* 行为（仅当运维人员显式设置 `FAILSAFE_ALLOW_FAILOPEN=1` 时才允许开放式应急回退）。

### 2. 多跳匿名化与可切换 DNS 配置档案
- **`tor` 配置（默认）：** `应用程序 -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 主用 / Cloudflare 备用`。桥接器执行 TLS 校验、剥离 `User-Agent`、按 128 字节块添加 RFC 8467 *EDNS0 Padding*，并基于 RFC 1929（`IsolateSOCKSAuth`）配合自适应冷却进行电路轮换。`.onion` 查询直接路由至 `127.0.0.1:5350`。
- **`privacy` 配置（递归 Unbound）：** `应用程序 -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> DNS 根服务器 -> TLD -> 权威服务器`。本地校验 DNSSEC、启用 *QNAME Minimisation*、过滤私有 IP（`private-address:` 防 DNS 重绑定）并彻底去除第三方中间解析器。
- **原子化配置切换：** `scripts/apply-dns-profile.ps1` 仅重写 `FORTRESS-UPSTREAM` 配置块，调用 `AdGuardHome.exe --check-config` 校验合法性，一旦失败立即自动回滚。

### 3. 反 DPI 规避与浏览器隐私加固
- **GoodbyeDPI（`WinDivert64.sys`）** 对初始 TLS 握手进行分段并混淆 SNI，以规避运营商或国家级防火墙的深度包检测，同时与 Snort 所用的 Npcap 驱动无冲突共存。
- **`harden-browser-privacy.ps1`** 通过系统级策略禁用 Chrome、Edge、Brave 与 Firefox 的内置 DoH，隔离 Cookie 并阻断 WebRTC 直连泄漏。
- **`harden-network-protocols.ps1`** 关闭 LLMNR、NetBIOS over TCP/IP、WPAD 与 SMBv1（支持 `-Undo` 完整回滚）。

---

## DNS 人工智能层与本地 Fortress XDR（v4.5.2）

### 1. AI DNS Sentinel（`scripts/ai_dns_*.js`）
- **`ai_dns_features.js`** 针对每个域名、查询类型（`TXT`/`NULL`/`ANY`）、`NXDOMAIN` 比例及响应结果提取 18 项本地特征：香农熵、字典型 DGA、IDN 钓鱼/同形异义字符、DNS 隧道、Fast-Flux 与周期性信标行为。
- **`ai_dns_baseline.js` 与 `ai_dns_feedback.js`** 维护本地正常行为基线及可审计白名单，并在升级至 XDR 前优先尊重白名单。
- **`ai_dns_guard.js`** 携带 256 位 Bearer 令牌调用 `POST http://127.0.0.1:18443/v1/analyze/dns`，在非 `AI_MODE=full` 模式下严格脱敏域名，且已评估域名缓存仅以本地加盐 HMAC 哈希形式保存。

### 2. 本地 Fortress XDR（`fortress-xdr/src/`）
- **CPU 端高速引擎（`xdr_engines.py`）：** 4 个 ONNX 模型（`dga_cnn`、`tunnel_lgbm`、`pe_lgbm`、`behavior_iforest`）配合强制 SHA-256 校验（`xdr_integrity.py`）、400 条支持 OR/`|all`/`filter` 逻辑的 Sigma 规则，以及空闲 120 秒后自动释放内存的惰性 YARA 引擎。
- **原生实时传感器：**
  - `xdr_sysmon.py`：直接通过 `wevtapi.dll`（`EvtQuery`/`EvtNext`/`EvtRender`）增量读取 Sysmon（事件 ID 1、3、8、10、11、12–14、22）、PowerShell 4104、Security 与 System 日志，全程零 PowerShell 子进程。
  - `xdr_ja4.py`：基于持续流式模式（`tshark -l -n -Q`）采集 TLS ClientHello，将指纹实时注入图谱并识别恶意指纹或无 SNI 连接。
  - `xdr_dns_bypass.py`：在 300 秒时间窗（60 秒去重）内关联 Sysmon ID 3（网络连接）、Sysmon ID 22（DNS 查询）与主机 `Dnscache` 缓存，精准捕获未经 DNS 解析的公网直连 IP 行为。
  - `xdr_memscan.py`：采用兼容 HVCI/VBS 的只读被动扫描（`VirtualQueryEx`），检测非 JIT 进程中的私有 RWX/YARA 内存区域。
- **图谱关联与 LLM 共识（`xdr_graph.py` + `xdr_llm_orchestrator.py`）：** 900 秒有向时序图谱配备抗误报去重机制；仅在出现高置信威胁信号时按需拉起 `llama-server.exe`（`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`），由专家角色与**魔鬼代言人**进行交叉辩论，启动时自动清理残留孤儿进程，并在空闲 60 秒后彻底释放 GPU 至 **0 MiB 显存**。

---

## 被动式网络 IDS（Snort 2.9.20 Win64 — 76 条规则）

- **非侵入式抓包（`scripts/setup-snort.ps1`）：** Snort 通过 **Npcap**（`AdminOnly=1`、`checksum_mode: none`）在物理网卡上以被动模式监听，与 `WinDivert` 稳定共存。
- **规则覆盖范围（`config/local.rules`，76 条规则 `SID 1000001`–`1000133`）：** 受监控的 HTTP/DNS/SNI 域名、ICMP、Nmap（SYN/FIN/XMAS/NULL/Payload）、SSH/RDP/SMB 暴力破解、DNS `:53` 泄漏、DoT `:853/TCP`、DoQ `:853/UDP`、**TCP/UDP `443` 直连 DoH 与 SNI**、超大 DNS 查询（隧道）、`.onion` 泄漏、现代 C2 端口（Cobalt Strike/Sliver/IRC）、横向移动（WinRM/WMI/Kerberos/LDAP）、LOLBins（`CertUtil`、`BITS`、`HTA`/`VBS`、`.dll`/`.msi`）以及局域网发现协议（mDNS/LLMNR/NBT-NS/WPAD）。
- **Fail-closed 通知与 XDR 联动：** `snort-notify.ps1` 以 `LOCAL SERVICE`（`S-1-5-19`）身份运行，读取 DPAPI 加密凭据（`C:\Snort\etc\notify.env`），对内网 IP 脱敏后仅经由 Tor SOCKS5 发送且绝不静默回退；与此同时，`xdr_snort.py` 实时采集 `alert.ids` 并汇入 Fortress XDR 图谱。

---

## 防篡改与自愈保护层

| 控制项 | 脚本 | 已验证机制 |
| :--- | :--- | :--- |
| **清除残留 SID 的严格 ACL** | `protect-fortress.ps1`、`repair-system.ps1`、`fortress-health.ps1` | 禁用权限继承（`icacls /inheritance:r`）、按作用域授予最小权限，并自动清除残留的显式 ACE（`S-1-5-21-...`）。 |
| **移除 `Users` 的全局互斥锁** | `fortress-health.ps1` | 独立维护 `Global\FortressStateLock`、`Global\FortressAnalyzer` 与 `Global\FortressSnortService` 互斥锁，DACL 仅限 `SYSTEM`/`Administrators`。 |
| **多层级看护体系** | `watchdog.ps1`、`fortress-analyzer.ps1`、`watchdog-guard.ps1` | 分级 Watchdog v3.1（NEWNYM 后 120 秒冷却、Tor 75 秒宽限期）、每 60 秒运行分析器、每 10 分钟运行守护任务及 `sc failure` 服务自恢复。 |
| **SHA-256 + Authenticode 完整性** | `integrity-check.ps1`、`xdr_integrity.py` | 针对脚本、核心二进制文件（`AdGuardHome.exe`、`tor.exe`、`unbound.exe`、`snort.exe`）及 ONNX/GGUF 模型的可验证哈希清单。 |
| **入站防火墙与 Linux `nftables`** | `protect-fortress.ps1`、`nftables-fortress.sh` | 内部端口（`3000`、`5335`、`5336`、`5350`、`9050`、`9051`、`18443`）全部对外封闭；Linux 端原子加载 `inet fortress` 表并阻断 IPv4/IPv6 DoH。 |
