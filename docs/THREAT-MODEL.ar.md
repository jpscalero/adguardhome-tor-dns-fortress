# 🔐 نموذج التهديدات ومصفوفة STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## الأصول الحرجة المحمية

| الأصل | الموقع | الحماية المُطبَّقة | الأثر في حال الاختراق |
| :--- | :--- | :--- | :--- |
| **بيانات اعتماد لوحة AdGuard** | `C:\AdGuardHome\config\.env` | تشفير Windows **DPAPI `LocalMachine`** + قائمة ACL لـ `SYSTEM`/`Administrators` دون `Users`/AppContainer | سيطرة كاملة على التصفية وخوادم DNS العليا |
| **رمز Bearer لواجهة Fortress XDR** | `C:\FortressXDR\config\api.token` | 256 بت من مولّد CSPRNG، على `127.0.0.1:18443` فقط، مع مقارنة ثابتة الزمن (`hmac.compare_digest`) | وصول محلي للقياسات أو حقن استعلامات مزيفة |
| **أملاح HMAC (حارس DNS وXDR)** | `data/ai_salt.txt`، `C:\FortressXDR\config\hmac.salt` | 256 بت مؤقتة/محلية؛ لا يُخزَّن أي نطاق بنص واضح في الذاكرة المؤقتة أو سجل الحوادث | محاولة عكس بصمات النطاقات عبر هجوم القاموس |
| **نماذج ONNX وGGUF (XDR)** | `C:\FortressXDR\models\` | بيان SHA-256 إلزامي بوضع fail-closed (`xdr_integrity.py`) | تسميم القرارات التحليلية أو تنفيذ شيفرة خبيثة |
| **موضوع `ntfy` السري لـ Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + قوائم ACL حسب النطاقات (`SYSTEM`، `Administrators`، `S-1-5-19:R`) | استقبال غير مصرح به لبيانات تنبيهات IDS الوصفية |
| **سجل الاستعلامات والحالة الحية** | RAM (`AdGuardHome`)، `data/` | `querylog` لمدة ساعة واحدة في RAM و`statistics` لـ 24 ساعة مع ACL مقيدة على `data/` و`logs/` | بناء ملف سلوكي لعادات التصفح |
| **هوية الشبكة (عنوان IP العام)** | خارج المضيف | نفق Tor من 3 قفزات + `IsolateSOCKSAuth` + حظر DoT/DoQ/DoH المباشر | ربط مباشر للهوية من قِبل مزود الخدمة أو المحلل |

---

## ملفات الخصوم والتخفيفات الفعلية

| الخصم | القدرات | الدفاعات الفعالة في v3.0.0 |
| :--- | :--- | :--- |
| **مزود خدمة يطبّق DPI / الرقابة** | فحص DNS `:53`، حجب SNI/IP، اختطاف NXDOMAIN | DoH فوق Tor (`5336 -> 9050`)، حشو *EDNS0 Padding* بحجم 128 بايت، DNSSEC، GoodbyeDPI، وجسور `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **محلل DNS لطرف ثالث** | تسجيل الاستعلامات وبناء ملفات تعريف | ملف `tor` دون كشف IP المستخدم (مع تدوير الدوائر)؛ وملف `privacy` عبر **Unbound العودي** بلا أطراف ثالثة |
| **برمجية خبيثة محلية دون امتيازات** | قراءة الملفات، تجاوز DNS نحو IP مباشر، DGA، اتصالات دورية، حقن RWX | قوائم ACL بلا `Users`/`S-1-5-21-...`، حظر WFP للمنافذ `:53`/`:853`/عناوين DoH، وحارس AI DNS Sentinel (18 ميزة)، وFortress XDR (4 ONNX + Sysmon + تجاوز DNS + JA4 + Memscan)، وSnort (76 قاعدة) |
| **مهاجم داخل الشبكة المحلية LAN** | مسح Nmap، قوة غاشمة على SSH/RDP/SMB، WinRM/WMI، WPAD، LLMNR/NBT-NS | تعطيل LLMNR/NetBIOS/WPAD/SMBv1، وجدار حماية وارد للمنافذ الداخلية، و76 قاعدة Snort IDS مع تنبيهات عبر Tor |
| **حقن الأوامر عبر النطاقات/السجلات** | صياغة أسماء DNS أو `cmdline` أو User-Agent لخداع النموذج LLM 8B | عزل صارم بعلامات `<<< >>>` داخل `xdr_llm_orchestrator.py`، ومخطط JSON إلزامي، وتوافق مع **محامي الشيطان**، ووضع `DRY_RUN=1` افتراضيًا |
| **برمجية خبيثة بصلاحيات المسؤول** | تعديل السكربتات أو إيقاف الخدمات أو القواعد | استعادة `sc failure`، وWatchdog + الحارس + المحلل، وبيان SHA-256 + Authenticode. **ليست منيعة مطلقًا** (راجع [LIMITS.ar.md](LIMITS.ar.md) وخارطة الطريق v4.0–v5.0) |

