# Крепость DNS - примечания к версии

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Этот файл подает тело релиза (`body_path` на
> `.github/workflows/release.yml`. **не имеет номера версии**: и
> рабочий процесс вычисляет `# Fortaleza DNS <tag>` и ставит его раньше, поэтому выпуск
> Новый никогда не наследует число предыдущего.

База `2.2.2` → `2.3.0` эволюционировала в **`3.0.0`** в единую платформу **DNS-приватности, обхода цензуры, 100 % локального ИИ/XDR и периметровой NIDS**: `INSTALAR-TODO.cmd` загружает AdGuard Home, Tor и GoodbyeDPI с проверкой SHA-256 + Authenticode, настраивает панель через API без раскрытия паролей в CLI и интегрирует Snort IDS (76 правил) и локальный Fortress XDR v4.5.2.

## 3.0.0 — DNS-крепость + локальный Fortress XDR v4.5.2 + Snort 76 правил + CI CodeQL v4

- **Локальный Fortress XDR v4.5.2 (`fortress-xdr/`):** loopback-движок XDR (`127.0.0.1:18443`, 256-битный Bearer-токен) с 4 моделями ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), проверкой SHA-256 fail-closed, 400 правилами Sigma, ленивым YARA (TTL 120 с), **нативным читателем Sysmon `wevtapi.dll`**, **потоковым JA4 (`tshark`)**, детектором **DNS Bypass** (Sysmon 3 против 22 + кэш `Dnscache`), **Memscan RWX** HVCI, **временным графом** против ложных срабатываний и **LLM 8B по запросу** (`Foundation-Sec-8B` + Адвокат дьявола) с очисткой осиротевших процессов и **0 MiB VRAM в простое**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 локальных признаков (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), триаж (`ai-fortress-triage.ps1`) и мост к Fortress XDR с HMAC-приватностью по умолчанию.
- **Snort IDS расширен до 76 правил (`SID 1000001`–`1000133`):** +20 ASCII-правил, проверенных `snort -T` (обход DoH TCP/UDP/SNI, DNS-туннелирование, утечка `.onion`, C2 Cobalt Strike/Sliver/IRC, латеральное движение WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI и всплески NTP) с фильтрами `event_filter` в `threshold.append`.
- **Усиление ACL и отказоустойчивость:** очистка остаточных явных SID (`S-1-5-21-...`) в `Grant-Acl` и `Set-FortressPathAcl`, многоступенчатый Watchdog v3.1 и реактивная ротация в `doh-tor-bridge.js`.
- **Качество, CI и документация:** **174 теста** (`140` guard + `11` ИИ + `3` admin + `20` pytest XDR), CI 7/7 на Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, обновлённая документация на 12 языках, полная Wiki v3.0.0 и **28 RFC Issues (`#6`–`#33`)** в 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — комплексный аудит 3–4k: консолидированный релиз

