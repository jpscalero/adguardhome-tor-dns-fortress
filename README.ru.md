# 🛡️ Крепость приватности DNS: AdGuard Home + Tor

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Текущая версия: 2.2.3** — Нативная пассивная интеграция **Snort 2.9.x Win64 IDS** (`setup-snort.ps1`, оповещения `ntfy` с шифрованием DPAPI через Tor, контроль со стороны `watchdog.ps1`, `COMPROBAR_SNORT.cmd` и `revert_snort.ps1`), развивающая версию `2.2.2` и [Дорожную карту 2.2.1 → 5.0.0](docs/ROADMAP-5.0.0.ru.md).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Архитектура максимальной приватности и обхода цензуры для Windows 11 / 10:**  
> Сверхзащищённый локальный DNS-сервер **AdGuard Home**, полностью туннелируемый через **Tor SOCKS5**, с обходом DPI (**GoodbyeDPI**), **ИИ-стражем реального времени**, **генератором шумового трафика (decoy)** и **самовосстанавливающимся сторожевым модулем (watchdog)**.

> [!TIP]
> 🔰 **Никогда раньше не пользовались GitHub или PowerShell?**
>
> Следуйте **[простому руководству по установке для начинающих](docs/INSTALACION-FACIL.ru.md)**.
> В нём подробно описано, что скачать, куда распаковать и какую кнопку нажать на
> каждом шаге; в конце вам останется лишь дважды щёлкнуть по `INSTALAR.cmd`.
> Навыки программирования не требуются.

---

## 🏛️ Диаграмма архитектуры

> 📖 *Подробная модель угроз и формальный проект безопасности приведены в [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.ru.md) и в [Официальной вики](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.ru).*

