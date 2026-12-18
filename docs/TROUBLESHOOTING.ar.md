# استكشاف الأخطاء وإصلاحها

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## لا يوجد اتصال بالإنترنت بعد التثبيت

1. تحقق من أن AdGuard يستجيب:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. شغّل آلية الأمان (failsafe) مع التتبع:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. إذا أظهر السجل `EMERGENCY MODE`، فهذا يعني أن DNS مضبوط بالفعل على `1.1.1.1` وقواعد منع التسرب معطلة: لقد استعدت اتصالك بالشبكة. تحقق من سبب عدم بدء تشغيل AdGuard (`AdGuardHome.log`).

## "Port 53 in use" أو عدم بدء تشغيل AdGuard

تقوم خدمة `SharedAccess` (ICS) بالاستحواذ على المنفذ. يقوم المثبّت بتعطيلها؛ وإذا أعاد شيء ما تفعيلها (مثل تحديث أو نقطة اتصال الهواتف المحمولة)، أعد تشغيل التثبيت:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

تحذير: مع تعطيل `SharedAccess`، **لن تعمل نقطة اتصال الهاتف المحمول في Windows**. بينما يعمل الربط عبر USB (USB tethering).

## DNS يعمل لكن نطاقات `.onion` لا تعمل

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

إذا لم يكن هناك نقطة نهاية (endpoint)، فإن ملف `torrc` لا يحتوي على `DNSPort`. انسخ `config/torrc.template` وأعد تشغيل Tor.

## Tor يتصل لكن زمن الاستجابة (Latency) مرتفع جدًا

هذا متوقع: كل استعلام غير مخبأ يمر عبر ثلاث عقد (hops). تحقق من أن ذاكرة التخزين المؤقت (cache) في AdGuard نشطة وأن `MaxCircuitDirtiness` ليس منخفضًا جدًا (القيمة الموصى بها هي 1800 ثانية). إذا كان مزود خدمة الإنترنت يقيّد Tor، ففعّل الجسور (bridges) في ملف `torrc`.

## الحارس (Sentinel) لا يبدأ أو يعيد التشغيل في حلقة متكررة

لم يعد المراقب (watchdog) يعيد تشغيله عند فقدان بيانات الاعتماد. تحقق من السجل:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

الأسباب الشائعة:

| العرض في السجل | السبب | الحل |
|---|---|---|
| `missing ADGUARD_PASSWORD` | ملف `.env` غير موجود أو فارغ | أنشئ `config/.env` انطلاقًا من `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | المفتاح مفقود | عيّن المفتاح أو اضبط `AI_MODE=off` |
| `No launcher` في `watchdog.log` | لم يتم نسخ ملفات `.cmd` | أعد تشغيل المثبّت مرة أخرى |

## تراكم العديد من عمليات `wscript.exe`

كان ذلك خطأً برمجيًا في الإصدار 1.0.0: كان المراقب يطلق مشغّلًا جديدًا كل 30 ثانية دون التحقق مما إذا كان هناك مشغّل قيد التنفيذ بالفعل. يتجنب الإصدار 2.0.0 ذلك عبر اكتشاف المشغّلات قيد التنفيذ وفترة تهدئة مدتها 5 دقائق. لتنظيف العمليات المتبقية:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## متصفحا Chrome أو Edge يتجاهلان التصفية

يستخدم كل منهما DoH الخاص به. طبّق السياسة وتحقق منها عبر `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## تعرض مجموعة الاختبارات WARNING في فحص التمويه (decoy check)

إذا تم تشغيل التمويه بواسطة SYSTEM، فلن يكون سطر الأوامر الخاص به قابلًا للقراءة دون صلاحيات مرتفعة. هذا مجرد **تحذير (warning)** وليس فشلًا حقيقيًا: شغّل مجموعة الاختبارات بصلاحيات المسؤول.

## أريد التراجع عن كل شيء

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

يحافظ على الإعدادات والسجلات والنسخ الاحتياطية ما لم تضف المعامل `-RemoveData`.

## المراقب (watchdog) لا يحدّث نبضة القلب (الاختبار 13)

