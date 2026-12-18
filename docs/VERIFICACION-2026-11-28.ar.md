# التحقق من الحصن والإصلاحات — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**إصدار الحزمة: `2.0.4`.**

## النتيجة

اختُتمت مجموعة الاختبارات الكاملة بنتيجة **نجاح 23/23 اختبارًا** بعد إصلاح إخفاقات قائمة التحكم بالوصول (ACL) ونبض القلب (heartbeat) وNetBIOS ومتانة اختبارات DNS.

- **قبل الإصلاح:** 20/23.
- **بعد الإصلاح:** 23/23.
- **DNS النظام:** `127.0.0.1` (AdGuard Home).
- **الإنترنت:** يعمل عبر AdGuard/Tor؛ يتم تحليل `example.com`.
- **الخدمات:** AdGuard Home وTor SOCKS5 `9050` وDNS الأصلي لـ Tor `5350` وجسر DoH `5336` والمراقب (watchdog) نشطة.
- **البيان (Manifest):** 38 ملفًا، مُعاد توليده وقابل للقراءة.
- **NetBIOS/SMBv1:** معطّل؛ هناك إعادة تشغيل معلّقة حتى يصبح تغيير NetBIOS ساري المفعول بالكامل.

> **ملاحظة مهمة حول DNS:** في بداية هذه الجولة كان محوّل Ethernet
> يمتلك مسبقًا `127.0.0.1` كخادم DNS. جرت محاولة إرجاعه إلى DHCP
> احترامًا لشرط عدم ضبط DNS يدويًا، لكن آلية الحماية الاحتياطية (failsafe)
> (`AdGuardHome_DNS_Failsafe`) أعادت تطبيقه مرة أخرى، وبالإضافة إلى ذلك،
> تحظر قواعد `AdGuard_Block_Outbound_DNS_UDP/TCP` المنفذ 53 لأي برنامج **مهما كان**.
> مع DHCP بقي النظام دون تحليل أسماء النطاقات؛ ومع `127.0.0.1` يعمل بشكل سليم.
> تم الإبقاء على `127.0.0.1` حتى لا ينقطع الاتصال بالإنترنت. لم يُترك أي تكوين جديد:
> فقد كانت تلك هي الحالة الموجودة مسبقًا والتي تحافظ عليها آلية الحماية الاحتياطية.

## خط الأساس

التشغيل الأولي:

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

ظهرت أيضًا أخطاء رفض الوصول عند قراءة `edition-hardening.report.json` و`fortress.manifest.json` من حساب المستخدم.

## الأسباب الجذرية والإصلاحات

### 1. نبض قلب قديم (الاختبار 13)

**السبب:** كان المراقب (watchdog) يعمل بصلاحية `SYSTEM`. يزيل `permcheck` الخاص بـ AdGuard Home مدخل `SYSTEM` من قائمة ACL الخاصة بالمجلد عند بدء التشغيل، لذا لم يعد بإمكان العملية كتابة `watchdog.heartbeat`. إضافةً إلى ذلك، كانت مهمة `AdGuardHome_Fortress_Watchdog` متوقفة.

**الإصلاح:**

- أُعيد تسجيل المراقب والحارس (guard) بحساب `ARCKANGEL\jpsca` مع `LogonType = S4U` و`RunLevel = Highest`، وليس بصلاحية `SYSTEM`.
- أصبح ملف `watchdog.heartbeat` مملوكًا لمجموعة Administrators، مع صلاحية الكتابة لـ Administrators والقراءة لـ Users، مع الإبقاء على صلاحية الكتابة لـ SYSTEM.
- أُعيد تشغيل المراقب؛ وتم التحقق من نبض القلب عند 10 ثوانٍ ثم عند 3 ثوانٍ في المجموعة النهائية.

### 2. رفض الوصول إلى البيان والتقرير (الاختبار 21)

**السبب:** كانت ملفات JSON التشخيصية تمتلك قائمة ACL لا تتضمن صلاحية القراءة لـ `BUILTIN\Users`؛ بينما تعمل مجموعة الاختبارات دون رفع الصلاحيات.

