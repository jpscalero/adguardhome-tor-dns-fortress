# 🟢 超简单安装指南（初学者适用 — 3 次点击）

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

本指南专为**从未使用过 GitHub、PowerShell 或 Tor** 的用户编写。
无需输入任何命令，也无需懂编程：只需**下载、解压并双击**即可完成。

> [!TIP]
> **3 次点击极速摘要（v3.0.0）：**
> 1. 从 [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) 下载 `fortress-v3.0.0.zip`（或点击绿色按钮 **`Code` → `Download ZIP`**）。
> 2. 右键点击该 ZIP 压缩包 → **`全部解压缩...`** → **`提取`**。
> 3. 打开文件夹并**双击 `INSTALAR-TODO.cmd`** → 在 Windows 提示框中点击 **`是`** 并等待安装完成。
>
> **如何检查是否生效？** 双击 `COMPROBAR.cmd`（应显示 `29/29 OK`）。  
> **如果不习惯想全部卸载怎么办？** 双击 `DESINSTALAR.cmd`，Windows 会立即恢复到安装前的状态。

> **初学者常见快问快答：**
> - **会拖慢网速、YouTube 或游戏吗？** 不会。您的网页浏览与视频流量**不会**经过 Tor，只有 DNS 查询会走 Tor（且重复查询会在内存中以 **0 ms** 缓存响应）。
> - **Windows 弹出蓝色的“Windows 已保护你的电脑”提示正常吗？** 正常。任何没有购买商业收费签名的开源 GitHub 项目都会出现该提示。请点击**更多信息 → 仍要运行**。所有下载的程序都会自动通过 **SHA-256** 密码学摘要校验。
> - **必须安装 Snort 或高级 AI Fortress XDR 吗？** 不需要，它们 **100% 可选**。安装结束前向导会询问是否启用 Snort；如果您只需要基础 DNS 防护，按 `N` 即可。

> 总是从此正式仓库或从中下载文件
> AdGuard、Tor和 GoodbyeDPI 以下列出。 不使用
> 第三方副本。

> 如果您已经知道如何管理 Windows, 请使用其中的技术部分
> [Readme](../README.zh.md). (中文(简体)). 该指南做同样的事情,但每次点击都会解释。

> **Windows Home, Pro, 教育或企业:** 你没什么可选择的
> 安装者检测您的编辑和应用适当的配置文件。 留在家里,别走
> and Entertainment 添加了更多的检查,但 DNS / Tor 核心是
> § 一样。 它同样由**Wi-Fi或**以太网电缆工作. 细节
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.zh.md). (中文(简体)).

---

## 你会安装什么

| 议程项目 | 他有什么用处? | 强制性的? |
|---|---|---|
| **AdGuard Home** | 它从整个计算机中过滤广告,恶意软件和遥测. 它是要塞的中心. | 对 |
| **托尔** | 使得DNS查询会用三个加密服务器发出,所以您的操作员看不到您申请的域. | 对 |
| **GoodbyeDPI** | 帮助操作员不屏蔽交通检查页面(DPI). | 建议 |
| **便携式节点Js** | 它为探测可疑域的哨兵和二重奏交通发电机提供食物。 | 建议 |

**重要的:**这一堡垒保护**DNS磋商**(The)
),而不是所有的浏览。 您的正常网络流量和
视频不会通过Tor。 你得到的是你的接线员看不到什么
域解析,广告和恶意软件在
连接。

---

## 在我们开始之前

你需要的就是: 爱丽丝 You need:

- 个人电脑 **窗口 10 或 11 64 位**.
- 经**管理员**许可的Windows账户.
- **互联网连接**(用于下载程序).
- 在**20至40分钟之间.**.
- 您的 Windows 用户密码, 如果 Windows 想要通过上传
许可。

别让他加入你公司控制的团队 政策
公司可以阻止DNS的改变. 和这不合
**移动接入点** Windows(安装器解除`SharedAccess`,
) (中文(简体)). USB小费有效

---

## 一步安装(建议)

