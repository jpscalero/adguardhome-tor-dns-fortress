# Fortress DNS — 发布说明

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> 本文件用于生成发布正文（`.github/workflows/release.yml` 中的 `body_path`）。
> 它刻意**不保留版本号**：工作流会自动计算 `# Fortress DNS <tag>` 并将其添加到顶部，从而确保新版本永远不会沿用上一个版本号。

基础版本 `2.2.2` 加补丁 **`2.2.3`**：原生被动 **Snort 2.9.x Win64 IDS** 集成（`scripts/setup-snort.ps1`、`config/local.rules` 中的 27 条规则、基于 DPAPI/Tor 的推送监听器 `snort-notify.ps1`、日志轮转 `snort-logrotate.ps1`、`watchdog.ps1` 监控、一键脚本 `COMPROBAR_SNORT.cmd` 以及回滚脚本 `revert_snort.ps1`）。

## 2.2.3 — Windows 11 上的原生 Snort 2.9.x Win64 IDS

- **自动化配置与参数化规则（`scripts/setup-snort.ps1`、`config/snort.conf.template`、`config/local.rules`）**：通过 Npcap 在物理局域网网卡上进行被动抓包，并与 `WinDivert`（GoodbyeDPI）共存；包含 27 条规则（`SID 1000001`–`1000081`），涵盖受监控域名、ICMP、Nmap 扫描（SYN/FIN/XMAS/NULL/Payload）、SSH/RDP、DNS/DoT 泄漏、mDNS/LLMNR/NBT-NS 以及 WPAD。
- **持久化、告警与运维（`scripts/watchdog.ps1`、`scripts/snort-notify.ps1`、`scripts/snort-logrotate.ps1`、`COMPROBAR_SNORT.cmd`、`verify_snort.ps1`、`revert_snort.ps1`）**：NSSM `SnortIDS` 服务、经由 Tor SOCKS5 路由且带有速率限制和 IP 脱敏的 DPAPI 加密 `ntfy` 推送、`alert.ids` 自动轮转、一键验证以及干净回滚。

## 2.2.2 — 已验证的 AdGuard Home v1.0.0 与干净的故障保护检查

- **官方 AdGuard Home `v1.0.0` 引导安装（`scripts/bootstrap-adguard-home.ps1`、`INSTALAR.cmd`、`docker/docker-compose.yml`）**：自动安装或升级 `AdGuardHome.exe` 至 `v1.0.0`，具备 SHA-256 校验、`--check-config` 验证以及在不触动 `AdGuardHome.yaml` 或 `.env` 情况下的回滚能力，并将 Docker 镜像更新至 `adguard/adguardhome:v1.0.0`。
- **修复故障保护计划任务第 14 项检查**：注册 `-AtStartup` + `-RepetitionDuration`，在安装时运行 `AdGuardHome_Fortress_Failsafe`，并在 `scripts/test_fortress.ps1` 中处理 `267011`（`SCHED_S_TASK_HAS_NOT_RUN`），使全新安装能够通过 `28/28` 全部检查。

## 2.2.1 — 全面错误修复与 5.0.0 路线图

- **可用的 `privacy` / Unbound 配置文件**：在各 Windows 脚本（`setup-unbound.ps1`、`apply-dns-profile.ps1`、`failsafe-dns.ps1`、`watchdog-guard.ps1`、`fortress-analyzer.ps1`）之间实现按配置文件自动协调防火墙规则，并在 Linux（`nftables-fortress.sh`）上支持 `--unbound-uid`。
- **AdGuard / Unbound / Tor / Brave 加固**：设置 `hostsfile_enabled: false`、`handle_ddr: false`、`statistics.interval: 24h`，Unbound 启用 `private-address:` 防 DNS 重绑定 + `deny-any: yes`，Tor 启用 `NumEntryGuards 1` + `MaxCircuitDirtiness 600`，以及 **Brave** 企业级 DoH/WebRTC 策略。
- **AI 哨兵与诱饵（Decoy）**：带有 24 小时 TTL 的纯 HMAC `checked_domains.json`（零明文域名历史记录）、自动过期的隔离区（`ai_quarantine.json`、`--list-blocked`、`--unblock`）、`scripts/audit-filter-lists.ps1` 以及基于 `crypto.randomInt` 的诱饵定时机制。
- **启动器与 Docker**：从 `.cmd`/`.vbs` 启动器中移除不安全的裸 `PATH` 回退；Docker 以 `USER tor` 身份运行，并配置 `cap_drop: ALL`、`read_only`、`no-new-privileges` 以及固定版本 `adguard/adguardhome:v0.107.80`。
- **文档与路线图**：纯西班牙语 `SECURITY.md`、`.gitattributes`、移除 `ipnathlp.dll.disabled` 后的精简版 GitHub Wiki，以及取代旧版路线图文件的新版 [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.zh.md)。