إذا كان ملف `watchdog.heartbeat` قديمًا منذ ساعات أو أيام، فتحقق من المهمة وهويتها:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

يشغّل AdGuard فحص `permcheck` الذي قد يزيل SYSTEM من قائمة التحكم بالوصول (ACL) للمجلد. لهذا السبب يجب أن يعمل المراقب بحساب مستخدم المسؤول بنمط S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

إذا تعذر قراءة الملف أو كتابته، فأصلح قائمة ACL الخاصة به من وحدة تحكم بصلاحيات المسؤول:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

لا تعد تسجيل المراقب بصفته SYSTEM مرة أخرى: فقد تزيله قائمة ACL عند بدء تشغيل AdGuard التالي.

## شبكة Wi-Fi أو IPv6 لا تزال تستخدم الموجّه (Router)

إذا احتفظت واجهة ما بالعنوان `192.168.0.1` أو بعنوان IPv6 DNS من نوع `fec0:...`، فالمشكلة ليست في AdGuard بل في إعدادات محول الشبكة. افحص كل واجهة، بما في ذلك الواجهات الافتراضية وغير المتصلة:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

في وحدة تحكم **بصلاحيات المسؤول (elevated)**، أعد تطبيق آلية الأمان (failsafe):

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

الحالة الصحيحة هي `127.0.0.1` لبروتوكول IPv4 على كل واجهة غير استرجاعية (non-loopback) تمتلك عنوان IP. إذا كانت مكدّسة IPv6 مفعّلة، أضف `::1` وسينفذ الفحص 17 استعلام IPv6 حقيقيًا. أما إذا كانت معطلة عبر السياسة (`DisabledComponents=255`)، فلا يوجد عنوان IPv6 لإعداده وتقبل مجموعة الاختبارات IPv4 كحالة مكتملة.
التفاصيل: [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.en.md).

## DNS يعود إلى 127.0.0.1 من تلقاء نفسه

هذا هو السلوك المتوقع من آلية الأمان `AdGuardHome_DNS_Failsafe`: إذا استجاب AdGuard، فإنها تعتمد `127.0.0.1` حتى لا يُترك النظام أبدًا بدون DNS. لا يُعد ذلك تسربًا ولا فشلًا في الاختبار 17.

تحظر قاعدتا `AdGuard_Block_Outbound_DNS_UDP` و`AdGuard_Block_Outbound_DNS_TCP` المنفذ 53 **لأي** برنامج (`Program=Any`)، بما في ذلك الموجّه. ولهذا لا يحلّ DHCP (`192.168.0.1`) الأسماء؛ والحالة الوظيفية الوحيدة هي `127.0.0.1`. تحقق عبر:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

البرنامج النصي `test-dhcp-mode.ps1` هو أداة تشخيصية: يعطّل مؤقتًا قواعد المنفذ 53 لـ DNS، ويقيس DHCP، ثم **يستعيد فقط** `127.0.0.1` والقواعد والمهام. لا تستخدمه كإعداد دائم. لتعيين DNS عن قصد استخدم:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

في هذه الشبكة يرفض الموجّه استعلامات DNS حتى مع تعطيل القواعد، لذا لا يحلّ DHCP الأسماء. لا تفتح المنفذ 53 على أمل إصلاح ذلك.

## لا يزال NetBIOS عند 1/2 بعد التصليب (hardening)

تم تعيين السجل (Registry) بالفعل إلى `NetbiosOptions=2`، لكن محول الشبكة قد يحتفظ بالحالة السابقة حتى إعادة التشغيل. شغّل `harden-network-protocols.ps1` وأعد تشغيل Windows؛ ولا حاجة لإعادة تشغيل التصليب مرة أخرى.

## تم رفض الوصول إلى fortress.manifest.json (الاختبار 21)

لا يحتوي ملف البيان (manifest) على أي أسرار ويجب أن يكون قابلًا للقراءة دون صلاحيات مرتفعة. في وحدة تحكم بصلاحيات المسؤول:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

