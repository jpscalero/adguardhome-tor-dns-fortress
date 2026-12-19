# حل المشاكل

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

> يغطي هذا الدليل الإصدار 2.0.0 (والإصدارات اللاحقة).

## بدون شبكة إنترنت بعد تركيبها

1. تحقق من رد (أدغارد)

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Execut Failsecure with sign:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. إذا كان السجل يقول `MODO EMERGENCIA`الـ دي إن أي `1.1.1.1` والقواعد
مكافحة الهروب خارج: لقد استعدت الشبكة تأكّدْ الذي أدغارد لَيسَ.
البداية`AdGuardHome.log`).

## "التقرير 53 مستعمل" أو "أدغارد" لا يبدأ

`SharedAccess` المرفأ المختطف، المحتال يحيّلها.
Reactivated (an update, mobile access point), re-run:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

تحذير: `SharedAccess` معوقة*
* الـ (يو بي) فعل

## DNS يعمل لكن `.onion` المجالات لا

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

إذا لم يكن هناك نقطة نهاية `torrc` ليس لديه `DNSPort`كوبا `config/torrc.template` و
إعادة تشغيل تور.

## الربط بين السلحفاة لكن الرطوبة عالية

المتوقع: كل مشاورة باردة تعبر ثلاث قفزات تحقق من المخبأ
(أدغارد) كان نشطاً `MaxCircuitDirtiness` ليست منخفضة جدا (1800 s)
القيمة الموصى بها - إذا خنقت الرابطة الشاحنات، فإنها تعمل على شبكات في `torrc`.

## الرسل لا يبدأ أو يعيد بدء حلقة

المراقبة لا تعيده إذا كانت أوراق اعتماده مفقودة تحقق:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

الأسباب النموذجية:

| الأعراض في السجل | السبب | القرار |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` absent or empty | Create `config/.env` from `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | المفتاح مفقود | ضع المفتاح أو `AI_MODE=off` |
| `Sin lanzador` at `watchdog.log` | No copies of `.cmd` | اركضوا مرة اخرى |

## عدد كبير من السكان `wscript.exe` العمليات

كان حشرة النسخة 1.0.0: مُراقبة أطلقت مُلعباً جديداً كل ثلاثين قدماً بدون
تحقق إذا كان هناك واحد على رحلته. الشكل 2-0.0 يمنع هذا بكشف
الملعب الحالي وتبريد 5 دقائق لتوضيح ما تبقى:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## الكروم أو إيدج يتجاهل التصفية

