# 🔍 مراجعة الحسابات التقنية الكاملة

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **ملاحظة الإصدار v3.0.0 (2027-01-01):** تدقيق حي في بيئة الإنتاج + دمج كامل لمنصة **Fortress XDR المحلية v4.5.2** (Sysmon أصيل عبر `wevtapi.dll`، تفعيل `<NetworkConnect onmatch="exclude">`، بث JA4 دون مهلات انقطاع، تنظيف عمليات `llama-server.exe` اليتيمة مع **0 MiB VRAM في الخمول**، ذاكرة `Dnscache` في كشف تجاوز DNS، مرشح الثبات الفعلي ومقاومة الإنذارات الكاذبة في المخطط)، وتوسيع **Snort IDS إلى 76 قاعدة** مُتحققة عبر `snort -T`، وإزالة إدخالات ACE المتبقية (`S-1-5-21-...`) في `Grant-Acl` و`Set-FortressPathAcl`، و**CodeQL v4 (JS + Python)**، و**174 اختبارًا مؤتمتًا + 29/29 فحصًا حيًا**.

> **ملاحظة الإصدار v2.3.0 (2026-12-21):** نتائج F-01..F-31 من المراحل 3–4k مُجمّعة في الإصدار 2.3.0 مع failsafe افتراضيًا fail-closed، وACL لـ Snort حسب النطاقات، وأقفال عامة بدون `Users`، وDoH على IPv6 في nftables، وPSSA بدون عوائق.

> تاريخ: 30/09/2026 - آخر تنقيح: 18 / 12 / 2026 (v2.2.10 / v2.2.9) Buffy (Codebuff) · Retirement: فريق مكافحة الجاذبية **100% Corrected and check**

## الحكم العام
وتم تصحيح جميع النتائج الهامة (جيم 1 إلى جيم 7) والتحسينات (م 1 إلى م 20). PowerShell المجندون لديهم فرقة عمل واحدة من طراز UTF-8 مع شركة BOM للتشغيل والتمرير PowerShell 5.1 و 7 النموذج الرئيسي يتكون 100% من حركة المرور عبر النهر SOCKS5 ويمارس التحكيم في الموانئ رقم 53 العمل بقائمة بيضاء صارمة. وينفذ زبائن شركة Node.js وكلاء مكرسين لها، وإدارة الإشارات والتخلف؛ وتشمل الوثائق السياسات الأمنية، والمخاطر التشغيلية، والتغير الرسمي.

---

## 🔴 CRITICS (التركيب أو السلامة)

### C1. `install_fortress.ps1` cannot be run - without BOM, PowerShell 5.1 breaks it - `[CORREGIDO]`
- **الحل المنفذ:**كل شيء PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`تم تحويل النصوص إلى**UTF-8 with BOM** (`0xEF, 0xBB, 0xBF`A. `bom-check` أضيفت خطوة `scripts`' GitHub Actions وظيفة تقيّم تلقائياً وجود الرئيس في كل التزام.
- **Verification: ونجحت شركة** `[System.Management.Automation.Language.Parser]::ParseFile()` (PowerShell 5.1 و PS 7 دون تحذيرات أو أخطاء (0 أخطاء).

### C2. The master template promises Tor but the DNS does not pass through Tor `[CORREGIDO]`
- **تنفيذ حل:** At `config/AdGuardHome.template.yaml`, all `upstream_dns` directives were updated to explicit proxy format:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
نُظِّمت الصور الأدبية النقية في `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`والتمييز بين `http_proxy` (التاريخ والقوائم) `upstream_dns socks5://` تم توثيقها بوضوح في تعليقات (يام إل)

### C3. `docs/WINDOWS_PORT_53_FIX.md` recommends to deactivate `ServiceDll` from SharedAccess - breaks Windows functions - `[CORREGIDO]`
- **الحل المنفذ:**The `ServiceDll = ipnathlp.dll.disabled` الطفرة `scripts/install_fortress.ps1` تم القضاء عليه بالكامل `docs/WINDOWS_PORT_53_FIX.md`حذف القسم المعني بالتحييد التدميري وقسم رسمي**الرجوع والتجديد** تمت صياغته، وتوثيق كيفية عكس القيم في سجل النوافذ (قلم النافذة)`%SystemRoot%\System32\ipnathlp.dll`ولماذا `IcsDnsEnabled=0` مع التخلص من النمور هو الطريقة الواضحة وغير الغازية.

### C4. `watchdog.ps1` kills any port 53 (except AdGuardHome) - `[CORREGIDO]`
- **تنفيذ حل:** In `scripts/watchdog.ps1` (Section 2.5), a secure white list of system processes was implemented (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). The watchdog only forces detention (`Stop-Process -Force`) if it is clear that the process belong to `SharedAccess` (ICS) or is linked to the `ipnathlp.dll` file. In any other case, an entry into the log is issued without interrupting system processes.

### C5. `ai_dns_guard.js` does not close HTTP connections if the response does not reach `end` - `[CORREGIDO]`
- **تنفيذ حل:** In `scripts/ai_dns_guard.js`, both `aghRequest` and `askGemini` were refactorized to use dedicated `http.Agent` and `https.Agent` agents with `keepAlive: false` and `maxSockets: 4`. وأضيف القراء إلى حدث `'aborted'`، والتدمير القسري للجوارب باستخدام `req.destroy()` على جميع مسارات الخطأ/التوقيت، وأجهزة الاتصال الواضحة مع إشارة `SIGINT` و `SIGTERM`.

### C6. `ai_dns_guard.js` لا يزال مع النص الشقيق لأدغارد في وثائق التفويض `.env` - `[CORREGIDO]`
- **الحل المنفذ:** حزمة من المتغيرات البيئية الأكثر صرامة التي تتجاهل خطوط التعليق (`#` و `;`) ثم تنفيذ أفضل ممارسات السلامة `SECURITY.md` وأضيفت الإنذارات ذات الصلة `config/.env.example`.

### C7. `torrc.template` has a directive with no real effect + dangerous values - `[CORREGIDO]`
- **الحل المنفذ:** In `config/torrc.template`, `MaxCircuitDirtiness 600` تم تحديثه (مُتَوَقِّعَاً الطقوس الهائلة) `ControlPort 127.0.0.1:9051` تم تفعيل إجراءات التوثيق باستخدام `HashedControlPassword`أضيفت تعليقات مفصلة لكل بارامتر `scripts/watchdog.ps1` (`Invoke-TorNewNym`(أ) أضيف الدعم إلى الدوائر الدوارة ذات الشكل المراقب إذا `TOR_CONTROL_PASSWORD` أنشئ.

---

## 🟡 IMPORTANTS (quality, reliable, maintenance)

### M1. The workflow CI exists on your disc but not at Github `[CORREGIDO]` 
- **الحل المنفذ:** تمت صياغة وإثبات تدفق العمل الكامل `.github/workflows/main.yml`بما في ذلك التحقق المتبادل PowerShell (5.1 and 7), BOM check, JavaScript syntax with `node --check`- تحليل أمني ثابت والتحقق من نماذج YAML.

### M2. The IQ scans secrets only at HEAD, not historic - `[CORREGIDO]`
- **الحل المنفذ:** المسؤول `gitleaks/gitleaks-action@v2` مع `fetch-depth: 0` وأُدمجت في تدفق العمل الخاص بمراكز الاستخبارات المركزية لإجراء مراجعة للتاريخ الكامل للالتزامات بالبحث عن تحديات أو تحديات.

### M3. `README.md` الوعود A 10/ 10 الاختبارات التي فشلت في تركيب نظيف `[CORREGIDO]`
- **الحل المنفذ:** `scripts/test_fortress.ps1` تم تحديثها لتصنيف الوحدات الاختيارية القائمة على النويدات (ي)`ai_dns_guard.js` و `decoy_dns.js`مع المعلومات البقع الصفراء`AVISO`"تشير إلى "دي CRITICAL NUCLEO

### M4. `watchdog.ps1` has no time limit or fatal green management - `[CORREGIDO]`
- **الحل المنفذ:** جسد `scripts/watchdog.ps1`الحلقة الرئيسية تم تجميعها في العالم `try/catch` كتل لتلافي الصمت آلية تسجيل مستمرة `watchdog.heartbeat` وأضيفت أثناء بدء التشغيل خدمات الكشف عن الدورات المفقودة (عشر دقائق).

### M5. `test_fortress.ps1` لا يميّز بين "خدمة إيقاف" و "بورت يشغلها شخص آخر" `[CORREGIDO]`
- **الحل المنفذ:** وتتحقق الموانئ الآن من 53 و9050 و5350 و SharedAccess وتطبع تشخيصات محددة تتضمن تفاصيل عن خطة العمل الاتحادية، واسم عملية النزاع، واقتراح إجراءات تصحيحية.

### M6. `decoy_dns.js` always resolves against `127.0.0.1` without verifying that AdGuard Home is alive - `[CORREGIDO]`
- **الحل المنفذ:** The `verifyConnectivity()` أُدمجت السمة في `scripts/decoy_dns.js` مع ما يصل إلى 5 محاولات وتراجعات هائلة (من 5 إلى 30) قبل الشروع في إرسال البذور، إلى طريق متدهور دون تشبع قطع الأشجار AdGuard Home كان غير متاح

### M7. `decoy_dns.js` does not vary domains sufficiently (his own fingerprinting) - `[CORREGIDO]`
- **الحل المنفذ:** وجرى توسيع نطاق المولد مع مجموعة ثانية من مجالات الشبكة الشعبية (الشبكة العالمية)`POPULAR_DOMAINS` New, e-commerce, streaming and technology), distributing the consultations to a ratio of 70% academic and scientific traffic and 30% general web traffic with dynamic jitter (20-55s).

