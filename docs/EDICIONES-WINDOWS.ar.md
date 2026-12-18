# التوافق حسب إصدار Windows وعبر Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

يوضح هذا المستند وحدات الحصن (fortress) التي يتم تفعيلها على إصدارات **Windows Home و Pro و Education و Enterprise**، وما يتم تخطيه في كل منها، وما إذا كان كل شيء يعمل عندما يكون الجهاز متصلاً عبر **كابل Ethernet** بدلاً من Wi-Fi.

> **ملخص:** نواة DNS و Tor وجدار الحماية وآلية الأمان الاحتياطية (failsafe) والمراقب (watchdog) متطابقة تماماً في جميع الإصدارات. ما يتغير هو التقسية الأصلية (native hardening) لنظام Windows التي يمكن إضافتها فوقها. يبقى إصدار Home على الملف التعريفي الأساسي؛ بينما تضيف إصدارات Pro و Education و Enterprise وحدات تدقيق وفحوصات، دون حظر تلقائي للتطبيقات أبداً.

---

## 1. كيف يتم اكتشاف الإصدار

يقرأ المثبّت الإصدار الفعلي من سجل Windows (Registry) ويحسب ملفاً تعريفياً:

```powershell
# See the profile without changing anything
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

يستخدم الاكتشاف القيم التالية:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName` و `DisplayVersion` و `CurrentBuildNumber` و `UBR`
- `[Environment]::Is64BitOperatingSystem`

الإصدارات المعروفة:

