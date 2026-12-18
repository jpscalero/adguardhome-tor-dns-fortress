# Zero Trust check: Att kontrollera att ingenting är falskt

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

För att ha teknisk säkerhet att **Fästningen** Det skyddar faktiska paket och det visar inte bara gröna meddelanden eller svarar från cache, men bara en intern kontroll: kombinerar en automatiserad förvaringssvit med **8 externa och destruktiva empiriska tester** från **PowerShell som Administrator**.

---

## 0. Automatiserade sviter + faktisk fallsimulering

Först kör sviterna, genom att lägga till `-TestRecovery` till Snorts kontroll för att stoppa `SnortIDS` medvetet och mäta dess automatiska återhämtning av Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Härifrån, kör **8 oberoende tester** efter att validera systemets fysiska verklighet utan troshandlingar.

---

## 1. Negativa brandväggstest: Tvinga en DNS läcka (har att missa)

Om WFP brandväggen verkligen blockerar läckage utanför AdGuard, något direkt försök till offentliga DNS eller DoT / DoH utanför **måste missa**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Vad **visar:** bekräftar att `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` och `AdGuard_Block_Outbound_DOH_IPs_TCP` appliceras på kärnan och skär av alla pounding. Om `8.8.8.8` svarade med en giltig IP fanns det en läcka.

---

## 2. Exklusiv hamnfastighet 53 och noll AdGuards direkta externa anslutningar

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Vad **visar:** garanterar att `SharedAccess` (`svchost.exe`) inte kapade IPv4 `:53` och att `AdGuardHome.exe` inte direkt löser till Internet (`9.9.9.9`, `1.1.1.1`, etc) utan endast mot loopback (`127.0.0.1:5336` eller `5350`).

---

## 3. Tor, faktisk `.onion` och frånvaro av IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Öppna också en extern läckande orakel som **`https://dnsleaktest.com`** (*Extended Test*) eller **`https://ipleak.net`**:
* **Vad det visar:** `check.torproject.org` måste returnera `"IsTor":true` med en annan IP än din faktiska anslutningsdomän `.onion` måste returnera en syntetisk IP inuti `10.192.0.0/10` (`AutomapHostsOnResolve`); DNS-servrar som upptäckts av den externa webben **aldrig** De kan tillhöra din inhemska IAPA eller din faktiska IP-adress.

---

## 4. Test utan cache (RAM minne bypass), faktisk DNSSEC och aktiv blockad

Eftersom en optimistisk cache svarar på `0 ms` för kända domäner använder den domäner som inte kan snedvridas av cache:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Ange `http://127.0.0.1:3000` - > **Consultation Record**: du kommer att se den nyligen genererade randomiserade domänen som dirigeras av `127.0.0.1:5336` och `use-application-dns.net` blockerad. Om `dnssec-failed.org` returnerade IP, skulle DNSSEC validering inte utföras.

---

## 5. Kontrollera att webbläsare inte hoppa in i systemet med sin egen DoH

* På **Chrome / Edge / Brave**: Öppna `chrome://policy`, `edge://policy` eller `brave://policy` och bekräfta att `DnsOverHttpsMode` verkar tillämpas med **`off`** värde.
* På **Firefox**: in `about:config` och verifierade att `network.trr.mode` var giltigt för `0` eller `5` (delegera systemets AdGuard Home-upplösning).

---

## 6. Aktiva processer, parallella förare (`Npcap` + `WinDivert`) och levande loggar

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

* **Vad det visar:** `npcap` och `WinDivert` måste visas samtidigt som `Running`. `decoy.log` bör visa nytt buller med *jitter* av `20–55 s` och `watchdog.heartbeat` Uppgradera varje `30 s` (`< 120 s`).

---

## 7. Reactual Snort IRS capture, `alert.ids` tillväxt och DPAPI varning via Tor

Kontrollera inte bara `Running` status för `SnortIDS`: eldar en ny verklig händelse i ditt fysiska nätverk och verifierar den exakta ökningen av byte och ankomsten av chiffermeddelande:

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

* Vad **visar:** `alert.ids` ökar sin storlek samtidigt med tiden för utrustningen, `notify.env` lagrar den krypterade URL med `DPAPI:` (`LocalMachine`) prefix och tar emot till din enhet meddelandet skickas via Tor SOCKS5.

---

## 8. Ett destruktivt test av självåterhämtning och integritet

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

* På mindre än **30-40 sekunder** bör `watchdog.log` registrera fallet och aktivera `SnortIDS` själv (`Ctrl+C` för att lämna `-Wait`). Du kan också testa `Stop-Service tor -Force` och bekräfta att `watchdog.ps1` höjer den efter att ha upptäckt 2 på varandra följande fel på `9050`-porten.
