# Устранение неполадок

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Нет интернета после установки

1. Проверьте, отвечает ли AdGuard:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Запустите механизм аварийного восстановления (failsafe) с трассировкой:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Если в журнале указано `EMERGENCY MODE`, DNS уже переключён на `1.1.1.1`, а правила защиты от утечек отключены: сеть снова работает. Проверьте, почему не запускается AdGuard (`AdGuardHome.log`).

## «Порт 53 занят» (`Port 53 in use`) или AdGuard не запускается

Служба `SharedAccess` (ICS) перехватывает этот порт. Установщик отключает её; если что-то снова включило её (обновление системы, мобильный хот-спот), запустите повторно:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Предупреждение: при отключённой службе `SharedAccess` **мобильный хот-спот Windows не работает**. Раздача интернета по USB (USB-модем) работает.

## DNS работает, но домены `.onion` не открываются

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Если конечной точки нет, в файле `torrc` отсутствует параметр `DNSPort`. Скопируйте `config/torrc.template` и перезапустите Tor.

## Tor подключается, но задержка очень высокая

Это ожидаемое поведение: каждый «холодный» запрос проходит через три узла. Убедитесь, что кэш AdGuard включён, а значение `MaxCircuitDirtiness` не слишком мало (рекомендуемое значение — 1800 с). Если интернет-провайдер ограничивает Tor, включите мосты в `torrc`.

## Страж (sentinel) не запускается или перезапускается в цикле

Watchdog больше не перезапускает его при отсутствии учётных данных. Проверьте журнал:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Типичные причины:

| Симптом в журнале | Причина | Решение |
|---|---|---|
| `missing ADGUARD_PASSWORD` | Файл `.env` отсутствует или пуст | Создайте `config/.env` из `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Отсутствует ключ | Укажите ключ или задайте `AI_MODE=off` |
| `No launcher` в `watchdog.log` | Файлы `.cmd` не были скопированы | Запустите установщик повторно |

## Накопилось много процессов `wscript.exe`

Это была ошибка версии 1.0.0: watchdog запускал новый лаунчер каждые 30 с, не проверяя, выполняется ли уже предыдущий. В версии 2.0.0 это устранено за счёт обнаружения уже запущенного лаунчера и 5-минутного периода ожидания (cooldown). Чтобы очистить оставшиеся процессы:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome или Edge игнорируют фильтрацию

У них есть собственный DoH. Примените политику и проверьте её в `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## Набор тестов выдаёт WARNING на проверке приманки (decoy)

Если процесс-приманка (decoy) был запущен от имени `SYSTEM`, его командная строка не читается без прав администратора. Это **предупреждение**, а не реальный сбой: запустите набор тестов от имени администратора.

## Я хочу всё отменить

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Конфигурация, журналы и резервные копии сохраняются, если не добавить флаг `-RemoveData`.

## Watchdog не обновляет heartbeat (тест 13)

Если файл `watchdog.heartbeat` не обновлялся часами или днями, проверьте задачу и её учётную запись:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard выполняет проверку `permcheck`, которая может удалить `SYSTEM` из ACL каталога. Поэтому watchdog должен запускаться от учётной записи администратора в режиме S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Если файл невозможно прочитать или записать, восстановите его ACL из консоли с правами администратора:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Не регистрируйте watchdog повторно от имени `SYSTEM`: ACL может снова удалить его при следующем запуске AdGuard.

## Wi-Fi или IPv6 всё ещё используют роутер

Если на интерфейсе сохраняется `192.168.0.1` или IPv6 DNS `fec0:...`, проблема не в AdGuard, а в настройках сетевого адаптера. Проверьте все интерфейсы, включая виртуальные и отключённые:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

В консоли **с правами администратора** повторно примените failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Правильное состояние — `127.0.0.1` для IPv4 на каждом не-loopback интерфейсе с IP-адресом. Если стек IPv6 включён, добавьте `::1`, и проверка 17 выполнит реальный IPv6-запрос. Если он отключён политикой (`DisabledComponents=255`), IPv6-адреса для настройки нет, и набор тестов принимает IPv4 как завершённое состояние.
Подробности: [docs/DNS-ALL-INTERFACES-2026-11-28.en.md](DNS-ALL-INTERFACES-2026-11-28.ru.md).

## DNS сам возвращается на `127.0.0.1`

