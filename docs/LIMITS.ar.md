# هذا لا يحمي هذه الحصن

[English](LIMITS.en.md) · [Español](LIMITS.md) · [Français](LIMITS.fr.md) · [Deutsch](LIMITS.de.md) · [Português](LIMITS.pt.md) · [Italiano](LIMITS.it.md) · [Polski](LIMITS.pl.md) · [Русский](LIMITS.ru.md) · [中文](LIMITS.zh.md) · [العربية](LIMITS.ar.md) · [Ελληνικά](LIMITS.el.md) · [Svenska](LIMITS.sv.md)

وثيقة من الأمانة التقنية إذا أي شيء هنا يفاجئك، (ريدمي) معك.
بيعت أكثر من البرامج يمكن أن تعطي. كل حد يشمل التخفيف
متاحة اليوم في المستودع

## 1 الوجهة الأخيرة تستمر برؤيتك

(تور) يخفي ضغطك من المذيب والوسطاء، لكن...
بأنّك تَحْصلُ على تَعْرفُك كما قطع الأشجار، البسكويت، البصمات
بروزر، منطقة زمنية، لغة. إذا وصلت إلى بريدك الإلكتروني مع (تور)، البريد الإلكتروني يعرف
من أنت

- التخفيف: `scripts/harden-browser-privacy.ps1` Actd
`privacy.resistFingerprinting` in Firefox (uniform fingerprint, time zone)
UTC and language at -US), isolates Cookies and deactivates WebRTC. Chrome / Edge block
بسكويت طرف ثالث مع ذلك **جلسة أولية تحددكم**: الاستخدام
بدون حسابات للإستعراض و ملف مختلف للبريد

## 2. The DoH المسول يرى تحقيقاتك `privacy` فضحها إلى IAPA

The default `tor` تم إرسالها إلى دائرة الأمن الوطني **الفقرة 9`9.9.9.9` / `149.112.112.112`)**
بالخلف **كلودفلور`1.1.1.1` / `1.0.0.1`)** من قبل DoH عن طريق الجسر المحلي
)مع(*EDNS0 paving* RFC 8467 in 128 bytes blocks with no header)
`User-Agent` unique and `IsolateSOCKSAuth` rotation configurable only to Quad9 by
`DOH_UPSTREAMS` or `--upstream`. (كواد9) / (كلاودفر) لا ترى شركتك الفعلية أو وصلتك
الدورات الطويلة السهلة ولكنها تراقب المجالات التي تم التشاور بشأنها
الدائرة الجسر لا يحل الأسماء خارج تور ولا يستخدم التراجع المباشر نعم
لقد سقط، لقد أغلقت إدارة الأمن القومي

- الطرف الثالث DoH: `privacy` موجز مع Unbound الترفيه
* (`scripts/setup-unbound.ps1` + `scripts/apply-dns-profile.ps1`), that
من الجذر مع المحلي DNSSEC ولا يفوض إلى أي شخص DoH مورد.
Also `.onion` by `DNSPort` (with no third parties).
- **الرقم الفعلي للالتزام `privacy`**: تجري شركة Unbound مشاورات مع
الجذر، العصبة، والموثوقية مباشرة **`53/UDP` (دون تور)**,
حتى **ويمكن لشبكتك المشتركة بين الوكالات والشبكة الوسيطة مراقبة الأسماء التي تمت استشارتها**
(يخفف جزئيا) `qname-minimisation`إذا كانت أولوياتك للإختباء
إجراء مشاورات مع فريق الاتصال المشترك بين الوكالات، واستخدام **`tor`** ملف إن كانت أولويتك تتجنب
Concentrated DoH solutions, use **`privacy`**. التغيير قابل للعكس

## 3 The AI sentinel sends domains to Google (`full` mode)

`ai_dns_guard.js` تحقق من شهادة (جيميني) للتأكيد إن كان هناك مجال
هذا سيء `full` **الطريقة التي يترك بها المجال المشبوه** المعدات، هذا هو
التزام تصميم أكبر وهذا هو السبب `AI_MODE` يوجد:

| Mode | ما تم إرساله | متى تستخدم |
|---|---|---|
| `off` | لا شيء | أقصى قدر من الخصوصية المحلية |
| `aggregate` (by default) | Hash with apex salt, entropy and becon statistics | الاستخدام اليومي |
| `local` | لا شيء يقرر نموذجا محليا في `127.0.0.1:11434` (Olama) | من لديه GPU / RAM |
| `full` | النطاق الكامل | التطهير أو الكشف الأقصى |

- السلوك العملي: في `aggregate` النموذج لا يمكن أن يرى مجالا أيضا
أن معدل النجاح ينخفض إنه يعوّض من القواعد المحلية `AI_USE_TOR=1`
طلبات (جيمني) تأتي من تور SOCKS5 (`9050`)
في *مقفلة* الطريقة التي تتفادى إفشاء آي بي الفعلي الخاص بك إلى جوجل والأسرار في
`config/.env` can be encoded at rest with `scripts/protect-env-secrets.ps1`
(النوافذ) DPAPI).