```mermaid
flowchart TD
    subgraph Host ["💻 Локальный хост (Windows 11)"]
        Browser["🌐 Браузер (Brave / Chrome / Firefox)"]
        Decoy["🎲 Шумовой DNS-трафик (decoy_dns.js)"]
        Apps["📦 Системные приложения"]
        
        Browser -->|DNS-запрос UDP 0 мс| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Шумовой трафик Jitter| AGH
        Apps -->|DNS-запрос UDP 0 мс| AGH

        subgraph LocalDefense ["🧠 Локальные модули защиты"]
            Centinela["🤖 ИИ-страж (ai_dns_guard.js)<br/>• Анализ энтропии DGA<br/>• Обнаружение маяков C2"]
            Watchdog["🐕 Самовосстанавливающийся Watchdog (watchdog.ps1)<br/>• Контроль служб<br/>• Арбитраж порта 53"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Пассивный анализ LAN и утечек<br/>• Оповещения ntfy/Tor с ограничением частоты"]
            Cache["⚡ Оптимистичный кэш в ОЗУ (32 МБ / 100 тыс.+ доменов)"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Мониторит и восстанавливает| AGH
        Watchdog -.->|Мониторит и восстанавливает| TorProxy
        Watchdog -.->|Мониторит и восстанавливает| GDPI
        Watchdog -.->|Мониторит и восстанавливает| Snort
    end

    subgraph EvasionLayer ["🛡️ Уровень защиты от инспекции (GoodbyeDPI)"]
        GDPI["⚡ Драйвер WinDivert<br/>• Сегментация TCP<br/>• Поддельный заголовок Host<br/>• Обфускация SNI"]
    end

    subgraph AnonymityLayer ["🧅 Уровень анонимизации (Tor)"]
        DoHBridge["🔌 Мост DoH/Tor (127.0.0.1:5336)"]
        TorProxy["🧅 Служба Tor (127.0.0.1:9050 SOCKS5)"]
        OnionDNS["🧅 DNS-резолвер Tor (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Внешняя сеть (DNS-over-HTTPS)"]
        Resolvers["🔒 Основной Quad9 + резервный Cloudflare через Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (резервный Cloudflare)<br/>• EDNS0 Padding + проверка DNSSEC"]
        OnionNet["🧅 Сеть Tor (скрытые сервисы .onion)"]
    end

    AGH -->|DNS loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion запросы| OnionDNS
    TorProxy -->|Шифрованный 3-узловой туннель| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Основные возможности

| Модуль | Функция и преимущество |
| :--- | :--- |
| **🧅 Полный туннель Tor SOCKS5** | AdGuard Home никогда не обращается в Интернет напрямую: в качестве апстрима используется DNSPort Tor `127.0.0.1:5350` (рекомендуется) или локальный мост `127.0.0.1:5336`. Ваш провайдер не видит ни домены, ни резолвер. |
| **📈 Анализатор реального времени** | `fortress-analyzer.ps1` каждую минуту проверяет службы, UDP/TCP DNS, Tor, адаптеры, правила защиты от утечек, CPU/ОЗУ/диск и прямые утечки. Восстанавливает службы, DNS, брандмауэр и апстрим; после двух сбоев перезапускает AdGuard. Состояние в `data/analyzer-state.json`, события в `data/analyzer-events.jsonl`. |
| **🌍 Quad9 + Cloudflare DoH через Tor** | Мост использует Quad9 в качестве основного (`9.9.9.9`/`149.112.112.112`) с резервным Cloudflare (`1.1.1.1`/`1.0.0.1`), проверяет TLS, добавляет RFC 8467 EDNS0 Padding и передаёт бит DO (`DOH_UPSTREAMS` настраивается). |
| **⚡ Высокоскоростной оптимистичный кэш** | 32 МБ ОЗУ для более чем 100 000 доменов. Мгновенные ответы за 0 мс для частых доменов с фоновым обновлением без задержек для пользователя. |
| **🛡️ Обход DPI (GoodbyeDPI)** | Сегментация TCP-пакетов на уровне ядра и обфускация SNI для обхода государственных брандмауэров, глубокой инспекции пакетов провайдера и цензуры. |
| **🛠️ Нативное исправление порта 53 в Windows 11** | Включает скрипт арбитража, нейтрализующий перехват порта `0.0.0.0:53 UDP` службой `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 ИИ-страж реального времени** | Скрипт Node.js, анализирующий журнал запросов в реальном времени, вычисляющий энтропию Шеннона (обнаружение DGA-вредоносов) и отслеживающий периодические маяки C2. |
| **🎲 Генератор шумового трафика (decoy)** | Внедряет статистический шум и случайные запросы со смещением (jitter) к нейтральным и академическим сайтам для разрушения профилирования привычек просмотра. |
| **🐕 Самовосстанавливающийся Watchdog** | Фоновая служба контроля, отслеживающая состояние Tor, AdGuard Home и GoodbyeDPI и автоматически перезапускающая их при сбое. |
| **🌱 Собственный рекурсивный резолвер (Unbound)** | Профиль `privacy`: разрешает домены от корневых серверов с локальной проверкой DNSSEC, не обращаясь ни к Quad9, ни к Cloudflare. Никакая третья сторона не видит структуру запросов. |
| **🔐 Уровень защиты от вмешательства** | ACL только для чтения, автоматическое восстановление служб, повторный запуск watchdog каждые 5 мин, защитник каждые 10 мин и SHA256-манифест скриптов. |
| **🕵️ Приватность браузеров** | Firefox с унифицированным отпечатком (часовой пояс UTC, локаль en-US) и изолированными cookie; Chrome/Edge без сторонних cookie и прямого WebRTC. |
| **🔗 Усиление защиты локальных протоколов** | Отключает LLMNR, NetBIOS поверх TCP/IP, WPAD и SMBv1 (сервер и клиент), закрывая атаки отравления имён и NTLM relay в локальной сети. Обратимо с помощью `-Undo`. |
| **🪟 Профили редакций Windows** | Определяет Home, Pro, Education или Enterprise и применяет только те меры усиления защиты, которые поддерживаются данной редакцией, не нарушая работу ядра DNS/Tor. |
| **🔎 Snort 2.9.x Win64 IDS (опционально)** | Пассивная инспекция LAN в `C:\Snort` через Npcap, сосуществующая с WinDivert (`scripts/setup-snort.ps1`), 27 локальных правил (`config/local.rules`), оповещения `ntfy` с шифрованием DPAPI через Tor (`scripts/snort-notify.ps1`), проверка в 1 клик (`COMPROBAR_SNORT.cmd`) и откат (`revert_snort.ps1`). |

---

## 🪟 Совместимость по редакциям Windows и Ethernet

Установщик определяет реальную редакцию системы и адаптирует усиление защиты:

| Редакция | Профиль | Что добавляется поверх ядра |
|---|---|---|
| **Home** | Базовый | Только ядро DNS/Tor/брандмауэр/failsafe/watchdog. |
| **Pro** | Расширенный | Журналирование брандмауэра, журналирование DNS-клиента, аудит Defender (ASR/NP/CFA), App Control, BitLocker и отчёты Hyper-V/Sandbox только для чтения. |
| **Education** | Образовательный | Всё из Pro плюс AppLocker, Credential Guard и Application Guard в режиме только чтения. |
| **Enterprise** | Корпоративный | Всё из Education плюс сводный отчёт `edition-hardening.report.json`. |

Правила определяются реальной редакцией: машина с Home не может запускать модули Pro, Education или Enterprise, а Pro не может запускать модули Education/Enterprise, даже при ручном указании флага `-Edition` (профиль будет урезан и появится предупреждение).

