# Совместимость по редакциям Windows и при подключении по Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Этот документ объясняет, какие модули крепости включаются в **Windows Home,
Pro, Education и Enterprise**, что пропускается в каждой из них и всё ли
работает при подключении компьютера по **кабелю Ethernet** вместо Wi-Fi.

> **Кратко:** ядро DNS/Tor/брандмауэра/аварийного переключения (failsafe)/сторожевого таймера (watchdog) идентично во всех
> редакциях. Меняется только встроенное усиление защиты Windows, которое можно добавить поверх.
> Home остаётся на базовом профиле; Pro, Education и Enterprise добавляют модули аудита
> и проверок, но никогда не выполняют автоматическую блокировку приложений.

---

## 1. Как определяется редакция

Установщик считывает реальную редакцию из реестра Windows и вычисляет
профиль:

```powershell
# Посмотреть профиль, ничего не меняя
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Для определения используются:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` и `UBR`
- `[Environment]::Is64BitOperatingSystem`

Распознаваемые редакции:

| Редакция Windows | Обычный EditionID | Профиль | Уровень (`Tier`) |
|---|---|---|---|
| Home / Core / Single Language | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro for Workstations | `ProfessionalWorkstation` | Pro | 2 |
| Pro Education | `ProfessionalEducation` | Pro | 2 |
| Education | `Education`, `EducationN` | Education | 3 |
| Enterprise | `Enterprise`, `EnterpriseN` | Enterprise | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Enterprise | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Enterprise | 4 |
| Windows Server | `ServerStandard`, `ServerDatacenter` и т. д. | Enterprise | 4 (официально не поддерживается) |
| Неизвестная редакция | — | Home (минимальный) | 1 |

`Windows 10` и `Windows 11` различаются по номеру сборки (`22000` и выше —
Windows 11). Версия (`22H2`, `23H2`, `24H2`, `26H2`...) отображается, но не
меняет профиль: решающую роль играют редакция и реальные возможности
системы.

### Принудительный выбор профиля

Для тестирования или контролируемой установки можно запросить конкретный профиль:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Принудительный выбор **не создаёт несуществующие возможности**: если на Windows Home принудительно указать
Enterprise, модули, которые Home не поддерживает, всё равно будут пропущены. Принудительно заданный
профиль лишь определяет, какие из доступных модулей система попытается применить.

Кроме того, запрошенный профиль **никогда не превышает реальную редакцию**: фактический
`Tier` ограничивается уровнем обнаруженной редакции, а профиль отображается как
`Enterprise (forced, limited to Advanced)`. Таким образом, каждая машина блокирует
профили, которые к ней не относятся, даже если параметр передан вручную:

| Реальная редакция | Профили, которые можно запустить | Профили, которые ограничиваются |
|---|---|---|
| Home | Home (Basic) | Pro, Education и Enterprise |
| Pro | Home и Pro (до Advanced) | Education и Enterprise |
| Education | Home, Pro и Education (до Education) | Enterprise |
| Enterprise | Все (до Enterprise) | — |

Чтобы проверить это, ничего не меняя:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

На машине с Home, Pro или Education в выводе будет показано
`EnterpriseReport: Not available on this Windows edition` и ограниченный `Tier` в
заголовке профиля.

---

## 2. Матрица модулей

Обозначения: ✅ применяется или проверяется; — пропускается.

| Модуль | Home | Pro | Education | Enterprise | Что делает |
|---|:---:|:---:|:---:|:---:|---|
| **Ядро DNS/Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, `.onion` DNSPort, фильтры, кэш, брандмауэр против утечек, failsafe, watchdog, DoH в браузерах и ACL для `.env`. |
| **Журналирование брандмауэра** | — | ✅ | ✅ | ✅ | Включает ведение журнала заблокированных пакетов для профилей Domain/Private/Public. |
| **Журналирование DNS-клиента** | — | ✅ | ✅ | ✅ | Включает канал `Microsoft-Windows-DNS-Client/Operational` для диагностики. |
| **Defender в режиме аудита** | — | ✅ | ✅ | ✅ | ASR, Network Protection и Controlled Folder Access в режиме **аудита** (`audit`), без блокировки приложений. |
| **App Control/WDAC** | — | ✅ | ✅ | ✅ | Проверяет наличие активных политик `.cip`; не изменяет их. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Проверяет состояние шифрования; не включает BitLocker и не создаёт ключи. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Проверяет доступность компонентов; не устанавливает их. |
| **AppLocker** | — | — | ✅ | ✅ | Проверяет службу и политики; не блокирует приложения. |
| **Credential Guard** | — | — | ✅ | ✅ | Проверяет VBS/Credential Guard; не меняет параметры загрузки. |
| **Application Guard** | — | — | ✅ | ✅ | Проверяет, установлен ли компонент; не включает его. |
| **Отчёт Enterprise** | — | — | — | ✅ | Формирует `edition-hardening.report.json` со всеми состояниями и результатами аудита. |

