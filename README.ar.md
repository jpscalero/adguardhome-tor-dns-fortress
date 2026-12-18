# 🛡️ حصن الخصوصية لنظام DNS عبر AdGuard Home + Tor

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **الإصدار الحالي: 2.2.3** — تكامل سلبي أصلي مع **Snort 2.9.x Win64 IDS** (`setup-snort.ps1`، وتنبيهات `ntfy` المشفرة بـ DPAPI والموجهة عبر Tor، ومراقبة `watchdog.ps1`، وأداة الفحص `COMPROBAR_SNORT.cmd`، وأداة التراجع `revert_snort.ps1`)، استناداً إلى الإصدار `2.2.2` و[خارطة الطريق 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.en.md).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **بنية أقصى درجات الخصوصية وتجاوز الرقابة لنظامي Windows 11 / 10:**  
> خادم DNS محلي فائق التحصين يعتمد على **AdGuard Home**، مُمرَّر بالكامل عبر **Tor SOCKS5**، مع تقنية **GoodbyeDPI** لتجاوز الفحص العميق، و**حارس ذكاء اصطناعي فوري**، و**مولد حركة مرور تمويهية**، و**مراقب ذاتي الإصلاح (Watchdog)**.

> [!TIP]
> 🔰 **هل هذه أول مرة تستخدم فيها GitHub أو PowerShell؟**
>
> اتبع **[دليل التثبيت السهل للمبتدئين](docs/INSTALACION-FACIL.en.md)**.
> يشرح لك ما الذي يجب تنزيله، وأين تفك ضغطه، وأي زر تضغط في كل خطوة؛
> وفي النهاية ما عليك سوى النقر المزدوج على `INSTALAR.cmd`. لا يتطلب الأمر أي معرفة بالبرمجة.

---

## 🏛️ مخطط البنية المعمارية

