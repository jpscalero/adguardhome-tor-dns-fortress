# سجل التغييرات

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

سيتم توثيق جميع التغييرات البارزة في هذا المشروع في هذا الملف.

يعتمد التنسيق على [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)،
ويلتزم هذا المشروع بمعيار [التعيين الدلالي للإصدارات (Semantic Versioning)](https://semver.org/spec/v2.0.0.html).

## [2.2.3] - 2026-12-14

### تمت الإضافة

- **تكامل نظام كشف التسلل الأصلي Snort 2.9.x Win64 IDS على Windows 11 (`config/snort.conf.template`، `config/local.rules`، `scripts/setup-snort.ps1`، `scripts/snort-notify.ps1`، `scripts/snort-logrotate.ps1`، `scripts/watchdog.ps1`، `COMPROBAR_SNORT.cmd`، `verify_snort.ps1`، `revert_snort.ps1`، `SNORT_WINDOWS_INTEGRATION.md`، `tests/guard.test.js`)**:
  - التقاط IDS سلبي على محول الشبكة المحلية (LAN) الفعلي عبر Npcap (`LoopbackSupport=1`، `checksum_mode: none`)، مع التعايش السلس مع `WinDivert` (GoodbyeDPI) و`AdGuardHome` (`127.0.0.1:53`) و`tor` (`127.0.0.1:9050`).
  - 27 قاعدة محلية (`SID 1000001`–`1000081`) تغطي النطاقات المراقبة، وطلبات ping عبر ICMP في الشبكة المحلية، وفحوصات Nmap (SYN/FIN/XMAS/NULL/Payload)، وSSH (`:22`)، وRDP (`:3389`)، وتسريبات DNS/DoT الصادرة خارج نطاق AdGuard/Tor، وبروتوكولات الاكتشاف المحلي (mDNS/LLMNR/NBT-NS)، وهجمات WPAD.
  - خدمة Windows دائمة باسم `SnortIDS` عبر NSSM، ومراقبة ذاتية الإصلاح في `scripts/watchdog.ps1`، وتدوير تلقائي للسجلات (`snort-logrotate.ps1`)، وتحقق بنقرة واحدة (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`)، وتراجع نظيف (`revert_snort.ps1`).
  - مراقب إشعارات فورية `ntfy` عالي الإنتروبيا ومحمي عبر DPAPI (`LocalMachine`) يتم توجيهه عبر Tor SOCKS5 (`snort-notify.ps1`) مع تحديد المعدل لكل SID، وتجميع الاندفاعات، وتعقيم نقاط نهاية IPv4/IPv6.

## [2.2.2] - 2026-12-02

### تمت الإضافة

- **تهيئة تلقائية لـ AdGuard Home `v1.0.0` مع التحقق عبر SHA-256 (`scripts/bootstrap-adguard-home.ps1`، `INSTALAR.cmd`، `.github/workflows/main.yml`، `docs/INSTALACION-FACIL*.md`، `tests/guard.test.js`)**: يقوم بتثبيت أو ترقية `AdGuardHome.exe` تلقائياً إلى الإصدار `v1.0.0` بعد التحقق من بصمة SHA-256 للإصدار الرسمي، مع الحفاظ على سلامة `AdGuardHome.yaml` و`.env` و`data/` إلى جانب التحقق عبر `--check-config` وإمكانية التراجع.

### تم التغيير

- **تحديث حزمة Docker إلى AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: ترقية الإصدار المثبت `adguard/adguardhome:v0.107.80` إلى `adguard/adguardhome:v1.0.0` و`fortress-tor:2.2.2`.

### تم الإصلاح

- **تحذير `WARNING` زائف في الفحص 14 لمهمة Failsafe المجدولة (`scripts/install_fortress.ps1`، `INSTALAR.cmd`، `scripts/test_fortress.ps1`)**: يضيف `-AtStartup` ومدة تكرار `-RepetitionDuration` لمدة 3650 يوماً إلى `AdGuardHome_Fortress_Failsafe`، ويشغل التشغيل الأولي أثناء التثبيت، ويعالج صراحةً الرمز `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) في الفحص 14 مع الإبلاغ عن رموز الخروج الست عشرية عند حدوث إخفاقات حقيقية.

## [2.2.1] - 2026-12-01

### تم الإصلاح

- **توافق جدار الحماية لملف التعريف `privacy` / Unbound (`scripts/fortress-health.ps1`، `scripts/apply-dns-profile.ps1`، `scripts/setup-unbound.ps1`، `scripts/failsafe-dns.ps1`، `scripts/watchdog-guard.ps1`، `scripts/fortress-analyzer.ps1`، `scripts/uninstall_fortress.ps1`، `scripts/test_fortress.ps1`، `scripts/linux/nftables-fortress.sh`)**: يمنع القواعد العامة للمنفذ 53 الصادر من حظر `unbound.exe` في الوضع العودي، مع تبديل القواعد المدركة لملف التعريف (`AdGuard_Allow_Unbound_DNS_*` و`AdGuard_Block_AdGuard_Direct_DNS_*` وخيار Linux `--unbound-uid`).
- **سياسات متصفح Brave (`scripts/harden-browser-doh.ps1`، `scripts/harden-browser-privacy.ps1`، `scripts/test_fortress.ps1`)**: يفرض `DnsOverHttpsMode=off` و`BlockThirdPartyCookies=1` و`WebRtcIPHandlingPolicy` ضمن `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`.
- **تحصين قوالب AdGuard Home وUnbound (`config/AdGuardHome.template.yaml`، `config/unbound.conf.template`، `tools/generate_config.js`، `tools/build_master_fortress.js`، `tools/validate_fortress_config.py`)**: يعطّل `hostsfile_enabled` و`handle_ddr`، ويقلص `statistics.interval` إلى `24h`، ويضيف حماية من إعادة ربط DNS (`private-address:`) و`deny-any: yes` و`harden-large-queries: yes` و`harden-short-bufsize: yes` إلى Unbound.
- **مواءمة الإعدادات الافتراضية لـ Tor (`config/torrc.template`، `docker/torrc`)**: تفعيل `NumEntryGuards 1` (Proposal 236) و`MaxCircuitDirtiness 600` (10 دقائق متوافقة مع `IsolateSOCKSAuth`)، وإزالة التجاوز المهمل `CircuitBuildTimeout 10`.
- **ذاكرة التخزين المؤقت المستندة إلى HMAC فقط والحجر الزمني بـ TTL في الحارس الذكي AI Sentinel (`scripts/ai_dns_guard.js`)**: يخزن خلاصات HMAC المملحة بصلاحية 24 ساعة في `data/checked_domains.json` (مع الترحيل التلقائي للمصفوفات النصية القديمة) ويفرض عمليات حظر محدودة ومنتهية الصلاحية (`data/ai_quarantine.json`، `AI_BLOCK_TTL_HOURS=168`، `AI_MAX_BLOCK_RULES=500`، `--list-blocked`، `--unblock`).
- **مدقق قوائم الفلاتر الخارجية (`scripts/audit-filter-lists.ps1`)**: يفحص قوائم الجهات الخارجية المخزنة مؤقتاً ضمن `data/filters` بحثاً عن حقن `$dnsrewrite` غير المتوقعة أو تجاوزات قائمة السماح `@@`.
- **تذبذب الطُعم عبر CSPRNG (`scripts/decoy_dns.js`)**: يستبدل `Math.random()` بتوقيت ذي توزيع مثلثي باستخدام `crypto.randomInt`.
- **مشغلات محمية ضد اختطاف PATH (`launchers/*.cmd`، `launchers/*.vbs`)**: يستغني عن البحث المجرد عن `node` / `node.exe` في PATH لصالح مسارات تثبيت مطلقة وموثوقة (فشل مغلق fail-closed).
- **حزمة Docker محصنة (`docker/Dockerfile.tor`، `docker/docker-compose.yml`، `docker/AdGuardHome.yaml`، `docker/README.en.md`)**: يضيف `USER tor` و`cap_drop: ALL` و`no-new-privileges:true` و`read_only: true` والإصدار المثبت `adguard/adguardhome:v0.107.80` و`fortress-tor:2.2.1`.
- **مصداقية التوثيق ونهايات الأسطر ومزامنة GitHub Wiki (`.gitattributes`، `SECURITY.md`، `docs/LIMITS*.md`، `docs/ARCHITECTURE*.md`، `README*.md`)**: ملف `.gitattributes` حتمي لـ LF/CRLF، وملف `SECURITY.md` باللغة الإسبانية الخالصة، وتوثيق صريح لانكشاف مزود خدمة الإنترنت في ملف `privacy` (`53/UDP`) والمزودات العليا `Quad9 + Cloudflare` (`DOH_UPSTREAMS`)، بالإضافة إلى مزامنة Wiki لإزالة تعديلات `ServiceDll` غير الآمنة.

### تم التغيير

- **خارطة طريق موحدة جديدة حتى الإصدار `5.0.0` (`docs/ROADMAP-5.0.0.md`، `docs/ROADMAP-5.0.0.en.md`)**: يزيل الملفات القديمة `docs/ROADMAP*.md` و`docs/ROADMAP-3.0.0*.md` ويخطط لكل مستوى أمني مع معايير خروج قابلة للتحقق (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### تمت الإضافة

- **تحصين خصوصية جسر DoH/Tor (`scripts/doh-tor-bridge.js`)**: إزالة
  بصمة `User-Agent` الفريدة، وإضافة حشو RFC 8467 EDNS0 بكتل حجمها 128 بايت
  (`--padding-block`) لإخفاء أطوال الاستعلامات داخل TLS/HTTP2، وإضافة
  تدوير دوري لبيانات اعتماد SOCKS5 وفق RFC 1929 (`IsolateSOCKSAuth`،
  `--circuit-rotation-ms`، الافتراضي 10 دقائق).
- **مصادقة إلزامية على منفذ التحكم في Tor `ControlPort 9051` (`config/torrc.template`،
  `scripts/fortress-health.ps1`، `scripts/tor-bridges.ps1`،
  `scripts/watchdog.ps1`)**: تفعيل `CookieAuthentication 1` افتراضياً بالإضافة إلى
  الدالة المساعدة المشتركة `Get-FortressTorAuthCommand` (كلمة مرور أو ملف تعريف ارتباط سداسي عشري)
  وترحيل متكرر الآثار (idempotent) عبر `-EnsureControl`.
- **حظر منع الالتفاف لبروتوكول DoQ وعناوين IP العامة لـ DoH (`scripts/install_fortress.ps1`،
  `scripts/failsafe-dns.ps1`، `scripts/watchdog-guard.ps1`،
  `scripts/fortress-analyzer.ps1`، `scripts/uninstall_fortress.ps1`،
  `scripts/linux/nftables-fortress.sh`)**: يحظر حركة مرور DNS-over-QUIC الصادرة
  (`853/UDP`) وحركة TCP/UDP المباشرة على المنفذ `443` نحو عناوين IP المعروفة لمحللات DoH العامة
  في كل من جدار حماية Windows و`nftables`.
- **تشفير DPAPI لأسرار `config/.env` (`scripts/protect-env-secrets.ps1`،
  `scripts/fortress-health.ps1`، `scripts/ai_dns_guard.js`)**: يحمي
  `ADGUARD_PASSWORD` و`GEMINI_API_KEY` ورموز التنبيهات و`TOR_CONTROL_PASSWORD`
  في حالة السكون باستخدام `DPAPI:<base64>` (`LocalMachine`)، ويتم فك تغليفها بشفافية بواسطة
  PowerShell وNode.js.
- **استدعاءات Gemini الموجهة عبر Tor في الحارس الذكي AI Sentinel (`scripts/ai_dns_guard.js`)**:
  تفعيل `AI_USE_TOR=1` افتراضياً لتمرير `generativelanguage.googleapis.com:443`
  عبر Tor SOCKS5 (`127.0.0.1:9050`) بنظام الفشل المغلق (دون أي تراجع إلى الشبكة المكشوفة).
- **التحقق من توقيع Authenticode (`scripts/integrity-check.ps1`)**: أصبح
  بيان سلامة SHA-256 يغطي الآن `AdGuardHome.exe` و`node.exe` و
  `unbound.exe` و`goodbyedpi.exe` و`WinDivert64.sys` و`tor.exe` جنباً إلى جنب مع
  حالة Authenticode وبصمات الموقعين.
- **أمن سلسلة التوريد على GitHub (`.github/workflows/*.yml`،
  `tools/check-mermaid.js`)**: تثبيت كل إجراء GitHub Action على بصمات
  التزام (commit SHAs) غير قابلة للتغيير، وإضافة شهادات إثبات مصدر البناء SLSA إلى الإصدارات
  (`actions/attest-build-provenance`)، وتفعيل فحص **CodeQL** لـ JavaScript،
  وإضافة التحقق الآلي من صياغة Mermaid في CI.
- **مجموعة اختبارات من 28 فحصاً (`scripts/test_fortress.ps1`)**: يضيف الفحص 28 للتحقق من
  مصادقة `ControlPort` وقواعد منع الالتفاف `DOQ_853` / `DOH_IPs`.

## [2.1.0] - 2026-12-01

### تمت الإضافة

- **جسور Tor المساعدة (`scripts/tor-bridges.ps1`)**: يكتشف حجب Tor عبر
  قراءة `status/bootstrap-phase` عبر `ControlPort 9051` (ترحيل متكرر الآثار
  عبر `-EnsureControl`) أو إخفاقات الخروج المستمرة
  (`firstFailureAt`)، ويطبق `snowflake` أو `obfs4` بعد تشغيل
  `tor.exe --verify-config`، مع حفظ نسخة احتياطية `.bak-bridges-*` ودعم
  `-Undo`. ويضيف `-TorrcPath` لاختبار النسخ المؤقتة وتحققاً صارماً من أسطر `obfs4`
  (`cert=`).
- **تدوير موثق للمزودات العليا (`scripts/rotate-upstream.ps1`)**: يفحص
  الاستبانة وDNSSEC (بت `AD`) قبل التبديل بين مرشحي الارتداد المحلي loopback
  (`5336`، `5350`، `5335` أو `UPSTREAM_CANDIDATES` في `.env`؛ ومقيد بـ
  `5335` ضمن `privacy`). اختياري (`UPSTREAM_ROTATION=1`)، ومهمة مجدولة يومية
  `AdGuardHome_Fortress_UpstreamRotate` (04:00، SYSTEM)، وثوابت YAML قبل الكتابة،
  و`--check-config` وتراجع تلقائي إذا فشل فحص المنفذ 53 بعد التبديل.
- **تنبيهات خارجية اختيارية (`scripts/fortress-alerts.ps1`،
  `scripts/fortress-health.ps1`)**: إشعارات عبر `ntfy` (`https://` أو
  `http://127.0.0.1`/`localhost` فقط) وTelegram (مع فرض TLS 1.2+ على
  PowerShell 5.1) عند تعطل مسار المعالجة أو دخول Failsafe في وضع الطوارئ.
  يرسل فقط المضيف والمستوى والرمز والرسالة الثابتة والطابع الزمني UTC (لا يرسل الاستعلامات أبداً)،
  مع تحديد المعدل عبر `ALERT_MIN_INTERVAL`.
- **قواعد منع التسريب على Linux (`scripts/linux/nftables-fortress.sh`)**: جدول
  `inet fortress` معزول يستخدم المعرف الرقمي لمستخدم Tor (`id -u` أو `--tor-uid N`)،
  مع خيارات `--dry-run` و`--check` (`nft --check -f`) و`--apply` و`--remove` و`--status`
  وإرشادات الاستمرارية دون تعديل `/etc/nftables.conf` تلقائياً.
- **توسيع مجموعة الاختبارات إلى 27 فحصاً (`scripts/test_fortress.ps1`)**: يضيف الفحوصات
  24–27 (`privacy` دون أطراف ثالثة، وتنبيهات اختيارية دون بيانات الاستعلامات، وخروج Tor
  المباشر أو عبر الجسور، وتدوير المزودات العليا دون انحراف).
- **فحوصات CI الوقائية (`tools/check-ps-param-collisions.ps1` و
  `.github/workflows/main.yml`)**: كشف تعارضات المتغيرات ومعاملات التبديل عبر AST،
  و`bash -n`/`shellcheck` على نصوص Linux النصية، واتساق الإصدارات
  (`package.json` / `CHANGELOG.md` / `README*.md`) وتغطية نصوص النشر
  في `$scriptsToCopy`.

### تم الإصلاح

- **`scripts/tor-bridges.ps1`**: إصلاح تعارض المتغير المحلي `$check` مع `[switch]$Check`
  (`$configCheck`)، والتحقق المفقود من المسار في `-Undo`/`-Apply`، وفحوصات حالة الخدمة
  الحقيقية في `-Restart` والتحذير غير المجهض في `-Apply ... -DryRun`
  عند غياب ملف ثنائي النقل.
- **`scripts/rotate-upstream.ps1`**: إعادة كتابة `Set-DnsListKey` في تمريرة واحدة
  (يصلح تكرار `dns:`/`upstream_dns:`)، وفرق `-DryRun` مدمج (بحد أقصى 40
  سطراً)، وإعادة تسمية `$profile` -> `$dnsProfile` وحفظ حالة التراجع التشخيصية
  (`verified=false`).
- **`scripts/watchdog.ps1`، `scripts/install_fortress.ps1`،
  `scripts/uninstall_fortress.ps1`**: فترة تهدئة لتسجيل حدث `TOR_PORT_DOWN`،
  وترحيل متكرر الآثار للمفاتيح الاختيارية السبعة في `config/.env` مع الحفاظ على
  ACL والقيم الحالية، وإزالة `AdGuardHome_Fortress_UpstreamRotate`
  بالإضافة إلى ملفات حالة 2.1.0 عند إلغاء التثبيت.

### الترحيل والتحقق

- **الترقية من 2.0.x**: أعد تشغيل `scripts/install_fortress.ps1` بصلاحية
  المسؤول (أو انسخ النصوص الجديدة، وسجّل
  `AdGuardHome_Fortress_UpstreamRotate` وأعد توليد البيان باستخدام
  `integrity-check.ps1 -Create`)؛ تُلحق المفاتيح الاختيارية المفقودة بملف
  `config/.env` دون تغيير بيانات الاعتماد الحالية.
- **الاختبارات المنفذة**: مجموعة الـ 27 فحصاً، والتدوير على نسخة مؤقتة (ملفات YAML المعلمة
  وغير المعلمة + رفض المرشح غير الصالح `127.0.0.1:59999`)، ومستمع HTTP محلي لـ
  `ntfy` + محاكي Telegram محلي (للتحقق من `ALERTS_ENABLED=0`، ورفض HTTP الخارجي غير المشفر
  و`ALERT_MIN_INTERVAL`)، و`tor-bridges.ps1` (`-VerifyConfig`،
  `-EnsureControl`، `-Apply`، `-Undo -DryRun`)، و`bash -n`، و`node --test tests/`،
  و`validate_fortress_config.py` و`markdownlint-cli2`.
- **القيود المعروفة**: لم يتم اختبار التسليم المباشر إلى خوادم Telegram الخارجية
  (تم التحقق منه مقابل محاكي HTTP محلي)؛ ولم يتم اختبار ملف `privacy` الفعلي
  لأن Unbound غير مثبت على المضيف المحلي.

## [2.0.6] - 2026-11-30

### تمت الإضافة

- **توثيق ثنائي اللغة**: نسخة مطابقة باللغة الإنجليزية للتوثيق بأكمله
  (`README.en.md`، `SECURITY.en.md`، `CONTRIBUTING.en.md`، `AUDITORIA.en.md`،
  `PROMPT-ANTIGRAVITY.en.md`، `CHANGELOG.en.md`، `docker/README.en.md` وملفات
  `docs/*.en.md`)، مع محدد لغة في أعلى كل مستند.
  تظل الإسبانية هي اللغة الأساسية؛ ولم يتم حذف أو إعادة تسمية أي ملف.

### تمت الإزالة

- **قناة البريد الإلكتروني الخاص**: تم سحب `scripts/alert-email.ps1` وإعدادات SMTP
  وتوليد ملفات `.eml`. فالبريد الإلكتروني مسألة منفصلة عن خادم DNS؛
  ويترك المحلل تنبيهاته في `data/analyzer-events.jsonl` وفي
  `analyzer.log`.

### تم التغيير

- **المحلل (`scripts/fortress-analyzer.ps1`)**: تمت إزالة المعامل `-NoEmail`
  وجميع الاعتماديات على قناة البريد الإلكتروني. ولا تتغير الإصلاحات والحالة والأحداث.
- **إصدار الحزمة**: `2.0.6`.

## [2.0.5] - 2026-11-30

### تمت الإضافة

- **المحلل الفوري (`scripts/fortress-analyzer.ps1`)**: دورة كل دقيقة
  مع حالة JSON وأحداث JSONL وسجل مدور. يتحقق من الخدمات وUDP/TCP
  DNS وTor SOCKS/DNSPort والمحولات وقواعد منع التسريب ونبض القلب والمعالج وذاكرة الوصول العشوائي والقرص
  وIPv6 واتصالات AdGuard المباشرة. ويصلح الخدمات وDNS وجدار الحماية
  والمزود الأعلى؛ ويعيد تشغيل AdGuard بعد فشلين مع فترة تهدئة.
- **البريد الإلكتروني الخاص (`scripts/alert-email.ps1`)**: SMTP مع TLS وكلمة مرور
  DPAPI، ورسالة `.eml` محلية مع قائمة ACL خاصة وإعدادات خارج
  Git في `config/alert-email.json`. دون SMTP/مستلم لا يتم اختلاق أي حساب:
  تكون القناة جاهزة وتكون رسالة `.eml` المحلية هي وسيلة التسليم المتاحة.
- **التوثيق (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: التشغيل والحالة
  والإصلاحات وإعدادات SMTP والقيود ونموذج الخصوصية.

### تم التغيير

- **الجسر الاختياري 5336**: يطلبه المراقب و`fortress-health.ps1` والفحص 23 فقط
  إذا أعلنه `AdGuardHome.yaml` كمزود أعلى. ومع ملف التعريف الحالي
  (`127.0.0.1:5350`) لم يعد الجسر القديم المعطل يولد فشلاً
  أو يعيق التحقق من صحة AdGuard.
- **مهمة `AdGuardHome_Fortress_Analyzer`**: مسجلة كل دقيقة بصيغة S4U،
  ومخفية، بنسخة واحدة وحد زمني يبلغ خمس دقائق. وتتم إزالتها بواسطة
  أداة إلغاء التثبيت.
- **إصدار الحزمة**: `2.0.5`.

### تم الإصلاح

- **DNS لـ IPv4/IPv6 على جميع الواجهات**: يضبط كل من failsafe والمثبت و
  `repair-system.ps1` العنوان `127.0.0.1` على كل محول غير ارتدادي يملك عنوان IP،
  بما في ذلك Wi-Fi والمحولات الافتراضية وغير المتصلة. ويضيفون `::1` فقط إذا كانت مكدسة IPv6
  مفعلة؛ ومع `DisabledComponents=255` لا يتم المساس بـ IPv6 ولا يحدث
  أي تسريب عبر ذلك البروتوكول. كما تتم إزالة خوادم DNS لـ IPv6 من نوع `fec0:...` المتبقية على الواجهات
  المخفية.
- **تمديد الفحص 17**: يتطلب IPv4 `127.0.0.1` وIPv6 `::1` واستماع AdGuard
  على `::1:53` واستعلام IPv6 حقيقي. ولا تزال مجموعة الاختبارات تتألف من 23 فحصاً.

### التوثيق

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: النطاق وأوامر التحقق
  والقيود والتراجع عن تغيير DNS لكل واجهة.
- تحديث README ودليل استكشاف الأخطاء وإصلاحها ليشملا Wi-Fi وIPv6.

## [2.0.4] - 2026-11-28

التحقق الكامل من الحصن على Windows 11 وإصلاح الإخفاقات التي
حالت دون تحقيق 23/23.

### تمت الإضافة

- **التحقق الموثق (`docs/VERIFICACION-2026-11-28.md`)**: خط الأساس 20/23،
  الأسباب الجذرية، التغييرات، أدلة 23/23 النهائية والقيود المعروفة.
- **مسبار DNS متين في المجموعة**: تستخدم الاختبارات 4 و5 و6 و18
  `Test-FortressDnsQuery` مع مهلة صريحة ومنفذ وRCODE، بدلاً من
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **الإصلاح الموحد (`repair-system.ps1`)**: ACL، قواعد الإدخال 3000/9050، مهام S4U،
  التحصين، انتظار DNS النشط والبيان.
- **تشخيص DHCP (`test-dhcp-mode.ps1`)**: يقيس DHCP مع تعطيل القواعد
  مؤقتاً ويعيد دائماً `127.0.0.1`.
- **اختبارات مشددة**: الاختبارات 1/3 ترفض الارتباطات خارج loopback؛ الاختبار 2 يتطلب
  تأكيد `IsTor`؛ الاختبار 14 يتطلب failsafe نشطاً؛ الاختبار 16 يحذر إذا كانت
  البصمة مفقودة؛ الاختبار 19 يحذر إذا كان المراقب/الحارس معطلين؛ الاختبار 21 يحذر إذا كان
  `integrity-check.ps1` مفقوداً. وتُرجع المجموعة رمز خروج 1 عند أي FAILED/WARN؛
  كما يُرجع `repair-system.ps1` رمز خروج 1 إذا لم يكن DNS جاهزاً.

### تم التغيير

- **المراقب والحارس** يُسجلان بالمستخدم الحالي بصيغة S4U/Highest، وليس
  كـ SYSTEM، لأن `permcheck` الخاص بـ AdGuard يزيل SYSTEM من ACL.
- **`repair-system.ps1`** لا يغير DNS النظام إلا عند تمرير `-SetSystemDns`؛ في السابق،
  كان يثبته على `127.0.0.1` في كل تشغيل.
- **المثبت** ينسخ `fortress-health.ps1` و`fortress-doctor.ps1` و`dns-probe.js`
  و`set-adguard-upstreams.js`، ويسجل المراقب بالحساب الحالي.
- **الاختبار 17** يُرجع WARN إذا كان DNS تلقائياً: فذلك يمثل التفعيل النهائي
  المعلق، وليس فشلاً في الحصن.

### تم الإصلاح

- **نبض قلب قديم (الاختبار 13)**: قائمة ACL لـ `watchdog.heartbeat` ومهمة المراقب النشطة؛
  نبض قلب حديث خلال 10-22 ثانية.
- **رفض الوصول إلى `fortress.manifest.json` و`edition-hardening.report.json`
  (الاختبار 21)**: منح ACL قراءة لـ Users وإعادة توليد البيان (38 ملفاً).
- **NetBIOS المعلق (الاختبار 22)**: `network-hardening.state.json` مع صلاحية كتابة لـ
  Administrators؛ خروج `harden-network-protocols.ps1` بالرمز 0. يتطلب إعادة التشغيل لتحقيق
  الفعالية الكاملة.

### ملاحظات

- DNS التلقائي (DHCP) لا يستبين طالما كانت قواعد
  `AdGuard_Block_Outbound_DNS_UDP/TCP` نشطة (Program=Any،
  RemotePort=53)؛ الحالة الوظيفية هي `127.0.0.1` و`AdGuardHome_DNS_Failsafe`
  يبقيه هناك. ولا يجب تعطيلها دون خطة بديلة.
- أكد اختبار DHCP المتحكم فيه أن الموجه `192.168.0.1` يرفض استعلامات DNS
  حتى مع فتح جدار الحماية؛ ووافق المستخدم على حالة `127.0.0.1` النهائية.
- **إصدار الحزمة**: `2.0.4`.
- المجموعة النهائية: **23/23**. نُشرت على الفرع `main` من
  `github.com/jpscalero/adguardhome-tor-dns-fortress` مع التزام الإصدار 2.0.4.
  لم يتم إنشاء أي وسم (tag) أو إصدار (release) تلقائياً.

## [2.0.3] - 2026-11-26

رقعة أمنية: تغلق اكتشاف الأسماء وSMBv1، وهما المساران الكلاسيكيان
للتسميم وتمرير بيانات الاعتماد على الشبكات المحلية.

### تمت الإضافة

- **تحصين البروتوكولات المحلية (`scripts/harden-network-protocols.ps1`)**: يعطّل
  LLMNR (`EnableMulticast=0`)، وNetBIOS عبر TCP/IP على جميع المحولات
  (`NetbiosOptions=2`)، وWPAD (`AutoDetect=0` و`DisableWpad=1`) وSMBv1
  (الخادم والعميل `mrxsmb10`). يحفظ الحالة الأصلية في
  `network-hardening.state.json` ويتم التراجع عنه عبر `-Undo`؛ ويعرض `-DryRun`
  الحالة دون المساس بأي شيء.
- **تثبيت المبتدئين (`docs/INSTALACION-FACIL.md`)**: دليل خطوة بخطوة
  لشخص لم يستخدم GitHub أو PowerShell أو Tor من قبل، مع روابط التنزيل
  وتحذيرات SmartScreen واستكشاف الأخطاء الأساسية وإصلاحها.
- **مثبت النقر المزدوج (`INSTALAR.cmd`)**: يرفع صلاحياته ذاتياً، ويجهز
  المستخدم المنشأ في معالج AdGuard Home، ويولّد `config\.env`، وينزل
  Node المحمول إذا كان مفقوداً، ويطبق الإعدادات ويشغل الخدمات. وهو
  يتضمن `COMPROBAR.cmd` و`DESINSTALAR.cmd` للاستخدام اليومي.
- **فحص المجموعة 22**: يتحقق من LLMNR وWPAD وNetBIOS وSMBv1.
- **جسر DoH عبر Tor (`scripts/doh-tor-bridge.js`)**: يستمع لـ DNS على
  `127.0.0.1:5336` (UDP/TCP) ويرسله إلى Quad9 عبر DoH من خلال
  `127.0.0.1:9050`، مع التحقق من شهادة TLS وتمرير بت DO.
  ولم يعد AdGuard Home يفتح اتصالات DNS مباشرة إلى الإنترنت.
- **فحص المجموعة 23**: يتحقق من الجسر ومستمعيه ومن عدم وجود اتصالات
  مباشرة قائمة لدى AdGuard على المنافذ 53/443/853.

### تم التغيير

- **المثبت**: مفتاح تبديل جديد `-SkipNetworkHardening`؛ يتم تطبيق تحصين الشبكة
  بعد خصوصية المتصفح. ويصبح ملف تعريف DNS الافتراضي هو `tor` ويسجل مهمة
  `AdGuardHome_Fortress_DoHBridge` بتكرار كل 5 دقائق.
  والآن يتخطى `-SkipUnbound` Unbound فقط، وليس ملف تعريف DNS.
- **أداة إلغاء التثبيت**: تتراجع عن تحصين الشبكة وتحذف حالته مع
  `-RemoveData`.
- **مجموعة الاختبارات**: تنتقل من 21 إلى 23 فحصاً (22 للشبكة المحلية، و23 لجسر DoH/Tor
  والتسريبات المباشرة).
- **إصدار الحزمة**: `2.0.3`.

### تم الإصلاح

- **تسريب DNS عبر `http_proxy`**: يطبق AdGuard Home خيار `http_proxy` فقط على عميل
  HTTP الخاص به. ولا يدعم `dnsproxy` البروتوكول `socks5://` في المزودات العليا، لذا كانت استعلامات DoH
  تذهب مباشرة إلى Quad9/Cloudflare. الآن تشير ملفات التعريف `tor` و`speed` و
  `censorship` إلى الجسر المحلي `127.0.0.1:5336`؛ والجسر هو
  الطرف الوحيد الذي يتحدث مع `127.0.0.1:9050`. دون تراجع مباشر: إذا سقط الجسر،
  يفشل DNS بشكل مغلق. ولا يزال التحقق من DNSSEC يتم في Quad9 و`.onion` على المنفذ 5350.
- **خطأ `Resolve-DnsName -Port`**: لا يمتلك PowerShell 5.1 هذا المعامل. وتستخدم فحوصات
  Unbound (`setup-unbound.ps1`) والمجموعة الآن `nslookup -port=...`،
  الذي يميز أيضاً إجابة الخادم الحقيقية.

### ملاحظات الترحيل

- يرحّل التشغيل الأول فوق ملف `AdGuardHome.yaml` سابق كتلة DNS: فيحتفظ
  بالفلاتر والمستخدمين وبقية المفاتيح، وينشئ نسخة احتياطية ويتحقق عبر
  `--check-config`. وإذا لم يكن الجسر يستمع على 5336، فلن يتم تطبيق
  ملف التعريف.
- قد يتطلب كل من NetBIOS وSMBv1 إعادة تشغيل لاكتمال التغيير. يؤدي تعطيل
  SMBv1 إلى تعطل الأجهزة القديمة جداً (Windows XP/2003 وبعض أجهزة NAS): استخدم
  `harden-network-protocols.ps1 -Undo` للتراجع.

## [2.0.2] - 2026-11-25

إغلاق الدين التشغيلي للإصدار 2.0.1 والقفز إلى المرحلة 5: لم يعد الحصن
يعتمد على محلل جهة خارجية وأصبح يقاوم التلاعب المحلي بشكل أفضل.

### تمت الإضافة

- **محلل عودي خاص (`config/unbound.conf.template`،
  `scripts/setup-unbound.ps1`)**: يستمع Unbound فقط على `127.0.0.1:5335`،
  ويستبين من الجذر، ويتحقق من DNSSEC باستخدام مرساة ثقة RFC 5011 ولا يكتب
  أي سجل للاستعلامات. يتحقق المثبت من SHA256 لملف ZIP الرسمي ويسجل
  خدمة أو مهمة؛ ويزيله `-Undo`.
- **ملفات تعريف DNS (`scripts/apply-dns-profile.ps1`)**: `privacy` (عودي خاص)،
  `speed` (DoH متوازٍ عبر Tor) و`censorship` (DoH بمهل زمنية طويلة
  للشبكات المعادية). يعيد كتابة كتلة `FORTRESS-UPSTREAM` فقط، وينشئ
  نسخة احتياطية، ويتحقق عبر `--check-config` ويتراجع عند الفشل. متغير
  `DNS_PROFILE` جديد في `config/.env`.
- **طبقة منع التلاعب (`scripts/protect-fortress.ps1`)**: ACL للقراءة فقط لـ
  Users على النصوص/المشغلات ووصول حصري لـ SYSTEM/Administrators إلى
  `config` و`data` و`logs`؛ واسترداد تلقائي لـ AdGuardHome وtor وGoodbyeDPI
  وunbound؛ ومراقب بتكرار كل 5 دقائق؛ وقواعد إدخال لجدار الحماية للمنافذ
  3000 و9050 و9051 و5350 و5335.
- **حارس المراقب (`scripts/watchdog-guard.ps1`)**: يتحقق كل 10 دقائق من
  نبض القلب، ويعيد إنشاء مهمة المراقب إذا اختفت، ويشغل الخدمات،
  ويعيد تفعيل قواعد منع التسريب ويستعيد النصوص المعدلة.
- **سلامة SHA256 (`scripts/integrity-check.ps1`)**: بيان ونسخة أساسية
  من النصوص والملف الثنائي؛ مع `-Create` و`-Verify` و`-Restore`. تفشل المجموعة إذا تغيرت
  بصمة.
- **خصوصية المتصفح (`scripts/harden-browser-privacy.ps1`)**: Firefox مع
  `privacy.resistFingerprinting` (المنطقة الزمنية UTC، اللغة en-US)، وعزل ملفات تعريف الارتباط
  وتعطيل WebRTC؛ وChrome/Edge دون ملفات تعريف ارتباط الطرف الثالث، ودون
  WebRTC مباشر ومع تعطيل DoH. قابل للعكس عبر `-Undo`.
- **مجموعة من 21 فحصاً**: الملف العودي، والمهام المعززة، وACL واسترداد
  الخدمات، والسلامة وقواعد الإدخال.
- **CI للحزم**: مهمة تقارن `git archive` مع `git ls-files` بحيث لا يمكن
  أبداً نشر ملف ZIP غير مكتمل مرة أخرى.

### تم التغيير

- **الإصدار (`release.yml`)**: يتطلب `workflow_dispatch` وسماً موجوداً `vX.Y.Z`،
  ويجلب النسخة بدقة، ويرفض الفروع، ويحسب العنوان
  `# Fortress DNS <tag>` ويتحقق من محتوى ZIP قبل النشر.
- **المثبت**: مفاتيح تبديل جديدة `-Profile` و`-SkipUnbound` و`-SkipProtection` و
  `-SkipBrowserPrivacy`؛ يُسجل المراقب مع التكرار ويُضاف
  الحارس إلى النشر.
- **أداة إلغاء التثبيت**: تتراجع عن الحماية وخصوصية المتصفح وUnbound، وتحذف
  قواعد الإدخال الجديدة.
- **إصدار الحزمة**: `2.0.2`.

### تم الإصلاح

- **دين إصدار 2.0.1**: لم يعد بإمكان الإصدار اليدوي حزم الفرع `main`
  أو وراثة عنوان الإصدار السابق؛ يتم توليد المتن من
  `docs/RELEASE-NOTES.md` مع الوسم الحقيقي.

### ملاحظات الترحيل

- لم تتم إزالة أي شيء. لا يزال ملف التعريف الافتراضي هو `speed`؛ للتبديل إلى
  الوضع العودي: `scripts\setup-unbound.ps1 -PackagePath <zip>` ثم
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- يجب حذف الإصدار `v2.0.0` يدوياً على GitHub
  (`gh release delete v2.0.0`)؛ فهو يتطلب صلاحيات المستودع ولا يتم
  أتمتته من سير العمل.


- **تجهيز بيانات الاعتماد (`scripts/preparar-config-inicial.ps1`)**: يأخذ
  تجزئة bcrypt التي ينشئها معالج AdGuard Home ويحقنها في القالب
  المحصن، دون مطالبة المستخدم بتعديل YAML أو توليد التجزئات.
- **الخدمات التلقائية (`scripts/instalar-servicios.ps1`)**: يسجل ويشغل
  AdGuard Home وTor، وGoodbyeDPI إذا كان متاحاً. إذا كان GoodbyeDPI مفقوداً،
  فيحذر ويتابع.
- **ملفات التعريف حسب إصدار Windows (`scripts/windows-edition.ps1`)**: يكتشف Home
  وPro وPro for Workstations وPro Education وEducation وEnterprise وLTSC وIoT و
  Server؛ ويعين مستوى ويقرر وحدات التحصين التي سيتم تطبيقها.
- **التحصين حسب الإصدار (`scripts/apply-edition-hardening.ps1`)**: يطبق
  تسجيل جدار الحماية وتسجيل عميل DNS وتدقيق Defender (ASR/NP/CFA) على Pro أو
  أعلى؛ ويفحص AppLocker وApp Control وCredential Guard وBitLocker و
  Hyper-V/Sandbox وApplication Guard دون تفعيلها؛ ويولّد
  `edition-hardening.report.json` ويحفظ الحالة القابلة للعكس في
  `edition-hardening.state.json`. يدعم `-DryRun` و`-Undo` و`-Edition`.
- **توثيق الإصدارات (`docs/EDICIONES-WINDOWS.md`)**: مصفوفة كاملة حسب الإصدار،
  وشرح لـ Ethernet والحالات الخاصة (IPv6 فقط، بوابات الاعتراض captive portals، VPN،
  المحولات الافتراضية).

### تم التغيير

- **`install_fortress.ps1`**: مفاتيح تبديل جديدة `-EditionProfile` و`-SkipEditionHardening`؛
  يعرض المثبت ملف التعريف المكتشف، وينسخ نصوص الإصدارات
  ويطبق التحصين المقابل بعد DoH للمتصفحات.
- **`install_fortress.ps1`**: مفتاح تبديل جديد `-SkipDiagnostics` بحيث يشغل المثبت السهل
  الفحص النهائي بعد بدء الخدمات، بدلاً من قبله.
- **مجموعة التشخيص (`scripts/test_fortress.ps1`)**: يعرض ملف تعريف Windows
  وملخص تحصين الإصدار دون تغيير الفحوصات الحالية؛ ويضيف الفحص
  17، الذي يتحقق من أن DNS لـ IPv4 الحقيقي في Windows يشير إلى `127.0.0.1` على
  المحولات الفعلية النشطة.
- **أداة إلغاء التثبيت (`scripts/uninstall_fortress.ps1`)**: تتراجع عن تحصين الإصدار
  باستخدام `apply-edition-hardening.ps1 -Undo` قبل حذف البيانات.

### تم الإصلاح

- **تسرب الوحدات عند فرض ملف تعريف إصدار**: كان `-Edition Enterprise` على جهاز Pro
  يفعل تقرير Enterprise، وعلى Home كان يمكنه تفعيل تسجيل جدار الحماية
  وتسجيل عميل DNS ونفس ذلك التقرير، لأن تلك الوحدات كانت تعلن
  `Available = $true` وتنظر فقط إلى المستوى المطلوب. الآن يقتطع الإصدار الحقيقي
  دائماً ملف التعريف المطلوب (`Tier` لا يتجاوز أبداً `DetectedTier`) وتتحقق كل
  وحدة أيضاً من المستوى المكتشف، بحيث لا يشغل جهاز Home شيئاً من Pro، ولا Pro
  شيئاً من Education ولا يشغل أي منهما تقرير Enterprise. ويظهر ملف التعريف المفروض
  فوق الإصدار بصيغة `(forced, limited to …)` مع تحذير مرئي.
- **تشوه علامات التشكيل والرموز في وحدة التحكم**: كان Windows PowerShell 5.1 يكتب
  بصفحة ترميز OEM وكانت المجموعة تعرض `T?nel` و`Resoluci?n` و`???` في
  الترويسة. يضبط المساعد الجديد `scripts/console-utf8.ps1` إخراج UTF-8 للعملية
  ويتم تحميله من كل نص برمجي، لذا يعرض `COMPROBAR.cmd` والتشغيلات المباشرة الآن
  علامات التشكيل والدرع بشكل صحيح، دون المساس بإعدادات النظام.
- **فحص المسؤول في ملفات `.cmd`**: يُستخدم `fltmc filters` بدلاً من
  `net session` غير الموثوق على Windows Home.
- **UTF-8 BOM في نصوص PowerShell**: تمت إضافة الترويسة إلى النصوص البرمجية الخمسة
  التي كانت تفتقر إليها، ويتحقق CI الآن منها في كل تشغيل.
- **DoH في Firefox (`harden-browser-doh.ps1`)**: يُكتب `policies.json` دون
  BOM، وتُحفظ نسخة `.fortress-bak` قبل تعديله ويستعيد `-Undo` تلك
  النسخة أو يحذف `DNSOverHTTPS` فقط، دون حذف السياسات الأخرى.
- **الخدمات (`instalar-servicios.ps1`)**: يُثبت AdGuard Home من مجلده الخاص
  ولم يعد النص البرمجي يفشل إذا كان Tor أو AdGuard أو GoodbyeDPI قيد التشغيل بالفعل؛
  ويمكن تكراره بأمان.
- **التوثيق**: يعكس نموذج المخرجات في README الفحوصات الـ 16 الحقيقية، ويتطابق
  وصف المحلل مع القالب ويتم توثيق تحذير الطُعم كـ
  `WARNING`، وليس كـ `FAILED`.

## [2.0.1] - 2026-11-24

### تم الإصلاح

- **حزمة إصدار غير مكتملة**: كان سير العمل ينسخ المجلدات من قائمة يدوية و
  خرج ملف ZIP للإصدار 2.0.0 دون `docker/` أو `.github/` (50 مدخلاً من أصل 62). وهو
  يستخدم الآن `git archive`، الذي يحزم الملفات الخاضعة لإدارة الإصدارات بالضبط ولا يمكنه
  نسيان أي شيء.

## [2.0.0] - 2026-11-24

ترسيخ الإصلاحات المثبتة في الإنتاج وتحسينات الخصوصية
المعلقة. لا تتم إزالة أي شيء: كل ما في 1.0.0 لا يزال يعمل.

### تمت الإضافة

- **شبكة Failsafe (`scripts/failsafe-dns.ps1`)**: فحص كل دقيقتين مع
  مسبار TCP إلى المنفذ 53. يستعيد `127.0.0.1` وقواعد منع التسريب إذا استجاب AdGuard،
  وينتقل إلى وضع الطوارئ (DNS عام وتعطيل القواعد) إذا لم يستجب.
  لا يتجاوز أبداً أي DNS غريب عن الحصن ويدعم `-DryRun` و`-Trace`
  و`-Restore`.
- **تحصين الأسرار (`scripts/harden-env-acl.ps1`)**: يزيل الوراثة من
  `config/.env`، ويترك فقط SYSTEM وAdministrators والمالك، ويحفظ
  ACL الأصلي للتراجع عبر `-Restore`.
- **Node محمول موثق (`scripts/bootstrap-node-portable.ps1`)**: ينزل
  ملف ZIP الرسمي، ويفحص SHA256 مقابل `SHASUMS256.txt` ويضعه في
  `<fortress>\node` دون المساس بالسجل (يتجنب خطأ MSI 1603).
- **مشغلات متينة**: تحل ملفات `launchers/start_ai_guard.cmd` و`start_decoy.cmd`
  و`ocultar_guardia.vbs` و`ocultar_decoy.vbs` المسارات و`node.exe` المحمول،
  أيضاً عندما يشغلها المراقب بصلاحية SYSTEM.
- **تعطيل DoH في المتصفح (`scripts/harden-browser-doh.ps1`)**: سياسات Chrome وEdge و
  Firefox بحيث لا تتجاوز AdGuard Home، مع `-Undo`.
- **`AI_MODE` في الحارس**: `off` و`local` (Ollama) و`aggregate` (تجزئة مملحة،
  الافتراضي) و`full`. في وضع `aggregate` لا يغادر النطاق الجهاز أبداً.
- **قواعد موسعة لمنع التسريب**: حظر صادر للمنفذ 853/TCP (DoT) و5353/UDP
  (mDNS)، بالإضافة إلى 53/UDP و53/TCP.
- **مجموعة من 16 فحصاً**: قائمة ACL لملف `.env`، وقواعد 853/mDNS، وحداثة نبض القلب، ومهمة failsafe،
  وسياسات DoH وسلامة الملفات الثنائية.
- **أداة إلغاء التثبيت (`scripts/uninstall_fortress.ps1`)**: تتراجع عن المهام والقواعد وDNS
  والسياسات وACL، مع `-DryRun` وخيار `-RemoveData`.
- **اختبارات وحدة دون شبكة (`tests/*.test.js`)**: الإنتروبيا والنطاق الجذري والإشارات الدورية (beaconing)
  والتنقيح والاستدلالات المحلية باستخدام `node --test`.
- **CI حقيقي**: سير عمل PowerShell (الصياغة + PSScriptAnalyzer)، وNode (الصياغة +
  الاختبارات)، وثوابت الإعداد، وgitleaks، وactionlint وmarkdownlint. وإصدار تلقائي
  حسب الوسم مع `SHA256SUMS`.
- **القوالب**: قوالب البلاغات والتحسينات، وقالب PR، و`CODEOWNERS`،
  و`dependabot.yml`، وملف `NOTICE` للجهات الخارجية و`docs/LIMITS.md`.
- **ملف تعريف Docker/Linux** في `docker/` (AdGuard Home + Tor) و`docs/LINUX.md`.

### تم التغيير

- **مراقب دون حلقات إعادة تشغيل**: يتحقق من بيانات الاعتماد و`AI_MODE` قبل
  تشغيل الحارس، ويكتشف المشغلات قيد التشغيل ويطبق فترة تهدئة مدتها 5 دقائق.
  كما يزيل تسرب عمليات `wscript` المرصود في الإنتاج (188
  عملية).
- **`install_fortress.ps1`**: مفاتيح `-DryRun` و`-SkipEnvAcl` و`-SkipBrowserDoh`، ونسخ
  النصوص الجديدة، وتسجيل مهمة failsafe وACL لملف `.env` في نهاية
  التثبيت.
- **`torrc.template`**: خيار `IsolateSOCKSAuth` على `SocksPort` و`ClientUseIPv6 0`
  لتجنب انقطاعات الدوائر الصامتة.
- **المجموعة**: من 10 إلى 16 فحصاً وترويسة محدثة.

### تم الإصلاح

- **تسرب قراءة الأسرار**: تضمنت ACL الموروثة لملف `config/.env` معرف أمان لحاوية تطبيقات
  (`S-1-15-3-...`) وسمحت للتطبيقات المحزومة بقراءة مفتاح
  Gemini وكلمة مرور اللوحة.
- **الحارس دون بيانات اعتماد**: لم يعد يُعاد تشغيله في حلقة لا نهائية؛
  يحذر مرة واحدة وينتظر خمس دقائق.
- **`AI_MODE=aggregate` دون مفتاح**: يتراجع إلى الاستدلالات المحلية بدلاً من
  الفشل.

## [1.0.0] - 2026-09-30

### تمت الإضافة
- **نفق Tor SOCKS5 لكل مزود أعلى (`AdGuardHome.template.yaml`)**: توجيه صارم لجميع طلبات DNS العليا إلى وكيل SOCKS5 المحلي الخاص بـ Tor (`[https://...] socks5://127.0.0.1:9050`)، مما يضمن أن محللات DoH لا تلاحظ أبداً عنوان IP المصدر الحقيقي.
- **توسيع مجموعة التشخيص إلى 10 اختبارات (`scripts/test_fortress.ps1`)**: التحقق الآلي من المنفذ 53 UDP، ووكيل Tor SOCKS5 (9050)، وDNS الأصلي لـ Tor (5350)، والاستبانة المحلية، وتعيين IP الافتراضي لنطاقات `.onion`، وحظر القياس عن بُعد/DGA، ومشغل GoodbyeDPI، وحارس الذكاء الاصطناعي، ومولد الطُعم وحالة SharedAccess.
- **نبض القلب والمرونة في المراقب (`scripts/watchdog.ps1`)**: حلقة مركزية محمية ضد الاستثناءات غير المعالجة مع ملف `watchdog.heartbeat` لتدقيق الدورات الفائتة ودعم تدوير دوائر Tor (`SIGNAL NEWNYM` على المنفذ 9051 عبر `TOR_CONTROL_PASSWORD`).
- **التحقق الأولي والمجموعة المختلطة في الطُعوم (`scripts/decoy_dns.js`)**: فحص اتصال أولي مقابل `127.0.0.1` مع تراجع أسي وتنويع حركة المرور بمجموعة مختلطة (70% حركة ويب أكاديمية / 30% شائعة) للتخفيف من أثر البصمة.
- **سياسات المستودع**: إضافة `SECURITY.md` مع إجراء للإفصاح المسؤول و`CONTRIBUTING.md` مع معايير الترميز UTF-8 with BOM وstdlib لـ TypeScript/JavaScript.
- **توثيق القابلية للعكس**: قسم جديد في `docs/WINDOWS_PORT_53_FIX.md` يفصل خطوات استعادة إعدادات Windows الأصلية وخدمة `SharedAccess`.

### تم التغيير
- **التمرير المحمول للمعاملات (`tools/*.js` و`launchers/*.vbs`)**: استبدال مسارات `C:\AdGuardHome` المضمنة بـ `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` وحل المسارات ديناميكياً عبر `FileSystemObject` في جميع مشغلات VBScript الصامتة.
- **تحسين Tor (`config/torrc.template`)**: ضبط `MaxCircuitDirtiness 1800` (30 دقيقة لتجنب التبديل المفرط للدوائر)، وتفعيل `ControlPort 127.0.0.1:9051`، وتعليمات تشفير `HashedControlPassword`، وإعداد جسور مكافحة الرقابة (`UseBridges`) وتوثيق كل توجيه.
- **بيانات الحزمة الوصفية (`package.json`)**: تعريف `"engines": { "node": ">=18" }`، ونصوص الفحص، وتحذير `postinstall` إعلامي، وروابط المستودع والأخطاء والصفحة الرئيسية.
- **التحكيم الآمن للمنفذ 53 (`scripts/watchdog.ps1`)**: قائمة سماح للعمليات المصرح بها (`dnscache`، `svchost`، `wslhost`، `wslrelay`، `AdGuardHome`) لتجنب الإنهاء العرضي لخدمات نظام التشغيل الأساسية.
- **عميل HTTP متين (`scripts/ai_dns_guard.js`)**: وكلاء HTTP/HTTPS مخصصون (`keepAlive: false`، `maxSockets: 4`)، وتدمير قسري للمقابس عند إجهاض الاتصال أو انتهاء المهلة، والتقاط إشارات `SIGINT`/`SIGTERM` للإغلاق المنظم.

### تم الإصلاح
- **ترميز UTF-8 with BOM في نصوص PowerShell**: تحويل `install_fortress.ps1` و`watchdog.ps1` و`test_fortress.ps1` إلى UTF-8 with BOM (`0xEF, 0xBB, 0xBF`)، مما يصلح خطأ الصياغة المعيق على Windows PowerShell 5.1.
- **إزالة تعديل `ServiceDll` المدمر**: تمت إزالة تعديل `ServiceDll = ipnathlp.dll.disabled` من المثبت، واعتماد الحل النظيف القائم على `IcsDnsEnabled=0` وإزالة المشغلات دون الإضرار بمكونات النظام.
- **معالجة `.env`**: تحسين محلل التعبيرات النمطية لمتغيرات البيئة لتخطي التعليقات وتنظيف علامات الاقتباس في القيم.

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
