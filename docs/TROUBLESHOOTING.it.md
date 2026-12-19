# Risoluzione dei problemi

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Senza Internet dopo l'installazione

1. Controlla che AdGuard abbia risposto:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Eseguire Failsecure con segno:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Se il registro dice `MODO EMERGENCIA`, il DNS è già a `1.1.1.1` e regole
anti-escape sono spenti: Hai riavuto la rete. Controlla perche' AdGuard non lo e'.
Inizia (`AdGuardHome.log`).

## "porta 53 in uso" o AdGuard non inizia

`SharedAccess` (ICS) porto di dirottamento. L'installatore lo neutralizza. Semmai
Riattivato (un aggiornamento, punto di accesso mobile), eseguire nuovamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Attenzione: con `SharedAccess` disabilitato, * * scorciatoia mobile di Windows
* * *. L'ho fatto.

## Opere DNS ma i domini `.onion` non funzionano

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Se non c'è un endpoint, `torrc` non ha `DNSPort`. Copia `config/torrc.template` e
Riavviare Tor.

## Tor si collega ma la latenza è alta

Aspettatevi: Ogni consultazione fredda attraversa tre salti. Controlla la cache da
AdGuard essere attivo e che `MaxCircuitDirtiness` non è troppo basso (1800 s)
il valore raccomandato). Se IAPA strangola Tor, attiva griglie a `torrc`.

## Il sentinel non inizia o riavvia con un loop

Il cane da guardia non gli restituisce se le sue credenziali sono mancate. Check:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Cause tipiche:

| Sintomi al registro | Causa | Risoluzione |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` assente o vuoto | Crea `config/.env` da `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | La chiave è scomparsa | Metti la chiave o `AI_MODE=off` |
| `Sin lanzador` a `watchdog.log` | Nessuna copia di `.cmd` | Eseguire nuovamente l'installatore |

## Molti processi `wscript.exe` accumulati

Era il bug della versione 1.0.0: Il cane da guardia ha lanciato un nuovo lanciatore ogni 30 s senza
Controlla se c'e' stato uno sul suo volo. La versione 2.0.0 previene questo con il rilevamento di
Pinza corrente e raffreddamento di 5 minuti. Per chiarire i restanti:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome o Edge ignorano il filtraggio

