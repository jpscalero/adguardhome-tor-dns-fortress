# 🛡️ AdGuard Home + Крепость конфиденциальности Tor DNS

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Начинается с:** Если вы впервые используете [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)скачать AdGuard HomeТор и GoodbyeDPI с проверкой SHA-256 создайте свою панель пользователя без отображения паролей в командной строке и примените крепость за один шаг. [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.ru.md).

> **Текущая версия: 2.2.10**- Закрытие ревизии: исправление `asistente-adguard.ps1` (Панельный пароль был написан пустым.) `PANEL-CREDENCIALES.txt` И теперь это ясно из памяти после `icacls` проверенный), действительный ACL файла времени `.curlcfg` из `snort-notify.ps1` с реальными АСИ (`S-1-5-32-544` и `S-1-5-18` / `S-1-5-19`) и исключает `node_modules` / `dist` в `lint:ps` PSSA добавляет интерактивную паузу `test_fortress.ps1` Харден. `check-i18n.py` Полный перевод документации и Вики**12 языков** Поддерживает 2.2.9 (уведомление не удалось, установщик SHA-256/) Authenticode, толерантность, 55 правил и mutex Snort.

> [!IMPORTANT]
> **Два независимых релиза.**(AdGuard Home + Tor + Unbound + GoodbyeDPI) публикуется в этом репозитории.**Snort ids**имеет собственный репозиторий и выпуск: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort управляет**только**(автономный, без AdGuard / Tor / GoodbyeDPI) или**с крепостью** (совместно с ntfy через Tor). Режим обнаруживается автоматически. Здесь Snort остается интегрированным с `INSTALAR-TODO.cmd` и с выпуском Fortaleza DNS.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Максимальная архитектура конфиденциальности и антицензуры для Windows 11/10**
> Локальный DNS-сервер **AdGuard Home**Ультра-бронетанковый, на 100% ченнелинговый через**Tor SOCKS5**с уклонением**GoodbyeDPI**, часовой**A в реальном времени**,**Seawater**и**Autoreparable Watch Dog**.

> [!TIP]
> 🔰 **Вы никогда не пользовались GitHub PowerShell?**
>
> Следуйте инструкциям **[для начинающих](docs/INSTALACION-FACIL.ru.md)**.
> Скачать ZIP, разкупить их в любом месте и дважды щелкнуть
> `INSTALAR-TODO.cmd`. Загрузите AdGuard Home, Tor и GoodbyeDPI, чтобы создать своего пользователя
> из панели и оставить все функционирующим. Снорт необязателен. Не нужно знать
> Программа.

---

## Архитектурная диаграмма 🏛️

