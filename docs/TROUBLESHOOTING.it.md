# Risoluzione dei problemi

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Nessuna connessione Internet dopo l'installazione

1. Verifica che AdGuard risponda:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Esegui il failsafe con tracciamento:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Se il log riporta `EMERGENCY MODE`, il DNS è già su `1.1.1.1` e le regole
   anti-leak sono disattivate: hai di nuovo la rete. Controlla perché AdGuard non
   si avvia (`AdGuardHome.log`).

## "Porta 53 in uso" o AdGuard non si avvia

`SharedAccess` (ICS) occupa la porta. Il programma di installazione lo neutralizza; se qualcosa
lo riattiva (un aggiornamento, l'hotspot mobile), esegui nuovamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Attenzione: con `SharedAccess` disabilitato, l'**hotspot mobile di Windows non
funziona**. Il tethering USB invece sì.

## Il DNS funziona ma i domini `.onion` no

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Se non c'è alcun endpoint, il file `torrc` non contiene `DNSPort`. Copia
`config/torrc.template` e riavvia Tor.

## Tor si connette ma la latenza è molto alta

È previsto: ogni query a freddo attraversa tre nodi. Verifica che la cache di AdGuard
sia attiva e che `MaxCircuitDirtiness` non sia troppo basso (1800 s è il
valore consigliato). Se l'ISP limita Tor, abilita i bridge nel file `torrc`.

## La sentinella non si avvia o si riavvia in loop

Il watchdog non la rilancia più quando mancano le credenziali. Controlla:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Cause tipiche:

| Sintomo nel log | Causa | Soluzione |
|---|---|---|
| `missing ADGUARD_PASSWORD` | `.env` assente o vuoto | Crea `config/.env` a partire da `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Chiave mancante | Imposta la chiave oppure `AI_MODE=off` |
| `No launcher` in `watchdog.log` | I file `.cmd` non sono stati copiati | Esegui nuovamente l'installer |

## Molti processi `wscript.exe` accumulati

Era il bug della versione 1.0.0: il watchdog avviava un nuovo launcher ogni 30 s senza
controllare se ce ne fosse già uno in esecuzione. La versione 2.0.0 lo evita rilevando i
launcher in esecuzione e applicando un cooldown di 5 minuti. Per ripulire quelli residui:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome o Edge ignorano il filtraggio

Usano il proprio DoH. Applica la policy e verifica in `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## La suite segnala WARNING nel controllo del decoy

Se il decoy è stato avviato da SYSTEM, la sua riga di comando non è leggibile senza
privilegi elevati. È un **avviso**, non un errore reale: esegui la suite come
amministratore.

## Voglio annullare tutto

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Mantiene configurazione, log e backup a meno che non si aggiunga `-RemoveData`.

## Il watchdog non aggiorna l'heartbeat (test 13)

Se `watchdog.heartbeat` risale a ore o giorni fa, verifica l'attività pianificata e la sua identità:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard esegue un `permcheck` che può rimuovere SYSTEM dall'ACL della directory. Ecco
perché il watchdog deve essere eseguito con l'account utente amministratore in S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Se il file non può essere letto o scritto, ripara la sua ACL da una console con privilegi elevati:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Non registrare di nuovo il watchdog come SYSTEM: l'ACL può rimuoverlo al successivo
avvio di AdGuard.

## Il Wi-Fi o IPv6 usano ancora il router

Se un'interfaccia mantiene `192.168.0.1` o un DNS IPv6 `fec0:...`, il problema non è
in AdGuard ma nella configurazione della scheda. Controlla tutte le interfacce, incluse
quelle virtuali e disconnesse:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

In una console **con privilegi elevati**, riapplica il failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Lo stato corretto è `127.0.0.1` per IPv4 su ogni interfaccia non-loopback con un
indirizzo IP. Se lo stack IPv6 è abilitato, aggiungi `::1` e il controllo 17 esegue una query
IPv6 reale. Se è disabilitato da policy (`DisabledComponents=255`), non c'è alcun
indirizzo IPv6 da configurare e la suite accetta IPv4 come stato completo.
Dettagli: [docs/DNS-ALL-INTERFACES-2026-11-28.it.md](DNS-ALL-INTERFACES-2026-11-28.it.md).

## Il DNS torna a 127.0.0.1 da solo

È il comportamento previsto del failsafe `AdGuardHome_DNS_Failsafe`: se
AdGuard risponde, adotta `127.0.0.1` in modo che il sistema non resti mai senza DNS.
Non è né un leak né un fallimento del test 17.

Le regole `AdGuard_Block_Outbound_DNS_UDP` e `AdGuard_Block_Outbound_DNS_TCP`
bloccano la porta 53 per **qualsiasi** programma (`Program=Any`), incluso il router. Ecco
perché il DHCP (`192.168.0.1`) non risolve; l'unico stato funzionante è
`127.0.0.1`. Verifica con:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Lo script `test-dhcp-mode.ps1` è uno strumento diagnostico: disabilita temporaneamente le regole DNS
53, misura il DHCP e **ripristina solo** `127.0.0.1`, le regole e le
attività pianificate. Non usarlo come configurazione permanente. Per impostare il DNS intenzionalmente usa:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

Su questa rete il router rifiuta il DNS anche con le regole disabilitate, quindi il DHCP non
risolve. Non aprire la porta 53 sperando di risolvere il problema.

## NetBIOS è ancora a 1/2 dopo l'hardening

Il registro è già impostato su `NetbiosOptions=2`, ma la scheda può mantenere lo
stato precedente fino al riavvio. Esegui `harden-network-protocols.ps1` e riavvia
Windows; non è necessario eseguire nuovamente l'hardening.

## Accesso negato a fortress.manifest.json (test 21)

Il manifest non contiene segreti e deve essere leggibile senza elevazione dei privilegi. In una
console con privilegi elevati:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Rigenera il manifest dopo aver modificato gli script; altrimenti anche il test 21 fallirà
a causa di un hash obsoleto.

## Tor bloccato: bridge (`tor-bridges.ps1`)

Se il bootstrap di Tor si blocca o i probe di uscita falliscono persistentemente:

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Gli avvisi non arrivano (`fortress-alerts.ps1`)

1. Controlla lo stato attuale (i token restano mascherati):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Conferma che `ALERTS_ENABLED=1` sia impostato in `config\.env`.
3. `NTFY_URL` accetta solo `https://` o `http://127.0.0.1` / `http://localhost`
   (gli URL HTTP esterni in chiaro vengono rifiutati affinché i metadati dell'host non vengano mai inviati in chiaro).
4. Se un avviso è stato saltato come `rate-limited`, si trova ancora all'interno di
   `ALERT_MIN_INTERVAL` (predefinito 300 s per codice).

## Rotazione annullata con rollback (`rotate-upstream.ps1`)

Se `rotate-upstream.ps1` esegue il rollback (`rolledBack=true` in
`data\upstream-rotation.state.json`), il backup `.bak-rotation-*` è stato ripristinato
automaticamente perché `--check-config`, un invariante YAML o il probe successivo
su `127.0.0.1:53` è fallito. Ispeziona i candidati ed esegui un dry-run senza scrivere:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Un sito web legittimo mostra `ERR_ADDRESS_INVALID` (es. `netflix.com`)

Snort viene eseguito in modalità IDS passiva e **non** scarta il traffico. Se il browser mostra `ERR_ADDRESS_INVALID`, AdGuard Home sta restituendo `0.0.0.0` perché quel servizio è abilitato sotto `filtering.blocked_services.ids` o corrisponde a una regola di blocco in `C:\AdGuardHome\AdGuardHome.yaml`.

1. Ispeziona il motivo del blocco nel pannello web (`http://127.0.0.1:3000` -> *Filters -> Blocked services* o *Query log*).
2. Sblocca il servizio se necessario, svuota la cache DNS di Windows (`Clear-DnsClientCache`) ed esegui un ricaricamento forzato (`Ctrl+F5`).

## `snort.exe -V` o `SnortIDS` fallisce a causa di DLL a 32 bit o `Npcap`

L'installer ufficiale di Snort 2.9.20 Win64 include DLL WinPcap a 32 bit (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) in `C:\Snort\bin\`. Esegui `scripts\setup-snort.ps1` (oppure spostale in `C:\Snort\bin\legacy-x86-winpcap-bak\` e anteponi `C:\Windows\System32\Npcap` al `PATH` di sistema) senza toccare `WinDivert`.

Per verificare l'intero stack IDS + Fortress in 1 clic, fai doppio clic su `COMPROBAR_SNORT.cmd` (oppure esegui `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Uso di The Fortress in università, aziende e con una VPN

Connettere un host **The Fortress** su una rete istituzionale (campus universitario, *eduroam*, ospedale, rete aziendale) o combinarlo con una **VPN** (istituzionale o commerciale) genera interazioni specifiche tra le regole locali della Windows Filtering Platform (WFP), i tunnel Tor/`WinDivert` e le schede di rete virtuali. Di seguito è riportata l'analisi esatta livello per livello quando l'accesso a Internet si interrompe in tali ambienti.

```mermaid
flowchart TD
    Net["🏫 Rete universitaria / aziendale o VPN"] --> Gate{"Captive portal o blocco Tor/53?"}
    Gate -->|"Captive portal / Nessun accesso pre-login"| Fail1["⚠️ Failsafe rileva 127.0.0.1:53 TCP attivo<br/>NON attiva EMERGENCY; il firewall blocca :53 DHCP"]
    Gate -->|"Il firewall NGFW blocca Tor o UDP :53"| Fail2["⚠️ Tor 9050 o Unbound 5335 bloccato<br/>Il bridge 5336 restituisce SERVFAIL"]
    Gate -->|"VPN Split-DNS o Kill-Switch attivo"| Fail3["⚠️ failsafe/analyzer forza 127.0.0.1 sulla NIC VPN<br/>Il blocco :53/NRPT interrompe la intranet o il Kill-Switch"]
    Gate -->|"Filtro HaGeZi + MTU GoodbyeDPI"| Fail4["⚠️ filter_52 blocca l'host VPN o WinDivert<br/>frammenta i pacchetti VPN a bassa MTU"]
```

### Scenario 1: Assenza di Internet in università / ente usando solo Fortress DNS

Anche quando **nessuna VPN** è ancora attiva, l'accesso a Internet può interrompersi su un Wi-Fi universitario o su una porta cablata per cinque motivi tecnici specifici:

1. **Deadlock a ciclo chiuso del captive portal (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` verifica lo stato di AdGuard tramite un controllo socket TCP su `127.0.0.1:53` (`Test-AdGuard53`), non risolvendo domini esterni (proprio per evitare falsi positivi quando un singolo upstream rallenta).
   - Poiché `AdGuardHome.exe` rimane attivo localmente, failsafe **NON entra in `EMERGENCY MODE`**: mantiene `127.0.0.1` sulla scheda Wi-Fi e mantiene attiva `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`).
   - Il gateway del campus intercetta o richiede il proprio DNS DHCP interno (`10.x.x.x` / `172.16.x.x`) per risolvere il portale di accesso prima di consentire il traffico in uscita. Nel frattempo Tor (`9050`) non riesce a fare il bootstrap -> `doh-tor-bridge.js` (`5336`) restituisce `SERVFAIL`, e Windows non può risolvere il portale su UDP `:53` in chiaro perché il firewall lo blocca.
2. **Firewall del campus che blocca i nodi Tor diretti o gli IP DoH pubblici**:
   - Gli NGFW/IPS istituzionali bloccano spesso le porte directory/OR di Tor (`9001`, `9030`, impronte TLS di Tor) e gli indirizzi IP DoH noti.
   - Sintomo: Windows mostra connettività limitata o *Nessun accesso a Internet*; `127.0.0.1:53` risponde localmente, ma le query non in cache vanno in timeout (`upstream_timeout: 5s` in `AdGuardHome.yaml` scade ancora prima del timeout di `12s` di `doh-tor-bridge.js`).
   - Soluzione: abilita i **bridge Tor (`snowflake` o `obfs4`)** tramite `scripts\tor-bridges.ps1` e passa al profilo **`censorship`** (`upstream_timeout: 10s`).
3. **Ispezione TLS istituzionale (proxy MITM) o proxy WPAD/PAC obbligatorio**:
   - `doh-tor-bridge.js` convalida rigorosamente il certificato TLS rispetto a `dns.quad9.net` / `cloudflare-dns.com` su IP fissi tramite SOCKS5. Se il campus impone un proxy HTTPS MITM prima dell'accesso esterno, la convalida TLS rigorosa fallisce in modalità fail-closed a meno che i bridge Tor non aggirino il proxy.
   - Inoltre, `scripts/harden-network-protocols.ps1` imposta `AutoDetect = 0` e `DisableWpad = 1`: se l'istituto richiede l'individuazione automatica WPAD/PAC per l'accesso web, i browser restano bloccati anche quando il DNS funziona.
4. **Uso del profilo `privacy` (Unbound ricorsivo `:5335`)**:
   - `privacy` invia query dirette in chiaro su `53/UDP` da Unbound verso i nameserver root/TLD/autorevoli. Praticamente tutte le reti universitarie e pubbliche bloccano il traffico diretto in uscita `53/UDP` al di fuori dei propri resolver DNS DHCP, causando un `SERVFAIL` totale immediato finché non si torna a `tor`.
5. **Conflitto tra `GoodbyeDPI` (`WinDivert64.sys`) e NAC 802.1X o middlebox rigorosi**:
   - Le reti che utilizzano agenti NAC o middlebox DPI che rifiutano la suddivisione del `ClientHello` TCP o trucchi sul TTL possono scartare silenziosamente le connessioni HTTPS (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) subito dopo la riuscita della risoluzione DNS.

### Scenario 2: Assenza di Internet combinando una VPN + The Fortress DNS

L'attivazione di una **VPN** (istituzionale come *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard*; oppure commerciale come *Mullvad*, *ProtonVPN*, *Tailscale*) sopra **The Fortress** può innescare **sette meccanismi di guasto in conflitto** che interrompono sia la intranet universitaria sia la rete Internet pubblica:

1. **Scheda VPN virtuale sovrascritta di nuovo su `127.0.0.1` da `failsafe-dns.ps1` e `fortress-analyzer.ps1`**:
   - Sia `Get-TargetAdapters` (`failsafe-dns.ps1`) sia `Get-FortressAdapters` (`fortress-analyzer.ps1`) selezionano tutte le schede (`Get-NetAdapter -IncludeHidden`) che possiedono un IP e non si chiamano `*Loopback*`, il che **cattura ogni NIC VPN virtuale** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Ogni `1–2 minuti` riscrivono il DNS della scheda VPN su `127.0.0.1` (`::1`) e riabilitano `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Rottura di Split-DNS, Intranet universitaria e Windows NRPT**:
   - Le VPN universitarie/aziendali assegnano server DNS privati (`10.x.x.x` / `172.16.x.x`) e regole **NRPT** (*Name Resolution Policy Table*) di Windows per i suffissi interni (`*.uni.local`, portali del campus).
   - Una volta che la scheda VPN è forzata su `127.0.0.1`, AdGuard inoltra quei nomi host interni attraverso Tor verso Quad9/Cloudflare (`NXDOMAIN`). Se Windows li instrada tramite NRPT direttamente verso il DNS `53/UDP/TCP` della VPN, `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) li scarta silenziosamente. Molti client VPN rilevano il fallimento DNS o la manomissione delle policy e **abbattono il tunnel o bloccano tutto il traffico**.
3. **Collisione diretta con i Kill-Switch / le regole WFP delle VPN commerciali Full-Tunnel**:
   - Le regole anti-leak delle VPN commerciali spesso bloccano il DNS loopback locale `127.0.0.1:53` o i pacchetti fuori dal tunnel, mentre le regole WFP di Fortress (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloccano i server DNS del provider VPN. Entrambi i firewall bloccano reciprocamente il DNS (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Endpoint VPN bloccato da `HaGeZi filter_52`**:
   - `config/AdGuardHome.template.yaml` abilita per impostazione predefinita **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)**. Quando un client VPN risolve il nome host del proprio gateway (`vpn.university.edu` o relay commerciali) tramite AdGuard Home, quella lista può restituire `0.0.0.0` / `NXDOMAIN` e impedire al tunnel di connettersi o riconnettersi.
5. **Ricostruzione dei circuiti Tor-over-VPN e disallineamento dei timeout (`5s` vs `12s`)**:
   - Attivare o disattivare una VPN modifica la rotta predefinita di Windows mentre `tor.exe` (`9050`) mantiene socket associati al collegamento precedente -> Tor deve ricostruire circuiti a 3 nodi *all'interno* del tunnel VPN (10–30 s). L'`upstream_timeout: 5s` di AdGuard scade prima che `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) restituisca una risposta, inondando le query di `SERVFAIL`.
6. **Doppia frammentazione (`GoodbyeDPI` + MTU inferiore della VPN)**:
   - WireGuard (`MTU ~1420`) e OpenVPN/IPsec (`MTU 1280–1380`) riducono le dimensioni del payload. Combinando ciò con la frammentazione dell'header TCP e la manipolazione della finestra di `WinDivert`, gli handshake TLS si bloccano (`ERR_CONNECTION_TIMED_OUT`).
7. **Collisione di subnet con `VirtualAddrNetworkIPv4 10.192.0.0/10` di Tor**:
   - In `config/torrc.template`, Tor mappa i servizi `.onion` all'interno di `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). Se la rete del campus o il pool VPN assegna indirizzi all'interno di quell'intervallo, il routing entra in collisione con la subnet virtuale di Tor.

### Diagnostica in ambienti universitari o con VPN

Esegui questi comandi in **PowerShell con privilegi elevati (Amministratore)**:

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Procedure di funzionamento sicuro e risoluzione

#### Opzione A: Coesistenza mantenendo attivi AdGuard + Tor (VPN universitaria Split-DNS o Wi-Fi censurato)

1. Inserisci il gateway VPN istituzionale nella whitelist delle *Regole di filtraggio personalizzate* di AdGuard (`http://127.0.0.1:3000`) affinché `HaGeZi filter_52` non lo blocchi mai:
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. Passa al profilo `censorship` (`upstream_timeout: 10s`) e abilita i bridge `snowflake` se i relay Tor sono bloccati:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Se le pagine HTTPS restano bloccate sul Wi-Fi del campus o tramite VPN mentre il DNS funziona, metti in pausa solo `GoodbyeDPI` (il DNS su Tor rimane attivo):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Se la LAN/VPN istituzionale utilizza `10.192.0.0/10`, cambia `VirtualAddrNetworkIPv4` in `%APPDATA%\tor\torrc` (oppure `C:\AdGuardHome\tor\torrc`) in `172.16.0.0/12` e riavvia `tor`.

#### Opzione B: Pausa temporanea pulita (captive portal, WPAD/PAC obbligatorio o VPN con Kill-Switch incompatibile)

> **Importante:** Eseguire solo `failsafe-dns.ps1 -Restore` non basta, perché `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) e `AdGuardHome_Fortress_Guard` (10 min) ripristineranno automaticamente `127.0.0.1` e le regole del firewall nel giro di pochi minuti.

**1. Metti in pausa The Fortress in modo pulito durante l'autenticazione o l'uso di una VPN incompatibile:**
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

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Riattiva The Fortress al termine (dopo l'accesso al captive portal o la disconnessione dalla VPN):**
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
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catalogo esteso delle cause di interruzione di Internet

Oltre agli ambienti universitari e VPN, la matrice seguente copre tutte le altre cause note di perdita totale o parziale di Internet su Windows 11/10 con questo stack:

| Causa dell'interruzione | Sintomo tipico | Diagnosi esatta | Risoluzione |
|---|---|---|---|
| **Captive portal (hotel, aeroporto, treno, ospedale)** | Il Wi-Fi mostra "Connesso, nessuna connessione Internet"; il portale di accesso non si apre mai. | `failsafe-dns.ps1` rileva TCP `127.0.0.1:53` aperto e mantiene `:53/UDP` bloccato verso il DHCP del router. | Usa l'**Opzione B (Pausa temporanea pulita)** sopra per effettuare l'accesso, poi riattiva. |
| **Deriva dell'orologio di sistema (NTP bloccato / CMOS scarica / dual-boot)** | Quasi **tutti** i domini restituiscono `SERVFAIL` e Tor rifiuta di fare il bootstrap nonostante il collegamento funzionante. | Controlla `Get-Date` e `w32tm /query /status`. Tor rifiuta timestamp di consenso disallineati e DNSSEC (`enable_dnssec: true`) considera scadute firme `RRSIG` valide. | Forza la sincronizzazione dell'orologio (`w32tm /resync /force` o impostazioni Data e ora di Windows) e riavvia `tor` e `AdGuardHome`. |
| **Profilo `privacy` (Unbound `5335`) bloccato dal filtro `:53` dell'ISP/pubblico** | Internet si interrompe subito dopo il passaggio a `-Profile privacy`, funziona su `tor`. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` va in timeout perché `53/UDP` diretto in uscita è bloccato a monte. | Torna a `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Reti solo IPv6 o RDNSS anomalo (`fec0:...`) vs `aaaa_disabled: true`** | Il tethering mobile o un campus solo IPv6 fornisce solo connettività IPv6 o forza il DNS IPv6 dell'ISP. | `Get-DnsClientServerAddress -AddressFamily IPv6` mostra un DNS esterno o manca la rotta predefinita IPv4 in `Get-NetRoute`. | Verifica `ClientUseIPv6` in `torrc` e `aaaa_disabled` in `AdGuardHome.yaml`, oppure metti temporaneamente in pausa tramite l'Opzione B. |
| **Sospensione/ibernazione o cambio Wi-Fi <-> Dock USB/Tethering (`Wi-Fi 2`, `Ethernet 2`)** | Dopo il risveglio o il cambio di NIC, le query si bloccano per 30–90 s o falliscono continuamente. | `watchdog.ps1` sincronizza `bind_hosts` solo per gli alias letterali `Wi-Fi` ed `Ethernet`, e socket TCP/HTTP2 obsoleti restano aperti dentro Tor e `doh-tor-bridge.js`. | `Restart-Service tor -Force`, riavvia `AdGuardHome_Fortress_DoHBridge`, esegui `Clear-DnsClientCache` e `brave://restart` / `chrome://restart`. |
| **Bridge DoH/Tor `5336` fermo o in coda satura** | `AdGuardHome` risponde su `:53` TCP, ma tutti i domini non in cache restituiscono `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` fallisce o `C:\AdGuardHome\doh-bridge.log` mostra ripetuti errori SOCKS5/TLS. | Esegui `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` o riavvia `AdGuardHome_Fortress_DoHBridge`. |
| **Arresto manuale/imprevisto di `AdGuardHome` nella finestra di 2 min del failsafe** | La navigazione si ferma subito dopo l'arresto di AdGuard fino all'esecuzione del ciclo failsafe successivo. | `Get-Service AdGuardHome` è `Stopped` mentre `AdGuard_Block_Outbound_DNS_UDP/TCP` restano abilitate. | Esegui `Start-Service AdGuardHome` o avvia `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **`GoodbyeDPI` incompatibile con EDR, anti-cheat o DPI rigoroso dell'ISP** | `Resolve-DnsName github.com -Server 127.0.0.1` riesce, ma i browser si bloccano (`ERR_CONNECTION_RESET`). | Arrestare `GoodbyeDPI` ripristina immediatamente il caricamento delle pagine. | `Stop-Service GoodbyeDPI -Force` (mantiene attiva la protezione completa DNS-over-Tor). |
| **Falsi blocchi selettivi (`ERR_ADDRESS_INVALID` / HaGeZi / Sentinella IA)** | Specifici servizi legittimi o CDN non si caricano mentre altri funzionano. | Controlla *Query log* su `http://127.0.0.1:3000` per `0.0.0.0` (`blocked_services`) o regole di quarantena dinamica da `ai_dns_guard.js`. | Sblocca il servizio o aggiungi `@@||domain^$important`, poi esegui `Clear-DnsClientCache` e `Ctrl+F5`. |
| **Entry Guard Tor morto o throttling dell'ISP** | `tor` è `Running` su `9050`, ma `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` fallisce ripetutamente. | `scripts\tor-bridges.ps1 -Check` segnala fallimenti persistenti in uscita. | Ruota i circuiti (`SIGNAL NEWNYM`) o abilita `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Verifica Zero-Trust (dimostrare che nulla è simulato)

Per verificare empiricamente e in modo indipendente (oltre a `test_fortress.ps1` e `verify_snort.ps1`) che il firewall blocchi i reali leak su `8.8.8.8`/`853`, che DNSSEC rifiuti `dnssec-failed.org`, che Tor instradi effettivamente il traffico fuori dal tuo ISP, che `alert.ids` cresca byte per byte su frame reali e che il Watchdog riavvii i servizi terminati in `< 40 s`, segui gli 8 test in **[VERIFICACION-CERO-CONFIANZA.it.md](VERIFICACION-CERO-CONFIANZA.it.md)**.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
