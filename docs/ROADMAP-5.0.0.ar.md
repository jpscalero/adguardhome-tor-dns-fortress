# 🗺️ خارطة الطريق الرئيسية والبحث المعمّق: حصن DNS + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **المبدأ التوجيهي:** لا يتقدم أي إصدار لأسباب شكلية أو وعود فارغة. يُسلَّم كل معلم فقط عندما تحظى معايير إنجازه بتحقق مؤتمت في CI واختبارات تراجع وفحص حي فعلي (`scripts/test_fortress.ps1`)، دون تقديم ضمانات زائفة خارج حدود [docs/LIMITS.ar.md](LIMITS.ar.md).

## الحالة الحالية المُسلَّمة (`v3.0.0` استنادًا إلى التطور `2.2.10 → 2.3.0 → 3.0.0`)

استنادًا إلى الأساس المُحصّن الموروث من `2.2.10` و`2.3.0`، يرسّخ الإصدار **`v3.0.0`** بنية موحدة من 6 طبقات تعمل فعليًا ومُتحققة في الإنتاج:

- **نواة DNS وTor وUnbound ومكافحة التسريب:** AdGuard Home (`hostsfile_enabled: false`، `handle_ddr: false`، `querylog` ساعة واحدة في RAM، قائمة PSL حقيقية)، جسر `doh-tor-bridge.js` (حشو *EDNS0 Padding* بحجم 128 بايت RFC 8467، `IsolateSOCKSAuth`، تدوير تفاعلي)، **Unbound العودي** (`privacy`، منع إعادة الربط)، حماية *fail-closed* افتراضية، Watchdog v3.1 المتدرج، `ControlPort` مع `CookieAuthentication 1`، تشفير DPAPI لملف `.env`، وإزالة تلقائية لإدخالات ACE المتبقية (`S-1-5-21-...`).
- **AI DNS Sentinel + Fortress XDR المحلي v4.5.2:** 18 إشارة DNS محلية (`ai_dns_features.js`، خط أساس، قائمة بيضاء)، واجهة loopback `127.0.0.1:18443` برمز Bearer 256 بت، **4 نماذج ONNX**، **400 قاعدة Sigma**، **YARA كسول**، **Sysmon أصيل عبر `wevtapi.dll`**، **بث JA4 (`tshark`)**، **كشف تجاوز DNS (Sysmon 3 مقابل 22 + ذاكرة `Dnscache`)**، **فحص Memscan RWX HVCI**، **مخطط زمني مقاوم للإنذارات الكاذبة**، و**نموذج LLM 8B عند الطلب** (`Foundation-Sec-8B` + **محامي الشيطان**، وتنظيف العمليات اليتيمة و**0 MiB VRAM في الخمول**).
- **توسيع Snort 2.9.20 Win64 IDS إلى 76 قاعدة:** كشف سلبي عبر Npcap بالتعايش مع WinDivert يغطي تسريبات DNS/DoT/DoQ/DoH، وأنفاق DNS، وتسريب `.onion`، وخوادم C2 الحديثة (Cobalt Strike/Sliver/IRC)، والحركة الجانبية (WinRM/WMI/SMB/Kerberos/LDAP)، وأدوات LOLBins (`CertUtil`، `BITS`، `HTA`/`VBS`، `.dll`/`.msi`)، وتنبيهات `ntfy` المحمية بـ DPAPI عبر Tor بوضع fail-closed، والتغذية المباشرة نحو XDR.
- **الجودة وسلسلة التوريد:** **174 اختبارًا مؤتمتًا** (`140` حارس + `11` ذكاء اصطناعي + `3` مشرف + `20` اختبار pytest لـ XDR)، وCI 7/7 على Windows + Ubuntu، و**CodeQL v4 (JavaScript + Python)**، وفحص `gitleaks` للسجل الكامل، وتوثيق بـ 12 لغة، وإثبات SLSA Provenance في الإصدارات.

---