**Работает ли это по Ethernet и Wi-Fi?** Да. Установщик и failsafe назначают
IPv4 `127.0.0.1` на каждом не-loopback адаптере с IP-адресом, включая Wi-Fi,
виртуальные и отключённые адаптеры. IPv6 `::1` также применяется, если стек IPv6
включён; если на машине он отключён политикой
(`DisabledComponents=255`), IPv6-адреса для настройки нет и утечки через этот
протокол невозможны. Брандмауэр блокирует по порту (а не по интерфейсу), а
AdGuard/Tor слушают на loopback. Проверьте особые случаи, такие как VPN,
навязывающие свой DNS, сети только с IPv6 или captive-порталы. Полная матрица,
команды проверки и эти сценарии описаны в
**[docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.ru.md)**, а изменения DNS
для IPv4/IPv6 — в
**[docs/DNS-ALL-INTERFACES-2026-11-28.en.md](docs/DNS-ALL-INTERFACES-2026-11-28.ru.md)**.

---

## 🚀 Быстрое развёртывание (в 1 клик)

> 🔰 **Впервые здесь?** Воспользуйтесь **[простым руководством по установке](docs/INSTALACION-FACIL.ru.md)**.
> Скачайте ZIP-архив репозитория, распакуйте его в `C:\fortaleza` и дважды
> щёлкните `INSTALAR.cmd`. В руководстве также пошагово объясняется, как установить
> AdGuard Home, Tor и GoodbyeDPI.

### Простая установка (Windows, без консоли)

1. Скачайте репозиторий через **Code → Download ZIP** и распакуйте его в
   `C:\fortaleza`.
2. Установите AdGuard Home и завершите мастер настройки (создайте логин и пароль).
3. Распакуйте Tor в `C:\Tor` и, при желании, GoodbyeDPI в `C:\GoodbyeDPI`.
4. Дважды щёлкните `INSTALAR.cmd` и следуйте инструкциям.

Чтобы проверить состояние в любой момент, дважды щёлкните `COMPROBAR.cmd`.
Чтобы отменить изменения, дважды щёлкните `DESINSTALAR.cmd`.

### Предварительные требования
1. **Windows 11 или 10 (64-разрядная)** с PowerShell 5.1 или PowerShell 7+.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases), установленный или распакованный в `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/), установленный как служба (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI), установленный как служба (`service_install_russia_blacklist.cmd` или аналогичный скрипт).
5. [Node.js](https://nodejs.org/) (опционально, но рекомендуется для ИИ-стража и генератора шумового трафика).

### Автоматическая установка

> **На новой машине** используйте `INSTALAR.cmd` (или простое руководство): этот
> продвинутый установщик предполагает, что в AdGuard Home уже создан администратор
> через мастер настройки, и сам хеш пароля не генерирует.

Откройте консоль PowerShell от имени **Администратора** и выполните:

```powershell
# Clone or download the repository
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Run the automated installer
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Установщик выполняет следующие действия:
* Нейтрализует перехват порта 53 в Windows 11.
* Привязывает AdGuard Home исключительно к `127.0.0.1:53` (и `::1:53`, если включён IPv6).
* Копирует усиленный шаблон конфигурации `AdGuardHome.template.yaml`, если предыдущая конфигурация отсутствует.
* Направляет каждый не-loopback адаптер с IP-адресом на `127.0.0.1`; добавляет `::1` только при включённом стеке IPv6.
* Определяет редакцию Windows Home/Pro/Education/Enterprise и применяет допустимое для неё усиление защиты.
* Применяет выбранный DNS-профиль (`-Profile tor|speed|censorship|privacy`); `tor` регистрирует мост DoH/Tor, а `privacy` развёртывает рекурсивный Unbound.
* Унифицирует отпечаток браузера и изолирует cookie (`harden-browser-privacy.ps1`).
* Отключает LLMNR, NetBIOS поверх TCP/IP, WPAD и SMBv1 (`harden-network-protocols.ps1`).
* Защищает скрипты, службы и задачи от несанкционированного изменения (`protect-fortress.ps1`).
* Регистрирует Watchdog с повтором каждые 5 минут, анализатор — каждую минуту, а его защитник — каждые 10 минут.
* Запускает набор из 28 проверок (и опционально интегрирует Snort IDS с флагом `-IncludeSnort` или через `scripts\setup-snort.ps1`).

Собственный рекурсивный профиль (опционально, рекомендуется для максимальной приватности):

