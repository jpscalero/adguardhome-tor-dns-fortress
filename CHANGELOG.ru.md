# Изменить

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Все заметные изменения в проекте будут задокументированы в этом файле.

Формат основан на [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/), и этот проект придерживается [Semantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Релиз 3.0.0 — DNS-крепость + локальный Fortress XDR v4.5.2 + Snort 76 правил + комплексное обновление

- **Интегрированный локальный Fortress XDR (`fortress-xdr/`, v4.5.2):** полный исходный код без тяжёлых бинарников/моделей в Git: loopback API `127.0.0.1:18443` с 256-битным Bearer-токеном, 4 движка ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) с проверкой SHA-256 fail-closed (`xdr_integrity.py`), 400 правил Sigma, ленивый YARA (TTL 120 с), **нативный читатель Sysmon `wevtapi.dll`** без дочерних процессов PowerShell (`xdr_sysmon.py`), рабочий `<NetworkConnect onmatch="exclude">` в `sysmon-fortress.xml`, **потоковый сенсор JA4** (`tshark`), детектор **DNS Bypass** (Sysmon 3 против 22 + кэш `Dnscache` + дедупликация 60 с), **Memscan RWX** с поддержкой HVCI, **временной граф** против ложных срабатываний, строгий фильтр персистентности в реестре и **LLM 8B по запросу** (`Foundation-Sec-8B` + Адвокат дьявола) с блокировкой `_start_lock`, очисткой осиротевших `llama-server.exe` и **0 MiB VRAM в простое**.
- **Расширенный AI DNS Sentinel (`scripts/ai_dns_*.js`):** новые модули `ai_dns_features.js` (18 признаков: DGA, фишинг/омоглифы, туннелирование, Fast-Flux, маякование), `ai_dns_baseline.js`, `ai_dns_feedback.js` (учёт allowlist), `ai_dns_llm.js` и `ai-fortress-triage.ps1` с мостом к Fortress XDR `:18443` и строгим редактированием вне `AI_MODE=full`.
- **Snort IDS расширен с 56 до 76 правил (`config/local.rules`, `extras/snort/local.rules` и `threshold.append`):** 20 новых правил (`SID 1000114`–`1000133`), проверенных `snort.exe -T`, охватывающих утечки DoH TCP/UDP `443` и SNI, увеличенные UDP-запросы DNS (туннелирование), всплески TCP DNS, утечку `.onion`, современные порты C2 (Cobalt Strike/Sliver/IRC), латеральное движение (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) и всплески NTP.
- **Усиление ACL и стабильность сети:** `Grant-Acl` (`scripts/repair-system.ps1`) и `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) автоматически очищают остаточные явные ACE локальных учётных записей (`S-1-5-21-...`); улучшения Фазы 4l, многоступенчатый Watchdog v3.1 и реактивная ротация в `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, документация и Roadmap:** рабочие процессы обновлены до actions Node 24 с фиксацией по SHA + **CodeQL v4 (JavaScript + Python)**, **174 автоматических теста** (`140` guard + `11` ИИ + `3` admin + `20` pytest XDR), полное обновление на 12 языках файлов `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` и GitHub Wiki, а также **28 RFC Issues (`#6`–`#33`)**, **5 Milestones** и `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Версия 2.3.0 — комплексный аудит 3–4k

- **Краткое резюме**: объединяет фазы комплексного аудита 3, 4 и 4b–4k (более 12 коммитов, от `1dba99e` до `87e2f21`) на базе 2.2.10: приватность fail-closed, ACL Snort по областям, глобальные блокировки без `Users`, DoH IPv6 в nftables и документация на 12 языках.
- **Устранённые блокеры (F-01..F-31, по категориям)**: безопасность и приватность (fail-closed по умолчанию, проверка HTTP 2xx, очистка заголовков, изоляция SOCKS); конкурентность и блокировки (`Global\FortressStateLock`, watchdog, анализатор и failsafe); права и развёртывание (проверенная строгая ACL, контроль `$LASTEXITCODE`, развёрнутые `verify_snort.ps1` и `uninstall_fortress.ps1`); Snort (threshold, mutex, правила и ложные срабатывания); и качество (CI, PSSA, i18n против заглушек и валидаторы).
- **Изменения поведения**: failsafe по умолчанию fail-closed, а аварийный режим требует `FAILSAFE_ALLOW_FAILOPEN=1`; ACL `C:\Snort` применяется по областям с RX на скриптах; глобальные mutex убирают `Users`; `nftables-fortress.sh` блокирует DoH IPv6 на 443 TCP/UDP; `install_fortress.ps1` и `setup-snort.ps1` развёртывают `verify_snort.ps1` и `uninstall_fortress.ps1`; PSScriptAnalyzer с 0 блокирующими правилами.
- **Новые файлы**: `config/public_suffix_list.dat` (реальный PSL для дозорного) и `verify_snort.ps1`, развёрнутый в `C:\AdGuardHome` и `C:\Snort`.
- **Отложено после релиза**: F-25 (дайджесты Docker), F-26 (неотъемлемые риски), F-36 (очистка хоста) и 4k-mini-3 (4 мелких наблюдения).

## [2.2.10] - 2026-12-18

### Фазы 4–4j — комплексный аудит, развёртываемый watcher Snort и документация (2026-12-20)

- **Фаза 4 (`1dba99e`)**: судебная корректировка дефектов аудита `e8a597b`: failsafe по профилям, строгий ACL в `repair-system.ps1` и `protect-fortress.ps1`, IPv6 в failsafe, `event_filter` Snort и документация 7 базовых правил на 12 языках.
- **Фаза 4b (`4075f12`)**: точечная корректировка: отдельная блокировка `Global\FortressAnalyzer`, независимая от watchdog, обязательные `fortress-health.ps1` и блокировки в `setup-snort.ps1`, а также план ACL Snort по областям.
- **Фаза 4c (`2cb25ea`)**: `protect-fortress.ps1` формирует аргументы `icacls` с отдельными разрешениями и передаёт код выхода; `setup-snort.ps1` избегает самокопии `revert_snort.ps1`.
- **Фаза 4d (`bfaf825`)**: самокопия `watchdog.ps1` через `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` передаёт код выхода `protect-fortress.ps1`.
- **Фаза 4e (`4302a87`)**: `harden-env-acl.ps1` не даёт Modify владельцу, удаляет его ACE и проверяет `$LASTEXITCODE`; `install_fortress.ps1` передаёт код выхода.
- **Фаза 4f (`e445c48`)**: `test_fortress.ps1` разделяет ошибки и предупреждения, а его выход зависит только от `$failCount`; `install_fortress.ps1` проверяет выход и завершается явным `exit 0`.
- **Фаза 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` разрешает RX и отклоняет только права записи непривилегированных SID.
- **Фаза 4h (`73c30ac`)**: `harden-env-acl.ps1` удаляет ACE по привилегированному SID и не зависит от повышения прав; `setup-snort.ps1` перезапускает `Snort_Notify_Watcher` после развёртывания обновлённого скрипта.
- **Фаза 4i (`7a3744f`)**: `snort-notify.ps1` не применяет `icacls` к `state` и очереди как LOCAL SERVICE; пишет стартовый журнал до инициализации очереди и перехватывает сбой с `WARN`.
- **Фаза 4j (эта ветка)**: исправления P0/P1/P2 (F-02..F-15, F-17, F-18): ACL `alert.ids` после ротации, `fortress-health.ps1` в ACL с RX, атомарная очередь с Modify, CI с `npm test`, PSSA без блокирующих правил, блокировка в `rotate-upstream.ps1`, watcher запускается после ACL с Ready/Running и триггером 5 мин, контроль задач Snort, `$LASTEXITCODE` в ACL и целостности, `InnerException` без секретов, сбалансированный `suppressedBySid`, `decoy_dns.js` без учёта `ENOTFOUND`/`ENODATA`, удаление задач Snort и криптографический RNG; документация на 12 языках и 109 теста. Отложено на 4k: F-16, F-19, F-20, F-23..F-28 и полный экспоненциальный backoff.
- **Этап 4l (эта ветка)**: исправления v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 и D-01/D-02): `decoy_dns` без эффектов импорта, закрытый `-RefreshNetwork` с `snort.exe -T`, IPv6 с состояниями и действующим `::1`, mutex с владением, резервные копии ACL и секреты DPAPI fail-closed, выборочный manifest AdGuard Home с backup и rollback, атомарный nftables с `nft --check`, Windows CI и 124 теста. Отложено до v2.3.2: A-08, B-02, A-25, A-26 и рефакторинги.
- **Фаза 4k (эта ветка)**: F-29/F-30/F-31 (развёртывание `verify_snort.ps1` и `uninstall_fortress.ps1`, ложное срабатывание `2147946720` только при watcher Running), F-16 (DoH IPv6 в nftables), F-32 (PSSA без исключения `Invoke-Expression`), F-34 (предупреждения при записи состояния), F-10 (экспоненциальный backoff 180/360/720 s), F-19 (поведенческие тесты), F-33/F-35/F-20 (документация 12 языков, 56 правил, 29/29, 109 тестов). Отложено: F-25, F-26, F-28 и F-36.