### Почему в Home нет модулей Pro

Это не искусственное ограничение: в Windows Home отсутствуют редактор локальных групповых
политик (`gpedit.msc`), AppLocker, Credential Guard, полноценный BitLocker, Hyper-V
и Windows Sandbox. Также она не поддерживает правила ASR Defender в том же
объёме, что и Pro/Enterprise. Ядро крепости ни от чего из этого не зависит, поэтому Home
прекрасно работает с базовым профилем.

### Почему в Pro нет AppLocker и Credential Guard

Microsoft оставляет AppLocker и Credential Guard только для **Education и
Enterprise**. В Pro есть App Control/WDAC, BitLocker, Hyper-V, Sandbox и
правила ASR/NP/CFA в режиме аудита; поэтому её профиль называется «Advanced», а не
«Enterprise».

Controlled Folder Access также существует в Home, но модуль аудита включается начиная с
Pro, чтобы не менять базовый профиль Home. В режим блокировки он не переводится
ни в одной редакции.

### Что именно применяется

- **Журналирование брандмауэра**: изменяет `LogBlocked` и максимальный размер журнала. Предыдущее
  значение сохраняется для `-Undo`.
- **Журналирование DNS-клиента**: включает канал событий. Признак того, был ли он активен, сохраняется
  для `-Undo`.
- **Defender в режиме аудита**: если Defender активен, добавляет правила ASR в режиме `AuditMode`,
  включает Network Protection в режиме аудита (`2`) и Controlled Folder Access в
  режиме аудита (`2`). Он **не** переводит ничего в режим блокировки.
- **AppLocker, App Control/WDAC, Credential Guard, BitLocker, Hyper-V, Sandbox и
  Application Guard**: только чтение. Их состояние отражается в отчёте и не изменяется.
- **Отчёт Enterprise**: JSON с профилем, применёнными модулями, пропущенными модулями,
  снятыми показателями и предупреждениями.

---

## 3. Что меняется в каждой редакции

### Windows Home — базовый профиль (`Basic`)

- Полное ядро: локальный DNS, Tor, DoH, `.onion`, фильтры, брандмауэр, failsafe, watchdog,
  DoH в браузерах и ACL для учётных данных.
- Без модулей аудита Windows.
- Это рекомендуемый профиль для домашних компьютеров: меньшая поверхность изменений и те же
  гарантии DNS.

### Windows Pro — расширенный профиль (`Advanced`)

- Всё, что есть в Home.
- Журналирование брандмауэра и DNS-клиента для диагностики блокировок.
- Аудит Defender (ASR/NP/CFA) без блокировок.
- Проверки App Control/WDAC, BitLocker и Hyper-V/Sandbox.

### Windows Education — профиль Education

- Всё, что есть в Pro.
- Проверки AppLocker, Credential Guard и Application Guard.
- Полезно на учебных компьютерах, где уже настроены политики приложений.

### Windows Enterprise — профиль Enterprise

- Всё, что есть в Education.
- Сводный отчёт `edition-hardening.report.json`.
- Показывает состояние расширенного аудита и каждой функции.
- Не включает AppLocker/WDAC/Credential Guard автоматически: в корпоративной среде такие
  политики должны разворачиваться через Intune/GPO и предварительно тестироваться.

### Особые редакции

- **Pro for Workstations**: те же возможности для крепости, что и у Pro.
- **Pro Education**: обрабатывается как Pro; наличие AppLocker/Credential Guard не гарантируется.
- **Enterprise LTSC / IoT Enterprise**: профиль Enterprise; некоторые необязательные компоненты
  (Application Guard, Store) могут быть не установлены. В отчёте это отображается как
  `not found`.
- **Windows Server**: определяется как Enterprise, но проект рассчитан на
  настольные Windows 10/11. Работа GoodbyeDPI и настольных модулей не гарантируется.

---

## 4. Как применяется и откатывается

Установщик автоматически вызывает:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Чтобы посмотреть, что он сделает, ничего не меняя:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Если вы предпочитаете установить только ядро и не трогать встроенное усиление защиты, используйте
`install_fortress.ps1 -SkipEditionHardening`. Простой установщик по умолчанию этого не делает:
в Home дополнительных модулей нет, а в Pro/Enterprise они
применяются в режиме аудита.