```powershell
# The official Unbound ZIP is downloaded separately and its SHA256 is verified
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Back to the DoH-over-Tor profile (local bridge 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Установщик также принимает `-Profile tor|speed|privacy|censorship`; если выбрать
`privacy` без развёрнутого Unbound, он выведет предупреждение и использует `tor`.

---

## 🧪 Проверка и диагностика

Чтобы в любой момент убедиться, что крепость работает на 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Ожидаемый вывод:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Advanced
   Edition hardening: 7 module(s), 0 warning(s)

[1] Port 53 UDP bound exclusively to AdGuard Home... OK
[2] Tor SOCKS5 tunnel listening and anonymous exit (127.0.0.1:9050)... OK
[3] Tor native DNS port listening (UDP 127.0.0.1:5350)... OK
[4] Local DNS resolution on 127.0.0.1:53 (github.com)... (159ms) OK
[5] Native Tor .onion domain resolution (Virtual IP 10.x.x.x)... OK
[6] Active blocking of telemetry and risky domains (NXDOMAIN)... OK
[7] GoodbyeDPI service (Anti-DPI / WinDivert)... OK
[8] AI Sentinel for DGA/C2 detection (ai_dns_guard.js)... OK
[9] Anti-fingerprinting decoy traffic generator (decoy_dns.js)... OK
[10] Neutralization of port 53 hijacking (SharedAccess/ICS)... OK
[11] Restricted config\.env permissions (no Users/AppContainer)... OK
[12] Active DoT 853 and mDNS 5353 anti-leak rules... OK
[13] Recent watchdog heartbeat (< 120 s)... OK
[14] Failsafe scheduled task registered... OK
[15] Browser DoH disabled by policy (Chrome/Edge)... OK
[16] AdGuardHome binary integrity (registered hash)... OK
[17] Real Windows DNS points to the fortress over IPv4 (IPv6 ::1 if enabled)... OK
[18] Active DNS profile (DoH/Tor bridge or Unbound)... OK
[19] Watchdog with repeat and anti-tampering guard registered... OK
[20] Protected directory and services with automatic recovery... OK
[21] Script integrity and sensitive ports closed to the outside... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 disabled (local network)... OK
[23] Secure upstream DNS and AdGuard with no direct DNS connections... OK
[24] Privacy profile without third-party resolver in the path... OK
[25] Opt-in external alerts (ntfy/Telegram) without query data... OK
[26] Tor direct exit or obfs4/snowflake bridges... OK
[27] Verified upstream rotation with zero drift... OK
[28] v2.2 hardening (authenticated ControlPort, DoQ 853/UDP, DoH IPs)... OK

==========================================================
   ✅ ALL TESTS PASSED (28/28): FORTRESS 100% ACTIVE
==========================================================
```