> 📖 *Для детальной модели угроз и формального дизайна безопасности, проверьте [docs/ARCHITECTURE.md](docs/ARCHITECTURE.ru.md) и [Wiki Official](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*Z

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

## ✨ Основные характеристики

| модуль | Функция и польза |
| :--- | :--- |
| **🧅 Туннель Tor SOCKS5 Интегральный** | AdGuard Home Не разговаривает с интернетом: используйте Tor `127.0.0.1:5350`DNSPort (рекомендуется) `127.0.0.1:5336` Местный мост в верхнем течении. Ваш IPA не видит ни доменов, ни разрешителя. |
| **📈 Анализатор реального времени** | `fortress-analyzer.ps1` проверяет каждую минуту службы, DNS UDP/TCP, Tor, адаптеры, анти-escape правила, CPU/RAM/диск и прямые утечки. Реформирует сервисы, DNS, брандмауэр и upstream после двух багов Reboot AdGuard. Статус в `data/analyzer-state.json` и события в `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare использует Tor** | Мост использует Primary Quad9 (`9.9.9.9` / `149.112.112.112`) с обратной стороной Cloudflare (`1.1.1.1` / `1.0.0.1`), с действительным сертификатом TLS, добавляет *EDNS0, прокладывая* RFC 8467 и отправляет бит DO (конфигурируемый с `DOH_UPSTREAMS`). |
| **⚡ Высокоскоростной оптимист** | 32 МБ ОЗУ для более чем 100 000 доменов. Мгновенные ответы в 0 мс для рекуррентных доменов, освежающие в фоновом режиме без задержки пользователя. |
| **🛡️ ДОИGoodbyeDPI)** | Сегментация на уровне безопасности пакетов TCP и SNI, чтобы избежать правительственных брандмауэров, глубокого мониторинга IPS и цензуры. |
| **🛠️ нативный порт 53 Windows 11** | Он включает в себя арбитражный сценарий, который нейтрализует угон `0.0.0.0:53 UDP` службой `SharedAccess` (ICS / Hyper-V Default Switch). |
| **🤖 Sentinel AI в реальном времени** | Скрипт Node.js, который анализирует журнал запросов в реальном времени, вычисляет энтропию Шеннона (обнаружение вредоносных программ DGA) и контролирует обычные маяки C2. |
| **🎲 Генератор движения сидений (Decoy)** | Введите статистический шум и случайные консультации по джиттеру на нейтральные и академические сайты, чтобы нарушить профиль привычек просмотра. |
| **🐕 Watchdog Reportable** | Служба фонового мониторинга отслеживает состояние Tor, AdGuard Home и GoodbyeDPI и автоматически инициирует их сбой. |
| **🌱 СолиситорUnbound)** | Профиль `privacy`: решается из корня с помощью локальной проверки DNSSEC, без делегирования на Quad9 / Cloudflare. Ни одна третья сторона не видит шаблона консультаций. |
| **🔐 антирулевая пластина** | ACL только для чтения, автоматическое восстановление обслуживания, сторожевая собака с повторением каждые 5 минут, каждые 10 минут и знак SHA256 сценариев. |
| **🕵️ Конфиденциальность** | Firefox с однородным отпечатком пальца (UTC часовой пояс, язык en-US) и изолированными файлами cookie Chrome / Edge без сторонних файлов cookie или прямого WebRTC. |
| **🔗 Местные протоколы** | Деактивирует LLMNR, NetBIOS о TCP/IP, WPAD и SMBv1 (сервер и клиент), закрывая отравление именем и ретрансляцию NTLM в локальной сети. Обратимый с `-Undo`. |
| **🪟 Windows** Edit Profiles | Он обнаруживает Home, Pro, Education или Enterprise и применяет только закаливание, которое поддерживает это издание, не нарушая ядро DNS / Tor. |
| **🔎 Snort 2.9.x Win64 IDS (факультативно)**| Пассивный сетевой мониторинг `C:\Snort` отслеживает Npcap, сосуществующий с WinDivert (`scripts/setup-snort.ps1`),**55 локальных правил** (`config/local.rules`), нажимает `ntfy` с помощью Tor (`scripts/snort-notify.ps1`), диспетчера консоли (`GESTOR_SNORT.cmd`), 1 клика (`COMPROBAR_SNORT.cmd`) и Reversion (`revert_snort.ps1`). Также в качестве самостоятельного проекта и выпуска: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (автономный и совместный). |

---

## 🪟 Edit Совместимость Windows и Ethernet

Установщик обнаруживает фактическое редактирование системы и адаптирует закаливание:

| Редактировать | профиль | Что добавить в ядро |
|---|---|---|
| **Home**Z | Базовый | Просто DNS / Tor / брандмауэр / отказ / ядро сторожевой собаки. |
| **Прости** | продвинутый | Реестр брандмауэров, реестр клиентов DNS, аудит Defer (ASR / NP / CFA), App Control, BitLocker и Hyper-V / Sandbox при чтении. |
| **Образование** | Образование | Все о Pro плюс AppLocker, Creative Guard и Application Guard в чтении. |
| **предприятие** | Компания | Все об образовании и консолидированный отчет `edition-hardening.report.json`. |

Реальное издание гласит: Домашний компьютер не может запускать модули Pro.
Образование или Предприятие и Про не могут управлять образованием / Предприятием, или
Даже заставлять `-Edition` вручную (порезы профиля и предупреждения).

**Вы работаете на Ethernet и WiFi?** Да. Установщик и исправление Failsecure
IPv4 `127.0.0.1` для всех адаптеров с IP, включая WiFi,
Виртуальный и не связанный. IPv6 `::1` также применяется, когда куча IPv6
Уполномоченный в этой команде отключен политикой
(`DisabledComponents=255`), поэтому нет адреса IPv6 для настройки и нет
Этот протокол просочился. Брандмауэр блокирует порт (не интерфейс) и
AdGuard/Tor слушать в режиме обратной связи. Проверьте специальные случаи
как VPN, который навязывает вам DNS, IPv6-только сети или закрытые порталы. матрица
полные, контрольные команды, и эти случаи находятся в
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.ru.md)** и изменение DNS
IPv4/IPv6 в **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.ru.md)**.

---

## Быстрое развертывание 🚀 (1 клик)

> 🔰 **Это ваш первый раз?**используйте**[Easy Installation Guide](docs/INSTALACION-FACIL.ru.md)**.
> Скачать ZIP, разкупить их в любом месте и дважды щелкнуть
> `INSTALAR-TODO.cmd`. Установщик загружает AdGuard Home, Tor и GoodbyeDPI,
> Создайте пользователя панели и оставьте все функционирующим. Снорт необязателен.

### Установка на шаг (рекомендуется, Windows)

1. Скачать репозиторий с помощью **Code → Скачать ZIP** и разкупить его.
2. Дважды щелкните `INSTALAR-TODO.cmd` и примите уведомление Windows.
3. Подожди. В конце вы увидите панель, пользователя `admin` и путь файла.
Пароль (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

Установщик скачивает программы со своих официальных страниц, завершает
AdGuard Home Assistant для API (без браузера) и спросите, хотите ли вы Snort.
Пароль никогда не записывается в журналах установки.

### Ручная установка (продвинутая)

1. Установите AdGuard Home в `C:\AdGuardHome` и создайте своего пользователя в качестве помощника.
2. Unzip Tor в `C:\Tor` и GoodbyeDPI в `C:\GoodbyeDPI`.
3. Дважды щелкните `INSTALAR.cmd` и следуйте инструкциям.

Чтобы проверить статус в любое время, дважды щелкните `COMPROBAR.cmd`.
Чтобы отменить изменения, дважды щелкните `DESINSTALAR.cmd`.

### Требование
1. **Windows 11 или 10 (64-разрядная)** с PowerShell 5.1 или PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) установлен или декомпилирован в `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) установлен как сервис (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) установлен как сервис (`service_install_russia_blacklist.cmd` или аналогичный).
5. [Node.js](https://nodejs.org/) (необязательно, но рекомендуется для AI Sentinel и Fancy Traffic).

### Автоматическая установка

> **О новом** компьютер, использовать `INSTALAR.cmd` (или простое руководство): этот установщик
> Advanced предполагает, что у AdGuard Home уже есть администратор, созданный на его веб-сайте.
> Помощник и не генерирует хеш пароля самостоятельно.

Открыть PowerShell консоль как **Администратор** и бежать:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Установщик:
* Нейтрализует захват порта 53 в Windows 11.
* Назначьте AdGuard Home исключительно на `127.0.0.1:53` (и `::1:53`, если включен IPv6).
* Копировать защищенный шаблон конфигурации `AdGuardHome.template.yaml`, если не существует предыдущей конфигурации.
* Настройте все адаптеры nonloopback с IP на `127.0.0.1` и добавьте `::1` только в том случае, если активирована куча IPv6.
* Обнаруживает Windows Home / Pro / Education / Enterprise и применяет закаливание, позволяющее каждую проблему.
* Применяя выбранный профиль DNS (`-Profile tor|speed|censorship|privacy`) `tor` выполняет поиск по мосту DoH / Tor, а `privacy` развертывает повторяющийся Unbound.
* Унифицируйте отпечатки пальцев браузера и изолируйте файлы cookie (`harden-browser-privacy.ps1`).
* Подключает LLMNR, NetBIOS к TCP/IP, WPAD и SMBv1 (`harden-network-protocols.ps1`).
* Скрипты Blinda, службы и задачи по борьбе с обработкой (`protect-fortress.ps1`).
* Он обыскивает Сторожевого пса с повтором каждые 5 минут, его анализатор каждую минуту и его опекун каждые 10 минут.
* Он работает под управлением 28 контрольных пакетов мониторинга (и дополнительно интегрирует идентификаторы Snort с `-IncludeSnort` или `scripts\setup-snort.ps1`).

Собственный рекурсивный профиль (необязательно, рекомендуется для максимальной конфиденциальности):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Установщик также принимает `-Profile tor|speed|privacy|censorship`, если вы выбираете
`privacy` без Unbound уведомляет и использует `tor`.

---

## 🧪 мониторинг и диагностика

Чтобы проверить в любое время, что крепость функционирует на 100%:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Ожидаемый результат:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

Чтобы также проверить **Snort IDS** в 1 клик: Дважды щелкните `COMPROBAR_SNORT.cmd` (или `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Для управления Snort с управляемым меню (статус, оповещения, правила, конфигурация, проверка, обслуживание, ротация, уведомления, целостность, отчет и задачи): Дважды щелкните `GESTOR_SNORT.cmd` (или `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Чтобы самостоятельно проверить (не полагаясь только на собственные скрипты), что нет утечек, смоделированных блоков или вводящего в заблуждение кэша - отрицательные тесты против `8.8.8.8` / `853`, DNSSEC сломанный `dnssec-failed.org`, фактический выход IP Tor, `alert.ids` live и целостность SHA-256 - проверьте [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.ru.md).

---

## 📈 Анализатор реального времени

Установщик регистрирует `AdGuardHome_Fortress_Analyzer`, который запускает цикл
Каждую минуту. Анализатор проверяет сервисы `AdGuardHome`, `tor` и
`GoodbyeDPI`, фактический DNS от UDP и TCP, DNSPort 5350, только мост 5336
Если YAML использует их, адаптеры, антиутечки, Heartbeat, CPU,
RAM и диск. Если что-то не удается, запустите сервис, повторно подавайте `127.0.0.1`,
Реактивирует правила и, если установленный мост не отвечает, но 5350 делает, изменяет
Добраться до `127.0.0.1:5350`. После двух неисправностей DNS AdGuard снова запускается
Охлаждение.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Оповещения регистрируются в `data/analyzer-events.jsonl` и `analyzer.log`.
Необязательно (опционально) вы можете включить внешние предупреждения `ntfy` или Telegram.
Детали и границы в [docs/ANALYZER.md](docs/ANALYZER.ru.md).

## 🔎 Новости от 2.2.4 - установка на шаг для начинающих

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**Скачать Double Click AdGuard HomeTor Expert Bundle и другие GoodbyeDPI со своих официальных страниц, полностью AdGuard HomeAPI Wizard, примените крепость, установите сервисы и проверьте результат.
- **Автоматические загрузки и учетные данные (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: Загрузите и удалите компоненты из мощной формы (`-SoloLista`, `-Force`) и создайте пользователя и пароль панели `/control/install/configure` без браузера.
- Пароль **за пределами журналов**: `instalar-todo.log` больше не содержит пароль панели. Он хранится только в `C:\AdGuardHome\PANEL-CREDENCIALES.txt` и `config\.env`.
- **`LEEME-PRIMERO.txt`** с 4 шагами установки внутри пакета.

## 🔎 Новости от 2.2.8 - `test_fortress.ps1` Без администратора

- **Испытание автоподъемности `scripts/test_fortress.ps1`)**Если он не работает в качестве администратора, он переиздается в повышенное окно с UAC.`-NoExit` для сохранения результата) и заканчивается кодом 1. если ОАК отменен, объясните, как его запустить (`COMPROBAR.cmd` или PowerShell в качестве администратора.
- **Без ложного разрешения** Ранее ACL `C:\AdGuardHome` спровоцировал «Отклоненный доступ» на проверках 14, 16, 20, 21 и 23 (21/28), даже если оборудование было правильным. Check 16 использует `$env:FORTRESS_DIR` (по умолчанию `C:\AdGuardHome`) и `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Проверить** `test_fortress.ps1` 28 / 28 в высоком, `integrity-check.ps1 -Verify` 49 неизмененные файлы и регенерированный коллектор (`-Create`). Об этом сообщает `CHANGELOG.md` и `AUDITORIA.md` H8.

## 🔎 Новости от 2.2.7 - Сильнее Снорт и полный менеджер

-  **55 местных правил `config/local.rules`, `extras/snort/local.rules`)** 23 новых правила `SID 1000090` – `1000112`) против грубой силы SSH/RDP, сканеров ICMP и наводнений, удаленных из-за пределов LAN, портов Telnet/FTP/SMB/RDP/VNC/SSDP в Интернет, бэкдоров/C2 (`1337, 4444, 4445, 6667, 31337`), высокая эксфильтрация ICMP, пользовательские агенты (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) и скачать `.exe` / `.ps1` / `.bat` по HTTP.
- **: Менее фальшивый позитивный** `HOME_NET` включает в себя локальный многоадресный `224.0.0.0/4` LAN SSDP / UPnP (`239.255.255.250:1900`) перестает маркировать `1000100`. Все новые DII имеют `event_filter` по происхождению (60 или 120 с).
- **Менеджер Снорта`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: консольная программа с 12 опциями (статус, оповещения, правила и поиск по SID, конфигурация, проверка, сервис, ротация, ntfy уведомления, целостность, полный отчет, задачи и подробная помощь) и `-Opcion N` Прямой режим для автоматизации.
- **горячо проверенный**: `snort -T` с 55 правилами, фактическая съемка `1000090`, `1000101`, `1000105` и `1000110`, проверенный менеджер и `verify_snort.ps1` 28/28.

## 🔎 Новости от 2.2.3 - Snort 2.9.x Win64 IDS native

-  **Автоматический  `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x конфигурация Win64 в пассивном режиме на физический адаптер локальной сети**Npcap** (`LoopbackSupport=1`, `checksum_mode: none` сосуществование с `WinDivert` (GoodbyeDPI) без вмешательства в работу порта `53`.
-  **27 местных правил `SID 1000001` – `1000081`)**: они обнаруживают контролируемые домены, пинг CRI в LAN, сканирование Nmap (SYN / FIN / XMas / NULL / Payload), SSH `:22`) и РДП (`:3389`), DNS/ DoT За пределами AdGuard/Tor Traffic mDNS / LLMNR / NBT-NS и нападения WPAD.
- **Постоянное обслуживание, толчок DPAPI / Tor и ротация (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS` сервис, автоматический мониторинг в Сторожевом псе, `alert.ids` ротация и `ntfy` с информацией DPAPI Шифр через Tor SOCKS5 (`127.0.0.1:9050`) с *ограничение скорости* Внутренняя санация IP.
- **1 клик и четкая версия**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) и `revert_snort.ps1`. Полное руководство по [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.ru.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ Новый 2.2.0 - Криптографическая и цепочка поставок

- **Bridge DoH / Tor без печати + *EDNS0 прокладка* (`scripts/doh-tor-bridge.js`)**: Удаляет уникальный `User-Agent`, заполняет пакеты DNS 128 байтами (RFC 8467) и каждые 10 минут вращает схемы SOCKS5 с помощью `IsolateSOCKSAuth`.
- **Контроль `9051` аутентифицированный`CookieAuthentication 1`)**блокировать локальные непривилегированные запросы в Tor `watchdog.ps1` и `tor-bridges.ps1` Автоматическая аутентификация с помощью cookie/пароля.
- **Anti-bypass DoQ (`853/UDP`) и публичный DoH (`443`)**: Скоординированные правила в Windows Firewall и `nftables` (и временно отключены `failsafe-dns.ps1` в экстренной ситуации).
- **`.env` Секреты с Windows DPAPI (`scripts/protect-env-secrets.ps1`)** и `ai_dns_guard.js` Консультации с Близнецами, направляемые Tor SOCKS5 (`AI_USE_TOR=1`, *закрытый*).
- **Integrity Authenticode + CI/**Armoured Release: Подписание валидации на критических двоичных файлах, действия, установленные неизменными SHA,**CodeQL**JS и**SLSA Provenance** в релизах.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## Новости 🛡️ от 2.1.0 - Сеть и загрузка Tor

- **Пуэнте-Тор помогает`scripts/tor-bridges.ps1`)**Обнаружен блок Tor
`ControlPort 9051` (сильная миграция с `-EnsureControl`)
и применять `snowflake` или `obfs4` после подтверждения
`tor.exe --verify-config` и `.bak-bridges-*` копии. Обратимый с `-Undo`.
- **Выход на пенсию по восходящей линии (`scripts/rotate-upstream.ps1`)** Проверено: Тест
разрешение и DNSSEC (bit) `AD`) `127.0.0.1:5336`, `127.0.0.1:5350` и
`127.0.0.1:5335` перед изменением спроса на `UPSTREAM_ROTATION=1`
`config/.env` (ежедневное задание `AdGuardHome_Fortress_UpstreamRotate` в 04:) 00),
Действует без изменений YAML + `--check-config` и автоматически сбрасывается, если не удалось
После проверки порта 53.
- **Внешняя опция (`scripts/fortress-alerts.ps1`)**: Уведомление о `ntfy`
(`https://` или `http://127.0.0.1` / `localhost`) или Telegram (TLS 1.2 +), если
Трубопровод падает или Failsafe попадает в аварийную ситуацию. Просто отправьте оборудование, уровень,
код, заданное сообщение и время UTC (никогда не домены или запросы)
Частота `ALERT_MIN_INTERVAL`.
- Утечка **Anti-Linux с `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` с Tor Numeric UID (`--tor-uid N`)
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` и `--status`.

Дополнительные ключи, добавленные в `config/.env` (перемещаются автоматически)
установщик без перезаписи существующих значений: `UPSTREAM_ROTATION`,
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` и `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ знает риски и операционные ограничения

Перед развертыванием крепости в производственных условиях или на ежедневных площадках учитывайте следующие технические аспекты:

1. **Влияние GoodbyeDPI / WinDivert на античиты и EDR**:
   - GoodbyeDPI использует драйвер фильтрации пакетов [WinDivert](https://reqrypt.org/windivert.html).
   - Некоторые современные системы защиты от ловушек видеоигр (например). *Vandard*, *Easy Anti-Cheat*, *BattlEye*) или корпоративные EDR-решения могут обнаруживать наличие или инъекцию пакетов WinDivert как аномальную активность или конфликт крючков. Если вы столкнулись с несовместимостью, вы можете приостановить или удалить службу GoodbyeDPI, не влияя на локальное разрешение DNS Tor.
2. **Начальная задержка разрешения DNS от Tor**:
   - Консультации DNS, проходящие через три прыжка сети Tor, испытывают типичную задержку между **200 мс и 800 мс** при первой консультации (промах кэша).
   - Тем не менее, с **Caché Optimist в RAM**(32 МБ / 100 000 + журналов), консультации после обычного домена мгновенно разрешаются в**0 мс**, освежаясь в фоновом режиме без наказания за просмотр пользователя.
3. **High Risk TLDS (`.zip`, `.mov` и т.д.) Предупредительная блокада**:
   - Конфигурация по умолчанию блокирует домены, использующие TLDS, часто связанные с кампаниями по фидингу и расширению файлов (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream` и т. Д.). Если у вас есть доступ к некоторым законным корпоративным сайтам в соответствии с этими TLD, вы можете добавить исключение в `Filtros -> Reglas personalizadas` на AdGuard Home (ej: `@@||ejemplo.zip^`).
4. Университет **и корпоративные сети, закрытые порталы и VPN**:
   - В кампусе или компаниях Failsecure видит, что местный порт `127.0.0.1:53` жив и держит закрытым внешний порт `53`, а *Split-DNS* или *Kill-Switch* с WFP и `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Смотрите подробную диагностику и как жить или делать паузу с [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.ru.md#использование-в-университетах-на-рабочих-местах-и-с-vpn).

---

## Структура хранилища 📁

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Официальный сайт и полная документация

Вся полная техническая документация доступна на сайте **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officer**:

* 📖 **[Всестороннее мастер-руководство по Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Философия, модель угроз, диаграммы и полная конфигурация.
* 🏛️ **[Архитектура и поток данных](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Временная диаграмма последовательности, оптимистичный кэш RAM и цикл пакетов.
* 🔒 **[криптография DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Цепочка доверия (KSK / ZSK / RSIG) и нейтрализация похищений интернет-провайдерами.
* Решение 🛠️ **[Final Port 53 для Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: Обратная инженерия `ipnathlp.dll`, использование `IcsDnsEnabled` и арбитраж сокетов.
* 🤖 **[Sentinel AI и Seat Traffic](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Алгоритм энтропии Шеннона для DGA, маяков C2 и случайного джиттера (20-55).
* 🎯 **[Списки недвижимости и федералы](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Каталог активных списков, расширенный синтаксис и динамические каналы (URLhaus / ThreatFox).
* 🌐 **[Навигация и](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypled Customer Hello (ECH), деактивация LLMNRNetBIOS и WPAD В Windows.
* 🔎 **[Snort 2.9.x IDS Native для Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Пассивная интеграция с Npcap и WinDivert, 55 локальных правил, диспетчер консолей, оповещения `ntfy` с использованием Tor и реверсии.
* 📡 **[Интеграция в маршрутизаторы и мобильные устройства](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Защита для всей локальной сети (умные телевизоры, мобильные устройства, консоли) и мобильного VPN (WireGuard / Tailscale).
* ⚡ **[Контрольные показатели и эксплуатационные испытания](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Кредит в 0 мс с оптимистичным кэшем, воздействием на память (< 180 МБ) и тестовыми скриптами.
* 🚨 **[Операционное и аварийное восстановление](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Процедуры техобслуживания, ротация Тора и игровые книжки с инцидентом.
* Сети 🏫 **[University Networks, VPN и](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connecting Cortes: Полный диагноз кампуса (*eduroam*), закрытые порталы, VPN + DNS и другие сокращения сети.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 независимых и разрушительных испытаний, чтобы доказать, что вся защита действительно действует.

---

## Проект поддержки 💚 (революция)

Проект является и будет оставаться открытым по лицензии MIT. Если это зависит от тебя
Полезно, вы можете отдать прямо на мой счет Revolut, без магазинов, лицензий
и заказов с помощью:

**https://revolut.me/jpscalero**Z

Кнопка**спонсора**от GitHub использует ссылку, указанную на
[`.github/FUNDING.yml`](.github/FUNDING.yml). Ни подиума, ни телеги,
Информация о клиенте: Пожертвование сделано в Revolut и это хранилище не
Он ничего не получает.

## Официальные каналы 🧭 (все на GitHub)

| Что? | Где? |
|---|---|
| Код и документация | Этот репозиторий и [`docs/`](docs/) |
| Грузы | [Реакции](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Поддержка сообщества | [выпускает](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Гранты | [Восстановление](https://revolut.me/jpscalero) |

Нет внешнего сайта: охват, техническая документация и разработки
Они живут в Readme, `docs/` и GitHub.

## Автор 👤
* **Jpscalero** - [GitHub](https://github.com/jpscalero)

## Лицензия и политика 📄
* **Лицензия:** Лицензия MIT. См. файл [LICENSE](LICENSE) для более подробной информации.
* **История** Изменения: Проверка [CHANGELOG.md](CHANGELOG.ru.md).
* **Security и** Reporting: Проверьте [SECURITY.md](SECURITY.ru.md).
* **Руководство по взносам**Проверить [CONTRIBUTING.md](CONTRIBUTING.ru.md).

---

## Статус и этапы проекта 🧭

| Фаза | Контент | государство |
|---|---|---|
| 1. профессионализация | Reactual CI (PowerShell, Node, Config, Secrets, Docs), Issues and PR-шаблоны, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Коррекция производства | Сеть Failsecure, `config/.env` ACL, SHA256 портативный узел, питчер `.cmd` / `.vbs` и без петель | ✅ |
| 3. Конфиденциальность и укрепление | `AI_MODE`, изоляция схемы Tor, Firewall 853 / mDNS, браузер DoH, набор из 27 тестов | ✅ |
| 4. Операция | Uninstaller с откатом, несетевые тесты, `-DryRun` на установщике, Docker / Linux профиль + `nftables` | ✅ |
| 5. Независимость и защита | Рекурсивный Unbound, DNS-профили, проверенное вращение, мосты Tor, оповещения о включении, слой анти-обработки и целостность SHA256 | ✅ |

## 🔒 Sentinel: конфиденциальность  Режим

Сторожевой должен видеть домены, чтобы обнаружить DGA и избиение, и это плохо.
Обещание конфиденциальности. `AI_MODE` дает четкое обязательство:

| Режим | Что с оборудованием | обнаружение | Рекомендуемое использование |
|---|---|---|---|
| `off` | Ничего. | Местная эвристика | Максимальная конфиденциальность |
| `local` | Ничего (модель в `127.0.0.1:11434`) | Локальная модель | с достаточным количеством GpU/RAM |
| `aggregate` *(по умолчанию)* | Хэш с солью + энтропия, длина и TLD | средний | Ежедневное использование |
| `full` | Полный домен для Gemini | высокий | депурация |

## Проверка 🧪

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Проверка 2026-11-28:** исправили сердцебиение / ACL сторожевой собаки
> доступ к многообразию, выдающийся NetBIOS и усиление DNS-тестов.
> Итоговый результат: **23 / 23**. Полный отчет, основные причины и границы DNS
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.ru.md).
>
> С сегодняшними анти-побег правилами, DNS не решает и
> Функциональным статусом является `127.0.0.1`, и Failsecure сохраняет его. Не деактивировать
> Ненадежный или открытый порт 53 без пересмотра модели угрозы.

## 🆘 Если что-то не получается

1. **Без интернета после** изменить: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **без общей резолюции**: Обзор режима ЧП `failsafe.log` оставьте DNS общедоступным.
3. **возвращается в**: `scripts\uninstall_fortress.ps1` (сохраняет данные, кроме `-RemoveData`).
4. Полное руководство по [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.ru.md).

## 📚 Документация

| Документация | Контент |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.ru.md) | Установка с нуля для начинающих |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.ru.md) | Главная / Про / Образование / Предприятие, модули и Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.ru.md) | Проектирование данных и поток |
| [docs/LIMITS.md](docs/LIMITS.ru.md) | Что не защищает крепость |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.ru.md) | Модель угрозы |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.ru.md) | Типичные проблемы и решения |
| [docs/ANALYZER.md](docs/ANALYZER.ru.md) | Анализатор и ремонт в реальном времени |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.ru.md) | Дорожная карта полной архитектуры (`2.2.1 → 5.0.0`) с критериями выхода |
| [docs/LINUX.md](docs/LINUX.ru.md) | Linux / Docker Profile |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.ru.md) | Естественная интеграция Snort 2.9.x Win64 IDS, локальные правила, оповещения Tor / `ntfy`, 1 клик проверка и реверсия |
