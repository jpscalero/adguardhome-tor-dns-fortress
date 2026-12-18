# DNS على جميع الواجهات (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**التاريخ:** 2026-11-28
**التحديث:** 2026-11-30
**النطاق:** Windows 11، AdGuard Home + Tor + جسر DoH/Tor

> **الحالة الحالية:** لدى هذا الجهاز بروتوكول IPv6 معطل بموجب السياسة
> (`DisabledComponents=255`) ولا توجد عناوين IPv6 على الواجهات.
> ولهذا السبب فإن الإعداد النشط هو IPv4 `127.0.0.1`؛ أما تعليمات IPv6
> الواردة في هذا المستند فلا تنطبق إلا إذا كانت مكدسة IPv6 مفعلة.

## المشكلة

كان الحصن يثبت IPv4 `127.0.0.1` فقط. واحتفظت شبكة Wi-Fi بخادم DNS الخاص بالموجه
(`192.168.0.1`)، كما احتفظت عدة واجهات، بما في ذلك Wi-Fi الافتراضي، وBluetooth،
والمحولات غير المتصلة، ومحول VirtualBox host-only، بخوادم IPv6 DNS
`fec0:0:0:ffff::1/2/3`. وقد ترك ذلك مساراً يمكن من خلاله للاتصال أن
يحل الأسماء خارج AdGuard.

## النطاق المطبق

تُضبط **كل واجهة غير استرجاعية تمتلك عنوان IPv4 أو IPv6 واحداً على الأقل**،
حتى لو كانت غير متصلة. ويشمل ذلك:

- Ethernet وWi-Fi.
- المحولات الافتراضية والمخفية، مثل واجهات Wi-Fi الافتراضية.
- Bluetooth.
- المحولات غير المتصلة التي تمتلك عنوان رابط محلي (link-local).

تتلقى كل واجهة:

- IPv4: `127.0.0.1` (دائماً).
- IPv6: `::1` فقط إذا كانت مكدسة IPv6 مفعلة. ومع `DisabledComponents=255`
  يُترك IPv6 كما هو لعدم وجود عنوان قابل للاستخدام.

تُستثنى واجهة الاسترجاع المحلي الوهمية (loopback) لأنها ليست مخرجاً للشبكة.
ولا يتم المساس بالواجهات التي لا تمتلك عنوان IP (مثل WAN Miniport وTeredo وغيرها).

## التغييرات

| الملف | التغيير |
|---|---|
| `scripts/failsafe-dns.ps1` | يُبقي IPv4 على كل واجهة غير استرجاعية تمتلك IP ويضيف IPv6 `::1` إذا كان مفعلاً؛ ويشمل Wi-Fi غير المتصل. |
| `scripts/install_fortress.ps1` | يطبق `127.0.0.1`، وإذا كان IPv6 مفعلاً يطبق `::1`. |
| `scripts/repair-system.ps1` | يطبق `-SetSystemDns` كلاً من IPv4، وعند الاقتضاء IPv6، على الواجهات التي تمتلك IP. |
| `scripts/test_fortress.ps1` | يتطلب الفحص 17 عنوان IPv4 `127.0.0.1`؛ ومع تفعيل IPv6 يتطلب أيضاً `::1`، والاستماع على `::1:53` وإجراء استعلام حقيقي. |

## التطبيق اليدوي

في وحدة تحكم **بصلاحيات مرتفعة (elevated)**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

لا يغيّر آلية الأمان (failsafe) إعدادات DNS إلا إذا استجاب AdGuard. وإذا لم يستجب AdGuard،
فإنها تدخل في وضع الطوارئ حتى لا تترك الجهاز دون شبكة.

## التحقق

### 1. الإعداد لكل واجهة

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

النتيجة المتوقعة: تُظهر كل واجهة غير استرجاعية تمتلك IP القيمة `127.0.0.1` لـ
IPv4، وإذا كان IPv6 مفعلاً فتُظهر `::1`. يجب ألا يظل أي عنوان `192.168.0.1` أو `fec0:...`
على أي واجهة تمتلك IP. على هذا الجهاز، IPv6 معطل، لذا فإن IPv4 فقط هو
المطلوب.

### 2. استماع AdGuard على IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

يجب أن يظهر `127.0.0.1`، وإذا كان IPv6 مفعلاً فيجب أن يظهر `::1` أيضاً؛ ويجب أن تكون
العملية المالكة هي `AdGuardHome`.

### 3. استعلام حقيقي عبر كلا البروتوكولين

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

يجب أن يُرجع استعلام IPv4 إجابة من نوع A دون مغادرة الجهاز. ولا ينطبق
استعلام IPv6 إلا إذا كانت مكدسة IPv6 مفعلة.

### 4. المجموعة الكاملة

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

يجب أن يُظهر الفحص 17 صحة IPv4، وإذا كان IPv6 مفعلاً فيجب أن يُظهر `::1` أيضاً:

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## نتيجة التحقق

تم التحقق في 2026-11-30: الواجهات الست غير الاسترجاعية التي تمتلك IP تستخدم
`127.0.0.1`؛ وبروتوكول IPv6 معطل بموجب السياسة ولا توجد عناوين IPv6 على
الجهاز. وتجتاز المجموعة الكاملة 23/23 مع تكييف الفحص 17 مع تلك الحالة.

## الحدود

- **الاسترجاع المحلي (Loopback):** مستثنى من الإعداد؛ إذ ليس مسار خروج.
- **الواجهات دون عنوان IP:** لا يُمسّ بها لأنها لا تستطيع الحل.
- **VPN:** يمكن لـ VPN فرض خادم DNS الخاص به عند الاتصال. إذا حدث ذلك، راجع
  إعداداته أو أضف استثناءً صريحاً.
- **وضع الطوارئ:** إذا توقف AdGuard عن الاستجابة، يضبط failsafe عنوان IPv4 عاماً
  لاستعادة الشبكة ويعطّل قواعد منع التسريب. إنه وضع استرداد،
  وليس الحالة الطبيعية.
- **شبكات IPv6 فقط:** تتطلب تفعيل IPv6 ووجود خادم علوي IPv6 قابل للوصول؛
  يستخدم الملف الحالي جسر DoH/Tor المحلي أو Tor DNSPort عبر
  IPv4.
- **تعطيل IPv6:** لا يتم ضبط `::1` لعدم وجود عنوان IPv6 صالح للاستخدام؛
  ولا يوجد أي تسريب عبر هذا البروتوكول.

## التراجع

لإعادة المحولات إلى DNS التلقائي:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

بعد ذلك، إذا أردت الإبقاء على الحصن، طبّق failsafe مجدداً وأعد
توليد بيان السلامة:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
