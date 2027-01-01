# 🗺️ 主路线图与深度研究：DNS 堡垒 + XDR（`v3.0.0 → v5.0.0`）

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **指导原则：** 任何版本都不会为了美观或空洞承诺而推进。每个里程碑只有在退出标准全部具备自动化 CI 校验、回归测试与真实环境实机验证（`scripts/test_fortress.ps1`）后才会交付，绝不在 [docs/LIMITS.zh.md](LIMITS.zh.md) 之外作出不实保证。

## 当前已交付状态（基于 `2.2.10 → 2.3.0 → 3.0.0` 演进的 `v3.0.0`）

在继承自 `2.2.10` 与 `2.3.0` 的加固基线之上，**`v3.0.0`** 发行版整合了一套已在生产环境稳定运行并经过充分验证的 6 层统一架构：

- **DNS 核心、Tor、Unbound 与防泄漏：** AdGuard Home（`hostsfile_enabled: false`、`handle_ddr: false`、1 小时内存 `querylog`、真实 PSL）、`doh-tor-bridge.js` 桥接器（RFC 8467 128 字节 *EDNS0 Padding*、`IsolateSOCKSAuth`、自适应轮换）、**递归 Unbound**（`privacy`、防重绑定）、默认 *fail-closed* 故障保护、分级 Watchdog v3.1、启用 `CookieAuthentication 1` 的 `ControlPort`、`.env` 的 DPAPI 加密以及自动清除残留 ACE（`S-1-5-21-...`）。
- **AI DNS Sentinel + 本地 Fortress XDR v4.5.2：** 18 项本地 DNS 特征（`ai_dns_features.js`、基线、白名单）、带 256 位 Bearer 认证的回环 API `127.0.0.1:18443`、**4 个 ONNX 模型**、**400 条 Sigma 规则**、**惰性 YARA**、**原生 `wevtapi.dll` Sysmon**、**流式 JA4（`tshark`）**、**DNS 绕过检测（Sysmon 3 对比 22 + `Dnscache` 缓存）**、**HVCI RWX 内存扫描**、**抗误报时序图谱**以及**按需 8B LLM**（`Foundation-Sec-8B` + **魔鬼代言人**、孤儿进程清理与**空闲 0 MiB 显存**）。
- **Snort 2.9.20 Win64 IDS 扩充至 76 条规则：** 与 WinDivert 共存的 Npcap 被动检测体系，全面覆盖 DNS/DoT/DoQ/DoH 泄漏、DNS 隧道、`.onion` 泄漏、现代 C2（Cobalt Strike/Sliver/IRC）、横向移动（WinRM/WMI/SMB/Kerberos/LDAP）、LOLBins（`CertUtil`、`BITS`、`HTA`/`VBS`、`.dll`/`.msi`）、经由 Tor 的 fail-closed DPAPI `ntfy` 告警，以及直连 XDR 的事件采集。
- **质量与供应链：** **174 项自动化测试**（`140` 项守护测试 + `11` 项 AI 测试 + `3` 项管理员测试 + `20` 项 XDR pytest 测试）、Windows + Ubuntu 7/7 CI、**CodeQL v4（JavaScript + Python）**、全历史 `gitleaks` 扫描、12 种语言完整文档以及发行版 SLSA Provenance 证明。

---

## 演进架构图（`v3.0.0 → v5.0.0`）

```mermaid
flowchart LR
    V30["v3.0.0 当前版本<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + 仪表盘"]
    V31 --> V35["v3.5.0<br/>多 DoH 分片<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP 断网开关 + Snort 3<br/>Suricata JA4 + 反取证"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + 模糊测试 + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + 本地 SOC"]
```

---

## GitHub 里程碑与 28 项 RFC Issue 全景图

所有深度研究方向均已在 GitHub 上登记为 **28 项 RFC Issue（`#6`–`#33`）**，归属 **5 个里程碑（Milestones）**，并可通过 `tools/sync-github-project.ps1` 同步至 GitHub Projects v2：

| 里程碑 | 核心目标 | 包含的 RFC Issue |
| :--- | :--- | :--- |
| **`v3.1.0`** | 下一代 AI/XDR、Snort↔XDR 管线、SMHNR 加固与回环可观测性 | `#6`–`#9`、`#16`–`#17`、`#20`、`#23`–`#24`、`#32` |
| **`v3.5.0`** | 分布式 DNS 匿名化、ODoH RFC 9230、后量子密码学与 ECH | `#12`–`#15`、`#18`–`#19` |
| **`v4.0.0`** | 内核态 WFP 断网开关、Snort 3 / Suricata 7–8 JA4 与反取证 | `#21`–`#22`、`#25`、`#27` |
| **`v4.5.0`** | 最小权限（`AllSigned` / `NT SERVICE`）、SLSA/SBOM 供应链与 Linux/VLAN | `#29`–`#31`、`#33` |
| **`v5.0.0`** | Arti Rust + Vanguards、Hyper-V Whonix、失忆模式、ETW-TI 与自动响应 | `#10`–`#11`、`#26`、`#28` |