Чтобы проверить **Snort IDS** также в 1 клик: дважды щёлкните `COMPROBAR_SNORT.cmd` (или выполните `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Независимые доказательства (без опоры только на внутренние проверки) отсутствия DNS-утечек, фиктивных блокировок или иллюзии устаревшего кэша — включая негативные тесты на `8.8.8.8`/`853`, сломанный DNSSEC (`dnssec-failed.org`), проверку живого выходного узла Tor, рост пакетов `alert.ids` и проверки SHA-256 — описаны в [docs/VERIFICACION-CERO-CONFIANZA.en.md](docs/VERIFICACION-CERO-CONFIANZA.ru.md).

---

## 📈 Анализатор реального времени

Установщик регистрирует задачу `AdGuardHome_Fortress_Analyzer`, запускающую цикл
каждую минуту. Анализатор проверяет службы `AdGuardHome`, `tor` и `GoodbyeDPI`,
реальный DNS по UDP и TCP, DNSPort 5350, мост 5336 (только если он указан в YAML),
адаптеры, правила защиты от утечек, пульс (heartbeat), CPU, ОЗУ и диск. При
сбое он запускает службы, повторно применяет `127.0.0.1`, заново включает правила
и, если настроенный мост не отвечает, но 5350 работает, переключает апстрим на
`127.0.0.1:5350`. После двух сбоев DNS он перезапускает AdGuard с периодом
охлаждения (cooldown).

```powershell
# A manual pass (the scheduled task already does it every minute)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# State, events and log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Оповещения записываются в `data/analyzer-events.jsonl` и `analyzer.log`;
при желании (opt-in) можно включить внешние уведомления через `ntfy` или Telegram.
Подробности и ограничения приведены в [docs/ANALYZER.en.md](docs/ANALYZER.ru.md).

## 🔎 Что нового в 2.2.3 — Нативный Snort 2.9.x Win64 IDS

- **Автоматическое развёртывание (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: настраивает Snort 2.9.x Win64 в пассивном режиме на физическом LAN-адаптере через **Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), корректно сосуществуя с `WinDivert` (GoodbyeDPI) и не затрагивая порт `53`.
- **27 локальных правил (`SID 1000001`–`1000081`)**: обнаруживают отслеживаемые домены, ICMP-пинги в LAN, сканирование Nmap (SYN/FIN/XMAS/NULL/Payload), попытки подключения по SSH (`:22`) и RDP (`:3389`), утечки DNS/DoT мимо AdGuard/Tor, трафик обнаружения mDNS/LLMNR/NBT-NS и атаки WPAD.
- **Постоянная служба, push-уведомления DPAPI/Tor и ротация (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: служба NSSM `SnortIDS`, автовосстановление через Watchdog, ротация `alert.ids` и оповещения `ntfy` с шифрованием DPAPI, маршрутизируемые через Tor SOCKS5 (`127.0.0.1:9050`) с ограничением частоты и санитизацией внутренних IP-адресов.
- **Проверка в один клик и чистый откат**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) и `revert_snort.ps1`. Полное техническое руководство в [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.ru.md).

```powershell
# Preview or install Snort IDS integrated with The Fortress (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Verify Snort + The Fortress or cleanly remove only Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Что нового в 2.2.0 — Криптографическое усиление защиты и цепочка поставок

- **Мост DoH без отпечатка + EDNS0 Padding (`scripts/doh-tor-bridge.js`)**: удаляет статический заголовок `User-Agent`, дополняет DNS-пакеты до блоков по 128 байт (RFC 8467) и каждые 10 минут ротирует учётные данные SOCKS5 `IsolateSOCKSAuth`.
- **Аутентифицированный `ControlPort 9051` Tor (`CookieAuthentication 1`)**: предотвращает непривилегированный локальный доступ к управлению Tor, в то время как `watchdog.ps1` и `tor-bridges.ps1` автоматически проходят аутентификацию по cookie/паролю.
- **Блокировка обхода для DoQ (`853/UDP`) и публичных IP-адресов DoH (`443`)**: обеспечивается через Брандмауэр Windows и `nftables` (и корректно переключается скриптом `failsafe-dns.ps1` во время аварийного отката).
- **Шифрование DPAPI для секретов `.env` (`scripts/protect-env-secrets.ps1`)** и запросы к Gemini AI через туннель Tor (`AI_USE_TOR=1`, отказ при закрытии туннеля — fail-closed).
- **Проверка бинарников по Authenticode + защищённый CI/Release**: проверка подписей бинарных файлов в манифесте SHA-256, неизменяемые GitHub Actions с привязкой к SHA, сканирование JS с помощью **CodeQL** и аттестации релизов **SLSA Provenance**.

```powershell
# Inspect status or encrypt config\.env secrets with Windows DPAPI (Administrator)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ Что нового в 2.1.0 — Усиление защиты сети и Tor

- **Вспомогательные мосты Tor (`scripts/tor-bridges.ps1`)**: обнаруживают блокировку Tor
  через `ControlPort 9051` (идемпотентная миграция с `-EnsureControl`) или
  постоянные сбои выхода и применяют `snowflake` либо `obfs4` после проверки
  через `tor.exe --verify-config` и создания резервной копии `.bak-bridges-*`.
  Обратимо с помощью `-Undo`.
- **Проверяемая ротация апстримов (`scripts/rotate-upstream.ps1`)**: перед
  переключением тестирует разрешение имён и DNSSEC (бит `AD`) на
  `127.0.0.1:5336`, `127.0.0.1:5350` и `127.0.0.1:5335`; требует `UPSTREAM_ROTATION=1` в
  `config/.env` (ежедневная задача `AdGuardHome_Fortress_UpstreamRotate` в 04:00),
  проверяет инварианты YAML + `--check-config` и автоматически откатывается при
  сбое проверки порта 53 после переключения.
- **Опциональные внешние оповещения (`scripts/fortress-alerts.ps1`)**: уведомляют через
  `ntfy` (`https://` или `http://127.0.0.1`/`localhost`) либо Telegram (TLS 1.2+)
  при падении конвейера или переходе failsafe в аварийный режим. Отправляют только
  хост, уровень, код, фиксированное сообщение и метку времени UTC (никогда не
  передают домены или запросы), с ограничением частоты через `ALERT_MIN_INTERVAL`.
- **Правила защиты от утечек для Linux на базе `nftables` (`scripts/linux/nftables-fortress.sh`)**:
  изолированная таблица `inet fortress` с использованием числового UID Tor (`--tor-uid N`),
  поддержкой `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` и `--status`.

Опциональные ключи, добавляемые в `config/.env` (автоматически переносятся установщиком
без перезаписи существующих значений): `UPSTREAM_ROTATION`, `UPSTREAM_CANDIDATES`,
`ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`, `TELEGRAM_BOT_TOKEN`,
`TELEGRAM_CHAT_ID` и `ALERT_MIN_INTERVAL`.

```powershell
# Tor bridges check and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Upstream rotation verification / dry-run (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Opt-in external alerts status
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Известные риски и эксплуатационные ограничения

Перед развёртыванием крепости в производственной среде или на повседневных
игровых компьютерах учитывайте следующие технические особенности:

1. **Влияние GoodbyeDPI / WinDivert на античиты и EDR**:
   - GoodbyeDPI использует драйвер фильтрации пакетов уровня ядра [WinDivert](https://reqrypt.org/windivert.html).
   - Некоторые современные игровые античиты (например, *Vanguard*, *Easy Anti-Cheat*, *BattlEye*) или корпоративные EDR-решения могут расценивать наличие или инъекцию пакетов WinDivert как аномальную активность либо конфликт перехватчиков. При возникновении несовместимости вы можете приостановить или удалить службу GoodbyeDPI, не затрагивая локальное разрешение DNS через Tor.
2. **Начальная задержка разрешения DNS через Tor**:
   - DNS-запросы, проходящие через три узла сети Tor, при первом обращении (промах кэша) имеют типичную задержку от **200 мс до 800 мс**.
   - Однако благодаря **оптимистичному кэшу в ОЗУ** (32 МБ / 100 000+ записей) последующие запросы к частым доменам обслуживаются мгновенно за **0 мс**, обновляясь в фоне без снижения комфорта при работе в сети.
3. **Превентивная блокировка доменов высокого риска (`.zip`, `.mov` и др.)**:
   - Конфигурация по умолчанию блокирует домены в зонах TLD, часто используемых в фишинговых кампаниях и подмене расширений файлов (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream` и т. д.). Если вам необходимо открыть легитимный корпоративный сайт в такой зоне, вы можете добавить правило-исключение в `Filters -> Custom rules` в веб-панели AdGuard Home (например, `@@||example.zip^`).
