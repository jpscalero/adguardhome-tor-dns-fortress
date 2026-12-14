# 🛠️ الحل النهائي لتعارض المنفذ 53 في Windows 11 / 10

[English](WINDOWS_PORT_53_FIX.en.md) · [Español](WINDOWS_PORT_53_FIX.md) · [Français](WINDOWS_PORT_53_FIX.fr.md) · [Deutsch](WINDOWS_PORT_53_FIX.de.md) · [Português](WINDOWS_PORT_53_FIX.pt.md) · [Italiano](WINDOWS_PORT_53_FIX.it.md) · [Polski](WINDOWS_PORT_53_FIX.pl.md) · [Русский](WINDOWS_PORT_53_FIX.ru.md) · [中文](WINDOWS_PORT_53_FIX.zh.md) · [العربية](WINDOWS_PORT_53_FIX.ar.md) · [Ελληνικά](WINDOWS_PORT_53_FIX.el.md) · [Svenska](WINDOWS_PORT_53_FIX.sv.md)

## المشكلة

عند تثبيت خادم DNS محلي مثل **AdGuard Home** أو **Pi-hole** أو **Unbound** في Windows 11 أو Windows 10، يكون من الشائع جدًا أن لا يستطيع الخادم الاستماع على `0.0.0.0:53` أو `127.0.0.1:53` عبر UDP، أو أن تُسقط الطلبات بصمت فتظهر في المتصفح أخطاء مثل:
```text
DNS_PROBE_POSSIBLE
DNS_PROBE_FINISHED_BAD_CONFIG
```

### لماذا يحدث ذلك؟
1. **الخدمة `SharedAccess` (مشاركة اتصال الإنترنت / ICS)**:
   * يتضمن Windows 11 وكيل DNS مدمجًا داخل المكتبة `ipnathlp.dll` (Internet Protocol NAT Helper).
   * تستحوذ هذه الخدمة على `0.0.0.0:53 UDP` بالعلامة `SO_EXCLUSIVEADDRUSE`.
2. **إعادة تشغيل مستمرة بسبب Hyper-V / WSL / HNS**:
   * حتى إذا عطّلت الخدمة بالأمر `sc config SharedAccess start= disabled`، فإن **خدمة شبكة المضيف (`hns`)** أو المحوّل الافتراضي في Hyper-V (`vEthernet Default Switch`) لديها مشغلات أحداث RPC تعيد تشغيل `SharedAccess` تلقائيًا وتعيده إلى `DEMAND_START`.
3. **تعارض المقابس في Windows**:
   * عندما يحجز `svchost.exe` العنوان `0.0.0.0:53`، لا يمكن لأي تطبيق آخر الارتباط بـ `127.0.0.1:53` في IPv4.
   * يُضطر AdGuard Home إلى الاستماع على `[::]:53` (IPv6) فقط، فتبقى جميع تطبيقات ومتصفحات IPv4 بدون حل DNS أو عالقة في وكيل ICS القديم.

---

## الحل التقني المطبَّق (غير هدّام)

### 1. تعطيل وكيل DNS الأصلي في `ipnathlp.dll`
عبر معاملات سجل Windows التي تتحكم في مستمع DNS الخاص بـ ICS، يُعطَّل المكوّن الفرعي DNS دون تغيير ملفات النظام الثنائية أو برامج التشغيل:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNS' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'EnableDNSMcast' -Value 0 -Type DWord
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'DnsDoneNotification' -Value 1 -Type DWord
```

### 2. إزالة مشغلات RPC
لمنع أحداث الشبكة أو Hyper-V من إعادة تشغيل الخدمة:
```cmd
sc.exe triggerinfo SharedAccess delete
sc.exe failure SharedAccess reset= 0 actions= ""
sc.exe config SharedAccess start= disabled
```

### 3. ربط صريح في AdGuard Home (`AdGuardHome.yaml`)
بدلًا من `0.0.0.0`، تُضبط الواجهات بشكل صريح:
```yaml
dns:
  bind_hosts:
    - 127.0.0.1
    - '::1'
  port: 53
```

### 4. التحقق
تأكد أن المنفذ 53 مملوك حصريًا لـ `AdGuardHome.exe`:
```powershell
Get-NetUDPEndpoint -LocalPort 53 | Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Process'; E={(Get-Process -Id $_.OwningProcess).ProcessName}}
```
النتيجة المتوقعة:
```text
LocalAddress LocalPort OwningProcess Process
------------ --------- ------------- -------
127.0.0.1           53          3628 AdGuardHome
::1                 53          3628 AdGuardHome
```

---

## 🔄 إمكانية الرجوع واستعادة النظام

إذا احتجت في أي وقت إلى التراجع عن هذه التغييرات لاستخدام وظيفة Windows الأصلية "منطقة تغطية لاسلكية متنقلة" أو لمشاركة الإنترنت مع محوّلات أخرى:

### استعادة معاملات SharedAccess:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'IcsDnsEnabled' -Value 1 -Type DWord
sc.exe config SharedAccess start= demand
```

### استعادة `ServiceDll` (إذا مُعدِّلة في إصدارات سابقة):
ذكرت الإصدارات المبكرة من هذا الدليل تغيير `ServiceDll` إلى `ipnathlp.dll.disabled`. **هذه الممارسة غير مُوصى بها وأُزيلت من المثبّت الرسمي**، لأنها غير ضرورية بعد ضبط `IcsDnsEnabled=0`. إذا كان نظامك قد تأثر سابقًا، يمكنك استعادة القيمة الأصلية بتشغيل PowerShell كمسؤول:
```powershell
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters' -Name 'ServiceDll' -Value '%SystemRoot%\System32\ipnathlp.dll' -Type ExpandString
```