> 📖 *للاطلاع على نموذج التهديدات التفصيلي والتصميم الأمني الرسمي، راجع [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) و[الويكي الرسمي](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 المضيف المحلي (Windows 11)"]
        Browser["🌐 المتصفح (Brave / Chrome / Firefox)"]
        Decoy["🎲 ضجيج DNS التمويهي (decoy_dns.js)"]
        Apps["📦 تطبيقات النظام"]
        
        Browser -->|DNS request UDP 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Decoy Traffic Jitter| AGH
        Apps -->|DNS request UDP 0ms| AGH

        subgraph LocalDefense ["🧠 وحدات الدفاع المحلية"]
            Centinela["🤖 حارس الذكاء الاصطناعي (ai_dns_guard.js)<br/>• تحليل إنتروبيا DGA<br/>• كشف إشارات C2 الدورية"]
            Watchdog["🐕 المراقب ذاتي الإصلاح (watchdog.ps1)<br/>• الإشراف على الخدمات<br/>• تحكيم المنفذ 53"]
            Snort["🔎 نظام كشف التسلل Snort 2.9.x IDS (Npcap)<br/>• كشف سلبي للشبكة المحلية والتسربات<br/>• تنبيهات ntfy/Tor محدودة المعدل"]
            Cache["⚡ ذاكرة تخزين مؤقت تفاؤلية في RAM (32MB / +100k نطاق)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Monitors and Repairs| AGH
        Watchdog -.->|Monitors and Repairs| TorProxy
        Watchdog -.->|Monitors and Repairs| GDPI
        Watchdog -.->|Monitors and Repairs| Snort
    end

    subgraph EvasionLayer ["🛡️ طبقة مقاومة الفحص (GoodbyeDPI)"]
        GDPI["⚡ برنامج تشغيل WinDivert<br/>• تجزئة حزم TCP<br/>• ترويسة Host وهمية<br/>• تشويش SNI"]
    end

    subgraph AnonymityLayer ["🧅 طبقة إخفاء الهوية (Tor)"]
        DoHBridge["🔌 جسر DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 خدمة Tor (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 محلل Tor DNS (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 الشبكة الخارجية (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 أساسي + Cloudflare احتياطي عبر Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare احتياطي)<br/>• حشو EDNS0 + التحقق من DNSSEC"]
        OnionNet["🧅 شبكة Tor (الخدمات المخفية .onion)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion queries| OnionDNS
    TorProxy -->|Encrypted 3-Hop Tunnel| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ الميزات الرئيسية

| الوحدة | الوظيفة والفائدة |
| :--- | :--- |
| **🧅 نفق Tor SOCKS5 كامل** | لا يتصل AdGuard Home بالإنترنت مباشرةً أبداً: بل يستخدم منفذ Tor `127.0.0.1:5350` (موصى به) أو الجسر المحلي `127.0.0.1:5336` كخادم منبع (upstream). لا يرى مزود خدمة الإنترنت النطاقات ولا المحلل. |
| **📈 المحلل الفوري** | يفحص `fortress-analyzer.ps1` كل دقيقة الخدمات، وDNS عبر UDP/TCP، وTor، ومحولات الشبكة، وقواعد منع التسرب، واستهلاك CPU/RAM/القرص، والتسربات المباشرة. يقوم بإصلاح الخدمات وDNS وجدار الحماية والمنبع؛ وبعد إخفاقين يعيد تشغيل AdGuard. الحالة في `data/analyzer-state.json` والأحداث في `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH عبر Tor** | يستخدم الجسر Quad9 كأساسي (`9.9.9.9`/`149.112.112.112`) مع Cloudflare كاحتياطي (`1.1.1.1`/`1.0.0.1`)، ويتحقق من TLS، ويضيف حشو RFC 8467 EDNS0 Padding، ويمرر بت DO (`DOH_UPSTREAMS` قابل للتهيئة). |
| **⚡ ذاكرة تخزين مؤقت تفاؤلية فائقة السرعة** | 32 MB من الذاكرة RAM لأكثر من 100,000 نطاق. استجابات فورية بزمن 0 ms للنطاقات المتكررة، مع تحديث في الخلفية دون أي تأخير يلاحظه المستخدم. |
| **🛡️ تجاوز DPI (GoodbyeDPI)** | تجزئة حزم TCP على مستوى النواة وتشويش SNI لتجاوز الجدران النارية الحكومية والفحص العميق للحزم (DPI) لدى مزودي الخدمة والرقابة. |
| **🛠️ إصلاح أصلي للمنفذ 53 في Windows 11** | يتضمن سكريبت التحكيم الذي يعطل الاستحواذ على `0.0.0.0:53 UDP` من قِبل خدمة `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 حارس الذكاء الاصطناعي الفوري** | سكريبت Node.js يحلل سجل الاستعلامات المباشر، ويحسب إنتروبيا شانون (لاكتشاف برمجيات DGA الخبيثة)، ويراقب إشارات C2 الدورية. |
| **🎲 مولد حركة المرور التمويهية** | يحقن ضجيجاً إحصائياً واستعلامات عشوائية متباينة التوقيت نحو مواقع محايدة وأكاديمية لكسر التتبع وبصمة عادات التصفح. |
| **🐕 المراقب ذاتي الإصلاح (Watchdog)** | خدمة إشراف في الخلفية تراقب حالة Tor وAdGuard Home وGoodbyeDPI، وتعيد تشغيلها تلقائياً عند حدوث أي عطل. |
| **🌱 محلل تكراري خاص (Unbound)** | ملف التعريف `privacy`: يحلل الاستعلامات من الجذر مع التحقق المحلي من DNSSEC، دون الاعتماد على Quad9 أو Cloudflare. لا يرى أي طرف ثالث نمط الاستعلامات. |
| **🔐 طبقة مقاومة التلاعب** | قوائم تحكم بالوصول للقراءة فقط (ACL)، واستعادة تلقائية للخدمات، ومراقب يتكرر كل 5 دقائق، وحارس كل 10 دقائق، وبيان تجزئة SHA256 للسكريبتات. |
| **🕵️ خصوصية المتصفح** | Firefox ببصمة موحدة (المنطقة الزمنية UTC، واللغة en-US) وملفات تعريف ارتباط معزولة؛ وChrome/Edge دون ملفات تعريف ارتباط الطرف الثالث أو WebRTC المباشر. |
| **🔗 تحصين البروتوكولات المحلية** | يعطل LLMNR وNetBIOS over TCP/IP وWPAD وSMBv1 (الخادم والعميل)، مما يغلق ثغرات تسميم الأسماء وهجمات NTLM relay في الشبكة المحلية. قابل للعكس عبر `-Undo`. |
| **🪟 ملفات تعريف حسب إصدار Windows** | يكتشف Home أو Pro أو Education أو Enterprise ويطبق فقط إجراءات التحصين التي يدعمها الإصدار، دون كسر نواة DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (اختياري)** | فحص سلبي للشبكة المحلية في `C:\Snort` عبر Npcap متعايشاً مع WinDivert (`scripts/setup-snort.ps1`)، مع 27 قاعدة محلية (`config/local.rules`)، وتنبيهات `ntfy` مشفرة بـ DPAPI وموجهة عبر Tor (`scripts/snort-notify.ps1`)، وأداة تحقق بنقرة واحدة (`COMPROBAR_SNORT.cmd`)، والتراجع (`revert_snort.ps1`). |

---

## 🪟 التوافق حسب إصدار Windows واتصال Ethernet

يكتشف المثبت الإصدار الفعلي للنظام ويكيف إجراءات التحصين وفقاً له:

| الإصدار | ملف التعريف | ما يضيفه فوق النواة الأساسية |
|---|---|---|
| **Home** | أساسي | نواة DNS/Tor/جدار الحماية/failsafe/watchdog فقط. |
| **Pro** | متقدم | تسجيل جدار الحماية، وتسجيل DNS Client، وتدقيق Defender (ASR/NP/CFA)، وApp Control، وتقارير BitLocker وHyper-V/Sandbox للقراءة فقط. |
| **Education** | تعليمي | كل ما في Pro بالإضافة إلى AppLocker وCredential Guard وApplication Guard للقراءة فقط. |
| **Enterprise** | مؤسسي | كل ما في Education بالإضافة إلى التقرير الموحد `edition-hardening.report.json`. |

الإصدار الفعلي هو الذي يحكم: لا يمكن لجهاز Home تشغيل وحدات Pro أو Education أو Enterprise، ولا يمكن لـ Pro تشغيل وحدات Education/Enterprise، حتى لو تم فرض `-Edition` يدوياً (يتم تقليص ملف التعريف وعرض تحذير).

**هل يعمل عبر Ethernet وWi-Fi؟** نعم. يضبط المثبت ونظام failsafe عنوان IPv4 `127.0.0.1` على كل محول غير استرجاعي (non-loopback) يملك عنوان IP، بما في ذلك Wi-Fi والمحولات الافتراضية وغير المتصلة. كما يُطبَّق IPv6 `::1` عندما تكون مكدسة IPv6 مفعلة؛ وعلى هذا الجهاز تكون معطلة بموجب السياسة (`DisabledComponents=255`)، لذا لا يوجد عنوان IPv6 لتهيئته ولا تسرب عبر ذلك البروتوكول. يحظر جدار الحماية حسب المنفذ (وليس حسب الواجهة) ويستمع AdGuard/Tor على عنوان الاسترجاع (loopback). راجع الحالات الخاصة مثل شبكات VPN التي تفرض DNS الخاص بها، أو شبكات IPv6 فقط، أو بوابات المصادقة (captive portals). تجد المصفوفة الكاملة وأوامر التحقق وتلك الحالات في
**[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md)** وتغيير DNS لـ IPv4/IPv6 في
**[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.en.md)**.

---

## 🚀 النشر السريع (بنقرة واحدة)

> 🔰 **هل هذه زيارتك الأولى؟** استخدم **[دليل التثبيت السهل](docs/INSTALACION-FACIL.en.md)**.
> نزّل ملف ZIP للمستودع، وفك ضغطه في `C:\fortaleza` وانقر نقراً مزدوجاً على
> `INSTALAR.cmd`. يشرح الدليل أيضاً كيفية تثبيت AdGuard Home وTor و
> GoodbyeDPI خطوة بخطوة.

### التثبيت السهل (Windows، دون سطر أوامر)

1. نزّل المستودع عبر **Code → Download ZIP** وفك ضغطه في
   `C:\fortaleza`.
2. ثبّت AdGuard Home وأكمل معالج الإعداد الخاص به (أنشئ اسم المستخدم وكلمة المرور).
3. فك ضغط Tor في `C:\Tor` واختيارياً GoodbyeDPI في `C:\GoodbyeDPI`.
4. انقر نقراً مزدوجاً على `INSTALAR.cmd` واتبع التعليمات.

للتحقق من الحالة في أي وقت، انقر نقراً مزدوجاً على `COMPROBAR.cmd`.
للتراجع عن التغييرات، انقر نقراً مزدوجاً على `DESINSTALAR.cmd`.

### المتطلبات الأساسية
1. **Windows 11 أو 10 (64-bit)** مع PowerShell 5.1 أو PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) مثبت أو مفكوك الضغط في `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) مثبت كخدمة (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) مثبت كخدمة (`service_install_russia_blacklist.cmd` أو ما يماثله).
5. [Node.js](https://nodejs.org/) (اختياري ولكنه موصى به لحارس الذكاء الاصطناعي وحركة المرور التمويهية).

### التثبيت الآلي

> **على جهاز جديد**، استخدم `INSTALAR.cmd` (أو الدليل السهل): يفترض هذا
> المثبت المتقدم أن AdGuard Home لديه بالفعل مدير تم إنشاؤه في معالج الإعداد
> ولا يولّد تجزئة كلمة المرور من تلقاء نفسه.

افتح وحدة تحكم PowerShell بصلاحية **المسؤول (Administrator)** ونفّذ:

```powershell
# استنساخ المستودع أو تنزيله
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# تشغيل المثبت الآلي
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

يقوم المثبت بما يلي:
* تعطيل الاستحواذ على المنفذ 53 في Windows 11.
* ربط AdGuard Home حصرياً بـ `127.0.0.1:53` (و`::1:53` إذا كان IPv6 مفعلاً).
* نسخ قالب التهيئة المحصّن `AdGuardHome.template.yaml` إذا لم تكن هناك تهيئة سابقة.
* توجيه كل محول غير استرجاعي يملك عنوان IP إلى `127.0.0.1`؛ وإضافة `::1` فقط إذا كانت مكدسة IPv6 مفعلة.
* اكتشاف Windows Home/Pro/Education/Enterprise وتطبيق التحصين الذي يسمح به كل إصدار.
* تطبيق ملف تعريف DNS المختار (`-Profile tor|speed|censorship|privacy`)؛ يسجل `tor` جسر DoH/Tor وينشر `privacy` المحلل التكراري Unbound.
* توحيد بصمة المتصفح وعزل ملفات تعريف الارتباط (`harden-browser-privacy.ps1`).
* تعطيل LLMNR وNetBIOS over TCP/IP وWPAD وSMBv1 (`harden-network-protocols.ps1`).
* تحصين السكريبتات والخدمات والمهام المجدولة ضد التلاعب (`protect-fortress.ps1`).
* تسجيل Watchdog بتكرار كل 5 دقائق، والمحلل كل دقيقة، وحارسه كل 10 دقائق.
* تشغيل حزمة التحقق المكونة من 28 فحصاً (وإدماج Snort IDS اختيارياً عبر `-IncludeSnort` أو `scripts\setup-snort.ps1`).

ملف التعريف التكراري الخاص (اختياري، موصى به لأقصى درجات الخصوصية):

```powershell
# يتم تنزيل حزمة ZIP الرسمية لـ Unbound بشكل منفصل والتحقق من تجزئة SHA256 الخاصة بها
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# العودة إلى ملف تعريف DoH عبر Tor (الجسر المحلي 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

يقبل المثبت أيضاً `-Profile tor|speed|privacy|censorship`؛ وإذا اخترت
`privacy` دون نشر Unbound، فسيصدر تحذيراً ويستخدم `tor`.

---

## 🧪 التحقق والتشخيص

للتحقق في أي وقت من أن الحصن يعمل بنسبة 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

المخرجات المتوقعة:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - متقدم
   تحصين الإصدار: 7 module(s), 0 warning(s)

[1] منفذ 53 UDP مرتبط حصرياً بـ AdGuard Home... OK
[2] نفق Tor SOCKS5 قيد الاستماع ومخرج مجهول الهوية (127.0.0.1:9050)... OK
[3] منفذ DNS الأصلي لـ Tor قيد الاستماع (UDP 127.0.0.1:5350)... OK
[4] تحليل DNS محلي على 127.0.0.1:53 (github.com)... (159ms) OK
[5] تحليل أصلي لنطاقات Tor .onion (Virtual IP 10.x.x.x)... OK
[6] حظر نشط للقياس عن بُعد والنطاقات الخطرة (NXDOMAIN)... OK
[7] خدمة GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] حارس الذكاء الاصطناعي لكشف DGA/C2 (ai_dns_guard.js)... OK
[9] مولد حركة المرور التمويهية لمنع البصمة (decoy_dns.js)... OK
[10] تحييد الاستحواذ على المنفذ 53 (SharedAccess/ICS)... OK
[11] تقييد أذونات config\.env (دون Users/AppContainer)... OK
[12] قواعد منع التسرب النشطة لـ DoT 853 وmDNS 5353... OK
[13] نبض Watchdog حديث (< 120 s)... OK
[14] المهمة المجدولة لنظام failsafe مسجلة... OK
[15] تعطيل DoH في المتصفح بالسياسة (Chrome/Edge)... OK
[16] سلامة الملف التنفيذي AdGuardHome (تجزئة مسجلة)... OK
[17] يشير DNS الفعلي لـ Windows إلى الحصن عبر IPv4 (وIPv6 ::1 إذا كان مفعلاً)... OK
[18] ملف تعريف DNS النشط (جسر DoH/Tor أو Unbound)... OK
[19] تسجيل Watchdog بالتكرار وحارس منع التلاعب... OK
[20] المجلد المحمي والخدمات مع الاستعادة التلقائية... OK
[21] سلامة السكريبتات والمنافذ الحساسة المغلقة أمام الخارج... OK
[22] تعطيل LLMNR وNetBIOS وWPAD وSMBv1 (الشبكة المحلية)... OK
[23] خادم منبع DNS آمن وAdGuard دون اتصالات DNS مباشرة... OK
[24] ملف تعريف privacy دون محلل طرف ثالث في المسار... OK
[25] تنبيهات خارجية اختيارية (ntfy/Telegram) دون بيانات الاستعلامات... OK
[26] خروج Tor مباشر أو عبر جسور obfs4/snowflake... OK
[27] التحقق من تدوير خوادم المنبع دون انحراف... OK
[28] تحصين v2.2 (ControlPort مصادق، DoQ 853/UDP، عناوين IP لـ DoH)... OK

==========================================================
   ✅ اجتازت جميع الاختبارات (28/28): الحصن نشط بنسبة 100%
==========================================================
```

وللتحقق من **Snort IDS** بنقرة واحدة أيضاً: انقر نقراً مزدوجاً على `COMPROBAR_SNORT.cmd` (أو شغّل `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

للحصول على إثبات مستقل (دون الاعتماد على الفحوصات الداخلية فقط) بعدم وجود تسربات DNS أو حظر وهمي أو أوهام ذاكرة تخزين مؤقت قديمة —بما في ذلك اختبارات سلبية ضد `8.8.8.8`/`853`، وDNSSEC المعطل (`dnssec-failed.org`)، والتحقق المباشر من مخرج Tor، ونمو حزم `alert.ids`، وفحوصات SHA-256— راجع [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.en.md).

---

## 📈 المحلل الفوري

يسجل المثبت المهمة `AdGuardHome_Fortress_Analyzer`، التي تنفذ دورة كل دقيقة. يفحص المحلل خدمات `AdGuardHome` و`tor` و`GoodbyeDPI`، وتحليل DNS الفعلي عبر UDP وTCP، ومنفذ DNSPort 5350، والجسر 5336 فقط إذا كان ملف YAML يستخدمه، ومحولات الشبكة، وقواعد منع التسرب، والنبض، واستهلاك CPU وRAM والقرص. إذا تعطل شيء ما، يشغّل الخدمات، ويعيد تطبيق `127.0.0.1`، ويعيد تفعيل القواعد، وإذا لم يستجب الجسر المهيأ بينما يستجيب 5350، يحول المنبع إلى `127.0.0.1:5350`. وبعد إخفاقين في DNS يعيد تشغيل AdGuard مع فترة تهدئة.

```powershell
# تمريرة يدوية (المهمة المجدولة تقوم بذلك بالفعل كل دقيقة)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# الحالة والأحداث والسجل
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

تُسجل التنبيهات في `data/analyzer-events.jsonl` و`analyzer.log`؛
واختيارياً (opt-in) يمكنك تفعيل التنبيهات الخارجية عبر `ntfy` أو Telegram.
التفاصيل والحدود في [docs/ANALYZER.en.md](docs/ANALYZER.en.md).

## 🔎 ما الجديد في 2.2.3 — نظام كشف التسلل الأصلي Snort 2.9.x Win64 IDS

- **نشر آلي (`scripts/setup-snort.ps1`، `config/snort.conf.template`، `config/local.rules`)**: يهيئ Snort 2.9.x Win64 في الوضع السلبي على محول الشبكة المحلية الفعلي عبر **Npcap** (`LoopbackSupport=1`، `checksum_mode: none`)، متعايشاً بسلاسة مع `WinDivert` (GoodbyeDPI) دون المساس بالمنفذ `53`.
- **27 قاعدة محلية (`SID 1000001`–`1000081`)**: تكتشف النطاقات المراقبة، وفحوصات ICMP ping في الشبكة المحلية، وفحوصات Nmap (SYN/FIN/XMAS/NULL/Payload)، ومحاولات الاتصال عبر SSH (`:22`) وRDP (`:3389`)، وتسربات DNS/DoT خارج AdGuard/Tor، وحركة اكتشاف mDNS/LLMNR/NBT-NS، وهجمات WPAD.
- **خدمة مستمرة، ودفع عبر DPAPI/Tor وتدوير السجلات (`scripts/watchdog.ps1`، `scripts/snort-notify.ps1`، `scripts/snort-logrotate.ps1`)**: خدمة NSSM `SnortIDS`، وإصلاح تلقائي عبر Watchdog، وتدوير `alert.ids`، وتنبيهات `ntfy` مشفرة بـ DPAPI وموجهة عبر Tor SOCKS5 (`127.0.0.1:9050`) مع تحديد المعدل وتنقية عناوين IP الداخلية.
- **فحص بنقرة واحدة وتراجع نظيف**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) و`revert_snort.ps1`. الدليل التقني الكامل في [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.md).

```powershell
# معاينة أو تثبيت Snort IDS المدمج مع الحصن (بصلاحية المسؤول)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# التحقق من Snort + الحصن أو إزالة Snort فقط بشكل نظيف
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ ما الجديد في 2.2.0 — التحصين التشفيري وسلسلة التوريد

- **جسر DoH خالٍ من البصمة + حشو EDNS0 (`scripts/doh-tor-bridge.js`)**: يزيل ترويسة `User-Agent` الثابتة، ويحشو حزم DNS إلى كتل بحجم 128 بايت (RFC 8467)، ويدوّر بيانات اعتماد SOCKS5 `IsolateSOCKSAuth` كل 10 دقائق.
- **منفذ `ControlPort 9051` مصادق عليه في Tor (`CookieAuthentication 1`)**: يمنع الوصول المحلي غير المخول للتحكم في Tor بينما يصادق `watchdog.ps1` و`tor-bridges.ps1` تلقائياً عبر ملف تعريف الارتباط/كلمة المرور.
- **حظر منع الالتفاف لـ DoQ (`853/UDP`) وعناوين DoH العامة (`443`)**: مفروض عبر جدار حماية Windows و`nftables` (ويُبدَّل بسلاسة بواسطة `failsafe-dns.ps1` أثناء التراجع الطارئ).
- **تشفير DPAPI لأسرار `.env` (`scripts/protect-env-secrets.ps1`)** واستعلامات Gemini AI الممررة عبر نفق Tor (`AI_USE_TOR=1`، يفشل بالإغلاق الآمن fail-closed).
- **التحقق من التوقيع الرقمي Authenticode + CI/Release محصّن**: فحوصات توقيع الملفات التنفيذية في بيان SHA-256، وإجراءات GitHub Actions مثبتة بتجزئة SHA غير قابلة للتغيير، وفحص **CodeQL** لـ JS، وإثباتات إصدار **SLSA Provenance**.

```powershell
# فحص الحالة أو تشفير أسرار config\.env باستخدام Windows DPAPI (بصلاحية المسؤول)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ ما الجديد في 2.1.0 — تحصين الشبكة وTor

- **جسور Tor المساعدة (`scripts/tor-bridges.ps1`)**: تكتشف حظر Tor
  عبر `ControlPort 9051` (ترحيل متماثل النتيجة idempotent عبر `-EnsureControl`) أو
  إخفاقات الخروج المستمرة، وتطبق `snowflake` أو `obfs4` بعد التحقق
  بـ `tor.exe --verify-config` وحفظ نسخة احتياطية `.bak-bridges-*`.
  قابل للعكس عبر `-Undo`.
- **تدوير خوادم المنبع المتحقق منه (`scripts/rotate-upstream.ps1`)**: يفحص
  التحليل وDNSSEC (بت `AD`) على `127.0.0.1:5336` و`127.0.0.1:5350` و
  `127.0.0.1:5335` قبل التبديل؛ ويتطلب `UPSTREAM_ROTATION=1` في
  `config/.env` (مهمة يومية `AdGuardHome_Fortress_UpstreamRotate` في الساعة 04:00)،
  ويتحقق من ثوابت YAML + `--check-config` ويتراجع تلقائياً إذا
  فشل فحص المنفذ 53 بعد التبديل.
- **تنبيهات خارجية اختيارية (`scripts/fortress-alerts.ps1`)**: تُخطِر عبر
  `ntfy` (`https://` أو `http://127.0.0.1`/`localhost`) أو Telegram (TLS 1.2+)
  عندما يسقط المسار أو يدخل نظام failsafe في وضع الطوارئ. ترسل فقط المضيف
  والمستوى والرمز والرسالة الثابتة والطابع الزمني UTC (لا ترسل النطاقات أو الاستعلامات أبداً)،
  مع تحديد المعدل عبر `ALERT_MIN_INTERVAL`.
- **قواعد منع التسرب على Linux باستخدام `nftables` (`scripts/linux/nftables-fortress.sh`)**:
  جدول `inet fortress` معزول يستخدم المعرف الرقمي لمستخدم Tor (`--tor-uid N`)،
  و`--dry-run` و`--check` (`nft --check -f`) و`--apply` و`--remove` و`--status`.

مفاتيح الاختيار الطوعي المضافة إلى `config/.env` (يتم ترحيلها تلقائياً بواسطة المثبت
دون الكتابة فوق القيم الموجودة): `UPSTREAM_ROTATION`، `UPSTREAM_CANDIDATES`،
`ALERTS_ENABLED`، `NTFY_URL`، `NTFY_TOKEN`، `TELEGRAM_BOT_TOKEN`،
`TELEGRAM_CHAT_ID` و`ALERT_MIN_INTERVAL`.

```powershell
# فحص جسور Tor والتحقق من torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# التحقق من تدوير خادم المنبع / التشغيل التجريبي (اختياري)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# حالة التنبيهات الخارجية الاختيارية
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ المخاطر المعروفة والقيود التشغيلية

قبل نشر الحصن في بيئات الإنتاج أو أجهزة الألعاب اليومية،
ضع في اعتبارك الجوانب التقنية التالية:

1. **تأثير GoodbyeDPI / WinDivert على أنظمة مكافحة الغش وEDRs**:
   - يستخدم GoodbyeDPI برنامج تشغيل تصفية الحزم على مستوى النواة [WinDivert](https://reqrypt.org/windivert.html).
   - قد تكتشف بعض أنظمة مكافحة الغش الحديثة في الألعاب (مثل *Vanguard* و*Easy Anti-Cheat* و*BattlEye*) أو حلول EDR المؤسسية وجود حزم WinDivert أو حقنها كنشاط شاذ أو تعارض في الخطافات (hooks). إذا واجهت عدم توافق، يمكنك إيقاف خدمة GoodbyeDPI مؤقتاً أو إلغاء تثبيتها دون التأثير على تحليل DNS المحلي عبر Tor.
2. **زمن استجابة تحليل Tor DNS الأولي**:
   - تعاني استعلامات DNS التي تعبر القفزات الثلاث لشبكة Tor من زمن استجابة نموذجي يتراوح بين **200 ms و800 ms** في الاستعلام الأول (فقدان التخزين المؤقت cache miss).
   - ومع ذلك، بفضل **ذاكرة التخزين المؤقت التفاؤلية في RAM** (32 MB / +100,000 سجل)، تتم الإجابة عن الاستعلامات اللاحقة للنطاقات المتكررة فوراً خلال **0 ms**، مع التحديث في الخلفية دون التأثير على تجربة التصفح.
3. **الحظر الوقائي لنطاقات المستوى الأعلى عالية الخطورة (`.zip`، `.mov`، إلخ)**:
   - تحظر التهيئة الافتراضية النطاقات التي تستخدم نطاقات TLD المرتبطة بشكل متكرر بحملات التصيد الاحتيالي وانتحال امتدادات الملفات (`.zip`، `.mov`، `.country`، `.kim`، `.gdn`، `.stream`، إلخ). إذا احتجت إلى الوصول إلى موقع مؤسسي شرعي ضمن هذه النطاقات، يمكنك إضافة قاعدة استثناء في `Filters -> Custom rules` داخل لوحة ويب AdGuard Home (مثل `@@||example.zip^`).
4. **الشبكات الجامعية / المؤسسية وبوابات المصادقة وشبكات VPN**:
   - في شبكات الحرم الجامعي أو الشركات، يرى نظام failsafe أن منفذ TCP `127.0.0.1:53` حي ويبقي المنفذ `53` الصادر محظوراً بينما يتصادم Split-DNS VPN أو VPN Kill-Switch مع قواعد WFP و`failsafe-dns.ps1` / `fortress-analyzer.ps1`. راجع التشخيص الكامل وأوضاع التعايش وإجراء الإيقاف المؤقت النظيف في [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md#using-the-fortress-in-universities-workplaces-and-with-a-vpn).

---

## 📁 بنية المستودع

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # التهيئة الرئيسية المحصّنة لـ AdGuard Home
│   ├── torrc.template                # تهيئة خدمة Tor المحصّنة
│   ├── unbound.conf.template         # المحلل التكراري: عنوان الاسترجاع فقط + DNSSEC
│   ├── snort.conf.template           # قالب Snort 2.9.x Win64 السلبي (checksum_mode: none)
│   ├── local.rules                   # 27 قاعدة IDS محلية (Nmap، SSH، RDP، تسربات DNS، WPAD، mDNS)
│   └── .env.example                 # متغيرات البيئة وبيانات الاعتماد النموذجية
├── scripts/
│   ├── install_fortress.ps1         # المثبت الآلي لنظامي Windows 11/10
│   ├── test_fortress.ps1            # حزمة التحقق من الصحة والتشخيص
│   ├── watchdog.ps1                 # مراقب الإشراف والاستعادة الذاتية (يشمل SnortIDS)
│   ├── setup-snort.ps1              # تكامل Snort 2.9.x Win64 السلبي + Npcap + NSSM
│   ├── snort-notify.ps1             # مراقب إشعارات ntfy المشفرة بـ DPAPI عبر Tor SOCKS5
│   ├── snort-logrotate.ps1          # تدوير وأرشفة الملف C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # المحلل الفوري والحالة والإصلاحات
│   ├── windows-edition.ps1          # اكتشاف إصدارات Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # تحصين قابل للعكس حسب الإصدار
│   ├── ai_dns_guard.js              # حارس الذكاء الاصطناعي لكشف التهديدات وDGA
│   ├── decoy_dns.js                 # مولد حركة المرور التمويهية والتشويش
│   ├── setup-unbound.ps1            # يثبت المحلل التكراري (بتجزئة متحقق منها)
│   ├── apply-dns-profile.ps1        # ملفات تعريف tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # تدوير خوادم المنبع المتحقق منه مع DNSSEC والتراجع
│   ├── tor-bridges.ps1              # جسور obfs4/snowflake مع --verify-config وControlPort
│   ├── fortress-alerts.ps1          # تنبيهات خارجية اختيارية عبر ntfy/Telegram (دون بيانات الاستعلامات)
│   ├── doh-tor-bridge.js            # جسر DNS-over-HTTPS عبر SOCKS5/Tor
│   ├── protect-fortress.ps1         # قوائم ACL والخدمات والمراقب وجدار الحماية والسلامة
│   ├── watchdog-guard.ps1           # ينعش المراقب ويصلح القواعد والخدمات
│   ├── integrity-check.ps1          # بيان SHA256 والاستعادة
│   ├── harden-browser-privacy.ps1   # بصمة موحدة وملفات تعريف ارتباط معزولة
│   ├── harden-network-protocols.ps1 # تعطيل LLMNR/NetBIOS/WPAD/SMBv1
│   └── linux/nftables-fortress.sh   # قواعد nftables لمنع التسرب على Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # مشغل صامت في الخلفية لـ Watchdog
│   ├── start_ai_guard.vbs           # مشغل صامت لحارس الذكاء الاصطناعي
│   └── start_decoy.vbs              # مشغل صامت لحركة المرور التمويهية
├── docs/
│   ├── ARCHITECTURE.md              # التوثيق التقني ونموذج التهديدات
│   ├── EDICIONES-WINDOWS.md         # مصفوفة الإصدارات وسلوك Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # شرح معمق لإصلاح SharedAccess
├── tools/                           # سكريبتات مساعدة للترحيل والتحصين المتقدم
│   ├── build_master_fortress.js     # منشئ التهيئة الموحد
│   ├── apply_full_frontier_hardening.js # محسن TLS المحلي والسجلات عديمة الأثر
│   ├── apply_maximum_hardening.js   # حاقن Bogus NXDOMAIN وحماية TTL
│   ├── apply_server_security_privacy.js # قيود الشبكات الخاصة وتحديد المعدل
│   └── update_adguard_settings.js   # محدث انتقائي للقواعد وخوادم bootstrap
├── COMPROBAR_SNORT.cmd              # فحص بنقرة واحدة لـ Snort IDS + الحصن
├── verify_snort.ps1                 # حزمة التحقق الشاملة لـ Snort IDS
├── revert_snort.ps1                 # تراجع نظيف عن Snort دون المساس بـ AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # الدليل التقني الكامل لـ Snort 2.9.x على Windows 11
├── CHANGELOG.md                     # السجل التفصيلي للإصدارات والإصلاحات
├── CONTRIBUTING.md                  # دليل المساهمة ومعايير البرمجة
├── SECURITY.md                      # السياسة الأمنية والإبلاغ عن الثغرات
├── .gitignore                       # حماية صارمة لبيانات الاعتماد والسجلات والمفاتيح
├── LICENSE                          # رخصة MIT
└── package.json                     # البيانات الوصفية للمشروع
```

---

## 📚 الويكي الرسمي والتوثيق الكامل

يتوفر كامل التوثيق التقني الشامل في **[الويكي الرسمي على GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[الدليل الرئيسي للحصن (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: الفلسفة، ونموذج التهديدات، والمخططات، والتهيئة الكاملة.
* 🏛️ **[البنية المعمارية وتدفق البيانات](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: مخطط التسلسل الزمني، وذاكرة RAM التفاؤلية، ودورة الحزم.
* 🔒 **[تشفير DNSSEC وBogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: سلسلة الثقة (KSK/ZSK/RRSIG) وتحييد اختطاف مزود الخدمة.
* 🛠️ **[الحل النهائي للمنفذ 53 في Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: الهندسة العكسية لـ `ipnathlp.dll`، واستخدام `IcsDnsEnabled` وتحكيم المقابس.
* 🤖 **[حارس الذكاء الاصطناعي وحركة المرور التمويهية](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: خوارزمية إنتروبيا شانون لكشف DGA، وإشارات C2، والتباين الزمني العشوائي (20-55s).
* 🎯 **[قوائم الحظر وتغذيات التهديدات](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: دليل القوائم النشطة، والصياغة المتقدمة، والتغذيات الديناميكية (URLhaus/ThreatFox).
* 🌐 **[تحصين المتصفح والنظام](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypted Client Hello (ECH)، وتعطيل LLMNR وNetBIOS وWPAD على Windows.
* 🔎 **[نظام Snort 2.9.x IDS الأصلي على Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: التكامل السلبي Npcap/WinDivert، و27 قاعدة محلية، وتنبيهات `ntfy` عبر Tor والتراجع.
* 📡 **[التكامل مع الموجه والأجهزة المحمولة](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: حماية الشبكة المحلية بالكامل (التلفازات الذكية، والهواتف، ومنصات الألعاب) وشبكات VPN المحمولة (WireGuard/Tailscale).
* ⚡ **[معايير الأداء واختبارات الكفاءة](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: زمن استجابة 0 ms مع الذاكرة التفاؤلية، واستهلاك الذاكرة (< 180 MB) وسكريبتات الاختبار.
* 🚨 **[دليل العمليات والتعافي من الكوارث](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: إجراءات الصيانة، وتدوير Tor، وكتيبات التعامل مع الحوادث.
* 🏫 **[الشبكات الجامعية وVPN وانقطاعات الإنترنت](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)**: تشخيص معمق على شبكة Wi-Fi الجامعية (*eduroam*)، وبوابات المصادقة، وتصادمات VPN + DNS وجميع سيناريوهات الانقطاع.
* 🔍 **[التحقق عديم الثقة (إثبات عمل كل شيء)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 اختبارات سلبية وتخريبية مستقلة تثبت الإنفاذ على مستوى الحزم.

---

## 💚 دعم المشروع (Revolut)

المشروع مفتوح المصدر وسيبقى كذلك بموجب رخصة MIT. إذا وجدته مفيداً،
يمكنك التبرع مباشرةً إلى حسابي على Revolut، دون متاجر أو تراخيص
أو طلبات وسيطة:

**https://revolut.me/jpscalero**

يستخدم زر **Sponsor** في GitHub الرابط المعلن عنه في
[`.github/FUNDING.yml`](.github/FUNDING.yml). لا توجد بوابة دفع خاصة، ولا
سلة مشتريات، ولا بيانات عملاء: يتم التبرع عبر Revolut ولا يتلقى هذا المستودع
أي شيء.

## 🧭 القنوات الرسمية (جميعها على GitHub)

| الغرض | المكان |
|---|---|
| الشيفرة البرمجية والتوثيق | هذا المستودع و[`docs/`](docs/) |
| التنزيلات | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| دعم المجتمع | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| التبرعات | [Revolut](https://revolut.me/jpscalero) |

لا يوجد موقع ويب خارجي: الصفحة الرئيسية، والتوثيق التقني،
والأخبار موجودة في README، وفي `docs/`، وفي إصدارات GitHub.

## 👤 المؤلف
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 الرخصة والسياسات
* **الرخصة**: MIT License. راجع ملف [LICENSE](LICENSE) للتفاصيل.
* **سجل التغييرات**: راجع [CHANGELOG.md](CHANGELOG.md).
* **الأمان والبلاغات**: راجع [SECURITY.en.md](SECURITY.en.md).
* **دليل المساهمة**: راجع [CONTRIBUTING.en.md](CONTRIBUTING.en.md).

---

## 🧭 حالة المشروع ومراحله

| المرحلة | المحتوى | الحالة |
|---|---|---|
| 1. الاحترافية | CI حقيقي (PowerShell، Node، config، secrets، docs)، قوالب issue وPR، و`NOTICE`، و`docs/LIMITS.md` | ✅ |
| 2. إصلاحات الإنتاج | failsafe للشبكة، وACL لـ `config/.env`، وNode محمول مع SHA256، ومشغلات `.cmd`/`.vbs` ومراقب بلا حلقات مفرغة | ✅ |
| 3. الخصوصية والتحصين | `AI_MODE`، وعزل دوائر Tor، وجدار حماية 853/mDNS، وDoH للمتصفح، وحزمة من 27 اختباراً | ✅ |
| 4. العمليات | أداة إلغاء التثبيت مع التراجع، واختبارات دون شبكة، وخيار `-DryRun` في المثبت، وملف تعريف Docker/Linux + `nftables` | ✅ |
| 5. الاستقلالية والحماية | Unbound التكراري، وملفات تعريف DNS، وتدوير متحقق منه، وجسور Tor، وتنبيهات اختيارية، وطبقة مقاومة التلاعب وسلامة SHA256 | ✅ |

## 🔒 خصوصية الحارس: AI_MODE

يحتاج الحارس إلى رؤية النطاقات لاكتشاف DGA والإشارات الدورية (beaconing)، وهذا يتعارض
مع وعد الخصوصية. يوضح `AI_MODE` هذه المفاضلة بشكل صريح:

| الوضع | ما يغادر الجهاز | الكشف | الاستخدام الموصى به |
|---|---|---|---|
| `off` | لا شيء | استدلالات محلية | أقصى خصوصية |
| `local` | لا شيء (نموذج على `127.0.0.1:11434`) | نموذج محلي | عند توفر GPU/RAM كافٍ |
| `aggregate` *(الافتراضي)* | تجزئة مملحة + الإنتروبيا والطول وTLD | متوسط | الاستخدام اليومي |
| `full` | النطاق الكامل إلى Gemini | مرتفع | تصحيح الأخطاء |

## 🧪 التحقق

```powershell
# الحزمة الكاملة (تتطلب صلاحية المسؤول)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# اختبارات وحدة الحارس (دون شبكة، دون صلاحية مسؤول، دون بيانات اعتماد)
node --test tests/

# ثوابت التهيئة (YAML + ضمانات الخصوصية)
python tools/validate_fortress_config.py
```

> **التحقق 2026-11-28:** تم إصلاح نبض المراقب/ACL، والوصول إلى البيان،
> وعنصر NetBIOS المعلق، ومتانة اختبارات DNS. النتيجة
> النهائية: **23/23**. التقرير الكامل والأسباب الجذرية وحدود DNS في
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.en.md).
>
> مع قواعد منع التسرب الحالية، لا يعمل DNS التلقائي (DHCP)؛ الحالة
> التشغيلية هي `127.0.0.1` ويحافظ failsafe عليها هناك. لا تعطل
> failsafe ولا تفتح المنفذ 53 دون مراجعة نموذج التهديدات.

## 🆘 إذا تعطل شيء ما

1. **لا يوجد إنترنت بعد تغيير ما**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **لا يوجد تحليل DNS على الإطلاق**: راجع `failsafe.log`؛ يترك وضع الطوارئ DNS العام مفعلاً.
3. **التراجع عن كل شيء**: `scripts\uninstall_fortress.ps1` (يحتفظ بالبيانات ما لم يُمرَّر `-RemoveData`).
4. الدليل الكامل في [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md).

## 📚 التوثيق

| المستند | المحتوى |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.en.md) | التثبيت من الصفر للمبتدئين |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.en.md) | Home/Pro/Education/Enterprise، والوحدات وEthernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.en.md) | التصميم وتدفق البيانات |
| [docs/LIMITS.en.md](docs/LIMITS.en.md) | ما لا يحميه الحصن |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.en.md) | نموذج التهديدات |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.en.md) | الأعطال الشائعة وإصلاحاتها |
| [docs/ANALYZER.en.md](docs/ANALYZER.en.md) | المحلل الفوري والإصلاحات |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.en.md) | خارطة الطريق المعمارية الكاملة (`2.2.1 → 5.0.0`) مع معايير الإنجاز |
| [docs/LINUX.en.md](docs/LINUX.en.md) | ملف تعريف Linux/Docker |

---

## تحديث v2.2.9

تعتمد هذه الترجمة على النسخة 2.2.3 المحفوظة في النسخة الاحتياطية المحلية. تغييرات 2.2.4–2.2.9 (مثبّت مع التحقق من SHA-256/Authenticode، إشعارات Snort fail-closed عبر Tor، failsafe DNS متسامح، 55 قاعدة Snort و12 لغة) موضحة في [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
