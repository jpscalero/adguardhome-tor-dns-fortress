# Проверка и исправления Fortress — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Версия пакета: `2.0.4`.**

## Результат

Полный набор тестов завершился с результатом **23/23 тестов пройдено** после
исправления сбоев ACL, heartbeat, NetBIOS и устойчивости DNS-тестов.

- **До:** 20/23.
- **После:** 23/23.
- **Системный DNS:** `127.0.0.1` (AdGuard Home).
- **Интернет:** работает через AdGuard/Tor; `example.com` разрешается.
- **Службы:** AdGuard Home, Tor SOCKS5 `9050`, нативный DNS Tor `5350`, DoH-мост
  `5336` и watchdog активны.
- **Манифест:** 38 файлов, пересоздан и доступен для чтения.
- **NetBIOS/SMBv1:** отключены; требуется перезагрузка, чтобы изменение NetBIOS
  полностью вступило в силу.

> **Важное примечание о DNS:** в начале этого цикла у адаптера Ethernet уже был
> указан `127.0.0.1` в качестве DNS. Была предпринята попытка вернуть его на DHCP,
> чтобы соблюсти условие не задавать DNS вручную, но отказоустойчивый механизм
> (`AdGuardHome_DNS_Failsafe`) снова применил его, а кроме того, правила
> `AdGuard_Block_Outbound_DNS_UDP/TCP` блокируют порт 53 для **любой** программы.
> При DHCP система оставалась без разрешения имён; с `127.0.0.1` оно работает.
> `127.0.0.1` был сохранён, чтобы не нарушать доступ в интернет. Новой
> конфигурации создано не было: это было исходное состояние, которое поддерживает
> отказоустойчивый механизм.

## Базовое состояние

Первоначальный запуск:

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

Также при чтении `edition-hardening.report.json` и `fortress.manifest.json`
из-под учётной записи пользователя возникали ошибки отказа в доступе.

## Первопричины и исправления

### 1. Устаревший heartbeat (тест 13)

**Причина:** watchdog запускался от имени `SYSTEM`. Проверка `permcheck` в
AdGuard Home при запуске удаляет запись `SYSTEM` из ACL каталога, из-за чего
процесс больше не мог записывать `watchdog.heartbeat`. Кроме того, задача
`AdGuardHome_Fortress_Watchdog` была остановлена.

**Исправление:**

- Watchdog и guard перерегистрированы с учётной записью `ARCKANGEL\jpsca`, с
  `LogonType = S4U` и `RunLevel = Highest`, а не от имени `SYSTEM`.
- Владельцем `watchdog.heartbeat` стала группа Administrators с правом записи
  для Administrators и чтения для Users, с сохранением права записи для SYSTEM.
- Watchdog перезапущен; heartbeat проверен через 10 с, а затем через 3 с в
  финальном прогоне.

### 2. Отказ в доступе к манифесту и отчёту (тест 21)

**Причина:** диагностические JSON-файлы имели ACL, в котором отсутствовало право
чтения для `BUILTIN\Users`; набор тестов запускается без повышения привилегий.

**Исправление:**

- `takeown /A` и `icacls` с SID (`*S-1-5-32-545:R`, `*S-1-5-32-544:F`,
  `*S-1-5-18:F`) для `fortress.manifest.json`, `edition-hardening.report.json`,
  `network-hardening.state.json` и `watchdog.heartbeat`.
- Манифест пересоздан с помощью `integrity-check.ps1 -Create`; 38 файлов.
- Манифест и отчёт теперь доступны для чтения без повышения привилегий.

### 3. Ожидающий NetBIOS (тест 22)

**Причина:** усиление защиты не могло завершиться, так как у
`network-hardening.state.json` не было права записи для Administrators.

**Исправление:**

- Исправлен ACL файла состояния и выполнен
  `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` с кодом выхода 0.
- Отключены LLMNR, WPAD, NetBIOS поверх TCP/IP (1 адаптер) и сервер SMBv1.
- **Ожидается:** перезагрузка, чтобы NetBIOS и SMBv1 полностью вступили в силу;
  состояние реестра уже корректно.

### 4. Хрупкие DNS-тесты (тесты 4, 5, 6 и 18)

