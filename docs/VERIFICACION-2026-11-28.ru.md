# Мониторинг и коррекция крепости - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Версия пакета: `2.0.4`.**

## Результаты

Полный комплект **23 / 23 усовершенствованных тестов** после коррекции
Неудачные ACL, Heartbeat, NetBIOS и надежные тесты DNS.

- **до этого:** 20/23.
- **после:** 23 / 23.
- Система **DNS:** `127.0.0.1` (AdGuard Home).
- Интернет **: Операция** через AdGuard/Tor `example.com` решает.
- Услуги **:** AdGuard Home, Tor SOCKS5 `9050`, DNS родом из Tor `5350`,
DoH `5336` Мост и активная сторожевая собака.
- Манифест **:** 38 файлов, регенерированных и разборчивых.
- **NetBIOS / SMBv1:** отключенный сброс остается выдающимся для
Изменение NetBIOS остается эффективным.

> **Важное примечание DNS:** в начале этого раунда адаптер
> Ethernet уже имел `127.0.0.1` в качестве DNS. Он пытался вернуться в DHCP.
> Уважайте условие не ручной настройки DNS, а Failsecure
> (`AdGuardHome_DNS_Failsafe`) повторно применяется и, кроме того, правила
> `AdGuard_Block_Outbound_DNS_UDP/TCP` Порт 53 для блокировки **любой**
> Программа. С DHCP система осталась без разрешения. с `127.0.0.1`
> Работает. `127.0.0.1` был сохранен, чтобы избежать взлома Интернета. Он не оставил
> Новая конфигурация: Это было предсуществующее состояние, которое сохраняет Неуверенность.

## Базовая линия

Первоначальная реализация:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

В доступе также было отказано, поскольку они читали `edition-hardening.report.json` и
`fortress.manifest.json` из учетной записи пользователя.

## Коренные причины и исправления

### 1. Старое сердцебиение (тест 13)

Причина **: Часовая собака** называлась `SYSTEM`. Обсуждение AdGuard's `permcheck`
Домой удаляет запись `SYSTEM` из каталога ACL после запуска, поэтому
В результате процесс перестал писать `watchdog.heartbeat`. Кроме того, задача
Был проведен `AdGuardHome_Fortress_Watchdog`.

**Исправление:**

- Watchdog и Guardian перерегистрировались с аккаунтом `ARCKANGEL\jpsca`
`LogonType = S4U` и `RunLevel = Highest`, а не `SYSTEM`.
- `watchdog.heartbeat` стал собственностью группы Администраторов и
Награждается письмом администраторам и читает пользователям, сохраняя
Пишите для системы.
- Повторно инициированный Watchdog Heartbeat проверялся по 10 с, а затем по 3 с в финальной комплектации.

### 2. Отклоненный доступ к манифесту и отчету (тест 21)

**Причина:** Диагноз JSON имел ACL, который не включал в себя чтение.
`BUILTIN\Usuarios` Люкс работает без подъема.

**Исправление:**

- `takeown /A` и `icacls` с Sids (`*S-1-5-32-545:R`)
`*S-1-5-32-544:F`, `*S-1-5-18:F`) и `fortress.manifest.json`,
`edition-hardening.report.json` и `network-hardening.state.json`
`watchdog.heartbeat`.
- Восстановление файлов `integrity-check.ps1 -Create` 38.
- Манифест и отчет можно читать без поднятия.

### 3. Выдающийся NetBIOS (тест 22)

Причина **:** The Hardening не удалось завершить, потому что
`network-hardening.state.json` не писал для администраторов.

**Исправление:**