لديهم DoHتطبيق السياسة والتحقق منها `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## الجناح يقول AVSO في الشيك

إذا تم إطلاق الخداع من قبل (سيستيم) خط قيادته ليس شرعياً بدون رفع انها
ألف **الإشعار**ليس حشرة حقيقية ادير الجناح كمدير

## أريد إلغاء كل شيء

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

حافظوا على التكوين و السجلات و الدعم إلا إذا أضفتم `-RemoveData`.

## كلب المراقبة لا يستكمل نبضات القلب (الاختبار 13)

إذا `watchdog.heartbeat` لها ساعات أو أيام، والتحقق من المهمة وهويتها:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

أدغارد يدير `permcheck` الذي يُمْكِنُ أَنْ يُزيلَ SYSTEM مِنْ دليلِ ACL.
هذا هو السبب في أن المراقبة يجب تشغيل مع حساب المستخدم الإداري في S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

إذا كان الملف لا يمكن قراءته/كتابته، اصلح جهاز التحكم الخاص بك مع مجموعة عالية:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

لا تُعيدُ تسجيل كلبِ المراقبةِ كSYSTEM: يمكن لـ(أي سي إل) أن يزيله
(البداية القادمة من (أدغارد

## ويفاي أو IPv6 يواصلان استخدام جهاز التوجيه

If an interface preserves `192.168.0.1` or an IPv6 `fec0:...` DNS, problem does not
إنه في (أدغارد) ولكن في تشكيلة المكيف تحقق من كل شيء
الوصلات البينية، بما في ذلك الوصلات البينية الافتراضية والنائية:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

في ارتفاع **Conole**مرة أخرى تطبيق عدم الأمان:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

الحالة الصحيحة هي `127.0.0.1` IPv4 على جميع الواجهات
لا عودة مع عنوان IP إذا تم تمكين كومة IP6، إضافة `::1` و
الشيك 17 يقوم بمشاورة فعلية مع IPv6 إذا تم تعطيلها
السياسة العامة `DisabledComponents=255` ليس هناك عنوان IPv6 للتحدي
Suite accepts IPv4 as complete status. التفاصيل:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.ar.md).

## DNS back only to 127.0.0.1

إنه الأداء المتوقع لـ (فايلسايف) `AdGuardHome_DNS_Failsafe`أجل
AdGuard responded, adopted `127.0.0.1` حتى لا ينفد النظام من الـ دي إن أي
تسرب أو عطل في الاختبار 17

`AdGuard_Block_Outbound_DNS_UDP` and
`AdGuard_Block_Outbound_DNS_TCP` block port 53 for **any**
البرنامج`Program=Any`بما في ذلك جهاز توجيه لهذا السبب`192.168.0.1`لا
العزيمات؛ والوضع الوظيفي الوحيد هو `127.0.0.1`تحقق من:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

The `test-dhcp-mode.ps1` النص هو تشخيص:
DNS 53, DHCP measures and **الاستعادة فقط** `127.0.0.1`القواعد والقواعد
مهام لا تستخدمه كتشكيلة دائمة لإصلاح شكل الـ دي إن إس
الاستخدام المتعمد:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

على هذه الشبكة، الممر يرفض الـ دي إن أي حتى مع القواعد قبالة، لذلك
مكتب مكافحة المخدرات ومنع الجريمة لا يحل لا تفتح الميناء 53 وتأمل أن تصلحه

## NetBIOS remains at 1/ 2 after hardening

السجل موجود بالفعل `NetbiosOptions=2`لكن المكيف يمكنه الحفاظ على
الحالة السابقة حتى إعادة البدء. `harden-network-protocols.ps1` و
إعادة تشغيل النوافذ لا حاجة لإعادة تشغيل التصلب.

## Rejected access to fortress.manifest.json (test 21)

البيان لا يحتوي على أسرار وينبغي أن يقرأ بدون رفع. ألف
الضمادات العالية:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenerates the manifesto after changing scripts; وإلا، الاختبار 21 أيضا
فشل من قبل هزة قديمة.

## شاحنات مغلقة: جسور`tor-bridges.ps1`)

إذا علق حذاء (تور) أو فشل الإنتاج بشكل مستمر

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## تنبيهات غير مبررة`fortress-alerts.ps1`)

1. تحقق من الوضع الحالي (دون أن تعرض الخنازير):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. تحقق من ذلك `ALERTS_ENABLED=1` في `config\.env`.
3. `NTFY_URL` only accepts `https://` or `http://127.0.0.1` / `http://localhost`
(نُبذت القوات المسلحة لجمهورية كوريا الشعبية الديمقراطية السابقة لتلافي تصفية اسم المعدات إلى
بالطبع
4. إذا تم إغفال إنذار `rate-limited`إنها داخل النافذة
`ALERT_MIN_INTERVAL` (by default 300 s per code).

## التناوب العكسي (`rotate-upstream.ps1`)

If `rotate-upstream.ps1` challenges change (`rolledBack=true` at
`data\upstream-rotation.state.json`، أعيد الدعم تلقائيا
`.bak-rotation-*` because `--check-config`, some YAML or
DNS ثَمَّا يَجْعلُ في `127.0.0.1:53`التحقق من المرشحين والمحاكاة بدون
أكتب:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## عرض موقع مشروع `ERR_ADDRESS_INVALID` (الصفحة 3) (ز) `netflix.com`)

يعمل الشخير في IDS سلبية **لا** صفائح على الشبكة إذا عرض المصفح `ERR_ADDRESS_INVALID`, AdGuard Home الاستجابة `0.0.0.0` لأن الخدمة تظهر في `filtering.blocked_services.ids` أو `C:\AdGuardHome\AdGuardHome.yaml` تحجب القاعدة

1. تحقق من القواعد التي تمنعهم من الدخول إلى الشبكة`http://127.0.0.1:3000` - > *المصورون* أو  محضر المشاورات.
2. سحب الخدمة المقابلة من  الخدمات المغلقة والتطهير من الوحوش`Clear-DnsClientCache`واعادة تحميل `Ctrl+F5`.

## `snort.exe -V` or `SnortIDS` fails with DLs x86 or `Npcap`

The official Snort 2.9.20 Win64 Installer includes 32-bit Winpchap DLs (Ls)`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`داخل `C:\Snort\bin\`اركض `scripts\setup-snort.ps1` (أو نقلهم إلى `C:\Snort\bin\legacy-x86-winpcap-bak\` إضافة `C:\Windows\System32\Npcap` to system `PATH`بدون لمس `WinDivert`.

لتفقد الكومة بأكملها عند النقرة الواحدة `COMPROBAR_SNORT.cmd` (أو) `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Use at universities, workplaces and with VPN

توصيل معدات محمية **الحصن** في شبكة مؤسسية (جامعة جامعية) *eduroam*أو مستشفى أو مكتب أو تجمع مع **VPN**)مؤسسية أو تجارية(تستحدث تفاعلات محددة بين جدار الحماية المحلي لبرنامج الأغذية العالمي، تور/ WinDivert الأنفاق و التكييفات الافتراضية إذا فقدت الإنترنت في هذه السيناريوهات ها هي طبقة تشخيص دقيقة عند الكبسولة

```mermaid
flowchart TD
    Red["🏫 شبكة جامعية / VPN"] --> Gate{"بوابة التقاط أم حظر Tor/53؟"}
    Gate -->|"بوابة التقاط / لا إنترنت مسبق"| Fail1["⚠️ يرى failsafe أن 127.0.0.1:53 TCP حي<br/>لا ينتقل إلى EMERGENCY؛ الجدار الناري يحظر :53 DHCP"]
    Gate -->|"جدار NGFW يحظر Tor أو UDP :53"| Fail2["⚠️ Tor 9050 أو Unbound 5335 محظور<br/>الجسر 5336 يعيد SERVFAIL"]
    Gate -->|"VPN بتقسيم DNS أو مفتاح إيقاف نشط"| Fail3["⚠️ failsafe/analyzer يفرضان 127.0.0.1 على بطاقة VPN<br/>حظر :53/NRPT يقطع الشبكة الداخلية أو مفتاح الإيقاف"]
    Gate -->|"مرشح HaGeZi + MTU الخاص بـ GoodbyeDPI"| Fail4["⚠️ filter_52 يحظر مضيف VPN أو WinDivert يجزئ الحزم عند MTU منخفض"]
```

### السيناريو 1: مقطع على الإنترنت في الجامعة/المركز باستخدام فقط حصنة DNS

على الرغم من **و** ما زال يتم تفعيله بدون شبكة (فايف) من الشائع فقدان الاتصال عن طريق التواصل مع (ويفي) المركز أو (كابل) لخمسة أسباب تقنية محددة

1. **captive gate attached to closed cycle (`Test-AdGuard53`)**:
   - وتتحقق شركة `scripts/failsafe-dns.ps1` إذا كان أدغارد على قيد الحياة بفتح جورب من طراز TCP إلى شركة `127.0.0.1:53` (`Test-AdGuard53`)، ولا تحل المجالات الفعلية (بشكل مباشر لتجنب أيجابية زائفة إذا لم يكن هناك سوى فشل في المراحل الأولى).
   - وبما أن `AdGuardHome.exe` لا تزال نشطة محلياً، فإن شركة **Failsecure لا تدخل شركة `MODO EMERGENCIA`**: ويبقي `127.0.0.1` في مكيف وواي فاي ويبقي `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) نشطة.
   - جهاز توجيه الحرم الجامعي يعترض أو يتطلب استخدام جهازه الداخلي (DNS DHCP) `10.x.x.x` / `172.16.x.x`:: إعادة توجيه بوابة الدخول إلى شبكة الإنترنت وقطع حركة المرور إلى شبكة الإنترنت لتوثيقها. `9050` لا يمكن أن تكتمل *الأحذية*, `doh-tor-bridge.js` (`5336` العائدات `SERVFAIL` ولا يمكن للنوافذ أن تحل البوابة عن طريق برنامج الطوارئ `:53` بينما يتم حجبها بواسطة (فايرول)
2. **University firewalls that block direct nodes or public** Tor DoH:
   - العديد من المعسكرات تستخدم الجدران النارية التي تحجب موانئ (تور) أو بصماتها`9001`, `9030`"أدلة تور" DoH صور عامة
   - النوافذ تشير إلى محدودية الوصول أو *بدون* الوصول إلى الإنترنت `127.0.0.1:53` يستمع إلى المشاورات غير المأجورة تنتهي (`upstream_timeout: 5s` في الساعة `AdGuardHome.yaml` تنتهي حتى قبل `12s` من `doh-tor-bridge.js` جسر).
   - الحل: تم تنشيطه **الجسور `snowflake` أو `obfs4`)**مع `scripts\tor-bridges.ps1` واستخدام الملف**`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS (institutional proxy MITM) or WPAD / PAC**:
   - `doh-tor-bridge.js` strictly valid with the server TLS certificate DoH remote (`dns.quad9.net`, `cloudflare-dns.com`) by DoH a Fixed pics on SOCKS5. If the centre forces an HTTPS proxy with its own certificate before leaving or intercetes SSL without function Tor bridge, the TLS connection fails closed.
   - أيضاً `scripts/harden-network-protocols.ps1` مجموعات `AutoDetect = 0` و `DisableWpad = 1`: إذا احتاج المركز WPAD / PAC autodiscovery to give HTTP / HTTPS output to browsers, the webلاح will be blocked even if the DNS responded.
4. **Using `privacy` (Unbound recursive `:5335`)** profile:
   - The `privacy` بيانات واضحة`53/UDP`مشاورات من Unbound (أ) جميع الشبكات العامة والجامعية تقريباً تمنع حركة المرور `53/UDP` الميناء الذي لا يذهب إلى خادمهم الداخلي لـ (دي إن إس) مما يؤدي إلى المجموع `SERVFAIL` والعودة إلى `tor` ملف
5. **`GoodbyeDPI` (`WinDivert64.sys`) interference with NAC 802.1X or TSO strict**:
   - (ب) إذا استخدم المركز رصد الوصول إلى الشبكة (الشبكة)*Nac*:: 802.1X بوابات أو *الوسط* حساسة `ClientHello` TLS fragmentation / TTL handling, `GoodbyeDPI` يُمكنُ أَنْ يَحْصلَ على كُلّ إتصالاتِ HTTPS مُعلّقة`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`حتى عندما تعمل إدارة الأمن الوطني

### السيناريو 2: مقطع على شبكة الإنترنت باستخدام شبكة الإنترنت + الحصن

عندما ينشط **VPN** (الجامعة) *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard* and or commercial as *مولفاد*, *PrononVPN*, *Tailscale* أعلاه **الحصن**يمكنهم التواطؤ**سبع آليات في آن واحد** وقطع كل من الشبكة الداخلية للمركز والإنترنت:

1. **VPN virtual adapter hijacking by `failsafe-dns.ps1` and `fortress-analyzer.ps1`**:
   - كلاهما `Get-TargetAdapters` (`failsafe-dns.ps1` كما `Get-FortressAdapters` (`fortress-analyzer.ps1` قائمة بجميع المكيفين `Get-NetAdapter -IncludeHidden` مع آي بي و بدون اسم `*Loopback*` ماذا **تتضمن بطاقة الشبكة الافتراضية** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - كل واحد `1–2 minutos` إعادة كتابة الـ دي إن أي من واجهة الشبكة الافتراضية عن طريق إعادتها إلى `127.0.0.1` (و) `::1`واعادة تنشيط `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS Rupture, University Intranet and Windows NRPT rules**:
   - عادة ما تحقن شبكة البرامج الحاسوبية الخاصة الداخلية`10.x.x.x` / `172.16.x.x`و **NRPT** (*جدول السياسات*حل المجالات الداخلية`*.uni.local`المكتبات، الحرم الجامعي عبر النفق
   - بالإكراه `127.0.0.1` (أدغارد) أرسل هذه الأسماء الداخلية من قبل (تور) إلى (كواد9) `NXDOMAIN`وإذا حاول (ويندوز) استخدام منضدة NRPT إلى IP من قبل الحزب الشيوعي النيبالي الموحد / TCP `:53`.. `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`"القاعدة تمنعهم بهدوء" "الكثير من زبائن الشبكة" **مناولة إغلاق النفق أو إغلاق الشبكة بأكملها** الأمن
3. **Front conflict with commercial *Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - عملاء الشبكة ممن لديهم حماية *Anti-DNS-leak* بواسطة جدران النار أي حركة مرور `127.0.0.1:53` أو خارج النفق بينما قواعد القلعة `AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*` أي محاولة لاستعمال مزود الناموسيات لا تمر البطاريات بمشاورات الحمض النووي `DNS_PROBE_FINISHED_NO_INTERNET`).
4. **closed by the list `HaGeZi filter_52`**:
   - The `config/AdGuardHome.template.yaml` القائمة **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** تم تفعيله عن طريق التقصير إذا حاولت الشبكة حلّ مجال الرصيف`vpn.universidad.edu` أو خواديم تجارية AdGuard Homeتلك القائمة يمكن أن تعود `0.0.0.0` / `NXDOMAIN` ومنع النفق من التواصل أو إعادة التواصل
5. **Rebuilding Tor circuits over VPN and timeouts (VPN and timeouts)`5s` vs. `12s`)**:
   - عندما تنهض أو تسقط الناموسيات تُغيّر منضدة (ويندوز) `tor.exe` (`9050`يفقدون مسارهم المادي ويضطرون لإعادة التفاوض 3 *قفزات إلى* خلال تلك الـ10-30 ثانية - أو إذا كان للناقلة - `5s` وقت مستقطع في أدغارد`upstream_timeout: 5s`يقطع الطلب من قبل `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`نهاية، الفيضانات مع `SERVFAIL`.
6. **Double fragmentation by `GoodbyeDPI` + MTU reduced from VPN**:
   - Tunes such as WireGuard `MTU ~1420`أو الشبكة المفتوحة للشبكة (IPsec)`MTU 1280–1380`(أ) خفض حمولة IP. `GoodbyeDPI` (`WinDivert`(ج) تجمّد دورات برنامج المقارنات الدولية أو مركز تبادل المعلومات عن التكنولوجيا بعد حلّ هذه النظم.
7. **A private range with `VirtualAddrNetworkIPv4 10.192.0.0/10` from Tor**:
   - At `config/torrc.template`Tor mapia `.onion` في الساعة `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255` إذا عيّنت الشبكة الجامعية أو مجموعة برنامج التنمية البشرية التابع لشبكة البرامج المواضيعية صوراً في نفس الجزء، سيكون هناك تضارب في المسار مع حركة المرور المحلية/شبكة البرامج المواضيعية.

### تشخيص محدد في البيئة الجامعية أو في شبكة البرامج المواضيعية

أدير هذه الأوامر **PowerShell as** المدير ليرى بالضبط ما يقطع الشبكة

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### How to solve and operate safely at university / VPN

#### الخيار ألف: العيش مع أدغارد + تور (جامعة فيبي دي إن أو شبكة لها رقابة)

1. If the VPN fails to connect, check the Consultation Record (`http://127.0.0.1:3000`واضافة *القواعد العرفية* استثناء ذو أولوية لمجالك في الشبكة إذا `HaGeZi filter_52` يحجبه:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. نطاق التوقيت يرتفع بالتغيير إلى `censorship` (`upstream_timeout: 10s`و إذا كان الحرم الجامعي يحجب (تور) مباشرة `snowflake` الجسور:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. If HTTPS websites are hung with actived or eduroan VPN while solving DNS, temporarily stop only `GoodbyeDPI` (النفق DNS حول تور لا تزال سليمة):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. إذا كانت الشبكة الداخلية أو شبكة الإنترنت تستخدم النطاق `10.192.0.0/10`, `VirtualAddrNetworkIPv4` في `%APPDATA%\tor\torrc` (أو) `C:\AdGuardHome\tor\torrc` (أ) `172.16.0.0/12` والراحة `tor`.

#### الخيار باء: الوقت النظيف (البوابات الرأسمالية، WPAD)

> **مهم:** ليس كافياً للهرب `failsafe-dns.ps1 -Restore`لأنه `AdGuardHome_Fortress_Analyzer` (1 ميم) `AdGuardHome_Fortress_Failsafe`)دقيقتان(`AdGuardHome_Fortress_Watchdog` (5 دقائق) `AdGuardHome_Fortress_Guard`)10 ميم(ستستعيد المهام `127.0.0.1` وقواعد الجدار الناري تلقائيا بعد بضع دقائق.

**1. (أ) أن تُكرّر الحصن لتوثيق البوابة الأسرية أو استخدام شبكة الإنترنت غير المتوافقة مع الشركات:**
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

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. إعادة تنشيط القلعة بأكملها بعد إتمامها (بعد مرور البوابة الأسرية أو فصل الشبكة):**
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
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## فهرس إضافي لقطع الاتصالات المحتملة على شبكة الإنترنت

وبالإضافة إلى السيناريوهات المتعلقة بالجامعة والشبكة، يغطي الجدول التالي جميع الإخفاقات المعروفة الأخرى القادرة على ترك المعدات كليا أو جزئيا دون الوصول إلى الإنترنت:

| سبب المحكمة | الأعراض النمطية | التشخيص المكثف | القرار |
|---|---|---|---|
| **Hotel / airport / train captive gate**| (واي فاي) يقول "إتواصل بدون الإنترنت" "المصفوف لا يفتح الصفحة أو المواقع" | `failsafe-dns.ps1` انظر `127.0.0.1:53` على قيد الحياة وقطع الطريق `:53` إلى DHCP من جهاز التوجيه. | ليدير مؤقتاً**الخيار باء (نموذج كليان)** من القسم السابق لتوثيق البوابة وإعادة تنشيطها فيما بعد. |
| **Fold System Watch (NTP / CMOS / dual-boot)**| تقريبا**كل شيء** الفشل في المجالات (`SERVFAIL`و(تور) لا ينهيان الحذاء حتى لو كان للشبكة المادية ناتج | وقت الفحص `Get-Date` و `w32tm /query /status`رفض تور توافق الآراء خارج النافذة DNSSEC (`enable_dnssec: true`إبطال مفعوله `RRSIG` التوقيعات | ترجمة`w32tm /resync /force` أو تسويات الوقت في ويندوس `tor` و `AdGuardHome`. |
| **Profile `privacy` (Unbound `5335`في نظام ISP / جهاز تصفية `:53` خارجا** | عندما يمر `-Profile privacy` كل الملاحه تضيع في الحال `tor` عودي | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` وقت الاستقالة: برنامج متطوعي الأمم المتحدة/برنامج TCP `:53` شبكة قصيرة مباشرة من Unbound. | العودة إلى `tor` موجز: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Network IPv6-only or RDNSS `fec0:...` with `aaaa_disabled: true`** | والشبكات المتنقلة أو الحرم الجامعي المزدوج لا تخصص سوى خادم تشغيلي من طراز IPv6 أو خادوم آخر من طراز DHCPv6. | وتظهر شركة `Get-DnsClientServerAddress -AddressFamily IPv6` المشغل DNS أو IPv4 أخطاء في المسار في `Get-NetRoute`. | In networks with an actual native and non-operational IPv6 stack, check `ClientUseIPv6` at `torrc` and `aaaa_disabled` at `AdGuardHome.yaml`, or pause with Option B. |
| **Fast Switch WiFi ↔ Ethernet/ USB Dock or** Hibernation Awaking | بعد إستئناف الحاسوب المحمول أو الاستيلاء على مكيّف من طراز Ethernet USB-C (`Ethernet 2`)، يعطي كل شيء الوقت ل30-90 s أو لا يحل. | `watchdog.ps1` only coincidehronizes `bind_hosts` for `Wi-Fi` and `Ethernet` letters and previous TCP / TLS sessions of Tor and `doh-tor-bridge.js` are hung. | `Restart-Service tor -Force`, reset `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` and `brave://restart` / `chrome://restart` task. |
| **bridge DoH / Tor `5336` stopped or saturated** | `AdGuardHome` responds to `:53` TCP but every non-caked query returns `SERVFAIL`. | وتفشل شركة `Test-NetConnection 127.0.0.1 -Port 5336` أو تبين شركة `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` أخطاء متتالية من TLS/ SOCKS5. | اركض `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` أو إعادة التشكيل اليدوي `AdGuardHome_Fortress_DoHBridge`. |
| إغلاق دليل **/حوادث `AdGuardHome` قبل تشغيل الفشل (من نافذة)** | الملاحة توقفت فجأة بعد إيقاف (أدغارد) باليد | `Get-Service AdGuardHome` is `Stopped` while `AdGuard_Block_Outbound_DNS_UDP/TCP` remains at `Enabled=True`. | ابدأ `Start-Service AdGuardHome` أو الهرب `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` على الفور |
| **Incompatibility with `GoodbyeDPI` with EDR, anticheats or IPS** | `Resolve-DnsName github.com -Server 127.0.0.1` يعمل لكن المتجول يفشل `ERR_CONNECTION_RESET` أو حمولة غير محدودة | بإيقاف الخدمة `GoodbyeDPI` الصفحات تحمل في الحال | `Stop-Service GoodbyeDPI -Force` (If the cut persists with reset, set mode in service or maintain DNS / Tor without `WinDivert`). |
| **لبنة انتقائية زائفة`ERR_ADDRESS_INVALID` / HaGeZi / Sentinel AI lists)** | وتوقف موقع واحد أو أكثر من المواقع المشروعة الملموسة عن الافتتاح بسقوط جزئي. | In `http://127.0.0.1:3000` (*سجل المشاورات* تم إغلاق المجال `0.0.0.0` من قبل `blocked_services` أو القاعدة `ai_dns_guard.js`). | Unblock service or add exception `@@||dominio^$important` and run `Clear-DnsClientCache` + `Ctrl+F5`. |
| **حارس دخول (تور) يسقط أو يخنقه** | (تور) `Running` و `9050`لكن `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/`سيء و سيء | `scripts\tor-bridges.ps1 -Check` وتفيد التقارير باستمرار فشل الناتج أو ركود الأحذية. | الدائرة أو النشاط `snowflake` / `obfs4` الجسر: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## لا يوجد شيء خاطئ

إذا كنت تريد التحقق بشكل تجريبي ومستقل `test_fortress.ps1` و `verify_snort.ps1` تلك الجدران النارية تحجب التسربات الفعلية `8.8.8.8` / `853` أن DNSSEC Rejected `dnssec-failed.org` أن (تور) يغير برنامجك دون استخدام جهاز تحديد المواقع الخاص بك `alert.ids` (و) أن خدمات (وايدوج) التي فقدت في أقل من `40 s` بعد الاختبارات الثمانية **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.ar.md)**.
