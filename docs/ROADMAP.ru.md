# План развития

[English](ROADMAP.en.md) · [Español](ROADMAP.md) · [Français](ROADMAP.fr.md) · [Deutsch](ROADMAP.de.md) · [Português](ROADMAP.pt.md) · [Italiano](ROADMAP.it.md) · [Polski](ROADMAP.pl.md) · [Русский](ROADMAP.ru.md) · [中文](ROADMAP.zh.md) · [العربية](ROADMAP.ar.md) · [Ελληνικά](ROADMAP.el.md) · [Svenska](ROADMAP.sv.md)

> План по версиям с критериями выхода: [ROADMAP-3.0.0.md](ROADMAP-3.0.0.md).

Сделанное — в `CHANGELOG.md`. Здесь только то, чего **не хватает**, по реальному влиянию и с причиной.

## Этап 5 — Независимость от третьих сторон

- [x] **Рекурсивный профиль с `unbound`**: разрешение от корня без делегирования
      Quad9/Cloudflare. Реализовано в `config/unbound.conf.template` и
      `scripts/setup-unbound.ps1` (loopback, DNSSEC, без журнала запросов).
- [x] **Выбор профиля** (`tor` / `privacy` / `speed` / `censorship`):
      `scripts/apply-dns-profile.ps1` переписывает блок upstream с
      резервной копией, проверкой и откатом.
- [x] **Плановая ротация upstream** с проверкой, что новый отвечает
      до переключения (`scripts/rotate-upstream.ps1`, DNSSEC + откат,
      opt-in с `UPSTREAM_ROTATION=1`).

## Этап 6 — Наблюдаемость без телеметрии

- [ ] Статическая локальная панель (HTML + JSON) с задержкой, попаданиями, состоянием Tor и
      последними оповещениями сторожевого модуля.
- [ ] Экспортёр метрик для Prometheus (только локально, без выхода).
- [x] Оповещения через `ntfy`/Telegram, когда конвейер падает или Tor меняет цепь
      (`scripts/fortress-alerts.ps1`, opt-in, без данных запросов).

## Этап 7 — Покрытие тестами

- [ ] Тесты скриптов PowerShell с Pester (failsafe, ACL, установщик
      `-DryRun`).
- [ ] Интеграционные тесты в виртуальной машине Windows с имитацией сети.
- [ ] Проверка идемпотентности `install_fortress.ps1` (два запуска не должны
      дублировать задачи и правила).

## Этап 8 — Охват

- [ ] Реальный паритет с Linux: юниты `systemd` для watchdog и failsafe, без Docker.
- [ ] Поддержка Raspberry Pi / OpenWrt как резолвера всей сети.
- [ ] Руководство по роутеру: DHCP, гостевой VLAN и DNS для каждого устройства.

## Отклонённые идеи (и почему)

- **Блокировать QUIC/UDP 443**: ломает YouTube и большую часть современного веба.
- **Двойной VPN поверх Tor**: добавляет задержку, не улучшая реальную анонимность.
- **Маскировать трафик сторожевого модуля**: бесполезно, если режим `aggregate` уже не
  отправляет домен.
