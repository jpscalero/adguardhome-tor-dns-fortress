# 🏛️ Многоуровневая архитектура безопасности и приватности

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Схема потока данных

```mermaid
flowchart TD
    subgraph Host ["💻 Локальный хост (Windows 11)"]
        Browser["🌐 Браузер (Brave / Chrome / Firefox)"]
        Decoy["🎲 Шум DNS-приманки (decoy_dns.js)"]
        Apps["📦 Системные приложения"]

        Browser -->|UDP/TCP-запрос 0 мс| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Джиттер трафика приманки 20-55 с| AGH
        Apps -->|UDP/TCP-запрос 0 мс| AGH

        subgraph LocalDefense ["🧠 Локальные модули защиты"]
            Centinela["🤖 ИИ-страж (ai_dns_guard.js)<br/>• Энтропия DGA по Шеннону<br/>• Обнаружение C2-маяков<br/>• Внедрение правил NXDOMAIN"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Сканирование Nmap, SSH, RDP<br/>• Утечки DNS/DoT, WPAD, mDNS"]
            Watchdog["🐕 Самовосстанавливающийся watchdog (watchdog.ps1)<br/>• Мониторинг служб (Tor, AGH, GDPI, SnortIDS)<br/>• Арбитраж порта 53"]
            Cache["⚡ Оптимистичный кэш RAM<br/>• 32 МБ RAM (~100 тыс. записей)<br/>• Оптимистичный TTL 1 мин - 24 ч"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Наблюдает и восстанавливает автоматически| AGH
        Watchdog -.->|Наблюдает и восстанавливает автоматически| TorProxy
        Watchdog -.->|Наблюдает и восстанавливает автоматически| GDPI
        Watchdog -.->|Наблюдает и восстанавливает автоматически| Snort
        Snort -->|Оповещения DPAPI через SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Уровень антиинспекции (ядро ОС)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• TCP-сегментация SNI-пакетов<br/>• Поддельный заголовок Host<br/>• Обфускация SNI"]
    end

    subgraph AnonymityLayer ["🧅 Уровень анонимизации (сеть Tor)"]
        DoHBridge["🔌 Мост DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Шлюз Tor SOCKS5 (127.0.0.1:9050)"]
        OnionDNS["🧅 Встроенный DNS-резолвер Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Внешняя сеть (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 основной + резервный Cloudflare через Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + проверенный DNSSEC"]
        OnionNet["🧅 Сеть Tor (скрытые службы .onion)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|Запросы .onion| OnionDNS
    TorProxy -->|Шифрованный туннель из 3 прыжков| Resolvers
    OnionDNS --> OnionNet
```

---

## Основные принципы проекта

### 1. Устойчивость к утечкам (политика нулевых утечек)
* **EDNS Client Subnet (ECS) отключён**: ни ваш публичный IP, ни подсеть провайдера не передаются в DNS-заголовках серверам назначения.
* **Принудительная блокировка AAAA**: там, где у провайдера или VPN нет полного туннеля IPv6, запросы IPv6 сразу отменяются, чтобы не обходить неразмеченные DNS-запросы.
* **Refuse ANY**: запросы типа `ANY` отклоняются автоматически, чтобы не допустить DNS-усиления и разведки инфраструктуры.

### 2. Анонимизация через несколько прыжков
* Ни один вышестоящий DNS-резолвер не знает настоящий IP пользователя. Все пакеты DoH идут через цепь Tor (3 прыжка: Entry Guard -> Middle Relay -> Exit Relay).
* Запросы к швейцарским и австрийским серверам идут в режиме **Конкурентного параллелизма** (`parallel`): принимается самый быстрый криптографически проверенный ответ (DNSSEC).

### 3. Обход глубокой инспекции (anti-DPI)
* **GoodbyeDPI** работает на уровне пакетов в ядре Windows через `WinDivert`. Он режет начальный TLS-хендшейк и вставляет сдвинутые SNI-пакеты, чтобы нейтрализовать любой государственный, корпоративный или провайдерский брандмауэр, который пытается записывать запросы или блокировать сайты.

### 4. Страж AI и трафик-приманка
* **`ai_dns_guard.js`**: постоянно смотрит журнал запросов в памяти. Считает энтропию Шеннона, чтобы найти DGA-домены (типичные для вредоносных программ), и анализирует стандартное отклонение интервалов времени, чтобы нейтрализовать периодические beacon троянов C2.
* **`decoy_dns.js`**: периодически отправляет запросы к академическим, культурным и open-source доменам со случайным jitter, чтобы мешать анализу профиля и временной корреляции трафика.

---

## Собственный рекурсивный профиль (фаза 5)

Профиль по умолчанию (`tor`) использует локальный мост, чтобы AdGuard Home не
открывал прямых DNS-соединений:

```text
Приложение -> 127.0.0.1:53 (AdGuard Home)
           -> 127.0.0.1:5336 (doh-tor-bridge.js)
           -> 127.0.0.1:9050 (Tor SOCKS5)
           -> 9.9.9.9:443 (Quad9 DoH основной) / 1.1.1.1:443 (резерв)
```

* `http_proxy` покрывает только HTTP-клиент AdGuard (списки, обновления);
  `dnsproxy` не поддерживает `socks5://` в upstream. С Tor говорит мост;
  AdGuard использует только loopback.
* Мост проверяет сертификат TLS (`dns.quad9.net` / `cloudflare-dns.com`),
  передаёт бит DO, добавляет *EDNS0 Padding* RFC 8467 и не решает имена вне Tor.
  `.onion` остаётся на `127.0.0.1:5350`.
