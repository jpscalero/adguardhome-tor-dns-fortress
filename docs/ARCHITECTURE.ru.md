# 🏛️ Многоуровневая архитектура безопасности, приватности и XDR (v3.0.0)

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Диаграмма архитектуры и потоков данных (6 уровней)

```mermaid
flowchart TD
    subgraph Host ["💻 Локальный хост Windows 11 / 10"]
        Apps["🌐 Браузеры + приложения<br/>(собственный DoH и WebRTC отключены)"]
        Decoy["🎲 Decoy DNS (decoy_dns.js)<br/>CSPRNG + динамический Jitter"]
        Apps -->|DNS UDP/TCP 53| AGH["🛡️ AdGuard Home (127.0.0.1:53)<br/>32 MB RAM Cache · DNSSEC · PSL"]
        Decoy --> AGH

        subgraph LocalAI ["🧠 ИИ-защита + Fortress XDR v4.5.2 (Loopback)"]
            Sentinel["🤖 AI DNS Sentinel (ai_dns_guard.js)<br/>18 признаков · Baseline · Обратная связь HMAC"]
            XDR["🧬 Fortress XDR (127.0.0.1:18443)<br/>4 ONNX · 400 Sigma · Ленивый YARA · SHA-256"]
            Sysmon["📡 Sysmon wevtapi.dll + JA4 tshark<br/>+ DNS Bypass (3 против 22) + Memscan RWX"]
            Graph["🕸️ Временной граф 900с + LLM 8B<br/>Foundation-Sec-8B + Адвокат дьявола"]
            Sentinel <-->|Bearer 256-bit| XDR
            Sysmon --> XDR
            XDR --> Graph
        end

        subgraph Ops ["🐕 Мониторинг и NIDS"]
            Watchdog["🐕 Watchdog v3.1 + Failsafe Fail-Closed<br/>+ Анализатор 1 мин + Страж 10 мин"]
            Snort["🔎 Snort 2.9.20 IDS (Npcap · 76 правил)<br/>Обход DoH · Туннелирование · C2 · Латеральное движение · LOLBins"]
        end

        AGH <--> Sentinel
        Snort -->|alert.ids| XDR
        Watchdog -.->|Контроль и восстановление| AGH
        Watchdog -.->|Контроль и восстановление| Snort
    end

    subgraph Anon ["🧅 Анонимность и обход DPI"]
        Bridge["🔌 Мост DoH/Tor (127.0.0.1:5336)<br/>EDNS0 Padding 128B · IsolateSOCKSAuth"]
        Unbound["🌱 Рекурсивный Unbound (127.0.0.1:5335)<br/>Профиль privacy · Anti-Rebinding"]
        Tor["🧅 Tor SOCKS5 (9050) + DNSPort (5350)<br/>ControlPort 9051 CookieAuth"]
        GDPI["⚡ GoodbyeDPI (WinDivert64)<br/>Фрагментация TCP · Обфускация SNI"]
    end

    subgraph Net ["🌍 Внешняя сеть"]
        Upstreams["🔒 Quad9 + Cloudflare DoH через Tor<br/>или корневые серверы DNSSEC"]
        Onion["🧅 Сеть .onion"]
    end

    AGH -->|Профиль tor| Bridge
    AGH -->|Профиль privacy| Unbound
    AGH -->|.onion| Tor
    Bridge -->|SOCKS5| Tor
    Snort -->|Оповещения DPAPI через Tor| Tor
    Tor --> Upstreams
    Tor --> Onion
    Unbound --> Upstreams
```

---

## Фундаментальные принципы проектирования

