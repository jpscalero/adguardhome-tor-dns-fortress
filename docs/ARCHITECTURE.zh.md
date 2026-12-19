# 🏛️ 多层安全与隐私架构

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## 数据流图

```mermaid
flowchart TD
    subgraph Host ["💻 本地主机 (Windows 11)"]
        Browser["🌐 浏览器 (Brave / Chrome / Firefox)"]
        Decoy["🎲 诱饵 DNS 噪声 (decoy_dns.js)"]
        Apps["📦 系统应用"]

        Browser -->|UDP/TCP 请求 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|诱饵流量抖动 20-55 秒| AGH
        Apps -->|UDP/TCP 请求 0 ms| AGH

        subgraph LocalDefense ["🧠 本地防御模块"]
            Centinela["🤖 AI 哨兵 (ai_dns_guard.js)<br/>• Shannon DGA 熵值<br/>• C2 信标检测<br/>• NXDOMAIN 规则注入"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Nmap、SSH、RDP 扫描<br/>• DNS/DoT 泄漏、WPAD、mDNS"]
            Watchdog["🐕 自愈看门狗 (watchdog.ps1)<br/>• 服务监控 (Tor、AGH、GDPI、SnortIDS)<br/>• 53 端口仲裁"]
            Cache["⚡ 乐观 RAM 缓存<br/>• 32 MB 内存（约 10 万条记录）<br/>• 乐观 TTL 1 分钟 - 24 小时"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|监控并自动修复| AGH
        Watchdog -.->|监控并自动修复| TorProxy
        Watchdog -.->|监控并自动修复| GDPI
        Watchdog -.->|监控并自动修复| Snort
        Snort -->|通过 SOCKS5 发送 DPAPI 告警| TorProxy
    end

    subgraph EvasionLayer ["🛡️ 反深度包检测层（内核空间）"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• SNI 数据包的 TCP 分段<br/>• 伪造 Host 请求头<br/>• SNI 混淆"]
    end

    subgraph AnonymityLayer ["🧅 匿名层（Tor 网络）"]
        DoHBridge["🔌 DoH/Tor 桥接 (127.0.0.1:5336)"]
        TorProxy["🧅 Tor SOCKS5 网关 (127.0.0.1:9050)"]
        OnionDNS["🧅 Tor 原生 DNS 解析器 (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 外部网络（DNS-over-HTTPS）"]
        Resolvers["🔒 Quad9 主用 + Cloudflare 备用，经 Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + 已验证 DNSSEC"]
        OnionNet["🧅 Tor 网络（.onion 隐藏服务）"]
    end

    AGH -->|DNS 回环 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion 查询| OnionDNS
    TorProxy -->|加密 3 跳隧道| Resolvers
    OnionDNS --> OnionNet
```

---

## 基本设计原则

### 1. 防泄漏（零泄漏策略）
* **关闭 EDNS Client Subnet (ECS)**：你的公网 IP 和 ISP 子网都不会出现在发往目标服务器的 DNS 头中。
* **强制 AAAA 阻断**：在运营商或 VPN 没有完整 IPv6 隧道的环境中，IPv6 请求会立即取消，避免绕过未路由的 DNS 查询。
* **Refuse ANY**：自动拒绝 `ANY` 类型查询，防止 DNS 放大和基础设施探测。

### 2. 多跳匿名化
* 没有上游 DNS 解析器知道用户的真实 IP。所有 DoH 数据包经过 Tor 线路（三跳：Entry Guard -> Middle Relay -> Exit Relay）。
* 对瑞士和奥地利服务器的查询以**竞争并行**模式（`parallel`）运行，采用最快且通过密码学验证（DNSSEC）的响应。

### 3. 绕过深度检测（anti-DPI）
* **GoodbyeDPI** 通过 `WinDivert` 在 Windows 内核的包层面工作。它拆分初始 TLS 握手并注入错位的 SNI 包，抵消任何试图记录查询或封锁网站的国家、企业或 ISP 防火墙。

### 4. 哨兵 AI 与诱饵流量
* **`ai_dns_guard.js`**：持续检查内存中的查询日志。计算香农熵以发现 DGA 域名（恶意软件常见），并分析时间间隔的标准差，抵消 C2 木马的周期性信标。
* **`decoy_dns.js`**：定期向学术、文化和开源域名发送带随机抖动的查询，干扰浏览画像分析和流量时间关联。

---

## 自有递归配置（第 5 阶段）

默认配置（`tor`）使用本地桥，使 AdGuard Home 不建立直接的 DNS 连接：

```text
应用 -> 127.0.0.1:53 (AdGuard Home)
     -> 127.0.0.1:5336 (doh-tor-bridge.js)
     -> 127.0.0.1:9050 (Tor SOCKS5)
     -> 9.9.9.9:443 (Quad9 DoH 主用) / 1.1.1.1:443 (备用)
```

* `http_proxy` 只覆盖 AdGuard 的 HTTP 客户端（列表、更新）；`dnsproxy` 不支持
  upstream 中的 `socks5://`。与 Tor 通信的是桥；AdGuard 只用环回。
* 桥验证 TLS 证书（`dns.quad9.net` / `cloudflare-dns.com`），转发 DO 位，添加
  RFC 8467 的 *EDNS0 Padding*，不解析 Tor 之外的名字。`.onion` 留在
  `127.0.0.1:5350`。
