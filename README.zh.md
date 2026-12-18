# 🛡️ AdGuard Home + Tor DNS 隐私堡垒

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **以:** 如果你的第一次,请使用 [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)数字: 下载 AdGuard Home、 托尔和 GoodbyeDPI 使用 SHA-256 检查,创建您的面板用户而不在命令行中显示密码,并在单步中应用要塞. 指南: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.zh.md).

> **目前版本:2.2.10** - 审计终结:纠正 `asistente-adguard.ps1` (小组密码在 `PANEL-CREDENCIALES.txt` 现在从记忆中可以清楚看到 `icacls`),验证时间文件的ACL `.curlcfg` 页:1 `snort-notify.ps1` 实际特别服务指数 `S-1-5-32-544` 和 `S-1-5-18` / `S-1-5-19`)并排除 `node_modules` / `dist` 输入 `lint:ps` 和 SSA 中,添加交互式暂停 `test_fortress.ps1` 哈顿 `check-i18n.py` 并充分翻译文档和维基文库 **12种语言** 维护 2.2.9(通知失败,安装器SHA-256 / Authenticode 容忍,55条规则 和哑巴Snort。

> [!IMPORTANT]
> **二独立释.** DNS(AdGuard Home +托尔+ Unbound + GoodbyeDPI)在本寄存器中发表。 **鼻音标识** 拥有自己的存储和发布库: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)。 。 。 。 Snort 操作 **仅限** (自主,无AdGuard / Tor). GoodbyeDPI)或(或) **与堡垒** (与 ntfy (通过Tor)。 模式被自动检测. 在这里,Snort仍然与 `INSTALAR-TODO.cmd` 并发行了Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Windows 11/10的最大隐私和反审查架构:**
> 本地 DNS 服务器 **AdGuard Home** 超装甲,100%通过 **托尔 SOCKS5** 与逃避 **GoodbyeDPI** 监视器 **实时**, **海水** 和 **可自动修复的表狗**.

> [!TIP]
> 🔰 **你从来没有使用过 GitHub 或 PowerShell?**
>
> 遵循**[简易安装指南为初学者](docs/INSTALACION-FACIL.zh.md)**.
> 下载 ZIP, 在任何地方取消购买并双击
> `INSTALAR-TODO.cmd`. (中文(简体)). 下载 AdGuard Home, Tor 和 GoodbyeDPI, 创建您的用户
> 来自面板,让一切正常运行。 斯诺特可选. 没必要知道
> 程序。

---

## 🏛️ 结构图

> 📖 *详细威胁模型和正式安保设计请与 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.zh.md) 和 [维基官方](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Host Local (Windows 11)"]
        Browser["🌐 Navegador (Brave / Chrome / Firefox)"]
        Decoy["🎲 Decoy DNS Noise (decoy_dns.js)"]
        Apps["📦 Aplicaciones del Sistema"]
        
        Browser -->|Petición DNS UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Tráfico Señuelo Jitter| AGH
        Apps -->|Petición DNS UDP 0ms| AGH

        subgraph LocalDefense ["🧠 Módulos de Defensa Local"]
            Centinela["🤖 Centinela AI (ai_dns_guard.js)<br/>• Análisis de Entropía DGA<br/>• Detección de Beacons C2"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Escaneos Nmap, SSH, RDP<br/>• Fugas DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Self-Healing Watchdog (watchdog.ps1)<br/>• Supervisión de Servicios y SnortIDS<br/>• Arbitraje Puerto 53"]
            Cache["⚡ RAM Optimistic Cache (32MB / 100k+ dominios)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Supervisa y Repara| AGH
        Watchdog -.->|Supervisa y Repara| TorProxy
        Watchdog -.->|Supervisa y Repara| GDPI
        Watchdog -.->|Supervisa y Repara| Snort
        Snort -->|Alertas DPAPI vía SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Capa Anti-Inspección (GoodbyeDPI)"]
        GDPI["⚡ WinDivert Driver<br/>• TCP Segmentation<br/>• Fake Host Header<br/>• SNI Obfuscation"]
    end

    subgraph AnonymityLayer ["🧅 Capa de Anonimización (Tor)"]
        DoHBridge["🔌 Puente DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Tor Service (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 Tor DNS Resolver (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Red Externa (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primario + Cloudflare respaldo vía Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare fallback)<br/>• EDNS0 Padding + DNSSEC validado"]
        OnionNet["🧅 Red Tor (.onion Hidden Services)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Consultas .onion| OnionDNS
    TorProxy -->|Túnel 3 Saltos Cifrados| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ 主要特征

| 模块 | 职能和福利 |
| :--- | :--- |
| **🧅隧道 Tor SOCKS5综合** | AdGuard Home不与互联网对话: 使用Tor `127.0.0.1:5350`的DNSPort(推荐)或`127.0.0.1:5336`局部桥作为上游. 你的IPA没有看到域或解析器. |
| **📈 实时分析器** | `fortress-analyzer.ps1`检查每分钟的服务,DNS UDP / TCP,Tor,适配器,反逃逸规则,CPU /RAM / 盘和直接泄漏. 改革服务,DNS,防火墙以及两个bugs Reboot AdGuard之后的上游. `data/analyzer-state.json`现状和`data/analyzer-events.jsonl`事件. |
| **🌍 DoH 使用 Tor 的 Quad9 + 云光** | 该桥采用一级四方9(`9.9.9.9` / `149.112.112.112`与Cloudflare后退(`1.1.1.1` / `1.0.0.1`,带有有效的 TLS 证书,添加 *EDNS0 铺设* RFC 8467 并发送 DO 位(可配置于 `DOH_UPSTREAMS`). |
| **⚡** 高速优化卡切 | 32 MB 内存,用于超过10万个域. 经常域以 0 ms 的即时响应, 在背景中刷新而无用户空闲度 。 |
| **🛡️ DPI (GoodbyeDPI)** 官方网站 | 安全级别 分解TCP包 和SNI effusion 以避免政府防火墙, 深刻监测IPS和审查。 |
| **🛠️ 本地解决方案端口 53 Windows 11** | 它包括一个仲裁剧本, 消除劫持 `0.0.0.0:53 UDP` 编辑 `SharedAccess` 服务(ICS / Hyper-V 默认切换). |
| 实时 **🤖 哨兵AI** | 分析直播查询日志的Node.js脚本,计算香农的entropy(DGA恶意软件检测),并监视普通的C2信标. |
| **🎲 座标交通发电机(Decoy)** | 注入统计噪声和随机焦躁的咨询到中立和学术网站以打破浏览习惯的特征. |
| **🐕 观察犬报告** | 监测Tor状况的背景监测服务, AdGuard Home 和 GoodbyeDPI 并用失败自动启动它们。 |
| **🌱 律师(Unbound)** | `privacy`简介: 以本地 DNSSEC 验证方式从根中解析,不向Quad9 / Cloudflare 授权。 没有任何第三方看到协商的模式。 |
| **🔐 防排板** | 一个只读的ACL,自动服务恢复,每5分钟一次的监视狗,每10分钟一次的监视和SHA256的脚本标记. |
| **🕵️ 浏览器隐私** | Firefox带有统一的指纹(UTC时区,en-US语言)和隔热饼干Chrome / Edge没有第三方饼干或直接WebRTC. |
| **🔗 本地**协议 | 解除LLMNR,NetBIOS关于TCP / IP,WPAD和SMBv1(服务器和客户端),关闭名称中毒和NTLM在局域网的中继. 与`-Undo`可逆转. |
| **🪟 窗口** 编辑配置文件 | 它检测Home, Pro, Education 或 Entertainment, 并且只应用本版支持的硬化,而不突破DNS / Tor核心. |
| **🔎 2.9.x 鼻涕虫 Win64 IDS(可选的)** | 被动网络监控 `C:\Snort` 轨迹 Npcap 与 WinDivert (`scripts/setup-snort.ps1`), **55 本地规则** (`config/local.rules`)并存, 利用 Tor (`scripts/snort-notify.ps1`), 控制台管理器 (`GESTOR_SNORT.cmd`), 1 点击 (`COMPROBAR_SNORT.cmd`) 和 reversion (`revert_snort.ps1`) 推进 `ntfy`的微博. 作为一个独立的项目和发布: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (自治和联合). |

---

## 🪟 编辑 Windows 和 以太网的兼容性

安装器检测实际的系统编辑并调整硬化:

| 编辑 | 简介 | 怎样加入核心 |
|---|---|---|
| **内容** | 基础 | 只是DNS / Tor / 防火墙 / 故障 / 监视狗核心. |
| **Pro** 普罗卡卡卡卡 | 高级 | 防火墙登记册、DNS客户登记册、延时审计(ASR / NP / CAF)、App Control、BitLocker和Hyper-V / Sandbox在读。 |
| **学历** | 学历 | 所有关于Pro加AppLocker,创意卫士和应用程序卫士阅读. |
| **企业** | 企业 | 所有关于教育及`edition-hardening.report.json`综合报告. |

实际版本命令: a 家用计算机不能运行Pro模块,
教育或企业和企业不能管理教育/企业,或
甚至强迫 `-Edition` 用手打人,

**你为以太网和WiFi工作吗?** 对 安装器和失败安全修复
IPv4 请检查url=值 (帮助). `127.0.0.1` 适用于包括WiFi在内的所有带有IP的非loopback适配器,
虚拟和未连接。 IPv6 `::1` 当IPv6堆积为
这个团队被政治禁用
(`DisabledComponents=255`),所以没有IPv6地址可以配置,没有
协议已经泄露了 按端口划分的防火墙块(不是接口)和
AdGuard / Tor 在回转时监听. 检查特殊情况
作为强制您的 DNS, IPv6 仅限网络或封存门户的 VPN 。 矩阵
完成, 检查命令, 这些案例都在
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.zh.md)**和DNS变更
IPv4 / IPv6 时间 **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.zh.md)**.

---

## 🚀 快速部署(1-点击)

> 🔰 **这是你的第一次吗?**使用**[简易安装指南](docs/INSTALACION-FACIL.zh.md)**.
> 下载 ZIP, 在任何地方取消购买并双击
> `INSTALAR-TODO.cmd`. (中文(简体)). 安装者下载AdGuard Home,Tor和GoodbyeDPI,
> 创建您的面板用户并让一切正常运行 。 斯诺特可选.

### 一步安装(建议, Windows)

1. 用 **代码 → 下载 ZIP** 下载寄存器并解购.
2. 双击 `INSTALAR-TODO.cmd` 并接受Windows的通知.
3. 等等,你最后会看到小组 `admin` 用户和文件路径
密码(密码)`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

安装者从官方网页下载程序,完成
API的AdGuard Home助手(没有浏览器),并询问您是否想要Snort.
密码从未写入安装日志 。

### 手工安装(高级)

1. 安装 AdGuard Home 时间 `C:\AdGuardHome` 并创建用户为助手。
2. 位于`C:\Tor`的Unzip Tor和可选的位于`C:\GoodbyeDPI`的GoodbyeDPI.
3. 双击 `INSTALAR.cmd` 并遵守指示。

要检查状态, 请双击 `COMPROBAR.cmd`.
要撤消更改,请双击 `DESINSTALAR.cmd`.

### 要求
1. **Windows 11 或 10(64 位)** 与 PowerShell 5.1或 PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases)在`C:\AdGuardHome`安装或拆解.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/)作为服务安装(`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI)作为服务安装(`service_install_russia_blacklist.cmd`或类似).
5. [Node.js](https://nodejs.org/)(可选但推荐为AI Sentinel和Fancy交通).

### 自动安装

> **在新的**计算机上,使用`INSTALAR.cmd`(或简易指南): 此安装器
> 高级假设 AdGuard Home 已经在其
> 助手,不自行生成密码散列。

打开 PowerShell 控制台作为 **管理员** 运行:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

安装器:
* 解除Windows 11的53号劫持端口。
* 将AdGuard Home完全指派给`127.0.0.1:53`(如果启用IPv6,则指定`::1:53`).
* 复制 `AdGuardHome.template.yaml` 如果不存在先前的配置,则使用屏蔽配置模板。
* 配置所有带有IP到`127.0.0.1`的非loopback适配器,只有在IPv6堆被激活时,才能添加`::1`.
* 检测Windows Home / Pro / Education / Entertainment,并应用允许每期发行的硬化.
* 应用所选的DNS profile(`-Profile tor|speed|censorship|privacy`) `tor`搜索DoH / Tor桥,`privacy`部署经常性的Unbound.
* 统一浏览器的指纹并隔离 cookie(`harden-browser-privacy.ps1`).
* 适合LLMNR,NetBIOS在TCP/IP,WPAD和SMBv1(`harden-network-protocols.ps1`)上.
* Blinta脚本,服务和防排任务(`protect-fortress.ps1`).
* 他每5分钟一次重复一次搜查守望犬,每分钟一次分析师,每10分钟一次监护人.
* 它运行28个检查监测套件(并且可选地将Snort ids与`-IncludeSnort`或`scripts\setup-snort.ps1`融合).

拥有递归性剖面图(可选,建议最大隐私):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

如果您选择, 安装器也会接受 `-Profile tor|speed|privacy|censorship`
`privacy` 无 Unbound、通知和使用 `tor`.

---

## 🧪 监测和诊断

随时检查堡垒是否100%运转:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

预期产出:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

也可在1点击时检查 **Snort IDS**: 双击`COMPROBAR_SNORT.cmd`(或`powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

使用一个制导菜单管理 Snort(状态、警报、规则、配置、核查、服务、旋转、通知、完整性、报告和任务): 双击`GESTOR_SNORT.cmd`(或`powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

要独立核实(不只依靠自己的脚本),没有漏漏,模拟块或误导缓存——针对`8.8.8.8` / `853`的负测试,DNSSEC破解`dnssec-failed.org`,实际IP输出Tor,`alert.ids`直播和SHA-256完整性——,检查[docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.zh.md).

---

## 📈 实时分析器

安装器登记册 `AdGuardHome_Fortress_Analyzer`循环
每一分钟。 分析员检查服务`AdGuardHome`、`tor`和
`GoodbyeDPI`,由UDP和TCP实际的DNS,DNSPort 5350,仅桥5336
如果YAML使用它们,适配器,反放电规则,心跳,CPU,
RAM 和 盘片。 如果失败, 启动服务, 重新应用 `127.0.0.1`,
重新激活规则,如果设定的桥没有回答,而是5350,则改变
上游至`127.0.0.1:5350`. 在两次 DNS 故障后, AdGuard 以
冷却。

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

警报在`data/analyzer-events.jsonl`和`analyzer.log`注册.
可选择(opt-in),您可以通过`ntfy`或Telegram打开外部警告.
细节和边界 [docs/ANALYZER.md](docs/ANALYZER.zh.md).

## 🔎 News from 2.2.4 - 为初学者一步安装

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: 双击下载AdGuard Home,Tor Expert Bundle和GoodbyeDPI的官方页面,完成AdGuard Home的API向导,应用要塞,安装服务并检查结果. 斯诺特是可选的 而且她最后还在想
- **自动下载和证书(`scripts/descargar-componentes.ps1`,`scripts/asistente-adguard.ps1`)**: 下载并删除了单体形式(`-SoloLista`,`-Force`)中的组件,由`/control/install/configure`创建小组的用户和密码,没有浏览器.
- **外部密码** 日志: `instalar-todo.log` 不再包含小组的密码。 仅存于 `C:\AdGuardHome\PANEL-CREDENCIALES.txt` 和 `config\.env`.
- **`LEEME-PRIMERO.txt`** 包件内部有4个安装步骤.

## 🔎 2.2.8新闻 - `test_fortress.ps1` 没有管理员

- **测试自动化(`scripts/test_fortress.ps1`)**: 如果它不是作为管理员运行,它会被重新放入一个带有UAC(`-NoExit`以保留结果)的提升窗口,并以代码1结尾. 如果UAC被取消,请解释如何运行(`COMPROBAR.cmd`或PowerShell担任管理员).
- **没有假的** 权限: 刚才 `C:\AdGuardHome`'" ACL在14,16,20,21和23(21/28)的检查中激起"拒绝访问",即使设备是正确的. 检查16种用途 `$env:FORTRESS_DIR` (默认) `C:\AdGuardHome`和 `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **检查**: `test_fortress.ps1` 28 / 28在高,`integrity-check.ps1 -Verify` 49未修改文件,并重生成复数(`-Create`). 详见`CHANGELOG.md`和`AUDITORIA.md` H8.

## 🔎 2.2.7的消息 - 更强的鼻音和完整的管理器

-  **55项地方规则(`config/local.rules`, `extras/snort/local.rules`)** 数字: 23条新规则(`SID 1000090` – `1000112` 针对SSH/RDP总力,ICMP扫描仪和洪水,远离局域网外,Telnet/FTP/SMB/RDP/VNC/SSDP到互联网,后门/C2端口(C2端口). `1337, 4444, 4445, 6667, 31337`),高 ICMP 过滤,用户代理(`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`)和下载 `.exe` / `.ps1` / `.bat` 由HTTP编辑.
- **减 Faked 阳性**: `HOME_NET`包括当地多播的`224.0.0.0/4`. LAN SSDP/UPnP(`239.255.255.250:1900`)停止标记`1000100`. 所有新的DII按来源(60或120 s)有`event_filter`.
- **鼻音管理器(`GESTOR_SNORT.cmd`,`snort-manager.ps1`)**: 控制台程序有12个选项(状态,警报,规则和SID的搜索,配置,校验,服务,旋转,ntfy通知,完整性,完整报告,任务和详细帮助)和`-Opcion N`直接自动化模式.
- **热查**: `snort -T`有55条规则,实际射击`1000090`,`1000101`,`1000105`和`1000110`,测试经理和`verify_snort.ps1` 28/28.

## 🔎 2.2.3新闻-Snort 2.9.x Win64 本地身份证

- **自动化(`scripts/setup-snort.ps1`,`config/snort.conf.template`,`config/local.rules`)**: Snort 2.9.x在被动模式下将Win64通过**Npcap**(`LoopbackSupport=1`,`checksum_mode: none`)与`WinDivert`(GoodbyeDPI)并存,不干扰端口`53`.
- **27 本地规则(`SID 1000001` – `1000081`)**: 它们检测到被监测域,局域网的CRI pings,Nmap扫描(SYN / FIN / XMAS / NULL / 有效载荷),SSH(`:22`)和RDP(`:3389`),AdGuard外的DNS/DoT /Tor流量mDNS /LLMNR /NBT-NS以及攻击WPAD.
- **持续服务,推动DPAPI / Tor和旋转(`scripts/watchdog.ps1`,`scripts/snort-notify.ps1`,`scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS`服务,在Watchdog进行自动监控,`alert.ids`旋转和`ntfy`信息使用DPAPI密码通过Tor SOCKS5(`127.0.0.1:9050`)使用*的速率限制*和内部IP消毒.
- **1 点击检查并清除版本**: `COMPROBAR_SNORT.cmd`(英语:`verify_snort.ps1`)和`revert_snort.ps1`. [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.zh.md)完整指南.

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ 新型 2.2.0 - 密码学和供应链

- **桥 DoH / Tor 不打印 + *EDNS0铺设* (`scripts/doh-tor-bridge.js`)**: 删除独特的`User-Agent`,以128字节(RFC 8467)填充DNS包,每10分钟与`IsolateSOCKSAuth`旋转SOCKS5电路.
- **控制 `9051`认证(`CookieAuthentication 1`)**: 在`watchdog.ps1`和`tor-bridges.ps1`通过cookie / 密码自动认证时,将本地的非特权查询屏蔽到 Tor。
- **Anti-bypass DoQ(`853/UDP`)和公开的DoH(`443`)**: 在Windows防火墙和`nftables`协调规则(并在紧急情况下被`failsafe-dns.ps1`暂时禁用).
- **`.env` 密件有Windows DPAPI(`scripts/protect-env-secrets.ps1`)**和`ai_dns_guard.js`到双子座协商,由Tor SOCKS5(`AI_USE_TOR=1`,*失败关闭的*)进行.
- **完整性 Authenticode + CI /** 装甲释放: 在关键二进制中签名验证,由不可移动的SHA,**CodeQL** JS和**SLSA 证明**在释放中设定的行动.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ News from 2. 0. 0 - 网络和托尔加载

- **协助Puente Tor(`scripts/tor-bridges.ps1`)**数字: 检测 Tor 块
`ControlPort 9051` (最强移徙与 `-EnsureControl`)或故障
并使用 `snowflake` 或 `obfs4` 验证后
`tor.exe --verify-config`和`.bak-bridges-*`副本. 与`-Undo`可逆转.
- **上游退休(`scripts/rotate-upstream.ps1`)**核实: 测试
分辨率和 DNSSEC (位数) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350`和
`127.0.0.1:5335` 在需求变化之前 `UPSTREAM_ROTATION=1` 时间
`config/.env`(每日任务`AdGuardHome_Fortress_UpstreamRotate` 04: 00), (英语).
有效不变 YAML + `--check-config` 失败时自动重置
在端口53检查后。
- **外部选入(`scripts/fortress-alerts.ps1`)**: 关于 `ntfy` 的通知
(`https://`或`http://127.0.0.1`/`localhost`)或电报(TLS 1.2+)
输油管断了 否则Failsafe陷入紧急情况 只要发送设备,水平,
代码、 设置消息和时间 UTC(绝不是域或查询)
`ALERT_MIN_INTERVAL` 频率。
- **反Linux 与 `nftables` (`scripts/linux/nftables-fortress.sh`)** 泄漏:
`inet fortress` 使用 Tor 数字化 UID (Tor numeric UID)`--tor-uid N`),
`--dry-run`,`--check`(`nft --check -f`),`--apply`,`--remove`和`--status`.

添加到 `config/.env` 的可选密钥(由
不覆盖现有值的安装器: `UPSTREAM_ROTATION`,,,,,,,,,,,,,,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`,`TELEGRAM_CHAT_ID`和`ALERT_MIN_INTERVAL`. 星洲网.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ 已知风险和业务限制

在将堡垒部署到生产环境或日常游戏站之前,要考虑以下技术方面:

1. **影响 GoodbyeDPI / WinDivert 关于安非他明和紧急反应**:
   - GoodbyeDPI使用[WinDivert](https://reqrypt.org/windivert.html)内核级包过滤驱动程序.
   - 一些现代电子游戏反陷阱系统(如. *范达德*, *轻松的反热*, *蝙蝠眼组织*)或企业EDR解决方案可以检测是否存在或注入 WinDivert 软件包作为异常活动或钩线冲突。如果遇到不兼容情况,可以暂停或解开 GoodbyeDPI Tor提供的服务不影响本地 DNS 分辨率。
2. **Tor 的初始 DNS 解析间隔**:
   - DNS协商通过Tor网络的三跃而过,在第一次协商时,在**200 ms和800 ms的**之间经历了典型的空隙(cache miss).
   - 尽管如此,与 **RAM的卡切乐观主义者** (32 MB / 100 000 + logs),共同域后协商在 **0分钟**,在背景中刷新而不惩罚用户的浏览体验.
3. **高风险TLDS(`.zip`,`.mov`等)**预防性封锁:
   - 使用 TLDS 的默认配置块域, 经常与 phying 和 文件扩展 suplanting 运动相关(`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`),如果您必须能够访问这些TLD下的一些合法的公司网站,您可以在其中添加一条例外规则。 `Filtros -> Reglas personalizadas` 编辑 AdGuard Home (ej: (中文(简体)). `@@||ejemplo.zip^`).
4. **大学和公司网络、附属门户和VPN**:
   - 在校园或公司中,无保障组织看到当地港口`127.0.0.1:53`还活着,在*Split-DNS*或*Kill-Switch*与粮食计划署和`failsafe-dns.ps1`/`fortress-analyzer.ps1`时将一个外部的`53`端口锁住. 参见详细的诊断,以及如何与[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.zh.md#在大学工作场所和vpn的使用)干净地生活或暂停.

---

## 📁 仓库结构

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 维基官方及完整的文档

所有完整的技术文件均可在**[维基百科中的相关条目: 吉特胡布](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Official**:

* 📖 **[Fortaleza综合主手册 (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: 哲学,威胁模型,图表和完整的配置.
* 🏛️ **[建筑与数据流](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: 临时序列图,RAM乐观缓存和包循环.
* 🔒 **[密码学 DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: 信心链(KSK / ZSK / RSIG),并解除ISP的绑架行为.
* 🛠️ **[Windows 11 的最终端口 53 解决方案](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` 反向工程技术, `IcsDnsEnabled` 使用和套接字仲裁。
* 🤖 **[哨兵AI和座椅交通](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: 香农的Entropy算法用于DGA,C2信标和随机扰动(20-55s).
* 🎯 **[地产列表和美联储](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: 活动列表,高级语法和动态种子目录(URLhaus / PreportFox).
* 🌐 **[导航和](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: 在Windows上关闭了LLMNR、NetBIOS和WPAD。
* 🔎 **[Snort 2.9.x IDS 原生于Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: 与Npcap和WinDivert的被动集成,55个局部规则,控制台管理器,`ntfy`使用Tor和还原的警报.
* 📡 **[集成到路由器和移动设备](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: 保护整个局域网(Smart TV,移动,控制台)和移动VPN(WireGuard / Tailscale).
* ⚡ **[基准和性能测试](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: 借入0 ms,带有乐观缓存,内存影响(< 180 MB)和测试脚本.
* 🚨 **[业务和灾后恢复](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**编号: 维护程序,Tor的旋转和有事故的游戏本.
* 🏫 **[大学网络,VPN和](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)**连接科尔特斯: 完整的校园诊断(*eduroam*),俘虏门户,VPN + DNS 和其他网络切割.
* 🔍 **[测试零信任(零信仰)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8个独立和破坏性的测试,以证明所有的保护都真正起作用。

---

## 💚支助项目(革命)

根据麻省理工学院的许可,该项目现在是并将继续是开源。 如果由你决定
有用的话,你可以直接给我的Revolut账户,没有商店,许可证
以下列方式发出命令:

**https://revolut.me/jpscalero**

GitHub 软件 **发起人** 按钮使用在
[`.github/FUNDING.yml`](.github/FUNDING.yml) (英语). 没有猫行道,没有车,
或客户信息: 捐赠在Revolut 和这个仓库不是
他一无所获

## 🧭 官方频道(全在 GitHub)

| 你说什么? | 何处 |
|---|---|
| 代码和文件 | 这个存储器和 [`docs/`](docs/) |
| 装入 | [反应](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| 社区支助 | [问题](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| 赠款 | [革命](https://revolut.me/jpscalero) |

无外部网站: 覆盖面、技术文件和发展
他们住在Readme,`docs/`和GitHub的发行.

## 👤 作者数
* **Jpscalero** - [GitHub](https://github.com/jpscalero) (中文(简体)).

## 📄 许可证和政策
* **** 许可证: 麻省理工学院执照. 详见[LICENSE](LICENSE)文件.
* **历史**变化: 请检查date=中的日期值 (帮助) [CHANGELOG.md](CHANGELOG.zh.md).
* **安全及**报告: 请检查date=中的日期值 (帮助) [SECURITY.md](SECURITY.zh.md).
* **贡献指南**数字: 检查 [CONTRIBUTING.md](CONTRIBUTING.zh.md).

---

## 🧭 项目状况和阶段

| 阶段 | 内容 | 状态 |
|---|---|---|
| 1. 联合国 专业化 | 事实 CI (PowerShell,节点,配置,秘密,文件),问题和PR模板, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. 国家 生产更正 | 网络无保障,`config/.env` ACL,SHA256 便携式节点,`.cmd` / `.vbs` 投手无环 | ✅ |
| 3个 隐私和硬化 | `AI_MODE`,Tor电路隔离,防火墙853/mDNS,DoH浏览器,27个测试套件 | ✅ |
| 4个 行动 | 使用回滚,非网络测试的Uninstaller,安装器时的`-DryRun`,Docker / Linux profile + `nftables` | ✅ |
| 5个 独立性和保护 | Unbound 递归性,DNS剖面,检查旋转,Tor桥,选入提示,防排层和SHA256完整性 | ✅ |

## 🔒 哨兵隐私: AI 模式(M)

哨兵需要看到域 检测DGA和击球, 这是不好的与
隐私的承诺。 `AI_MODE`明确承诺:

| 模式 | 设备怎么了? | 检测 | 建议使用 |
|---|---|---|---|
| `off` | 没什么 | 局部修炼 | 最大隐私 |
| `local` | 无(型号: `127.0.0.1:11434`) | 本地模式 | 有足够的GpU/内存 |
| `aggregate` *(默认)* | 含盐+ en、长度和TLD的散列 | 平均数 | 每日使用 |
| `full` | 双子座全域 | 高级 | 净化 |

## 🧪 核查

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **核查 2026-11-28:**已经纠正了表狗的心脏跳动/ACL,
> 访问多种、杰出的NetBIOS和加强DNS测试。
> 最后结果: **23 / 23**. (中文(简体)). 完整报告、根源和DNS边界
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.zh.md). (中文(简体)).
>
> 以今天的反逃逸规则,DNS不能解决和
> 功能状态为 `127.0.0.1`, 而无保障者保留它。 不关闭
> 无保障港口或开放港口53而不修订威胁模式。

## 🆘 如果失败了

1. **之后没有互联网** 更改: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **没有一般决议**数字: 审查 `failsafe.log` 紧急模式让 DNS 公开 。
3. **完全返回**: `scripts\uninstall_fortress.ps1`(保存数据,但`-RemoveData`除外).
4. [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.zh.md)完整指南.

## 📚 文档

| 文档 | 内容 |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.zh.md) | 初学者从零安装 |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.zh.md) | 家/Pro/教育/企业、单元和以太网 |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.zh.md) | 数据设计和流量 |
| [docs/LIMITS.md](docs/LIMITS.zh.md) | 不保护堡垒的东西 |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.zh.md) | 威胁模式 |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.zh.md) | 典型的挑战和解决办法 |
| [docs/ANALYZER.md](docs/ANALYZER.zh.md) | 实时分析和修理 |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.zh.md) | 完整架构路线图(E)`2.2.1 → 5.0.0`有产出标准的) |
| [docs/LINUX.md](docs/LINUX.zh.md) | Linux / Docker 配置文件 |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.zh.md) | Snort 2.9.x的自然融合 Win64 IDS, 当地规则, Tor / `ntfy` 提醒、 1 点击检查和重置 |
