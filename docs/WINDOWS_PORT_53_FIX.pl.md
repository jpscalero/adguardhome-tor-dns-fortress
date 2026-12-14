# 🛠️ Ostateczne rozwiązanie konfliktu portu 53 w Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Problem

Gdy instalujesz lokalny serwer DNS, taki jak **AdGuard Home**, **Pi-hole** lub **Unbound** w Windows 11 lub Windows 10, bardzo często serwer nie może nasłuchiwać na `0.0.0.0:53` lub `127.0.0.1:53` w UDP albo zapytania są po cichu odrzucane. W przeglądarce pojawiają się wtedy błędy typu:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Dlaczego tak się dzieje?
1. **Usługa `SharedAccess` (Udostępnianie połączenia internetowego / ICS)**:
   * Windows 11 zawiera wbudowany serwer proxy DNS w bibliotece `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Ta usługa zajmuje `0.0.0.0:53 UDP` z flagą `SO_EXCLUSIVEADDRUSE`.
2. **Trwałe ponowne uruchamianie przez Hyper-V / WSL / HNS**:
   * Nawet jeśli wyłączysz usługę poleceniem `sc config SharedAccess start= disabled`, **Usługa sieci hosta (`hns`)** lub domyślny przełącznik Hyper-V (`vEthernet Default Switch`) mają wyzwalacze zdarzeń RPC, które automatycznie włączają `SharedAccess` i ustawiają go ponownie na `DEMAND_START`.
3. **Konflikt gniazd w Windows**:
   * Gdy `svchost.exe` zarezerwuje `0.0.0.0:53`, żadna inna aplikacja nie może powiązać się z `127.0.0.1:53` w IPv4.
   * AdGuard Home musi wtedy nasłuchiwać tylko na `[::]:53` (IPv6). Wszystkie aplikacje i przeglądarki IPv4 zostają bez rozwiązywania DNS albo utykają w starym proxy ICS.

---

## Zastosowane rozwiązanie techniczne (nie destrukcyjne)

### 1. Natywne wyłączenie proxy DNS w `ipnathlp.dll`
Za pomocą parametrów rejestru Windows, które sterują listenerem DNS usługi ICS, wyłącza się podkomponent DNS bez zmiany plików binarnych ani sterowników systemu:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Usunięcie wyzwalaczy RPC
Aby zdarzenia sieciowe lub Hyper-V nie włączały usługi ponownie:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Jawne przypisanie w AdGuard Home (`AdGuardHome.yaml`)
Zamiast `0.0.0.0` ustawia się jawne interfejsy:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Weryfikacja
Sprawdź, że port 53 należy wyłącznie do `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Oczekiwany wynik:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Odwracalność i przywracanie systemu

Jeśli kiedyś będziesz musiał cofnąć te zmiany, aby użyć natywnej funkcji Windows „Strefa z mobilnym dostępem bezprzewodowym” albo udostępnić internet innym adapterom:

### Przywrócenie parametrów SharedAccess:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Przywrócenie `ServiceDll` (jeśli zmieniono je w starszych wersjach):
Wczesne wersje tego przewodnika zalecały zmianę `ServiceDll` na `ipnathlp.dll.disabled`. **To podejście zostało odradzone i usunięte z oficjalnego instalatora**, ponieważ nie jest potrzebne po ustawieniu `IcsDnsEnabled=0`. Jeśli twój system został wcześniej zmieniony, możesz przywrócić oryginalną wartość, uruchamiając w PowerShell jako Administrator:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