### M8. `build_master_fortress.js` and `generate_config.js` have hardcore routes to `C:\AdGuardHome` - `[CORREGIDO]`
- **الحل المنفذ:** جميع الأدوات `tools/*.js` تم قياس الدعم `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`دعم حجّة خط القيادة، الكشف الحركي للقسم بعد `user_rules` (تجنب الجروح الصلبة حسب رقم الخط) والتحقق من وجود ملفات المصدر.

### M9. `config/.env.example` uses INI (`[TEMPLATE]`) format that `ai_dns_guard.js` does not understand - `[CORREGIDO]`
- **الحل المنفذ:** `config/.env.example` متجانسة `CLAVE=VALOR` التعابير القياسية وتعبير القراءة المنتظم `scripts/ai_dns_guard.js` وتم تحسينه لاستبعاد التعليقات وقطع الشيكات.

### M10. `launchers/*.vbs` aim at hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- **تنفيذ حل:** The three VBScript files (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) now use `WScript.ScriptFullName` and `Scripting.FileSystemObject` to dynamically compute the script's path to be run, search both in the current directory and sister folders (`../scripts/`).

### M11. `package.json` does not have `engines`, or well-visible `license`, or installation scripts - `[CORREGIDO]`
- **الحل المنفذ:** تم تحديث البيانات الوصفية في `package.json` بإضافة `"engines": { "node": ">=18" }`, `test` و `test:health` النصوص `postinstall` خطاف معلومات `repository` الحقول `bugs`, `homepage` ورخصة MIT.

### M12. No `CONTRIBUTING.md`, `SECURITY.md` and issue templates - `[CORREGIDO]`
- **الحل المنفذ:** `SECURITY.md` (سياسة التوعية المنسقة والتقارير الخاصة) `CONTRIBUTING.md` (أُنشئت معايير الترميز، ومتطلبات منظمة العمل الدولية - 8، واتفاقيات الالتزام).

### M13. The wiki lives as a manual submodule but is not registered as a git submodule - `[CORREGIDO]`
- **الحل المنفذ:** ويقيم الويكي في مستودعه الرسمي المكرس لجيت هوب ويكي (جيت هوب ويكي)`adguardhome-tor-dns-fortress.wiki.git`ويظل متزامناً ومرتبطاً ارتباطاً وثيقاً `README.md`.

### M14. `.gitignore` excludes `wiki/` but they also track loose files - `[CORREGIDO]`
- **تنفيذ حل:** `.gitignore` document with precision the exclusion of local copies of the wiki and prevents any leaking of accreditation, cache files or login.

### M15. مزدوجة وبدون مصدر فريد للحقيقة - `[CORREGIDO]`
- **الحل المنفذ:** أُنشئ الهيكل والرسم البياني الرسمي للنموذج `docs/ARCHITECTURE.md` وفي الوايكي الرسمي وأنشأ مراجعاً استفتاءية مباشرة من `README.md`.

### M16. missing version and changelog - `[CORREGIDO]`
- **الحل المنفذ:** The `CHANGELOG.md` تم إنشاء ملف في أعقاب *استمر في التغيير* و *Smantic Version* المواصفات وتفصيل جميع التغييرات المدخلة على النسخة 1.0.0.

### M17. The README does not mention the risks of GoodbyeDPI - `[CORREGIDO]`
- **تنفيذ حل:**The**Section "⚠️ Known Risks and Operating Limits"** was incorporated into `README.md`, explaining the impact of WinDivert on anti-heat systems (Vanguard, BattleEye), initial latency of DNS consultations by Tor and preventive filtering of high risk TLDS.

### M18. `torrc.template` missing `UseBridges 0` explicit + `ClientTransportPlugin` - `[CORREGIDO]`
- **الحل المنفذ:** أضيفت مبادئ توجيهية وتعليقات توضيحية في `config/torrc.template` حول كيفية تفعيل `obfs4` الجسور والنقل المكون للبيئات الخاضعة للرقابة الحكومية على شبكة تور.

### M19. `torrc.template` التعليقات لا توضح سبب كل قيمة `[CORREGIDO]`
- **الحل المنفذ:** كل بارامتر`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`() لديها الآن تعليقات تقنية تفصّل غرضها البرمجي والتشغيلي.

### M20. The `test_fortress.ps1` لا يقيّم الرطوبة الفعلية من خلال (تور) `[CORREGIDO]`
-  **الحل المرفض:** وأُدمجت في `scripts/test_fortress.ps1` اختبار نقطة النهاية النشطة `https://check.torproject.org/api/ip` من خلال SOCKS5:: التحقق في الوقت الحقيقي من أن المشاورة يحضرها عقد رسمي لنواتج تور (عميد) `IsTor: true`).


## المرفق - زيادة عدد النوافذ (2026-11-25)

- **الهدف:** التكيف مع تصعيد السكان الأصليين إلى دار ويندوز، وبرو، والتعليم،
Enterprise without doubleling or weakening DNS / Tor core.
- **التصميم:** `scripts/windows-edition.ps1` الكشف عن التحرير الفعلي بالتسجيل
وحساب درجة؛ `scripts/apply-edition-hardening.ps1` فقط
وإنقاذ الوضع الأصلي لإعادتهم
- **الضوابط الأمنية:** جهاز تسجيل، مركز مراقبة التطبيق/الحرس الإبداعي
BetLocker, Hyper-V / Sandbox and Application Guard are from **only reading**. لا أعرف
حجب التطبيقات والسمات التمكينية التي يمكن أن تترك المعدات
بدون البدء الدفاع تم إعداده كطريقة لمراجعة الحسابات، لا حصار.
- **الرجوع:** الجدار الناري، تسجيل العملاء التابعين لدائرة الأمن الوطني، وتبيان الأفضليات
أعيدت `-Undo` الحاجز يديره تلقائياً
ولا يزال الوضع قائماً إذا فشلت عملية التحويل حتى يمكن إعادة اختبارها.
- **الرصد المحلي:** ملامح المنازل، وبرو، والتعليم، والمشاريع
تم اختبارها `-DryRun` تم تطبيق أسلوب (ويندوز 11 برو) وعكس الصورة
Pro and the forced Enterprise profile, check that firewall, DNS registry,
Network Protection, Controlled Folder Access and ASR rules back to their
القيمة الأصلية
- **حدود:** ولا توجد في البيت وحدات محلية تطبق في التعليم والتعليم.
فحص الحرس الإبداعي يعتمد على
النظام له هذه الخصائص لا يحل التوسع محل السياسة العامة
Intune / GPO corporate.

## المرفق - التنقيح 2.2.5: توافر هذه النظم والتحقق منها (2026-12-18)

