# Problemlösning

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Utan Internet efter installation

1. Kontrollera att AdGuard svarade:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Avrätta misslyckande med tecken:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Om loggen säger `MODO EMERGENCIA`, DNS redan på `1.1.1.1` och regler
anti-escape är avstängda: Du fick nätverket tillbaka. Kolla varför AdGuard inte är det.
Börjar (`AdGuardHome.log`).

## "port 53 i bruk" eller AdGuard startar inte

`SharedAccess` (ICS) kapningsport. Installeraren neutraliserar den. Om något
Reaktiverad (en uppdatering, mobil åtkomstpunkt), re-run:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Varning: med `SharedAccess` inaktiverad,  Windows mobil genväg
fungerar *. USB tipping gjorde.

## DNS fungerar men `.onion` domäner inte

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Om det inte finns någon slutpunkt har `torrc` inte `DNSPort`. Copia `config/torrc.template` och
Reboot Tor.

## Tor ansluter men latensen är hög

Förväntad: Varje kall konsultation korsar tre hopp. Kontrollera den cache från
AdGuard är aktiv och `MaxCircuitDirtiness` är inte för låg (1800 s)
det rekommenderade värdet). Om IAPA stryper Tor, aktiverar åsar på `torrc`.

## Sedinelen startar eller startar inte med en loop

The Watchdog ger honom inte tillbaka om hans referenser saknas. Check:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Typiska orsaker:

| Symptom på loggen | Orsak | Beslut |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` frånvarande eller tom | Skapa `config/.env` från `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Nyckeln saknas | Sätt nyckeln eller `AI_MODE=off` |
| `Sin lanzador` på `watchdog.log` | Inga kopior av `.cmd` | Kör installationsprogrammet igen |

## Många ackumulerade `wscript.exe` processer

Det var buggen av version 1.0.0: Vakthunden lanserade en ny kruka var 30: e utan
Kontrollera om det har varit en på hans flygning. Version 2.0.0 förhindrar detta med upptäckt av
Nuvarande pitcher och kylning på 5 minuter. För att rensa de kvarvarande:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome eller Edge ignorerar filtrering

