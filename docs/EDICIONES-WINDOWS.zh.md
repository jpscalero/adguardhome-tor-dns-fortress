# Windows 和 Ethernet 编辑兼容性

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

此文档解释在 * * Windows Home 中哪些要塞模块被激活,
专业,教育和企业
该计算机由**电缆以太网**而不是WiFi连接.

> **摘要:** DNS / Tor / 防火墙 / 故障 / 监视狗核心完全相同
> 版本。 改变是 Windows 的原生破碎,可以是
> 上文增加。 家庭遗迹基本概况 Pro,教育和企业
> 添加审计和检查模块,绝不自动
> 应用程序。

---

## 1. 联合国 如何发现问题

安装者读取Windows注册的实际问题并计算一个配置文件:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

检测使用:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`、`DisplayVersion`、`CurrentBuildNumber`和`UBR`
- `[Environment]::Is64BitOperatingSystem`

报告的出版物:

| 视窗版 | 常规编辑 | 简介 | 等级 |
|---|---|---|---|
| 主语 / 核心/ 单一语言 | `Core`,`CoreN`,`CoreSingleLanguage`,`CoreCountrySpecific` | 内容 | 1 |
| 赞成 | `Professional`, `ProfessionalN` | 赞成 | 2 |
| 工作站申请 | `ProfessionalWorkstation` | 赞成 | 2 |
| 教育 | `ProfessionalEducation` | 赞成 | 2 |
| 学历 | `Education`, `EducationN` | 学历 | 3 |
| 企业 | `Enterprise`, `EnterpriseN` | 企业 | 4 |
| 企业 LTSC | `EnterpriseS`, `EnterpriseSN` | 企业 | 4 |
| IOT 企业 | `IoTEnterprise`, `IoTEnterpriseS` | 企业 | 4 |
| 窗口服务器 | `ServerStandard`,`ServerDatacenter` 等 (中文(简体)). | 企业 | 4(未正式支持) |
| 未知版本 | — | 家(最小) | 1 |

`Windows 10`和`Windows 11`用一个建筑区分(`22000`或更多).
Windows 11) (英语). 该版本(`22H2`,`23H2`,`24H2`,`26H2`...)已显示,但没有显示.
更改配置文件: 它命令的是系统的实际编辑和能力.

### 构建配置

可以要求一个混凝土剖面材料来测试或用于受控制的安装:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

福扎尔 **不发明** 能力: 如果一个Windows Home被迫进入企业号,
Home 不支持的模块仍然被省略。 强制配置只决定
打算使用哪些模块。

另外,请求的**剖面图从未超出实际的**问题: 有效 `Tier`
对检测到的级别和剖面的剪切显示为“企业”。
仅限于高级)'。 每台电脑都这样挡住他的档案
现改为:

| 重现版 | 您可以运行的配置文件 | 剪切的配置文件 |
|---|---|---|
| 内容 | 家庭(基本) | 专业,教育和企业 |
| 赞成 | 家庭与专业(最高至高级) | 教育和企业 |
| 学历 | 家庭、职业和教育(直至教育) | 企业 |
| 企业 | 全部(至公司) | — |

在不更改任何内容的情况下检查:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

在家、 Pro 或 Education 计算机上, 输出将显示“ 企业报告: 没有
可在本期Windows上查阅 ` y ` 在顶端剪切一级
简介。

---

## 2. 国家 模块矩阵

图例: 应用或检查✅; - 已经省略了

| 模块 | 内容 | 赞成 | 学历 | 企业 | 她在干吗? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / 托尔** | ✅ | ✅ | ✅ | ✅ | AdGuard Home,Tor SOCKS5,DoH,DNSPort `.onion`,过滤器,缓存,反逃逸防火墙,Failsafe,表狗,DoH浏览器和`.env` ACL. |
| **防火墙记录** | — | ✅ | ✅ | ✅ | 它激活了域名 / Private / Public 剖面图中被封封包的注册. |
| **注册 DNS客户端** | — | ✅ | ✅ | ✅ | 它激活了`Microsoft-Windows-DNS-Client/Operational`的诊断通道. |
| **保卫** 审计 | — | ✅ | ✅ | ✅ | ASR,网络保护和受控文件夹访问 **** 审计模式,不屏蔽应用程序. |
| **应用控制/ WDAC** | — | ✅ | ✅ | ✅ | 检查活动 `.cip` 不要改变政策 |
| **比特洛克语Name** | — | ✅ | ✅ | ✅ | 检查密码状态不会激活 BitLocker 或生成密钥 。 |
| **超V / 沙盒** | — | ✅ | ✅ | ✅ | 请检查date=中的日期值 (帮助) |
| **AppLocker** 软件公司 | — | — | ✅ | ✅ | 检查服务和政策不会阻止应用. |
| **创意卫士** | — | — | ✅ | ✅ | VBS / Crete Guard检查他不会改变他的开始. |
| **应用警卫** | — | — | ✅ | ✅ | 请检查date=中的日期值 (帮助) |
| **企业报告** | — | — | — | ✅ | 产生`edition-hardening.report.json`与所有州和审计. |

### 为什么家不带Pro的模块

这不是人为的限制: Windows Home 不包括指令编辑器
本地 (`gpedit.msc`), AppLocker, 创意守护, BitLocker 完成, 超V
或视窗沙盒. 它也不接受ASR的辩护规则。
掩护那个职业企业 堡垒的核心并不依赖于什么
这样,所以家庭 完美地与基本简介。

### 为什么普罗没有AppLocker和克里塔尔警卫

微软Reserve AppLocker和创意卫士为**教育和企业**.
Pro确实有 App Control / WDAC, BitLocker, Hyper- V, Sandbox 和 ASR / NP / CAF 规则
作为审计,这就是为什么他的档案"先进",而不是"公司".

受控文件夹访问也在家里存在,但审计模块
从Pro启动,以避免改变Home的基本配置. 无激活
没有问题 。

### 实际适用

- **防火墙记录**数字: 变动 `LogBlocked` 和最大日志大小。 成为
保存 `-Undo` 的上述值。
- **注册 DNS客户端**: 激活事件频道。 如果他是的话,他会保住他的位置
(单位:千美元) `-Undo`.
- **在**审计中辩护: 如果维护者活动,请在
`AuditMode`, 启用审计模式的网络保护(`2`)和控制
审计模式中的文件夹访问(`2`) 。 **No** 没有任何东西被挡住.
- * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper-V, 沙盒和
应用程序守护* *: 只是读书而已. 曾被举报,身份不变.
- **企业报告**数字: JSON 配置文件、应用模块、模块
和警告,

---

## 3个 每一问题的变化

### Windows 主页 - 基本配置

- 完整核心: 本地 DNS, Tor, DoH, `.onion`, 过滤器,防火墙, 故障,
看着狗, DoH 浏览器和ACL证书.
- 没有 Windows 审计模块 。
- 这是国内设备的最好情况: 变化面积减少
同样的DNS保证。

### Windows Pro - 高级配置

- 整个家的事。
- 防火墙和DNS客户端注册 诊断块。
- 国防审计无限制。
- 控制 App / WDAC, BitLocker 和 Hyper-V / Sandbox 检查 。

### Windows教育 - 教育简介.

- 整个Pro的事情。
- 请检查appLocker,创意守护和应用程序守护.
- 在已有执行政策的教育团队中很有用。

### Windows Enterprise - 公司简介

- 整个教育的事。
- 综合报告`edition-hardening.report.json`。
- 它显示了高级审计的状况和所有能力。
- 不自动激活 AppLocker / WDAC / Creative Guard: 和一个公司
政策必须与Intune / GPO一起部署,并提前测试。

### 特别版

- **工作站方案**: 和普洛的堡垒一样
- **教育**数字: 被当作Pro. 缺少 AppLocker / 创意守护
保证。
- **企业 LTSC / IOT 企业**数字: 企业概况
可选(应用程序守护,存储)可能无法安装. 报告
改革为`no encontrado`.
- **窗口服务器**数字: 被检测为企业号 但项目被考虑
用于 Windows 10 / 11 桌面。 GoodbyeDPI及其模块得不到保证
办公桌。

---

## 4个 如何应用和逆转

安装器自动调用:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

看看我会做什么而不改变任何事情:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

如果您喜欢只安装核心而不接触本地硬化, 请使用
`install_fortress.ps1 -SkipEditionHardening` (英语). 容易的安装器没有经过
缺陷: 家中没有其他模块,Pro/Enterprise则在
审计。

为扭转防火墙的挑战,DNS客户端和防御:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

原始状态保存于:

```text
C:\AdGuardHome\edition-hardening.state.json
```

机器可读报告保存于:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd`也自动运行`-Undo`. 如果有什么变化
可以反转,保存状态文件以重试并警告.

