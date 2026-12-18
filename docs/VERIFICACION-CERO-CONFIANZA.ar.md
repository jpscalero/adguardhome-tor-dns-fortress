# تفقد الثقة صفر: للتأكد من أن لا شيء خاطئ

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

أن يكون لديك يقين تقني **الحصن** إنه يحمي الحزمة الفعلية ولا يظهر فقط رسائل خضراء أو يستجيب من المخبأ ولكن مجرد فحص داخلي **8 اختبارات تجريبية خارجية ومدمرة** من **PowerShell مدير البرنامج**.

---

## 0 البدلات الآلية + محاكاة السقوط الفعلي

أولاً، أُدرجت البدلات بإضافة `-TestRecovery` إلى شيك سنورت للتوقف `SnortIDS` عمدا وقياس استعادته التلقائي من قبل المراقب:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

من هنا، اركض **8 اختبارات مستقلة** متابعة التحقق من الواقع المادي للنظام دون أي عمل من أعمال الإيمان.

---

## 1 اختبار الجدار الناري السلبي: إكراه على تسرب الحمض النووي (يجب أن يفوت)

إذا كان جدار الحماية التابع لبرنامج الأغذية العالمي يحجب التسربات خارج أدغارد، أي محاولة مباشرة لأجهزة الأمن النووي العامة أو DoT / DoH خارج **يجب أن تفوت**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* ماذا؟ **عروض:** يؤكد ذلك `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` و `AdGuard_Block_Outbound_DOH_IPs_TCP` تُطبق على الكينال وتقطع أي رطل `8.8.8.8` أُجيبت مع آي بي صحيح، كان هناك تسرب.

---

## 2. الملكية الحصرية للميناء 53 و صفر اتصالات (أدغارد) الخارجية المباشرة

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* ماذا؟ **عروض:** الضمانات `SharedAccess` (`svchost.exe`لم يختطف IPv4 `:53` و `AdGuardHome.exe` لا تحل مباشرة على شبكة الإنترنت`9.9.9.9`, `1.1.1.1`ولكن فقط ضد الثغرة`127.0.0.1:5336` أو `5350`).

---

## 3 Tor, actual `.onion` and absence of IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

أيضاً، فتح أوراكل تسرب خارجي **`https://dnsleaktest.com`** (*الاختبار الموسع* أو **`https://ipleak.net`**:
*  **ما يظهر:** `check.torproject.org` يجب أن تعود `"IsTor":true` مع أي بي غير مجال اتصالك الفعلي `.onion` يجب أن نعيد IP التركيبية إلى الداخل `10.192.0.0/10` (`AutomapHostsOnResolve` (د) وخواديم النظم الرقمية التي رصدتها الشبكة الخارجية **أبداً** قد تكون ملكاً لـ "أي بي أي" أو عنوانك الحقيقي

---

## 4 - الاختبار دون مخبأ (التفاف على الذاكرة) DNSSEC والحصار النشط

بما أن المخبأ المتفائل يستجيب `0 ms` بالنسبة للمجالات المعروفة، إنها تستخدم مجالات لا يمكن تشويهها من قبل المخبأ:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Enter `http://127.0.0.1:3000` - > **محضر المشاورات**: سترى أن المكان المجمد حديثاً يتم توجيهه `127.0.0.1:5336` و `use-application-dns.net` محاصرة `dnssec-failed.org` أعدّ (آي بي) DNSSEC ولن يؤدي التصديق.

---

## 5 - التحقق من أن المروجين لا يقفزون إلى النظام مع أنفسهم DoH

* At **Chrome / Edge / Brave**: `chrome://policy`, `edge://policy` أو `brave://policy` وتأكيد ذلك `DnsOverHttpsMode` يبدو مطبقا **`off`** قيمة
* At **Firefox**: أدخل `about:config` وتحقق من ذلك `network.trr.mode` صحيح `0` أو `5` (تذليل النظام) AdGuard Home قرار).

---

## 6 - العمليات النشطة، والسائقون الموازيون`Npcap` + `WinDivert`وسجلات المعيشة

```powershell
# Procesos Node vivos (Centinela AI, Decoy DNS y Puente DoH/Tor)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Coexistencia de drivers kernel sin conflicto
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Comprobar actividad reciente real con marcas de tiempo actuales
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

*  **ما يظهر:** `npcap` و `WinDivert` يجب أن يظهر في آن واحد `Running`; `decoy.log` يجب أن تظهر الضوضاء الأخيرة *جليس* of of `20–55 s` و `watchdog.heartbeat` أعلى كل `30 s` (`< 120 s`).

---

## 7. Reactual Snort IRS capture, `alert.ids` النمو DPAPI تنبيه عن طريق تور

لا تدقق `Running` حالة `SnortIDS`: يشعل حدثاً حقيقياً جديداً في شبكتك الجسدية ويتحقق من الزيادة الدقيقة في البطاقات ووصول إخطار الشفرة

```powershell
$log = 'C:\Snort\log\alert.ids'
$antes = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Ping ICMP real a tu router (dispara SID 1000010 en el adaptador fisico)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$despues = (Get-Item $log).Length
Write-Host "alert.ids: $antes -> $despues bytes"
Get-Content $log -Tail 5

# Confirmar secreto DPAPI cifrado en notify.env (no en claro) y probar envio real ntfy
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* ماذا؟ **عروض:** `alert.ids` يزيد حجمها مرة واحدة مع وقت المعدات، `notify.env` يُخزنُ المُشفّرَ مَع `DPAPI:` (`LocalMachine`تمهيد وتسلم إلى جهازك الإخطار المرسلة من خلال تور SOCKS5.

---

## 8 اختبار تدميري لاسترداد النفس والنزاهة

```powershell
# 1) Validar hashes SHA-256 de todos los scripts y binarios frente a fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Comparar hash del binario AdGuardHome.exe frente al registro base
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Parar SnortIDS manualmente y observar la recuperacion automatica del Watchdog (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* في أقل من **30-40 ثانية**, `watchdog.log` يجب أن يسجل الخريف ويعيد تنشيطه `SnortIDS` نفسه`Ctrl+C` المغادرة `-Wait`أيضاً يمكنك الإختبار `Stop-Service tor -Force` وتأكيد ذلك `watchdog.ps1` ترفعها بعد اكتشاف خطأين متتاليين `9050` الميناء
