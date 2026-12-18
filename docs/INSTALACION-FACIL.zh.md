# 简易安装指南（新手适用）

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

本指南适用于**从未用过 GitHub、PowerShell 或 Tor** 的用户。
您无需懂得编程：只需下载、解压并双击即可。

> 请务必从本官方仓库或下方列出的 AdGuard、Tor 和 GoodbyeDPI 官方页面下载文件。切勿使用第三方副本。

> 如果您已经熟悉 Windows 系统管理，可以直接查阅 [README](../README.zh.md) 中的技术部分。本指南完成相同的配置，只是会逐步说明每一次点击操作。

> **Windows 家庭版（Home）、专业版（Pro）、教育版（Education）或企业版（Enterprise）：** 您无需手动选择任何版本。安装程序会自动检测您的系统版本并应用对应的配置文件。家庭版仅保留基础功能，企业版会增加更多检查项，但核心的 DNS/Tor 架构完全一致。无论是通过 **Wi-Fi 还是以太网有线连接**，使用方式均相同。详情请参阅 [EDICIONES-WINDOWS.en.md](EDICIONES-WINDOWS.zh.md)。

---

## 您将安装哪些程序

| 程序 | 用途 | 是否必需？ |
|---|---|---|
| **AdGuard Home** | 为整台计算机过滤广告、恶意软件和遥测数据。它是整个堡垒的核心。 | 是 |
| **Tor** | 使 DNS 查询通过三层加密服务器转发，从而让您的互联网服务提供商（ISP）无法看到您请求了哪些域名。 | 是 |
| **GoodbyeDPI** | 帮助防止您的 ISP 通过深度包检测（DPI）屏蔽网页。 | 推荐 |
| **Portable Node.js** | 为检测可疑域名的哨兵程序以及诱饵流量生成器提供运行环境。 | 推荐 |

**重要提示：** 该堡垒保护的是 **DNS 查询**（互联网的“通讯录”），而不是您的全部网络浏览流量。您正常的网页浏览和视频流量不会经过 Tor。您获得的是：ISP 无法看到您解析了哪些域名，同时广告和恶意软件会在建立连接前被拦截。

---

## 开始前的准备工作

您需要准备：

- 一台运行 **Windows 10 或 11（64 位）** 的电脑。
- 一个具有**管理员**权限的 Windows 账户。
- **互联网连接**（用于下载相关程序）。
- 大约 **20 至 40 分钟**的时间。
- 您的 Windows 用户密码，以备 Windows 在提升权限时要求输入。

请勿将本程序安装在受公司管控的办公电脑上：企业策略可能会阻止修改 DNS。此外，本程序也不兼容 Windows **移动热点**（安装程序会禁用负责管理该功能的 `SharedAccess` 服务）。不过 USB 网络共享可以正常使用。

---

## 6 步概览

1. 下载本仓库并将其解压到 `C:\fortaleza`。
2. 安装 AdGuard Home 并在其向导中创建您的用户。
3. 将 Tor 解压到 `C:\Tor`。
4. 将 GoodbyeDPI 解压到 `C:\GoodbyeDPI`（推荐）。
5. 双击 `INSTALAR.cmd` 并等待完成。
6. 使用 `COMPROBAR.cmd` 检查所有项目是否均显示为绿色。

---

## 第 1 步 — 下载仓库（无需安装 git）

1. 在浏览器中打开以下地址：
   <https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. 点击绿色的 **`Code`** 按钮，然后选择 **`Download ZIP`**。
3. 打开您的**下载（Downloads）**文件夹。您会看到一个名为 `adguardhome-tor-dns-fortress-main.zip` 的文件。
4. 右键点击该文件，然后选择**全部提取…（Extract All…）**。在 Windows 11 上，该选项可能位于**显示更多选项**中。
5. 在弹出的窗口中，删除当前显示的路径，并准确输入：

   ```text
   C:\fortaleza
   ```

