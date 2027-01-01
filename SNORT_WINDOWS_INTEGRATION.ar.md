# Native integration of Snort 2.9.x ids into Windows 11 (The Fortress)

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> إصدارات مرجعية: v2.2.10 و v2.2.9 مع AdGuard Home v1.0.2.

> **الحالة:**:: مراقبة ودمج العمليات بطريقة سلبية في نظام المعلومات الإنمائية الدولية إلى شركة Windows 11 AdGuard Home (`127.0.0.1:53` / `::1:53` (تور) SOCKS5 (`127.0.0.1:9050` و GoodbyeDPI (`WinDivert64.sys`).

> **Repository and Reissue dedicated to Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (يرجى) `v1.0.0`, `snort-fortress-v1.0.0.zip` طردك `INSTALAR_SNORT.cmd` Installer works in two ways that are automatically detectable:
>
> - **الحكم الذاتي (الشخير فقط):** لا تتطلب AdGuard Home"تور" GoodbyeDPI. ntfy الإخطارات المقدمة من شركة HTTPS و23 شيك (`verify_snort.ps1 -Standalone`-الرصد
> - **Joint (with The Fortress):** ntfy by Tor with direct HTTPS support, datchdog support / `C:\AdGuardHome\backup-pre-snort` manifold and 28 check check.
>
> هذه الوثيقة تصف الاندماج في مستودع القلعة الشبحي يحتوي على الدليل الكامل للطريقتين.

---

> v2.2.10.

> v2.2.9.

## 1 الزيارات والمكونات

| العنصر | Version / Build check | طريق/خدمة |
| :--- | :--- | :--- |
| **نظام التشغيل** | Microsoft Windows 11 `10.0.26300` (64-bit) | الرياح المضيفة |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI` (`Running`, co-exists with `npcap`) |
| **AdGuard Home** | Do listen exclusively to `127.0.0.1:53` and `::1:53` (TCP / UDP) | `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · `9051` Control · DNSPort `5350` | `tor` (`Running`) |

---

## 2. خريطة الطريق والخدمات والمهام المقررة

### الملفات في المستودع

- **شخير غير مكتمل ومتكامل:** `scripts/setup-snort.ps1` (مكيف نشط للشبكة المحلية، وشبكة فرعية، وشبكة الإنترنت المحلية، وبوابة ومسار الجبهة الوطنية القومية الليبرية) `-DryRun` و `-Undo`).
- **نموذج الثقة:** `config/snort.conf.template` (generates `C:\Snort\etc\snort.conf`).
- **القواعد المحلية المُصنَّفة بالإصدارات:** `config/local.rules` و`extras/snort/local.rules` (المجموعة نفسها من **76 قاعدة** بترميز ASCII، المعرّفات SID `1000001`–`1000133`، مع المتغيرات `$HOME_NET` و`$LOCAL_IP` و`$GATEWAY_IP`؛ تشمل `1000072` لمسار `/wpad.dat`، و`1000113` لـ DoQ، والقواعد الـ 20 الجديدة في `v3.0.0` من `1000114`–`1000133` ضد تجاوز DoH وأنفاق DNS وتسريب `.onion` وخوادم C2 الحديثة والحركة الجانبية وأدوات LOLBins).
- **Watcher push secure (`ntfy`):** `scripts/snort-notify.ps1` (منشور في `C:\Snort\snort-notify.ps1`).
- **التناوب:** `scripts/snort-logrotate.ps1` (نُشر في) `C:\Snort\snort-logrotate.ps1`).
- **شاهد من الحصن** `scripts/watchdog.ps1` (نُشر في) `C:\AdGuardHome\watchdog.ps1`).
- **الشيك 1-click:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **مدير شخير:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 خيارا: الحالة، الإنذار، القواعد، التشكيل، التحقق، الخدمة، التناوب، الإخطارات، النزاهة، التقارير، المهام والمساعدة).
- **التحويل الكامل:** `revert_snort.ps1`.

### الأفلام في الإنتاج`C:\Snort` و `C:\AdGuardHome`)