Это ожидаемое поведение механизма аварийного восстановления `AdGuardHome_DNS_Failsafe`: если AdGuard отвечает, он устанавливает `127.0.0.1`, чтобы система никогда не оставалась без DNS. Это не утечка и не сбой теста 17.

Правила `AdGuard_Block_Outbound_DNS_UDP` и `AdGuard_Block_Outbound_DNS_TCP` блокируют порт 53 для **любой** программы (`Program=Any`), включая роутер. Поэтому DHCP (`192.168.0.1`) не разрешает имена; единственное работоспособное состояние — `127.0.0.1`. Проверить можно так:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Скрипт `test-dhcp-mode.ps1` предназначен для диагностики: он временно отключает правила порта 53 для DNS, измеряет работу DHCP и **восстанавливает только** `127.0.0.1`, правила и задачи. Не используйте его в качестве постоянной конфигурации. Чтобы задать DNS преднамеренно, используйте:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

В этой сети роутер отклоняет DNS-запросы даже при отключённых правилах, поэтому DHCP не выполняет разрешение имён. Не открывайте порт 53 в надежде исправить это.

## NetBIOS всё ещё в состоянии 1/2 после усиления защиты (hardening)

В реестре уже установлено `NetbiosOptions=2`, однако адаптер может сохранять предыдущее состояние до перезагрузки. Запустите `harden-network-protocols.ps1` и перезагрузите Windows; повторно запускать процедуру усиления защиты не требуется.

## Отказано в доступе к `fortress.manifest.json` (тест 21)

Манифест не содержит секретов и должен быть доступен для чтения без повышения прав. В консоли с правами администратора выполните:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Перегенерируйте манифест после изменения скриптов; в противном случае тест 21 также завершится с ошибкой из-за устаревшего хеша.

## Tor заблокирован: мосты (`tor-bridges.ps1`)

Если начальная загрузка (bootstrap) Tor зависает или проверки выходных узлов постоянно завершаются сбоем:

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Уведомления не приходят (`fortress-alerts.ps1`)

1. Проверьте текущее состояние (токены остаются скрытыми):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Убедитесь, что в `config\.env` задано `ALERTS_ENABLED=1`.
3. `NTFY_URL` принимает только адреса `https://` или `http://127.0.0.1` / `http://localhost` (внешние обычные HTTP URL отклоняются, чтобы метаданные хоста никогда не передавались в открытом виде).
4. Если уведомление было пропущено со статусом `rate-limited`, значит ещё не истёк интервал `ALERT_MIN_INTERVAL` (по умолчанию 300 с на код).

## Ротация откатилась назад (`rotate-upstream.ps1`)

Если `rotate-upstream.ps1` выполняет откат (`rolledBack=true` в `data\upstream-rotation.state.json`), резервная копия `.bak-rotation-*` была автоматически восстановлена, так как проверка `--check-config`, инвариант YAML или постпереключенческая проверка `127.0.0.1:53` завершились неудачей. Проверьте кандидатов и выполните пробный запуск без записи:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Легитимный сайт показывает `ERR_ADDRESS_INVALID` (например, `netflix.com`)

Snort работает в пассивном режиме IDS и **не** сбрасывает трафик. Если браузер отображает `ERR_ADDRESS_INVALID`, AdGuard Home возвращает `0.0.0.0`, поскольку этот сервис включён в `filtering.blocked_services.ids` или сработало правило блокировки в `C:\AdGuardHome\AdGuardHome.yaml`.

1. Проверьте причину блокировки в веб-панели (`http://127.0.0.1:3000` -> *Фильтры -> Заблокированные сервисы* или *Журнал запросов*).
2. При необходимости разблокируйте сервис, очистите кэш DNS Windows (`Clear-DnsClientCache`) и выполните принудительное обновление страницы (`Ctrl+F5`).

## `snort.exe -V` или `SnortIDS` завершаются с ошибкой из-за 32-битных DLL или `Npcap`

Официальный установщик Snort 2.9.20 Win64 устанавливает 32-битные DLL WinPcap (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) в `C:\Snort\bin\`. Запустите `scripts\setup-snort.ps1` (или переместите их в `C:\Snort\bin\legacy-x86-winpcap-bak\` и добавьте `C:\Windows\System32\Npcap` в начало системной переменной `PATH`), не затрагивая `WinDivert`.

Чтобы проверить весь стек IDS + Fortress в 1 клик, дважды щёлкните по `COMPROBAR_SNORT.cmd` (или выполните `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Использование The Fortress в университетах, на работе и с VPN