---

## 5个 一切为以太网工作吗?

 **对** 堡垒核心和以太网电缆一样
无线网. 没有依赖于无线适配器的函数:

| 构成部分 | 以太网股 |
|---|---|
| AdGuard Home | 听着 `127.0.0.1:53` 和 `::1:53` 它不依赖于物理界面. |
| 托尔 SOCKS5 | 听着 `127.0.0.1:9050` 无论是以太网还是WiFi,交通都通过主动连接. |
| Tor DNS 端口 | 听着 `127.0.0.1:5350` 解决方案 `.onion` 而不依赖于接口。 |
| 防火墙反逃逸 | 它阻断了出口的港口53 / UDP, 53 / TCP, 853 / TCP和 5353 / UDP. 适用于所有接口。 |
| 不安全 | 配置包括以太网在内的活动物理适配器. |
| 监视者 | 如果启动局域网服务,将`Ethernet`纳入本地IP同步. |
| GoodbyeDPI | 它运行于WinDivert级别. 不区分以太网和WiFi。 |
| DoH 浏览器 | 这是一个浏览器指令。 不依网络. |

### 如何配置以太网安装器

1. 以 `Get-NetAdapter` 与 `Up` 状态。
2. 不包括虚拟 / Hyper- V 的外观 。
3. 它将`127.0.0.1`作为IPv4 DNS放置在每个活跃的物理适配器中.
4. 清洗 DNS 缓存 。
5. 每两分钟检查一次不安全 `127.0.0.1` 返回如果 DHCP 或
VPN已经转型.