Чтобы откатить изменения брандмауэра, DNS-клиента и Defender:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Исходное состояние сохраняется в:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Машиночитаемый отчёт сохраняется в:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` также запускает `-Undo` автоматически. Если какое-либо изменение не удаётся
откатить, он сохраняет файл состояния для повторной попытки и выводит предупреждение.

---

## 5. Работает ли всё по Ethernet?

**Да.** Ядро крепости работает по кабелю Ethernet точно так же, как и по Wi-Fi. Ни одна
функция не зависит от беспроводного адаптера:

| Компонент | Зависимость от Ethernet |
|---|---|
| AdGuard Home | Слушает на `127.0.0.1:53` и `::1:53`; не зависит от физического интерфейса. |
| Tor SOCKS5 | Слушает на `127.0.0.1:9050`; трафик уходит через активное подключение — будь то Ethernet или Wi-Fi. |
| Tor DNSPort | Слушает на `127.0.0.1:5350`; разрешает `.onion` независимо от интерфейса. |
| Брандмауэр против утечек | Блокирует исходящие порты 53/UDP, 53/TCP, 853/TCP и 5353/UDP; действует на каждом интерфейсе. |
| Failsafe | Настраивает активные физические адаптеры, включая Ethernet. |
| Watchdog | Включает `Ethernet` в синхронизацию локального IP, если включена служба в LAN. |
| GoodbyeDPI | Работает на уровне WinDivert; не различает Ethernet и Wi-Fi. |
| DoH в браузере | Это политика браузера; от сети не зависит. |

### Как установщик настраивает Ethernet

1. Перечисляет адаптеры через `Get-NetAdapter` в состоянии `Up`.
2. Исключает те, которые выглядят как виртуальные или Hyper-V.
3. Назначает `127.0.0.1` в качестве IPv4 DNS на каждом активном физическом адаптере.
4. Очищает кэш DNS.
5. Failsafe проверяет настройки каждые две минуты и возвращает `127.0.0.1`, если DHCP или VPN
   их изменили.

Ручная проверка:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Если адаптер Ethernet отображается с адресом `127.0.0.1`, значит DNS идёт через
крепость.

### Особые случаи, о которых стоит знать

1. **Активен только виртуальный адаптер** (Hyper-V, VPN, Docker, WSL): установщик
   исключает виртуальные адаптеры. Если ни один физический адаптер не находится в состоянии `Up`, DNS не
   настраивается автоматически. Подключите кабель или настройте DNS вручную.
2. **Ethernet с captive-порталом или 802.1X**: адрес `127.0.0.1` может быть задан для DNS
   до того, как вы пройдёте аутентификацию. Если портал не загружается, отключитесь и подключитесь снова;
   failsafe восстановит конфигурацию. Вы также можете запустить `COMPROBAR.cmd`, чтобы
   посмотреть состояние.
3. **IPv6**: установщик настраивает IPv4 DNS (`127.0.0.1`). AdGuard слушает на
   `::1`, но Windows не получает `::1` в качестве IPv6 DNS автоматически. В сети **только с IPv6**
   нужно добавить его вручную:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
   В обычных сетях с двойным стеком (dual-stack) работает IPv4, а правила брандмауэра блокируют прямой
   IPv6 DNS, чтобы не было утечек.
4. **Роутер раздаёт собственный DNS**: установщик меняет DNS **этого
   ПК**, а не роутера. Другие устройства в локальной сети продолжат использовать DNS роутера. Чтобы
   защитить всю LAN, роутер должен указывать на AdGuard Home; это выходит за рамки
   данного репозитория.
5. **Несколько сетевых карт одновременно** (Ethernet + Wi-Fi): DNS настраивается на всех активных
   физических адаптерах. Конфликта нет: все они указывают на один и тот же локальный AdGuard.
6. **Сторонний VPN**: failsafe работает с физическими адаптерами; виртуальные адаптеры VPN
   не затрагиваются. Если VPN меняет DNS физического адаптера, а AdGuard
   отвечает, failsafe возвращает значение `127.0.0.1`, так как правила против утечек блокируют
   внешний DNS. Если вы хотите, чтобы VPN использовал AdGuard, также задайте в настройках VPN DNS-сервер
   `127.0.0.1`.

---

## 6. Быстрые вопросы

**Теряет ли Home функции приватности?** Нет. Она теряет встроенные модули усиления защиты Windows,
которых нет в Home (AppLocker, Credential Guard, BitLocker, Hyper-V и т. д.), но
сохраняет всё ядро DNS/Tor/брандмауэра/failsafe/watchdog.

**Является ли Enterprise более безопасной для самой крепости?** Она добавляет аудит и прозрачность, а не
большую анонимность DNS. Анонимность зависит от Tor и конфигурации AdGuard,
которые одинаковы во всех редакциях.

**Включается ли AppLocker в Enterprise?** Не автоматически. Проверяется только его
состояние. Включение AppLocker без протестированной политики может помешать запуску программ.

**Можно ли использовать Ethernet и Wi-Fi одновременно?** Да. Оба активных физических
адаптера указывают на `127.0.0.1`; локальный DNS-трафик всегда доходит до AdGuard.

**Меняет ли watchdog IP-адрес в `bind_hosts` при смене сети?** Только если вы
добавили IP локальной сети в `bind_hosts` в `AdGuardHome.yaml`. По умолчанию шаблон
слушает только loopback-адрес и не требует синхронизации IP.

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