### Этап 3 — криминалистическое исправление и проверка (2026-12-19)

- **Failsafe и ACL**: правила проверяются по профилю и конфигурации, DNS IPv4/IPv6 со статусами успеха, частичным и ошибки, предупреждения вне блокировки, реальное разрешение после запуска AdGuard, разбор CRLF в `.env` и строгие проверенные ACL в `repair-system.ps1` для `config`, `data` и `logs`.
- **AI DNS Guard, Snort и конкурентность**: карантин после `set_rules` с откатом и атомарной записью, проверка RFC и реальный PSL, скрытие доменов в журналах, установка Snort в обоих макетах с явной ошибкой без службы, обязательный sidecar SHA-256, `Snort_NetRefresh` каждые 15 минут, мьютекс с явной DACL и cooldown GoodbyeDPI.
- **Техдолг и тесты**: исправлено экранирование curl, менее шумный Decoy DNS (90–240 с по умолчанию), динамические сетевые переменные Snort и 59 тестов Node с симуляциями AI Guard, failsafe, мьютекса, ACL и макетов Snort в `tests/fixtures`.

### Исправлено (закрытый аудит)

-  **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Я написал `Password:` Линия 164 все еще используется `$Password` (от миграции к `-InputFile` Теперь используйте `$panelSecret` очистить переменную в памяти сразу после записи файла и проверить `$LASTEXITCODE` после `icacls` (если ACL не работает, удалите файл и прекратите запись пароля).
- **`scripts/snort-notify.ps1`**: Заменить несуществующий `S-1-5-32-519` SID `S-1-5-32-544:F` (Администраторы) в ACL файла времени `.curlcfg`. Файл создается пустым, с `icacls` и только URL / токен, если `$LASTEXITCODE` равен 0. В противном случае он удаляется и возвращается `acl-failed`. `Save-NotifyEnv` также проверяет ACL перед написанием `notify.env`.
- **`scripts/instalar-todo.ps1` и `scripts/preparar-config-inicial.ps1`**: Любой звонок в `icacls` об эфемерных файлах или `.env` проверяет `$LASTEXITCODE` перед написанием секретов.
- **`tools/check-ps-syntax.ps1` и `tools/check-ps-param-collisions.ps1`**: Они исключают `.git`, `node_modules` и `dist`, и поэтому `npm run lint:ps` возвращает 0 с установленными зависимостями. IQ применяет тот же фильтр к парсею, BOM и PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: новый параметр `-Pause` и автоматическая финальная пауза при интерактивных исполнениях (вне `COMPROBAR.cmd`/npm) для чтения резюме 28/28 до закрытия поднятого окна.
- **`tools/check-i18n.py` анти-стуб**: `##` (≥ 80%), длина и фактические абзацы по сравнению с испанским и проверки, что `README`, `AUDITORIA`, `CHANGELOG` и `RELEASE-NOTES` были объявлены с текущей версией на всех 12 языках.
-  **Полный перевод** Заменить 36 тезисов `de` / `el` / `sv` Полный перевод 12 семейств и актуальные варианты `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` Заморожено в 2.2.3 `README.en.md` рекомендовать `INSTALAR-TODO.cmd`; `AUDITORIA*.md` Обновлено до v2.2.10.
- **Wiki**: 12 полных языков для всех технических страниц (без 22 строки) с выбранной строкой, русалкой и действительными внутренними ссылками.
- **Паритет и операция**: `.gitattributes` устанавливает `*.ps1`, `*.cmd` и `*.rules` в CRLF и SHA-256 Hashes `C:\Snort` на 100% совпадают с Rep. `VER_SNORT.exe` (Visor WinForms of `jpscalero/snort-fortress` v1.1.0, без подписи) был отозван из `C:\Snort` после поддержки и документа. Реформированный коллектор с `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (действительный знак Adcare Software Limited) и документирование разницы с помощью установочного штыря v1.0.0.

## [2.2.9] - 2026-12-18

### Исправлено (безопасность и конфиденциальность)

- **`scripts/snort-notify.ps1` Неудачный - закрытый**: с активным `ViaTor` больше не производит `https-direct` бесшумный запасной вариант (фактическая утечка IP в `ntfy`Прямая отправка требует явного `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Если Тор провалится, `[WARN]` с кодом и выдающимися событиями с ограниченной попыткой повторения (`--max-time 8`), Socks randomized credential (`IsolateSOCKSAuth`) и 60 г охлаждения регистрируются с выдающимся кодом и событием. `config/.env.example` документ `SNORT_NTFY_STRICT_TOR=1`.
- **Криптографически проверенный установщик `scripts/descargar-componentes.ps1`)**Сообщенные версии и SHA-256AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) и Authenticode подтверждение истинности `AdGuardHome.exe` (`Adguard Software Limited`) более твердым перед снятием или развертыванием любого несоответствия с кодом 1.
- **Zero Hidden онлайн команды**: `instalar-todo.ps1`, `asistente-adguard.ps1` и `preparar-config-inicial.ps1` получают эфемерный пароль файла с ACL `SYSTEM` / `Administradores`, уничтоженным в `finally`. `PANEL-CREDENCIALES.txt` и `.env` рождаются с ограниченным ACL. Он удаляет `-SkipEnvAcl`.
- **Стабильность (`scripts/failsafe-dns.ps1`)**Реальный UDP DNS с `TimeoutMs=6500` (больше, чем `upstream_timeout`несколько раундов с `ProbeAttempts` / `ProbeDelaySeconds` и дополнительную проверку обслуживания и SOCKS 9050 перед открытием анти-побега правил.
- **Унифицированный Snort**: `1000103` (`dsize:>512`) и `1000110` - `1000112` (`pcre` обязательные для фактического продления) правила `snort-logrotate.ps1` NSSM (консервирует 10) и сломанный `snort-notify.log` мутекс `Global\FortressSnortService` между `watchdog.ps1` и `snort-health.ps1` `setup-snort.ps1` регистры `Snort_Health` и `AdminOnly=1` в Npcap `extras/snort/*` есть `scripts/` обертки `verify_snort.ps1` и `snort-manager.ps1` согласованный с `jpscalero/snort-fortress` v1.1.0.
- **CI и PSSA**: Универсальный BOM UTF-8, `PSAvoidUsingPlainTextForPassword`/`PSAvoidAssignmentToAutomaticVariable`/`PSPossibleIncorrectComparisonWithNull`/`PSReviewUnusedParameter` на 0, `tools/check-version.py`, `tools/check-links.py` и `tools/check-i18n.py` интегрированы.
- **Документация**: Реакционные ссылки (`ROADMAP`, `LIMITS`), последовательная версия 2.2.9 и**охватывают 12 языков** в 21 семействе документальных фильмов и в Вики.

## [2.2.8] - 2026-12-18

### исправленный

- **`scripts/test_fortress.ps1` Без администратора создавались ложные баги (коммит) `e3487c3`)**Когда бежит от невозвышенного PowerShell консоль, `C:\AdGuardHome`Защищенный ACL не читал и не консультировался с «Отклоненным доступом», а Suite помечался 21 / 28, даже если оборудование было в порядке (AVSO при проверке 14 «Незащищенная задача» без обнаруживаемых задач). `AdGuardHome.exe` Ошибка при проверке 20 `Get-Acl` / Recovery FAILED at check 21 with "altered pits" FAILED at check 23 with "stop bridge"). Теперь скрипт проверяет, работает ли он как Администратор (`WindowsPrincipal.IsInRole`) и, если нет, повторно реагирует на повышенное окно с ОАК (`Start-Process -Verb RunAs`, `-NoExit` для сохранения выходного сигнала) и заканчивается кодом 1. если возвышение отменено, указывается использование `COMPROBAR.cmd` или PowerShell Проверь 16 использований. `$env:FORTRESS_DIR` (по умолчанию) `C:\AdGuardHome`) и `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` чтобы избежать аборта по разрешению. `COMPROBAR.cmd`.

