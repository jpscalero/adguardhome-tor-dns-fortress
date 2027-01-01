# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Текущая версия: 3.0.0** — Выстроено **от самого простого (3 клика, без знаний ИТ) до самого глубокого уровня** (6-уровневая архитектура, Snort IDS с 76 правилами, локальный Fortress XDR v4.5.2 с 4 ONNX + LLM 8B и дорожная карта из 5 проектов / 28 RFC Issues). **174 автоматических теста** и **29/29 живых проверок**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.ru.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.ru.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![Snort IDS: 76 локальных правил](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.ru.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

---

## 🟢 Уровень 1 — Базовый: Старт в 3 клика (без знаний ИТ)

### Что делает этот проект простыми словами?
1. **Удаляет рекламу, трекеры и вредоносные сайты** на всём компьютере (в браузерах и программах).
2. **Скрывает от вашего интернет-провайдера, какие сайты вы открываете**, отправляя зашифрованные DNS-запросы через Tor без замедления видео, игр и загрузок.
3. **Сам за собой следит и восстанавливается**, а проверить его или полностью удалить можно в любой момент двойным щелчком мыши.

### Суперпростая установка (3 шага мышкой, ноль команд)

1. **Скачайте пакет:** перейдите в **[Releases (последняя версия v3.0.0)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)** и нажмите на `fortress-v3.0.0.zip` (или нажмите зелёную кнопку **`Code` → `Download ZIP`** выше).
2. **Распакуйте папку:** нажмите правой кнопкой мыши на ZIP-архив → **`Извлечь все...`** → нажмите **`Извлечь`**.
3. **Дважды щёлкните по [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd):** когда Windows спросит разрешение на внесение изменений, нажмите **`Да`** и подождите несколько минут.

> [!TIP]
> **Никогда раньше не пользовались GitHub или PowerShell?** Прочитайте **[Пошаговое руководство по простой установке](docs/INSTALACION-FACIL.ru.md)** или откройте [`LEEME-PRIMERO.txt`](LEEME-PRIMERO.txt). Установщик скачивает всё с официальных сайтов с проверкой цифровой подписи и SHA-256, создаёт панель управления на `http://127.0.0.1:3000` и надёжно сохраняет пароль в `C:\AdGuardHome\PANEL-CREDENCIALES.txt`. **Snort и Fortress XDR необязательны** (если откажетесь от них, всё остальное будет работать точно так же).

### Ваши 5 кнопок в 1 клик (без консоли)

