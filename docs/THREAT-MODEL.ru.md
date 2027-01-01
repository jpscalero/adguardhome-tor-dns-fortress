# 🔐 Модель угроз и матрица STRIDE / LINDDUN (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Защищаемые критические активы

| Актив | Расположение | Применённая защита | Последствия при компрометации |
| :--- | :--- | :--- | :--- |
| **Учётные данные панели AdGuard** | `C:\AdGuardHome\config\.env` | Шифрование Windows **DPAPI `LocalMachine`** + ACL `SYSTEM`/`Administrators` без `Users`/AppContainer | Полный контроль над фильтрацией и DNS-апстримами |
| **Bearer-токен API Fortress XDR** | `C:\FortressXDR\config\api.token` | 256 бит CSPRNG, только `127.0.0.1:18443`, сравнение за константное время (`hmac.compare_digest`) | Локальный доступ к телеметрии или инъекция ложных запросов |
| **Соли HMAC (DNS Guard и XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256-битные эфемерные/локальные соли; ни один домен в открытом виде не сохраняется в кэше/инцидентах | Словарный перебор хешей доменов |
| **Модели ONNX и GGUF (XDR)** | `C:\FortressXDR\models\` | Обязательный манифест SHA-256 fail-closed (`xdr_integrity.py`) | Отравление вердиктов или вредоносное выполнение |
| **Секретный топик `ntfy` Snort** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + ACL по областям (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Несанкционированное получение метаданных оповещений IDS |
| **Querylog и живое состояние** | RAM (`AdGuardHome`), `data/` | `querylog` 1 ч в RAM, `statistics` 24 ч, ограниченный ACL на `data/` и `logs/` | Профилирование привычек веб-сёрфинга |
| **Сетевая идентичность (публичный IP)** | За пределами хоста | 3-узловой туннель Tor + `IsolateSOCKSAuth` + блокировка прямого DoT/DoQ/DoH | Прямая корреляция личности провайдером или резолвером |

---

## Профиль злоумышленников и реальные меры защиты

| Злоумышленник | Возможности | Активные меры защиты в v3.0.0 |
| :--- | :--- | :--- |
| **Провайдер с DPI / цензурой** | Инспекция DNS `:53`, блокировка SNI/IP, подмена NXDOMAIN | DoH поверх Tor (`5336 -> 9050`), *EDNS0 Padding* 128 Б, DNSSEC, GoodbyeDPI и мосты `obfs4`/`snowflake` (`tor-bridges.ps1`) |
| **Сторонний DNS-резолвер** | Журналирование и профилирование запросов | Профиль `tor` без IP пользователя (ротация цепочек); профиль `privacy` с **рекурсивным Unbound** без посредников |
| **Локальное ПО без привилегий** | Чтение файлов, обход DNS по литеральному IP, DGA, маякование, инъекция RWX | ACL без `Users`/`S-1-5-21-...`, блокировка WFP `:53`/`:853`/DoH-IP, AI DNS Sentinel (18 признаков), Fortress XDR (4 ONNX + Sysmon + DNS Bypass + JA4 + Memscan) и Snort (76 правил) |
| **Атакующий в LAN** | Сканирование Nmap, перебор SSH/RDP/SMB, WinRM/WMI, WPAD, LLMNR/NBT-NS | Отключённые LLMNR/NetBIOS/WPAD/SMBv1, входящий брандмауэр на внутренних портах и Snort IDS 76 правил с оповещением через Tor |
| **Prompt Injection через домены/логи** | Поддельные DNS-имена, `cmdline` или User-Agent для обмана LLM 8B | Строгая изоляция `<<< >>>` в `xdr_llm_orchestrator.py`, принудительная схема JSON, консенсус с **Адвокатом дьявола** и `DRY_RUN=1` по умолчанию |
| **Вредоносное ПО с правами Администратора** | Модификация скриптов, остановка служб или правил | Восстановление `sc failure`, Watchdog + Страж + Анализатор, манифест SHA-256 + Authenticode. **Не является абсолютной защитой** (см. [LIMITS.ru.md](LIMITS.ru.md) и Roadmap v4.0–v5.0) |

---

## Сводная матрица STRIDE / LINDDUN

| Категория | Конкретная угроза | Реализованная защита | Проверка |
| :--- | :--- | :--- | :--- |
| **Spoofing** | Перехват DNS/WPAD/LLMNR в LAN или подмена DNS-ответа | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Подмена скриптов `.ps1`, моделей ONNX/GGUF или `AdGuardHome.exe` | ACL без `Users` и остаточных SID, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Тихое удаление логов или остановка сенсоров | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, ротируемый `alert.ids` | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Утечка DNS-запросов, `.onion`, секретов CLI или реального IP в `ntfy` | Failsafe fail-closed, DPAPI, эфемерные файлы без секретов в CLI, `snort-notify.ps1` fail-closed через Tor, солёные HMAC-хеши | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Захват порта 53 (`SharedAccess`), деградация цепочек Tor или утечка VRAM | `IcsDnsEnabled=0`, многоступенчатый Watchdog v3.1, ограниченный cooldown `doh-tor-bridge.js`, очистка осиротевших `llama-server.exe` | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Запись в скрипты, запускаемые задачами `SYSTEM` или `LOCAL SERVICE` | `Assert-SnortScriptNotUserWritable`, очистка остаточных ACE в `Grant-Acl` и `Set-FortressPathAcl`, `ControlPort` с `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Собственная поверхность атаки проекта

1. **Запланированные задачи под `SYSTEM`:** требуют абсолютной целостности установочного каталога; снижено защищёнными ACL без наследования, очисткой непривилегированных SID и переходом на `AllSigned` + учётные записи `NT SERVICE` (Issue `#29`).
2. **Порты loopback (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** доступны только с `127.0.0.1` и закрыты входящим брандмауэром; API XDR (`18443`) требует 256-битный Bearer-токен, а `ControlPort` (`9051`) — cookie.
3. **Зависимость от внешних бинарников:** `descargar-componentes.ps1` закрепляет хеши SHA-256 и проверяет Authenticode; `fortress-xdr` проверяет SHA-256 каждой модели `.onnx` и `.gguf` перед инференсом.

---

## Допущения и границы охвата

- **Допущения:** устройство не скомпрометировано на уровне ядра/UEFI в момент установки, учётная запись администратора принадлежит исключительно владельцу, а системные часы точны для DNSSEC/TLS.
- **Вне области охвата в v3.0.0:** анонимность на сайтах, где пользователь входит под личной учётной записью, глобальный противник со сквозной корреляцией всей сети Tor или вредоносное ПО с привилегиями ядра (частично адресуется в Roadmap v4.0 WFP и v5.0 Hyper-V Whonix; см. [LIMITS.ru.md](LIMITS.ru.md)).