- **(بيني سنورت)** `C:\Snort\bin\snort.exe` (وينبشاب X86 DLS المدرجة في حزمة الشخير تم نقلها إلى `C:\Snort\bin\legacy-x86-winpcap-bak\` to load Npcap's DLS X64.
- **الثقة:** `C:\Snort\etc\snort.conf` (مؤخرة أصلية) `C:\Snort\etc\snort.conf.orig`).
- **القواعد المحلية:** `C:\Snort\rules\local.rules`.
- **المعالجون:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` و `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **عدد الإنذارات (مصدر الحقيقة):** `C:\Snort\log\alert.ids`.
- **Compressed Rotation File:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Encryption DPAPI of ntfy:** `C:\Snort\etc\notify.env` (ACL restricted to `SYSTEM`, `Administradores` and `SERVICIO LOCAL` / `S-1-5-19`).
- **لوغ من المراقب:** `C:\Snort\log\notify\snort-notify.log`.
- **Retirement and manifold:** `C:\AdGuardHome\backup-pre-snort\` and `C:\AdGuardHome\fortress.manifest.json`.

### الخدمات والمهام المقررة

- **Windows Service `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Task `Snort_Notify_Watcher`**: تشغيل `C:\Snort\snort-notify.ps1` في البداية مع الحد الأدنى من الامتيازات `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`)، وإعادة التشغيل التلقائي مع العجز، والقراءة مع `FileShare.ReadWrite | Delete`، والازدواج بين شركة `20 s` العامة `60 s` 6 شحنات في `15 s` وتجميع الأحداث.
- **الاختبار `Snort_LogRotate`**: `C:\Snort\snort-logrotate.ps1` يوميا إلى `03:30` وكل `6 h` (خمر وضغط) `alert.ids` كما يتخطى `10 MB` أو مع `-Force`محفوظات 14 `.zip` الملفات والتطهير `snort.log.*` > `24 h` الكميات المصيدة).
- **Test `AdGuardHome_Fortress_Watchdog`**: رصد عملية `SnortIDS`, `snort.exe`, `C:\Snort\log\alert.ids` existence / growth and `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3 النشر في فريق جديد

1. Install **Npcap**)مع(*الدعم* تم تنشيطها بدون `WinDivert`و **Snort 2.9.x Win64** في الساعة `C:\Snort` (يُمكنكم تمرير تركيبات محلية بواسطة البارامترات إذا كانوا غائبين حالياً).
2. وهو يدير منصب المدير:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. تحققي من كل شيء بضربتين **`COMPROBAR_SNORT.cmd`** أو الهرب `verify_snort.ps1`).

---

## 4. واجهات وقيود الجبهة الوطنية القومية الوطنية القومية على النوافذ

قائمة هامة `snort -W` (الاحتياجات) `C:\Windows\System32\Npcap` و `C:\Snort\bin` في النظام `PATH`):

| الدور | واجهة نموذجية | NPF route | الاستخدام |
| :---: | :--- | :--- | :--- |
| **Main**| عامل تكييف بدني نشط`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Service `SnortIDS`**: `<SUBRED_LAN>` subnetwork, outsourced traffic, DNS / DoT leaks, LAN discovery |
| **Optional**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Under demand**: `127.0.0.1` traffic (AdGuard `127.0.0.1:53`, Tor `9050`, local tests against `<IP_LOCAL>`) |

### الملاحظات والقيود التقنية الموثقة