## 2.2.0 — 加密加固、DoH/Tor 隐私保护与供应链安全

- **DoH/Tor 网桥（`scripts/doh-tor-bridge.js`）**：移除静态 `User-Agent`，添加 128 字节 RFC 8467 EDNS0 填充（`--padding-block`），并轮换 RFC 1929 凭据（`IsolateSOCKSAuth`、`--circuit-rotation-ms`）。
- **受保护的 `ControlPort 9051`（`config/torrc.template`、`tor-bridges.ps1`、`watchdog.ps1`）**：默认启用 `CookieAuthentication 1`，并通过 `Get-FortressTorAuthCommand` 自动进行 Cookie/密码认证。
- **防绕过 DoQ / DoH IP 封锁（`install_fortress.ps1`、`failsafe-dns.ps1`、`watchdog-guard.ps1`、`fortress-analyzer.ps1`、`uninstall_fortress.ps1`、`nftables-fortress.sh`）**：阻止 `853/UDP` 以及发往已知公共 DoH 解析器 IP 的直接 TCP/UDP `443` 流量。
- **DPAPI `.env` 密钥保护（`scripts/protect-env-secrets.ps1`）与经 Tor 路由的 AI（`scripts/ai_dns_guard.js`）**：通过 `DPAPI:<base64>`（`LocalMachine`）实现静态密钥保护，并对 Gemini API 调用实施故障关闭的 `AI_USE_TOR=1` 隧道传输。
- **Authenticode 完整性校验（`scripts/integrity-check.ps1`）与 CI 供应链**：针对关键二进制文件执行 SHA-256 + Authenticode 校验、锁定 SHA 的 GitHub Actions、**CodeQL** JS 分析、**SLSA Provenance** 发布认证以及 CI 中的 Mermaid 图表验证。
- **28 项检查套件**：新增第 28 项检查（`ControlPort` 认证及 `DOQ_853` / `DOH_IPs` 规则）。

## 2.1.0 — 网络与 Tor 加固

- **辅助 Tor 网桥（`scripts/tor-bridges.ps1`）**：通过 `ControlPort 9051`（`-EnsureControl`）进行引导状态检查并持久化 `firstFailureAt`；仅在通过 `tor.exe --verify-config` 后应用 `snowflake` 或 `obfs4`，并支持 `-Undo` 回滚。
- **经验证的上游轮换（`scripts/rotate-upstream.ps1`）**：可选开启（`UPSTREAM_ROTATION=1`，每日 04:00 运行计划任务 `AdGuardHome_Fortress_UpstreamRotate`），支持 DNSSEC（`AD`）探测、严格的 YAML 不变量检查、`--check-config` 验证以及 53 端口故障时自动回滚。
- **可选外部告警（`scripts/fortress-alerts.ps1`）**：支持 `ntfy`（`https://` 或回环地址）和 Telegram（TLS 1.2+），仅发送主机/级别/状态码/UTC 时间，不包含查询数据，并受 `ALERT_MIN_INTERVAL` 速率限制。
- **Linux 防泄漏（`scripts/linux/nftables-fortress.sh`）**：使用 Tor 数字 UID（`--tor-uid N`）的独立 `inet fortress` 表，支持 `--dry-run` 和 `--check`。
- **27 项检查套件**：新增第 24–27 项检查（`privacy`、可选告警、Tor 网桥/出口节点以及无漂移轮换）。

