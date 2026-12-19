# Решение проблем

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Без интернета после установки

1. Проверьте, что AdGuard ответил:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Исполнитель Failsecure со знаком:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Если в журнале указано `MODO EMERGENCIA`, DNS уже на `1.1.1.1` и правила
Противопоказания отключены: Ты вернул сеть. Проверьте, почему AdGuard нет.
Начало (`AdGuardHome.log`).

## Порт 53 в использовании или AdGuard не запускается

Угон порта `SharedAccess` (ICS). Инсталлятор нейтрализует его. Если что-нибудь
Перезапуск (обновление, мобильная точка доступа)

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Предупреждение: с отключенным `SharedAccess` * * Windows mobile shortcut
работает . USB-накопитель сделал это.

## DNS работает, но домены `.onion` не работают.

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Если нет конечной точки, у `torrc` нет `DNSPort`. Копии `config/torrc.template` и
Перезагрузить Tor.

## Tor подключается, но задержка высокая

Ожидаемое: Каждая холодная консультация пересекает три прыжка. Проверьте этот кэш из
AdGuard активен, а `MaxCircuitDirtiness` не слишком низок (1800 с)
Рекомендуемая стоимость. Если IAPA задушит Tor, активирует жгуты в `torrc`.

## Сторож не запускается и не перезапускается петлей

Сторожевой пёс не вернёт его, если его документы пропали. Проверьте:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Типичные причины:

| Симптомы в журнале | Причина | Резолюция |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` отсутствует или пуст | Создать `config/.env` из `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Ключ пропал. | Поставьте ключ или `AI_MODE=off` |
| `Sin lanzador` в `watchdog.log` | Никаких копий `.cmd` | Запустите установщик снова |

## Множество накопленных процессов `wscript.exe`

Это была ошибка версии 1.0.0: Сторожевая собака запускала новый кувшин каждые 30 с без
Проверьте, был ли он на борту. Версия 2.0.0 предотвращает это при обнаружении
Текущий кувшин и охлаждение 5 минут. Чтобы очистить оставшиеся:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome и Edge игнорируют фильтрацию

