# المحلّل في الوقت الحقيقي

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

يراقب `fortress-analyzer.ps1` حصن DNS كل دقيقة ويصلح الأعطال المعروفة. لا يرسل بريدًا، ولا يفتح اتصالات صادرة خاصة به، ولا يحتوي على بيانات دخول.

## ما يفحصه

| المجال | الفحص |
|---|---|
| الخدمات | `AdGuardHome` و`tor` و`GoodbyeDPI` |
| DNS المحلي | طلب حقيقي إلى `127.0.0.1:53` عبر UDP و TCP |
| Tor | SOCKS `9050` و DNSPort `5350` |
| الجسر 5336 | فقط إذا أعلنه `AdGuardHome.yaml` كـ upstream |
| النظام | محوّلات غير loopback تحمل `127.0.0.1` و IPv6 وقواعد منع التسريب |
| التشغيل | نبض watchdog و CPU و RAM والمساحة الحرة في `C:` |
| التسريبات | اتصالات AdGuard إلى 53/443/853 خارج loopback |

## الإصلاحات التلقائية

يطبّق المحلّل تغييرات محدودة فقط ويسجّل كل واحد منها:

- يشغّل الخدمات المتوقفة.
- يعيد `127.0.0.1` إلى المحوّلات التي فقدته.
- يعيد تفعيل قواعد جدار الحماية `AdGuard_Block_*`.
- إذا كان الجسر 5336 معدًّا لكنه معطوب و`5350` يستجيب، فيغيّر الـ upstream إلى `127.0.0.1:5350` مع نسخة احتياطية وفحص `--check-config`.
- بعد دورتين مع تعطّل DNS، يعيد تشغيل AdGuard بعد انتظار خمس دقائق لتجنب الحلقة.
- يفرّغ ذاكرة DNS المؤقتة في النهاية.

لا يغيّر `protection_enabled`، ولا يفعّل Safe Browsing، ولا يلمس قوائم الفلترة، ولا يعطّل جدار الحماية.

## الحالة والتشغيل

```powershell
# تشغيل يدوي واحد
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# تحليل فقط، دون إصلاح
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

تعمل المهمة `AdGuardHome_Fortress_Analyzer` كل دقيقة بحسابك الحالي في S4U، بنافذة مخفية، ونسخة واحدة، وبحد خمس دقائق. يسجّلها المثبّت ويحذفها برنامج الإزالة.

الملفات:

| المسار | المحتوى |
|---|---|
| `data/analyzer-state.json` | آخر حالة، والحوادث، والمقاييس، والإصلاحات |
| `data/analyzer-events.jsonl` | سجل التنبيهات والإصلاحات |
| `analyzer.log` | سجل بتدوير عند 2 ميغابايت |

لا تحتوي الحالة على كلمات مرور أو محتوى استعلامات DNS.

## متى يسجّل تنبيهًا

- الدورة الأولى بعد التثبيت أو بعد تغيّر الحالة.
- تغيّر الحالة (`healthy`/`degraded`).
- تغيّر في قائمة الحوادث أو التحذيرات.
- تذكير كل 30 دقيقة إذا لم تتغيّر الحالة.

تبقى التنبيهات في `data/analyzer-events.jsonl`؛ ولا تُسلَّم إلى أي صندوق بريد. فشل تسجيل الحدث لا يوقف الإصلاح ولا التحليل.

## الحدود

- المحلّل لا يغني عن SIEM أو EDR أو مراقبة خارجية. إذا كان الجهاز مغلقًا فلا يوجد تحليل.
- يمكنه إعادة تشغيل الخدمات. إذا كنت تشخّص عطلًا، استخدم `-NoRepair` للمراقبة دون تدخّل.
- تُتحقَّق تغييرات الـ upstream بـ `AdGuardHome.exe --check-config` وتُرجَع إذا لم يكن YAML صالحًا.

## الرجوع

```powershell
# إيقاف مهمة المحلّل وحذفها
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

برنامج الإزالة الكامل يحذف المهمة بالفعل. لا تحذف `AdGuardHome.yaml` أو قواعد منع التسريب "للرجوع": استخدم `scripts\uninstall_fortress.ps1`.