### 1. Политика Zero-Leak и Fail-Closed
- **EDNS Client Subnet (ECS) отключён**, а параметр `Refuse ANY` активирован для предотвращения усиления атак и раскрытия подсети.
- **Чистый арбитраж порта `53`:** `IcsDnsEnabled=0` нейтрализует перехват со стороны `SharedAccess` без модификации подписанных DLL Windows.
- **Периметровая блокировка WFP:** закрытие исходящего UDP/TCP `53`, DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` и известных публичных DoH-IP на `443`. В `failsafe-dns.ps1` поведение по умолчанию — *fail-closed* (`FAILSAFE_ALLOW_FAILOPEN=1` только если оператор явно разрешил открытый резерв).

### 2. Многоскачковая анонимизация и переключаемые DNS-профили
- **Профиль `tor` (по умолчанию):** `Приложение -> 127.0.0.1:53 (AdGuard) -> 127.0.0.1:5336 (doh-tor-bridge.js) -> 127.0.0.1:9050 (Tor SOCKS5) -> основной Quad9 / резервный Cloudflare`. Мост проверяет TLS, удаляет `User-Agent`, добавляет *EDNS0 Padding* RFC 8467 блоками по 128 Б и выполняет ротацию цепочек RFC 1929 (`IsolateSOCKSAuth`) с реактивным охлаждением. Запросы `.onion` направляются напрямую на `127.0.0.1:5350`.
- **Профиль `privacy` (рекурсивный Unbound):** `Приложение -> 127.0.0.1:53 -> 127.0.0.1:5335 (Unbound) -> Корень DNS -> TLD -> Авторитетный сервер`. Проверяет DNSSEC локально, применяет *QNAME Minimisation*, фильтрует приватные IP (`private-address:` anti-rebinding) и исключает любые сторонние промежуточные резолверы.
- **Атомарное переключение:** `scripts/apply-dns-profile.ps1` перезаписывает только блок `FORTRESS-UPSTREAM`, проверяет конфигурацию через `AdGuardHome.exe --check-config` и автоматически откатывает изменения при любом сбое.

### 3. Обход DPI и приватность браузера
- **GoodbyeDPI (`WinDivert64.sys`)** фрагментирует начальное рукопожатие TLS и обфусцирует SNI от систем DPI провайдеров и государств, не конфликтуя с драйвером Npcap для Snort.
- **`harden-browser-privacy.ps1`** отключает встроенный DoH в Chrome, Edge, Brave и Firefox системными политиками, изолирует cookie и блокирует прямые утечки WebRTC.
- **`harden-network-protocols.ps1`** отключает LLMNR, NetBIOS over TCP/IP, WPAD и SMBv1 (обратимо с `-Undo`).

---

## Уровень ИИ DNS и локальный Fortress XDR (v4.5.2)

### 1. AI DNS Sentinel (`scripts/ai_dns_*.js`)
- **`ai_dns_features.js`** извлекает 18 локальных признаков для каждого домена, типа запроса (`TXT`/`NULL`/`ANY`), доли `NXDOMAIN` и ответов: энтропия Шеннона, словарный DGA, фишинг/омоглифы IDN, DNS-туннелирование, Fast-Flux и временное маякование.
- **`ai_dns_baseline.js` и `ai_dns_feedback.js`** поддерживают локальные профили нормы и проверяемый allowlist, учитываемый до эскалации в XDR.
- **`ai_dns_guard.js`** отправляет `POST http://127.0.0.1:18443/v1/analyze/dns` с 256-битным Bearer-токеном, маскирует домены вне `AI_MODE=full` и хранит кэш проверенных доменов исключительно в виде HMAC-хешей с локальной солью.

### 2. Локальный Fortress XDR (`fortress-xdr/src/`)
- **Быстрые движки на CPU (`xdr_engines.py`):** 4 модели ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) с обязательной проверкой SHA-256 (`xdr_integrity.py`), 400 правил Sigma с поддержкой OR/`|all`/`filter` и ленивый движок YARA, освобождающий память через 120 с бездействия.
- **Живые нативные сенсоры:**
  - `xdr_sysmon.py`: нативное инкрементальное чтение через `wevtapi.dll` (`EvtQuery`/`EvtNext`/`EvtRender`) из журналов Sysmon (ID 1, 3, 8, 10, 11, 12–14, 22), PowerShell 4104, Security и System без единого дочернего процесса PowerShell.
  - `xdr_ja4.py`: потоковый сенсор TLS ClientHello (`tshark -l -n -Q`) с передачей событий в граф и выявлением вредоносных отпечатков или соединений без SNI.
  - `xdr_dns_bypass.py`: сопоставляет Sysmon ID 3 (сеть) с Sysmon ID 22 (DNS) и кэшем хоста `Dnscache` в окне 300 с (дедупликация 60 с) для выявления прямых подключений к публичным IP без предварительного DNS-запроса.
  - `xdr_memscan.py`: пассивное сканирование только на чтение (`VirtualQueryEx`), совместимое с HVCI/VBS, для поиска приватных RWX/YARA-областей в процессах без JIT.