У них есть свой DoH. Применить политику и проверить в `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## В номере написано AVSO на приманке

Если приманка была запущена SYSTEM, ее командная строка не разборчива без повышения. Это
**замечает**, а не настоящий баг: Управляйте люксом как администратор.

## Я хочу все отменить

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Сохраняйте конфигурацию, журналы и резервные копии, если вы не добавляете `-RemoveData`.

## Часовая собака не обновляет сердцебиение (Тест 13)

Если у `watchdog.heartbeat` есть часы или дни, проверьте задачу и ее личность:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard запускает `permcheck`, который может удалить SYSTEM из каталога ACL.
Вот почему сторожевой пёс должен работать с управляющей учетной записью пользователя в S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Если файл не может быть прочитан/записан, исправьте ACL с помощью повышенной консоли:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Не перерегистрируйте сторожевую собаку как систему: ACL может удалить его
Следующий старт AdGuard

## WiFi или IPv6 продолжают использовать роутер

Если интерфейс сохраняет `192.168.0.1` или IPv6 `fec0:...` DNS, проблема не возникает.
Это в AdGuard, но в конфигурации адаптера. Проверьте все
интерфейсы, в том числе виртуальные и удаленные:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

В приподнятой **консоли** снова применяется Failsecure:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Правильный статус `127.0.0.1` для IPv4 на всех интерфейсах
No-loopback с IP-адресом. Если включена куча IPv6, добавьте `::1`
Проверка 17 проводит фактическую консультацию с IPv6. Если инвалид
Политика (`DisabledComponents=255`), нет адреса IPv6 для настройки и
Suite принимает IPv4 как полный статус. Подробнее:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.ru.md).

## DNS возвращается только к 127.0.0.1

Это ожидаемая производительность Failsafe `AdGuardHome_DNS_Failsafe`: Ага.
AdGuard ответил, принял `127.0.0.1`, чтобы система не исчерпала DNS. Нет.
Утечка или неисправность Теста 17.

`AdGuard_Block_Outbound_DNS_UDP` и другие
`AdGuard_Block_Outbound_DNS_TCP` Порт 53 для блокировки **любой**
Программа (`Program=Any`), включая маршрутизатор. Вот почему DHCP (`192.168.0.1`) не
решения; Единственный функциональный статус — `127.0.0.1`. Проверьте:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Сценарий `test-dhcp-mode.ps1` является диагнозом: временно деактивируется
DNS 53, DHCP-меры и **восстанавливают только**, `127.0.0.1`, правила
Задания. Не используйте его в качестве постоянной конфигурации. Чтобы исправить форму DNS
умышленно использует:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

В этой сети маршрутизатор отклоняет DNS даже с отключенными правилами.
DHCP не решает. Не открывайте порт 53 и надейтесь его исправить.

## NetBIOS остается на уровне 1/2 после затвердевания

Реестр уже в `NetbiosOptions=2`, но адаптер может сохранить
предыдущий статус до возобновления. `harden-network-protocols.ps1` и
Перезагрузить Windows Нет необходимости повторно запускать закалку.

## Отказано в доступе к fortress.manifest.json (тест 21)

Манифест не содержит тайн и должен читаться без возвышения. А.
Высокая консоль:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Восстанавливает манифест после смены сценариев; Кроме того, тест 21
Неудачный устаревший хэш.

## Закрытый Tor: Мосты (`tor-bridges.ps1`)

Если бутстрап Tor заклинивается или выход постоянно выходит из строя:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Неприбывшие оповещения (`fortress-alerts.ps1`)

1. Проверьте текущее состояние (без отображения токенов):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Проверьте, что `ALERTS_ENABLED=1` находится в `config\.env`.
3. `NTFY_URL` принимает только `https://` или `http://127.0.0.1` / `http://localhost`
(Внешние URL-адреса HTTP отклоняются, чтобы избежать фильтрации названия оборудования).
Конечно.
4. Если оповещение было опущено с `rate-limited`, оно находится внутри окна.
`ALERT_MIN_INTERVAL` (по умолчанию 300 s на код).

## Обратная ротация (`rotate-upstream.ps1`)

Если `rotate-upstream.ps1` бросает вызов изменениям (`rolledBack=true`)
`data\upstream-rotation.state.json`), резервная копия автоматически восстанавливается
`.bak-rotation-*`, потому что `--check-config`, некоторые YAML или
Позже DNS проверит `127.0.0.1:53`. Проверяйте кандидатов и моделируйте без
Напиши:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Законный сайт показывает `ERR_ADDRESS_INVALID` (p). 3) е. g `netflix.com`

Снорт работает в пассивных ИДС и **не** блокировать веб-страницы. Если браузер отображает `ERR_ADDRESS_INVALID`, AdGuard Home Отвечает `0.0.0.0` Потому что служба появляется в `filtering.blocked_services.ids` или `C:\AdGuardHome\AdGuardHome.yaml` Правило блокировки.

1. Проверьте, какие правила блокируют их на веб-панели (`http://127.0.0.1:3000` -> *Filters ->* или  Consultation Record).
2. Вывод соответствующего сервиса из  Closed Services и очистка кэша DNS Windows (`Clear-DnsClientCache`) и перезагрузка с `Ctrl+F5`.

## `snort.exe -V` или `SnortIDS` не работают с DLs x86 или `Npcap`

Официальный установщик Snort 2.9.20 Win64 включает 32-разрядные DL Winpchap (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) внутри `C:\Snort\bin\`. Запустите `scripts\setup-snort.ps1` (или переместите их в `C:\Snort\bin\legacy-x86-winpcap-bak\` и добавьте `C:\Windows\System32\Npcap` в систему `PATH`), не касаясь `WinDivert`.

Чтобы проверить всю стопку на 1 клик, дважды щелкните по `COMPROBAR_SNORT.cmd` (или `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Использование в университетах, на рабочих местах и с VPN

