# 🛠️ Windows 11 / 10 端口 53 冲突的最终解决方案

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## 问题

在 Windows 11 或 Windows 10 上安装本地 DNS 服务器（如 **AdGuard Home**、**Pi-hole** 或 **Unbound**）时，服务器常常无法监听 `0.0.0.0:53` 或 `127.0.0.1:53` 的 UDP，或者请求被静默丢弃，浏览器因此出现类似错误：
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### 为什么会发生？
1. **`SharedAccess` 服务（Internet 连接共享 / ICS）**：
   * Windows 11 在 `ipnathlp.dll`（Internet Protocol NAT Helper）中内置了 DNS 代理。
   * 该服务用 `SO_EXCLUSIVEADDRUSE` 标志占用 `0.0.0.0:53 UDP`。
2. **Hyper-V / WSL / HNS 导致的持续重启**：
   * 即使使用 `sc config SharedAccess start= disabled` 禁用该服务，**主机网络服务（`hns`）** 或 Hyper-V 的默认交换机（`vEthernet Default Switch`）都有 RPC 事件触发器，会自动重新启动 `SharedAccess` 并把它改回 `DEMAND_START`。
3. **Windows 套接字冲突**：
   * 当 `svchost.exe` 已占用 `0.0.0.0:53` 时，其他程序无法在 IPv4 上绑定 `127.0.0.1:53`。
   * AdGuard Home 只能监听 `[::]:53`（IPv6），导致所有 IPv4 程序和浏览器无法解析 DNS，或困在旧的 ICS 代理中。

---

## 采用的技术方案（非破坏性）

### 1. 原生关闭 `ipnathlp.dll` 中的 DNS 代理
通过控制 ICS DNS 监听器的 Windows 注册表参数，关闭 DNS 子组件，不改动系统二进制文件和驱动：
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. 删除 RPC 触发器
避免网络事件或 Hyper-V 再次启动该服务：
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. 在 AdGuard Home 中显式绑定（`AdGuardHome.yaml`）
不使用 `0.0.0.0`，而是配置明确的接口：
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. 验证
确认端口 53 仅属于 `AdGuardHome.exe`：
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
预期结果：
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 可逆性与系统还原

如果以后需要撤销这些改动，以使用 Windows 原生的“移动热点”功能或与其他适配器共享 Internet：

### 恢复 SharedAccess 参数：
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### 恢复 `ServiceDll`（旧版本中曾修改过时）：
本指南早期版本曾建议把 `ServiceDll` 改为 `ipnathlp.dll.disabled`。**该做法已被否定，并从官方安装程序中移除**，因为设置 `IcsDnsEnabled=0` 后就不再需要。如果你的系统之前被修改过，可以以管理员身份运行 PowerShell 恢复原值：
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