Подключение хоста **The Fortress** к сети организации (университетский кампус, *eduroam*, больница, корпоративный офис) или совместное использование с **VPN** (корпоративным или коммерческим) создаёт специфические взаимодействия между локальными правилами Windows Filtering Platform (WFP), туннелями Tor/`WinDivert` и виртуальными сетевыми адаптерами. Ниже приведён точный поуровневый разбор причин пропадания интернета в таких средах.

```mermaid
flowchart TD
    Net["🏫 Университетская / корпоративная сеть или VPN"] --> Gate{"Портал авторизации (captive portal) или блокировка Tor/53?"}
    Gate -->|"Captive portal / Нет интернета до входа"| Fail1["⚠️ Failsafe видит 127.0.0.1:53 TCP активным<br/>НЕ переходит в EMERGENCY; брандмауэр блокирует :53 DHCP"]
    Gate -->|"Межсетевой экран NGFW блокирует Tor или UDP :53"| Fail2["⚠️ Tor 9050 или Unbound 5335 заблокированы<br/>Мост 5336 возвращает SERVFAIL"]
    Gate -->|"Активен Split-DNS VPN или Kill-Switch"| Fail3["⚠️ failsafe/analyzer навязывают 127.0.0.1 на VPN NIC<br/>Блокировка :53/NRPT ломает интрасеть или Kill-Switch"]
    Gate -->|"Фильтр HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 блокирует узел VPN или WinDivert<br/>фрагментирует VPN-пакеты с низким MTU"]
```

### Сценарий 1: Пропадание интернета в университете или организации при использовании только Fortress DNS

Даже когда **никакой VPN** ещё не активен, доступ в интернет в кампусном Wi-Fi или проводной сети может пропасть по пяти конкретным техническим причинам:

1. **Замкнутая взаимоблокировка портала авторизации (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` проверяет работоспособность AdGuard через TCP-подключение к сокету `127.0.0.1:53` (`Test-AdGuard53`), а не путём разрешения внешних доменов (намеренно, чтобы избежать ложных срабатываний при задержке одного из upstream-серверов).
   - Поскольку `AdGuardHome.exe` локально остаётся запущенным, failsafe **НЕ переходит в `EMERGENCY MODE`**: он сохраняет `127.0.0.1` на Wi-Fi-адаптере и оставляет включёнными правила `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - Шлюз кампуса перехватывает или требует свой внутренний DHCP DNS (`10.x.x.x` / `172.16.x.x`) для разрешения адреса страницы входа, прежде чем разрешить исходящий трафик. Тем временем Tor (`9050`) не может выполнить bootstrap -> `doh-tor-bridge.js` (`5336`) возвращает `SERVFAIL`, а Windows не может разрешить имя портала по обычному UDP `:53`, поскольку брандмауэр его блокирует.
2. **Брандмауэр кампуса блокирует прямые узлы Tor или публичные IP-адреса DoH**:
   - Корпоративные/университетские NGFW/IPS часто блокируют порты каталогов/OR Tor (`9001`, `9030`, TLS-отпечатки Tor) и известные IP-адреса DoH.
   - Симптом: Windows показывает ограниченное подключение или *Без доступа к интернету*; `127.0.0.1:53` отвечает локально, но некэшированные запросы истекают по таймауту (`upstream_timeout: 5s` в `AdGuardHome.yaml` срабатывает даже раньше 12-секундного таймаута `doh-tor-bridge.js`).
   - Исправление: включите **мосты Tor (`snowflake` или `obfs4`)** через `scripts\tor-bridges.ps1` и переключитесь на профиль **`censorship`** (`upstream_timeout: 10s`).
3. **Инспектирование TLS в организации (MITM-прокси) или обязательный WPAD/PAC-прокси**:
   - `doh-tor-bridge.js` строго проверяет TLS-сертификат для `dns.quad9.net` / `cloudflare-dns.com` на фиксированных IP-адресах через SOCKS5. Если кампус принудительно подставляет HTTPS MITM-прокси до выхода наружу, строгая проверка TLS закрывает соединение с ошибкой (fail-closed), пока мосты Tor не обойдут прокси.
   - Кроме того, `scripts/harden-network-protocols.ps1` устанавливает `AutoDetect = 0` и `DisableWpad = 1`: если в организации требуется автоопределение WPAD/PAC для доступа в веб, браузеры будут зависать даже при работающем DNS.
4. **Использование профиля `privacy` (рекурсивный Unbound `:5335`)**:
   - Профиль `privacy` отправляет прямые незашифрованные запросы `53/UDP` от Unbound к корневым, TLD и авторитативным серверам имён. Практически все кампусные и публичные сети блокируют прямой исходящий трафик `53/UDP` мимо собственных DHCP DNS-резолверов, что приводит к мгновенному полному `SERVFAIL` до возврата на профиль `tor`.
5. **Конфликт `GoodbyeDPI` (`WinDivert64.sys`) с 802.1X NAC или строгими промежуточными узлами (middlebox)**:
   - Сети с агентами NAC или DPI-шлюзами, отклоняющими разделённый TCP `ClientHello` / манипуляции с TTL, могут тихо сбрасывать HTTPS-соединения (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) сразу после успешного разрешения DNS.

### Сценарий 2: Пропадание интернета при совместном использовании VPN + The Fortress DNS

Включение **VPN** (корпоративного, такого как *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard*, или коммерческого, такого как *Mullvad*, *ProtonVPN*, *Tailscale*) поверх **The Fortress** может запустить **семь конфликтующих механизмов сбоя**, обрывающих как интрасеть организации, так и публичный интернет:

1. **Виртуальный VPN-адаптер перезаписывается обратно на `127.0.0.1` скриптами `failsafe-dns.ps1` и `fortress-analyzer.ps1`**:
   - И `Get-TargetAdapters` (`failsafe-dns.ps1`), и `Get-FortressAdapters` (`fortress-analyzer.ps1`) выбирают все адаптеры (`Get-NetAdapter -IncludeHidden`), у которых есть IP-адрес и имя которых не соответствует `*Loopback*`, что **захватывает каждый виртуальный VPN-интерфейс** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Каждые `1–2 минуты` они перезаписывают DNS VPN-адаптера обратно на `127.0.0.1` (`::1`) и повторно включают `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Нарушение работы Split-DNS, интрасети кампуса и Windows NRPT**:
   - Университетские и корпоративные VPN передают внутренние DNS-серверы (`10.x.x.x` / `172.16.x.x`) и правила Windows **NRPT** (*Name Resolution Policy Table*) для внутренних суффиксов (`*.uni.local`, кампусные порталы).
   - Как только на VPN-адаптере принудительно выставляется `127.0.0.1`, AdGuard пересылает эти внутренние имена через Tor в Quad9/Cloudflare (`NXDOMAIN`). Если же Windows маршрутизирует их через NRPT напрямую на порт `53/UDP/TCP` VPN-сервера, правила `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) тихо отбрасывают пакеты. Многие VPN-клиенты обнаруживают сбой DNS или вмешательство в политики и **разрывают туннель или блокируют весь трафик**.
3. **Прямой конфликт с правилами Kill-Switch / WFP коммерческих Full-Tunnel VPN**:
   - Антиутечные правила коммерческих VPN часто блокируют локальный loopback-DNS `127.0.0.1:53` или пакеты вне туннеля, тогда как WFP-правила Fortress (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) блокируют DNS-серверы самого VPN-провайдера. Оба брандмауэра блокируют DNS друг друга (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Блокировка конечной точки VPN фильтром `HaGeZi filter_52`**:
   - `config/AdGuardHome.template.yaml` по умолчанию включает **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)**. Когда VPN-клиент разрешает имя своего шлюза (`vpn.university.edu` или коммерческих узлов) через AdGuard Home, этот список может вернуть `0.0.0.0` / `NXDOMAIN` и заблокировать подключение или переподключение туннеля.
