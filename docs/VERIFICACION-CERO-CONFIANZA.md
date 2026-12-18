# Comprobación Cero Confianza: Verificar que Nada es Falso

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Para tener certeza técnica de que **The Fortress** está protegiendo paquetes reales y no se limita a mostrar mensajes en verde ni a responder desde caché, no te bases solo en una comprobación interna: combina las suites automatizadas del repositorio con **8 pruebas empíricas externas y destructivas** desde **PowerShell como Administrador**.

---

## 0. Suites automatizadas + simulación real de caída

Ejecuta primero las suites incluidas, añadiendo `-TestRecovery` en la comprobación de Snort para detener `SnortIDS` intencionadamente y medir su recuperación automática por el Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

A partir de aquí, ejecuta las **8 pruebas independientes** siguientes para validar la realidad física del sistema sin actos de fe.

---

## 1. Prueba negativa de firewall: forzar una fuga DNS (debe fallar)

Si el cortafuegos WFP realmente bloquea las fugas fuera de AdGuard, cualquier intento directo hacia DNS públicos o DoT/DoH externos **tiene que fallar**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **Qué demuestra:** confirma que `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` y `AdGuard_Block_Outbound_DOH_IPs_TCP` están aplicadas en kernel y cortan cualquier puenteo. Si `8.8.8.8` responde con una IP válida, existe una fuga.

---

## 2. Propiedad exclusiva del puerto 53 y cero conexiones externas directas de AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **Qué demuestra:** garantiza que `SharedAccess` (`svchost.exe`) no secuestró IPv4 `:53` y que `AdGuardHome.exe` no resuelve directamente hacia Internet (`9.9.9.9`, `1.1.1.1`, etc.), sino únicamente contra loopback (`127.0.0.1:5336` o `5350`).

---

## 3. Prueba ciega de anonimato Tor, `.onion` real y ausencia de DNS del ISP

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Además, abre en tu navegador un oráculo externo de fugas como **`https://dnsleaktest.com`** (*Extended test*) o **`https://ipleak.net`**:
* **Qué demuestra:** `check.torproject.org` debe devolver `"IsTor":true` con una IP distinta a tu conexión real; el dominio `.onion` debe devolver una IP sintética dentro de `10.192.0.0/10` (`AutomapHostsOnResolve`); y los servidores DNS detectados por la web externa **nunca** pueden pertenecer a tu ISP doméstico ni a tu dirección IP real.

---

## 4. Prueba sin caché (bypass de memoria RAM), DNSSEC real y bloqueo activo

Como la caché optimista responde en `0 ms` para dominios conocidos, usa dominios imposibles de falsear en caché:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Entra a `http://127.0.0.1:3000` -> **Registro de consultas**: verás aparecer el dominio aleatorio recién generado enrutado por `127.0.0.1:5336`, y `use-application-dns.net` bloqueado. Si `dnssec-failed.org` devolviera IP, la validación DNSSEC no estaría actuando.

---

## 5. Verificar que los navegadores no saltan al sistema con su propio DoH

* En **Chrome / Edge / Brave**: abre `chrome://policy`, `edge://policy` o `brave://policy` y confirma que `DnsOverHttpsMode` aparece aplicado con valor **`off`**.
* En **Firefox**: entra en `about:config` y verifica que `network.trr.mode` vale `0` o `5` (delegando la resolución en AdGuard Home del sistema).

---

## 6. Procesos activos, drivers paralelos (`Npcap` + `WinDivert`) y logs vivos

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

* **Qué demuestra:** `npcap` y `WinDivert` deben figurar simultáneamente como `Running`; `decoy.log` debe mostrar ruido reciente con *jitter* de `20–55 s` y `watchdog.heartbeat` actualizarse cada ~`30 s` (`< 120 s`).

---

## 7. Captura real de Snort IDS, crecimiento de `alert.ids` y alerta DPAPI vía Tor

No te limites a comprobar el estado `Running` de `SnortIDS`: dispara un evento real nuevo en tu red física y verifica el aumento exacto en bytes y la llegada de la notificación cifrada:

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

* **Qué demuestra:** `alert.ids` incrementa su tamaño en el acto con la hora del equipo, `notify.env` almacena la URL cifrada con prefijo `DPAPI:` (`LocalMachine`) y recibes en tu dispositivo la notificación enviada a través de Tor SOCKS5.

---

## 8. Prueba destructiva de autorrecuperación e integridad SHA-256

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

* En menos de **30–40 segundos**, `watchdog.log` debe registrar la caída y reactivar `SnortIDS` por sí solo (`Ctrl+C` para salir de `-Wait`). También puedes probar `Stop-Service tor -Force` y confirmar que `watchdog.ps1` lo levanta tras detectar 2 fallos consecutivos en el puerto `9050`.