- **Резюме**: релиз 2.3.0 объединяет фазы 3, 4 и 4b–4k комплексного аудита (более 12 коммитов) и выпускает исправления F-01..F-31: приватность fail-closed, права по областям, конкурентность с глобальными блокировками, усиленный Snort, DoH IPv6 в nftables, проверенное развёртывание и документация на 12 языках.
- **Исправленные ошибки (по группам)**: безопасность и приватность (без тихого fallback, проверка HTTP 2xx, очистка и изоляция SOCKS); failsafe и блокировки (fail-closed, глобальные mutex, отдельные watchdog и анализатор); ACL и развёртывание (строгая ACL, `$LASTEXITCODE`, `verify_snort.ps1` и `uninstall_fortress.ps1` копируются `install_fortress.ps1` и `setup-snort.ps1`); Snort (threshold, mutex, настроенные правила и ложное `2147946720`, игнорируемое только при работающем watcher); качество (CI, PSSA с 0 блокирующими правилами, i18n против заглушек и валидаторы).
- **Важные изменения поведения**: failsafe fail-closed по умолчанию (`FAILSAFE_ALLOW_FAILOPEN=1` для аварии); ACL `C:\Snort` по областям; блокировки `Global\` без `Users`; `nftables-fortress.sh` блокирует DoH IPv6 на 443 TCP/UDP; развёртывание копирует `verify_snort.ps1` и `uninstall_fortress.ps1`; PSScriptAnalyzer без блокирующих правил.
- **Примечания к обновлению**: хост сохраняет версию 2.2.10 файла `integrity-check.ps1` и развёрнутых скриптов; следующее развёртывание синхронизирует 2.3.0 и пересоздаст манифест. Новые файлы: `config/public_suffix_list.dat` и развёрнутый `verify_snort.ps1`. По-прежнему отложены: F-25 (дайджесты Docker), F-26 (неотъемлемые риски), F-36 (очистка) и 4k-mini-3 (4 мелких наблюдения).

## 2.2.10 - закрытие ревизии: Пароль панели, временный ACL и полный перевод

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` уже записывает фактический пароль (`$panelSecret`), очищает память и пишет только после верифицированного `icacls` Если ACL не удается, очистите файл и прекратите.
- **`snort-notify.ps1`**: `.curlcfg` ACL с фактическими SID (`S-1-5-32-544` вместо несуществующего `S-1-5-32-519`) создавали пустые, бронированные и проверенные `$LASTEXITCODE` перед написанием учетных данных `notify.env`.
- **`lint:ps`**: За исключением `.git`, `node_modules` и `dist` CI выравнивает парсей, BOM и PSSA с одним фильтром.
- **`test_fortress.ps1`**: Заключительная пауза с интерактивными исполнениями и параметром `-Pause`.
- **i18N настоящий** `check-i18n.py` блокирует резюме и требует паритета разделов, длины и версии. 12 семей полностью переведены на 12 языков, а Вики - на 12 языков.
- **Операция**: Hashes SHA-256 100% идентичны между re и `C:\Snort` (`.gitattributes`-set EOL CRLF) Отвергнутый и задокументированный `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 подписанный документированный против pin v1.0.0 Regrown манифест.

## 2.2.10 - полный аудит: Закрытая конфиденциальность, проверенный установщик и 12 языков

- **Snort уведомляет о неудаче - закрыто**С Tor Active нет молчаливого возврата к `https-direct` Только что `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`Возвращаясь к `--max-time 8`, Rotary Socks credential, 60's cooldown and `[WARN]` Всегда нарисован.
- **контролируемый** Установщик: SHA-256 установлен AdGuard Home v1.0.0, Tor 16.0.4 и GoodbyeDPI 0.2.2 Обязательное Authenticode из `AdGuardHome.exe`Смертельный сбой с кодом 1.
- Секреты **за пределами**: Электронные пароли файлов с эксклюзивными и уничтоженными ACL в `finally` Немедленная ограничительная ACL в `PANEL-CREDENCIALES.txt` и `.env`.
- **Неустойчивый**: фактический зонд UDP DNS с 6,5 секундами тайм-аута, повторными попытками и проверкой обслуживания / SOCKS перед открытием правил защиты от побега.
- **Snort объединяет**: 55 настроенных правил, NSSM и `snort-notify.log` log rotation, mutex watch dog / `Snort_Health`, `verify_snort.ps1` и `snort-manager.ps1` выровнены с `snort-fortress` v1.1.1.g.
- **Качество** CI с универсальной блокировкой BOM, PSSA, проверкой версий, ссылками и i18N 21 документальными семействами на 12 языках и обновленной Wiki.

## 2.2.9 - `test_fortress.ps1` поднимается и перестает давать ложные ошибки

- **Испытание автоподъемности `scripts/test_fortress.ps1`)**Если вы работаете без разрешения администратора, проверьте роль.`WindowsPrincipal.IsInRole`) и перезапустить в поднятое окно с ОАК (`Start-Process -Verb RunAs`, `-NoExit` Если ОАК отменяется, укажите использование `COMPROBAR.cmd` или PowerShell в качестве администратора. `C:\AdGuardHome`ACL спровоцировал «отклоненный доступ» и ложные неисправности при проверках 14, 16, 20, 21 и 23 (21 / 28), даже если оборудование было в порядке.
- **Проверьте 16 безопасных**: использовать `$env:FORTRESS_DIR` (по умолчанию `C:\AdGuardHome`) и `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`, чтобы избежать аборта по разрешению.
- **Audit и Changelog**: Найти H8 в `AUDITORIA.md`/`AUDITORIA.en.md` и задокументировать исправление в `CHANGELOG.md`/`CHANGELOG.en.md`.
- **Проверить**`test_fortress.ps1`**28 / 28**high, `integrity-check.ps1 -Verify`**49 без изменений** и многообразные и базовые копии, регенерированные с `integrity-check.ps1 -Create` CI и CodeQL зеленым цветом.

## 2.2.8 - Сильная юбка и полный менеджер

-  **55 местных правил `config/local.rules`, `extras/snort/local.rules`)** 23 новых правила `SID 1000090` – `1000112`) для SSH/RDP брутто-силы, ICMP-сканирования и паводка, удаленного доступа извне LAN, Telnet/FTP/SMB/RDP/VNC/SSDP в Интернет, бэкдор-порты/C2 (`1337, 4444, 4445, 6667, 31337`), большая эксфильтрация ICMP, пользовательские агенты (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) и скачать `.exe` / `.ps1` / `.bat` по HTTP.
- **: Менее фальшивый позитивный** `HOME_NET` включает в себя локальные многоадресные `224.0.0.0/4` и LAN SSDP / UPnP (`239.255.255.250:1900`) стоп-маркировки `1000100`. Новые фильтры `event_filter` для всех DII.
- **Менеджер Снорта`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**12 опций меню (статус, оповещения, правила и поиск по SID, конфигурация, проверка, сервис, ротация, ntfy уведомления, целостность, полный отчет, задачи и подробная помощь) и прямой режим `-Opcion N`.

