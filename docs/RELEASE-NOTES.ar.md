# Fortress DNS — ملاحظات الإصدار

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> يغذي هذا الملف متن الإصدار (`body_path` في
> `.github/workflows/release.yml`). ويُحتفظ به **بدون رقم إصدار**:
> إذ يحسب سير العمل `# Fortress DNS <tag>` ويضيفه في البداية، بحيث لا يرث
> الإصدار الجديد الرقم السابق أبدًا.

الإصدار الأساسي `2.2.2` مضافًا إليه التصحيح **`2.2.3`**: تكامل أصلي سلبي مع **Snort 2.9.x Win64 IDS** (`scripts/setup-snort.ps1`، و27 قاعدة في `config/local.rules`، ومراقب إشعارات DPAPI/Tor الفوري `snort-notify.ps1`، وتدوير السجلات `snort-logrotate.ps1`، ومراقبة `watchdog.ps1`، وأداة الفحص بنقرة واحدة `COMPROBAR_SNORT.cmd`، وأداة التراجع `revert_snort.ps1`).

## 2.2.3 — نظام Snort 2.9.x Win64 IDS الأصلي على Windows 11

- **إعداد مؤتمت وقواعد مُعامَلة (`scripts/setup-snort.ps1`، `config/snort.conf.template`، `config/local.rules`)**: التقاط سلبي على محوِّل الشبكة المحلية الفعلي عبر Npcap بالتعايش مع `WinDivert` (GoodbyeDPI)، مع 27 قاعدة (`SID 1000001`–`1000081`) تغطي النطاقات المراقَبة، وICMP، ومسوحات Nmap (SYN/FIN/XMAS/NULL/Payload)، وSSH/RDP، وتسريبات DNS/DoT، وmDNS/LLMNR/NBT-NS، وWPAD.
- **الاستمرارية والتنبيهات والتشغيل (`scripts/watchdog.ps1`، `scripts/snort-notify.ps1`، `scripts/snort-logrotate.ps1`، `COMPROBAR_SNORT.cmd`، `verify_snort.ps1`، `revert_snort.ps1`)**: خدمة NSSM باسم `SnortIDS`، وإشعارات دفع `ntfy` مشفَّرة بـ DPAPI وموجَّهة عبر Tor SOCKS5 مع تحديد المعدل وتنقية عناوين IP، وتدوير تلقائي لملف `alert.ids`، وتحقق بنقرة واحدة، وتراجع نظيف.

## 2.2.2 — AdGuard Home v1.0.0 المتحقَّق منه وفحص Failsafe النظيف

