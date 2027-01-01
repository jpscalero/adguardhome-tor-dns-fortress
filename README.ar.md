# 🛡️ حصن خصوصية DNS مع AdGuard Home + Tor ومنصة XDR المحلية

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **الإصدار الحالي: 3.0.0** — منصة موحدة لـ **خصوصية DNS، وتجاوز الرقابة، والذكاء الاصطناعي/XDR المحلي بنسبة 100%، ونظام كشف التسلل المحيطي NIDS** لنظام Windows 11/10 (مع ملف تعريف Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + Unbound العودي + GoodbyeDPI + **AI DNS Sentinel (18 إشارة + خط أساس + تغذية راجعة)** + **Fortress XDR المحلي v4.5.2 (4 نماذج ONNX + نموذج لغوي LLM 8B عند الطلب + Sysmon أصيل عبر `wevtapi.dll` + بث JA4 + كشف تجاوز DNS + فحص الذاكرة Memscan HVCI + مخطط سلسلة القتل Kill-Chain)** + **Snort IDS (76 قاعدة)** + Watchdog v3.1 ذاتي الإصلاح. يضم **174 اختبارًا مؤتمتًا** (`140` حارس + `11` ذكاء اصطناعي + `3` مشرف + `20` اختبار pytest لـ XDR) و**29/29 فحصًا حيًا**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.ar.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.ar.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![Snort IDS: 76 قاعدة محلية](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.ar.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **هل هذه زيارتك الأولى؟** اتبع **[دليل التثبيت السهل](docs/INSTALACION-FACIL.ar.md)** أو انقر نقرًا مزدوجًا على [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): يقوم المعالج بتنزيل AdGuard Home وTor Expert Bundle وGoodbyeDPI مع التحقق من بصمة SHA-256 وتوقيع Authenticode، وينشئ مستخدم لوحة التحكم دون كشف كلمات المرور في سطر الأوامر CLI، ويُشغّل الحصن بالكامل في خطوة واحدة.

> [!IMPORTANT]
> **إصداران متوافقان لـ Snort IDS:** تُنشر نواة DNS + XDR هنا؛ كما يتوفر لـ **Snort IDS** مستودع مستقل ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) لعمليات النشر المستقلة. في هذا المستودع يأتي Snort مدمجًا مع **76 قاعدة مُتحققة**، وإشعارات `ntfy` مشفرة بـ DPAPI عبر Tor، وارتباط مباشر مع **Fortress XDR**.

---

## 🏛️ البنية ذات 6 طبقات (v3.0.0)

> 📖 التصميم الرسمي وثوابت الإغلاق الآمن fail-closed وتدفقات البيانات الكاملة متاحة في [docs/ARCHITECTURE.ar.md](docs/ARCHITECTURE.ar.md) وفي [الويكي الرسمي](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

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

---

## ✨ الركائز التقنية للإصدار v3.0.0

| الطبقة | المكونات | الضمانات المُتحققة |
| :--- | :--- | :--- |
| **🧅 مستوى DNS المُحصّن** | `AdGuardHome`، `doh-tor-bridge.js`، `tor.exe`، `unbound.exe` | 4 ملفات تعريف (`tor`، `privacy`، `speed`، `censorship`)، حشو *EDNS0 Padding* بحجم 128 بايت (RFC 8467)، تدوير دوائر `IsolateSOCKSAuth`، مصادقة `CookieAuthentication 1`، وحظر WFP لمنافذ DoT `853/TCP` وDoQ `853/UDP` وmDNS `5353` وعناوين IP لخوادم DoH العامة على المنفذ `443`. |
| **🤖 حارس AI DNS Sentinel** | `ai_dns_guard.js`، `ai_dns_features.js`، `ai_dns_baseline.js`، `ai_dns_feedback.js`، `ai_dns_llm.js` | 18 إشارة محلية (DGA، التصيد/الحروف المتشابهة، أنفاق TXT/NXDOMAIN، Fast-Flux، الاتصالات الدورية)، ذاكرة تخزين مؤقت ببصمة HMAC مُملّحة، احترام القائمة البيضاء أثناء الفرز، تنقيح صارم خارج `AI_MODE=full`، وحجر ذري قابل للتراجع. |
| **🧬 منصة Fortress XDR المحلية v4.5.2** | `fortress-xdr/src/*.py`، `sysmon-fortress.xml` | واجهة loopback على `127.0.0.1:18443` برمز Bearer بطول 256 بت، **4 محركات ONNX**، **400 قاعدة Sigma**، **محرك YARA كسول** (مهلة 120 ثانية)، قارئ **Sysmon أصيل عبر `wevtapi.dll`** (صفر عمليات فرعية لـ PowerShell)، **بث JA4** (`tshark`)، كاشف **تجاوز DNS** (Sysmon 3 مقابل 22 + ذاكرة `Dnscache`)، **فحص الذاكرة Memscan RWX** المتوافق مع HVCI، **مخطط زمني** مقاوم للإنذارات الكاذبة، و**نموذج LLM 8B عند الطلب** بتوافق **محامي الشيطان** وتنظيف تلقائي للعمليات اليتيمة مع **0 MiB VRAM في الخمول**. |
| **🔎 نظام Snort IDS المحيطي** | `config/local.rules`، `setup-snort.ps1`، `snort-notify.ps1`، `snort-manager.ps1` | **76 قاعدة ASCII محلية** مُتحققة عبر `snort -T` (تجاوز DoH عبر TCP/UDP/SNI، أنفاق DNS، تسريب `.onion`، خوادم C2 مثل Cobalt Strike/Sliver/IRC، الحركة الجانبية WinRM/WMI/SMB/Kerberos، أدوات LOLBins مثل CertUtil/BITS/HTA/DLL/MSI، فحوصات Nmap، هجمات SSH/RDP، وWPAD)، وملف `threshold.conf` لكبت الضوضاء، وقوائم ACL حسب النطاقات، وتنبيهات `ntfy` محمية بـ DPAPI عبر Tor بوضع fail-closed. |
| **🐕 الإصلاح الذاتي والتحصين** | `watchdog.ps1`، `failsafe-dns.ps1`، `fortress-analyzer.ps1`، `protect-fortress.ps1`، `repair-system.ps1` | Watchdog v3.1 متعدد المراحل، حماية failsafe بوضع fail-closed افتراضيًا، محلل يعمل كل 60 ثانية، تحكيم آمن للمنفذ 53 (`IcsDnsEnabled=0`)، إزالة تلقائية لإدخالات ACE المتبقية (`S-1-5-21-...`)، تعطيل LLMNR/NetBIOS/WPAD/SMBv1، بيان تحقق SHA-256 + Authenticode، وملفات تحصين حسب إصدار Windows. |
| **🔬 الجودة وCI وسلسلة التوريد** | `.github/workflows/*.yml`، `tests/`، `tools/` | **174 اختبارًا مؤتمتًا**، خط CI بنتيجة 7/7 (Windows PS 5.1 + Ubuntu Node + التحقق من الإعدادات + أرشيف الإصدار + فحص `gitleaks` للسجل الكامل + التوثيق بـ 12 لغة/Mermaid/الروابط)، و**CodeQL v4 (JavaScript + Python)**، وإصدارات موثّقة عبر **SLSA Build Provenance**. |

---

## 🚀 النشر السريع (Windows 11 / 10)

### الخيار أ — التثبيت التلقائي بنقرة مزدوجة واحدة (موصى به)

1. نزّل الحزمة المُتحققة من صفحة [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (أو عبر `git clone`).
2. فك الضغط وانقر نقرًا مزدوجًا على [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. يُنزّل المعالج المكونات مع التحقق من **SHA-256 + Authenticode**، ويُعدّ AdGuard Home عبر واجهة API دون كشف كلمات المرور في CLI (يُنشأ الملف `PANEL-CREDENCIALES.txt` بقائمة ACL مقيدة منذ لحظة إنشائه)، وينشر الحصن ثم يسألك إن كنت ترغب في دمج Snort IDS.

### الخيار ب — النشر المتقدم عبر PowerShell (بصلاحيات المسؤول)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. حصن DNS (الملفات المتاحة: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (اختياري) محلل DNS العودي المستقل Unbound (ملف privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (اختياري) نظام Snort IDS السلبي (76 قاعدة + إشعارات ntfy محمية بـ DPAPI عبر Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (اختياري) منصة Fortress XDR المحلية (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> لنظام Linux (حاويات Docker مُحصّنة بوضع `read_only` + قواعد `nftables` لمنع تسريب IPv4/IPv6): راجع [docs/LINUX.ar.md](docs/LINUX.ar.md).

---

## 🧬 منصة Fortress XDR المحلية (v4.5.2)

يحتوي المجلد [`fortress-xdr/`](fortress-xdr/README.txt) على الشيفرة المصدرية الكاملة لمحرك XDR المحلي دون أي اعتماد على السحابة (تُدرَّب النماذج الثنائية `.onnx`/`.gguf` وقواعد بيانات SQLite أو تُنزَّل محليًا داخل `C:\FortressXDR\` عبر سكربتات `fortress-xdr/training/` و`xdr_intel_updater.py`، ولا تُرفع مطلقًا إلى المستودع):

- **زمن الاستجابة واستهلاك الموارد المُتحققان في الإنتاج:** يستهلك الخادم الخلفي نحو 15–85 MB من الذاكرة RAM في وضع الخمول، ويستغرق استدلال ONNX أقل من 10 ms على المعالج CPU، مع **0 MiB VRAM في الخمول** (لا يُحمَّل النموذج اللغوي `Foundation-Sec-8B` إلا عند الطلب حين يتجاوز الحدث عتبة `LLM_MIN_CPU_SCORE` أو يُطلق سلسلة قتل Kill Chain، ثم يُفرَّغ تلقائيًا بعد 60 ثانية من الخمول مع تنظيف العمليات اليتيمة).
- **نتائج اختبار الفريق الأحمر Red Team (مع LLM حقيقي):** `0/520` إنذارات كاذبة، نسبة كشف `98.64%` لنطاقات DGA (`100%` للقاموسية)، و`100%` لأنفاق DNS، و`100%` للتصيد، و`100%` لتجاوز DNS، و`20/20` لسلاسل القتل Kill Chains، و`20/20` لتوافق محامي الشيطان.
- **الوضع الآمن افتراضيًا (`DRY_RUN=1`):** يُدقّق ويربط الأحداث ويُنشئ التنبيهات والحوادث دون إيقاف العمليات الحرجة أو قطع اتصال DNS.
- **التحقق الصارم من السلامة fail-closed:** يتحقق `xdr_integrity.py` من بصمة SHA-256 لكل نموذج `.onnx` و`.gguf` مقابل البيان قبل تحميله.

---

## 🔎 نظام Snort 2.9.20 Win64 IDS (76 قاعدة محلية)

تكامل سلبي عبر **Npcap** يتعايش بسلاسة مع `WinDivert` (GoodbyeDPI) دون المساس بالمنفذ `53`. في الإصدار `v3.0.0` توسّعت مجموعة قواعد [`config/local.rules`](config/local.rules) من **56 إلى 76 قاعدة مُتحققة** عبر `snort -T`:

- **منع تسريب DNS/DoT/DoQ/DoH (`1000050`–`1000051`، `1000080`، `1000113`–`1000120`):** يكشف تسريبات UDP/TCP `:53`، وDoT `:853/TCP`، وDoQ `:853/UDP`، واتصالات **DoH المباشرة عبر TCP/UDP `443`** نحو Cloudflare/Google/Quad9/OpenDNS، وترويسات SNI لـ DoH العام، واستعلامات DNS الضخمة عبر UDP (`dsize:>200`، الأنفاق)، وتسريب `.onion` خارج Tor.
- **خوادم C2 والأبواب الخلفية والحركة الجانبية (`1000020`–`1000040`، `1000090`–`1000104`، `1000121`–`1000127`):** مسح Nmap (SYN/FIN/XMAS/NULL/Payload)، هجمات القوة الغاشمة على SSH/RDP/SMB، منافذ C2 الكلاسيكية والحديثة (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`)، قنوات IRC C2 (`NICK/JOIN/PRIVMSG`)، وبروتوكولات WinRM (`5985/5986`) وWMI/RPC (`135`) وKerberos/LDAP (`88/389/636`).
- **أدوات LOLBins والتنزيلات الخطرة واكتشاف LAN (`1000060`–`1000072`، `1000105`–`1000112`، `1000128`–`1000133`):** بروتوكولات mDNS/LLMNR/NBT-NS، هجمات WPAD (`/wpad.dat`)، وكلاء المستخدم `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`، تنزيلات HTTP لملفات `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs`، واندفاعات NTP (`:123`).

التفاصيل الكاملة والمدير التفاعلي (`GESTOR_SNORT.cmd`) والتحقق (`COMPROBAR_SNORT.cmd`) والإزالة العكسية (`revert_snort.ps1`) موضّحة في [SNORT_WINDOWS_INTEGRATION.ar.md](SNORT_WINDOWS_INTEGRATION.ar.md).

---

## 🪟 التوافق حسب إصدار Windows والشبكة

| الإصدار | الملف المُطبَّق | التغطية التلقائية |
| :--- | :--- | :--- |
| **Home** | أساسي | نواة DNS/Tor/Unbound/جدار الحماية/failsafe/watchdog/المحلل |
| **Pro** | متقدم | كل ما في Home + تسجيل جدار الحماية وDNS Client، تدقيق Defender (ASR/NP/CFA)، App Control، BitLocker، وHyper-V/Sandbox |
| **Education** | تعليمي | كل ما في Pro + AppLocker وCredential Guard وApplication Guard (للقراءة فقط) |
| **Enterprise** | مؤسسي | كل ما في Education + التقرير الموحّد `edition-hardening.report.json` |

يعمل على **Ethernet وWi-Fi والمحولات الافتراضية**: تضبط جميع المحولات غير الحلقية المزوّدة بـ IP خادم IPv4 على `127.0.0.1` (و`::1` عند تفعيل مكدس IPv6). راجع [docs/EDICIONES-WINDOWS.ar.md](docs/EDICIONES-WINDOWS.ar.md) و[docs/DNS-ALL-INTERFACES-2026-11-28.ar.md](docs/DNS-ALL-INTERFACES-2026-11-28.ar.md).

---

## 🧪 التحقق والتشخيص وحزمة الاختبارات

```powershell
# تشخيص حي شامل (29 فحصًا، مع رفع صلاحيات UAC تلقائيًا)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# تشخيص Snort IDS والمدير ذو 12 خيارًا
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# المحلل الفوري (دورة يدوية واحدة)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# حزم الاختبارات المؤتمتة للمستودع (174 اختبارًا)
npm test                   # 140 اختبارًا للنواة وجسر DoH وwatchdog والتراجعات
npm run test:ai            # 11 اختبارًا لذكاء DNS (الميزات، خط الأساس، التغذية الراجعة، الحارس)
npm run test:admin         # 3 اختبارات مرفوعة الصلاحية لقوائم ACL والصحة على Windows
npm run test:xdr           # 20 اختبار pytest لمنصة Fortress XDR v4.5.2
npm run lint:ps            # 71 سكربت .ps1 ببناء سليم وترميز UTF-8 مع BOM
npm run validate:config    # ثوابت YAML + الخصوصية + منع التسريب
```

تتوفر الاختبارات السلبية المستقلة (*انعدام الثقة Zero-Trust* ضد `8.8.8.8`/`853` و`dnssec-failed.org` ومخرج Tor الحقيقي و`alert.ids` وسلامة SHA-256) في [docs/VERIFICACION-CERO-CONFIANZA.ar.md](docs/VERIFICACION-CERO-CONFIANZA.ar.md).

---

## 🔒 خصوصية الحارس: `AI_MODE`

| الوضع | ما يغادر الجهاز | المحرك الأساسي | الاستخدام الموصى به |
| :--- | :--- | :--- | :--- |
| `off` | **لا شيء** | استدلالات محلية + 18 ميزة | خصوصية مطلقة دون XDR |
| `local` | **لا شيء** (`127.0.0.1:18443` / `11434`) | **Fortress XDR المحلي (4 ONNX + LLM 8B)** | **أقصى حماية + صفر اعتماد سحابي** |
| `aggregate` *(افتراضي)* | بصمة HMAC مُملّحة + مقاييس إحصائية فقط | استدلالات + XDR المحلي إن كان مفعّلًا | استخدام يومي متوازن |
| `full` | النطاق الكامل (عبر Tor عند `AI_USE_TOR=1`) | تحليل معمّق أثناء التصحيح | للاختبارات الخاضعة للرقابة فقط |

---

## 🗺️ خارطة الطريق الرئيسية والبحث المعمّق (`v3.1 → v5.0`)

تنظَّم أبحاث تطوير المشروع ضمن **5 معالم رئيسية (Milestones)** و**28 تذكرة RFC تقنية (`#6`–`#33`)** على GitHub عبر 6 محاور:

- **الذكاء الاصطناعي وFortress XDR (`area:ai-xdr`، `#6`–`#11`):** شبكة عصبية بيانية GNN GraphSAGE ONNX فوق المخطط الزمني، و4 محولات QLoRA GGUF موقّعة، والتدريب التنافسي + التنبؤ المطابق Conformal Prediction، والتعلم النشط + استرجاع RAG متجهي محلي، وكشف متقدم لحقن الذاكرة (Sleep Mask / NTDLL)، واستجابة تلقائية تدريجية قابلة للعكس.
- **خادم DNS والتشفير (`area:dns-privacy`، `#12`–`#19`):** توزيع HMAC متعدد خوادم DoH عبر دوائر Tor منفصلة، و**ODoH (RFC 9230)** فوق Tor، وتثبيت **SPKI + تفاوض TLS ما بعد الكم `X25519MLKEM768` (RFC 10024)**، ومنع إعادة ربط DNS في جسر DoH، وإغلاق SMHNR + مراقبة سجل الأحداث 4946–4948، ووضع بوابة الدخول Captive Portal مع إغلاق تلقائي صارم، وECH من طرف إلى طرف، وجيل ثانٍ من حركة DNS التمويهية.
- **Snort IDS والجيل القادم من NIDS (`area:snort-ids`، `#20`–`#24`):** حزمة PCAP غير متصلة لاختبار 76+ قاعدة، و**Snort 3 Win64 Npcap**، و**Suricata 7/8 (Linux/بوابة) مع JA4 أصيل + EVE JSON → XDR**، والربط ثنائي الاتجاه Snort ↔ XDR ↔ AdGuard، ومُحدّث قواعد المجتمع عبر Tor مع تحقق `snort -T` بوضع fail-closed.
- **النواة ومكافحة الأدلة الجنائية والعزل (`area:kernel-hardening`، `#25`–`#28`):** مفتاح قطع WFP بنمط `default-deny`، ومحرك **Arti (Rust) + Vanguards + CGO**، ومزامنة الوقت المجهولة NTS/`sdwdate` + NCSI السلبي + تعطيل `hiberfil.sys`، وبوابة Hyper-V بنمط Whonix + ملف تعريف RAM-Only بلا أثر دائم.
- **سلسلة التوريد وقابلية الرصد (`area:supply-chain` / `area:observability`، `#29`–`#33`):** حسابات `NT SERVICE` الافتراضية، وتوقيع `AllSigned` لـ PowerShell + بيان HMAC-DPAPI، وبيان SBOM CycloneDX + بناء قابل للاستنساخ + OpenSSF Scorecard ≥ 9.0، واختبارات التعمية المستمرة Fuzzing لـ DNS/SOCKS5/XDR، ولوحة ويب محلية على `127.0.0.1` + Prometheus، وتكافؤ كامل لنظام Linux عبر `systemd` + eBPF + OpenWrt VLAN.

راجع التفاصيل الكاملة في [docs/ROADMAP-5.0.0.ar.md](docs/ROADMAP-5.0.0.ar.md) وتذاكر [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) وصفحة الويكي [خارطة الطريق والبحث والمشاريع](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). لمزامنة لوحة GitHub Projects v2 مع التذاكر الـ 28 بعد تفويض `gh auth refresh -s project,read:project` استخدم `tools/sync-github-project.ps1`.

---

## ⚠️ المخاطر المعروفة والقيود التشغيلية

1. **تعارض GoodbyeDPI (`WinDivert`) مع مضادات الغش/EDR:** قد تتعارض بعض مضادات الغش على مستوى النواة (*Vanguard*، *EAC*، *BattlEye*) مع `WinDivert64.sys`؛ يمكنك إيقاف `GoodbyeDPI` دون فقدان حماية DNS عبر Tor أو Fortress XDR.
2. **كمون البداية الباردة عبر Tor:** تستغرق أول محاولة غير مخزنة مؤقتًا عبر 3 قفزات نحو `200–800 ms`؛ وتمتص الذاكرة المتفائلة بسعة 32 MB في RAM الطلبات المتكررة خلال **0 ms**.
3. **نطاقات المستوى الأعلى عالية الخطورة (TLDs):** تُحظر `.zip` و`.mov` و`.country` وغيرها افتراضيًا؛ أضف استثناءات محددة (`@@||ejemplo.zip^`) عند الحاجة.
4. **شبكات الجامعات وبوابات الدخول وشبكات VPN:** راجع [docs/TROUBLESHOOTING.ar.md](docs/TROUBLESHOOTING.ar.md) وخريطة الحدود الواقعية في [docs/LIMITS.ar.md](docs/LIMITS.ar.md).

---

## 📁 هيكل المستودع

```text
adguardhome-tor-dns-fortress/
├── config/                     # قوالب AdGuard وTor وUnbound وSnort (76 قاعدة) وPSL و.env.example
├── scripts/                    # المثبّت، جسر DoH/Tor، AI DNS Sentinel (5 وحدات)، Watchdog، Failsafe، Snort، Linux nftables
├── fortress-xdr/               # محرك XDR المحلي v4.5.2 (14 وحدة Python، Sysmon XML، تدريب ONNX/QLoRA، Red Team، 20 اختبارًا)
├── launchers/                  # مشغلات .vbs صامتة دون بحث غير آمن في PATH
├── extras/snort/               # أغلفة وقواعد متزامنة ومرشحات event_filter (threshold.append)
├── tests/                      # 140 اختبار guard + 11 ذكاء اصطناعي + 3 admin + عينات اختبار PowerShell
├── tools/                      # مدققات CI (i18n، الروابط، الإصدار، جودة Markdown، Mermaid، YAML، PSSA، sync-github-project)
├── docker/                     # حاويات Linux مُحصّنة (read_only، cap_drop ALL، حلقة محلية فقط)
├── docs/                       # البنية، نموذج التهديدات STRIDE، خارطة طريق v5.0، الحدود، والأدلة (12 لغة)
├── .github/                    # CI من 7 وظائف، CodeQL v4 (JS + Python)، إصدارات SLSA، قوالب Issue/PR/RFC
├── INSTALAR-TODO.cmd           # نشر بنقرة واحدة مُتحقق عبر SHA-256 وAuthenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 الويكي الرسمي والتوثيق (12 لغة)

يتوفر التوثيق الموسوعي الكامل والمحدّث للإصدار **v3.0.0** في **[الويكي الرسمي على GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| المستند في المستودع | الصفحة في الويكي | المحتوى |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.ar.md](docs/INSTALACION-FACIL.ar.md) | [دليل التثبيت بنقرة واحدة](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | نشر خطوة بخطوة للمبتدئين والمتقدمين |
| [docs/ARCHITECTURE.ar.md](docs/ARCHITECTURE.ar.md) | [البنية وتدفق البيانات](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | طبولوجيا من 6 طبقات، ملفات DNS، وXDR ومكافحة التلاعب |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Fortress XDR المحلي والذكاء الاصطناعي](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX، نموذج LLM 8B، Sysmon الأصيل، بث JA4، تجاوز DNS وMemscan |
| [SNORT_WINDOWS_INTEGRATION.ar.md](SNORT_WINDOWS_INTEGRATION.ar.md) | [Snort IDS الأصيل على Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 قاعدة، Npcap + WinDivert، إشعارات `ntfy` عبر DPAPI/Tor والمدير |
| [docs/THREAT-MODEL.ar.md](docs/THREAT-MODEL.ar.md) | [التحقق بانعدام الثقة والتدقيق](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | مصفوفة STRIDE/LINDDUN والأصول والاختبارات التدميرية |
| [docs/ROADMAP-5.0.0.ar.md](docs/ROADMAP-5.0.0.ar.md) | [خارطة الطريق والبحث والمشاريع](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 تذكرة RFC (`#6`–`#33`) و5 معالم (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.ar.md](docs/TROUBLESHOOTING.ar.md) | [دليل التشغيل والتعافي من الكوارث](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | التعافي والجامعات/VPN والتشخيص الجنائي |
| [docs/LIMITS.ar.md](docs/LIMITS.ar.md) | [المعايير والأداء](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | ما يُحمى وما يقع خارج النطاق والقياسات الفعلية |
| [docs/ANALYZER.ar.md](docs/ANALYZER.ar.md) | [حارس الذكاء الاصطناعي وحركة التمويه](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | محلل الدقيقة، إنتروبيا DGA، خط الأساس والتمويه |
| [docs/WINDOWS_PORT_53_FIX.ar.md](docs/WINDOWS_PORT_53_FIX.ar.md) | [حل تعارض المنفذ 53 في Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | تحييد عكسي لخدمة `SharedAccess` / ICS |

---

## 🆘 عند حدوث أي خلل

1. **انقطاع الإنترنت بعد تغيير:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **مراجعة الحالة والإصلاحات التلقائية:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **التحقق من صحة XDR المحلي:** استعلم عبر `GET http://127.0.0.1:18443/v1/health` باستخدام رمز Bearer من `C:\FortressXDR\config\api.token`.
4. **التراجع الكامل:** `scripts\uninstall_fortress.ps1` (يحتفظ بالبيانات ما لم يُمرَّر `-RemoveData`) و`revert_snort.ps1` لإزالة Snort.

---

## 💚 دعم المشروع والترخيص

مشروع مفتوح المصدر بنسبة 100% بموجب [رخصة MIT](LICENSE). إذا وجدته مفيدًا يمكنك دعمه مباشرة عبر **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **المؤلف:** [@jpscalero](https://github.com/jpscalero)
- **السياسات والوثائق:** [CHANGELOG.ar.md](CHANGELOG.ar.md) · [AUDITORIA.ar.md](AUDITORIA.ar.md) · [SECURITY.ar.md](SECURITY.ar.md) · [CONTRIBUTING.ar.md](CONTRIBUTING.ar.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