## 2.2.7 Мониторинг снорта с помощью правил Rev 3

- **`verify_snort.ps1`**: Тестируйте RDP на `$LOCAL_IP:3389` в Loopback (`SID 1000040`), отправляйте `Host: wpad` для `SID 1000071` и проверяйте `SID 1000072` (`/wpad.dat` в `http_uri`).
- **Единые правила (`config/local.rules`, `extras/snort/local.rules`)**32 Правила Rev 3 в ASCII `$GATEWAY_IP` Вместо фиксированного маршрутизатора IP.

## 2.2.6 - DNS без сокращений при отказе Tor

- **не защищен фактическим DNS-зондом (`scripts/failsafe-dns.ps1`)**: AdGuard Home не только открывает порт 53, но и решает реальные имена (UDP 53 - `127.0.0.1`). Если ответили, но не решили (DoH/Tor Bridge), активировали аварийный режим с общедоступными DNS (`1.1.1.1`/`1.0.0.1`) и отключили антиутечку правил. Вернитесь в `127.0.0.1` и активируйте правила.
- **Watchdog перезапускает Tor, если его выход выходит из строя`scripts/watchdog.ps1`)**после 2 аудитов с последующим выходом Tor осенью (даже если порт 9050 остается открытым), сбросьте `tor` 5 минут ожидания между перезагрузками.

## 2.2.5 - Установка на шаг для начинающих