4. **Университетские / корпоративные сети, captive-порталы и VPN**:
   - В кампусных или корпоративных сетях failsafe видит работающий TCP `127.0.0.1:53` и сохраняет исходящий порт `53` заблокированным, тогда как Split-DNS VPN или VPN Kill-Switch конфликтуют с правилами WFP и `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Подробная диагностика, режимы сосуществования и процедура чистой временной приостановки приведены в [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.ru.md).

---

## 📁 Структура репозитория

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Hardened AdGuard Home master configuration
│   ├── torrc.template                # Hardened Tor service configuration
│   ├── unbound.conf.template         # Recursive resolver: loopback only + DNSSEC
│   ├── snort.conf.template           # Passive Snort 2.9.x Win64 template (checksum_mode: none)
│   ├── local.rules                   # 27 local IDS rules (Nmap, SSH, RDP, DNS leaks, WPAD, mDNS)
│   └── .env.example                 # Environment variables and sample credentials
├── scripts/
│   ├── install_fortress.ps1         # Automated installer for Windows 11/10
│   ├── test_fortress.ps1            # Health and diagnostic verification suite
│   ├── watchdog.ps1                 # Supervision and self-recovery watchdog (includes SnortIDS)
│   ├── setup-snort.ps1              # Passive Snort 2.9.x Win64 + Npcap + NSSM integration
│   ├── snort-notify.ps1             # DPAPI-encrypted ntfy push watcher via Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotation and archiving for C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Real-time analyzer, state and repairs
│   ├── windows-edition.ps1          # Home/Pro/Education/Enterprise detection
│   ├── apply-edition-hardening.ps1  # Reversible hardening per edition
│   ├── ai_dns_guard.js              # AI sentinel for threat and DGA detection
│   ├── decoy_dns.js                 # Decoy traffic generator and obfuscation
│   ├── setup-unbound.ps1            # Installs the recursive resolver (verified hash)
│   ├── apply-dns-profile.ps1        # tor / speed / censorship / privacy profiles
│   ├── rotate-upstream.ps1          # Verified upstream rotation with DNSSEC and rollback
│   ├── tor-bridges.ps1              # obfs4/snowflake bridges with --verify-config and ControlPort
│   ├── fortress-alerts.ps1          # Opt-in external alerts via ntfy/Telegram (no query data)
│   ├── doh-tor-bridge.js            # DNS-over-HTTPS bridge over SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, services, watchdog, firewall, integrity
│   ├── watchdog-guard.ps1           # Revives the watchdog and repairs rules/services
│   ├── integrity-check.ps1          # SHA256 manifest and restoration
│   ├── harden-browser-privacy.ps1   # Uniform fingerprint and isolated cookies
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 disabled
│   └── linux/nftables-fortress.sh   # Linux nftables anti-leak rules (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Silent background launcher for the Watchdog
│   ├── start_ai_guard.vbs           # Silent launcher for the AI Sentinel
│   └── start_decoy.vbs              # Silent launcher for the Decoy Traffic
├── docs/
│   ├── ARCHITECTURE.md              # Technical documentation and threat model
│   ├── EDICIONES-WINDOWS.md         # Per-edition matrix and Ethernet behaviour
│   └── WINDOWS_PORT_53_FIX.md       # In-depth explanation of the SharedAccess fix
├── tools/                           # Utility scripts for migration and advanced hardening
│   ├── build_master_fortress.js     # Unified configuration builder
│   ├── apply_full_frontier_hardening.js # Local TLS optimizer and amnesic logs
│   ├── apply_maximum_hardening.js   # Bogus NXDOMAIN and TTL protection injector
│   ├── apply_server_security_privacy.js # Private network restrictions and rate limiting
│   └── update_adguard_settings.js   # Selective updater for rules and bootstraps
├── COMPROBAR_SNORT.cmd              # One-click check for Snort IDS + The Fortress
├── verify_snort.ps1                 # Comprehensive Snort IDS verification suite
├── revert_snort.ps1                 # Clean Snort rollback without touching AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Complete technical guide for Snort 2.9.x on Windows 11
├── CHANGELOG.md                     # Detailed log of versions and fixes
├── CONTRIBUTING.md                  # Contribution guide and coding standards
├── SECURITY.md                      # Security policy and vulnerability reporting
├── .gitignore                       # Strict protection of credentials, logs and keys
├── LICENSE                          # MIT License
└── package.json                     # Project metadata
```

