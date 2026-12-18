# DNS на всех интерфейсах (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Дата:** 2026-11-28
Обновление **:** 2026-11-30
Область **:** Windows 11, AdGuard Home + Tor + DoH / Tor Bridge

> **Текущее состояние:** Этот компьютер имеет IPv6 отключен полисом
> (`DisabledComponents=255`) и IPv6-адреса в интерфейсах отсутствуют. Для
> активная конфигурация IPv4 `127.0.0.1`; Инструкции IPv6
> Этот документ применяется только в том случае, если включена куча IPv6.

## Проблема

В крепости установлен только IPv4 `127.0.0.1`. WIFI сохранила DNS
маршрутизатор (`192.168.0.1`) и несколько интерфейсов, включая виртуальный WiFi;
Bluetooth, отключенные адаптеры и единственный адаптер хостела VirtualBox
Они использовали Ipv6 `fec0:0:0:ffff::1/2/3` DNS. Это оставляет путь
Подключение может быть решено вне AdGuard.

## Сфера применения

* Все интерфейсы, имеющие хотя бы один
IPv6 ** адрес, даже если они отключены. Это включает в себя:

- Ethernet и WiFi.
- Виртуальные и скрытые адаптеры, такие как виртуальные интерфейсы WiFi.
- Bluetooth.
- Подключенные адаптеры с линк-локальным направлением.

Каждый интерфейс получает:

- IPv4: `127.0.0.1` (всегда).
- IPv6: `::1`, только если включена куча IPv6. с
`DisabledComponents=255` не касается IPv6, потому что нет адреса для использования.

Псевдоинтерфейс обратной связи исключен, потому что он не является выходом сети. The
Интерфейсы без IP-адреса (WAN Miniport, Teredo и др.) не затрагиваются.

## Изменения

| Фицеро | Изменения |
|---|---|
| `scripts/failsafe-dns.ps1` | Поддерживает IPv4 во всех интерфейсах без петли с IP и добавляет IPv6 `::1`, если включен бесплатный Wi-Fi. |
| `scripts/install_fortress.ps1` | Примените `127.0.0.1` и, если включен IPv6, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` применяет IPv4 и, при необходимости, IPv6 к IP-интерфейсам. |
| `scripts/test_fortress.ps1` | Тест 17 требует IPv4 `127.0.0.1` с включенным IPv6 также требует `::1`, прослушивания `::1:53` и фактической консультации. |

## Ручное применение

На консолях **High**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Failsafe меняет DNS только в случае ответа AdGuard. Если AdGuard не ответит,
Войдите в аварийный режим, чтобы не оставлять оборудование без сети.

## проверка

### 1. Конфигурация интерфейса

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Ожидаемый результат: Каждый интерфейс no-loopback с IP-дисплеями `127.0.0.1`
IPv4 и, если включен IPv6, `::1`. `192.168.0.1` и
`fec0:...` в IP интерфейсе. На этом компьютере IPv6 он также отключен.
Требуется только IPv4.

### 2. AdGuard будет слушать IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` должен появиться, и если IPv6 был активирован, то должен появиться и `::1`. процесс
Владельцем должен быть `AdGuardHome`.

### 3. Реакционная консультация с обоими протоколами

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

Консультация по IPv4 должна возвращать ответ А, не покидая оборудования. The
Проверка IPv6 применяется только в том случае, если включена куча IPv6.

### 4. Полный комплект

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Проверка 17 должна отображать IPv4 правильно, и если включен IPv6,
Также `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Результаты испытаний

Проверка 2026-11-30: 6 интерфейсов no-loopback с использованием IP
`127.0.0.1` IPv6 отключен политикой и нет IPv6 адресов
Команда. Полный набор проходит 23 / 23 с чеком 17, адаптированным к этому.
статус.

## пределы

- **Loopback:** исключается из конфигурации. Это не выходной маршрут.
- Интерфейсы **без IP** нельзя трогать, потому что они не могут быть решены.
- **VPN:** VPN может использовать свой собственный DNS путем подключения. Если это так, мы должны
Просмотрите свои настройки или добавьте явное исключение.
- **Режим экстренной помощи:** Если AdGuard перестанет отвечать, Failsecure выпустит IPv4
Для восстановления сети и деактивации анти-побега. Это способ
восстановления, а не нормального состояния.
- Сети **IPv6:** требует наличия IPv6 и доступного IPv6
В текущем профиле используется мост DoH/Tor local или Tor DNSPort для IPv4.
- **IPv6 отключен:** не конфигурируется `::1` Потому что нет направления
IPv6 не выходит из этого протокола.

## Возвращение

Для возврата адаптеров в автоматический DNS:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Затем, если вы хотите сохранить крепость, снова нанесите отказоустойчивость и
Чтобы восстановить целостность манифеста:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
