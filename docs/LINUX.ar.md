# ملف Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

وُلد المستودع لنظام Windows لأن المشكلات التي يحلها (المنفذ 53
المختطف بواسطة ICS، وDoH المتصفح عبر السياسات، ومهام SYSTEM) هي مشكلات
Windows. في Linux يعمل نواة DNS+Tor بالطريقة نفسها، بمكوّنات أقل.

## الخيار السريع: Docker

انظر [`docker/README.md`](../docker/README.md). يشغّل AdGuard Home + Tor مع
اللوحة وDNS على loopback فقط.

## الخيار الأصلي

```bash
# 1. AdGuard Home (المثبّت الرسمي)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. تكوين مقوّى
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home يشير إلى SOCKS5 الخاص بـ Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## ما يتغير مقارنة بـ Windows

| الموضوع | Windows | Linux |
|---|---|---|
| حجز المنفذ 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS النظام | `Set-DnsClientServerAddress` | `/etc/resolv.conf` أو NetworkManager |
| قواعد منع التسرب | `New-NetFirewallRule` | `nftables`/`iptables` |
| الخدمات | مجدول المهام | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | لم يُنقل بعد (انظر `ROADMAP-5.0.0.md`, محطة `3.0.0`) |
| GoodbyeDPI | نعم | غير قابل للتطبيق |

## قواعد منع التسرب مع `nftables` (`scripts/linux/nftables-fortress.sh`)

ينشئ السكربت [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
جدولًا معزولًا `inet fortress` ويديره، وهو مكافئ لقواعد
جدار حماية Windows (`udp/53` و`tcp/53` و`tcp/853` و`udp/5353` محجوبة خارج
loopback)، ويسمح بالخروج إلى relays فقط لـ UID الرقمي لـ Tor:

```bash
# معاينة دون تغيير النظام (يحل id -u debian-tor أو يستخدم --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# التحقق من الصياغة عبر nft --check -f دون تطبيق التغييرات
./scripts/linux/nftables-fortress.sh --check

# تطبيق القواعد (يحفظ /etc/nftables.d/fortress.nft ويحمّل table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# الاستعلام عن الحالة أو حذف الجدول
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

الخيارات المتاحة: `--dry-run` و`--check` و`--apply` و`--remove` و`--status`
و`--tor-uid N` و`--tor-user المستخدم` (أو المتغيرات `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). السكربت **لا** يعدّل `/etc/nftables.conf`
تلقائيًا؛ لجعله دائمًا بعد إعادة التشغيل، أضف يدويًا
`include "/etc/nftables.d/fortress.nft"` في `/etc/nftables.conf` وفعّل
الخدمة بـ `sudo systemctl enable --now nftables`.

## تنبيه

لم يُختبر ملف Linux **بنفس** العمق الذي اختُبر به ملف Windows.
إذا استخدمته في الإنتاج، افتح issue بما يفشل.