1. 下载此寄存器, 在任何地方取消购买(例如)
(原始内容存档于2018-09-25). `C:\fortaleza`.
2. 双击 **`INSTALAR-TODO.cmd`**.
3. 接受Windows的通知.
4. 单单 最终,`C:\AdGuardHome\PANEL-CREDENCIALES.txt`将会被打开来观看
用户和面板密码。

`INSTALAR-TODO.cmd`只从官方网页下载:

| 议程项目 | 安装器会做什么 |
|---|---|
| AdGuard Home | 下载、解压和创建用户而不打开浏览器 |
| 托尔 | 下载并离开 `C:\Tor` 的专家舱 |
| GoodbyeDPI | 下载后放在`C:\GoodbyeDPI`(建议) |
| 便携式节点Js | 在 `C:\AdGuardHome` 内安装(可选) |

然后应用堡垒,安装服务并检查结果.
结尾处询问您是否想要 **Snort** (可选) 。 如果你拒绝,我不知道。
安装任何关于Snort的信息。

小组的密码留在`C:\AdGuardHome\PANEL-CREDENCIALES.txt`和ZQAQZ。
`config\.env` (英语). **没有写入安装日志.** 没有必要
使用 `C:\fortaleza`: 安装器从任意文件夹工作 。

## 6级人工审查(高级)

1. 下载此寄存器并解压缩到`C:\fortaleza`.
2. 安装 AdGuard Home 并在向导中创建您的用户 。
3. 解压缩Tor在`C:\Tor`.
4. 在`C:\GoodbyeDPI`不建议GoodbyeDPI(建议).
5. 双击 `INSTALAR.cmd` 等着
6. 检查一切的绿色与 `COMPROBAR.cmd`.

---

## 步骤 1 - 下载寄存器(不带 git)

1. 打开此地址到您的浏览器:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. 按绿色按钮**`Code`**并选择**`Download ZIP`**.
3. 打开您的文件夹 **装入** 。参见一个名为
(原始内容存档于2017-09-21). `adguardhome-tor-dns-fortress-main.zip`.
4. 右键单击并选择 **为了提取一切...**。在 Windows 11 上,
进去 **显示更多** 选项。
5. 在显示的窗口中, 擦除精确设置和写入的路径:

   ```text
   C:\fortaleza
   ```

6. 按 **提取**.
7. 打开 `C:\fortaleza` 检查里面是 `INSTALAR.cmd`,
`COMPROBAR.cmd`和`scripts`文件夹.

> 如果在 `C:\fortaleza` 内您可以看到另一个名为文件夹的文件夹
> `adguardhome-tor-dns-fortress-main`,进入它并移动 * 所有他
> 内容 * * 是一个上层,所以`C:\fortaleza\INSTALAR.cmd`存在.
> 安装者需要精确路径 。

没有 GitHub 账户, 也没有为此步骤安装更多设备 。

---

## 步骤2 - 安装 AdGuard Home 并创建您的用户

AdGuard Home是过滤DNS的程序. 我们把他们放在第一位,因为他们
向导创建面板的密码 堡垒的安装器
复用诸法.

> 如果您不愿手动下载, `INSTALAR.cmd` 也可以下载或
> 更新 `AdGuardHome.exe`(`v1.0.2`, 由 SHA-256 自动检查)
> 在`C:\AdGuardHome`,让你知道如何打开你的助手.

1. 打开 <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. 在 **资产** 部分,下载文件
**`AdGuardHome_windows_amd64.zip`**(64位).
3. 打开下载文件夹, 右键单击 ZIP 并选择
**提取一切...**.
4. 他写道:

   ```text
   C:\AdGuardHome
   ```

