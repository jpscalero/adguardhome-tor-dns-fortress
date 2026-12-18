# 堡垒（Fortress）验证与修复 — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**软件包版本：`2.0.4`。**

## 结果

在修复 ACL、心跳、NetBIOS 以及 DNS 测试的健壮性问题后，完整测试套件以 **23/23 项测试全部通过** 的结果完成。

- **修复前：** 20/23。
- **修复后：** 23/23。
- **系统 DNS：** `127.0.0.1`（AdGuard Home）。
- **互联网连接：** 通过 AdGuard/Tor 正常工作；`example.com` 可正常解析。
- **服务：** AdGuard Home、Tor SOCKS5 `9050`、Tor 原生 DNS `5350`、DoH 桥接 `5336` 以及看门狗（watchdog）均处于活动状态。
- **清单（Manifest）：** 38 个文件，已重新生成且可读。
- **NetBIOS/SMBv1：** 已禁用；仍需重启一次以使 NetBIOS 更改完全生效。

> **关于 DNS 的重要说明：** 本轮测试开始时，以太网（Ethernet）适配器已将 `127.0.0.1` 设为 DNS。曾尝试将其恢复为 DHCP 以遵守不手动设置 DNS 的条件，但故障保护（`AdGuardHome_DNS_Failsafe`）再次应用了该设置，此外 `AdGuard_Block_Outbound_DNS_UDP/TCP` 规则会拦截**任何**程序对 53 端口的访问。使用 DHCP 时系统会失去域名解析能力；使用 `127.0.0.1` 时则一切正常。为避免中断互联网连接，保留了 `127.0.0.1`。并未留下任何新配置：这是故障保护持续维持的既有状态。

## 基线

初始运行结果：

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

从用户账户读取 `edition-hardening.report.json` 和 `fortress.manifest.json` 时也出现了拒绝访问（Access-denied）错误。

## 根本原因与修复方案

### 1. 心跳陈旧（测试 13）

**原因：** 看门狗以 `SYSTEM` 身份运行。AdGuard Home 的 `permcheck` 在启动时会从目录 ACL 中移除 `SYSTEM` 条目，导致该进程无法再写入 `watchdog.heartbeat`。此外，`AdGuardHome_Fortress_Watchdog` 任务处于停止状态。

**修复：**

- 使用 `ARCKANGEL\jpsca` 账户重新注册看门狗（watchdog）与守护任务（guard），配置 `LogonType = S4U` 和 `RunLevel = Highest`，而非以 `SYSTEM` 运行。
- `watchdog.heartbeat` 的所有者更改为 Administrators 组，授予 Administrators 写入权限和 Users 读取权限，同时保留 SYSTEM 的写入权限。
- 重启看门狗；心跳在 10 秒时验证通过，随后在最终测试套件中于 3 秒时验证通过。

### 2. 清单和报告拒绝访问（测试 21）

**原因：** 诊断 JSON 文件的 ACL 未包含 `BUILTIN\Users` 的读取权限；而测试套件是在无提权状态下运行的。

**修复：**

- 对 `fortress.manifest.json`、`edition-hardening.report.json`、`network-hardening.state.json` 和 `watchdog.heartbeat` 使用 `takeown /A` 和带有 SID 的 `icacls`（`*S-1-5-32-545:R`、`*S-1-5-32-544:F`、`*S-1-5-18:F`）。
- 使用 `integrity-check.ps1 -Create` 重新生成清单；共 38 个文件。
- 清单与报告现已支持在无提权的情况下读取。

### 3. 待生效的 NetBIOS（测试 22）

**原因：** 由于 `network-hardening.state.json` 没有对 Administrators 的写入权限，加固未能完成。

**修复：**

- 修复了状态文件的 ACL，并运行了 `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome`，以退出码 0 完成。
- 已禁用 LLMNR、WPAD、基于 TCP/IP 的 NetBIOS（1 个适配器）以及 SMBv1 服务器。
- **待办：** 重启以使 NetBIOS 和 SMBv1 完全生效；注册表状态已经正确。

### 4. 脆弱的 DNS 测试（测试 4、5、6 和 18）