Hanno il loro DoH. Applicare la politica e controllare a `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## La suite dice AVSO al controllo decoy

Se il decoy è stato lanciato da SYSTEM, la sua linea di comando non è leggibile senza elevazione. E'...
A **nota**, non un vero bug: eseguire la suite come amministratore.

## Voglio annullare tutto.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Tenere la configurazione, i registri e i backup a meno che non si aggiunge `-RemoveData`.

## Il cane dell'orologio non aggiorna il battito cardiaco (Test 13)

Se `watchdog.heartbeat` ha ore o giorni, controlla l'attività e la sua identità:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard gestisce uno `permcheck` in grado di rimuovere SYSTEM dalla directory ACL.
Ecco perché il watchdog dovrebbe funzionare con l'account utente di gestione a S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Se il file non può essere letto / scrivere, risolvere il tuo ACL con una console elevata:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Non registrare il cane da guardia come SYSTEM: L'ACL può rimuoverlo
il prossimo inizio di AdGuard.

## WiFi o IPv6 continuano ad usare il router

Se un'interfaccia conserva `192.168.0.1` o IPv6 `fec0:...` DNS, il problema non
E' ad AdGuard, ma nella configurazione dell'adattatore. Controlla tutto
interfacce, comprese le interfacce virtuali e remote:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

In una console **elevata**, applicare nuovamente il Failsecure:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Lo stato giusto è `127.0.0.1` per IPv4 a tutte le interfacce
No-loopback con un indirizzo IP. Se la pila IPv6 è abilitata, aggiungere `::1` e
Il controllo 17 fa una consultazione effettiva con IPv6. Se disabilitati da
policy (`DisabledComponents=255`), non esiste un indirizzo IPv6 per configurare e
Suite accetta IPv4 come stato completo. Dettaglio:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.it.md).

## DNS indietro solo a 127.0.0.1

È la performance prevista di Failsafe `AdGuardHome_DNS_Failsafe`: Si'.
AdGuard ha risposto, adottato `127.0.0.1` in modo che il sistema non è stato eseguito da DNS. No.
Una perdita o un malfunzionamento del Test 17.

`AdGuard_Block_Outbound_DNS_UDP` e
`AdGuard_Block_Outbound_DNS_TCP` porta blocco 53 per **qualsiasi**
programma (`Program=Any`) incluso router. Ecco perché DHCP (`192.168.0.1`) non lo fa
risolve; L'unico stato funzionale è `127.0.0.1`. Check con:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Lo script `test-dhcp-mode.ps1` è una diagnosi: disattiva temporaneamente
DNS 53, misure DHCP e **ripristinare solo** `127.0.0.1`, regole e
compiti. Non usarlo come configurazione permanente. Per correggere la forma DNS
usi deliberatamente:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

In questa rete il router rifiuta DNS anche con le regole spente, quindi
DHCP non risolve. Non aprire il porto 53 e sperare di risolverlo.

## NetBIOS rimane a 1 / 2 dopo l'indurimento

Il registro è già a `NetbiosOptions=2`, ma l'adattatore può conservare
stato precedente fino a riavviare. `harden-network-protocols.ps1` e
Riavviare Windows Non è necessario eseguire nuovamente l'indurimento.

## Rifiutato l'accesso alla fortezza.manifest.json (test 21)

Il manifesto non contiene segreti e deve essere letto senza elevazione. A
console alta:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Rigenera il manifesto dopo aver cambiato gli script; Altrimenti, anche Test 21
E' fallito da un hash obsoleto.

## Torta chiusa: ponti (`tor-bridges.ps1`)

Se il boottrap di Tor viene bloccato o l'output non riesce persistentemente:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Avvisi non irritati (`fortress-alerts.ps1`)

1. Controllare lo stato corrente (senza visualizzare gettoni):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Controlla che `ALERTS_ENABLED=1` sia a `config\.env`.
3. `NTFY_URL` accetta solo `https://` o `http://127.0.0.1` / `http://localhost`
(Gli URL HTTP esterni sono rifiutati per evitare di filtrare il nome dell'apparecchiatura in
Naturalmente).
4. Se un avviso è stato omesso con `rate-limited`, è dentro la finestra
`ALERT_MIN_INTERVAL` (per impostazione predefinita 300 s per codice).

## Rotazione rovesciata (`rotate-upstream.ps1`)

Se le sfide `rotate-upstream.ps1` cambiano (`rolledBack=true` at
`data\upstream-rotation.state.json`), il backup è stato ripristinato automaticamente
`.bak-rotation-*` perché `--check-config`, qualche YAML o
Sonda DNS successiva a `127.0.0.1:53`. Controlla i candidati e simula senza
scrivere:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Un sito legittimo mostra `ERR_ADDRESS_INVALID` (p. 3) e. g `netflix.com`)

Snort funziona in IDS passivi e **non blocca pagine web**. Se il browser visualizza `ERR_ADDRESS_INVALID`, AdGuard Home risponde a `0.0.0.0` perché il servizio appare in `filtering.blocked_services.ids` o in una regola di blocco `C:\AdGuardHome\AdGuardHome.yaml`.

1. Controllare quale regola li blocca sul pannello web (`http://127.0.0.1:3000` - > *Filtri - >* o  Consultation Record).
2. Ritirare il servizio corrispondente da  Servizi chiusi e eliminare la cache DNS di Windows (`Clear-DnsClientCache`) e ricaricare con `Ctrl+F5`.

## `snort.exe -V` o `SnortIDS` falliscono con DLs x86 o `Npcap`

L'installatore ufficiale Snort 2.9.20 Win64 include 32 bit Winpchap DLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) all'interno di `C:\Snort\bin\`. Eseguire `scripts\setup-snort.ps1` (o spostarli a `C:\Snort\bin\legacy-x86-winpcap-bak\` e aggiungere `C:\Windows\System32\Npcap` al sistema `PATH`) senza toccare `WinDivert`.

Per controllare l'intero stack a 1 clic, fare doppio clic su `COMPROBAR_SNORT.cmd` (o `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Utilizzare presso università, luoghi di lavoro e con VPN

