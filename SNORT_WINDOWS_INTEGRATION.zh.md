# Windows 11 原生 Snort 2.9.x IDS 集成（"The Fortress"）

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **状态：** 已在 Windows 11 Pro 上验证并投入运行的被动 IDS 模式集成，不会干扰 AdGuard Home（`127.0.0.1:53` / `::1:53`）、Tor SOCKS5（`127.0.0.1:9050`）或 GoodbyeDPI（`WinDivert64.sys`）。

---

## 1. 已部署的版本与组件

| 组件 | 已验证版本 / 内部版本 | 路径 / 服务 |
| :--- | :--- | :--- |
| **操作系统** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Windows 主机 |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)`（`PCRE 8.10`、`ZLIB 1.2.11`） | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89`（`npcap.sys 1.89`、`wpcap.dll 1.10.7`） | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`、`WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI` 服务（`Running`，与 `npcap` 共存） |
| **AdGuard Home** | 仅绑定到 `127.0.0.1:53` 和 `::1:53` (TCP/UDP) | `AdGuardHome` 服务（`Running`） |
| **Tor** | SOCKS5 `127.0.0.1:9050` · 控制端口 `9051` · DNSPort `5350` | `tor` 服务（`Running`） |

---

## 2. 路径、服务和计划任务映射

### 仓库文件

- **Snort 安装与集成脚本：** `scripts/setup-snort.ps1`（自动检测活动 LAN 适配器、子网、本地 IP、网关及 NPF 路径；支持 `-DryRun` 和 `-Undo`）。
- **配置模板：** `config/snort.conf.template`（生成 `C:\Snort\etc\snort.conf`）。
- **版本化本地规则：** `config/local.rules`（27 条活动的单行规则，SID `1000001`–`1000081`，使用 `$HOME_NET`、`$LOCAL_IP` 和 `$GATEWAY_IP` 变量）。
- **安全推送监视器（`ntfy`）：** `scripts/snort-notify.ps1`（部署至 `C:\Snort\snort-notify.ps1`）。
- **日志轮转：** `scripts/snort-logrotate.ps1`（部署至 `C:\Snort\snort-logrotate.ps1`）。
- **The Fortress 看门狗：** `scripts/watchdog.ps1`（部署至 `C:\AdGuardHome\watchdog.ps1`）。
- **一键验证：** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`。
- **完整回滚：** `revert_snort.ps1`。

### 生产环境文件（`C:\Snort` 和 `C:\AdGuardHome`）