5. **Перестроение цепочек Tor-over-VPN и несовпадение таймаутов (`5s` против `12s`)**:
   - Переключение VPN изменяет маршрут по умолчанию в Windows, в то время как `tor.exe` (`9050`) удерживает сокеты, привязанные к предыдущему каналу -> Tor должен перестроить 3-узловые цепочки *внутри* VPN-туннеля (10–30 с). Таймаут `upstream_timeout: 5s` в AdGuard истекает раньше, чем `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) вернёт ответ, засыпая запросы ошибками `SERVFAIL`.
6. **Двойная фрагментация (`GoodbyeDPI` + пониженный MTU VPN)**:
   - WireGuard (`MTU ~1420`) и OpenVPN/IPsec (`MTU 1280–1380`) уменьшают размер полезной нагрузки. Сочетание этого с расщеплением TCP-заголовков и изменением окна через `WinDivert` приводит к зависанию TLS-рукопожатий (`ERR_CONNECTION_TIMED_OUT`).
7. **Пересечение подсетей с Tor `VirtualAddrNetworkIPv4 10.192.0.0/10`**:
   - В `config/torrc.template` Tor отображает `.onion`-сервисы в диапазоне `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). Если кампусная сеть или пул адресов VPN выделяет адреса из этого диапазона, маршрутизация конфликтует с виртуальной подсетью Tor.

### Диагностика в университетских или VPN-сетях

Выполните эти команды в **PowerShell с правами администратора**:

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Безопасная эксплуатация и процедуры устранения неполадок

#### Вариант A: Совместная работа с активными AdGuard + Tor (кампусный VPN со Split-DNS или Wi-Fi с цензурой)

1. Добавьте шлюз VPN вашей организации в список исключений в *Пользовательских правилах фильтрации* AdGuard (`http://127.0.0.1:3000`), чтобы `HaGeZi filter_52` никогда не блокировал его:
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. Переключитесь на профиль `censorship` (`upstream_timeout: 10s`) и включите мосты `snowflake`, если реле Tor заблокированы:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Если HTTPS-страницы зависают в кампусном Wi-Fi или через VPN при работающем DNS, приостановите только `GoodbyeDPI` (DNS через Tor останется активным):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Если локальная сеть организации или VPN использует диапазон `10.192.0.0/10`, измените `VirtualAddrNetworkIPv4` в `%APPDATA%\tor\torrc` (или `C:\AdGuardHome\tor\torrc`) на `172.16.0.0/12` и перезапустите `tor`.

#### Вариант B: Корректная временная пауза (порталы авторизации captive portal, обязательный WPAD/PAC или несовместимый VPN с Kill-Switch)

> **Важно:** Одного запуска `failsafe-dns.ps1 -Restore` недостаточно, поскольку `AdGuardHome_Fortress_Analyzer` (1 мин), `AdGuardHome_Fortress_Failsafe` (2 мин), `AdGuardHome_Fortress_Watchdog` (5 мин) и `AdGuardHome_Fortress_Guard` (10 мин) автоматически вернут `127.0.0.1` и правила брандмауэра в течение нескольких минут.

