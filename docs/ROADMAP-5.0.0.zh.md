# 主路线图：DNS Fortress 2.2.1 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **核心原则：** 任何版本均不按日历日期或表面修饰发布；只有在**每一项**退出标准都通过自动化 CI 验证以及 `scripts/test_fortress.ps1` 中的真实检查，且不牺牲稳定性或夸大 [docs/LIMITS.en.md](LIMITS.zh.md) 中记录的保证时，里程碑才会推进。

## 当前基线（生产环境中的 `2.2.1`）

当前核心已经为 DNS 平面提供经验证的保护保证：

- **加固的 DNS 管道（`tor` / `speed` / `censorship` / `privacy`）**：AdGuard Home（`hostsfile_enabled: false`、`handle_ddr: false`、仅驻留 RAM 的 1 小时 `querylog`、24 小时 `statistics`）连接至 `doh-tor-bridge.js`（无静态 `User-Agent`、128 B RFC 8467 EDNS0 填充、RFC 1929 `IsolateSOCKSAuth` 凭据轮换、Quad9 主用 + Cloudflare 备用），或连接至**自建递归 Unbound**（`127.0.0.1:5335`、`private-address:` 抗重绑定、`deny-any: yes`、配置文件感知的防火墙同步及 Linux `--unbound-uid`）。
- **受保护的控制面与机密信息**：Tor `ControlPort 9051` 强制启用 `CookieAuthentication 1`（`NumEntryGuards 1`、`MaxCircuitDirtiness 600`）、针对 `config/.env` 的 Windows DPAPI `LocalMachine` 加密（`protect-env-secrets.ps1`）、DoT `853/TCP` 与 DoQ `853/UDP` 及 mDNS `5353` 与 `443` 端口已知公共 DoH IP 的出站阻断、Chrome/Edge/Brave/Firefox 反 DoH 与 WebRTC 策略、防 PATH 劫持的启动器，以及加固的 Docker 容器（`USER tor`、`cap_drop: ALL`、`read_only`）。
- **隐私保护的 AI 哨兵与诱饵流量**：Gemini API 调用通过 Tor SOCKS5 隧道传输（`AI_USE_TOR=1`，故障关闭）、仅存储 HMAC 的域名缓存（`data/checked_domains.json`）、受 TTL 限制的隔离区（`data/ai_quarantine.json`、`--list-blocked`、`--unblock`）、外部过滤列表审计器（`audit-filter-lists.ps1`），以及基于 CSPRNG（`crypto.randomInt`）的三角分布抖动诱饵流量生成器。
- **已验证的供应链**：所有 GitHub Actions 均按不可变提交 SHA 固定版本、发布产物附带 SLSA Provenance 加密证明、**CodeQL** JS 扫描、AST `[switch]` 冲突检查器、Mermaid CI 验证器以及 **28 项检查**测试套件。

---

## 面向 5.0.0 的演进架构

```mermaid
flowchart LR
    V22["v2.2.1<br/>DNS+Tor+DPAPI 核心<br/>（当前）"] --> V23["v2.3.0<br/>Windows 端点 +<br/>回环可观测性"]
    V23 --> V24["v2.4.0<br/>已验证供应链 +<br/>沙盒 CI + 模糊测试"]
    V24 --> V30["v3.0.0<br/>Linux systemd 对等 +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>多 DoH 分片 +<br/>ODoH + 后量子加密"]
    V35 --> V40["v4.0.0<br/>WFP 内核级断路开关 +<br/>Tor 时间 + 反取证"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Hyper-V Whonix 网关"]
```

---

## 通往 5.0.0 的版本摘要