- **Один двойной клик `INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: кувшин с UAC выполняет 8 шагов, скачать AdGuard HomeTor Expert Bundy и другие GoodbyeDPI со своих официальных страниц, применить крепость, установить сервисы и проверить результат. Снорт необязательно и ей интересно в конце. Если промахнулась, покажите гида и не пропустите.
- **Автоматические компоненты и учетные данные (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: идемпотентная загрузка и извлечение компонентов (`-SoloLista`, `-Force`) и создание пользователем пароля панели `/control/install/configure`Без браузера.
- Пароль **за пределами журналов**: `instalar-todo.log` больше не содержит пароль панели. Остаются только `C:\AdGuardHome\PANEL-CREDENCIALES.txt` и `config\.env`.
- **`LEEME-PRIMERO.txt`** с 4 шагами установки и `scripts/instalar-snort-opcional.ps1` с `extras/snort/`.

## 2.2.4 - Snort 2.9.x Win64 IDS нативный для Windows 11

-  **Параметрическое развертывание и правила `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)** Пассивное обнаружение через физический NIC Npcap сосуществовать с `WinDivert` (GoodbyeDPI) с 27 правилами (`SID 1000001` – `1000081`) для контролируемых доменов, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS и WPAD.
- **Постоянство, уведомления и операции (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: Сервис NSSM `SnortIDS`, информация `ntfy` с шифром DPAPI с использованием Tor SOCKS5 с *-ограничением скорости* и дезинфицированием IP, ротация `alert.ids`, набор 1 клика и полная реверсия.

## 2.2.3 - AdGuard Home v1.0.0 проверенная и безопасная задача без ложного уведомления

- **Официальный бутстрап AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**автоматически загружать или обновлять `AdGuardHome.exe` то `v1.0.0` проверяя его официальный SHA-256 (с откатыванием и откатом) `--check-config` Без прикосновений `AdGuardHome.yaml` и `.env`) и обновить изображение Докера до `adguard/adguardhome:v1.0.0`.
- **Проверить 14`AdGuardHome_Fortress_Failsafe`)** Коррекция: Добавить `-AtStartup` + `-RepetitionDuration` триггер, пожары сначала запускаются во время установки и управляют `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) в `scripts/test_fortress.ps1` для достижения `28/28` При первой установке.

## 2.2.2 - Общая коррекция ошибок и Дорожная карта 5.0.0

- **Профиль `privacy` Неконфликтный брандмауэр**: Автоматическая настройка профиля в Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) и поддержка `--unbound-uid` в Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-reeling и `deny-any: yes` правила в Unbound, `NumEntryGuards 1` и `MaxCircuitDirtiness 600` в Tor и анти-DoH / WebRTC политики для**Brave** с Chrome / Edge / Firefox.
- **Sentinel AI и** Seer: `data/checked_domains.json` сохраняет хэши HMAC с 24-часовым TTL (с чистыми доменами), временным карантином (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), новыми `scripts/audit-filter-lists.ps1` и `decoy_dns.js` с `crypto.randomInt`.
- **Launchers и Docker**: Отклонен слепой поиск `PATH` контейнерами `.cmd` / `.vbs` с `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` и `adguard/adguardhome:v0.107.80`.
- **Документация и дорожная карта**Единый испанский `SECURITY.md`, `.gitattributes`GitHub's Wiki без каких-либо `ipnathlp.dll.disabled` новый [ROADMAP-5.0.0.md](ROADMAP-5.0.0.ru.md) Замена старых дорожных карт.

## 2.2.1 - Криптографическое покрытие, конфиденциальность DoH / Tor и цепочка поставок

- **Мост DoH / Тор.`scripts/doh-tor-bridge.js`)**Без `User-Agent` заголовок,
*EDNS0 прокладывает* в 128 байтовых блоках (`--padding-block`, RFC 8467)
RFC 1929 периодическая ротация (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- `ControlPort 9051` protected (`config/torrc.template`, `tor-bridges.ps1`)
`watchdog.ps1`: `CookieAuthentication 1` по умолчанию с поддержкой
Автоматический файл cookie / пароль с использованием `Get-FortressTorAuthCommand`.
-  Анти-обходная блокада DoQ/IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`
`uninstall_fortress.ps1`, `nftables-fortress.sh`: `853/UDP` и
`443` TCP / UDP непосредственно к известному публичному разрешению DoH.
- Секреты `.env` с DPAPI (`scripts/protect-env-secrets.ps1`) и Gemini
Tor (`scripts/ai_dns_guard.js`): Защита отдыха с `DPAPI:<base64>`
(`LocalMachine`) и `AI_USE_TOR=1` *Не удалось закрыть* Обсуждение Gemini API.
- **Целостность Authenticode (`scripts/integrity-check.ps1`) и цепочка поставок CI**:
SHA-256 расширен до критических двоичных файлов с проверкой
Authenticode, GitHub Actions, установленный неизменяемым SHA, **CodeQL** анализ,
**SLSA Provenance** atstation в выпусках и Mermaid validator в CI.
- **Люкс с 28** Проверки: добавляется проверка 28 (`ControlPort` аутентифицированные и
Правила `DOQ_853`/`DOH_IPs`.

## 2.2.0 Сеть и Tor-связь

- **Пуэнте-Тор помогает`scripts/tor-bridges.ps1`)**Чтение бутстрапа
`ControlPort 9051` (`-EnsureControl`) и `firstFailureAt` настойчивость
Применяя `snowflake` или `obfs4`, предварительно проверяя с помощью `tor.exe --verify-config`
Обновление `-Undo`.
- **Выход на пенсию по восходящей линии (`scripts/rotate-upstream.ps1`)** Проверено: Opt-in
(`UPSTREAM_ROTATION=1`, ежедневная задача `AdGuardHome_Fortress_UpstreamRotate`)
04: 00), DNSSEC (`AD`), строгие инварианты YAML, `--check-config`
Автоматический откат в порту 53.
- **Внешняя опция (`scripts/fortress-alerts.ps1`)**: `ntfy`Z
(`https://` или loopback) и Telegram (TLS 1.2+) только оборудование / уровень / код / час
UTC без запросов и данных охлаждения `ALERT_MIN_INTERVAL`.
- **AntiLinux`scripts/linux/nftables-fortress.sh`)** Утечка: стол
Крепость ` por UID numérico de Tor (`-tor-uid N `), `-dry-run ` y `-check'.
- **Suite с 27 чеками**: добавляет 24-27 проверок (`privacy`, оповещения о включении),
Мост/выход Tor и недрейф вращения.

