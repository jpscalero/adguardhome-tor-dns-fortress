# Анализатор в реальном времени

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` каждую минуту проверяет DNS-крепость и исправляет
известные сбои. Он не отправляет почту, не открывает собственные исходящие
соединения и не содержит учётных данных.

## Что проверяет

| Область | Проверка |
|---|---|
| Службы | `AdGuardHome`, `tor` и `GoodbyeDPI` |
| Локальный DNS | Реальный запрос к `127.0.0.1:53` по UDP и TCP |
| Tor | SOCKS `9050` и DNSPort `5350` |
| Мост 5336 | Только если `AdGuardHome.yaml` указывает его как upstream |
| Система | Адаптеры не-loopback с `127.0.0.1`, IPv6 и правила anti-leak |
| Работа | Heartbeat watchdog, CPU, RAM и свободное место на `C:` |
| Утечки | Соединения AdGuard к 53/443/853 вне loopback |

## Автоматические исправления

Анализатор вносит только ограниченные изменения и записывает каждое из них:

- Запускает остановленные службы.
- Возвращает `127.0.0.1` на адаптеры, где он пропал.
- Включает снова правила брандмауэра `AdGuard_Block_*`.
- Если мост 5336 настроен, но не работает, а `5350` отвечает, меняет upstream на
  `127.0.0.1:5350` с резервной копией и проверкой `--check-config`.
- После двух циклов с неработающим DNS перезапускает AdGuard с паузой пять
  минут, чтобы не зациклиться.
- В конце очищает кэш DNS.

Он не меняет `protection_enabled`, не включает Safe Browsing, не трогает списки
фильтров и не отключает брандмауэр.

## Состояние и запуск

```powershell
# Один запуск вручную
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Только анализ, без исправлений
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

Задача `AdGuardHome_Fortress_Analyzer` работает каждую минуту от текущей
учётной записи в S4U, с скрытым окном, одним экземпляром и лимитом пять минут.
Установщик её регистрирует, деинсталлятор удаляет.

Файлы:

| Путь | Содержимое |
|---|---|
| `data/analyzer-state.json` | Последнее состояние, сбои, метрики и исправления |
| `data/analyzer-events.jsonl` | История оповещений и исправлений |
| `analyzer.log` | Журнал с ротацией при 2 МБ |

Состояние не содержит паролей и содержимого DNS-запросов.

## Когда пишет оповещение

- Первый цикл после установки или после смены состояния.
- Смена состояния (`healthy`/`degraded`).
- Изменение в списке сбоев или предупреждений.
- Напоминание каждые 30 минут, если состояние не меняется.

Оповещения остаются в `data/analyzer-events.jsonl`; они не отправляются ни на
какой ящик. Ошибка записи события не останавливает ни исправление, ни анализ.

## Ограничения

- Анализатор не заменяет SIEM, EDR или внешний мониторинг. Если компьютер
  выключен, анализа нет.
- Он может перезапускать службы. Если вы ищете причину сбоя, используйте
  `-NoRepair`, чтобы наблюдать без вмешательства.
- Изменения upstream проверяются через `AdGuardHome.exe --check-config` и
  откатываются, если YAML неверен.

## Откат

```powershell
# Остановить и удалить задачу анализатора
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

Полный деинсталлятор уже удаляет задачу. Не удаляйте `AdGuardHome.yaml` и
правила anti-leak, чтобы «вернуться назад»: используйте
`scripts\uninstall_fortress.ps1`.