| 版本 | 核心支柱 | 关键目标 |
|---|---|---|
| **2.3.0** | Windows 端点加固与无遥测可见性 | 阻断 SMHNR、`hosts`/代理/防火墙事件监控、强制门户模式、回环仪表板、Pester |
| **2.4.0** | 已验证供应链与对抗性测试 | CycloneDX SBOM、OpenSSF Scorecard、GPG/SHA 二进制验证、DNS 模糊测试、沙盒 CI |
| **3.0.0** | 原生 Linux/路由器对等与最小权限 | `systemd` 单元、OpenWrt/VLAN 网关、`NT SERVICE` 账户、`AllSigned`、HMAC 清单 |
| **3.5.0** | 分布式 DNS 匿名性与后量子加密 | 多解析器分片、ODoH RFC 9230、SPKI 固定、`X25519MLKEM768` |
| **4.0.0** | 内核级断路开关（WFP）与全面主机反取证 | 内核 `default-deny` 出站、Tor/NTS 时间同步、无 `hiberfil.sys`/NCSI、MAC 随机化 |
| **5.0.0** | 终极自主隔离堡垒 | **Arti**（Rust）+ `vanguards`、Hyper-V Whonix 风格 Tor 网关虚拟机、纯 RAM 失忆模式、Linux eBPF、100% 本地 AI |

---

## 2.3.0 — Windows 端点加固与无遥测可观测性（次版本）

封堵 DNS 层周围的原生 Windows 泄漏，并在无任何出站遥测的前提下提供 100% 本地可见性。

- [ ] **在 `scripts/harden-network-protocols.ps1` 中禁用 Windows *智能多宿主名称解析（SMHNR）* 与 DNS 退化**：强制设置 `DisableSmartNameResolution = 1` 和 `UseDomainNameDevolution = 0`，并提供完整的 `-Undo` 回滚，阻止跨 Wi-Fi/以太网/VPN/Hyper-V 适配器的并行带外查询。
- [ ] **针对 `hosts`、系统代理/PAC 与实时防火墙事件的防劫持监控**：
  - 监控 `%SystemRoot%\System32\drivers\etc\hosts`、`ProxyEnable`、`AutoConfigURL`（PAC）和 `WinHttpSettings`，防范 AdGuard Home 之外的静默篡改。
  - 事件日志订阅器（`4946`/`4947`/`4948` 及服务状态事件）可在数秒内恢复防泄漏控制，而无需等待长达 10 分钟的守护任务轮询。
- [ ] **定时强制门户模式（`scripts/captive-portal.ps1 -Minutes 5`）**：在酒店/机场 Wi-Fi 登录时提供安全的临时旁路，配有强制硬性自动锁定计时器（绝不会因遗忘而保持开启），并在重新布防时执行干净的套接字/缓存刷新。
- [ ] **仅限回环的可观测性（严格绑定 `127.0.0.1`）**：
  - `scripts/fortress-status.ps1`（`npm run status`）：即时查看 `53`/`5336`/`9050` 延迟、DPAPI 机密状态、配置文件防火墙状态、AI 隔离区摘要与过滤列表审计。
  - 静态 HTML+JSON 仪表板及可选的 Prometheus 回环导出器（`METRICS_PORT` 严格绑定到 `127.0.0.1`）。
- [ ] **Pester 测试套件与安装程序幂等性**：针对 `failsafe-dns.ps1`、`protect-env-secrets.ps1`、`apply-dns-profile.ps1`（`tor`/`privacy`）、`-DryRun` 的自动化 CI 测试，以及连续运行两次 `install_fortress.ps1` 以验证零重复任务/规则。

**退出标准（2.3.0）：** SMHNR 与代理/hosts 在 `test_fortress.ps1`（**32/32**）中通过验证，`captive-portal.ps1` 自动重新布防完成测试，仪表板/指标仅绑定到 `127.0.0.1`，且 Pester 测试套件在 CI（`windows-latest`）上全部通过。

---

## 2.4.0 — 已验证供应链、模糊测试与沙盒集成（次版本）

通过确定性打包与持续对抗性模糊测试，将来源信任延伸至第三方二进制文件。

