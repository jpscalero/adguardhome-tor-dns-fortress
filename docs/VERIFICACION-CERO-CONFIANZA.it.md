# Verifica Zero-Trust: dimostrare che tutto è reale

[English](VERIFICACION-CERO-CONFIANZA.en.md) · [Español](VERIFICACION-CERO-CONFIANZA.md) · [Français](VERIFICACION-CERO-CONFIANZA.fr.md) · [Deutsch](VERIFICACION-CERO-CONFIANZA.de.md) · [Português](VERIFICACION-CERO-CONFIANZA.pt.md) · [Italiano](VERIFICACION-CERO-CONFIANZA.it.md) · [Polski](VERIFICACION-CERO-CONFIANZA.pl.md) · [Русский](VERIFICACION-CERO-CONFIANZA.ru.md) · [中文](VERIFICACION-CERO-CONFIANZA.zh.md) · [العربية](VERIFICACION-CERO-CONFIANZA.ar.md) · [Ελληνικά](VERIFICACION-CERO-CONFIANZA.el.md) · [Svenska](VERIFICACION-CERO-CONFIANZA.sv.md)

Per avere la certezza al 100% che **La Fortezza** applichi la protezione sul traffico di rete reale anziché stampare segni di spunta verdi o servire risposte obsolete dalla cache, combina le suite del repository con questi **8 test indipendenti, empirici e distruttivi** da una finestra **PowerShell con privilegi elevati (Amministratore)**.

---

## 0. Baseline automatizzata + test dal vivo di ripristino dopo arresto anomalo

Esegui prima entrambe le suite di verifica integrate, passando `-TestRecovery` a `verify_snort.ps1` in modo che `SnortIDS` venga deliberatamente arrestato e cronometrato finché il Watchdog non lo riavvia:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
powershell.exe -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery
```

Quindi esegui gli **8 controlli indipendenti** seguenti per verificare l'applicazione fisica senza fidarti solo delle asserzioni interne.

---

## 1. Prova negativa del firewall: tentare un leak DNS (deve fallire)

Se le regole di Windows Filtering Platform (WFP) sono effettivamente attive, qualsiasi tentativo diretto in uscita su DNS, DoT o DoH pubblico **deve fallire**:

```powershell
# 1) Direct UDP DNS bypassing AdGuard -> MUST time out / fail
Resolve-DnsName example.com -Server 8.8.8.8 -DnsOnly

# 2) Direct outbound DNS-over-TLS (TCP 853) -> TcpTestSucceeded MUST be False
Test-NetConnection -ComputerName 1.1.1.1 -Port 853

# 3) Direct DoH request to a known public resolver IP (443) -> MUST fail / time out
curl.exe -I --max-time 5 https://1.1.1.1/dns-query
```

* **Cosa dimostra:** conferma che `AdGuard_Block_Outbound_DNS_UDP`, `AdGuard_Block_Outbound_DOT_853` e `AdGuard_Block_Outbound_DOH_IPs_TCP` sono applicate attivamente nel kernel. Se `8.8.8.8` restituisce un record A, è aperto un percorso di leak.

---

## 2. Proprietà esclusiva della porta 53 e zero connessioni esterne dirette da AdGuardHome

```powershell
# Verify only AdGuardHome listens on UDP port 53 (127.0.0.1 / ::1 only)
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess, @{N='Proc';E={(Get-Process -Id $_.OwningProcess).ProcessName}}

# Check established TCP connections owned by AdGuardHome (NO external IPs on 53/443/853 allowed)
$aghPid = (Get-Process -Name AdGuardHome).Id
Get-NetTCPConnection -OwningProcess $aghPid -State Established -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort
```

* **Cosa dimostra:** esclude che `SharedAccess` (`svchost.exe`) dirotti la porta IPv4 `:53` e dimostra che `AdGuardHome.exe` invia le query esclusivamente su loopback (`127.0.0.1:5336` o `5350`), mai direttamente verso IP di terze parti.

---

## 3. Prova cieca di uscita Tor, risoluzione `.onion` dal vivo e oracolo esterno di DNS-leak

```powershell
# Compare your direct ISP IP against your Tor SOCKS5 exit IP (127.0.0.1:9050)
curl.exe -s https://api.ipify.org
curl.exe -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip

