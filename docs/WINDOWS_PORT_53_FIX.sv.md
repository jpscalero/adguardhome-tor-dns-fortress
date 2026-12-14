# 🛠️ Slutlig lösning på port 53-konflikten i Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Problemet

När du installerar en lokal DNS-server som **AdGuard Home**, **Pi-hole** eller **Unbound** i Windows 11 eller Windows 10 är det mycket vanligt att servern inte kan lyssna på `0.0.0.0:53` eller `127.0.0.1:53` via UDP, eller att förfrågningarna tyst kastas bort. I webbläsaren visas då fel som:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Varför händer det?
1. **Tjänsten `SharedAccess` (Internet Connection Sharing / ICS)**:
   * Windows 11 har en inbyggd DNS-proxy i biblioteket `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Tjänsten tar `0.0.0.0:53 UDP` med flaggan `SO_EXCLUSIVEADDRUSE`.
2. **Beständig omstart via Hyper-V / WSL / HNS**:
   * Även om du inaktiverar tjänsten med `sc config SharedAccess start= disabled`, har **Host Network Service (`hns`)** eller Hyper-V:s standardväxel (`vEthernet Default Switch`) RPC-händelseutlösare som automatiskt startar `SharedAccess` igen och sätter den tillbaka till `DEMAND_START`.
3. **Socket-konflikten i Windows**:
   * När `svchost.exe` har reserverat `0.0.0.0:53` kan inget annat program binda till `127.0.0.1:53` i IPv4.
   * AdGuard Home tvingas lyssna bara på `[::]:53` (IPv6). Alla IPv4-program och webbläsare blir utan DNS-uppslagning eller fastnar i den gamla ICS-proxyn.

---

## Den tekniska lösningen som används (icke-destruktiv)

### 1. Inbyggd avstängning av DNS-proxyn i `ipnathlp.dll`
Via Windows-registerparametrarna som styr ICS DNS-lyssnare stängs DNS-underkomponenten av utan att ändra systemets binärfiler eller drivrutiner:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Ta bort RPC-utlösarna
Så att nätverks- eller Hyper-V-händelser inte startar tjänsten igen:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Explicit bindning i AdGuard Home (`AdGuardHome.yaml`)
I stället för `0.0.0.0` ställs de explicita gränssnitten in:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Kontroll
Kontrollera att port 53 tillhör enbart `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Förväntat resultat:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Återställning och systemåterställning

Om du någon gång behöver ångra ändringarna för att använda Windows inbyggda funktion "Mobilt hotspot" eller dela Internet med andra adaptrar:

### Återställ SharedAccess-parametrarna:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Återställ `ServiceDll` (om den ändrades i äldre versioner):
Tidiga versioner av guiden föreslog att ändra `ServiceDll` till `ipnathlp.dll.disabled`. **Den metoden avråds och har tagits bort från den officiella installationsprogrammet**, eftersom den inte behövs när `IcsDnsEnabled=0` är inställt. Om ditt system ändrades tidigare kan du återställa originalvärdet genom att köra PowerShell som Administratör:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