- [ ] **加密二进制引导程序（`scripts/bootstrap-binaries.ps1`）**：自动化的 **Tor Project GPG 签名**校验（Tor Expert Bundle）、**Node.js `SHASUMS256.txt.sig`** 验证，以及针对 AdGuard Home、Unbound 和 GoodbyeDPI 的固定签名摘要校验（任何不匹配均故障关闭）。
- [ ] **CycloneDX SBOM + 确定性可复现构建**：在 `release.yml` 中生成 `fortress-vX.Y.Z.sbom.json`，使用标准化时间戳（`SOURCE_DATE_EPOCH`）和规范排序构建确定性 ZIP 归档文件，并连同 SLSA Provenance 证明一同发布。
- [ ] **OpenSSF Scorecard + 已签名提交/标签**：在 CI 中集成 Scorecard（目标 `>= 8.5`），强制执行已签名 Git 标签/提交工作流和受保护的 `main` 分支规则。
- [ ] **DNS 解析器与 RFC 8467 填充模糊测试器**：持续模糊测试套件（`fuzz-dns.js`）使用畸形 DNS 报头、循环压缩指针、边界长度和损坏的 SOCKS5 帧对 `doh-tor-bridge.js` 进行高强度测试。
- [ ] **Windows Sandbox（`.wsb`）/ CI 虚拟机端到端集成 + 形式化 STRIDE/LINDDUN**：
  - 可复现的 `.wsb` 沙盒执行 *安装 → `test_fortress.ps1` → 卸载 → 清洁状态检查*。
  - 使用形式化的 **STRIDE / LINDDUN** 矩阵升级 [docs/THREAT-MODEL.en.md](THREAT-MODEL.zh.md)，将每项威胁链接至其自动化检查 ID。

**退出标准（2.4.0）：** 零未验证的二进制文件下载，CI 中验证可复现 ZIP（`zip1.sha256 == zip2.sha256`），`npm run test:fuzz` 无崩溃，且已签名的 SBOM 随 Releases 一同发布。

---

## 3.0.0 — 原生 Linux 对等、最小权限与代码签名（主版本）

将堡垒演进为多操作系统平台，具备严格的权限分离与强制脚本执行签名。

- [ ] **原生 Linux 对等（`systemd`，无需 Docker）**：
  - 为 `fortress-doh-bridge`、`fortress-watchdog`、`fortress-failsafe`、`fortress-ai-guard` 和 `fortress-decoy` 提供沙盒化单元（`DynamicUser=yes`、`ProtectSystem=strict`、`ProtectHome=yes`、`PrivateTmp=yes`、`NoNewPrivileges=yes`、`SystemCallFilter=@system-service`）。
  - 原生 `systemd-resolved` 仲裁（`DNSStubListener=no`），并与 `scripts/linux/nftables-fortress.sh`（`--tor-uid` 与 `--unbound-uid`）紧密集成。
- [ ] **局域网网关 / OpenWrt / Raspberry Pi 配置文件**：
  - 面向家庭/办公网络的边缘 DNS 防火墙部署：跨访客/物联网/主 VLAN 在 `53` 端口执行透明 `DNAT`，使封闭设备（智能电视、手机、游戏机）无法绕过过滤。