---

## 1. 人工智能、机器学习与本地 Fortress XDR 方向（`area:ai-xdr`）

- [ ] **（`#6` · v3.1.0）基于时序图谱的图神经网络（GraphSAGE ONNX）：** 在 CPU 上（< 8 ms、< 15 MB）对 `Process -> Domain -> IP -> ASN -> JA4 -> Registry` 异构子图评分，在武器化前识别慢速攻击活动与协同 DGA。
- [ ] **（`#7` · v3.1.0）编译并签名 4 个真实 QLoRA GGUF 适配器：** `lora-dns-net`、`lora-win-dfir`、`lora-malware-re` 与 `lora-devil-advocate`，支持通过 `POST /lora-adapters` 热切换，空闲保持 0 MiB 显存且 JSON 确定性 >= 99%。
- [ ] **（`#8` · v3.1.0）对抗训练与保形校准（Conformal Calibration）：** 针对字典型/马尔可夫对抗 DGA 强化 4 个 ONNX 模型，并仅在经过校准的不确定区间（ECE < 0.03）升级至 LLM。
- [ ] **（`#9` · v3.1.0）闭环主动学习 + 混合 RAG（BM25 + ONNX 向量嵌入）：** 结合人工分诊（`ai-fortress-triage.ps1`）的加盐 HMAC 反馈与 `rag.db` 本地语义检索（< 15 ms）。
- [ ] **（`#10` · v5.0.0）ETW-TI / AMSI 关联与隐蔽注入检测：** 在不破坏 HVCI 的前提下，识别无磁盘镜像支持的 `MEM_PRIVATE` RX 内存（*Sleep Mask*）、只读校验 `ntdll.dll` 并关联 Sysmon ID 7 事件。
- [ ] **（`#11` · v5.0.0）可逆分级自动响应引擎（`XDR_RESPONSE_LEVEL=0..3`）：** 支持 AdGuard 临时 DNS 隔离、WFP IP 封禁及可逆进程挂起，内置不可触碰的关键进程白名单与 `xdr-unblock-all` 一键解除机制。

---

## 2. DNS 服务器安全与隐私方向（`area:dns-privacy`）

- [ ] **（`#16` · v3.1.0）禁用 SMHNR、DNS 退化与监控事件日志 4946–4948：** 设置 `DisableSmartNameResolution=1`、`UseDomainNameDevolution=0`（支持 `-Undo` 回滚），并在 < 5 秒内自动修复对 `hosts`、Proxy/PAC 或防火墙的篡改。
- [ ] **（`#17` · v3.1.0）强制门户临时模式（`captive-portal.ps1`）：** 向 DHCP 网关受控放行并附带强制硬超时自动关闭定时器及缓存/套接字清理。
- [ ] **（`#12` · v3.5.0）确定性多解析器分片（HMAC + 互不相交的 Tor 电路）：** 将 `eTLD+1` 域名经由独立 Tor 电路分散路由至 Quad9、Mullvad、DNS.SB、Wikimedia 与 LibreDNS，消除单点观测风险。
- [ ] **（`#13` · v3.5.0）基于 Tor 的 Oblivious DoH（ODoH — RFC 9230）与 ODoQ 评估：** 通过 HPKE 加密分离中继（Relay）与目标（Target），并引入自适应填充抵御*网站指纹识别*。
- [ ] **（`#14` · v3.5.0）SPKI 固定 + 后量子 TLS 协商（`X25519MLKEM768` / RFC 10024）：** 对未固定的 CA 证书采取 fail-closed 拒绝，并启用 ML-KEM-768 混合密钥交换抵御*"先收集、后解密"*威胁。
- [ ] **（`#15` · v3.5.0）`doh-tor-bridge.js` 防 DNS 重绑定与平滑缓存：** 在 `tor` 配置下阻断公共域名返回私有 IP 的二进制响应，并平滑 TTL 刷新节奏。
- [ ] **（`#18` · v3.5.0）端到端加密客户端问候（ECH）与动态 DoH/DoQ 封禁列表：** 完整透传 `HTTPS/SVCB` 记录，并经校验更新 IPv4/IPv6 DoH 阻断列表。
- [ ] **（`#19` · v3.5.0）第二代诱饵 DNS：** 模拟关联的网页 + CDN 会话、昼夜节律分布以及每台主机独立的 CSPRNG 随机种子。

---

## 3. Snort IDS 与下一代 NIDS 方向（`area:snort-ids`）