### Проверить

- **Реальное оборудование (2026-12-18)**С высоким шрифтом, `test_fortress.ps1`**28 / 28**и `integrity-check.ps1 -Verify`**49 неизмененных файлов** `integrity-check.ps1 -Create` регенерированный `fortress.manifest.json` и `config\baseline` После развертывания `C:\AdGuardHome\test_fortress.ps1`CI и CodeQL зеленый `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Добавлено

- **23 новые местные правила (`SID 1000090` - `1000112` Rev (1)**: SSH gross force (`1000090`) и RDP (`1000091`), общее сканирование портов (`1000092`), SYN (`1000093`) и Flood ICMP (`1000094`) против защищенной машины, удаленный доступ извне LAN (`1000095`); Интернет-расходы Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP / UPnP (`1000100`) и VNC (`1000104`); бэкдор порт / C2 исходящий (`1000101`) и иннинги (`1000102`); высокий (`1000103`); пользователи `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) и `Go-http-client` (`1000109`); Загружает `.exe` (`1000110`), `.ps1` (`1000111`) и `.bat` (`1000112`) по HTTP. Всего:**55 управляет** в `config/local.rules` и `extras/snort/local.rules`.
- **Snort IDS Manager`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: консольная программа с 12 опциями (статус, оповещения, правила и поиск по SID, конфигурация, проверка, сервис, ротация, ntfy уведомления, целостность, полный отчет, задачи и подробная помощь) и `-Opcion N` непосредственно с `-Lineas`, `-Sid` и `-VerifyArgs`.
- Антишумовые фильтры **для новых правил** `extras/snort/threshold.append` и `C:\Snort\etc\threshold.conf` ограничивают каждый новый IAD по источнику (60 г для `1000090` - `1000095`, 120 г для `1000096` - `1000112`).
- **Multicast local at `HOME_NET`**: `config/snort.conf.template` использует `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` так, что LAN SSDP/UPnP не совпадает с `!$HOME_NET` и не обозначает правило `1000100`.

### исправленный

- **Ложный положительный SSDP / UPnP**: Правило `1000100` обозначало местный трафик на `239.255.255.250:1900`. Включив `224.0.0.0/4` в `HOME_NET`, прекратите оповещение о законном мультикасте.

### Проверить

-  **Snort 2.9.20 в производстве (2026-12-18)**: `snort -T` Хорошо**55 Правила**; `SnortIDS` `Running` Сообщение о реальной стрельбе `1000090` (Грубая сила SSH в Loopback) `1000101` (порт 4444), `1000105` (User-agent curl) и `1000110` (скачать) `.exe` SSDP больше не генерирует оповещения `1000100`; `verify_snort.ps1`**28/28 OK** и непосредственно протестированный менеджер (варианты 1-4, 10-12) и с интерактивным меню.

## [2.2.6] - 2026-12-18

### исправленный

- **Мониторинг Snort с помощью Rev 3`verify_snort.ps1`)** Правила: HTTP-тест отправляет запрос `Host: wpad` Чтобы активировать `1000071` СИД`content:"wpad"; http_header`), проверяет `1000072` СИД`/wpad.dat` в `http_uri`) и перемещает РДП (`1000040`) Испытание на петлю `$LOCAL_IP:3389`, который является фактическим пунктом назначения правила. Ранее RDP был протестирован против шлюза и WPAD с `Host: facebook.com`Таким образом, оба чека давали AVSO, пока правила работали.
- **Единые местные правила (`config/local.rules`, `extras/snort/local.rules`)**Обе копии имеют одинаковые правила 32 rev3 в ASCII и используют их. `$GATEWAY_IP` в DNS (DNS)`1000050` / `1000051`) правила обхода вместо фиксированного IP. `scripts/setup-snort.ps1` и `scripts/instalar-snort-opcional.ps1` Установите тот же набор.

### Проверить

- **Производство Snort 2.9.20 (2026-12-18)**: `SnortIDS` услуга`Automatic`, `Running`), `snort.exe` активирован, `alert.ids` расти, `Snort_Health`, `Snort_LogRotate` и `Snort_Notify_Watcher` задачи правильные, `integrity-check.ps1 -Verify` ОК (49 файлов) `verify_snort.ps1`**28/28 OK**Унаследованные разрешения `C:\Snort\snort-notify.ps1` были восстановлены (только разрешены) `SERVICIO LOCAL` Заблокированный ручной push-тест.

## [2.2.5] - 2026-12-18

### исправленный

- **Ненадежный DNS с фактическим зондом разрешения (`scripts/failsafe-dns.ps1`)**а также проверить, что AdGuard Home Открывает порт 53 (TCP), делает реальный DNS (UDP 53). `127.0.0.1`Консультация по известным именам. Если AdGuard ответит, но не решитDoH / Мост Тора), перейдите**аварийный режим** Публичный DNS `1.1.1.1` / `1.0.0.1` и антиутечки правил, чтобы избежать оставления оборудования без интернета. в очередной раз восстановить только крепостной режим`127.0.0.1` Ранее падение Tor с AdGuard живым оставило DNS без ответа и компьютер без интернета без аварийной активации.
- **Инициирование Tor с помощью неудавшегося выхода (`scripts/watchdog.ps1`)**- если сквозной аудит обнаруживает выход Tor на 2 последовательных аудитах (хотя SOCKS5 Порт 9050 остается открытым, сброс `tor` услуга с 5-минутным ожиданием между повторным запуском. Как только она была повторно запущена, только если порт 9050 был закрыт.

### Проверить

- **Реальное оборудование (2026-12-18)**: `scripts/test_fortress.ps1` Люкс да**28 / 28**Переделанные сценарии, которые следовали за более ранними версиями`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) были обновлены, SHA-256 с `integrity-check.ps1 -Create` (49 файлов) были восстановлены и `data\adguard-home.sha256` Обновлено до подписанного бинарного AdGuard Home v1.0.2 DNS, HTTPS, Tor, DoH Мост и сторожевой пёс проверены в эксплуатации.

## [2.2.4] - 2026-12-14

### Добавлено

