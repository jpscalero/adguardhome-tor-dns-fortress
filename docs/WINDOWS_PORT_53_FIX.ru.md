# 🛠️ Окончательное решение конфликта порта 53 в Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## Проблема

Когда вы устанавливаете локальный DNS-сервер, например **AdGuard Home**, **Pi-hole** или **Unbound**, в Windows 11 или Windows 10, очень часто сервер не может слушать `0.0.0.0:53` или `127.0.0.1:53` по UDP, либо запросы молча отбрасываются. В браузере появляются ошибки вида:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### Почему это происходит?
1. **Служба `SharedAccess` (Общий доступ к подключению к Интернету / ICS)**:
   * Windows 11 содержит встроенный DNS-прокси в библиотеке `ipnathlp.dll` (Internet Protocol NAT Helper).
   * Эта служба занимает `0.0.0.0:53 UDP` с флагом `SO_EXCLUSIVEADDRUSE`.
2. **Постоянный перезапуск из-за Hyper-V / WSL / HNS**:
   * Даже если отключить службу командой `sc config SharedAccess start= disabled`, **Служба сети узла (`hns`)** или виртуальный коммутатор Hyper-V по умолчанию (`vEthernet Default Switch`) имеют триггеры событий RPC, которые автоматически включают `SharedAccess` и снова ставят `DEMAND_START`.
3. **Конфликт сокетов в Windows**:
   * Когда `svchost.exe` занял `0.0.0.0:53`, никакое другое приложение не может привязаться к `127.0.0.1:53` в IPv4.
   * AdGuard Home вынужден слушать только `[::]:53` (IPv6). Все приложения и браузеры IPv4 остаются без разрешения DNS или застревают в старом прокси ICS.

---

## Применённое техническое решение (не разрушительное)

### 1. Штатное отключение DNS-прокси в `ipnathlp.dll`
Через параметры реестра Windows, которые управляют DNS-слушателем ICS, отключается подкомпонент DNS без изменения системных двоичных файлов и драйверов:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. Удаление триггеров RPC
Чтобы сетевые события или Hyper-V не включали службу снова:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. Явная привязка в AdGuard Home (`AdGuardHome.yaml`)
Вместо `0.0.0.0` настраиваются явные интерфейсы:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. Проверка
Убедитесь, что порт 53 принадлежит только `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
Ожидаемый результат:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 Обратимость и восстановление системы

Если когда-нибудь понадобится отменить эти изменения, чтобы использовать встроенную функцию Windows «Мобильный хот-спот» или раздавать Интернет другим адаптерам:

### Восстановление параметров SharedAccess:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### Восстановление `ServiceDll` (если его меняли в старых версиях):
Ранние версии этого руководства советовали менять `ServiceDll` на `ipnathlp.dll.disabled`. **Эта практика признана нежелательной и удалена из официального установщика**, потому что она не нужна после настройки `IcsDnsEnabled=0`. Если вашу систему изменили раньше, верните исходное значение в PowerShell от имени администратора:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
