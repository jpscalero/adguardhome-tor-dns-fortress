# 更新日志

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

本项目的所有重要变更都将记录在此文件中。

本格式基于 [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)，
且本项目遵循 [语义化版本控制 (Semantic Versioning)](https://semver.org/spec/v2.0.0.html)。

## [2.2.3] - 2026-12-14

### 新增

- **Windows 11 原生 Snort 2.9.x Win64 IDS 集成 (`config/snort.conf.template`、`config/local.rules`、`scripts/setup-snort.ps1`、`scripts/snort-notify.ps1`、`scripts/snort-logrotate.ps1`、`scripts/watchdog.ps1`、`COMPROBAR_SNORT.cmd`、`verify_snort.ps1`、`revert_snort.ps1`、`SNORT_WINDOWS_INTEGRATION.md`、`tests/guard.test.js`)**：
  - 通过 Npcap (`LoopbackSupport=1`, `checksum_mode: none`) 在物理 LAN 适配器上进行被动 IDS 抓包，与 `WinDivert` (GoodbyeDPI)、`AdGuardHome` (`127.0.0.1:53`) 和 `tor` (`127.0.0.1:9050`) 共存。
  - 27 条本地规则 (`SID 1000001`–`1000081`)，涵盖受监控域名、LAN ICMP ping、Nmap 扫描 (SYN/FIN/XMAS/NULL/Payload)、SSH (`:22`)、RDP (`:3389`)、AdGuard/Tor 之外的出站 DNS/DoT 泄漏、本地发现协议 (mDNS/LLMNR/NBT-NS) 以及 WPAD 攻击。
  - 通过 NSSM 持久化的 `SnortIDS` Windows 服务、`scripts/watchdog.ps1` 中的自愈监控、自动日志轮转 (`snort-logrotate.ps1`)、一键验证 (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) 以及干净回滚 (`revert_snort.ps1`)。
  - 受 DPAPI (`LocalMachine`) 保护的高熵 `ntfy` 推送监控器，通过 Tor SOCKS5 (`snort-notify.ps1`) 路由，支持按 SID 限流、突发分组以及 IPv4/IPv6 端点脱敏。

## [2.2.2] - 2026-12-02

### 新增

- **经过 SHA-256 校验的 AdGuard Home `v1.0.0` 引导安装 (`scripts/bootstrap-adguard-home.ps1`、`INSTALAR.cmd`、`.github/workflows/main.yml`、`docs/INSTALACION-FACIL*.md`、`tests/guard.test.js`)**：在校验官方发布的 SHA-256 校验和后，自动安装或升级 `AdGuardHome.exe` 至 `v1.0.0`，完整保留 `AdGuardHome.yaml`、`.env` 和 `data/`，并支持 `--check-config` 验证和回滚。

### 变更

- **Docker 栈更新至 AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**：将固定的 `adguard/adguardhome:v0.107.80` 升级至 `adguard/adguardhome:v1.0.0` 和 `fortress-tor:2.2.2`。

### 修复

- **Failsafe 计划任务第 14 项检查的误报 `WARNING` (`scripts/install_fortress.ps1`、`INSTALAR.cmd`、`scripts/test_fortress.ps1`)**：为 `AdGuardHome_Fortress_Failsafe` 添加 `-AtStartup` 和 3650 天的 `-RepetitionDuration`，在安装期间触发其首次运行，并在第 14 项检查中显式处理 `267011` (`SCHED_S_TASK_HAS_NOT_RUN`)，同时在发生真实故障时报告十六进制退出代码。

## [2.2.1] - 2026-12-01

### 修复

- **`privacy` / Unbound 配置文件的防火墙兼容性 (`scripts/fortress-health.ps1`、`scripts/apply-dns-profile.ps1`、`scripts/setup-unbound.ps1`、`scripts/failsafe-dns.ps1`、`scripts/watchdog-guard.ps1`、`scripts/fortress-analyzer.ps1`、`scripts/uninstall_fortress.ps1`、`scripts/test_fortress.ps1`、`scripts/linux/nftables-fortress.sh`)**：防止全局出站 53 端口规则在递归模式下阻断 `unbound.exe`，切换配置文件感知规则 (`AdGuard_Allow_Unbound_DNS_*`、`AdGuard_Block_AdGuard_Direct_DNS_*` 以及 Linux `--unbound-uid`)。
- **Brave 浏览器策略 (`scripts/harden-browser-doh.ps1`、`scripts/harden-browser-privacy.ps1`、`scripts/test_fortress.ps1`)**：在 `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave` 下强制执行 `DnsOverHttpsMode=off`、`BlockThirdPartyCookies=1` 和 `WebRtcIPHandlingPolicy`。
- **AdGuard Home 与 Unbound 模板加固 (`config/AdGuardHome.template.yaml`、`config/unbound.conf.template`、`tools/generate_config.js`、`tools/build_master_fortress.js`、`tools/validate_fortress_config.py`)**：禁用 `hostsfile_enabled` 和 `handle_ddr`，将 `statistics.interval` 缩短至 `24h`，并在 Unbound 中添加 DNS 重绑定保护 (`private-address:`)、`deny-any: yes`、`harden-large-queries: yes` 和 `harden-short-bufsize: yes`。
- **Tor 默认值对齐 (`config/torrc.template`、`docker/torrc`)**：`NumEntryGuards 1` (Proposal 236)、`MaxCircuitDirtiness 600` (10 分钟，与 `IsolateSOCKSAuth` 对齐)，移除了被忽略的 `CircuitBuildTimeout 10` 覆盖项。
- **AI Sentinel 仅 HMAC 缓存与 TTL 隔离 (`scripts/ai_dns_guard.js`)**：在 `data/checked_domains.json` 中存储带 24 小时过期时间的加盐 HMAC 摘要（自动迁移旧版明文数组），并强制执行有上限的过期封锁（`data/ai_quarantine.json`、`AI_BLOCK_TTL_HOURS=168`、`AI_MAX_BLOCK_RULES=500`、`--list-blocked`、`--unblock`）。
- **外部过滤列表审计器 (`scripts/audit-filter-lists.ps1`)**：检查 `data/filters` 下缓存的第三方列表，排查意外的 `$dnsrewrite` 注入或 `@@` 放行列表覆盖。
- **CSPRNG 诱饵抖动 (`scripts/decoy_dns.js`)**：用 `crypto.randomInt` 三角分布计时替代 `Math.random()`。
- **防 PATH 劫持启动器 (`launchers/*.cmd`、`launchers/*.vbs`)**：放弃裸 `node` / `node.exe` PATH 查找，改用受信任的绝对安装路径（故障关闭）。
- **加固的 Docker 栈 (`docker/Dockerfile.tor`、`docker/docker-compose.yml`、`docker/AdGuardHome.yaml`、`docker/README.en.md`)**：添加 `USER tor`、`cap_drop: ALL`、`no-new-privileges:true`、`read_only: true`，固定 `adguard/adguardhome:v0.107.80` 和 `fortress-tor:2.2.1`。
- **文档真实性、EOL 与 GitHub Wiki 同步 (`.gitattributes`、`SECURITY.md`、`docs/LIMITS*.md`、`docs/ARCHITECTURE*.md`、`README*.md`)**：确定性 LF/CRLF `.gitattributes`、纯西班牙语 `SECURITY.md`、明确记录 `privacy` 模式下的 ISP 暴露 (`53/UDP`) 和 `Quad9 + Cloudflare` 上游 (`DOH_UPSTREAMS`)，以及同步 Wiki 并移除不安全的 `ServiceDll` 编辑说明。

### 变更

- **通往 `5.0.0` 的全新统一路线图 (`docs/ROADMAP-5.0.0.md`、`docs/ROADMAP-5.0.0.en.md`)**：移除过时的 `docs/ROADMAP*.md` 和 `docs/ROADMAP-3.0.0*.md` 文件，并为每个安全等级规划了可验证的退出标准 (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`)。

## [2.2.0] - 2026-12-01

### 新增

- **加固的 DoH/Tor 桥接隐私 (`scripts/doh-tor-bridge.js`)**：移除了唯一的 `User-Agent` 指纹，添加了 128 字节块的 RFC 8467 EDNS0 填充 (`--padding-block`) 以混淆 TLS/HTTP2 中的查询长度，并添加了周期性 RFC 1929 SOCKS5 凭据轮换 (`IsolateSOCKSAuth`、`--circuit-rotation-ms`，默认 10 分钟)。
- **Tor `ControlPort 9051` 的强制身份验证 (`config/torrc.template`、`scripts/fortress-health.ps1`、`scripts/tor-bridges.ps1`、`scripts/watchdog.ps1`)**：默认启用 `CookieAuthentication 1`，外加共享的 `Get-FortressTorAuthCommand` 辅助函数（密码或十六进制 cookie）以及通过 `-EnsureControl` 进行的幂等迁移。
- **针对 DoQ 和公共 DoH IP 的防绕过阻断 (`scripts/install_fortress.ps1`、`scripts/failsafe-dns.ps1`、`scripts/watchdog-guard.ps1`、`scripts/fortress-analyzer.ps1`、`scripts/uninstall_fortress.ps1`、`scripts/linux/nftables-fortress.sh`)**：在 Windows 防火墙和 `nftables` 中阻断出站 DNS-over-QUIC (`853/UDP`) 以及前往已知公共 DoH 解析器 IP 的直接 TCP/UDP `443` 流量。
- **对 `config/.env` 机密信息进行 DPAPI 加密 (`scripts/protect-env-secrets.ps1`、`scripts/fortress-health.ps1`、`scripts/ai_dns_guard.js`)**：使用 `DPAPI:<base64>` (`LocalMachine`) 静态保护 `ADGUARD_PASSWORD`、`GEMINI_API_KEY`、告警令牌和 `TOR_CONTROL_PASSWORD`，由 PowerShell 和 Node.js 透明解密。
- **AI Sentinel 中的 Tor 路由 Gemini 调用 (`scripts/ai_dns_guard.js`)**：默认启用 `AI_USE_TOR=1`，通过 Tor SOCKS5 (`127.0.0.1:9050`) 以故障关闭模式（零明网回退）隧道传输 `generativelanguage.googleapis.com:443`。
- **Authenticode 签名验证 (`scripts/integrity-check.ps1`)**：SHA-256 完整性清单现涵盖 `AdGuardHome.exe`、`node.exe`、`unbound.exe`、`goodbyedpi.exe`、`WinDivert64.sys` 和 `tor.exe`，以及 Authenticode 状态和签名者指纹。
- **GitHub 供应链安全 (`.github/workflows/*.yml`、`tools/check-mermaid.js`)**：将每个 GitHub Action 固定到不可变的提交 SHA，为发布版本添加了 SLSA 构建来源证明 (`actions/attest-build-provenance`)，启用了 **CodeQL** JavaScript 扫描，并在 CI 中添加了自动 Mermaid 语法验证。
- **28 项检查套件 (`scripts/test_fortress.ps1`)**：新增第 28 项检查，验证 `ControlPort` 身份验证和 `DOQ_853` / `DOH_IPs` 防绕过规则。

## [2.1.0] - 2026-12-01

### 新增

- **辅助 Tor 网桥 (`scripts/tor-bridges.ps1`)**：通过 `ControlPort 9051` 读取 `status/bootstrap-phase`（使用 `-EnsureControl` 进行幂等迁移）或持续退出失败 (`firstFailureAt`) 来检测 Tor 阻断，并在运行 `tor.exe --verify-config`、保存 `.bak-bridges-*` 备份并支持 `-Undo` 后应用 `snowflake` 或 `obfs4`。新增用于临时副本测试的 `-TorrcPath` 以及严格的 `obfs4` 行验证 (`cert=`)。
- **经验证的上游轮换 (`scripts/rotate-upstream.ps1`)**：在环回候选地址（`5336`、`5350`、`5335` 或 `.env` 中的 `UPSTREAM_CANDIDATES`；在 `privacy` 下限制为 `5335`）之间切换前，先探测解析和 DNSSEC (`AD` 位)。可选启用 (`UPSTREAM_ROTATION=1`)，每日计划任务 `AdGuardHome_Fortress_UpstreamRotate`（04:00，SYSTEM），写入前 YAML 不变量检查、`--check-config`，以及在切换后 53 端口探测失败时自动回滚。
- **可选的外部告警 (`scripts/fortress-alerts.ps1`、`scripts/fortress-health.ps1`)**：当流水线失败或故障保护进入紧急模式时，通过 `ntfy`（仅限 `https://` 或 `http://127.0.0.1`/`localhost`）和 Telegram（在 PowerShell 5.1 上强制 TLS 1.2+）发送通知。仅发送主机、级别、代码、固定消息和 UTC 时间戳（绝不发送查询内容），并受 `ALERT_MIN_INTERVAL` 限流。
- **Linux 防泄漏规则 (`scripts/linux/nftables-fortress.sh`)**：使用 Tor 数字 UID（`id -u` 或 `--tor-uid N`）的隔离 `inet fortress` 表，支持 `--dry-run`、`--check` (`nft --check -f`)、`--apply`、`--remove`、`--status` 及持久化指南，且不会自动修改 `/etc/nftables.conf`。
- **套件扩展至 27 项检查 (`scripts/test_fortress.ps1`)**：新增第 24–27 项检查（无第三方的 `privacy`、不含查询数据的可选告警、Tor 直连或网桥出口，以及无漂移的上游轮换）。
- **预防性 CI 检查 (`tools/check-ps-param-collisions.ps1` 和 `.github/workflows/main.yml`)**：变量/开关参数冲突的 AST 检测、Linux shell 脚本的 `bash -n`/`shellcheck`、版本一致性 (`package.json` / `CHANGELOG.md` / `README*.md`) 以及 `$scriptsToCopy` 中的部署脚本覆盖率检查。

### 修复

- **`scripts/tor-bridges.ps1`**：修复了局部 `$check` 与 `[switch]$Check` (`$configCheck`) 的冲突、`-Undo`/`-Apply` 中缺失的路径校验、`-Restart` 中的真实服务状态检查，以及当传输二进制文件缺失时 `-Apply ... -DryRun` 中的非中止警告。
- **`scripts/rotate-upstream.ps1`**：重写了单遍执行的 `Set-DnsListKey`（修复了 `dns:`/`upstream_dns:` 重复问题）、紧凑的 `-DryRun` 差异输出（最多 40 行）、将 `$profile` 重命名为 `$dnsProfile`，并持久化诊断回滚状态 (`verified=false`)。
- **`scripts/watchdog.ps1`、`scripts/install_fortress.ps1`、`scripts/uninstall_fortress.ps1`**：为 `TOR_PORT_DOWN` 事件日志记录添加了冷却时间，在保留 ACL 和现有值的情况下对 `config/.env` 中的 7 个可选键进行幂等迁移，并在卸载时移除 `AdGuardHome_Fortress_UpstreamRotate` 以及 2.1.0 状态文件。

### 迁移与验证

- **从 2.0.x 升级**：以管理员身份重新运行 `scripts/install_fortress.ps1`（或复制新脚本、注册 `AdGuardHome_Fortress_UpstreamRotate` 并使用 `integrity-check.ps1 -Create` 重新生成清单）；缺失的可选键将追加到 `config/.env` 中，不会更改现有凭据。
- **已运行的测试**：27 项检查套件、临时副本轮换（带标记与无标记 YAML + 拒绝无效候选地址 `127.0.0.1:59999`）、用于 `ntfy` 的本地 HTTP 监听器 + 本地 Telegram 模拟服务（验证 `ALERTS_ENABLED=0`、拒绝普通外部 HTTP 以及 `ALERT_MIN_INTERVAL`）、`tor-bridges.ps1` (`-VerifyConfig`、`-EnsureControl`、`-Apply`、`-Undo -DryRun`)、`bash -n`、`node --test tests/`、`validate_fortress_config.py` 和 `markdownlint-cli2`。
- **已知限制**：未测试向外部 Telegram 服务器的实时投递（已通过本地 HTTP 模拟服务验证）；由于本地主机未安装 Unbound，未测试实时 `privacy` 配置文件。

## [2.0.6] - 2026-11-30

### 新增

- **双语文档**：全部文档的英文镜像（`README.en.md`、`SECURITY.en.md`、`CONTRIBUTING.en.md`、`AUDITORIA.en.md`、`PROMPT-ANTIGRAVITY.en.md`、`CHANGELOG.en.md`、`docker/README.en.md` 以及 `docs/*.en.md` 文件），每个文档顶部均带有语言选择器。西班牙语仍为主要语言；未删除或重命名任何文件。

### 移除

- **私人电子邮件渠道**：撤回 `scripts/alert-email.ps1`、SMTP 配置以及 `.eml` 生成功能。电子邮件是与 DNS 服务器分离的事务；分析器将其告警保留在 `data/analyzer-events.jsonl` 和 `analyzer.log` 中。

### 变更

- **分析器 (`scripts/fortress-analyzer.ps1`)**：移除 `-NoEmail` 参数以及所有对电子邮件渠道的依赖。修复逻辑、状态和事件保持不变。
- **软件包版本**：`2.0.6`。

## [2.0.5] - 2026-11-30

### 新增

- **实时分析器 (`scripts/fortress-analyzer.ps1`)**：每分钟执行一次周期检查，带有 JSON 状态、JSONL 事件和轮转日志。它检查服务、UDP/TCP DNS、Tor SOCKS/DNSPort、适配器、防泄漏规则、心跳、CPU、RAM、磁盘、IPv6 以及 AdGuard 的直连情况。它负责修复服务、DNS、防火墙和上游；并在两次失败后结合冷却时间重启 AdGuard。
- **私人电子邮件 (`scripts/alert-email.ps1`)**：支持 TLS 和 DPAPI 密码的 SMTP、带有私有 ACL 的本地 `.eml` 消息以及位于 Git 之外的 `config/alert-email.json` 配置。若无 SMTP/收件人，则不会虚构账号：渠道已就绪，本地 `.eml` 为可用的投递方式。
- **文档 (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**：运行机制、状态、修复、SMTP 配置、限制和隐私模型。

### 变更

- **可选桥接 5336**：仅当 `AdGuardHome.yaml` 将其声明为上游时，watchdog、`fortress-health.ps1` 和第 23 项检查才需要它。在当前配置文件 (`127.0.0.1:5350`) 下，损坏的旧版桥接不再产生故障或阻断 AdGuard 验证。
- **`AdGuardHome_Fortress_Analyzer` 任务**：以 S4U 模式每分钟注册运行，隐藏窗口，单实例运行且限制时长为 5 分钟。卸载程序会将其移除。
- **软件包版本**：`2.0.5`。

### 修复

- **所有接口上的 IPv4/IPv6 DNS**：failsafe、安装程序和 `repair-system.ps1` 在每个带有 IP 的非环回适配器上设置 `127.0.0.1`，包括 Wi-Fi、虚拟和已断开的适配器。仅当 IPv6 协议栈启用时才添加 `::1`；当 `DisabledComponents=255` 时不触碰 IPv6，从而不会通过该协议发生泄漏。遗留在隐藏接口上的 `fec0:...` IPv6 DNS 服务器会被移除。
- **扩展的第 17 项检查**：要求 IPv4 `127.0.0.1`、IPv6 `::1`、AdGuard 监听 `::1:53` 以及一次真实的 IPv6 查询。套件仍为 23 项检查。

### 文档

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**：按接口更改 DNS 的范围、验证命令、限制和回滚方法。
- 更新了针对 Wi-Fi 和 IPv6 的 README 和故障排查文档。

## [2.0.4] - 2026-11-28

在 Windows 11 上完成对堡垒的全面验证，并修复了阻碍达到 23/23 的故障。

### 新增

- **文档化验证 (`docs/VERIFICACION-2026-11-28.md`)**：20/23 基线、根本原因、变更内容、最终 23/23 证据以及已知限制。
- **套件中健壮的 DNS 探测**：第 4、5、6 和 18 项测试使用带有显式超时、端口和 RCODE 的 `Test-FortressDnsQuery`，替代 `Resolve-DnsName -QuickTimeout`/`nslookup -port`。
- **合并修复 (`repair-system.ps1`)**：ACL、3000/9050 入站规则、S4U 任务、加固、主动 DNS 等待和清单。
- **DHCP 诊断 (`test-dhcp-mode.ps1`)**：在临时禁用规则的情况下测量 DHCP，并始终恢复为 `127.0.0.1`。
- **加固测试**：第 1/3 项测试拒绝环回之外的绑定；第 2 项测试要求确认 `IsTor`；第 14 项测试要求处于活动状态的 failsafe；第 16 项测试在缺少哈希时发出警告；第 19 项测试在 watchdog/guard 被禁用时发出警告；第 21 项测试在缺少 `integrity-check.ps1` 时发出警告。套件在任何 FAILED/WARN 时返回退出码 1；如果 DNS 未就绪，`repair-system.ps1` 返回退出码 1。

### 变更

- **Watchdog 和 guard** 以当前用户的 S4U/Highest 权限注册，而非 SYSTEM，因为 AdGuard 的 `permcheck` 会从 ACL 中移除 SYSTEM。
- **`repair-system.ps1`** 仅在指定 `-SetSystemDns` 时才更改系统 DNS；此前它在每次运行时都会将其固定为 `127.0.0.1`。
- **安装程序**复制 `fortress-health.ps1`、`fortress-doctor.ps1`、`dns-probe.js` 和 `set-adguard-upstreams.js`，并使用当前账户注册 watchdog。
- **第 17 项测试**在 DNS 为自动获取时返回 WARN：那是待处理的最终激活步骤，而非堡垒故障。

### 修复

- **心跳陈旧（第 13 项测试）**：修复 `watchdog.heartbeat` ACL 和活动的 watchdog 任务；在 10-22 秒内获得新鲜心跳。
- **拒绝访问 `fortress.manifest.json` 和 `edition-hardening.report.json`（第 21 项测试）**：为 Users 添加读取 ACL 并重新生成清单（38 个文件）。
- **挂起的 NetBIOS（第 22 项测试）**：为 Administrators 赋予 `network-hardening.state.json` 写入权限；`harden-network-protocols.ps1` 返回退出码 0。需要重启才能完全生效。

### 备注

- 当 `AdGuard_Block_Outbound_DNS_UDP/TCP` 规则处于活动状态时（Program=Any，RemotePort=53），自动 DNS (DHCP) 无法解析；正常功能状态为 `127.0.0.1`，且 `AdGuardHome_DNS_Failsafe` 会将其保持在该地址。在没有替代方案的情况下绝不能禁用它。
- 受控 DHCP 测试证实 `192.168.0.1` 路由器即使在防火墙开放时也会拒绝 DNS 查询；用户已批准最终的 `127.0.0.1` 状态。
- **软件包版本**：`2.0.4`。
- 最终套件结果：**23/23**。已随 2.0.4 版本提交发布至 `github.com/jpscalero/adguardhome-tor-dns-fortress` 的 `main` 分支。未自动创建 tag 或 release。

## [2.0.3] - 2026-11-26

安全补丁：关闭名称发现与 SMBv1，这是本地网络上投毒和凭据中继的经典路径。

### 新增

- **本地协议加固 (`scripts/harden-network-protocols.ps1`)**：禁用 LLMNR (`EnableMulticast=0`)、所有适配器上的基于 TCP/IP 的 NetBIOS (`NetbiosOptions=2`)、WPAD (`AutoDetect=0` 和 `DisableWpad=1`) 以及 SMBv1（服务端和客户端 `mrxsmb10`）。将原始状态保存在 `network-hardening.state.json` 中，并可通过 `-Undo` 还原；`-DryRun` 可在不触及任何配置的情况下显示状态。
- **新手安装指南 (`docs/INSTALACION-FACIL.md`)**：面向从未使用过 GitHub、PowerShell 或 Tor 的用户的分步指南，附带下载链接、SmartScreen 警告说明及基本故障排查。
- **双击安装程序 (`INSTALAR.cmd`)**：自动提权，准备在 AdGuard Home 向导中创建的用户，生成 `config\.env`，在缺失时下载便携版 Node，应用配置并启动服务。包含用于日常使用的 `COMPROBAR.cmd` 和 `DESINSTALAR.cmd`。
- **套件第 22 项检查**：验证 LLMNR、WPAD、NetBIOS 和 SMBv1。
- **DoH-over-Tor 桥接 (`scripts/doh-tor-bridge.js`)**：在 `127.0.0.1:5336` (UDP/TCP) 上监听 DNS，并通过 `127.0.0.1:9050` 经由 DoH 将其发送至 Quad9，验证 TLS 证书并转发 DO 位。AdGuard Home 不再向互联网打开直接的 DNS 连接。
- **套件第 23 项检查**：验证桥接、其监听器，以及 AdGuard 没有前往 53/443/853 的已建立直连。

### 变更

- **安装程序**：新增 `-SkipNetworkHardening` 开关；网络加固在浏览器隐私配置之后应用。默认 DNS 配置文件变为 `tor`，并注册每 5 分钟重复一次的 `AdGuardHome_Fortress_DoHBridge` 任务。`-SkipUnbound` 现在仅跳过 Unbound，不再跳过 DNS 配置文件。
- **卸载程序**：还原网络加固，并在使用 `-RemoveData` 时删除其状态。
- **测试套件**：从 21 项增至 23 项检查（第 22 项本地网络，第 23 项 DoH/Tor 桥接与直连泄漏）。
- **软件包版本**：`2.0.3`。

### 修复

- **通过 `http_proxy` 的 DNS 泄漏**：AdGuard Home 仅将 `http_proxy` 应用于其 HTTP 客户端。`dnsproxy` 不支持在上游中使用 `socks5://`，因此 DoH 查询曾直接发送至 Quad9/Cloudflare。现在 `tor`、`speed` 和 `censorship` 配置文件均指向本地桥接 `127.0.0.1:5336`；桥接是唯一与 `127.0.0.1:9050` 通信的组件。没有直接回退：如果桥接宕机，DNS 将故障关闭。DNSSEC 仍在 Quad9 验证，`.onion` 仍在 5350 上解析。
- **`Resolve-DnsName -Port` 错误**：PowerShell 5.1 没有该参数。Unbound 检查 (`setup-unbound.ps1`) 和测试套件现在使用 `nslookup -port=...`，它还能区分服务器的真实响应。

### 迁移说明

- 在旧版 `AdGuardHome.yaml` 上首次运行时会迁移 DNS 块：保留过滤器、用户和其余键，创建备份并使用 `--check-config` 进行验证。如果桥接未在 5336 上监听，则不会应用该配置文件。
- NetBIOS 和 SMBv1 可能需要重启才能完全生效。禁用 SMBv1 会中断非常老旧的机器（Windows XP/2003 及部分 NAS）：可使用 `harden-network-protocols.ps1 -Undo` 恢复。

## [2.0.2] - 2026-11-25

结清 2.0.1 的运维技术债并跃升至第 5 阶段：堡垒不再依赖第三方解析器，并能更好地抵御本地篡改。

### 新增

- **自有递归解析器 (`config/unbound.conf.template`、`scripts/setup-unbound.ps1`)**：Unbound 仅在 `127.0.0.1:5335` 上监听，从根服务器开始解析，使用 RFC 5011 信任锚验证 DNSSEC 且不写入查询日志。安装程序校验官方 ZIP 的 SHA256 并注册服务或任务；`-Undo` 可将其移除。
- **DNS 配置文件 (`scripts/apply-dns-profile.ps1`)**：`privacy`（自有递归）、`speed`（通过 Tor 并行 DoH）和 `censorship`（适用于恶劣网络环境的长超时 DoH）。仅重写 `FORTRESS-UPSTREAM` 块，创建备份，使用 `--check-config` 验证并在失败时回滚。`config/.env` 中新增 `DNS_PROFILE`。
- **防篡改层 (`scripts/protect-fortress.ps1`)**：对脚本/启动器为 Users 设置只读 ACL，并将 `config`、`data` 和 `logs` 设为 SYSTEM/Administrators 独占访问；自动恢复 AdGuardHome、tor、GoodbyeDPI 和 unbound；每 5 分钟重复一次的 watchdog；针对 3000、9050、9051、5350 和 5335 的入站防火墙规则。
- **Watchdog 守护 (`scripts/watchdog-guard.ps1`)**：每 10 分钟检查一次心跳，若 watchdog 任务消失则重新创建，启动服务，重新启用防泄漏规则并恢复被篡改的脚本。
- **SHA256 完整性 (`scripts/integrity-check.ps1`)**：脚本和二进制文件的清单及基线副本；支持 `-Create`、`-Verify` 和 `-Restore`。若哈希发生变化，套件将失败。
- **浏览器隐私 (`scripts/harden-browser-privacy.ps1`)**：Firefox 启用 `privacy.resistFingerprinting`（UTC 时区、en-US 区域设置）、cookie 隔离和禁用 WebRTC；Chrome/Edge 禁用第三方 cookie、禁用直连 WebRTC 并关闭 DoH。可使用 `-Undo` 还原。
- **21 项检查套件**：递归配置文件、强化任务、ACL 与服务恢复、完整性以及入站规则。
- **打包 CI**：对比 `git archive` 与 `git ls-files` 的作业，确保今后绝不会再发布不完整的 ZIP 包。

### 变更

- **发布 (`release.yml`)**：`workflow_dispatch` 要求使用已存在的 `vX.Y.Z` tag，精确检出，拒绝分支，计算标题 `# Fortress DNS <tag>` 并在发布前验证 ZIP 内容。
- **安装程序**：新增 `-Profile`、`-SkipUnbound`、`-SkipProtection` 和 `-SkipBrowserPrivacy` 开关；watchdog 注册为重复运行，并将 guard 添加到部署中。
- **卸载程序**：还原保护、浏览器隐私和 Unbound，并删除新增的入站规则。
- **软件包版本**：`2.0.2`。

### 修复

- **2.0.1 发布遗留问题**：手动发布不再能够打包 `main` 分支或继承上一版本的标题；发布正文改由 `docs/RELEASE-NOTES.md` 结合真实 tag 生成。

### 迁移说明

- 未移除任何功能。默认配置文件仍为 `speed`；要切换至递归模式：`scripts\setup-unbound.ps1 -PackagePath <zip>`，然后运行 `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`。
- 必须在 GitHub 上手动删除 `v2.0.0` 发布版本 (`gh release delete v2.0.0`)；这需要仓库权限，无法从工作流中自动执行。


- **凭据准备 (`scripts/preparar-config-inicial.ps1`)**：获取 AdGuard Home 向导创建的 bcrypt 哈希并将其注入加固模板中，无需用户手动编辑 YAML 或生成哈希。
- **自动服务 (`scripts/instalar-servicios.ps1`)**：注册并启动 AdGuard Home、Tor，以及在可用时启动 GoodbyeDPI。如果缺少 GoodbyeDPI，则会发出警告并继续。
- **按 Windows 版本划分的配置文件 (`scripts/windows-edition.ps1`)**：检测 Home、Pro、Pro for Workstations、Pro Education、Education、Enterprise、LTSC、IoT 和 Server；分配层级并决定应用哪些加固模块。
- **按版本加固 (`scripts/apply-edition-hardening.ps1`)**：在 Pro 或更高版本上应用防火墙日志记录、DNS 客户端日志记录和 Defender 审计 (ASR/NP/CFA)；检查 AppLocker、App Control、Credential Guard、BitLocker、Hyper-V/Sandbox 和 Application Guard 而不启用它们；生成 `edition-hardening.report.json` 并将可逆状态保存在 `edition-hardening.state.json` 中。支持 `-DryRun`、`-Undo` 和 `-Edition`。
- **版本文档 (`docs/EDICIONES-WINDOWS.md`)**：按版本划分的完整矩阵、以太网说明以及特殊情况（纯 IPv6、强制门户、VPN、虚拟适配器）。

### 变更

- **`install_fortress.ps1`**：新增 `-EditionProfile` 和 `-SkipEditionHardening` 开关；安装程序显示检测到的配置文件，复制版本脚本并在配置浏览器 DoH 之后应用相应的加固。
- **`install_fortress.ps1`**：新增 `-SkipDiagnostics` 开关，使简易安装程序在启动服务之后而非之前运行最终检查。
- **诊断套件 (`scripts/test_fortress.ps1`)**：在不改变现有检查的情况下显示 Windows 配置文件和版本加固摘要；新增第 17 项检查，验证在活动的物理适配器上 Windows 的真实 IPv4 DNS 指向 `127.0.0.1`。
- **卸载程序 (`scripts/uninstall_fortress.ps1`)**：在删除数据前使用 `apply-edition-hardening.ps1 -Undo` 还原版本加固。

### 修复

- **强制指定版本配置文件时的模块泄漏**：在 Pro 机器上使用 `-Edition Enterprise` 会启用 Enterprise 报告，而在 Home 上则可能启用防火墙日志记录、DNS 客户端日志记录和同一份报告，因为这些模块声明了 `Available = $true` 且仅检查请求的层级。现在真实版本始终会裁剪请求的配置文件（`Tier` 绝不会超过 `DetectedTier`），并且每个模块也会检查检测到的层级，因此 Home 机器不会运行 Pro 的任何模块，Pro 不会运行 Education 的任何模块，两者也都不会运行 Enterprise 报告。强制指定高于当前版本的配置文件将显示为 `(forced, limited to …)` 并附带可见警告。
- **控制台中的重音符号和字符乱码**：Windows PowerShell 5.1 使用 OEM 代码页输出，导致套件标题中出现 `T?nel`、`Resoluci?n` 和 `???`。新的 `scripts/console-utf8.ps1` 辅助脚本设置进程的 UTF-8 输出并由每个脚本加载，因此 `COMPROBAR.cmd` 和直接运行现在都能正确显示重音符号和盾牌图标，且不触及系统配置。
- **`.cmd` 文件中的管理员检查**：使用 `fltmc filters` 替代在 Windows Home 上不可靠的 `net session`。
- **PowerShell 脚本中的 UTF-8 BOM**：为缺少它的五个脚本添加了文件头，且 CI 现在在每次运行时都会对此进行验证。
- **Firefox DoH (`harden-browser-doh.ps1`)**：无 BOM 写入 `policies.json`，在修改前保留 `.fortress-bak` 副本，`-Undo` 会恢复该副本或仅删除 `DNSOverHTTPS`，而不删除其他策略。
- **服务 (`instalar-servicios.ps1`)**：AdGuard Home 从其自身文件夹安装，且如果 Tor、AdGuard 或 GoodbyeDPI 已在运行，脚本不再报错；可安全重复执行。
- **文档**：README 的示例输出反映了真实的 16 项检查，解析器描述与模板一致，且诱饵警告被记录为 `WARNING` 而非 `FAILED`。

## [2.0.1] - 2026-11-24

### 修复

- **不完整的发布包**：工作流从手动列表中复制文件夹，导致 2.0.0 ZIP 缺少 `docker/` 或 `.github/`（62 项中仅 50 项）。现已改用 `git archive`，精确打包受版本控制的文件且绝不会遗漏任何内容。

## [2.0.0] - 2026-11-24

巩固生产环境中已验证的修复以及待实现的隐私改进。未移除任何功能：1.0.0 的所有功能仍然可用。

### 新增

- **网络故障保护 (`scripts/failsafe-dns.ps1`)**：每两分钟对 53 端口进行一次 TCP 探测检查。如果 AdGuard 有响应，则恢复 `127.0.0.1` 和防泄漏规则；如果无响应，则切换至紧急模式（公共 DNS 并关闭规则）。绝不会覆盖非堡垒设定的外部 DNS，并支持 `-DryRun`、`-Trace` 和 `-Restore`。
- **机密信息加固 (`scripts/harden-env-acl.ps1`)**：移除 `config/.env` 的继承权限，仅保留 SYSTEM、Administrators 和所有者，并保存原始 ACL 以便通过 `-Restore` 还原。
- **经过校验的便携版 Node (`scripts/bootstrap-node-portable.ps1`)**：下载官方 ZIP，对照 `SHASUMS256.txt` 校验 SHA256，并将其放置在 `<fortress>\node` 中而不触碰注册表（避免 MSI 错误 1603）。
- **健壮的启动器**：`launchers/start_ai_guard.cmd`、`start_decoy.cmd`、`ocultar_guardia.vbs` 和 `ocultar_decoy.vbs` 能够解析路径和便携版 `node.exe`，在 watchdog 以 SYSTEM 身份运行它们时同样适用。
- **禁用浏览器 DoH (`scripts/harden-browser-doh.ps1`)**：为 Chrome、Edge 和 Firefox 设置策略使其不绕过 AdGuard Home，支持 `-Undo`。
- **哨兵中的 `AI_MODE`**：`off`、`local` (Ollama)、`aggregate`（加盐哈希，默认）和 `full`。在 `aggregate` 模式下域名绝不会离开本机。
- **扩展的防泄漏规则**：除 53/UDP 和 53/TCP 外，增加对 853/TCP (DoT) 和 5353/UDP (mDNS) 的出站阻断。
- **16 项检查套件**：`.env` ACL、853/mDNS 规则、心跳新鲜度、failsafe 任务、DoH 策略和二进制完整性。
- **卸载程序 (`scripts/uninstall_fortress.ps1`)**：撤销任务、规则、DNS、策略和 ACL，支持 `-DryRun` 和可选的 `-RemoveData`。
- **无网络单元测试 (`tests/*.test.js`)**：使用 `node --test` 测试熵、apex、信标 (beaconing)、脱敏以及本地启发式规则。
- **真正的 CI**：PowerShell 工作流（语法 + PSScriptAnalyzer）、Node（语法 + 测试）、配置不变量、gitleaks、actionlint 和 markdownlint。按 tag 自动发布并附带 `SHA256SUMS`。
- **模板**：漏洞与改进 issue 模板、PR 模板、`CODEOWNERS`、`dependabot.yml`、第三方 `NOTICE` 以及 `docs/LIMITS.md`。
- **Docker/Linux 配置文件**：位于 `docker/` (AdGuard Home + Tor) 和 `docs/LINUX.md`。

### 变更

- **无重启循环的 Watchdog**：在启动哨兵前检查凭据和 `AI_MODE`，检测正在运行中的启动器并应用 5 分钟冷却时间。消除了生产环境中观察到的 `wscript` 进程泄漏（188 个进程）。
- **`install_fortress.ps1`**：新增 `-DryRun`、`-SkipEnvAcl`、`-SkipBrowserDoh`，复制新脚本，并在安装结束时注册 failsafe 任务和设置 `.env` ACL。
- **`torrc.template`**：在 `SocksPort` 上启用 `IsolateSOCKSAuth` 并设置 `ClientUseIPv6 0` 以避免静默电路超时。
- **套件**：从 10 项检查增至 16 项检查并更新标题。

### 修复

- **机密信息读取泄漏**：`config/.env` 继承的 ACL 中包含应用程序容器 SID (`S-1-15-3-...`)，使得打包应用程序可以读取 Gemini 密钥和面板密码。
- **无凭据时的哨兵**：不再陷入无限重启循环；仅警告一次并等待五分钟。
- **无密钥时的 `AI_MODE=aggregate`**：回退至本地启发式规则而非直接失败。

## [1.0.0] - 2026-09-30

### 新增
- **按上游配置的 Tor SOCKS5 隧道 (`AdGuardHome.template.yaml`)**：将所有上游 DNS 请求严格路由至 Tor 的本地 SOCKS5 代理 (`[https://...] socks5://127.0.0.1:9050`)，确保 DoH 解析器永远无法观测到真实源 IP 地址。
- **诊断套件扩展至 10 项测试 (`scripts/test_fortress.ps1`)**：自动验证 53 端口 UDP、Tor SOCKS5 代理 (9050)、Tor 原生 DNS (5350)、本地解析、`.onion` 虚拟 IP 映射、遥测/DGA 拦截、GoodbyeDPI 驱动、AI 哨兵、诱饵生成器以及 SharedAccess 状态。
- **Watchdog 中的心跳与弹性 (`scripts/watchdog.ps1`)**：受未处理异常保护的中心循环，配有用于审计错过周期的 `watchdog.heartbeat` 文件，并支持通过 `TOR_CONTROL_PASSWORD` 在 9051 端口进行 Tor 电路轮换 (`SIGNAL NEWNYM`)。
- **诱饵中的初始验证与混合池 (`scripts/decoy_dns.js`)**：使用指数退避算法针对 `127.0.0.1` 进行初始连通性检查，并采用混合池（70% 学术网站 / 30% 热门网络流量）实现流量多样化以缓解指纹识别。
- **仓库策略**：新增包含负责任披露流程的 `SECURITY.md`，以及包含带 BOM 的 UTF-8 编码规范和标准库 TypeScript/JavaScript 规范的 `CONTRIBUTING.md`。
- **可逆性文档**：在 `docs/WINDOWS_PORT_53_FIX.md` 中新增章节，详细说明恢复原始 Windows 配置及 `SharedAccess` 服务的步骤。

### 变更
- **便携式参数化 (`tools/*.js` 和 `launchers/*.vbs`)**：将硬编码路径 `C:\AdGuardHome` 替换为 `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`，并在所有静默 VBScript 启动器中通过 `FileSystemObject` 实现动态路径解析。
- **Tor 优化 (`config/torrc.template`)**：调整 `MaxCircuitDirtiness 1800`（30 分钟以避免过度电路切换），启用 `ControlPort 127.0.0.1:9051`，添加 `HashedControlPassword` 加密说明、抗审查网桥 (`UseBridges`) 配置以及每项指令的文档说明。
- **软件包元数据 (`package.json`)**：定义 `"engines": { "node": ">=18" }`、检查脚本、提示性 `postinstall` 警告、仓库、问题反馈和主页链接。
- **安全的 53 端口仲裁 (`scripts/watchdog.ps1`)**：授权进程放行列表 (`dnscache`、`svchost`、`wslhost`、`wslrelay`、`AdGuardHome`)，避免误杀操作系统核心服务。
- **健壮的 HTTP 客户端 (`scripts/ai_dns_guard.js`)**：专用 HTTP/HTTPS 代理 (`keepAlive: false`, `maxSockets: 4`)，在连接中止或超时时强制销毁套接字，并捕获 `SIGINT`/`SIGTERM` 信号以实现有序关闭。

### 修复
- **PowerShell 脚本的带 BOM UTF-8 编码**：将 `install_fortress.ps1`、`watchdog.ps1` 和 `test_fortress.ps1` 转换为带 BOM 的 UTF-8 (`0xEF, 0xBB, 0xBF`)，修复了 Windows PowerShell 5.1 上的阻塞性语法错误。
- **移除破坏性的 `ServiceDll` 变更**：从安装程序中移除了 `ServiceDll = ipnathlp.dll.disabled` 修改，采用基于 `IcsDnsEnabled=0` 和移除触发器的干净方案，不再损坏系统组件。
- **`.env` 处理**：改进环境变量正则表达式解析器，以跳过注释并清除值中的引号。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md)。