**الإصلاح:**

- تطبيق `takeown /A` و`icacls` مع معرّفات الأمان SIDs (`*S-1-5-32-545:R`، `*S-1-5-32-544:F`، `*S-1-5-18:F`) على `fortress.manifest.json` و`edition-hardening.report.json` و`network-hardening.state.json` و`watchdog.heartbeat`.
- أُعيد توليد البيان باستخدام `integrity-check.ps1 -Create`؛ 38 ملفًا.
- أصبح بالإمكان قراءة البيان والتقرير دون رفع الصلاحيات.

### 3. NetBIOS معلّق (الاختبار 22)

**السبب:** لم يتمكن التصليب الأمني من الاكتمال لأن `network-hardening.state.json` لم يكن يمتلك صلاحية الكتابة لـ Administrators.

**الإصلاح:**

- تم إصلاح قائمة ACL لملف الحالة وتشغيل `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` مع رمز خروج 0.
- تم تعطيل LLMNR وWPAD وNetBIOS over TCP/IP (محوّل واحد) وخادم SMBv1.
- **معلّق:** إعادة تشغيل النظام حتى يصبح تعطيل NetBIOS وSMBv1 ساري المفعول بالكامل؛ حالة السجل (registry) صحيحة بالفعل.

### 4. اختبارات DNS هشة (الاختبارات 4 و5 و6 و18)

**السبب:** كانت مجموعة الاختبارات تستخدم `Resolve-DnsName -QuickTimeout` و`nslookup -port`، وهما غير موثوقين عبر إصدارات Windows وقد يتسببان في نتائج إيجابية كاذبة أو تعليق.

**الإصلاح:**

- تستخدم الفحوصات الآن `Test-FortressDnsQuery` من `fortress-health.ps1`: استعلام DNS حقيقي، ومهلة زمنية صريحة، ومنفذ صريح، ورمز استجابة RCODE.
- يستخدم الاختبار 5 (`.onion`) والاختبار 6 (`NXDOMAIN`) المسبار نفسه.
- يستخدم الاختبار 18 المسبار ضد المنفذ 5335/5336، دون الاعتماد على `nslookup`.
- يُرجع الاختبار 17 حالة **WARN** إذا كان DNS تلقائيًا: فهذا هو التفعيل النهائي المعلّق، وليس فشلًا في الحصن. ومع `127.0.0.1` يُرجع OK.
- مراجعة الإيجابيات الكاذبة: ترفض الاختبارات 1/3 الارتباطات خارج عنوان الاسترجاع المحلي (loopback)؛ ويتطلب الاختبار 2 تأكيد `IsTor` مع 3 محاولات ومهلة 15 ثانية (قد يستغرق أول مسار Tor بعض الوقت)؛ ويتطلب الاختبار 14 وجود آلية حماية احتياطية نشطة؛ ويحذّر الاختبار 16 إذا كانت التجزئة (hash) مفقودة؛ ويحذّر الاختبار 19 إذا كان المراقب/الحارس معطلين؛ ويحذّر الاختبار 21 إذا كان `integrity-check.ps1` مفقودًا.

### 5. المراقب والحارس بصلاحية SYSTEM

**السبب:** تزيل قائمة ACL الخاصة بـ AdGuard صلاحية SYSTEM؛ وقد يُترك الحارس والمراقب دون إذن لكتابة السجلات/نبض القلب.

**الإصلاح:**

- يسجّل `watchdog.ps1` و`install_fortress.ps1` المهام بالمستخدم الحالي (`S4U`، `Highest`) عندما لا يعملان بصلاحية SYSTEM.
- يحتفظ الحارس بمنطق رفع الصلاحيات، لكنه لم يعد يفرض `SYSTEM` في التثبيت العادي.
- يُكتب نبض القلب في بداية كل دورة؛ ولا يؤدي فشل الكتابة إلى إيقاف المراقب.

### 6. السكربت `repair-system.ps1` كان يغيّر DNS دون تحذير

