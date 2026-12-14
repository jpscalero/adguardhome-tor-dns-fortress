# خارطة الطريق

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> خطة حسب الإصدارات مع معايير الخروج: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

ما تم إنجازه موجود في `CHANGELOG.md`. هنا فقط ما **ينقص**، حسب الأثر الفعلي ومع السبب.

## المرحلة 5 — الاستقلال عن الأطراف الثالثة

- [x] **ملف تعريف عودي مع `unbound`**: الحل من الجذر دون تفويض إلى
      Quad9/Cloudflare. منفّذ في `config/unbound.conf.template` و
      `scripts/setup-unbound.ps1` (loopback وDNSSEC ودون سجل استعلامات).
- [x] **محدد ملف التعريف** (`tor` / `privacy` / `speed` / `censorship`):
      يعيد `scripts/apply-dns-profile.ps1` كتابة كتلة upstream مع
      نسخة احتياطية وتحقق وتراجع.
- [x] **تدوير مجدول لـ upstream** مع التحقق من أن الجديد يستجيب
      قبل التبديل (`scripts/rotate-upstream.ps1`، DNSSEC + تراجع،
      اختياري عبر `UPSTREAM_ROTATION=1`).

## المرحلة 6 — قابلية المراقبة دون قياس عن بُعد

- [ ] لوحة محلية ثابتة (HTML + JSON) مع زمن الاستجابة والإصابات وحالة Tor و
      آخر تنبيهات الحارس.
- [ ] مصدّر مقاييس لـ Prometheus (محلي فقط، دون إخراج).
- [x] تنبيهات عبر `ntfy`/Telegram عند سقوط خط الأنابيب أو تغيير Tor للدائرة
      (`scripts/fortress-alerts.ps1`، اختياري، دون بيانات الاستعلامات).

## المرحلة 7 — تغطية الاختبارات

- [ ] اختبارات سكربتات PowerShell باستخدام Pester (failsafe وACL والمثبّت
      `-DryRun`).
- [ ] اختبارات تكامل في جهاز Windows افتراضي مع شبكة محاكاة.
- [ ] التحقق من أن `install_fortress.ps1` عديم الأثر المكرر (تشغيله مرتين
      يجب ألا يكرر المهام أو القواعد).

## المرحلة 8 — النطاق

- [ ] تكافؤ Linux حقيقي: وحدات `systemd` للـ watchdog والـ failsafe، دون Docker.
- [ ] دعم Raspberry Pi / OpenWrt كخادم حل لشبكة كاملة.
- [ ] دليل الراوتر: DHCP وشبكة VLAN للضيوف وDNS لكل جهاز.

## أفكار مستبعدة (ولماذا)

- **حظر QUIC/UDP 443**: يكسر YouTube وجزءًا كبيرًا من الويب الحديث.
- **VPN مزدوج فوق Tor**: يضيف زمن استجابة دون تحسين الخصوصية الفعلية.
- **إخفاء حركة الحارس**: لا يفيد إذا كان وضع `aggregate` يمنع إرسال النطاق بالفعل.