| Файл | Что делает при двойном щелчке |
| :--- | :--- |
| **[`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd)** | Автоматически устанавливает и настраивает всё с нуля |
| **[`COMPROBAR.cmd`](COMPROBAR.cmd)** | Проверяет, что крепость активна на 100 % (**29/29 OK**) |
| **[`DESINSTALAR.cmd`](DESINSTALAR.cmd)** | Отменяет все изменения и возвращает Windows в исходное состояние |
| **[`COMPROBAR_SNORT.cmd`](COMPROBAR_SNORT.cmd)** | Проверяет систему обнаружения вторжений Snort IDS (только если включали её) |
| **[`GESTOR_SNORT.cmd`](GESTOR_SNORT.cmd)** | Открывает простое меню из 12 пунктов для управления Snort |

### Совместимость с Windows и сетью (автоматическая)

Работает на **Windows 10 и Windows 11 (64 бит)** по **Wi-Fi или кабелю Ethernet**. Установщик сам определяет вашу редакцию Windows и применяет только совместимые настройки:

| Редакция | Применяемый профиль | Что включается автоматически |
| :--- | :--- | :--- |
| **Home** | Базовый | Полное ядро DNS + Tor + Unbound + брандмауэр + failsafe + watchdog + анализатор |
| **Pro** | Расширенный | Всё из Home + журналирование брандмауэра/DNS, аудит Defender (ASR/NP/CFA), App Control, BitLocker и Hyper-V/Sandbox |
| **Education** | Образовательная | Всё из Pro + AppLocker, Credential Guard и Application Guard (режим чтения) |
| **Enterprise** | Корпоративная | Всё из Education + сводный отчёт `edition-hardening.report.json` |

Подробности см. в [docs/EDICIONES-WINDOWS.ru.md](docs/EDICIONES-WINDOWS.ru.md) и [docs/DNS-ALL-INTERFACES-2026-11-28.ru.md](docs/DNS-ALL-INTERFACES-2026-11-28.ru.md).

### 🆘 Что делать, если возник сбой или пропал интернет?
1. **Быстрая диагностика:** выполните `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`.
2. **Откат за 10 секунд:** дважды щёлкните [`DESINSTALAR.cmd`](DESINSTALAR.cmd) (и `revert_snort.ps1`, если включали Snort).
3. **Сети университетов, отелей или VPN:** изучите [docs/TROUBLESHOOTING.ru.md](docs/TROUBLESHOOTING.ru.md) и [docs/LIMITS.ru.md](docs/LIMITS.ru.md).

---

## 🟡 Уровень 2 — Средний: Профили DNS, приватность и проверка

### Расширенное развёртывание через PowerShell (Администратор)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS-крепость (профили: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Опционально) Собственный рекурсивный резолвер Unbound (профиль privacy, ноль сторонних сервисов)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Опционально) Пассивный Snort IDS (76 правил + оповещения DPAPI через Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Опционально) Локальный Fortress XDR (4 ONNX + LLM 8B по запросу + Sysmon + JA4)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Для **Linux и усиленного Docker** (`read_only`, `cap_drop: ALL`, `nftables` IPv4/IPv6): см. [docs/LINUX.ru.md](docs/LINUX.ru.md).

### Приватность дозорного: `AI_MODE`

| Режим | Что покидает компьютер | Основной движок | Рекомендуемое применение |
| :--- | :--- | :--- | :--- |
| `off` | **Ничего** | 18 локальных эвристических сигналов | Максимальная простота без XDR |
| `local` | **Ничего** (`127.0.0.1:18443` / `11434`) | **Локальный Fortress XDR (4 ONNX + 8B LLM)** | **Максимальная защита + ноль облака** |
| `aggregate` *(по умолчанию)* | Только солёный HMAC-хеш + метрики | Эвристики + локальный мост XDR при активации | Сбалансированное ежедневное использование |
| `full` | Полный домен (через Tor `AI_USE_TOR=1`) | Глубокий анализ при отладке | Только контролируемые испытания |

### Живая проверка и 174 автоматических теста

```powershell
# Комплексная живая диагностика (29 проверок, автоповышение UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Анализатор в реальном времени (один ручной проход; запускается каждую минуту)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Автоматические наборы тестов репозитория (174 теста)
npm test                   # 140 тестов ядра, моста DoH, watchdog и регрессий
npm run test:ai            # 11 тестов ИИ DNS (18 признаков, baseline, обратная связь, guard)
npm run test:admin         # 3 привилегированных теста ACL и health в Windows
npm run test:xdr           # 20 тестов pytest для Fortress XDR v4.5.2
npm run lint:ps            # 71 скрипт .ps1 с валидным синтаксисом и UTF-8 BOM
npm run validate:config    # Инварианты YAML + приватность + защита от утечек
```

Независимые негативные проверки (*Zero-Trust* против `8.8.8.8`/`853`, `dnssec-failed.org`, реального выхода Tor, `alert.ids` и SHA-256) см. в [docs/VERIFICACION-CERO-CONFIANZA.ru.md](docs/VERIFICACION-CERO-CONFIANZA.ru.md).

---

## 🟠 Уровень 3 — Продвинутый: 6-уровневая архитектура и Snort IDS (76 правил)

> 📖 Формальный дизайн, профили DNS и инварианты fail-closed описаны в [docs/ARCHITECTURE.ru.md](docs/ARCHITECTURE.ru.md) и на [Официальной Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Станция Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Браузеры + Приложения<br/>(Встроенный DoH/WebRTC заблокированы)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Шум CSPRNG + Джиттер"]
        Apps -->|UDP/TCP 53 кэш 0мс| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Кэш · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Уровень ИИ DNS + Fortress XDR v4.5.2 (100% Локально)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 признаков · Baseline · Обратная связь HMAC"]
            XDR["🧬 Fortress XDR API (127.0.0.1:18443)<br/>4 ONNX (DGA/Tunnel/PE/Behavior) · 400 Sigma · Ленивый YARA"]
            Sensors["📡 Живые нативные сенсоры<br/>Sysmon wevtapi.dll · Потоковый JA4 tshark<br/>DNS Bypass (ID 3 против 22) · Memscan RWX HVCI"]
            Graph["🕸️ Временной граф + LLM 8B по запросу<br/>Foundation-Sec-8B + Адвокат дьявола (0 MiB VRAM в простое)"]
            Sentinel <-->|Bearer Token| XDR
            Sensors --> XDR
            XDR --> Graph
        end

        subgraph Ops_Layer ["🐕 Отказоустойчивость и периметровая NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Анализатор 1 мин + Страж 10 мин"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 правил)<br/>Обход DoH · Туннелирование · C2 · Латеральное движение · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Контроль и восстановление| AGH
        Watchdog -.->|Контроль и восстановление| Snort
    end

    subgraph Transport ["🧅 Анонимность и обход DPI"]
        Bridge["🔌 Мост DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Рекурсивный Unbound (127.0.0.1:5335)<br/>Профиль privacy · QNAME Min · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Сегментация TCP · Обфускация SNI"]
    end

    subgraph External ["🌍 Интернет / Сеть Tor"]
        Resolvers["🔒 Основной Quad9 + резервный Cloudflare (DoH)<br/>+ Корневые серверы DNSSEC (профиль privacy)"]
        Onion["🧅 Скрытые сервисы .onion"]
    end

    AGH -->|Профиль tor| Bridge
    AGH -->|Профиль privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Оповещения DPAPI через Tor| Tor
    Tor --> Resolvers
    Tor --> Onion
    Unbound --> Resolvers
```

### Подтверждённые технические опоры

| Уровень | Компоненты | Подтверждённые гарантии |
| :--- | :--- | :--- |
| **🧅 Защищённая плоскость DNS** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 профиля (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 Б (RFC 8467), ротация `IsolateSOCKSAuth`, `CookieAuthentication 1`, блокировка WFP для DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` и DoH-IP на `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 локальных сигналов (DGA, фишинг/омоглифы, туннелирование TXT/NXDOMAIN, Fast-Flux, маякование), солёный HMAC-кэш, соблюдение allowlist при триаже, строгое редактирование вне `AI_MODE=full` и атомарный карантин с откатом. |
| **🔎 Периметровая Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 локальных ASCII-правил**, проверенных `snort -T` (обход DoH TCP/UDP/SNI, DNS-туннелирование, утечки `.onion`, C2 Cobalt Strike/Sliver/IRC, латеральное движение WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` против шума, ACL по областям и оповещения `ntfy` с DPAPI через Tor в режиме fail-closed. |
| **🐕 Самовосстановление и ACL** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Ступенчатый Watchdog v3.1, failsafe fail-closed по умолчанию, анализатор каждые 60 с, чистый арбитраж порта 53 (`IcsDnsEnabled=0`), автоматическая очистка остаточных ACE (`S-1-5-21-...`), закрытие LLMNR/NetBIOS/WPAD/SMBv1 и манифест SHA-256 + Authenticode. |

> [!IMPORTANT]
> **Два совместимых релиза для Snort IDS:** ядро DNS + XDR публикуется здесь с **76 встроенными правилами**; **Snort IDS** также имеет собственный репозиторий ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) для автономной установки без AdGuard/Tor. Полное руководство см. в [SNORT_WINDOWS_INTEGRATION.ru.md](SNORT_WINDOWS_INTEGRATION.ru.md).

### ⚠️ Известные риски и эксплуатационные ограничения

1. **GoodbyeDPI (`WinDivert`) и античиты/EDR:** некоторые ядерные античиты (*Vanguard*, *EAC*, *BattlEye*) могут конфликтовать с `WinDivert64.sys`; можно остановить `GoodbyeDPI` без потери DNS через Tor и Fortress XDR.
2. **Холодная задержка в Tor:** первый промах кэша на 3 узлах занимает `200–800 мс`; оптимистичный кэш 32 МБ в RAM обрабатывает повторы за **0 мс**.
3. **Домены верхнего уровня высокого риска:** `.zip`, `.mov`, `.country` и др. блокируются по умолчанию; добавляйте точечные исключения (`@@||ejemplo.zip^`) в AdGuard при необходимости.

---

## 🔴 Уровень 4 — Глубокий: Локальный Fortress XDR v4.5.2, модель STRIDE и 5 проектов (`v3.1 → v5.0`)

### 🧬 Локальный Fortress XDR (v4.5.2 — 100 % офлайн)

Каталог [`fortress-xdr/`](fortress-xdr/README.txt) содержит полный исходный код локального XDR-движка без зависимостей от облака (модели `.onnx`/`.gguf` и базы SQLite обучаются или скачиваются локально в `C:\FortressXDR\` и никогда не загружаются в репозиторий):

- **Движки и нативные сенсоры:** loopback API `127.0.0.1:18443` (Bearer 256-bit), **4 движка ONNX** (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) с проверкой SHA-256 fail-closed (`xdr_integrity.py`), **400 правил Sigma**, **ленивый YARA** (TTL 120 с), нативный читатель **Sysmon `wevtapi.dll`** (ноль дочерних процессов PowerShell), **потоковый JA4** (`tshark`), детектор **DNS Bypass** (Sysmon 3 против 22 + кэш `Dnscache`), **Memscan RWX HVCI** и **временной граф** против ложных срабатываний.
- **LLM 8B по запросу и проверенный Red Team:** `Foundation-Sec-8B-Instruct-Q4_K_M.gguf` с консенсусом **Адвоката дьявола**, очисткой осиротевших процессов и **0 MiB VRAM в простое** (~15–85 МБ RAM). Реальные метрики Red Team: **`0/520` FP**, `98,64 %` DGA (`100 %` словарные), `100 %` туннелирование/фишинг/обход и `20/20` Kill Chains. Работает в режиме **`DRY_RUN=1`** по умолчанию.

### 🗺️ 5 специализированных проектов и 28 RFC Issues (`#6`–`#33`)

Дорожная карта глубоких исследований (`v3.1 → v5.0`) разделена на **5 тематических проектов**, **5 этапов (Milestones)** и **28 технических RFC Issues**:

| Проект | Направление глубоких исследований | RFC Issues |
| :--- | :--- | :---: |
| **1. Локальный ИИ и Fortress XDR Next-Gen** | GNN GraphSAGE ONNX, 4 адаптера QLoRA GGUF, состязательное обучение + Conformal Prediction, Active Learning + векторный RAG, ETW-TI/Sleep Mask и обратимое автореагирование | `#6`–`#11`, `#23`, `#32` |
| **2. Сервер DNS, приватность и криптография** | Шардинг multi-DoH HMAC, **ODoH (RFC 9230)** поверх Tor, закрепление **SPKI + постквантовый `X25519MLKEM768` (RFC 10024)**, anti-rebinding, SMHNR + Event Log, портал авторизации, ECH и Decoy v2 | `#12`–`#19` |
| **3. Snort IDS, Suricata JA4 и NIDS Next-Gen** | Офлайн-набор PCAP в CI, двусторонний конвейер Snort↔XDR↔AdGuard, обновлятор ET Open через Tor, **Snort 3 Win64 Npcap** и **Suricata 7/8 + нативный JA4 + EVE JSON** | `#20`–`#24` |
| **4. Ядро WFP, Arti Rust, антифорензика и Hyper-V** | Killswitch WFP `default-deny`, **Arti (Rust) + Vanguards + CGO**, анонимное время NTS/`sdwdate` + пассивный NCSI + без `hiberfil.sys` и шлюз Hyper-V Whonix + амнестический режим RAM-only | `#25`–`#28` |
| **5. Цепочка поставок, AllSigned, Linux/OpenWrt и качество** | `NT SERVICE`, PowerShell `AllSigned` (TPM) + манифест HMAC-DPAPI, SBOM CycloneDX + воспроизводимый ZIP + OpenSSF Scorecard ≥ 9.0, фаззинг, панель `127.0.0.1` + Prometheus и Linux `systemd`/eBPF/VLAN | `#29`–`#33` |

Чтобы автоматически создать и привязать **5 проектов** на вкладке **Projects** в GitHub:

```powershell
gh auth refresh -s project,read:project
powershell.exe -ExecutionPolicy Bypass -File tools\sync-github-project.ps1
```

Полные подробности см. в [docs/ROADMAP-5.0.0.ru.md](docs/ROADMAP-5.0.0.ru.md), [docs/THREAT-MODEL.ru.md](docs/THREAT-MODEL.ru.md) и [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues).

---

## 📁 Структура репозитория

```text
adguardhome-tor-dns-fortress/
├── INSTALAR-TODO.cmd / COMPROBAR.cmd / DESINSTALAR.cmd / LEEME-PRIMERO.txt  # Уровень 1: 1 клик
├── COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd / verify_snort.ps1 / revert_snort.ps1
├── config/                     # Шаблоны AdGuard, Tor, Unbound, Snort (76 правил), PSL и .env.example
├── scripts/                    # Установщик, мост DoH/Tor, AI DNS Sentinel (5 модулей), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Локальный движок XDR v4.5.2 (14 модулей Python, Sysmon XML, обучение ONNX/QLoRA, Red Team, 20 тестов)
├── launchers/                  # Тихие запускатели .vbs без небезопасного поиска в PATH
├── extras/snort/               # Обёртки, синхронизированные правила и фильтры event_filter (threshold.append)
├── tests/                      # 140 тестов guard + 11 ИИ + 3 admin + фикстуры PowerShell
├── tools/                      # Валидаторы CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Усиленные контейнеры Linux (read_only, cap_drop ALL, только loopback)
├── docs/                       # Простая установка, Архитектура, Модель угроз STRIDE, Roadmap v5.0, Ограничения (12 языков)
├── .github/                    # CI 7 задач, CodeQL v4 (JS + Python), релиз SLSA, шаблоны Issue/PR/RFC
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Официальная Wiki и полная документация (12 языков, от простого к сложному)

| Уровень | Документ в репозитории | Страница в Wiki | Содержание |
| :---: | :--- | :--- | :--- |
| 🟢 1 | [docs/INSTALACION-FACIL.ru.md](docs/INSTALACION-FACIL.ru.md) | [Руководство по установке в 1 клик](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Суперпростая пошаговая установка для начинающих |
| 🟢 1 | [docs/EDICIONES-WINDOWS.ru.md](docs/EDICIONES-WINDOWS.ru.md) | [Решение проблемы порта 53 в Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Совместимость Windows Home/Pro/Ent и арбитраж порта 53 |
| 🟡 2 | [docs/TROUBLESHOOTING.ru.md](docs/TROUBLESHOOTING.ru.md) | [Runbook и аварийное восстановление](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Восстановление, кампус/VPN, порталы авторизации и ежедневная поддержка |
| 🟡 2 | [docs/ANALYZER.ru.md](docs/ANALYZER.ru.md) | [Усиление браузеров и систем](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas) | 1-минутный анализатор, ECH, отключение DoH и LAN-протоколы |
| 🟠 3 | [docs/ARCHITECTURE.ru.md](docs/ARCHITECTURE.ru.md) | [Архитектура и потоки данных](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6-уровневая топология, профили DNS, XDR и защита от вмешательства |
| 🟠 3 | [SNORT_WINDOWS_INTEGRATION.ru.md](SNORT_WINDOWS_INTEGRATION.ru.md) | [Нативная Snort IDS на Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 правил, Npcap + WinDivert, DPAPI/Tor `ntfy` и менеджер |
| 🟠 3 | [docs/VERIFICACION-CERO-CONFIANZA.ru.md](docs/VERIFICACION-CERO-CONFIANZA.ru.md) | [ИИ-дозорный и приманочный трафик](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 18 сигналов ИИ DNS, Decoy CSPRNG и деструктивные тесты |
| 🔴 4 | [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Локальный Fortress XDR и ИИ](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, Sysmon `wevtapi.dll`, JA4, DNS Bypass и Memscan |
| 🔴 4 | [docs/THREAT-MODEL.ru.md](docs/THREAT-MODEL.ru.md) | [Проверка с нулевым доверием](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Матрица STRIDE/LINDDUN, критические активы и реальные границы |
| 🔴 4 | [docs/ROADMAP-5.0.0.ru.md](docs/ROADMAP-5.0.0.ru.md) | [Roadmap, исследования и проекты](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 5 тематических проектов, 28 RFC Issues (`#6`–`#33`) и 5 Milestones |
| 🔴 4 | [docs/LIMITS.ru.md](docs/LIMITS.ru.md) | [Бенчмарки и производительность](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Прозрачные лимиты, 0 мс кэш и 0 MiB VRAM в простое |

---

## 💚 Поддержка проекта и лицензия

Проект на 100 % открыт под [лицензией MIT](LICENSE). Если он оказался полезен, вы можете поддержать его напрямую на **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Автор:** [@jpscalero](https://github.com/jpscalero)
- **Политики:** [CHANGELOG.ru.md](CHANGELOG.ru.md) · [AUDITORIA.ru.md](AUDITORIA.ru.md) · [SECURITY.ru.md](SECURITY.ru.md) · [CONTRIBUTING.ru.md](CONTRIBUTING.ru.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