- **Snort 二进制文件：** `C:\Snort\bin\snort.exe`（Snort 安装程序附带的 32 位 WinPcap DLL 已被移至 `C:\Snort\bin\legacy-x86-winpcap-bak\`，以确保加载 x64 Npcap DLL）。
- **配置文件：** `C:\Snort\etc\snort.conf`（原始备份位于 `C:\Snort\etc\snort.conf.orig`）。
- **本地规则：** `C:\Snort\rules\local.rules`。
- **预处理器：** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` 和 `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`。
- **告警日志（唯一真实来源）：** `C:\Snort\log\alert.ids`。
- **轮转归档：** `C:\Snort\log\archive\alert-*.ids.zip`。
- **DPAPI 加密的 ntfy 配置：** `C:\Snort\etc\notify.env`（ACL 限制为 `SYSTEM`、`Administrators` 以及 `LOCAL SERVICE` / `S-1-5-19` 只读）。
- **监视器日志：** `C:\Snort\log\notify\snort-notify.log`。
- **Snort 安装前备份与清单：** `C:\AdGuardHome\backup-pre-snort\` 和 `C:\AdGuardHome\fortress.manifest.json`。

### 服务和计划任务

- **Windows 服务 `SnortIDS`**（NSSM，`Automatic`，依赖 `npcap`，`AppDirectory=C:\Snort\bin`）：

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **任务 `Snort_Notify_Watcher`**：在启动时以最低权限账户 `S-1-5-19`（`LOCAL SERVICE`）运行 `C:\Snort\snort-notify.ps1`（失败时自动重启，通过 `FileShare.ReadWrite | Delete` 读取，通用告警去重 `20 s` / 发现类告警去重 `60 s`，每 `15 s` 突发上限 6 次推送并启用事件批处理）。
- **任务 `Snort_LogRotate`**：每天 `03:30` 及每 `6 h` 运行 `C:\Snort\snort-logrotate.ps1`（当 `alert.ids` `> 10 MB` 或指定 `-Force` 时进行轮转并压缩，保留 14 个 `.zip` 归档，清除 `> 24 h` 的抓包文件 `snort.log.*`）。
- **任务 `AdGuardHome_Fortress_Watchdog`**：监控 `SnortIDS`、`snort.exe` 进程、`C:\Snort\log\alert.ids` 的存在性/增长情况以及 `snort-notify.ps1`（`Snort_Notify_Watcher`）进程。

---

## 3. 在新机器上部署

1. 安装 **Npcap**（启用 *Loopback Support*，保持 `WinDivert` 不变）并将 **Snort 2.9.x Win64** 安装到 `C:\Snort`（如果尚未安装，可通过参数传入本地安装程序路径）。
2. 以管理员身份运行：

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. 双击 **`COMPROBAR_SNORT.cmd`**（或运行 `verify_snort.ps1`）以验证所有配置。

---

## 4. NPF 接口与 Windows 11 限制

`snort -W` 的相关输出（要求系统 `PATH` 中包含 `C:\Windows\System32\Npcap` 和 `C:\Snort\bin`）：

| 角色 | 典型接口 | NPF 路径 | 用途 |
| :---: | :--- | :--- | :--- |
| **主接口** | 活动物理适配器（`Wi-Fi` / `Ethernet`） | `\Device\NPF_{<INTERFACE_GUID>}` | **`SnortIDS` 服务**：`<SUBRED_LAN>` 子网、出站流量、DNS/DoT 泄漏、LAN 发现 |
| **可选** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **按需使用**：`127.0.0.1` 流量（AdGuard `127.0.0.1:53`、Tor `9050`、针对 `<IP_LOCAL>` 的本地测试） |

### 技术说明与已知限制

1. **官方 Snort 2.9.20 Win64 安装程序中的 32 位 DLL：** `Snort_2_9_20_Installer.x64.exe` 会安装 64 位的 `snort.exe` 和 `lib\`，但同时会在 `C:\Snort\bin\` 中释放 32 位的 `wpcap.dll`、`Packet.dll`、`WanPacket.dll` 和 `npptools.dll`。将它们移至 `legacy-x86-winpcap-bak\`，并在 `PATH` 和 `AppEnvironmentExtra` 中前置 `C:\Windows\System32\Npcap`，可确保 Snort 加载真正的 x64 Npcap（`1.89`）DLL 而不影响 `WinDivert`。
2. **Windows 网卡上的校验和卸载：** `snort.conf.template` 设置了 `config checksum_mode: none`，以防止在硬件校验和卸载之前被 Npcap 捕获的出站数据包被 Snort 静默丢弃。
3. **环回流量（`127.0.0.1`）以及对 `<IP_LOCAL>` 的自连接：** 在 Windows 上，主机自身发往 `127.0.0.1` 或其自身 IP 的连接会经过 `\Device\NPF_Loopback`，而不是物理网卡。持久化服务监听物理适配器，以避免来自 `decoy_dns.js` / `doh-tor-bridge.js` 的持续干扰以及对 `alert.ids` 的竞争。如需按需检查环回流量：

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Wi-Fi 混杂模式（802.11 Managed Mode）：** 在 Wi-Fi 上使用 Npcap（`Dot11Support=0`）时，Snort 可以被动捕获 LAN 上真实的第三方**组播/广播/二层**流量（已通过发往 `224.0.0.251:5353` / `ff02::fb:5353` 的第三方 IPv4/IPv6 mDNS 帧验证）。在未开启监听模式（Monitor Mode）或非有线以太网的 802.11 基础架构模式下，Wi-Fi 固件会丢弃仅发往其他 LAN MAC 地址的单播流量。
5. **与 Windows 防火墙（WFP）和 AdGuard Home 的交互：**
   - `AdGuard_Block_Outbound_DNS_UDP/TCP` 规则会在流量到达 Npcap 的 LWF 驱动程序之前在 WFP 层阻止出站 DNS；如果防火墙被禁用或绕过，Snort 将作为第二层检测机制。
   - AdGuard Home 通过在 DNS（`127.0.0.1:53`）层返回 `0.0.0.0` 来拦截已配置的域名；如果客户端尝试使用带有受监控 `Host` 标头或 SNI 的 IP 直接发起 HTTP/HTTPS 连接，即使 `GoodbyeDPI` 处于活动状态，Snort 仍能检测到它。

---

## 5. `config/local.rules` 中的规则摘要

| SID | 协议 / 流向 | 描述 / 消息 |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP（`any`、`53`、`80,443,8080`） | 访问 `facebook`（HTTP/SNI/DNS）和受监控域名（`instagram`、`tiktok`、`pastebin.com`） |
| `1000010`–`1000011` | ICMP（`itype:8`） | `"Haciendo ping entre equipos de la red"`（`$HOME_NET -> $HOME_NET`）和外部 ping |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"`（SYN、FIN、XMAS、NULL、`Nmap` 载荷）和 LAN 扫描 |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`、`5355`、`[137,138]` | `"Tráfico de descubrimiento local detectado"`（mDNS、LLMNR、NBT-NS） |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"`（`content:"wpad"; nocase;`） |
| `1000080`–`1000081` | TCP | Tor 之外的 DoT（`853`）泄漏以及针对 Fortress 内部端口（`3000,5335,5336,5350,9050,9051`）的外部探测 |