- **تهيئة AdGuard Home `v1.0.0` الرسمي (`scripts/bootstrap-adguard-home.ps1`، `INSTALAR.cmd`، `docker/docker-compose.yml`)**: تثبيت أو ترقية `AdGuardHome.exe` تلقائيًا إلى `v1.0.0` مع التحقق من SHA-256، وفحص الصلاحية عبر `--check-config`، والتراجع دون المساس بـ `AdGuardHome.yaml` أو `.env`، وترقية Docker إلى `adguard/adguardhome:v1.0.0`.
- **إصلاح الفحص 14 لمهمة Failsafe المجدوَلة**: تسجيل `-AtStartup` + `-RepetitionDuration`، وتشغيل `AdGuardHome_Fortress_Failsafe` عند التثبيت، ومعالجة `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) في `scripts/test_fortress.ps1` حتى تجتاز عمليات التثبيت الجديدة الفحص بنتيجة `28/28`.

## 2.2.1 — إصلاحات شاملة للأخطاء وخارطة طريق 5.0.0

- **عمل ملف تعريف `privacy` / Unbound**: تنسيق تلقائي لجدار الحماية لكل ملف تعريف عبر سكربتات Windows (`setup-unbound.ps1`، `apply-dns-profile.ps1`، `failsafe-dns.ps1`، `watchdog-guard.ps1`، `fortress-analyzer.ps1`) ودعم `--unbound-uid` على Linux (`nftables-fortress.sh`).
- **تحصين AdGuard / Unbound / Tor / Brave**: تفعيل `hostsfile_enabled: false` و`handle_ddr: false` و`statistics.interval: 24h`، ومضاد إعادة الربط `private-address:` في Unbound + `deny-any: yes`، و`NumEntryGuards 1` + `MaxCircuitDirtiness 600` في Tor، وسياسات DoH/WebRTC المؤسسية لمتصفح **Brave**.
- **حارس الذكاء الاصطناعي والتمويه (AI Sentinel & Decoy)**: ملف `checked_domains.json` المعتمد على HMAC فقط بمدة صلاحية 24 ساعة (صفر سجل لنطاقات بنص واضح)، وحجر صحي منتهي الصلاحية (`ai_quarantine.json`، `--list-blocked`، `--unblock`)، و`scripts/audit-filter-lists.ps1`، وتوقيت التمويه عبر `crypto.randomInt`.
- **المُشغِّلات وDocker**: إزالة المسار الاحتياطي غير الآمن لـ `PATH` المجرَّد من مشغِّلات `.cmd`/`.vbs`؛ ويعمل Docker بصلاحية `USER tor` مع `cap_drop: ALL` و`read_only` و`no-new-privileges` وإصدار مثبَّت `adguard/adguardhome:v0.107.80`.
- **التوثيق وخارطة الطريق**: ملف `SECURITY.md` بالإسبانية الخالصة، و`.gitattributes`، وتنظيف GitHub Wiki بإزالة `ipnathlp.dll.disabled`، وإضافة [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.en.md) الجديد بدلًا من ملفات خارطة الطريق القديمة.

## 2.2.0 — التحصين التشفيري وخصوصية DoH/Tor وسلسلة التوريد

- **جسر DoH/Tor (`scripts/doh-tor-bridge.js`)**: إزالة `User-Agent` الثابت،
  وإضافة حشو RFC 8467 EDNS0 Padding بحجم 128 بايت (`--padding-block`)، وتدوير بيانات اعتماد RFC 1929
  (`IsolateSOCKSAuth`، `--circuit-rotation-ms`).
- **منفذ `ControlPort 9051` المحمي (`config/torrc.template`، `tor-bridges.ps1`،
  `watchdog.ps1`)**: تفعيل `CookieAuthentication 1` افتراضيًا مع مصادقة تلقائية
  لملف تعريف الارتباط/كلمة المرور عبر `Get-FortressTorAuthCommand`.
- **منع تجاوز حظر عناوين IP الخاصة بـ DoQ / DoH (`install_fortress.ps1`،
  `failsafe-dns.ps1`، `watchdog-guard.ps1`، `fortress-analyzer.ps1`،
  `uninstall_fortress.ps1`، `nftables-fortress.sh`)**: حظر `853/UDP`
  وحركة TCP/UDP `443` المباشرة إلى عناوين IP المعروفة لمحلِّلات DoH العامة.
- **أسرار `.env` المحمية بـ DPAPI (`scripts/protect-env-secrets.ps1`) والذكاء الاصطناعي الموجَّه عبر Tor
  (`scripts/ai_dns_guard.js`)**: الحماية أثناء التخزين عبر `DPAPI:<base64>`
  (`LocalMachine`) وتمرير طلبات Gemini API عبر نفق `AI_USE_TOR=1` بنظام الفشل المغلق (fail-closed).
- **سلامة Authenticode (`scripts/integrity-check.ps1`) وسلسلة توريد CI**:
  فحوصات SHA-256 + Authenticode على الملفات التنفيذية الحرجة، وتثبيت إجراءات GitHub
  Actions بتجزئات SHA، وتحليل **CodeQL** لـ JS، وشهادات إثبات مصدر الإصدار **SLSA Provenance**،
  والتحقق من مخططات Mermaid في CI.
- **مجموعة الـ 28 فحصًا**: إضافة الفحص 28 (مصادقة `ControlPort` وقواعد `DOQ_853` / `DOH_IPs`).

## 2.1.0 — تحصين الشبكة وTor

- **جسور Tor المساعَدة (`scripts/tor-bridges.ps1`)**: فحص التمهيد (bootstrap) عبر
  `ControlPort 9051` (`-EnsureControl`) وحفظ `firstFailureAt`؛
  وتطبيق `snowflake` أو `obfs4` فقط بعد `tor.exe --verify-config` مع
  إمكانية التراجع عبر `-Undo`.
- **تدوير الخادم الأعلى المتحقَّق منه (`scripts/rotate-upstream.ps1`)**: تفعيل اختياري
  (`UPSTREAM_ROTATION=1`، والمهمة اليومية `AdGuardHome_Fortress_UpstreamRotate` الساعة
  04:00)، وفحص DNSSEC (`AD`)، وثوابت YAML الصارمة، و`--check-config`،
  والتراجع التلقائي عند فشل المنفذ 53.
- **التنبيهات الخارجية الاختيارية (`scripts/fortress-alerts.ps1`)**: عبر `ntfy` (`https://`
  أو loopback) وTelegram (TLS 1.2+)، مع إرسال المضيف/المستوى/الرمز/توقيت UTC فقط،
  دون بيانات استعلامات، ومع تحديد المعدل عبر `ALERT_MIN_INTERVAL`.
