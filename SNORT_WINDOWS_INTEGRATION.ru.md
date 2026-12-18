# Нативная интеграция Snort 2.9.x IDS в Windows 11 («The Fortress»)

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Статус:** Проверенная и работающая интеграция в пассивном режиме IDS на Windows 11 Pro без вмешательства в работу AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) или GoodbyeDPI (`WinDivert64.sys`).

---

## 1. Развёрнутые версии и компоненты

| Компонент | Проверенная версия / сборка | Путь / служба |
| :--- | :--- | :--- |
| **Операционная система** | Microsoft Windows 11 Pro `10.0.26300` (64-разрядная) | Хост Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-разрядная) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Служба `GoodbyeDPI` (`Running`, сосуществует с `npcap`) |
| **AdGuard Home** | Привязан исключительно к `127.0.0.1:53` и `::1:53` (TCP/UDP) | Служба `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | Служба `tor` (`Running`) |

---

## 2. Карта путей, служб и запланированных задач

### Файлы репозитория

- **Установщик и интегратор Snort:** `scripts/setup-snort.ps1` (автоматически определяет активный адаптер LAN, подсеть, локальный IP, шлюз и путь NPF; поддерживает `-DryRun` и `-Undo`).
- **Шаблон конфигурации:** `config/snort.conf.template` (генерирует `C:\Snort\etc\snort.conf`).
- **Версионируемые локальные правила:** `config/local.rules` (27 активных однострочных правил, SID `1000001`–`1000081`, с использованием переменных `$HOME_NET`, `$LOCAL_IP` и `$GATEWAY_IP`).
- **Безопасный наблюдатель push-уведомлений (`ntfy`):** `scripts/snort-notify.ps1` (развёртывается в `C:\Snort\snort-notify.ps1`).
- **Ротация журналов:** `scripts/snort-logrotate.ps1` (развёртывается в `C:\Snort\snort-logrotate.ps1`).
- **Сторожевой механизм The Fortress:** `scripts/watchdog.ps1` (развёртывается в `C:\AdGuardHome\watchdog.ps1`).
- **Проверка в 1 клик:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Полный откат:** `revert_snort.ps1`.

### Рабочие файлы (`C:\Snort` и `C:\AdGuardHome`)

- **Исполняемый файл Snort:** `C:\Snort\bin\snort.exe` (32-разрядные DLL WinPcap, входящие в установщик Snort, были перемещены в `C:\Snort\bin\legacy-x86-winpcap-bak\`, чтобы вместо них загружались x64 DLL Npcap).
- **Конфигурация:** `C:\Snort\etc\snort.conf` (исходная резервная копия в `C:\Snort\etc\snort.conf.orig`).
- **Локальные правила:** `C:\Snort\rules\local.rules`.
- **Препроцессоры:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` и `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Журнал оповещений (источник истины):** `C:\Snort\log\alert.ids`.
- **Ротированные архивы:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Конфигурация ntfy, зашифрованная DPAPI:** `C:\Snort\etc\notify.env` (ACL ограничен только чтением для `SYSTEM`, `Administrators` и `LOCAL SERVICE` / `S-1-5-19`).
- **Журнал наблюдателя:** `C:\Snort\log\notify\snort-notify.log`.
- **Резервная копия до Snort и манифест:** `C:\AdGuardHome\backup-pre-snort\` и `C:\AdGuardHome\fortress.manifest.json`.

### Службы и запланированные задачи

- **Служба Windows `SnortIDS`** (NSSM, `Automatic`, зависимость `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Задача `Snort_Notify_Watcher`**: запускает `C:\Snort\snort-notify.ps1` при старте системы от имени учётной записи с минимальными привилегиями `S-1-5-19` (`LOCAL SERVICE`, автоматический перезапуск при сбое, чтение через `FileShare.ReadWrite | Delete`, дедупликация 20 с для общих событий / 60 с для обнаружения, ограничение всплесков 6 push-уведомлений за 15 с с пакетной группировкой событий).
- **Задача `Snort_LogRotate`**: запускает `C:\Snort\snort-logrotate.ps1` ежедневно в `03:30` и каждые `6 h` (ротирует и архивирует в zip `alert.ids`, когда размер `> 10 MB` или при `-Force`, хранит 14 архивов `.zip`, удаляет дампы пакетов `snort.log.*` старше `24 h`).
- **Задача `AdGuardHome_Fortress_Watchdog`**: отслеживает `SnortIDS`, процесс `snort.exe`, наличие/рост `C:\Snort\log\alert.ids` и процесс `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Развёртывание на новой машине

1. Установите **Npcap** (со включённой опцией *Loopback Support*, не затрагивая `WinDivert`) и **Snort 2.9.x Win64** в `C:\Snort` (при отсутствии можно передать пути к локальным установщикам через параметры).
2. Запустите от имени администратора:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Проверьте всё, дважды щёлкнув по **`COMPROBAR_SNORT.cmd`** (или запустив `verify_snort.ps1`).

---

## 4. Интерфейсы NPF и ограничения Windows 11

Релевантный вывод `snort -W` (требует наличия `C:\Windows\System32\Npcap` и `C:\Snort\bin` в системной переменной `PATH`):

| Роль | Типовой интерфейс | Путь NPF | Назначение |
| :---: | :--- | :--- | :--- |
| **Основной** | Активный физический адаптер (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **Служба `SnortIDS`**: подсеть `<SUBRED_LAN>`, исходящий трафик, утечки DNS/DoT, обнаружение в LAN |
| **Опциональный** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **По запросу**: трафик `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, локальные тесты к `<IP_LOCAL>`) |

