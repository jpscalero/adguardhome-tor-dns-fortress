# درجة الماجستير في خريطة الطريق: 2.2.10 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **المبدأ التوجيهي:**لا تُنشر أي نسخة حتى الآن أو بواسطة مادة التجميل كل مرحلة من مراحل التطور إلا على أنها**كل شيء** معايير إنتاجها قد أُمتمت إلى شركة CI وشركة Suite الفعلية`scripts/test_fortress.ps1`التحقق، دون التضحية بالاستقرار أو الوعد بضمانات كاذبة [docs/LIMITS.md](LIMITS.ar.md).

## الحالة الراهنة`2.2.10` قاعدة الإنتاج)

The current core currently resolves the DNS plane with verified guarantees:

-  **DNS مدرعة `tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` ساعة واحدة `statistics` 24 (ح) متصلة بالجسر `doh-tor-bridge.js` (`User-Agent` التقاعد *EDNS0 paving* RFC 8467 at 128 B, RFC 1929 rotation `IsolateSOCKSAuth` الدعم المقدم من المجموعة الأساسية 9 + السحابة **Unbound التقاعد** (`127.0.0.1:5335` مضاد للإنكار `private-address:`, `deny-any: yes` قاذفات آلية ودعم لينكس `--unbound-uid`).
-  **رصد الأسرار**: `CookieAuthentication 1` مطلوبة في تور `ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600` - التشفير DPAPI `LocalMachine` في `config/.env` (`protect-env-secrets.ps1`)، حصار مضاد للتجاوزات(DoT `853/TCP` دوك `853/UDP`, mDNS `5353` IPS DoH في `443` (كروم) / (إدج) / (براف)/ DoH أو يُوجّهُ ويب آر تي سي، مَرْكُونُ بدون نظرة غير آمنة `PATH` وحاويات دوكر المكدسة `USER tor`, `cap_drop: ALL`, `read_only`).
-  **A and a private signage**:مشاورات مع غيميني توحدها تور SOCKS5 (`AI_USE_TOR=1` &quot; Fail- closed &quot;, HMAC (HMAC) `data/checked_domains.json` - حجر صحي مؤقت مع شركة TTL `data/ai_quarantine.json`, `--list-blocked`, `--unblock` معالج القائمة الخارجية `audit-filter-lists.ps1` وتشريد المولدات مع CSPRNG `crypto.randomInt` والتوزيع الثلاثي.
- **IDS from host and frictionless** Snort 2.9.x Win64 في حالة سلبية (بشكل سلبي)`2.2.3`27 قاعدة `SnortIDS` الخدمة `ntfy` تنبيهات عن طريق البر، والتناوب، وإعادة التحويل) وتركيبها بنقطة ضعف واحدة (`2.2.10`, `INSTALAR-TODO.cmd`- التحميلات الرسمية والمساعدة المقدمة من المنظمة.
- **Supply Chain verified**: All GitHub Actions established by immutable SHA, SLSA Provenance cryptographic atstation Reforms,**CodeQL**JS, AST detection of `[switch]` collisions, Mermaid validator and**Suite 28** checks.

---

## بنية التطور حوالي 5.0.0

```mermaid
flowchart LR
    V22["v2.2.10<br/>DNS+Tor+DPAPI+Snort<br/>(الحالية)"] --> V23["v2.3.0<br/>نقطة نهاية Windows +<br/>قابلية مراقبة الاسترجاع"]
    V23 --> V24["v2.4.0<br/>SBOM + بناء قابل للتكرار +<br/>صندوق CI + اختبار التهيئة"]
    V24 --> V30["v3.0.0<br/>تكافؤ Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>تجزئة DoH متعددة +<br/>ODoH + ما بعد الكم"]
    V35 --> V40["v4.0.0<br/>مفتاح إيقاف نواة WFP +<br/>وقت Tor + مكافحة التحليل الجنائي"]
    V40 --> V50["v5.0.0<br/>Rust Arti + Vanguards +<br/>بوابة Hyper-V Whonix"]
```

---

## موجز للنسخ حتى 5.0.0

| Version | الدعامة الرئيسية | الهدف الرئيسي |
|---|---|---|
| **2.3.0** | نقطة نهاية ويندوز ورؤية بدون قياس | SMHNR, monitoring `hosts` / proxy, Causing Portal, Loopback Panel, Pester |
| **2.4.0** | سلسلة الإمدادات الخاضعة للمراقبة والاختبارات القصوى | SBOM CycloneDX, Scherecard, GPG / SHA binaries, fuzzy, Sandbox CI |
| **3.0.0** | Linux / Ruster Parity and Minimum privilege | `systemd`, VLAN / OpenWrt Units, `NT SERVICE`, `AllSigned` accounts, HMAC manifold |
| **3.5.0** | Reistributed DNS and post-quantum cryptography | شاحنات متعددة أجهات، RFC 9230 `X25519MLKEM768`  |
| **4.0.0** | قتل الساحرة من الكينل (WFP) والمضيف الكامل المضاد للطب الشرعي | `default-deny` cut into kernel, hour by Tor / NTS, without `hiberfil.sys` / NCSI, MAC randomized |
| **5.0.0**| الحد الأقصى للحصن المستقل |**Arti** (Rust) + `vanguards` |

---

## 2.3.0 - Endpoint Windows and visibility without telemetries (minor)

اغلق التسربات المحلية التي يجلبها (ويندوز) بنفسه عن الدي إن إس و يعطي الرؤية المحلية 100% بدون إرسال خارج القياس عن بعد

- [ ] ***Smart Multi- Homed Name Resolution (SMHNR)* and DNS** back at `scripts/harden-network-protocols.ps1`: To set `DisableSmartNameResolution = 1` and `UseDomainNameDevolution = 0` with complete reversion via `-Undo`, avoiding silent parallel consultations outside the primary path as they coexist with Wi-Fi, Ethernet, VPN or Hyper-V.
- [ ] **المراقبة المضادة`hosts` حوادث اختطاف نظام بروسي وجوارب النار في الوقت الحقيقي**:
  - To detect unauthorized modifications in `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) and `WinHttpSettings`.
  - Event Log light subscriptor (IDs `4946` / `4947` / `4948` وتغييرات في حالة الخدمة) لاستعادة قواعد مكافحة الهروب في ثوان بدلا من انتظار 10 دقائق للحرس.
- [ ] **Provisional Mode for Causes (`scripts/captive-portal.ps1 -Minutes 5`)**::: وقف آمن للتوثيق في شبكات الفنادق أو المطارات أو القطارات مع التوقيتات اللازمة للتنشيط الآلي (يحتمل نسيان القلعة المفتوحة) وتطهير البرق من الجوارب/الكاتشي في وقت قريب.
- [ ] **Loopback monitoring without telemetry (`127.0.0.1` exclusively)**:
  - `scripts/fortress-status.ps1` (`npm run status`): Instantaneous summary of latency `53` / `5336` / `9050`, secret status DPAPI, profile rules, last status of the AI Sentinel and filter audit.
  - Local Static Panel HTML + JSON and Prometheus Meter Exporter Optional Loopback (`METRICS_PORT` at `127.0.0.1`, never exposed to LAN).
- [ ] **Suite Pester + monitoring of** الطاقة: اختبارات التشغيل الآلي `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` and dual run of `install_fortress.ps1` دون ازدواج المهام والقواعد.

**معايير النواتج (2.3.0):**SMHNR and proxy/ hosts monitored at `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` تم اختباره بإغلاق فعلي للسيارات (فريق)/(بروميثيوس) تم التحقق منه فقط `127.0.0.1` وسوستر سويت غرين في مركز التحقيقات`windows-latest`).

---

## 2.4.0 - سلسلة الإمداد المبلَّغ عنها، والإدماج الغامض والفعلي (النقصان)

زيادة ثقة المنشأ من الروابط الخارجية إلى الإنجاب والاختبارات السلبية المستمرة.

- [ ] **ثنائي مبكِّر موحد`scripts/bootstrap-binaries.ps1`)**الحمولة والتحقق: موظف**GPG sign check at Tor Project**(Tor Expert Bundle), `SHASUMS256.txt.sig` الرسمي**Node.js** وتوقيع عجلات/توقيعات AdGuard Home, Unbound و GoodbyeDPI (إجهاض في وضع مغلق إذا فشلت أي إشارة).
- [ ] **SBOM CycloneDX + Reducible Reducible Reductionible Reductionible**: تولد `fortress-vX.Y.Z.sbom.json` في `release.yml`، وتحزم حزمة ZIP مع التواريخ النظامية والتواريخ الكانتونية (`SOURCE_DATE_EPOCH`) من أجل رصد شركة `SHA256` قليلا، وتنشر كلا القطعتين الأثريتين مع شركة SLSA Provenance.
- [ ] **Scherecard + commitments and signed** tags: integrate Scherecard into CI with `>= 8.5` الهدف: تدفق التوقيع على الوثيقة SSH/ GPG المطلوب لقواعد الصيانة والحماية عند `main`.
- [ ] **Fuzing of the DNS parser and pounding RFC 8467**: البطارية الآلية`fuzz-dns.js`() عن طريق إطلاق الآلاف من حزمات الـ دي إن إس المضللة، ولوحات دورية، وطول الحدود، وفساد SOCKS5 حلقات على `doh-tor-bridge.js`.
- [ ] **Isolated integration into Windows Sandbox (`.wsb`) / VM from CI + STRIDE formal**:
  - البيئة `.wsb` خفض حجم الدورة الكاملة *install → `test_fortress.ps1` → Uninstall → التحقق من الوضع*.
  - Updating [docs/THREAT-MODEL.md](THREAT-MODEL.ar.md) with formal **STRIDE / LINDDUN**mel by linking each threat directly to the Suite Test ID.

**معايير النواتج (2.4.0):** صفر من التحميلات بدون فحص بدائي، مبنى DIY Reducible`zip1.sha256 == zip2.sha256`♪ Fusing without Crashes at `npm run test:fuzz` ووقعت شركة SBOM مرفقا بالإصدار.

---

## 3-0.0 - Linux real parity, minimum privilege and code signed (major)

:: تحويل القلعة إلى منبر متعدد النظم مع الفصل الصارم بين الامتيازات ورصد أداء السكان الأصليين.

- [ ] **Linux native parity (`systemd` without Docker)**:
  - خدمات هاردن (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) لصالح `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` and `fortress-decoy`.
  - `systemd-resolved` (`DNSStubListener=no`) native support and automatic integration with `scripts/linux/nftables-fortress.sh` (`--tor-uid` and `--unbound-uid`).
- [ ] **Profile Gateway LAN / OpenWrit / Raspberry Pi**:
  - Retiment as local DNS perimetral network firewalls: transparent capture (`DNAT` الميناء `53` إلى AdGuard Home At the gateway) by VLAN (main, guest, IoT / Smart TV) preventing closed devices from using their own DNS.
- [ ] **Virtual Service accounts in Windows (`NT SERVICE\...`)**: إزالة جسر DoH, Decoy and Sentinel AI من `SYSTEM` or interactive user to minimum privilege service accounts with exclusive ACL access to `data\` / `logs\`.
- [ ] **Execution `AllSigned` + signed HMAC-DPAP**:
  - شهادة التوقيع المحلية المضمونة`New-FortressSigningCert`مولد بمفتاح خاص محمية DPAPI / TPM non-export to sign all `.ps1` في العرض والاستعاضة عنها `-ExecutionPolicy Bypass` مع `-ExecutionPolicy AllSigned` لجميع المهام المقررة.
  - يستعاض عن الشقة `fortress.manifest.json` مع المانى الموثق **HMAC-SHA256** الذي يعيش في المستودع المحلي DPAPI / LSA, preventing a malware from re-embodying the manifold after changing a script.
- [ ] **Unified V3 contract**: `fortress.config.json` Reportable Scheme / Stretched Automatic Migration Scheme between versions without loss of rules and secrets.

**معايير النواتج** لا تجري أي عملية مساعدة `SYSTEM` بدون حاجة، صفر من النصوص غير الموقّعة في إطار المهام المقررة في ويندوز، تحقق من التكافؤ الوظيفي في أوبونتو/ديبيان/الخط المفتوح، واختبرت الهجرة التلقائية من `2.x`.

---

## 3-5.0 - إعادة توزيع نظم د.م.أ.أ.أ.أ.أ.أ.

القضاء على نقطة المراقبة الفريدة من أعلى المجرى والحماية DoH جلسات من التقاط الكمي في المستقبل والشفرة.

- [ ] **Sharing Multideterminist Multi- Resolution**: Retiring each domain consistently by using HMAC with salt to a rotary set of resolution agents in independent jurisdictions (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard and LibreDNS) using Tor circuits broken down by suppliers so that**will have no unique** resolution to shape up all your consultations.
- [ ] **closed DoH (OdoH - RFC 9230) above Tor**: دعم `doh-tor-bridge.js` للتشفير من نهاية إلى نهاية HpKE إلى الهدف من المرور من خلال نقلة مختلفة من OdoH (يرى الاسترخاء دائرة إنتاج تور ولكن لا يتشاور معها)
- [ ] **Pinning SPKI cryptographic + Post- quantum TLS (`X25519MLKEM768`)** المفاوضات:
  - ملء SPKI SHA-256 (primary +back) طبعات من كل DoH / ODOH upstream to neutralise malfunctioning CAs and nodes.
  - يتطلب تبادلاً هجيناً في فترة ما بعد الكوانتوم بمجرد أن تدعمه نسخة Node/ OpenSSL لهزيمة *عارضة "هارفيل الآن، فك شفرة في وقت لاحق"*.
- [ ] **Rebinding protection at the DoH "و"جسر كاتشي" مع ما قبل** جيتر:
  - تحليل كل استجابة ثنائية `doh-tor-bridge.js` تحت `tor` نبذ الصور الشخصية`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`عاد إلى الأماكن العامة
  - أضف طبقة خبيثة خفيفة مخففة على الجسر لتجنّب التصفير إلى حلّ المجرى المائي تماماً
- [ ] **Realist DNS DIY from 2nd generation**: نماذج الأنشطة حسب النطاق الزمني (Night Rest vs. Farms), correlated sequences (*web site + actual CDN +* subresources) and persistent machine cryptographic seed to removeprints shared by fort users.

**معايير النواتج (3.5.0):** Unit Test RFC 9230 (OdoH) + SPKI binning negative (altered attestation rejection), anti-reeling verified at DoH جسر ومورد متعدد الأطراف ليس لديه نقطة ثقة فريدة.

---

## 4.0.0 - Isolation of network by Kernel (WFP), secure and anti-forensic hour (major)

أمنوا جميع طائرات الشبكة حول الـ دي إن إس داخل قناة ويندوز وأزيلوا قنوات التسرب الثانوية وتعقب الطب الشرعي

- [ ] **Killswitch native to Kernel Windows Filtering Platform (WFP)**:
  - وحدة الكينال الاختيارية والمنعكسة/برنامج الأغذية العالمي مع السياسات **`default-deny` التقاعد** "أغلقوا كل حركة المرور" `tor.exe` (أو) `Unbound` صريح `privacy` ♪ `53` وقائمة صارمة بالطلبات الموقعة أو المأذون بها.
  - ويمنع المصفوفين أو القياس عن بُعد أو البرمجيات العضلية من استخدام الصور الأدبية أو المحترفين أو DoH في موانئ غير عادية دون المرور عبر النفق المسموح به
- [ ] **Unknown Unleaked Hours (`sdwdate` / NTS above Tor)**:
  - تقاعد مشاورات واضحة `time.windows.com` ومزامنة الساعة (مهمة للتور و TLS) DNSSECاستخدام متوسط `Date` HTTPS: head cryptographic with independent Tor circuits or using **NTS (Network Time Security)** بالطريق المأذون به
- [ ] **Network Sound Removal (`NCSI`) and complete anti-forensic tightening**:
  - المرور **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`لكي لا يرشّح (ويندوز) كل وصلة (واي فاي) قبل تحميل المصفّح
  - التحلل الهزلي`powercfg /hibernate off` - يزيل `hiberfil.sys` حيث تُحوّل الذاكرة مع الكتالوج إلى RAM، تفعيل `ClearPageFileAtShutdown = 1`تم التحقق من تشفير (بيتلكر) مع (تي إم بي) و (بي إن) **ماك عشوائيا بواسطة الشبكة العالمية** في الجناح
- [ ] **Granular Control WebRTC / QUIC / HTTp3 and Optional local TLS**:
  - SUN / TURN shortcut and QUIC UDP/ 443 can be configured by browser / process without breaking authorized video calls as well as endpoint DNS-upper-TLS (TLS)`853`/ DNS-upper HTTPS`443`() مع CA المحلية الاختيارية لتطبيقات متنقلة أو مروجين للشبكة المحلية.

**معايير النواتج (4.0.0):** الاستيلاء على الطرود في المكيّف المادي`pcap` / مرصد الشبكة يبين عدم وجود أي تجاوزات واضحة للنظم العالمية لسواتل الملاحة، والمشروع الوطني للسواتل، ووكالة التحقيقات الوطنية مع برنامج الأغذية العالمي النشط. `hiberfil.sys` وتسرّب (رام) إلى القرص

---

## 5.0.0 - Maximum Autonomous Fortress: Arti (Rust), Vanguards and Hyper-V Passage

ويهدف الإنتاج المعماري إلى مقاومة حتى الالتزامات في حيز مستخدمي النظم المضيفة بأمن الذاكرة، والتقسيم الفيزيائي/الافتراضي، والاستقلالية الكاملة الخالية من الغيوم.

- [ ] **Modern Test Engine at Rust (`Arti`) + `vanguards`** protection:
  - الهجرة النموذجية `tor.exe` (جيم) إلى **Arti** (التنفيذ الرسمي في مصحة الذاكرة في روست من مشروع تور) مع عزلة السكان الأصليين عن دوائر التدفق/التطبيق `vanguards` حماية طبقة من الرصد والهجمات المؤقتة لسيبيل
- [ ] **Compartmentalised Passage Hyper-V / WSL2 Style Whonix (`Fortress-Gateway VM`)**:
  - عرض آلي لبقع لينكس المكرس مع تور/أرتي + `nftables` + AdGuard Home و DoH - جسر OdoH.
  - آلة عمل (ويندوز) تُربط فقط بمفتاح افتراضي داخلي لا يوجد به باب اتصال مباشر مع جهاز التحكم الفيزيائي **مادياً لا يوجد طريق للإنترنت خارج محرك VM Tor** بوابة.
- [ ] **Amnesic RAM-Only (`Amnesic Profile`)** profile:
  - القدرة على بدء جميع مكونات الدولة (الملحقون) `checked_domains`, `ai_quarantine`:: تشكيلة المعيشة، وسجلات الغلاف الجوي (Ephemer logs) إلى حجم مؤقت مشفر من طراز RAM **No textures at SSD / NVMe** والتدمير البدائي لمفاتيح الغلاف الجوي بينما يغلق الحاسوب
- [ ] **Isolation eBPF / LSM at Linux and local A Rye (Zero-Cloud)**:
  - في لينكس `eBPF` مرشح *cgroup / UID* منع حدوث د. DoH / ICMP's covert exfiltration even for manipulated binaries.
  - DGA and C2 beacon detection motor based on quantified local inference (ONNX / Olama ringback, MIS 300 MB RAM) and entropy / n-grams ratio without sending any metadata or hashes outside the machine.
- [ ] **Comprehensive Certification v5.0 (60 + checks and independent audit)**:
  - رصد مباشر كامل لسوايت يغطي عزلة هايبر - في، وسياسات برنامج الأغذية العالمي في كيرنيل، وأرتي/فانغاردز، وأودوه، وسبيكي، وتناوب لجنة الهدنة العسكرية، والوقت المجهول، والقرص، ووحدة HMAC-Allتوقيع.

**معايير النواتج**انخفاض مظاهرة مقاومة التجاوزات الجانبية من عملية المستخدمين غير الممنوحين ومن المصفوفين المكرسين في إطار &quot; هايبر &quot; + &quot; برنامج الأغذية العالمي &quot; (Hper-V+)**60 / 60** خضراء مع (ويندوز) و(لينكس)

---

## تقييم الأفكار ورفضها (أو مدرجة حسب التصميم)

- **To block QUIC (`443/UDP`) globally without distinction of process / IP**: Degrade YouTube, HTTP / 3 and legitimate video calls. In `2.2.x` We block**`443/UDP` just to pics DoH public information** and `853/UDP` (DOQ) select monitoring by application arrives at `4.0.0`.
- **Double commercial VPN onto Tor without** compartments: يضيف النزاهة والثقة المركزية دون تحسين عدم الكشف عن الهوية إلى دائرة ثلاثية الأبعاد.
- **Handle DLLL protected from system ((`ServiceDll` / `ipnathlp.dll.disabled`)**: It violates [SECURITY.md](../SECURITY.ar.md)مبادئ وتقود إلى الإنفصال بعد تحديث (ويندوز) `53` ويتم التحكيم في الموانئ حصرا من خلال تشكيلة محلية (التشكيل المحلي)`IcsDnsEnabled = 0`() أو برنامج الأغذية العالمي/مركبة هيبر-V.