- [ ] **Windows 虚拟服务账户（`NT SERVICE\...`）**：将 DoH 桥接器、诱饵流量与 AI 哨兵从 `SYSTEM`/交互式用户令牌移出，转入作用域严格受限的服务 SID，并对 `data\` 和 `logs\` 施加最小权限 ACL。
- [ ] **`AllSigned` 执行策略 + HMAC-DPAPI 签名清单**：
  - 本地代码签名证书配置（`New-FortressSigningCert`，使用不可导出的 DPAPI/TPM 私钥），用于签名已部署的 `.ps1` 文件，并在所有计划任务中用 `-ExecutionPolicy AllSigned` 替代 `-ExecutionPolicy Bypass`。
  - 使用**受 DPAPI 保护的 HMAC-SHA256** 密钥验证 `fortress.manifest.json`，使机会主义管理员进程也无法在不被发现的情况下重新计算被篡改脚本的哈希。
- [ ] **统一的声明式 v3 架构**：版本化的 `fortress.config.json` 契约，支持跨 Windows 与 Linux 的无损升级。

**退出标准（3.0.0）：** 辅助守护进程绝不在非必要情况下以 `SYSTEM` 运行，Windows 任务计划程序中零未签名 `.ps1` 任务，已验证 Linux/OpenWrt 部署，以及从 `2.x` 的无损迁移。

---

## 3.5.0 — 分布式 DNS 匿名性、ODoH 与后量子加密（次版本）

消除任何单一上游观察者，并保护 DoH 会话免受未来量子解密攻击。

- [ ] **确定性多解析器分片**：通过加盐 HMAC 将域名一致地分区到多个独立司法管辖区（瑞士 Quad9、瑞典 Mullvad、德国 DNS.SB、Wikimedia、AdGuard、LibreDNS），并经由互不相交的 Tor 电路传输，使**没有任何单一 DoH 提供商**能够看到完整的浏览画像。
- [ ] **基于 Tor 的 Oblivious DoH（ODoH — RFC 9230）**：在 `doh-tor-bridge.js` 内部对 DNS 查询进行 HPKE 端到端加密，并经由独立的 ODoH 中继与目标服务器路由（中继仅看到 Tor 出口而看不到查询内容；目标服务器仅看到查询内容而无来源/电路关联）。
- [ ] **SPKI 加密固定 + 后量子混合 TLS（`X25519MLKEM768`）**：
  - 为每个上游固定主用 + 备用 SHA-256 SPKI 哈希，以阻止流氓 CA 或受控的 Tor 出口节点。
  - 在 Node/OpenSSL 支持的任何环境下优先采用混合后量子密钥交换，抵御*“先窃取、后解密”*攻击。
- [ ] **桥接器级抗重绑定 + 抖动解耦的 TTL 缓存**：即使在 `tor` 模式下也丢弃为公共域名返回的 RFC1918/ULA 私有 IP，并在桥接层平滑乐观缓存刷新时序。
- [ ] **第二代逼真诱饵流量**：昼夜活动曲线、逼真突发流量（*页面域名 + 真实 CDN 子资源*），以及每次安装的加密 PRNG 种子设定，使每个堡垒节点发出独特的流量特征。

**退出标准（3.5.0）：** 自动化 RFC 9230 ODoH 与负向 SPKI 固定测试通过，桥接器抗重绑定经验证，且多提供商分片实现零单提供商可见性。

---

## 4.0.0 — 内核级网络隔离（WFP）、Tor 时间与反取证（主版本）

在 Windows 内核内部锁定整个网络栈，并封堵侧信道与取证持久化向量。

- [ ] **内核级 Windows 筛选平台（WFP）断路开关**：
  - 可逆的选择启用 WFP **`default-deny` 出站策略**：丢弃除 `tor.exe`（或 `privacy` 模式下显式限定作用域的 `Unbound`）、回环 DNS（`53`）以及已签名应用显式白名单之外的所有非回环出站流量。
  - 防止浏览器、遥测组件或恶意软件通过字面 IP、嵌入式代理或非标准 DoH 端口逃逸。
- [ ] **无泄漏匿名时钟同步（基于 Tor 的 `sdwdate` / NTS）**：
  - 禁用明文 `time.windows.com` 同步，转而从互不相交的 Tor 电路获取的 HTTPS `Date` 标头中位数或经过身份验证的**网络时间安全（NTS）**派生可信时间（对 Tor/TLS/DNSSEC 至关重要）。
- [ ] **NCSI 遥测抑制与全面主机反取证**：
  - 将 Windows **NCSI** 探测（`msftconnecttest.com`）切换至被动/本地模式，使适配器在连接时绝不发出信标。
  - 禁用休眠（`hiberfil.sys` 包含含内存 querylog 在内的 RAM 快照），启用 `ClearPageFileAtShutdown = 1`，验证 BitLocker TPM+PIN 状态，并在测试套件中验证按 SSID 划分的 **Wi-Fi MAC 随机化**。
- [ ] **每进程 WebRTC / QUIC 控制与可选内部 DoT/DoH 服务器**：细粒度 WebRTC/QUIC 防泄漏保护，以及可选的由本地 CA 签名的 DoT（`853`）/ DoH（`443`）端点，供现代局域网移动客户端使用。

**退出标准（4.0.0）：** 物理网卡上的数据包捕获证明在启用 WFP 时 Tor 之外零明文 DNS、NTP 或 NCSI 帧；已验证不存在 `hiberfil.sys` 及磁盘取证残留。

---

## 5.0.0 — 终极自主堡垒：Arti (Rust)、Vanguards 与 Whonix 风格 Hyper-V 网关（主版本）

架构集大成之作，旨在即使宿主机工作站发生用户态沦陷时仍能稳健防御，结合了内存安全、物理/虚拟隔离与零云端自主性。

- [ ] **下一代 Rust Tor 引擎（`Arti`）+ `vanguards`**：
  - 从 C 语言 `tor.exe` 模块化迁移至 Tor Project 内存安全的 Rust **Arti** 守护进程，具备原生流隔离及 `vanguards` 电路层防御，抵御入口节点发现与时序女巫攻击。
- [ ] **隔离式 Hyper-V / WSL2 Tor 网关（`Fortress-Gateway VM`，Whonix 模型）**：
  - 自动化微型虚拟机 Linux 网关，隔离运行 Tor/Arti + `nftables` + AdGuard Home + DoH/ODoH 桥接器。
  - Windows 工作站仅连接至内部虚拟交换机，**没有通往互联网的物理网卡路由**：即使恶意软件或被攻陷的浏览器绕过了本地 Windows 控制，它在物理层面也缺乏任何绕过 Tor 网关虚拟机的网络路径。
- [ ] **临时纯 RAM 失忆配置文件（`Amnesic Profile`）**：
  - 将缓存、`checked_domains`、`ai_quarantine`、运行时配置和日志完全运行在加密 RAMDisk 卷中，实现**零 SSD/NVMe 写入**并在关机时对加密密钥执行归零擦除。
- [ ] **Linux eBPF / LSM 强制执行 + 零云端本地 AI 哨兵**：
  - 内核 `eBPF` 按 cgroup/UID 过滤，即使在用户二进制文件被攻陷时也能在 Linux 上阻断隐蔽的 DNS/DoH/ICMP 数据外泄。
  - 完全离线的 DGA 与 C2 信标检测引擎，运行量化本地推理（ONNX / 回环 Ollama < 300 MB RAM），零外部元数据或哈希传输。
- [ ] **全面 v5.0 认证套件（60+ 项检查 + 外部审计）**：
  - 端到端实时审计，涵盖 Hyper-V 隔离、WFP 内核策略、Arti/vanguards、ODoH、SPKI 固定、MAC 随机化、Tor 时间同步、零磁盘写入及 `AllSigned` + HMAC 完整性。

**退出标准（5.0.0）：** 在 Hyper-V + WFP 隔离下针对非特权主机进程与被攻陷浏览器的可复现抗绕过能力；失忆模式下零磁盘写入验证；零外部明文或强制云端调用；跨 Windows 与 Linux 的 **60/60** 测试套件全部通过。

---

## 已评估并拒绝（或严格限定范围）的构想

- **无条件全局阻断 `443/UDP`（所有 QUIC）**：会破坏 YouTube、HTTP/3 和正常的视频会议。自 `2.2.x` 起，**`443/UDP` 仅严格针对已知公共 DoH IP 进行阻断**，同时阻断 `853/UDP`（DoQ）；按应用划分的 QUIC 策略将在 `4.0.0` 中落地。
- **未经隔离的 Tor 叠加双重商业 VPN**：会增加延迟并引入集中化信任节点，而不会在 3 跳 Tor 电路基础上提升匿名性。
- **修改受保护的 Windows 系统 DLL 映射（`ServiceDll` / `ipnathlp.dll.disabled`）**：违反 [SECURITY.en.md](../SECURITY.en.md) 且会在 Windows 更新后失效。`53` 端口仲裁严格使用原生 `SharedAccess` DNS 设置（`IcsDnsEnabled = 0`）或 WFP/Hyper-V 隔离。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