5. 按 **提取**. 检查这是真的。
(原始内容存档于2017-09-21). `C:\AdGuardHome\AdGuardHome.exe`.
6. 执行 **右键单击** 输入 `AdGuardHome.exe` 选择
**作为**管理器运行.
7. 如果蓝色通知 **出现"Windows protect your PC"**,按
**更多信息 → 不过运行**。 。 。 。 这是正常的与程序。
未经商业签名从GitHub卸载.
8. 一个黑色的窗口将会打开,在几秒钟内,你的浏览器将会打开
(原始内容存档于2017-09-21). `http://127.0.0.1:3000`. 如果它不打开自己,就把地址写在
浏览器.
9. 完成一个助理:
   - 它创建了**用户**(例如. (原始内容存档于2019-09-22). `admin`.
   - 创建 **密码**和**为** 签名. 你会需要她的两倍。
   - 留下默认选项 。
   - 如果你问到DNS端口,说53忙,请选择
**5353**并继续进行. 安装器稍后修复.
10. 最后,你会看到 AdGuard Home 小组。 **关闭黑窗**
(程序,但不是浏览器)与 `Ctrl+C` 或带有 `X`。 。 。 。 对
问您是否想分批完成工作,请回答。
11. 检查文件是否已创建
(原始内容存档于2017-09-21). `C:\AdGuardHome\AdGuardHome.yaml`. 如果不存在,请重复他的助手.

> **目前不安装AdGuard Home作为服务. 这就是**的目的.
> `INSTALAR.cmd`在结尾,当配置准备就绪时.

---

## 步骤3 - `C:\Tor` 解压缩托尔

1. 打开 <https://www.torproject.org/download/tor/>.
2. 在**专家Bundy**部分,下载**Windows**版本. 没有
下载 Tor 浏览器: 这个向导您需要 *专家包*,那个
包括`tor.exe`.
3. 解开ZIP.
4. 创建 `C:\Tor` 文件夹, 并将内容移动到那里使其存在
确切的说:

   ```text
   C:\Tor\tor.exe
   ```

如果 ZIP 创建长名的子文件夹, 请进入并移动
**所有**到`C:\Tor`.

没必要跑 `tor.exe` 手动: 安装器注册为
服务并撕裂它。

---

## 步骤4 - GoodbyeDPI(建议,无要求)

GoodbyeDPI阻止一些操作员封锁DPI页面. 如果你的连接
效果很好,不要被审查,你可能会错过这个步骤. DNS 和 Tor 数据
他们将同样工作,但最终检查将在第7节显示`FAILED`.
这是预期的,不影响DNS隐私.

1. 打开 <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. 从发布中下载 `.zip` 文件(不是源代码).
3. 将内容解析为:

   ```text
   C:\GoodbyeDPI
   ```

4. 检查里面是 `goodbyedpi.exe` 和一些文件调用
(原始内容存档于2017-09-21). `service_install....cmd`.
5. 一些抗病毒标记为GoodbyeDPI或其`WinDivert`驱动器为嫌疑人.
这是假阳性 以他的技巧而闻名。 如果你的抗病毒药
它挡住了他,你可以省略这个步骤。
6. 如果你玩反热(Valor / Vanguard, Easy AntiChead,
BattlEye),GoodbyeDPI可能干扰. 这就是你的想法: DNS 和 Tor 数据
继续保护自己

---

## 步骤5 - 运行安装器

1. 打开 `C:\fortaleza`.
2. Do **双击**in**`INSTALAR.cmd`**.
3. 如果 Windows 显示 **“ Windows 保护您的PC”**, 请按
**更多信息 → 不过运行**。 。 。 。 通知将在
**用户账户控制**编号: 新闻**对**。 。 。 。 如果通知没出现
右键单击 `INSTALAR.cmd`,选择 **作为** 管理器运行.
4. 蓝色的窗户会打开的 这是关于:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. 写 * * 与您在 AdGuard 的助手中创建的密码相同
* 并按`Enter`。 他必须两次要求避免错误. 时
写字后,屏幕上将没有任何内容: 这就是保护他们的方法。
密码 若为 `config\.env` 已经存在了 她再也不会问了
6. 安装器将只进行其余操作:
   - 如果缺失或目前过时,下载或更新AdGuard Home(`v1.0.2`,由SHA-256检查);
   - 将用户复制到装甲配置;
   - 使用您的证书创建 `config\.env`
   - 缺失时下载可移植节点
   - 解除 53 号端口的劫持事件
   - 配置设备的 DNS 到 `127.0.0.1`
   - 制定反逃逸防火墙规则;
   - 记录监督员、无保障者、分析员和经核实的旋转(选择进入);
   - 安全 `ControlPort 9051` 在Tor进行桥梁诊断
   - 将缺失的选入 2.1.0 密钥添加到 `config\.env` 而不触碰您的证书 。
   - 安装并启动AdGuard Home和Tor的服务.
   - 运行最后检查(28分)。

7. 最终,AdGuard Home面板将在浏览器中打开. 输入方式
您创建的用户和密码 。

第一次可能需要几分钟 因为AdGuard下载名单
挡住托尔 正常的,最后的检查是迟到或
有一点用黄色/红色表示: 等两分钟就跑
`COMPROBAR.cmd` (英语).

### 每个结果意味着什么

- **`OK` 绿色**: 这一点是可行的。
- **`AVISO` 黄色**编号: 一个可选模块不活动(例如,
如果你没有安装节点的话,请发送。 DNS仍然受到保护。
- **`FAILED` 红色**编号: 说得不好 视科.
[如果失败了](#如果有什么不对劲).

---

## 步骤6 - 随时检查

1. 打开 `C:\fortaleza`.
2. 双击 **`COMPROBAR.cmd`**.
3. 接受管理员的通知。
4. 最后,你会有一个概览:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

或

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

第二句非误: 意味着DNS和Tor工作,
只是一个可选模块。

### 快速人工检查

在<http://127.0.0.1:3000>打开面板. 过滤器应出现在
活动列表. 在**→ DNS**配置中,模式应为`parallel`和
上游应从`https://`开始.

如果你想看到块在行动,打开一个控制台并运行:

```powershell
nslookup doubleclick.net 127.0.0.1
```

答案应为`0.0.0.0`或不存在域错误. 如果你回来
公共IP,列表尚未加载 或者AdGuard没有使用
没错

---

## 如果有什么不对劲

### "Windows protect your PC"或"Windows已经屏蔽了这个应用程序".

请按 **更多信息 → 运行不管如何**. 因为...
文件是从 GitHub 下载的,没有商业支付标志。

### "不能装入文件... 因为脚本的执行被禁用".

不运行 `.ps1` 。总是使用 `INSTALAR.cmd`,
`COMPROBAR.cmd` 或 `DESINSTALAR.cmd`: 他们执行政策
在不改变系统配置的情况下运行。

### 安装员说我们失踪了 `C:\AdGuardHome\AdGuardHome.yaml`

你还没完成呢 AdGuard Home他的助手还没到 回去
[步骤2](#步骤2---安装-adguard-home-并创建您的用户),创建用户和
闭黑窗. 他随后重复了`INSTALAR.cmd`.

### "53号车站正忙着" 或者AdGuard没有开始

窗口 `SharedAccess` (ICS)储备港53. `INSTALAR.cmd` 罗
但如果有东西激活它(更新,访问点)
手机),重新运行的`INSTALAR.cmd`. 复说此言安隐.

### 安装后,我用光了网络

1. 等30秒钟: 服务可以开始。
2. 运行`COMPROBAR.cmd`,看看AdGuard Home和Tor是否为绿色.
3. 如果仍然缺失,请打开 `C:\fortaleza` 并运行此命令 。
PowerShell **控制台担任**管理器:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

这让DNS回归自动和失效 反逃逸规则。 就是这样
安全网: 不要抹掉任何东西。

### 小组不在`http://127.0.0.1:3000`办公。

打开 PowerShell **控制台作为** 管理器并检查服务:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

如果没有服务,请再次运行 `INSTALAR.cmd` 。

### 在AVISO的哨兵 和面板工作

密码很可能保存在 `config\.env` 不对劲
小组。 `C:\AdGuardHome\config\.env` 与  音符块,
修正并保留 `ADGUARD_PASSWORD=` 然后将设备重置到
监视者用正确的密码启动哨兵

### GoodbyeDPI没有安装 也没有防病毒装置

可选之. 你可以省略它: DNS和Tor将继续工作. 如果
请检查date=中的日期值 (帮助)

### Windows的移动接入点已失效

这是已知的`SharedAccess`致残的结果. USB小费
这是很好的。 如果您需要移动接入点, 请运行
`DESINSTALAR.cmd`并重新使服务具有:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### 我想回来。

1. 打开 `C:\fortaleza`.
2. 双击 **`DESINSTALAR.cmd`**.
3. 接受管理员的通知并确认。

撤销任务、防火墙规则、 DNS 和政策
浏览器。 **不拆卸** AdGuard Home Tor ni GoodbyeDPI 并保存您的
数据和记录。 如果您也想删除它们,请从 PowerShell **作为** 管理器运行:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## 财务问题

### 这能让我通过托尔导航吗?

没有 Tor 用于 DNS 和 AdGuard 下载其列表
从封锁。 您的浏览器继续直接连接到网站 。 改为
浏览 Tor 您需要 Tor 浏览器, 这是另一个程序 。

### 为什么第一页需要更长的时间?

每个没有缓存的办公室会跨越三个Tor跳跃(200到800之间)
) (中文(简体)). 然后 AdGuard 的缓存又以 0 回应域
常见。

### 我能用手机还是智能电视来保护吗?

是的,但这个指南只设置了 已经设置的设备。 整个网络
DNS应在本地IP打开,并更改路由器的DHCP. 这是一个步骤。
高级且不在本指南中。

### 这是什么 `config\.env` 为什么我不能分享呢?

这就是你从面板上保存密码的文件 如果你设置了密码
双子座钥匙. 任何人读它都可以控制你的DNS. 安装器
取出通用许可证,但不要让他们上GitHub,在聊天时打他们.

### 以何种方式建立国际审计机构?

在新安装中,简易安装器使用`AI_MODE=off`: 监视器
只应用本地规则,**不会向** Internet发送任何域名. 没错
你有一个 `config\.env`时,请编辑
`C:\AdGuardHome\config\.env` 并选择 `aggregate`(只出一个盐散列)或
`full`(仅用于净化的完整域). 然后重置设备:
监视器只通过启动Windows开始监视器.

### 我能在不丢失配置的情况下更新寄存器吗?

对 将新 ZIP 下载, 将其卸载到另一个文件夹, 只复制
您想要更新的仓库文件(E)`scripts`, `launchers`,
(原始内容存档于2018-09-25). `docs`. 不复制 `C:\AdGuardHome\AdGuardHome.yaml` 或
`C:\AdGuardHome\config\.env`数字: 那是你的资料和证明 回头见
改革`INSTALAR.cmd`再次保留已经存在的东西.

---

## 创建安装器的文件

| 路线 | 这是什么? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | AdGuard Home装甲配置. |
| `C:\AdGuardHome\config\.env` | 小组证书和哨兵模式。 |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | 备份您的上一个配置 。 |
| `C:\AdGuardHome\watchdog.heartbeat` | 监督员的生命迹象。 |
| `C:\AdGuardHome\failsafe.log` | DNS安全网记录. |
| `C:\AdGuardHome\logs\` | 哨兵和诱饵记录 |

如果您想要保留 `config\.env` 和 `AdGuardHome.yaml`, 请不要删除
安装。

---

## 可选披风: Windows 11 的 Snort 2.9.x 标识

如果您还想要被动网络监测(Nmap扫描,SSH,RDP,DNS / DoT,WPAD,mDNS / LLMNR),并带有Tor的`ntfy`提示:

1. 安装**Npcap**(配有*Loopback Support*)和**Snort 2.9.x Win64**位于`C:\Snort`.
2. 他担任署长:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. 用双击的**`COMPROBAR_SNORT.cmd`**检查所有情况. 只删除 Snort 不触摸 AdGuard / Tor / GoodbyeDPI,运行 `revert_snort.ps1`([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.zh.md)).
