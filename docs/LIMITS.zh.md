# 这并不能保护这座堡垒

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

一份技术诚实的文件。 如果这里有什么让你惊讶的,雷米会抓住你的.
售出超过软件所能提供的. 每个限制包括缓解
今天可到仓库。

## 1. 联合国 最后的目的地会一直见到你

Tor从解冻器和中间隐藏你的IP 但是 *
你被连接 识别你为 *: 登录、饼干、指纹
浏览器 时区 语言 如果你和Tor一起进入你的邮件,电子邮件知道
你是谁?

- 缓解: `scripts/harden-browser-privacy.ps1` 激活
Firefox中的`privacy.resistFingerprinting`(统一指纹,时区)
UTC和语言 at -US),隔离cookie和失效WebRTC. 铬/边缘块
第三方饼干。 不过,**的初始会话 确定您**: 使用情况
没有浏览的帐号,也没有不同的邮件配置。

## 2. 国家 该 DoH 解脱者看到你的询问(和 `privacy` 让他们接触到IAPA).

默认的 `tor` 配置文件发送到 **Quad9 (`9.9.9.9` / `149.112.112.112`)**
带有后退 **云纹(C)`1.1.1.1` / `1.0.0.1`)** 由 DoH 通过本地桥
和 Tor(用 *EDNS0 铺设* RFC 8467 在128字节区块中无标题)
`User-Agent` 独特的和 `IsolateSOCKSAuth` 旋转只能配置到Quad9 由
`DOH_UPSTREAMS` 或 `--upstream`) (中文(简体)). Quad9 / Cloudfrare 没有看到您的 IP 或链接
简单长的会话,但他们确实观察了咨询的领域
电路。 该桥在Tor之外不解决名字,也不使用直接倒置: 对
他倒下了 DNS的关闭。

- 第三方缓解 DoH: `privacy` 配置文件为 * * Unbound 递归
*(`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`),即
从根部与本地的DNSSEC,不委托给任何DoH供应商.
另外`.onion`由`DNSPort`(无第三方)进行.
- **实际概况承诺 `privacy`**: Unbound 与
根,TLD和权威直接由**`53/UDP`以清晰(不含托尔)**,,
这样 **您的 IAPA 和中间网络可以观察所咨询的名称**
(部分因 `qname-minimisation`如果你的优先权是隐藏
请使用 **`tor`** 简介. 如果你的当务之急是避免
专注 DoH 解决方案, 使用 **`privacy`**。 。 。 。 变化可逆.

## 3个 AI sentinel向谷歌发送域名(`full` 模式)

`ai_dns_guard.js` 检查双子座的 API 以确认一个域是
这是不好的。 在`full` **模式中,可疑域离开**设备. 这就是他。
更大的设计承诺, 这就是为什么 `AI_MODE` 已存在:

| 模式 | 送来的东西 | 何时使用 |
|---|---|---|
| `off` | 没什么 | 仅限最大隐私局部热度 |
| `aggregate`(默认) | 含最高盐、py和信标统计的散列 | 每日使用 |
| `local` | 没什么 在`127.0.0.1:11434`(Olama)决定一个本地模型 | 谁有GPU/内存 |
| `full` | 全域 | 净化或最大检测 |

- 实际行为: 在 `aggregate` 模型中也看不到域
成功率下降。 由地方规定补偿. 带 `AI_USE_TOR=1`
(违约资产),双子座的请求来自Tor SOCKS5(`9050`)
在 *失败关闭的* 模式中,以避免将您实际的IP 暴露在 Google 中,以及该模式中的秘密
`config/.env` 可以在休息时编码 `scripts/protect-env-secrets.ps1`
(温道DPAPI).

## 4个 DNSSEC取决于上游

`enable_dnssec: true`使AdGuard Home标记为不良反应
没有有效的验证,但**验证由**顶级resoler进行. 单位
`tor`配置文件有效Quad9 / CloudFlare; 2. 桥只发送位 DO 和
答案不碰他们。 在 `privacy` 剖面图中, Unbound 有效的 DNSSEC
从根进行本地测试。测试包括: `dnssec-failed.org` 应该是
拒绝。

## 5个 堡垒无法控制的泡沫

- **DoH 浏览器本身**编号: Chrome、Edge和Firefox可以激活它们自己
DoH并跳过AdGuard. 在`scripts/harden-browser-doh.ps1`缓解.
- **嵌入式DNS应用程序:** 一些顾客(游戏,商业VPN,
一些安全软件)独立解决. 防火墙规则
`53/UDP`, `53/TCP`, DoT `853/TCP`显示 `853/UDP`, mDNS `5353` 和
`443` TCP / UDP 端口直接面向已知公众 DoH 决议
(`1.1.1.1`、`8.8.8.8`、`9.9.9.9`、`94.140.14.14`等)但不涵盖
DoH服务在`443`任意代理或域后未知.
- **IPv6**: 与 `aaaa_disabled: true` 由 AAA 避免泄漏,费用由
中断 IPv6 仅服务 。 如果启动 IPv6 堆栈, IPv6 DNS 将是
(a) 在`::1`与IP的无回路接口上铺设; 与
`DisabledComponents=255` 只设置 IPv4 且没有 IPv6 地址
可泄泻. 记录在 `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6个 短暂和匿名斗争

每一次寒冷的咨询在到达DoH之前跨越Tor的三跃. 测量时间
实际设备: 200-500米冷,2-3米缓存,`google 204`值0.2-0,5克. 对
有人答应说"即时匿名DNS" 他们在骗他们中的一个

## 7个 无法保护承诺的宿主

如果存在有管理员权限的恶意软件, **能够** 关机
监视狗,防火墙规则和服务: 管理员有最后一个
词 那座堡垒保护着**DNS披风**,不能取代EDR.

- 执行缓解措施(`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`: 未读ACL, 自动回收
服务,每5分钟看狗 每隔10分钟看狗
进入规则和显示 SHA256与修复。 贷款完毕
微不足道的路径; 他不会阻止一个内核完全控制的攻击者.
- `scripts/harden-network-protocols.ps1`解除了LLMNR,NetBIOS关于TCP/IP,
WPAD 和 SMBv1: (中文(简体)). 近名中毒和NTLM中继到局域网.
如果路由器被承诺,它不会保护.
- **用Snort ids(`scripts/setup-snort.ps1`)**进行被动监测: 探测器
扫描、SSH/RDP访问、DNS/DoT和流量mDNS/LLMNR/WPAD at
一个物理适配器但**在被动的IDS模式下运行(提醒,不屏蔽内含)**
无线网络 *监视器模式*,固件 802.11 丢弃
其他局域网设备和交通`127.0.0.1`通过`\Device\NPF_Loopback`流通.
- 核心会带来什么: 哨兵侦测到DGA和信标 和Falesafe
保持掉下来打破你的网。

## 8. 联合国 已知副作用

- `SharedAccess` 已禁用(自由端口 53 必需) * * 断开端口
Windows移动接入点 * *. USB小费仍在运作。
- 专用门户(旅馆、机场、大学校园)和VPN
与 `:53` / *Kill-Switch* 封锁不兼容的网络可以切到
临时关闭堡垒(监测任务+ `scripts/failsafe-dns.ps1 -Restore`)
请检查access-date=中的日期值 (帮助) [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.zh.md#在大学工作场所和vpn的使用)的分步程序.
- 随着`safe_search`的启动,搜索被设计泄露.

## 9. 国家 法律范围

该软件防止审查,保护DNS隐私. 使用
而在一些国家,
网络控制受到管制。 没有提供担保: 见`LICENSE`.
