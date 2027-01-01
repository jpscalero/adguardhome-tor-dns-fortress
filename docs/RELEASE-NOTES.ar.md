# قلعة DNS-نسخة

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> هذا الملف يغذي جسد الإفراج`body_path` في الساعة
> `.github/workflows/release.yml`). **بدون رفات** عدد النسخ:
> s حسابات تدفق العمل `# Fortaleza DNS <tag>` ويضعها في وقت سابق، لذلك الإفراج
> جديد لا يرث رقم السابق

القاعدة `2.2.2` → `2.3.0` تطورت في **`3.0.0`** إلى منصة موحدة لـ **خصوصية DNS، وتجاوز الرقابة، والذكاء الاصطناعي/XDR المحلي بنسبة 100%، ونظام كشف التسلل المحيطي NIDS**: يقوم `INSTALAR-TODO.cmd` بتنزيل AdGuard Home وTor وGoodbyeDPI مع التحقق من SHA-256 + Authenticode، ويُعدّ لوحة التحكم عبر API دون كشف كلمات المرور في CLI، ويدمج Snort IDS (76 قاعدة) ومنصة Fortress XDR المحلية v4.5.2.

> يشمل هذا الإصدار Tor 16.0.4 وSnort 2.9.x (مراجعة).

## 3.0.0 — حصن DNS + Fortress XDR المحلي v4.5.2 + Snort 76 قاعدة + CI CodeQL v4

- **Fortress XDR المحلي v4.5.2 (`fortress-xdr/`):** محرك XDR عبر الحلقة المحلية (`127.0.0.1:18443`، رمز Bearer 256 بت) مع 4 نماذج ONNX (`dga_cnn`، `tunnel_lgbm`، `pe_lgbm`، `behavior_iforest`)، وتحقق SHA-256 fail-closed، و400 قاعدة Sigma، ومحرك YARA كسول (TTL 120 ثانية)، وقارئ **Sysmon أصيل عبر `wevtapi.dll`**، و**بث JA4 (`tshark`)**، وكاشف **تجاوز DNS** (Sysmon 3 مقابل 22 + ذاكرة `Dnscache`)، و**فحص Memscan RWX** المتوافق مع HVCI، و**مخطط زمني** مقاوم للإنذارات الكاذبة، و**نموذج LLM 8B عند الطلب** (`Foundation-Sec-8B` + محامي الشيطان) مع تنظيف العمليات اليتيمة و**0 MiB VRAM في الخمول**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 إشارة محلية (`ai_dns_features.js`)، وخط أساس (`ai_dns_baseline.js`)، وقائمة بيضاء (`ai_dns_feedback.js`)، وأداة فرز (`ai-fortress-triage.ps1`)، وجسر نحو Fortress XDR بخصوصية HMAC افتراضيًا.
- **توسيع Snort IDS إلى 76 قاعدة (`SID 1000001`–`1000133`):** إضافة 20 قاعدة ASCII مُتحققة عبر `snort -T` (تجاوز DoH عبر TCP/UDP/SNI، أنفاق DNS، تسريب `.onion`، خوادم C2 مثل Cobalt Strike/Sliver/IRC، الحركة الجانبية WinRM/WMI/SMB/Kerberos، أدوات LOLBins مثل CertUtil/BITS/HTA/DLL/MSI، واندفاعات NTP) مع مرشحات `event_filter` في `threshold.append`.
- **تحصين ACL والمرونة:** إزالة معرّفات SID الصريحة المتبقية (`S-1-5-21-...`) في `Grant-Acl` و`Set-FortressPathAcl`، وWatchdog v3.1 المتدرج، والتدوير التفاعلي في `doh-tor-bridge.js`.
- **الجودة وCI والتوثيق:** **174 اختبارًا** (`140` حارس + `11` ذكاء اصطناعي + `3` مشرف + `20` اختبار pytest لـ XDR)، وCI 7/7 على Windows + Ubuntu، و**CodeQL v4 (JavaScript + Python)**، وتوثيق محدّث بـ 12 لغة، وويكي v3.0.0 كامل، و**28 تذكرة RFC (`#6`–`#33`)** ضمن 5 معالم (`v3.1` → `v5.0`).