- **Одноступенчатая установка`INSTALAR-TODO.cmd`)**Для начинающих. Download
AdGuard Home, Tor и GoodbyeDPI со своих официальных страниц
Помощник AdGuard Home по API (без браузера), примените крепость,
Установите сервис и проверьте результат. Snort является опциональным и
Вопрос в конце.
- **`scripts/descargar-componentes.ps1`**: скачать и декомпрессировать AdGuard Home,
Tor Expert Bundle и GoodbyeDPI Немощный поддерживает `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: создает пользователя и пароль панели
с `/control/install/configure` и сохраняет учетные данные в
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: Пройдите все 8 шагов и напишите
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**и**`extras\snort\`**: интегрировать
Снорт только в том случае, если он уже установлен. Если он отсутствует, они показывают гида и не пропускают.
- **`LEEME-PRIMERO.txt`**: 4 шага в упаковке.

### измененный

- Выдающиеся переводы `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` и `docs/LINUX` на 10 языках включены в репозиторий.

### Безопасность

- Пароль панели **больше не записывается в журналах установки**.
(`instalar-todo.log`). Остается только в `PANEL-CREDENCIALES.txt` и в
`config\.env`.

## [2.2.3] - 2026-12-14

### Добавлено

-  **Интеграция Snort 2.9.x Win64 IDS в Windows 11 `config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Выход на пенсию в пассивном режиме IDS на физический адаптер LAN через Npcap (`LoopbackSupport=1`, `checksum_mode: none`), сосуществующий с `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) и `tor` (`127.0.0.1:9050`).
  - 27 локальных правил (`SID 1000001` – `1000081`) для контролируемых доменов, CMI в LAN, сканеры Nmap (SYN/FIN/XMas/NULL/Payload), SSH (`:22`), RDP (`:3389`), DNS/DoT вне AdGuard/Tor, локальное обнаружение (mDNS/LLMNR/NBT-NS) и атаки WPAD.
  - Постоянный сервис `SnortIDS` с NSSM, мониторингом и самооздоровлением в `scripts/watchdog.ps1`, автоматической ротацией журнала (`snort-logrotate.ps1`), ваучером с 1 кликом (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) и чистой реверсией (`revert_snort.ps1`).
  - Инфицированные push-уведомления с DPAPI (`LocalMachine`) и темой `ntfy` с высокой энтропией через Tor SOCKS5 (`snort-notify.ps1`) с *с ограничением скорости* (20 с / 60 с по SID и raffle top) и внутренней санитаризацией IQ IPv4 / IPv6.

## [2.2.2] - 2026-12-02

### Добавлено

- **сапог AdGuard Home `v1.0.0` проверено SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**Скачать или автоматически обновлять `AdGuardHome.exe` то `v1.0.0` путем проверки его официального хэша SHA-256, резервного копирования / отката `--check-config` Без прикосновений `AdGuardHome.yaml`, `.env` и `data/`.

### измененный

- **Docker обновляется AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**Обновления The Updates `adguard/adguardhome:v0.107.80` маркировать `adguard/adguardhome:v1.0.0` и местных `fortress-tor:2.2.2` Изображение.

### исправленный

- **False`AVISO` на чеке `AdGuardHome_Fortress_Failsafe` 14 (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Записывайте `-AtStartup` с 3650-дневным `-RepetitionDuration`, запускайте `AdGuardHome_Fortress_Failsafe` после установки для проверки первого запуска как `SYSTEM` и управляйте `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) при проверке 14, показывающей шестнадцатеричный код, если была фактическая неисправность.

## [2.2.1] - 2026-12-01

### исправленный

-  **Брандмауэр с профилем `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: фиксирует выходной блок `53/UDP+TCP` о `unbound.exe` при активации или проверке рекурсивного профиля `privacy` путем корректировки правил по профилю (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` и `--unbound-uid` в `nftables`).
- Политика **Anti-DoH и конфиденциальность для Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Расширьте `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` и `WebRtcIPHandlingPolicy` до Brave (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **Заполнение шаблонов AdGuard Home и Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: деактивирован `hostsfile_enabled` и `handle_ddr`, `statistics.interval` а `24h` и добавляет отрицание (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` и `harden-short-bufsize: yes` в Unbound.
- **Тор `torrc` в соответствии с указанным`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Предложение 236), `MaxCircuitDirtiness 600` (10 минут с `IsolateSOCKSAuth`) и выход из `CircuitBuildTimeout 10` игнорируемый `LearnCircuitBuildTimeout`.
- **Sentinel AI с прозрачным и карантинным TTL`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` Только магазины `hmac:` ямы с солью и TTL 24 ч (миграция наследственных файлов) `blockDomain` управляется герметичным карантином с истечением срока (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Аудитор внешних списков`scripts/audit-filter-lists.ps1`)**Проверенные кэши фильтров в `data/filters` обнаруживать `$dnsrewrite` Инъекции или неожиданные `@@` Исключения.
- **Провидец CSPRNG`scripts/decoy_dns.js`)**замененный `Math.random` с `crypto.randomInt` с треугольным распределением, прикрепленным к джиттеру.
- **Без риска `PATH` угонщик кувшина (`launchers/*.cmd`, `launchers/*.vbs`)**устраняет небезопасный возврат к `node` в `PATH` И ищет только для абсолютной уверенности (справедливо закрытые) маршруты.
- **Наводка докера`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: Добавить `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` и `fortress-tor:2.2.1`.
- **Документальная когерентность и линейные окончания (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` для детерминистов LF / CRLF, `SECURITY.md` полностью на испанском языке, честная документация `privacy` (корневой трафик) `53/UDP` и `Quad9 + Cloudflare` (настраиваемый `DOH_UPSTREAMS`) и синхронизация Wiki GitHub путем устранения мутации `ServiceDll`.

### измененный

