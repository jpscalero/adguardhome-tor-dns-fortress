# 🏛️ بنية الأمان والخصوصية متعددة الطبقات

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## مخطط تدفق البيانات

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

## مبادئ التصميم الأساسية

### 1. مقاومة التسريب (سياسة صفر تسريب)
* **تعطيل EDNS Client Subnet (ECS)**: لا يُرسل عنوان IP العام ولا شبكة مزود الخدمة في ترويسات DNS إلى الخوادم المقصودة.
* **حجب AAAA الإجباري**: في البيئات التي لا يملك فيها المزود أو الـ VPN نفق IPv6 كاملًا، تُلغى طلبات IPv6 فورًا لتجنب تجاوز استعلامات DNS غير الموجّهة.
* **Refuse ANY**: تُرفض استعلامات من النوع `ANY` تلقائيًا لمنع تضخيم DNS واستطلاع البنية التحتية.

### 2. إخفاء الهوية متعدد القفزات
* لا يعرف أي مستجيب DNS أعلى عنوان IP الحقيقي للمستخدم. تمر كل حزم DoH عبر دائرة Tor (ثلاث قفزات: Entry Guard -> Middle Relay -> Exit Relay).
* تعمل الاستعلامات إلى خوادم سويسرية ونمساوية في وضع **التوازي التنافسي** (`parallel`)، بقبول أسرع استجابة متحقق منها تشفيريًا (DNSSEC).

### 3. تجاوز التفتيش العميق (anti-DPI)
* يعمل **GoodbyeDPI** على مستوى الحزمة في نواة Windows عبر `WinDivert`. يجزّئ مصافحة TLS الأولى ويحقن حزم SNI مزاحة لتحييد أي جدار ناري حكومي أو مؤسسي أو من المزود يحاول تسجيل الاستعلامات أو حجب المواقع.

### 4. ذكاء اصطناعي حارس وحركة وهمية
* **`ai_dns_guard.js`**: يفحص باستمرار سجل الاستعلامات في الذاكرة. يحسب إنتروبيا شانون لكشف نطاقات DGA (الشائعة في البرمجيات الخبيثة) ويحلل الانحراف المعياري للفواصل الزمنية لتحييد منارات أحصنة طروادة C2 الدورية.
* **`decoy_dns.js`**: يرسل دوريًا استعلامات إلى نطاقات أكاديمية وثقافية ومفتوحة المصدر بجِيتر عشوائي لإحباط تحليل ملفات التصفح والربط الزمني للحركة.

---

## ملف تكراري خاص (المرحلة 5)

يستخدم الإعداد الافتراضي (`tor`) جسرًا محليًا حتى لا يفتح AdGuard Home اتصالات
DNS مباشرة:

```text
التطبيق -> 127.0.0.1:53 (AdGuard Home)
        -> 127.0.0.1:5336 (doh-tor-bridge.js)
        -> 127.0.0.1:9050 (Tor SOCKS5)
        -> 9.9.9.9:443 (Quad9 DoH أساسي) / 1.1.1.1:443 (احتياطي)
```

* يغطي `http_proxy` عميل HTTP في AdGuard فقط (القوائم والتحديثات)؛ لا يدعم
  `dnsproxy` بروتوكول `socks5://` في الـ upstream. الجسر هو من يتحدث مع Tor؛
  وAdGuard يستخدم loopback فقط.
* يتحقق الجسر من شهادة TLS (`dns.quad9.net` / `cloudflare-dns.com`)، ويمرر بت
  DO، ويضيف *EDNS0 Padding* وفق RFC 8467، ولا يحل أسماء خارج Tor. يبقى `.onion`
  على `127.0.0.1:5350`.
* لا يوجد احتياطي مباشر: إذا سقط الجسر يفشل DNS مغلقًا. يعيد watchdog والمهمة
  `AdGuardHome_Fortress_DoHBridge` تشغيله.

إعداد `privacy` ينهي الاعتماد على Quad9:

```text
التطبيق -> 127.0.0.1:53 (AdGuard Home)
        -> 127.0.0.1:5335 (Unbound تكراري)
        -> جذر DNS -> TLD -> سلطة
```

* **Unbound** يستمع على loopback فقط، ويتحقق من DNSSEC من الجذر، ويطبّق qname
  minimisation، ولا يكتب سجل استعلامات.
* **بلا أطراف ثالثة**: لا يرى أي مستجيب وسيط النمط؛ فقط خوادم السلطة لكل نطاق،
  وهذا جزء من الحل الطبيعي في الإنترنت.
* **الكلفة**: زمن استجابة أعلى في الذاكرة الباردة (عدة استعلامات لكل اسم جديد)
  واعتماد على خروج 53/UDP. تظل ذاكرة AdGuard Home تمتص الاستعلامات المتكررة.
* **التبديل**: يعيد `scripts/apply-dns-profile.ps1` كتابة كتلة
  `FORTRESS-UPSTREAM` فقط، ويتحقق بـ `AdGuardHome.exe --check-config`، ويتراجع
  عند الخطأ. `-Profile tor` يعيد جسر DoH؛ و`-Profile privacy` يستخدم Unbound
  على 5335.