- Статус ACL был исправлен и запущен
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` с выходом 0.
- Подогнали LLMNR, WPAD, NetBIOS на TCP/IP (1 адаптер) и сервер SMBv1.
- Серьги **:** перезагрузит NetBIOS и SMBv1
Военнослужащие Статус регистрации уже прав.

### 4. Хрупкие DNS-тесты (тесты 4, 5, 6 и 18)

Причина **:** - используется `Resolve-DnsName -QuickTimeout` и
`nslookup -port`, они ненадежны во всех версиях Windows.
давать ложноположительный результат или блокировку.

**Исправление:**

- В чеках используется `Test-FortressDnsQuery` `fortress-health.ps1`:
фактическая консультация DNS, явный тайм-аут, явный порт и RCODE.
- Тест 5 (`.onion`) и Тест 6 (NXDOMAIN) используют один и тот же зонд.
- Тест 18 использует зонд против порта 5335/5336, не полагаясь на `nslookup`.
- Тест 17 возвращает **WARN**, если DNS является автоматическим: Это активация.
Последний выдающийся, а не провал крепости. `127.0.0.1` возвращается.
- Обзор ложноположительных: Тест 1/3 отвергнутые связывания за пределами обратной связи
Тест 2 требует подтверждения `IsTor` с 3 повторными попытками и тайм-аутом 15 с (первый)
Схема Tor может занять некоторое время) Тест 14 требует активного Ненадежного Теста 16
Уведомить, если в Hash отсутствует Тест 19, если наблюдатель / опекун
Тест 21 показывает, остается ли `integrity-check.ps1`.

### 5. Сторожевой пес и Хранитель как система

Причина **:** AdGuard ACL удалит систему Guardian и Watchdog
Заканчивается разрешение на запись login / Heartbeat.

**Исправление:**

- `watchdog.ps1` и `install_fortress.ps1` записывают задачи с пользователями
В настоящее время (S4U, Highest), когда они не работают как система.
- Хранитель сохраняет логику возвышения, но больше не вынуждает Систему превращаться в
Регулярная установка.
- Сердечное биение записывается в начале каждого цикла.
Остановите сторожевую собаку.

### 6. `repair-system.ps1` меняет DNS без предупреждения

Причина **: Сценарий** каждый раз прикреплял `127.0.0.1` ко всем адаптерам IPv4
Это было сделано. Вот почему Ethernet оставался ручным.
Восстановление DHCP.

**Исправление:**

- Новый параметр `-SetSystemDns` Без него сценарий **не воспроизводит DNS** и уходит.
Сообщение в журнале.
- Окончательная активация должна быть явной:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Установщик продолжает устанавливать `127.0.0.1` как часть установки. Это его
Ожидаемое поведение крепости.

### 7. Автоматический DNS невозможен с правилами защиты от побега

Доказательства **:** после `Set-DnsClientServerAddress -ResetServerAddresses`
Интерфейс остался в `192.168.0.1` и DHCP, но:

- `Resolve-DnsName example.com` проводил время ожидания.
- `Resolve-DnsName example.com -Server 192.168.0.1` также проводил свое время.
- `Resolve-DnsName example.com -Server 9.9.9.9` также проводил свое время.
- `Resolve-DnsName example.com -Server 127.0.0.1` возвращается
  `104.20.23.154`.
- Журнал Фейлсайфа в 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` и другие
У `AdGuard_Block_Outbound_DNS_TCP` есть `Program = Any`, `RemoteAddress = Any`
`RemotePort = 53` блокирует все DNS, кроме обратной связи, которую посещает AdGuard.
Функциональный статус `127.0.0.1`. Безопасный
`AdGuardHome_DNS_Failsafe` (кроме `AdGuardHome_Fortress_Failsafe`)
Повторно подавать каждые несколько минут.

Решение **:** не деактивирует Failsafe или не открывает порт 53 без проверки
Для этого конфиденциальность оставит систему без разрешения или позволит утечку.

### 8. Контрольный тест DHCP (17): 48)

`test-dhcp-mode.ps1` был запущен с автоматической реставрацией в `finally`:

- `AdGuardHome_DNS_Failsafe`, Guardian и Watchdog были остановлены.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` временно деактивирован.
- Ethernet остался на DHCP с DNS `192.168.0.1`.
- TCP 53 от Roulter ответил `True`, но DNS-консультации были проведены в течение нескольких лет.
**отказался от** (`REFUSED`).
- Система и HTTPS не работают. Сценарий восстанавливает правила, задачи и
`127.0.0.1` немедленно.
- Пользователь явно одобрил окончательный статус `127.0.0.1`.

Вывод: роутер не предлагает удобный DNS; DHCP не может решить
Эта сеть не меняет маршрутизатор и не позволяет использовать публичный DNS. Государство
`127.0.0.1` является одобренным и функциональным.

## Репозиторные изменения

| Фицеро | Изменения |
|---|---|
| `scripts/test_fortress.ps1` | Реакционный DNS в 4 / 5 / 6 / 18 тестах Тест 1 / 2 / 3 / 14 / 16 / 19 / 21 без ложноположительных Honest WRNA в Тесте 17 |
| `scripts/watchdog.ps1` | Гардиан с пользователем S4U, когда он не верифицирован системой |
| `scripts/install_fortress.ps1` | Часы Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` и `set-adguard-upstreams.js` с пользователем S4U |
| `scripts/repair-system.ps1` | Консолидированный: ACL, правила входящего 3000/9050, задачи S4U, закаливание, DNS и многообразие. `-SetSystemDns` фиксированный `127.0.0.1` Без флага не трогать DNS |
| `scripts/test-dhcp-mode.ps1` | Диагноз DHCP с автоматическим восстановлением не является регулярным. |
| `docs/VERIFICACION-2026-11-28.md` | Этот документ |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Ссылки и диагностика |

Копии, размещенные в `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` и `repair-system.ps1`. Заплатки из а
устраняется только использование; Диагноз ДГКП живет только в репозитории и не
Копии для бега.

## Окончательные доказательства

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

Теперь Suite возвращает экзамен **0, только если `$passed -eq $total`**. Любой
`FAILED` или `WARN` продюсируют **EXIT 1** так, чтобы CI или сценарий не могли
Играйте за успех неполным набором. `repair-system.ps1` также выходит
**EXIT 1**, если AdGuard не решит проблему после ремонта.

Воспроизводимая команда:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Отправление спасено в [test-final-20261128.txt](test-final-20261128.txt) и в
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Пределы и последующие шаги

1. **перезагрузит Windows** для завершения NetBIOS / SMBv1. Сюита уже читается
Адаптер может сохранить NetBIOS до повторного запуска.
2. **Не бегать** `test-dhcp-mode.ps1` при использовании: деактивировано
Временные анти-побег правила для измерения DHCP. Она восстановлена.
Но это не сценарий производства. Окончательный DNS будет специально установлен
С `repair-system.ps1 -SetSystemDns`.
3. **Не деактивировать `AdGuardHome_DNS_Failsafe`** Без альтернативного плана: это его
Это сохраняет DNS в `127.0.0.1`, когда AdGuard отвечает.
4. Журнал **от AdGuard:** `C:\AdGuardHome\AdGuardHome.log` сохраняет входные данные
старый и в настоящее время сервис не пишет там Это не влияет на люкс. Если
требуется сервисная диагностика, обзор конфигурации `log.file`.
5. **GitHub:** опубликован в филиале `main`
`github.com/jpscalero/adguardhome-tor-dns-fortress` совместно с
2.0.4. Никакой тег не был создан или выпущен автоматически.

## Репозиторий и публикация

- Выход на пенсию: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, филиал `main`).
- Статус: Публикуется в `main` с обязательством версии 2.0.4. включает
Предыдущие изменения в крепости, ожидавшиеся на дереве.
- Никакой тег не был создан или выпущен автоматически. Выпуск GitHub генерируется
рабочий процесс `release.yml` при отправке на существующий тег.

## Как повернуть вспять

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Перед возвратом экспортируйте копию `AdGuardHome.yaml` и `config\.env`.
Манифест не заменяет резервную копию данных.
