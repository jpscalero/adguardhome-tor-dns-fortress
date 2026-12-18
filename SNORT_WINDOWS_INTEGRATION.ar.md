# تكامل Snort 2.9.x IDS الأصلي على Windows 11 ("The Fortress")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **الحالة:** تكامل مُتحقق منه ويعمل في وضع نظام كشف التسلل السلبي (passive IDS) على Windows 11 Pro دون التداخل مع AdGuard Home (`127.0.0.1:53` / `::1:53`)، أو Tor SOCKS5 (`127.0.0.1:9050`)، أو GoodbyeDPI (`WinDivert64.sys`).

---

## 1. الإصدارات والمكوّنات المنشورة

| المكوّن | الإصدار / البنية المُتحقق منها | المسار / الخدمة |
| :--- | :--- | :--- |
| **نظام التشغيل** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | مضيف Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | خدمة `GoodbyeDPI` (`Running`، تتعايش مع `npcap`) |
| **AdGuard Home** | يرتبط حصرياً بالعنوانين `127.0.0.1:53` و `::1:53` (TCP/UDP) | خدمة `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | خدمة `tor` (`Running`) |

---

## 2. خريطة المسارات والخدمات والمهام المجدولة

### ملفات المستودع

- **مُثبّت ومُكامِل Snort:** `scripts/setup-snort.ps1` (يكتشف تلقائياً محوّل الشبكة المحلية النشط، والشبكة الفرعية، وعنوان IP المحلي، والبوابة، ومسار NPF؛ ويدعم `-DryRun` و `-Undo`).
- **قالب التهيئة:** `config/snort.conf.template` (يُولّد الملف `C:\Snort\etc\snort.conf`).
- **القواعد المحلية المُصدّرة:** `config/local.rules` (27 قاعدة نشطة أحادية السطر، بنطاق SID `1000001`–`1000081`، باستخدام المتغيرات `$HOME_NET` و `$LOCAL_IP` و `$GATEWAY_IP`).
- **مراقب الإشعارات الفورية الآمن (`ntfy`):** `scripts/snort-notify.ps1` (يُنشر إلى `C:\Snort\snort-notify.ps1`).
- **تدوير السجلات:** `scripts/snort-logrotate.ps1` (يُنشر إلى `C:\Snort\snort-logrotate.ps1`).
- **مراقب The Fortress Watchdog:** `scripts/watchdog.ps1` (يُنشر إلى `C:\AdGuardHome\watchdog.ps1`).
- **التحقق بنقرة واحدة:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **التراجع الكامل:** `revert_snort.ps1`.

### ملفات الإنتاج (`C:\Snort` و `C:\AdGuardHome`)

- **الملف التنفيذي لـ Snort:** `C:\Snort\bin\snort.exe` (تم نقل مكتبات WinPcap DLL ذات بنية 32-bit المرفقة مع مثبّت Snort إلى `C:\Snort\bin\legacy-x86-winpcap-bak\` حتى يتم تحميل مكتبات Npcap x64 بدلاً منها).
- **التهيئة:** `C:\Snort\etc\snort.conf` (النسخة الاحتياطية الأصلية في `C:\Snort\etc\snort.conf.orig`).
- **القواعد المحلية:** `C:\Snort\rules\local.rules`.
- **المعالجات المسبقة (Preprocessors):** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` و `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **سجل التنبيهات (مصدر الحقيقة):** `C:\Snort\log\alert.ids`.
- **الأرشيفات المدوّرة:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **تهيئة ntfy المشفرة بـ DPAPI:** `C:\Snort\etc\notify.env` (قائمة التحكم بالوصول ACL مقيدة بصلاحيات `SYSTEM` و `Administrators` و `LOCAL SERVICE` / `S-1-5-19` للقراءة فقط).
- **سجل المراقب:** `C:\Snort\log\notify\snort-notify.log`.
- **النسخة الاحتياطية والبيان قبل تثبيت Snort:** `C:\AdGuardHome\backup-pre-snort\` و `C:\AdGuardHome\fortress.manifest.json`.

### الخدمات والمهام المجدولة

- **خدمة Windows `SnortIDS`** (NSSM، `Automatic`، التبعية `npcap`، `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **المهمة `Snort_Notify_Watcher`**: تشغّل `C:\Snort\snort-notify.ps1` عند بدء التشغيل تحت حساب أقل الامتيازات `S-1-5-19` (`LOCAL SERVICE`، إعادة تشغيل تلقائية عند الفشل، قراءة عبر `FileShare.ReadWrite | Delete`، منع تكرار التنبيهات خلال `20 s` للحالات العامة / `60 s` لحركة الاكتشاف، وحد أقصى للدفعات 6 إشعارات كل `15 s` مع تجميع الأحداث).
- **المهمة `Snort_LogRotate`**: تشغّل `C:\Snort\snort-logrotate.ps1` يومياً عند `03:30` وكل `6 h` (تدوّر وتضغط `alert.ids` عندما يتجاوز `> 10 MB` أو مع `-Force`، وتحتفظ بـ 14 أرشيف `.zip`، وتُزيل ملفات التقاط الحزم `snort.log.*` الأقدم من `> 24 h`).
- **المهمة `AdGuardHome_Fortress_Watchdog`**: تراقب `SnortIDS`، وعملية `snort.exe`، ووجود/نمو الملف `C:\Snort\log\alert.ids`، وعملية `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. النشر على جهاز جديد

1. ثبّت **Npcap** (مع تفعيل *Loopback Support*، وترك `WinDivert` دون تعديل) و **Snort 2.9.x Win64** في `C:\Snort` (يمكنك تمرير مسارات المثبّتات المحلية عبر المعاملات إذا لم تكن موجودة مسبقاً).
2. شغّل بصلاحيات المسؤول (Administrator):

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. تحقق من كل شيء بالنقر المزدوج على **`COMPROBAR_SNORT.cmd`** (أو بتشغيل `verify_snort.ps1`).

---

## 4. واجهات NPF وقيود Windows 11

المخرجات ذات الصلة من `snort -W` (تتطلب وجود `C:\Windows\System32\Npcap` و `C:\Snort\bin` في متغير `PATH` على مستوى الجهاز):

| الدور | الواجهة النموذجية | مسار NPF | الغرض |
| :---: | :--- | :--- | :--- |
| **رئيسي** | المحوّل الفعلي النشط (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **خدمة `SnortIDS`**: الشبكة الفرعية `<SUBRED_LAN>`، الحركة الصادرة، تسريبات DNS/DoT، اكتشاف الشبكة المحلية |
| **اختياري** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **عند الطلب**: حركة `127.0.0.1` (AdGuard `127.0.0.1:53`، Tor `9050`، الاختبارات المحلية ضد `<IP_LOCAL>`) |

### ملاحظات تقنية وقيود موثّقة

1. **مكتبات DLL ببنية 32-bit داخل مثبّت Snort 2.9.20 Win64 الرسمي:** يثبّت `Snort_2_9_20_Installer.x64.exe` ملف `snort.exe` ومجلد `lib\` ببنية 64-bit، لكنه يضع مكتبات `wpcap.dll` و `Packet.dll` و `WanPacket.dll` و `npptools.dll` ببنية 32-bit داخل `C:\Snort\bin\`. يضمن نقلها إلى `legacy-x86-winpcap-bak\` وتقديم `C:\Windows\System32\Npcap` في `PATH` و `AppEnvironmentExtra` أن يُحمّل Snort مكتبات Npcap (`1.89`) الأصلية ببنية x64 دون المساس بـ `WinDivert`.
2. **تفريغ المجموع الاختباري (Checksum offload) على بطاقات شبكة Windows:** يضبط `snort.conf.template` الخيار `config checksum_mode: none` حتى لا يُسقط Snort بصمت الحزم الصادرة التي يلتقطها Npcap قبل تفريغ المجموع الاختباري عبر العتاد.
3. **حركة الاسترجاع المحلي (`127.0.0.1`) والاتصالات الذاتية نحو `<IP_LOCAL>`:** في نظام Windows، تمر الاتصالات من المضيف نفسه إلى `127.0.0.1` أو إلى عنوان IP الخاص به عبر `\Device\NPF_Loopback` بدلاً من بطاقة الشبكة الفعلية. تراقب الخدمة الدائمة المحوّل الفعلي لتجنب الضجيج المستمر الناتج عن `decoy_dns.js` / `doh-tor-bridge.js` وتنازع الوصول على `alert.ids`. لفحص الاسترجاع المحلي عند الطلب:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **وضع الاختلاط (Promiscuous mode) على Wi-Fi (وضع 802.11 Managed Mode):** مع Npcap على شبكة Wi-Fi (`Dot11Support=0`)، يلتقط Snort بشكل سلبي حركة **البث المتعدد/البث العام/الطبقة الثانية (multicast/broadcast/Layer-2)** الفعلية لأطراف ثالثة على الشبكة المحلية (تم التحقق منه عبر إطارات mDNS لـ IPv4/IPv6 من أطراف ثالثة إلى `224.0.0.251:5353` / `ff02::fb:5353`). في وضع البنية التحتية 802.11 دون وضع المراقبة (Monitor Mode) أو Ethernet السلكي، تُسقط برمجيات Wi-Fi الثابتة حركة البث الأحادي (unicast) الموجهة حصراً لعناوين MAC أخرى على الشبكة المحلية.
5. **التفاعل مع جدار حماية Windows (WFP) و AdGuard Home:**
   - تحظر قواعد `AdGuard_Block_Outbound_DNS_UDP/TCP` حركة DNS الصادرة عند طبقة WFP قبل وصولها إلى برنامج تشغيل LWF الخاص بـ Npcap؛ ويعمل Snort كطبقة كشف ثانية في حال تم تعطيل جدار الحماية أو تجاوزه.
   - يحظر AdGuard Home النطاقات المُهيّأة عبر إرجاع `0.0.0.0` على مستوى DNS (`127.0.0.1:53`)؛ وإذا حاول عميل إجراء اتصالات HTTP/HTTPS مباشرة عبر عنوان IP مع ترويسة `Host` مراقَبة أو SNI مراقَب، يظل Snort قادراً على اكتشافها حتى مع تفعيل `GoodbyeDPI`.

---

## 5. ملخص القواعد في `config/local.rules`

| SID | البروتوكول / التدفق | الوصف / الرسالة |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP (`any`, `53`, `80,443,8080`) | الوصول إلى `facebook` (HTTP/SNI/DNS) والنطاقات المراقَبة (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) وطلبات ping الخارجية |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN، FIN، XMAS، NULL، حمولة `Nmap`) ومسح الشبكة المحلية |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS، LLMNR، NBT-NS) |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"` (`content:"wpad"; nocase;`) |
| `1000080`–`1000081` | TCP | تسريبات DoT (`853`) خارج Tor والفحوصات الخارجية ضد منافذ Fortress الداخلية (`3000,5335,5336,5350,9050,9051`) |

