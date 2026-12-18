# Проверка с нулевым доверием: доказываем, что всё работает по-настоящему

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Чтобы быть на 100% уверенным, что **Fortress** обеспечивает защиту реального сетевого трафика, а не просто выводит зелёные галочки или отдаёт устаревшие ответы из кэша, объедините наборы тестов репозитория с этими **8 независимыми, эмпирическими и деструктивными проверками** из окна **PowerShell с повышенными привилегиями (Администратор)**.

---

## 0. Автоматический базовый уровень + тест восстановления после сбоя в реальном времени

Сначала запустите оба встроенных набора проверки, передав `-TestRecovery` в `verify_snort.ps1`, чтобы `SnortIDS` был намеренно остановлен и было замерено время до его перезапуска через Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Затем выполните **8 независимых проверок** ниже, чтобы убедиться в фактическом применении правил, не полагаясь только на внутренние утверждения.

---

## 1. Негативное доказательство брандмауэра: попытка утечки DNS (должна завершиться ошибкой)

Если правила Windows Filtering Platform (WFP) действительно активны, любая прямая исходящая попытка DNS, DoT или публичного DoH **должна завершиться ошибкой**:

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **Что это доказывает:** подтверждает, что правила `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` и `AdGuard_Block_Outbound_DOH_IPs_TCP` активно применяются на уровне ядра. Если `8.8.8.8` возвращает A-запись, путь утечки открыт.

---

## 2. Эксклюзивное владение портом 53 и отсутствие прямых внешних подключений от AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **Что это доказывает:** исключает перехват IPv4 `:53` службой `SharedAccess` (`svchost.exe`) и доказывает, что `AdGuardHome.exe` отправляет запросы строго через loopback (`127.0.0.1:5336` или `5350`), и никогда напрямую на сторонние IP-адреса.

---

## 3. Слепое доказательство выхода через Tor, живое разрешение `.onion` и внешний оракул утечек DNS

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Также откройте в браузере **`https://dnsleaktest.com`** (*Extended test*) или **`https://ipleak.net`**:
* **Что это доказывает:** `check.torproject.org` должен вернуть `"IsTor":true` с выходным IP, отличным от IP вашего интернет-провайдера; запрос `.onion` должен вернуть синтетический IP из диапазона `10.192.x.x` (`AutomapHostsOnResolve`); а внешние сайты проверки утечек никогда не должны показывать DNS-резолвер вашего провайдера или домашний IP.

---

## 4. Обход кэша, живой сбой проверки DNSSEC и активная блокировка правилами

Поскольку оптимистичный кэш в ОЗУ отвечает на повторяющиеся домены за `0 ms`, проверяйте запросами, которые невозможно подделать из кэша:

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Откройте `http://127.0.0.1:3000` -> **Query log**: убедитесь, что случайный поддомен только что разрешился через `127.0.0.1:5336`, а `use-application-dns.net` был заблокирован. Если `dnssec-failed.org` возвращает IP-адрес, проверка DNSSEC не применяется.

---

## 5. Проверка, что браузеры не могут обойти DNS Windows через встроенный DoH

* В **Chrome / Edge / Brave**: откройте `chrome://policy`, `edge://policy` или `brave://policy` и убедитесь, что `DnsOverHttpsMode` имеет значение **`off`**.
* В **Firefox**: откройте `about:config` и убедитесь, что `network.trr.mode` имеет значение `0` или `5`.

---

## 6. Живые фоновые процессы, параллельные драйверы ядра (`Npcap` + `WinDivert`) и активные журналы

```powershell
# Active Node daemons (AI Sentinel, Decoy DNS and DoH/Tor Bridge)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Kernel drivers coexisting without conflict
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Fresh timestamps proving real ongoing execution
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

* **Что это доказывает:** как `npcap`, так и `WinDivert` должны показывать статус `Running`; `decoy.log` должен фиксировать свежую активность каждые `20–55 s`, а возраст `watchdog.heartbeat` должен оставаться `< 120 s`.

---

## 7. Живой захват пакетов Snort IDS, рост размера `alert.ids` в байтах и тест push-уведомлений DPAPI/Tor

Не полагайтесь только на то, что `SnortIDS` показывает статус `Running`: сгенерируйте свежий реальный сетевой трафик и подтвердите точный рост в байтах, а также доставку зашифрованного push-уведомления:

```powershell
$log = 'C:\Snort\log\alert.ids'
$before = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Real ICMP ping to default gateway (triggers SID 1000010 on the physical adapter)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$after = (Get-Item $log).Length
Write-Host "alert.ids: $before -> $after bytes"
Get-Content $log -Tail 5

# Confirm DPAPI ciphertext inside notify.env (no plaintext secret) and trigger live ntfy push
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* **Что это доказывает:** `alert.ids` немедленно увеличивается на диске с актуальными метками времени, `notify.env` хранит шифротекст с префиксом `DPAPI:` (`LocalMachine`), а ваш телефон получает тестовое оповещение, отправленное через Tor SOCKS5.

---

## 8. Деструктивное самовосстановление и тест криптографической целостности SHA-256

```powershell
# 1) Verify SHA-256 hashes of all deployed scripts/binaries against fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Compare AdGuardHome.exe hash against baseline record
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Manually kill SnortIDS and watch watchdog.log recover it automatically (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* В течение **30–40 секунд** `watchdog.log` должен зафиксировать сбой и автоматически перезапустить `SnortIDS` (`Ctrl+C` выходит из режима `-Wait`). Вы можете провести ту же деструктивную проверку с помощью `Stop-Service tor -Force` и проследить, как `watchdog.ps1` восстановит его после двух неудачных проверок порта `9050`.

---

## Обновление v2.2.9

Этот перевод основан на версии 2.2.3 из локальной резервной копии. Изменения 2.2.4–2.2.9 (установщик с проверкой SHA-256/Authenticode, уведомления Snort fail-closed через Tor, устойчивый DNS failsafe, 55 правил Snort и 12 языков) описаны в [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