1.  **DLLPs at the official Snort 32- installer 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` و `lib\` 64قطعة ولكن تشمل `wpcap.dll`, `Packet.dll`, `WanPacket.dll` و `npptools.dll` على 32 قطعة في الداخل `C:\Snort\bin\` لإعادتهم `legacy-x86-winpcap-bak\` ووضعها من قبل `C:\Windows\System32\Npcap` في `PATH` و `AppEnvironmentExtra` (سنورت) يحمّل الدنس الحقيقي (إكس 64) Npcap (`1.89` بدون تغيير `WinDivert`.
2.  **تفريغ الشيكات في (نيك ويندوز)** In `snort.conf.template` الشكل `config checksum_mode: none` حتى يتم القبض على الطرد Npcap قبل تنزيل الشيكات بواسطة الأجهزة لا تستبعد من قبل سنورت
3. **Loopback Traffic (`127.0.0.1`) and auto- connections to `<IP_LOCAL>`:** On Windows, connections from his own host to `127.0.0.1` or his own IP circulated through `\Device\NPF_Loopback` and do not pass through physical NIC. The physical adapter is prioritized in continuous service to avoid constant noise from `decoy_dns.js` / `doh-tor-bridge.js` and to avoid containment from `alert.ids`. للتفتيش على الثغرة في آن واحد:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4.  **Promiscuo Mode at WiFi (802.11 Managed Mode):**مع Npcap عن وي - فاي `Dot11Support=0` (سنورت) يلتقط حركة المرور الفعلية من أطراف ثالثة**متعددة البث/البث التلفزيوني/الصف الثاني** of the LAN (checked with models) mDNS IPv4 / IPv6 from other local network equipment to `224.0.0.251:5353` / `ff02::fb:5353` في و - فاي في البنية التحتية بدون *مرصد مودي* أو كابل Ethernet, firmware 802.11 discard unicast intended exclusively for other LAN MACs.
5. **Interaction with Windows Firewall (WFP) and AdGuard Home:**
   - The `AdGuard_Block_Outbound_DNS_UDP/TCP` القواعد تمنع المشاورات التي أجراها برنامج الأغذية العالمي قبل الوصول إلى Npcap سائق لو دبليو دبليو، الشخير يعمل ككشافة ثانية إذا كان الجدار الناري معاقاً أو بعيد المنال.
   - (أ) إنشاء مساحات من طراز AdGuard Home عن طريق إعادة `0.0.0.0` إلى DNS (`127.0.0.1:53`)؛ If a client tries IP-directly HTTP / HTTPS with monitoring `Host` or SNI, Snort detects it even with active `GoodbyeDPI`.


6. **Multicast local at `HOME_NET` (2.2.7): وتشمل** `HOME_NET`QADQ`224.0.0.0/4` فضلا عن شبكة LAN و`127.0.0.1/32`. ومن ثم لا يتزامن برنامج SSDP/ UPnP و mDNS من الشبكة المحلية مع `!$HOME_NET` ووقف تنبيهات وضع العلامات على الإنترنت (قاعدة `1000100`). ولا تزال قواعد محددة تغطي الاتجار المريب المتعدد البث.

---

## 5. ملخص القواعد في `config/local.rules` (76 قاعدة)

| SID | البروتوكول/التدفق | الوصف/الرسالة |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` and TLS SNI `443` (`1000006` - `1000009`) | Access to `facebook` (HTTP / SNI / DNS) and monitoring domains (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (ICMP)`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) and outside ping |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NUL, Payload `Nmap`) and LAN sweeping |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (only to the protected machine) |
| `1000050`–`1000051` | UDP/ TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) and `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) outside of Tor and an outside attempt at internal ports Fortress (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Gist force SSH (`22`) and RDP (`3389`) with 6 SYN / 60 s, common port scanning (8 / 5 s), SYN sweep (25 / 10 s) and ICMP flood (20 / 5 s) with `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` و `$HOME_NET ->!$HOME_NET` | Remote access from outside the LAN (`21,22,23,445,3389`والهاتف ((`23`FTP`21`(SMB)`445`(RDP)`3389`and VNC ()`5900`إلى الإنترنت |
| `1000100`–`1000103` | UDP `1900`TCP backdoor, ICMP | SSDP / UPnP to the Internet (excludes local multicast), connections to backdoor / C2 ports (`1337,4444,4445,6667,31337`), Internet entry to these ports and ICMP exfiltration (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | المستعملون - العملاء `curl`, `wget`, PowerShell, `python-requests` و `Go-http-client` `.exe`, `.ps1` و `.bat` عمليات تنزيل من قبل شركة HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | تسريب محتمل لـ DNS-over-QUIC (`853/UDP`) خارج Tor |
| `1000114`–`1000117` | TCP/UDP `443` نحو عناوين DoH وTLS SNI | تسريب DoH مباشر عبر TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) وعبر SNI (`dns.google`، `cloudflare-dns.com`، NextDNS، AdGuard، OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | استعلام DNS ضخم عبر UDP (`dsize:>200`، أنفاق)، واندفاع DNS خارجي عبر TCP (10/30 ثانية)، وتسريب محتمل لـ `.onion` خارج Tor |
| `1000121`–`1000123` | TCP C2 / IRC | اتصالات صادرة/واردة نحو منافذ C2 الشائعة (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) وقناة IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP محلي/خارجي | حركة جانبية عبر WinRM (`5985/5986`) وWMI/RPC (`135`)، ومسح/قوة غاشمة على SMB (`445`، 6/30 ثانية)، ووصول خارجي إلى Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | أدوات LOLBins عبر HTTP (`CertUtil`، `Microsoft BITS`، مُحمّلات `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`)، وتنزيلات `.dll`/`.msi` عبر HTTP، واندفاع NTP (`15/60 ثانية`) |

---

## 6 نتائج التقييم

| # | الاختبار الإلزامي | النتيجة | الأدلة |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` and `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 listed NPF interfaces (physical adapter + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3(أ) | ICMP rule (ICMP rule)`ping` عند الباب | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registered with `C:\Snort\log\alert.ids` |
| 3(ب) | قواعد نموذجية (SYN, FIN, XMAS, NUL, Payload) و SSH `:22` | **PASS** | `SID 1000020`, `1000030` طُردت من قِبل قذيفة TCP `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` أُطلق النار على المكيّف المادي (المتطوّر)`alert.ids`استخدام L2 مع `wpcap.dll` |
| 3 ج | قاعدة خطة التنمية الإقليمية`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` fired by TCP socket to `$LOCAL_IP:3389` captured at `\Device\NPF_Loopback` (connections to the host itself do not cross physical NIC) |
| 3 د | مجالات الرصد`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` fired using HTTP TCP `:80` and `SID 1000002` (DNS UDP `:53`) at Loopback |
| 3e | Fuga DNS (`:53`) and DoT (`:853`) | **PASS** | حاويات برنامج الأغذية العالمي واضحة `:53` جورب قبل الوصول إلى المكيّف المادي. `SID 1000050`, `1000051` و `1000080` تم التحقق منها `alert.ids` استخدام `wpcap.dll` |
| 3(و) | الاكتشافات المحلية WPAD | **PASS** |  `SID 1000060` (mDNS المسؤولية، `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP, `SID 1000071` (WPAD `Host: wpad` في `http_header` و `SID 1000072` (WPAD `/wpad.dat` في `http_uri` المسجلة `alert.ids`  |
| 4 | طريقة/حركة غير محلية | **PASS (حد أقصى 802.11)** | الحفر المتعددة السواتل mDNS IPv4 / IPv6 from passively caught third parties Unicast 802.11 among third parties limited by autoFi firmware without Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` and rotation | **PASS** | `alert.ids` activated and growing during testing `snort-logrotate.ps1` (`ExitCode: 0`) and verified `C:\Snort\log\archive\alert-*.ids.zip` compressed file |
| 6 | خدمات النوافذ ثابتة ومراقبة | **PASS**| `SnortIDS` (`Automatic`, `Running`) after `Stop-Service SnortIDS -Force`, `watchdog.ps1` regained it at**4 s** and registered `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (`49` files) |
| 7 | إخطارات بالدفع المضمون (`ntfy`) | **PASS** | الاختبار اليدوي`snort-notify.ps1 -Test`تنبيهات فعلية تم تسليمها باستخدام `tor-socks5` (بدعم مباشر من شركة HTTPS) `15 s` و `20 s` / `60 s` SID; Retiered internal pics`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | التعايش مع القلعة والراحة | **PASS**| `test_fortress.ps1`**28/28 OK**و `verify_snort.ps1`**28/28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS local `40 ms` (دون مخبأ)/ `1 ms` (الصراصير) `223 ms` الناتج |

> **مذكرة تكرار:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`:: يحد كل طرف من الدول الجزرية الصغيرة النامية من 60 إلى 300 غرام إذا كان `verify_snort.ps1` ويجرى مرة أخرى داخل تلك النافذة، وبعض الدول الجزرية الصغيرة غير مسجلة، ويظهر الشيك AVSO. `SnortIDS` من أجل مرور واضح

---

## 7. ntfy Secure Channel Management and Topic Rotation

الموضوع العشوائي العالي`fortress-snort-<32 hex>`مشفرة **DPAPI (`LocalMachine`)** في الساعة `C:\Snort\etc\notify.env` ولا يكتب أبداً برمز الدخول أو المصدر

- تحقّق شركة **من الاشتراك الحالي في شركة** (المدير الوحيد، لإضافة القناة إلى التطبيق المتنقل في `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **ترجمة الموضوع** (يولد إعادة تشكيل جديدة قدرها 128 طناً) `notify.env` ويعيد تشغيل المراقبة:

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **الاختبار اليدوي:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8 - مدير شخير (Snort Manager)`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

برنامج الضمان مع القائمة لتشغيل الشخير دون الإشارة إلى الأوامر `GESTOR_SNORT.cmd` أوامر الرفع والفتح `snort-manager.ps1`كما يدعم أسلوب التشغيل الآلي المباشر:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| الخيار | المهمة | التجزئة |
| :---: | :--- | :--- |
| 1 | معلومات عامة | الخدمات، عملية `snort.exe` (PID، العمل الإضافي، وحدة البرامج القطرية، الذاكرة)، `alert.ids`، 24 ساعة تنبيهات، مهام، مراقبة الكلاب، الإخطارات، التناوب والتكوين |
| 2 | الإنذارات | SID (top 15) and final N alerts with hour, SID, protocol and origin → مرشح الوجهة `-Sid` و `-Lineas`  |
| 3 | القواعد والمرشحات | جميع القواعد الـ 76 (SID، المراجعة، البروتوكول، الرسالة)، ومرشحات `event_filter` في `threshold.conf`، والبحث عن قاعدة عبر SID |
| 4 | الثقة | تشمل متغيرات الشبكة، `checksum_mode`، `logdir`، `detection`، 17 مجهزا مسبقا، وخدمة وملفات رئيسية |
| 5 | التحقق | اركض `verify_snort.ps1` (مكتملة، بدون ntfyبدون (لوبباك) أو `-TestRecovery`) |
| 6 | الخدمات | انظر الحالة، والبدء، والتوقف، وإعادة التوطين `SnortIDS` |
| 7 | التناوب | `alert.ids` status, `log\archive` archives and `snort.log.*` catches runs `snort-logrotate.ps1 -Force` |
| 8 | الإخطارات | مركز المراقب، الخطوط الأخيرة للتسجيل، الدفع الاختباري، انظر الموضوع أو الموضوع الدوار |
| 9 | النزاهة | `integrity-check.ps1 -Verify` and / or `test_fortress.ps1` |
| 10 | التقرير | Genera `C:\Snort\log\informe-snort-<fecha>.txt` الحالة والتنبيهات والقواعد والمرشحات والتشكيل والمهام والإخطارات |
| 11 | المهام | `Snort_*` and `AdGuardHome_Fortress_*` with status, final performance, result and next performance |
| 12 | النجدة | دليل مفصل للخيارات والملفات والقواعد والمرشحات وحل المشاكل |

> لا يقرأ المدير إلا حالة وتنبيهات في خيارات المعلومات. ntfyإن كررت الشيك خلال 5 دقائق `event_filter` يمكن أن تعطي AVIDOS.

---

## 9. التحويل الكامل

لتكامل أونستل سنورت نظيفاً (الخدمات والمهام وعملية المراقبة، إضافة مدخلات `PATH`، وملف `C:\Snort`، واستعادة `watchdog.ps1` + `fortress.manifest.json`) دون لمس `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` and `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## الرقم المستكمل 2.2.9

- `scripts/snort-notify.ps1` is Fail- closed with `SNORT_NTFY_VIA_TOR=1` (with no direct fallback but `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) with retard by Tor, rotary SOCKS and backoff of 60 s.
- وتشارك شركة `scripts/snort-logrotate.ps1` purga login NSSM (conserves 10) وشركة `snort-notify.log` `scripts/snort-health.ps1` و`scripts/watchdog.ps1` شركة `Global\FortressSnortService` mutex.
- `1000103` (`dsize:>512`) and `1000110` - `1000112` (`pcre` attached to actual extension) standards validated with `snort -T`; `extras/snort/*.ps1` are `scripts/` wrappers `verify_snort.ps1` and `snort-manager.ps1` match `jpscalero/snort-fortress` v1.1.1.0.

## الرقم المستكمل 2.2.10

- **`snort-notify.ps1`**: ACL of the `.curlcfg` temporary file with valid ASIs (`S-1-5-18`, `S-1-5-32-544` and `S-1-5-19`) It's created empty and purified with `icacls` verified by `$LASTEXITCODE` and only then are URL / token written. ويحذف الملف من `finally`.
- **`VER_SNORT.exe`**: The WINforms Visor of `jpscalero/snort-fortress` v1.1.0 (without Authenticode and with `FileVersion 0.0.0.0`) does not be deployed jointly into `C:\Snort`. التقاعد والاستبقاء مع خلفية خارجية. إستعملْ `COMPROBAR_SNORT.cmd` أَو `GESTOR_SNORT.cmd` إذا تُريدُ أَنْ تَحْصلَ على Visor، يَحْصلُ عليه مِنْ إطلاق `snort-fortress`.
-  **إنذارات مشروعة**: `1000060` (mDNS Irev4 / Irev6 from neighbours as `.93`, `.108`, `.115` المحلية `fe80::...`), `1000061` / `1000062` / `1000070` خلال الفترة `verify_snort.ps1` (اختبارات من) `.247` و `1000105` (User-Agent) `curl` في الفحوصات يتوقع كشفها و عدم اختلالها LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` in active and `Dnscache\Parameters\EnableMDNS=0`.
-  **التكافؤ**: `.gitattributes` الوظائف الثابتة `*.ps1`, `*.cmd` و `*.rules` في CRLF، `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` و `rules\local.rules` SHA-256 مطابق للمستودع

## تحديث v3.0.0 — 76 قاعدة، وربط XDR، وخارطة طريق Snort 3 / Suricata

- **+20 قاعدة جديدة (`SID 1000114`–`1000133`) مُتحققة عبر `snort -T`:** كشف سلبي لتجاوز DoH عبر TCP/UDP `443` وSNI، وأنفاق DNS عبر UDP/TCP، وتسريب `.onion`، ومنافذ C2 الحديثة (Cobalt Strike/Sliver/IRC)، والحركة الجانبية WinRM/WMI/SMB/Kerberos، وأدوات LOLBins (`CertUtil`، `BITS`، `HTA`/`VBS`، `.dll`/`.msi`)، واندفاعات NTP مع مرشحات `event_filter` مخصصة في `extras/snort/threshold.append`.
- **التكامل مع Fortress XDR v4.5.2:** يقرأ `fortress-xdr/src/xdr_snort.py` ملف `C:\Snort\log\alert.ids` في الوقت الحقيقي ويربط تنبيهات NIDS بأحداث Sysmon وJA4 وDNS داخل مخطط سلاسل القتل Kill Chains.
- **إزالة إدخالات ACE المتبقية في ACL حسب النطاقات:** تحذف الدالة `Set-FortressPathAcl` في `scripts/fortress-health.ps1` أيضًا أي معرّف SID صريح متبقٍ (`S-1-5-21-...`) قبل تنفيذ `Assert-FortressSnortAcl`.
- **التطور الموثّق (التذاكر `#20`–`#24`):** حزمة اختبارات PCAP غير متصلة في CI، وخط ربط ثنائي الاتجاه Snort ↔ XDR ↔ AdGuard، ومُحدّث قواعد المجتمع عبر Tor، والتعايش مع **Snort 3 Win64 Npcap** و**Suricata 7/8 (Linux/بوابة) مع JA4 أصيل + EVE JSON**.