---

## 6. نتائج التحقق

| # | الفحص الإلزامي | النتيجة | الأدلة المرصودة |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` و `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · إدراج 10 واجهات NPF (المحوّل الفعلي + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `27 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | قاعدة ICMP (`ping` إلى البوابة) | **PASS** | تسجيل `SID 1000010`: `"Haciendo ping entre equipos de la red"` في `C:\Snort\log\alert.ids` |
| 3b | قواعد Nmap (SYN، FIN، XMAS، NULL، Payload) و SSH `:22` | **PASS** | انطلق `SID 1000020` و `1000030` عبر مقبس TCP على `\Device\NPF_Loopback`؛ وانطلقت `SID 1000020`–`1000027` و `1000030` و `1000081` على المحوّل الفعلي (`alert.ids`) عبر إطارات الطبقة الثانية `wpcap.dll` |
| 3c | قاعدة RDP (`:3389`) | **PASS** | انطلق `SID 1000040`: `"Intento de conexión RDP"` عبر مقبس TCP على المحوّل الفعلي و Loopback |
| 3d | النطاقات المراقَبة (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | انطلقت `SID 1000001` و `1000003` و `1000004` و `1000005` عبر HTTP TCP `:80` و `SID 1000002` (DNS UDP `:53`) على Loopback |
| 3e | تسريبات DNS (`:53`) و DoT (`:853`) | **PASS** | جدار حماية WFP يحظر مقبس UDP `:53` الصادر قبل وصوله إلى المحوّل الفعلي؛ وتم التحقق من `SID 1000050` و `1000051` و `1000080` في `alert.ids` عبر `wpcap.dll` |
| 3f | الاكتشاف المحلي و WPAD | **PASS** | تسجيل `SID 1000060` (mDNS السلبي على الشبكة المحلية)، و `SID 1000061` (LLMNR `:5355`)، و `SID 1000062` (NBT-NS `:137`)، و `SID 1000070`، و `SID 1000071` (WPAD UDP/TCP) في `alert.ids` |
| 4 | وضع الاختلاط / حركة أطراف ثالثة على الشبكة المحلية | **PASS (قيد 802.11)** | تم التقاط إطارات البث المتعدد mDNS لـ IPv4/IPv6 من أطراف ثالثة بشكل سلبي؛ البث الأحادي 802.11 لأطراف ثالثة مقيد ببرمجيات Wi-Fi الثابتة دون وضع Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` والتدوير | **PASS** | الملف `alert.ids` نشط وينمو أثناء الاختبارات؛ تم التحقق من `snort-logrotate.ps1` (`ExitCode: 0`) وأرشيف zip `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | خدمة Windows الدائمة و Watchdog | **PASS** | `SnortIDS` (`Automatic`, `Running`)؛ بعد `Stop-Service SnortIDS -Force`، استعادته أداة `watchdog.ps1` خلال **4 s** وسجّلت `SNORT_RESTART`؛ ونجح `integrity-check.ps1 -Verify` (`49` ملفاً) |
| 7 | الإشعارات الفورية الآمنة (`ntfy`) | **PASS** | تم تسليم الاختبار اليدوي (`snort-notify.ps1 -Test`) والتنبيهات الحقيقية عبر `tor-socks5` (مع بديل HTTPS المباشر)؛ مع سقف دفعات 6 إرسالات/`15 s` و `20 s`/`60 s` لكل SID؛ وتنقية عناوين IP الداخلية (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | التعايش مع The Fortress وزمن الاستجابة | **PASS** | نجح `test_fortress.ps1` بنتيجة **28/28 OK** و `verify_snort.ps1` بنتيجة **28/28 OK**؛ الخدمات `AdGuardHome` و `tor` و `GoodbyeDPI` و `npcap` و `WinDivert` في حالة `Running`؛ زمن DNS المحلي `40 ms` (غير مخبّأ) / `1 ms` (مخبّأ)؛ خروج Tor `223 ms` |

---

## 7. إدارة قناة ntfy الآمنة وتدوير الموضوع (Topic)

يُشفّر الموضوع العشوائي عالي الإنتروبيا (`fortress-snort-<32 hex>`) باستخدام **DPAPI (`LocalMachine`)** داخل `C:\Snort\etc\notify.env` ولا يُكتب مطلقاً في السجلات أو الشيفرة المصدرية.

- **عرض رابط الاشتراك الحالي** (للمسؤول فقط، للاشتراك في تطبيق `ntfy` على الهاتف المحمول):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **تدوير الموضوع تشفيرياً** (يُولّد موضوعاً جديداً بطول 128-bit، ويعيد تشفير `notify.env`، ويعيد تشغيل المراقب):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **إرسال إشعار اختباري يدوي:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. التراجع الكامل

لإزالة تكامل Snort بشكل نظيف (الخدمات، والمهام المجدولة، وعملية المراقب، وإدخالات `PATH` المضافة، ومجلد `C:\Snort`، واستعادة الملفين الأصليين `watchdog.ps1` + `fortress.manifest.json`) دون المساس بـ `AdGuardHome` أو `tor` أو `GoodbyeDPI` أو `WinDivert` أو `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
