# 🛡️ AdGuard Home + Tor DNS Privacy Fortress & Local XDR

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **Текущая версия: 3.0.0** — Единая платформа **DNS-приватности, обхода цензуры, 100 % локального ИИ/XDR и периметровой NIDS** для Windows 11/10 (с профилем Linux/Docker): AdGuard Home + Tor SOCKS5/DNSPort + рекурсивный Unbound + GoodbyeDPI + **AI DNS Sentinel (18 признаков + baseline + обратная связь)** + **Локальный Fortress XDR v4.5.2 (4 модели ONNX + LLM 8B по запросу + нативный Sysmon `wevtapi.dll` + потоковый JA4 + DNS Bypass + Memscan HVCI + граф Kill-Chain)** + **Snort IDS (76 правил)** + самовосстанавливающийся Watchdog v3.1. **174 автоматических теста** (`140` guard + `11` ИИ + `3` admin + `20` pytest XDR) и **29/29 живых проверок**.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release: v3.0.0](https://img.shields.io/badge/Release-v3.0.0-0EA5E9.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases)
[![Platform: Windows 11 / 10 & Linux](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010%20%2B%20Linux-0078D6.svg)](docs/LINUX.ru.md)
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)](docs/ARCHITECTURE.ru.md)
[![Local XDR: 4 ONNX + 8B LLM + JA4](https://img.shields.io/badge/Fortress%20XDR-4%20ONNX%20%2B%208B%20LLM%20%2B%20JA4-7C3AED.svg)](fortress-xdr/README.txt)
[![Snort IDS: 76 локальных правил](https://img.shields.io/badge/Snort%20IDS-76%20Local%20Rules-EA580C.svg)](SNORT_WINDOWS_INTEGRATION.ru.md)
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)
[![CodeQL JS + Python](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/codeql.yml)

> [!TIP]
> 🔰 **Впервые здесь?** Следуйте **[руководству по простой установке](docs/INSTALACION-FACIL.ru.md)** или дважды щёлкните [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd): мастер загрузит AdGuard Home, Tor Expert Bundle и GoodbyeDPI с проверкой SHA-256 и Authenticode, создаст пользователя панели без раскрытия паролей в CLI и приведёт всю крепость в рабочее состояние за один шаг.

> [!IMPORTANT]
> **Два совместимых релиза для Snort IDS:** ядро DNS + XDR публикуется здесь; у **Snort IDS** также есть отдельный репозиторий ([jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress)) для автономных развёртываний. В данном репозитории Snort интегрирован с **76 проверенными правилами**, уведомлениями `ntfy`, зашифрованными DPAPI через Tor, и прямой корреляцией с **Fortress XDR**.

---

## 🏛️ 6-уровневая архитектура (v3.0.0)

> 📖 Формальный проект, инварианты fail-closed и полные потоки данных доступны в [docs/ARCHITECTURE.ru.md](docs/ARCHITECTURE.ru.md) и на [официальной Wiki](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki).

```mermaid
flowchart TD
    subgraph Host ["💻 Станция Windows 11 / 10 (Zero-Leak Loopback)"]
        Apps["🌐 Браузеры + приложения<br/>(встроенный DoH/WebRTC заблокированы)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>Шум CSPRNG + Jitter"]
        Apps -->|UDP/TCP 53 кэш 0мс| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph AI_Layer ["🧠 Уровень ИИ DNS + Fortress XDR v4.5.2 (100% локально)"]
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

---

## ✨ Технические основы v3.0.0

| Уровень | Компоненты | Подтверждённые гарантии |
| :--- | :--- | :--- |
| **🧅 Защищённая плоскость DNS** | `AdGuardHome`, `doh-tor-bridge.js`, `tor.exe`, `unbound.exe` | 4 профиля (`tor`, `privacy`, `speed`, `censorship`), *EDNS0 Padding* 128 Б (RFC 8467), ротация `IsolateSOCKSAuth`, `CookieAuthentication 1`, блокировка WFP для DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` и публичных DoH-IP на `443`. |
| **🤖 AI DNS Sentinel** | `ai_dns_guard.js`, `ai_dns_features.js`, `ai_dns_baseline.js`, `ai_dns_feedback.js`, `ai_dns_llm.js` | 18 локальных признаков (DGA, фишинг/омоглифы, туннелирование TXT/NXDOMAIN, Fast-Flux, маякование), солёный HMAC-кэш, соблюдение allowlist при триаже, строгое редактирование вне `AI_MODE=full` и атомарный карантин с откатом. |
| **🧬 Локальный Fortress XDR v4.5.2** | `fortress-xdr/src/*.py`, `sysmon-fortress.xml` | Loopback API `127.0.0.1:18443` с 256-битным Bearer-токеном, **4 движка ONNX**, **400 правил Sigma**, **ленивый YARA** (TTL 120 с), нативный читатель **Sysmon через `wevtapi.dll`** (ноль дочерних процессов PowerShell), **потоковый JA4** (`tshark`), детектор **DNS Bypass** (Sysmon 3 против 22 + кэш `Dnscache`), **Memscan RWX** с поддержкой HVCI, **временной граф** с защитой от ложных срабатываний и **LLM 8B по запросу** с консенсусом **Адвоката дьявола**, автоматической очисткой осиротевших процессов и **0 MiB VRAM в простое**. |
| **🔎 Периметровая Snort IDS** | `config/local.rules`, `setup-snort.ps1`, `snort-notify.ps1`, `snort-manager.ps1` | **76 локальных ASCII-правил**, проверенных `snort -T` (обход DoH TCP/UDP/SNI, DNS-туннелирование, утечки `.onion`, C2 Cobalt Strike/Sliver/IRC, латеральное движение WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI, Nmap, SSH/RDP, WPAD), `threshold.conf` против шума, ACL по областям и оповещения `ntfy` с DPAPI через Tor в режиме fail-closed. |
| **🐕 Самовосстановление и усиление** | `watchdog.ps1`, `failsafe-dns.ps1`, `fortress-analyzer.ps1`, `protect-fortress.ps1`, `repair-system.ps1` | Многоступенчатый Watchdog v3.1, failsafe fail-closed по умолчанию, анализатор каждые 60 с, безопасный арбитраж порта 53 (`IcsDnsEnabled=0`), автоматическая очистка остаточных ACE (`S-1-5-21-...`), отключение LLMNR/NetBIOS/WPAD/SMBv1, манифест SHA-256 + Authenticode и профили по редакциям Windows. |
| **🔬 Качество, CI и цепочка поставок** | `.github/workflows/*.yml`, `tests/`, `tools/` | **174 автоматических теста**, CI 7/7 (Windows PS 5.1 + Ubuntu Node + Config + Release Archive + `gitleaks` по всей истории + документация/12 языков/Mermaid/ссылки), **CodeQL v4 (JavaScript + Python)** и релизы с **SLSA Build Provenance**. |

---

## 🚀 Быстрое развёртывание (Windows 11 / 10)

### Вариант A — Автоматическая установка в 1 двойной клик (рекомендуется)

1. Скачайте проверенный пакет из [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (или выполните `git clone`).
2. Распакуйте архив и дважды щёлкните [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd).
3. Мастер загрузит компоненты с проверкой **SHA-256 + Authenticode**, настроит AdGuard Home через API без передачи паролей в CLI (файл `PANEL-CREDENCIALES.txt` сразу создаётся с ограниченным ACL), развернёт крепость и спросит, нужно ли интегрировать Snort IDS.

### Вариант B — Расширенное развёртывание через PowerShell (от имени Администратора)

```powershell
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# 1. DNS-крепость (профили: tor | privacy | speed | censorship)
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -Profile tor

# 2. (Опционально) Собственный рекурсивный резолвер Unbound (профиль privacy)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound.zip
powershell.exe -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# 3. (Опционально) Пассивная Snort IDS (76 правил + ntfy DPAPI через Tor)
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# 4. (Опционально) Локальный Fortress XDR (Sysmon + ONNX + JA4 + API 18443)
powershell.exe -ExecutionPolicy Bypass -File fortress-xdr\scripts\install-xdr.ps1
```

> Для Linux (усиленный Docker `read_only` + `nftables` против утечек IPv4/IPv6): см. [docs/LINUX.ru.md](docs/LINUX.ru.md).

---

## 🧬 Локальный Fortress XDR (v4.5.2)

Каталог [`fortress-xdr/`](fortress-xdr/README.txt) содержит полный исходный код локального движка XDR без каких-либо облачных зависимостей (бинарные модели `.onnx`/`.gguf` и базы SQLite обучаются или загружаются локально в `C:\FortressXDR\` с помощью скриптов из `fortress-xdr/training/` и `xdr_intel_updater.py` и никогда не попадают в репозиторий):

- **Подтверждённая задержка и потребление ресурсов в эксплуатации:** демон ~15–85 МБ RAM в простое, инференс ONNX < 10 мс на CPU, **0 MiB VRAM в простое** (LLM `Foundation-Sec-8B` загружается только по запросу, когда событие превышает `LLM_MIN_CPU_SCORE` или активирует Kill Chain, и автоматически выгружается через 60 с простоя с очисткой осиротевших процессов).
- **Подтверждённый Red Team (на реальной LLM):** `0/520` ложных срабатываний, `98,64 %` обнаружения DGA (`100 %` словарных), `100 %` DNS-туннелирования, `100 %` фишинга, `100 %` DNS Bypass, `20/20` Kill Chains и `20/20` консенсуса с Адвокатом дьявола.
- **Безопасный режим по умолчанию (`DRY_RUN=1`):** выполняет аудит, корреляцию и генерацию оповещений и инцидентов без блокировки критических процессов и без нарушения DNS-связности.
- **Целостность fail-closed:** `xdr_integrity.py` сверяет SHA-256 каждой модели `.onnx` и `.gguf` с манифестом перед загрузкой.

---

## 🔎 Snort 2.9.20 Win64 IDS (76 локальных правил)

Пассивная интеграция через **Npcap**, сосуществующая с `WinDivert` (GoodbyeDPI) без затрагивания порта `53`. В `v3.0.0` набор [`config/local.rules`](config/local.rules) расширен с **56 до 76 правил**, проверенных `snort -T`:

- **Защита от утечек DNS/DoT/DoQ/DoH (`1000050`–`1000051`, `1000080`, `1000113`–`1000120`):** выявляет утечки UDP/TCP `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **прямой DoH TCP/UDP `443`** к Cloudflare/Google/Quad9/OpenDNS, публичный DoH SNI, увеличенные UDP-запросы DNS (`dsize:>200`, туннелирование) и утечку `.onion` вне Tor.
- **C2, бэкдоры и латеральное движение (`1000020`–`1000040`, `1000090`–`1000104`, `1000121`–`1000127`):** сканирования Nmap (SYN/FIN/XMAS/NULL/Payload), перебор SSH/RDP/SMB, классические и современные порты C2 (`1337, 4444, 4443, 50050, 50051, 8444, 9999, 31337`), IRC C2 (`NICK/JOIN/PRIVMSG`), WinRM (`5985/5986`), WMI/RPC (`135`) и Kerberos/LDAP (`88/389/636`).
- **LOLBins, опасные загрузки и LAN (`1000060`–`1000072`, `1000105`–`1000112`, `1000128`–`1000133`):** mDNS/LLMNR/NBT-NS, атаки WPAD (`/wpad.dat`), User-Agent `curl`/`wget`/`PowerShell`/`CertUtil`/`BITS`/`python-requests`/`Go-http-client`, HTTP-загрузки `.exe`/`.ps1`/`.bat`/`.dll`/`.msi`/`.hta`/`.vbs` и всплески NTP (`:123`).

Полные сведения, интерактивный менеджер (`GESTOR_SNORT.cmd`), проверка (`COMPROBAR_SNORT.cmd`) и откат (`revert_snort.ps1`) описаны в [SNORT_WINDOWS_INTEGRATION.ru.md](SNORT_WINDOWS_INTEGRATION.ru.md).

---

## 🪟 Совместимость по редакциям Windows и сетям

| Редакция | Применяемый профиль | Автоматическое покрытие |
| :--- | :--- | :--- |
| **Home** | Базовый | Ядро DNS/Tor/Unbound/брандмауэр/failsafe/watchdog/анализатор |
| **Pro** | Расширенный | Всё из Home + журналирование брандмауэра/DNS Client, аудит Defender (ASR/NP/CFA), App Control, BitLocker и Hyper-V/Sandbox |
| **Education** | Образовательная | Всё из Pro + AppLocker, Credential Guard и Application Guard (только чтение) |
| **Enterprise** | Корпоративная | Всё из Education + сводный отчёт `edition-hardening.report.json` |

Работает по **Ethernet, Wi-Fi и виртуальным адаптерам**: все не-loopback адаптеры с IP используют IPv4 `127.0.0.1` (и `::1` при активном стеке IPv6). См. [docs/EDICIONES-WINDOWS.ru.md](docs/EDICIONES-WINDOWS.ru.md) и [docs/DNS-ALL-INTERFACES-2026-11-28.ru.md](docs/DNS-ALL-INTERFACES-2026-11-28.ru.md).

---

## 🧪 Проверка, диагностика и набор тестов

```powershell
# Комплексная живая диагностика (29 проверок, автоповышение прав UAC)
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Диагностика Snort IDS и менеджер с 12 пунктами меню
.\COMPROBAR_SNORT.cmd
.\GESTOR_SNORT.cmd

# Анализатор в реальном времени (один ручной проход)
powershell.exe -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Автоматические наборы тестов репозитория (174 теста)
npm test                   # 140 тестов ядра, моста DoH, watchdog и регрессий
npm run test:ai            # 11 тестов ИИ DNS (признаки, baseline, обратная связь, guard)
npm run test:admin         # 3 привилегированных теста ACL и health в Windows
npm run test:xdr           # 20 тестов pytest для Fortress XDR v4.5.2
npm run lint:ps            # 71 скрипт .ps1 с корректным синтаксисом и UTF-8 BOM
npm run validate:config    # Инварианты YAML + приватность + защита от утечек
```

Независимые негативные проверки (*Zero-Trust* против `8.8.8.8`/`853`, `dnssec-failed.org`, реального выхода Tor, `alert.ids` и целостности SHA-256) описаны в [docs/VERIFICACION-CERO-CONFIANZA.ru.md](docs/VERIFICACION-CERO-CONFIANZA.ru.md).

---

## 🔒 Приватность дозорного: `AI_MODE`

| Режим | Что покидает устройство | Основной движок | Рекомендуемое применение |
| :--- | :--- | :--- | :--- |
| `off` | **Ничего** | Локальные эвристики + 18 признаков | Абсолютная приватность без XDR |
| `local` | **Ничего** (`127.0.0.1:18443` / `11434`) | **Локальный Fortress XDR (4 ONNX + LLM 8B)** | **Максимальная защита + ноль облака** |
| `aggregate` *(по умолчанию)* | Только солёный HMAC-хеш + статистические метрики | Эвристики + локальный XDR при активации | Сбалансированное ежедневное использование |
| `full` | Полный домен (через Tor при `AI_USE_TOR=1`) | Глубокий анализ при отладке | Только контролируемые испытания |

---

## 🗺️ Мастер-дорожная карта и глубокие исследования (`v3.1 → v5.0`)

Глубокое исследование развития проекта структурировано в **5 этапов (Milestones)** и **28 технических RFC-задач (`#6`–`#33`)** на GitHub по 6 направлениям:

- **ИИ и Fortress XDR (`area:ai-xdr`, `#6`–`#11`):** GNN GraphSAGE ONNX на временном графе, 4 подписанных адаптера QLoRA GGUF, состязательное обучение + Conformal Prediction, Active Learning + локальный векторный RAG, расширенное обнаружение инъекций (Sleep Mask / NTDLL) и поэтапное обратимое автореагирование.
- **DNS-сервер и криптография (`area:dns-privacy`, `#12`–`#19`):** шардинг multi-DoH HMAC с непересекающимися цепочками Tor, **ODoH (RFC 9230)** поверх Tor, закрепление **SPKI + постквантовый TLS `X25519MLKEM768` (RFC 10024)**, защита от DNS-rebinding в мосте DoH, отключение SMHNR + мониторинг Event Log 4946–4948, режим портала авторизации с жёстким автозакрытием, сквозной ECH и DNS-приманки 2-го поколения.
- **Snort IDS и NIDS нового поколения (`area:snort-ids`, `#20`–`#24`):** офлайн-батарея PCAP для 76+ правил, **Snort 3 Win64 Npcap**, **Suricata 7/8 (Linux/шлюз) с нативным JA4 + EVE JSON → XDR**, двусторонняя корреляция Snort ↔ XDR ↔ AdGuard и обновлятор правил сообщества через Tor с `snort -T` в режиме fail-closed.
- **Ядро, антифорензика и компартментализация (`area:kernel-hardening`, `#25`–`#28`):** WFP killswitch `default-deny`, движок **Arti (Rust) + Vanguards + CGO**, анонимное время NTS/`sdwdate` + пассивный NCSI + без `hiberfil.sys`, а также шлюз Hyper-V по типу Whonix + амнестический RAM-only профиль.
- **Цепочка поставок и наблюдаемость (`area:supply-chain` / `area:observability`, `#29`–`#33`):** виртуальные учётные записи `NT SERVICE`, PowerShell `AllSigned` + манифест HMAC-DPAPI, SBOM CycloneDX + воспроизводимые сборки + OpenSSF Scorecard ≥ 9.0, непрерывный фаззинг DNS/SOCKS5/XDR, локальная веб-панель `127.0.0.1` + Prometheus и паритет Linux `systemd` + eBPF + OpenWrt VLAN.

Подробности см. в [docs/ROADMAP-5.0.0.ru.md](docs/ROADMAP-5.0.0.ru.md), списке [RFC Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) и на странице Wiki [Дорожная карта, исследования и проекты](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos). Для синхронизации доски GitHub Projects v2 со всеми 28 задачами после авторизации `gh auth refresh -s project,read:project` используйте `tools/sync-github-project.ps1`.

---

## ⚠️ Известные риски и эксплуатационные ограничения

1. **GoodbyeDPI (`WinDivert`) и античиты/EDR:** некоторые ядерные античиты (*Vanguard*, *EAC*, *BattlEye*) могут конфликтовать с `WinDivert64.sys`; службу `GoodbyeDPI` можно остановить без потери DNS через Tor и Fortress XDR.
2. **Холодная задержка в Tor:** первый промах кэша через 3 узла занимает `200–800 мс`; оптимистичный кэш 32 МБ в RAM обслуживает повторные запросы за **0 мс**.
3. **Домены верхнего уровня высокого риска:** `.zip`, `.mov`, `.country` и др. блокируются по умолчанию; при необходимости добавьте точечные исключения (`@@||ejemplo.zip^`).
4. **Университетские сети, порталы авторизации и VPN:** ознакомьтесь с [docs/TROUBLESHOOTING.ru.md](docs/TROUBLESHOOTING.ru.md) и картой реальных границ защиты в [docs/LIMITS.ru.md](docs/LIMITS.ru.md).

---

## 📁 Структура репозитория

```text
adguardhome-tor-dns-fortress/
├── config/                     # Шаблоны AdGuard, Tor, Unbound, Snort (76 правил), PSL и .env.example
├── scripts/                    # Установщик, мост DoH/Tor, AI DNS Sentinel (5 модулей), Watchdog, Failsafe, Snort, Linux nftables
├── fortress-xdr/               # Локальный движок XDR v4.5.2 (14 модулей Python, Sysmon XML, обучение ONNX/QLoRA, Red Team, 20 тестов)
├── launchers/                  # Тихие запускатели .vbs без небезопасного поиска по PATH
├── extras/snort/               # Обёртки, синхронизированные правила и фильтры event_filter (threshold.append)
├── tests/                      # 140 тестов guard + 11 ИИ + 3 admin + фикстуры PowerShell
├── tools/                      # Валидаторы CI (i18n, links, version, md-quality, mermaid, YAML, PSSA, sync-github-project)
├── docker/                     # Усиленные контейнеры Linux (read_only, cap_drop ALL, только loopback)
├── docs/                       # Архитектура, модель угроз STRIDE, Roadmap v5.0, ограничения, руководства (12 языков)
├── .github/                    # CI 7 задач, CodeQL v4 (JS + Python), релиз SLSA, шаблоны Issue/PR/RFC
├── INSTALAR-TODO.cmd           # Развёртывание в 1 клик с проверкой SHA-256 и Authenticode
├── COMPROBAR.cmd / DESINSTALAR.cmd / COMPROBAR_SNORT.cmd / GESTOR_SNORT.cmd
└── SNORT_WINDOWS_INTEGRATION.md / AUDITORIA.md / CHANGELOG.md / SECURITY.md / CONTRIBUTING.md
```

---

## 📚 Официальная Wiki и документация (12 языков)

Полная энциклопедическая документация, обновлённая до **v3.0.0**, размещена на **[официальной Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki)**:

| Документ в репозитории | Страница в Wiki | Содержание |
| :--- | :--- | :--- |
| [docs/INSTALACION-FACIL.ru.md](docs/INSTALACION-FACIL.ru.md) | [Руководство по установке в 1 клик](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Guia-de-Instalacion) | Пошаговое развёртывание для начинающих и опытных пользователей |
| [docs/ARCHITECTURE.ru.md](docs/ARCHITECTURE.ru.md) | [Архитектура и потоки данных](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos) | 6-уровневая топология, профили DNS, XDR и защита от вмешательства |
| [fortress-xdr/README.txt](fortress-xdr/README.txt) | [Локальный Fortress XDR и ИИ](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Fortress-XDR-Local-IA) | 4 ONNX, LLM 8B, нативный Sysmon, потоковый JA4, DNS Bypass и Memscan |
| [SNORT_WINDOWS_INTEGRATION.ru.md](SNORT_WINDOWS_INTEGRATION.ru.md) | [Нативная Snort IDS на Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11) | 76 правил, Npcap + WinDivert, DPAPI/Tor `ntfy` и менеджер |
| [docs/THREAT-MODEL.ru.md](docs/THREAT-MODEL.ru.md) | [Проверка с нулевым доверием](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias) | Матрица STRIDE/LINDDUN, активы и деструктивные проверки |
| [docs/ROADMAP-5.0.0.ru.md](docs/ROADMAP-5.0.0.ru.md) | [Roadmap, исследования и проекты](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Roadmap-Investigacion-y-Proyectos) | 28 RFC Issues (`#6`–`#33`) и 5 Milestones (`v3.1` → `v5.0`) |
| [docs/TROUBLESHOOTING.ru.md](docs/TROUBLESHOOTING.ru.md) | [Runbook и аварийное восстановление](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery) | Восстановление, кампус/VPN и форензик-диагностика |
| [docs/LIMITS.ru.md](docs/LIMITS.ru.md) | [Бенчмарки и производительность](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento) | Что защищено, что вне области охвата и реальные метрики |
| [docs/ANALYZER.ru.md](docs/ANALYZER.ru.md) | [ИИ-дозорный и приманочный трафик](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo) | 1-минутный анализатор, энтропия DGA, baseline и decoy |
| [docs/WINDOWS_PORT_53_FIX.ru.md](docs/WINDOWS_PORT_53_FIX.ru.md) | [Решение проблемы порта 53 в Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11) | Обратимая нейтрализация `SharedAccess` / ICS |

---

## 🆘 Если что-то пошло не так

1. **Нет интернета после изменения:** `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **Проверить состояние и автоматические исправления:** `Get-Content C:\AdGuardHome\data\analyzer-state.json`
3. **Проверить здоровье локального XDR:** выполнить запрос `GET http://127.0.0.1:18443/v1/health` с Bearer-токеном из `C:\FortressXDR\config\api.token`.
4. **Полностью откатить изменения:** `scripts\uninstall_fortress.ps1` (сохраняет данные, если не указан `-RemoveData`) и `revert_snort.ps1` для Snort.

---

## 💚 Поддержка проекта и лицензия

Проект на 100 % открыт под [лицензией MIT](LICENSE). Если он оказался полезен, вы можете поддержать его напрямую на **[revolut.me/jpscalero](https://revolut.me/jpscalero)** ([`.github/FUNDING.yml`](.github/FUNDING.yml)).

- **Автор:** [@jpscalero](https://github.com/jpscalero)
- **Политики:** [CHANGELOG.ru.md](CHANGELOG.ru.md) · [AUDITORIA.ru.md](AUDITORIA.ru.md) · [SECURITY.ru.md](SECURITY.ru.md) · [CONTRIBUTING.ru.md](CONTRIBUTING.ru.md) · [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) · [Issues](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues)