## Пластинка 2.1.0 - электронная почта выходит из DNS-сервера

- **Почтовый канал:** удаляется `alert-email.ps1`, конфигурация
SMTP и `.eml` сообщения. Отдельное дело - почта. анализатор
Записывайте его предупреждения в `data/analyzer-events.jsonl` и `analyzer.log`.
- **Анализатор:** исчезнет с `-NoEmail`
Статус JSON остался прежним.
- **Suite:** остается на 23 чеках.

## Parch 2.0.6 - анализатор и частная почта

- Анализатор реального времени **: Задание** `AdGuardHome_Fortress_Analyzer`
Минутный статус `data/analyzer-state.json`, события `data/analyzer-events.jsonl`
Запись `analyzer.log`. Сервисы реформ, DNS, брандмауэр и Upstream Reboot
AdGuard после двух неисправностей оставляет след каждого ремонта.
- **Мост 5336:** требуется только в том случае, если об этом заявляет YAML. Профиль
В настоящее время с помощью Tor DNSPort `127.0.0.1:5350` сломанный мост больше не блокирует
Следопыт и проверьте 23.
- **Частная почта:** SMTP TLS с DPAPI и локальный `.eml` с ACL
Рядовой. `config/alert-email.json` вне Git без SMTP-сервера
Отправитель и получатель не имеют внешней доставки, только локальное сообщение. Я не знаю
Не включает в себя кредит или счет в пакете.
- **Suite: У** осталось 23 чека. 23 принимает 5350 или мост
Согласно установленной выше по течению.

## Пластина 2.0.5 - проверка и закрытие

Полный комплект вернулся в **23/23** на Windows 11. Сердцебиение было исправлено
и ACL Watchdog, доступ к манифесту, выдающиеся NetBIOS и тесты
Они могут давать ложноположительный результат. Все доказательства на
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.ru.md).

- Финал **DNS:** `127.0.0.1`. DHCP был протестирован с открытыми правилами защиты от побега.
Маршрутизатор `192.168.0.1` отклонил консультации. Неудачный `127.0.0.1`
Чтобы не сломать интернет.
- Сценарии **: Одноразовые патчи** были объединены в
`repair-system.ps1` `test-dhcp-mode.ps1` остается диагнозом
Автоматическое восстановление.
- **Тесты:** Suite Reforms выходит 1 с любым недостатком или предупреждением
ужесточение проверок внешних связей, выход Tor, активация Failsafe,
и явным.

## Самая важная вещь

