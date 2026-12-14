# 🛠️ The Definitive Fix for the Port 53 Conflict on Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## The Problem
When installing a local DNS server such as **AdGuard Home**, **Pi-hole** or
**Unbound** on Windows 11 or Windows 10, it is very common for the server to be
unable to listen on `0.0.0.0:53` or `127.0.0.1:53` UDP, or for requests to be
silently dropped, producing browser errors such as:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Why does it happen?
1. **The `SharedAccess` service (Internet Connection Sharing / ICS)**:
   * Windows 11 includes a built-in DNS proxy inside the `ipnathlp.dll` library (Internet Protocol NAT Helper).
   * This service takes over `0.0.0.0:53 UDP` with the `SO_EXCLUSIVEADDRUSE` flag.
2. **Persistent restart by Hyper-V / WSL / HNS**:
   * Even if you disable the service with `sc config SharedAccess start= disabled`, the **Host Network Service (`hns`)** or the Hyper-V default switch (`vEthernet Default Switch`) have RPC event triggers that automatically re-enable `SharedAccess`, setting it back to `DEMAND_START`.
3. **The socket conflict on Windows**:
   * When `svchost.exe` has `0.0.0.0:53` reserved, no other application can bind to `127.0.0.1:53` on IPv4.
   * AdGuard Home is forced to listen only on `[::]:53` (IPv6), leaving all IPv4 applications and browsers without DNS resolution or trapped in ICS's archaic proxy.

---

## The Technical Solution Applied (Non-Destructive)

### 1. Native disabling of the DNS proxy in `ipnathlp.dll`
Through the Windows registry parameters that govern the ICS DNS listener, the DNS
subcomponent is disabled without altering system binaries or drivers:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Removing RPC triggers
To prevent network or Hyper-V events from re-enabling the service:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Explicit binding in AdGuard Home (`AdGuardHome.yaml`)
Instead of `0.0.0.0`, the explicit interfaces are configured:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Verification
Confirm that port 53 belongs exclusively to `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Expected result:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Reversibility and System Restoration

If at some point you need to revert these changes to use Windows' native "Mobile
hotspot" feature or share Internet with other adapters:

### Restoring SharedAccess parameters:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Restoring `ServiceDll` (if it was modified in earlier versions):
Early versions of this guide mentioned changing `ServiceDll` to
`ipnathlp.dll.disabled`. **That practice has been discouraged and removed from the
official installer**, since it is unnecessary once `IcsDnsEnabled=0` is set. If
your system was affected previously, you can restore the original value by running
the following in PowerShell as Administrator:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