**السبب:** كان السكربت يثبّت `127.0.0.1` على كل محوّل IPv4 في كل مرة يتم تشغيله فيها. ولهذا السبب بقي Ethernet يدويًا بعد الاستعادة إلى DHCP.

**الإصلاح:**

- معامل جديد `-SetSystemDns`. بدونه، **لا يمسّ السكربت إعدادات DNS** ويترك رسالة في السجل.
- يجب أن يكون التفعيل النهائي صريحًا:
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- لا يزال المثبّت يثبّت `127.0.0.1` كجزء من عملية التثبيت؛ وهذا هو السلوك المتوقع للحصن.

### 7. الـ DNS التلقائي غير عملي مع قواعد منع التسريب

**الدليل:** بعد تنفيذ `Set-DnsClientServerAddress -ResetServerAddresses`، بقيَت الواجهة على `192.168.0.1` مع تفعيل DHCP، ولكن:

- انتهت مهلة `Resolve-DnsName example.com`.
- انتهت مهلة `Resolve-DnsName example.com -Server 192.168.0.1` أيضًا.
- انتهت مهلة `Resolve-DnsName example.com -Server 9.9.9.9` أيضًا.
- أعاد `Resolve-DnsName example.com -Server 127.0.0.1` العنوان `104.20.23.154`.
- أظهر سجل آلية الحماية الاحتياطية عند الساعة 17:40:
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

تحتوي القاعدتان `AdGuard_Block_Outbound_DNS_UDP` و`AdGuard_Block_Outbound_DNS_TCP` على `Program = Any` و`RemoteAddress = Any` و`RemotePort = 53`؛ فهما تحظران جميع طلبات DNS باستثناء عنوان الاسترجاع المحلي حيث يستمع AdGuard. ولهذا السبب فإن الحالة العاملة هي `127.0.0.1`. وتعيد آلية الحماية الاحتياطية `AdGuardHome_DNS_Failsafe` (المختلفة عن `AdGuardHome_Fortress_Failsafe` المعطّلة) تطبيقه كل بضع دقائق.

**القرار:** لا تقم بتعطيل آلية الحماية الاحتياطية هذه أو فتح المنفذ 53 دون مراجعة للخصوصية؛ لأن فعل ذلك سيترك النظام دون تحليل أسماء النطاقات أو يسمح بحدوث تسريبات.

### 8. اختبار DHCP الخاضع للتحكم (17:48)

تم تشغيل `test-dhcp-mode.ps1` مع استعادة تلقائية في كتلة `finally`:

- تم إيقاف `AdGuardHome_DNS_Failsafe` والحارس والمراقب مؤقتًا.
- تم تعطيل `AdGuard_Block_Outbound_DNS_UDP/TCP` مؤقتًا.
- تُرك محوّل Ethernet على DHCP مع DNS `192.168.0.1`.
- استجاب منفذ TCP 53 الخاص بالموجه بـ `True`، لكن استعلامات DNS **رُفضت** (`REFUSED`).
- فشل النظام وHTTPS؛ فأعاد السكربت القواعد والمهام و`127.0.0.1` فورًا.
- وافق المستخدم صراحةً على الحالة النهائية `127.0.0.1`.

الخلاصة: لا يوفر الموجه خادم DNS صالحًا للاستخدام؛ ولا يمكن لـ DHCP تحليل النطاقات على هذه الشبكة دون تغيير الموجه أو السماح باستخدام DNS عام مباشر. حالة `127.0.0.1` هي الحالة المعتمدة والوحيدة العاملة.

## تغييرات المستودع