**1. Корректно приостановите The Fortress на время авторизации или работы с несовместимым VPN:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Снова включите защиту The Fortress после завершения (после входа через captive portal или отключения VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Расширенный каталог причин пропадания интернета

Помимо университетских сетей и VPN, таблица ниже охватывает все остальные известные причины полной или частичной потери интернета в Windows 11/10 при использовании этого стека:

| Причина сбоя | Типичный симптом | Точная диагностика | Решение |
|---|---|---|---|
| **Captive portal (отель, аэропорт, поезд, больница)** | Wi-Fi показывает «Подключено, без доступа к интернету»; портал входа не открывается. | `failsafe-dns.ps1` видит открытый TCP `127.0.0.1:53` и продолжает блокировать `:53/UDP` к DHCP роутера. | Используйте **Вариант B (Корректная временная пауза)** выше для входа в сеть, затем снова включите защиту. |
| **Рассинхронизация системных часов (заблокирован NTP / разряжена батарейка CMOS / двойная загрузка)** | Почти **все** домены возвращают `SERVFAIL`, а Tor отказывается запускаться несмотря на рабочий канал. | Проверьте `Get-Date` и `w32tm /query /status`. Tor отклоняет консенсус при расхождении времени, а DNSSEC (`enable_dnssec: true`) считает действительные подписи `RRSIG` просроченными. | Принудительно синхронизируйте время (`w32tm /resync /force` или через настройки «Дата и время» Windows) и перезапустите `tor` и `AdGuardHome`. |
| **Профиль `privacy` (Unbound `5335`) заблокирован фильтром `:53` провайдера/публичной сети** | Интернет пропадает сразу после переключения на `-Profile privacy`, но работает на `tor`. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` истекает по таймауту, так как прямые исходящие запросы `53/UDP` заблокированы. | Вернитесь на `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Сети только с IPv6 или сторонний RDNSS (`fec0:...`) при `aaaa_disabled: true`** | Мобильная точка доступа или кампусная сеть только с IPv6 предоставляет лишь IPv6-связность или навязывает IPv6 DNS провайдера. | `Get-DnsClientServerAddress -AddressFamily IPv6` показывает сторонний DNS или в `Get-NetRoute` отсутствует маршрут по умолчанию IPv4. | Проверьте `ClientUseIPv6` в `torrc` и `aaaa_disabled` в `AdGuardHome.yaml`, либо временно приостановите защиту по Варианту B. |
| **Сон/гибернация или переключение Wi-Fi <-> USB-док/модем (`Wi-Fi 2`, `Ethernet 2`)** | После пробуждения или смены сетевого интерфейса запросы зависают на 30–90 с или постоянно завершаются ошибкой. | `watchdog.ps1` синхронизирует `bind_hosts` только для точных имён `Wi-Fi` и `Ethernet`, а устаревшие TCP/HTTP2-сокеты остаются открытыми в Tor и `doh-tor-bridge.js`. | Выполните `Restart-Service tor -Force`, перезапустите `AdGuardHome_Fortress_DoHBridge`, запустите `Clear-DnsClientCache` и `brave://restart` / `chrome://restart`. |
| **Мост DoH/Tor `5336` остановлен или переполнен** | `AdGuardHome` отвечает на TCP `:53`, но все некэшированные домены возвращают `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` завершается сбоем или `C:\AdGuardHome\doh-bridge.log` показывает повторяющиеся ошибки SOCKS5/TLS. | Запустите `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` или перезапустите `AdGuardHome_Fortress_DoHBridge`. |
| **Ручная/неожиданная остановка `AdGuardHome` внутри 2-минутного окна failsafe** | Просмотр сайтов прерывается сразу после остановки AdGuard до запуска следующего цикла failsafe. | `Get-Service AdGuardHome` имеет статус `Stopped`, пока правила `AdGuard_Block_Outbound_DNS_UDP/TCP` остаются включёнными. | Выполните `Start-Service AdGuardHome` или запустите `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **`GoodbyeDPI` несовместим с EDR, античитом или жёстким DPI провайдера** | `Resolve-DnsName github.com -Server 127.0.0.1` проходит успешно, но браузеры зависают (`ERR_CONNECTION_RESET`). | Остановка `GoodbyeDPI` немедленно восстанавливает загрузку страниц. | `Stop-Service GoodbyeDPI -Force` (сохраняет полную защиту DNS-over-Tor активной). |
| **Выборочные ложные блокировки (`ERR_ADDRESS_INVALID` / HaGeZi / ИИ-страж)** | Отдельные легитимные сервисы или CDN не загружаются, пока остальные работают. | Проверьте *Журнал запросов* на `http://127.0.0.1:3000` на наличие `0.0.0.0` (`blocked_services`) или динамических правил карантина от `ai_dns_guard.js`. | Разблокируйте сервис или добавьте `@@||domain^$important`, затем выполните `Clear-DnsClientCache` и нажмите `Ctrl+F5`. |
| **Неработающий входной узел (Entry Guard) Tor или троттлинг провайдера** | Служба `tor` в состоянии `Running` на порту `9050`, но `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` постоянно падает. | `scripts\tor-bridges.ps1 -Check` сообщает о постоянных сбоях проверки выходного узла. | Смените цепочку (`SIGNAL NEWNYM`) или включите `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Проверка нулевого доверия (Zero-Trust: доказательство отсутствия имитации)

Чтобы эмпирически и независимо (помимо `test_fortress.ps1` и `verify_snort.ps1`) убедиться, что брандмауэр блокирует реальные утечки на `8.8.8.8`/`853`, DNSSEC отклоняет `dnssec-failed.org`, Tor действительно туннелирует трафик в обход провайдера, `alert.ids` растёт байт за байтом на реальных кадрах, а Watchdog перезапускает остановленные службы менее чем за 40 с (`< 40 s`), выполните 8 тестов в **[VERIFICACION-CERO-CONFIANZA.en.md](VERIFICACION-CERO-CONFIANZA.ru.md)**.

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
