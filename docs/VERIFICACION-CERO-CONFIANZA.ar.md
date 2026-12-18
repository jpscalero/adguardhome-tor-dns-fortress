# التحقق بانعدام الثقة: إثبات أن كل شيء حقيقي

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

للتحقق بنسبة 100% من أن **الحصن (The Fortress)** يفرض الحماية على حركة مرور الشبكة الفعلية بدلًا من الاكتفاء بطباعة علامات نجاح خضراء أو تقديم إجابات مخزّنة مؤقتًا قديمة، اجمع بين مجموعات الاختبارات الموجودة في المستودع وهذه **الاختبارات الثمانية المستقلة والتجريبية والتدميرية** من نافذة **PowerShell مرتفعة الصلاحيات (Administrator)**.

---

## 0. خط الأساس الآلي + اختبار التعافي المباشر من الأعطال

شغّل أولًا كلتا مجموعتي التحقق المدمجتين، مع تمرير `-TestRecovery` إلى `verify_snort.ps1` لإيقاف `SnortIDS` عمدًا وقياس الزمن حتى يعيد المراقب (Watchdog) تشغيله:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

ثم شغّل **الفحوصات الثمانية المستقلة** أدناه للتحقق من الفرض الفعلي دون الاعتماد على التأكيدات الداخلية وحدها.

---

## 1. إثبات جدار الحماية السلبي: محاولة تسريب DNS (يجب أن تفشل)

إذا كانت قواعد Windows Filtering Platform (WFP) نشطة حقًا، فإن أي محاولة خروج مباشر لـ DNS أو DoT أو DoH عام **يجب أن تفشل**:

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **ما يثبته هذا:** يؤكد أن قواعد `AdGuard_Block_Outbound_DNS_UDP` و`AdGuard_Block_Outbound_DOT_853` و`AdGuard_Block_Outbound_DOH_IPs_TCP` مفروضة فعليًا في النواة (kernel). إذا أعاد `8.8.8.8` سجل A، فهناك مسار تسريب مفتوح.

---

## 2. الملكية الحصرية للمنفذ 53 وعدم وجود اتصالات خارجية مباشرة من AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **ما يثبته هذا:** يستبعد استحواذ `SharedAccess` (`svchost.exe`) على منفذ IPv4 `:53`، ويثبت أن `AdGuardHome.exe` يرسل الاستعلامات حصريًا عبر عنوان الاسترجاع المحلي (`127.0.0.1:5336` أو `5350`)، ولا يتصل مباشرةً أبدًا بعناوين IP لجهات خارجية.

---

## 3. إثبات الخروج الأعمى عبر Tor، وتحليل `.onion` المباشر، ومختبر تسريب DNS الخارجي

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

افتح أيضًا **`https://dnsleaktest.com`** (*Extended test*) أو **`https://ipleak.net`** في متصفحك:
* **ما يثبته هذا:** يجب أن يُرجع `check.torproject.org` القيمة `"IsTor":true` مع عنوان IP خروج مختلف عن عنوان مزود خدمة الإنترنت (ISP) الخاص بك؛ ويجب أن يُرجع استعلام `.onion` عنوان IP اصطناعيًا ضمن `10.192.x.x` (`AutomapHostsOnResolve`)؛ ويجب ألا تُظهر مواقع كشف التسريب الخارجية أبدًا محلل DNS الخاص بمزود الخدمة أو عنوان IP المنزلي.

---

## 4. تجاوز التخزين المؤقت، وفشل التحقق المباشر من DNSSEC، والحظر النشط بالقواعد

نظرًا لأن ذاكرة التخزين المؤقت المتفائلة في RAM تجيب على النطاقات المتكررة خلال `0 ms`، اختبر باستعلامات لا يمكن تزييفها من الذاكرة المؤقتة:

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* افتح `http://127.0.0.1:3000` -> **Query log**: تحقّق من أن النطاق الفرعي العشوائي قد تم تحليله للتو عبر `127.0.0.1:5336` وأن `use-application-dns.net` قد تم حظره. إذا أعاد `dnssec-failed.org` عنوان IP، فإن التحقق من DNSSEC غير مفروض.

---

## 5. التحقق من عدم قدرة المتصفحات على تجاوز DNS الخاص بـ Windows عبر DoH المدمج

* في **Chrome / Edge / Brave**: افتح `chrome://policy` أو `edge://policy` أو `brave://policy` وتأكد من أن `DnsOverHttpsMode` يظهر **`off`**.
* في **Firefox**: افتح `about:config` وتحقّق من أن `network.trr.mode` مضبوط على `0` أو `5`.

---

## 6. العمليات الخلفية الحية، ومشغلات النواة المتوازية (`Npcap` + `WinDivert`)، والسجلات النشطة

```powershell
# Active Node daemons (AI Sentinel, Decoy DNS and DoH/Tor Bridge)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Kernel drivers coexisting without conflict
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Fresh timestamps proving real ongoing execution
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **ما يثبته هذا:** يجب أن يُظهر كل من `npcap` و`WinDivert` الحالة `Running`؛ ويجب أن يسجّل `decoy.log` نشاطًا جديدًا كل `20–55 s` وأن يظل `watchdog.heartbeat` بعمر `< 120 s`.

---

## 7. التقاط الحزم المباشر في Snort IDS، ونمو بايتات `alert.ids`، واختبار دفع DPAPI/Tor

لا تعتمد فقط على إظهار `SnortIDS` للحالة `Running`: ولّد حركة مرور شبكة حقيقية وجديدة وتأكد من النمو الدقيق للبايتات بالإضافة إلى التسليم المشفّر للإشعار الفوري:

```powershell
$log = 'C:\Snort\log\alert.ids'
$before = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Real ICMP ping to default gateway (triggers SID 1000010 on the physical adapter)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$after = (Get-Item $log).Length
Write-Host "alert.ids: $before -> $after bytes"
Get-Content $log -Tail 5

# Confirm DPAPI ciphertext inside notify.env (no plaintext secret) and trigger live ntfy push
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **ما يثبته هذا:** ينمو ملف `alert.ids` فورًا على القرص بطوابع زمنية حالية، ويخزّن `notify.env` نصًا مشفّرًا مسبوقًا بـ `DPAPI:` (`LocalMachine`)، ويتلقى هاتفك تنبيه الاختبار المرسل عبر Tor SOCKS5.

---

## 8. اختبار التعافي الذاتي التدميري وسلامة التشفير بـ SHA-256

```powershell
# 1) Verify SHA-256 hashes of all deployed scripts/binaries against fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Compare AdGuardHome.exe hash against baseline record
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Manually kill SnortIDS and watch watchdog.log recover it automatically (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* خلال **30–40 ثانية**، يجب أن يسجّل `watchdog.log` الانقطاع ويعيد تشغيل `SnortIDS` تلقائيًا (`Ctrl+C` يخرج من `-Wait`). يمكنك إجراء الاختبار التدميري نفسه على `Stop-Service tor -Force` ومشاهدة `watchdog.ps1` يعيده بعد فشل مسبارين على المنفذ `9050`.

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