De har sin egen DoH. Applicera politik och kolla på `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## Sviten säger AVSO på decoy check

Om decoy lanserades av SYSTEM, är dess kommandorad inte läsbar utan höjd. Det är
En **märker**, inte en riktig bugg: kör sviten som administratör.

## Jag vill ångra allt

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Håll konfiguration, loggar och säkerhetskopior om du inte lägger till `-RemoveData`.

## Klockhunden uppdaterar inte hjärtslag (test 13)

Om `watchdog.heartbeat` har timmar eller dagar, kontrollera uppgiften och dess identitet:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard kör en `permcheck` som kan ta bort SYSTEM från ACL-katalogen.
Därför bör vakthunden köras med hantering av användarkonto på S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Om filen inte kan läsas / skriva, fixa din ACL med en förhöjd konsol:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Registrera inte klockan hunden som SYSTEM: ACL kan ta bort den på
Nästa start av AdGuard.

## WiFi eller IPv6 fortsätter att använda routern

Om ett gränssnitt bevarar `192.168.0.1` eller en IPv6 `fec0:...` DNS, problem inte
Det är på AdGuard men i adapterns konfiguration. Kolla alla
gränssnitt, inklusive virtuella och avlägsna gränssnitt:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

I en förhöjd **-konsol** gäller återigen Failsecure:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Rätt status är `127.0.0.1` för IPv4 på alla gränssnitt
No-loopback med en IP-adress. Om IPv6-högen är aktiverad, lägg till `::1` och
Kontroll 17 gör ett verkligt samråd med IPv6. Om funktionshindrade
policy (`DisabledComponents=255`), det finns ingen IPv6-adress för att konfigurera och
Suite accepterar IPv4 som fullständig status. Detalj:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.sv.md).

## DNS tillbaka endast till 127.0.0.1

Det är det förväntade resultatet av Failsafe `AdGuardHome_DNS_Failsafe`: Ja.
AdGuard svarade, antog `127.0.0.1` så att systemet inte gick ut från DNS. Nej.
Ett läckage eller ett fel i test 17.

`AdGuard_Block_Outbound_DNS_UDP` och
`AdGuard_Block_Outbound_DNS_TCP` blockport 53 för **någon**
program (`Program=Any`) inklusive router. Det är därför DHCP (`192.168.0.1`) inte
beslut; Den enda funktionella statusen är `127.0.0.1`. Kolla med:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

`test-dhcp-mode.ps1` script är en diagnos: tillfälligt inaktiverar
DNS 53, DHCP åtgärder och **återställa endast** `127.0.0.1`, regler och
uppgifter. Använd inte den som en permanent konfiguration. För att fixa DNS form
Använder medvetet:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

På detta nätverk avvisar routern DNS även med reglerna, så
DHCP löser inte. Öppna inte port 53 och hoppas fixa det.

## NetBIOS kvarstår vid 1/2 efter härdning

Registret är redan på `NetbiosOptions=2`, men adaptern kan bevara
tidigare status upp till omstart. `harden-network-protocols.ps1` och
Starta om Windows Du behöver inte köra om härdningen.

## Avvisad tillgång till Fortress.manifest.json (test 21)

manifestet innehåller inga hemligheter och bör läsas utan höjd. Ett
hög konsol:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenererar manifestet efter att ha ändrat skript; Annars test 21 samt
Misslyckades av en föråldrad hash.

## Stängt Tor: broar (`tor-bridges.ps1`)

Om Tors bootstrap blir fast eller output misslyckas ihållande:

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

## Unarrived alerts (`fortress-alerts.ps1`)

1. Kontrollera aktuell status (utan att visa tokens):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Kontrollera att `ALERTS_ENABLED=1` är på `config\.env`.
3. `NTFY_URL` accepterar endast `https://` eller `http://127.0.0.1` / `http://localhost`
(Exteriör HTTP-adresser avvisas för att undvika att filtrera utrustningens namn till
förstås).
4. Om en varning utelämnades med `rate-limited`, är det inuti fönstret
`ALERT_MIN_INTERVAL` (som standard 300 s per kod).

## Omvänd rotation (`rotate-upstream.ps1`)

Om `rotate-upstream.ps1` utmaningar förändras (`rolledBack=true` på
`data\upstream-rotation.state.json`), backup återställdes automatiskt
`.bak-rotation-*` eftersom `--check-config`, YAML eller
DNS senare sond på `127.0.0.1:53`. Kontrollera kandidater och simulera utan
Skriv:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## En legitim webbplats visar `ERR_ADDRESS_INVALID` (p. 3) e. g `netflix.com`)

Snort fungerar i passiva IDS och **gör inte** blockera webbsidor. Om webbläsaren visar `ERR_ADDRESS_INVALID`, AdGuard Home svarar `0.0.0.0` eftersom tjänsten visas i `filtering.blocked_services.ids` eller en `C:\AdGuardHome\AdGuardHome.yaml` blockera regeln.

1. Kontrollera vilken regel som blockerar dem på webbpanelen (`http://127.0.0.1:3000` -> *Filters ->* eller  Consultation Record).
2. Uttag motsvarande tjänst från  Closed Services och rensa Windows DNS cache (`Clear-DnsClientCache`) och ladda om med `Ctrl+F5`.

## `snort.exe -V` eller `SnortIDS` misslyckas med DLs x86 eller `Npcap`

Den officiella Snort 2.9.20 Win64 installer innehåller 32-bitars Winpchap DLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) inuti `C:\Snort\bin\`. Kör `scripts\setup-snort.ps1` (eller flytta dem till `C:\Snort\bin\legacy-x86-winpcap-bak\` och lägg till `C:\Windows\System32\Npcap` till system `PATH`) utan att röra `WinDivert`.

För att kontrollera hela högen vid 1 klick, dubbelklicka på `COMPROBAR_SNORT.cmd` (eller `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Använd på universitet, arbetsplatser och med VPN