## البنية التطورية (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 الحالي<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + لوحة"]
    V31 --> V35["v3.5.0<br/>توزيع Multi-DoH<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>مفتاح WFP + Snort 3<br/>Suricata JA4 + مضاد الجنائي"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + SOC محلي"]
```

---

## خريطة المعالم (Milestones) و28 تذكرة RFC على GitHub

سُجِّلت جميع محاور البحث المعمّق ضمن **28 تذكرة RFC (`#6`–`#33`)** مُوزَّعة على **5 معالم (Milestones)** وقابلة للمزامنة مع GitHub Projects v2 عبر `tools/sync-github-project.ps1`:

| المعلم (Milestone) | المحور الرئيسي | تذاكر RFC المشمولة |
| :--- | :--- | :--- |
| **`v3.1.0`** | الجيل القادم من الذكاء الاصطناعي/XDR، وخط Snort↔XDR، وSMHNR، والرصد المحلي | `#6`–`#9`، `#16`–`#17`، `#20`، `#23`–`#24`، `#32` |
| **`v3.5.0`** | إخفاء هوية DNS الموزّع، وODoH RFC 9230، والتشفير ما بعد الكم، وECH | `#12`–`#15`، `#18`–`#19` |
| **`v4.0.0`** | مفتاح القطع WFP في النواة، وSnort 3 / Suricata 7–8 JA4، ومكافحة الأدلة الجنائية | `#21`–`#22`، `#25`، `#27` |
| **`v4.5.0`** | أقل الصلاحيات (`AllSigned` / `NT SERVICE`)، وسلسلة التوريد SLSA/SBOM، وLinux/VLAN | `#29`–`#31`، `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards، وHyper-V Whonix، والوضع بلا أثر، وETW-TI، والاستجابة التلقائية | `#10`–`#11`، `#26`، `#28` |

---

## 1. مسار الذكاء الاصطناعي وتعلم الآلة ومنصة Fortress XDR المحلية (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) شبكة عصبية بيانية (GraphSAGE ONNX) فوق المخطط الزمني:** تقييم المخططات الفرعية غير المتجانسة `Process -> Domain -> IP -> ASN -> JA4 -> Registry` على CPU (< 8 ms، < 15 MB) لكشف الحملات البطيئة ونطاقات DGA المنسّقة قبل تسليحها.
- [ ] **(`#7` · v3.1.0) بناء وتوقيع 4 محولات QLoRA GGUF حقيقية:** `lora-dns-net` و`lora-win-dfir` و`lora-malware-re` و`lora-devil-advocate` قابلة للتفعيل الفوري عبر `POST /lora-adapters` مع 0 MiB VRAM في الخمول وحتمية JSON >= 99%.
- [ ] **(`#8` · v3.1.0) التدريب التنافسي والمعايرة المطابقة (Conformal Calibration):** تحصين نماذج ONNX الأربعة ضد نطاقات DGA القاموسية/الماركوفية التنافسية، وقصر التصعيد إلى LLM على نطاق عدم اليقين المُعايَر فقط (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) التعلم النشط ذو الحلقة المغلقة + RAG الهجين (BM25 + تضمينات ONNX):** الاستفادة من الفرز البشري (`ai-fortress-triage.ps1`) بملح HMAC والبحث الدلالي المحلي في `rag.db` (< 15 ms).
- [ ] **(`#10` · v5.0.0) ربط ETW-TI / AMSI وكشف الحقن التهربي:** كشف مناطق الذاكرة `MEM_PRIVATE` RX دون ملف داعم على القرص (*Sleep Mask*)، وفحص قراءة لملف `ntdll.dll` وأحداث Sysmon ID 7 دون كسر HVCI.
- [ ] **(`#11` · v5.0.0) محرك استجابة تلقائية تدريجية قابلة للعكس (`XDR_RESPONSE_LEVEL=0..3`):** عزل DNS مؤقت في AdGuard، وحظر IP عبر WFP، وتعليق عكسي مع قائمة بيضاء محصّنة للعمليات الحرجة وزر `xdr-unblock-all`.

---

## 2. مسار أمان وخصوصية خادم DNS (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) إغلاق SMHNR وتفكيك النطاقات ومراقبة Event Log 4946–4948:** ضبط `DisableSmartNameResolution=1` و`UseDomainNameDevolution=0` (قابل للعكس عبر `-Undo`) وإصلاح التلاعب في `hosts` أو Proxy/PAC أو جدار الحماية خلال < 5 ثوانٍ.
- [ ] **(`#17` · v3.1.0) الوضع المؤقت لبوابات الدخول (`captive-portal.ps1`):** فتح مضبوط نحو بوابة DHCP مع مؤقت إغلاق تلقائي صارم وإلزامي وتفريغ للذاكرة المؤقتة والمقابس.
- [ ] **(`#12` · v3.5.0) التوزيع الحتمي متعدد المحللات (HMAC + دوائر Tor منفصلة):** توزيع نطاقات `eTLD+1` بين Quad9 وMullvad وDNS.SB وWikimedia وLibreDNS عبر دوائر Tor مستقلة لإزالة نقطة المراقبة الواحدة.
- [ ] **(`#13` · v3.5.0) بروتوكول Oblivious DoH (ODoH — RFC 9230) وتقييم ODoQ فوق Tor:** تشفير HPKE يفصل بين المرحّل Relay والهدف Target مع حشو تكيّفي ضد *بصمة المواقع Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) تثبيت SPKI + تفاوض TLS ما بعد الكم (`X25519MLKEM768` / RFC 10024):** رفض fail-closed لشهادات CA غير المثبّتة وتبادل مفاتيح هجين ML-KEM-768 ضد هجمات *"الالتقاط الآن وفك التشفير لاحقًا"*.
- [ ] **(`#15` · v3.5.0) منع إعادة ربط DNS والتخزين المؤقت المُنعَّم في `doh-tor-bridge.js`:** حظر الردود الثنائية المتضمنة عناوين IP خاصة لنطاقات عامة في ملف `tor` وتنعيم وتيرة قيم TTL.
- [ ] **(`#18` · v3.5.0) Encrypted Client Hello (ECH) من طرف إلى طرف وقائمة DoH/DoQ ديناميكية:** تمرير كامل لسجلات `HTTPS/SVCB` وتحديث مُتحقَّق لقائمة عناوين IP المحجوبة لـ DoH على IPv4/IPv6.
- [ ] **(`#19` · v3.5.0) حركة DNS التمويهية من الجيل الثاني:** جلسات مترابطة للويب وCDN، وملف إيقاعي يومي ليلي/نهاري، وبذرة CSPRNG فريدة لكل مضيف.