## 4. DNSSEC يعتمد على أعلى المجرى

`enable_dnssec: true` makes AdGuard Home mark as bad responses
دون التصديق على ذلك ولكن شركة **تقوم بتثبيتها شركة**. In
The `tor` نبذة صحيحة من طراز Quad9/ CloudFlare؛ والجسر لا يرسل إلا قليلا DO و
أجوبة بدون لمسها `privacy` لمحة عامة Unbound صحيح DNSSEC
محلي من الجذر اختبار يشمل: `dnssec-failed.org` should be
مرفوض

## 5 المضخات أن الحصن لا يتحكم

- **DoH browser الخاصة**: الكروم، إدج وفايرفوكس يمكن أن ينشطوا أنفسهم
DoH و تخطى (أدغارد) التخفيف `scripts/harden-browser-doh.ps1`.
- **** embedded DNS applications: بعض الزبائن
بعض البرمجيات الأمنية تحل بشكل مستقل قواعد الجدار الناري
`53/UDP`, `53/TCP`, DoT `853/TCP`دوك `853/UDP`, mDNS `5353` و
`443` TCP / UDP port directly to known public DoH resolution
(`1.1.1.1`, `8.8.8.8`, `9.9.9.9`, `94.140.14.14`, etc).
DoH services unknown after an arbitrary proxy or domain at `443`.
- **IPv6**: مع `aaaa_disabled: true` يتم تجنب تسربها من قبل AAA على حساب
قطع خدمات IPv6-only. إذا تم تشغيل كومة IPv6، وسوف يكون IPv6 DNS
يلقي على `::1` (أ) في واجهات لا علاقة لها بالشركة؛ مع
`DisabledComponents=255` only sets IPv4 and there are no IPv6 addresses that
يمكن تسريبها الوثائق `docs/DNS-ALL-INTERFACES-2026-11-28.md`.

## 6 مكافحة البطء والإخفاء

كل مشاورة باردة تعبر ثلاث قفزات من تور قبل الوصول DoHالقياس
المعدات الفعلية: 200-500 m cold, 2-3 m cache, `google 204` at 0.2-0,5 g. نعم
شخص ما يَعِدُ "الد.أ.أ.أ.أ" غير معروف ومجهول

## 7. No protection from a committed host

إذا كان هناك برمجيات مع امتيازات المدير **يمكن** اغلق
مشاهدة الكلب، قواعد الجدار الناري والخدمة: المدير لديه آخر
القلعة تحمي **DNS cape**لا يحل محل تقرير التنمية

- نفذت إجراءات التخفيف`scripts/protect-fortress.ps1`, `watchdog-guard.ps1`,
`integrity-check.ps1`: ACL Unread, automatic recovery from
الخدمات، مشاهدة الكلب مع تكرار كل 5 دقائق، حراسة كل 10 دقائق،
Incoming rules and manifest SHA256 with restoration. انحنوا واغلقوا
مسارات ثلاثية؛ هو لا يَتوقّفُ a مهاجم مَع السيطرة الكاملةِ على الكمانِ.
- `scripts/harden-network-protocols.ps1` الانحلال LLMNR, NetBIOS حول TCP / IP,
WPAD and SMBv1: التسمم عن قرب وتقاليد NTLM إلى LAN.
إنه لا يحمي إذا كان الموصل قد ارتكب
- **Passive monitoring with Snort ids (`scripts/setup-snort.ps1`)**: الكشف
 شاشات، وصولات SSH/ RDP، DNS / DoT المرور mDNS / LLMNR / WPAD في
مكيف جسدي لكن **يعمل بشكل سلبي في نظام تحديد الهوية**
في واي فاي بدون *مرصد*البرمجيات 802.11
معدات أخرى للشبكة المحلية `127.0.0.1` يعمم من خلال `\Device\NPF_Loopback`.
- ما يجلبه اللب: الرسل يكتشف DGA و منارة، و فيلاسوف
ابعد عن كسر شبكتك

## 8 الآثار الجانبية المعروفة

- `SharedAccess` disabled (necessary to free port 53) * breaking port
نقطة وصول متنقلة ولا يزال جهاز الائتلاف يعمل.
- بوابات أسرية (النزلات والمطارات والجامعات الجامعية) وشبكة البرامج المواضيعية
متعارضة مع `:53` / *قاتل* يمكن للحصار أن يقطع الشبكة
تمهيد القلعة مؤقتا (مهام الرصد +) `scripts/failsafe-dns.ps1 -Restore`)
تحقق من إجراءات الخطوة خطوة [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.ar.md#use-at-universities-workplaces-and-with-vpn).
- مع `safe_search` تم تفعيلها، يتم تسريبها بواسطة التصميم

## 9. النطاق القانوني

هذا البرنامج يمنع الرقابة ويحمي خصوصية الـ دي إن أي استخدام
وفي بعض البلدان
وتنظم مراقبة الشبكات. `LICENSE`.
