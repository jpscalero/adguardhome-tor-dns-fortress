# Профиль Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Репозиторий создан для Windows, потому что проблемы, которые он решает (порт 53
захвачен ICS, DoH браузера через политики, задачи SYSTEM), — это проблемы
Windows. В Linux ядро DNS+Tor работает так же, но с меньшим числом частей.

## Быстрый вариант: Docker

См. [`docker/README.md`](../docker/README.md). Запускает AdGuard Home + Tor с
панелью и DNS только на loopback.

## Нативный вариант

```bash
# 1. AdGuard Home (официальный установщик)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Усиленная конфигурация
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home смотрит на SOCKS5 Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Что меняется по сравнению с Windows

| Тема | Windows | Linux |
|---|---|---|
| Резервирование порта 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS системы | `Set-DnsClientServerAddress` | `/etc/resolv.conf` или NetworkManager |
| Правила против утечек | `New-NetFirewallRule` | `nftables`/`iptables` |
| Службы | Планировщик задач | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Пока не портированы (см. `ROADMAP-5.0.0.md`, этап `3.0.0`) |
| GoodbyeDPI | Да | Не применимо |

## Правила против утечек с `nftables` (`scripts/linux/nftables-fortress.sh`)

Скрипт [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
создаёт и обслуживает изолированную таблицу `inet fortress`, эквивалент правил
брандмауэра Windows (`udp/53`, `tcp/53`, `tcp/853` и `udp/5353` блокируются вне
loopback), разрешая выход к relay только числовому UID Tor:

```bash
# Предпросмотр без изменения системы (находит id -u debian-tor или использует --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Проверка синтаксиса через nft --check -f без применения изменений
./scripts/linux/nftables-fortress.sh --check

# Применить правила (сохраняет /etc/nftables.d/fortress.nft и загружает table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Посмотреть состояние или удалить таблицу
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Доступные параметры: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user ПОЛЬЗОВАТЕЛЬ` (или переменные `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Скрипт **не** редактирует `/etc/nftables.conf`
автоматически; чтобы правила сохранялись после перезагрузки, добавьте вручную
`include "/etc/nftables.d/fortress.nft"` в `/etc/nftables.conf` и включите
службу через `sudo systemctl enable --now nftables`.

## Предупреждение

Профиль Linux **не** проверен с той же глубиной, что и Windows.
Если используете его в продакшене, откройте issue с тем, что не работает.