- **منع التسريب على Linux (`scripts/linux/nftables-fortress.sh`)**: جدول `inet
  fortress` المعزول باستخدام معرِّف UID الرقمي لـ Tor (`--tor-uid N`)، مع دعم `--dry-run` و`--check`.
- **مجموعة الـ 27 فحصًا**: إضافة الفحوصات 24–27 (`privacy`، والتنبيهات الاختيارية، وجسور/مخارج
  Tor، والتدوير الخالي من الانحراف).

## التصحيح 2.0.6 — مغادرة البريد الإلكتروني لخادم DNS

- **سحب قناة البريد الإلكتروني:** إزالة `alert-email.ps1` وتهيئة SMTP ورسائل
  `.eml`. البريد الإلكتروني شأن منفصل؛ يسجل المحلِّل
  تنبيهاته في `data/analyzer-events.jsonl` و`analyzer.log`.
- **المحلِّل:** اختفاء `-NoEmail`؛ بينما تبقى الفحوصات والإصلاحات وحالة JSON
  كما هي.
- **المجموعة:** لا تزال 23 فحصًا.

## التصحيح 2.0.5 — المحلِّل والبريد الإلكتروني الخاص

- **المحلِّل الفوري:** مهمة `AdGuardHome_Fortress_Analyzer` كل دقيقة؛ الحالة
  `data/analyzer-state.json`، والأحداث `data/analyzer-events.jsonl`، والسجل
  `analyzer.log`. يُصلح الخدمات وDNS وجدار الحماية والخادم الأعلى؛ ويعيد تشغيل
  AdGuard بعد فشلين ويترك أثرًا لكل إصلاح.
- **الجسر الاختياري 5336:** مطلوب فقط إذا نصّ عليه ملف YAML. يستخدم ملف التعريف
  الحالي منفذ Tor DNSPort `127.0.0.1:5350`؛ ولم يعد تعطل الجسر القديم
  يوقف المراقب أو الفحص 23.
- **البريد الإلكتروني الخاص:** SMTP TLS مع كلمة مرور DPAPI وملف `.eml` محلي مع
  قائمة ACL خاصة. يظل `config/alert-email.json` خارج Git؛ وبدون خادم SMTP
  ومرسل ومستلم لا يوجد إرسال خارجي، بل الرسالة المحلية فقط. لا تتضمن
  الحزمة أي بيانات اعتماد أو حسابات.
- **المجموعة:** لا تزال 23 فحصًا؛ يقبل الفحص 23 المنفذ 5350 أو الجسر حسب
  الخادم الأعلى المُهيَّأ.

## التصحيح 2.0.4 — التحقق والإغلاق