---

## 6. 验证结果

| # | 必检项 | 结果 | 观察到的证据 |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` 和 `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 列出 10 个 NPF 接口（物理适配器 + `NPF_Loopback`） |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `27 Snort rules read` · `Snort successfully validated the configuration!`（`ExitCode: 0`） |
| 3a | ICMP 规则（向网关发送 `ping`） | **PASS** | `SID 1000010`：`"Haciendo ping entre equipos de la red"` 已记录在 `C:\Snort\log\alert.ids` |
| 3b | Nmap 规则（SYN、FIN、XMAS、NULL、Payload）与 SSH `:22` | **PASS** | `SID 1000020`、`1000030` 通过 `\Device\NPF_Loopback` 上的 TCP 套接字触发；`SID 1000020`–`1000027`、`1000030`、`1000081` 通过 L2 `wpcap.dll` 帧在物理适配器（`alert.ids`）上触发 |
| 3c | RDP 规则（`:3389`） | **PASS** | `SID 1000040`：`"Intento de conexión RDP"` 通过物理适配器和 Loopback 上的 TCP 套接字触发 |
| 3d | 受监控域名（`facebook`、`instagram`、`tiktok`、`pastebin.com`） | **PASS** | `SID 1000001`、`1000003`、`1000004`、`1000005` 通过 HTTP TCP `:80` 触发，且 `SID 1000002`（DNS UDP `:53`）在 Loopback 上触发 |
| 3e | DNS（`:53`）与 DoT（`:853`）泄漏 | **PASS** | WFP 防火墙在出站 UDP `:53` 套接字到达物理适配器之前将其拦截；通过 `wpcap.dll` 在 `alert.ids` 中验证了 `SID 1000050`、`1000051` 和 `1000080` |
| 3f | 本地发现与 WPAD | **PASS** | `SID 1000060`（被动 LAN mDNS）、`SID 1000061`（LLMNR `:5355`）、`SID 1000062`（NBT-NS `:137`）、`SID 1000070` 和 `SID 1000071`（WPAD UDP/TCP）已记录在 `alert.ids` |
| 4 | 混杂模式 / 第三方 LAN 流量 | **PASS (802.11 限制)** | 被动捕获到第三方 IPv4/IPv6 mDNS 组播帧；在未开启监听模式的情况下，802.11 第三方单播受限于 Wi-Fi 固件 |
| 5 | `C:\Snort\log\alert.ids` 与轮转 | **PASS** | 测试期间 `alert.ids` 处于活动状态且持续增长；已验证 `snort-logrotate.ps1`（`ExitCode: 0`）和 zip 归档 `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | 持久化 Windows 服务与看门狗 | **PASS** | `SnortIDS`（`Automatic`、`Running`）；执行 `Stop-Service SnortIDS -Force` 后，`watchdog.ps1` 在 **4 s** 内将其恢复并记录 `SNORT_RESTART`；`integrity-check.ps1 -Verify` 正常（`49` 个文件） |
| 7 | 安全推送通知（`ntfy`） | **PASS** | 手动测试（`snort-notify.ps1 -Test`）和真实告警均通过 `tor-socks5` 发送（支持直接 HTTPS 回退）；突发上限为 6 次/`15 s`，按 SID 去重 `20 s`/`60 s`；内部 IP 已脱敏（`LAN(.xxx)`、`LAN-IPv6`） |
| 8 | 与 The Fortress 共存及延迟 | **PASS** | `test_fortress.ps1` **28/28 OK**，且 `verify_snort.ps1` **28/28 OK**；`AdGuardHome`、`tor`、`GoodbyeDPI`、`npcap`、`WinDivert` 均为 `Running`；本地 DNS `40 ms`（未缓存）/ `1 ms`（已缓存）；Tor 出口 `223 ms` |

---

## 7. 管理安全 ntfy 通道与主题轮转

高熵随机主题（`fortress-snort-<32 hex>`）使用 **DPAPI（`LocalMachine`）** 加密保存在 `C:\Snort\etc\notify.env` 中，绝不会写入日志或源代码。

- **查看当前订阅 URL**（仅限管理员，用于在 `ntfy` 移动应用中订阅）：

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **以密码学方式轮转主题**（生成新的 128 位主题、重新加密 `notify.env` 并重启监视器）：

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **发送手动测试推送：**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. 完整回滚

要在不触动 `AdGuardHome`、`tor`、`GoodbyeDPI`、`WinDivert` 或 `Npcap` 的情况下干净地移除 Snort 集成（包括服务、计划任务、监视器进程、添加的 `PATH` 条目、`C:\Snort` 文件夹，并恢复原始 `watchdog.ps1` + `fortress.manifest.json`）：

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md)。
