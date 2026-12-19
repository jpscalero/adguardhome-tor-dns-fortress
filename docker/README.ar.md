# ملف Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

قلب الحصن على Linux: **AdGuard Home + جسر DoH/HTTP2 + Tor**، مع إتاحة DNS واللوحة**من
`127.0.0.1` في المضيف فقط**.

## التشغيل

```bash
cd docker
docker compose up -d --build
```

- اللوحة: <http://127.0.0.1:3000>.

> **قبل التشغيل الأول، أنشئ المدير.** مع `users: []` يقوم AdGuard Home
> **بتعطيل المصادقة** (هذا ما يجيب عنه `--check-config`)، فتبقى اللوحة بلا
> تسجيل دخول. إنها تستمع على `127.0.0.1` فقط، لكن أغلقها على أي حال:
>
> ```bash
> htpasswd -bnBC 10 "" "كلمة_المرور" | tr -d ':\n'
> # ألصق الهاش في docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> المستودع لا يتضمن بيانات اعتماد افتراضية، وهذا مقصود.
- DNS: `127.0.0.1:53` (UDP وTCP).

## لماذا `0.0.0.0` في الداخل و`127.0.0.1` في الخارج

هما طبقتان مختلفتان، وخلطهما هو الخطأ الشائع:

| الطبقة | ما تفعله | القيمة |
|---|---|---|
| داخل الحاوية | يستمع AdGuard على كل الواجهات كي يصل المنفذ المنشور | `http.address: 0.0.0.0:3000`، `bind_hosts: [0.0.0.0]` |
| على المضيف | ينشر Docker المنفذ على loopback فقط | `127.0.0.1:3000:3000`، `127.0.0.1:53:53/udp` |

لو استمع في الداخل على `127.0.0.1`، لدخل مرور Docker عبر واجهة الحاوية
(`eth0`) ولما أجاب أحد: تبقى اللوحة وDNS بلا استجابة. ولو كان ربط المضيف
`0.0.0.0:53`، لكنت تقدم DNS لكل الشبكة دون قصد.

لهذا يستخدم هذا الملف `docker/AdGuardHome.yaml` (مع `0.0.0.0` + `tor:9050`)
و**ليس** `config/AdGuardHome.template.yaml`، فهو ملف Windows ويستمع على

لذلك يستخدم هذا الملف التعريفي `docker/AdGuardHome.yaml` مع مشاركة مساحة أسماء الشبكة (`network_mode: "service:tor"`) مع `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`)، ما يضمن صفر تسريبات DNS خارج Tor و`fallback_dns: []`.
loopback.

## الفروق مع تثبيت Windows

| المكوّن | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH عبر Tor | نعم | نعم |
| DNSSEC | نعم | نعم |
| `.onion` عبر DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Watchdog ذاتي الإصلاح | نعم | لا (`restart: unless-stopped`) |
| Failsafe للشبكة | نعم | لا (healthchecks + `restart`) |
| Sentinela AI / الطُعم | نعم | غير منفّذ |
| GoodbyeDPI | نعم | لا ينطبق |

## ملاحظات

- يُضبط الوكيل عبر `http_proxy: socks5://tor:9050`؛ واسم `tor` تحله شبكة Docker
  الداخلية. `127.0.0.1:9050` **لن** يعمل هنا: داخل هذه الحاوية سيكون AdGuard
  نفسه.
- يُركّب `AdGuardHome.yaml` مع الكتابة لأن AdGuard يحفظ تغييرات الإعدادات
  فورًا (الفلاتر والقواعد). الملف مُدار في المستودع، لذا يمكنك رؤية الفرق بـ
  `git diff docker/AdGuardHome.yaml`.
- يحفظ `tor-data` عقد guard بين عمليات إعادة التشغيل؛ ولتجديدها:
  `docker compose down -v` (يحذف أيضًا ذاكرة AdGuard المؤقتة).
- الفحوص:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