Ansluta en skyddad utrustning med **Fästningen** i ett institutionellt nätverk (universitetscampus, *eduroam*, sjukhus, kontor) eller kombinera med en **VPN** (institutionell eller kommersiell) introducerar specifika interaktioner mellan lokala WFP brandvägg, Tor / WinDivert tunnlar och virtuella adaptrar. Om du förlorar Internet i dessa scenarier, här är ett exakt diagnosskikt av cape.

```mermaid
flowchart TD
    Red["🏫 Universitetsnätverk / VPN"] --> Gate{"Captive portal eller Tor/53-blockering?"}
    Gate -->|"Captive portal / inget tidigare internet"| Fail1["⚠️ Failsafe ser 127.0.0.1:53 TCP aktiv<br/>Går inte till EMERGENCY; brandvägg blockerar :53 DHCP"]
    Gate -->|"NGFW-brandvägg blockerar Tor eller UDP :53"| Fail2["⚠️ Tor 9050 eller Unbound 5335 blockerad<br/>Brygga 5336 returnerar SERVFAIL"]
    Gate -->|"Split-DNS VPN eller aktiv kill-switch"| Fail3["⚠️ failsafe/analyzer tvingar 127.0.0.1 på VPN-NIC<br/>:53/NRPT-blockering bryter intranät eller kill-switch"]
    Gate -->|"HaGeZi-filter + GoodbyeDPI-MTU"| Fail4["⚠️ filter_52 blockerar VPN-värd eller WinDivert fragmenterar paket vid låg MTU"]
```

### Scenario 1: Internet klippt på universitet / centrum med endast fästningens DNS

Även om **och** fortfarande har aktiverats utan VPN, är det vanligt att förlora anslutningen genom att ansluta till ett centrums WiFi eller kabel av fem konkreta tekniska skäl:

1. **captive portal fäst vid stängd slinga (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` kontrollerar om AdGuard lever genom att öppna en TCP-uttag till `127.0.0.1:53` (`Test-AdGuard53`), och löser inte faktiska domäner (precis för att undvika falskt positivt om bara en uppströms misslyckas).
   - Eftersom `AdGuardHome.exe` förblir lokalt aktiv kommer **Failsecure inte in i `MODO EMERGENCIA`**: håller `127.0.0.1` i Wi-Fi-adaptern och håller `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) aktiverat.
   - Campus routern avlyssnar eller kräver att han använder sin interna DNS DHCP (`10.x.x.x` / `172.16.x.x`) omdirigera till inloggningswebbportalen och skära trafiken till Internet upp till autentisering. Outcome: Tor `9050`) inte kan slutföra *Bootstrap*, `doh-tor-bridge.js` (`5336`) returnerar `SERVFAIL` och Windows kan inte lösa portalen av UDP `:53` Blockeras av Firewall.