6. 点击**提取（Extract）**。
7. 打开 `C:\fortaleza`，检查其中是否包含 `INSTALAR.cmd`、`COMPROBAR.cmd` 以及 `scripts` 文件夹。

> 如果在 `C:\fortaleza` 内部看到了另一个名为 `adguardhome-tor-dns-fortress-main` 的文件夹，请进入该文件夹并将**其中的全部内容**向上移动一级，确保 `C:\fortaleza\INSTALAR.cmd` 路径存在。安装程序需要这一确切路径。

完成这一步不需要 GitHub 账号，也无需安装其他任何工具。

---

## 第 2 步 — 安装 AdGuard Home 并创建用户

AdGuard Home 是负责过滤 DNS 的程序。我们先安装它，因为其配置向导会创建管理面板的密码；堡垒安装程序随后会复用该密码。

> 如果您不想手动下载，`INSTALAR.cmd` 也可以自动将 `AdGuardHome.exe`（`v1.0.0`，经 SHA-256 校验）下载或更新到 `C:\AdGuardHome`，并提示您运行向导。

1. 打开 <https://github.com/AdguardTeam/AdGuardHome/releases/latest>。
2. 在 **Assets** 部分中，下载文件 **`AdGuardHome_windows_amd64.zip`**（64 位版本）。
3. 打开下载文件夹，右键点击该 ZIP 文件，选择**全部提取…（Extract All…）**。
4. 将目标路径输入为：

   ```text
   C:\AdGuardHome
   ```

5. 点击**提取（Extract）**。确认 `C:\AdGuardHome\AdGuardHome.exe` 存在。
6. **右键点击** `AdGuardHome.exe`，选择**以管理员身份运行**。
7. 如果弹出蓝色的 **“Windows 已保护你的电脑”** 警告，请点击**更多信息 → 仍要运行**。从 GitHub 下载且未带商业数字签名的程序出现该提示属于正常现象。
8. 此时会打开一个黑色窗口，几秒钟后浏览器会自动打开 `http://127.0.0.1:3000`。如果没有自动打开，请在浏览器中手动输入该地址。
9. 完成初始化向导：
   - 创建一个**用户名**（例如 `admin`）。
   - 创建一个**密码**并**记录下来**。后面还需要用到它两次。
   - 其余选项保持默认即可。
   - 如果向导询问 DNS 端口并提示 53 端口已被占用，请选择 **5353** 并继续。安装程序稍后会自动修复该端口设置。
10. 完成后，您将看到 AdGuard Home 管理面板。请**关闭黑色窗口**（是程序的命令行窗口，不是浏览器窗口），可按 `Ctrl+C` 或点击右上角的 `X`。如果系统询问是否终止批处理作业，请选择是。
11. 检查是否已生成 `C:\AdGuardHome\AdGuardHome.yaml` 文件。如果不存在，请重新运行向导。

> **此时请勿将 AdGuard Home 安装为系统服务。** `INSTALAR.cmd` 会在所有配置准备就绪后的最后阶段统一处理。

---

## 第 3 步 — 将 Tor 解压到 `C:\Tor`

1. 打开 <https://www.torproject.org/download/tor/>。
2. 在 **Expert Bundle** 部分中，下载 **Windows** 版本。请勿下载 Tor Browser：本指南需要的是包含 `tor.exe` 的 *Expert Bundle*。
3. 解压该 ZIP 文件。
4. 创建 `C:\Tor` 文件夹并将解压内容移动到其中，确保存在以下确切路径：

   ```text
   C:\Tor\tor.exe
   ```

   如果 ZIP 解压后生成了一个名称很长的子文件夹，请进入该子文件夹并将**全部内容**移动到 `C:\Tor`。

无需手动运行 `tor.exe`：安装程序会自动将其注册为系统服务并启动。

---

## 第 4 步 — GoodbyeDPI（推荐，非强制）

GoodbyeDPI 可以防止部分运营商通过 DPI 屏蔽网页。如果您的网络连接顺畅且未遭遇审查，可以跳过此步骤；DNS 和 Tor 仍会正常工作，但在最终检查时第 7 项会显示 `FAILED`。这是预期行为，不会影响 DNS 隐私保护。