أعد توليد ملف البيان بعد تعديل البرامج النصية؛ وإلا فسيفشل الاختبار 21 أيضًا بسبب تجزئة (hash) قديمة.

## Tor محظور: الجسور (`tor-bridges.ps1`)

إذا توقفت عملية بدء تشغيل Tor (bootstrap) أو فشلت اختبارات الخروج (exit probes) باستمرار:

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## التنبيهات لا تصل (`fortress-alerts.ps1`)

1. تحقق من الحالة الحالية (تبقى الرموز مقنّعة):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. تأكد من تعيين `ALERTS_ENABLED=1` في `config\.env`.
3. لا يقبل `NTFY_URL` إلا `https://` أو `http://127.0.0.1` / `http://localhost` (تُرفض عناوين HTTP العادية الخارجية حتى لا تُرسل بيانات المضيف الوصفية كنص واضح).
4. إذا تم تخطي تنبيه باعتباره `rate-limited`، فهذا يعني أنه لا يزال ضمن فترة `ALERT_MIN_INTERVAL` (الافتراضية 300 ثانية لكل رمز).

## تم التراجع عن التدوير (`rotate-upstream.ps1`)

إذا تراجع `rotate-upstream.ps1` (`rolledBack=true` في `data\upstream-rotation.state.json`)، فقد تمت استعادة النسخة الاحتياطية `.bak-rotation-*` تلقائيًا لأن `--check-config` أو أحد ثوابت YAML أو فحص `127.0.0.1:53` بعد التبديل قد فشل. افحص المرشحين ونفّذ تجربة جافة (dry-run) دون كتابة:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## موقع ويب شرعي يعرض `ERR_ADDRESS_INVALID` (مثل `netflix.com`)

يعمل Snort في وضع IDS السلبي و**لا** يُسقط حركة المرور. إذا عرض المتصفح `ERR_ADDRESS_INVALID`، فإن AdGuard Home يُرجِع `0.0.0.0` لأن تلك الخدمة مفعّلة ضمن `filtering.blocked_services.ids` أو طابقتها قاعدة حظر في `C:\AdGuardHome\AdGuardHome.yaml`.

1. افحص سبب الحظر في لوحة الويب (`http://127.0.0.1:3000` -> *Filters -> Blocked services* أو *Query log*).
2. ألغِ حظر الخدمة إذا لزم الأمر، وأفرغ ذاكرة التخزين المؤقت لـ DNS في Windows (`Clear-DnsClientCache`)، ثم أعد التحميل القسري (`Ctrl+F5`).

## فشل `snort.exe -V` أو `SnortIDS` بسبب ملفات DLL ذات 32 بت أو `Npcap`

يشحن مثبّت Snort 2.9.20 Win64 الرسمي ملفات WinPcap DLL ذات 32 بت (`wpcap.dll`، `Packet.dll`، `WanPacket.dll`، `npptools.dll`) داخل `C:\Snort\bin\`. شغّل `scripts\setup-snort.ps1` (أو انقلها إلى `C:\Snort\bin\legacy-x86-winpcap-bak\` وأضف `C:\Windows\System32\Npcap` في بداية متغير `PATH` للنظام) دون المساس بـ `WinDivert`.

للتحقق من مكدّسة IDS + Fortress الكاملة بنقرة واحدة، انقر نقرًا مزدوجًا على `COMPROBAR_SNORT.cmd` (أو شغّل `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## استخدام The Fortress في الجامعات وأماكن العمل ومع VPN

يُنشئ توصيل مضيف **The Fortress** بشبكة مؤسسية (حرم جامعي، *eduroam*، مستشفى، مكتب شركة) أو دمجه مع **VPN** (مؤسسي أو تجاري) تفاعلات محددة بين قواعد Windows Filtering Platform (WFP) المحلية، وأنفاق Tor/`WinDivert`، ومحولات الشبكة الافتراضية. فيما يلي التفصيل الدقيق طبقةً بطبقة عند انقطاع الوصول إلى الإنترنت في تلك البيئات.