Соединение защищенного оборудования с **The Fortress** в институциональную сеть (университетский кампус, *eduroam*, больница, офис) или объединение с **VPN** (институциональный или коммерческий) вводит конкретные взаимодействия между локальным брандмауэром WFP, туннелями Tor / WinDivert и виртуальными адаптерами. Если вы потеряете Интернет в этих сценариях, вот точный диагностический слой на плаще.

```mermaid
flowchart TD
    Red["🏫 Университетская сеть / VPN"] --> Gate{"Captive portal или блокировка Tor/53?"}
    Gate -->|"Captive portal / нет доступа в интернет"| Fail1["⚠️ Failsafe видит активный 127.0.0.1:53 TCP<br/>Не переходит в EMERGENCY; межсетевой экран блокирует :53 DHCP"]
    Gate -->|"Межсетевой экран NGFW блокирует Tor или UDP :53"| Fail2["⚠️ Tor 9050 или Unbound 5335 заблокирован<br/>Мост 5336 возвращает SERVFAIL"]
    Gate -->|"Split-DNS VPN или активен kill-switch"| Fail3["⚠️ failsafe/analyzer принудительно ставят 127.0.0.1 на VPN-адаптере<br/>Блокировка :53/NRPT ломает интрасеть или kill-switch"]
    Gate -->|"Фильтр HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 блокирует VPN-хост или WinDivert фрагментирует пакеты при низком MTU"]
```

### Сценарий 1: Интернет в университете / центре, используя только DNS крепости

Несмотря на то, что **и** по-прежнему активируются без VPN, обычно теряется соединение, подключаясь к Wi-Fi или кабелю центра по пяти конкретным техническим причинам:

1. Закрытый портал **, прикрепленный к замкнутому циклу (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` проверяет, жив ли AdGuard, открывая сокет TCP для `127.0.0.1:53` (`Test-AdGuard53`), и не решает фактические домены (точно, чтобы избежать ложноположительных результатов, если только выше по течению не удается).
   - С тех пор `AdGuardHome.exe` остается локально активным, **Неуверенный не входит `MODO EMERGENCIA`**Сохранить `127.0.0.1` в адаптере Wi-Fi и сохраняет `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) активирована.
   - Маршрутизатор кампуса перехватывает или требует использования своего внутреннего DNS DHCP (`10.x.x.x` / `172.16.x.x`) для перенаправления на веб-портал входа в систему и сокращения трафика в Интернет до аутентификации. Итог: Tor (`9050`) не может завершить *бутстрап*, `doh-tor-bridge.js` (`5336`) возвращает `SERVFAIL`, а Windows не может решить портал UDP `:53`, будучи заблокированным Firewall.
2. Файрволы **University, которые блокируют прямые узлы или публичные** Tor DoH:
   - Во многих кампусах используются брандмауэры NFW / IPS, которые блокируют порты или принты TLS Tor (`9001`, `9030`, каталоги Tor) и блокируют публичные фотографии DoH.
   - Симптомы: Windows указывает на ограниченный доступ или *без доступа* к Интернету, `127.0.0.1:53` прослушивает, но несделанные консультации истекают (`upstream_timeout: 5s` в `AdGuardHome.yaml` истекает еще до того, как `12s` с моста `doh-tor-bridge.js`).
   - решение: активированные мосты **(`snowflake` или `obfs4`)**с `scripts\tor-bridges.ps1` и использовать профиль**`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS (институциональный прокси MITM) или WPAD / PAC**:
   - `doh-tor-bridge.js` строго действителен с сертификатом сервера TLS DoH remote (`dns.quad9.net`, `cloudflare-dns.com`) от DoH a Fixed pics on SOCKS5. Если центр вынуждает HTTPS-прокси с собственным сертификатом перед выходом или запрашивает SSL без функционального Tor-моста, соединение TLS не закрывается.
   - Также `scripts/harden-network-protocols.ps1` устанавливает `AutoDetect = 0` и `DisableWpad = 1`: Если центр требует автоматического обнаружения WPAD / PAC для предоставления вывода HTTP / HTTPS браузерам, веб-навигация будет заблокирована, даже если DNS ответил.
4. **Используя `privacy` (Unbound рекурсивный `:5335`) профиль**:
   - Профиль `privacy` выполняет прямые консультации DNS (`53/UDP`) от Unbound к корневым / TLD / авторитетным серверам. Почти все общественные и университетские сети блокируют трафик в порт `53/UDP`, который не идет на их собственный внутренний DNS-сервер, что приводит к общему `SERVFAIL` и обратно в профиль `tor`.
5. Интерференция **`GoodbyeDPI` (`WinDivert64.sys`) с NAC 802.1X или TSO strict**:
   - Если центр использует мониторинг доступа к сети (см.*Нак*), 802.1X порталы или *средний* чувствительный к `ClientHello` TLS фрагментация / TTL обработка, `GoodbyeDPI` Можно подключить все HTTPS-соединения (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`Даже если DNS работает.