**原因：** 套件之前使用 `Resolve-DnsName -QuickTimeout` 和 `nslookup -port`，它们在不同 Windows 版本上不可靠，可能导致误报或挂起。

**修复：**

- 检查改用来自 `fortress-health.ps1` 的 `Test-FortressDnsQuery`：执行真实 DNS 查询，并带有显式超时、显式端口和 RCODE 校验。
- 测试 5（`.onion`）和测试 6（NXDOMAIN）使用相同的探测逻辑。
- 测试 18 针对 5335/5336 端口使用该探测，不再依赖 `nslookup`。
- 如果 DNS 为自动获取，测试 17 返回 **WARN**：这是尚待执行的最终激活步骤，并非堡垒故障。配置为 `127.0.0.1` 时返回 OK。
- 误报审查：测试 1/3 拒绝回环地址之外的绑定；测试 2 要求通过 3 次重试和 15 秒超时来确认 `IsTor`（首个 Tor 链路可能需要一定时间）；测试 14 要求故障保护处于活动状态；测试 16 在哈希缺失时发出警告；测试 19 在看门狗/守护任务被禁用时发出警告；测试 21 在 `integrity-check.ps1` 缺失时发出警告。

### 5. 以 SYSTEM 运行的看门狗与守护任务

**原因：** AdGuard 的 ACL 会移除 SYSTEM；守护任务和看门狗可能会失去写入日志/心跳的权限。

**修复：**

- 当不以 SYSTEM 运行时，`watchdog.ps1` 和 `install_fortress.ps1` 会使用当前用户（S4U，Highest）注册任务。
- 守护任务保留提权逻辑，但在正常安装中不再强制使用 SYSTEM。
- 每次循环开始时都会写入心跳；写入失败不会中止看门狗。

### 6. `repair-system.ps1` 在未提示的情况下修改了 DNS

**原因：** 该脚本每次运行时都会将每个 IPv4 适配器的 DNS 固定为 `127.0.0.1`。这就是恢复为 DHCP 后以太网仍保持手动 DNS 设置的原因。

**修复：**

- 新增 `-SetSystemDns` 参数。未指定该参数时，脚本**不会修改 DNS**，并在日志中留下一条提示信息。
- 最终激活必须显式执行：
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`。
- 安装程序在安装过程中仍会将 DNS 固定为 `127.0.0.1`；这是堡垒的预期行为。

### 7. 在防泄漏规则下自动 DNS 不可行

**证据：** 执行 `Set-DnsClientServerAddress -ResetServerAddresses` 后，接口在 DHCP 激活状态下保持为 `192.168.0.1`，但是：

- `Resolve-DnsName example.com` 超时。
- `Resolve-DnsName example.com -Server 192.168.0.1` 同样超时。
- `Resolve-DnsName example.com -Server 9.9.9.9` 同样超时。
- `Resolve-DnsName example.com -Server 127.0.0.1` 返回 `104.20.23.154`。
- 故障保护日志在 17:40 显示：
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`。

`AdGuard_Block_Outbound_DNS_UDP` 和 `AdGuard_Block_Outbound_DNS_TCP` 规则设置为 `Program = Any`、`RemoteAddress = Any` 和 `RemotePort = 53`；它们会拦截除 AdGuard 监听的回环地址以外的所有 DNS 流量。因此正常工作的状态就是 `127.0.0.1`。`AdGuardHome_DNS_Failsafe` 故障保护（不同于已禁用的 `AdGuardHome_Fortress_Failsafe`）每隔几分钟会重新应用该配置。

**决定：** 在未进行隐私审查前，不要禁用该故障保护或开放 53 端口；这样做会使系统无法解析域名或造成 DNS 泄漏。

### 8. 受控 DHCP 测试（17:48）

在 `finally` 块中配置自动恢复的情况下运行了 `test-dhcp-mode.ps1`：

- 暂停了 `AdGuardHome_DNS_Failsafe`、守护任务和看门狗。
- 临时禁用了 `AdGuard_Block_Outbound_DNS_UDP/TCP`。
- 将以太网设为使用 DNS `192.168.0.1` 的 DHCP 模式。
- 路由器的 TCP 53 端口响应为 `True`，但 DNS 查询被**拒绝**（`REFUSED`）。
- 系统与 HTTPS 均告失败；脚本立即恢复了规则、计划任务和 `127.0.0.1`。
- 用户明确批准了最终的 `127.0.0.1` 状态。