عادت المجموعة الكاملة إلى **23/23** على Windows 11. تم إصلاح نبضة المراقب وACL،
والوصول إلى البيان، وبند NetBIOS المعلَّق، والاختبارات التي قد تعطي
نتائج إيجابية كاذبة. جميع الأدلة موجودة في
[`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.en.md).

- **DNS النهائي:** `127.0.0.1`. تم اختبار DHCP مع فتح قواعد منع التسريب
  ورفض الموجِّه `192.168.0.1` الاستعلامات؛ ويحافظ نظام الأمان من الأعطال (failsafe) على `127.0.0.1`
  حتى لا ينقطع الإنترنت.
- **السكربتات:** تم توحيد التصحيحات الفردية في `repair-system.ps1`؛
  ويبقى `test-dhcp-mode.ps1` كأداة تشخيصية مع الاستعادة التلقائية.
- **الاختبارات:** تعيد المجموعة رمز الخروج 1 عند أي فشل أو تحذير؛ وتم تشديد فحوصات
  الارتباطات الخارجية، ومخرج Tor، والأمان من الأعطال النشط، والتجزئة، والبيان.

## أبرز الميزات

- **محلِّل تكراري خاص (Unbound)**: ملف تعريف `privacy` الذي يحل الأسماء من الجذر
  مع DNSSEC محلي، دون Quad9 أو Cloudflare. لا يرى أي طرف ثالث
  نمط الاستعلامات. يتطلب تنزيل حزمة Unbound ZIP الرسمية والتحقق من
  SHA256 الخاص بها؛ ولا يقوم المثبِّت بتنزيل الملفات التنفيذية بشكل أعمى.
- **جسر DoH/Tor**: يتحدث AdGuard Home مع `127.0.0.1:5336`؛ ويخرج الجسر
  (`doh-tor-bridge.js`) عبر `127.0.0.1:9050` إلى Quad9 DoH. يعالج ذلك
  التسريب الناتج عن `http_proxy` الذي لا يغطي DNS الخاص بـ dnsproxy. بدون
  مسار احتياطي مباشر؛ إذا تعطل الجسر، يفشل DNS بالرفض الآمن (fails closed).
- **ملفات تعريف DNS قابلة للتبديل**: `tor` (الافتراضي)، و`speed`، و`censorship`،
  و`privacy`. تتم إعادة كتابة كتلة `FORTRESS-UPSTREAM` مع نسخة احتياطية،
  والتحقق عبر `--check-config`، والتراجع التلقائي. وتُرحَّل ملفات YAML القديمة
  الخالية من العلامات مع الحفاظ على المرشِّحات والمستخدمين وبقية المفاتيح.
- **طبقة منع العبث**: قائمة ACL للقراءة فقط، واستعادة تلقائية للخدمة، ومراقب
  يتكرر كل 5 دقائق، وحارس كل 10 دقائق، وقواعد واردة للوحة التحكم/SOCKS/التحكم/DNSPort/Unbound،
  وبيان SHA256 مع استعادة السكربتات.
- **خصوصية المتصفح**: Firefox ببصمة موحَّدة (المنطقة الزمنية UTC، واللغة المحلية
  en-US)، وملفات تعريف ارتباط معزولة، وتعطيل WebRTC؛ وChrome/Edge بدون ملفات تعريف ارتباط
  للجهات الخارجية أو WebRTC مباشر. قابل للعكس.
- **بروتوكولات محلية محصَّنة**: تعطيل LLMNR وNetBIOS over TCP/IP وWPAD وSMBv1 (الخادم
  والعميل)، مع حالة قابلة للعكس و`-Undo`. يغلق ذلك تسميم الأسماء
  وهجمات ترحيل NTLM (NTLM relay) على الشبكة المحلية.
- **إصدار 2.0.2 موثوق**: يتطلب `workflow_dispatch` وسمًا (tag) موجودًا، ويتحقق
  من ذلك الوسم بالضبط، ويرفض الفروع، ويحسب العنوان، ويتحقق من أن
  ملف ZIP يحتوي على كل ملف مُصدَر. ويكرر عمل CI هذه المقارنة عند كل
  دفع (push).
- **مجموعة الـ 23 فحصًا**: تشمل الجسر وغياب اتصالات DNS المباشرة
  من AdGuard.

## التثبيت

```powershell
# From an administrator PowerShell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

الملف التعريفي التكراري (اختياري، وموصى به إذا كانت الخصوصية أولويتك):

```powershell
# 1. Download the official Unbound ZIP for Windows and compute its hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Deploy the resolver (loopback only, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Enable the profile and restart AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

للعودة إلى ملف تعريف DoH-over-Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## الترقية من 2.0.1 / 2.0.2 / 2.0.3

1. انسخ `config/.env` (لا تفقده).
2. شغِّل المثبِّت؛ إذ يحتفظ بملف `AdGuardHome.yaml` الموجود ما لم يُستخدم `-Force`.
3. أضف `DNS_PROFILE=tor` إلى ملف `.env` (أو دع ملف التعريف يكتبه). يقوم
   المثبِّت بترحيل كتلة DNS وتسجيل الجسر تلقائيًا.
4. شغِّل `scripts\protect-fortress.ps1` لتطبيق ACL والحارس وبيان
   السلامة.
5. أعد التشغيل وتحقق باستخدام مجموعة الـ 23 نقطة.
6. إذا كنت ترقِّي من 2.0.2 أو 2.0.3، فشغِّل
   `scripts\harden-network-protocols.ps1` و`scripts\repair-system.ps1`
   (يقوم المثبِّت بالفعل بنسخ التحصين وتطبيقه).
7. أعد التشغيل لإكمال NetBIOS/SMBv1؛ وشغِّل المجموعة مجددًا وتأكد من رمز الخروج 0 مع
   نتيجة 23/23.

## التحقق من الحزمة

يُنشأ ملف ZIP باستخدام `git archive` ويقارنه سير العمل مع
`git ls-tree -r --name-only <tag>`: إذا كان هناك ملف مفقود أو زائد، يفشل
الإصدار. تحقق من سلامته:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## سجل التحزيم

- **2.0.6** — سحب البريد الإلكتروني الخاص من مشروع DNS؛ وبقاء المحلِّل والمجموعة
  23/23 دون تغييرات وظيفية.
- **2.0.5** — المحلِّل الفوري، والبريد الإلكتروني الخاص عبر SMTP/DPAPI مع ملف `.eml` محلي،
  والجسر الاختياري 5336، وتكييف الفحص 23 مع الخادم الأعلى 5350.
- **2.0.4** — تحقق كامل 23/23، وACL/نبضة المراقب، والبيان، وNetBIOS،
  والاختبارات الصارمة؛ وتوحيد الإصلاح. اعتماد `127.0.0.1` كـ DNS نهائي بعد
  التأكد من أن الموجِّه يرفض DHCP-DNS.
- **2.0.3** — تصحيح أمني للبروتوكولات المحلية (LLMNR وNetBIOS وWPAD وSMBv1)
  وجسر DoH/Tor لإغلاق تسريب DNS الخاص بـ dnsproxy، مع فحصَي المجموعة
  22 و23.
- **2.0.2** — إصدار يدوي متحقَّق منه بالوسم، ومتن محسوب، ومقارنة ZIP مع
  شجرة الإصدارات، وإغلاق دين 2.0.1 (باستثناء حذف `v2.0.0` الذي
  يتطلب صلاحيات المستودع).
- **2.0.1** — خرج ملف ZIP للإصدار 2.0.0 ناقصًا (50 من أصل 62 ملفًا) لأن
  سير العمل كان ينسخ المجلدات من قائمة يدوية. ويستخدم الآن `git archive`.
- **2.0.0** — أول إصدار مع نظام الأمان من الأعطال (failsafe) و`AI_MODE` وملف تعريف Docker.

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