2. **University brandväggar som blockerar direktnoder eller offentliga** Tor DoH:
   - Många campus använder NFW / IPS brandväggar som blockerar Tors TLS-portar eller utskrifter (`9001`, `9030`, Tor-kataloger) och blockerar DoH offentliga bilder.
   - Symptom: Windows indikerar begränsad åtkomst eller *utan* Internetåtkomst `127.0.0.1:53` lyssnar men icke-kallade konsultationer löper ut (`upstream_timeout: 5s` på `AdGuardHome.yaml` går ut redan innan `12s` från `doh-tor-bridge.js` bro).
   - lösning: aktiverade **-broar (`snowflake` eller `obfs4`)**med `scripts\tor-bridges.ps1` och använd profilen**`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS (institutionell proxy MITM) eller WPAD / PAC**:
   - `doh-tor-bridge.js` är strikt giltig med servern TLS certifikat DoH fjärrkontroll (`dns.quad9.net`, `cloudflare-dns.com`) av DoH en fasta bilder på SOCKS5. Om centrum tvingar en HTTPS-proxy med eget certifikat innan du lämnar eller stör SSL utan funktionell Tor-bro, misslyckas TLS-anslutningen.
   - `scripts/harden-network-protocols.ps1` sätter `AutoDetect = 0` och `DisableWpad = 1`: Om centrum kräver WPAD / PAC autodiscovery för att ge HTTP / HTTPS-utgång till webbläsare, kommer webbnavigeringen att blockeras även om DNS svarade.
4. **Använda `privacy` (Unbound rekursiv `:5335`)**-profil:
   - `privacy`-profilen rensar direkt DNS (`53/UDP`) -konsultationer från Unbound till root / TLD / auktoritativa servrar. Nästan alla offentliga och universitetsnätverk blockerar trafiken till `53/UDP`-porten som inte går till sin egen interna DNS-server, vilket leder till total `SERVFAIL` och tillbaka till `tor`-profilen.
5. **`GoodbyeDPI` (`WinDivert64.sys`) störningar med NAC 802.1X eller TSO strikt**:
   - Om centrum använder nätverksåtkomstövervakning (*Nac*), 802.1X portaler eller *mellanbox* känslig för `ClientHello` TLS fragmentering / TTL-hantering, `GoodbyeDPI` kan få alla HTTPS-anslutningar hängde (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) även när DNS fungerar.

### Scenario 2: Internet cut med en VPN + fästning DNS

När aktiverar en **VPN VPN VPN** (universitetet som *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard* och eller kommersiell som *Mullvad*, *PrononVPN*, *Tailscale*) ovan **Fästningen**De kan kollidera**sju mekanismer samtidigt** och skär både centrumets intranät och Internet:

1. **VPN virtuell adapter kapning av `failsafe-dns.ps1` och `fortress-analyzer.ps1`**:
   - Båda båda `Get-TargetAdapters` (`failsafe-dns.ps1`) som `Get-FortressAdapters` (`fortress-analyzer.ps1` listar alla adaptrar (`Get-NetAdapter -IncludeHidden`) med en IP och utan namn `*Loopback*` Vad **inkluderar VPN: s virtuella kort** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Varje `1–2 minutos` skriver om DNS från VPN-virtuellt gränssnitt genom att returnera det till `127.0.0.1` (och `::1`) och aktiverar `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS Rupture, University Intranet och Windows NRPT regler**:
   - University VPN injicerar vanligtvis en intern privat DNS (`10.x.x.x` / `172.16.x.x`) och **NRPT** (*Name Resolution Policy Table*) för att lösa interna domäner (`*.uni.local`, bibliotek, campus) genom tunneln.
   - Genom att tvinga `127.0.0.1` till VPN-adaptern skickar AdGuard dessa interna namn av Tor till Quad9 / Cloudflare och returnerar `NXDOMAIN`. Och om Windows försöker använda NRPT-tabellen till DNS VPN IP av UDP / TCP `:53`, blockerar `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) dem tyst. Många företags VPN-kunder upptäcker DNS och **-hantering stänger tunneln eller blockerar hela nätverket för**-säkerhet.
3. **Front konflikt med kommersiell *Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - VPN-klienter med skydd *anti-DNS-läcka* genom brandvägg någon trafik till `127.0.0.1:53` eller ut ur tunneln medan Fästningens regler (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) blockerar alla försök att använda VPN-leverantörens DNS. Båda batterierna passerar inte DNS-konsultationer: total förlust av anslutning (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Stängt av listan `HaGeZi filter_52`**:
   - `config/AdGuardHome.template.yaml` lista **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** har aktiverats som standard. Om VPN försöker lösa domänen för sin catwalk (`vpn.universidad.edu` eller kommersiella servrar) via AdGuard Home, kan den listan returnera `0.0.0.0` / `NXDOMAIN` och hindra tunneln från att ansluta eller återansluta.
5. **Rebuilding Tor-kretsar över VPN och timeouts (`5s` vs. `12s`**:
   - När du går upp eller faller ändrar VPN-tjänsten Windows-standardvägstabellen. De aktiva kretsarna av `tor.exe` (`9050`) förlorar sin fysiska väg och måste omförhandla 3 *hoppar in i* från VPN-tunneln. Under dessa 10-30 sekunder - eller om VPN har hög latens - `5s` timeout på AdGuard (`upstream_timeout: 5s`) skär efterfrågan innan `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) slutar, översvämning med `SERVFAIL`.
