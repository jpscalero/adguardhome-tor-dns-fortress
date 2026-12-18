# 这个堡垒不保护什么

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

技术诚实文档。如果你对这里的内容感到意外，说明 README 承诺得比软件能做到的更多。每个限制都给出仓库现在可用的缓解办法。

## 1. 最终目的地仍然看得到你

Tor 把您的 IP 对解析器和中间节点隐藏起来，但**你连接的网站仍然能识别你**：已登录的会话、Cookie、浏览器指纹、时区、语言。如果你用 Tor 登录邮箱，邮箱知道你是谁。

- 缓解：`scripts/harden-browser-privacy.ps1` 在 Firefox 中开启
  `privacy.resistFingerprinting`（统一指纹、UTC 时区和 en-US 语言），隔离 Cookie 并关闭 WebRTC；Chrome/Edge 阻止第三方 Cookie。即使这样，**已登录的会话仍会识别你**：用一个不含账户的配置文件浏览，另一个用于邮箱。

## 2. DoH 解析器看得到你的查询（`privacy` 还会把它暴露给 ISP）

默认配置 `tor` 通过本地桥和 Tor 用 DoH 把 DNS 送到 **Quad9（`9.9.9.9`/`149.112.112.112`）**，备用 **Cloudflare（`1.1.1.1`/`1.0.0.1`）**（*EDNS0 Padding* RFC 8467，128 字节块，无唯一 `User-Agent` 头，`IsolateSOCKSAuth` 轮换；可通过 `DOH_UPSTREAMS` 或 `--upstream` 只设为 Quad9）。Quad9/Cloudflare 看不到你的真实 IP，也不容易关联长时间会话，但能看到该线路上的查询域名。桥不解析 Tor 之外的名字，也不直接回退：桥挂了，DNS 就失败关闭。

- 对 DoH 第三方的缓解：`privacy` 配置使用**自己的递归 Unbound**（`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`），从根解析并在本地做 DNSSEC，不委托任何 DoH 提供商。也支持通过 `DNSPort` 使用 `.onion`（无第三方）。
- **`privacy` 的真实取舍**：Unbound 直接以**明文 `53/UDP`（不走 Tor）**向根、TLD 和权威服务器查询，所以**你的 ISP 和中间网络可以看到查询的域名**（`qname-minimisation` 只能部分缓解）。如果优先隐藏查询不给 ISP 看，用 **`tor`**；如果优先避免集中的 DoH 解析器，用 **`privacy`**。切换可逆。

## 3. AI 哨兵会把域名发给 Google（`full` 模式）

`ai_dns_guard.js` 调用 Gemini API 判断域名是否恶意。在 `full` 模式下，**可疑域名会离开本机**。这是设计上最大的取舍，因此有 `AI_MODE`：

| 模式 | 发送什么 | 何时使用 |
|---|---|---|
| `off` | 什么都不发 | 最高隐私；只用本地启发式 |
| `aggregate`（默认） | apex 的加盐哈希、熵和 beacon 统计 | 日常使用 |
| `local` | 不发；由 `127.0.0.1:11434`（Ollama）的本地模型判断 | 有 GPU/内存的人 |
| `full` | 完整域名 | 调试或最高检测率 |

- 实际后果：`aggregate` 下模型看不到域名，命中率下降。用本地规则弥补。开启 `AI_USE_TOR=1`（默认开启）后，对 Gemini 的请求经 Tor SOCKS5（`9050`）以 *fail-closed* 方式发出，不把你的真实 IP 暴露给 Google，`config/.env` 中的机密可用 `scripts/protect-env-secrets.ps1`（Windows DPAPI）加密保存。

## 4. DNSSEC 取决于上游

`enable_dnssec: true` 让 AdGuard Home 把没有有效验证的响应标为失败，但**验证由上游解析器完成**。`tor` 配置下由 Quad9/Cloudflare 验证；桥只转发 DO 位和响应，不改内容。`privacy` 配置下 Unbound 从根在本地验证 DNSSEC。测试包含：`dnssec-failed.org` 必须被拒绝。