| إصدار Windows | قيمة EditionID المعتادة | الملف التعريفي | المستوى (Tier) |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter`، إلخ. | Enterprise | 4 (غير مدعوم رسمياً) |
| إصدار غير معروف | — | Home (الحد الأدنى) | 1 |

يتم التمييز بين `Windows 10` و `Windows 11` حسب رقم البناء (`22000` أو أعلى هو Windows 11). يتم عرض الإصدار (`22H2`، `23H2`، `24H2`، `26H2`...) لكنه لا يغيّر الملف التعريفي: ما يحكم الأمر هو الإصدار والقدرات الفعلية للنظام.

### فرض ملف تعريفي

يمكن طلب ملف تعريفي محدد للاختبار أو للتثبيت المتحكم به:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

الفرض **لا يبتكر قدرات غير موجودة**: إذا تم فرض ملف Enterprise على Windows Home، فستظل الوحدات التي لا يدعمها Home قيد التخطي. يحدد الملف التعريفي المفروض فقط أيّاً من الوحدات المتاحة تتم محاولة تطبيقها.

بالإضافة إلى ذلك، فإن الملف التعريفي المطلوب **لا يتجاوز الإصدار الفعلي أبداً**: يتم تقليص قيمة `Tier` الفعلية إلى المستوى المكتشف، ويظهر الملف التعريفي بصيغة `Enterprise (forced, limited to Advanced)`. بهذه الطريقة، يحظر كل جهاز الملفات التعريفية التي لا تنتمي إليه، حتى لو تم تمرير المعامل يدوياً:

| الإصدار الفعلي | الملفات التعريفية التي يمكنه تشغيلها | الملفات التعريفية التي يتم تقليصها |
|---|---|---|
| Home | Home (الأساسي) | Pro و Education و Enterprise |
| Pro | Home و Pro (حتى المتقدم) | Education و Enterprise |
| Education | Home و Pro و Education (حتى Education) | Enterprise |
| Enterprise | الكل (حتى Enterprise) | — |

للتحقق من ذلك دون تغيير أي شيء:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

على جهاز Home أو Pro أو Education ستُظهر المخرجات السطر `EnterpriseReport: Not available on this Windows edition` وقيمة `Tier` مقلّصة في ترويسة الملف التعريفي.

---

## 2. مصفوفة الوحدات

دليل الرموز: ✅ مطبّق أو تم فحصه؛ — تم تخطيه.

| الوحدة | Home | Pro | Education | Enterprise | ما تفعله |
|---|:---:|:---:|:---:|:---:|---|
| **نواة DNS/Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home، و Tor SOCKS5، و DoH، و `.onion` DNSPort، والمرشحات، والذاكرة المؤقتة، وجدار الحماية المانع للتسريب، وآلية failsafe، والمراقب (watchdog)، و DoH في المتصفح، وقائمة ACL لملف `.env`. |
| **تسجيل جدار الحماية** | — | ✅ | ✅ | ✅ | يفعّل تسجيل الحزم المحظورة في ملفات Domain و Private و Public. |
| **تسجيل عميل DNS** | — | ✅ | ✅ | ✅ | يفعّل قناة `Microsoft-Windows-DNS-Client/Operational` لأغراض التشخيص. |
| **Defender في وضع التدقيق** | — | ✅ | ✅ | ✅ | قواعد ASR و Network Protection و Controlled Folder Access في وضع **التدقيق (audit)**، دون حظر التطبيقات. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | يتحقق من وجود سياسات `.cip` نشطة؛ ولا يعدّلها. |
| **BitLocker** | — | ✅ | ✅ | ✅ | يتحقق من حالة التشفير؛ ولا يفعّل BitLocker ولا يولّد مفاتيح. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | يتحقق مما إذا كانت الميزات متوفرة؛ ولا يقوم بتثبيتها. |
| **AppLocker** | — | — | ✅ | ✅ | يتحقق من الخدمة والسياسات؛ ولا يحظر التطبيقات. |
| **Credential Guard** | — | — | ✅ | ✅ | يتحقق من VBS/Credential Guard؛ ولا يغيّر إعدادات الإقلاع. |
| **Application Guard** | — | — | ✅ | ✅ | يتحقق مما إذا كانت الميزة مثبتة؛ ولا يفعّلها. |
| **تقرير Enterprise** | — | — | — | ✅ | ينشئ ملف `edition-hardening.report.json` بجميع الحالات ونتائج التدقيق. |

### لماذا لا يحتوي Home على وحدات Pro

ليس هذا قيداً مصطنعاً: فإصدار Windows Home لا يتضمن محرر نهج المجموعة المحلي (`gpedit.msc`)، ولا AppLocker، ولا Credential Guard، ولا BitLocker الكامل، ولا Hyper-V، ولا Windows Sandbox. كما أنه لا يدعم قواعد ASR في Defender بنفس التغطية الموجودة في Pro/Enterprise. لا تعتمد نواة الحصن على أي من ذلك، لذا يعمل Home بشكل مثالي مع الملف التعريفي الأساسي.

### لماذا لا يحتوي Pro على AppLocker أو Credential Guard

تخصص Microsoft ميزتي AppLocker و Credential Guard لإصداري **Education و Enterprise**. يمتلك Pro ميزات App Control/WDAC و BitLocker و Hyper-V و Sandbox وقواعد ASR/NP/CFA في وضع التدقيق؛ ولهذا السبب فإن ملفه التعريفي هو "متقدم" (Advanced) وليس "Enterprise".

تتوفر ميزة Controlled Folder Access أيضاً في Home، لكن وحدة التدقيق تُفعّل بدءاً من Pro فصاعداً حتى لا يتغير الملف التعريفي الأساسي لـ Home. ولا يتم تفعيلها في وضع الحظر على أي إصدار.

### ما يتم تطبيقه فعلياً

- **تسجيل جدار الحماية**: يغيّر `LogBlocked` والحد الأقصى لحجم السجل. تُحفظ القيمة السابقة من أجل `-Undo`.
- **تسجيل عميل DNS**: يفعّل قناة أحداث. تُحفظ حالة تفعيلها السابقة من أجل `-Undo`.
- **Defender في وضع التدقيق**: إذا كان Defender نشطاً، يضيف قواعد ASR في وضع `AuditMode`، ويفعّل Network Protection في وضع التدقيق (`2`) و Controlled Folder Access في وضع التدقيق (`2`). ولا يضع **أي شيء** في وضع الحظر.
- **AppLocker و App Control/WDAC و Credential Guard و BitLocker و Hyper-V و Sandbox و Application Guard**: للقراءة فقط. يتم الإبلاغ عن حالتها ولا يتم تغييرها.
- **تقرير Enterprise**: ملف JSON يحتوي على الملف التعريفي، والوحدات المطبّقة، والوحدات المتخطاة، والقراءات، والتحذيرات.

---

## 3. ما يتغير في كل إصدار

### Windows Home — الملف التعريفي الأساسي

- النواة الكاملة: DNS محلي، و Tor، و DoH، و `.onion`، والمرشحات، وجدار الحماية، وآلية failsafe، والمراقب (watchdog)، و DoH في المتصفح، وقائمة ACL لبيانات الاعتماد.
- دون وحدات تدقيق Windows.
- هو الملف التعريفي الموصى به للأجهزة المنزلية: مساحة تغيير أقل ونفس ضمانات DNS.

### Windows Pro — الملف التعريفي المتقدم

- كل ما في Home.
- تسجيل جدار الحماية وعميل DNS لتشخيص عمليات الحظر.
- تدقيق Defender (ASR/NP/CFA) دون حظر.
- فحوصات App Control/WDAC و BitLocker و Hyper-V/Sandbox.

### Windows Education — الملف التعريفي Education

- كل ما في Pro.
- فحوصات AppLocker و Credential Guard و Application Guard.
- مفيد على الأجهزة التعليمية التي لديها بالفعل سياسات تطبيقات.

### Windows Enterprise — الملف التعريفي Enterprise

- كل ما في Education.
- تقرير موحّد `edition-hardening.report.json`.
- يعرض حالة التدقيق المتقدم وحالة كل قدرة.
- لا يفعّل AppLocker/WDAC/Credential Guard تلقائياً: في بيئة الشركات يجب نشر تلك السياسات عبر Intune/GPO واختبارها أولاً.

### الإصدارات الخاصة

- **Pro for Workstations**: نفس قدرات Pro بالنسبة للحصن.
- **Pro Education**: يُعامل كـ Pro؛ لا يُضمن وجود AppLocker/Credential Guard.
- **Enterprise LTSC / IoT Enterprise**: الملف التعريفي Enterprise؛ قد لا تكون بعض الميزات الاختيارية (Application Guard، Store) مثبتة. يعكس التقرير ذلك كـ `not found`.
- **Windows Server**: يُكتشف كـ Enterprise، لكن المشروع مصمم لإصدارات سطح المكتب Windows 10/11. لا يُضمن عمل GoodbyeDPI ووحدات سطح المكتب.

---

## 4. كيفية التطبيق والتراجع

يستدعي المثبّت تلقائياً:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

لمعرفة ما سيفعله دون تغيير أي شيء:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

إذا كنت تفضل تثبيت النواة فقط وعدم المساس بالتقسية الأصلية، فاستخدم `install_fortress.ps1 -SkipEditionHardening`. لا يفعل المثبّت السهل ذلك افتراضياً: في Home لا توجد وحدات إضافية، وفي Pro/Enterprise يتم تطبيقها في وضع التدقيق.

للتراجع عن تغييرات جدار الحماية وعميل DNS و Defender:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

تُحفظ الحالة الأصلية في:

```text
C:\AdGuardHome\edition-hardening.state.json
```

ويُحفظ التقرير القابل للقراءة آلياً في:

```text
C:\AdGuardHome\edition-hardening.report.json
```

كما يشغّل `DESINSTALAR.cmd` الخيار `-Undo` تلقائياً. وإذا تعذر التراجع عن أي تغيير، فإنه يحتفظ بملف الحالة لإعادة المحاولة ويصدر تحذيراً.

---

## 5. هل يعمل كل شيء عبر Ethernet؟

**نعم.** تعمل نواة الحصن عبر كابل Ethernet بنفس الطريقة التي تعمل بها عبر Wi-Fi. لا تعتمد أي ميزة على المحوّل اللاسلكي:

| المكوّن | الاعتماد على Ethernet |
|---|---|
| AdGuard Home | يستمع على `127.0.0.1:53` و `::1:53`؛ لا يعتمد على الواجهة المادية. |
| Tor SOCKS5 | يستمع على `127.0.0.1:9050`؛ يخرج الترافيك عبر الاتصال النشط، سواء أكان Ethernet أم Wi-Fi. |
| Tor DNSPort | يستمع على `127.0.0.1:5350`؛ يحل نطاقات `.onion` دون الاعتماد على الواجهة. |
| جدار الحماية المانع للتسريب | يحظر المنافذ الصادرة 53/UDP و 53/TCP و 853/TCP و 5353/UDP؛ ينطبق على كل واجهة. |
| آلية الأمان (Failsafe) | يضبط المحوّلات المادية النشطة، بما في ذلك Ethernet. |
| المراقب (Watchdog) | يدرج `Ethernet` في مزامنة عنوان IP المحلي إذا كانت خدمة LAN مفعّلة. |
| GoodbyeDPI | يعمل على مستوى WinDivert؛ ولا يميّز بين Ethernet و Wi-Fi. |
| DoH في المتصفح | هي سياسة متصفح؛ ولا تعتمد على الشبكة. |

### كيف يضبط المثبّت اتصال Ethernet

1. يدرج المحوّلات عبر `Get-NetAdapter` التي حالتها `Up`.
2. يستبعد المحوّلات التي تبدو افتراضية أو خاصة بـ Hyper-V.
3. يضبط `127.0.0.1` كـ IPv4 DNS على كل محوّل مادي نشط.
4. يفرغ ذاكرة التخزين المؤقت لـ DNS.
5. تتحقق آلية failsafe كل دقيقتين وتعيد ضبط `127.0.0.1` إذا قام DHCP أو VPN بتغييره.

التحقق اليدوي:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

إذا ظهر محوّل Ethernet مع القيمة `127.0.0.1`، فإن DNS يمر عبر الحصن.

### حالات خاصة يجب معرفتها

1. **وجود محوّل افتراضي نشط فقط** (Hyper-V أو VPN أو Docker أو WSL): يستبعد المثبّت المحوّلات الافتراضية. إذا لم يكن هناك محوّل مادي في حالة `Up`، فلن يتم ضبط DNS تلقائياً. أوصل الكابل أو اضبط DNS يدوياً.
2. **اتصال Ethernet ببوابة مقيدة (captive portal) أو 802.1X**: قد يتم ضبط DNS على `127.0.0.1` قبل إتمام المصادقة. إذا لم تفتح البوابة، افصل الاتصال وأعد توصيله؛ وستعيد آلية failsafe الضبط لاحقاً. يمكنك أيضاً تشغيل `COMPROBAR.cmd` لمعرفة الحالة.
3. **IPv6**: يضبط المثبّت DNS لـ IPv4 (`127.0.0.1`). يستمع AdGuard على `::1`، لكن Windows لا يتلقى `::1` كـ IPv6 DNS تلقائياً. على شبكة **IPv6-only** يجب إضافته يدوياً:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   في الشبكات المزدوجة (dual-stack) العادية يعمل IPv4 وتمنع قواعد جدار الحماية DNS المباشر عبر IPv6 حتى لا يحدث أي تسريب.
4. **موجّه (Router) يوزّع DNS الخاص به**: يغيّر المثبّت إعدادات DNS **لهذا الحاسوب فقط**، وليس للموجّه. ستستمر أجهزة الشبكة المحلية الأخرى في استخدام DNS الخاص بالموجّه. لحماية الشبكة المحلية بأكملها، يجب توجيه الموجّه إلى AdGuard Home؛ وهذا خارج نطاق هذا المستودع.
5. **عدة بطاقات شبكة في آن واحد** (Ethernet + Wi-Fi): يتم ضبط DNS على جميع البطاقات المادية النشطة. لا يوجد أي تعارض: جميعها تشير إلى نفس خادم AdGuard المحلي.
6. **شبكة VPN من طرف ثالث**: تعمل آلية failsafe على المحوّلات المادية؛ وتُستثنى المحوّلات الافتراضية لـ VPN. إذا غيّر الـ VPN إعدادات DNS للمحوّل المادي وأجاب AdGuard، تعيد آلية failsafe القيمة إلى `127.0.0.1` لأن قواعد منع التسريب تحظر DNS الخارجي. إذا أردت أن يستخدم الـ VPN خادم AdGuard، فاضبط DNS الخاص بالـ VPN أيضاً على `127.0.0.1`.

---

## 6. أسئلة سريعة

**هل يفقد إصدار Home ميزات الخصوصية؟** لا. يفقد فقط وحدات التقسية الأصلية لـ Windows غير المتوفرة في Home (مثل AppLocker و Credential Guard و BitLocker و Hyper-V وغيرها)، لكنه يحتفظ بكامل نواة DNS و Tor وجدار الحماية وآلية failsafe والمراقب (watchdog).

**هل إصدار Enterprise أكثر أماناً بالنسبة للحصن؟** إنه يضيف التدقيق والرؤية، وليس مزيداً من إخفاء الهوية في DNS. يعتمد إخفاء الهوية على Tor وعلى إعدادات AdGuard، وهي متطابقة في جميع الإصدارات.

**هل يتم تفعيل AppLocker على Enterprise؟** ليس تلقائياً. يتم فحص حالته فقط. قد يؤدي تفعيل AppLocker دون سياسة مختبرة إلى منع فتح البرامج.

**هل يمكنني استخدام Ethernet و Wi-Fi في نفس الوقت؟** نعم. يشير كلا المحوّلين الماديين النشطين إلى `127.0.0.1`؛ ويصل ترافيك DNS المحلي دائماً إلى AdGuard.

**هل يغيّر المراقب (watchdog) عنوان IP الخاص بـ `bind_hosts` إذا بدّلت الشبكات؟** فقط إذا أضفت عنوان IP للشبكة المحلية إلى `bind_hosts` في `AdGuardHome.yaml`. افتراضياً يستمع القالب على عنوان الاسترجاع المحلي (loopback) فقط ولا يحتاج إلى مزامنة عنوان IP.

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