**Причина:** набор тестов использовал `Resolve-DnsName -QuickTimeout` и
`nslookup -port`, которые ненадёжно работают в разных версиях Windows и могли
приводить к ложным срабатываниям или зависаниям.

**Исправление:**

- Проверки используют `Test-FortressDnsQuery` из `fortress-health.ps1`:
  реальный DNS-запрос, явный таймаут, явный порт и RCODE.
- Тест 5 (`.onion`) и тест 6 (NXDOMAIN) используют ту же проверку.
- Тест 18 использует проверку на порту 5335/5336, не завися от `nslookup`.
- Тест 17 возвращает **WARN**, если DNS настроен автоматически: это ожидающая
  финальная активация, а не сбой Fortress. С `127.0.0.1` он возвращает OK.
- Проверка на ложные срабатывания: тесты 1/3 отклоняют привязки вне loopback;
  тест 2 требует подтверждения `IsTor` с 3 повторами и таймаутом 15 с (первая
  цепочка Tor может строиться некоторое время); тест 14 требует активного
  отказоустойчивого механизма; тест 16 предупреждает при отсутствии хэша;
  тест 19 предупреждает, если watchdog/guard отключены; тест 21 предупреждает
  при отсутствии `integrity-check.ps1`.

### 5. Watchdog и guard от имени SYSTEM

**Причина:** ACL AdGuard удаляет SYSTEM; guard и watchdog могли остаться без
прав на запись журналов и heartbeat.

**Исправление:**

- `watchdog.ps1` и `install_fortress.ps1` регистрируют задачи с текущим
  пользователем (S4U, Highest), если запуск выполняется не от имени SYSTEM.
- Guard сохраняет логику повышения привилегий, но больше не принуждает к
  использованию SYSTEM при обычной установке.
- Heartbeat записывается в начале каждого цикла; ошибка записи не останавливает
  watchdog.

### 6. `repair-system.ps1` менял DNS без предупреждения

**Причина:** скрипт при каждом запуске закреплял `127.0.0.1` на каждом
адаптере IPv4. Именно поэтому Ethernet оставался на ручной настройке после
восстановления DHCP.

**Исправление:**

- Новый параметр `-SetSystemDns`. Без него скрипт **не трогает DNS** и оставляет
  сообщение в журнале.
- Финальная активация должна быть явной:
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Установщик по-прежнему закрепляет `127.0.0.1` как часть установки; это
  ожидаемое поведение Fortress.

### 7. Автоматический DNS нежизнеспособен при правилах защиты от утечек

**Подтверждение:** после `Set-DnsClientServerAddress -ResetServerAddresses`
интерфейс получил адрес `192.168.0.1` при активном DHCP, однако:

- `Resolve-DnsName example.com` завершился по таймауту.
- `Resolve-DnsName example.com -Server 192.168.0.1` также завершился по таймауту.
- `Resolve-DnsName example.com -Server 9.9.9.9` также завершился по таймауту.
- `Resolve-DnsName example.com -Server 127.0.0.1` вернул `104.20.23.154`.
- Журнал отказоустойчивого механизма в 17:40 показал:
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

Правила `AdGuard_Block_Outbound_DNS_UDP` и `AdGuard_Block_Outbound_DNS_TCP`
имеют параметры `Program = Any`, `RemoteAddress = Any` и `RemotePort = 53`; они
блокируют весь DNS-трафик, кроме loopback, на котором слушает AdGuard. Поэтому
рабочим состоянием является `127.0.0.1`. Отказоустойчивый механизм
`AdGuardHome_DNS_Failsafe` (отличный от отключённого
`AdGuardHome_Fortress_Failsafe`) повторно применяет его каждые несколько минут.

**Решение:** не отключать этот отказоустойчивый механизм и не открывать порт 53
без проверки конфиденциальности; это оставило бы систему без разрешения имён
или допустило бы утечки.

### 8. Контролируемый тест DHCP (17:48)

Был запущен `test-dhcp-mode.ps1` с автоматическим восстановлением в блоке
`finally`:

- `AdGuardHome_DNS_Failsafe`, guard и watchdog были приостановлены.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` были временно отключены.
- Ethernet был переведён на DHCP с DNS `192.168.0.1`.
- Порт TCP 53 маршрутизатора ответил `True`, но DNS-запросы были **отклонены**
  (`REFUSED`).
- Система и HTTPS не работали; скрипт немедленно восстановил правила, задачи и
  `127.0.0.1`.
- Пользователь явно одобрил итоговое состояние `127.0.0.1`.

Вывод: маршрутизатор не предоставляет пригодный к использованию DNS; DHCP не
может выполнять разрешение имён в этой сети без смены маршрутизатора или
разрешения прямого публичного DNS. Состояние `127.0.0.1` является одобренным
и единственно рабочим.

## Изменения в репозитории

| Файл | Изменение |
|---|---|
| `scripts/test_fortress.ps1` | Реальная DNS-проверка в тестах 4/5/6/18; тесты 1/2/3/14/16/19/21 без ложных срабатываний; честный WARN в тесте 17 |
| `scripts/watchdog.ps1` | Guard с пользователем S4U, если не SYSTEM; проверка существующего heartbeat |
| `scripts/install_fortress.ps1` | Копирует `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` и `set-adguard-upstreams.js`; watchdog с пользователем S4U |
| `scripts/repair-system.ps1` | Консолидировано: ACL, входящие правила 3000/9050, задачи S4U, усиление защиты, ожидание DNS и манифест. `-SetSystemDns` закрепляет `127.0.0.1`; без флага DNS не затрагивается |
| `scripts/test-dhcp-mode.ps1` | Диагностика DHCP с автоматическим восстановлением; не является частью штатной среды выполнения |
| `docs/VERIFICACION-2026-11-28.md` | Этот документ |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Ссылки и диагностика |

Развёрнутые копии в `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` и `repair-system.ps1`. Временные патчи были
удалены; диагностика DHCP находится только в репозитории и не копируется в
рабочую среду.

## Итоговые доказательства

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

Набор тестов теперь возвращает **exit 0 только если `$passed -eq $total`**.
Любой статус `FAILED` или `WARN` приводит к **exit 1**, поэтому CI или скрипт не
сможет интерпретировать неполный прогон как успешный. `repair-system.ps1` также
завершается с **exit 1**, если AdGuard не разрешает имена после восстановления.

Воспроизведённая команда:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Вывод сохранён в [test-final-20261128.txt](test-final-20261128.txt) и в
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Ограничения и дальнейшие шаги

1. **Перезагрузите Windows**, чтобы завершить применение настроек
   NetBIOS/SMBv1. Набор тестов уже считывает корректное состояние, но адаптер
   может сохранять NetBIOS до перезагрузки.
2. **Не запускайте** `test-dhcp-mode.ps1` в рабочее время: он временно
   отключает правила защиты от утечек для проверки DHCP. Он восстанавливает
   настройки сам, но не является производственным скриптом. Итоговый DNS
   задаётся намеренно через `repair-system.ps1 -SetSystemDns`.
3. **Не отключайте `AdGuardHome_DNS_Failsafe`** без альтернативного плана:
   именно он удерживает DNS на `127.0.0.1`, пока AdGuard отвечает.
4. **Журнал AdGuard:** `C:\AdGuardHome\AdGuardHome.log` хранит старые записи, и
   текущая служба туда не пишет; это не влияет на набор тестов. Если нужна
   диагностика службы, проверьте конфигурацию `log.file`.
5. **GitHub:** опубликовано в ветке `main` репозитория
   `github.com/jpscalero/adguardhome-tor-dns-fortress` с коммитом версии 2.0.4.
   Тег или релиз автоматически не создавались.

## Репозиторий и публикация

- Удалённый репозиторий:
  `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git` (`origin`,
  ветка `main`).
- Статус: опубликовано в `main` с коммитом версии 2.0.4; включает предыдущие
  изменения Fortress, ожидавшие в дереве.
- Тег или релиз автоматически не создавались. Релиз GitHub генерируется рабочим
  процессом `release.yml` при запуске по существующему тегу.

## Как откатить изменения

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Перед откатом экспортируйте копию `AdGuardHome.yaml` и `config\.env`; манифест
не заменяет резервную копию данных.

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