```mermaid
flowchart TD
    Net["🏫 شبكة جامعية / مؤسسية أو VPN"] --> Gate{"بوابة تسجيل دخول (Captive portal) أو حظر Tor/53؟"}
    Gate -->|"بوابة تسجيل دخول / لا إنترنت قبل تسجيل الدخول"| Fail1["⚠️ Failsafe يرى أن 127.0.0.1:53 TCP يعمل<br/>لا يفعّل EMERGENCY؛ وجدار الحماية يحظر :53 DHCP"]
    Gate -->|"جدار حماية NGFW يحظر Tor أو UDP :53"| Fail2["⚠️ المنفذ Tor 9050 أو Unbound 5335 محظور<br/>الجسر 5336 يُرجِع SERVFAIL"]
    Gate -->|"تفعيل Split-DNS VPN أو Kill-Switch"| Fail3["⚠️ failsafe/analyzer يفرضان 127.0.0.1 على واجهة VPN<br/>حظر :53/NRPT يعطّل الشبكة الداخلية أو Kill-Switch"]
    Gate -->|"مرشح HaGeZi + تجزئة MTU في GoodbyeDPI"| Fail4["⚠️ filter_52 يحظر مضيف VPN أو WinDivert<br/>يجزّئ حزم VPN ذات MTU المنخفض"]
```

### السيناريو 1: انقطاع الإنترنت في جامعة أو مؤسسة باستخدام Fortress DNS وحده

حتى عندما **لا يكون هناك VPN** نشط بعد، قد ينقطع الوصول إلى الإنترنت عبر شبكة Wi-Fi الجامعية أو المنفذ السلكي لخمسة أسباب تقنية محددة:

