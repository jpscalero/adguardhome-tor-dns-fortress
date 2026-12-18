# Fortress DNS — примечания к выпуску

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Этот файл формирует тело релиза (`body_path` в
> `.github/workflows/release.yml`). Он хранится **без номера версии**:
> рабочий процесс вычисляет `# Fortress DNS <tag>` и добавляет его в начало, поэтому новый релиз
> никогда не наследует предыдущий номер.

Базовая версия `2.2.2` плюс патч **`2.2.3`**: нативная интеграция пассивной **Snort 2.9.x Win64 IDS** (`scripts/setup-snort.ps1`, 27 правил в `config/local.rules`, наблюдатель push-уведомлений с DPAPI/Tor `snort-notify.ps1`, ротация журналов `snort-logrotate.ps1`, мониторинг `watchdog.ps1`, проверка в 1 клик `COMPROBAR_SNORT.cmd` и откат `revert_snort.ps1`).

## 2.2.3 — Нативная Snort 2.9.x Win64 IDS в Windows 11

- **Автоматическая настройка и параметризованные правила (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: пассивный захват на физическом LAN-адаптере через Npcap, сосуществующий с `WinDivert` (GoodbyeDPI), с 27 правилами (`SID 1000001`–`1000081`), охватывающими отслеживаемые домены, ICMP, сканирования Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, утечки DNS/DoT, mDNS/LLMNR/NBT-NS и WPAD.
- **Устойчивость, оповещения и эксплуатация (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: служба NSSM `SnortIDS`, зашифрованные через DPAPI push-уведомления `ntfy`, маршрутизируемые через Tor SOCKS5 с ограничением частоты и обезличиванием IP, автоматическая ротация `alert.ids`, проверка в 1 клик и чистый откат.

## 2.2.2 — Проверенный AdGuard Home v1.0.0 и чистая проверка Failsafe

- **Официальная загрузка AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: автоматически устанавливает или обновляет `AdGuardHome.exe` до `v1.0.0` с проверкой SHA-256, валидацией `--check-config` и откатом без изменения `AdGuardHome.yaml` или `.env`, а также обновляет образ Docker до `adguard/adguardhome:v1.0.0`.
- **Исправление проверки 14 запланированной задачи Failsafe**: регистрирует `-AtStartup` + `-RepetitionDuration`, запускает `AdGuardHome_Fortress_Failsafe` при установке и обрабатывает код `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) в `scripts/test_fortress.ps1`, чтобы свежие установки проходили `28/28`.

## 2.2.1 — Комплексное исправление ошибок и дорожная карта 5.0.0

- **Рабочий профиль `privacy` / Unbound**: автоматическая координация брандмауэра по профилям в скриптах Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) и поддержка `--unbound-uid` в Linux (`nftables-fortress.sh`).
- **Усиление защиты AdGuard / Unbound / Tor / Brave**: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, защита от ребиндинга Unbound `private-address:` + `deny-any: yes`, настройки Tor `NumEntryGuards 1` + `MaxCircuitDirtiness 600` и корпоративные политики DoH/WebRTC для **Brave**.
- **ИИ-страж и ложный трафик**: `checked_domains.json` только с HMAC и TTL 24 ч (нулевая история доменов в открытом виде), карантин с истечением срока действия (`ai_quarantine.json`, `--list-blocked`, `--unblock`), `scripts/audit-filter-lists.ps1` и тайминги decoy на основе `crypto.randomInt`.
- **Загрузчики и Docker**: удалён небезопасный откат к голому `PATH` из лаунчеров `.cmd`/`.vbs`; Docker запускается от `USER tor` с `cap_drop: ALL`, `read_only`, `no-new-privileges` и зафиксированным образом `adguard/adguardhome:v0.107.80`.
- **Документация и дорожная карта**: `SECURITY.md` полностью на испанском языке, `.gitattributes`, очищенная GitHub Wiki без `ipnathlp.dll.disabled` и новый файл [ROADMAP-5.0.0.en.md](ROADMAP-5.0.0.ru.md), заменяющий устаревшие файлы дорожной карты.

## 2.2.0 — Криптографическое усиление, приватность DoH/Tor и цепочка поставок

- **Мост DoH/Tor (`scripts/doh-tor-bridge.js`)**: удаляет статический `User-Agent`,
  добавляет 128-байтное заполнение RFC 8467 EDNS0 Padding (`--padding-block`) и ротирует учётные данные RFC 1929
  (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **Защищённый `ControlPort 9051` (`config/torrc.template`, `tor-bridges.ps1`,
  `watchdog.ps1`)**: по умолчанию включён `CookieAuthentication 1` с автоматической
  аутентификацией по cookie/паролю через `Get-FortressTorAuthCommand`.
- **Блокировка обхода через DoQ / IP-адреса DoH (`install_fortress.ps1`,
  `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
  `uninstall_fortress.ps1`, `nftables-fortress.sh`)**: блокирует `853/UDP` и
  прямой трафик TCP/UDP `443` к известным IP-адресам публичных DoH-резолверов.
- **Секреты `.env` в DPAPI (`scripts/protect-env-secrets.ps1`) и маршрутизация ИИ через Tor
  (`scripts/ai_dns_guard.js`)**: защита при хранении через `DPAPI:<base64>`
  (`LocalMachine`) и туннелирование запросов к Gemini API через Tor в режиме fail-closed (`AI_USE_TOR=1`).
- **Целостность Authenticode (`scripts/integrity-check.ps1`) и цепочка поставок CI**:
  проверки SHA-256 + Authenticode для критических исполняемых файлов, GitHub Actions с привязкой к SHA,
  анализ JS с помощью **CodeQL**, аттестации релиза **SLSA Provenance** и
  валидация Mermaid в CI.
- **Набор из 28 проверок**: добавляет проверку 28 (аутентификация `ControlPort` и правила `DOQ_853` / `DOH_IPs`).

## 2.1.0 — Усиление защиты сети и Tor

- **Ассистированные мосты Tor (`scripts/tor-bridges.ps1`)**: инспекция начальной загрузки через
  `ControlPort 9051` (`-EnsureControl`) и сохранение `firstFailureAt`;
  применяет `snowflake` или `obfs4` только после `tor.exe --verify-config` с
  откатом `-Undo`.
- **Верифицированная ротация вышестоящих серверов (`scripts/rotate-upstream.ps1`)**: включается явно
  (`UPSTREAM_ROTATION=1`, ежедневная задача `AdGuardHome_Fortress_UpstreamRotate` в
  04:00), проверка DNSSEC (`AD`), строгие инварианты YAML, `--check-config` и
  автоматический откат при сбое порта 53.
- **Внешние оповещения по выбору (`scripts/fortress-alerts.ps1`)**: `ntfy` (`https://`
  или loopback) и Telegram (TLS 1.2+), отправка только хоста/уровня/кода/времени UTC,
  без данных о запросах и с ограничением частоты `ALERT_MIN_INTERVAL`.
- **Защита от утечек в Linux (`scripts/linux/nftables-fortress.sh`)**: изолированная таблица `inet
  fortress`, использующая числовой UID Tor (`--tor-uid N`), `--dry-run` и
  `--check`.
- **Набор из 27 проверок**: добавляет проверки 24–27 (`privacy`, оповещения по выбору, мосты/выходные узлы
  Tor и ротация без дрейфа конфигурации).

## Патч 2.0.6 — электронная почта уходит с DNS-сервера

- **Канал электронной почты удалён:** `alert-email.ps1`, конфигурация SMTP и сообщения
  `.eml` удалены. Почта — отдельная задача; анализатор записывает
  свои оповещения в `data/analyzer-events.jsonl` и `analyzer.log`.
- **Анализатор:** флаг `-NoEmail` исчезает; проверки, исправления и состояние JSON остаются
  прежними.
- **Набор тестов:** по-прежнему 23 проверки.

## Патч 2.0.5 — анализатор и приватная почта

- **Анализатор в реальном времени:** задача `AdGuardHome_Fortress_Analyzer` каждую минуту; состояние
  `data/analyzer-state.json`, события `data/analyzer-events.jsonl` и журнал
  `analyzer.log`. Он исправляет службы, DNS, брандмауэр и upstream; перезапускает
  AdGuard после двух сбоев и оставляет след каждого исправления.
- **Опциональный мост 5336:** требуется только в случае, если его объявляет YAML. Текущий
  профиль использует Tor DNSPort `127.0.0.1:5350`; сломанный устаревший мост больше не
  блокирует watchdog и проверку 23.
- **Приватная почта:** SMTP TLS с паролем DPAPI и локальным `.eml` с
  приватным ACL. `config/alert-email.json` исключён из Git; без SMTP-сервера,
  отправителя и получателя внешней доставки нет, создаётся только локальное сообщение. Никакие
  учётные данные или аккаунты в пакет не включены.
- **Набор тестов:** по-прежнему 23 проверки; проверка 23 принимает 5350 или мост в зависимости от
  настроенного upstream.

## Патч 2.0.4 — проверка и закрытие

Полный набор проверок вернулся к **23/23** на Windows 11. Пульс и
ACL watchdog, доступ к манифесту, отложенный пункт NetBIOS и тесты, способные давать
ложные срабатывания, были исправлены. Все доказательства находятся в
[`docs/VERIFICACION-2026-11-28.en.md`](VERIFICACION-2026-11-28.ru.md).

- **Итоговый DNS:** `127.0.0.1`. DHCP тестировался при открытых правилах защиты от утечек, и
  маршрутизатор `192.168.0.1` отклонял запросы; failsafe сохраняет `127.0.0.1`, чтобы
  не нарушать доступ в интернет.
- **Скрипты:** разовые патчи были объединены в `repair-system.ps1`;
  `test-dhcp-mode.ps1` остаётся как диагностический инструмент с автоматическим восстановлением.
- **Тесты:** набор возвращает код выхода 1 при любом сбое или предупреждении; проверки на
  внешние привязки, выход через Tor, активный failsafe, хеш и манифест были усилены.

## Основные возможности

- **Собственный рекурсивный резолвер (Unbound)**: профиль `privacy`, разрешающий имена от
  корневых серверов с локальной проверкой DNSSEC, без Quad9 и Cloudflare. Никакая третья сторона не видит
  паттерн запросов. Требует загрузки официального ZIP-архива Unbound и проверки
  его SHA256; установщик не загружает исполняемые файлы вслепую.
- **Мост DoH/Tor**: AdGuard Home обращается к `127.0.0.1:5336`; мост
  (`doh-tor-bridge.js`) выходит через `127.0.0.1:9050` к Quad9 DoH. Это устраняет
  утечку, вызываемую `http_proxy`, который не охватывает DNS-запросы dnsproxy. Прямого
  резервного переключения нет; при падении моста DNS прекращает работу (fail-closed).
- **Переключаемые DNS-профили**: `tor` (по умолчанию), `speed`, `censorship` и
  `privacy`. Блок `FORTRESS-UPSTREAM` перезаписывается с созданием резервной копии,
  валидацией `--check-config` и автоматическим откатом. Старые YAML-файлы без
  маркеров мигрируют с сохранением фильтров, пользователей и остальных ключей.
- **Слой защиты от вмешательства**: ACL только для чтения, автоматическое восстановление службы, watchdog
  с повтором каждые 5 минут, guard каждые 10 минут, правила входящего трафика для
  панели/SOCKS/control/DNSPort/Unbound и манифест SHA256 с восстановлением
  скриптов.
- **Приватность браузера**: Firefox с единообразным цифровым отпечатком (часовой пояс UTC, локаль en-US),
  изолированными cookie и отключённым WebRTC; Chrome/Edge без сторонних
  cookie и прямого WebRTC. Обратимо.
- **Усиленные локальные протоколы**: LLMNR, NetBIOS поверх TCP/IP, WPAD и SMBv1 (сервер
  и клиент) отключены, с обратимым состоянием и `-Undo`. Это закрывает подмену
  имён и NTLM-ретрансляцию в локальной сети.
- **Надёжный релиз 2.0.2**: `workflow_dispatch` требует существующий тег, переключается
  ровно на этот тег, отклоняет ветки, вычисляет заголовок и проверяет, что
  ZIP содержит каждый версионированный файл. Задача CI повторяет это сравнение при каждом
  push.
- **Набор из 23 проверок**: включает мост и отсутствие прямых DNS-соединений
  от AdGuard.

## Установка

```powershell
# From an administrator PowerShell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Рекурсивный профиль (опционально, рекомендуется, если приватность является вашим приоритетом):

```powershell
# 1. Download the official Unbound ZIP for Windows and compute its hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Deploy the resolver (loopback only, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Enable the profile and restart AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Чтобы вернуться к профилю DoH поверх Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Обновление с 2.0.1 / 2.0.2 / 2.0.3

1. Скопируйте `config/.env` (не потеряйте его).
2. Запустите установщик; он сохраняет существующий `AdGuardHome.yaml`, если не указан `-Force`.
3. Добавьте `DNS_PROFILE=tor` в ваш `.env` (или позвольте профилю записать его).
   Установщик автоматически мигрирует блок DNS и регистрирует мост.
4. Запустите `scripts\protect-fortress.ps1`, чтобы применить ACL, guard и манифест
   целостности.
5. Перезагрузитесь и проверьте систему набором из 23 пунктов.
6. Если вы обновляетесь с 2.0.2 или 2.0.3, запустите
   `scripts\harden-network-protocols.ps1` и `scripts\repair-system.ps1`
   (установщик уже копирует и применяет усиление защиты).
7. Перезагрузитесь для завершения настройки NetBIOS/SMBv1; снова запустите набор проверок и убедитесь в коде выхода 0 с
   результатом 23/23.

## Проверка пакета

ZIP-архив генерируется с помощью `git archive`, и рабочий процесс сравнивает его с
`git ls-tree -r --name-only <tag>`: если файл отсутствует или является лишним, выпуск
завершается ошибкой. Проверьте его целостность:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## История пакетирования

- **2.0.6** — приватная электронная почта удалена из DNS-проекта; анализатор и набор
  23/23 без функциональных изменений.
- **2.0.5** — анализатор в реальном времени, приватная почта SMTP/DPAPI с локальным `.eml`,
  опциональный мост 5336 и проверка 23, адаптированная к upstream 5350.
- **2.0.4** — полная проверка 23/23, ACL/heartbeat, манифест, NetBIOS и
  строгие тесты; объединённое восстановление. Итоговый DNS `127.0.0.1` утверждён после
  подтверждения, что маршрутизатор отклоняет DHCP-DNS.
- **2.0.3** — патч безопасности для локальных протоколов (LLMNR, NetBIOS, WPAD и
  SMBv1) и мост DoH/Tor для закрытия утечки DNS из dnsproxy, с проверками
  22 и 23 в наборе тестов.
- **2.0.2** — ручной релиз с валидацией по тегу, вычисляемым телом релиза, ZIP-архивом, сверенным с
  версионированным деревом, и закрытым долгом 2.0.1 (кроме удаления `v2.0.0`, которое
  требует прав доступа к репозиторию).
- **2.0.1** — ZIP-архив 2.0.0 вышел неполным (50 из 62 файлов), потому что
  рабочий процесс копировал папки из ручного списка. Теперь он использует `git archive`.
- **2.0.0** — первый релиз с failsafe, `AI_MODE` и профилем Docker.

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
