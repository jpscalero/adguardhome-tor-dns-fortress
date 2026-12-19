# DNS at all interfaces (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

 **2026-11-28**
**تحديث:** 2026-11-30
**Scope:** Windows 11, AdGuard Home + Tor + DoH / Tor bridge

> **الحالة الراهنة:** هذا الحاسوب لديه IPv6 معوقة من قبل السياسة
> (`DisabledComponents=255`ولا توجد عناوين IPv6 في الواجهات
> أن التشكيلة النشطة هي IPv4 `127.0.0.1`; IPv6 instructions of
> تنطبق هذه الوثيقة فقط إذا مكنت كومة IPv6.

## المشكلة

القلعة فقط وضعت IPv4 `127.0.0.1`لقد حافظت الزوجة على الحمض النووي من
جهاز توجيه (جهاز)`192.168.0.1`والعديد من الوصلات البينية، بما في ذلك الوي فاي الافتراضي،
(بلوتووث)، المُتكيفين المُفصلين، ومُتطوّر (فيرتال بوكس) الوحيد،
لقد أمسكوا بـ Ipv6 `fec0:0:0:ffff::1/2/3` هذا يترك الطريق
الإتصال يمكن أن يحل خارج (أدغارد)

## النطاق المطبق

♪ All interfaces with at least one
أو IPv6 * عنوان، حتى لو تم فصلها. ويشمل ذلك ما يلي:

- Ethernet و WiFi.
- التكييفات الافتراضية والخفية، مثل الوصلات البينية الافتراضية للواي فاي.
- بلوتوث
- مكيفين متصلين بالاتجاه المحلي

ويتلقى كل واجهة منها ما يلي:

- IPv4: `127.0.0.1` (always).
- IPv6: `::1` only if the IPv6 pile is enabled. مع
`DisabledComponents=255` لا تلمس IPv6 لأنه ليس هناك عنوان لاستخدام.

"الوجه المتقطع المُستثنى" "لأنه ليس ناتج شبكة" The
ولم يتم لمس الوصلات البينية التي لا تحمل عنواناً من عنوان IP (WAN Miniport, Teredo, etc.).

## التغييرات

| Ficero | التغيير |
|---|---|
| `scripts/failsafe-dns.ps1` | الحفاظ على IPv4 على جميع الوصلات الناقصة مع IP وإضافات IPv6 `::1` إذا كان مُمكّناً يشمل (واي فاي) مجاناً |
| `scripts/install_fortress.ps1` | التطبيق `127.0.0.1` و إذا تم تمكين IPv6 `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` ينطبق IPv4، وحسب الاقتضاء، IPv6 على واجهات IP. |
| `scripts/test_fortress.ps1` | الاختبار 17 يتطلب IPv4 `127.0.0.1` IPv6 مُمكَّن أيضاً `::1`اسمع `::1:53` والتشاور الفعلي. |

## التطبيق الدليلي

على لوحة **عالية**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

فالسلامة لا تتغير إلا إذا رد (أدغارد) إن لم يرد (أدغارد)
الدخول في حالة الطوارئ لتجنب ترك المعدات بدون شبكة

## التحقق

### 1 التشكيلة المشتركة

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

النتيجة المتوقعة: كل واجهة بدون تردد مع IP تعرض `127.0.0.1`
IPv4 and, if IPv6 is enabled, `::1`. `192.168.0.1` و
`fec0:...` في واجهة IP على هذا الكمبيوتر IPv6 انه معاق أيضا
هذا مطلوب فقط

### 2. (أدغارد) يستمع إلى (آي بي في 6)

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` ينبغي أن يظهر، وإذا تم تفعيل IPv6، كذلك ينبغي `::1`العملية
يجب أن يكون المالك `AdGuardHome`.

### 3 التشاور مع كلا البروتوكولين

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

The IPv4 consultation should return an A response without leaving the equipment. The
ولا ينطبق فحص IPv6 إلا إذا تم تمكين كومة IPv6.

### 4. Suite

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

الشيك 17 يجب أن يظهر IPv4 كما هو صحيح وإذا تم تمكين IPv6
أيضا `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## نتائج الاختبار

الشيك 2026-11-30: الوصلات الـ6 بدون تردد مع استخدام IP
`127.0.0.1` IPv6 معوق من قبل السياسة وليس هناك عناوين IPv6
الفريق تجتاز الجناح الكامل 23/23 مع تكيف 17 مع ذلك
الوضع

## الحدود

- **لوباك:** هذا ليس طريق الخروج
- **interfaces without IP:** cannot be touched because they cannot be solved.
- **VPN:** يمكن للشبكة أن تُنفّذ نظامها الخاص بالتواصل
اراجعوا أماكنكم او اضيفوا استبعاد صريح
- **أسلوب الطوارئ:** إذا توقف (أدغارد) عن الرد، فإن (فايلسينيور) يضع (آي بي في 4)
الجمهور لاسترجاع الشبكة وإبطال قوانين مكافحة الهروب هذه طريقة
التعافي، ليس الوضع الطبيعي.
- **IPv6-only networks:** require IPv6 enabled and an accessible IPv6 upstream
The current profile uses the DoH / Tor local or Tor DNSPort bridge for IPv4.
- **IPv6 disabled:** لم يتم تشكيلها `::1` لأنه لا يوجد إتجاه
لا يهرب من هذا البروتوكول

## التحويل

لإعادة المكيّفين إلى الـ دي إن أي

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

إذا كنت ستحافظ على القلعة مرة أخرى
لتجديد بيان النزاهة:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