## 2.3.0 — التدقيق الشامل 3–4k: إصدار مُجمّع

- **الملخص**: يجمع الإصدار 2.3.0 المراحل 3 و4 و4b–4k من التدقيق الشامل (أكثر من 12 commit) وينشر الإصلاحات F-01..F-31: خصوصية fail-closed، أذونات حسب النطاقات، تزامن بأقفال عامة، Snort مُحصّن، DoH على IPv6 في nftables، نشر مُتحقق، ووثائق بـ 12 لغة.
- **الأخطاء المُصلحة (مجمّعة)**: الأمن والخصوصية (بدون تراجع صامت، تحقق HTTP 2xx، تنقية وعزل SOCKS)؛ failsafe والأقفال (fail-closed، mutex عامة، watchdog ومحلل منفصلان)؛ ACL والنشر (ACL صارمة، `$LASTEXITCODE`، نسخ `verify_snort.ps1` و`uninstall_fortress.ps1` بواسطة `install_fortress.ps1` و`setup-snort.ps1`)؛ Snort (threshold، mutex، قواعد مضبوطة والإنذار الكاذب `2147946720` يُتجاهل فقط مع تشغيل watcher)؛ الجودة (CI، PSSA بدون عوائق، i18n ضد القوالب والمدققات).
- **تغييرات السلوك المهمة**: failsafe افتراضيًا fail-closed (`FAILSAFE_ALLOW_FAILOPEN=1` للطوارئ)؛ ACL الخاصة بـ `C:\Snort` حسب النطاقات؛ أقفال `Global\` بدون `Users`؛ يحظر `nftables-fortress.sh` DoH على IPv6 في 443 TCP/UDP؛ النشر ينسخ `verify_snort.ps1` و`uninstall_fortress.ps1`؛ PSScriptAnalyzer بدون عوائق.
- **ملاحظات الترقية**: يحتفظ المضيف بالإصدار 2.2.10 من `integrity-check.ps1` والسكربتات المنشورة؛ النشر التالي يزامن 2.3.0 ويعيد توليد البيان. ملفات جديدة: `config/public_suffix_list.dat` و`verify_snort.ps1` المنشور. لا تزال مؤجلة: F-25 (ملخصات Docker)، F-26 (المخاطر الكامنة)، F-36 (التنظيف) و4k-mini-3 (4 ملاحظات ثانوية).

## 2.2.10 إغلاق مراجعة الحسابات: كلمة سر للفريق، خط سير مؤقت وترجمة كاملة

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` already writes the actual password (`$panelSecret`), clears the memory and only writes after a verified `icacls` if the ACL fails, clear the file and abort.
- **`snort-notify.ps1`**: `.curlcfg` ACL with actual SIDs (`S-1-5-32-544` instead of nonexistent `S-1-5-32-519`), created empty, armoured and verified with `$LASTEXITCODE` before writing credentials `notify.env` as well.
- **`lint:ps`**: ويستثنى من ذلك `.git`, `node_modules` and `dist` CI aligns parseus, BOM and PSSA with the same filter.
- **`test_fortress.ps1`**: الوقف النهائي لعمليات الإعدام التفاعلية وبرامتر `-Pause`.
- **i18N real**: وتُجمّع شركة `check-i18n.py` ملخصات وتتطلّب التكافؤ بين الأقسام والطول والصيغة.:: ترجمة 12 أسرة ترجمة كاملة إلى 12 لغة وإكمال ويكي إلى 12 لغة.
- **العملية**: Hashes SHA-256 100% similar between re and `C:\Snort` (`.gitattributes`- CRLF Rejected and documented `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 signed documented against fat v1.0.0 Regrown manifesto.

## 2.2.10 مراجعة الحسابات الكاملة: عدم وجود خصوصية، وعدم التحقق من هوية المحارم، و 12 لغة

- **Snort notify failed - closed**مع نشاط (تور) لا يوجد تخلف صامت `https-direct` فقط مع `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`العودة `--max-time 8`"الجوائز الدوارة" `[WARN]` دائماً ما يرسم
- **خاضعة للرقابة** Installer: SHA-256 set for AdGuard Home 0,01-0,61-4 GoodbyeDPI 0.2.2 Mandatory Authenticode من `AdGuardHome.exe`موقعة على الفشل السماوي بالرمز 1
- **Secrets outside the** CLI: Electronic file passwords with exclusive and destroyed ACL at `finally` immediate restrictive ACL at `PANEL-CREDENCIALES.txt` and `.env`.
- **Failsafe tolerant**: إجراء فحص فعلي لدائرة الأمن العام بستة.5 فترة زمنية، واستعادة المحاولات، وفحص الخدمات، قبل فتح قواعد مكافحة الهروب.
- **Snort unified**: 55 نظاما مطبقا، NSSM و `snort-notify.log` تناوب الدفاتر، كلب مراقبة الطينكس `Snort_Health`, `verify_snort.ps1` و `snort-manager.ps1` تمت مواءمتها `snort-fortress` v1.1.1.g.
- **Quality**: CI with universal BOM, PSSA blocking, version check, links and i18N 21 documentary families in 12 languages and updated Wiki.

## 2.2.9 - `test_fortress.ps1` ترتفع وتتوقف عن ارتكاب أخطاء كاذبة

- **الاختبار`scripts/test_fortress.ps1`)**: إذا ركض بدون إذن مدير، تحقق من الدور (`WindowsPrincipal.IsInRole`ويعاد إطلاقه إلى نافذة عالية مع شركة UAC (UAC)`Start-Process -Verb RunAs`, `-NoExit` للحفاظ على الناتج - إذا أُلغيت الموافقة المسبقة عن علم، يرجى الإشارة إلى استخدام `COMPROBAR.cmd` أو PowerShell من قبل `C:\AdGuardHome`"الـ "أي سي إل" أثار "مُقابلة مُحقة و أخطاء خاطئة عند الشيكات 14 و 16 و 20 و 21 و 23 (21 و 28) حتى لو كانت المعدات بخير
- **check 16 safe**: Use `$env:FORTRESS_DIR` (by default `C:\AdGuardHome`) and `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` to avoid abortion by permission.
- **Audit and Changelog**: عثر على H8 في `AUDITORIA.md` / `AUDITORIA.en.md` والتصويب الموثق في `CHANGELOG.md` / `CHANGELOG.en.md`.
- **check**: `test_fortress.ps1`**28 / 28**high, `integrity-check.ps1 -Verify`**49 changed** and manifold and base copies regenerated with `integrity-check.ps1 -Create` CI and CodeQL in green.

## 2.2.8 - مدير أقوى وأكثر اكتمالا

-  **55 قاعدة محلية `config/local.rules`, `extras/snort/local.rules`)**: 23 قاعدة جديدة `SID 1000090` – `1000112`  بالنسبة للقوة الإجمالية لمحطة SSH/ RDP، المسح الضوئي والفيضانات التي تقوم بها شركة ICMP، الوصول عن بعد من خارج الشبكة المحلية، الهاتف/FTP//SMB/ RDP/VNC/SDP إلى شبكة الإنترنت، الموانئ الخلفية/C2 (`1337, 4444, 4445, 6667, 31337` (أ) تسلل كبير من طراز ICMP, user-agents (ICMP) `curl`, `wget`, PowerShell, `python-requests`, `Go-http-client` والتحميلات `.exe` / `.ps1` / `.bat` من قبل شركة HTTP.
- **Less Faked Positive**: `HOME_NET` includes local multicast `224.0.0.0/4` and LAN SSDP / UPnP (`239.255.255.250:1900`) stop marking `1000100`. مرشحات جديدة من طراز `event_filter` لجميع DIIs.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: (12) قائمة خيارات (الحالة والإنذارات والقواعد والتفتيش من جانب شركة SID، والتشكيل، والتحقق، والخدمة، والتناوب، والإخطارات الصادرة عن شركة ntfy، والنـزاهة، والتقرير الكامل، والمهام، والمساعدة المفصلة) والأسلوب المباشر `-Opcion N`.

## 2.2.7 رصد الشخير بقواعد التنقيح 3

- **`verify_snort.ps1`**: Test RDP onto `$LOCAL_IP:3389` at Loopback (`SID 1000040`), send `Host: wpad` for `SID 1000071` and check `SID 1000072` (`/wpad.dat` at `http_uri`).
- **Unified rules (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 rules at ASCII with `$GATEWAY_IP` instead of the fixed router IP.

## 2.2.6 - DNS without cuts when Tor fails

- **عدم الأمن مع المسبار الفعلي لدائرة الأمن الوطني (DNS)`scripts/failsafe-dns.ps1`)**تحقق من ذلك AdGuard Home لا يفتح المرفأ 53 فقط ولكن أيضا يحل الأسماء الحقيقية `127.0.0.1`- إذا أُجيب ولكن لم يحل DoH / جسر تور، نمط الطوارئ المفعَّل بالأجهزة العمومية (DNS)`1.1.1.1` / `1.0.0.1`وتعطل قواعد منع الحمل `127.0.0.1` وحدك ويعيد تفعيل القواعد
- **Watchdog Restarts Tor if its output fails (`scripts/watchdog.ps1`)**: وبعد مراجعتين للحسابات أعقبهما خروج تور (حتى إذا كان الميناء 9050 لا يزال مفتوحا)، أعيد تشغيل خدمة `tor` مع الانتظار لمدة 5 دقائق بين إعادة الشحن.

## 2.2.5 - التركيب في خطوة للمبتدئين

- **A single double power (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: ويدير أحد الرماة مع شركة UAC 8 خطوات، ويحمّل شركة AdGuard Home و Tor Expert Bundy و GoodbyeDPI من صفحاتها الرسمية، ويطبق القلعة، ويثبت الخدمات ويتحقق من النتيجة. الشخير اختياري وهي تتسائل في النهاية إذا كان مفقوداً، أظهر الدليل ولا تخطئ
- **Automatic components and credentials (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: idempotent download and extraction of components (`-SoloLista`, `-Force`) and user creation and panel password by `/control/install/configure`, without browser.
- **كلمة سر خارج** سجلات: `instalar-todo.log` لم يعد يحتوي على كلمة سر الفريق بل يبقى فقط `C:\AdGuardHome\PANEL-CREDENCIALES.txt` و `config\.env`.
- **`LEEME-PRIMERO.txt`** with 4 installation steps and `scripts/instalar-snort-opcional.ps1` with `extras/snort/`.

## 2.2.4 شخير 2.9x Win64 IDS native to Windows 11

-  **النشر والقواعد الموازية `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**:: الكشف السلبي عن الأمراض المنقولة بالاتصال الحاسوبي المباشر Npcap التعايش مع `WinDivert` (GoodbyeDPI مع 27 قاعدة (د) `SID 1000001` – `1000081`  فيما يتعلق بالمجالات الخاضعة للرصد، لجنة التفاوض الحكومية الدولية، نماب (SYN / FIN / XMas / NUL / حمولة) SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS و WPAD.
- **الصمود والإخطارات والتشغيل`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` الخدمة `ntfy` معلومات مع DPAPI شفرة تستخدم تور SOCKS5 مع *الحد من المعدل* و تهدئة IP `alert.ids` التناوب، جناح واحد، وإعادة التحويل الكامل.

## 2.2.3 - AdGuard Home v1.0.2 والتحقق من مهمة Failsafe دون إشعار زائف

- **مسؤول بوتستراب AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: التنزيل أو التحديث تلقائيا `AdGuardHome.exe` إلى `v1.0.0` عن طريق التحقق من مسؤوله SHA-256 (مع التجدد والإعادة) `--check-config` بدون لمس `AdGuardHome.yaml` و `.env`و تحديث صورة (دوكر) `adguard/adguardhome:v1.0.0`.
- **الحساب 14`AdGuardHome_Fortress_Failsafe`)** التصويب: إضافة `-AtStartup` + `-RepetitionDuration` الزناد، الحرائق التي تجري أولا أثناء التركيب والإدارة `267011` (`SCHED_S_TASK_HAS_NOT_RUN`في `scripts/test_fortress.ps1` to achieve `28/28` في التركيب الأول

## 2.2.2- التصويب العام للحشرات وخريطة الطريق 5.0.0

- **Profile `privacy` nonconflict firewall operation**: Automatic profile setting in Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) and support `--unbound-uid` in Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-reeling and `deny-any: yes` rules at Unbound, `NumEntryGuards 1` and `MaxCircuitDirtiness 600` at Tor and anti-DoH / WebRTC policies for**Brave** with Chrome / Edge / Firefox.
- **Sentinel AI and** Seer: وتحتفظ شركة `data/checked_domains.json` بعجلات HMAC مع طولها 24 ساعة من طراز TTL (مع نطاقات واضحة)، والحجر المؤقت (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`)، وشركة `scripts/audit-filter-lists.ps1` و`decoy_dns.js` مع شركة `crypto.randomInt`.
- **مطلقون ودوكر**: Rejected `PATH` البحث الأعمى `.cmd` / `.vbs` حاويات القاذورات مع `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` و `adguard/adguardhome:v0.107.80`.
- **Documentation and Roadmap**: Unified Spanish `SECURITY.md`, `.gitattributes`, GitHubs Wiki with no `ipnathlp.dll.disabled` and new [ROADMAP-5.0.0.md](ROADMAP-5.0.0.ar.md) to replace old Roadmaps.

## 2.2.1 - Cryptographic coating, DoH / خصوصية البضائع وسلسلة الإمداد

- **الجسر DoH / Tor (`scripts/doh-tor-bridge.js`)**: بدون `User-Agent` أيها الرئيس
*EDNS0 paving* in 128 bytes blocks (`--padding-block`, RFC 8467) and
RFC 1929 التناوب الدوري`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * * `ControlPort 9051` محمية`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1` *: `CookieAuthentication 1` by default with support
البسكويت الآلي/كلمة السر باستخدام `Get-FortressTorAuthCommand`.
- * حصار مضاد للمركبات DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh` *: `853/UDP` and
`443` TCP / UDP directly to known public DoH resolution.
- * أسرار `.env` مع DPAPI (`scripts/protect-env-secrets.ps1`) و Gemini via
Tor`scripts/ai_dns_guard.js`♪ ♪ الحماية مع `DPAPI:<base64>`
(`LocalMachine`و `AI_USE_TOR=1` *لم يغلق* لمكالمة (جيميني)
- **Integrity Authenticode (`scripts/integrity-check.ps1`) and supply chain CI**:
SHA-256 manifold extended to critical binaries with check
Authenticode, GitHub Actions تم تحديده من قِبَل (شاه) الغير قابل للنشاط **CodeQL** تحليل
**SLSA Provenance** Atstation in releases and Mermaid validator in CI.
- **Suite with 28** الشيكات: تضاف الشيك 28 (`ControlPort` مصدق عليها
`DOQ_853` / `DOH_IPs` rules.

## 2.2.0 - الشبكة والربط بين العناصر

- **Puente Tor assisted (`scripts/tor-bridges.ps1`)**: قراءة الأحذية
من قبل `ControlPort 9051` (`-EnsureControl`) `firstFailureAt` الثبات
تطبيق `snowflake` أو `obfs4` عن طريق التصديق في وقت سابق مع `tor.exe --verify-config` و
مع التحويل `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verified: الاختيار
(`UPSTREAM_ROTATION=1`, daily task `AdGuardHome_Fortress_UpstreamRotate` to
04: 00, DNSSEC (`AD`), strict YAML invariants, `--check-config`
والانتعاش التلقائي في الميناء 53.
- **Exterior opt-in (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` (TLS 1.2 +) فقط المعدات/الرتبة/الرمز/الساعة
UTC with no query and `ALERT_MIN_INTERVAL` cooling data.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`)** leak: الجدول
الحصن ` por UID numérico de Tor (` --tor-uid N `), ` - ` y ` -تحقق
- **Suite with 27** checks: يضاف 24-27 شيكات (`privacy`, opt-in alerts,
الجسور/الناتج التناوب غير المتحرك

## Plate 2.1.0 - البريد الإلكتروني يخرج من حواسيب الخدمة

- **قناة البريد:** حذفت `alert-email.ps1`تشكيلة
SMTP `.eml` رسائل البريد مسألة منفصلة المحلل
سجل إنذاراته `data/analyzer-events.jsonl` و `analyzer.log`.
- **محلل:** يختفي `-NoEmail` و
مركز (جوسون) مازال متشابهاً
- **Suite:** بقي 23 شيك

## Parch 2.0.6 - analyzer and private mail

- **محلل في الوقت الحقيقي:** المهمة `AdGuardHome_Fortress_Analyzer` كل شيء
دقيقة `data/analyzer-state.json`, `data/analyzer-events.jsonl` events
and log `analyzer.log`- خدمات الإصلاح، ودائرة الأمن الوطني، و جدران الحماية، وإعادة التشغيل
(أدغارد) بعد عطلتين و يترك مسار كل إصلاح
- الاختياري **الجسر 5336:** ليس مطلوباً إلا إذا أعلنت (يام إل) ذلك
يستخدم حالياً تور د. `127.0.0.1:5350` الجسر المكسور لم يعد مبان
المراقبة والفحص 23
- **البريد الخاص:** SMTP TLS with DPAPI and local `.eml` with ACL
خاص `config/alert-email.json`خارج (جيت) بدون خادم
ليس لدى (سندر) و (المتلقي) توصيلة خارجية فقط رسالة محلية لا أعرف
لا يشمل أي ائتمان أو حساب في الطرد.
- **Suite:** لا يزال 23 شيكاً و 23 يقبلون 5350 أو الجسر
وفقاً للموقع

## الجدول 2.0.5 - التحقق والإغلاق

The complete suite returned to **23 / 23** on Windows 11. تم تصحيح نبض القلب
ACL of watchdog, access to manifesto, outstanding NetBIOS and tests
بأنّهم يُمْكِنُ أَنْ يَعطي إيجابيَ خاطئَ. كل الأدلة في
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.ar.md).

- **DNS نهائي:** `127.0.0.1`تم اختبار الفينول الخماسي الكلور بقواعد مكافحة الهروب مفتوحة
The `192.168.0.1` ورفض المرسل المشاورات. عدم الأمان يستمر `127.0.0.1`
حتى لا يكسر الإنترنت.
- **النصائح:** تم دمج رقائق الاستخدام الوحيد
`repair-system.ps1` `test-dhcp-mode.ps1` remains as a diagnosis with
استعادة تلقائية
- **الاختبارات:** Suite Reforms Exits 1 with any Flaw or Warning t
شدّدْ تَدقيقاتَ مِنْ البنادقِ الخارجيةِ، مُنتَجات تور، فيلاسيف تَنْشطُ،
وتظهر

## أهم شيء

- **own recursor (Unbound)**: ملف `privacy` الذي يحل من
الجذر مع المحلي DNSSEC بدون كواد9 أو كلودفلور لا يوجد ثالث يرى النمط
المشاورات. مطلوب لتحميل مسؤول (زي بي) Unbound والتحقق منها
SHA256 The installer does not download binary with a blind face.
- **bridge DoH / Tor**: محادثات AdGuard Home مع `127.0.0.1:5336` الجسر
(`doh-tor-bridge.js`ترتفع `127.0.0.1:9050` to Quad9 DoH. الإصلاحات
إنتاج `http_proxy`هذا لا يغطي الحمض النووي بدون
التراجع المباشر إذا سقط الجسر، الدي إن إس أغلق.
- **Switchable DNS Profiles**: `tor` (by default), `speed`, `censorship` and
`privacy`. The `FORTRESS-UPSTREAM` تم اعادة كتابة المبنى بالخلف
`--check-config` و التصحيح التلقائي
وتهاجر العلامات بإبقاء مرشحين ومستعملين ومفاتيح أخرى.
- **Anti-handling plate**: Unread ACL, automatic recovery from
الخدمات، مشاهدة الكلب مع تكرار كل 5 دقائق، حراسة كل 10 دقائق،
قواعد واردة للفريق/SOCKS / Control / DNSPort Unbound SHA256 manifold
مع إعادة النص.
- **browser privacy**: فوكس مع بصمة موحدة (منطقة الوقت)
UTC, language in -US), insulated Cookies and disabled WebRTC Chrome/ Edge without
بسكويت طرف ثالث ومباشرة على الإنترنت عكسي
- **البروتوكولات المحلية**: LLMNR, NetBIOS حول TCP / IP, WPAD و
SMBv1 (server and client) disabled with reversible status and `-Undo`.
اغلقي اسم التسمم و (ن.ت.ل.م) ارجعي للشبكة
- **Release 2.0.2 Reliable**: `workflow_dispatch` requires an existing tag, does
فحص دقيق، يرفض الفروع، ويحسب اللقب ويتحقق من
يحتوي على جميع الملفات المستنسخة A CI job repeats that comparison
في كل دفعة
- **Suite with 23** checks: يشمل الجسر وغيابه
(أدغارد دي إن أي)

## التركيب

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

نبذة نشطة (اختيارية، توصي إذا كانت أولوية الخاص بك هي الخصوصية):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

للعودة إلى DoH موجز من قبل (تور): `apply-dns-profile.ps1 -Profile tor -Restart`.

## مستكمل من 2.0.4 / 2.0.2 / 2.0.3

1. نسخ `config/.env` (لا تخسر).
2. تنفيذ الطاعون؛ `AdGuardHome.yaml` لكن `-Force`.
3. يضاف `DNS_PROFILE=tor` إلى `.env` (أو يكتب الملف). The
يهاجر (سلاتلر) مبنى "دي إن إس" ويقطع الجسر تلقائياً
4. تشغيل `scripts\protect-fortress.ps1` لتطبيق ACL, Guardian and
دليل على النزاهة
5. أعيدوا تشغيل الجناح 23
6. إذا رفعت من 2.0.2 أو 2.0.3
`scripts\harden-network-protocols.ps1` and `scripts\repair-system.ps1`
(يصور المُسلّح حالياً ويُطبّق التصعيد).
7. Rerun Suite and demand
مخرج صفر مع 23 / 23.

## التحقق من العبوات

The ZIP is generated with `git archive` and the work flow compareds with
`git ls-tree -r --name-only <tag>`: إذا لم يكن هناك ملف أو ما زال، الإفراج
فشلت تحقق من سلامته:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## التأريخ

- **2.0.6** - سحب البريد الخاص من محلل مشروع DNS و Suite
لا تغييرات وظيفية.
- **2.0.5** -- realtime analyzer, SMTP / DPAPI private mail with `.eml`
محلي، واختياري 5336 جسرا، و 23 فحصا مكيفا مع 5350 في أعلى المجرى.
- **2.0.4** - complete verification 23/ 23, ACL / Heartbeat, manifold, NetBIOS and
اختبارات صارمة للتقاعد `127.0.0.1` تمت الموافقة عليها
تحقق من أن جهاز التحكم يرفض الـ دي سي بي دي إن
- **2.0.3** - Local protocols security patch (LLMNR, NetBIOS, WPAD
و SMBv1 و DoH/ Tor bridge to close dnsproxy DNS leak with
تحقق من 22 و 23 من الجناح
- **2.0.2** - release manual validated by tag, computed body, ZIP compared
مع شجرة مستنسخة ودين مغلق قدره 2.0.1 (باستثناء الوضوح) `v2.0.0`,
(ب) يتطلب الإذن بالمستودعات.
- **2.0.1** - the 2.0.0 ZIP was incomplete (50 of 62 files) because the
مُلفات مُنسخة بقائمة يدوية، الآن استخدم `git archive`.
- **2.0.0** - first release with Failsecure, `AI_MODE` and Docker profile.