- **собственный рекурсор Unbound)**: `privacy` Профиль, который позволяет
Корень с местным DNSSEC без Quad9 или Cloudflare. Третьи не видят закономерности
Консультация. Требуется загрузить официальный ZIP Unbound и проверить его
SHA256 Установщик не загружает двоичный файл со слепым лицом.
- **Мост DoH Тор**: AdGuard Home переговоры с `127.0.0.1:5336` мост
(`doh-tor-bridge.js`поднимается `127.0.0.1:9050` для Quad9 DoH. Реформа
Производство `http_proxy`, не покрывающее DNS-прокси. Без
Если мост опускается, DNS закрывается.
- **Переключаемые DNS-профили**: `tor` (по умолчанию), `speed`, `censorship` и
`privacy`. Блок `FORTRESS-UPSTREAM` переписывается спинкой,
`--check-config` и автоматическая проверка отката. Старый Ямл без
Маркеры мигрируют, сохраняя фильтры, пользователей и другие ключи.
- **Антиручная пластина**: Непрочитанный ACL, автоматическое восстановление
службы, сторожевая собака с повтором каждые 5 минут, охрана каждые 10 минут,
Входящие правила для панели / SOCKS / Control / DNSPort / Unbound и SHA256
С восстановлением сценария.
- **конфиденциальность браузера**: Firefox с однородным отпечатком пальца (временная зона)
UTC, язык в -US, изолированные файлы cookie и отключенный WebRTC Chrome / Edge без
сторонние файлы cookie и прямой WebRTC. Обратимый.
- **Укрепление локальных протоколов**: LLMNRNetBIOS о TCP/IP WPAD и
SMBv1 (сервер и клиент) отключен с обратимым статусом и `-Undo`.
Закройте название "отравление" и NTLM обратно в локальную сеть.
- **Release 2.0.2 Надежный** `workflow_dispatch` требует существующего тега
точный контроль, отклоняет филиалы, вычисляет название и проверяет, что ZIP
Содержит все версии файлов. Работа CI повторяет это сравнение
При каждом толчке.
- **Люкс с 23** Проверки: включает мост и отсутствие
AdGuard DNS прямые соединения.

## установка

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Активный профиль (необязательно, рекомендуется, если приоритетом является конфиденциальность):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Чтобы вернуться к профилю DoH от Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Обновление с 2.0.4 / 2.0.2 / 2.0.3

1. Копировать `config/.env` (не проиграть).
2. выполняется установщиком; В настоящее время существует `AdGuardHome.yaml`, но `-Force`.
3. Добавьте `DNS_PROFILE=tor` в свой `.env` (или дайте профилю написать). The
Установщик перемещает блок DNS и автоматически регистрирует мост.
4. Запуск `scripts\protect-fortress.ps1` для применения ACL, Guardian и
Манифест целостности.
5. Перезагрузить и проверить с 23-балльной люкс.
6. Если вы обновляетесь с 2.0.2 или 2.0.3, запустите
`scripts\harden-network-protocols.ps1` и `scripts\repair-system.ps1`
(Установщик в настоящее время копирует и применяет закалку).
7. Перезагрузка для завершения NetBIOS / SMBv1 Rerun Suite
Выход 0 с 23/23.

## Проверка пакета

ZIP генерируется вместе с `git archive` Рабочий процесс сравнивается с
`git ls-tree -r --name-only <tag>`: Если файл отсутствует или остается, выпустите
Провал. Проверьте его целостность:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## История упаковки

- **2.0.6** - Отзыв частной почты из анализатора проектов DNS и Suite
Никаких функциональных изменений.
- **2.0.5** - анализатор в реальном времени, SMTP/DPAPI частная почта с `.eml`
местный, опциональный 5336 мост и 23 чек адаптированы к 5350 выше по течению.
- **2.0.4** - полная проверка 23/23, ACL/Heartbeat, многообразие, NetBIOS
Строгие тесты Выход на пенсию. DNS финальный `127.0.0.1` одобрен после
Убедитесь, что маршрутизатор отклоняет DHCP-DNS.
- **2.0.3** - исправление безопасности локальных протоколов (LLMNR, NetBIOS, WPAD)
SMBv1 и DoH / Tor Bridge закроют утечку DNS-прокси
Проверка номеров 22 и 23.
- **2.0.2** - инструкция по выпуску, подтвержденная тегом, вычисленным телом, ZIP сравнивается
с вставленным деревом и закрытым долгом 2.0.1 (кроме расчистки `v2.0.0`),
Требуется разрешение на хранение.
- **2.0.1** - 2.0.0 ZIP был неполным (50 из 62 файлов)
Рабочий процесс копировал папки с ручным списком. Используйте `git archive`.
- **2.0.0** - первый релиз с профилями Failsecure, `AI_MODE` и Docker.
