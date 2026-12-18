# Έλεγχος μηδενικής εμπιστοσύνης: Για να ελέγξετε ότι τίποτα δεν είναι λάθος

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Για να έχετε την τεχνική βεβαιότητα ότι **Το Φρούριο** Προστατεύει τα πραγματικά πακέτα και δεν είναι απλά δείχνουν πράσινα μηνύματα ή ανταποκρίνονται από cache, αλλά μόνο έναν εσωτερικό έλεγχο: συνδυάζει μια αυτοματοποιημένη σουίτες αποθετηρίου με **8 εξωτερικές και καταστροφικές εμπειρικές δοκιμές** από **PowerShell ως Διαχειριστής**.

---

## 0. Αυτοματοποιημένες σουίτες + πραγματική προσομοίωση πτώσης

Εκτελέστε πρώτα τις σουίτες που περιλαμβάνονται, προσθέτοντας `-TestRecovery` στην επιταγή Snort για να σταματήσει `SnortIDS` σκόπιμα και να μετρήσει την αυτόματη ανάκτηση του από το Watchdog:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Από εδώ, εκτελέστε το **8 ανεξάρτητες δοκιμές** μετά να επικυρώσετε τη φυσική πραγματικότητα του συστήματος χωρίς πράξεις πίστης.

---

## 1. Δοκιμή αρνητικού τείχους προστασίας: αναγκάζοντας μια διαρροή DNS (πρέπει να χάσετε)

Εάν το τείχος προστασίας WFP μπλοκάρει πραγματικά διαρροές έξω από AdGuard, οποιαδήποτε άμεση προσπάθεια σε δημόσιο DNS ή DoT / DoH έξω **πρέπει να χάσετε**:

```powershell
# 1) Consulta DNS UDP directa saltandose AdGuard -> DEBE agotar tiempo o fallar
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) DNS-over-TLS saliente directo (puerto 853 TCP) -> TcpTestSucceeded DEBE ser False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) DoH directo hacia una IP publica conocida (443) -> DEBE fallar / expirar
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* Τι δείχνει το **: Η** επιβεβαιώνει ότι η `AdGuard_Block_Outbound_DNS_UDP`, η `AdGuard_Block_Outbound_DOT_853` και η `AdGuard_Block_Outbound_DOH_IPs_TCP` εφαρμόζονται στον πυρήνα και αποκόπτουν κάθε σφυροκόπημα. Εάν το `8.8.8.8` απάντησε με έγκυρη IP, υπήρχε διαρροή.

---

## 2. Αποκλειστική ιδιοκτησία θύρας 53 και μηδέν Άμεσες εξωτερικές συνδέσεις του AdGuard

```powershell
# Quien escucha en el puerto 53 UDP (solo debe aparecer AdGuardHome en 127.0.0.1 y ::1)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Conexiones TCP activas abiertas por AdGuardHome (NO debe haber IPs externas en 53, 443 ni 853)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* Τι δείχνει το **: Η** εγγυάται ότι η `SharedAccess` (`svchost.exe`) δεν έκανε αεροπειρατεία κατά της IPv4 `:53` και ότι η `AdGuardHome.exe` δεν επιλύει άμεσα στο Διαδίκτυο (`9.9.9.9`, `1.1.1.1`, κ.λπ.) αλλά μόνο κατά της loopback (`127.0.0.1:5336` ή `5350`).

---

## 3. Tor, πραγματική `.onion` και απουσία του IPS DNS

```powershell
# Comparar IP real de tu conexion frente a la IP de salida por Tor SOCKS5 (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Resolucion .onion nativa a traves de AdGuard -> Tor DNSPort 5350 (IP sintetica 10.192.0.0/10)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Επίσης, ανοίξτε ένα εξωτερικό μαντείο διαρροής ως **`https://dnsleaktest.com`** (*Extended Test*) ή **`https://ipleak.net`**:
* **Τι δείχνει:** `check.torproject.org` πρέπει να επιστρέψει `"IsTor":true` με ένα IP εκτός από τον πραγματικό τομέα σύνδεσης `.onion` σας πρέπει να επιστρέψει ένα συνθετικό IP μέσα `10.192.0.0/10` (`AutomapHostsOnResolve`)· και DNS διακομιστές που ανιχνεύονται από τον εξωτερικό ιστό **ποτέ** Μπορεί να ανήκουν στην εγχώρια IAPA σας ή την πραγματική διεύθυνση IP σας.