## 补丁 2.0.6 — 邮件通知脱离 DNS 服务器

- **移除邮件渠道**：移除 `alert-email.ps1`、SMTP 配置及 `.eml` 消息文件。邮件属于独立事务；分析器将其告警记录在 `data/analyzer-events.jsonl` 和 `analyzer.log` 中。
- **分析器**：移除 `-NoEmail`；检查项、修复操作与 JSON 状态保持不变。
- **测试套件**：仍为 23 项检查。

## 补丁 2.0.5 — 分析器与私有邮件

- **实时分析器**：每分钟执行一次 `AdGuardHome_Fortress_Analyzer` 任务；状态保存于 `data/analyzer-state.json`，事件保存于 `data/analyzer-events.jsonl`，日志保存于 `analyzer.log`。它负责修复服务、DNS、防火墙和上游；连续两次失败后重启 AdGuard，并为每次修复留下追踪记录。
- **可选网桥 5336**：仅在 YAML 中声明时才要求运行。当前配置文件使用 Tor DNSPort `127.0.0.1:5350`；损坏的旧版网桥不再阻塞看门狗或第 23 项检查。
- **私有邮件**：使用 DPAPI 密码的 SMTP TLS，以及带有私有 ACL 的本地 `.eml`。`config/alert-email.json` 不纳入 Git 跟踪；在没有 SMTP 服务器、发件人和收件人的情况下不会对外发送，仅生成本地消息。软件包内不包含任何凭据或账户。
- **测试套件**：仍为 23 项检查；第 23 项检查会根据所配置的上游接受 5350 或该网桥。

## 补丁 2.0.4 — 验证与收尾