### Технические примечания и задокументированные ограничения

1. **32-разрядные DLL в официальном установщике Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` устанавливает 64-разрядные `snort.exe` и `lib\`, но помещает 32-разрядные `wpcap.dll`, `Packet.dll`, `WanPacket.dll` и `npptools.dll` в `C:\Snort\bin\`. Перемещение их в `legacy-x86-winpcap-bak\` и добавление `C:\Windows\System32\Npcap` в начало `PATH` и `AppEnvironmentExtra` гарантирует, что Snort загружает подлинные 64-разрядные DLL Npcap (`1.89`), не затрагивая `WinDivert`.
2. **Аппаратная разгрузка контрольных сумм (Checksum offload) на сетевых адаптерах Windows:** `snort.conf.template` задаёт `config checksum_mode: none`, чтобы исходящие пакеты, перехваченные Npcap до аппаратного расчёта контрольных сумм, не отбрасывались Snort молча.
3. **Трафик петли (`127.0.0.1`) и локальные подключения к `<IP_LOCAL>`:** в Windows подключения самого хоста к `127.0.0.1` или собственному IP проходят через `\Device\NPF_Loopback`, а не через физический сетевой адаптер. Постоянная служба отслеживает физический адаптер, чтобы избежать постоянного шума от `decoy_dns.js` / `doh-tor-bridge.js` и конкуренции за запись в `alert.ids`. Для инспекции loopback по запросу:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Неразборчивый режим (Promiscuous mode) на Wi-Fi (802.11 Managed Mode):** при использовании Npcap на Wi-Fi (`Dot11Support=0`) Snort пассивно перехватывает реальный сторонний **многоадресный/широковещательный трафик и трафик уровня 2** в LAN (подтверждено по сторонним кадрам IPv4/IPv6 mDNS на `224.0.0.251:5353` / `ff02::fb:5353`). В инфраструктурном режиме 802.11 без Monitor Mode или проводного Ethernet прошивка Wi-Fi отбрасывает одноадресный трафик, адресованный исключительно другим MAC-адресам в LAN.
5. **Взаимодействие с брандмауэром Windows (WFP) и AdGuard Home:**
   - Правила `AdGuard_Block_Outbound_DNS_UDP/TCP` блокируют исходящий DNS на уровне WFP до того, как он достигнет LWF-драйвера Npcap; Snort служит вторым уровнем обнаружения на случай отключения или обхода брандмауэра.
   - AdGuard Home блокирует настроенные домены, возвращая `0.0.0.0` на уровне DNS (`127.0.0.1:53`); если клиент пытается выполнить прямое HTTP/HTTPS-подключение по IP с отслеживаемым заголовком `Host` или SNI, Snort всё равно обнаружит его даже при активном `GoodbyeDPI`.

---

## 5. Сводка правил в `config/local.rules`

| SID | Протокол / поток | Описание / сообщение |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP (`any`, `53`, `80,443,8080`) | Доступ к `facebook` (HTTP/SNI/DNS) и отслеживаемым доменам (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) и внешние ping-запросы |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, полезная нагрузка `Nmap`) и сканирование LAN |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"` (`content:"wpad"; nocase;`) |
| `1000080`–`1000081` | TCP | Утечки DoT (`853`) вне Tor и внешние зондирования внутренних портов Fortress (`3000,5335,5336,5350,9050,9051`) |

