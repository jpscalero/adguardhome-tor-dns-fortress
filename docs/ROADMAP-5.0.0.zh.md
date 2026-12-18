# 路线图大师: DNS 2.2.4 → 5.0.

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **指导原则:**没有按日期或化妆品发布任何版本 每一个里程碑都只有**所有**的输出标准具有自动CI和实际的套件(`scripts/test_fortress.ps1`)检查,而不牺牲稳定性或承诺[docs/LIMITS.md](LIMITS.zh.md)的虚假保证.

## 现状(`2.2.4`生产基地)

目前的核心解决了DNS平面,并有经过核实的保证:

-  **装甲DNS(`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1小时内存, `statistics` 24(h) 连接桥梁 `doh-tor-bridge.js` (`User-Agent` 退休 *EDNS0 铺设* RFC 8467 at 128 B, RFC 1929 旋转 `IsolateSOCKSAuth`,初级四极管+云层备份)或 a **Unbound 退休** (`127.0.0.1:5335`,反否认 `private-address:`, `deny-any: yes` 自动防火墙和 Linux 支持 `--unbound-uid`).
-  **Harden监测和秘密**: `CookieAuthentication 1` 在托尔要求(`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`),加密 DPAPI `LocalMachine` 输入 `config/.env` (`protect-env-secrets.ps1`),反通道封锁. DoT `853/TCP` 编辑 `853/UDP`, mDNS `5353` 和 IPS 软件 DoH 输入 `443`, Chrome / 边缘 / 勇敢 / Firefox 无 DoH 或直接WebRTC,投手 不不安全的抬头看 `PATH` 和加硬的容器(`USER tor`, `cap_drop: ALL`, `read_only`).
- **A和一个私人标志**: 由Tor SOCKS5(`AI_USE_TOR=1`, Fault-closed),HMAC(`data/checked_domains.json`),TTL(`data/ai_quarantine.json`,`--list-blocked`,`--unblock`),外部列表治疗器(`audit-filter-lists.ps1`)和诱导生成器与CSPRNG(`crypto.randomInt`)和三角分布进行暂时隔离.
- **来自宿主和无摩擦的IDS** 显示: 2.9.x 鼻涕虫 Win64 被动模式(N)`2.2.3`27条规则 `SnortIDS` 服务, `ntfy` 通过 Tor 、 旋转和重置提醒) 和安装, 单双点击()`2.2.4`, `INSTALAR-TODO.cmd`,官方下载和API AdGuard协助).
- **核实供应链**数字: 全部 GitHub Actions 由不可改变的SHA、SLSA在站台改造时的验证密码所建立, **CodeQL** 联合来文,AST发现 `[switch]` 碰撞、美人鱼验证器和 **28号套房** 检查。

---

## 进化结构约 5.0.0

```mermaid
flowchart LR
    V22["v2.2.4<br/>DNS+Tor+DPAPI+Snort<br/>(Actual)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>Observabilidad Loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + Reproducible +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Paridad Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Cuántico"]
    V35 --> V40["v4.0.0<br/>WFP Kernel Killswitch +<br/>Hora Tor + Anti-Forense"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Pasarela Hyper-V Whonix"]
```

---

## 5.0.0以下版本摘要

| 版本 | 主要支柱 | 关键目标 |
|---|---|---|
| **2.3.0** | 终点 Windows 和可见度,没有遥视墓 | SMHNR, 监控 `hosts` / 代理, causing Portal, Loopback 面板, Pester |
| **2.4.0** | 控制下的供应链和极端试验 | SBOM旋风DX、Scherecard、GPG / SHA 二进制、模糊、沙盒 CI |
| **3.0.0** | Linux / Ruster 均等和最低特权 | `systemd`, VLAN / OpenWrt 单元, `NT SERVICE`, `AllSigned` 账户, HMAC 倍数 |
| **3.5.0** | 重新分配 DNS 和 量子后加密 | 多功能断裂、ODOH RFC 9230、SPKI Pinning、 `X25519MLKEM768`  |
| **4.0.0** | 来自内核(WFP)的杀手和完整的反法医学宿主 | `default-deny`切成内核,小时由Tor / NTS,没有`hiberfil.sys` / NCSI,MAC随机化 |
| **5.0.0** | 最大自动隔间堡垒 | **Arti**(Rust) + `vanguards` 电动机,隔热超V载体型 Whonix, 仅RAM, eBPF Linux, A 100%本地 |

---

## 2.3.0 - 端点 Windows和可见度不包含遥测(小)

关闭Windows本身带给DNS的原生泄漏,并在不发送外遥测的情况下100%地给予本地能见度.

- [ ] ***智能多主机名称解析(SMHNR)*和DNS** 回到`scripts/harden-network-protocols.ps1`: 设置 `DisableSmartNameResolution = 1` 和 `UseDomainNameDevolution = 0` 通过 `-Undo` 实现完全回归,避免在主路径之外静默平行协商,因为它们与Wi-Fi,以太网,VPN或Hyper-V共存.
- [ ] **实时监视反`hosts`劫持,系统代理和防火墙事件**:
  - 检测`%SystemRoot%\System32\drivers\etc\hosts`,`ProxyEnable`,`AutoConfigURL`(PAC)和`WinHttpSettings`的未经授权的修改.
  - 事件日志灯光下标(IDs `4946` / `4947` / `4948` 和服务状态变化),以秒计恢复反逃逸规则,而不是等待守护者10分钟.
- [ ] **临时原因模式(`scripts/captive-portal.ps1 -Minutes 5`)**: 安全暂停,可认证为酒店、机场或列车网络,并按规定时间自动恢复(不可能忘记开放的要塞)和关闭时清除插座/缓存。
- [ ] **无遥测循环监测(`127.0.0.1`独家)**:
  - `scripts/fortress-status.ps1`(`npm run status`): (中文(简体)). 即时摘要 `53` / `5336` / `9050` 秘密状态 DPAPI 配置规则 AI Sentinel最后状态和过滤审计.
  - 本地静态面板 HTML + JSON 和 Prometheus Meter Exporter 可选循环()`METRICS_PORT` 时间 `127.0.0.1`从不接触局域网。
- [ ] **Pester套房+监测** 电源: 自动测试 `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` 和双轨运行 `install_fortress.ps1` 不重复任务和规则。

**输出标准(2.3.0):** SMHNR和`test_fortress.ps1`(**32 / 32**)监测的代理主机/主机,`captive-portal.ps1`通过自动实际关闭测试,小组/Prometheus只在`127.0.0.1`核实,Premer Suite Green在CI(`windows-latest`).

---

## 2.4.0 - 报告的供应链、模糊和实际整合(小)

将原产地的信心从外部二进制扩展至复制和持续的不良测试.

- [ ] **统一密码二进制(`scripts/bootstrap-binaries.ps1`)**下载并检查: 在Tor Project**(Tor Expert Bundle),`SHASUMS256.txt.sig`官方**Node.js**正式进行**GPG标志检查,并为AdGuard Home,Unbound和GoodbyeDPI签署多幅散列/签名(如果任何标志失败,则以失败关闭模式终止).
- [ ] **SBOM 气旋DX + 可还原性**: 生成`fortress-vX.Y.Z.sbom.json` at `release.yml`,将ZIP装入顺序和犬形日期(`SOURCE_DATE_EPOCH`),用于位元`SHA256`监测,并在站点发布SLSA检测器的两种文物.
- [ ] **OpenSSF Scherecard + 承诺并签名** 标签: 将 Scherecard 集成到 CI 中 `>= 8.5` 目标,文档 SSH / GPG 签名流程,维护和保护规则 `main`.
- [ ] **引信 DNS 解析器和击打 RFC 8467**: 自动电池(`fuzz-dns.js`)通过释放数千个变形的DNS包,循环片指针,边框长度和腐败的SOCKS5循环到`doh-tor-bridge.js`.
- [ ] **孤立整合到 Windows Sandbox (`.wsb`) / VM 从 CI + STRIDE 正规** 中:
  - 环境 `.wsb` 整个周期可减少 *安装 → `test_fortress.ps1` → 卸载 → 检查清晰状态*.
  - 更新 [docs/THREAT-MODEL.md](THREAT-MODEL.zh.md) 正规 **硬质/ 林登** 通过将每个威胁直接与套件测试ID连接到矩阵.

**输出标准(2.4.0):**零下载不进行密码检查,DIY可压缩建筑(`zip1.sha256 == zip2.sha256`),`npm run test:fuzz`的Fusing Without Crashes和SBOM在发行版上签名.

---

## 3.0.0 - Linux 实际平等、最低特权和签署守则(主要)

将要塞改造为多系统平台,严格分离特权和本土性能监测.

- [ ] **Linux本土对等(没有多克的`systemd`)**:
  - 哈登服务(`DynamicUser=yes`,`ProtectSystem=strict`,`ProtectHome=yes`,`PrivateTmp=yes`,`NoNewPrivileges=yes`,`SystemCallFilter=@system-service`)为`fortress-doh-bridge`,`fortress-watchdog`,`fortress-failsafe`,`fortress-ai-guard`和`fortress-decoy`.
  - `systemd-resolved`(`DNSStubListener=no`)本土支持和与`scripts/linux/nftables-fortress.sh`(`--tor-uid`和`--unbound-uid`)的自动融合.
- [ ] **配置网关 LAN / OpenWrit / Raspberry Pi**:
  - 作为本地 DNS 周边网络防火墙的退休: 透明捕获(`DNAT`端口`53`到网关的AdGuard Home)由VLAN(主,客,Iot / Smart TV)阻止闭合设备使用自己的DNS.
- [ ] **Windows中的虚拟服务账户 (`NT SERVICE\...`)**数字: 删除 DoH暗算和警戒AI桥 `SYSTEM` 或交互式用户使用最小特权服务账户,且ACL只能访问 `data\` / `logs\`.
- [ ] **执行 `AllSigned` + 签署 HMAC-DPAP**:
  - 安全本地签名证书(`New-FortressSigningCert`)生成器使用受DPAPI /TPM非出口保护的私钥,在显示中签下所有`.ps1`,并在所有预定任务中用`-ExecutionPolicy AllSigned`取代`-ExecutionPolicy Bypass`.
  - 用**HMAC-SHA256**的经认证的倍数取代平坦的`fortress.manifest.json`,该倍数在本地仓库DPAPI / LSA的保护下,防止恶意软件在更改脚本后重现倍数.
- [ ] **统一V3合同**: `fortress.config.json` 可报告计划/延长版本之间的自动迁移计划,不失去规则和秘密。

**输出标准(3.0.0):** 没有辅助进程作为`SYSTEM`运行,不需要,Windows计划任务下的零未签名脚本,功能等同在Ubuntu / Debian / OpenWrit中验证,并测试从`2.x`自动迁移.

---

## 3.5.0 - 重新分配的DNS 异氮化物、ODOH和量子后加密(小型)

从上游消除独特的观测点,保护DoH会话免受未来量子捕捉和破解的影响.

- [ ] **共享多决定论多解析**数字: 通过使用按供应商细分的Tor电路,将每个域一致地重新使用含盐的HMAC到独立管辖区(Quad9、Mullvad、DNS.SB、Wikimedia、AdGuard和LibreDNS)的旋转解析剂组中,以便 **将没有唯一的** 解析以构建您的所有协商。
- [ ] **关闭的DoH(OdoH - RFC 9230)以上Tor**: `doh-tor-bridge.js`支持端到端的HpKE加密通过不同OdoH中继器的目标(放轻松看到输出的Tor电路但不咨询它们) 目标表示咨询,但不知道入口中继器和您的电路.
- [ ] **Pinning SPKI 密码学 + 量子后 TLS(`X25519MLKEM768`)** 谈判:
  - 填充每张的SPKI SHA-256(主+备份)指纹 DoH / ODOH 上游以中和故障的 CA 和节点.
  - 要求当节点/OpenSSL版本支持它以击败*模式"现在的harvel,稍后的解密"*时,立即进行量子后混合交换.
- [ ] **在 DoH + 缓存桥上重新绑定保护,并预设了** 吉特:
  - 分析`tor`剖面下对`doh-tor-bridge.js`的每一个二进制响应,排除私人图片(`RFC1918`,`127.0.0.0/8`,`169.254.0.0/16`,`::1`,`fc00::/7`)返回公共领域.
  - 在桥面上添加软化的光缓存层,以避免过滤到上游分辨率,即乐观缓存的精确TTL cardency.
- [ ] 第2代的**Realist DNS DIY 来自**: 按时间范围划分的活动模型(Night Rest vs. Day Farms),相关序列(*网站+实际CDN+*子资源)和持续机器加密种子,以去除堡垒用户共享的指纹.

**输出标准(3.5.0):**单元测试 RFC 9230 (OdoH) + SPKI pinning 负(更改的证明拒绝),在DoH桥和多供应商进行验证的反螺旋,没有独特的置信点.

---

## 4.0.0 - 由Kernel(粮食计划署)隔离网络,安全时间和防法时间(主要)

在Windows内核内保护整个环绕DNS的网络平面,并移除二次泄漏和法证轨道通道.

- [ ] **Killswitch 本地到Kernel Windows过滤平台(WFP)**:
  - 可选和可逆的内核/粮食计划署模块,配有政策**`default-deny` Retiring**: 屏蔽所有回路的流量,但 `tor.exe`(或 `Unbound` 明文 `privacy`), 端口回路 `53` 和严格的签名或授权应用程序列表。
  - 它防止浏览器,遥测或恶意软件使用文字图片,嵌入式代理或 DoH 在非标准港口,不经过允许的隧道。
- [ ] **未知未拆卸小时(`sdwdate` / NTS 以上 Tor)**:
  - 恢复与`time.windows.com`的清晰协商,并使用具有独立Tor电路的中式`Date` HTTPS头码或使用**NTS(网络时间安全)**通过授权的路由同步时钟(Tor和TLS / DNSSEC的关键).
- [ ] **网络音效清除(`NCSI`)和完全反法紧凑的**:
  - 过 **视窗 NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`)到被动或本地验证器,以使Windows在上传浏览器前不会过滤每条Wi-Fi / 有线连接.
  - 解除休眠(`powercfg /hibernate off` - >移除带有查询日志的内存变为RAM的`hiberfil.sys`),激活`ClearPageFileAtShutdown = 1`,BitLocker加密与TPM + pIN保护器进行验证,并通过网络Wi-Fi**在套件中检查**Mac随机化.
- [ ] **Granular Control WebRTC / QUIC / HTTP3和可选本地TLS**:
  - STUN / TURN 快捷键和 QUIC UDP / 443 可以通过浏览器/进程配置,不中断授权的视频通话以及端点 DNS-upper-TLS(`853`) / DNS-upper HTTPS (英语:`443`),具有移动应用程序或局域网浏览器的可选本地CA.

**输出标准(4.0.0):**在物理适配器(`pcap` / 网络监视器)中捕获的软件包显示,与活跃的WFP一起,零清晰的DNS,NTP和NCSI外舱. 反法医学审计,不将`hiberfil.sys`和RAM泄露到盘片上。

---

## 5.0.0 - 最大自主堡垒: 阿尔蒂(Rust)、先锋和超V通道

建筑制作旨在抵制甚至主机系统用户空间中包含内存安全,物理/虚拟分割和完全无云自主的约定.

- [ ] **Rust(`Arti`)的现代测试引擎+`vanguards`**保护:
  - 从`tor.exe`(C)到**Arti**的模块化迁移(在Rust内存安全从Tor项目中正式实施),对流/应用电路进行本土隔离,`vanguards`层保护不受监控和Sybil临时攻击.
- [ ] **比较通过超V / WSL2 样式 Whonix (`Fortress-Gateway VM`)**:
  - 自动显示带有 Tor / Arti + `nftables` + AdGuard Home 和 DoH / OdoH 桥的专用 Linux 桨.
  - Windows工作机只连接一个内部虚拟开关,没有直接链接门到物理路由器: 尽管一个承诺攻击者或浏览器在Windows上会错过本地规则, **物理上没有VM Tor以外的互联网路径** 网关.
- [ ] **忘恩负义的RAM-仅(`Amnesic Profile`)**简介:
  - (cachés, `checked_domains`, `ai_quarantine`,活配置,ephemer日志)进入临时加密的内存体积 **SSD / NVMe 的零纹理** 关闭电脑时 密码学会破坏电源
- [ ] **在Linux和当地的A Rye(零云)隔离 eBPF / LSM**:
  - 在Linux语中, `eBPF` 过滤器通过 *c 组/ UID* 预防 dNS / DoH / ICMP的隐蔽渗透,即使是被操纵的二进制.
  - DGA和C2信标检测引擎基于量化的局部推论(ONNX / Olama roback, < 300 MB RAM)和entropy / n-gms 比率,不向机外发送任何元数据或散列.
- [ ] **全面认证v 5.0(60+检查和独立审计)**:
  - 全面现场监测套件,涵盖超V隔离、粮食署内核政策、Arti / vangardes、OdoH、SPKI pinning、MAC旋转、匿名时间、光盘和HMAC-全签名完整性。

**产出标准(5.0.0):** 从非特权用户流程和Hyper-V + WFP隔间cero-disc内存下专用浏览器中以失忆测试模式进行的可减少旁路阻力演示; 0 明确支出和所需的云依赖套房 **60 / 60** 绿色与Windows和Linux。

---

## 评价并拒绝(或按设计列出)

- **将QUIC(`443/UDP`)封锁在全球,不分过程/IP**: 贬低YouTube,HTTP / 3和合法视频通话. 在`2.2.x`中,我们封锁了**`443/UDP`,只拍到DoH公共信息**和`853/UDP`(DOQ)通过申请选择的监控到达`4.0.0`.
- **双商用VPN在Tor上没有**车厢: 在三叶Tor电路上增加耐久性和中心置信度表面,而不提高匿名性.
- **系统保护的处理 DLL(`ServiceDll` / `ipnathlp.dll.disabled`)**数字: 它违反 [SECURITY.md](../SECURITY.zh.md)'原理和导致Windows Update后断裂. 该 `53` 港口仲裁完全通过本土配置进行(`IcsDnsEnabled = 0`)或WFP/Hyper-V区划。