---

## 3. مسار Snort IDS والجيل القادم من NIDS (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) توسيع القواعد + حزمة PCAP غير متصلة في CI:** ملفات (`strict`/`balanced`/`soc-hunt`)، وكشف انتحال ARP/DHCP، والتحقق المؤتمت 100% من إطلاق القواعد باستخدام ملفات PCAP اختبارية دون لمس الشبكة.
- [ ] **(`#23` · v3.1.0) خط ربط ثنائي الاتجاه Snort ↔ Fortress XDR ↔ AdGuard:** نسب كل تنبيه في `alert.ids` إلى معرّف `PID` والعملية وسجل DNS عبر Sysmon ID 3 وإرفاق حكم XDR ضمن إشعارات `ntfy`.
- [ ] **(`#24` · v3.1.0) مُحدّث قواعد المجتمع (ET Open / Community) عبر Tor:** تنزيل مُتحقق عبر SOCKS5، وفحص إلزامي بـ `snort.exe -T` على نسخة مؤقتة، وتراجع تلقائي عند أي شذوذ.
- [ ] **(`#21` · v4.0.0) الانتقال/التعايش مع Snort 3 (Win64 Npcap):** محرك متعدد الخيوط، ومفتّشات DNS/TLS حديثة، وبرمجة Lua، ومخرجات `alert_json` مباشرة نحو XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / بوابة / Hyper-V) مع JA4 أصيل وEVE JSON → XDR:** التقاط `AF_PACKET`، وخيار `ja4-fingerprints: yes`، وقواعد TLS بلا SNI، وموصل `xdr_suricata_eve.py`.

---