---

## 6. Результаты проверки

| # | Обязательная проверка | Результат | Зафиксированные свидетельства |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` и `snort -W` | **ПРОЙДЕНО** | `Version 2.9.20-WIN64 GRE (Build 82)` · перечислено 10 интерфейсов NPF (физический адаптер + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **ПРОЙДЕНО** | `27 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Правило ICMP (`ping` до шлюза) | **ПРОЙДЕНО** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` записано в `C:\Snort\log\alert.ids` |
| 3b | Правила Nmap (SYN, FIN, XMAS, NULL, Payload) и SSH `:22` | **ПРОЙДЕНО** | `SID 1000020`, `1000030` сработали по TCP-сокету на `\Device\NPF_Loopback`; `SID 1000020`–`1000027`, `1000030`, `1000081` сработали на физическом адаптере (`alert.ids`) через L2-кадры `wpcap.dll` |
| 3c | Правило RDP (`:3389`) | **ПРОЙДЕНО** | `SID 1000040`: `"Intento de conexión RDP"` сработало по TCP-сокету на физическом адаптере и Loopback |
| 3d | Отслеживаемые домены (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **ПРОЙДЕНО** | `SID 1000001`, `1000003`, `1000004`, `1000005` сработали по HTTP TCP `:80` и `SID 1000002` (DNS UDP `:53`) на Loopback |
| 3e | Утечки DNS (`:53`) и DoT (`:853`) | **ПРОЙДЕНО** | Брандмауэр WFP блокирует исходящий сокет UDP `:53` до достижения физического адаптера; `SID 1000050`, `1000051` и `1000080` подтверждены в `alert.ids` через `wpcap.dll` |
| 3f | Локальное обнаружение и WPAD | **ПРОЙДЕНО** | `SID 1000060` (пассивный mDNS в LAN), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` и `SID 1000071` (WPAD UDP/TCP) записаны в `alert.ids` |
| 4 | Неразборчивый режим / сторонний трафик LAN | **ПРОЙДЕНО (ограничение 802.11)** | Пассивно перехвачены сторонние многоадресные кадры IPv4/IPv6 mDNS; сторонний одноадресный трафик 802.11 ограничен прошивкой Wi-Fi без Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` и ротация | **ПРОЙДЕНО** | `alert.ids` активен и растёт во время тестов; проверены `snort-logrotate.ps1` (`ExitCode: 0`) и zip-архив `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | Постоянная служба Windows и Watchdog | **ПРОЙДЕНО** | `SnortIDS` (`Automatic`, `Running`); после `Stop-Service SnortIDS -Force` скрипт `watchdog.ps1` восстановил её за **4 с** и записал `SNORT_RESTART`; `integrity-check.ps1 -Verify` OK (`49` файлов) |
| 7 | Безопасные push-уведомления (`ntfy`) | **ПРОЙДЕНО** | Ручной тест (`snort-notify.ps1 -Test`) и реальные оповещения доставлены через `tor-socks5` (с резервным прямым HTTPS); ограничение всплесков 6 отправок/`15 s` и `20 s`/`60 s` на SID; внутренние IP маскируются (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Сосуществование с The Fortress и задержка | **ПРОЙДЕНО** | `test_fortress.ps1` **28/28 OK** и `verify_snort.ps1` **28/28 OK**; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` в состоянии `Running`; локальный DNS `40 ms` (без кеша) / `1 ms` (из кеша); выходной узел Tor `223 ms` |

---

## 7. Управление защищённым каналом ntfy и ротация темы

Случайная тема с высокой энтропией (`fortress-snort-<32 hex>`) зашифрована с помощью **DPAPI (`LocalMachine`)** внутри `C:\Snort\etc\notify.env` и никогда не записывается в журналы или исходный код.

- **Просмотреть текущий URL подписки** (только от имени администратора, для подписки в мобильном приложении `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Криптографически сменить тему** (генерирует новую 128-битную тему, повторно шифрует `notify.env` и перезапускает наблюдатель):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Отправить ручное тестовое push-уведомление:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Полный откат

Чтобы полностью удалить интеграцию Snort (службы, запланированные задачи, процесс наблюдателя, добавленные записи `PATH`, папку `C:\Snort` и восстановить исходные `watchdog.ps1` + `fortress.manifest.json`), не затрагивая `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` или `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
