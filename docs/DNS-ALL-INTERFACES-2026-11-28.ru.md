# DNS на всех интерфейсах (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Дата:** 2026-11-28
**Обновление:** 2026-11-30
**Область применения:** Windows 11, AdGuard Home + Tor + мост DoH/Tor

> **Текущее состояние:** на этой машине IPv6 отключён политикой
> (`DisabledComponents=255`), и на интерфейсах нет IPv6-адресов.
> Поэтому активная конфигурация использует IPv4 `127.0.0.1`; инструкции для IPv6
> в этом документе применяются только при включённом стеке IPv6.

## Проблема

Крепость закрепляла только IPv4 `127.0.0.1`. Wi-Fi сохранял DNS-сервер
маршрутизатора (`192.168.0.1`), а несколько интерфейсов, включая виртуальный Wi-Fi,
Bluetooth, отключённые адаптеры и host-only адаптер VirtualBox, сохраняли IPv6 DNS-серверы
`fec0:0:0:ffff::1/2/3`. Это оставляло маршрут, через который соединение могло
выполнять разрешение имён в обход AdGuard.

## Применяемая область действия

Настраивается **каждый не-loopback интерфейс хотя бы с одним адресом IPv4 или IPv6**,
даже если он отключён. Сюда входят:

- Ethernet и Wi-Fi.
- Виртуальные и скрытые адаптеры, такие как виртуальные интерфейсы Wi-Fi.
- Bluetooth.
- Отключённые адаптеры с адресом link-local.

Каждый интерфейс получает:

- IPv4: `127.0.0.1` (всегда).
- IPv6: `::1` только если стек IPv6 включён. При `DisabledComponents=255`
  IPv6 не затрагивается, так как нет доступных адресов для использования.

Псевдоинтерфейс loopback исключён, поскольку не является выходом в сеть.
Интерфейсы без IP-адреса (WAN Miniport, Teredo и т. п.) не затрагиваются.

## Изменения

| Файл | Изменение |
|---|---|
| `scripts/failsafe-dns.ps1` | Сохраняет IPv4 на каждом не-loopback интерфейсе с IP и добавляет IPv6 `::1`, если он включён; включает отключённый Wi-Fi. |
| `scripts/install_fortress.ps1` | Применяет `127.0.0.1` и, если IPv6 включён, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` применяет IPv4 и, где применимо, IPv6 к интерфейсам с IP. |
| `scripts/test_fortress.ps1` | Проверка 17 требует IPv4 `127.0.0.1`; при включённом IPv6 также требует `::1`, прослушивание на `::1:53` и реальный запрос. |

## Применение вручную

В консоли **с правами администратора**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Механизм failsafe изменяет DNS только в том случае, если AdGuard отвечает. Если AdGuard
не отвечает, он переходит в аварийный режим, чтобы не оставить машину без сети.

## Проверка

### 1. Конфигурация по интерфейсам

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Ожидаемый результат: каждый не-loopback интерфейс с IP-адресом показывает `127.0.0.1`
для IPv4 и, если IPv6 включён, `::1`. На интерфейсах с IP не должно оставаться
`192.168.0.1` или `fec0:...`. На этой машине IPv6 отключён, поэтому требуется
только IPv4.

### 2. AdGuard слушает на IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

Должен отображаться `127.0.0.1`, а при включённом IPv6 также `::1`; процессом-владельцем
должен быть `AdGuardHome`.

### 3. Реальный запрос по обоим протоколам

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

Запрос IPv4 должен вернуть запись A, не покидая машину. Запрос IPv6
применяется только при включённом стеке IPv6.

### 4. Полный набор тестов

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Проверка 17 должна показывать корректный IPv4 и, если IPv6 включён, также `::1`:

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Результат проверки

Проверено 2026-11-30: шесть не-loopback интерфейсов с IP-адресами используют
`127.0.0.1`; IPv6 отключён политикой, и IPv6-адреса на машине отсутствуют.
Полный набор тестов проходит 23/23 с проверкой 17, адаптированной под это состояние.

## Ограничения

- **Loopback:** исключён из конфигурации; не является маршрутом выхода.
- **Интерфейсы без IP:** не затрагиваются, так как не могут выполнять разрешение имён.
- **VPN:** VPN может навязывать собственный DNS при подключении. Если это происходит,
  проверьте его конфигурацию или добавьте явное исключение.
- **Аварийный режим:** если AdGuard перестаёт отвечать, failsafe устанавливает публичный
  IPv4 для восстановления сети и отключает правила защиты от утечек. Это режим
  восстановления, а не нормальное состояние.
- **Сети только с IPv6:** требуют включённого IPv6 и доступного IPv6-апстрима;
  текущий профиль использует локальный мост DoH/Tor или Tor DNSPort по IPv4.
- **Отключённый IPv6:** `::1` не настраивается, так как нет пригодного IPv6-адреса;
  утечки через этот протокол отсутствуют.

## Откат

Чтобы вернуть адаптеры к автоматическому получению DNS:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

После этого, если вы хотите сохранить защиту крепости, примените failsafe снова и
пересоздайте манифест целостности:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