### Сценарий 2: Отключение интернета с помощью VPN + крепость DNS

Если активировать а **VPN** (университет как *Cisco AnyConnect*, *Компания Palo Alto GlobalProect*, *FortiClient*, *OpenVPN*, *WireGuard* или коммерческим как *Маллвад*, *ПронВПН*, *Хвостовой масштаб*) выше **Крепость**Они могут столкнуться**Семь механизмов одновременно** и вырезать как интранет центра, так и интернет:

1. **Виртуальный адаптер VPN угон `failsafe-dns.ps1` и `fortress-analyzer.ps1`**:
   - Как `Get-TargetAdapters` (`failsafe-dns.ps1`), так и `Get-FortressAdapters` (`fortress-analyzer.ps1`) перечисляют все адаптеры (`Get-NetAdapter -IncludeHidden`) с IP и без имени `*Loopback*`, что **включает виртуальную карту VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Каждый `1–2 minutos` переписывает DNS из виртуального интерфейса VPN, возвращая его в `127.0.0.1` (и `::1`) и повторно активирует `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS Rupture, University Intranet и Windows NRPT правила**:
   - Университетские VPN обычно вводят внутренние частные DNS (`10.x.x.x` / `172.16.x.x`) и **NRPT** (*Name Resolution Policy Table*) для решения внутренних доменов (`*.uni.local`, библиотеки, кампус) через туннель.
   - Принуждая `127.0.0.1` к адаптеру VPN, AdGuard отправляет эти внутренние имена Tor в Quad9 / Cloudflare, возвращая `NXDOMAIN`. И если Windows пытается использовать таблицу NRPT для DNS VPN IP с помощью UDP / TCP `:53`, правило `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) незаметно блокирует их. Многие корпоративные VPN-клиенты обнаруживают, что DNS и **закрывают туннель или блокируют всю сеть для безопасности**.
3. **Front конфликтует с коммерческим *Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - VPN-клиенты с защитой *против DNS-утечки* брандмауэром любого трафика в `127.0.0.1:53` или из туннеля, в то время как правила Крепости (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) блокируют любую попытку использовать DNS провайдера VPN. Обе батареи не проходят консультации DNS: Полная потеря связи (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Закрыт список `HaGeZi filter_52`**:
   - The `config/AdGuardHome.template.yaml` список **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** был активирован по умолчанию. Если VPN пытается решить домен своего подиума`vpn.universidad.edu` коммерческие серверы через AdGuard HomeЭтот список может вернуться `0.0.0.0` / `NXDOMAIN` Предотвратить подключение или повторное подключение туннеля.
5. **Восстановление каналов Tor через VPN и тайм-ауты (`5s` vs. `12s`)**:
   - Когда вы встаете или падаете, VPN меняет таблицу пути Windows по умолчанию. `tor.exe` (`9050`) потерять свой физический путь и пересмотреть 3 *прыгать в* В течение этих 10-30 секунд - или если VPN имеет высокую задержку - `5s` Тайм-аут в AdGuard`upstream_timeout: 5s`) сокращает спрос до `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) заканчивается наводнением `SERVFAIL`.
6. **Двойная фрагментация `GoodbyeDPI` MTU уменьшается от VPN**:
   - Тюны, такие как WireGuard (`MTU ~1420`) или OpenVPN / IPsec (`MTU 1280–1380`), уменьшают полезную нагрузку IP. Если `GoodbyeDPI` (`WinDivert`) фрагментирует заголовок TCP или TTL на уже инкапсулированный трафик или переключение интерфейса, сеансы HTTPS замораживаются после решения DNS.
7. **Частный ассортимент с `VirtualAddrNetworkIPv4 10.192.0.0/10` Из Тора**:
   - В `config/torrc.template`, Tor mapia `.onion` в `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Если университетская сеть или пул DHCP VPN назначат пики в том же сегменте, возникнет конфликт маршрутизации с локальным трафиком / VPN.

