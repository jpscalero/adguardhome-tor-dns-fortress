# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **يبدأ مع:** إذا كانت أول مرة لك، استخدام [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): تحميل AdGuard Home"تور" GoodbyeDPI مع فحص SHA-256، إنشاء مستعمل فريقك دون عرض كلمات السر في خط القيادة وتطبيق الحصن في خطوة واحدة. [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.ar.md).

> **الصيغة الحالية: 2.2.10**- إغلاق مراجعة الحسابات: إصلاح `asistente-adguard.ps1` (كلمة مرور بانيل مكتوبة فارغة) `PANEL-CREDENCIALES.txt` والآن هو واضح من الذاكرة بعد `icacls` تم التحقق من صحتها في الملف الزمني `.curlcfg` of of `snort-notify.ps1` مـع معاينات التفتيش الموقعي الفعلية `S-1-5-32-544` و `S-1-5-18` / `S-1-5-19`) واستبعادات(`node_modules` / `dist` في `lint:ps` و PSSA, adds interactive pause to `test_fortress.ps1` هاردن. `check-i18n.py` والترجمة الكاملة للوثائق والوايكي إلى**12 لغة** 2.2.9)إخطار المفقودين المفلسين SHA-256(Authenticode والتسامح، 56 قاعدة، وشخير المتحولين.

> [!IMPORTANT]
> **إطلاقان مستقلان**DNS (DNS)AdGuard Home + Tor + Unbound + GoodbyeDPIيُنشر في هذا المستودع**Snort ids**وله مستودع خاص به وإطلاق سراحه: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)Snort operates**فقط**(ممتاز، بدون ادغارد)/تور) GoodbyeDPIأو**مع الحصن** (المشاركة مع ntfy "عن طريق (تور)" "الطريقة تُكتشف تلقائياً" `INSTALAR-TODO.cmd` وبإطلاق سراح (فورتاليزا دي إن)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **الحد الأقصى للخصوصية ومكافحة الرقابة المعمارية للنوافذ 11/10:**
> خادم محلي **AdGuard Home**مصفحة من طراز Ultra**Tor SOCKS5**مع التهرب**GoodbyeDPI**مرسل**في الوقت الحقيقي**,**المياه البحرية**و**كلب مراقبة آلي**.

> [!TIP]
> 🔰 **ألم تستخدمي (جيت هوب) أبداً PowerShell?**
>
> اتبع **[دليل التركيب السهل للمبتدئين](docs/INSTALACION-FACIL.ar.md)**.
> تحميل ZIP، فتح لهم في أي مكان والعقر المزدوج
> `INSTALAR-TODO.cmd`الحمولة AdGuard Home"تور" GoodbyeDPIاصنع مستعملك
> وترك كل شيء يعمل الشخير اختياري لا حاجة لمعرفة
> برنامج

---

## 🏛️ Architecture Diagram

> 📖 *لنموذج التهديد المفصل والتصميم الأمني الرسمي [docs/ARCHITECTURE.md](docs/ARCHITECTURE.ar.md) و [Wiki Official](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 المضيف المحلي (Windows 11)"]
        Browser["🌐 المتصفح (Brave / Chrome / Firefox)"]
        Decoy["🎲 ضوضاء DNS الخادعة (decoy_dns.js)"]
        Apps["📦 تطبيقات النظام"]

        Browser -->|طلب UDP/TCP 0 مللي ثانية| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|تذبذب حركة الطُعم 20-55 ثانية| AGH
        Apps -->|طلب UDP/TCP 0 مللي ثانية| AGH

        subgraph LocalDefense ["🧠 وحدات الدفاع المحلية"]
            Centinela["🤖 حارس الذكاء الاصطناعي (ai_dns_guard.js)<br/>• إنتروبيا DGA لشانون<br/>• كشف إشارات C2<br/>• حقن قواعد NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• فحوصات Nmap وSSH وRDP<br/>• تسريبات DNS/DoT وWPAD وmDNS"]
            Watchdog["🐕 مراقب ذاتي الإصلاح (watchdog.ps1)<br/>• مراقبة الخدمات (Tor وAGH وGDPI وSnortIDS)<br/>• تحكيم المنفذ 53"]
            Cache["⚡ ذاكرة RAM التخزينية المتفائلة<br/>• 32 ميجابايت RAM (نحو 100 ألف سجل)<br/>• TTL متفائل 1 دقيقة - 24 ساعة"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|يراقب ويصلح تلقائياً| AGH
        Watchdog -.->|يراقب ويصلح تلقائياً| TorProxy
        Watchdog -.->|يراقب ويصلح تلقائياً| GDPI
        Watchdog -.->|يراقب ويصلح تلقائياً| Snort
        Snort -->|تنبيهات DPAPI عبر SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ طبقة مكافحة الفحص (مساحة النواة)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• تقسيم TCP لحزم SNI<br/>• ترويسة Host مزيفة<br/>• تشويش SNI"]
    end

    subgraph AnonymityLayer ["🧅 طبقة إخفاء الهوية (شبكة Tor)"]
        DoHBridge["🔌 جسر DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 بوابة Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 محلل DNS الأصلي لـ Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 الشبكة الخارجية (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 أساسي + Cloudflare احتياطي عبر Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + DNSSEC موثق"]
        OnionNet["🧅 شبكة Tor (خدمات مخفية .onion)"]
    end

    AGH -->|استرجاع DNS 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|استعلامات .onion| OnionDNS
    TorProxy -->|نفق مشفر من 3 قفزات| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ المعالم الرئيسية

| الوحدة | المهمة والاستحقاق |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 Integral** | AdGuard Home لا يتكلم مع شبكة الإنترنت: `127.0.0.1:5350`'s DNSPort (recommended) أو `127.0.0.1:5336` الجسر المحلي كجسر في المجرى لا يرى برنامجك الدولي المجالات أو المصمم |
| **📈 Real-time analyzer** | `fortress-analyzer.ps1` (ج) التحقق من كل دقيقة من الخدمات، وDNS UDP/ TCP، و Tor، والمكيفين، وقواعد مكافحة الهروب، و CPU/RAM/قرص، والتسرب المباشر. `data/analyzer-state.json` and events at `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare using Tor** | The bridge uses Primary Quad9 `9.9.9.9` / `149.112.112.112`مع كلودفلير الظهر)(`1.1.1.1` / `1.0.0.1`)بصحة شهادة TLS(*EDNS0 paving* RFC 8467 and sends the DO bit (configurable with `DOH_UPSTREAMS`). |
| **⚡ High Speed Optimist Caché** | 32 MB RAM لأكثر من 000 100 مجال. Instantaneous responses in 0 ms for recurrent domains, refreshing at background without user latency. |
| **🛡️ DPI (GoodbyeDPI)** | Security level segmentation of TCPpackets and SNI effusation to avoid government firewalls, profound monitoring of IPS and censorship. |
| **🛠️ native solution port 53 Windows 11** | It includes an arbitration script that neutralizes the hijacking of `0.0.0.0:53 UDP` من قبل `SharedAccess` الخدمة (الخدمة المدنية الدولية/المحول الدافئ للطائرات) |
| **🤖 Sentinel AI in Realtime** | (نود ج) النص الذي يحلل سجل الاستفسارات الحيّة، ويحسب جهاز (شانون) للكشف عن البرمجيات الخبيثة |
| **🎲 Seat Traffic Generator (Decoy)** | Inject statistical noise and random jitter consultations to neutral and academic sites to break the profile of browsing habits. |
| **🐕 نظام المراقبة** | A background monitoring service monitoring the status of Tor, AdGuard Home و GoodbyeDPI ويعيدون تشغيلهم تلقائياً بالفشل |
| **🌱 Solicitor (Unbound)** | ملف `privacy`: تحل من الجذور مع المصادقة المحلية على شركة DNSSEC دون تفويض إلى كواد9/كلاودفلور. ولا يرى أي طرف ثالث نمط المشاورات. |
| **🔐 antihandling plate** | A read-only ACL, automatic service recovery, watch dog with repeat every 5 min, watch every 10 min and SHA256 sign of the scripts. |
|  **🕵️ خصوصية الأخوة**  | Firefox with a uniform fingerprint (UTC time zone, en-US language) and insulated Cookies Chrome / Edge without third party Cookies or direct WebRTC. |
| **🔗 Local** protocols | Deactivates LLMNR, NetBIOS about TCP / IP, WPAD and SMBv1 (server and client), closing name poisoning and NTLM relaying at the LAN. عكس مع `-Undo`. |
| **🪟 Windows** Edit Profiles | It detects Home, Pro, Education or Enterprise and applying only the hardening that this edition supports without breaking the DNS / Tor core. |
| **🔎 Snort 2.9.x Win64 IDS (optional)**| رصد الشبكة السلبية `C:\Snort` المسار Npcap التعايش مع WinDivert (`scripts/setup-snort.ps1`),**56 قاعدة محلية** (`config/local.rules` ادفع `ntfy` معلومة باستخدام تور `scripts/snort-notify.ps1` مدير شركة كونول `GESTOR_SNORT.cmd` نقرة واحدة (`COMPROBAR_SNORT.cmd` and Reversion  `revert_snort.ps1` أيضاً كمشروع مستقل وإطلاق: [قلعة الشخير](https://github.com/jpscalero/snort-fortress) (ممتاز ومشترك). |

---

## 🪟 Edit Compatibility of Windows and Ethernet

يكتشف المُسلّح النظام الفعلي التحريري ويُكيّف التصعيد:

| Edit | Profile | ما يضيف إلى الجوهر |
|---|---|---|
| **Home** | أساسي | فقط DNS / Tor / جدار ناري / / / مشاهدة نواة الكلب. |
| **Pro** | السلف | Firewall registry, DNS Customer registry, Defer audit (ASR /NP / CFA), App Control, BitLocker and Hyper-V / Sandbox at reading. |
| **Education** | التعليم | كلّ شيء عن (برو) بالإضافة إلى (أبلوكر)، الحرس الإبداعي وحرس التطبيقات في القراءة. |
| **Enterprise** | Company | كل شيء عن التعليم `edition-hardening.report.json` تقرير موحد. |

The actual edition commands: جهاز كمبيوتر لا يستطيع تشغيل وحدات برو
التعليم أو المؤسسة وشركة &quot; برو &quot; لا يمكنهما إدارة التعليم/المؤسسة، أو
حتى الإجبار `-Edition` باليد (قطع وتحذيرات)

**هل تعملين لدى (إثيرنيت) و(ويفي)؟** نعم، الداعر والفشل
IPv4 `127.0.0.1` (لجميع المكيفين مع (آي بي بما فيهم (واي فاي
افتراضي وغير مرتبط `::1` ينطبق أيضا عندما يكون كومة IPv6
مأذون به في هذا الفريق معوق حسب السياسة
(`DisabledComponents=255`إذاً لا يوجد عنوان لـ (آي بي في 6) للتحدي
هذا البروتوكول كان يتسرب حواجز الجدار الناري عند الميناء (ليس بالواجهة البينية)
(أدغارد) يستمع (تور) للثأر الحالات الخاصة
كشبكة للناقلات البحرية التي تفرض على شبكاتكم الداخلية أو شبكاتكم الأسرية فقط المصفوفة
اكتملت أوامر التفتيش وتلك القضايا
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.ar.md)** and DNS change
IPv4 / IPv6 **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.ar.md)**.

---

## 🚀 النشر السريع (1-Click)

> 🔰 **هل هذه أول مرة لك؟**الاستخدام**[دليل التركيب السهل](docs/INSTALACION-FACIL.ar.md)**.
> تحميل ZIP، فتح لهم في أي مكان والعقر المزدوج
> `INSTALAR-TODO.cmd`- تنزيلات المحارم AdGuard Home"تور" GoodbyeDPI,
> خلق مستعمل فريقك وترك كل شيء يعمل الشخير اختياري

### التركيب في خطوة (يُوصى بها، ويندوز)

1. تحميل المستودع مع **المدونة → تحميل ZIP** و أفرغه
2. رقيق مزدوج `INSTALAR-TODO.cmd` وقبول إشعار (ويندوز)
3. انتظر، في النهاية سترى الفريق `admin` طريق المستخدم والملف
مع كلمة السر`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

يُحمّلُ المُسلّحُ برامجَ مِنْ صفحاتِه الرسميةِ، يُكملُ برامجَه
AdGuard Home مساعد لـ (آي بي آي) (بدون بروزر) و أسأل إن كنت تريد (سنوت)
كلمة السر لا تكتب أبداً في سجلات التركيب

### التركيب اليدوي (مقدم)

1. Install AdGuard Home في الساعة `C:\AdGuardHome` وخلق مستعملك كمساعدك
2. Unzip Tor at `C:\Tor` and, optionally, GoodbyeDPI at `C:\GoodbyeDPI`.
3. رقيق مزدوج `INSTALAR.cmd` واتبعوا التعليمات

للتحقق من الوضع في أي وقت، `COMPROBAR.cmd`.
للتراجع عن التغييرات `DESINSTALAR.cmd`.

### الاحتياجات
1. **Windows 11 or 10 (64-bit)** with PowerShell 5.1 or PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installed or decompelled at `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) installed as service (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installed as service (`service_install_russia_blacklist.cmd` or similar).
5. [Node.js](https://nodejs.org/) (optional but recommended for the AI Sentinel and Fancy Traffic).

### التركيب الآلي

> **على جديدة** حاسوب، استخدام `INSTALAR.cmd` (أو دليل سهل):
> متقدم يفترض أن AdGuard Home لديه بالفعل مدير خلق في
> مساعد ولا يولد عجل كلمة السر بنفسه

فتح PowerShell Conole as **مدير البرنامج** وركض:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

المسلّم:
* محايدة ميناء 53 اختطاف في ويندو 11
* Assign AdGuard Home exclusively to `127.0.0.1:53` (and `::1:53` if IPv6 is enabled).
* تلقيت `AdGuardHome.template.yaml` نموذج التشكيل المحمي إذا لم يكن هناك تشكيلة سابقة.
* الثقة في جميع المكيفين غير المترددين مع IP إلى `127.0.0.1` إضافة `::1` فقط إذا تم تشغيل كومة IPv6.
* Detects Windows Home / Pro / Education / Enterprise and applying the hardening that allows each issue.
* Apply the chosen DNS profile (DNS)`-Profile tor|speed|censorship|privacy`) `tor` يفتش DoH / جسر تور `privacy` النشرات المتكررة Unbound.
* توحيد البصمات وقطع البسكويت`harden-browser-privacy.ps1`).
* Fits LLMNR, NetBIOS onto TCP / IP, WPAD and SMBv1 (`harden-network-protocols.ps1`).
* النصوص والخدمات ومهام مكافحة المناولة (بليندا)`protect-fortress.ps1`).
* يقوم بتفتيش كلب المراقبة مع تكرار كل 5 دقائق، محلل له كل دقيقة ووصيه كل 10 دقائق.
* It runs the 28 check monitoring suite (and optionally integrates Snort ids with `-IncludeSnort` أو `scripts\setup-snort.ps1`).

موجز الترميم الذاتي (اختياري، يوصى به لتحقيق أقصى قدر من الخصوصية):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

المسلّم يقبل أيضاً `-Profile tor|speed|privacy|censorship` إذا اخترت
`privacy` without Unbound, notify and use `tor`.

---

## 🧪 الرصد والتشخيص

للتحقق في أي وقت أن القلعة تعمل بنسبة 100٪:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

الناتج المتوقع:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (29/29): FORTALEZA 100% ACTIVA
==========================================================
```

للتحقق أيضا **هوية الشخير** الساعة 00/13: `COMPROBAR_SNORT.cmd` (أو) `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

إدارة الشخير بقائمة مرشدين (الحالة، الإنذار، القواعد، التشكيل، التحقق، الخدمة، التناوب، الإخطارات، النزاهة، التقارير والمهام): `GESTOR_SNORT.cmd` (أو `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

التحقق بصورة مستقلة (دون الاعتماد فقط على نصوصها) من عدم وجود تسربات أو كتل محاكاة أو مخابئ مضللة - اختبارات سلبية ضد `8.8.8.8` / `853`, DNSSEC مكسور `dnssec-failed.org`"مخرج "آي بي `alert.ids` حيّ وسلامة SHA-256 [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.ar.md).

---

## 📈 محلل في الوقت الحقيقي

سجلات المُسلّح `AdGuardHome_Fortress_Analyzer`الذي يدير دورة
كل دقيقة يقوم المحللون بفحص الخدمات `AdGuardHome`, `tor` و
`GoodbyeDPI`, actual DNS by UDP and TCP, DNSPort 5350, bridge 5336 only
إذا إستخدمتها (يام إل)، المُتطوّرات، قواعد مُضادة للتحرّك، القلب، وحدة العناية المركزة،
إذا فشل أي شيء، بدء الخدمات، إعادة التطبيق `127.0.0.1`,
إعادة تفعيل القواعد، وإذا لم يجيب الجسر المحدد لكن 5350 يغير
إلى الأعلى `127.0.0.1:5350`(بعد عطلتين من الـ (دي إن إس (أدغارد
رائع

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

تم تسجيل الإنذارات `data/analyzer-events.jsonl` و `analyzer.log`.
اختيارياً يمكنك تشغيل الإنذارات الخارجية `ntfy` أو برقية
التفاصيل والحدود [docs/ANALYZER.md](docs/ANALYZER.ar.md).

## 🔎 News from 2.2.4 - installation at a step for beginners

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: تحميل مزدوج AdGuard Home- Tor Expert Bundle and GoodbyeDPI من صفحاتها الرسمية، كاملة AdGuard Homeإنها ساحرة، تقدم القلعة وتركيب الخدمات وتحقق من النتيجة
- **Automatic Downloads and accreditation (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: (ج) تحميل وإزالة المكونات من شكل إيديزمي (`-SoloLista`, `-Force`) وخلق مستعمل وكلمة سر للفريق من قِبل شركة `/control/install/configure` بدون مصفوف.
- **كلمة سر خارج** سجلات: `instalar-todo.log` لم يعد يحتوي على كلمة سر الفريق إنها مخزنة فقط `C:\AdGuardHome\PANEL-CREDENCIALES.txt` و `config\.env`.
- **`LEEME-PRIMERO.txt`** with 4 installation steps inside the package.

## 🔎 News from 2.2.8 - `test_fortress.ps1` without Director

- **Test autoelevation (`scripts/test_fortress.ps1`)**: إذا لم يتم تشغيله كمدير، فإنه يعاد إطلاقه إلى نافذة عالية مع UAC (`-NoExit`) للحفاظ على النتيجة) وإذا ألغيت لجنة الهدنة العسكرية، يرجى توضيح كيفية إدارتها (`COMPROBAR.cmd` أو PowerShell بوصفها مديرا).
- **بدون كذب** إذن: قبل ذلك، `C:\AdGuardHome`"الـ "أي سي إل" قام بـ "الولوج الصحيح عند الشيكات 14 و 16 و 20 و 21 و 23 حتى لو كانت المعدات صحيحة `$env:FORTRESS_DIR` (عن طريق الخطأ) `C:\AdGuardHome`و `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **check**: `test_fortress.ps1` 28 / 28 in high, `integrity-check.ps1 -Verify` 49 unresolved files and regenerated manifold (`-Create`). Detail in `CHANGELOG.md` and `AUDITORIA.md` H8.

## 🔎 News from 2.2.7 - strongerer Snort and complete manager

-  **56 قاعدة محلية `config/local.rules`, `extras/snort/local.rules`)**: 23 قاعدة جديدة `SID 1000090` – `1000112`  ضد القوة الإجمالية لمحطة SSH/ RDP، وأجهزة المسح الضوئي والفيضانات التابعة للمبادرة الدولية، البعيدة عن الشبكة المحلية، والهاتف/FTP//SMB / RDP/VNC/SDP إلى شبكة الإنترنت، والموانئ الخلفية/C2 `1337, 4444, 4445, 6667, 31337` (أ) ارتفاع معدل التسلل في إطار المبادرة الدولية لمكافحة الفساد، وأجهزة الاستخدام (المستعملون) `curl`, `wget`, PowerShell, `python-requests`, `Go-http-client` والتحميلات `.exe` / `.ps1` / `.bat` من قبل شركة HTTP.
- **مطروحا منه**: `HOME_NET` تشمل التعددية المحلية `224.0.0.0/4` The LAN SSDP / UPnP`239.255.255.250:1900`توقف عن وضع العلامات `1000100`جميع الـ "دي آي" الجديدة `event_filter` (60 أو 120 س).
- **مدير شخير (Snort Manager)`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: Conole program with 12 options (status, alerts, rules and search by SID, formation, verification, service, circulation, ntfy الإخطارات، والنزاهة، والتقرير الكامل، والمهام، والمساعدة المفصلة) `-Opcion N` طريقة مباشرة للتشغيل الآلي
- **فحص ساخن**: `snort -T` مع 56 قاعدة، إطلاق النار الفعلي `1000090`, `1000101`, `1000105` و `1000110`مدير اختبار `verify_snort.ps1` 28 / 28.

## 🔎 News from 2.2.3 - Snort 2.9.x Win64 IDS native

-  **مؤتمت `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x configure Win64 في وضع سلبي على مكيّف الشبكة الفيزيائية عبر**Npcap** (`LoopbackSupport=1`, `checksum_mode: none` تتعايش مع `WinDivert` (GoodbyeDPI دون التدخل في الميناء `53`.
-  **27 قاعدة محلية `SID 1000001` – `1000081`)**: They detect monitored domains, CRI pings at LAN, Nmap scans (SYN / FIN / XMas / NUL / Payload), SSH `:22` and RDP (`:3389` DNS / DoT خارج ادغارد/حركة المرور mDNS / LLMNR / NBT-NS والهجمات WPAD.
- **خدمة ثابتة، دفع DPAPI /التناوب والتناوب`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` الخدمة، الرصد التلقائي في مرصد `alert.ids` التناوب والتناوب `ntfy` معلومات مع DPAPI شفرة عبر تور SOCKS5 (`127.0.0.1:9050`مع *الحد من المعدل* و الإطفاء الداخلي
- **1-click check and clear version**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) and `revert_snort.ps1`. دليل كامل إلى [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.ar.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ New 2.2.0 - Cryptographic and Supply Chain

- **bridge DoH / Tor without printed + *EDNS0 paving* (`scripts/doh-tor-bridge.js`)**: ويزيل الحيز الفريد من طراز `User-Agent`، ويملأ مجموعات الـ DNS بـ 128 بوتس (RFC 8467) ويتناوب دوائر SOCKS5 كل 10 دقائق مع `IsolateSOCKSAuth`.
- **Control `9051` authenticated (`CookieAuthentication 1`)**: حجب الاستفسارات المحلية غير المحظورة إلى تور، في حين أن `watchdog.ps1` و `tor-bridges.ps1` توثق تلقائياً بواسطة كوكي/كلمة سر.
- **Anti-bypass DoQ (`853/UDP`والجمهور DoH (`443`)**القواعد المنسقة في ويندوز `nftables` (وبشكل مؤقت) `failsafe-dns.ps1` في حالات الطوارئ.
- **`.env` Secrets with Windows DPAPI (`scripts/protect-env-secrets.ps1`)** and `ai_dns_guard.js` to Gemini consultations routed by Tor SOCKS5 (`AI_USE_TOR=1`, *failed- closed*).
- **النزاهة Authenticode + CI/**الإصدار المصفحة: التحقق من صحة التوقيع في ثنائيات حرجة، الإجراءات التي حددها قسم الشؤون الإنسانية**CodeQL**JS and**SLSA Provenance** في الإطلاقات

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ News from 2.1.0 - Network and Tor Loading

- **Puente Tor assisted (`scripts/tor-bridges.ps1`)**: الكشف عن كتلة تور
`ControlPort 9051` (idempowerful migration with `-EnsureControl`) orfunctions
and applying `snowflake` أو `obfs4` بعد التصديق
`tor.exe --verify-config` و `.bak-bridges-*` نسخ. عكس مع `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verified: الاختبار
DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` and
`127.0.0.1:5335` before changing demand `UPSTREAM_ROTATION=1` at
`config/.env` (Daily task `AdGuardHome_Fortress_UpstreamRotate` at 04: 00,
Valid changed YAML + `--check-config` and automatically reset if Failed
بعد فحص الميناء 53
- **Exterior opt-in (`scripts/fortress-alerts.ps1`)**: إخطار بشأن `ntfy`
(`https://` or `http://127.0.0.1` / `localhost`) or Telegram (TLS.2 +) if
خط الأنابيب ينخفض أو (فايلاسيف) في حالة الطوارئ فقط أرسل المعدات، المستوى
الرمز والرسالة المحددة والزمن الممنوح لشركة UTC (أيا كانت المجالات أو الاستفسارات)
`ALERT_MIN_INTERVAL` التردد
- **Anti- Linux leak with `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` with Tor Numeric UID (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` and `--status`.

المفاتيح الاختيارية مضافة إلى `config/.env`
Installer without overwriting existing values: `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`,
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` and `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ المخاطر المعروفة والحدود التشغيلية

وقبل نشر الحصن في بيئات الإنتاج أو الملاعب اليومية، يراعى الجوانب التقنية التالية:

1. **Impact of GoodbyeDPI / WinDivert on Anticheats and EDRs**:
   - وتستخدم GoodbyeDPI [WinDivert](https://reqrypt.org/windivert.html) kernel-level package filtering driver.
   - بعض نظم الفيديو الحديثة المضادة للاغتصاب (مثلاً) *Vandard*, *easy Anti-Cheat*, *BattlEye*) or corporate EDR solutions can detect the presence or injection of WinDivert packages as an abnormal activity or hooks conflict. إذا كنت تعاني من عدم التوافق، يمكنك التوقف أو عدم تركيب خدمة GoodbyeDPI دون التأثير على القرار المحلي DNS من قبل تور.
2. **Initial DNS Resolution Latency by Tor**:
   - The DNS consultations passing through the three leaps of the Tor network experience a typical latency between **200 ms and 800 ms** في المشاورة الأولى (فقدان الصراصير).
   - مع ذلك، مع **Caché Optimist at RAM**(32 MB / 100,000 + logs), after-common domain consultations are resolved immediatelyaneous at**0 ms**ننعش في الخلفية دون معاقبة تجربة المستعمل
3. **High Risk TLDS (`.zip`, `.mov`, etc.)** preventative blockade:
   - The default formation blocks domains using TLDS often associated with phying and file extension suplanting campaigns (the)`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream`إذا كان عليك الوصول إلى موقع تجاري شرعي تحت هذه العادات، يمكنك إضافة قاعدة استثناء `Filtros -> Reglas personalizadas` على AdGuard Home (ej: `@@||ejemplo.zip^`).
4. **University and corporate networks, captive gates and VPNs**:
   - في الحرم الجامعي أو الشركات، يرى الفشل الميناء المحلي `127.0.0.1:53` على قيد الحياة ويبقي خارج `53` مرفأ مغلق *Split-DNS* أو *قتل الساحرة* مع برنامج الأغذية العالمي ومعه `failsafe-dns.ps1` / `fortress-analyzer.ps1`انظر التشخيص التفصيلي وكيفية العيش أو التوقف [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.ar.md#use-at-universities-workplaces-and-with-vpn) نظيف

---

## هيكل مستودع 📁

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 56 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Official and complete documentation

جميع الوثائق التقنية الكاملة متاحة في **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) موظف**:

* 📖 **[Joint Master Manual of Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: الفلسفة، نموذج التهديد، الرسوم البيانية والتكوين الكامل.
* 🏛️ **[Architecture and Data Flow](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: (د) رسم بياني مؤقت، وسلسلة التسلسل التفاؤل في إدارة السجلات والمحفوظات ودورة الطرود.
* 🔒 **[cryptography DNSSEC &quot; Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Chain of confidence (KSK / ZSK / RSIG) and neutralization of kidnapping by ISPs.
* 🛠️ **[Final Port 53 solution at Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` الهندسة العكسية `IcsDnsEnabled` Use and socket arbitration.
* 🤖 **[Sentinel AI and Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: خوارزمية (شانون) لـ (دي جي) و (سي 2) و (جيتر) عشوائي (20-55)
* 🎯 **[Realty Lists and Feds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Directory of active lists, advanced syntax and dynamic feeds (URLhaus / ThreatFox).
* 🌐 **[Navigation and](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypled Customerello (ECH), deactivation of LLMNR, NetBIOS and WPAD on Windows.
* 🔎 **[Snort 2.9.x IDS Native to Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: دمج سلبي مع Npcap و WinDivert، و 56 قاعدة محلية، ومدير كونول، و `ntfy` تنبيهات باستخدام تور وإعادة التحويل.
* 📡 **[Integration into Router and Mobile Devices](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Protection for the whole LAN (Smart TVs, mobile, consoles) and mobile VPN (WireGuard / Tailscale).
* ⚡ **[Benchmarks and Performance Tests](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: تقلص في صفر متر مع مخبأ متفائل، وتأثير الذاكرة (180 ميغابايت) ومخطوطات الاختبار.
* 🚨 **[Operating and Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: إجراءات الصيانة، دوران (تور) وكتب اللعب مع الحادثة
* 🏫 **[University Networks, VPN and](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connecting Cortes: A complete campus diagnosis (*eduroam*), captive gates, VPN + DNS and other network cuts.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: ثمانية اختبارات مستقلة ومدمرة لإثبات أن جميع الحماية تعمل فعلا.

---

## 💚 Project (Revolution)

The project is and will continue to be open source under MIT license. إذا كان الأمر عائداً إليك
مفيد، يمكنك أن تعطي مباشرة إلى حسابي الدوار، بدون متاجر، تراخيص
والأوامر عن طريق:

**https://revolut.me/jpscalero**

جيت هوب **الرعاة** الزر يستعمل الرابط المعلن في
[`.github/FUNDING.yml`](.github/FUNDING.yml)لا ممشى قطة ولا عربة
أو معلومات العملاء: التبرع مصنوع في (ريفوت) وهذا المستودع ليس كذلك
لا يحصل على شيء

## 🧭 القنوات الرسمية (جميعها في غيت هوب)

| ماذا؟ | أين |
|---|---|
| المدونة والوثائق | هذا المستودع [`docs/`](docs/) |
| القروض | [Reactions](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| الدعم المجتمعي | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| المنح | [مسدس](https://revolut.me/jpscalero) |

No outside website: التغطية والوثائق التقنية والتطورات
(يعيشون في (ريدمي `docs/` وإطلاقات جيت هوب.

## 👤 Author
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 License and Policies
* **License:** MIT license. See the [LICENSE](LICENSE) ملف لمزيد من التفاصيل
* **تاريخ** التغييرات: التحقق [CHANGELOG.md](CHANGELOG.ar.md).
* **الأمن** الإبلاغ: التحقق [SECURITY.md](SECURITY.ar.md).
* **دليل المساهمة**: [CONTRIBUTING.md](CONTRIBUTING.ar.md).

---

## 🧭 Project status and phases

| المرحلة | المضمون | الدولة |
|---|---|---|
| 1 المهنية | Reactual CI (PowerShell, Node, config, secrets, docs), issues and PR templates, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. تصويبات الإنتاج | Network Failsecure, `config/.env` ACL, SHA256 portable Node, `.cmd` / `.vbs` toer and without cycles | ✅ |
| 3 الخصوصية والتثبيت | `AI_MODE`, Tor circuit isolation, Firewall 853 / mDNS, DoH browser, Suite of 27 tests | ✅ |
| 4. العملية | (أوينسلر) مع التراجع، إختبارات غير شبكه `-DryRun` في (سللر)، (دوكر) و(لينكس) `nftables` | ✅ |
| 5 الاستقلال والحماية | Unbound recursive, DNS profiles, check rotation, Tor bridges, opt-in alerts, anti-handling layer and SHA256 integrity | ✅ |

## 🔒 الخصوصية الحساسة: AI   Mode

يجب أن يرى الرسل مجالات للكشف عن الحمض النووي و الضرب، وهذا سيء مع
وعد الخصوصية تلتزم شركة `AI_MODE` صراحة بما يلي:

| Mode | ماذا عن المعدات | الكشف | الاستخدام الموصى به |
|---|---|---|---|
| `off` | لا شيء | التقلبات المحلية | أقصى قدر من الخصوصية |
| `local` | لا شيء `127.0.0.1:11434`) | النموذج المحلي | with sufficient GpU / RAM |
| `aggregate` *(default)* | Hash with salt + entropy, length and TLD | المتوسط | الاستخدام اليومي |
| `full` | المجال الكامل لجيميني | عالية | التطهير |

## 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **التحقق 2026-11-28:** تم تصحيح ضربات قلب كلب المراقبة
> . access to manifold, outstanding NetBIOS and strengthening of DNS tests.
> النتيجة النهائية: **23 / 23**. التقرير الكامل والأسباب الجذرية وحدود النظم الوطنية لسواتل الملاحة
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.ar.md).
>
> مع قواعد اليوم المضادة للهرب، لا تحل الـ دي إن أي
> الحالة الوظيفية `127.0.0.1` وعدم الأمان يبقيه لا تبطل مفعوله
> . Failsecure or open port 53 without revise the threat model.

## 🆘 إذا فشل شيء

1. **without Internet after a** change: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **بدون قرار عام**: Review `failsafe.log` حالة الطوارئ تترك دائرة الأمن الوطني علنية.
3. **العودة تماما**: `scripts\uninstall_fortress.ps1` (يحفظ البيانات فيما عدا `-RemoveData`).
4. دليل كامل [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.ar.md).

## 📚 Documentation

| الوثيقة | المضمون |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.ar.md) | التركيب من الصفر للمبتدئين |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.ar.md) | Home / Pro / Education / Enterprise, modules and Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.ar.md) | تصميم البيانات وتدفقها |
| [docs/LIMITS.md](docs/LIMITS.ar.md) | ما الذي لا يحمي الحصن |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.ar.md) | نموذج التهديد |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.ar.md) | التحديات والحل النموذجي |
| [docs/ANALYZER.md](docs/ANALYZER.ar.md) | محلل وإصلاحات في الوقت الحقيقي |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.ar.md) | خريطة طريق البنيان الكامل (`2.2.1 → 5.0.0`) بمعايير النواتج |
| [docs/LINUX.md](docs/LINUX.ar.md) | Linux / Docker Profile |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.ar.md) | الإدماج الطبيعي للشخير 2.9.x Win64 IDS, local rules, Tor / `ntfy` تنبيهات، شيك من نوع واحد، وإلغاء |