结论：路由器不提供可用的 DNS；在此网络中，若不更改路由器设置或允许直连公共 DNS，DHCP 无法完成域名解析。`127.0.0.1` 状态是经过批准且唯一可用的工作状态。

## 仓库变更

| 文件 | 变更内容 |
|---|---|
| `scripts/test_fortress.ps1` | 在测试 4/5/6/18 中使用真实 DNS 探测；消除测试 1/2/3/14/16/19/21 的误报；测试 17 如实报告 WARN |
| `scripts/watchdog.ps1` | 非 SYSTEM 环境下使用 S4U 用户运行守护任务；校验现有心跳 |
| `scripts/install_fortress.ps1` | 复制 `fortress-health.ps1`、`fortress-doctor.ps1`、`repair-system.ps1`、`dns-probe.js` 和 `set-adguard-upstreams.js`；使用 S4U 用户配置看门狗 |
| `scripts/repair-system.ps1` | 整合功能：ACL、入站规则 3000/9050、S4U 任务、加固、DNS 等待和清单。`-SetSystemDns` 将 DNS 固定为 `127.0.0.1`；不带该标志时不修改 DNS |
| `scripts/test-dhcp-mode.ps1` | 带自动恢复功能的 DHCP 诊断脚本；不属于常规运行时的一部分 |
| `docs/VERIFICACION-2026-11-28.md` | 本文档 |
| `README.md`、`CHANGELOG.md`、`docs/TROUBLESHOOTING.md` | 参考说明与诊断信息 |

部署到 `C:\AdGuardHome` 的副本：`test_fortress.ps1`、`fortress-health.ps1`、`watchdog.ps1` 和 `repair-system.ps1`。临时修补程序已移除；DHCP 诊断脚本仅保留在仓库中，不复制到运行时目录。

## 最终证据

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

现在该套件仅在 `$passed -eq $total` 时返回 **exit 0**。任何 `FAILED` 或 `WARN` 都会产生 **exit 1**，从而防止 CI 或脚本将未完整通过的套件误判为成功。如果修复后 AdGuard 仍无法解析，`repair-system.ps1` 同样会以 **exit 1** 退出。

复现命令：

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

输出保存在 [test-final-20261128.txt](test-final-20261128.txt) 和 `C:\AdGuardHome\data\test-final-20261128.txt` 中。

## 限制与后续步骤

1. **重启 Windows** 以完成 NetBIOS/SMBv1 配置生效。套件已经读取到正确的状态，但适配器在重启前可能仍保留 NetBIOS。
2. **工作时间请勿运行** `test-dhcp-mode.ps1`：它会暂时禁用防泄漏规则以测试 DHCP。虽然它会自动恢复，但它不是生产脚本。最终 DNS 应通过 `repair-system.ps1 -SetSystemDns` 显式设置。
3. 在没有替代方案的情况下，**请勿禁用 `AdGuardHome_DNS_Failsafe`**：它是负责在 AdGuard 响应时将 DNS 维持在 `127.0.0.1` 的组件。
4. **AdGuard 日志：** `C:\AdGuardHome\AdGuardHome.log` 保留了旧条目，当前服务不再向该文件写入；这不影响测试套件。如果需要排查服务诊断信息，请检查 `log.file` 配置。
5. **GitHub：** 已随 2.0.4 版本提交发布到 `github.com/jpscalero/adguardhome-tor-dns-fortress` 的 `main` 分支。未自动创建标签（tag）或发行版（release）。

## 仓库与发布

- 远程仓库：`https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`（`origin`，`main` 分支）。
- 状态：已随 2.0.4 版本提交发布到 `main`；包含此前工作树中待提交的堡垒变更。
- 未自动创建标签或发行版。GitHub 发行版在向现有标签派发 `release.yml` 工作流时生成。

## 如何回滚

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

回滚前，请先导出 `AdGuardHome.yaml` 和 `config\.env` 的副本；清单无法替代数据备份。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
