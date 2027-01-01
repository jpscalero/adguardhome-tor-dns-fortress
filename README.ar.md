# 🛡️ حصن خصوصية DNS مع AdGuard Home + Tor ومنصة XDR المحلية

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **الإصدار الحالي: 3.0.0** — مرتّب **من الأبسط (3 نقرات، دون أي خبرة تقنية) وصولاً إلى الأعمق** (معمارية من 6 طبقات، ونظام Snort IDS بـ 76 قاعدة، ومنصة Fortress XDR المحلية v4.5.2 مع 4 نماذج ONNX ونموذج LLM 8B، وخارطة طريق من 5 مشاريع / 28 مقترح RFC). يضم **174 اختباراً مؤتمتاً** و**29/29 فحصاً حياً**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.ar.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.ar.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![Snort IDS: 76 قاعدة محلية](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.ar.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 المستوى 1 — أساسي: ابدأ بـ 3 نقرات (دون خبرة تقنية)

### ماذا يفعل هذا المشروع بكلمات بسيطة؟
1. **يزيل الإعلانات والمتتبعات والمواقع الخبيثة** على كامل جهازك (المتصفحات والبرامج).
2. **يُخفي عن مزود خدمة الإنترنت المواقع التي تزورها** عبر إرسال استعلامات DNS مشفرة عبر شبكة Tor دون إبطاء مقاطع الفيديو أو الألعاب أو التنزيلات.
3. **يراقب نفسه ويُصلح أعطاله تلقائياً**، ويمكنك فحصه أو إزالته بالكامل في أي لحظة بنقرة مزدوجة.

### تثبيت فائق السهولة (3 خطوات بالفأرة، صفر أوامر)

1. **نزّل الحزمة:** ادخل إلى **[Releases (أحدث إصدار v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** واضغط على `fortress-v3.0.0.zip` (أو اضغط الزر الأخضر **`Code` → `Download ZIP`** بالأعلى).
2. **فك ضغط المجلد:** انقر بزر الفأرة الأيمن على ملف ZIP → **`استخراج الكل...`** → اضغط **`استخراج`**.
3. **انقر نقراً مزدوجاً على [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** عندما يسألك Windows عمّا إذا كنت تسمح بإجراء تغييرات، اضغط **`نعم`** وانتظر بضع دقائق.

> [!TIP]
> **لم تستخدم GitHub أو PowerShell من قبل؟** اقرأ **[دليل التثبيت السهل خطوة بخطوة](docs/INSTALACION-FACIL.ar.md)** أو افتح [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). يُنزّل المثبّت كل شيء من الصفحات الرسمية مع التحقق من التوقيع الرقمي وبصمة SHA-256، ويُنشئ لوحة التحكم على `http://127.0.0.1:3000`، ويحفظ كلمة المرور بأمان في `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **كل من Snort وFortress XDR اختياريان** (وإذا رفضت تثبيتهما، يعمل كل شيء آخر بالطريقة نفسها).

### أزرارك الـ 5 بنقرة واحدة (دون نافذة أوامر)

| الملف | ما يفعله عند النقر المزدوج |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | يثبّت ويُعدّ كل شيء تلقائياً من الصفر |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | يراجع أن الحصن نشط بنسبة 100 % (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | يتراجع عن جميع التغييرات ويُعيد Windows تماماً كما كان |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | يتحقق من كاشف التسلل Snort IDS (فقط إذا قمت بتفعيله) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | يفتح قائمة بسيطة من 12 خياراً لإدارة Snort |

### التوافق مع Windows والشبكة (تلقائي)

يعمل على **Windows 10 وWindows 11 (64 بت)** عبر **Wi-Fi أو كابل Ethernet**. يكتشف المثبّت إصدار Windows لديك تلقائياً ويطبّق فقط ما يتوافق معه:

| الإصدار | الملف المُطبَّق | ما يتم تفعيله تلقائياً |
| :--- | :--- | :--- |
| **Home** | أساسي | النواة الكاملة DNS + Tor + Unbound + جدار الحماية + failsafe + watchdog + المحلل |
| **Pro** | متقدم | كل ما في Home + تسجيل جدار الحماية وDNS، وتدقيق Defender (ASR/NP/CFA)، وApp Control، وBitLocker، وHyper-V/Sandbox |
| **Education** | تعليمي | كل ما في Pro + AppLocker وCredential Guard وApplication Guard (للقراءة فقط) |
| **Enterprise** | مؤسسي | كل ما في Education + تقرير التحصين الموحّد `edition-hardening.report.json` |

التفاصيل في [docs/EDICIONES-WINDOWS.ar.md](docs/EDICIONES-WINDOWS.ar.md) و[docs/DNS-ALL-INTERFACES-2026-11-28.ar.md](docs/DNS-ALL-INTERFACES-2026-11-28.ar.md).

### 🆘 ماذا لو تعطل شيء أو انقطع الإنترنت؟
1. **تشخيص سريع:** نفّذ `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **الرجوع للخلف خلال 10 ثوانٍ:** انقر نقراً مزدوجاً على [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (و`revert_snort.ps1` إذا فعّلت Snort).
3. **شبكات الجامعات أو الفنادق أو VPN:** راجع [docs/TROUBLESHOOTING.ar.md](docs/TROUBLESHOOTING.ar.md) و[docs/LIMITS.ar.md](docs/LIMITS.ar.md).

---

## 🟡 المستوى 2 — متوسط: ملفات تعريف DNS والخصوصية والتحقق

### النشر المتقدم عبر PowerShell (بصلاحيات المسؤول)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. حصن DNS (الملفات المتاحة: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (اختياري) محلل DNS العودي المستقل Unbound (ملف privacy، صفر أطراف ثالثة)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (اختياري) نظام Snort IDS السلبي (76 قاعدة + تنبيهات DPAPI عبر Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (اختياري) Fortress XDR المحلي (4 نماذج ONNX + LLM 8B عند الطلب + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> لنظام **Linux وDocker المُحصّن** (`read_only`، و`cap_drop: ALL`، و`nftables` لـ IPv4/IPv6): راجع [docs/LINUX.ar.md](docs/LINUX.ar.md).

### خصوصية الحارس: `AI_MODE`

| الوضع | ما يغادر الجهاز | المحرك الأساسي | الاستخدام الموصى به |
| :--- | :--- | :--- | :--- |
| `off` | **لا شيء** | 18 إشارة استدلالية محلية | أقصى بساطة دون XDR |
| `local` | **لا شيء** (`127.0.0.1:18443` / `11434`) | **Fortress XDR المحلي (4 ONNX + 8B LLM)** | **أقصى حماية + صفر سحابة** |
| `aggregate` *(افتراضي)* | بصمة HMAC مُملّحة + مقاييس فقط | استدلالات + جسر XDR المحلي إن كان نشطاً | استخدام يومي متوازن |
| `full` | النطاق الكامل (عبر Tor `AI_USE_TOR=1`) | تحليل معمّق أثناء التصحيح | للاختبارات الخاضعة للرقابة فقط |

### التحقق الحي و174 اختباراً مؤتمتاً

```powershell
# تشخيص حي شامل (29 فحصاً، مع رفع صلاحيات UAC تلقائياً)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# المحلل الفوري (دورة يدوية واحدة؛ يعمل كل دقيقة تلقائياً)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# حزم الاختبارات المؤتمتة للمستودع (174 اختباراً)
npm test                   # 140 اختباراً للنواة وجسر DoH وwatchdog والتراجعات
npm run test:ai            # 11 اختباراً لذكاء DNS (18 ميزة، خط الأساس، التغذية الراجعة، الحارس)
npm run test:admin         # 3 اختبارات مرفوعة الصلاحية لقوائم ACL والصحة على Windows
npm run test:xdr           # 20 اختبار pytest لمنصة Fortress XDR v4.5.2
npm run lint:ps            # 71 سكربت .ps1 ببناء سليم وترميز UTF-8 BOM
npm run validate:config    # ثوابت YAML + الخصوصية + منع التسريب
```

الاختبارات السلبية المستقلة (*Zero-Trust* ضد `8.8.8.8`/`853`، و`dnssec-failed.org`، ومخرج Tor الحقيقي، و`alert.ids`، وSHA-256) متاحة في [docs/VERIFICACION-CERO-CONFIANZA.ar.md](docs/VERIFICACION-CERO-CONFIANZA.ar.md).

---

## 🟠 المستوى 3 — متقدم: البنية ذات 6 طبقات ونظام Snort IDS (76 قاعدة)

> 📖 التصميم الرسمي، وملفات تعريف DNS، وثوابت fail-closed متاحة في [docs/ARCHITECTURE.ar.md](docs/ARCHITECTURE.ar.md) وفي [الويكي الرسمي](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 محطة Windows 11 / 10 (حلقة محلية بلا تسريب)"]
        Apps["🌐 المتصفحات + التطبيقات<br/>(تعطيل DoH المدمج وWebRTC)"]
        Decoy["🎲 حركة DNS التمويهية (decoy_dns.js)<br/>ضوضاء CSPRNG + تشتيت زمني"]
        Apps -->|UDP/TCP 53 ذاكرة تخزين 0ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB ذاكرة RAM · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 طبقة الذكاء الاصطناعي DNS + Fortress XDR v4.5.2 (محلي 100%)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 إشارة · خط أساس · تغذية HMAC"]
            XDR["🧬 واجهة Fortress XDR (127.0.0.1:18443)<br/>4 نماذج ONNX (DGA/Tunnel/PE/Behavior) · 400 قاعدة Sigma · YARA كسول"]
            Sensors["📡 مستشعرات أصلية حية<br/>Sysmon wevtapi.dll · بث JA4 عبر tshark<br/>تجاوز DNS (ID 3 مقابل 22) · فحص Memscan RWX HVCI"]
            Graph["🕸️ مخطط زمني + نموذج LLM 8B عند الطلب<br/>Foundation-Sec-8B + محامي الشيطان (0 MiB VRAM في الخمول)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 المرونة ونظام NIDS المحيطي"]
            Watchdog["🐕 Watchdog v3.1 + حماية Failsafe Fail-Closed<br/>+ محلل كل دقيقة + حارس كل 10 دقائق"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 قاعدة)<br/>تجاوز DoH · الأنفاق · C2 · الحركة الجانبية · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|مراقبة وإصلاح ذاتي| AGH
        Watchdog -.->|مراقبة وإصلاح ذاتي| Snort
    end

    subgraph Transport ["🧅 إخفاء الهوية وتجاوز DPI"]
        Bridge["🔌 جسر DoH/Tor (127.0.0.1:5336)<br/>حشو EDNS0 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound العودي (127.0.0.1:5335)<br/>ملف privacy · تقليل QNAME · منع إعادة الربط"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>تجزئة TCP · تشويش SNI"]
    end

    subgraph External ["🌍 الإنترنت / شبكة Tor"]
        Resolvers["🔒 Quad9 أساسي + Cloudflare احتياطي (DoH)<br/>+ خوادم الجذر DNSSEC (ملف privacy)"]
        Onion["🧅 الخدمات المخفية .onion"]
    end

    AGH -->|ملف tor| Bridge
    AGH -->|ملف privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|تنبيهات DPAPI عبر Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### الركائز التقنية المُتحققة

| الطبقة | المكونات | الضمانات المُتحققة |
| :--- | :--- | :--- |
| **🧅 مستوى DNS المُحصّن** | `AdGuardHome`، `doh-tor-bridge.js`، `tor.exe`، `unbound.exe` | 4 ملفات تعريف (`tor`، `privacy`، `speed`، `censorship`)، حشو *EDNS0 Padding* بحجم 128 بايت (RFC 8467)، تدوير `IsolateSOCKSAuth`، مصادقة `CookieAuthentication 1`، وحظر WFP لمنافذ DoT `853/TCP`، وDoQ `853/UDP`، وmDNS `5353` وعناوين IP لخوادم DoH على `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`، `ai_dns_features.js`، `ai_dns_baseline.js`، `ai_dns_feedback.js`، `ai_dns_llm.js` | 18 إشارة محلية (DGA، التصيد/الحروف المتشابهة، أنفاق TXT/NXDOMAIN، Fast-Flux، الاتصالات الدورية)، ذاكرة تخزين مؤقت ببصمة HMAC مُملّحة، احترام القائمة البيضاء أثناء الفرز، تنقيح صارم خارج `AI_MODE=full`، وحجر ذري قابل للتراجع. |
| **🔎 Snort IDS المحيطي** | `config/local.rules`، `setup-snort.ps1`، `snort-notify.ps1`، `snort-manager.ps1` | **76 قاعدة ASCII محلية** مُتحققة عبر `snort -T` (تجاوز DoH عبر TCP/UDP/SNI، أنفاق DNS، تسريب `.onion`، خوادم C2 Cobalt Strike/Sliver/IRC، الحركة الجانبية WinRM/WMI/SMB/Kerberos، أدوات LOLBins CertUtil/BITS/HTA/DLL/MSI، فحوصات Nmap، SSH/RDP، وWPAD)، ملف `threshold.conf` لكبت الضوضاء، قوائم ACL حسب النطاقات، وتنبيهات `ntfy` بـ DPAPI عبر Tor بوضع fail-closed. |
| **🐕 الإصلاح الذاتي وقوائم ACL** | `watchdog.ps1`، `failsafe-dns.ps1`، `fortress-analyzer.ps1`، `protect-fortress.ps1`، `repair-system.ps1` | Watchdog v3.1 متعدد المراحل، حماية failsafe بوضع fail-closed افتراضياً، محلل كل 60 ثانية، تحكيم نظيف للمنفذ 53 (`IcsDnsEnabled=0`)، إزالة تلقائية لعناصر ACE المتبقية (`S-1-5-21-...`)، إغلاق LLMNR/NetBIOS/WPAD/SMBv1، وبيان تحقق SHA-256 + Authenticode. |

> [!IMPORTANT]
> **إصداران متوافقان لـ Snort IDS:** تُنشر نواة DNS + XDR هنا مع **76 قاعدة مدمجة**؛ كما يتوفر لـ **Snort IDS** مستودع مستقل ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) للتثبيتات المستقلة دون AdGuard/Tor. الدليل الكامل في [SNORT_WINDOWS_INTEGRATION.ar.md](SNORT_WINDOWS_INTEGRATION.ar.md).

### ⚠️ المخاطر المعروفة والقيود التشغيلية

1. **GoodbyeDPI (`WinDivert`) ومضادات الغش/EDR:** قد تتعارض بعض مضادات الغش على مستوى النواة (*Vanguard*، *EAC*، *BattlEye*) مع `WinDivert64.sys`؛ يمكنك إيقاف `GoodbyeDPI` دون فقدان حماية DNS عبر Tor أو Fortress XDR.
2. **كمون البداية الباردة عبر Tor:** تستغرق أول محاولة غير مخزنة مؤقتاً عبر 3 قفزات نحو `200–800 ms`؛ وتمتص الذاكرة المتفائلة بسعة 32 MB في RAM الطلبات المتكررة خلال **0 ms**.
3. **نطاقات المستوى الأعلى عالية الخطورة:** تُحظر `.zip` و`.mov` و`.country` وغيرها افتراضياً؛ أضف استثناءات محددة (`@@||ejemplo.zip^`) في AdGuard إذا احتجت إلى أي منها.

---

## 🔴 المستوى 4 — عميق: Fortress XDR المحلي v4.5.2 ونموذج STRIDE و5 مشاريع (`v3.1 → v5.0`)

### 🧬 منصة Fortress XDR المحلية (v4.5.2 — 100 % دون اتصال)

يحتوي المجلد [`fortress-xdr/`](fortress-xdr/README.txt) على الشيفرة المصدرية الكاملة لمحرك XDR المحلي دون أي اعتماد على السحابة (تُدرَّب نماذج `.onnx`/`.gguf` وقواعد بيانات SQLite أو تُنزَّل محلياً في `C:\FortressXDR\` ولا تُرفع أبداً إلى المستودع):

- **المحركات والمستشعرات الأصلية:** واجهة loopback `127.0.0.1:18443` (رمز Bearer بطول 256 بت)، و**4 محركات ONNX** (`dga_cnn`، `tunnel_lgbm`، `pe_lgbm`، `behavior_iforest`) مع تحقق SHA-256 صارم (`xdr_integrity.py`)، و**400 قاعدة Sigma**، و**YARA كسول** (مهلة 120 ثانية)، وقارئ **Sysmon الأصلي `wevtapi.dll`** (صفر عمليات فرعية لـ PowerShell)، و**JA4 بالبث المباشر** (`tshark`)، وكاشف **DNS Bypass** (Sysmon 3 مقابل 22 + ذاكرة `Dnscache`)، و**Memscan RWX HVCI**، و**الرسم البياني الزمني** المضاد للإنذارات الكاذبة.
- **نموذج LLM 8B عند الطلب ونتائج Red Team المُتحققة:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` مع توافق **محامي الشيطان**، وتنظيف العمليات اليتيمة، و**0 MiB VRAM في الخمول** (~15–85 MB RAM). مقاييس Red Team الحقيقية: **`0/520` إنذار كاذب**، و`98.64 %` DGA (`100 %` قاموسية)، و`100 %` لأنفاق DNS/التصيد/التجاوز، و`20/20` سلاسل قتل Kill Chains. يعمل بوضع **`DRY_RUN=1`** افتراضياً.

### 🗺️ 5 مشاريع متخصصة و28 مقترح RFC (`#6`–`#33`)

تنقسم خارطة طريق البحث المعمّق (`v3.1 → v5.0`) إلى **5 مشاريع موضوعية**، و**5 مراحل رئيسية (Milestones)**، و**28 مقترح RFC تقنياً**:

| المشروع | محور البحث المعمّق | مقترحات RFC |
| :--- | :--- | :---: |
| **1. الذكاء الاصطناعي المحلي وFortress XDR من الجيل القادم** | GNN GraphSAGE ONNX، و4 محولات QLoRA GGUF، والتدريب الخصومي + Conformal Prediction، والتعلم النشط + RAG المتجهي، وETW-TI/Sleep Mask، والاستجابة التلقائية القابلة للعكس | `#6`–`#11`, `#23`, `#32` |
| **2. خادم DNS والخصوصية والتشفير** | التوزيع متعدد DoH عبر HMAC، و**ODoH (RFC 9230)** عبر Tor، وتثبيت **SPKI + ما بعد الكم `X25519MLKEM768` (RFC 10024)**، ومنع إعادة الربط، وSMHNR + Event Log، والبوابة المقيدة، وECH، والتمويه v2 | `#12`–`#19` |
| **3. Snort IDS وSuricata JA4 وNIDS من الجيل القادم** | حزمة PCAP غير متصلة في CI، وخط أنابيب ثنائي الاتجاه Snort↔XDR↔AdGuard، ومحدّث ET Open عبر Tor، و**Snort 3 Win64 Npcap**، و**Suricata 7/8 + JA4 الأصلي + EVE JSON** | `#20`–`#24` |
| **4. نواة WFP وArti Rust ومكافحة الجنائيات وHyper-V** | قاطع WFP `default-deny`، و**Arti (Rust) + Vanguards + CGO**، والتوقيت المجهول NTS/`sdwdate` + NCSI سلبي + دون `hiberfil.sys`، وبوابة Hyper-V Whonix + الوضع النسياني في RAM فقط | `#25`–`#28` |
| **5. سلسلة التوريد وAllSigned وLinux/OpenWrt والجودة** | `NT SERVICE`، وPowerShell `AllSigned` (TPM) + بيان HMAC-DPAPI، وSBOM CycloneDX + ZIP قابل لإعادة الإنتاج + OpenSSF Scorecard ≥ 9.0، وFuzzing، ولوحة `127.0.0.1` + Prometheus، وLinux `systemd`/eBPF/VLAN | `#29`–`#33` |

لإنشاء وربط **المشاريع الـ 5** تلقائياً في تبويب **Projects** على GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

التفاصيل الكاملة في [docs/ROADMAP-5.0.0.ar.md](docs/ROADMAP-5.0.0.ar.md)، و[docs/THREAT-MODEL.ar.md](docs/THREAT-MODEL.ar.md)، و[مقترحات RFC](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 هيكل المستودع

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # المستوى 1: نقرة واحدة
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # قوالب AdGuard وTor وUnbound وSnort (76 قاعدة) وPSL و.env.example
├── scripts/                    # المثبّت، جسر DoH/Tor، AI DNS Sentinel (5 وحدات)، Watchdog، Failsafe، Snort، Linux nftables
├── fortress-xdr/               # محرك XDR المحلي v4.5.2 (14 وحدة Python، Sysmon XML، تدريب ONNX/QLoRA، Red Team، 20 اختباراً)
├── launchers/                  # مشغلات .vbs صامتة دون بحث غير آمن في PATH
├── extras/snort/               # أغلفة وقواعد متزامنة ومرشحات event_filter (threshold.append)
├── tests/                      # 140 اختبار guard + 11 ذكاء اصطناعي + 3 admin + عينات اختبار PowerShell
├── tools/                      # مدققات CI (i18n، الروابط، الإصدار، جودة Markdown، Mermaid، YAML، PSSA، sync-github-project)
├── docker/                     # حاويات Linux مُحصّنة (read_only، cap_drop ALL، حلقة محلية فقط)
├── docs/                       # التثبيت السهل، البنية، نموذج التهديدات STRIDE، خارطة v5.0، الحدود (12 لغة)
├── .github/                    # CI من 7 مهام، CodeQL v4 (JS + Python)، إصدارات SLSA، قوالب Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 الويكي الرسمي والتوثيق الكامل (12 لغة، بترتيب تصاعدي)

| المستوى | المستند في المستودع | الصفحة في الويكي | المحتوى |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.ar.md](docs/INSTALACION-FACIL.ar.md) | [دليل التثبيت بنقرة واحدة](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | تثبيت فائق السهولة خطوة بخطوة للمبتدئين |
| 🟢 1 | [docs/EDICIONES-WINDOWS.ar.md](docs/EDICIONES-WINDOWS.ar.md) | [حل مشكلة المنفذ 53 على Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | توافق Windows Home/Pro/Ent وتحكيم المنفذ 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.ar.md](docs/TROUBLESHOOTING.ar.md) | [دليل التشغيل والتعافي من الكوارث](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | التعافي، شبكات الجامعات/VPN، البوابات المقيدة والدعم اليومي |
| 🟡 2 | [docs/ANALYZER.ar.md](docs/ANALYZER.ar.md) | [تحصين المتصفحات والأنظمة](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | محلل كل دقيقة، ECH، تعطيل DoH وبروتوكولات LAN |
| 🟠 3 | [docs/ARCHITECTURE.ar.md](docs/ARCHITECTURE.ar.md) | [المعمارية وتدفق البيانات](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | طبولوجيا من 6 طبقات، ملفات DNS، XDR ومكافحة التلاعب |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.ar.md](SNORT_WINDOWS_INTEGRATION.ar.md) | [Snort IDS الأصلي على Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 قاعدة، Npcap + WinDivert، إشعارات `ntfy` عبر DPAPI/Tor والمدير |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.ar.md](docs/VERIFICACION-CERO-CONFIANZA.ar.md) | [حارس الذكاء الاصطناعي وحركة التمويه](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 إشارة لذكاء DNS، تمويه CSPRNG واختبارات تدميرية |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR المحلي والذكاء الاصطناعي](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX، نموذج LLM 8B، Sysmon `wevtapi.dll`، JA4، تجاوز DNS وMemscan |
| 🔴 4 | [docs/THREAT-MODEL.ar.md](docs/THREAT-MODEL.ar.md) | [التحقق بانعدام الثقة والتدقيق](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | مصفوفة STRIDE/LINDDUN، الأصول الحرجة والحدود الواقعية |
| 🔴 4 | [docs/ROADMAP-5.0.0.ar.md](docs/ROADMAP-5.0.0.ar.md) | [خارطة الطريق والبحث والمشاريع](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 مشاريع موضوعية، 28 مقترح RFC (`#6`–`#33`) و5 مراحل رئيسية |
| 🔴 4 | [docs/LIMITS.ar.md](docs/LIMITS.ar.md) | [المعايير واختبارات الأداء](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | حدود شفافة، 0 ms لذاكرة التخزين و0 MiB VRAM في الخمول |

---

## 💚 دعم المشروع والترخيص

مشروع مفتوح المصدر بنسبة 100 % بموجب [رخصة MIT](LICENSE). إذا وجدته مفيداً، يمكنك دعمه مباشرة عبر **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **المؤلف:** [@jpscalero](https://github.com/jpscalero)
- **السياسات:** [CHANGELOG.ar.md](CHANGELOG.ar.md) · [AUDITORIA.ar.md](AUDITORIA.ar.md) · [SECURITY.ar.md](SECURITY.ar.md) · [CONTRIBUTING.ar.md](CONTRIBUTING.ar.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
