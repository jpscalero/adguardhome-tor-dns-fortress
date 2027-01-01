# 🏛️ بنية الأمان والخصوصية ومنصة XDR متعددة الطبقات (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## مخطط البنية وتدفق البيانات (6 طبقات)

```mermaid
flowchart TD
    subgraph Host ["💻 مضيف Windows 11 / 10 المحلي"]
        Apps["🌐 المتصفحات + التطبيقات<br/>(تعطيل DoH المدمج وWebRTC)"]
        Decoy["🎲 حركة DNS التمويهية (decoy_dns.js)<br/>CSPRNG + تشتيت زمني ديناميكي"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB ذاكرة RAM · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 دفاع الذكاء الاصطناعي + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 إشارة · خط أساس · تغذية HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 نماذج ONNX · 400 قاعدة Sigma · YARA كسول · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ تجاوز DNS (3 مقابل 22) + فحص Memscan RWX"]
            Graph["🕸️ مخطط زمني 900s + نموذج LLM 8B<br/>Foundation-Sec-8B + محامي الشيطان"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 الإشراف ونظام NIDS"]
            Watchdog["🐕 Watchdog v3.1 + حماية Failsafe Fail-Closed<br/>+ محلل كل دقيقة + حارس كل 10 دقائق"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 قاعدة)<br/>تجاوز DoH · الأنفاق · C2 · الحركة الجانبية · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|مراقبة وإصلاح ذاتي| AGH
        Watchdog -.->|مراقبة وإصلاح ذاتي| Snort
    end

    subgraph Anon ["🧅 إخفاء الهوية ومقاومة DPI"]
        Bridge["🔌 جسر DoH/Tor (127.0.0.1:5336)<br/>حشو EDNS0 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Unbound العودي (127.0.0.1:5335)<br/>ملف privacy · منع إعادة الربط"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>تجزئة TCP · تشويش SNI"]
    end

    subgraph Net ["🌍 الشبكة الخارجية"]
        Upstreams["🔒 Quad9 + Cloudflare DoH عبر Tor<br/>أو خوادم الجذر DNSSEC"]
        Onion["🧅 شبكة .onion"]
    end

    AGH -->|ملف tor| Bridge
    AGH -->|ملف privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|تنبيهات DPAPI عبر Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## المبادئ الأساسية للتصميم

### 1. سياسة عدم التسريب Zero-Leak والإغلاق الآمن Fail-Closed
- **تعطيل EDNS Client Subnet (ECS)** وتفعيل `Refuse ANY` لمنع تضخيم الهجمات وكشف الشبكة الفرعية.
- **تحكيم نظيف للمنفذ `53`:** يُعطّل `IcsDnsEnabled=0` استحواذ خدمة `SharedAccess` دون التلاعب بملفات DLL الموقّعة من Windows.
- **حظر محيطي عبر WFP:** إغلاق الاتصالات الصادرة على UDP/TCP `53` وDoT `853/TCP` وDoQ `853/UDP` وmDNS `5353` وعناوين IP لخوادم DoH العامة المعروفة على المنفذ `443`. يعمل `failsafe-dns.ps1` بوضع *fail-closed* افتراضيًا (لا يُفعَّل `FAILSAFE_ALLOW_FAILOPEN=1` إلا إذا اختار المشغّل صراحةً مسار طوارئ مفتوحًا).

### 2. إخفاء الهوية متعدد القفزات وملفات DNS القابلة للتبديل
- **ملف `tor` (افتراضي):** `التطبيق -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> Quad9 الأساسي / Cloudflare الاحتياطي`. يتحقق الجسر من TLS، ويحذف `User-Agent`، ويضيف حشو *EDNS0 Padding* وفق RFC 8467 بكتل 128 بايت، ويدوّر الدوائر وفق RFC 1929 (`IsolateSOCKSAuth`) مع تهدئة تفاعلية. تُوجَّه استعلامات `.onion` مباشرة إلى `127.0.0.1:5350`.
- **ملف `privacy` (Unbound العودي):** `التطبيق -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> جذر DNS -> نطاق TLD -> الخادم الموثوق`. يتحقق من DNSSEC محليًا، ويطبّق *QNAME Minimisation*، ويحجب عناوين IP الخاصة (`private-address:` ضد إعادة الربط)، ويزيل أي محلل وسيط لطرف ثالث.
- **تبديل ذري آمن:** يعيد `scripts/apply-dns-profile.ps1` كتابة كتلة `FORTRESS-UPSTREAM` فقط، ويتحقق عبر `AdGuardHome.exe --check-config`، ويتراجع تلقائيًا عند أي فشل.

### 3. تجاوز DPI وخصوصية المتصفح
- يقوم **GoodbyeDPI (`WinDivert64.sys`)** بتجزئة مصافحة TLS الأولية وتشويش SNI أمام جدران حماية مزودي الخدمة أو الدول دون التعارض مع تعريف Npcap الخاص بـ Snort.
- يُعطّل **`harden-browser-privacy.ps1`** بروتوكول DoH المدمج في Chrome وEdge وBrave وFirefox عبر سياسات النظام، ويعزل ملفات تعريف الارتباط، ويوقف تسريبات WebRTC المباشرة.
- يُعطّل **`harden-network-protocols.ps1`** بروتوكولات LLMNR وNetBIOS عبر TCP/IP وWPAD وSMBv1 (قابل للعكس عبر `-Undo`).

---

## طبقة الذكاء الاصطناعي لـ DNS ومنصة Fortress XDR المحلية (v4.5.2)

### 1. حارس AI DNS Sentinel (`scripts/ai_dns_*.js`)
- يستخرج **`ai_dns_features.js`** 18 إشارة محلية لكل نطاق ونوع استعلام (`TXT`/`NULL`/`ANY`) ونسبة `NXDOMAIN` والردود: إنتروبيا شانون، DGA القاموسي، التصيد/الحروف المتشابهة IDN، أنفاق DNS، تقنية Fast-Flux، والاتصالات الدورية.
- يحتفظ **`ai_dns_baseline.js` و`ai_dns_feedback.js`** بخطوط أساس محلية للسلوك الطبيعي وقائمة بيضاء قابلة للتدقيق تُحترم قبل التصعيد إلى XDR.
- يرسل **`ai_dns_guard.js`** طلبات `POST http://127.0.0.1:18443/v1/analyze/dns` برمز Bearer بطول 256 بت، ويُنقّح النطاقات خارج وضع `AI_MODE=full`، ويحفظ ذاكرة التخزين المؤقت للنطاقات المُقيَّمة حصريًا كبصمات HMAC بملح محلي.

