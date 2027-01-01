# Интеграция Snort 2.9.x в Windows 11 («Крепость»)

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Статус:** Управляемая и оперативная интеграция в пассивном режиме IDS на Windows 11 Pro без вмешательства AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) и GoodbyeDPI (`WinDivert64.sys`).

> Репозиторий и переиздание **, посвященные Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (выпуск `v1.0.0`, пакет `snort-fortress-v1.0.0.zip`). Установщик `INSTALAR_SNORT.cmd` работает двумя способами, которые можно автоматически обнаружить:
>
> - **Autonomous (только Snort):** не требует AdGuard Home, Tor и GoodbyeDPI. Уведомления ntfy с помощью HTTPS и 23 check (`verify_snort.ps1 -Standalone`) мониторинга.
> - **Joint (совместно с Fortress)** ntfy by Tor с прямым резервным копированием HTTPS, datchdog backup / `C:\AdGuardHome\backup-pre-snort` manifold и 28 check check.
>
> В этом документе описывается интеграция в хранилище крепости Снорт, в котором содержится полное руководство по обоим направлениям.

---

## 1. Визиты и компоненты развернуты

| компонент | Проверка / Build Check | Маршрут / Сервис |
| :--- | :--- | :--- |
| Операционная система  | Microsoft Windows 11 Pro `10.0.26300` (64-разрядный) | Host Windows |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap**Z | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-битный) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI**Z | `WinDivert64.sys 2.2` / `goodbyedpi.exe` | `GoodbyeDPI` (`Running`, сосуществует с `npcap`) |
| **AdGuard Home**Z | Слушать только `127.0.0.1:53` и `::1:53` (TCP / UDP) | Сервис `AdGuardHome` (`Running`) |
| **Tor**Z | SOCKS5 `127.0.0.1:9050` · `9051` Control · DNSPort `5350` | Сервис `tor` (`Running`) |

---

## 2. Дорожная карта, услуги и запланированные задачи

### Файлы в репозитории

- Установщик и интегратор **Snort:** `scripts/setup-snort.ps1` (автодетектный активный адаптер LAN, подсеть, локальный IP, шлюз NPF и путь) поддерживает `-DryRun` и `-Undo`.
- **Шаблон настройки:** `config/snort.conf.template` (генерирует `C:\Snort\etc\snort.conf`).
- **Версионированные локальные правила:** `config/local.rules` и `extras/snort/local.rules` (единый набор из **76 правил** в ASCII, SID `1000001`–`1000133`, с переменными `$HOME_NET`, `$LOCAL_IP` и `$GATEWAY_IP`; включает `1000072` для `/wpad.dat`, `1000113` для DoQ и 20 правил `v3.0.0` `1000114`–`1000133` против обхода DoH, DNS-туннелирования, утечки `.onion`, современных C2, латерального движения и LOLBins).
- **Watcher push secure (`ntfy`):** `scripts/snort-notify.ps1` (развернут в `C:\Snort\snort-notify.ps1`).
- **Log Rotation:** `scripts/snort-logrotate.ps1` (развернут в `C:\Snort\snort-logrotate.ps1`).
- **Watchdog из крепости** `scripts/watchdog.ps1` (развернут в `C:\AdGuardHome\watchdog.ps1`).
- **1-click check:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Snort Manager:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 вариантов): статус, оповещения, правила, конфигурация, проверка, обслуживание, ротация, уведомления, целостность, отчет, задачи и помощь.
- **полная реверсия:** `revert_snort.ps1`.

### Файлы в производстве (`C:\Snort` и `C:\AdGuardHome`)