---

## ملخص مصفوفة STRIDE / LINDDUN

| الفئة | التهديد المحدد | التخفيف المُنفَّذ | التحقق |
| :--- | :--- | :--- | :--- |
| **Spoofing (الانتحال)** | اختطاف DNS/WPAD/LLMNR في LAN أو تزوير ردود DNS | DNSSEC، `harden-network-protocols.ps1`، قواعد Snort `1000060`–`1000072` | `test_fortress.ps1` (#6، #22، #29) |
| **Tampering (التلاعب)** | تعديل سكربتات `.ps1` أو نماذج ONNX/GGUF أو `AdGuardHome.exe` | قوائم ACL بلا `Users` أو معرّفات SID متبقية، `integrity-check.ps1` (SHA-256 + Authenticode)، `xdr_integrity.py` | `integrity-check -Verify`، `test_v45.py` |
| **Repudiation (الإنكار)** | مسح صامت للسجلات أو إيقاف المستشعرات | Sysmon + حدث الأمان Security ID `1102`، `watchdog-guard.ps1`، `analyzer-events.jsonl`، تدوير `alert.ids` | `test_fortress.ps1` (#13، #19، #29) |
| **Information Disclosure / Linkability (كشف المعلومات والربط)** | تسريب استعلامات DNS أو `.onion` أو أسرار CLI أو IP الحقيقي في `ntfy` | Failsafe fail-closed، DPAPI، ملفات مؤقتة بلا أسرار في CLI، `snort-notify.ps1` fail-closed عبر Tor، بصمات HMAC مُملّحة | `guard.test.js`، `test:ai`، `gitleaks` |
| **Denial of Service (حجب الخدمة)** | الاستحواذ على المنفذ 53 (`SharedAccess`) أو سقوط دوائر Tor أو تسرب VRAM | `IcsDnsEnabled=0`، Watchdog v3.1 المتدرج، مهلة تهدئة محدودة في `doh-tor-bridge.js`، تنظيف عمليات `llama-server.exe` اليتيمة | `guard.test.js` (#131–#140)، `test_v45.py` |
| **Elevation of Privilege (تصعيد الصلاحيات)** | الكتابة في سكربتات تنفّذها مهام `SYSTEM` أو `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`، إزالة ACE المتبقية في `Grant-Acl` و`Set-FortressPathAcl`، و`ControlPort` مع `CookieAuthentication 1` | `npm run test:admin` (3/3)، `test_fortress.ps1` (#20، #28) |

---

## سطح الهجوم الخاص بالمشروع نفسه

1. **المهام المجدولة تحت حساب `SYSTEM`:** تتطلب سلامة مطلقة لمجلد التثبيت؛ ويُخفّف ذلك بقوائم ACL محمية دون توريث، وإزالة معرّفات SID غير المميزة، والانتقال نحو `AllSigned` + حسابات `NT SERVICE` (التذكرة `#29`).
2. **منافذ الحلقة المحلية loopback (`53`، `3000`، `5335`، `5336`، `5350`، `9050`، `9051`، `18443`):** متاحة فقط من `127.0.0.1` ومغلقة في جدار الحماية الوارد؛ وتتطلب واجهة XDR (`18443`) رمز Bearer بطول 256 بت، كما يتطلب `ControlPort` (`9051`) ملف cookie.
3. **الاعتماد على ملفات ثنائية خارجية:** يُثبّت `descargar-componentes.ps1` بصمات SHA-256 ويتحقق من توقيع Authenticode؛ ويتحقق `fortress-xdr` من SHA-256 لكل نموذج `.onnx` و`.gguf` قبل الاستدلال.

---

## الافتراضات وما يقع خارج النطاق

- **الافتراضات:** عدم اختراق النواة أو UEFI عند التثبيت، واقتصار حساب المسؤول على مالك الجهاز وحده، وموثوقية ساعة النظام لصحة DNSSEC/TLS.
- **خارج النطاق في v3.0.0:** إخفاء الهوية أمام المواقع التي يسجّل فيها المستخدم دخوله بحسابه الشخصي، أو خصم عالمي يمتلك قدرة ربط شاملة من طرف إلى طرف عبر كامل شبكة Tor، أو برمجيات خبيثة بصلاحيات النواة (تُعالَج جزئيًا في خارطة طريق v4.0 لـ WFP وv5.0 لـ Hyper-V Whonix؛ راجع [LIMITS.ar.md](LIMITS.ar.md)).