### 2. منصة Fortress XDR المحلية (`fortress-xdr/src/`)
- **محركات سريعة على CPU (`xdr_engines.py`):** 4 نماذج ONNX (`dga_cnn`، `tunnel_lgbm`، `pe_lgbm`، `behavior_iforest`) مع تحقق إلزامي لبصمة SHA-256 (`xdr_integrity.py`)، و400 قاعدة Sigma بتقييم OR/`|all`/`filter`، ومحرك YARA كسول يُحرّر الذاكرة بعد 120 ثانية من عدم الاستخدام.
- **مستشعرات أصلية حية:**
  - `xdr_sysmon.py`: قراءة تزايدية أصلية عبر `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) لأحداث Sysmon (المعرفات 1، 3، 8، 10، 11، 12–14، 22) وPowerShell 4104 وSecurity وSystem دون أي عمليات فرعية لـ PowerShell.
  - `xdr_ja4.py`: مستشعر بث متواصل لحزم TLS ClientHello (`tshark -l -n -Q`) يغذي المخطط ويكشف البصمات الخبيثة أو الاتصالات بلا SNI.
  - `xdr_dns_bypass.py`: يربط Sysmon ID 3 (الشبكة) مع Sysmon ID 22 (DNS) وذاكرة المضيف `Dnscache` ضمن نافذة 300 ثانية (وإزالة تكرار 60 ثانية) لكشف الاتصالات المباشرة بعناوين IP عامة دون استعلام DNS مسبق.
  - `xdr_memscan.py`: فحص سلبي للقراءة فقط (`VirtualQueryEx`) متوافق مع HVCI/VBS للبحث عن مناطق ذاكرة خاصة بصلاحيات RWX/YARA داخل العمليات غير المعتمدة على JIT.
- **الربط والتوافق عبر LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** مخطط موجّه زمني مدته 900 ثانية مع إزالة تكرار مقاومة للإنذارات الكاذبة؛ وفقط عند التهديدات عالية الدلالة يُشغَّل `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`) عند الطلب، ويُقابَل المحلل المتخصص بـ **محامي الشيطان**، وتُنظَّف العمليات اليتيمة تلقائيًا عند الإقلاع، وتُفرَّغ بطاقة GPU إلى **0 MiB VRAM** بعد 60 ثانية من الخمول.

---

## نظام كشف التسلل الشبكي السلبي (Snort 2.9.20 Win64 — 76 قاعدة)

- **التقاط غير تدخلي (`scripts/setup-snort.ps1`):** يستمع Snort بوضع سلبي على بطاقة الشبكة الفعلية عبر **Npcap** (`AdminOnly=1`، `checksum_mode: none`) بالتعايش مع `WinDivert`.
- **التغطية (`config/local.rules`، 76 قاعدة `SID 1000001`–`1000133`):** النطاقات المراقَبة HTTP/DNS/SNI، حزم ICMP، مسح Nmap (SYN/FIN/XMAS/NULL/Payload)، القوة الغاشمة على SSH/RDP/SMB، تسريبات DNS `:53` وDoT `:853/TCP` وDoQ `:853/UDP`، **اتصالات DoH المباشرة عبر TCP/UDP `443` وSNI**، استعلامات DNS الضخمة (الأنفاق)، تسريب `.onion`، منافذ C2 الحديثة (Cobalt Strike/Sliver/IRC)، الحركة الجانبية (WinRM/WMI/Kerberos/LDAP)، أدوات LOLBins (`CertUtil`، `BITS`، `HTA`/`VBS`، `.dll`/`.msi`)، واكتشاف الشبكة المحلية (mDNS/LLMNR/NBT-NS/WPAD).
- **إشعارات fail-closed والتغذية نحو XDR:** يعمل `snort-notify.ps1` بحساب `LOCAL SERVICE` (`S-1-5-19`)، ويقرأ بيانات الاعتماد المشفرة بـ DPAPI (`C:\Snort\etc\notify.env`)، ويُنقّح عناوين IP الداخلية، ويرسل عبر Tor SOCKS5 دون أي تراجع صامت؛ وبالتوازي يلتهم `xdr_snort.py` ملف `alert.ids` نحو مخطط Fortress XDR.

---

## طبقة مكافحة التلاعب والإصلاح الذاتي

| الضابط | السكربت | الآلية المُتحققة |
| :--- | :--- | :--- |
| **قوائم ACL صارمة مع تنظيف SIDs** | `protect-fortress.ps1`، `repair-system.ps1`، `fortress-health.ps1` | تعطيل التوريث (`icacls /inheritance:r`)، وأدنى صلاحيات حسب النطاقات، وإزالة إدخالات ACE الصريحة المتبقية (`S-1-5-21-...`). |
| **أقفال عامة بلا `Users`** | `fortress-health.ps1` | كائنات mutex منفصلة `Global\FortressStateLock` و`Global\FortressAnalyzer` و`Global\FortressSnortService` بقائمة DACL حصرية لـ `SYSTEM`/`Administrators`. |
| **إشراف متعدد المستويات** | `watchdog.ps1`، `fortress-analyzer.ps1`، `watchdog-guard.ps1` | Watchdog v3.1 متدرج (120 ثانية بعد NEWNYM، مهلة Tor 75 ثانية)، محلل كل 60 ثانية، حارس كل 10 دقائق، واستعادة تلقائية عبر `sc failure`. |
| **سلامة SHA-256 + Authenticode** | `integrity-check.ps1`، `xdr_integrity.py` | بيان قابل للتحقق للسكربتات والملفات التنفيذية (`AdGuardHome.exe`، `tor.exe`، `unbound.exe`، `snort.exe`) إضافة إلى نماذج ONNX/GGUF. |
| **جدار الحماية الوارد وLinux `nftables`** | `protect-fortress.ps1`، `nftables-fortress.sh` | إغلاق المنافذ الداخلية (`3000`، `5335`، `5336`، `5350`، `9050`، `9051`، `18443`) أمام الخارج؛ وجدول `inet fortress` ذري يحظر DoH عبر IPv4/IPv6 في Linux. |