-  **Новая дорожная карта унифицирована `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)** Замена и удаление старых `docs/ROADMAP*.md` и `docs/ROADMAP-3.0.0*.md` укрепление всех этапов и критериев выхода (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Добавлено

- **Расширенная конфиденциальность DoH / Тор.`scripts/doh-tor-bridge.js`)** Мост:
Выход на пенсию `User-Agent` Идентификационный заголовок, добавлен *Брусчатка EDNS0*
(RFC 8467 при 128 байтах с `--padding-block`)
Анализ размера пакета TLS / HTTP2 и регулярное вращение учетных данных
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 мин).
- Обязательная аутентификация в `ControlPort 9051` (`config/torrc.template`)
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`: `CookieAuthentication 1` по умолчанию и помощник
`Get-FortressTorAuthCommand` share (пароль или шестнадцатеричный файл cookie)
Мощная миграция через `-EnsureControl`.
-  Public -Bypass LoQ и DoH (`scripts/install_fortress.ps1`)
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`: Добавлен четкий блок
DNS-over-QUIC (`853/UDP`) и порт `443` TCP / UDP непосредственно к разрешению DoH
Публичная информация о Windows Firewall и `nftables`.
- * * DPAPI Фигура секретов в `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`: фигура в покое
чувствительные ключи (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, токены оповещения и
`TOR_CONTROL_PASSWORD` с `DPAPI:<base64>` (`LocalMachine`), который можно расшифровать
Рейсы PowerShell и Node.js.
- **Звонок из Rye AI в Gemini от Tor`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` по умолчанию на `generativelanguage.googleapis.com:443`
SOCKS5 `127.0.0.1:9050` в режиме *Fail-closed* (без прямой утечки).
- **Верификация Authenticode в двоичных файлах (`scripts/integrity-check.ps1`)**:
Манифест SHA-256 в настоящее время отслеживает `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` и `tor.exe`
статус и отпечаток подписи Authenticode.
-  Безопасность цепей поставок на GitHub (`.github/workflows/*.yml`)
`tools/check-mermaid.js`: Все GitHub Actions, установленные SHA
Неизменяемая криптографическая установка SLSA Provenance в выпусках
(`actions/attest-build-provenance`), статический анализ **CodeQL**
JavaScript и Auto Diagram Valtifier Mermaid в CI
- **Сюита увеличена до 28 чеков (`scripts/test_fortress.ps1`)**: Добавить
проверка 28 (Аутентифицированный `ControlPort` + правила `DOQ_853`/`DOH_IPs`).

## [2.1.0] - 2026-12-01

### Добавлено

- **Полная двуязычная документация**: Зеркало (`*.en.md`)
документация с помощью селектора `[English](X.en.md) · [Español](X.md)` при сохранении
Испанский как основной язык.
- **Пуэнте-Тор помогает`scripts/tor-bridges.ps1`)**Обнаружен блок Tor
`status/bootstrap-phase` от `ControlPort 9051` (сильная миграция)
с `-EnsureControl` или постоянными неисправностями (`firstFailureAt`);
`snowflake` или `obfs4` после `tor.exe --verify-config`
`.bak-bridges-*` и возврат к `-Undo`.
- **Выход на пенсию по восходящей линии (`scripts/rotate-upstream.ps1`)** Проверено: Тест
Разрешение и DNSSEC (bit `AD`) в `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
`.env` в `privacy` ограничивается `5335`. Opt-in (`UPSTREAM_ROTATION=1`)
Ежедневная работа `AdGuardHome_Fortress_UpstreamRotate` (04): 00, система,
Строгие инварианты YAML, `--check-config` и автоматический откат.
-  Opt-in (`scripts/fortress-alerts.ps1`)
`scripts/fortress-health.ps1`: `ntfy` (`https://`)
`http://127.0.0.1` / `localhost`) и Telegram (TLS 1.2 +) по мере падения трубопровода
Tor сломанный контур или Failsafe попадает в аварийную ситуацию. Просто отправьте оборудование, уровень,
код, заданное сообщение и время UTC (никогда не запрашивает) с ограничением скорости
`ALERT_MIN_INTERVAL`.
- **Анти-escape правила Linux`scripts/linux/nftables-fortress.sh`)**Таблица
Изолированный `inet fortress` с помощью Tor Numeric UID (`id -u` или `--tor-uid N`)
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` и `--status`.
- **Сюита увеличена до 27 чеков (`scripts/test_fortress.ps1`)**: Добавить
24-27 проверок (`privacy` без третьих лиц, оповещения без запросов, выход / мосты)
Тор и вращение без дрейфа.
- Профилактические проверки в CI (`tools/check-ps-param-collisions.ps1`),
`.github/workflows/main.yml`: AST обнаружение столкновений параметров
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
в скриптах Linux и согласованности версий (`package.json` / `CHANGELOG` / `README`).

### исправленный

- Полная интеграция `2.1.0` в патчи стабильности `2.0.7`
(Мост DoH / HTTP2, Сторож, Декой, анализатор, доктор, генераторы YAML)
и Docker) больше коррекции `Get-FortressEnvValue` в пустых ключах `.env`,
Столкновение `$check` в `tor-bridges.ps1` и одиночное прохождение
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### исправленный

- **Мультиплексация и стабильность HTTP / 2 `scripts/doh-tor-bridge.js`**:
Повторное использование сессий `ClientHttp2Session`, активированных разрешением
одновременные рукопожатия (`connectingPromise`), нейтрализующие поздние отказы
Фон после `withCallerTimeout`, чтобы избежать падения
`unhandledRejection` нормализует DNS-код транзакции в ответах DoH
cackled (RFC 8484), поддерживает трубопроводный TCP без закрытия розетки перед
`SERVFAIL` индивидуальный и пишет `doh-bridge-status.json` с защищенной спинкой
Перед блокировкой файлов в Windows.
- **Сетевая защита, модель и панель в `scripts/ai_dns_guard.js`**:
Загрузка `.env` перед передачей `AGH_PORT` (`3000` по умолчанию)
`x-goog-api-key`всегда применяется `heuristicVerdict` Ошибки или тайм-ауты
Сеть к Gemini (закрывая обход `'SAFE'`), автоматически переключайтесь на
Модель (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`)
API возвращается `HTTP 404`Сканирование паузы 31 минута до `HTTP 401/403/429` и
Редактирует временные бренды `querylog`, чтобы избежать ложного положительного C2.
- **Антикаскадная и петлевая защита на `scripts/decoy_dns.js`**Ограничения
внутреннее разрешение `tries: 1`, сохраняет цикл активным с выключателем
5 минут, поскольку AdGuard / Tor работает медленно, исправляет `BASE_DIR`
Защищает атомную запись `decoy-status.json` в Windows.
- **`.cmd` и `.vbs` (`launchers/*`)** Исполнитель: The Overwrite Of
`FORTRESS_DIR` в режиме репозитория нормализует окончания линий CRLF и объединяет
Делегация VBScript в `.cmd` с портативным `node\node.exe` под `SYSTEM`.
-  Неопущенный кэш и ложноположительное автоисцеление в `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` и `scripts/failsafe-dns.ps1`:
удаляет безусловный `Clear-DnsClientCache` каждые 60 / 120 с, если не было
Репарации, `5350` с `.onion` в качестве моста `5336` активированы
(предотвращение ложной деградации и сохранение `5336`, кроме `-AllowUpstreamFallback`),
Расширьте тайм-ауты о Tor до 12 с проверкой вывода в `443`, если
Узел отклоняет `80` и ожидает эффективной остановки `AdGuardHome` раньше
Об этом пишет `AdGuardHome.yaml`.
-  Связь с ACL, опекуном и установщиком (`protect-fortress.ps1`),
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`
`repair-system.ps1`, `uninstall_fortress.ps1`: Обновить манифест
`-SkipProtection` (избегая реверсий)
), продолжает читать S4U в `data` / `logs`, создает правила блокировки
непосредственно `443` для `AdGuardHome.exe`, удаляет двойные и только унаследованные задачи
Запускает `unbound` в профиле `privacy`.
- Поддельный положительный диагноз (`scripts/fortress-doctor.ps1`),
`scripts/fortress-health.ps1`: `Get-FortressProcessList` всегда возвращается
массив (в PowerShell 5.1 один процесс был отключен и `.Count`
Значение `$null`), и врач анализирует только последние 15 минут журнала
(и с текущего старта моста) вместо предыдущих ошибок.
-  Зарядка нового кода (`install_fortress.ps1`,
`protect-fortress.ps1`: Остановить мост перед повторным запуском
(`-MultipleInstances IgnoreNew` проигнорировал стартап), цитирует сторожевую собаку,
страж и заманивание и фиксация корневых элементов с помощью пустого ACL.
- **Модель Gemini по умолчанию**: `gemini-3.5-flash-lite` (с спинкой)
автоматический `gemini-2.5-flash-lite` перед `HTTP 404`).
- **Docker Profile и генераторы YAML`docker/*`, `tools/*.js`)**: Добавить
`healthcheck` на коляске `doh-bridge` перед запуском `adguardhome`, ремонт
Разделение секций верхнего уровня YAML на `tools/generate_config.js`
`tools/build_master_fortress.js` (без двойных ключей)
`tools/apply_*.js` и `tools/update_adguard_settings.js` инъекционные ботинки или
Общественность за пределами Тора.

## [2.0.6] - 2026-11-30

### ликвидированный

- **Частный почтовый канал**: `scripts/alert-email.ps1`,
Поколение SMTP и `.eml`. Электронная почта - это отдельный вопрос
DNS-сервер Анализатор оставляет предупреждения на
`data/analyzer-events.jsonl` и `analyzer.log`.

### измененный

- **Анализатор`scripts/fortress-analyzer.ps1`)**Удалить параметр
`-NoEmail` и все зависимости почтового канала. Репарации, статус
И события не меняются.
- **пакетная версия**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Добавлено

- **Анализатор в реальном времени (`scripts/fortress-analyzer.ps1`)**каждый
минуты со статусом JSON, событиями JSONL и поворотным журналом. Проверить услуги,
DNS UDP / TCP, Tor Socks / DNSPort, адаптеры, антиутечки правил, Heartbeat,
CPU, RAM, диск, IPv6 и прямые подключения AdGuard. реформаторские услуги,
DNS, брандмауэр и модернизация; Перезагрузить AdGuard после двух неисправностей.
- **Частная почта`scripts/alert-email.ps1`)**SMTP с TLS и паролем
DPAPI, локальное сообщение `.eml` с частной ACL и бесплатной конфигурацией Git
`config/alert-email.json`. Без SMTP/получателя аккаунт не придуман:
Канал готов и местная доставка `.eml` доступна.
- **Документация`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**Операция,
статус, ремонт, конфигурация SMTP, границы и модель конфиденциальности.

### измененный

- **Вариант моста 5336**Сторожевой пёс, `fortress-health.ps1` и
Проверка 23 требуется только в том случае, если `AdGuardHome.yaml`
Вверх по течению. Текущий профиль (`127.0.0.1:5350`) больше не генерирует ошибку
Также не будет заблокирована проверка AdGuard сломанного моста.
- **Тест `AdGuardHome_Fortress_Analyzer`** Регистрация каждую минуту в S4U
Спрятан с уникальным экземпляром и пятиминутным лимитом. Устраняется в
Удалить.
- **пакетная версия**: `2.0.5`.

### исправленный

- **DNS IPv4/IPv6 во всех интерфейсах**: Неустойчивый, установщик и
`repair-system.ps1` исправляет `127.0.0.1` во всех адаптерах без петли
IP, включая WiFi, виртуальный и офлайн. Добавить `::1` только если куча
активирован IPv6; с `DisabledComponents=255` вы не прикасаетесь к IPv6
Это протокол. IPv6 `fec0:...` DNS, который остался
Скрытые интерфейсы.
- **расширенный** Тест 17: спрос на IPv4 `127.0.0.1`IPv6 `::1`Послушай.
AdGuard в `::1:53` и фактическая консультация по IPv6 Остается люкс из
23 чека.

### Документация

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: Диапазон, команды
Проверка, границы и обновление DNS по интерфейсу.
- Readme и устранение неполадок для Wi-Fi и IPv6.

## [2.0.4] - 2026-11-28

Комплексный мониторинг форта на Windows 11 и исправление неисправностей
Это помешало 23/23.

### Добавлено

- **Документированная проверка (`docs/VERIFICACION-2026-11-28.md`)**Базовая линия
20/23, первопричины, изменения, окончательные доказательства 23/23 и известные границы.
- **DNS звучит надежно с** Suite: Тест 4, 5, 6 и 18 использования
`Test-FortressDnsQuery` с явным тайм-аутом, портом и RCODE вместо
`Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Консолидированная репарация (`repair-system.ps1`)**ACL, входящие правила
3000/9050, задачи S4U, закаливание, активный DNS и многообразие.
- **Диагноз DHCP`test-dhcp-mode.ps1`)**DHCP с правилами
Временная деактивация и восстановление `127.0.0.1`.
- **Harden Test**: Тест 1/3 отвергнутые связывания вне петлевого теста 2
Для подтверждения `IsTor` Test 14 требуется активный тест Failsafe Test 16
Тест 19 предупреждает, если сторожевая собака / опекун отключены
21 Уведомить, если `integrity-check.ps1` остается. Реформы люксов Exlt 1
Любая несостоявшаяся реформа `repair-system.ps1` выходит 1, если DNS нет
Вот так.

### измененный

- **Watchdog и** Guardian зарегистрированы на S4U / Highest.
Как система, потому что `permcheck` AdGuard удаляет систему из ACL.
- **`repair-system.ps1`** Меняет только систему DNS `-SetSystemDns`
Ранее он выступал в `127.0.0.1` на каждом этапе.
- Установщик  копирует `fortress-health.ps1`, `fortress-doctor.ps1`
`dns-probe.js` и `set-adguard-upstreams.js` и зарегистрируйте часы
Текущий счет.
- Тест **17** возвращает WRNA, если DNS автоматически: Это активация.
Последний выдающийся, а не провал крепости.

### исправленный

- **Heartbeat Old (Тест 13)**: `watchdog.heartbeat` ACL и
Активная сторожевая собака свежее сердце бьется в 10-22 вечера.
-  Доступ запрещен `fortress.manifest.json` и
`edition-hardening.report.json` (тест 21): Пользователь читает ACL
Rerown manifesto (38 файлов).
- **NetBIOS в ожидании (тест 22)**: `network-hardening.state.json` с написанием
Для администраторов `harden-network-protocols.ps1` EXIT 0 Требования
Перезагрузка для полной эффективности.

### Заметки

- Автоматический DNS (DHCP) не решает, пока не активированы правила
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Program = Any, RemotePort = 53)
Функциональный `127.0.0.1` и `AdGuardHome_DNS_Failsafe` сохраняет его. Не быть
Деактивировать без альтернативного плана.
- Контролируемый тест DHCP подтвердил отказ маршрутизатора `192.168.0.1`
DNS даже с открытым брандмауэром пользователь утвердил статус
Последний `127.0.0.1`.
- **пакетная версия**: `2.0.4`.
- Последний люкс: **23 / 23**. Опубликовано в филиале `main`
`github.com/jpscalero/adguardhome-tor-dns-fortress` совместно с
2.0.4. Никакой тег не был создан или выпущен автоматически.

## [2.0.3] - 2026-11-26

Охранная табличка: Закрыть открытие имен и SMBv1, проспекты
Классы отравлений и клиренс учетных данных в локальных сетях.

### Добавлено

-  Загрузка локальных протоколов
(`scripts/harden-network-protocols.ps1`) : LLMNR отключен
(`EnableMulticast=0`TCP/IP NetBIOS для всех адаптеров
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` и `DisableWpad=1`) и SMBv1
(сервер и клиент `mrxsmb10`). Сохранить первоначальный статус в
`network-hardening.state.json` и перепродан с образцом `-Undo` `-DryRun`
Государство, ничего не касаясь.
- **Установка для начинающих (`docs/INSTALACION-FACIL.md`)**Шаг - путеводитель
Для тех, кто никогда не пользовался GitHub, PowerShell и Tor.
Скачать, предупреждения SmartScreen и решение основных проблем.
- Установщик двойного щелчка **(`INSTALAR.cmd`)**: Встает один, готовит
пользователь, созданный помощником AdGuard Home, генерирует `config\.env`,
Загрузите портативный узел, если он отсутствует, примените конфигурацию и запустите
услуг. Он включает `COMPROBAR.cmd` и `DESINSTALAR.cmd` для ежедневного ухода.
- **Suite 22 проверить** Проверяется LLMNR, WPAD NetBIOS и SMBv1.
-  **Мост DoH-Over-Tor `scripts/doh-tor-bridge.js`)** Слушать DNS на
`127.0.0.1:5336` (UDP / TCP) и отправьте его в Quad9 через DoH
`127.0.0.1:9050`, проверка TLS и отправка бита DO.
AdGuard Home больше не открывает DNS напрямую в Интернет.
- **Тест 23 люкс**Проверяет мост и его слушателей.
AdGuard не имеет прямых установленных соединений 53 / 443 / 853.

### измененный

- **Установщик:** Новый модификатор `-SkipNetworkHardening` Hardening
Сеть применяется после конфиденциальности браузера. Профиль DNS по
Дефект переходит в `tor` и регистрирует задачу `AdGuardHome_Fortress_DoHBridge`
Повторение каждые 5 минут. В настоящее время `-SkipUnbound` опускает только Unbound.
Профиль DNS.
- **Uninstaller:** Почитать ужесточение сети и стереть их статус с
`-RemoveData`.
- **Test Suite**: от 21 до 23 проверок (22 локальных сети, 23)
Мост DoH/Tor и прямые утечки.
- **пакетная версия**: `2.0.3`.

### исправленный

- **Fanga DNS от `http_proxy`**: AdGuard Home использует только `http_proxy`
HTTP клиент. `dnsproxy` не поддерживает `socks5://` в верхнем течении.
DoH перешел на Quad9/Cloudfrare. Теперь `tor`, `speed` и
`censorship` нацелен на местный мост `127.0.0.1:5336` Мост единственный
Он разговаривает с `127.0.0.1:9050`. Нет прямого возврата: Если мост упадет,
DNS закрыта. DNSSEC остается действительным на Quad9 и `.onion` на 5350.
- **`Resolve-DnsName -Port`**: PowerShell 5.1 не имеет этого параметра. The
Unbound (`setup-unbound.ps1`) и Suite чеки теперь
`nslookup -port=...`, который также отличает фактический ответ от сервера.

### Миграционные записки

- Первый запуск о более раннем `AdGuardHome.yaml` мигрирует блок
DNS: сохраняет фильтры, пользователей и другие ключи, создает резервную копию и действует
`--check-config`. Если мост не слушает в 5336, профиль не применяется.
- NetBIOS и SMBv1 могут потребовать повторной инициации для завершения изменения.
Включение SMBv1 ломает очень старое оборудование (Windows XP / 2003 и некоторые NAS):
Используйте `harden-network-protocols.ps1 -Undo`, чтобы вернуться.

## [2.0.2] - 2026-11-25

Операционное закрытие долга 2.0.1 и скачок фазы 5: Крепость и
Он не зависит от стороннего решателя и лучше сопротивляется местным манипуляциям.

### Добавлено

-  Повторяющееся решение (`config/unbound.conf.template`)
`scripts/setup-unbound.ps1`: Unbound слушает только `127.0.0.1:5335`.
разрешает из корня действительный DNSSEC с якорем уверенности RFC 5011 и
Напишите журнал запросов. Установщик проверяет SHA256 официального ZIP.
Запись службы или задачи; Мистер. `-Undo` уходит.
- **DNS Профили (`scripts/apply-dns-profile.ps1`)**: `privacy` (рекурсивный)
), `speed` (DoH) и `censorship` (DoH с тайм-аутами)
Враждебные сети. Переписать только блок `FORTRESS-UPSTREAM`,
Создайте резервную копию, действительную с `--check-config` и почитайте, если вы пропустите. Новый
`DNS_PROFILE` в `config/.env`.
- **Anti-handling cape (`scripts/protect-fortress.ps1`)**: Соло ACL
пользовательское чтение на скриптах / питчер и эксклюзивный доступ
Система / Администраторы `config`, `data` и `logs` автоматическое восстановление
AdGuardHome, Tor, GoodbyeDPI и Unbound Watchdog повторяются каждые 5 минут.
Правила входного брандмауэра для 3000, 9050, 9051, 5350 и 5335.
- **Сторожевой Страж (Watchog Guardian)`scripts/watchdog-guard.ps1`)**каждые 10 минут
Проверь сердцебиение, прочти задание сторожевой собаки, если она пропала, начинается
Сервисы, реактивируют анти-escape правила и восстанавливают измененные скрипты.
- **SHA256 (`scripts/integrity-check.ps1`)** целостность: многообразные и базовые копии
Скрипты и бинарные `-Create`, `-Verify` и `-Restore`. Неудачи, если а
Это перемена.
- **Конфиденциальность браузера`scripts/harden-browser-privacy.ps1`)**Firefox
с `privacy.resistFingerprinting` (UTC часовой пояс, язык в -US),
Изоляция файлов cookie и WERTC отключены; Chrome / Edge без файлов cookie
и с расширением DoH. Обратимый с `-Undo`.
- **Suite с 21 чеком**: рекурсивный профиль, усиленные задачи, ACL и
Восстановление услуг, целостности и правил.
- **пакет**: Работа, которая сравнивает `git archive` с `git ls-files`
Неполный ZIP больше никогда не будет опубликован.

### измененный

- **Отпустить`release.yml`)**: `workflow_dispatch` требует `vX.Y.Z` тег
существующий, делает точную проверку, отвергает филиалы, вычисляет название
`# Fortaleza DNS <tag>` проверяет содержимое ZIP перед публикацией.
- **Установщик:** Новые модификаторы `-Profile`, `-SkipUnbound`,
`-SkipProtection` и `-SkipBrowserPrivacy` - часовая собака, зарегистрированная на
Выход на пенсию и опекун идет с показом.
- **Uninstaller:** Почитать защиту, конфиденциальность браузера и Unbound и
Отменяет новые правила въезда.
- **Версия:** `2.0.2`.

### исправленный

- **выпускает долг 2.0.1** ручной выпуск больше не может упаковать
Ветвь `main` или унаследовать название от предыдущей версии
`docs/RELEASE-NOTES.md` с реальным тегом.

### Миграционные записки

- Ничего не было потушено. Профиль по умолчанию остается `speed` и
Выход на пенсию: `scripts\setup-unbound.ps1 -PackagePath <zip>` и после
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Выпуск `v2.0.0` должен быть удален вручную на GitHub (`gh release delete v2.0.0`).
Разрешения на хранение необходимы и не автоматизированы в рабочем процессе.


- **Подготовка полномочий (`scripts/preparar-config-inicial.ps1`)**Взять
хэш bcrypt, создающий и вводящий помощник AdGuard Home
Укрепляйте шаблон, не требуя от пользователя редактирования YAML или создания хешей.
- **Автоматические услуги `scripts/instalar-servicios.ps1`)**: и
Запустите AdGuard Home, Tor и, если есть, GoodbyeDPI. Если GoodbyeDPI
Это плохо.
- **Профили редактирования Windows (`scripts/windows-edition.ps1`)**: обнаруживать
Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC
IoT и сервер присваивают ярус и решают, какие модули упрочнения применяются.
- **Закалка по теме (`scripts/apply-edition-hardening.ps1`)**применять
Реестр межсетевых экранов, реестр клиентов DNS и аудит Defender (ASR / NP / CFA)
Проверить AppLocker, App Control, Creative Guard
BitLocker, Hyper-V / Sandbox и Application Guard без их включения; генерировать
`edition-hardening.report.json` сохраняет обратимый статус
`edition-hardening.state.json`. Признайте `-DryRun`, `-Undo` и `-Edition`.
- **выдачу документации`docs/EDICIONES-WINDOWS.md`)**Полная матрица
Редактирование, объяснение Ethernet и специальные случаи (только IPv6, порталы)
Captivates, VPN, виртуальные адаптеры.

### измененный

- **`install_fortress.ps1`**: Новый `-EditionProfile` и
`-SkipEditionHardening` Установщик показывает найденный профиль, копирует
Редактировать сценарии и применять сопоставление закалки после DoH от
Браузеры.
- **`install_fortress.ps1`**: Новый модификатор `-SkipDiagnostics`
Легкий установщик запускает окончательную проверку после запуска
услуг, а не ранее.
- **Пробный люкс`scripts/test_fortress.ps1`)**показывает как
Windows и редактирование резюме закаливания без изменения проверок
Существующий добавляет проверку 17, которая проверяет, что фактический IPv4 DNS
Windows указывает на `127.0.0.1` в активных физических адаптерах.
- **Неустановщик`scripts/uninstall_fortress.ps1`)**Обсуждение The Hardening of
Редактирование с помощью `apply-edition-hardening.ps1 -Undo` перед удалением данных.

### исправленный

- **Module Fage с помощью функции редактирования**: В `-Edition Enterprise`
Профессиональная команда активировала отчет Enterprise и Home может активировать
брандмауэр-регистрация, DNS-клиент и тот же отчет, потому что
Модули объявлены `Available = $true` и смотрят только на запрашиваемый уровень.
Теперь актуальное издание всегда сокращает запрашиваемый профиль (`Tier` никогда не превосходит).
`DetectedTier`) и каждый модуль также проверяет найденный уровень, поэтому
Home Team не управляет ничем Pro, Pro ничего об образовании и ни одним из них
Два отчета "Энтерпрайза". Принудительный профиль над изданием
Показывается как `(forzado, limitado a …)` с видимым уведомлением.
- **Коррумпированные акценты и символы** Консоль: Windows PowerShell 5.1
Он написал со страницей кода OEM, а Suite показал `T?nel`,
`Resoluci?n` и `???` в заголовке. Новый помощник
`scripts/console-utf8.ps1` фиксирует выход UTF-8 процесса и заряжается от
Все сценарии, так что `COMPROBAR.cmd` и прямые казни теперь
правильно отображать акценты и экран, не касаясь конфигурации
система.
- **Проверка управления в `.cmd`**: `fltmc filters` используется с
`net session` ненадежен в Windows Home.
- **БОМ UTF-8 в PowerShell** Оригинальное название: Added the Header to the Five
Писания, которые не имели их, и CI теперь проверяет их на каждом пробеге.
- Firefox **DoH (`harden-browser-doh.ps1`)**: `policies.json` пишется
Без BOM копии `.fortress-bak` сохраняются до изменения и `-Undo`.
Восстановите эту копию или удалите только `DNSOverHTTPS` без удаления других политик.
- **Услуги`instalar-servicios.ps1`)**: AdGuard Home Устанавливается из его
Собственная папка и скрипт больше не выходят из строя, если были Tor, AdGuard или GoodbyeDPI
Их можно повторять с уверенностью.
- **Документация**: Модель Readme отражает 16
фактические проверки, описание растворителей совпадает с
Шаблон и уведомление о приманке документируются как `AVISO`, а не как `FAILED`.

## [2.0.1] - 2026-11-24

### исправленный

- **Неполный пакет выпуска**: Рабочий процесс копировал папки с
Списки и ZIP 2.0.0 вышли без `docker/` и `.github/`
(50 позиций из 62). Теперь мы используем `git archive`, который точно соответствует
Проверенные файлы и не могут быть забыты.

## [2.0.0] - 2026-11-24

Консолидация производства и усовершенствование производства и коррекция производства
Неприкосновенность частной жизни. Ничего не удаляется: Все 1.0.0 все еще работает.

### Добавлено

- **Ненадежная сеть (`scripts/failsafe-dns.ps1`)**Проверьте каждые две минуты
TCP-зонд для порта 53. Восстановление `127.0.0.1` и анти-побег правил
AdGuard отреагировала и перешла в режим чрезвычайной ситуации (публичный DNS и вне правил).
Никогда не наступайте на чужой DNS в крепость и поддерживайте `-DryRun`, `-Trace` и `-Restore`.
- **Уход на пенсию секретов `scripts/harden-env-acl.ps1`)**Удаление наследства
от `config/.env`, оставьте только систему, администраторов и владельца, и сохраните
Оригинальное название: ACL with `-Restore`
- **Переносимый узел проверенный`scripts/bootstrap-node-portable.ps1`)**скачать
Официальный ZIP, проверяет SHA256 по сравнению с `SHASUMS256.txt` и оставляет его на
`<fortress>\node` не касается регистра (предотвращает ошибку MSI 1603).
- Футболист **Robuster**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` и `ocultar_decoy.vbs` Решать маршруты и `node.exe`
Переносные, когда сторожевая собака управляет ими как системой.
- **DoH отключённого браузера (`scripts/harden-browser-doh.ps1`)**: политика
От Chrome, Edge и Firefox, чтобы AdGuard Home с `-Undo` не прыгали.
- **`AI_MODE` в часовом отделении**: `off`, `local` (Олама), `aggregate` (Хэш с Хашем)
соль по умолчанию) и `full`. В `aggregate` домен никогда не выходит из команды.
- **Расширение анти-утечек правил**: 853 / TCP (DoT) и 5353 / UDP
(mDNS), а также 53 / UDP и 53 / TCP.
- **Люкс с 16** проверки: `.env` ACL, правила 853/ mDNSсвежесть
Сердцебиение, ненадежная задача, политика DoH и двоичная целостность.
- **Неустановщик`scripts/uninstall_fortress.ps1`)**Отменить домашние задания, правила,
DNS, политики и ACL с опциональными `-DryRun` и `-RemoveData`.
- **Унитарный без сетевых тестов`tests/*.test.js`)**: энтропия, вершина, маяк,
Местный почерк и эвристика с `node --test`.
- **Реальный CI**: PowerShell рабочий процесс (syntax +) PSScriptAnalyzerУзел
(синтаксис + тесты), конфигурационные инварианты, gitleaks, actionlint и
Маркдаунлинт. Автоматический выпуск по тегу с `SHA256SUMS`.
- **Шаблоны** проблемы с ошибками и обновлениями, шаблон PR, `CODEOWNERS`,
`dependabot.yml`, `NOTICE` и `docs/LIMITS.md`.
- **Profile Docker / Linux** в `docker/` (AdGuard Home + Tor) и `docs/LINUX.md`.

### измененный

- **Watchdog без**: Проверка учетных данных и `AI_MODE`
перед запуском часового, обнаружить летающий кувшин и применить
5 минут охлаждения. Устранение утечки из процессов `wscript`, наблюдаемых в
Производство (188 процессов).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, копии
Новые скрипты, регистрация Failsecure и ACL `.env`
Конец установки.
- **`torrc.template`**: `IsolateSOCKSAuth` в `SocksPort` и `ClientUseIPv6 0`
Чтобы избежать бесшумных тайм-аутов.
- **Suite**: от 10 до 16 проверок и до современного заголовка.

### исправленный

- **Секретное чтение блохи**: ACL, унаследованный от `config/.env`, включает в себя:
Контейнер приложения SID (`S-1-15-3-...`) и разрешенный для чтения
Gemini и пароль панели для упакованных приложений.
- **Sentinel без учетных данных** больше не отклоняется в бесконечный цикл, уведомляющий
Подождите пять минут.
- **`AI_MODE=aggregate` без** код: падает на местную эвристику вместо
Провал.

## [1.0.0] - 2026-09-30

### Добавлено
- **Туннель Тор SOCKS5 Вверх по течению`AdGuardHome.template.yaml`)**Строго маршрутизируя все запросы DNS вверх по течению к локальному Tor SOCKS5 прокси`[https://...] socks5://127.0.0.1:9050`), гарантируя, что DoH Решения никогда не соблюдают фактический IP-адрес.
- **Расширенный диагностический набор до 10 тестов`scripts/test_fortress.ps1`)**Автоматический мониторинг портов 53 UDP, прокси SOCKS5 Tor (9050), Tor native DNS (5350), локальное разрешение, `.onion` виртуальное IP-картирование, блок dGA/телеметрии, GoodbyeDPI Водитель, часовой, генератор приманки и статус SharedAccess.
- **Сердцебиение и устойчивость в Watchdog`scripts/watchdog.ps1`)**Центральная петля защищена от неконтролируемых исключений `watchdog.heartbeat` файл для аудита потерянных циклов и поддержки вращения схемы Tor`SIGNAL NEWNYM` через порт 9051 `TOR_CONTROL_PASSWORD`).
- **Первоначальная проверка и пул совместных сидений`scripts/decoy_dns.js`)**Первоначальный мониторинг `127.0.0.1` Связь с экспоненциальной обратной связью и диверсификацией трафика со смешанным пулом (70% академического / 30% популярного веб-трафика) для смягчения отпечатков пальцев.
-  **Репозиторная политика** Добавление `SECURITY.md` с ответственной процедурой раскрытия и `CONTRIBUTING.md` С UTF-8 стандартов кодирования с BOM и TypeScript / JavaScript stdlib.
- Обратимость **Документация**: В новом разделе `docs/WINDOWS_PORT_53_FIX.md` подробно описаны шаги по восстановлению оригинальной конфигурации Windows и сервиса `SharedAccess`.

### измененный
- **Портативный параметр`tools/*.js` и `launchers/*.vbs`)**: Замена `C:\AdGuardHome` Жестко закодированные дороги `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` Динамичное решение дорожного `FileSystemObject` Скриншоты из VBScript silent pitchers.
- **Оптимизация Tor`config/torrc.template`)**: `MaxCircuitDirtiness 1800` настройка (30 минут, чтобы избежать чрезмерного оттока цепи), `ControlPort 127.0.0.1:9051` позволяющий, `HashedControlPassword` инструкции по шифрованию, антицензура (`UseBridges`) и документирование всех директив.
- **Методы упаковки`package.json`)**: Определение `"engines": { "node": ">=18" }`Проверьте скрипты, информационное уведомление на `postinstall`, ссылки на репозиторий, баги и автостраницу.
- **Безопасный арбитраж 53.`scripts/watchdog.ps1`)**Белый список авторизованных процессов`dnscache`, `svchost`, `wslhost`, `wslrelay` и `AdGuardHome`) избегать случайных окончаний основных служб операционной системы.
- **Украденный HTTP-клиент`scripts/ai_dns_guard.js`)**Выделенные HTTP / HTTPS агенты`keepAlive: false`, `maxSockets: 4`), принудительное уничтожение розеток с подключением или тайм-аутом выкидышей и захват `SIGINT` / `SIGTERM` вывеска для опрокидывания.

### исправленный
- **UTF-8 Codification with BOM in PowerShell** Scripts: Преобразование `install_fortress.ps1`, `watchdog.ps1` и `test_fortress.ps1` в UTF-8 с форматом BOM (`0xEF, 0xBB, 0xBF`), решение синтетической ошибки блокировки в Windows PowerShell 5.1.
- **Уничтожение разрушающей мутации `ServiceDll`**: Модификация `ServiceDll = ipnathlp.dll.disabled` Установщик был устранен путем принятия четкого `IcsDnsEnabled=0`- на основе раствора и удаления неразлагающихся тигров.
-  **обработка `.env`** Улучшенный парсер регулярных выражений переменных среды, чтобы опустить комментарии и четкие цитаты в значениях.