1. 打开 <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>。
2. 下载发布版本的 `.zip` 文件（不要下载源代码压缩包）。
3. 将内容解压到：

   ```text
   C:\GoodbyeDPI
   ```

4. 确认文件夹内包含 `goodbyedpi.exe` 以及若干名为 `service_install....cmd` 的文件。
5. 部分杀毒软件可能会将 GoodbyeDPI 或其 `WinDivert` 驱动标记为可疑程序。由于其使用的网络技术特性，这是已知的误报现象。如果您的杀毒软件拦截了它，您可以跳过此步骤。
6. 如果您游玩带有反作弊系统的游戏（如 Valorant/Vanguard、Easy Anti-Cheat、BattlEye），GoodbyeDPI 可能会产生冲突。在此情况下请跳过此步骤：DNS 和 Tor 依然会为您提供保护。

---

## 第 5 步 — 运行安装程序

1. 打开 `C:\fortaleza`。
2. **双击** **`INSTALAR.cmd`**。
3. 如果 Windows 显示 **“Windows 已保护你的电脑”**，请点击**更多信息 → 仍要运行**。随后会出现**用户账户控制（UAC）**提示：点击**是**。如果没有出现提权提示，请右键点击 `INSTALAR.cmd` 并选择**以管理员身份运行**。
4. 此时会打开一个蓝色窗口，您会看到类似如下输出：

   ```text
   [1/5] Preparing the panel user and password...
   [*] Reading the user created by AdGuard Home...
   Enter the panel password for 'admin':
   ```

5. 输入**您在 AdGuard Home 向导中创建的同一个密码**并按 `Enter`。为防止输入错误，系统会要求输入两次。输入期间屏幕上不会显示任何字符：这是正常现象，用于保护密码安全。如果 `config\.env` 已经存在，则不会再次询问。
6. 安装程序会自动完成其余工作：
   - 若缺失或版本过旧，自动下载或更新 AdGuard Home（`v1.0.0`，经 SHA-256 校验）；
   - 将您的用户名复制到加固配置中；
   - 创建包含您凭据的 `config\.env`；
   - 若缺失，则下载便携版 Node；
   - 消除端口 53 劫持；
   - 将本机 DNS 设置为 `127.0.0.1`；
   - 创建防泄漏防火墙规则；
   - 注册看门狗（watchdog）、故障保护（failsafe）、分析器及已验证轮换任务（可选启用）；
   - 在 Tor 中确保启用 `ControlPort 9051` 以便进行网桥诊断；
   - 向 `config\.env` 追加缺失的 2.1.0 可选启用键，同时不改动您现有的凭据；
   - 安装并启动 AdGuard Home 和 Tor 服务；
   - 运行最终检查（共 28 项）。
7. 完成后，浏览器会自动打开 AdGuard Home 面板。请使用您创建的用户名和密码登录。

首次运行时可能需要几分钟时间，因为 AdGuard 需要通过 Tor 下载过滤规则列表。最终检查耗时较长，或者部分项目显示为黄色/红色均属正常情况：等待两分钟后再次运行 `COMPROBAR.cmd` 即可。

### 各项结果的含义