## طبقة مقاومة التلاعب

يفترض الحصن أن الجهاز قد يُخترق ببرمجية خبيثة انتهازية، لا بمهاجم يسيطر تمامًا على
النواة:

| الضابط | السكربت | الأثر |
|---|---|---|
| ACL للقراءة فقط | `protect-fortress.ps1` | المستخدمون لا يكتبون السكربتات ولا المشغلات ولا الإعدادات |
| استعادة الخدمات | `protect-fortress.ps1` | `sc failure` يعيد تشغيل AdGuardHome وtor وGoodbyeDPI وunbound |
| Watchdog مع التكرار | `install_fortress.ps1` | إذا قُتل، يعيد المجدول تشغيله خلال 5 دقائق أو أقل |
| الحارس | `watchdog-guard.ps1` | كل 10 دقائق يصلح النبض والخدمات والقواعد والبصمات |
| السلامة | `integrity-check.ps1` | بيان SHA256 ونسخة أساس قابلة للاستعادة |
| جدار الحماية الداخل | `protect-fortress.ps1` | اللوحة وSOCKS والتحكم وDNSPort وUnbound مغلقة للخارج |

لا يوقف أي ضابط محلي مديرًا خبيثًا لديه وصول مادي؛ إنها تزيل الطرق السهلة وتترك أثرًا في `guard.log`.


## تحصين الشبكة وTor (2.1.0)

| المكوّن | السكربت | الوظيفة والضمانات |
|---|---|---|
| جسور Tor بمساعدة | `scripts/tor-bridges.ps1` | يقرأ `ControlPort 9051` (قابل للترحيل بـ `-EnsureControl`) أو أعطال خروج مستمرة (`firstFailureAt`)؛ يطبّق `snowflake`/`obfs4` فقط بعد `tor.exe --verify-config` ونسخة `.bak-bridges-*`. |
| تدوير متحقق | `scripts/rotate-upstream.ps1` | يختبر الحل وبت DNSSEC `AD` على `5336`/`5350`/`5335` (محصور في `5335` مع `privacy`)، ويتحقق من ثوابت YAML و`--check-config` ويتراجع إذا فشل المنفذ `53`. Opt-in (`UPSTREAM_ROTATION=1`). |
| تنبيهات خارجية اختيارية | `scripts/fortress-alerts.ps1` | يرسل فقط الجهاز والمستوى والرمز ورسالة ثابتة ووقت UTC عبر `ntfy` (`https://` أو loopback) أو Telegram (TLS 1.2+)، مع rate-limit `ALERT_MIN_INTERVAL`. بلا استعلامات DNS. |
| منع التسريب في Linux | `scripts/linux/nftables-fortress.sh` | جدول معزول `inet fortress` بمعرّف Tor الرقمي (`--tor-uid N`)، و`--dry-run` و`--check` (`nft --check -f`)، دون تعديل `/etc/nftables.conf` تلقائيًا. |

## IDS شبكي سلبي (Snort 2.9.x Win64)

كطبقة اختيارية للرؤية المحيطية في Windows 11 (`scripts/setup-snort.ps1`)،
يلتقط **Snort 2.9.x Win64**سلبيًا على واجهة LAN الفيزيائية عبر**Npcap**
(`LoopbackSupport=1`)، دون تعارض مع `WinDivert` (GoodbyeDPI) ودون لمس المنفذ `53`:

- **قواعد محلية (`config/local.rules`، 27 قاعدة `SID 1000001`–`1000081`)**: تكشف الوصول إلى نطاقات مراقبة، وping ICMP في الشبكة المحلية، وفحوص Nmap (SYN/FIN/XMAS/NULL/Payload)، ومحاولات SSH (`:22`) وRDP (`:3389`)، وتسريبات DNS (`:53`) أو DoT (`:853`) خارج AdGuard/Tor، وحركة الاكتشاف المحلي (mDNS/LLMNR/NBT-NS) وهجمات WPAD.
- **الاستمرارية والتدوير**: خدمة `SnortIDS` عبر NSSM (`AppDirectory=C:\Snort\bin`، اعتماد `npcap`)، يشرف عليها `watchdog.ps1` وتُدوَّر تلقائيًا بـ `scripts/snort-logrotate.ps1`.
- **إشعارات دفع خاصة (`scripts/snort-notify.ps1`)**: يراقب `C:\Snort\log\alert.ids` بحساب أقل صلاحية (`S-1-5-19`)، ويحمي URL/رمز `ntfy` عالي الإنتروبيا بـ Windows**DPAPI** (`C:\Snort\etc\notify.env`)، وينظف عناوين IPv4/IPv6 الداخلية، ويطبق *rate-limit* مع تجميع الدفعات، ويرسل بالأفضلية عبر Tor SOCKS5 (`127.0.0.1:9050`).
- **الفحص والرجوع**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` و`revert_snort.ps1` (التفاصيل في [SNORT_WINDOWS_INTEGRATION.ar.md](../SNORT_WINDOWS_INTEGRATION.ar.md)).