* Прямого резерва нет: если мост падает, DNS закрывается. Watchdog и задача
  `AdGuardHome_Fortress_DoHBridge` перезапускают его.

Профиль `privacy` убирает зависимость от Quad9:

```text
Приложение -> 127.0.0.1:53 (AdGuard Home)
           -> 127.0.0.1:5335 (рекурсивный Unbound)
           -> корень DNS -> TLD -> авторитетный
```

* **Unbound** слушает только loopback, проверяет DNSSEC от корня, применяет
  qname minimisation и не пишет журнал запросов.
* **Без третьих сторон**: ни один промежуточный резолвер не видит картину;
  только авторитетные серверы каждого домена, что и так часть обычного
  разрешения в Интернете.
* **Цена**: больше задержка на холодную (несколько запросов на новое имя) и
  зависимость от выхода 53/UDP. Кэш AdGuard Home по-прежнему поглощает
  повторные запросы.
* **Переключение**: `scripts/apply-dns-profile.ps1` перезаписывает только блок
  `FORTRESS-UPSTREAM`, проверяет через `AdGuardHome.exe --check-config` и
  откатывает при ошибке. `-Profile tor` возвращает мост DoH; `-Profile privacy`
  использует Unbound на 5335.

## Слой защиты от вмешательства

Крепость исходит из того, что компьютер может быть захвачен случайным
вредоносным ПО, но не атакующим с полным контролем ядра:

| Контроль | Скрипт | Эффект |
|---|---|---|
| ACL только на чтение | `protect-fortress.ps1` | Пользователи не пишут скрипты, лаунчеры и конфигурацию |
| Восстановление служб | `protect-fortress.ps1` | `sc failure` перезапускает AdGuardHome, tor, GoodbyeDPI и unbound |
| Watchdog с повтором | `install_fortress.ps1` | Если его убили, Планировщик запустит его за ≤ 5 мин |
| Страж | `watchdog-guard.ps1` | Каждые 10 мин чинит heartbeat, службы, правила и хеши |
| Целостность | `integrity-check.ps1` | Манифест SHA256 и восстанавливаемая базовая копия |
| Входящий брандмауэр | `protect-fortress.ps1` | Панель, SOCKS, control, DNSPort и Unbound закрыты наружу |

Никакой локальный контроль не остановит злого администратора с физическим
доступом; они убирают простые пути и оставляют след в `guard.log`.


## Усиление сети и Tor (2.1.0)

| Компонент | Скрипт | Функция и защита |
|---|---|---|
| Мосты Tor с помощью | `scripts/tor-bridges.ps1` | Читает `ControlPort 9051` (миграция через `-EnsureControl`) или постоянные ошибки выхода (`firstFailureAt`); ставит `snowflake`/`obfs4` только после `tor.exe --verify-config` и копии `.bak-bridges-*`. |
| Проверенная ротация | `scripts/rotate-upstream.ps1` | Проверяет разрешение и бит DNSSEC `AD` на `5336`/`5350`/`5335` (в `privacy` только `5335`), проверяет инварианты YAML + `--check-config` и откатывает при сбое порта `53`. Opt-in (`UPSTREAM_ROTATION=1`). |
| Внешние оповещения opt-in | `scripts/fortress-alerts.ps1` | Отправляет только компьютер, уровень, код, фиксированный текст и время UTC через `ntfy` (`https://` или loopback) или Telegram (TLS 1.2+), с rate-limit `ALERT_MIN_INTERVAL`. Без DNS-запросов. |
| Anti-leak Linux | `scripts/linux/nftables-fortress.sh` | Изолированная таблица `inet fortress` с числовым UID Tor (`--tor-uid N`), `--dry-run` и `--check` (`nft --check -f`), без автоматической правки `/etc/nftables.conf`. |

## Пассивный сетевой IDS (Snort 2.9.x Win64)

Как необязательный слой обзора периметра в Windows 11
(`scripts/setup-snort.ps1`), **Snort 2.9.x Win64** пассивно перехватывает на
физическом интерфейсе LAN через **Npcap** (`LoopbackSupport=1`), без конфликта
с `WinDivert` (GoodbyeDPI) и без затрагивания порта `53`:

- **Локальные правила (`config/local.rules`, 27 правил `SID 1000001`–`1000081`)**:
  находят доступ к наблюдаемым доменам, ICMP-пинги в LAN, сканы Nmap
  (SYN/FIN/XMAS/NULL/Payload), попытки SSH (`:22`) и RDP (`:3389`), утечки DNS
  (`:53`) или DoT (`:853`) вне AdGuard/Tor, трафик локального обнаружения
  (mDNS/LLMNR/NBT-NS) и атаки WPAD.
- **Постоянство и ротация**: служба `SnortIDS` через NSSM
  (`AppDirectory=C:\Snort\bin`, зависимость `npcap`), под надзором
  `watchdog.ps1` и с автоматической ротацией `scripts/snort-logrotate.ps1`.
- **Приватные push-оповещения (`scripts/snort-notify.ps1`)**: следит за
  `C:\Snort\log\alert.ids` от имени учётной записи с минимальными правами
  (`S-1-5-19`), защищает URL/токен `ntfy` с высокой энтропией через Windows
  **DPAPI** (`C:\Snort\etc\notify.env`), очищает внутренние IPv4/IPv6, ставит
  *rate-limit* с группировкой серий и отправляет предпочтительно через Tor
  SOCKS5 (`127.0.0.1:9050`).
- **Проверка и откат**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` и
  `revert_snort.ps1` (подробности в
  [SNORT_WINDOWS_INTEGRATION.ru.md](../SNORT_WINDOWS_INTEGRATION.ru.md)).
