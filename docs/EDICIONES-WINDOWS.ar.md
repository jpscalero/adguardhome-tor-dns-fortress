# Windows and Ethernet editing compatibility

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

هذه الوثيقة توضح ما هي وحدات الحصن التي يتم تفعيلها في
Pro, Education and Enterprise
الحاسوب متصل **كابل Ethernet** بدلاً من (واي فاي)

> **موجز:** DNS / Tor / firewall / failure / watch dog core is similar at all
> طبعات ما هي التغيرات هو تحطيم النوافذ الأصلية التي يمكن أن تكون
> . يضاف أعلاه. Home remains in basic profile Pro, Education and Enterprise
> يضاف وحدات مراجعة الحسابات والتحقق، لا آلية أبدا
> الطلبات

---

## 1 كيفية كشف المسألة

The installer reads the actual issue of the Windows registry and calculates a profile:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

The detection uses:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` and `UBR`
- `[Environment]::Is64BitOperatingSystem`

المنشورات المبلغ عنها:

| Windows Edition | Edit المنتظمة | Profile | النمور |
|---|---|---|---|
| البيت/اللغة الأساسية/اللغة الوحيدة | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | البيت | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| التعليم | `ProfessionalEducation` | Pro | 2 |
| التعليم | `Education`, `EducationN` | التعليم | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| ويندوز سيرفر | `ServerStandard`, `ServerDatacenter`, etc. | Enterprise | 4 (غير مدعومة رسميا) |
| طبعة غير معروفة | — | المنزل (الحد الأدنى) | 1 |

`Windows 10` and `Windows 11` are distinction by an build (`22000` or more
&quot; النافذة 11 &quot;.`22H2`, `23H2`, `24H2`, `26H2`...
تغيير الصورة: وما يأمر به هو التحرير الفعلي للنظام وقدراته.

### بناء ملف

ويمكن طلب بيان ملموس لاختبار التركيب المراقب أو لاختباره:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **لا يخترع** القدرات: إذا كان منزل (ويندوز) مُجبراً على الشركة،
الوحدات التي لا يدعمها البيت لا تزال مغفلة الملف الإجباري يقرر فقط
ما هي الوحدات المتاحة المقصودة.

أيضا، طلب **الملامح لا تتعدى الحقيقة** المسألة: فعالية `Tier`
جروح إلى المستوى المكتشف والصورة تظهر كمؤسسة
مقصورة على متقدم هكذا يحجب كل حاسوب ملفه الشخصي
استعيض عنها بما يلي:

| طبعة الفعل | صور يمكنك تشغيلها | موجزات تم قطعها |
|---|---|---|
| البيت | البيت (البحرية) | Pro, Education and Enterprise |
| Pro | Home and Pro (up to advanced) | التعليم والمشاريع |
| التعليم | Home, Pro and Education (up to Education) | Enterprise |
| Enterprise | All (up to Company) | — |

للتحقق دون تغيير أي شيء:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

على جهاز كمبيوتر أو برو أو تعليمي سيعرض الناتج تقرير المشاريع لا
متاحة في هذه القضية ` y ` "أسرع"
ملف

---

## 2. مصفوفة النموذج

الأسطورة: ✅ is applied or check; -لقد تم إغفاله

| الوحدة | البيت | Pro | التعليم | Enterprise | ماذا تفعل؟ |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, filters, cache, anti-escape firewall, Failsafe, watch dog, DoH browser and `.env` ACL. |
| **Firewall Record** | — | ✅ | ✅ | ✅ | وهو ينشط تسجيل الطرود المسدودة في Domain/ Private / Public profiles. |
| **تسجيل موكلي شركة DNS** | — | ✅ | ✅ | ✅ | إنه ينشط `Microsoft-Windows-DNS-Client/Operational` قناة للتشخيص |
| **Defend in** Audit | — | ✅ | ✅ | ✅ | ASR, Network Protection and Controlled Folder Access in **** أسلوب مراجعة الحسابات، دون إعاقة التطبيقات. |
| **App Control / WDAC** | — | ✅ | ✅ | ✅ | تحقق من النشاط `.cip` السياسات لا تغيرها |
| **BitLocker** | — | ✅ | ✅ | ✅ | تحقق من حالة الشفرة لا تنشط (بيتلوكر) أو تولد مفاتيح |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | تحقق إذا كانت الخصائص متاحة لا تضعها |
| **جهاز تسجيل الطلبات** | — | — | ✅ | ✅ | فحص الخدمة والسياسات لا يحجب التطبيقات |
| **Creative Guard** | — | — | ✅ | ✅ | فحص حرس الكريت أنه لا يغير بدايته |
| **حارس تطبيق** | — | — | ✅ | ✅ | تحقق إذا تم تركيب المميزة لا تشغلها |
| **تقرير المؤسسة** | — | — | — | ✅ | الأجيال `edition-hardening.report.json` مع جميع الولايات والمراجعة |

### لماذا البيت لا يحمل وحدات برو

إنه ليس تقييد اصطناعي منزل (ويندوز) لا يتضمن محرر توجيهي
المحلية`gpedit.msc`(آبلوكر)، الحرس الإبداعي، (بيتلكر) مكتمل، (هايبر في)
أو (ويندوز ساندبوكس) كما أنها لا تقبل قواعد دفاع ASR مع نفس
غطّي ذلك المحترف/المؤسسة. جوهر الحصن لا يعتمد على أي شيء
ذلك، لذا البيت يعمل بشكل مثالي مع الملف الأساسي.

### لمَ (برو) لا يملك (أبلوكر) وحرس كريتال

مايكروسوفت الاحتياطي **التعليم والمشاريع**.
Pro does have App Control / WDAC, BitLocker, Hyper-V, Sandbox and ASR / NP / CFA rules
كمراجعة حسابات، لهذا السبب ملفه "مجهول" وليس "مرافق"

وتوجد أيضاً في البيت وحدة مراجعة الحسابات
تم تفعيلها من "برو" لتجنب تغيير الصورة الأساسية للوطن لم يتم تفعيلها
لا مشكلة

### ماذا؟

- **Firewall Record**: تغيرات في حجم `LogBlocked` والحد الأقصى لحجم الأخشاب. كن
توفير القيمة السالفة الذكر `-Undo`.
- **registration DNS Client**: ينشط قناة الحدث إنه يحتفظ بمكانه إذا كان
for `-Undo`.
- **Defend in** audit: إذا كان المدافع نشطا، إضافة قواعد ASR في
`AuditMode`, actived Network Protection in Audit Mode (`2`) and Controlled
إمكانية الحصول على الخدمات في طريقة مراجعة الحسابات`2`). **لا** لا تضع شيئاً في الحي
- * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper-V, Sandbox and
حارس التطبيقات مجرد القراءة. تم الإبلاغ عنه وحالته لم تتغير
- **Enterprise report**: JSON with profile, applied modules, modules
والتحذيرات

---

## 3 التغييرات في كل قضية

### Windows Home - Basic Profile

- الجوهر الكامل: إدارة الشؤون الداخلية المحلية، تور، DoH, `.onion`قاذفات، جدران نارية، فشل
مشاهدة الكلب، DoH وثائق تفويض المصفوفين وشركة ACL.
- لا وحدات مراجعة حسابات (ويندوز)
- هذا أفضل ملف للمعدات المحلية أقل مجالا للتغيير
نفس ضمانات الحمض النووي

### Windows Pro - Advanced Profile

- موضوع البيت كله
- (فايرول) و(دي إن إس) تسجيل العملاء لكشف كتل التشخيص
- Unlocked defence audit (ASR / NP / CFA).
- مركز المراقبة/المركز العالمي لمكافحة المخدرات، وشركة BitLocker وHper-V /

### Windows Education - Education profile

- كل شيء برو
- شيكات من (آبلوكر) و الحرس الإبداعي وحرس التطبيقات
- مفيدة في الأفرقة التعليمية حيث توجد بالفعل سياسات إنفاذ.

### Windows Enterprise - Company profile

- موضوع التعليم كله
- التقرير الموحد `edition-hardening.report.json`.
- وهو يبين حالة مراجعة الحسابات المتقدمة وجميع القدرات.
- لا تُشغّل (أبلوكر)/الحرس الإبداعي تلقائياً: مع شركة
ويتعين نشر السياسات مع Intune / GPO واختبارها في وقت سابق.

### الطبعات الخاصة

- **Pro for Workstations**: نفس مهارات (برو) للحصن
- **Pro Education**: إنه يعامل كـ برو / الحرس الإبداعي مفقود
مضمون
- **Enterprise LTSC/ IoT Enterprise**: خصائص المؤسسة
ولا يجوز تركيب الخيار الاختياري (حرس التطبيقات، المخزن). التقرير
الإصلاحات `no encontrado`.
- **Windows Server**: تم اكتشافه كمؤسسة ولكن تم التفكير في المشروع
لـ (ويندوز) 10 / 11 حاسوب مكتبي GoodbyeDPI and its modules are not guaranteed
مكتب

---

## 4. كيف يتم تطبيقه وعكس مساره

يَدْعو المُسلّمُ تلقائياً:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

لأرى ما سأفعله بدون تغيير أي شيء

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

إذا كنت تفضل أن تُركّز فقط النواة ولا تمسّ السكان الأصليين
`install_fortress.ps1 -SkipEditionHardening`"الغير السهل"
عيب: ولا توجد في البيت وحدات إضافية، كما أنها تطبق في شركة Pro/ Enterprise
مراجعة الحسابات.

To reverse challenges to firewall, DNS Client and Defend:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

The original status is Save at:

```text
C:\AdGuardHome\edition-hardening.state.json
```

يُحفظ التقرير القابل للقراءة الآلي في:

```text
C:\AdGuardHome\edition-hardening.report.json
```

وتدير شركة `DESINSTALAR.cmd` أيضا شركة `-Undo` تلقائيا. إذا كان بعض التغيير لا
ويمكن عكس ذلك، والحفاظ على ملف الحالة لإعادة النظر والتحذير.

---

## 5 هل كل شيء يعمل لصالح (إيثريت)؟

 **نعم** نواة الحصن تعمل كذلك مع كابل Ethernet وكذلك مع
ويفي. No function dependent on the wireless adapter:

| العنصر | وحدة Ethernet |
|---|---|
| AdGuard Home | اسمع `127.0.0.1:53` و `::1:53` لا يعتمد على الوصلة الفيزيائية |
| Tor SOCKS5 | اسمع `127.0.0.1:9050` المرور يمر عبر اتصال نشط، سواء كان Ethernet أو WiFi. |
| Tor DNSPort | اسمع `127.0.0.1:5350` الجنود `.onion` بدون الاعتماد على الوصلة البينية |
| أسلحة مضادة للهرب | It blocks outgoing ports 53 / UDP, 53 / TCP, 853 / TCP and 5353 / UDP. تطبيق على جميع الواجهات |
| Failsafe | نؤمن بالتكييفات الجسدية النشطة بما في ذلك Ethernet. |
| Watchdog | Include `Ethernet` In local IP coincidehronization if LAN service is operationald. |
| GoodbyeDPI | يعمل في WinDivert المستوى، لا يميّز (إيثرنيت) عن (ويفي). |
| DoH browser | إنه توجيه منظف لا يعتمد على الشبكة |

### كَيفَ يَخْيّنُ حامضَ Ethernet

1. مسمّى `Get-NetAdapter` مع `Up` الوضع
2. باستثناء تلك التي تبدو افتراضية
3. يضع `127.0.0.1` كجهاز إي بي في 4 للنظم الديموغرافية في كل مكيف جسدي نشط
4. تطهير مخبأ DNS.
5. التحقق من عدم الأمان كل دقيقتين `127.0.0.1` إذا كان DHCP أو
وقد تحولت شبكة البرامج المواضيعية.

الشيك اليدوي:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

إذا ظهر مكيّف Ethernet مع `127.0.0.1`دي إن إس يمر
القوة

### قضايا خاصة يجب أن تعرفها

1. **هناك فقط إفتراض واحد** (Hyper-V, VPN, Docker, WSL):
العفاريت يستبعد الافتراضات إذا لم يكن هناك `Up` المكيّف الجسدي، نحن لا
DNS تشكيلة تلقائيا. إربطْ السلكَ أَو يَخْلقُ الـ دي إن أي باليد.
2. **Ethernet with captive gate or 802.1X**: DNS يمكن أن تبقى مع `127.0.0.1`
قبل أن أصادقك If the gate does not load, disconnect and re-connect
الفشل سيعيد التشكيلة يمكنك أيضاً الهرب
`COMPROBAR.cmd` للحصول على المركز.
3. **IPv6**: The installer sets up DNS IPv4 (`127.0.0.1`). (أدغارد) يستمع
`::1` but Windows does not get `::1` as DNS IPv6 automatically. شبكة
**IPv6 -only** should be added by hand:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
على الشبكات العادية ذات الطوابق المزدوجة، يعمل IPv4 ويحجب قواعد الجدار الناري
DNS IPv6 مباشرة حتى لا يوجد هروب.
4. **Router with its own DNS**: المُستبدِل يُغيّرُ الـ دي إن أي مِنْ هذا
"بي سي" ليس جهاز التحكم Other LAN devices will continue to use DNS
جهاز التحكم لحماية الشبكة بأكملها، يجب أن يستهدف الموصل AdGuard Home.
هذا خارج المستودع
5. **several cards at once** (Ethernet + WiFi): الـ "دي إن" جاهز
الفيزياء النشطة لا نزاع: جميعهم يشيرون إلى (أدغارد) المحلي نفسه
6. **VPN of third party**: فالسلامة تعمل على التكييفات الجسدية و
المكيفات الافتراضية للشبكة غير موجودة If VPN changes DNS from
 المكيّف الفيزيائي و(أدغارد) يستجيبان، يعود (فايلساي) إلى `127.0.0.1` 
لأن قواعد مكافحة الهروب تمنع الـ دي إن أي إذا كنت تريد من الشبكة أن تستخدم
AdGuard also sets up the VPN DNS to `127.0.0.1`.

---

## 6 الأسئلة السريعة

 **المنزل يفقد وظائف الخصوصية؟** رقم فقدان وحدات تصعيد السكان الأصليين
النوافذ التي لا يملكها البيت (أبوكر، الحرس الإبداعي، بيتلكير، هايبر-ف)
() ولكن الحفاظ على كامل DNS / Tor /  firewall / الفشل /  watchdog core.

 **هل (إنتربرايز) أكثر أماناً للحصن؟** إضافة إلى مراجعة الحسابات وإبرازها
لا مزيد من مجهولة الإخفاء يعتمد على تور وتشكيلة
(أدغارد)، هذا نفس الشيء في كل قضية

**هل (آبلوكر) يعمل في "إنتربرايز"؟** لا تلقائياً، فقط تحقق منه
الوضع (د) تفعيل (أبلوكر) بدون سياسة مثبتة يمكن أن يمنعهم من فتح البرامج.

 **هل يمكنني استخدام (إثيرنيت) و(ويفي) في آن واحد؟** أجل، كلا المكيفين الطبيعيين النشطين
النقاط `127.0.0.1` حركة المرور المحليه دائما تصل الى ادغارد

**هل تغير نظام المراقبة `bind_hosts`هل تغيرت الشبكة؟** فقط إذا أضيفت
A IP LAN إلى `bind_hosts` في الساعة `AdGuardHome.yaml`عن طريق التقصير يستمع النموذج
فقط في العائق ولا يتطلب تزامن IP.