6. **Dubbel fragmentering av `GoodbyeDPI` + MTU reducerad från VPN**:
   - Tunes som WireGuard (`MTU ~1420`) eller OpenVPN / IPsec (`MTU 1280–1380`) minskar IP-belastningen. Om `GoodbyeDPI` (`WinDivert`) fragmenterar TCP eller TTL-rubrik på en redan inkapslad trafik eller gränssnittsbrytning, är HTTPS-sessioner frysta efter DNS-lösning.
7. **Ett privat sortiment med `VirtualAddrNetworkIPv4 10.192.0.0/10` från Tor**:
   - På `config/torrc.template`, Tor mapia `.onion` på `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Om universitetsnätverket eller DHCP-poolen i VPN-tilldelar bilderna i samma segment kommer det att finnas konflikter med routing med lokal trafik / VPN.

### Specifik diagnos i universitetsmiljö eller med VPN

Kör dessa kommandon på **PowerShell som** Administrator för att se exakt vad som skär nätverket:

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

### Hur man löser och arbetar säkert på universitet / VPN

#### Alternativ A: Bor med AdGuard + Tor (VPN University Split-DNS eller nätverk med censur)

1. Om VPN inte ansluter, kontrollera konsultationsposten (`http://127.0.0.1:3000`) och lägg till *Custom Rules* ett prioriterat undantag för din VPN-domän om `HaGeZi filter_52` blockerar den:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. Tidsutbudet går upp genom att ändra till `censorship`-profilen (`upstream_timeout: 10s`) och, om campus blockerar Tor direkt, aktiverar `snowflake`-broar:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Om HTTPS-webbplatser hängs med aktiverad eller eduroan VPN medan du löser DNS, stoppar tillfälligt bara `GoodbyeDPI` (DNS-tunnel om Tor förblir intakt):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Om intranät eller VPN använder `10.192.0.0/10`, `VirtualAddrNetworkIPv4` i `%APPDATA%\tor\torrc` (eller `C:\AdGuardHome\tor\torrc`) en `172.16.0.0/12` och startar om `tor`.

#### Alternativ B: Ren tid (fångst portaler, WPAD)