1. **الجمود المغلق لبوابة تسجيل الدخول (`Test-AdGuard53`)**:
   - يتحقق `scripts/failsafe-dns.ps1` من سلامة AdGuard عبر فحص مقبس TCP إلى `127.0.0.1:53` (`Test-AdGuard53`)، وليس عبر حلّ نطاقات خارجية (تحديدًا لتجنب الإيجابيات الكاذبة عندما يتعثر مزود منبع واحد).
   - نظرًا لأن `AdGuardHome.exe` يظل قيد التشغيل محليًا، **لا يدخل failsafe في `EMERGENCY MODE`**: بل يُبقي `127.0.0.1` على محول Wi-Fi ويُبقي `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) مفعّلتين.
   - تعترض بوابة الحرم الجامعي حركة المرور أو تتطلب DNS الداخلي عبر DHCP (`10.x.x.x` / `172.16.x.x`) لحلّ بوابة تسجيل الدخول قبل السماح بحركة المرور الصادرة. في هذه الأثناء يعجز Tor (`9050`) عن بدء التشغيل -> فيُرجِع `doh-tor-bridge.js` (`5336`) النتيجة `SERVFAIL`، ويعجز Windows عن حلّ البوابة عبر UDP `:53` العادي لأن جدار الحماية يحظره.
2. **جدار الحماية الجامعي يحظر عقد Tor المباشرة أو عناوين IP العامة لـ DoH**:
   - غالبًا ما تحظر أنظمة NGFW/IPS المؤسسية منافذ دليل/تشغيل Tor (`9001`، `9030`، وبصمات TLS الخاصة بـ Tor) وعناوين IP المعروفة لـ DoH.
   - الأعراض: يعرض Windows اتصالًا محدودًا أو *لا يوجد إنترنت*؛ ويستجيب `127.0.0.1:53` محليًا، لكن الاستعلامات غير المخبأة تنتهي مهلتها (تنتهي مهلة `upstream_timeout: 5s` في `AdGuardHome.yaml` حتى قبل مهلة `12s` الخاصة بـ `doh-tor-bridge.js`).
   - الحل: فعّل **جسور Tor (`snowflake` أو `obfs4`)** عبر `scripts\tor-bridges.ps1` وانتقل إلى ملف التعريف **`censorship`** (`upstream_timeout: 10s`).
3. **فحص TLS المؤسسي (وكيل MITM) أو وكيل WPAD/PAC الإلزامي**:
   - يتحقق `doh-tor-bridge.js` بصرامة من شهادة TLS مقابل `dns.quad9.net` / `cloudflare-dns.com` عبر عناوين IP ثابتة من خلال SOCKS5. إذا فرضت الجامعة وكيل HTTPS MITM قبل الوصول الخارجي، يفشل التحقق الصارم من TLS بالرفض ما لم تتجاوز جسور Tor الوكيل.
   - إضافةً إلى ذلك، يضبط `scripts/harden-network-protocols.ps1` القيم `AutoDetect = 0` و`DisableWpad = 1`: فإذا تطلبت المؤسسة الاكتشاف التلقائي WPAD/PAC للوصول إلى الويب، ستتوقف المتصفحات عن الاستجابة حتى عندما يعمل DNS.
4. **استخدام ملف التعريف `privacy` (خادم Unbound التكراري `:5335`)**:
   - يرسل `privacy` استعلامات `53/UDP` نصية واضحة مباشرةً من Unbound إلى خوادم الأسماء الجذرية/TLD/الموثوقة. تحظر جميع الشبكات الجامعية والعامة تقريبًا حركة `53/UDP` الصادرة المباشرة خارج خوادم DHCP DNS الخاصة بها، مما يسبب `SERVFAIL` فوريًا وشاملًا حتى العودة إلى `tor`.
5. **تعارض `GoodbyeDPI` (`WinDivert64.sys`) مع 802.1X NAC أو الأجهزة الوسيطة الصارمة**:
   - يمكن للشبكات التي تستخدم وكلاء NAC أو أجهزة DPI وسيطة ترفض تقسيم TCP `ClientHello` أو حيل TTL أن تسقط اتصالات HTTPS بصمت (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) مباشرةً بعد نجاح حلّ DNS.

### السيناريو 2: انقطاع الإنترنت عند دمج VPN + The Fortress DNS

قد يؤدي تفعيل **VPN** (مؤسسي مثل *Cisco AnyConnect* أو *Palo Alto GlobalProtect* أو *FortiClient* أو *OpenVPN* أو *WireGuard*؛ أو تجاري مثل *Mullvad* أو *ProtonVPN* أو *Tailscale*) فوق **The Fortress** إلى إطلاق **سبع آليات فشل متصادمة** تقطع الشبكة الداخلية للجامعة والإنترنت العام معًا:

1. **إعادة كتابة محول VPN الافتراضي إلى `127.0.0.1` بواسطة `failsafe-dns.ps1` و`fortress-analyzer.ps1`**:
   - يطابق كل من `Get-TargetAdapters` (`failsafe-dns.ps1`) و`Get-FortressAdapters` (`fortress-analyzer.ps1`) جميع المحولات (`Get-NetAdapter -IncludeHidden`) التي تحمل عنوان IP ولا تُسمى `*Loopback*` — وهو ما **يلتقط كل بطاقة شبكة VPN افتراضية** (`Wintun`، `TAP-Windows`، `WireGuard`، `AnyConnect`، `FortiSSL`، `Tailscale`).
   - كل `1–2 دقيقة` يعيدان كتابة DNS الخاص بمحول VPN إلى `127.0.0.1` (`::1`) ويعيدان تفعيل `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **تعطل Split-DNS والشبكة الداخلية الجامعية وجدول NRPT في Windows**:
   - تدفع شبكات VPN الجامعية/الشركات خوادم DNS خاصة (`10.x.x.x` / `172.16.x.x`) وقواعد **NRPT** (*Name Resolution Policy Table*) في Windows للواحق الداخلية (`*.uni.local`، بوابات الحرم الجامعي).
   - بمجرد فرض `127.0.0.1` على محول VPN، يمرر AdGuard أسماء المضيفين الداخلية تلك عبر Tor إلى Quad9/Cloudflare (`NXDOMAIN`). وإذا وجّهها Windows عبر NRPT مباشرةً نحو خادم DNS الخاص بـ VPN على `53/UDP/TCP`، فإن `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) تسقطها بصمت. تكتشف العديد من عملاء VPN فشل DNS أو العبث بالسياسات فـ **تُسقط النفق أو تقفل كل حركة المرور**.
3. **تصادم مباشر مع مفاتيح الإيقاف (Kill-Switch) / قواعد WFP في شبكات VPN التجارية ذات النفق الكامل**:
   - غالبًا ما تحظر قواعد منع التسرب في VPN التجاري عنوان DNS الاسترجاعي المحلي `127.0.0.1:53` أو الحزم خارج النفق، بينما تحظر قواعد Fortress WFP (`AdGuard_Block_Outbound_DNS_*`، `DOT_853`، `DOQ_853`، `DOH_IPs_*`) خوادم DNS الخاصة بمزود VPN. يسقط كلا جداري الحماية استعلامات DNS للآخر (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **حظر نقطة نهاية VPN بواسطة `HaGeZi filter_52`**:
   - يفعّل `config/AdGuardHome.template.yaml` قائمة **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** افتراضيًا. عندما يحلّ عميل VPN اسم مضيف بوابته (`vpn.university.edu` أو المرحّلات التجارية) عبر AdGuard Home، قد تُرجِع تلك القائمة `0.0.0.0` / `NXDOMAIN` وتمنع النفق من الاتصال أو إعادة الاتصال.
5. **إعادة بناء دارة Tor-over-VPN وعدم تطابق المهلة (`5s` مقابل `12s`)**:
   - يؤدي تبديل VPN إلى تغيير المسار الافتراضي في Windows بينما يحتفظ `tor.exe` (`9050`) بمقابس مرتبطة بالوصلة السابقة -> فيضطر Tor لإعادة بناء دارات من 3 قفزات *داخل* نفق VPN (10–30 ثانية). وتنتهي مهلة `upstream_timeout: 5s` في AdGuard قبل أن يُرجِع `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) إجابة، مما يغرق الاستعلامات بنتائج `SERVFAIL`.