- [ ] **（`#20` · v3.1.0）规则扩充 + CI 离线 PCAP 回归套件：** 提供 `strict`/`balanced`/`soc-hunt` 配置档案、ARP/DHCP 欺骗检测，并在不接触真实网络的情况下通过测试 PCAP 实现 100% 自动化触发验证。
- [ ] **（`#23` · v3.1.0）Snort ↔ Fortress XDR ↔ AdGuard 双向联动管线：** 通过 Sysmon ID 3 将每条 `alert.ids` 告警归因至具体 `PID` + 进程 + DNS 历史记录，并在 `ntfy` 推送中附带 XDR 研判结论。
- [ ] **（`#24` · v3.1.0）经由 Tor 的社区规则更新器（ET Open / Community）：** 通过 SOCKS5 下载校验，在临时副本强制执行 `snort.exe -T` 校验，出现异常立即自动回滚。
- [ ] **（`#21` · v4.0.0）向 Snort 3（Win64 Npcap）迁移与共存：** 多线程检测引擎、现代 DNS/TLS 检查器、Lua 脚本支持以及直连 XDR 的 `alert_json` 输出。
- [ ] **（`#22` · v4.0.0）Suricata 7/8（Linux / 网关 / Hyper-V）原生 JA4 与 EVE JSON → XDR：** `AF_PACKET` 抓包、`ja4-fingerprints: yes`、无 SNI TLS 检测规则及 `xdr_suricata_eve.py` 连接器。

---

## 4. 内核加固、反取证与极致隔离方向（`area:kernel-hardening`）

- [ ] **（`#25` · v4.0.0）Windows 过滤平台（WFP `default-deny`）原生内核断网开关：** 可逆子层策略，仅放行回环 `:53`/`:18443`、`tor.exe`/`unbound.exe` 及经过签名的进程白名单。
- [ ] **（`#27` · v4.0.0）匿名授时（经由 Tor 的 NTS / `sdwdate`）、被动 NCSI 与反取证：** 消除明文 NTP（`time.windows.com`）与 NCSI 探测、关闭 `hiberfil.sys`、启用 `ClearPageFileAtShutdown` 并审计 Wi-Fi MAC 随机化。
- [ ] **（`#26` · v5.0.0）Rust Tor 引擎（`Arti` 2.x）+ 原生 `Vanguards` + CGO 加密：** 内存安全后端 `-TorEngine arti`，内置针对入口守卫（Entry Guards）探测的防护。
- [ ] **（`#28` · v5.0.0）类 Whonix Hyper-V 隔离网关 + 纯内存失忆模式（RAM-Only）：** 独立微型网关虚拟机切断 Windows 的物理网络直通路径，并配合加密内存盘实现 SSD/NVMe 零写入。

---

## 5. 供应链、最小权限与可观测性方向（`area:supply-chain`、`area:observability`）

- [ ] **（`#32` · v3.1.0）零遥测本地 Web 仪表盘（`127.0.0.1`）+ Prometheus + `fortress-status.ps1`：** 采用 Bearer 认证的统一可视化控制台（DNS/Tor 延迟、ONNX/LLM/显存指标、杀伤链图谱与 Snort 告警），0 个外部连接。
- [ ] **（`#29` · v4.5.0）`NT SERVICE` 虚拟账号、`AllSigned` 脚本签名（TPM/DPAPI）与 HMAC-SHA256 清单：** 从计划任务中彻底移除 `-ExecutionPolicy Bypass`，防止清单遭恶意重新生成。
- [ ] **（`#30` · v4.5.0）Tor GPG 校验 + Node SHASUMS + CycloneDX SBOM + 可复现构建 + OpenSSF Scorecard ≥ 9.0：** 按位确定性打包，每次发布均附带 SLSA 证明与 SBOM 文件。
- [ ] **（`#31` · v4.5.0）持续模糊测试（DNS / SOCKS5 / XDR API）与 Windows Sandbox（`.wsb`）端到端 CI：** 10,000+ 畸形数据包测试，以及干净的“安装 → 验证 → 卸载”全流程回归。
- [ ] **（`#33` · v4.5.0）Linux 原生对等实现（加固 `systemd` + eBPF/LSM）与 OpenWrt/VLAN 网关：** 按 VLAN（主网、访客、IoT/智能电视）透明劫持 `DNAT :53` 并按 `cgroup`/`UID` 实施隔离。

---

## 出于设计原则明确否决或受限的方案

- **全局盲目封锁 QUIC `443/UDP`：** 会破坏正常的 HTTP/3 与视频通话；目前仅针对已知公共 DoH IP 封锁 `443/UDP` 并封锁 `853/UDP`（DoQ），按进程粒度的精细控制留待 WFP（`#25`）实现。
- **未做隔离即在 Tor 上叠加商用双层 VPN：** 引入中心化第三方与额外延迟，安全性并不优于 3 跳 Tor 电路 + 分片/ODoH。
- **篡改已签名的 Windows 系统 DLL（`ServiceDll` / `ipnathlp.dll.disabled`）：** 出于安全性及 Windows Update 后的稳定性考虑，永久否决。