> **Viktig:** Det räcker inte att köra `failsafe-dns.ps1 -Restore`, eftersom `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) och `AdGuardHome_Fortress_Guard` (10 min) uppgifter skulle återställa `127.0.0.1` och brandvägg regler automatiskt efter några minuter.

**1. Lån fästningen för att autentisera den fångna portalen eller använda inkompatibel företags VPN:**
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

**2. Återaktivera hela fästningen efter avslutad (efter att ha passerat den fångna portalen eller koppla bort VPN):**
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

## Ytterligare katalog över potentiella nedskärningar av internetanslutning

Utöver universitets- och VPN-scenarier täcker följande tabell alla andra kända fel som kan lämna utrustning helt eller delvis utan internetåtkomst:

| Orsak till domstol | Typiska symtom | Extent diagnos | Beslut |
|---|---|---|---|
| **Hotel / flygplats / tågfångstportal**| Wi-Fi säger "Connected without the Internet" Webbläsaren öppnar inte HTTPS-åtkomstsidan eller webbplatser. | `failsafe-dns.ps1` ser `127.0.0.1:53` levande och blockerar UDP `:53` till routerns DHCP. | För att tillfälligt köra**Option B (Clean Template)** från föregående avsnitt för att autentisera portalen och aktivera igen senare. |
| **Fold System Watch (NTP / CMOS / dual-boot)**| Nästan**alla** domäner misslyckas (`SERVFAIL`) och Tor avslutar inte bootstrap även om det fysiska nätverket har en utgång. | Kontrollera tiden med `Get-Date` och `w32tm /query /status`. Tor avvisar konsensus utanför fönster och DNSSEC (`enable_dnssec: true`) ogiltigförklarar giltiga `RRSIG`-signaturer. | Synkronisera manuellt (`w32tm /resync /force` eller Windows Time Riktningar) och återställa `tor` och `AdGuardHome`. |
| **Profil `privacy` (Unbound `5335`) på ISP / routerfilter `:53` utgående** | När du passerar till `-Profile privacy` förloras all navigering samtidigt. `tor` kommer tillbaka. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` slutar tid: UDP / TCP `:53`-genvägsnätverk direkt från Unbound. | Tillbaka till `tor` profil: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Network IPv6-bara eller RDNSS `fec0:...` med `aaaa_disabled: true`** | Mobila nätverk eller dual-stop campus tilldela endast funktionell IPv6 eller annan DHCPv6-server. | `Get-DnsClientServerAddress -AddressFamily IPv6` visar operatören DNS eller IPv4 vägfel på `Get-NetRoute`. | I nätverk med en faktisk infödd och icke-operativ IPv6-stack, kontrollera `ClientUseIPv6` på `torrc` och `aaaa_disabled` på `AdGuardHome.yaml`, eller pausa med alternativ B. |
| **Fast Switch WiFi ↔ Ethernet / USB Dock eller** Hibernation vaknar | Efter att ha återupptagit den bärbara datorn eller beslagtagit en Ethernet USB-C (`Ethernet 2`) adapter, allt ger timeout för 30-90 s eller inte löser. | `watchdog.ps1` synkroniserar endast `bind_hosts` för `Wi-Fi` och `Ethernet` verbatim alias och tidigare TCP / TLS sessioner av Tor och `doh-tor-bridge.js` hängs. | `Restart-Service tor -Force`, återställ `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` och `brave://restart` / `chrome://restart` uppgift. |
| **Bridge DoH / Tor `5336` stoppade eller mättade** | `AdGuardHome` svarar på `:53` TCP men varje icke-kakad fråga returnerar `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` misslyckas eller `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` visar på varandra följande TLS / SOCKS5 fel. | Kör `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` eller återställ `AdGuardHome_Fortress_DoHBridge` manuellt. |
| **Manuell stängning / krasch av `AdGuardHome` innan du kör Failsecure (2 min fönster)** | Navigationen klipps plötsligt efter att AdGuard stoppats för hand. | `Get-Service AdGuardHome` är `Stopped` medan `AdGuard_Block_Outbound_DNS_UDP/TCP` förblir på `Enabled=True`. | Starta `Start-Service AdGuardHome` eller kör `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` omedelbart. |
| **Inkompatibilitet med `GoodbyeDPI` med EDR, anticheats eller IPS** | `Resolve-DnsName github.com -Server 127.0.0.1` fungerar men webbläsaren misslyckas med `ERR_CONNECTION_RESET` eller oändlig belastning. | Genom att stoppa tjänsten `GoodbyeDPI` laddas sidan samtidigt. | `Stop-Service GoodbyeDPI -Force` (om snittet kvarstår med återställning, sätt läge i tjänst eller underhåll DNS / Tor utan `WinDivert`). |
| **False selektiv block (`ERR_ADDRESS_INVALID` / HaGeZi / Sentinel AI listor)** | En eller flera konkreta legitima webbplatser slutar öppna med ett partiellt fall. | I `http://127.0.0.1:3000` (*Record av konsultationer*) domän har blockerats (`0.0.0.0` av `blocked_services` eller styr `ai_dns_guard.js`). | Avblockera service eller lägg till undantag `@@||dominio^$important` och kör `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Tors inträdesvakt faller eller strypt av** | Tors `Running` och `9050` lyssnar men `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` är dålig och dålig. | `scripts\tor-bridges.ps1 -Check` rapporterar ihållande utgångsfel eller stagnerad bootstrap. | Rotera krets eller aktivera `snowflake` / `obfs4` bron: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero Trust Check (kolla att det inte finns något falskt)

Om du vill kontrollera empiriskt och självständigt (bortom `test_fortress.ps1` och `verify_snort.ps1`) att brandvägg blockerar faktiska läckor till `8.8.8.8` / `853` att DNSSEC Avvisad `dnssec-failed.org` Att Tor ändrar din utgång IP utan att använda din IPS. `alert.ids` och att Watchdog återupplivar tjänster som har gått förlorade på mindre än `40 s` efter 8 tester av **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.sv.md)**.
