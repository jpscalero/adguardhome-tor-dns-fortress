# 🛠️ Endgültige Lösung für den Port-53-Konflikt unter Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Das Problem

Wenn Sie einen lokalen DNS-Server wie **AdGuard Home**, **Pi-hole** oder **Unbound** unter Windows 11 oder Windows 10 installieren, kommt es sehr häufig vor, dass der Server nicht auf `0.0.0.0:53` oder `127.0.0.1:53` per UDP lauschen kann oder dass Anfragen still verworfen werden. Im Browser erscheinen dann Fehler wie:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Warum passiert das?
1. **Der Dienst `SharedAccess` (Internetverbindungsfreigabe / ICS)**:
   * Windows 11 enthält einen eingebauten DNS-Proxy in der Bibliothek `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Dieser Dienst belegt `0.0.0.0:53 UDP` mit dem Flag `SO_EXCLUSIVEADDRUSE`.
2. **Dauerhafter Neustart durch Hyper-V / WSL / HNS**:
   * Auch wenn Sie den Dienst mit `sc config SharedAccess start= disabled` deaktivieren, haben der **Host Network Service (`hns`)** oder der Standard-Switch von Hyper-V (`vEthernet Default Switch`) RPC-Ereignisauslöser, die `SharedAccess` automatisch wieder auf `DEMAND_START` setzen.
3. **Der Socket-Konflikt unter Windows**:
   * Wenn `svchost.exe` `0.0.0.0:53` reserviert hat, kann sich keine andere Anwendung in IPv4 an `127.0.0.1:53` binden.
   * AdGuard Home muss dann nur auf `[::]:53` (IPv6) lauschen. Alle IPv4-Anwendungen und Browser haben dann keine DNS-Auflösung oder hängen im alten ICS-Proxy.

---

## Die angewendete technische Lösung (nicht destruktiv)

### 1. Native Deaktivierung des DNS-Proxys in `ipnathlp.dll`
Über die Windows-Registrierungsparameter, die den DNS-Listener von ICS steuern, wird die DNS-Unterkomponente deaktiviert, ohne Binärdateien oder Treiber des Systems zu ändern:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Entfernen der RPC-Auslöser
Damit Netzwerk- oder Hyper-V-Ereignisse den Dienst nicht wieder starten:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Feste Bindung in AdGuard Home (`AdGuardHome.yaml`)
Statt `0.0.0.0` werden die Schnittstellen ausdrücklich gesetzt:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Prüfung
Prüfen Sie, dass Port 53 ausschließlich zu `AdGuardHome.exe` gehört:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Erwartetes Ergebnis:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Umkehrbarkeit und Wiederherstellung des Systems

Wenn Sie diese Änderungen später rückgängig machen müssen, um die Windows-Funktion „Mobile Hotspot“ zu nutzen oder Internet mit anderen Adaptern zu teilen:

### SharedAccess-Parameter wiederherstellen:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### `ServiceDll` wiederherstellen (falls in früheren Versionen geändert):
Frühe Versionen dieser Anleitung empfahlen, `ServiceDll` auf `ipnathlp.dll.disabled` zu setzen. **Diese Praxis wird nicht mehr empfohlen und wurde aus dem offiziellen Installer entfernt**, weil sie nach `IcsDnsEnabled=0` nicht nötig ist. Wenn Ihr System früher geändert wurde, können Sie den Originalwert in PowerShell als Administrator wiederherstellen:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