- **绿色的 `OK`**：该项工作正常。
- **黄色的 `WARNING`**：某项可选模块未激活（例如，如果您未安装 Node，哨兵模块将不会运行）。DNS 仍处于保护状态。
- **红色的 `FAILED`**：该项未能正常工作。请参阅[如果出现故障](#如果出现故障)一节。

---

## 第 6 步 — 随时进行检查

1. 打开 `C:\fortaleza`。
2. 双击 **`COMPROBAR.cmd`**。
3. 确认管理员权限提示。
4. 运行结束后，您会看到如下摘要：

   ```text
   ✅ ALL TESTS PASSED (27/27): FORTRESS 100% ACTIVE
   ```

   或者

   ```text
   ✅ CRITICAL CORE PROTECTED (25/27 services OK, 2 warnings...)
   ```

第二种提示并不是错误：它表示 DNS 和 Tor 均正常工作，只是缺少某个可选模块。

### 快速手动检查

打开面板 <http://127.0.0.1:3000>。在**过滤器（Filters）**下应能看到已启用的规则列表。在**设置 → DNS（Settings → DNS）**下，模式应为 `parallel`，且上游服务器地址应以 `https://` 开头。

如果您想直观验证拦截效果，可以打开控制台并运行：

```powershell
nslookup doubleclick.net 127.0.0.1
```

返回结果应为 `0.0.0.0` 或提示域名不存在的错误。如果返回了公网 IP，说明规则列表尚未加载完成，或者 AdGuard 未使用正确的配置文件。

---

## 如果出现故障

### “Windows 已保护你的电脑”或“Windows 已阻止此应用”

点击**更多信息 → 仍要运行**。出现该提示是因为文件从 GitHub 下载，未附带付费的商业数字签名。

### “无法加载文件……，因为在此系统上禁止运行脚本”

请勿直接双击运行 `.ps1` 文件。请始终使用 `INSTALAR.cmd`、`COMPROBAR.cmd` 或 `DESINSTALAR.cmd`：这些脚本会自动处理执行策略，而不会更改系统全局配置。

### 安装程序提示缺少 `C:\AdGuardHome\AdGuardHome.yaml`

您尚未完成 AdGuard Home 的初始化向导。请返回[第 2 步](#第-2-步-安装-adguard-home-并创建用户)，创建用户并关闭黑色窗口，然后再重新运行 `INSTALAR.cmd`。

### “端口 53 已被占用”或 AdGuard 无法启动

Windows 的 `SharedAccess`（ICS）服务会占用端口 53。`INSTALAR.cmd` 会将其禁用，但如果某些操作（如系统更新或启用移动热点）重新启用了它，请再次运行 `INSTALAR.cmd`。重复运行是安全的。

### 安装后无法连接互联网

1. 等待 30 秒：后台服务可能正在启动中。
2. 运行 `COMPROBAR.cmd`，查看 AdGuard Home 和 Tor 是否显示为绿色。
3. 如果仍然无法联网，请打开 `C:\fortaleza`，并在**以管理员身份运行**的 PowerShell 控制台中执行以下命令：

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

   该命令会将 DNS 恢复为自动获取，并禁用防泄漏规则。这是安全兜底措施：不会删除任何文件。

### 无法打开面板 `http://127.0.0.1:3000`

**以管理员身份**打开 PowerShell 控制台并检查服务状态：

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

如果服务不存在，请重新运行 `INSTALAR.cmd`。

### 哨兵显示 WARNING，但面板工作正常

最常见的原因是 `config\.env` 中保存的密码与面板密码不一致。请用**记事本**打开 `C:\AdGuardHome\config\.env`，修正 `ADGUARD_PASSWORD=` 这一行并保存。然后重启电脑，以便看门狗使用正确的密码启动哨兵。

### GoodbyeDPI 无法安装或被杀毒软件拦截

它是可选项，您可以跳过它：DNS 和 Tor 仍将继续正常工作。如果检查结果将第 7 项标红，这是预期现象。

### Windows 移动热点无法使用

这是禁用 `SharedAccess` 服务后的已知结果。USB 网络共享仍可正常使用。如果您需要使用移动热点，请运行 `DESINSTALAR.cmd` 并使用以下命令重新启用该服务：

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### 我想恢复原状（卸载）

1. 打开 `C:\fortaleza`。
2. 双击 **`DESINSTALAR.cmd`**。
3. 确认管理员权限提示并确认执行。

该操作会撤销计划任务、防火墙规则、DNS 设置及浏览器策略。它**不会卸载** AdGuard Home、Tor 或 GoodbyeDPI，并会保留您的数据和日志。如果您也想删除这些数据，请在**以管理员身份运行**的 PowerShell 中执行：

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## 常见问题

### 这会让我的所有浏览流量都经过 Tor 吗？

不会。Tor 仅用于 DNS 查询以及供 AdGuard 下载其过滤规则列表。您的浏览器仍会直接连接到目标网站。若要通过 Tor 浏览网页，您需要使用另一个程序——Tor Browser。

### 为什么首次打开页面稍微慢一些？

每次未命中缓存的查询都需要经过三个 Tor 节点（耗时约 200 到 800 毫秒）。之后对于常用域名，AdGuard 的缓存会在 0 毫秒内直接响应。

### 我可以在手机或智能电视上使用此保护吗？

可以，但本指南仅配置了安装该程序的这台电脑。要保护整个局域网，您必须在本地 IP 上开放 DNS 并修改路由器的 DHCP 设置；这属于进阶操作，超出了本指南的范围。

### `config\.env` 是什么，为什么不能分享它？

该文件保存着管理面板密码以及（如果您配置了的话）Gemini 密钥。任何读取该文件的人都可以控制您的 DNS。安装程序已经移除了通用访问权限，但仍请切勿将其上传到 GitHub 或粘贴到聊天窗口中。

### 默认安装了哪种 AI 模式？

在全新安装时，简易安装程序默认使用 `AI_MODE=off`：哨兵仅应用本地规则，**不会向互联网发送任何域名**。如果您原本已有 `config\.env`，则会保留原有的模式设置。如果您希望启用 AI 分析，请编辑 `C:\AdGuardHome\config\.env`，并选择 `aggregate`（仅发送加盐哈希值）或 `full`（发送完整域名，仅用于调试）。随后重启电脑：看门狗会在 Windows 启动时自动启动哨兵。

### 我可以在不丢失配置的情况下更新仓库吗？

可以。下载新的 ZIP 压缩包，将其解压到另一个文件夹，仅复制您想要更新的仓库文件（`scripts`、`launchers`、`docs`）。请勿覆盖 `C:\AdGuardHome\AdGuardHome.yaml` 或 `C:\AdGuardHome\config\.env`：您的数据和凭据都保存在那里。然后再次运行 `INSTALAR.cmd`；它会保留已有的配置。

---

## 安装程序创建的文件

| 路径 | 说明 |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | 加固后的 AdGuard Home 配置文件。 |
| `C:\AdGuardHome\config\.env` | 面板凭据与哨兵模式配置。 |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | 先前配置的备份文件。 |
| `C:\AdGuardHome\watchdog.heartbeat` | 看门狗存活心跳文件。 |
| `C:\AdGuardHome\failsafe.log` | DNS 安全兜底日志。 |
| `C:\AdGuardHome\logs\` | 哨兵与诱饵流量日志目录。 |

如果您希望保留当前安装配置，请勿删除 `config\.env` 或 `AdGuardHome.yaml`。

---

## 可选防护层：Windows 11 上的 Snort 2.9.x IDS

如果您还希望拥有被动网络入侵检测功能（检测 Nmap 扫描、SSH、RDP、DNS/DoT 泄漏、WPAD、mDNS/LLMNR），并通过 Tor 路由发送 `ntfy` 告警：

1. 安装 **Npcap**（勾选 *Loopback Support*）以及位于 `C:\Snort` 的 **Snort 2.9.x Win64**。
2. 以管理员身份运行：

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. 通过 **`COMPROBAR_SNORT.cmd`** 一键验证全部组件。若只想移除 Snort 而不影响 AdGuard/Tor/GoodbyeDPI，请运行 `revert_snort.ps1`（请参阅 [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.zh.md)）。

---

## v2.2.9 更新

本译文基于本地备份中的 2.2.3 版本。2.2.4–2.2.9 的新变化（安装程序校验 SHA-256/Authenticode、Snort 通知默认 fail-closed 仅走 Tor、更宽容的 DNS 故障保护、55 条 Snort 规则和 12 种语言）详见 [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md)。
