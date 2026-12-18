# Zero Trust Check: Um zu überprüfen, dass nichts falsch ist

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Um technische Sicherheit zu haben, dass **Die Festung** Es schützt tatsächliche Pakete und es zeigt nicht nur grüne Nachrichten oder reagiert aus dem Cache, sondern nur eine interne Überprüfung: kombiniert eine automatisierte Repository-Suite mit **8 externen und destruktiven empirischen Tests** von **PowerShell als Administrator**.

---

## 0. Automatisierte Suiten + tatsächliche Fallsimulation

Führen Sie zunächst die enthaltenen Suiten durch Hinzufügen von `-TestRecovery` zum Snort-Check aus, um `SnortIDS` absichtlich zu stoppen und die automatische Wiederherstellung durch den Watchdog zu messen:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Von hier aus laufen die **8 unabhängige Tests** die physische Realität des Systems ohne Glaubensakte zu bestätigen.

---

## 1. Negativer Firewall-Test: Erzwingen eines DNS-Lecks (muss fehlen)

Wenn die WFP-Firewall Lecks außerhalb von AdGuard wirklich blockiert, muss jeder direkte Versuch eines öffentlichen DNS oder DoT / DoH außerhalb von **** verpassen:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Was **zeigt:** bestätigt, dass `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` und `AdGuard_Block_Outbound_DOH_IPs_TCP` auf Kernel angewendet werden und jegliches Stampfen abschneiden. Wenn `8.8.8.8` mit einer gültigen IP reagierte, gab es ein Leck.

---

## 2. Exklusives Hafengelände 53 und keine direkten externen Verbindungen von AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Was **zeigt:** garantiert, dass `SharedAccess` (`svchost.exe`) nicht IPv4 `:53` entführt hat und dass `AdGuardHome.exe` nicht direkt im Internet (`9.9.9.9`, `1.1.1.1`, etc.) sondern nur gegen Loopback (`127.0.0.1:5336` oder `5350`) löst.

---

## 3. Tor, tatsächliches `.onion` und Abwesenheit von IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Öffnen Sie auch ein externes undichtes Orakel als **`https://dnsleaktest.com`** (*Extended Test*) oder **`https://ipleak.net`**:
* **Was es zeigt:** `check.torproject.org` muss `"IsTor":true` mit einer anderen IP als Ihrer eigentlichen Verbindungsdomäne zurückgeben `.onion` muss eine synthetische IP innerhalb von `10.192.0.0/10` (`AutomapHostsOnResolve`) zurückgeben; und DNS-Server, die vom externen Web **erkannt werden, niemals** Sie können zu Ihrer inländischen IAPA oder Ihrer tatsächlichen IP-Adresse gehören.

---

## 4. Test ohne Cache (RAM Memory Bypass), aktuelles DNSSEC und aktive Blockade

Da ein optimistischer Cache auf `0 ms` für bekannte Domänen reagiert, verwendet er Domänen, die nicht durch den Cache verzerrt werden können:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* `http://127.0.0.1:3000` eingeben - > **Konsultationsprotokoll**: Sie sehen, dass die neu generierte randomisierte Domain von `127.0.0.1:5336` geroutet und `use-application-dns.net` blockiert wird. Wenn `dnssec-failed.org` IP zurückgibt, wird die DNSSEC-Validierung nicht durchgeführt.

---

## 5. Überprüfen Sie, ob Browser nicht mit ihrem eigenen DoH in das System springen

* Bei **Chrome / Edge / Brave**: Öffnen Sie `chrome://policy`, `edge://policy` oder `brave://policy` und bestätigen Sie, dass `DnsOverHttpsMode` mit dem **`off`**-Wert angewendet erscheint.
* Unter **Firefox**: `about:config` eingegeben und verifiziert, dass `network.trr.mode` für `0` oder `5` gültig ist (Delegieren der AdGuard Home-Auflösung des Systems).

---

## 6. Aktive Prozesse, Paralleltreiber (`Npcap` + `WinDivert`) und lebende Protokolle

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

* **Was es zeigt:** `npcap` und `WinDivert` müssen gleichzeitig als `Running` angezeigt werden; `decoy.log` sollte aktuelles Rauschen mit *Jitter* von `20–55 s` und `watchdog.heartbeat` Upgrade alle ~ `30 s` (`< 120 s`).

---

## 7. Reactual Snort IRS Capture, `alert.ids` Wachstum und DPAPI Alarm über Tor

Überprüfen Sie nicht nur den `Running`-Status für `SnortIDS`: feuert ein neues reales Ereignis in Ihr physisches Netzwerk und überprüft den genauen Anstieg der Bytes und die Ankunft der Verschlüsselungsbenachrichtigung:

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

* Was **zeigt:** `alert.ids` erhöht seine Größe sofort mit der Zeit der Ausrüstung, `notify.env` speichert die verschlüsselte URL mit `DPAPI:` (`LocalMachine`) Präfix und erhält auf Ihrem Gerät die Benachrichtigung, die über Tor SOCKS5 gesendet wird.

---

## 8. Ein destruktiver Test der Selbsterholung und Integrität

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

* In weniger als **30-40 Sekunden** sollte `watchdog.log` den Fall aufzeichnen und `SnortIDS` selbst reaktivieren (`Ctrl+C`, um `-Wait` zu verlassen). Sie können auch `Stop-Service tor -Force` testen und bestätigen, dass `watchdog.ps1` es anhebt, nachdem Sie 2 aufeinanderfolgende Fehler am `9050`-Port erkannt haben.