- **бинарный Snort:** `C:\Snort\bin\snort.exe` (Winpchap x86 DLS, включенный в пакет Snort, был перемещен в `C:\Snort\bin\legacy-x86-winpcap-bak\` для загрузки DLS x64 Npcap).
- **Конфигурация:** `C:\Snort\etc\snort.conf` (оригинальная спинка в `C:\Snort\etc\snort.conf.orig`).
- **Местные правила:** `C:\Snort\rules\local.rules`.
- **Препроцессоры:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` и `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Лог оповещения (источник истины):** `C:\Snort\log\alert.ids`.
- **Файл сжатого вращения:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Шифрование DPAPI ntfy:** `C:\Snort\etc\notify.env` (ACL ограничен `SYSTEM`, `Administradores` и `SERVICIO LOCAL` / `S-1-5-19`).
- Журнал **от наблюдателя:** `C:\Snort\log\notify\snort-notify.log`.
- **Выход на пенсию и многообразие:** `C:\AdGuardHome\backup-pre-snort\` и `C:\AdGuardHome\fortress.manifest.json`.

### Запланированные услуги и задачи

- **Сервис Windows `SnortIDS`** (НССМ, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

-  **Задание `Snort_Notify_Watcher`** Бежать `C:\Snort\snort-notify.ps1` Стартап с минимальными привилегиями `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL` автоматический сброс с неисправностью, чтение с `FileShare.ReadWrite | Delete` Дублирование `20 s` Генерал `60 s` 6 Поставки в `15 s` с группировкой событий.
- **Тест `Snort_LogRotate`** Запустите `C:\Snort\snort-logrotate.ps1` ежедневно в `03:30` и каждый `6 h` (сломанный и сжимающий `alert.ids`, поскольку он превосходит `10 MB` или с `-Force`, сохраняет 14 файлов `.zip` и очищает `snort.log.*` > `24 h` уловы).
- **Тест `AdGuardHome_Fortress_Watchdog`** мониторинг процессов `SnortIDS`, `snort.exe`, существования/развития `C:\Snort\log\alert.ids` и `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Развёртывание в новую команду

1. Установите **Npcap** (с поддержкой *Loopback*, активированной без `WinDivert`) и **Snort 2.9.x Win64** в `C:\Snort` (вы можете пройти местные установщики по параметрам, если они в настоящее время отсутствуют).
2. Он работает администратором:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Проверьте все с двойным щелчком **`COMPROBAR_SNORT.cmd`** (или запустите `verify_snort.ps1`).

---

## 4. NPF интерфейсы и ограничения для Windows 11

Важный список `snort -W` (требуется `C:\Windows\System32\Npcap` и `C:\Snort\bin` в системе `PATH`):

| Роль | Типичный интерфейс | НПФ маршрут | Использовать |
| :---: | :--- | :--- | :--- |
| **Главный**Z | Активный физический адаптер (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | Служба**`SnortIDS`**: Подсеть `<SUBRED_LAN>`, аутсорсинг трафика, утечки DNS / DoT, обнаружение локальной сети |
| **Опциональный**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**По требованию**: Трафик `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, локальные тесты против `<IP_LOCAL>`) |

### Документированные технические примечания и ограничения

1.  **32-разрядные DLL на официальном установщике Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` инсталя `snort.exe` и `lib\` 64 бита, но включает в себя `wpcap.dll`, `Packet.dll`, `WanPacket.dll` и `npptools.dll` 32 бит внутри `C:\Snort\bin\` Чтобы вернуть их обратно `legacy-x86-winpcap-bak\` и предшествовать `C:\Windows\System32\Npcap` в `PATH` и `AppEnvironmentExtra` Snort загружает истинные dls x64 Npcap (`1.89`) без изменений `WinDivert`.
2. **Checksum скачать в NIC Windows:** В `snort.conf.template` фигурируют `config checksum_mode: none`, так что исходящие пакеты, пойманные Npcap до загрузки контрольной суммы аппаратным обеспечением, не исключаются Snort.
3. **Лоопбэк Трафик (Loopback Traffic)`127.0.0.1`) и автоматические соединения с `<IP_LOCAL>`:** В Windows соединения от собственного хоста к `127.0.0.1` или собственный IP-адрес, распространяемый через `\Device\NPF_Loopback` Физический адаптер имеет приоритет в непрерывном обслуживании, чтобы избежать постоянного шума от `decoy_dns.js` / `doh-tor-bridge.js` Чтобы избежать сдерживания от `alert.ids`Для проверки обратной связи сразу:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. Режим Promiscuo **в WiFi (управляемый режим 802.11):**с Npcap о Wi-Fi (`Dot11Support=0`), Snort улавливает фактический трафик от третьих лиц на**multicast / Roadcast / cape 2** LAN (проверяется с помощью моделей) mDNS IPv4 / IPv6 от другого оборудования локальной сети до `224.0.0.251:5353` / `ff02::fb:5353`. При Wi-Fi в инфраструктурном режиме без *Mode Monitor* или кабеля Ethernet прошивка 802.11 отбрасывает unicast, предназначенную исключительно для других LAN MAC.
5. **Взаимодействие с Windows Firewall (WFP) AdGuard Home:**
   - Правила `AdGuard_Block_Outbound_DNS_UDP/TCP` блокируют исходящие DNS-консультации WFP до достижения драйвера Npcap LWF. Snort действует как второй детектор, если брандмауэр был отключен или ускользнул.
   - AdGuard Home блокирует установленные домены, возвращая `0.0.0.0` в DNS (`127.0.0.1:53`); Если клиент использует IP-адрес HTTP / HTTPS с мониторингом `Host` или SNI, Snort обнаруживает его даже с активным `GoodbyeDPI`.


6. **Мультикаст местный `HOME_NET` (2.2.7):** `HOME_NET` включает `224.0.0.0/4` Кроме того, LAN и `127.0.0.1/32`Таким образом, SSDP/UPnP и mDNS LAN не совпадает с `!$HOME_NET` и прекратить маркировку оповещений "в Интернет" (`1000100` Подозрительный многоадресный трафик по-прежнему регулируется конкретными правилами.

---

## 5. Сводка правил в `config/local.rules` (76 правил)

| СИД | Протокол / Поток | Описание / сообщение |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` и TLS SNI `443` (`1000006` - `1000009`) | Доступ к `facebook` (HTTP / SNI / DNS) и доменам мониторинга (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) и внешний пинг |
| `1000020`–`1000028` | TCP > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (только для защищенной машины) |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) и `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) за пределами Tor и внешняя попытка внутренних портов Fortress (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - `$LOCAL_IP` | Gist force SSH (`22`) и RDP (`3389`) с 6 SYN / 60 с, общим сканированием портов (8 / 5 с), SYN sweep (25 / 10 с) и ICMP flood (20 / 5 с) с `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` и `$HOME_NET ->!$HOME_NET` | Удаленный доступ извне LAN (`21,22,23,445,3389`) и Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) и VNC (`5900`) в Интернет |
| `1000100`–`1000103` | UDP `1900`, TCP backdoor, ICMP | SSDP / UPnP в Интернет (исключает локальную многоадресную передачу), соединения с портами бэкдор / C2 (`1337,4444,4445,6667,31337`), вход в Интернет в эти порты и эксфильтрация ICMP (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | Пользовательские агенты `curl`, `wget`, PowerShell, `python-requests` и `Go-http-client` `.exe`, `.ps1` и `.bat` загружаются по HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Возможная утечка DNS-over-QUIC (`853/UDP`) вне Tor |
| `1000114`–`1000117` | TCP/UDP `443` к DoH-IP и TLS SNI | Прямая утечка DoH TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) и по SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Увеличенный UDP-запрос DNS (`dsize:>200`, туннелирование), всплеск внешнего TCP DNS (10/30 с) и возможная утечка `.onion` вне Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Исходящие/входящие подключения к типичным портам C2 (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) и канал IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/внешние | Латеральное движение WinRM (`5985/5986`), WMI/RPC (`135`), сканирование/перебор SMB (`445`, 6/30 с) и внешний доступ к Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | HTTP LOLBins (`CertUtil`, `Microsoft BITS`, загрузчики `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), загрузки `.dll`/`.msi` по HTTP и всплеск NTP (`15/60 с`) |

