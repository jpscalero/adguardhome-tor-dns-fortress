# Kontrola Zero Trust: Aby sprawdzić, czy nic nie jest fałszywe

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Aby mieć pewność techniczną, że **Forteca** chroni rzeczywiste pakiety i nie tylko wyświetla zielone wiadomości lub reaguje z pamięci podręcznej, ale tylko kontrolę wewnętrzną: Łączy automatyczne repozytorium z **8 zewnętrznych i destrukcyjnych testów empirycznych** z **PowerShell jako Administrator**.

---

## 0. Automatyczne apartamenty + rzeczywista symulacja upadku

Najpierw uruchomić apartamenty zawarte, dodając `-TestRecovery` do czeku Snort, aby zatrzymać `SnortIDS` celowo i zmierzyć jego automatyczne odzyskanie przez Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Stąd, uruchomić **8 niezależnych testów**, aby potwierdzić fizyczną rzeczywistość systemu bez aktów wiary.

---

## 1. Negatywny test zapory: wymuszenie wycieku DNS (trzeba przegapić)

Jeśli firewall WFP naprawdę blokuje przecieki poza AdGuard, jakakolwiek bezpośrednia próba publicznego DNS lub DoT / DoH poza **musi przegapić**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Co? **pokazuje:** potwierdza, że `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` oraz `AdGuard_Block_Outbound_DOH_IPs_TCP` są stosowane do jądra i odciąć wszelkie uderzenia. Jeśli `8.8.8.8` odpowiedziała przy użyciu ważnego IP, był przeciek.

---

## 2. Nieruchomości portów wyłącznych 53 i zero bezpośrednich połączeń zewnętrznych AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Co? **pokazuje:** gwarantuje, że `SharedAccess` (`svchost.exe`) nie porwał IPv4 `:53` i że `AdGuardHome.exe` nie rozwiązuje bezpośrednio w Internecie (`9.9.9.9`, `1.1.1.1`itd.), ale tylko przeciwko luce (`127.0.0.1:5336` lub `5350`).

---

## 3. Tor, faktyczne `.onion` i brak IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Ponadto, otworzyć zewnętrzną oracle przecieka jako **`https://dnsleaktest.com`** (*rozszerzony Test*) lub **`https://ipleak.net`**:
*  **Co pokazuje:** `check.torproject.org` muszą wrócić `"IsTor":true` z IP innym niż Twoja domena połączeń `.onion` muszą zwrócić syntetyczny IP wewnątrz `10.192.0.0/10` (`AutomapHostsOnResolve`); i serwery DNS wykryte przez sieć zewnętrzną **nigdy** Mogą one należeć do Państwa krajowego IAPA lub rzeczywistego adresu IP.

---

## 4. Test bez pamięci podręcznej (bajpas pamięci RAM), rzeczywisty DNSSEC i blokada aktywna

Ponieważ optymistyczny cache reaguje na `0 ms` dla znanych domen, używa domen, które nie mogą być zniekształcone przez cache:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Wpisz `http://127.0.0.1:3000` - > **Consultation Record**: zobaczysz nowo wygenerowaną, randomizowaną domenę prowadzoną przez `127.0.0.1:5336` i `use-application-dns.net` zablokowane. Jeśli `dnssec-failed.org` zwróci IP, walidacja DNSSEC nie będzie wykonywana.

---

## 5. Sprawdź, czy przeglądarki nie skaczą do systemu z własnym DoH

* W **Chrome / Edge / Brave**: Otwórz `chrome://policy`, `edge://policy` lub `brave://policy` i potwierdzić, że `DnsOverHttpsMode` występuje **`off`** wartość.
* W **Firefox**: Wprowadzono `about:config` i zweryfikowano, czy `network.trr.mode` jest ważne dla `0` lub `5` (delegowanie rozdzielczości AdGuard Home systemu).

---

## 6. Procesy aktywne, sterowniki równoległe (`Npcap` + `WinDivert`) i dzienniki życia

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

*  **Co pokazuje:** `npcap` oraz `WinDivert` muszą być pokazane jednocześnie jako `Running`; `decoy.log` powinien pokazać ostatni hałas z *jitter* z `20–55 s` oraz `watchdog.heartbeat` Ulepsz co ~ `30 s` (`< 120 s`).

---

## 7. Ponowne przechwycenie Snort IRS, wzrost `alert.ids` i alarm DPAPI przez Tor

Nie sprawdzaj statusu `Running` dla `SnortIDS`: uruchamia nowe prawdziwe zdarzenie do sieci fizycznej i sprawdza dokładny wzrost bajtów i przyjazd powiadomienia szyfrującego:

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

* Co? **pokazuje:** `alert.ids` zwiększa jego rozmiar jednocześnie z czasem wyposażenia, `notify.env` przechowuje zaszyfrowany adres URL z `DPAPI:` (`LocalMachine`) przedrostek i otrzymuje powiadomienie wysłane przez Tor SOCKS5.

---

## 8. Destrukcyjny test samoodzysku i integralności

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

* W mniej niż **30- 40 sekund**, `watchdog.log` powinien zarejestrować upadek i ponownie aktywować `SnortIDS` (`Ctrl+C` opuścić `-Wait`). Ponadto można przetestować `Stop-Service tor -Force` i potwierdzić, że `watchdog.ps1` podnosi go po wykryciu 2 kolejnych błędów w porcie `9050`.