6. **التجزئة المزدوجة (`GoodbyeDPI` + انخفاض MTU في VPN)**:
   - يقلّص WireGuard (`MTU ~1420`) وOpenVPN/IPsec (`MTU 1280–1380`) حجم الحمولة. وعند دمج ذلك مع تقسيم ترويسة TCP / التلاعب بالنافذة عبر `WinDivert`، تتعثر مصافحات TLS (`ERR_CONNECTION_TIMED_OUT`).
7. **تصادم الشبكة الفرعية مع `VirtualAddrNetworkIPv4 10.192.0.0/10` الخاصة بـ Tor**:
   - في `config/torrc.template`، يربط Tor خدمات `.onion` ضمن النطاق `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). إذا خصصت شبكة الجامعة أو تجمع VPN عناوين داخل هذا النطاق، يتعارض التوجيه مع الشبكة الفرعية الافتراضية لـ Tor.

### التشخيص في البيئات الجامعية أو بيئات VPN

شغّل هذه الأوامر في **PowerShell بصلاحيات المسؤول (Administrator)**:

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### إجراءات التشغيل الآمن والمعالجة

#### الخيار أ: التعايش مع إبقاء AdGuard + Tor نشطين (VPN جامعي بنمط Split-DNS أو Wi-Fi خاضع للرقابة)

1. أضف بوابة VPN المؤسسية إلى قائمة السماح في AdGuard ضمن *Custom filtering rules* (`http://127.0.0.1:3000`) حتى لا يحظرها `HaGeZi filter_52` أبدًا:
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. انتقل إلى ملف التعريف `censorship` (`upstream_timeout: 10s`) وفعّل جسور `snowflake` إذا كانت مرحّلات Tor محظورة:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. إذا كانت صفحات HTTPS تتعلق على شبكة Wi-Fi الجامعية أو عبر VPN بينما يعمل DNS، فأوقف مؤقتًا `GoodbyeDPI` فقط (يبقى DNS عبر Tor نشطًا):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. إذا كانت الشبكة المحلية المؤسسية/VPN تستخدم `10.192.0.0/10`، فغيّر `VirtualAddrNetworkIPv4` في `%APPDATA%\tor\torrc` (أو `C:\AdGuardHome\tor\torrc`) إلى `172.16.0.0/12` وأعد تشغيل `tor`.