Review of the 18 / 12 / 2026 incident (Tor no-end between 11: 42 and 11: 52 UTC with live AdGuard Home() والتصويبات المنشورة في النسخة 2-2-5.

### H1. The Failsafe did not detect "AdGuard alive but unsolved" `[CORREGIDO]` 
- **السبب:** `scripts/failsafe-dns.ps1` فقط وجدت أن المرفأ 53/TCP كان مفتوحاً DoH / جسر تور أسفل، AdGuard Home قبلت الاتصال ولكنها لم تحل الأسماء، المعدات كانت بدون شبكة الإنترنت دون أن تنشط في حالة الطوارئ.
- تنفيذ حل **: وتقوم شركة**Failsecure بإجراء مشاورة حقيقية بشأن الأسماء المعروفة (UDP 53 to `127.0.0.1`). If AdGuard responds but does not solve, pass to**emergency mode** (public DNS `1.1.1.1` / `1.0.0.1` and anti-escape rules disabled). ومرة أخرى حل مشكلة القلعة فقط (`127.0.0.1` + القواعد).
- **Verification:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Active DNS profile `tor` (DoH bridge 127.0.0.1: 5336).

### H2. The Watchdog did not reset Tor if the exit failed with port 9050 open - `[CORREGIDO]`
- **السبب:** `scripts/watchdog.ps1` فقط أعيدي صياغة `tor` الخدمة مرة واحدة SOCKS5 أُغلق 9050 ميناء.`Timeout SOCKS5` في الساعة `doh-bridge.log`() ظلت دون تغيير.
- **الحل المنفذ:** إذا كشفت مراجعة الحسابات من النهاية ناتج (تور) في مراجعتين متتاليتين كلبة المراقبة تعيد صياغة `tor` خدمة مع 5 دقائق إنتظار بين السهام
- **Verification:** the watch dog records `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` every 5 minutes; `tor` and `AdGuardHome` as `Running`.

### H3. النصوص المتطورة - `[CORREGIDO]`
- **السبب:** `C:\AdGuardHome` كان `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` و `integrity-check.ps1` في نسخ قبل 2.2.5 وفي بيان SHA-256 كان 14/ 12. `scripts/test_fortress.ps1` Suite gave 26 / 28: check 16 (binary hash) and check 21 (script hashes) were missing.
- **الحل المنفذ:**تم تحديثه إلى النسخة الوديعة (`.bak-20261218-1345` نسخ، البيان مع `integrity-check.ps1 -Create`)49 ملفا، 2.2.5(أعيد تجديدها `data\adguard-home.sha256` تم تحديثه حتى تاريخ التوقيع**AdGuard Home v1.0.2** (Hash SHA-256) `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Authenticode توقيع ساري المفعول من شركة Adcare Software Limited `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9` طبعة.
- **التحقق:**`integrity-check.ps1 -Verify` → "سلامة التصويب: 49 ملفاً بدون تغيير" `scripts/test_fortress.ps1` Suite da**28 / 28** في "ويندوز 11" `127.0.0.1`, `example.com`, `www.wikipedia.org` و `www.cloudflare.com` قرار، `example.com` HTTPS with code 200 and DoH 5336 جسر عمل.

### أدلة على الصيغة 2.2.5
- نُشر الإصدار `v2.2.5` مع `fortress-v2.2.5.zip` و `SHA256SUMS` و SLSA.
- Commit `01ba1b2` correction (tag `v2.2.5`) and commit `5ca42c1` verification note to `main` CI and CodeQL in green.
- الجناح النهائي: **28 / 28** on actual equipment.

## المرفق - التنقيح 2.2.6: Snort IDS monitoring (2026-12-18)

استعراض المواد المستنفدة للأوزون 2.9.20 إنتاج وتصويب التحقق من الرابط وقواعده وتصاريحه

### التحقق من (سنوت) لم يتطابق مع القواعد الثلاثة `[CORREGIDO]`
- **السبب:** الخدمة `SnortIDS`عمل تنبيهات ومشاهدة كلب (0) `verify_snort.ps1` عطل في العمل، ولكن شيكين أعطىا مكتب خدمات الدعم الميداني: قاعدة برنامج العمل الإقليمي (المكتب الإقليمي لأفريقيا)`1000040`تنبيه فقط إلى حركة المرور `$LOCAL_IP:3389` والاختبار أرسلهم إلى باب الرابط WPAD TCP (TCP)`1000071`, Rev 3, rule looks for `wpad` في الساعة `http_header` والاختبار المرسل `Host: facebook.com` (`/wpad.dat` التغطية `1000072` SID. Also, `config/local.rules` بقي في التنقيح 2 (27 قاعدة مع اللهجات) في حين `extras/snort/local.rules`)32(قواعد مع جهاز توجيه ثابت.
-  **الحل المرفض:** `verify_snort.ps1` أرسل طلباً `Host: wpad` (SID) `1000071` "تدقق في "س.د `1000072` and RDP against `$LOCAL_IP:3389` في `\Device\NPF_Loopback` (SID) `1000040`). `config/local.rules` و `extras/snort/local.rules` تطابق: 32 Rev 3 rules at ASCII and `$GATEWAY_IP` في `1000050` / `1000051` ونُشرت نسخ منها في `C:\Snort\rules\local.rules` (الاسترخاء ظهرا، `snort -T` حسناً مع 32 قاعدة وإعادة البدء `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` دون إذن لمديري البرنامج والشبكة - `[CORREGIDO]`
- **السبب:** الملف كان له قانون العقوبات الصريح فقط `SERVICIO LOCAL:(RX)`- عمل المراقب (يجري كما `SERVICIO LOCAL`لكن `snort-notify.ps1 -Test` الإختبار اليدوي فشل بـ "الوصول الصحيح" و `verify_snort.ps1`ستّة شيكات أعطتْ FAIL.
- تنفيذ حل **: وتستعيد شركة** `icacls C:\Snort\snort-notify.ps1 /reset` تصاريح ورثتها من شركة `C:\Snort` (مستعملو شركة RX، وشركة LOCAL RX، ومديرو شركة F، وشركة SYSTEM F) وكانت ملفات شركة `C:\Snort` الأخرى قد صححت بالفعل.
- **Verification:** The manual push test returns `OK: Notificacion manual enviada via tor-socks5`.

### مذكرة جبرية`threshold.conf`)
- وتُحدِّد شركة `extras/snort/threshold.append` كل شركة من الدول الجزرية الصغيرة من أصل يتراوح بين 60 و300. لتشغيل `verify_snort.ps1` مرتين داخل تلك النافذة تسبب غير مرئية SID AVIDOS (ليس حشرة IRS). بعد إعادة بدء تشغيل `SnortIDS` أو الانتظار 5 دقائق، مرور كامل مع **28 / 28 OK**.

### أدلة على الصيغة 2.2.6
-  `SnortIDS` `Running`, `snort.exe` الأصول، `alert.ids` النمو، الوظائف `Snort_Health`, `Snort_LogRotate` و `Snort_Notify_Watcher` هذا صحيح `integrity-check.ps1 -Verify` حسناً (49 ملفاً) `test_fortress.ps1` **28/28**و `verify_snort.ps1`**28/28 OK** (بما في ذلك اختبار الدفع) `ntfy`).
- Commit of correction at `main` CI and CodeQL in green.

## المرفق - التنقيح 2.2.7: Expand and manager (2026-12-18)

### H6. Limited and false SSDP positive coverage - `[CORREGIDO]`
- **السبب:** لم يكن لدى دائرة الهجرة الداخلية سوى 32 قاعدة محلية `1000001` - `1000081`(ب) دون الكشف عن القوة الإجمالية لسداسي كلور حلقي الهضم/التجمعات من أجل التنمية، والفحوصات البطيئة، والمنافذ من بعد، والبروتوكولات غير الآمنة، والموانئ الخلفية، والنزوح من قبل المؤسسة، وأجهزة الاستخدام، وأجهزة تنزيلها. `1000100` (SDP / UPnP) rule also marked the legitimate local multicast to `239.255.255.250:1900`كما `!$HOME_NET` لم يشمل النطاق المتعدد السواتل.
-  **الحل المرفض:**23 قاعدة جديدة `1000090` – `1000112` Rev 1) at) `config/local.rules` و `extras/snort/local.rules` (56 في المجموع) `event_filter` المنشأ `extras/snort/threshold.append` و `C:\Snort\etc\threshold.conf` (60 s or 120 s) and `HOME_NET` زادت `224.0.0.0/4` في `config/snort.conf.template` و `snort.conf` تم نشرها `snort -T` مع**56 قاعدة**.
- **Verification:** actual fire from `1000090` (6 + SYN to `$LOCAL_IP:22` at Loopback), `1000101` (SYN to port 4444), `1000105` (User-Agent curl) and `1000110` (URI `.exe`) local SSDP no longer generates `1000100`.

### H7. بدون برنامج إدارة موحدة - `[AÑADIDO]`
-  **الحل المرفض:** `GESTOR_SNORT.cmd` (القطع مع UAC) و `snort-manager.ps1` (كونول، ASCII، قائمة الطعام والأسلوب المباشر) `-Opcion N` مع `-Lineas`, `-Sid` و `-VerifyArgs` () مع 12 خياراً: الحالة العامة، والإنذارات، وملخصات الدول الجزرية الصغيرة النامية، والقواعد والمرشحات مع البحث والتشكيل، والتحقق الكامل، ورصد الخدمات، والتناوب، والإخطارات ntfy النزاهة والسواد، تقرير كامل `C:\Snort\log` والمساعدة المفصلة.
- **التحقق:**قائمة الخيارات 1-4 و10-12 مباشرة وتفاعلية (12 → صفر) مع الناتج الصحيح؛ `verify_snort.ps1`**28/28 OK**.

### أدلة على الصيغة 2.2.7
- `snort -T` حسناً **56 قاعدة** `SnortIDS` `Running` `alert.ids` تقرير المدير المُجري اختباره المتزايد `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28/28 OK**.
- المهنة `main` CI and CodeQL بالأخضر

## المرفق - التنقيح 2.2.8: `test_fortress.ps1` بدون مدير (2026-12-18)

### H8. The Suite gave false mistakes while running without privileges - `[CORREGIDO]`
- **السبب:**`scripts/test_fortress.ps1` ولم يتحقق مما إذا كانت الدورة مديرة. `C:\AdGuardHome` ACL refused to read `AdGuardHome.exe`, `Get-Acl` و `integrity-check.ps1` و DoH (SYSTEM) bridge process was not visible as an unelevated PowerShell (على سبيل المثال، `...\adguard dns\scripts\test_fortress.ps1`الجناح الذي أعطاه**21 / 28** مع أخطاء خاطئة أو تحذيرات في الشيكات 14`Test-Path` "مع "الولوج الصحيح `AdGuardHome.exe`), 20 (`Get-Acl` / انتعاش مع "عملية غير مستقرة" و 21 (المعدّل) و 23 (جسر مُصمّم)
- **الحل المنفذ:** شيك المدير في البداية`WindowsPrincipal.IsInRole`إذا لم يكن عالياً، سيُعاد تحرير النص إلى نافذة عالية مع (أوك)`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`الرمز 1 - إذا أُلغي الاتفاق، يرجى الإشارة إلى استخدامه `COMPROBAR.cmd` أو PowerShell:: التحقق من 16 استخداما `$env:FORTRESS_DIR` مع `C:\AdGuardHome` حسب التقصير `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`- عدم إدخال تغييرات على الشيكات الأخرى `COMPROBAR.cmd`.
- **النشر:** `scripts/test_fortress.ps1` مستكملة `main` (التزام) `e3487c3`مستنسخة `C:\AdGuardHome\test_fortress.ps1` ومتزامنة مع نسخ العمل المحلية. `integrity-check.ps1 -Create` متجددة `fortress.manifest.json` و `config\baseline` (49 ملفا).
- **التحقق:**`test_fortress.ps1`**28 / 28**عالية `integrity-check.ps1 -Verify`**49 دون تغيير** الملفات `snort -T` و `verify_snort.ps1` CI and CodeQL خضراء `e3487c3`الطريق بدون مدير (أوك) والنافذة العالية) لم يتم إطلاقه تفاعلياً لتجنّب إفتتاح الـ(أوك) في جلسة المستعمل

### أدلة على الصيغة 2.2.8
- حالة المعدات بعد التغيير: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` و `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (النتيجة الأولى صفر) `AdGuardHome_Fortress_DoHBridge` `Running` المهمة `test_fortress.ps1` **28 / 28** **49 / 49** CI and CodeQL خضراء `main` (`e3487c3`).

## إقفال الحسابات

- **Fail- closed** privacy: `scripts/snort-notify.ps1` does not have a silent Fallback to `https-direct` with Active Tor only with `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60 ظهرا، `--max-time 8`، الجوارب الدوارة وبنت `[WARN]`.
- **Supply Chain**: `scripts/descargar-componentes.ps1` sets version and SHA-256 (AdGuard Home v1.0.2, Tor 16.0.4, GoodbyeDPI 0.2.2) and Authenticode valid from `AdGuardHome.exe`.
- **الأسرار**: كلمات مرور عبر ملف مؤقت مع ACL حصري (بدون وسائط CLI)، ACL فوري على `PANEL-CREDENCIALES.txt` و`.env`. المفتاح `-SkipEnvAcl` موجود كخيار موثّق في `install_fortress.ps1` لتخطي هذا ACL فقط.
- **Availability**: وتستخدم شركة `failsafe-dns.ps1` نظاماً فعلياً للتحري عن السلع الأساسية (`TimeoutMs=6500`) وإعادة تجهيزها والتحقق من الخدمات / SOCKS 9050 قبل الطوارئ.
- **القلق والجودة**: tuned rules, rotated NSSM logs, mutex watch dog / `Snort_Health`:: مركز التحقيقات الجنائية مع مكتب الشؤون الإدارية العالمي، ومجمّع خدمات السلامة والأمن، والوصلات، والنسخة، و11-18N 21 أسرة بـ 12 لغة.

## إقفال الحسابات

- **`asistente-adguard.ps1`**: واحتوت `PANEL-CREDENCIALES.txt` على `Password:` فارغة بالإشارة المتبقية إلى `$Password`. Retiring with `$panelSecret`, memory clearance and monitoring of `$LASTEXITCODE` after `icacls` before writing the pass word.
- **`snort-notify.ps1`**: `S-1-5-32-519` SID لا يوجد على ويندوز. `.curlcfg`"أى سي إل" الآن يستخدم `S-1-5-18:F` (SYSTEM) `S-1-5-32-544:F` (المديرون) `S-1-5-19:R` (الخدمة المحلية) - سيُنشأ الملف فارغاً وناعماً ولن يكتب إلا كلمة &quot; أورل &quot; (URL) `icacls` إن فوّتتِ ذلك، تخلصي منه وتحصلين على إجهاض.
- **Secrets and ACL**: `instalar-todo.ps1` and `preparar-config-inicial.ps1` check `$LASTEXITCODE` before writing secrets. `Save-NotifyEnv` تطبيق نفس النمط.
- **لينت**: `tools/check-ps-syntax.ps1` و `tools/check-ps-param-collisions.ps1` الاستبعاد `.git`, `node_modules` و `dist`. `npm run lint:ps` يخرج مع صفر `node_modules` حاضر، تستخدم وكالة الأمن القومي ووكالة الاستخبارات المركزية نفس المرشح
- **UX**: `test_fortress.ps1` adds `-Pause` and automatic pause in interactive executions.
- **i18n**: وتحظر شركة `check-i18n.py` الملخصات، وتتطلب تعادلاً بنسبة 80 في المائة، ونسبة الطول/فقرات، والصيغة الحالية في `README`, `AUDITORIA`, `CHANGELOG` and `RELEASE-NOTES`.)21(21 أسرة ترجمت بالكامل الى 12 لغة ويكي الى 12 لغة.
- **العمليات الحية (المتحققة)**: `C:\AdGuardHome\AdGuardHome.exe` es**v1.0.2**(`--version`SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, شركة `Valid` de `Adguard Software Limited` AdGuard Home**v1.0.0** (SHA-256 `538f3863...`(ب) بالنسبة لدفني الإطلاقات القابلة للتنقيح - يُوثق الفرق: في القرص، يُوقَّع على الرقم v1.0.2، يُتحقق من استخدامات التركيب الجديدة.
- **`VER_SNORT.exe`**: Unsigned WinForms`FileVersion 0.0.0.0`SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`من `jpscalero/snort-fortress` v1.1.1.1.1.1. `C:\Snort` بعد ظهره `COMPROBAR_SNORT.cmd` و `GESTOR_SNORT.cmd` وتستخدم للنشر المشترك.
- **تنبيهات الشبكة**: `1000060` / `1000061` / `1000062` / `1000070` لوحظ في `alert.ids` أبناء اصطناعية `verify_snort.ps1` و mDNS من جيران الشبكة المحلية`192.168.0.93/.108/.115` IPv6 `fe80::...` من معدات أخرى - ليس لدى المضيف أي IPv6 Link-local. `1000105` (User-Agent `curl`تطابق الاختبارات مع `curl`ويطبق التصعيد المحلي: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` in active adaptors and `Dnscache\Parameters\EnableMDNS=0`.
- **EOL and Hashes**: وتضع `.gitattributes` CRLF ل`*.ps1`, `*.cmd` and `*.rules` The 9 files shared with `C:\Snort` have similar SHA-256 (`match=True`).

## ملحق — التدقيق الشامل 2026-12-19 (فرع العمل)

مراجعة تقنية كاملة على الفرع `auditoria/integral-20261219` (الأساس `52cd3ea`، الإصدار 2.2.10 دون تغيير). التغييرات موجودة في commits محلية ولم تُنشر على نظام Windows الحقيقي ولا على المستودع البعيد.

### العيوب المؤكدة والمصححة

- **Failsafe fail-closed افتراضياً**: يحتفظ `failsafe-dns.ps1` بـ DNS المحلي وقواعد منع التسرب عند تعطل AdGuard؛ لا يعمل وضع الطوارئ مع DNS العام إلا عبر `-AllowEmergencyFailOpen` أو `FAILSAFE_ALLOW_FAILOPEN=1`، ويُرسل التنبيه بعد تغيير الحالة ويستعيد DNS الخاص بـ IPv6 `::1`.
- **التزامن بين العمليات**: قفل مشترك `Global\FortressStateLock` في failsafe وwatchdog وwatchdog-guard والصحة؛ وmutex `Global\FortressWatchdog` و`Global\FortressFailsafe`؛ وتعديلات `AdGuardHome.yaml` والقواعد والخدمات تحت القفل نفسه.
- **التنبيهات**: يتحقق `fortress-health.ps1` و`snort-notify.ps1` من رمز HTTP 2xx، ويقرآن stdout وstderr بشكل غير متزامن، ويعزلان دائرة SOCKS لكل تنبيه، وينظفان أحرف التحكم، ويحفظان حالة rate limit تحت mutex وباستبدال ذري.
- **خصوصية AI DNS Guard وDecoy DNS**: في وضع `aggregate` لا تُرسل النطاقات ولا تُسجل نصاً صريحاً؛ يُتحقق من الاسم قبل الحظر، وتُحفظ الحجر الصحي بعد تطبيق القواعد وبشكل ذري؛ نموذج الاحتياطي `gemini-3.8-flash`؛ استعلامات Decoy تستخدم نطاقاً فرعياً عشوائياً لتجاوز الذاكرة المؤقتة ومُحللاً مشتركاً.
- **Snort**: ينشر `setup-snort.ps1` ملف `threshold.conf` ويسجل SHA-256 لـ `snort.exe`؛ لم يعد `instalar-snort-opcional.ps1` يخرج بنجاح عند غياب خدمة `SnortIDS`؛ يستخدم `snort-logrotate.ps1` mutex الخدمة؛ يحافظ `revert_snort.ps1` على إدخالات PATH اللاحقة؛ يختبر `verify_snort.ps1` قواعد HTTP على مستمع محلي دون حركة clearnet؛ قاعدة تسرب DNS لا تستثني البوابة؛ وتُضاف قاعدة DoQ 1000113.
- **الصلاحيات**: تقييد `data` و`logs` و`config` على SYSTEM والمسؤولين في `protect-fortress.ps1` و`repair-system.ps1`.

### القيود والمهام المعلقة

- الاختبارات المنفذة وحدوية وثابتة (Node وPython وتحليل PowerShell)؛ لم تُنفذ اختبارات ديناميكية على DNS أو الجدار الناري أو Tor أو المهام المجدولة أو Snort المباشر. التحقق على الجهاز الحقيقي بانتظار التفويض ونافذة صيانة.
- لا يفحص Snort 2.9 بروتوكولي HTTP/3 وECH؛ استخراج النطاق الجذر يستخدم قائمة لاحقات شائعة وليس Public Suffix List كاملة؛ متغيرات شبكة Snort ثابتة ولا تُعاد حسابها عند تغير IP عبر DHCP.
- الاستدعاء المباشر في ملف `privacy` لا يوفر إخفاء هوية مكافئاً لملف `tor`.

## ملحق — المرحلة 3: الإصلاح الجنائي والتحقق (2026-12-19)

إصلاحات التدقيق الثاني على الفرع `auditoria/integral-20261219` (الأساس `8419caa`، الإصدار 2.2.10 دون تغيير). لم يتم الدفع أو الإصدار أو النشر؛ تستخدم اختبارات DNS وجدار الحماية والخدمات والمهام وSnort المحاكاة مع الكائنات الوهمية والمجلدات المؤقتة.

### العيوب المُصلَحة والأدلة

- **P0 إغلاق آمن للـ failsafe**: يطبّق ويتحقق من القواعد وDNS لكل ملف تعريف (`tor`/`speed`/`censorship`: 7 قواعد أساسية؛ `privacy`: 5 أساسية و4 خاصة مع تعطيل القواعد العامة). يكتشف القواعد المفقودة أو المعطلة أو الخاطئة الإعداد (الإجراء أو الاتجاه أو البروتوكول أو المنفذ أو العناوين أو البرنامج) ويعيد إنشاءها؛ يفحص IPv4 وIPv6؛ يعيد حالة نجاح أو جزئية أو فشل (رمز الخروج 0/2/1) مع تنبيهات `FAILSAFE_RESTORE_PARTIAL` و`FAILSAFE_RESTORE_FAILED`؛ يتطلب تحليلاً حقيقياً بعد تشغيل AdGuard ويرسل التنبيهات خارج القفل. كما يصلح قراءة `.env` مع CRLF.
- **P0 قائمة ACL في repair-system**: يطبّق `/inheritance:r /grant:r` لكل ملف ومجلد دون نشر Users إلى `config` و`data` و`logs`؛ يزيل ACE الصريحة لـ Users وAuthenticated وEveryone؛ يتحقق من الوراثة المحمية وSID المسموحة ويخرج بالرمز 1 عند أي فشل. `config` و`data` و`logs` لـ SYSTEM والمسؤولين فقط؛ يحتفظ الجذر و`scripts` بقراءة Users؛ ترث الملفات الجديدة ACL المقيّدة.
- **P1 حارس DNS بالذكاء الاصطناعي**: يحفظ الحجر فقط بعد تأكيد AdGuard لعملية `set_rules`؛ تنتشر أخطاء الحفظ مع إرجاع `blockDomain` خطأً، واسترجاع القواعد بإعادة المحاولة، والكتابة الذرية مع نسخة احتياطية واسترجاع على Windows. يتحقق من تسميات RFC وعناوين IP وأمر فك الحظر؛ يستخدم Public Suffix List الحقيقية بقواعد دقيقة وبأحرف بدل واستثناءات؛ ويخفي النطاقات في السجلات باستثناء وضع `full`.
- **P1 Snort والسلامة**: يحدد المثبّت في تخطيطي المستودع والنشر؛ يعيد خطأً إذا فشل الإعداد أو غاب NSSM أو كانت خدمة `SnortIDS` غائبة أو لا تبدأ؛ يفرض ملف sidecar بخاصية SHA-256 في `verify_snort.ps1`؛ يضيف مهمة `Snort_NetRefresh` كل 15 دقيقة ويأخذ mutex الخاص بـ Snort والقفل العام أثناء التكامل.
- **P1 التزامن وP2 الدين التقني**: mutex مع DACL صريحة (SYSTEM والمسؤولون تحكم كامل؛ LOCAL SERVICE بصلاحيتي Modify وSynchronize؛ دون Users)؛ تغييرات watchdog والجسر والمنفذ 53 والخدمات و`AdGuardHome.yaml` تحت القفل؛ تهدئة GoodbyeDPI لمدة 300 ثانية؛ تحويل علامة اقتباس curl الشرطة المائلة الواحدة إلى اثنتين؛ Decoy DNS افتراضياً بين 90 و240 ثانية؛ تنزيل PSL الحقيقية وإعادة حساب متغيرات شبكة Snort.

### تغطية القفل والقيود المتبقية

- **محمية بـ `Global\FortressStateLock`**: تغييرات DNS وقواعد failsafe، تشغيل AdGuard والتحقق من التحليل الحقيقي، تشغيل وإيقاف وإعادة تشغيل خدمات ومهام watchdog، تحكيم المنفذ 53، تحديث `bind_hosts`، إنهاء النسخ المكررة، إعادة إنشاء مهمة الحارس، كتابات watchdog-guard، وتغييرات `snort-health` و`snort-logrotate` و`setup-snort`. تستخدم حالة التنبيهات mutex خاصاً بها `Global\FortressAlertState` ويأخذ Snort الـ `Global\FortressSnortService` قبل القفل العام.
- **خارج القفل بحكم التصميم**: إرسال التنبيهات عبر Tor أو ntfy أو Telegram يجري بعد تحرير القفل؛ فحوصات الصحة والتدقيق للقراءة فقط؛ نبضات القلب وتدوير السجلات لا تحتاج إليه؛ تفرد watchdog مضمون بـ `Global\FortressWatchdog`؛ لا يأخذ AI DNS Guard وDecoy القفل العام لأنهما يستخدمان واجهة AdGuard والملفات الذرية؛ ويستخدم `snort-notify` الـ mutex الخاص به `Global\FortressSnortNotify`.
### ملحق المرحلة 4 — تصحيح جنائي بعد تدقيق e8a597b

- **الثغرات العالية مصححة**: يُزال `Snort_NetRefresh` في `revert_snort.ps1`؛ `setup-snort.ps1` بلا fallback إلى `$PSCommandPath`، ACL مقيدة على `C:\Snort`، أقفال قبل القراءة/المقارنة، مقارنة `threshold.conf` وGUID NPF، وsidecar SHA-256 إلزامي.
- **التزامن والأسرار**: `.curlcfg` يمنح `LOCAL SERVICE:M`؛ mutexات `Global\Fortress*` بلا `BUILTIN\Users`؛ `fortress-analyzer.ps1` و`apply-dns-profile.ps1` يستخدمان القفل العام؛ failsafe يخرج بالرمز 2 عند فشل القفل؛ `alert-state.json` تحت mutex وبشكل ذري؛ `watchdog-guard.ps1` بلا انتظار داخل القفل ومع فحص DNS حقيقي؛ `snort-logrotate.ps1` يحرر mutex في `finally`.
- **ACL والسلامة**: `repair-system.ps1` يقيد `AdGuardHome.yaml` والسجلات الحساسة؛ `protect-fortress.ps1` يتحقق من الوراثة/SID ويخرج بالرمز 1 عند الفشل.
- **AI DNS Guard**: يستبعد أسماء Decoy `d[0-9a-f]{10}.` من الاستدلال وGemini؛ الحجر الصحي التالف يُستعاد من `.bak` أو يرمي خطأ دون الكتابة فوقه.
- **أخرى**: IPv6 `::1/128` و`fe80::/10` في `HOME_NET`؛ `event_filter` لـ SID 1000020–1000028 و1000030 و1000080 و1000081؛ Telegram يسجل القناة المحلية.
### ملحق المرحلة 4b — تصحيح جنائي مركز بعد تدقيق 1dba99e

- **A3 مصحح**: `C:\Snort` يمنح SYSTEM/المسؤولين Full في الشجرة كاملة؛ `LOCAL SERVICE` يحصل فقط على RX في `bin` و`etc` و`snort-notify.ps1`، وR في `notify.env` و`alert.ids`، وModify فقط في `log\notify` و`state`. أبداً Modify على `bin\snort.exe` أو على ملفات `.ps1` التي يشغلها SYSTEM. يتم التحقق من كل مجلد فرعي حساس مع وراثة محمية.
- **A5 مصحح**: `fortress-analyzer.ps1` يستخدم mutex خاصاً به `Global\FortressAnalyzer` (وليس mutex الـ watchdog) ثم `Global\FortressStateLock`؛ و`apply-dns-profile.ps1` ينسخ النسخة الاحتياطية داخل `try...finally`.
- **B4 مصحح**: `watchdog-guard.ps1` يبقي `-Verify` خارج القفل، لكنه يعيد أخذ `Global\FortressStateLock` قبل `-Restore` وإعادة التشغيل ويحرره في `finally`؛ إذا كان مشغولاً يتخطى الاستعادة ويسجل ذلك.
- **B13 مصحح**: `isDecoyDomain` يشترط انتماء النطاق الأب إلى pool الحقيقي المشترك مع `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`)؛ البادئة `d<10 hex>.` مع نطاق غريب لم تعد decoy.
- **B12 مصحح**: قواعد SID 1000050 و1000051 و1000081 تستبعد `127.0.0.1` و`::1`؛ بلا إيجابيات خاطئة لـ IPv6 loopback.
- **تحصين جزئي**: `Assert-SnortScriptNotUserWritable` يفحص المجلد الأب و`ChangePermissions`/`TakeOwnership` ويرفض SIDs غير SYSTEM/Admins؛ `Write-FortressTextAtomic` يستخدم نسخة `.bak-` معاملاتية؛ `setup-snort.ps1` يتوقف إذا غاب `fortress-health.ps1` أو الأقفال؛ `revert_snort.ps1` يحترم `$env:FORTRESS_DIR`.
- **الاختبارات**: اختبارات السلوك الجديدة (A3، A1، A5، B4، B12، B13) في `npm test`. المحاكاة التي تتطلب مسؤولاً (`health_simulation.ps1`، `acl_simulation.ps1`، ACL Snort الحقيقي) ليست في `npm test`: شغلها عبر `npm run test:admin` في shell مرفوعة. يجب أن ينجح `npm test` في shell عادية غير مرفوعة؛ و`npm run test:all` يشغل الاثنين.
- **القيود**: PSL يتجاهل قواعد `*` الداخلية، ويبحث بتعقيد O(N)، ولا يحدّث نفسه تلقائياً؛ Snort 2.9 لا يفحص HTTP/3 وECH؛ التحقق كان ثابتاً ومحاكى وليس حقيقياً.
- **قيود متبقية**: لا يفحص Snort 2.9 بروتوكولي HTTP/3 وECH؛ يعمل `Snort_NetRefresh` كل 15 دقيقة لذا قد يستغرق تغيير DHCP حتى هذه الفترة؛ ملف `privacy` لا يوفر خصوصية Tor؛ الاختبارات الديناميكية محاكاة ولم تُعدَّل DNS أو جدار الحماية أو الخدمات أو المهام الحقيقية؛ PSL لقطة منزّلة يجب تحديثها؛ إذا كان AdGuard غير متاح أثناء استرجاع قواعد AI DNS Guard تُسجَّل مخاطرة متبقية في السجل. تحدّث هذه الملاحظات قيود القسم السابق حول PSL اليدوية ومتغيرات الشبكة الثابتة.

### ملحق المرحلة 4c — إصلاح C1 وC2 الناتجين عن نشر 4075f12

- **C1 مُصلح**: يبني `protect-fortress.ps1` مصفوفة `$grantArgs` بوضع كل منحة `icacls` بين قوسين، فتصبح العناصر معرّفات SID منفصلة بدل وسيط واحد مدمج؛ وإذا أعاد `icacls` رمزًا غير 0 يُطلق الخطأ وينتهي السكربت بالرمز 1.
- **C2 مُصلح**: يقارن `setup-snort.ps1` المسارين المحلولين للمصدر والوجهة في `revert_snort.ps1`؛ وإذا تطابقا يسجّل `Write-Verbose` ويتجاوز النسخ بدل الفشل.
- **الاختبارات**: يتضمن `npm test` اختبارات سلوك C1 (منح منفصلة وفشل عند `icacls` غير 0) وC2 (المصدر = الوجهة دون خطأ)؛ تستخدم الاختبارات مجلدات مؤقتة ولا تعدّل المضيف.

### ملحق المرحلة 4d — النسخ الذاتي لـ watchdog.ps1 وتمرير رمز خروج protect-fortress

- **C1b مُصلح**: ينسخ `setup-snort.ps1` الملف `watchdog.ps1` عبر `Copy-SnortRevertIfNeeded` مع المعامل الجديد `FileName`؛ وإذا تطابق المصدر والوجهة يسجّل `Write-Verbose` ويتجاوز النسخ بدل الفشل.
- **C3 مُصلح**: يتحقق `install_fortress.ps1` من `$LASTEXITCODE` بعد `protect-fortress.ps1`؛ وعند الفشل يعرض الخطأ مع الرمز وينتهي بذلك الرمز دون طباعة الرسالة الخضراء.
- **الاختبارات**: fixture جديد `tests/fixtures/fase4d_c1b.ps1` (المصدر = الوجهة دون خطأ والنسخ عند الاختلاف) واختباران جديدان في `tests/guard.test.js`.

### ملحق المرحلة 4e — harden-env-acl دون Modify للمالك وتمرير رمز خروجه

- **C1 مُصلح**: لم يعد `harden-env-acl.ps1` يمنح المالك `Modify` على `.env`؛ يزيل ACE السابق للمالك عبر `/remove:g` إن وُجد ويترك فقط SYSTEM وAdministrators بتحكم كامل. يتحقق من `$LASTEXITCODE` بعد كل `icacls` وينتهي بالرمز 1 عند الفشل.
- **التمرير مُصلح**: يتحقق `install_fortress.ps1` من `$LASTEXITCODE` بعد `harden-env-acl.ps1`؛ وعند الفشل يعرض الخطأ مع الرمز وينتهي بذلك الرمز دون طباعة الرسالة الخضراء.
- **الاختبارات**: fixture جديد `tests/fixtures/fase4e_c1.ps1` (ملف مؤقت مع ACE المستخدم الحالي، يشغّل السكربت الحقيقي ويتحقق من زوال ACE) واختباران جديدان في `tests/guard.test.js`.

### ملحق المرحلة 4f — تحذيرات test_fortress ليست فشلًا وتمرير exit في install_fortress

- **test_fortress.ps1 مُصلح**: يفصل العدادين `$failCount` و`$warnings`؛ التحذيرات المعلوماتية لم تعد تُحسب فشلًا. ينتهي السكربت بالرمز 0 إن لم توجد إخفاقات حقيقية حتى مع وجود تحذيرات، وبالرمز 1 فقط إذا `$failCount -gt 0`. الاختبارات الفاشلة أو التي بها خطأ تزيد `$failCount`.
- **install_fortress.ps1 مُصلح**: يتحقق من `$LASTEXITCODE` بعد `test_fortress.ps1` في الخطوة `[6/6]`؛ مع exit 1 يعرض الخطأ بالأحمر وينتهي بالرمز 1، ومع رموز أخرى غير صفرية يمرر الرمز، ومع exit 0 يكمل. يضيف `exit 0` صريحًا في النهاية لكي ينجح تثبيت بلا إخفاقات حقيقية.
- **الاختبارات**: اختباران ساكنان جديدان في `tests/guard.test.js` يتحققان من فصل fail/warn ورمز الخروج المعتمد على `$failCount`، ومن فحص `$LASTEXITCODE` و`exit 0` النهائي في `install_fortress.ps1`.

### ملحق المرحلة 4g — Assert-SnortScriptNotUserWritable يسمح بـ RX ويرفض write فقط

- **C1 مُصلح**: في `fortress-health.ps1`، فحص الملف الطرفي في `Assert-SnortScriptNotUserWritable` يفرّق الآن بين القراءة والكتابة؛ يرفض معرفات SID غير المميزة فقط إذا كانت تحتوي على بتات كتابة (`Write`، `Delete`، `DeleteSubdirectoriesAndFiles`، `ChangePermissions`، `TakeOwnership`، وعبر التركيب `Modify`/`FullControl`). يسمح بـ `Read`/`ReadAndExecute` ويتوافق مع فحص المجلد الأب.
- **السبب**: `C:\AdGuardHome\setup-snort.ps1` (الجذر) لديه `Users:RX` بتصميم `protect-fortress.ps1`؛ الفحص السابق كان يرفضه ويسبب فشل `setup-snort.ps1` في 6a-redeploy #3.
- **الاختبارات**: fixture جديد `tests/fixtures/fase4g_a1.ps1` (A: RX مقبول، B: M مرفوض، C: بدون Users مقبول، مع `icacls` حقيقي على ملف مؤقت) واختباران جديدان في `tests/guard.test.js`. تم تحديث fixture `fase4b_a1.ps1` لأن تأكيد `Users:Read` على الملف الطرفي كان يعكس السلوك السابق (خطأ)؛ السلوك الجديد يتحقق من قبول RX ورفض M، مكمّلًا بـ `fase4g_a1.ps1`.

### ملحق المرحلة 4h — harden-env-acl حسب SID المميز وإعادة تشغيل Snort_Notify_Watcher

- **C1 مُصلح**: يستبدل `harden-env-acl.ps1` كتلة `/remove:g $owner` بفحص معرفات SID المسموحة (`S-1-5-18`، `S-1-5-32-544`) وإزالة ACE غير المميزة عبر `/remove:g` حسب SID. السبب: في shell مرفوعة يكون `$owner` هو `BUILTIN\المسؤولون` وكان `/remove:g` يحذف ACE الممنوحة حديثًا ويترك ACE الخاص بـ `jpsca` سليمًا.
- **setup-snort.ps1 مُصلح**: بعد نشر `snort-notify.ps1`، إذا كان `Snort_Notify_Watcher` قيد التشغيل، يوقفه ثم يعيد تشغيله. السبب: `MultipleInstances=IgnoreNew` كان يمنع إعادة النشر من تحميل السكربت المحدث.
- **الاختبارات**: اختباران ساكنان جديدان في `tests/guard.test.js` يتحققان من الكتلة القائمة على SID بدون `/remove:g $owner` ومن إعادة تشغيل `Snort_Notify_Watcher`. تم تحديث التأكيد القديم في اختبار المرحلة 4e ليعكس السلوك الجديد.

### ملحق المرحلة 4i — snort-notify بدون icacls على state كـ LOCAL SERVICE

- **C1 مُصلح**: يتوقف `snort-notify.ps1` عن تطبيق `icacls` في `Initialize-NotifyQueue` على `C:\Snort\state` و`notify-queue.json`؛ لا يملك LOCAL SERVICE صلاحية WRITE_DAC على تلك المسارات الموجودة لـ SYSTEM/المسؤولين وكانت العملية تنتهي بالرمز 1 عند البدء. تنشئ الدالة فقط `notify-queue.json` فارغًا إذا كان مفقودًا؛ ويحافظ `Set-FortressSnortAcl` في `setup-snort.ps1` على ACL الخاص بـ `state`.
- **بدء مع سجل**: يُكتب أول سطر سجل (`Watcher snort-notify iniciado...`) قبل `Initialize-NotifyQueue`، والنداء داخل `try/catch` يسجل `Write-NotifyLog 'WARN'` عند الفشل دون إنهاء العملية.
- **A2 سليم**: يبقى `icacls` على `.curlcfg` المؤقت مع `*S-1-5-19:M`.
- **الاختبارات**: اختباران ساكنان جديدان في `tests/guard.test.js` يتحققان من أن `Initialize-NotifyQueue` لا يطبق `icacls`، و`.curlcfg` مع LOCAL SERVICE:M، والسجل قبل تهيئة الصف.

### ملحق المرحلة 4j — P0/P1/P2 للتدقيق، مراقب Snort قابل للنشر والوثائق

- **إصلاحات P0 (F-02، F-03، F-04)**: يعيد `snort-logrotate.ps1` تطبيق ACL المقيّد على `alert.ids` بعد كل تدوير (SYSTEM/المديرون Full؛ LOCAL SERVICE قراءة فقط)؛ يضيف `fortress-health.ps1` الملف `fortress-health.ps1` إلى خطة والتحقق من ACL مع LOCAL SERVICE:RX؛ يستخدم `Save-NotifyQueue` ملفًا مؤقتًا فريدًا بـ GUID وACL Modify (`*S-1-5-19:M` بدون FullControl)، يتحقق من `$LASTEXITCODE` ويستبدل بشكل ذري مع حذف المؤقت عند الخطأ.
- **إصلاحات P1 (F-05، F-06، F-07، F-08، F-10، F-11)**: تشغّل CI الأمر `npm test` وتزيل استثناءات Snort القديمة؛ PSScriptAnalyzer عند 0 قواعد حاجبة (إعادة تسمية `$Profile` في `failsafe_simulation.ps1` وتعطيل مبرر لـ `PSReviewUnusedParameter` للمعلمات المستخدمة داخل الدوال والمحاكاة)؛ يتم تسلسل `rotate-upstream.ps1` عبر `Global\FortressStateLock` ويخرج بالرمز 2 إذا فشل القفل؛ يطبّق `setup-snort.ps1` ACL قبل تشغيل `Snort_Notify_Watcher`، ويغطي حالتي Ready وRunning مع تحقق بعد 5 و30 ثانية، ويضيف مشغّلًا دوريًا كل 5 دقائق، وكتابة ذرية لـ `snort.conf` و`local.rules` و`threshold.conf`، ويتحقق من `$LASTEXITCODE` في `-RotateTopic` و`integrity-check -Create`؛ يراقب `snort-health.ps1` الحالة و`LastTaskResult` و`Snort_NetRefresh`؛ يرشّح `watchdog.ps1` باسم العملية ويحدّ المحاولات مع تنبيه بعد الحد ويستمد مسارات Snort من الإعدادات؛ يضيف `test_fortress.ps1` الفحص 29 لـ Snort كتحذير اختياري؛ يتم التحقق من `$LASTEXITCODE` في `setup-unbound.ps1` و`protect-fortress.ps1` و`protect-env-secrets.ps1` و`install_fortress.ps1`.
- **إصلاحات P2 (F-12، F-13، F-14، F-15، F-17، F-18)**: توثّق ملفات `AUDITORIA` الـ 12 وجود `-SkipEnvAcl`؛ يضيف `snort-notify.ps1` نوع `InnerException` دون أسرار، ويوازن `suppressedBySid` عند الإدراج في القائمة ويوثّق `SNORT_NTFY_STRICT_TOR`؛ لا يحسب `decoy_dns.js` رمزي `ENOTFOUND`/`ENODATA` كإخفاقات متتالية؛ يزيل `uninstall_fortress.ps1` مهام Snort الأربع؛ يستخدم `dns-probe.js` و`ai_dns_guard.js` مولّد أرقام عشوائية تشفيريًا.
- **مؤجّل إلى 4k**: F-10 (التراجع الأسي الكامل لإعادة تشغيل watcher مع إبقاء أساس 180 ثانية وسقف 3 محاولات)، F-16 (IPv6 DoH في nftables)، F-19، F-20، F-23، F-24، F-25، F-26، F-27 وF-28 (merge والإصدار وpush وrelease).
- **الاختبارات**: يوسّع `tests/guard.test.js` المجموعة باختبارات ثابتة وسلوكية لـ F-02..F-18؛ ينجح `npm test` (109 اختبار) و`lint:ps` و`PSScriptAnalyzer` بلا قواعد حاجبة ومدقّقات الإعدادات والروابط والإصدار وi18n وMarkdown.

### ملحق المرحلة 4k — تصحيح كامل قبل الإصدار

- **العوائق (F-29، F-30، F-31)**: يتجاهل `snort-health.ps1` القيمة `2147946720` (`0x800710E0`) فقط عندما تكون `Snort_Notify_Watcher` بحالة `Running`؛ يتم نشر `verify_snort.ps1` عبر `install_fortress.ps1` و `setup-snort.ps1`؛ يدخل `uninstall_fortress.ps1` في `$scriptsToCopy` ويخرج من استبعادات CI مع تبرير `install_fortress.ps1`.
- **المهم (F-16، F-32، F-34، F-10، F-19)**: يحجب nftables كشف DoH عبر IPv6 على 443/TCP و UDP؛ يزيل PSSA استبعاد `PSAvoidUsingInvokeExpression`؛ يحذّر `rotate-upstream.ps1` عند تعذر كتابة الحالة؛ يطبق `watchdog.ps1` تراجعًا أسيًا 180/360/720 ثانية بحد 3 محاولات؛ اختبارات السلوك في `tests/fixtures/fase4k_behavior.ps1`.
- **الوثائق (F-35، F-33، F-20)**: 109 اختبارات فعلية، وREADME بـ 56 قاعدة و 29/29، وتصحيحات ترجمة في ملاحظات الإصدار.
- **مؤجل**: F-25 و F-26 و F-28 وبقايا F-36 (والتحقق الديناميكي لم يُنفّذ).

### ملحق المرحلة 4l — تصحيحات الأمان والسلامة v2.3.1 (الفرع fix/v2.3.1-fase4l)

- **الأمان والسلامة (A-01، A-02، A-04، A-05، A-06، A-07، A-09، A-10، A-11، A-17، A-18، A-19، A-20، A-21، A-22، A-23، A-24)**: `decoy_dns.js` بلا آثار جانبية عند الاستيراد؛ تدفق `-RefreshNetwork` في Snort مغلق ومُتحقق منه بـ `snort.exe -T`؛ أولوية `$PSScriptRoot` والوضع المستقل؛ `snort-health.ps1` بتواريخ ISO-8601 UTC ومصفوفات JSON من 0/1/عدة عناصر في PowerShell 5.1؛ استرجاع `revert_snort.ps1` دون manifest غير متسق؛ قاعدة UDP 5350؛ نسخ ACL قابلة للتحقق؛ أسرار دون نسخ `.env` نصية ومع DPAPI roundtrip؛ محلل `.env` آمن؛ DPAPI fail-closed (رمز الخروج 4/5) وملفات tor/speed/censorship/privacy؛ تطبيع النطاقات وحكم `MALICIOUS` الدقيق؛ SHA-256 إلزامي لـ Unbound؛ المسارات والأخطاء في `instalar-todo.ps1`؛ obfs4 دون أحرف تحكم؛ StateLock في `fortress-doctor.ps1 -Fix`؛ تحديث manifest AdGuard Home في `AdGuardHome.exe` فقط بعد التحقق من المصدر وSHA-256 وAuthenticode والموقّع والإصدار والنسخ مع backup وrollback؛ nftables برفض UID الجذر ومعاملة واحدة و`nft --check` و`trap EXIT`.
- **التزامن وIPv6 (A-13، A-14، A-15)**: mutex مشترك بـ DACL صريحة وملكية الخيط وإعادة دخول مضبوطة وتحرير مزدوج آمن؛ كشف IPv6 بالحالات `Disabled` و`EnabledNoConnectivity` و`Operational` و`Partial` و`Unknown` والقيم `0` و`0x20` و`255` و`-1` و`0xFFFFFFFF` و`null` وخطأ القراءة؛ `::1` فقط إذا كان AdGuard يستمع ويحل DNS المحلي عبر IPv6.
- **الاختبارات وCI (B-01، D-01/D-02)**: fallback لـ `FORTRESS_DIR` في `test_fortress.ps1`؛ مهمة `windows` في CI مع PowerShell 5.1 وفحص الصياغة وتعارض المعاملات وPSScriptAnalyzer والاختبارات؛ fixtures `fase4l_*.ps1`؛ 124 اختباراً.
- **التحقق والنطاق**: `npm test` (124/124) و`npm run test:admin` و`npm run lint:ps` (66 ملف `.ps1` بترميز UTF-8 BOM) وصياغة JavaScript وBash و`validate:config` و`check:version` و`check:i18n` و`check:md` و`check:links` و`git diff --check` ناجحة. التغييرات غير مُودعة على الفرع، ولم يُلمس مضيف الإنتاج ولم يتم نشر أو إصدار. مؤجل إلى v2.3.2: A-08 الكامل، B-02، A-25، A-26، ترحيل Docker/Snort، تنظيف النسخ الاحتياطية والملفات القديمة، التنظيف الشامل لـ `catch {}`، الترجمة الشاملة وإعادة الهيكلة العامة.
