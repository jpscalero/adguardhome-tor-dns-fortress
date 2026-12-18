# رصد وتصحيح الحصن - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**الرزم: `2.0.4`.**

## النتيجة

انتهت الجناح الكامل في **23/23 الاختبارات المتطورة في** بعد تصحيحها
Viled ACL, Heartbeat, NetBIOS and robust DNS tests.

- **Before:** 20 / 23.
- **after:** 23 / 23.
- **DNS system:** `127.0.0.1` (AdGuard Home).
- **Internet: تشغيل** من خلال AdGuard / Tor `example.com` resolves.
- **Services:** AdGuard Home, Tor SOCKS5 `9050`, DNS native to Tor `5350`,
DoH `5336` bridge and active watch dog.
- **Manifesto:** 38 ملفاً، متجددة وشرعية.
- **NetBIOS / SMBv1:** معوقات لا تزال معلقة
ولا يزال التغير في صافي النظام فعالا تماما.

> **ملحوظة هامة من نظم الأمن الوطني:** في بداية هذه الجولة
> ther Ethernet كان بالفعل `127.0.0.1` كان يحاول العودة إلى مركز مكافحة المخدرات
> of احترام حالة عدم وضع نظام د.
> (`AdGuardHome_DNS_Failsafe`:: إعادة تطبيق القواعد، فضلا عن القواعد
> `AdGuard_Block_Outbound_DNS_UDP/TCP` block port 53 for **any**
> . برنامج مع DHCP، ظل النظام دون حل. `127.0.0.1`
> يعمل. `127.0.0.1` تم الحفاظ عليه لتجنب كسر الإنترنت
> تشكيلة جديدة: كانت الدولة التي كانت موجودة مسبقاً والتي لا تزال غير آمنة

## خط الأساس

التنفيذ الأولي:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

كما رُفضت إمكانية الوصول إلى الموقع كما يلي: `edition-hardening.report.json` و
`fortress.manifest.json` من حساب المستخدم

## الأسباب الجذرية والإصلاحات

### 1 نبضات القلب القديمة (الاختبار 13)

**السبب:**كلب المراقبة كان يركض `SYSTEM`(أدغارد) `permcheck`
إزالة المنازل `SYSTEM`دخول من دليل (أي سي إل) بعد البداية، لذا
أن العملية توقفت عن الكتابة `watchdog.heartbeat`وعلاوة على ذلك، فإن المهمة
`AdGuardHome_Fortress_Watchdog` عُقد.

**تصويب:**

- Watchdog and Guardian Reregistered with `ARCKANGEL\jpsca` account with
`LogonType = S4U` and `RunLevel = Highest`, not as `SYSTEM`.
- أصبحت شركة `watchdog.heartbeat` ملكا لمديري المجموعات
مُنحت كتابة لمديري البرامج وتُقرأ على المستعملين في الوقت الذي تُبقي فيه
اكتبي لـ(سيستيم)
- تم فحص نبضات قلب المراقبة من جديد في 10 و3 في الجناح النهائي

### 2. Rejected access to manifesto and report (test 21)

**السبب:** The JSON diagnosis had an ACL that did not include reading for
`BUILTIN\Usuarios` الجناح يعمل بدون ارتفاع

**تصويب:**

- `takeown /A` and `icacls` with Sids (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) و `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` and
`watchdog.heartbeat`.
- إعادة زراعة مع `integrity-check.ps1 -Create` 38 ملفاً
- ويمكن قراءة البيان والتقرير بدون رفع.

### 3 NetBIOS outstanding (test 22)

**السبب:** لم يتمكن (هاردين) من إكماله بسبب
`network-hardening.state.json` وليس لديه أي كتابات لمديري البرنامج.

**تصويب:**

- تم تصحيح حالة ACL وتشغيلها
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` مع مخرج 0
- Fitted LLMNR, WPAD, NetBIOS into TCP / IP (1 adapter) and SMBv1 server.
- **أرينغ:** Reboot to have NetBIOS and SMBv1 completely
الأفراد العسكريين حالة التسجيل صحيحة بالفعل

### 4. اختبارات الـ دي إن إس (الاختبارات 4 و 5 و 6 و 18)

**السبب:** The Suite Used `Resolve-DnsName -QuickTimeout` و
`nslookup -port`, they are unreliable in all Windows versions and could
تعطي ايجابية زائفة أو عرقلة.

**تصويب:**

- الشيكات تستخدم `Test-FortressDnsQuery` `fortress-health.ps1`:
إجراء مشاورات فعلية مع إدارة الأمن الوطني، وتوقيت صريح، وميناء صريح، وإدارة الشؤون الاقتصادية والاجتماعية.
- الاختبار 5`.onion`ويستخدم الاختبار 6 (NXDOMAIN) نفس المسبار.
- الاختبار 18 يستخدم المسبار ضد الميناء 5335/5336، دون الاعتماد على `nslookup`.
- الاختبار 17 عودة **WARN** إذا كانت الـ دي إن إس تلقائية هذا هو التفعيل
غير مكتمل، وليس فشل الحصن. مع `127.0.0.1` عودة جيدة
- Review of false positive: الاختبار 1/3
الاختبار 2 يتطلب تأكيد `IsTor` بثلاثة محاولات وتوقيتات من 15 s (أول مرة)
قد يستغرق اختبار 14 اختباراً يتطلب اختباراً نشطاً في السلامة 16
يُخطرُ إذا الهاش يَفتقرُ إلى الإختبارِ 19 يُحذرُ إذا الحارس/الوصي
الاختبار 21 يشير إلى `integrity-check.ps1` رفات

### 5 مشاهدة الكلب والحرس كنظام

**السبب:** (أدغارد أي سي إل) يزيل (سيستيم) الحامي و (هاندردوغ)
نفد الإذن لكتابة لوحات الدخول

**تصويب:**

- `watchdog.ps1` and `install_fortress.ps1` record tasks with users
حالياً (S4U, Highest) عندما لا يركضون كـ (SYSTEM)
- الحارس يحافظ على منطق الارتفاع لكن لم يعد يُجبر (سيستيم) على
تركيب منتظم.
- نبضات القلب مكتوبة في بداية كل دورة
اوقف كلب المراقبة

### 6. `repair-system.ps1` كان يتغيّر الـ دي إن إس بدون إنذار

**السبب:** النص المرفق `127.0.0.1` جميع مكيفات IPV4 في كل مرة
كان ذلك هارباً لهذا السبب بقيت (إيثريت) يدوياً بعد ذلك
A restoration to DHCP.

**تصويب:**

- جديدة `-SetSystemDns` بدونها **النص لا يلعب** DNS and leave
رسالة في السجل
- The final activation should be explicit:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- المُسلّم يستمرّ بالظهور `127.0.0.1` كجزء من التركيب هذا هو
السلوك المتوقع للحصن

### 7. الـ دي إن إس غير عملي بقواعد مكافحة الهروب

**Evidence:** after `Set-DnsClientServerAddress -ResetServerAddresses`,
الواجهة البينية بقيت `192.168.0.1` وقد تم تفعيله ولكن:

- `Resolve-DnsName example.com` أمضى وقت انتظاره
- `Resolve-DnsName example.com -Server 192.168.0.1` قضى وقته أيضاً
- `Resolve-DnsName example.com -Server 9.9.9.9` قضى وقته أيضاً
- `Resolve-DnsName example.com -Server 127.0.0.1` أعيدت
  `104.20.23.154`.
- سجل الفشل يظهر في 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` and
`AdGuard_Block_Outbound_DNS_TCP` have `Program = Any`, `RemoteAddress = Any`
و `RemotePort = 53` يحجبون كل الـ دي إن إس لكن الحلقة التي يحضرها أدغارد
لهذا الوضع الوظيفي `127.0.0.1`The Failsafe
`AdGuardHome_DNS_Failsafe` (Other than `AdGuardHome_Fortress_Failsafe`, that
أكرر كل بضع دقائق

**مقرر:** لا يبطل مفعول ذلك الفشل أو المرفأ المفتوح 53 بدون استعراض
ومن شأن الخصوصية أن تترك النظام دون حل أو تسمح بالتسرب.

### 8 Control DHCP Test (17: 48)

`test-dhcp-mode.ps1` تم تشغيله باستعادة تلقائية `finally`:

- `AdGuardHome_DNS_Failsafe`الحارس و الحارس قد تم إيقافه
- `AdGuard_Block_Outbound_DNS_UDP/TCP` تم تعطيلها مؤقتاً
- وظلت شبكة Ethernet في العاصمة مع إدارة الشؤون الإنسانية `192.168.0.1`.
- فحص " رولتر " رقم 53 `True` غير أن المشاورات التي أجريت بشأن نظم المعلومات الأساسية
**مرفوض** (`REFUSED`).
- وقد فشل النظام ونظام HTTPS. استعاد النص القواعد والمهام
`127.0.0.1` على الفور
- وافق المستعمل صراحة على الوضع النهائي `127.0.0.1`.

الاستنتاج: (أ) لا يقدم جهاز توجيه لاسلكياً قابلاً للاستخدام؛ DHCP لا يمكن حلها
This network without changing the router or allowing direct public DNS. الولاية
`127.0.0.1` is the approved and only function.

## التغييرات الوديوية

| Ficero | التغيير |
|---|---|
| `scripts/test_fortress.ps1` | DNS Reactual DNS in 4 / 5 / 6 / 18 tests Test 1/ 2 / 3 / 14 / 16 / 19 / 21 without false positive Honest WRNA at Test 17 |
| `scripts/watchdog.ps1` | حارس مع مستعمل S4U عندما ليس SYSTEM تحقق من القلب الحالي |
| `scripts/install_fortress.ps1` | كوبا `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` و `set-adguard-upstreams.js` مشاهدة مع المستخدم S4U |
| `scripts/repair-system.ps1` | موحدة: ACL، القواعد الواردة في 3000/9050، المهام S4U، التصلب، الـ دي إن أي دي إن إس، المانى. `-SetSystemDns` ثابتة `127.0.0.1` بدون العلم لا يلمس الحمض النووي |
| `scripts/test-dhcp-mode.ps1` | تشخيص فيروس نقص المناعة البشرية مع الترميم التلقائي ليس منتظما |
| `docs/VERIFICACION-2026-11-28.md` | تلك الوثيقة |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | المراجع والتشخيص |

نُشرت نسخ منها `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` and `repair-system.ps1`. رقائق
ولم يتم القضاء إلا على الاستخدام؛ ولا يعيش تشخيص الفينول الخماسي الكلور إلا في المستودع ولا يعيش
نسخ للهرب

## الأدلة النهائية

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

ويعيد الجناح الآن اختبار **فقط إذا `$passed -eq $total`**. أي شيء
`FAILED` or `WARN` production **EXIT 1** so that CI or a script cannot
نلعب كنجاح جناح غير كامل `repair-system.ps1` أيضاً يخرج
مع **EXIT 1** إن لم يحل (أدغارد) بعد الإصلاح

أمر مستنسخ:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

تم إنقاذه [test-final-20261128.txt](test-final-20261128.txt) وفي
`C:\AdGuardHome\data\test-final-20261128.txt`.

## الحدود والخطوات المقبلة

1. **إعادة تشغيل النوافذ** ليكمل (نايت بيوس) / SMBv1. The Suite already reads
الوضع الصحيح، ولكن يمكن للمكيّف أن يحافظ على (نايت بيوس) ليعيد البدء
2. **do not run** `test-dhcp-mode.ps1` while using: تم تعطيلها
قواعد مؤقتة لمكافحة الهروب لقياس البارافينات المكلورة قصيرة السلسلة. لقد استعيدت السيارة
لكن هذا ليس نص إنتاج الـ "دي إن" الأخيرة ستوضع عمداً
مع `repair-system.ps1 -SetSystemDns`.
3. **do not deactivate `AdGuardHome_DNS_Failsafe`** without an alternative plan: هذا له
الذي يَبقي DNS في `127.0.0.1` كما يرد (أدغارد)
4. **لوغ من قبل ادغارد:** `C:\AdGuardHome\AdGuardHome.log` يحتفظ بالمدخلات
الخدمة القديمة والحالية لا تكتب هناك لا تؤثر على الجناح إذا
يتطلب تشخيص الخدمات واستعراضها `log.file` تشكيلة
5. **جيت هوب:** نُشرت في `main` فرع
`github.com/jpscalero/adguardhome-tor-dns-fortress` with the
2.0.4. No tag was created or released automatically.

## المستودع والنشر

- التقاعد: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, `main` branch).
- Status: published in `main` مع الالتزام بالنسخة 2.0.4
التغييرات السابقة على الحصن التي كانت معلقة على الشجرة
- No tag was created or released automatically. إطلاق (جيت هوب) متولد
سير العمل `release.yml` عندما تم شحنها على بطاقة قائمة

## كيف عكس ذلك

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

قبل العودة، تصدير نسخة `AdGuardHome.yaml` و `config\.env`.
ولا يحل البيان محل دعم البيانات.
