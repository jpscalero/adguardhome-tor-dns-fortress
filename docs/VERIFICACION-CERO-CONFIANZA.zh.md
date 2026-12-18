# 0 信任检查: 检查一下,没有什么是虚假的

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

为了在技术上确定**的要塞**是保护实际的包,它不仅仅是显示绿色消息或从缓存中回复,而只是一个内部检查: 结合自动寄存套件与**8外部和破坏性经验测试** 来自**PowerShell作为管理员**.

---

## 零点 自动套房+实际秋季模拟

首先运行 包含的套房,通过添加 `-TestRecovery` 到斯诺特的支票停止 `SnortIDS` 并用监视犬来测量它的自动恢复:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

从这里,运行 **8 独立测试** 随后验证系统物理现实,没有信仰行为.

---

## 1. 联合国 负防火墙测试: 强迫 DNS 泄漏(必须错过)

如果WFP防火墙真的阻断了AdGuard以外的漏洞,那么任何直接试图公开DNS或 DoT / DoH 外部 **一定要错过**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **显示的是:**确认,`AdGuard_Block_Outbound_DNS_UDP`,`AdGuard_Block_Outbound_DOT_853`和`AdGuard_Block_Outbound_DOH_IPs_TCP`被应用到内核上,并切断任何击球. 如果`8.8.8.8`以有效的IP回应,就会出现泄密.

---

## 2. 国家 专用港口财产 53和零

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **显示的是:**保证`SharedAccess`(`svchost.exe`)没有劫持IPv4 `:53`,`AdGuardHome.exe`不直接解决互联网(`9.9.9.9`,`1.1.1.1`等),而只针对回转(`127.0.0.1:5336`或`5350`).

---

## 3个 托尔、实际`.onion`和没有IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

此外,打开外部泄漏的甲骨文作为 **`https://dnsleaktest.com`** (*扩展测试*)或(或) **`https://ipleak.net`**:
*  **它所显示的:** `check.torproject.org` 一定要回来 `"IsTor":true` 与您实际连接域以外的 IP 连接 `.onion` 必须在内部返回一个合成的 IP `10.192.0.0/10` (`AutomapHostsOnResolve` ·; 和外部网络检测到的 DNS 服务器 **永远** 它们可能属于你的国内IPA或你的实际IP地址.

---

## 4个 测试无缓存(RAM 内存绕行), 实际 DNSSEC 和主动封锁

由于乐观的缓存对于已知域响应`0 ms`,它使用不能被缓存扭曲的域:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* 输入 `http://127.0.0.1:3000` - > **咨询记录**: 您将看到 `127.0.0.1:5336` 和 `use-application-dns.net` 正在路由的新生成的随机域被阻断。 如果`dnssec-failed.org`返回IP,则DNSSEC验证将不会进行.

---

## 5个 检查浏览器不会跳入系统 DoH

* 时 **颜色/ 边缘/ 勇敢**: 打开 `chrome://policy`, `edge://policy` 或 `brave://policy` 并证实: `DnsOverHttpsMode` 似乎已应用 **`off`** 数值。
* 在**Firefox**: 输入`about:config`,并核实`network.trr.mode`对`0`或`5`有效(授权系统AdGuard Home分辨率).

---

## 6个 活动流程,平行驱动程序(`Npcap` + `WinDivert`)和生活日志

```powershell
# Procesos Node vivos (Centinela AI, Decoy DNS y Puente DoH/Tor)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Coexistencia de drivers kernel sin conflicto
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Comprobar actividad reciente real con marcas de tiempo actuales
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

*  **它所显示的:** `npcap` 和 `WinDivert` 必须同时显示为 `Running`; `decoy.log` 显示最近的声音 *抖动* 页:1 `20–55 s` 和 `watchdog.heartbeat` 升级每~ `30 s` (`< 120 s`).

---

## 7个 反射喷雾器IRS捕获, `alert.ids` 增长和 DPAPI 通过 Tor 提醒

不要只是检查 `Running` 状态的 `SnortIDS`: 向物理网络发射新的真实事件,并核实字节的确切增加和密码通知的到来:

```powershell
$log = 'C:\Snort\log\alert.ids'
$antes = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Ping ICMP real a tu router (dispara SID 1000010 en el adaptador fisico)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$despues = (Get-Item $log).Length
Write-Host "alert.ids: $antes -> $despues bytes"
Get-Content $log -Tail 5

# Confirmar secreto DPAPI cifrado en notify.env (no en claro) y probar envio real ntfy
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **显示的是:** `alert.ids`随设备时间而同时增加其大小,`notify.env`用`DPAPI:`(`LocalMachine`)前缀存储加密的URL,并接收通过Tor SOCKS5发送给您的设备的通知.

---

## 8. 联合国 自我恢复和廉正的破坏性考验

```powershell
# 1) Validar hashes SHA-256 de todos los scripts y binarios frente a fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Comparar hash del binario AdGuardHome.exe frente al registro base
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Parar SnortIDS manualmente y observar la recuperacion automatica del Watchdog (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* 在不到**30-40秒的**,`watchdog.log`应该记录掉落并重新激活`SnortIDS`本身(`Ctrl+C`离开`-Wait`). 另外也可以测试`Stop-Service tor -Force`,确认`watchdog.ps1`在`9050`端口检测到连续2个断层后将其提升.