手动检查:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

如果以太网适配器与 `127.0.0.1` 一同出现, DNS 正在通过
强力。

### 特殊情况,你必须知道

1. **只有一个激活的虚拟**适配器(Hyper-V,VPN,Docker,WSL): 和
安装者不包括虚拟的 。 如果没有`Up`物理适配器,我们不会
DNS配置自动. 用手连接电缆或配置 DNS 。
2. **以太网带有俘虏门户或802.1X**: DNS可以留在`127.0.0.1`身边
在我认证你之前 如果门户没有加载, 断开并重新连接
失败安全会恢复配置 。 您也可以运行
`COMPROBAR.cmd`获得地位.
3. **IPv6**: 安装者设置了DNS IPv4(`127.0.0.1`). 守护者在听
`::1` 但是Windows没有获得 `::1` 作为 DNS IPv6 自动。 一个网络
**IPv6 - 仅限** 应手工添加:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
在常规双站网络上,IPv4工作与防火墙规则块
DNS IPv6 直接使得无法逃脱.
4. **路由器,带有自己的DNS**: 安装器从此更改 DNS *
PC * *,不是路由器的. 其他局域网设备将继续使用DNS
路由器. 为了保护整个局域网,路由器应当瞄准AdGuard Home.
那是在这个仓库外面
5. **数张牌一次**(以太网+WiFi): DNS 已经建立
活跃的物理学家. 无冲突: 他们都指向同一个当地的AdGuard.
6. **第三方的VPN**数字: 物理适配器有故障 和
虚拟VPN适配器退出. 如果 VPN 更改 DNS 从
 物理适配器 和 AdGuard 响应, 无法安全返回到 `127.0.0.1` 
因为反逃逸规则阻碍外部DNS. 如果你想使用 VPN
AdGuard公司还设立了VPN DNS,以便 `127.0.0.1`.

---

## 6个 快速提问

**家失去隐私功能?**号 丢失本地硬化模块
Home没有的Windows (AppLocker, Creative Guard, BitLocker, Hyper-V,
)但保留了整个DNS / Tor / 防火墙 / 失败/ 监视核心.

 **企业对堡垒安全吗?** 增加审计和知名度,
没有DNS匿名。 匿名取决于Tor和配置
AdGuard 每期都一样

**在企业号启动AppLocker吗?**不自动. 只要检查他的
状态。 激活AppLocker没有经过证明的政策,可以阻止他们打开程序.

**我能立刻使用以太网和WiFi吗?** 对 两个活动物理适配器
指向`127.0.0.1`当地DNS交通总是到达AdGuard.

**改变监视犬 `bind_hosts`如果网络改变, 其IP?** 只有在添加时
一个 IP 局域网 `bind_hosts` 时间 `AdGuardHome.yaml`。默认情况下,模板会监听
仅在回转时,不需要IP同步.