| الملف | التغيير |
|---|---|
| `scripts/test_fortress.ps1` | مسبار DNS حقيقي في الاختبارات 4/5/6/18؛ الاختبارات 1/2/3/14/16/19/21 دون إيجابيات كاذبة؛ تحذير WARN صريح في الاختبار 17 |
| `scripts/watchdog.ps1` | تشغيل الحارس بمستخدم S4U عندما لا يكون SYSTEM؛ التحقق من نبض القلب الموجود |
| `scripts/install_fortress.ps1` | ينسخ `fortress-health.ps1` و`fortress-doctor.ps1` و`repair-system.ps1` و`dns-probe.js` و`set-adguard-upstreams.js`؛ المراقب بمستخدم S4U |
| `scripts/repair-system.ps1` | موحّد: قائمة ACL، وقواعد الدخول 3000/9050، ومهام S4U، والتصليب الأمني، وانتظار DNS والبيان. يثبّت `-SetSystemDns` العنوان `127.0.0.1`؛ وبدون العلم لا يمسّ DNS |
| `scripts/test-dhcp-mode.ps1` | تشخيص DHCP مع استعادة تلقائية؛ ليس جزءًا من بيئة التشغيل العادية |
| `docs/VERIFICACION-2026-11-28.md` | هذا المستند |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | المراجع والتشخيصات |

النسخ المنشورة في `C:\AdGuardHome`: `test_fortress.ps1` و`fortress-health.ps1` و`watchdog.ps1` و`repair-system.ps1`. تمت إزالة الترقيعات المؤقتة؛ ويعيش سكربت تشخيص DHCP في المستودع فقط ولا يُنسخ إلى بيئة التشغيل.

## الأدلة النهائية

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

تُرجع مجموعة الاختبارات الآن **exit 0 فقط إذا كان `$passed -eq $total`**. أي نتيجة `FAILED` أو `WARN` تُنتج **exit 1**، بحيث لا يمكن لـ CI أو أي سكربت تفسير مجموعة اختبارات غير مكتملة على أنها نجاح. كما يخرج `repair-system.ps1` بالرمز **exit 1** إذا لم يقم AdGuard بتحليل النطاقات بعد الإصلاح.

الأمر المُعاد تشغيله:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

تم حفظ المخرجات في [test-final-20261128.txt](test-final-20261128.txt) وفي `C:\AdGuardHome\data\test-final-20261128.txt`.

## القيود والخطوات التالية

1. **إعادة تشغيل Windows** لإكمال NetBIOS/SMBv1. تقرأ مجموعة الاختبارات الحالة الصحيحة بالفعل، لكن المحوّل قد يحتفظ بـ NetBIOS حتى إعادة التشغيل.
2. **لا تشغّل** `test-dhcp-mode.ps1` أثناء ساعات العمل: فهو يعطّل مؤقتًا قواعد منع التسريب لقياس DHCP. يقوم بالاستعادة الذاتية، لكنه ليس سكربت إنتاج. يتم ضبط DNS النهائي عمدًا باستخدام `repair-system.ps1 -SetSystemDns`.
3. **لا تعطّل `AdGuardHome_DNS_Failsafe`** دون خطة بديلة: فهو ما يحافظ على DNS عند `127.0.0.1` بينما يستجيب AdGuard.
4. **سجل AdGuard:** يحتفظ `C:\AdGuardHome\AdGuardHome.log` بمدخلات قديمة ولا تكتب الخدمة الحالية فيه؛ وهذا لا يؤثر على مجموعة الاختبارات. إذا احتجت إلى تشخيص الخدمة، فراجع إعداد `log.file`.
5. **GitHub:** نُشر على فرع `main` في `github.com/jpscalero/adguardhome-tor-dns-fortress` مع إيداع (commit) الإصدار 2.0.4. لم يتم إنشاء أي وسم (tag) أو إصدار (release) تلقائيًا.

## المستودع والنشر

- المستودع البعيد: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git` (`origin`، الفرع `main`).
- الحالة: منشور على `main` مع إيداع الإصدار 2.0.4؛ ويتضمن تغييرات الحصن السابقة التي كانت معلّقة في شجرة الملفات.
- لم يتم إنشاء أي وسم أو إصدار تلقائيًا. يتم توليد إصدار GitHub بواسطة سير العمل `release.yml` عند تشغيله على وسم موجود.

## كيفية التراجع

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

قبل التراجع، صدّر نسخة من `AdGuardHome.yaml` و`config\.env`؛ فالبيان ليس بديلًا عن النسخ الاحتياطي للبيانات.

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