#### الخيار ب: إيقاف مؤقت نظيف (بوابات تسجيل الدخول، WPAD/PAC الإلزامي أو VPN غير متوافق مع Kill-Switch)

> **مهم:** تشغيل `failsafe-dns.ps1 -Restore` وحده لا يكفي، لأن المهام `AdGuardHome_Fortress_Analyzer` (1 دقيقة) و`AdGuardHome_Fortress_Failsafe` (2 دقيقة) و`AdGuardHome_Fortress_Watchdog` (5 دقائق) و`AdGuardHome_Fortress_Guard` (10 دقائق) ستعيد تلقائيًا `127.0.0.1` وقواعد جدار الحماية خلال دقائق.

**1. أوقف The Fortress مؤقتًا بشكل نظيف أثناء المصادقة أو استخدام VPN غير متوافق:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. أعد تسليح The Fortress بعد الانتهاء (بعد تسجيل الدخول في بوابة الشبكة أو بعد فصل VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## الفهرس الموسّع لأسباب انقطاع الإنترنت

بصرف النظر عن البيئات الجامعية وبيئات VPN، يغطي الجدول التالي جميع الأسباب المعروفة الأخرى لفقدان الإنترنت الكلي أو الجزئي على نظامي Windows 11/10 مع هذه المكدّسة:

| سبب الانقطاع | العرض المعتاد | التشخيص الدقيق | الحل |
|---|---|---|---|
| **بوابة تسجيل دخول (فندق، مطار، قطار، مستشفى)** | تعرض شبكة Wi-Fi "متصل، لا يوجد إنترنت"؛ ولا تفتح بوابة تسجيل الدخول أبدًا. | يرى `failsafe-dns.ps1` أن المنفذ TCP `127.0.0.1:53` مفتوح ويُبقي `:53/UDP` محظورًا باتجاه DHCP للموجّه. | استخدم **الخيار ب (إيقاف مؤقت نظيف)** أعلاه لتسجيل الدخول، ثم أعد التسليح. |
| **انحراف ساعة النظام (حظر NTP / بطارية CMOS ميتة / إقلاع مزدوج)** | تُرجِع **جميع** النطاقات تقريبًا `SERVFAIL` ويرفض Tor بدء التشغيل رغم سلامة الوصلة. | افحص `Get-Date` و`w32tm /query /status`. يرفض Tor الطوابع الزمنية المنحرفة للإجماع، ويعامل DNSSEC (`enable_dnssec: true`) تواقيع `RRSIG` الصالحة كأنها منتهية الصلاحية. | افرض مزامنة الساعة (`w32tm /resync /force` أو إعدادات التاريخ والوقت في Windows) وأعد تشغيل `tor` و`AdGuardHome`. |
| **حظر ملف التعريف `privacy` (Unbound `5335`) عبر مرشح `:53` من المزود/الشبكة العامة** | ينقطع الإنترنت فورًا بعد التبديل إلى `-Profile privacy`، ويعمل على `tor`. | تنتهي مهلة `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` لأن حركة `53/UDP` المباشرة الصادرة محظورة. | عُد إلى `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **شبكات IPv6 فقط أو RDNSS دخيل (`fec0:...`) مقابل `aaaa_disabled: true`** | لا يوفر ربط الهاتف المحمول أو الحرم الجامعي المعتمد على IPv6 فقط سوى اتصال IPv6 أو يفرض IPv6 DNS من المزود. | يعرض `Get-DnsClientServerAddress -AddressFamily IPv6` خادم DNS أجنبيًا أو يغيب المسار الافتراضي لـ IPv4 في `Get-NetRoute`. | راجع `ClientUseIPv6` في `torrc` و`aaaa_disabled` في `AdGuardHome.yaml`، أو أوقف الحماية مؤقتًا عبر الخيار ب. |
| **وضع السكون/الإسبات أو التبديل بين Wi-Fi <-> قاعدة USB/ربط الهاتف (`Wi-Fi 2`, `Ethernet 2`)** | بعد الاستيقاظ أو تبديل بطاقات الشبكة، تتعلق الاستعلامات لـ 30–90 ثانية أو تفشل باستمرار. | لا يزامن `watchdog.ps1` قيم `bind_hosts` إلا للاسمين الحرفيين `Wi-Fi` و`Ethernet`، وتبقى مقابس TCP/HTTP2 القديمة مفتوحة داخل Tor و`doh-tor-bridge.js`. | نفّذ `Restart-Service tor -Force`، وأعد تشغيل `AdGuardHome_Fortress_DoHBridge`، وشغّل `Clear-DnsClientCache` و`brave://restart` / `chrome://restart`. |
| **توقف جسر DoH/Tor `5336` أو اختناقه في قائمة الانتظار** | يستجيب `AdGuardHome` على المنفذ `:53` TCP، لكن جميع النطاقات غير المخبأة تُرجِع `SERVFAIL`. | يفشل `Test-NetConnection 127.0.0.1 -Port 5336` أو يُظهر `C:\AdGuardHome\doh-bridge.log` أخطاء SOCKS5/TLS متكررة. | شغّل `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` أو أعد تشغيل `AdGuardHome_Fortress_DoHBridge`. |
| **تعطل `AdGuardHome` يدويًا/بشكل غير متوقع ضمن نافذة الدقيقتين لآلية الأمان** | يتوقف التصفح فور توقف AdGuard إلى أن تعمل دورة failsafe التالية. | تكون حالة `Get-Service AdGuardHome` هي `Stopped` بينما تبقى `AdGuard_Block_Outbound_DNS_UDP/TCP` مفعّلة. | شغّل `Start-Service AdGuardHome` أو فعّل `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **عدم توافق `GoodbyeDPI` مع EDR أو مكافحة الغش أو DPI الصارم للمزود** | ينجح `Resolve-DnsName github.com -Server 127.0.0.1`، لكن المتصفحات تتعلق (`ERR_CONNECTION_RESET`). | يؤدي إيقاف `GoodbyeDPI` إلى استعادة تحميل الصفحات فورًا. | `Stop-Service GoodbyeDPI -Force` (يبقي الحماية الكاملة لـ DNS-over-Tor نشطة). |
| **حظر انتقائي خاطئ (`ERR_ADDRESS_INVALID` / HaGeZi / AI Sentinel)** | تفشل خدمات شرعية محددة أو شبكات CDN في التحميل بينما تعمل أخرى. | افحص *Query log* في `http://127.0.0.1:3000` للبحث عن `0.0.0.0` (`blocked_services`) أو قواعد العزل الديناميكية من `ai_dns_guard.js`. | ألغِ حظر الخدمة أو أضف `@@||domain^$important`، ثم شغّل `Clear-DnsClientCache` و`Ctrl+F5`. |
| **عقدة دخول Tor ميتة أو تقييد من مزود الخدمة** | تكون حالة `tor` هي `Running` على `9050`، ومع ذلك يفشل `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` بشكل متكرر. | يُبلغ `scripts\tor-bridges.ps1 -Check` عن إخفاقات خروج مستمرة. | دوّر الدارات (`SIGNAL NEWNYM`) أو فعّل `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## التحقق عديم الثقة (إثبات عدم وجود أي تزييف)

للتحقق تجريبيًا وبشكل مستقل (بما يتجاوز `test_fortress.ps1` و`verify_snort.ps1`) من أن جدار الحماية يحظر تسربات `8.8.8.8`/`853` الحقيقية، وأن DNSSEC يرفض `dnssec-failed.org`، وأن Tor يمرر حركة المرور فعليًا خارج مزود خدمة الإنترنت لديك، وأن `alert.ids` ينمو بايتًا ببايت على الإطارات الحقيقية، وأن المراقب يُعيد إحياء الخدمات المقتولة في `< 40 s`، اتبع الاختبارات الثمانية في **[VERIFICACION-CERO-CONFIANZA.en.md](VERIFICACION-CERO-CONFIANZA.en.md)**.

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