---

## 6. Результаты проверки

| # | Обязательное испытание | Результаты | Доказательства |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` и `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 перечисленных интерфейсов NPF (физический адаптер + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3а | Правило ICMP (`ping` у двери) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` зарегистрирован на `C:\Snort\log\alert.ids` |
| 3b | Правила Nmap (SYN, FIN, XMAS, NULL, Payload) и SSH `:22` | **PASS** | `SID 1000020`, `1000030`, запущенный сокетом TCP в `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081`, запущен в физический адаптер (`alert.ids`) с использованием L2 с `wpcap.dll` |
| 3c | Правило RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"`, запущенный сокетом TCP в `$LOCAL_IP:3389`, захваченный в `\Device\NPF_Loopback` (соединения с самим хостом не пересекают физический NIC) |
| 3D | Домены мониторинга (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` уволены с использованием HTTP TCP `:80` и `SID 1000002` (DNS UDP `:53`) в Loopback |
| 3е | Fuga DNS (`:53`) и DoT (`:853`) | **PASS** | Брандмауэр WFP блокирует чистый разъем UDP `:53` до достижения физического адаптера. `SID 1000050`, `1000051` и `1000080` проверены на `alert.ids` с использованием `wpcap.dll` |
| 3f | Локальное открытие и WPAD | **PASS** | `SID 1000060` (ответственность mDNS), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` в `http_header`) и `SID 1000072` (WPAD `/wpad.dat` в `http_uri`) зарегистрированы в `alert.ids` |
| 4 | Неразборчивый режим / трафик, отличный от LAN | **PASS (лимит 802.11)** | Multicast выводит mDNS IPv4 / IPv6 от пассивно пойманных третьих лиц Unicast 802.11 среди третьих лиц, ограниченных прошивкой AutoFi без режима мониторинга |
| 5 | `C:\Snort\log\alert.ids` и ротация | **PASS** | `alert.ids` активируется и растет во время тестирования `snort-logrotate.ps1` (`ExitCode: 0`) и сжатого файла `C:\Snort\log\archive\alert-*.ids.zip`. |
| 6 | Сервис Windows постоянный и Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`) после `Stop-Service SnortIDS -Force`, `watchdog.ps1` вернул его в**4s** и зарегистрировал `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (файлы `49`) |
| 7 | Безопасные push-уведомления (`ntfy`) | **PASS** | Ручное тестирование (`snort-notify.ps1 -Test`) и фактические оповещения, доставляемые с использованием `tor-socks5` (с прямым резервным копированием HTTPS) Farms, ограниченные 6 поставками / `15 s` и `20 s` / `60 s` SID; Внутренние фотографии (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Сосуществование с крепостью и латентностью | **PASS**| `test_fortress.ps1`**28/28 OK**и `verify_snort.ps1`**28/28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` локальный DNS `40 ms` (без кэша) / `1 ms` (кэш) Tor `223 ms` выход |

> **Записка:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) ограничивает каждый SID по происхождению от 60 до 300 г. Если `verify_snort.ps1` снова запускается в этом окне, некоторые SID не регистрируются, и проверка показывает AVSO. Подождите 5 минут или сбросьте `SnortIDS` для четкого прохождения.

---

## 7. ntfy Управление защищенными каналами и ротация тем

Рандомизированная тема с высокой энтропией (`fortress-snort-<32 hex>`) зашифрована **DPAPI (`LocalMachine`)** в `C:\Snort\etc\notify.env` и никогда не записывается в логин или исходный код.

- **Проверьте текущий** URL подписки (только Администратор, для добавления канала в `ntfy` Мобильное приложение:

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **вращает тему загадочно** (создает новую 128-битную перенастройку `notify.env` и перезапускает наблюдателя):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Отправить ручной тест:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Snort Manager (`GESTOR_SNORT.cmd`/`snort-manager.ps1`)

Консольная программа с меню для работы Snort без запоминания команд. Кувшин `GESTOR_SNORT.cmd` заказывает повышение (UAC) и открывает `snort-manager.ps1`. Также поддерживается режим прямой автоматизации:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Вариант | Функция | Подробнее |
| :---: | :--- | :--- |
| 1 | Генерал | Сервисы, процесс `snort.exe` (pID, uptime, CPU, память), `alert.ids`, 24-часовые оповещения, задачи, сторожевая собака, уведомления, вращение и конфигурация |
| 2 | предупреждения | SID (топ-15) и последние N-оповещения с часами, SID, протоколом и происхождением → Фильтр назначения `-Sid` и `-Lineas`  |
| 3 | Правила и фильтры | Все 76 правил (SID, ревизия, протокол, сообщение), фильтры `event_filter` в `threshold.conf` и поиск правила по SID |
| 4 | конфигурировать | Сетевые переменные, `checksum_mode`, `logdir`, `detection`, включают в себя 17 препроцессоров, сервис и ключевые файлы. |
| 5 | проверка | Запуск `verify_snort.ps1` (полный, без ntfy, без Loopback или с `-TestRecovery`) |
| 6 | Сервис | Статус, запуск, остановка или сброс `SnortIDS` |
| 7 | вращение | `alert.ids` статус, `log\archive` архивы и `snort.log.*` уловы работает `snort-logrotate.ps1 -Force` |
| 8 | Уведомления | Статус наблюдателя, последние строки регистрации, пробный толчок, посмотреть тему или повернуть тему |
| 9 | Целостность | `integrity-check.ps1 -Verify` и/или `test_fortress.ps1` |
| 10 | Доклад | Genera `C:\Snort\log\informe-snort-<fecha>.txt` со статусом, предупреждениями, правилами, фильтрами, конфигурацией, задачами и уведомлениями |
| 11 | Задачи | `Snort_*` и `AdGuardHome_Fortress_*` со статусом, конечной производительностью, результатом и следующей производительностью |
| 12 | Помощь | Подробное руководство по опциям, файлам, правилам, фильтрам и решению проблем |

> Менеджер читает только статус и оповещения в информационных опциях. Варианты 5-10 выполняют фактические действия (проверка, обслуживание, ротация, нажатие ntfy, целостность и отчет). Если вы повторите проверку в течение 5 минут, `event_filter` может дать AVIDOS.

---

## 9. Полная реверсия

Для чистого удаления интеграции Snort (услуги, задачи, процесс наблюдения, добавленные входные данные `PATH`, папка `C:\Snort` и восстановление `watchdog.ps1` + `fortress.manifest.json`) без касания `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` и `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Обновление v2.2.9

- `scripts/snort-notify.ps1` закрыт с `SNORT_NTFY_VIA_TOR=1` (без прямого резервного копирования, но `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) с задержкой Tor, ротацией SOCKS и обратной связью 60 с.
- `scripts/snort-logrotate.ps1` purga login NSSM (сохраняет 10) и `snort-notify.log` `scripts/snort-health.ps1` и `scripts/watchdog.ps1` разделяют мутекс `Global\FortressSnortService`.
- `1000103` (`dsize:>512`) и `1000110` - `1000112` (`pcre` прилагается к фактическому расширению) стандарты, подтвержденные `snort -T`; `extras/snort/*.ps1` - это `scripts/` обертки `verify_snort.ps1` и `snort-manager.ps1` матч `jpscalero/snort-fortress` v1.1.1.0.

## Обновление v2.2.10

- **`snort-notify.ps1`**: ACL временного файла `.curlcfg` с действительными ASI (`S-1-5-18`, `S-1-5-32-544` и `S-1-5-19`) Он создан пустым и очищенным `icacls`, проверенным `$LASTEXITCODE`, и только тогда написан URL / токен. Файл удаляется из `finally`.
- **`VER_SNORT.exe`**: Визор WINforms `jpscalero/snort-fortress` v1.1.0 (без Authenticode и с `FileVersion 0.0.0.0`) не развертывается совместно в `C:\Snort`. Выход на пенсию и удержание с внешней спинкой. Используйте `COMPROBAR_SNORT.cmd` или `GESTOR_SNORT.cmd` Если вы хотите получить Visor, получите его из выпуска `snort-fortress`.
- **Легитимные предупреждения**: `1000060` (mDNS Irev4 / Irev6 от соседей, таких как `.93`, `.108`, `.115` или местный `fe80::...`), `1000061` / `1000062` / `1000070` во время `verify_snort.ps1` (испытательные зонды от `.247`) и `1000105` (User-Agent) `curl` в тестах) являются ожидаемыми обнаружениями и не-неисправностями IRS. Хост не издает LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` in active и `Dnscache\Parameters\EnableMDNS=0`.
-  **Паритет**: `.gitattributes` фиксированный `*.ps1`, `*.cmd` и `*.rules` в CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` и `rules\local.rules` SHA-256 идентичен репозиторию.

## Обновление v3.0.0 — 76 правил, корреляция XDR и дорожная карта Snort 3 / Suricata

- **+20 новых правил (`SID 1000114`–`1000133`), проверенных `snort -T`:** пассивное обнаружение обхода DoH TCP/UDP `443` и SNI, DNS-туннелирования UDP/TCP, утечки `.onion`, современных портов C2 (Cobalt Strike/Sliver/IRC), латерального движения WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) и всплесков NTP с выделенными фильтрами `event_filter` в `extras/snort/threshold.append`.
- **Интеграция с Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` в реальном времени считывает `C:\Snort\log\alert.ids` и коррелирует оповещения NIDS с событиями Sysmon, JA4 и DNS в графе Kill Chains.
- **Очистка остаточных ACE в ACL по областям:** `Set-FortressPathAcl` в `scripts/fortress-health.ps1` также удаляет любые остаточные явные SID (`S-1-5-21-...`) перед запуском `Assert-FortressSnortAcl`.
- **Задокументированное развитие (Issues `#20`–`#24`):** офлайн-батарея PCAP в CI, двусторонний конвейер Snort ↔ XDR ↔ AdGuard, обновлятор правил сообщества через Tor, сосуществование **Snort 3 Win64 Npcap** и **Suricata 7/8 (Linux/шлюз) с нативным JA4 + EVE JSON**.
