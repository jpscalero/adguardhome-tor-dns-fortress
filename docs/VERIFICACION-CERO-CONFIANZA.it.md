# Zero Trust check: Per controllare che nulla sia falso

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Per avere certezza tecnica che **La Fortezza** Sta proteggendo i pacchetti effettivi e non sta solo mostrando messaggi verdi o rispondendo dalla cache, ma solo un controllo interno: combina una suite di repository automatizzata con **8 test empirici esterni e distruttivi** da **PowerShell come amministratore**.

---

## 0. Suite automatizzate + simulazione di caduta effettiva

Prima eseguire le suite incluse, aggiungendo `-TestRecovery` al controllo di Snort per fermare `SnortIDS` deliberatamente e misurare il suo recupero automatico da Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Da qui, eseguire gli **8 test indipendenti** seguendo per convalidare la realtà fisica del sistema senza atti di fede.

---

## 1. Test negativo del firewall: forzare una perdita DNS (da perdere)

Se il firewall WFP blocca davvero le perdite fuori AdGuard, qualsiasi tentativo diretto di DNS pubblico o DoT / DoH al di fuori di **deve perdere**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Ciò che **mostra:** conferma che `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` e `AdGuard_Block_Outbound_DOH_IPs_TCP` sono applicati al kernel e tagliare qualsiasi battitura. Se `8.8.8.8` ha risposto con un IP valido, c'era una perdita.

---

## 2. Esclusiva proprietà port 53 e zero collegamenti esterni diretti AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Ciò che **mostra:** garantisce che `SharedAccess` (`svchost.exe`) non ha dirottato IPv4 `:53` e che `AdGuardHome.exe` non risolve direttamente su Internet (`9.9.9.9`, `1.1.1.1`, ecc) ma solo contro loopback (`127.0.0.1:5336` o `5350`).

---

## 3. Tor, `.onion` effettivo e assenza di IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Inoltre, aprire un oracolo di perdita esterno come **`https://dnsleaktest.com`** (*Extended Test*) o **`https://ipleak.net`**:
* **Cosa mostra:** `check.torproject.org` deve restituire `"IsTor":true` con un IP diverso dal dominio di connessione reale `.onion` deve restituire un IP sintetico all'interno di `10.192.0.0/10` (`AutomapHostsOnResolve`); e server DNS rilevati dal web esterno **mai** Possono appartenere al tuo IAPA domestico o al tuo indirizzo IP reale.

---

## 4. Test senza cache (RAM memory bypass), DNSSEC effettivo e blocco attivo

Poiché una cache ottimistica risponde a `0 ms` per domini noti, utilizza domini che non possono essere distorti dalla cache:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Inserisci `http://127.0.0.1:3000` - > **Consultation Record**: vedrai che il dominio randomizzato appena generato viene percorso da `127.0.0.1:5336` e `use-application-dns.net` bloccato. Se `dnssec-failed.org` ha restituito IP, la validazione DNSSEC non sarebbe stata eseguita.

---

## 5. Controllare che i browser non saltare nel sistema con il proprio DoH

* A **Chrome / Bordo / Brave**: Aprire `chrome://policy`, `edge://policy` o `brave://policy` e confermare che `DnsOverHttpsMode` appare applicato con il valore **`off`**.
* A **Firefox**: ha inserito `about:config` e verificato che `network.trr.mode` era valida per `0` o `5` (delegando la risoluzione AdGuard Home del sistema).

---

## 6. Processi attivi, driver paralleli (`Npcap` + `WinDivert`) e registri viventi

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

* **Cosa mostra:** `npcap` e `WinDivert` devono essere mostrati simultaneamente come `Running`; `decoy.log` dovrebbe mostrare il rumore recente con *jitter* di `20–55 s` e `watchdog.heartbeat` Upgrade ogni ~ `30 s` (`< 120 s`).

---

## 7. Reactual Snort IRS cattura, crescita `alert.ids` e allarme DPAPI via Tor

Non solo controllare lo stato `Running` per `SnortIDS`: incendi un nuovo evento reale nella vostra rete fisica e verifica l'esatto aumento di byte e l'arrivo della notifica di cifrario:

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

* Ciò che **mostra:** `alert.ids` aumenta le sue dimensioni contemporaneamente con il tempo delle attrezzature, `notify.env` memorizza l'URL crittografato con il prefisso `DPAPI:` (`LocalMachine`) e riceve al dispositivo la notifica inviata tramite Tor SOCKS5.

---

## 8. Un test distruttivo di auto-recupero e integrità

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

* In meno di **30-40 secondi**, `watchdog.log` dovrebbe registrare la caduta e riattivare `SnortIDS` stesso (`Ctrl+C` per lasciare `-Wait`). Inoltre è possibile testare `Stop-Service tor -Force` e confermare che `watchdog.ps1` lo solleva dopo aver rilevato 2 difetti consecutivi alla porta `9050`.