Collegare un'apparecchiatura protetta con **La fortezza** in una rete istituzionale (campus universitario, *eduroam*, ospedale, ufficio) o combinare con una **VPN** (istituzionale o commerciale) introduce specifiche interazioni tra firewall WFP locale, tunnel Tor / WinDivert e adattatori virtuali. Se si perde Internet in questi scenari, ecco uno strato di diagnosi esatto da capo.

```mermaid
flowchart TD
    Red["🏫 Rete universitaria / VPN"] --> Gate{"Portale captive o blocco Tor/53?"}
    Gate -->|"Portale captive / nessuna Internet precedente"| Fail1["⚠️ Il failsafe vede 127.0.0.1:53 TCP attivo<br/>Non entra in EMERGENZA; firewall blocca :53 DHCP"]
    Gate -->|"Firewall NGFW blocca Tor o UDP :53"| Fail2["⚠️ Tor 9050 o Unbound 5335 bloccati<br/>Ponte 5336 restituisce SERVFAIL"]
    Gate -->|"VPN split-DNS o kill-switch attivo"| Fail3["⚠️ failsafe/analyzer forzano 127.0.0.1 sulla NIC VPN<br/>Blocco :53/NRPT rompe intranet o kill-switch"]
    Gate -->|"Filtro HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 blocca host VPN o WinDivert frammenta pacchetti con MTU basso"]
```

### Scenario 1: Internet tagliato all'università / centro utilizzando solo il DNS della fortezza

Anche se **e** sono ancora attivati senza VPN, è comune perdere la connessione collegandosi al WiFi o al cavo di un centro per cinque motivi tecnici concreti:

1. Portale prigioniero **allegato al loop chiuso (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` verifica se AdGuard è vivo aprendo una presa TCP a `127.0.0.1:53` (`Test-AdGuard53`), e non risolve domini reali (precisamente per evitare falsi positivi se solo un a monte fallisce).
   - Poiché `AdGuardHome.exe` rimane attivo localmente, **Failsecure non entra in `MODO EMERGENCIA`**: mantiene `127.0.0.1` nell'adattatore Wi-Fi e mantiene attivato `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - Il router del campus intercetta o richiede di utilizzare il suo DHCP DNS interno (`10.x.x.x` / `172.16.x.x`) per reindirizzare al portale web di login e tagliare il traffico a Internet fino all'autenticazione. Risultati: Tor (`9050`) non può completare *bootstrap*, `doh-tor-bridge.js` (`5336`) restituisce `SERVFAIL` e Windows non possono risolvere il portale da UDP `:53` mentre viene bloccato da Firewall.
2. firewall universitari **che bloccano nodi diretti o** Tor DoH:
   - Molti campus utilizzano firewall NFW / IPS che bloccano le porte o le stampe TLS di Tor (`9001`, `9030`, Tor directory) e bloccano le foto pubbliche DoH.
   - Sintomi: Windows indica l'accesso limitato o *senza* accesso a Internet `127.0.0.1:53` ascolta ma le consultazioni non registrate scadono (`upstream_timeout: 5s` a `AdGuardHome.yaml` scade anche prima di `12s` dal ponte `doh-tor-bridge.js`).
   - soluzione: ponti **attivati (`snowflake` o `obfs4`)**con `scripts\tor-bridges.ps1` e utilizzare il profilo**`censorship`** (`upstream_timeout: 10s`).
3. **Ispezione TLS (delega istituzionale MITM) o WPAD / PAC**:
   - `doh-tor-bridge.js` rigorosamente valida con il server certificato TLS DoH remoto (`dns.quad9.net`, `cloudflare-dns.com`) da DoH a foto fissa su SOCKS5. Se il centro forza un proxy HTTPS con il proprio certificato prima di lasciare o intercedere SSL senza un ponte Tor funzionale, la connessione TLS non viene chiusa.
   - Inoltre, `scripts/harden-network-protocols.ps1` imposta `AutoDetect = 0` e `DisableWpad = 1`: se il centro richiede WPAD / PAC autodiscovery per dare HTTP / HTTPS output ai browser, la navigazione web sarà bloccata anche se il DNS ha risposto.
4. **Utilizzando il profilo `privacy` (Unbound `:5335`)**:
   - Il profilo `privacy` fa chiare consultazioni dirette DNS (`53/UDP`) da Unbound a root / TLD / server autorevoli. Quasi tutte le reti pubbliche e universitarie bloccano il traffico verso la porta `53/UDP` che non va al proprio server DNS interno, portando a `SERVFAIL` totale e torna al profilo `tor`.
5. **`GoodbyeDPI` (`WinDivert64.sys`) interferenza con NAC 802.1X o TSO rigorosa**:
   - Se il centro utilizza il monitoraggio dell'accesso alla rete (*Nac*), i portali 802.1X o *middlebox* sensibili alla frammentazione `ClientHello` / TLS, `GoodbyeDPI` può ottenere tutte le connessioni HTTPS appese (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) anche come funziona DNS.

### Scenario 2: Internet tagliato utilizzando una VPN + fortezza DNS

Quando si attiva un **VPN** (università come *Cisco QualsiasiConnessione*, *Palo Alto GlobalProtect*, *FortiCliente*, *OpenVPN*, *WireGuard* e o commerciale come *Mullvad*, *PrononVPN*, *Tailscale*) sopra **La fortezza**loro possono collidere**sette meccanismi contemporaneamente** e tagliare sia l'intranet del centro che l'Internet:

1. **Dirottamento dell'adattatore virtuale VPN `failsafe-dns.ps1` e `fortress-analyzer.ps1`**:
   - Entrambi `Get-TargetAdapters` (`failsafe-dns.ps1`) `Get-FortressAdapters` (`fortress-analyzer.ps1`) elencare tutti gli adattatori (`Get-NetAdapter -IncludeHidden`) con un IP e senza nome `*Loopback*` Cosa? **include la scheda virtuale della VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Ogni `1–2 minutos` riscrive il DNS dall'interfaccia virtuale VPN riportandolo a `127.0.0.1` (e `::1`) e reagisce `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS Rupture, Università Intranet e Windows NRPT regole**:
   - Università VPN di solito iniettare un DNS privato interno (`10.x.x.x` / `172.16.x.x`) e **NRPT** (*Name Resolution Policy Table*) per risolvere i domini interni (`*.uni.local`, biblioteche, campus) attraverso il tunnel.
   - forzando `127.0.0.1` nell'adattatore VPN, AdGuard invia questi nomi interni da Tor a Quad9 / Cloudflare, ritornando `NXDOMAIN`. E se Windows tenta di utilizzare la tabella NRPT per il DNS VPN IP da UDP / TCP `:53`, la regola `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) li blocca tranquillamente. Molti clienti aziendali VPN rilevano la gestione DNS e **chiudendo il tunnel o bloccando l'intera rete per la sicurezza**.
3. **conflitto frontale con *commerciale Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - Client VPN con protezione *anti-DNS-leak* da firewall qualsiasi traffico a `127.0.0.1:53` o fuori dal tunnel mentre le regole della fortezza (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloccare qualsiasi tentativo di utilizzare il DNS del provider VPN. Entrambe le batterie non passano consultazioni DNS: perdita totale di connettività (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Chiuso dalla lista `HaGeZi filter_52`**:
   - L'elenco `config/AdGuardHome.template.yaml` **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** è stato attivato di default. Se la VPN cerca di risolvere il dominio della sua passerella (`vpn.universidad.edu` o server commerciali) tramite AdGuard Home, tale lista può restituire `0.0.0.0` / `NXDOMAIN` e impedire al tunnel di connettersi o riconnettersi.
5. Circuiti **Rebuilding Tor su VPN e timeout (`5s` vs. `12s`)**:
   - Quando ti alzi o caddi la VPN cambia la tabella del percorso predefinito di Windows. I circuiti attivi di `tor.exe` (`9050`) perdono il loro percorso fisico e devono rinegoziare 3 salti *in* dal tunnel VPN. Durante questi 10-30 secondi - o se la VPN ha alta latenza - il timeout `5s` ad AdGuard (`upstream_timeout: 5s`) taglia la domanda prima che `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) finisca, inondando con `SERVFAIL`.
6. **Doppia frammentazione di `GoodbyeDPI` + MTU ridotta da VPN**:
   - Le funzioni come WireGuard (`MTU ~1420`) o OpenVPN / IPsec (`MTU 1280–1380`) riducono il carico di pagamento IP. Se `GoodbyeDPI` (`WinDivert`) frammenta l'intestazione TCP o TTL su un passaggio di traffico o interfaccia già incapsulato, le sessioni HTTPS vengono congelate dopo la soluzione DNS.
7. **Una gamma privata con `VirtualAddrNetworkIPv4 10.192.0.0/10` da Tor**:
   - A `config/torrc.template`, Tor mapia `.onion` a `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Se la rete universitaria o il pool DHCP della VPN assegnano foto nello stesso segmento, ci sarà conflitto di routing con il traffico locale / VPN.

### Diagnosi specifica in ambiente universitario o con VPN

Eseguire questi comandi a **PowerShell come amministratore** per vedere esattamente cosa sta tagliando la rete:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Come risolvere e operare in modo sicuro all'università / VPN

#### Opzione A: Vivere con AdGuard + Tor (VPN University Split-DNS o rete con censura)

1. Se la VPN non riesce a connettersi, controllare il Record di consultazione (`http://127.0.0.1:3000`) e aggiungere a *Regole personalizzate* un'eccezione prioritaria per il tuo dominio VPN se `HaGeZi filter_52` lo blocca:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. L'intervallo di timeout sale cambiando il profilo `censorship` (`upstream_timeout: 10s`) e, se il campus blocca Tor direttamente, attiva i ponti `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Se i siti HTTPS sono appesi con VPN attivate o eduroane durante la risoluzione del DNS, temporaneamente fermare solo `GoodbyeDPI` (il tunnel DNS su Tor rimane intatto):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Se intranet o VPN utilizza la gamma `10.192.0.0/10`, `VirtualAddrNetworkIPv4` in `%APPDATA%\tor\torrc` (o `C:\AdGuardHome\tor\torrc`) una `172.16.0.0/12` e riavvia `tor`.

#### Opzione B: Tempo pulito (portali prigionieri, WPAD)

> **Importante:** Non è sufficiente eseguire `failsafe-dns.ps1 -Restore`, perché `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) e `AdGuardHome_Fortress_Guard` (10 min) le attività ripristinano automaticamente le regole `127.0.0.1` e firewall dopo pochi minuti.

**1. Prestare la fortezza per autenticare il portale in cattività o utilizzare VPN aziendali incompatibili:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Riattivare l'intera fortezza dopo il completamento (dopo aver superato il portale in cattività o scollegare la VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catalogo aggiuntivo di potenziali tagli di connessione Internet

Oltre agli scenari universitari e VPN, la tabella seguente copre tutti gli altri fallimenti noti in grado di lasciare le attrezzature completamente o parzialmente senza accesso a Internet:

| Causa della Corte | Sintomi tipici | Diagnosi attuale | Risoluzione |
|---|---|---|---|
| **Hotel / aeroporto / treno captive portal**| Wi-Fi dice "Connesso senza Internet" Il browser non apre la pagina di accesso HTTPS o siti web. | `failsafe-dns.ps1` vede `127.0.0.1:53` vivo e blocca UDP `:53` al DHCP del router. | Per eseguire temporaneamente l'opzione**B (Clean Template)** dalla sezione precedente per autenticare il portale e riattivare in seguito. |
| **Fold System Watch (NTP / CMOS / dual-boot)**| Quasi**tutti i domini** falliscono (`SERVFAIL`) e Tor non termina la boottrap anche se la rete fisica ha un output. | Verifica l'ora con `Get-Date` e `w32tm /query /status`. Tor rifiuta il consenso al di fuori della finestra e DNSSEC (`enable_dnssec: true`) invalidano le firme `RRSIG` valide. | Sincronizza manualmente (`w32tm /resync /force` o Windows Time Impostazioni) e ripristina `tor` e `AdGuardHome`. |
| **Profilo `privacy` (Unbound `5335`) al filtraggio ISP / router `:53` in uscita** | Quando si passa a `-Profile privacy` tutta la navigazione viene persa subito. a `tor` torna. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` chiude il tempo: La rete di collegamento UDP / TCP `:53` direttamente da Unbound. | Torna al profilo `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Rete IPv6-solo o RDNSS `fec0:...` con `aaaa_disabled: true`** | Le reti mobili o il campus dual-stop assegnano solo IPv6 funzionale o altri server DHCPv6. | `Get-DnsClientServerAddress -AddressFamily IPv6` visualizza errori di percorso DNS o IPv4 dell'operatore su `Get-NetRoute`. | Nelle reti con un vero e proprio stack IPv6 nativo e non operativo, controllare `ClientUseIPv6` a `torrc` e `aaaa_disabled` a `AdGuardHome.yaml`, o pausa con Option B. |
| **Fast Switch WiFi ↔ Ethernet / USB Dock o** Hibernation Awaking | Dopo aver assunto il computer portatile o la presa di un adattatore Ethernet USB-C (`Ethernet 2`), tutto dà timeout per 30-90 s o non risolve. | `watchdog.ps1` sincronizza solo `bind_hosts` per `Wi-Fi` e `Ethernet` verbatim alias e precedenti sessioni TCP / TLS di Tor e `doh-tor-bridge.js` sono appesi. | `Restart-Service tor -Force`, reset `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` e `brave://restart` / `chrome://restart` task. |
| **Bridge DoH / Tor `5336` fermato o saturato** | `AdGuardHome` risponde a `:53` TCP ma ogni query non chiamata restituisce `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` non riesce o `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` mostra errori TLS / SOCKS5 consecutivi. | Eseguire `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` o ripristinare manualmente `AdGuardHome_Fortress_DoHBridge`. |
| **Chiusura manuale / crash di `AdGuardHome` prima di eseguire Failsecure (2 min finestra)** | Navigazione improvvisamente tagliata dopo stop AdGuard a mano. | `Get-Service AdGuardHome` è `Stopped` mentre `AdGuard_Block_Outbound_DNS_UDP/TCP` rimane a `Enabled=True`. | Avviare `Start-Service AdGuardHome` o eseguire `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` immediatamente. |
| **Incompatibilità con `GoodbyeDPI` con EDR, antiche o IPS** | `Resolve-DnsName github.com -Server 127.0.0.1` funziona ma il browser non funziona con `ERR_CONNECTION_RESET` o carico infinito. | Fermando il servizio `GoodbyeDPI` la pagina carica subito. | `Stop-Service GoodbyeDPI -Force` (se il taglio persiste con reset, impostare la modalità in servizio o mantenere DNS / Tor senza `WinDivert`). |
| **Falso blocco selettivo (`ERR_ADDRESS_INVALID` / elenchi HaGeZi / Sentinel AI)** | Uno o più concreti siti legittimi smettere di aprire con una caduta parziale. | In `http://127.0.0.1:3000` (*Record di consultazioni*) il dominio è stato bloccato (`0.0.0.0` da `blocked_services` o `ai_dns_guard.js`). | Sbloccare il servizio o aggiungere l'eccezione `@@||dominio^$important` ed eseguire `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Tor's entry guard in caduta o strangolato da** | `Running` e `9050` ascoltano, ma `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` è cattivo e cattivo. | `scripts\tor-bridges.ps1 -Check` segnala un guasto di uscita persistente o una colonna di scarponi stagnati. | Ruotare il circuito o attivare il ponte `snowflake` / `obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero Trust Check (controlla che non c'è niente di falso)

Se si desidera controllare empiricamente e indipendentemente (oltre `test_fortress.ps1` e `verify_snort.ps1`) che il firewall blocca le perdite effettive a `8.8.8.8` / `853` che DNSSEC Rifiuti `dnssec-failed.org` Quel Tor cambia il tuo IP di output senza usare il tuo IPS, che `alert.ids` e che il Watchdog rianima i servizi che sono stati persi a meno di `40 s`, dopo le 8 prove **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.it.md)**.