# Native .onion resolution via AdGuard -> Tor DNSPort 5350 (synthetic 10.192.0.0/10 mapping)
Resolve-DnsName 2gzyxa5ihm7nsggfxnu52r2g264425uzqm32my2tko6sqpnxuvjpageyd.onion -Server 127.0.0.1 -DnsOnly
```

Apri anche **`https://dnsleaktest.com`** (*Extended test*) o **`https://ipleak.net`** nel browser:
* **Cosa dimostra:** `check.torproject.org` deve restituire `"IsTor":true` con un IP di uscita diverso dall'IP del tuo ISP; la query `.onion` deve restituire un IP sintetico `10.192.x.x` (`AutomapHostsOnResolve`); e i siti esterni di test leak non devono mai mostrare il resolver DNS del tuo ISP né il tuo IP domestico.

---

## 4. Bypass della cache, fallimento della validazione DNSSEC dal vivo e blocco attivo delle regole

Poiché la cache RAM ottimistica risponde ai domini ripetuti in `0 ms`, esegui il test con query che non possono essere simulate dalla cache:

```powershell
# 1) Intentionally broken DNSSEC signature -> MUST fail (SERVFAIL, no IP returned)
Resolve-DnsName dnssec-failed.org -Server 127.0.0.1 -DnsOnly

# 2) Firefox DoH canary blocked by AdGuard rules -> MUST return NXDOMAIN
Resolve-DnsName use-application-dns.net -Server 127.0.0.1 -DnsOnly

# 3) Unseen random subdomain (impossible to be pre-cached)
Resolve-DnsName ("test-" + (Get-Random) + ".example.org") -Server 127.0.0.1 -DnsOnly
```

* Apri `http://127.0.0.1:3000` -> **Query log**: verifica che il sottodominio casuale sia stato appena risolto tramite `127.0.0.1:5336` e che `use-application-dns.net` sia stato bloccato. Se `dnssec-failed.org` restituisce un indirizzo IP, la validazione DNSSEC non è applicata.

---

## 5. Verifica che i browser non possano aggirare il DNS di Windows tramite DoH integrato

* In **Chrome / Edge / Brave**: apri `chrome://policy`, `edge://policy` o `brave://policy` e conferma che `DnsOverHttpsMode` mostri **`off`**.
* In **Firefox**: apri `about:config` e verifica che `network.trr.mode` sia impostato su `0` o `5`.

---

## 6. Processi in background attivi, driver del kernel paralleli (`Npcap` + `WinDivert`) e log attivi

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

* **Cosa dimostra:** sia `npcap` sia `WinDivert` devono mostrare `Running`; `decoy.log` deve registrare nuova attività ogni `20–55 s` e `watchdog.heartbeat` deve rimanere con un'età `< 120 s`.

---

## 7. Cattura pacchetti dal vivo di Snort IDS, crescita in byte di `alert.ids` e test push DPAPI/Tor

Non affidarti unicamente al fatto che `SnortIDS` mostri `Running`: genera nuovo traffico reale sulla rete e conferma la crescita esatta in byte insieme alla consegna push cifrata:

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

* **Cosa dimostra:** `alert.ids` cresce immediatamente su disco con timestamp aggiornati, `notify.env` memorizza testo cifrato con prefisso `DPAPI:` (`LocalMachine`) e il tuo telefono riceve l'avviso di test inviato tramite Tor SOCKS5.

---

## 8. Auto-riparazione distruttiva e test di integrità crittografica SHA-256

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

* Entro **30–40 secondi**, `watchdog.log` deve registrare l'interruzione e riavviare `SnortIDS` automaticamente (`Ctrl+C` esce da `-Wait`). Puoi eseguire lo stesso test distruttivo con `Stop-Service tor -Force` e osservare `watchdog.ps1` ripristinarlo dopo due sonde `9050` fallite.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
