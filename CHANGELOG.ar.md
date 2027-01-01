# التغيير

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

وسيتم توثيق جميع التغييرات الملحوظة في هذا المشروع في هذا الملف.

ويستند الشكل إلى [استمر في التغيير](https://keepachangelog.com/es-ES/1.0.0/)وهذا المشروع يلتزم [Smantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### الإصدار 3.0.0 — حصن DNS + Fortress XDR المحلي v4.5.2 + Snort بـ 76 قاعدة + تجديد شامل

- **دمج منصة Fortress XDR المحلية (`fortress-xdr/`، v4.5.2):** شيفرة مصدرية كاملة دون ملفات ثنائية أو نماذج ثقيلة في Git: واجهة loopback `127.0.0.1:18443` برمز Bearer 256 بت، 4 محركات ONNX (`dga_cnn`، `tunnel_lgbm`، `pe_lgbm`، `behavior_iforest`) مع تحقق SHA-256 fail-closed (`xdr_integrity.py`)، 400 قاعدة Sigma، محرك YARA كسول (TTL 120 ثانية)، قارئ **Sysmon أصيل عبر `wevtapi.dll`** دون عمليات فرعية لـ PowerShell (`xdr_sysmon.py`)، وتفعيل `<NetworkConnect onmatch="exclude">` في `sysmon-fortress.xml`، ومستشعر **بث JA4** (`tshark`)، وكاشف **تجاوز DNS** (Sysmon 3 مقابل 22 + ذاكرة `Dnscache` + إزالة تكرار 60 ثانية)، و**فحص الذاكرة Memscan RWX** المتوافق مع HVCI، و**مخطط زمني** مقاوم للإنذارات الكاذبة، ومرشح صارم للثبات في السجل، و**نموذج LLM 8B عند الطلب** (`Foundation-Sec-8B` + محامي الشيطان) مع قفل `_start_lock` وتنظيف عمليات `llama-server.exe` اليتيمة و**0 MiB VRAM في الخمول**.
- **توسيع AI DNS Sentinel (`scripts/ai_dns_*.js`):** وحدات جديدة تشمل `ai_dns_features.js` (18 إشارة: DGA، التصيد/الحروف المتشابهة، الأنفاق، Fast-Flux، الاتصالات الدورية)، `ai_dns_baseline.js`، `ai_dns_feedback.js` (مع احترام القائمة البيضاء)، `ai_dns_llm.js` و`ai-fortress-triage.ps1` مع جسر نحو Fortress XDR `:18443` وتنقيح صارم خارج `AI_MODE=full`.
- **توسيع Snort IDS من 56 إلى 76 قاعدة (`config/local.rules` و`extras/snort/local.rules` و`threshold.append`):** 20 قاعدة جديدة (`SID 1000114`–`1000133`) مُتحققة عبر `snort.exe -T` تغطي تسريب DoH عبر TCP/UDP `443` وSNI، واستعلامات DNS الضخمة عبر UDP (الأنفاق)، واندفاعات DNS عبر TCP، وتسريب `.onion`، ومنافذ C2 الحديثة (Cobalt Strike/Sliver/IRC)، والحركة الجانبية (WinRM `5985/5986`، WMI/RPC `135`، SMB `445`، Kerberos/LDAP)، وأدوات LOLBins (`CertUtil`، `BITS`، `HTA`/`VBS`، `.dll`/`.msi`)، واندفاعات NTP.
- **تحصين ACL واستقرار الشبكة:** تزيل الدالتان `Grant-Acl` (`scripts/repair-system.ps1`) و`Set-FortressPathAcl` (`scripts/fortress-health.ps1`) تلقائيًا إدخالات ACE الصريحة المتبقية للحسابات المحلية (`S-1-5-21-...`)؛ إضافةً إلى تحسينات المرحلة 4l وWatchdog v3.1 المتدرج والتدوير التفاعلي في `doh-tor-bridge.js`.
- **CI/CD وCodeQL v4 والتوثيق وخارطة الطريق:** ترقية سير العمل إلى إجراءات Node 24 المثبّتة بـ SHA + **CodeQL v4 (JavaScript + Python)**، و**174 اختبارًا مؤتمتًا** (`140` حارس + `11` ذكاء اصطناعي + `3` مشرف + `20` اختبار pytest لـ XDR)، وتجديد شامل بـ 12 لغة لملفات `README` و`ARCHITECTURE` و`THREAT-MODEL` و`ROADMAP-5.0.0` و`SNORT_WINDOWS_INTEGRATION` و`AUDITORIA` و`RELEASE-NOTES` وويكي GitHub، إضافة إلى **28 تذكرة RFC (`#6`–`#33`)** و**5 معالم (Milestones)** و`tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### الإصدار 2.3.0 — التدقيق الشامل 3–4k

- **الملخص التنفيذي**: يدمج مراحل التدقيق الشامل 3 و4 و4b–4k (أكثر من 12 commit من `1dba99e` إلى `87e2f21`) على الأساس 2.2.10، مع خصوصية fail-closed، وACL لـ Snort حسب النطاقات، وأقفال عامة بدون `Users`، وDoH على IPv6 في nftables، ووثائق بـ 12 لغة.
- **العوائق المحلولة (F-01..F-31، حسب الفئة)**: الأمن والخصوصية (fail-closed افتراضيًا، تحقق HTTP 2xx، تنقية الترويسات، عزل SOCKS)؛ التزامن والأقفال (`Global\FortressStateLock`، watchdog، المحلل وfailsafe)؛ الأذونات والنشر (ACL صارمة مُتحققة، فحص `$LASTEXITCODE`، نشر `verify_snort.ps1` و`uninstall_fortress.ps1`)؛ Snort (threshold، mutex، القواعد والإنذارات الكاذبة)؛ والجودة (CI، PSSA، i18n ضد القوالب والمدققات).
- **تغييرات السلوك**: أصبح failsafe افتراضيًا fail-closed والوضع الطارئ يتطلب `FAILSAFE_ALLOW_FAILOPEN=1`؛ تُطبق ACL الخاصة بـ `C:\Snort` حسب النطاقات مع RX على السكربتات؛ تزيل الأقفال العامة `Users`؛ يحظر `nftables-fortress.sh` DoH على IPv6 في 443 TCP/UDP؛ ينشر `install_fortress.ps1` و`setup-snort.ps1` الملفين `verify_snort.ps1` و`uninstall_fortress.ps1`؛ يبقى PSScriptAnalyzer بدون عوائق.
- **ملفات جديدة**: `config/public_suffix_list.dat` (PSL حقيقية للحارس) و`verify_snort.ps1` منشور في `C:\AdGuardHome` و`C:\Snort`.
- **مؤجلة بعد الإصدار**: F-25 (ملخصات Docker)، F-26 (المخاطر الكامنة)، F-36 (تنظيف المضيف) و4k-mini-3 (4 ملاحظات ثانوية).

## [2.2.10] - 2026-12-18

### المراحل 4–4j — التدقيق الشامل ومراقب Snort القابل للنشر والوثائق (2026-12-20)

- **المرحلة 4 (`1dba99e`)**: تصحيح جنائي لعيوب التدقيق `e8a597b`: failsafe حسب الملف الشخصي، ACL صارم في `repair-system.ps1` و`protect-fortress.ps1`، IPv6 في failsafe، `event_filter` لـ Snort وتوثيق القواعد السبع الأساسية بـ 12 لغة.
- **المرحلة 4b (`4075f12`)**: تصحيح موجّه: قفل مستقل `Global\FortressAnalyzer` منفصل عن watchdog، و`fortress-health.ps1` والأقفال الإلزامية في `setup-snort.ps1`، وخطة ACL لـ Snort حسب النطاقات.
- **المرحلة 4c (`2cb25ea`)**: يبني `protect-fortress.ps1` وسائط `icacls` بمنح منفصلة وينقل رمز الخروج؛ ويتجنب `setup-snort.ps1` النسخ الذاتي لـ `revert_snort.ps1`.
- **المرحلة 4d (`bfaf825`)**: نسخ `watchdog.ps1` الذاتي عبر `Copy-SnortRevertIfNeeded -FileName`؛ وينقل `install_fortress.ps1` رمز خروج `protect-fortress.ps1`.
- **المرحلة 4e (`4302a87`)**: لا يمنح `harden-env-acl.ps1` صلاحية Modify للمالك، ويزيل ACE الخاص به ويتحقق من `$LASTEXITCODE`؛ وينقل `install_fortress.ps1` رمز الخروج.
- **المرحلة 4f (`e445c48`)**: يفصل `test_fortress.ps1` بين الإخفاقات والتحذيرات، ويعتمد خروجه فقط على `$failCount`؛ ويتحقق `install_fortress.ps1` من خرجه وينتهي بـ `exit 0` صريح.
- **المرحلة 4g (`81e22e5`)**: يسمح `Assert-SnortScriptNotUserWritable` بـ RX ويرفض فقط صلاحيات الكتابة لمعرّفات SID غير المميزة.
- **المرحلة 4h (`73c30ac`)**: يزيل `harden-env-acl.ps1` صلاحيات ACE حسب SID المميز ويكون محايدًا تجاه الرفع؛ ويعيد `setup-snort.ps1` تشغيل `Snort_Notify_Watcher` بعد نشر السكربت المحدّث.
- **المرحلة 4i (`7a3744f`)**: لا يطبّق `snort-notify.ps1` الأمر `icacls` على `state` أو القائمة بصفة LOCAL SERVICE؛ ويكتب سجل البدء قبل تهيئة القائمة ويلتقط الفشل بـ `WARN`.
- **المرحلة 4j (هذا الفرع)**: إصلاحات P0/P1/P2 (F-02..F-15، F-17، F-18): ACL لـ `alert.ids` بعد التدوير، و`fortress-health.ps1` في ACL بصلاحية RX، وقائمة ذرية بـ Modify، وCI بـ `npm test`، وPSSA بلا قواعد حاجبة، وقفل في `rotate-upstream.ps1`، وتشغيل watcher بعد ACL مع Ready/Running ومشغّل 5 دقائق، ومراقبة مهام Snort، و`$LASTEXITCODE` في ACL والسلامة، و`InnerException` بلا أسرار، وموازنة `suppressedBySid`، وتجاهل `decoy_dns.js` لـ `ENOTFOUND`/`ENODATA`، وإزالة مهام Snort وRNG تشفيري؛ ووثائق بـ 12 لغة و109 اختبار. مؤجّل إلى 4k: F-16، F-19، F-20، F-23..F-28 والتراجع الأسي الكامل.
- **المرحلة 4l (هذا الفرع)**: تصحيحات v2.3.1 (A-01، A-02، A-04، A-05، A-06، A-07، A-09، A-10، A-11، A-13، A-14، A-15، A-17، A-18، A-19، A-20، A-21، A-22، A-23، A-24، B-01 وD-01/D-02): `decoy_dns` بلا آثار استيراد، `-RefreshNetwork` مغلق مع `snort.exe -T`، IPv6 بحالات و`::1` فعّال، mutex بملكية، نسخ ACL وأسرار DPAPI fail-closed، manifest انتقائي لـ AdGuard Home مع backup وrollback، nftables ذري مع `nft --check`، CI لنظام Windows و124 اختباراً. مؤجل إلى v2.3.2: A-08 وB-02 وA-25 وA-26 وإعادة الهيكلة.
- **المرحلة 4k (هذا الفرع)**: F-29/F-30/F-31 (نشر `verify_snort.ps1` و `uninstall_fortress.ps1`، الفحص الخاطئ `2147946720` فقط عندما يكون watcher Running)، F-16 (DoH عبر IPv6 في nftables)، F-32 (PSSA بدون استبعاد `Invoke-Expression`)، F-34 (تحذير عند تعذر كتابة الحالة)، F-10 (تراجع أسي 180/360/720 ثانية)، F-19 (اختبارات السلوك)، F-33/F-35/F-20 (وثائق 12 لغة، 56 قاعدة، 29/29، 109 اختبارات). مؤجل: F-25 و F-26 و F-28 و F-36.


### المرحلة 3 — الإصلاح الجنائي والتحقق (2026-12-19)

- **Failsafe وACL**: التحقق من القواعد حسب الملف التعريفي والإعداد، DNS لنظامي IPv4/IPv6 بحالات نجاح وجزئي وفشل، تنبيهات خارج القفل، تحليل حقيقي بعد تشغيل AdGuard، قراءة CRLF لـ `.env`، وACL صارمة مُتحقَّق منها في `repair-system.ps1` لـ `config` و`data` و`logs`.
- **AI DNS Guard وSnort والتزامن**: حفظ الحجر بعد `set_rules` مع الاسترجاع والكتابة الذرية، تحقق RFC وPSL حقيقية، إخفاء السجلات، تثبيت Snort في التخطيطين مع فشل صريح عند غياب الخدمة، sidecar SHA-256 إلزامي، `Snort_NetRefresh` كل 15 دقيقة، mutex مع DACL صريحة وتهدئة GoodbyeDPI.
- **الدين التقني والاختبارات**: إصلاح اقتباس curl، تقليل ضجيج Decoy DNS (افتراضي 90–240 ثانية)، متغيرات شبكة Snort الديناميكية، و59 اختبار Node مع محاكاة AI Guard وfailsafe وmutex وACL وتخطيطات Snort في `tests/fixtures`.

### تصحيحها (مراجعة حسابات مغلقة)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` I wrote `Password:` empty because line 164 was still using `$Password` (eliminated from migration to `-InputFile`). الآن إستعملْ `$panelSecret`، يُوضّحُ المتغيرَ إلى الذاكرةِ مباشرةً بعد كتابة الملفِ ويُدقّقُ `$LASTEXITCODE` بعد `icacls` (إذا فشلت ACL، يُحذفُ الملفَ ويُجهضُ قبل كتابة كلمة السرّ).
- **`scripts/snort-notify.ps1`**: يستعاض عن عبارة غير موجودة `S-1-5-32-519` SID من `S-1-5-32-544:F` (مديرون) في مركز مكافحة الإرهاب `.curlcfg` ملف زمني، الملف مُنشأ فارغاً `icacls` وفقط URL/token إذا `$LASTEXITCODE` و إلا تم حذفها و إعادتها `acl-failed`. `Save-NotifyEnv` أيضا التحقق من القانون الجنائي قبل الكتابة `notify.env`.
- **`scripts/instalar-todo.ps1` and `scripts/preparar-config-inicial.ps1`**: أي دعوة إلى `icacls` حول الملفات الإلكترونية أو `.env` تدقق `$LASTEXITCODE` قبل كتابة الأسرار.
- **`tools/check-ps-syntax.ps1` and `tools/check-ps-param-collisions.ps1`**: They exclude `.git`, `node_modules` and `dist` and so `npm run lint:ps` returns 0 with installed dependencies. The IQ applies the same filter to parseus, BOM and PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: New `-Pause` parameter and automatic final pause at interactive executions (outside `COMPROBAR.cmd` / npm) to read the 28 / 28 summary before the elevated window is closed.
-  **`tools/check-i18n.py` Anti-stub**: Prohibition of Summary Marks, Requires Section Parity `##` (80 في المائة)، الطول والفقرات الفعلية مقابل الإسبانية، والتحقق من ذلك `README`, `AUDITORIA`, `CHANGELOG` و `RELEASE-NOTES` وقد تم الإعلان عن النسخة الحالية بجميع اللغات الـ 12.
-  **الترجمة الكاملة**: يستعاض عن 36 خلاصة `de` / `el` / `sv` بالترجمة الكاملة للأسر الـ 12 والمتغيرات الحديثة `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` مجمدة عند 2.2.3 `README.en.md` توصي `INSTALAR-TODO.cmd`; `AUDITORIA*.md` مُستكملة إلى v2.2.10.
- **Wiki**: 12 لغة كاملة لجميع الصفحات التقنية (دون تغطية موجزة من 22 خطا) مع نقابة مختارة، وميرميد، ووصلات داخلية صالحة.
- **Parity and operation**: `.gitattributes` sets `*.ps1`, `*.cmd` and `*.rules` at CRLF and `C:\Snort` SHA-256 Hashes match 100% with the Rep. `VER_SNORT.exe` (Visor WinForms of `jpscalero/snort-fortress` v1.1.0, without signature) was withdrawn from `C:\Snort` after backstopping and document. Reformed manifold with `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (valid sign of Adcare Software Limited) and document the difference with an installer fat v1.0.0.

## [2.2.9] - 2026-12-18

### تصحيحها (الأمن والخصوصية)

- **`scripts/snort-notify.ps1` فاشل - مغلق**: With Active `ViaTor` لم يعد `https-direct` التراجع الصامت `ntfy`)د(الارسال المباشر يتطلب صراحة `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` إذا فشل (تور) `[WARN]` مع أحداث مشفرة ومميزة ذات تجديد محدود`--max-time 8`)ج(الاختراع عشوائيا`IsolateSOCKSAuth`و 60 غراماً مبرداً مسجلاً برمز وحدث بارزين `config/.env.example` الوثيقة `SNORT_NTFY_STRICT_TOR=1`.
- **Cryptographically verified installer (`scripts/descargar-componentes.ps1`)**: Reported versions and SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) and Authenticode validation of the `AdGuardHome.exe` (`Adguard Software Limited`) firmer before withdrawing or deploying any discrepancy aborts with code 1.
- **أوامر صفر مخفية على الإنترنت**: `instalar-todo.ps1`, `asistente-adguard.ps1` و `preparar-config-inicial.ps1` مُنحت كلمة سر للملف الإلكتروني مع شركة ACL `SYSTEM` / `Administradores` دمرت `finally`. `PANEL-CREDENCIALES.txt` و `.env` يولد بـ "أي سي إل" مقيد `-SkipEnvAcl`.
- **Stability (`scripts/failsafe-dns.ps1`)**: صواريخ من طراز UDP DNS مع `TimeoutMs=6500` (bigger than `upstream_timeout`), several rounds with `ProbeAttempts` / `ProbeDelaySeconds` and extra service check and SOCKS 9050 before opening anti-escape rules.
- **Snort unified**: `1000103` (`dsize:>512`و `1000110` - `1000112` (`pcre` القواعد الملزمة بالتمديد الفعلي `snort-logrotate.ps1` purga login NSSM (conserves 10) and broken `snort-notify.log` mutex `Global\FortressSnortService` بين `watchdog.ps1` و `snort-health.ps1` `setup-snort.ps1` السجلات `Snort_Health` و `AdminOnly=1` في الساعة Npcap `extras/snort/*` هي `scripts/` اللفافات `verify_snort.ps1` و `snort-manager.ps1` تمت مواءمتها `jpscalero/snort-fortress` v1.1.0.
- **CI and PSSA**: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` at 0, `tools/check-version.py`, `tools/check-links.py` and `tools/check-i18n.py` integrated.
- **Documentation**: Reacted links (`ROADMAP`, `LIMITS`), consistent version 2.2.9 and**cover 12** languages in the 21 documentary families and in the Wiki.

## [2.2.8] - 2026-12-18

### تصحيح

- **`scripts/test_fortress.ps1` بدون مدير أنتجت حشرات زائفة (التزام) `e3487c3`)**: عندما يهرب من غير مكتمل PowerShell (بول) `C:\AdGuardHome`"المحمية لم تقرأ و تتشاور مع "الولوج المُحقّق" و "المُقَرّع" علامة 21/28 حتى لو كانت المعدّات على ما يرام `AdGuardHome.exe` غرفة الطوارئ عند الشيك 20 `Get-Acl` /الانتعاش في الطابق 21 مع "الحفر المجهزة" في الشيك 23 مع "جسر توقف"`WindowsPrincipal.IsInRole`(وإن لم يكن الأمر كذلك، يُعاد التصرف في نافذة مرتفعة مع (أوك`Start-Process -Verb RunAs`, `-NoExit` للحفاظ على الناتج و ينتهي بالرمز 1 إذا ألغي الارتفاع، يشير إلى استخدام `COMPROBAR.cmd` أو PowerShell:: التحقق من 16 استخداما `$env:FORTRESS_DIR` (عن طريق الخطأ) `C:\AdGuardHome`و `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` تجنب الإجهاض بالإذن لا تغيير في الشيكات الأخرى `COMPROBAR.cmd`.

### تحقق

- **Real equipment (2026-12-18)**:)28(`test_fortress.ps1`**28 / 28**و `integrity-check.ps1 -Verify`**49 لم تتغير الملفات** `integrity-check.ps1 -Create`.QAIQZ regenerated `fortress.manifest.json` and `config\baseline` بعد نشر `C:\AdGuardHome\test_fortress.ps1`. CI and CodeQL green at `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### مضاف إليها

-  **23 قاعدة محلية جديدة `SID 1000090` – `1000112` Rev (1)**: SSH gross force (`1000090` and RDP (`1000091` المسح المشترك للموانئ `1000092` (SYN) `1000093` and Flood ICMP ((`1000094` ضد الآلة المحمية، الوصول عن بعد من خارج الشبكة (LAN) `1000095` &apos; &apos; نفقات الإنترنت عن طريق شبكة &quot; تيلينت &quot; `1000096` FTP `1000097` (SMB) `1000098` (RDP) `1000099` SSDP / UPnP `1000100` and VNC () `1000104` &apos; &apos; الميناء الخلفي/الميناء جيم-2 الخارج (`1000101` and innings (`1000102` أعلى (أ) `1000103`)أ(المستخدمون؛ `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108` و `Go-http-client` (`1000109`)أ(عمليات التنزيل `.exe` (`1000110`), `.ps1` (`1000111` و `.bat` (`1000112` المجموع:**55 قاعدة** في `config/local.rules` و `extras/snort/local.rules`.
- **مدير شركة Snort IDS`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: Conole program with 12 options (status, alerts, rules and search by SID, formation, verification, service, circulation, ntfy الإخطارات، والنزاهة، والتقرير الكامل، والمهام، والمساعدة المفصلة) `-Opcion N` مباشرة `-Lineas`, `-Sid` و `-VerifyArgs`.
- **مرشحات مضادة للإزعاج من أجل مرشحات جديدة** القواعد: `extras/snort/threshold.append` و `C:\Snort\etc\threshold.conf` الحد الأقصى لكل مادة جديدة من الأجهزة المتفجرة المرتجلة حسب المصدر `1000090` - `1000095`120 غرام `1000096` - `1000112`).
- **Multicast local at `HOME_NET`**: وتستخدم شركة `config/snort.conf.template` `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` بحيث لا تتطابق شبكة LAN SSDP/ UPnP مع `!$HOME_NET` ولا تتقيد بقاعدة `1000100`.

### تصحيح

- **False positive SSDP/ UPnP**: `1000100` القاعدة المميزة لحركة المرور المحلية `239.255.255.250:1900`بإضافة `224.0.0.0/4` في `HOME_NET` توقّفْ عن تنبيه المُتعدّدِ المشروعِ.

### تحقق

- **Snort 2.9.20 in production (2026-12-18)**: `snort -T` OK with**55 rules**; `SnortIDS` `Running` and Reported actual shooting of `1000090` (SSH gross force at Loopback), `1000101` (port 4444), `1000105` (User-agent curl) and `1000110` (download) `.exe`); Local SSDP no longer generates alerts `1000100`; `verify_snort.ps1`**28 / 28 OK** and directly tested manager (options 1-4, 10-12) and with interactive menu.

## [2.2.6] - 2026-12-18

### تصحيح

- **Snort monitoring with Rev 3 (`verify_snort.ps1`)** القواعد: يُرسل اختبار HTTP طلباً مع `Host: wpad` لتفعيل `1000071` SID (SID)`content:"wpad"; http_header`تحقق من `1000072` SID (SID)`/wpad.dat` في الساعة `http_uri`ويحرك برنامج العمل الإقليمي`1000040`اختبار للوبباك ضد `$LOCAL_IP:3389`الذي هو الوجهة الفعلية للقاعدة، قبل أن يُختبر برنامج الحماية على البوابة WPAD مع `Host: facebook.com`إذاً كلا الشيكين أعطا (آفيسو) بينما تعمل القواعد
- **Unified local rules (`config/local.rules`, `extras/snort/local.rules`)**: وللنسختين نفس القواعد الـ 32 المنقحة في نظام ASCII، وتستخدمان نظام `$GATEWAY_IP` في DNS (`1000050` / `1000051`) للهرب بدلا من قواعد ثابتة للشركة. `scripts/setup-snort.ps1` and `scripts/instalar-snort-opcional.ps1` install the same set.

### تحقق

- **Snort 2.9.20 production (2026-12-18)**: `SnortIDS` الخدمة`Automatic`, `Running`), `snort.exe` تم تفعيلها `alert.ids` تنمو `Snort_Health`, `Snort_LogRotate` و `Snort_Notify_Watcher` المهام الصحيحة `integrity-check.ps1 -Verify` حسنا (49 ملفا) `verify_snort.ps1`**28/28 OK**- التصاريح الموروثة `C:\Snort\snort-notify.ps1` أُعيدت (أُتيحت فقط) `SERVICIO LOCAL` واختبار الدفع اليدوي المغلق.

## [2.2.5] - 2026-12-18

### تصحيح

- **Failsafe DNS with actual resolution probe (`scripts/failsafe-dns.ps1`)**: كما تقوم شركة AdGuard Home بفتح ميناء 53 (TCP) بإجراء مشاورة حقيقية بشأن الأسماء المعروفة (UDP 53 to `127.0.0.1`). If AdGuard responds but does not solve (DoH / Tor bridge), move to**emergency mode** (public DNS `1.1.1.1` / `1.0.0.1` and anti-leaking rules) so as to avoid leaving equipment without the Internet. ومرة أخرى، لا تصلح إلا أسلوب القلعة (`127.0.0.1` + القواعد). قبل ذلك، سقط من (تور) مع (أدغارد) على قيد الحياة ترك الـ (دي إن أي) بدون أي رد والكمبيوتر بدون إنترنت
- **Reinitiation of Tor by Failed Output (`scripts/watchdog.ps1`)**إذا كشفت مراجعة الحسابات في نهاية المطاف ناتج (تور) في مراجعتين متتاليتين SOCKS5 9050 ميناء لا يزال مفتوحاً، وإعادة ضبط `tor` خدمة مع إنتظار 5 دقائق بين إعادة بدء تشغيلها، بمجرد إعادة بدء تشغيلها فقط إذا أغلق المرفأ 9050.

### تحقق

- **المعدات الحقيقية (2026-12-18)**: `scripts/test_fortress.ps1` Suite da**28 / 28**النصوص المعاد نشرها التي اتبعت نسخا سابقة (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`تم تحديثها، مع SHA-256 `integrity-check.ps1 -Create` (49 ملفا) أعيد تجديدها `data\adguard-home.sha256` تم تحديثه حتى تاريخ التوقيع AdGuard Home v1.0.2. DNS, HTTPS, Tor, DoH تم اختبار الجسر والمراقبة

## [2.2.4] - 2026-12-14

### مضاف إليها

- **One step installation (`INSTALAR-TODO.cmd`)**: للمبتدئين تحميل
AdGuard Home, Tor and GoodbyeDPI from their official pages, complete
مساعد AdGuard Home من قِبَل مكتب التحقيقات الفدرالي (بدون بروزر)، الحُصن المُطلِق
تركيب الخدمات والتحقق من النتيجة الشخير اختياري
سؤال في النهاية
- **`scripts/descargar-componentes.ps1`**: تنزيل وتفريغ AdGuard Home,
Tor Expert Bundle and GoodbyeDPI. الدعم غير القوي `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: يخلق المستعمل وكلمة السر
مع `/control/install/configure` وتحتفظ بوثائق التفويض
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: اركضوا 8 خطوات واكتبوا
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**and**`extras\snort\`**: التكامل
شخير فقط إذا تم تركيبه بالفعل. إن كانت مفقودة، سيظهرون الدليل وهم لا يخطئون
- **`LEEME-PRIMERO.txt`**: 4 خطوات قصيرة داخل الطرد

### تغير

- The outstanding translations of `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` و `docs/LINUX` وتدرج في المستودع 10 لغات.

### الأمن

- كلمة السر **الفريق لم يعد مكتوباً في** سجلات التركيب
(`instalar-todo.log`) يبقى فقط `PANEL-CREDENCIALES.txt` وفي
`config\.env`.

## [2.2.3] - 2026-12-14

### مضاف إليها

-  **Native integration of Snort 2.9.x Win64 IDS at Windows 11 `config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Retirement in passive IDS mode into the LAN physical adapter via Npcap (`LoopbackSupport=1`, `checksum_mode: none` تتعايش مع `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53` و `tor` (`127.0.0.1:9050`).
  - 27 قاعدة محلية `SID 1000001` – `1000081` () بالنسبة للمجالات الخاضعة للرصد، شركة CMI في شركة LAN، الماسحات الضوئية للناغم (SYN/FIN / XMas / NUL / حمولة)، SSH `:22` (RDP) `:3389` DNS / DoT خارج أدغارد/تور، اكتشاف محلي mDNS / LLMNR / NBT-NS والهجمات WPAD.
  - `SnortIDS` persistent service with NSSM, monitoring and self-recovery at `scripts/watchdog.ps1`, automatic log circulation (`snort-logrotate.ps1`), 1-click voucher (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) and clean reversion (`revert_snort.ps1`).
  - إخطارات الدفع المصدق عليها DPAPI (`LocalMachine`وأجهزة تنقيب عالية `ntfy` الموضوع من خلال Tor SOCKS5 (`snort-notify.ps1`مع *الحد الأقصى للمعدل*)20(S/60 s by SID and raffle top(and internal IPv4 / IPv6 IQ sanitization.

## [2.2.2] - 2026-12-02

### مضاف إليها

- **Butstrap AdGuard Home `v1.0.0` SHA-256`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**التحميل أو التحديث تلقائيا `AdGuardHome.exe` إلى `v1.0.0` عن طريق التحقق من صحة مسؤوله SHA-256 h، تراجع/تدحرج وتحقق `--check-config` بدون لمس `AdGuardHome.yaml`, `.env` و `data/`.

### تغير

- **دوكر استكمل AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: استكمال `adguard/adguardhome:v0.107.80` ملصق `adguard/adguardhome:v1.0.0` المحلية `fortress-tor:2.2.2` صورة

### تصحيح

- **False`AVISO` at `AdGuardHome_Fortress_Failsafe` 14 check (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Record `-AtStartup` with 3650 day `-RepetitionDuration`, run `AdGuardHome_Fortress_Failsafe` after installing to validate the first run as `SYSTEM`, and manage `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) at check 14 showing the hexadecimal code if there was an actual malfunction.

## [2.2.1] - 2026-12-01

### تصحيح

-  **الجدار الناري مع ملف موجز `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: إصلاح كتلة النواتج `53/UDP+TCP` حول `unbound.exe` بينما ينشط أو يفحص الملف التصحيحي `privacy` عن طريق تعديل القواعد حسب الشكل `AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` و `--unbound-uid` في `nftables`).
- **Anti-DoH policies and privacy for Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Expand `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` and `WebRtcIPHandlingPolicy` to Brave (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **ملء النماذج AdGuard Home و Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: deactivated `hostsfile_enabled` و `handle_ddr`, `statistics.interval` (أ) `24h` وتضيف مضادة للإنكار (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` و `harden-short-bufsize: yes` في Unbound.
- **Tor `torrc` as specified (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min with `IsolateSOCKSAuth`) and withdrawal from `CircuitBuildTimeout 10` ignored by `LearnCircuitBuildTimeout`.
- **Sentinel AI with clear and quarantined TTL (TTL)`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` فقط المتاجر `hmac:` حفر مع الملح والهاتف 24 ساعة (الهجرة من الملفات الموروثة) `blockDomain()` يدير الحجر الصحي المختوم مع الإنهاء (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **External List Auditors (`scripts/audit-filter-lists.ps1`)**: Inspected filter caches at `data/filters` to detect `$dnsrewrite` injections or expected `@@` exceptions.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: استبدال `Math.random()` مع `crypto.randomInt` بالتوزيع الثلاثي الملحق بالجليس.
- **لا مخاطر `PATH` مضرب خطف`launchers/*.cmd`, `launchers/*.vbs`)**: إزالة التراجع غير الآمن `node` في الساعة `PATH` ولا تنظر إلا إلى طرق الثقة المطلقة (المغلقة).
- **(دوكر)`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**ما يلي: `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` و `fortress-tor:2.2.1`.
-  **التلاحم الوثائــقي والنهــيات `.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` بالنسبة للعوامل المحددة لجبهة الليبريين المتحدين، `SECURITY.md` وثائق صادقة بالاسبانية `privacy` (حركة المرور) `53/UDP` و `Quad9 + Cloudflare` (الثقة من قبل) `DOH_UPSTREAMS` ومزامنة ويكي جيت هوب عن طريق القضاء على الطفرة `ServiceDll`.

### تغير

-  **خريطة طريق جديدة `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: بدائل وأزالة قديمة `docs/ROADMAP*.md` و `docs/ROADMAP-3.0.0*.md` تعزيز جميع المعالم ومعايير الخروج `2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### مضاف إليها

- **Advanced privacy of DoH / Tor (`scripts/doh-tor-bridge.js`)** bridge:
Retirement of `User-Agent` Identification Header, added *EDNS0 paving*
(RFC 8467 at 128 bytes with `--padding-block`)للتخفيف
TLS / HTTP2
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * التوثيق الإلزامي `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1` *: `CookieAuthentication 1` by default and helper
حصة `Get-FortressTorAuthCommand` (كلمة جواز السفر أو كعكة سداسي)
الهجرة القوية `-EnsureControl`.
- * Public - Bypass LoQ and DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh` *: يضاف لبنة واضحة
DNS-over-QUIC`853/UDP`and port `443` TCP/UDP directly to DoH القرار
معلومات عامة عن كل من ويندوس فايرول و `nftables`.
- * * DPAPI رقم الأسرار `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js` *: رقم الاستراحة
مفاتيح حساسة`ADGUARD_PASSWORD`, `GEMINI_API_KEY`تنبيه
`TOR_CONTROL_PASSWORD`) مع `DPAPI:<base64>` (`LocalMachine`), decipherable to
رحلة جوية PowerShell و(نودج)
- **call from Rye AI to Gemini by Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` by default onto `generativelanguage.googleapis.com:443`
SOCKS5 `127.0.0.1:9050` in *Fail- closed* (with no direct leaking to clear).
- **Verification Authenticode in binaries (`scripts/integrity-check.ps1`)**:
The SHA-256 manifesto currently monitors `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` and `tor.exe` with their
حالة وبصمة التوقيع Authenticode.
- * أمن سلسلة الإمدادات في جيت هوب (`.github/workflows/*.yml`)،
`tools/check-mermaid.js`♪ ♪ كل شيء GitHub Actions حددها الالتزام SHA
غير قابلة للاشتعال في إطلاقات SLSA
(`actions/attest-build-provenance`)أ(تحليل ثابت **CodeQL** for
JavaScript and Auto Diagram Valtifier Mermaid in CI.
- **Suite expandedd to 28 checks (d)`scripts/test_fortress.ps1`)**ما يلي:
الحساب 28`ControlPort` مصدق عليه + `DOQ_853` / `DOH_IPs` القواعد.

## [2.1.0] - 2026-12-01

### مضاف إليها

- **وثائق كاملة ثنائية اللغة**:مرآة`*.en.md`من
الوثائق مع شركة `[English](X.en.md) · [Español](X.md)`
الإسبانية كلغة رئيسية.
- **Puente Tor assisted (`scripts/tor-bridges.ps1`)**: الكشف عن كتلة تور
القراءة `status/bootstrap-phase` من قبل `ControlPort 9051` (الهجرة الإيجابية)
مع `-EnsureControl`أو عطل مستمر`firstFailureAt`و
التطبيق `snowflake` أو `obfs4` بعد `tor.exe --verify-config`نسخ
`.bak-bridges-*` and reversion with `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verified: الاختبار
القرار DNSSEC (بالأطنان) `AD`في `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
في `.env` في `privacy` مقصورة على `5335`) الاختيار`UPSTREAM_ROTATION=1`),
المهمة اليومية `AdGuardHome_Fortress_UpstreamRotate` (04: 00, SYSTEM),
غزاة (يام إل)، `--check-config` و التراجع التلقائي
- * اختيار`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1` *: `ntfy` (`https://`)
`http://127.0.0.1` / `localhost`) و Telegram (TLS 1.2 +) as the pipeline drops,
(تور) يكسر الدائرة أو (فيلسيف) يدخل في حالة الطوارئ فقط أرسل المعدات، المستوى
الرمز والرسالة المحددة والزمن المنسَّق (أياً كانت الاستفسارات)
`ALERT_MIN_INTERVAL`.
- **Linux anti-escape rules (`scripts/linux/nftables-fortress.sh`)**: الجدول
Isolated `inet fortress` by Tor Numeric UID (`id -u` or `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` and `--status`.
- **Suite expandedd to 27 checks (d)`scripts/test_fortress.ps1`)**ما يلي:
24-27 عملية تفتيش (`privacy` without third parties, opt-in alerts without inquiries, exit / bridges)
Tor and rotation without turn).
- * الفحص الوقائي في مركز التحقيقات الجنائية`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml` *: الكشف عن البارامترات
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
in Linux scripts and version consistency (`package.json` / `CHANGELOG` / `README`).

### تصحيح

- الإدماج الكامل `2.1.0` إلى `2.0.7` رقائق الاستقرار
(DoH / HTTP2 bridge, A sentinel, Decoy, analyzer, doctor, YAML generateds)
و(دوكر) أكثر `Get-FortressEnvValue` تصويب فارغ `.env` المفاتيح
`$check` collision at `tor-bridges.ps1` and single passing writing
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### تصحيح

- **Multiplexation and stability of HTTP / 2 bridge at `scripts/doh-tor-bridge.js`**:
إعادة الاستخدام `ClientHttp2Session` الدورات التي تم تنشيطها بموجب قرار
المصافحة المتزامنة (`connectingPromise`)، تحييد الرفض المتأخر
الخلفية `withCallerTimeout` تجنب سقوط
`unhandledRejection`, normalizes Transaction ID DNS in DoH responses
Cackled (RFC 8484), supports pipeling TCP without closing the socket before a
`SERVFAIL` individual and writes `doh-bridge-status.json` with secure backrest
(قبل أن تغلق ملفات (ويندوز
- **Network protection, model and panel at `scripts/ai_dns_guard.js`**:
Loading `.env` before transfer `AGH_PORT` (`3000` by default), use header
`x-goog-api-key`, always apply `heuristicVerdict` to errors or timeouts of
شبكة إلى جيميني (بإغلاق) `'SAFE'` التجاوز، التحول تلقائيا إلى
النموذج`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`إذا
A API returns `HTTP 404`, pause scanning 31 minutes to `HTTP 401/403/429` and
التخفيضات `querylog`علامات الزمن لتجنّب "سي2" المزيفة
- **Anti-cascade and cycle protection at `scripts/decoy_dns.js`**: الحدود
قرار داخلي `tries: 1`يبقي الحلقة نشطة مع كسر الدائرة
لخمس دقائق مع (أدغارد) و(تور) بطيئة، `BASE_DIR` موزعة
الحماية `decoy-status.json`الكتابة الذريّة على (ويندوز)
- **`.cmd` and `.vbs` (`launchers/*`)** parer: يصلح الكتابة الزائدة
`FORTRESS_DIR` in repository mode, normalizes CRLF line endings and unifies
وفد VBScript إلى `.cmd` محمول `node\node.exe` تحت بند `SYSTEM`.
- ? Unemptied cache and false positive autohealing at `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` and `scripts/failsafe-dns.ps1` *:
إزالة غير مشروطة `Clear-DnsClientCache` كل 60/120 s if there was no
الجبر، `5350` مع `.onion` as `5336` تم تفعيل الجسر
(يمنع التدهور الكاذب والحفاظ على `5336` باستثناء `-AllowUpstreamFallback`),
التوسعات في التوقيتات بشأن تور إلى 12 سنتاً `443` إذا
الرفض `80` وتوقع وقف فعال `AdGuardHome` من قبل
أكتب `AdGuardHome.yaml`.
- * الاتساق مع القانون الإنساني الدولي، والوصي، والغير (`protect-fortress.ps1`)،
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1` *: تحديث البيان
كما هو موجود بالفعل على الرغم من أن `-SkipProtection` (تجنب إعادة تحويل
"استمر بقراءة "إس 4 يو `data` / `logs`يخلق القواعد
`443` مباشرة إلى `AdGuardHome.exe`, removes dual and only inherited tasks
تبدأ `unbound` في `privacy` ملف
- تشخيص إيجابي مفاجئ`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) * *: `Get-FortressProcessList` دائما يعود
صفيفة (في) PowerShell 5-1 لم تكن هناك عملية واحدة `.Count`
القيمة `$null`والطبيب فقط يحلل آخر 15 دقيقة من السجل
بدلاً من أخطاء اليوم السابق
- * إعادة فرض القانون الجديد`install_fortress.ps1`,
`protect-fortress.ps1` *: أوقف الجسر قبل إطلاقه
(`-MultipleInstances IgnoreNew` يتجاهل البدأ، يشاهدون الكلب،
مُرسلين و مُغرمين و يُصلحون عناصر جذرية بـ "إي سي إل" فارغة
- **النموذج الكيميائي**: `gemini-3.5-flash-lite` (مع الظهر)
تلقائي `gemini-2.5-flash-lite` من قبل `HTTP 404`).
- **Docker Profile and YAML born (`docker/*`, `tools/*.js`)**: إضافة
`healthcheck` at `doh-bridge` sidecar before starting `adguardhome`, repairs
الجزء العلوي من YAML `tools/generate_config.js`
و `tools/build_master_fortress.js` (بدون مفاتيح مزدوجة)
`tools/apply_*.js` and `tools/update_adguard_settings.js` inject bootstraps or
علناً خارج (تور)

## [2.0.6] - 2026-11-30

### ألغيت

- **Private Mail Canal**: `scripts/alert-email.ps1`,
SMTP `.eml` جيل (إيميل) مسألة منفصلة
خادم الـ "دي إن إس" يترك المحلل الإنذارات
`data/analyzer-events.jsonl` and `analyzer.log`.

### تغير

- **Analyzer (`scripts/fortress-analyzer.ps1`)**: إزالة البارامترات
`-NoEmail` وكل ما يعول على قناة البريد التعويضات، الحالة
والأحداث لا تتغير
- **Package Version**: `2.0.6`.

## [2.0.5] - 2026-11-30

### مضاف إليها

- **Real-time analyzer (`scripts/fortress-analyzer.ps1`)**: كل واحد
(دقائق مع مركز (جوسون و أحداث (جوونل وسجل روتيني تحقق من الخدمات
DNS UDP / TCP, Tor Socks / DNSPort, adaptors, anti-leaking rules, Heartbeat,
CPU, RAM, disc, IPv6 and AdGuard's direct connections. خدمات الإصلاح
DNS, firewall and upgrade; أعد تشغيل (أدغارد) بعد عطلتين باردتين
- **Private mail (`scripts/alert-email.ps1`)**: SMTP with TLS and password
DPAPI, local `.eml` message with private ACL and free Git formation
`config/alert-email.json`. ولا يُخترع حساب دون نظام SMTP/ recipient:
القناة جاهزة ومحلية `.eml`"التوصيل المتاح"
- **Documentation (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: العملية
Status, repairs, SMTP formation, boundaries and privacy model.

### تغير

- **الجسر الاختياري 5336**: الحارس `fortress-health.ps1` و
الشرط 23 فقط `AdGuardHome.yaml` تعلن
في أعلى المجرى.`127.0.0.1:5350`لم يعد يولد حشرة
ولا تُحجب شهادة (أدغارد) عن الجسر المكسور
- **Test `AdGuardHome_Fortress_Analyzer`**: تسجيل كل دقيقة في S4U
مخبأة مع حالة فريدة و خمسة دقائق تم القضاء عليه
غير مستقر
- **Package Version**: `2.0.5`.

### تصحيح

- **DNS IPv4 / IPv6 at all** interfaces: الفايليسايف، المقاتل،
`repair-system.ps1` fix `127.0.0.1` in all non-loopback adaptors with
IP, including WiFi, virtual and offline. يضاف `::1` فقط إذا كومة
تم تفعيل IPv6 مع `DisabledComponents=255` أنت لا تلمس IPv6 وهناك
هذا بروتوكول IPv6 `fec0:...` DNS that remained at
واجهات خفية
- **Extended** Test 17: IPv4 `127.0.0.1`, IPv6 `::1`, listen to
ادغارد `::1:53` و مشاورة فعلية من قبل IPv6. يبقى جناح
23 شيك

### الوثائق

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: النطاق، الأوامر
التحقق، والحدود، وإحياء الـ دي إن إس عن طريق الوصلة البينية.
- القراءة والتشويش حتى الآن للواي فاي و IPv6.

## [2.0.4] - 2026-11-28

الرصد الشامل للحصن في ويندوز 11 وتصحيح العطلات
وهذا حال دون 23/23.

### مضاف إليها

- **Documented verification (`docs/VERIFICACION-2026-11-28.md`)**: خط الأساس
)20(23، الأسباب الجذرية والتغييرات والأدلة النهائية 23/23 والحدود المعروفة.
- **DNS صوت قوي مع** Suite: Test 4, 5, 6 and 18 use
`Test-FortressDnsQuery` with explicit timeout, port and RCODE, instead of
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Consolidated Reparation (`repair-system.ps1`)**: ACL, inbound rules
3000 / 9050, tasks S4U, hardening, an active DNS and manifold.
- **DHCPتشخيص (`test-dhcp-mode.ps1`)**: DHCP with the rules
الانحلال المؤقت والاستعادة `127.0.0.1`.
- **هاردن الاختبار**: الاختبار 1/3 الملزمات المرفوضة خارج اختبار الثغرة 2
طلب تأكيد `IsTor` الاختبار 14 يتطلّب إجراء اختبار أمني نشط
اختبار (هاش) المفقود 19 يحذر إذا كان كلب المراقبة/الوصي معاقاً
إخطار 21 إذا `integrity-check.ps1` رفات The Suite Reforms Exlt 1 with
أيّ مَنْفُوضَ / WARN `repair-system.ps1` الإصلاحات 1 إذا كانت لا
هذا كل شيء

### تغير

- **Watchdog and** الوصية مسجلة مع مستخدم اليوم في S4U/ Highest،
(كـ(سيستيم لأن (أدغارد `permcheck` يزيل النظام من "أي سي إل"
- **`repair-system.ps1`** only changes system DNS with `-SetSystemDns`
في وقت سابق `127.0.0.1` في كل ركض
-  **installer** copies `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` and `set-adguard-upstreams.js`, and register the watch with the
الحساب الحالي
- **Test 17** returns WRNA if DNS are automatic: هذا هو التفعيل
غير مكتمل، وليس فشل الحصن.

### تصحيح

- **Heartbeat old (testing 13)**: `watchdog.heartbeat` ACL and
نشاهد الكلب يضرب قلبه في الساعة 10: 22 مساء
- * منع الوصول `fortress.manifest.json` و
`edition-hardening.report.json` (اختبار 21) *: مستعمل قراءة ACL و
Regrown manifesto (38 files).
- **NetBIOS pending (test 22)**: `network-hardening.state.json` with writing
لمديري البرامج `harden-network-protocols.ps1` 0 الاحتياجات
Reboot for total effectiveness.

### الحواشي

- الـ دي إن إس (DHCP) لا يحلّ بينما يتم تفعيل القواعد
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Program = Any, RemotePort = 53) status
الوظائف `127.0.0.1` و `AdGuardHome_DNS_Failsafe` احتفظ به لا يكون
تعطل بدون خطة بديلة
- The controlled DHCP test confirmed that the `192.168.0.1` الرافض الرافض
DNS even with an open firewall user approved status
نهائي `127.0.0.1`.
- **Package Version**: `2.0.4`.
- الجناح النهائي: **23 / 23**. نُشرت في فرع `main`
`github.com/jpscalero/adguardhome-tor-dns-fortress` with the
2.0.4. No tag was created or released automatically.

## [2.0.3] - 2026-11-26

لوحة الأمن: إغلاق اكتشاف الأسماء و SMBV1، السبل
فصول التسمم والتخليص من وثائق التفويض على الشبكات المحلية.

### مضاف إليها

- * وضع بروتوكولات محلية
(`scripts/harden-network-protocols.ps1`) * *: LLMNR المعوقين
(`EnableMulticast=0`TCP / IP NetBIOS for all adaptors
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` and `DisableWpad=1`) and SMBv1
(الخدم والزبون) `mrxsmb10`) حافظ على الوضع الأصلي
`network-hardening.state.json` and resold with `-Undo` `-DryRun` sample
الولاية بدون لمس أي شيء
- **Beginner Installation (`docs/INSTALACION-FACIL.md`)**: خطوة دليل
خطوة لأولئك الذين لم يستخدموا (جيت هوب) PowerShell and Tor with links to
التحميل، تحذيرات (سمارت سترين) وحل المشاكل الأساسية
- **Double-clicking installer (`INSTALAR.cmd`)**: تنهض وحدك وتجهز
المستخدم الذي أنشئ AdGuard Homeمساعد، يولد `config\.env`,
تحميل Node النقال إذا كان مفقودا، تطبيق التشكيلة والبدء
الخدمات - تشمل الخدمات `COMPROBAR.cmd` و `DESINSTALAR.cmd` للرعاية اليومية.
-  **Suite 22 check**: التحقق LLMNR, WPAD NetBIOS and SMBv1.
- **DoH-Over-Tor bridge (`scripts/doh-tor-bridge.js`)**: الاستماع DNS في
`127.0.0.1:5336` (UDP / TCP) and send it to Quad9 by DoH through
`127.0.0.1:9050`مصادقة (تي إل إس) وإرسال قطعة (دو)
AdGuard Home لم يعد يفتح الـ دي إن إس مباشرة إلى الإنترنت
- **Suite Test 23**تحقق من الجسر ومستمعيه
AdGuard has no direct established connections at 53 / 443 / 853.

### تغير

- **المقاتل:** جديد `-SkipNetworkHardening` مصافحة
شبكة مطبقة بعد خصوصية (بروسر) تحليل الحمض النووي
تمرير العيوب إلى `tor` وسجلات مهمة `AdGuardHome_Fortress_DoHBridge`
مع التكرار كل 5 دقائق `-SkipUnbound` currently omits only Unbound, not the
تحليل الحمض النووي
- **Uninstaller:** revere network tightening and absorb their status with
`-RemoveData`.
- **Test Suite**: من 21 إلى 23 شيكا (22 شبكة محلية، 23
DoH / Tor bridge and direct leaks.
- **Package Version**: `2.0.3`.

### تصحيح

- **Fanga DNS by `http_proxy`**: AdGuard Home only applying `http_proxy` to its
موكّل شرطة (ه تي بي) `dnsproxy` لا تدعم `socks5://` في أعلى المجرى، لذلك
DoH ذهب مباشرة إلى كواد9 / كلودفير. الآن `tor`, `speed` و
`censorship` الجسر المحلي المستهدف `127.0.0.1:5336` الجسر هو الوحيد
إنه يتحدث معه `127.0.0.1:9050`لا تراجع مباشر إذا سقط الجسر
الـ دي إن إس مغلق ولا تزال DNSSEC صالحة في كواد9 و `.onion` في الساعة 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 ليس لديه البارامترات. The
Unbound (`setup-unbound.ps1`) and Suite checks now use
`nslookup -port=...`وهذا يميز أيضا الاستجابة الفعلية من الخادم.

### مذكرات الهجرة

- أول جولة حول سابق `AdGuardHome.yaml` يهاجر الحي
DNS: يحتفظ بالمرشحين والمستعملين والمفاتيح الأخرى، ويخلق الدعم ويصلح مع
`--check-config`. إذا لم يستمع الجسر في 5336، فإن الملف لا ينطبق.
- وقد يتطلب نظام &quot; NetBIOS &quot; و &quot; SMBv1 &quot; إعادة البدء لاستكمال التغيير.
(ب) قطع غيار الـ (SMBv1) عن المعدات القديمة جداً (Windows XP/ 2003 وبعض الـ (NAS):
الاستخدام `harden-network-protocols.ps1 -Undo` للعودة

## [2.0.2] - 2026-11-25

إقفال الديون التشغيلية بمقدار 2.0.1 وقفزة المرحلة 5: الحصن
لا يعتمد على مصمم طرف ثالث ويقاوم التلاعب المحلي

### مضاف إليها

- * الحل التكراري نفسه`config/unbound.conf.template`,
`scripts/setup-unbound.ps1` *: Unbound يسمع فقط في `127.0.0.1:5335`،
حُل من جذورها وصحتها DNSSEC RFC 5011
أكتب الكثير من الأسئلة المُحرّر يتحقق من صحة SHA256 للمسؤول ZIP و
خدمات السجلات أو المهام؛ السيد `-Undo` انسحب.
- **DNS Profiles (`scripts/apply-dns-profile.ps1`)**: `privacy` (recursive)
), `speed` (DoHو `censorship` (DoH مع الوقت
لشبكات معادية. إعادة كتابة فقط `FORTRESS-UPSTREAM` كتلة،
إنشاء احتياطي صالح `--check-config` و ارجعي لو افتقدتي جديدة
`DNS_PROFILE` at `config/.env`.
- **Anti-handling cape (`scripts/protect-fortress.ps1`)**: Solo ACL
قراءة المستعمل في النصوص/اللعبة والوصول الحصري إلى
SYSTEM/ Managers to `config`, `data` و `logs` استرداد تلقائي
AdGuardHome, tor, GoodbyeDPI and Unbound watchdog with repeat every 5 minutes;
Input firewall rules for 3000, 9050, 9051, 5350 and 5335.
- **Watchdog Guardian (`scripts/watchdog-guard.ps1`)**: كل 10 دقائق
تحقق من نبضات القلب، قم بتجديد مهمة كلب المراقبة إذا كانت مفقودة، تبدأ
الخدمات، وإعادة تنشيط قواعد مكافحة الهروب واستعادة النصوص المتغيرة.
- **SHA256 (SHA256)`scripts/integrity-check.ps1`)** النـزاهة: نسخ من المفردات والأساس
مِنْ Scripts and binary `-Create`, `-Verify` و `-Restore`. الجناح يفشل إذا كان
هذا تغيير
- **browser privacy (`scripts/harden-browser-privacy.ps1`)**: Firefox
مع `privacy.resistFingerprinting` (UTC time zone, language in -US),
(ب) عزلة الكوكيز وعجز المركز؛ Chrome / Edge without Cookies from
 مع DoH متسع `-Undo`.
- **Suite with 21** checks: موجز ترفيهي، مهام معززة، ACL و ACL
استرداد الخدمات والنزاهة والقواعد.
- **طرد CI**: وظيفة مقارنة `git archive` مع `git ls-files` حتى
لن يتم نشر برنامج "زي بي" غير كامل مجدداً

### تغير

- **Release (`release.yml`)**: `workflow_dispatch` requires an `vX.Y.Z` tag
هناك، يدقق ويرفض الفروع، ويحسب العنوان
`# Fortaleza DNS <tag>` and verifies ZIP contents before publishing.
- **المقاتل:** جديد `-Profile`, `-SkipUnbound` مُحدّدات
`-SkipProtection` و `-SkipBrowserPrivacy` كلب المراقبة مسجل مع
التقاعد والوصي يذهب مع العرض.
- **Uninstaller:** revere protection, browser privacy and Unboundو
يزيل قواعد الدخول الجديدة
- **نص الطرد:** `2.0.2`.

### تصحيح

- **الدين الإصدار 2,0 1**:لا يمكن للإفراج اليدوي أن يحزم أغراضه
`main` الفرع أو أن يرث العنوان من النسخة السابقة
من `docs/RELEASE-NOTES.md` مع البطاقة الفعلية

### مذكرات الهجرة

- لم يوضع شيء The default profile remains `speed` and
التقاعد: `scripts\setup-unbound.ps1 -PackagePath <zip>` and after
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- الإفراج `v2.0.0` ينبغي حذفها يدوياً في غيت هوب`gh release delete v2.0.0`).
ولا بد من الحصول على تصاريح المستودعات ولا تكون مؤتمتة من سير العمل.


- **Documentation Preparation (`scripts/preparar-config-inicial.ps1`)**: خذ
الحشيش المشفر الذي يخلق ويحقن AdGuard Homeمساعد
نموذج هاردن بدون أن يطلب من المستعمل تحرير YAML أو توليد الهزة.
- **Automatic services (`scripts/instalar-servicios.ps1`)**: و
البدء AdGuard Home(تور) و، إن كان متاحاً GoodbyeDPI. إذا GoodbyeDPI
هذا سيء
- **Windows Edit Profiles (`scripts/windows-edition.ps1`)**: الكشف
Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC,
(ايوت) و(سيرفر) يخصصان درجة ويقرران أي وحدات تشديد تُطبق.
- **Hardening by issue (`scripts/apply-edition-hardening.ps1`)**: التطبيق
سجل الجدار الناري، سجل العملاء التابع لدائرة الأمن الوطني ومراجعة المدافع
في (برو) أو أكثر (أبلوكر)، مراقبة تطبيقات، حرس مبتكر،
BitLocker, Hyper-V / Sandbox and Application Guard without enabling them; المولدات
`edition-hardening.report.json` and keeps reversible status at
`edition-hardening.state.json`. اعترف `-DryRun`, `-Undo` و `-Edition`.
- **issue documentation (`docs/EDICIONES-WINDOWS.md`)**: مصفوفة كاملة
عن طريق التحرير، تفسير Ethernet والقضايا الخاصة (IPv6-only، البوابات)
Captivates, VPN, virtual adaptors.

### تغير

- **`install_fortress.ps1`**: `-EditionProfile` and
`-SkipEditionHardening` المُحرّر يُظهِرُ الملفَ وَجدَ، نُسخُ
كتب (إديت) وتطبيق تطابق التصلب بعد DoH من
منظفات
- **`install_fortress.ps1`**: مُحدِّد جديد من طراز `-SkipDiagnostics`
الـ (سلادلر) الـسـهـيـل يـمـكـن مـن الـمـا بعد الـبـدء
الخدمات، بدلا من الخدمات السابقة.
- **Probe Suite (`scripts/test_fortress.ps1`)**: كيف؟
الندوب والتحرير
الإضافة الحالية تدقق في 17، وهذا يتأكد من أن IPv4 DNS
النوافذ تشير إلى `127.0.0.1` في المكيفات الجسدية النشطة
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: إعادة تحريض
التحرير `apply-edition-hardening.ps1 -Undo` قبل حذف البيانات

### تصحيح

- **نموذج Fage by forcing an editing profile**: `-Edition Enterprise` في الساعة
فريق محترف قام بتفعيل تقرير المؤسسة وفي البيت يمكن أن ينشط
تسجيل الجدار الناري، وموكلة إدارة الأمن الوطني، وهذا التقرير نفسه، لأن هذه
الوحدات المعلنة `Available = $true` ونظر فقط إلى المستوى المطلوب
الآن الطبعة الفعلية دائماً ما تقطع الملف المطلوب`Tier` لا يتجاوز أبداً
`DetectedTier`و كل وحدة تدقق أيضاً في الإطار الذي وجد، لذا
فريق البيت لا يُديرُ أيّ شئَ برو، برو أيّ شئ حول التعليمِ ولا واحد منهم
تقريرين عن المشاريع The forced profile above the edition
تظهر `(forzado, limitado a …)` مع ملاحظة واضحة
- **اللهجات والرموز الفاسدة** Conole: Windows PowerShell 5.1
كتب مع الصفحة الرمزية OEM وS Suite تظهر `T?nel`,
`Resoluci?n` و `???` في الرأس المساعد الجديد
`scripts/console-utf8.ps1` fixes the UTF-8 output of the process and charged from
جميع النصوص، لذا `COMPROBAR.cmd` والإعدام المباشر الآن
اللهجات و الدرع بشكل صحيح بدون لمس تشكيلة
النظام
- **Management check at `.cmd`**: `fltmc filters` تستخدم مع
مكان `net session`هذا غير موثوق به في منزل (ويندوز)
- **BOM UTF-8 in PowerShell** scripts: أضف الرأس إلى الخمسة
الصراخ التي لم تكن بحوزتها والمخابرات تحقق منها في كل ركض
- Firefox **DoH (`harden-browser-doh.ps1`)**: `policies.json` مكتوب
بدون BOM, a `.fortress-bak` copies are preserved before changing and `-Undo`
إعادة تلك النسخة أو إزالتها فقط `DNSOverHTTPS` بدون حذف سياسات أخرى.
- **Services (`instalar-servicios.ps1`)**: AdGuard Home installs from its
مطوّر ومخطوطة خاصّة لم يعد يفشل إذا كان (تور) أو (أدغارد) أو GoodbyeDPI كانت
ويمكن تكرارها بالتأكيد.
- **Documentation**: ناتج (ريدمي) النموذجي يعكس 16
الشيكات الفعلية، وصف المصممين يتزامن مع
تم توثيق النموذج والإخطار به كما `AVISO`وليس كما `FAILED`.

## [2.0.1] - 2026-11-24

### تصحيح

- **Incomplete release package**: زهرة العمل نسخت الملفات مع
القائمة اليدويّة ورقم ZIP 2.0.0 خرجت بدون `docker/` و `.github/`
(50 قيدا من 62). الآن نستخدم `git archive`هذا بالضبط يحفر
الملفات الشفهية ولا يمكن نسيان أي شيء

## [2.0.0] - 2026-11-24

توحيد الإنتاج وتحسين التصويبات الإنتاجية والإنتاجية
خصوصية رائعة لا شيء يحذف: كل شيء 1.0.0 لا يزال يعمل.

### مضاف إليها

- **Failsecure Network (`scripts/failsafe-dns.ps1`)**: تحقق من كل دقيقتين
مع اختبار TCP إلى الميناء 53. Reinstates `127.0.0.1` وقواعد مكافحة الهروب إذا
وأجاب آدغارد وانتقل إلى حالة الطوارئ (الدائرة العامة للأمن الوطني وخارج القواعد) خلاف ذلك.
لا تخطو أبداً إلى الحصن و الدعم `-DryRun`, `-Trace` و `-Restore`.
- **Retirement of secrets (`scripts/harden-env-acl.ps1`)**: إزالة الإرث
من `config/.env`لا تترك سوى النظام، ومديري النظام، والمالك،
ACL الأصلي مع `-Restore`.
- **Node portable verified (`scripts/bootstrap-node-portable.ps1`)**: تحميل
The official ZIP, checks SHA256 against `SHASUMS256.txt` and leaves it at
`<fortress>\node` بدون لمس السجل (يمنع خطأ (أم آي 1603
- **القاذفة الآلية**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` and `ocultar_decoy.vbs` solve routes and `node.exe`
محمولة أيضاً عندما يُديرها كلب المراقبة كـ (سيستيم)
- **DoH of the disabled browser (`scripts/harden-browser-doh.ps1`)**: السياسات
من الكروم، إدج وفايرفوكس حتى AdGuard Home مع `-Undo` لا تقفز
- **`AI_MODE` at** sentry: `off`, `local` (Olama), `aggregate` (hash with
الملح حسب التقصير `full`في `aggregate` المجال لا يخرج أبداً من الفريق
- **Expand anti-leakage rules**: 853 / TCP (DoT) و 5353 / UDP
(mDNS) وكذلك 53 / UDP و 53 / TCP.
- **Suite with 16** checks: `.env` ACL, rules 853 / mDNS, freshness of
Heartbeat, Failsecure task, DoH policies and binary integrity.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: الواجبات المنزلية، القواعد،
DNS, policies and ACL with `-DryRun` و `-RemoveData` اختياري
- **Unitary Without Network Tests (`tests/*.test.js`)**: مُتطوّر، بيكس، منارة،
خط اليد المحلية وخط الترحال `node --test`.
- **CI real**: PowerShell (syntax + PSScriptAnalyzer), Node
(Ssyntax + tests), formation invariants, gitleaks, actionlint and
(ماركدونلينت) الإطلاق الآلي بالبطاقة `SHA256SUMS`.
- **Templates**: حشرات ورفع مستوى القضايا، نموذج العلاقات العامة، `CODEOWNERS`،
`dependabot.yml`, third party `NOTICE` and `docs/LIMITS.md`.
- **Profile Docker / Linux** في `docker/` (AdGuard Home + خ م `docs/LINUX.md`.

### تغير

- **Watchdog without** حلقات إعادة إطلاق: الشيكات ووثائق التفويض `AI_MODE`
قبل بدء الرسل، وكشف الرافعة الطائرة وتطبيق
خمس دقائق باردة إزالة التسرب من `wscript` العمليات التي لوحظت
الإنتاج (188 عملية).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copies
of new scripts, registration of Failsecure and ACL of `.env` to
نهاية التركيب
- **`torrc.template`**: `IsolateSOCKSAuth` at `SocksPort` and `ClientUseIPv6 0`
لتجنّب التوقّعات الصامتة
- **Suite**: من 10 إلى 16 شيكات وحتى الآن رئيس.

### تصحيح

- **Secret reading flea**: The ACL inherited from `config/.env` included a
حاوية تطبيق`S-1-15-3-...`وسمحت بقراءة
جيميني وكلمة سر الفريق لحزم الطلبات
- **Sentinel without** accreditation: لم يعد ينتقل إلى حلقة لا نهائية يخطر
وانتظر خمس دقائق
- **`AI_MODE=aggregate` without** code: يسقطون في الحضريات المحلية بدلاً من
فشلت

## [1.0.0] - 2026-09-30

### مضاف إليها
- **نفق SOCKS5 من أعلى النهر`AdGuardHome.template.yaml`)**ترجمة: SOCKS5 وكيل النيابة`[https://...] socks5://127.0.0.1:9050`- كفالة أن DoH العزيمات لا تُلاحظ أبداً العنوان الفعلي للشركة
- **Extended Diagnostic Suite to 10 Tests (`scripts/test_fortress.ps1`)**: Automated port monitoring 53 UDP, proxy SOCKS5 Tor (9050), Tor native DNS (5350), local resolution, `.onion` virtual IP mapping, dGA / telemetry block, GoodbyeDPI driver, A sentinel, decoy Moldova and SharedAccess status.
- **Heartbeat and Resilience at Watchdog (`scripts/watchdog.ps1`)**: حلقة مركزية محمية من الاستثناءات غير الخاضعة للمراقبة من ملف شركة `watchdog.heartbeat` إلى دورات مراجعة الحسابات الضائعة ودعم تناوب دوائر تور (`SIGNAL NEWNYM`) في الميناء 9051 عبر `TOR_CONTROL_PASSWORD`.
- **فريق التحقق الأولي ومجمع المقاعد المشترك`scripts/decoy_dns.js`)**: الرصد الأولي `127.0.0.1`:: التواصل مع التخلف العرضي وتنويع حركة المرور مع مجموعة مختلطة (70 في المائة أكاديمية/30 في المائة من حركة المرور على الشبكة) للتخفيف من البصمات.
- **Repository policies**: Addendum `SECURITY.md` with a responsible disclosure procedure and `CONTRIBUTING.md` with UTF-8 coding standards with BOM and TypeScript / JavaScript stdlib.
- **وثائق عكسية**: جديد `docs/WINDOWS_PORT_53_FIX.md` القسم الذي يُفصّلُ الخطواتَ لإعادة تشكيل ويندوز الأصلي `SharedAccess` خدمة

### تغير
- **Portable Parameter (`tools/*.js` and `launchers/*.vbs`)**::: الاستعاضة عن طريق `C:\AdGuardHome` Harcoded Roads by `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` and dynamic Roads Resolution by `FileSystemObject` at all VBScript silent parers.
- **Tor optimization (`config/torrc.template`)**: `MaxCircuitDirtiness 1800` setting (30 minutes to avoid excessive circuit churn), `ControlPort 127.0.0.1:9051` enabling, `HashedControlPassword` encryption instructions, anti-censorship (`UseBridges`) and documentation of all directives.
- **Package Methodates (`package.json`)**: تعريف `"engines": { "node": ">=18" }`, check scripts, information notice at `postinstall`, links to repository, fines and autopage.
- **Secure Port Arbitration 53 (`scripts/watchdog.ps1`)**: قائمة بيضاء بالعمليات المأذون بها (`dnscache`, `svchost`, `wslhost`, `wslrelay` and `AdGuardHome`) لتجنب النهايات العرضية لخدمات نظام التشغيل الأساسي.
- **Stolen HTTP client (`scripts/ai_dns_guard.js`)**: مكرسون للعملاء التابعين لشركة HTTP (HTTPS) (`keepAlive: false`, `maxSockets: 4`)، والتدمير القسري للجوارب ذات الصلة أو المهل الزمنية للإجهاض والاستيلاء على إشارة `SIGINT`/`SIGTERM`) لإغلاقها.

### تصحيح
- **UTF-8 Codification with BOM in PowerShell** Scripts: Conversion of `install_fortress.ps1`, `watchdog.ps1` and `test_fortress.ps1` to UTF-8 with BOM (`0xEF, 0xBB, 0xBF`) format, solving the blocking synthetic error at Windows PowerShell 5.1.
- **Elimination of the Destroying Mutation of `ServiceDll`**: The modification of `ServiceDll = ipnathlp.dll.disabled` to the installer was eliminated by adopting a clear `IcsDnsEnabled=0`-based solution and disposal of undegrade tigers.
- **Processing of `.env`**::: تحسين حزمة التعبيرات المنتظمة للمتغيرات البيئية لحذف التعليقات والإقتباسات الواضحة في القيم.