- **Корреляция и консенсус LLM (`xdr_graph.py` + `xdr_llm_orchestrator.py`):** направленный временной граф на 900 с с дедупликацией против ложных срабатываний; только при высокосигнальных угрозах по запросу запускается `llama-server.exe` (`Foundation-Sec-8B-Instruct-Q4_K_M.gguf`), сопоставляется специалист с **Адвокатом дьявола**, автоматически очищаются осиротевшие процессы при старте, а GPU освобождается до **0 MiB VRAM** через 60 с бездействия.

---

## Пассивная сетевая IDS (Snort 2.9.20 Win64 — 76 правил)

- **Неинтрузивный захват (`scripts/setup-snort.ps1`):** Snort прослушивает физический сетевой адаптер в пассивном режиме через **Npcap** (`AdminOnly=1`, `checksum_mode: none`), сосуществуя с `WinDivert`.
- **Покрытие (`config/local.rules`, 76 правил `SID 1000001`–`1000133`):** отслеживаемые домены HTTP/DNS/SNI, ICMP, Nmap (SYN/FIN/XMAS/NULL/Payload), перебор SSH/RDP/SMB, утечки DNS `:53`, DoT `:853/TCP`, DoQ `:853/UDP`, **прямой DoH TCP/UDP `443` и SNI**, увеличенные DNS-запросы (туннелирование), утечка `.onion`, современные порты C2 (Cobalt Strike/Sliver/IRC), латеральное движение (WinRM/WMI/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) и обнаружение в LAN (mDNS/LLMNR/NBT-NS/WPAD).
- **Оповещения fail-closed и передача в XDR:** `snort-notify.ps1` работает под `LOCAL SERVICE` (`S-1-5-19`), читает зашифрованные DPAPI учётные данные (`C:\Snort\etc\notify.env`), маскирует внутренние IP и отправляет сообщения через Tor SOCKS5 без тихого отката; параллельно `xdr_snort.py` загружает `alert.ids` в граф Fortress XDR.

---

## Уровень защиты от вмешательства и самовосстановления

| Контроль | Скрипт | Подтверждённый механизм |
| :--- | :--- | :--- |
| **Строгий ACL с очисткой SID** | `protect-fortress.ps1`, `repair-system.ps1`, `fortress-health.ps1` | Наследование отключено (`icacls /inheritance:r`), минимальные права по областям и очистка остаточных явных ACE (`S-1-5-21-...`). |
| **Глобальные блокировки без `Users`** | `fortress-health.ps1` | Раздельные мьютексы `Global\FortressStateLock`, `Global\FortressAnalyzer` и `Global\FortressSnortService` с исключительным DACL `SYSTEM`/`Administrators`. |
| **Многоуровневый мониторинг** | `watchdog.ps1`, `fortress-analyzer.ps1`, `watchdog-guard.ps1` | Многоступенчатый Watchdog v3.1 (120 с после NEWNYM, запас Tor 75 с), анализатор каждые 60 с, страж каждые 10 мин и восстановление `sc failure`. |
| **Целостность SHA-256 + Authenticode** | `integrity-check.ps1`, `xdr_integrity.py` | Проверяемый манифест скриптов и бинарников (`AdGuardHome.exe`, `tor.exe`, `unbound.exe`, `snort.exe`) + моделей ONNX/GGUF. |
| **Входящий брандмауэр и Linux `nftables`** | `protect-fortress.ps1`, `nftables-fortress.sh` | Внутренние порты (`3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`) закрыты снаружи; атомарная таблица `inet fortress` с блокировкой DoH IPv4/IPv6 в Linux. |