完整测试套件在 Windows 11 上恢复至 **23/23** 全部通过。修复了看门狗心跳与 ACL、清单访问权限、待处理的 NetBIOS 项目以及可能产生误报的测试。所有验证证据均记录在 [`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.zh.md) 中。

- **最终 DNS**：`127.0.0.1`。在开放防泄漏规则的情况下测试了 DHCP，`192.168.0.1` 路由器拒绝了查询；故障保护保留 `127.0.0.1` 以免中断互联网连接。
- **脚本**：将一次性补丁整合进 `repair-system.ps1`；`test-dhcp-mode.ps1` 保留作为支持自动恢复的诊断工具。
- **测试**：测试套件在出现任何失败或警告时返回退出码 1；加固了对外部绑定、Tor 出口、已激活故障保护、哈希及清单的检查。

## 核心亮点

- **自有递归解析器（Unbound）**：`privacy` 配置文件直接从根服务器进行本地 DNSSEC 解析，不经过 Quad9 或 Cloudflare，没有任何第三方能看到查询模式。需要自行下载官方 Unbound ZIP 并校验其 SHA256；安装程序不会盲目下载二进制文件。
- **DoH/Tor 网桥**：AdGuard Home 与 `127.0.0.1:5336` 通信；网桥（`doh-tor-bridge.js`）经由 `127.0.0.1:9050` 访问 Quad9 DoH。这修复了 `http_proxy` 未覆盖 dnsproxy DNS 流量所导致的泄漏。无直连备用；如果网桥中断，DNS 将故障关闭。
- **可切换的 DNS 配置文件**：`tor`（默认）、`speed`、`censorship` 和 `privacy`。重写 `FORTRESS-UPSTREAM` 块时会进行备份、`--check-config` 验证并在失败时自动回滚。不含标记的旧 YAML 文件在迁移时会保留过滤规则、用户及其他键。
- **防篡改层**：只读 ACL、服务自动恢复、每 5 分钟运行一次的看门狗、每 10 分钟运行一次的守护任务、针对面板/SOCKS/控制端口/DNSPort/Unbound 的入站规则，以及支持脚本恢复的 SHA256 清单。
- **浏览器隐私保护**：Firefox 采用统一指纹（UTC 时区、en-US 区域设置）、隔离 Cookie 并禁用 WebRTC；Chrome/Edge 禁用第三方 Cookie 与直连 WebRTC。所有更改均可逆。
- **加固本地协议**：禁用 LLMNR、基于 TCP/IP 的 NetBIOS、WPAD 以及 SMBv1（服务端和客户端），状态可逆并支持 `-Undo`。此举可阻断局域网内的名称投毒与 NTLM 中继攻击。
- **可靠的 2.0.2 发布流程**：`workflow_dispatch` 要求使用已存在的标签（tag），精确检出该标签，拒绝分支触发，自动生成标题并验证 ZIP 归档中包含每一个受版本控制的文件。CI 作业会在每次 push 时重复执行该比对检查。
- **23 项检查套件**：涵盖网桥检查以及确认 AdGuard 不存在直接 DNS 连接。

## 安装

```powershell
# From an administrator PowerShell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

递归配置文件（可选，若隐私是您的首要目标则推荐启用）：

```powershell
# 1. Download the official Unbound ZIP for Windows and compute its hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Deploy the resolver (loopback only, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Enable the profile and restart AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

如需切回基于 Tor 的 DoH 配置文件：`apply-dns-profile.ps1 -Profile tor -Restart`。

## 从 2.0.1 / 2.0.2 / 2.0.3 升级

1. 备份 `config/.env`（切勿丢失）。
2. 运行安装程序；除非指定 `-Force`，否则会保留现有的 `AdGuardHome.yaml`。
3. 在 `.env` 中添加 `DNS_PROFILE=tor`（或由配置文件脚本自动写入）。安装程序会自动迁移 DNS 配置块并注册网桥。
4. 运行 `scripts\protect-fortress.ps1` 以应用 ACL、守护任务和完整性清单。
5. 重启并使用 23 项检查套件进行验证。
6. 若从 2.0.2 或 2.0.3 升级，请运行 `scripts\harden-network-protocols.ps1` 和 `scripts\repair-system.ps1`（安装程序已自动复制并应用相关加固）。
7. 重启以完成 NetBIOS/SMBv1 配置生效；再次运行测试套件，要求以退出码 0 通过 `23/23` 检查。

## 软件包验证

ZIP 归档通过 `git archive` 生成，工作流会将其与 `git ls-tree -r --name-only <tag>` 进行比对：若缺少或多余任何文件，发布流程将失败。验证其完整性：

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## 打包历史

- **2.0.6** — 从 DNS 项目中移除私有邮件功能；分析器与 23/23 测试套件在功能上无其他变化。
- **2.0.5** — 引入实时分析器、带本地 `.eml` 的私有 SMTP/DPAPI 邮件、可选网桥 5336，以及适配 5350 上游的第 23 项检查。
- **2.0.4** — 完整通过 23/23 项验证，修复 ACL/心跳、清单、NetBIOS 与严格测试；整合修复脚本。在确认路由器拒绝 DHCP-DNS 后，批准将最终 DNS 设为 `127.0.0.1`。
- **2.0.3** — 针对本地协议（LLMNR、NetBIOS、WPAD 和 SMBv1）的安全补丁以及用于封堵 dnsproxy DNS 泄漏的 DoH/Tor 网桥，测试套件新增第 22 和第 23 项检查。
- **2.0.2** — 按标签校验的手动发布、自动生成发布正文、将 ZIP 与版本控制文件树比对，并清偿 2.0.1 遗留问题（除删除 `v2.0.0` 外，该操作需要仓库管理权限）。
- **2.0.1** — 2.0.0 的 ZIP 包存在文件缺失（62 个文件中仅包含 50 个），因为此前工作流通过手动列表复制目录。现已改用 `git archive`。
- **2.0.0** — 首个包含故障保护、`AI_MODE` 以及 Docker 配置文件的发布版本。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
