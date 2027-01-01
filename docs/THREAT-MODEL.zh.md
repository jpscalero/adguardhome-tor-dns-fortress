# 🔐 威胁模型与 STRIDE / LINDDUN 矩阵（v3.0.0）

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## 受保护的关键资产

| 资产 | 位置 | 已实施的保护措施 | 失陷影响 |
| :--- | :--- | :--- | :--- |
| **AdGuard 管理面板凭据** | `C:\AdGuardHome\config\.env` | Windows **DPAPI `LocalMachine`** 加密 + 仅限 `SYSTEM`/`Administrators` 的 ACL（不含 `Users`/AppContainer） | 完全接管 DNS 过滤策略与上游解析器 |
| **Fortress XDR API Bearer 令牌** | `C:\FortressXDR\config\api.token` | 256 位 CSPRNG 随机生成、仅绑定 `127.0.0.1:18443`、常量时间比较（`hmac.compare_digest`） | 本地读取遥测数据或注入伪造查询 |
| **HMAC 盐值（DNS Guard 与 XDR）** | `data/ai_salt.txt`、`C:\FortressXDR\config\hmac.salt` | 256 位临时/本地盐值；缓存与事件记录中绝不落盘任何明文域名 | 通过字典攻击逆向推导域名哈希 |
| **ONNX 与 GGUF 模型（XDR）** | `C:\FortressXDR\models\` | 强制 fail-closed SHA-256 完整性清单（`xdr_integrity.py`） | 篡改研判结果或触发恶意代码执行 |
| **Snort `ntfy` 密钥主题** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + 按作用域划分的 ACL（`SYSTEM`、`Administrators`、`S-1-5-19:R`） | 未授权订阅 IDS 告警元数据 |
| **查询日志与运行状态** | 内存（`AdGuardHome`）、`data/` | 内存保存 1 小时 `querylog`、24 小时 `statistics`，`data/` 与 `logs/` 均施加受限 ACL | 刻画用户浏览习惯与行为画像 |
| **网络身份（公网 IP）** | 主机外部 | Tor 3 跳匿名隧道 + `IsolateSOCKSAuth` + 阻断直连 DoT/DoQ/DoH | ISP 或解析服务商直接关联真实身份 |

---

## 对手画像与实际缓解措施

| 对手类型 | 能力 | v3.0.0 中启用的主动防御 |
| :--- | :--- | :--- |
| **部署 DPI / 审查的 ISP** | 探测 `:53` DNS、封锁 SNI/IP、劫持 NXDOMAIN | 经由 Tor 的 DoH（`5336 -> 9050`）、128 字节 *EDNS0 Padding*、DNSSEC、GoodbyeDPI 以及 `obfs4`/`snowflake` 网桥（`tor-bridges.ps1`） |
| **第三方 DNS 解析商** | 记录查询日志并进行用户画像 | `tor` 配置隐藏用户真实 IP（配合电路轮换）；`privacy` 配置通过**递归 Unbound** 彻底消除第三方解析商 |
| **本地无特权恶意软件** | 读取文件、通过字面量 IP 绕过 DNS、DGA、信标通信、RWX 注入 | 去除 `Users`/`S-1-5-21-...` 的严格 ACL、WFP 阻断 `:53`/`:853`/DoH IP、AI DNS Sentinel（18 项特征）、Fortress XDR（4 ONNX + Sysmon + DNS 绕过 + JA4 + Memscan）以及 Snort（76 条规则） |
| **局域网攻击者** | Nmap 扫描、SSH/RDP/SMB 爆破、WinRM/WMI、WPAD、LLMNR/NBT-NS | 禁用 LLMNR/NetBIOS/WPAD/SMBv1、内部端口入站防火墙阻断，以及经由 Tor 告警的 76 条 Snort IDS 规则 |
| **经由域名/日志的提示词注入** | 构造恶意 DNS 域名、`cmdline` 或 User-Agent 欺骗 8B LLM | `xdr_llm_orchestrator.py` 中的 `<<< >>>` 严格隔离边界、强制 JSON 模式输出、**魔鬼代言人**共识复核以及默认 `DRY_RUN=1` |
| **拥有管理员权限的恶意软件** | 修改脚本、停止服务或篡改规则 | `sc failure` 自动恢复、Watchdog + 守护任务 + 分析器、SHA-256 + Authenticode 清单。**并非绝对不可攻破**（参见 [LIMITS.zh.md](LIMITS.zh.md) 与 v4.0–v5.0 路线图） |

---

## STRIDE / LINDDUN 汇总矩阵

| 类别 | 具体威胁 | 已实现的缓解措施 | 验证手段 |
| :--- | :--- | :--- | :--- |
| **Spoofing（仿冒）** | 局域网 DNS/WPAD/LLMNR 劫持或伪造 DNS 响应 | DNSSEC、`harden-network-protocols.ps1`、Snort `1000060`–`1000072` | `test_fortress.ps1`（#6、#22、#29） |
| **Tampering（篡改）** | 篡改 `.ps1` 脚本、ONNX/GGUF 模型或 `AdGuardHome.exe` | 去除 `Users` 与残留 SID 的 ACL、`integrity-check.ps1`（SHA-256 + Authenticode）、`xdr_integrity.py` | `integrity-check -Verify`、`test_v45.py` |
| **Repudiation（抵赖）** | 静默清除日志或终止安全传感器 | Sysmon + Security 事件 ID `1102`、`watchdog-guard.ps1`、`analyzer-events.jsonl`、日志轮转 `alert.ids` | `test_fortress.ps1`（#13、#19、#29） |
| **Information Disclosure / Linkability（信息泄露/可关联性）** | DNS 查询、`.onion`、CLI 密钥或真实 IP 在 `ntfy` 中泄露 | 默认 fail-closed 故障保护、DPAPI、无 CLI 密钥的临时文件、`snort-notify.ps1` 经 Tor fail-closed 发送、加盐 HMAC 哈希 | `guard.test.js`、`test:ai`、`gitleaks` |
| **Denial of Service（拒绝服务）** | `SharedAccess` 抢占 53 端口、Tor 电路中断或显存泄漏 | `IcsDnsEnabled=0`、分级 Watchdog v3.1、`doh-tor-bridge.js` 有界冷却、清理孤儿 `llama-server.exe` | `guard.test.js`（#131–#140）、`test_v45.py` |
| **Elevation of Privilege（权限提升）** | 向 `SYSTEM` 或 `LOCAL SERVICE` 计划任务执行的脚本写入恶意代码 | `Assert-SnortScriptNotUserWritable`、`Grant-Acl` 与 `Set-FortressPathAcl` 清除残留 ACE、`ControlPort` 启用 `CookieAuthentication 1` | `npm run test:admin`（3/3）、`test_fortress.ps1`（#20、#28） |

---

## 项目自身攻击面分析

1. **以 `SYSTEM` 运行的计划任务：** 要求安装目录具备绝对完整性；目前已通过关闭继承的受保护 ACL、清理非特权 SID 予以缓解，并规划演进至 `AllSigned` + `NT SERVICE` 虚拟账号（Issue `#29`）。
2. **回环端口（`53`、`3000`、`5335`、`5336`、`5350`、`9050`、`9051`、`18443`）：** 仅允许从 `127.0.0.1` 访问并在入站防火墙中全部阻断；XDR API（`18443`）强制验证 256 位 Bearer 令牌，`ControlPort`（`9051`）强制校验 Cookie。
3. **外部二进制文件依赖：** `descargar-componentes.ps1` 锁定 SHA-256 哈希并校验 Authenticode 签名；`fortress-xdr` 在推理前逐一验证每个 `.onnx` 和 `.gguf` 模型的 SHA-256。

---

## 安全假设与范围之外

- **安全假设：** 安装时主机的内核与 UEFI 尚未失陷、管理员账号仅归设备所有者使用，且系统时钟可信以保障 DNSSEC/TLS 验证。
- **v3.0.0 范围之外：** 在用户主动登录个人实名账号的网站上保持匿名、抵御具备全网端到端流量关联能力的国家级全局对手，或对抗已取得内核特权的恶意软件（部分将由 v4.0 WFP 与 v5.0 Hyper-V Whonix 路线图解决；详见 [LIMITS.zh.md](LIMITS.zh.md)）。