* 没有直接回退：桥挂了，DNS 就失败关闭。Watchdog 和任务
  `AdGuardHome_Fortress_DoHBridge` 会重新启动它。

`privacy` 配置去掉对 Quad9 的依赖：

```text
应用 -> 127.0.0.1:53 (AdGuard Home)
     -> 127.0.0.1:5335 (递归 Unbound)
     -> DNS 根 -> TLD -> 权威服务器
```

* **Unbound** 只监听环回，从根验证 DNSSEC，应用 qname minimisation，不写查询日志。
* **无第三方**：没有中间解析器看到模式；只有各域名的权威服务器，这本来就是正常互联网解析的一部分。
* **代价**：冷缓存延迟更高（每个新名字多次查询），并依赖 53/UDP 出口。AdGuard Home 的缓存仍吸收重复查询。
* **切换**：`scripts/apply-dns-profile.ps1` 只重写 `FORTRESS-UPSTREAM` 块，用
  `AdGuardHome.exe --check-config` 校验，出错就回滚。`-Profile tor` 回到 DoH
  桥；`-Profile privacy` 使用 5335 的 Unbound。

## 防篡改层

堡垒假设电脑可能被机会性恶意软件入侵，而不是被完全控制内核的攻击者入侵：

| 控制 | 脚本 | 作用 |
|---|---|---|
| 只读 ACL | `protect-fortress.ps1` | 用户不能写脚本、启动器或配置 |
| 服务恢复 | `protect-fortress.ps1` | `sc failure` 重启 AdGuardHome、tor、GoodbyeDPI 和 unbound |
| 带重复的 Watchdog | `install_fortress.ps1` | 被杀后计划程序在 ≤ 5 分钟内重启它 |
| 守卫 | `watchdog-guard.ps1` | 每 10 分钟修复心跳、服务、规则和哈希 |
| 完整性 | `integrity-check.ps1` | SHA256 清单和可恢复的基础副本 |
| 入站防火墙 | `protect-fortress.ps1` | 面板、SOCKS、control、DNSPort 和 Unbound 对外关闭 |

任何本地控制都挡不住有物理访问权限的恶意管理员；它们只是去掉简单途径并在 `guard.log` 留下痕迹。


## 网络与 Tor 加固 (2.1.0)

| 组件 | 脚本 | 功能与保障 |
|---|---|---|
| 辅助 Tor 网桥 | `scripts/tor-bridges.ps1` | 读取 `ControlPort 9051`（可用 `-EnsureControl` 迁移）或持续出口失败（`firstFailureAt`）；仅在 `tor.exe --verify-config` 和 `.bak-bridges-*` 备份后应用 `snowflake`/`obfs4`。 |
| 验证轮换 | `scripts/rotate-upstream.ps1` | 在 `5336`/`5350`/`5335` 上测试解析和 DNSSEC `AD` 位（`privacy` 中仅 `5335`），校验 YAML 不变式和 `--check-config`，端口 `53` 失败则回滚。Opt-in（`UPSTREAM_ROTATION=1`）。 |
| 可选外部告警 | `scripts/fortress-alerts.ps1` | 仅发送设备、级别、代码、固定消息和 UTC 时间，经 `ntfy`（`https://` 或环回）或 Telegram（TLS 1.2+），带 rate-limit `ALERT_MIN_INTERVAL`。不含 DNS 查询。 |
| Linux 防泄漏 | `scripts/linux/nftables-fortress.sh` | 隔离表 `inet fortress`，使用 Tor 的数字 UID（`--tor-uid N`），支持 `--dry-run` 和 `--check`（`nft --check -f`），不自动修改 `/etc/nftables.conf`。 |

## 被动网络 IDS (Snort 2.9.x Win64)

作为 Windows 11 可选的外围可见层（`scripts/setup-snort.ps1`），**Snort 2.9.x
Win64**通过**Npcap** 在物理 LAN 网卡上被动抓包（`LoopbackSupport=1`），与
`WinDivert`（GoodbyeDPI）共存，不碰端口 `53`：

- **本地规则（`config/local.rules`，27 条规则 `SID 1000001`–`1000081`）**：检测对被监控域名的访问、局域网 ICMP ping、Nmap 扫描（SYN/FIN/XMAS/NULL/Payload）、SSH（`:22`）和 RDP（`:3389`）尝试、AdGuard/Tor 之外的 DNS（`:53`）或 DoT（`:853`）泄漏、本地发现流量（mDNS/LLMNR/NBT-NS）以及 WPAD 攻击。
- **持久化与轮转**：通过 NSSM 的 `SnortIDS` 服务（`AppDirectory=C:\Snort\bin`，依赖 `npcap`），由 `watchdog.ps1` 监控，并由 `scripts/snort-logrotate.ps1` 自动轮转。
- **私有推送通知（`scripts/snort-notify.ps1`）**：以最小权限账户（`S-1-5-19`）监视 `C:\Snort\log\alert.ids`，用 Windows**DPAPI** 保护高熵 `ntfy` URL/令牌（`C:\Snort\etc\notify.env`），清理内部 IPv4/IPv6 地址，按突发分组限速，并优先经 Tor SOCKS5（`127.0.0.1:9050`）发送。
- **检查与回退**：`COMPROBAR_SNORT.cmd` / `verify_snort.ps1` 和
  `revert_snort.ps1`（详见 [SNORT_WINDOWS_INTEGRATION.zh.md](../SNORT_WINDOWS_INTEGRATION.zh.md)）。
