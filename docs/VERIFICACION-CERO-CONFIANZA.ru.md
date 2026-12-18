# Проверка Zero Trust: Чтобы проверить, что нет ничего ложного

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

иметь техническую уверенность в том, что **Крепость** Он защищает фактические пакеты, и он не просто показывает зеленые сообщения или отвечает из кэша, а просто внутренняя проверка: сочетает в себе автоматизированные наборы репозиториев с кэшем. **8 внешних и деструктивных эмпирических тестов** из **PowerShell как администратор**.

---

## 0. Автоматизированные люксы + фактическое моделирование падения

Сначала запустите включенные пакеты, добавив `-TestRecovery` в чек Snort, чтобы преднамеренно остановить `SnortIDS` и измерить его автоматическое восстановление Сторожевым псом:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

С этого момента запустите **8 независимых тестов** для проверки физической реальности системы без актов веры.

---

## 1. Отрицательный тест брандмауэра: Утечка DNS (должна пропустить)

Если брандмауэр ВПП действительно блокирует утечки за пределами AdGuard, любая прямая попытка публичного DNS или DoT / DoH за пределами **должна пропустить**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Что показывает **:** подтверждает, что `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` и `AdGuard_Block_Outbound_DOH_IPs_TCP` наносятся на ядро и отсекают любой стук. Если `8.8.8.8` ответил действительным IP, произошла утечка.

---

## 2. Эксклюзивное портовое свойство 53 и нулевые внешние соединения AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Что показывает **:** гарантирует, что `SharedAccess` (`svchost.exe`) не захватывал IPv4 `:53` и что `AdGuardHome.exe` не решает напрямую в Интернет (`9.9.9.9`, `1.1.1.1` и т. Д.), Но только против обратной связи (`127.0.0.1:5336` или `5350`).

---

## 3. Tor, фактический `.onion` и отсутствие IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Также откройте внешний оракул утечки как **`https://dnsleaktest.com`** (*Extended Test*) или **`https://ipleak.net`**:
*  **Что он показывает:** `check.torproject.org` Должен вернуться `"IsTor":true` с IP, отличным от вашего фактического домена подключения `.onion` Нужно вернуть синтетический IP внутри `10.192.0.0/10` (`AutomapHostsOnResolve`); и DNS-серверы, обнаруженные внешней сетью **никогда** Они могут принадлежать вашему внутреннему IAPA или вашему фактическому IP-адресу.

---

## 4. Тест без кэша (обход оперативной памяти), фактический DNSSEC и активная блокада

Поскольку оптимистичный кэш реагирует на `0 ms` для известных доменов, он использует домены, которые не могут быть искажены кэшем:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Введите `http://127.0.0.1:3000` - > **Consultation Record**: Вы увидите недавно созданный рандомизированный домен, маршрутизируемый `127.0.0.1:5336` и заблокированный `use-application-dns.net`. Если `dnssec-failed.org` вернет IP, валидация DNSSEC не будет выполняться.

---

## 5. Убедитесь, что браузеры не подключаются к системе с помощью DoH

* В **Chrome / Edge / Brave**: Откройте `chrome://policy`, `edge://policy` или `brave://policy` и подтвердите, что `DnsOverHttpsMode` используется с значением **`off`**.
* В **Firefox**: Введите `about:config` и убедитесь, что `network.trr.mode` действителен для `0` или `5` (делегирование разрешения AdGuard Home системы).

---

## 6. Активные процессы, параллельные драйверы (`Npcap` + `WinDivert`)

```powershell
# Procesos Node vivos (Centinela AI, Decoy DNS y Puente DoH/Tor)
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
  Select-Object ProcessId, CommandLine

# Coexistencia de drivers kernel sin conflicto
Get-CimInstance Win32_SystemDriver |
  Where-Object { $_.Name -in @('npcap', 'WinDivert') } |
  Select-Object Name, State, Status

# Comprobar actividad reciente real con marcas de tiempo actuales
Get-Content C:\AdGuardHome\logs\decoy.log -Tail 5
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 5
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

*  **Что он показывает:** `npcap` и `WinDivert` должны быть показаны одновременно как `Running`; `decoy.log` Показать недавний шум *дрожь* из `20–55 s` и `watchdog.heartbeat` Обновить каждый ~ `30 s` (`< 120 s`).

---

## 7. Реакционный захват Snort IRS, рост `alert.ids` и оповещение DPAPI через Tor

Не проверяйте статус `Running` на `SnortIDS`: Запускает новое реальное событие в вашу физическую сеть и проверяет точное увеличение байтов и появление уведомления шифра:

```powershell
$log = 'C:\Snort\log\alert.ids'
$antes = if (Test-Path $log) { (Get-Item $log).Length } else { 0 }

# Ping ICMP real a tu router (dispara SID 1000010 en el adaptador fisico)
$gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
ping.exe -n 2 $gw | Out-Null
Start-Sleep -Seconds 2

$despues = (Get-Item $log).Length
Write-Host "alert.ids: $antes -> $despues bytes"
Get-Content $log -Tail 5

# Confirmar secreto DPAPI cifrado en notify.env (no en claro) y probar envio real ntfy
Get-Content C:\Snort\etc\notify.env
powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
```

* Что показывает **:** `alert.ids` увеличивает свой размер одновременно со временем оборудования, `notify.env` хранит зашифрованный URL с префиксом `DPAPI:` (`LocalMachine`) и получает на ваше устройство уведомление, отправленное через Tor SOCKS5.

---

## 8. Деструктивный тест на самооздоровление и целостность

```powershell
# 1) Validar hashes SHA-256 de todos los scripts y binarios frente a fortress.manifest.json
powershell.exe -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Verify -TargetDir C:\AdGuardHome

# Comparar hash del binario AdGuardHome.exe frente al registro base
(Get-FileHash C:\AdGuardHome\AdGuardHome.exe -Algorithm SHA256).Hash
Get-Content C:\AdGuardHome\data\adguard-home.sha256

# 2) Parar SnortIDS manualmente y observar la recuperacion automatica del Watchdog (< 40 s)
Stop-Service SnortIDS -Force
Get-Content C:\AdGuardHome\watchdog.log -Tail 10 -Wait
```

* менее чем **30-40 секунд**, `watchdog.log` Записать падение и повторно активировать `SnortIDS` само по себе`Ctrl+C` уходить `-Wait`Также вы можете проверить `Stop-Service tor -Force` и подтвердить, что `watchdog.ps1` повышает его после обнаружения 2 последовательных неисправностей `9050` Порт.