## 4. مسار النواة ومكافحة الأدلة الجنائية والعزل الأقصى (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) مفتاح قطع أصيل في نواة Windows Filtering Platform (WFP `default-deny`):** طبقة فرعية قابلة للعكس لا تسمح إلا بالحلقة المحلية `:53`/`:18443` و`tor.exe`/`unbound.exe` وقائمة بيضاء موقّعة للعمليات.
- [ ] **(`#27` · v4.0.0) مزامنة وقت مجهولة (NTS / `sdwdate` فوق Tor)، وNCSI السلبي، ومكافحة الأدلة الجنائية:** إلغاء NTP غير المشفر (`time.windows.com`) ومسابير NCSI، وتعطيل `hiberfil.sys`، وتفعيل `ClearPageFileAtShutdown`، وتدقيق عشوائية عنوان MAC لشبكة Wi-Fi.
- [ ] **(`#26` · v5.0.0) محرك Tor بلغة Rust (`Arti` 2.x) + `Vanguards` أصيل + تشفير CGO:** خلفية آمنة للذاكرة `-TorEngine arti` مع حماية أصلية ضد اكتشاف عقد الدخول Entry Guards.
- [ ] **(`#28` · v5.0.0) بوابة معزولة على Hyper-V بنمط Whonix + ملف تعريف RAM-Only بلا أثر دائم:** آلة افتراضية مصغّرة معزولة دون مسار مادي مباشر من Windows ووحدة تخزين مشفرة في RAM بصفر كتابات على SSD/NVMe.

---

## 5. مسار سلسلة التوريد وأقل الصلاحيات وقابلية الرصد (`area:supply-chain`، `area:observability`)

- [ ] **(`#32` · v3.1.0) لوحة ويب محلية بلا تتبع (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** وحدة تحكم مرئية موحدة بمصادقة Bearer (كمون DNS/Tor، ومقاييس ONNX/LLM/VRAM، ومخطط Kill-Chain، وتنبيهات Snort) مع 0 اتصالات خارجية.
- [ ] **(`#29` · v4.5.0) حسابات افتراضية `NT SERVICE` وسكربتات `AllSigned` (TPM/DPAPI) وبيان HMAC-SHA256:** إزالة `-ExecutionPolicy Bypass` من المهام المجدولة وتحصين البيان ضد إعادة توليده خبيثًا.
- [ ] **(`#30` · v4.5.0) تحقق GPG لـ Tor + ملفات Node SHASUMS + SBOM CycloneDX + بناء قابل للاستنساخ + OpenSSF Scorecard ≥ 9.0:** تحزيم حتمي بتًا ببت مع شهادة SLSA وإرفاق SBOM في كل إصدار.
- [ ] **(`#31` · v4.5.0) اختبارات التعمية المستمرة Fuzzing (DNS / SOCKS5 / XDR API) وCI شامل داخل Windows Sandbox (`.wsb`):** أكثر من 10,000 حزمة مشوّهة ودورة نظيفة للتثبيت → التحقق → الإزالة.
- [ ] **(`#33` · v4.5.0) تكافؤ أصيل مع Linux (`systemd` المُحصّن + eBPF/LSM) وبوابة OpenWrt/VLAN:** اعتراض شفاف عبر `DNAT :53` لكل VLAN (الرئيسية، الضيوف، IoT/Smart TV) وعزل عبر `cgroup`/`UID`.

---

## القرارات المستبعدة أو المقيّدة بالتصميم

- **الحظر الشامل الأعمى لبروتوكول QUIC `443/UDP`:** يعطّل HTTP/3 ومكالمات الفيديو المشروعة؛ لذا يقتصر حظر `443/UDP` على عناوين IP لخوادم DoH العامة المعروفة ومنفذ `853/UDP` (DoQ)، مع ترك التحكم الدقيق لكل عملية لوحدة WFP (`#25`).
- **شبكة VPN تجارية مزدوجة فوق Tor دون عزل:** تضيف طرفًا ثالثًا مركزيًا وكمونًا إضافيًا دون التفوق على دائرة Tor ذات 3 قفزات مع Sharding/ODoH.
- **التلاعب بملفات DLL الموقّعة من Windows (`ServiceDll` / `ipnathlp.dll.disabled`):** مرفوض نهائيًا لأسباب تتعلق بالأمان والاستقرار بعد تحديثات Windows Update.