### Конкретная диагностика в университетской среде или с помощью VPN

Запустите эти команды в **PowerShell в качестве администратора**, чтобы увидеть, что именно сокращает сеть:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Как безопасно работать в университете / VPN

#### Вариант А: Жизнь с AdGuard + Tor (VPN University Split-DNS или сеть с цензурой)

1. Если VPN не подключается, проверьте Консультационную запись (`http://127.0.0.1:3000`) и добавьте в *пользовательские правила* приоритетное исключение для вашего домена VPN, если `HaGeZi filter_52` блокирует его:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. Диапазон тайм-аута увеличивается за счет изменения профиля `censorship` (`upstream_timeout: 10s`) и, если кампус напрямую блокирует Tor, активирует мосты `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Если веб-сайты HTTPS зависают с активированным или эдурановым VPN при решении DNS, временно остановите только `GoodbyeDPI` (туннель DNS о Tor остается нетронутым):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Если интранет или VPN использует диапазон `10.192.0.0/10`, `VirtualAddrNetworkIPv4` в `%APPDATA%\tor\torrc` (или `C:\AdGuardHome\tor\torrc`) a `172.16.0.0/12` и перезапускает `tor`.

#### Вариант В: Чистое время (каптивные порталы, WPAD)

> **Важный:** Недостаточно бегать `failsafe-dns.ps1 -Restore`Потому что `AdGuardHome_Fortress_Analyzer` 1 мин., `AdGuardHome_Fortress_Failsafe` (2 минуты), `AdGuardHome_Fortress_Watchdog` (5 минут) и `AdGuardHome_Fortress_Guard` (10 минут) Восстановление `127.0.0.1` И брандмауэр будет работать автоматически через несколько минут.

**1.Займите крепость для аутентификации захваченного портала или используйте несовместимый корпоративный VPN:**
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

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2.Восстановить всю крепость после завершения (после прохождения пленного портала или отключения VPN):**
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
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Дополнительный каталог потенциальных сокращений подключения к Интернету

В дополнение к университетским и VPN-сценариям, следующая таблица охватывает все другие известные сбои, способные полностью или частично оставить оборудование без доступа в Интернет:

| Причина суда | Типичные симптомы | Большая диагностика | Резолюция |
|---|---|---|---|
| **Отель / аэропорт / портал**| Wi-Fi говорит «Подключен без Интернета» Браузер не открывает страницу доступа HTTPS или веб-сайты. | `failsafe-dns.ps1` видит `127.0.0.1:53` живым и блокирует UDP `:53` в DHCP маршрутизатора. | Временно запустить**Option B (Clean Template)** из предыдущего раздела для аутентификации портала и повторной активации позже. |
| **Fold System Watch (NTP / CMOS / двойная загрузка)**| Почти**все** домены не работают (`SERVFAIL`) и Tor не завершает загрузочную ловушку, даже если физическая сеть имеет выход. | Проверьте время с `Get-Date` и `w32tm /query /status`. Tor отвергает консенсус вне окна, а DNSSEC (`enable_dnssec: true`) аннулирует действительные подписи `RRSIG`. | Синхронизация вручную (`w32tm /resync /force` или Windows Time Настройки) и сброс `tor` и `AdGuardHome`. |
| **профиль `privacy` (Unbound `5335`) в ИСП/фильтрация маршрутизаторов `:53` исходить** | При переходе на `-Profile privacy` вся навигация теряется сразу. `tor` возвращается | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` прекращает свое существование: Сеть ярлыков UDP/TCP `:53` напрямую от Unbound. | Вернемся к профилю `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Network IPv6-only или RDNSS `fec0:...` с `aaaa_disabled: true`** | Мобильные сети или кампусы с двумя остановками присваивают только функциональный IPv6 или другой сервер DHCPv6. | `Get-DnsClientServerAddress -AddressFamily IPv6` отображает ошибки пути оператора DNS или IPv4 в `Get-NetRoute`. | В сетях с фактическим нативным и нерабочим стеком IPv6 проверьте `ClientUseIPv6` в `torrc` и `aaaa_disabled` в `AdGuardHome.yaml` или остановитесь с опцией B. |
| **Fast Switch WiFi ↔ Ethernet / USB Dock или** Hibernation Awaking | После возобновления работы ноутбука или захвата адаптера Ethernet USB-C (`Ethernet 2`) все выдает тайм-аут на 30-90 с или не решает. | `watchdog.ps1` синхронизирует только `bind_hosts` для дословных псевдонимов `Wi-Fi` и `Ethernet`, а предыдущие сессии TCP / TLS Tor и `doh-tor-bridge.js` висят. | `Restart-Service tor -Force`, сбросить задачи `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` и `brave://restart`/`chrome://restart`. |
| **Мост DoH Тор `5336` остановленный или насыщенный** | `AdGuardHome` отвечает на `:53` TCP, но каждый необработанный запрос возвращает `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` проваливается или `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` показывает последовательный TLS SOCKS5 ошибки. | Запустите `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` или вручную сбросьте `AdGuardHome_Fortress_DoHBridge`. |
| **Ручное закрытие / крах `AdGuardHome` перед запуском Failsecure (2 минуты)** | Навигация внезапно разрезается после остановки AdGuard вручную. | `Get-Service AdGuardHome` - это `Stopped`, а `AdGuard_Block_Outbound_DNS_UDP/TCP` остается в `Enabled=True`. | Запустите `Start-Service AdGuardHome` или запустите `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` немедленно. |
|  **несовместимость с `GoodbyeDPI` с EDR, античидами или IPS**  | `Resolve-DnsName github.com -Server 127.0.0.1` работает, но браузер не работает с `ERR_CONNECTION_RESET` или бесконечной нагрузкой. | При остановке сервиса `GoodbyeDPI` страница загружается сразу. | `Stop-Service GoodbyeDPI -Force` (если вырез сохраняется при сбросе, заданном режиме в обслуживании или обслуживании DNS/Tor без `WinDivert`). |
| **Ложный избирательный блок `ERR_ADDRESS_INVALID` / HaGeZi / Списки Sentinel AI** | Один или несколько конкретных законных сайтов перестают открываться с частичным падением. | В `http://127.0.0.1:3000` (*Запись консультаций*) домен был заблокирован (`0.0.0.0` по `blocked_services` или правилу `ai_dns_guard.js`). | Разблокировать сервис или добавить исключение `@@||dominio^$important` и запустить `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Охранник входа Тора упал или задушен** | Tor's `Running` и `9050` слушают, но `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` плохой и плохой. | `scripts\tor-bridges.ps1 -Check` сообщает о постоянном выходном сбое или застойном бутстрапе. | Вращайте схему или активируйте мост `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero Trust Check (Проверить, что нет ничего ложного)

Если вы хотите проверить эмпирически и независимо (за пределами `test_fortress.ps1` и `verify_snort.ps1`), что брандмауэр блокирует фактические утечки в `8.8.8.8` / `853`, что DNSSEC Отклонил `dnssec-failed.org` Что Tor изменяет ваш выходной IP без использования вашего IPS, что `alert.ids` и что службы реанимации Watchdog, которые были потеряны менее чем `40 s`, после 8 тестов **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.ru.md)**.