## 5. 堡垒不控制的泄漏

- **浏览器自带的 DoH**：Chrome、Edge 和 Firefox 可以开启自己的 DoH 并绕过 AdGuard。缓解见 `scripts/harden-browser-doh.ps1`。
- **内置 DNS 的应用**：一些客户端（游戏、商业 VPN、某些安全软件）自己解析。防火墙规则阻止 `53/UDP`、`53/TCP`、DoT `853/TCP`、DoQ `853/UDP`、mDNS `5353`，以及直接到已知公共 DoH 解析器（`1.1.1.1`、`8.8.8.8`、`9.9.9.9`、`94.140.14.14` 等）的 `443` TCP/UDP，但不覆盖代理后面或任意域名上 `443` 的未知 DoH 服务。
- **IPv6**：`aaaa_disabled: true` 可避免 AAAA 泄漏，代价是破坏纯 IPv6 服务。如果 IPv6 栈已启用，非环回且有 IP 的接口上 IPv6 DNS 固定为 `::1`；`DisabledComponents=255` 时只配置 IPv4，没有可泄漏的 IPv6 地址。详见 `docs/DNS-ALL-INTERFACES-2026-11-28.md`。

## 6. 延迟与匿名互相冲突

每个冷查询到达 DoH 前要经过三个 Tor 跳。在真实机器上测得：冷查询 200-500 毫秒，缓存 2-3 毫秒，`google 204` 为 0.2-0.5 秒。谁承诺“瞬间又匿名的 DNS”，两件事里必有一件是假的。

## 7. 对已被入侵的主机没有保护

如果有管理员权限的恶意软件，它**可以**关掉 watchdog、防火墙规则和服务：管理员说了算。这个堡垒保护 **DNS 层**，不能替代 EDR。

- 已实现的缓解（`scripts/protect-fortress.ps1`、`watchdog-guard.ps1`、`integrity-check.ps1`）：只读 ACL、服务自动恢复、每 5 分钟的 watchdog、每 10 分钟的守卫、入站规则和带恢复的 SHA256 清单。这提高了成本并封住简单路径；挡不住完全控制内核的攻击者。
- `scripts/harden-network-protocols.ps1` 关闭 LLMNR、TCP/IP 上的 NetBIOS、WPAD 和 SMBv1：关闭局域网中的名称投毒和 NTLM 中继。路由器被入侵时无效。
- **Snort IDS 被动检查（`scripts/setup-snort.ps1`）**：在物理适配器上发现扫描、SSH/RDP 访问、DNS/DoT 泄漏和 mDNS/LLMNR/WPAD 流量，但**以被动 IDS 模式运行（只告警，不阻断）**；Wi-Fi 没有 *Monitor Mode* 时，802.11 固件会丢弃局域网中其他设备之间的单播流量，`127.0.0.1` 流量走 `\Device\NPF_Loopback`。
- 核心带来的：哨兵能发现 DGA 和 beaconing，failsafe 让故障不至于断网。

## 8. 已知副作用

- 关闭 `SharedAccess`（释放端口 53 所必需）**会破坏 Windows 移动热点**。USB 网络共享仍可用。
- 强制门户（酒店、机场、大学校园）和与 `:53` 封锁 / *Kill-Switch* 不兼容的 VPN 可能断网，直到临时暂停堡垒（监督任务 + `scripts/failsafe-dns.ps1 -Restore`）；分步流程见 [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.zh.md#在高校办公场所以及配合-vpn-使用-the-fortress)。
- 开启 `safe_search` 时，搜索按设计被过滤。

## 9. 法律范围

这个软件用于规避审查并保护 DNS 隐私。使用后果由安装者承担，某些国家对绕过网络管控有规定。不提供任何保证：见 `LICENSE`。