---

## 4. Δοκιμή χωρίς λανθάνουσα μνήμη (παρακαμπτήριο μνήμης RAM), πραγματικό DNSSEC και ενεργό αποκλεισμό

Δεδομένου ότι μια αισιόδοξη cache ανταποκρίνεται στο `0 ms` για γνωστούς τομείς, χρησιμοποιεί τομείς που δεν μπορούν να παραμορφωθούν από cache:

```powershell
# 1) Dominio con firma DNSSEC deliberadamente corrupta -> DEBE fallar (SERVFAIL, sin IP)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Canario DoH bloqueado por reglas de AdGuard -> DEBE devolver NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Subdominio aleatorio inedito (imposible que estuviera cacheado)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Εισάγετε `http://127.0.0.1:3000` - > **Εγγραφή διαβούλευσης**: θα δείτε το νέο τυχαιοποιημένο τομέα να δρομολογείται από `127.0.0.1:5336` και `use-application-dns.net` μπλοκαρισμένο. Εάν `dnssec-failed.org` επέστρεψε IP, DNSSEC επικύρωση δεν θα εκτελεί.

---

## 5. Ελέγξτε ότι οι περιηγητές δεν πηδούν στο σύστημα με το δικό τους DoH

* Στο **Chrome / Edge / Brave**: Άνοιγμα `chrome://policy`, `edge://policy` ή `brave://policy` και επιβεβαίωση ότι `DnsOverHttpsMode` εμφανίζεται εφαρμόζεται με **`off`** τιμή.
* Στο **Firefox**: εισάγει `about:config` και επαληθεύει ότι `network.trr.mode` ήταν έγκυρη για `0` ή `5` (υπονομεύοντας την ανάλυση AdGuard Home του συστήματος).

---

## 6. Ενεργές διαδικασίες, παράλληλοι οδηγοί (`Npcap` + `WinDivert`) και ζωντανά αρχεία καταγραφής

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

* **Τι δείχνει:** `npcap` και `WinDivert` πρέπει να εμφανίζονται ταυτόχρονα ως `Running`? `decoy.log` θα πρέπει να δείξει πρόσφατο θόρυβο με *jitter* `20–55 s` και `watchdog.heartbeat` αναβάθμιση κάθε ~ `30 s` (`< 120 s`).

---

## 7. Αντιδραστική σύλληψη Snort IRS, ανάπτυξη `alert.ids` και συναγερμός DPAPI μέσω Tor

Μην ελέγξετε απλά την κατάσταση `Running` για `SnortIDS`: πυρπολεί ένα νέο πραγματικό γεγονός στο φυσικό σας δίκτυο και επαληθεύει την ακριβή αύξηση των bytes και την άφιξη της ειδοποίησης κρυπτογράφησης:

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

* Τι δείχνει το **:** `alert.ids` αυξάνει το μέγεθός του αμέσως με το χρόνο του εξοπλισμού, `notify.env` αποθηκεύει το κρυπτογραφημένο URL με το πρόθεμα `DPAPI:` (`LocalMachine`) και λαμβάνει στη συσκευή σας την ειδοποίηση που αποστέλλεται μέσω Tor SOCKS5.

---

## 8. Μια καταστροφική δοκιμασία αυτοανόρθωσης και ακεραιότητας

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

* Σε λιγότερο από το **30-40 δευτερόλεπτα**, το `watchdog.log` θα πρέπει να καταγράψει την πτώση και να ενεργοποιήσει εκ νέου το ίδιο το `SnortIDS` (`Ctrl+C` για να εγκαταλείψει το `-Wait`). Επίσης μπορείτε να δοκιμάσετε `Stop-Service tor -Force` και να επιβεβαιώσετε ότι `watchdog.ps1` το αυξάνει μετά την ανίχνευση 2 διαδοχικών ελαττωμάτων στη θύρα `9050`.