---

## 📚 Официальная вики и полная документация

Вся исчерпывающая техническая документация доступна в **[Официальной вики на GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

* 📖 **[Главное руководство по крепости (wiki-adguard)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard.ru)**: философия, модель угроз, диаграммы и полная конфигурация.
* 🏛️ **[Архитектура и потоки данных](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos.ru)**: временная диаграмма последовательности, оптимистичный кэш в ОЗУ и цикл обработки пакета.
* 🔒 **[Криптография DNSSEC и Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica.ru)**: цепочка доверия (KSK/ZSK/RRSIG) и нейтрализация перехвата провайдером.
* 🛠️ **[Окончательное решение проблемы порта 53 в Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11.ru)**: обратная разработка `ipnathlp.dll`, использование `IcsDnsEnabled` и арбитраж сокетов.
* 🤖 **[ИИ-страж и шумовой трафик](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo.ru)**: алгоритм энтропии Шеннона для DGA, маяки C2 и случайный джиттер (20–55 с).
* 🎯 **[Списки блокировок и ленты угроз](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia.ru)**: каталог активных списков, расширенный синтаксис и динамические фиды (URLhaus/ThreatFox).
* 🌐 **[Усиление защиты браузеров и системы](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas.ru)**: Encrypted Client Hello (ECH), отключение LLMNR, NetBIOS и WPAD в Windows.
* 🔎 **[Нативный Snort 2.9.x IDS на Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11.ru)**: пассивная интеграция Npcap/WinDivert, 27 локальных правил, оповещения `ntfy` через Tor и откат.
* 📡 **[Интеграция с роутером и мобильными устройствами](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles.ru)**: защита всей локальной сети (Smart TV, телефоны, консоли) и мобильный VPN (WireGuard/Tailscale).
* ⚡ **[Бенчмарки и тесты производительности](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento.ru)**: задержка 0 мс с оптимистичным кэшем, потребление памяти (< 180 МБ) и тестовые скрипты.
* 🚨 **[Руководство по эксплуатации и аварийному восстановлению](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery.ru)**: регламент обслуживания, ротация Tor и сценарии реагирования на инциденты.
* 🏫 **[Университетские сети, VPN и сбои Интернета](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red.ru)**: глубокая диагностика в кампусном Wi-Fi (*eduroam*), captive-порталах, конфликтах VPN + DNS и при любых сценариях потери сети.
* 🔍 **[Проверка с нулевым доверием (доказательство работоспособности)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias.ru)**: 8 независимых негативных и деструктивных тестов, доказывающих защиту на уровне пакетов.

---

## 💚 Поддержка проекта (Revolut)

Проект является и останется открытым исходным кодом под лицензией MIT. Если вы считаете его
полезным, вы можете сделать пожертвование напрямую на мой аккаунт Revolut без магазинов,
лицензий и посредников:

**https://revolut.me/jpscalero**

Кнопка **Sponsor** на GitHub использует ссылку, указанную в
[`.github/FUNDING.yml`](.github/FUNDING.yml). Здесь нет собственного платёжного шлюза,
корзины и сбора данных о покупателях: перевод происходит на стороне Revolut, а этот
репозиторий ничего не получает.

## 🧭 Официальные каналы (все на GitHub)

| Что | Где |
|---|---|
| Код и документация | Этот репозиторий и [`docs/`](docs/) |
| Загрузки | [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Поддержка сообщества | [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Пожертвования | [Revolut](https://revolut.me/jpscalero) |

Внешнего сайта не существует: главная страница, техническая документация и
новости размещаются в README, в `docs/` и в релизах GitHub.

## 👤 Автор
* **jpscalero** - [GitHub](https://github.com/jpscalero)

## 📄 Лицензия и политики
* **Лицензия**: MIT License. Подробности см. в файле [LICENSE](LICENSE).
* **Журнал изменений**: см. [CHANGELOG.md](CHANGELOG.ru.md).
* **Безопасность и отчёты**: см. [SECURITY.en.md](SECURITY.ru.md).
* **Руководство для контрибьюторов**: см. [CONTRIBUTING.en.md](CONTRIBUTING.ru.md).

---

## 🧭 Статус проекта и фазы

| Фаза | Содержание | Статус |
|---|---|---|
| 1. Профессионализация | Реальный CI (PowerShell, Node, config, секреты, документация), шаблоны issue и PR, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Исправления для продакшена | Сетевой failsafe, ACL для `config/.env`, портативный Node с SHA256, лаунчеры `.cmd`/`.vbs` и watchdog без циклов | ✅ |
| 3. Приватность и усиление защиты | `AI_MODE`, изоляция цепочек Tor, брандмауэр 853/mDNS, DoH браузеров, набор из 27 тестов | ✅ |
| 4. Эксплуатация | Деинсталлятор с откатом, тесты без сети, `-DryRun` в установщике, профиль Docker/Linux + `nftables` | ✅ |
| 5. Независимость и защита | Рекурсивный Unbound, DNS-профили, проверяемая ротация, мосты Tor, опциональные оповещения, слой защиты от вмешательства и целостность SHA256 | ✅ |

## 🔒 Приватность стража: AI_MODE

Чтобы обнаруживать DGA и маяки, страж должен видеть домены, а это вступает в противоречие
с обещанием приватности. Параметр `AI_MODE` делает этот компромисс явным:

| Режим | Что покидает машину | Обнаружение | Рекомендуемое применение |
|---|---|---|---|
| `off` | Ничего | Локальные эвристики | Максимальная приватность |
| `local` | Ничего (модель на `127.0.0.1:11434`) | Локальная модель | При наличии достаточного GPU/ОЗУ |
| `aggregate` *(по умолчанию)* | Солёный хеш + энтропия, длина и TLD | Среднее | Повседневное использование |
| `full` | Полный домен в Gemini | Высокое | Отладка |

## 🧪 Проверка

```powershell
# Full suite (requires administrator)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Sentinel unit tests (no network, no admin, no credentials)
node --test tests/

# Configuration invariants (YAML + privacy guarantees)
python tools/validate_fortress_config.py
```

> **Проверка 2026-11-28:** исправлены пульс (heartbeat)/ACL watchdog, доступ к манифесту,
> оставшийся пункт по NetBIOS и надёжность DNS-тестов. Итоговый результат: **23/23**.
> Полный отчёт, первопричины и ограничения DNS приведены в
> [docs/VERIFICACION-2026-11-28.en.md](docs/VERIFICACION-2026-11-28.ru.md).
>
> При текущих правилах защиты от утечек автоматический DNS (DHCP) не разрешает имена;
> рабочим состоянием является `127.0.0.1`, и failsafe удерживает его там. Не отключайте
> failsafe и не открывайте порт 53 без пересмотра модели угроз.

## 🆘 Если что-то пошло не так

1. **Нет Интернета после изменений**: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Имена вообще не разрешаются**: проверьте `failsafe.log`; аварийный режим оставляет публичный DNS.
3. **Откатить всё назад**: `scripts\uninstall_fortress.ps1` (сохраняет данные, если не указан `-RemoveData`).
4. Полное руководство в [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.ru.md).

## 📚 Документация

| Документ | Содержание |
|---|---|
| [docs/INSTALACION-FACIL.en.md](docs/INSTALACION-FACIL.ru.md) | Установка с нуля для начинающих |
| [docs/EDICIONES-WINDOWS.en.md](docs/EDICIONES-WINDOWS.ru.md) | Home/Pro/Education/Enterprise, модули и Ethernet |
| [docs/ARCHITECTURE.en.md](docs/ARCHITECTURE.ru.md) | Архитектура и потоки данных |
| [docs/LIMITS.en.md](docs/LIMITS.ru.md) | От чего крепость НЕ защищает |
| [docs/THREAT-MODEL.en.md](docs/THREAT-MODEL.ru.md) | Модель угроз |
| [docs/TROUBLESHOOTING.en.md](docs/TROUBLESHOOTING.ru.md) | Типичные сбои и их устранение |
| [docs/ANALYZER.en.md](docs/ANALYZER.ru.md) | Анализатор реального времени и восстановление |
| [docs/ROADMAP-5.0.0.en.md](docs/ROADMAP-5.0.0.ru.md) | Полная дорожная карта архитектуры (`2.2.1 → 5.0.0`) с критериями завершения |
| [docs/LINUX.en.md](docs/LINUX.ru.md) | Профиль Linux/Docker |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.ru.md) | Интеграция нативного Snort 2.9.x Win64 IDS, локальные правила, оповещения Tor/`ntfy`, проверка в 1 клик и откат |

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
