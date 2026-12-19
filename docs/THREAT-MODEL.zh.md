# 威胁模型

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## 需要保护的资产

| 资产 | 存放位置 | 泄露影响 |
|---|---|---|
| AdGuard 面板密码 | `config/.env` | 完全控制网络 DNS |
| Gemini API 密钥 | `config/.env` | 以你的名义产生费用和查询 |
| 域哈希盐 | `data/ai_salt.txt` | 对已发送哈希进行字典还原 |
| 查询历史 | `data/`、`logs/` | 完整浏览画像 |
| 公网 IP | 设备之外 | 身份关联 |

## 对手

| 对手 | 能力 | 堡垒的应对 |
|---|---|---|
| 带 DPI 的 ISP | 看到元数据，可按 SNI/DNS 封锁 | 通过 Tor 的 DoH + GoodbyeDPI |
| 第三方解析器 | 明文使用时看到查询 | `tor` 配置：经本地桥接和 SOCKS5 使用 Quad9 DoH（无直连）；`privacy` 配置：自有递归 Unbound |
| 无权限的本地恶意软件 | 读取用户文件、启动进程 | `.env` 的 ACL、防火墙规则、哨兵 |
| 有管理员权限的本地恶意软件 | 一切 | ACL、服务恢复、带重试的 watchdog、守护、SHA256 完整性及入站防火墙。**并非不可战胜**：见 `LIMITS.md` |
| 访问的网站 | 看到会话、Cookie、指纹 | 统一指纹（RFP）、隔离 Cookie、关闭 WebRTC；已登录会话仍可识别 |
| 系统打包应用 | 读取继承 ACL 的文件 | 从 `.env` 中移除 SID `S-1-15-3-...` |
| 局域网侦察或泄漏 | Nmap 扫描、SSH/RDP、WPAD、mDNS/LLMNR 或 `:53`/`:853` 泄漏 | 强化 LLMNR/NBT-NS/WPAD + 被动 Snort IDS 检测（`config/local.rules`），经 Tor 限速告警 |
| 楼宇网络观察者 | 流量模式 | Tor padding；延迟无法隐藏 |

## 项目自身的攻击面

1. **以 SYSTEM 运行的计划任务**：从固定路径执行 PowerShell。如果
   无权限用户能写入 `C:\AdGuardHome`，就可能提权。
   缓解：安装到带管理员 ACL 的路径。
2. **`.vbs`/`.cmd` 启动器**：解析相对路径；放在启动器旁的 `.cmd`
   会被执行。缓解：优先使用绝对路径，并在执行前检查是否存在。
3. **AdGuard Home 本地 API**：在 `127.0.0.1` 上使用 Basic Auth 监听。任何
   读取 `.env` 的本地进程都能控制 DNS。缓解：限制 ACL。
4. **哨兵**：唯一在 Tor 之外与互联网通信的组件。
   缓解：默认 `AI_MODE=aggregate`，`off` 为零输出，`local`
   用于 Ollama。
5. **`icacls /restore`**：如果 ACL 备份被篡改，访问权限可能被扩大。
   缓解：备份位于 `C:\AdGuardHome\config`，并有相同的
   文件夹保护。

## 假设

- 设备未被以管理员权限攻陷。
- 用户从管理员账户安装，且不共享该账户。
- AdGuard Home 和 Tor 的二进制文件来自官方来源。
- 系统时钟正确（DNSSEC 和 TLS 依赖它）。

## 范围之外

- 对访问网站的匿名性。
- 对在 Tor 网络两端关联流量的全球对手的防护
  （端到端攻击）。
- 同时封锁 Tor、DoH 和 GoodbyeDPI 的审查：此场景必须
  使用 bridge（`config/torrc.template`）。
