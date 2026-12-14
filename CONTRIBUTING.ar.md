# المساهمة في AdGuard Home DNS Fortress

[English](CONTRIBUTING.en.md) · [Español](CONTRIBUTING.md) · [Français](CONTRIBUTING.fr.md) · [Deutsch](CONTRIBUTING.de.md) · [Português](CONTRIBUTING.pt.md) · [Italiano](CONTRIBUTING.it.md) · [Polski](CONTRIBUTING.pl.md) · [Русский](CONTRIBUTING.ru.md) · [中文](CONTRIBUTING.zh.md) · [العربية](CONTRIBUTING.ar.md) · [Ελληνικά](CONTRIBUTING.el.md) · [Svenska](CONTRIBUTING.sv.md)

شكرًا لاهتمامك بتحسين هذا المشروع! نرحب بالمساهمات التي تركز على الخصوصية وأمان DNS واستقرار watchdog والتخفيف من الرقابة.

## قواعد المساهمة

1. **PowerShell والترميز**:
   - يجب حفظ كل سكربت PowerShell (`scripts/*.ps1`) بترميز **UTF-8 مع BOM** (`0xEF, 0xBB, 0xBF`) لضمان التوافق مع Windows PowerShell 5.1 وPowerShell Core (7+).
   - تحقق من الصياغة باستخدام محلل PowerShell قبل إرسال PR:
     ```powershell
     $t=$null; $e=$null; [System.Management.Automation.Language.Parser]::ParseFile("scripts/file.ps1", [ref]$t, [ref]$e)
     ```

2. **JavaScript (Node.js)**:
   - حافظ على فلسفة **stdlib-only** وقت التشغيل (لا تُضف تبعيات خارجية إلى `package.json` لأجل التنفيذ).
   - تحقق من الصياغة باستخدام:
     ```powershell
     node --check scripts/ai_dns_guard.js
     node --check scripts/decoy_dns.js
     ```

3. **عدم تسريب الأسرار**:
   - لا تُرسل أبدًا كلمات مرور أو تجزئات bcrypt حقيقية أو عناوين IP خاصة بشبكتك أو مفاتيح API.
   - استخدم متغيرات البيئة أو الملف `config/.env.example` كقالب.

4. **عمليات الالتزام وطلبات السحب**:
   - استخدم Conventional Commits (`fix(...)` و`feat(...)` و`docs(...)` و`test(...)`).
   - صف المشكلة التي تم حلها بوضوح وأضف اختبارات تحقق.

## فحوصات قبل فتح PR

```powershell
# 1. صياغة وتحليل PowerShell (يُشغَّل بالطريقة نفسها في CI)
powershell -NoProfile -Command "$e=$null;$t=$null;Get-ChildItem -Recurse -Filter *.ps1 | ForEach-Object { [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$t,[ref]$e); if ($e) { $_.FullName; $e } }"

# 2. اختبارات وحدة للـ sentinel (بدون شبكة أو بيانات اعتماد)
node --test tests/

# 3. ثوابت التكوين
python tools/validate_fortress_config.py

# 4. مجموعة الاختبارات الحقيقية (تتطلب مسؤولًا وجهازًا مثبتًا عليه الحصن)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

قواعد المشروع:

- **لا تُحذف أي وظيفة قائمة** دون تبرير في PR.
- يجب أن توثق أي تغييرات تمس DNS أو جدار الحماية أو المهام المجدولة
  خطة التراجع الخاصة بها.
- سكربتات PowerShell بترميز ASCII صافٍ (يفشل Windows PowerShell 5.1 مع بعض
  الأحرف غير ASCII بدون BOM).
- كل تغيير مهم يضيف مدخله في `CHANGELOG.md`.
