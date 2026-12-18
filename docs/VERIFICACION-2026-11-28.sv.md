# Övervakning och korrigering av fästningen - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**paketversion: `2.0.4`.**

## Outcome

Den kompletta sviten avslutad vid **23 / 23 avancerade**-test efter korrigering
Misslyckad ACL, Heartbeat, NetBIOS och robusta DNS-tester.

- **innan:** 20/23.
- **efter:** 23/23.
- **DNS-system:** `127.0.0.1` (AdGuard Home).
- **Internet: Operativ** genom AdGuard / Tor `example.com` löser.
- **-tjänster:** AdGuard Home, Tor SOCKS5 `9050`, DNS infödd till Tor `5350`,
DoH `5336` bro och aktiv klockhund.
- **Manifesto:** 38 filer, regenererade och läsbara.
- **NetBIOS / SMBv1:** inaktiverade en återställning förblir enastående för
NetBIOS förändring är fortfarande fullt effektiv.

> **Viktig DNS-not:** i början av denna runda adaptern
> Ethernet hade redan `127.0.0.1` som DNS. Han försökte komma tillbaka till DHCP
> • respektera villkoret att inte manuellt ställa in DNS utan fel
> (`AdGuardHome_DNS_Failsafe`) återanvänds och dessutom regler
> `AdGuard_Block_Outbound_DNS_UDP/TCP` blockport 53 för **någon**
> program. Med DHCP förblev systemet utan upplösning. med `127.0.0.1`
> fungerar. `127.0.0.1` bevarades för att undvika att bryta Internet. Han lämnade inte en
> Ny konfiguration: Det var det befintliga tillståndet som Failsecure håller.

## Baslinje

Inledande genomförande:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

Tillgången nekades också när de läste `edition-hardening.report.json` och
`fortress.manifest.json` från användarkonto.

## Rött orsaker och korrigeringar

### 1. Old Heartbeat (Test 13)

**Orsak:** klockhund kördes som `SYSTEM`. AdGuards `permcheck`
Hem tar bort `SYSTEM`: s post från ACL-katalogen efter start, så
Att processen slutade skriva `watchdog.heartbeat`. Dessutom uppgiften
`AdGuardHome_Fortress_Watchdog` hölls.

**Corrigendum:**

- Watchdog och Guardian Reregistered med `ARCKANGEL\jpsca`-konto
`LogonType = S4U` och `RunLevel = Highest`, inte som `SYSTEM`.
- `watchdog.heartbeat` blev gruppadministratörernas och
tilldelas skriva till administratörer och läsa till användare samtidigt som de upprätthåller
Skriv för SYSTEM.
- Reinitierad Watchdog Heartbeat kontrolleras på 10 s och sedan 3 s i den slutliga sviten.

### 2. Avvisad tillgång till manifest och rapport (test 21)

**Orsak:** JSON-diagnosen hade ett ACL som inte inkluderade läsning för
`BUILTIN\Usuarios` Sviten körs utan höjd.

**Corrigendum:**

- `takeown /A` och `icacls` med Sids (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) och `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` och
`watchdog.heartbeat`.
- Regrown med `integrity-check.ps1 -Create` 38 filer.
- manifestet och rapporten kan läsas utan höjd.

### 3. NetBIOS enastående (test 22)

**Orsak:** Hardening hade inte kunnat slutföras eftersom
`network-hardening.state.json` har inte skrivit för administratörer.

**Corrigendum:**

- Status ACL korrigerades och kördes
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` med Exit 0.
- Fitted LLMNR, WPAD, NetBIOS på TCP / IP (1 adapter) och SMBv1 server.
- **örhängen:** Omstart för att ha NetBIOS och SMBv1 helt
Militär personal Registreringens status har redan rätt.

### 4. Fragile DNS-test (test 4, 5, 6 och 18)

**Orsak:** Suite använde `Resolve-DnsName -QuickTimeout` och
`nslookup -port`, de är opålitliga i alla Windows-versioner och kan
ge falskt positivt eller blockerat.

**Corrigendum:**

- Kontrollerna använder `Test-FortressDnsQuery` `fortress-health.ps1`:
DNS-konsultation, explicit timeout, explicit port och RCODE.
- Test 5 (`.onion`) och Test 6 (NXDOMAIN) använder samma sond.
- Test 18 använder sonden mot port 5335/5336, utan att förlita sig på `nslookup`.
- Test 17 returnerar **WARN** om DNS är automatiska: Det är aktiveringen.
slutgiltigt utestående, inte ett misslyckande av fästning. med `127.0.0.1` returnerar OK.
- Granskning av falskt positivt: Test 1/3 avvisade bindningar utanför loopback
Test 2 kräver att bekräfta `IsTor` med 3 reattempts och timeout på 15 s (först
Tor-kretsen kan ta ett tag) Test 14 kräver ett aktivt felsäkert test 16
meddela om Hash saknar test 19 varnar om vakthund / vårdnadshavare
funktionshindrade test 21 anger om `integrity-check.ps1` förblir.

### 5. Watchdog och Guardian som SYSTEM

**Orsak:** AdGuard ACL tar bort SYSTEM The Guardian och Watchdog kunde
av tillstånd att skriva inloggning / Heartbeat.

**Corrigendum:**

- `watchdog.ps1` och `install_fortress.ps1` registrerar uppgifter med användare
För närvarande (S4U, Högst) när de inte körs som SYSTEM.
- The Guardian bevarar höjdlogiken men tvingar inte längre SYSTEM till en
regelbunden installation.
- Heartbeat är skrivet i början av varje cykel Inget skrivfel
stoppa klockhunden.

### 6. `repair-system.ps1` ändrade DNS utan varning

**Orsak:** script bifogas `127.0.0.1` till alla IPv4-adaptrar varje gång
Det var spring. Därför förblev Ethernet manual efter
Återställning till DHCP.

**Corrigendum:**

- Nya `-SetSystemDns` parameter. Utan det spelar **-skriptet inte** DNS och lämnar
Ett meddelande på loggen.
- Den slutliga aktiveringen bör vara explicit:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- Installationsprogrammet håller på att ställa in `127.0.0.1` som en del av installationen. Det är hans
Det förväntade beteendet av fästningen.

### 7. Automatisk DNS är inte möjligt med anti-flyktingregler

**Bevis:** efter `Set-DnsClientServerAddress -ResetServerAddresses`,
gränssnittet förblev på `192.168.0.1` och DHCP aktiverat men:

- `Resolve-DnsName example.com` tillbringade sin väntetid.
- `Resolve-DnsName example.com -Server 192.168.0.1` tillbringade också sin tid.
- `Resolve-DnsName example.com -Server 9.9.9.9` tillbringade också sin tid.
- `Resolve-DnsName example.com -Server 127.0.0.1` återvände
  `104.20.23.154`.
- Failsafes logg visas på 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` och
`AdGuard_Block_Outbound_DNS_TCP` har `Program = Any`, `RemoteAddress = Any`
och `RemotePort = 53` De blockerar alla DNS men den loopback som AdGuard deltar.
Det är därför den funktionella statusen är `127.0.0.1`. Failsafe
`AdGuardHome_DNS_Failsafe` (andra än `AdGuardHome_Fortress_Failsafe`, som
Reapply några minuter.

**beslut:** inaktiverar inte Failsafe eller öppna port 53 utan en översyn
Att göra det skulle lämna systemet utan upplösning eller tillåta läckage.

### 8. Kontroll DHCP Test (17: 48)

`test-dhcp-mode.ps1` kördes med automatisk restaurering på `finally`:

- `AdGuardHome_DNS_Failsafe`, Guardian och Watchdog har pausats.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` avaktiverades tillfälligt.
- Ethernet stannade på DHCP med DNS `192.168.0.1`.
- Roulters TCP 53 svarade `True` men DNS-konsultationer
**avvisade** (`REFUSED`).
- Systemet och HTTPS har misslyckats. skriptet återställda regler, uppgifter och
`127.0.0.1` omedelbart.
- Användaren godkände uttryckligen slutstatusen `127.0.0.1`.

Slutsats: routern erbjuder inte en användbar DNS; DHCP kan inte lösa
Detta nätverk utan att ändra routern eller tillåta direkt offentlig DNS. Staten
`127.0.0.1` är den godkända och enda funktionella.

## Repository förändringar

| Ficero | Förändring |
|---|---|
| `scripts/test_fortress.ps1` | Reaktuell DNS i 4/5/6/18 test 1/2/3/14/16/19/21 utan falskt positivt ärligt WRNA vid test 17 |
| `scripts/watchdog.ps1` | Väktare med S4U-användare när det inte är SYSTEM-verifierat befintligt hjärtslag |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` och `set-adguard-upstreams.js` klocka med användaren S4U |
| `scripts/repair-system.ps1` | Konsoliderad: ACL, regler inkommande 3000 / 9050, uppgifter S4U, härdning, DNS och manifold. `-SetSystemDns` fast `127.0.0.1` Utan flaggan rör inte DNS |
| `scripts/test-dhcp-mode.ps1` | DHCP diagnos med automatisk restaurering är inte en vanlig körning |
| `docs/VERIFICACION-2026-11-28.md` | Detta dokument |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Referenser och diagnos |

Kopior som används på `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` och `repair-system.ps1`. fläckar av en
endast användning eliminerades; DHCP-diagnos lever endast i förvaret och lever inte
Kopior till loppet.

## Slutbevis

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

Suite returnerar nu **examen 0 endast om `$passed -eq $total`**. Alla
`FAILED` eller `WARN` produktion **EXIT 1** så att CI eller ett manus inte kan
Spela som framgång en ofullständig svit. `repair-system.ps1` kommer också ut
med **EXIT 1** om AdGuard inte löser efter reparation.

Reproducerat kommando:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Avgång sparad på [test-final-20261128.txt](test-final-20261128.txt) och på
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Gränser och nästa steg

1. **starta om Windows** för att slutföra NetBIOS / SMBv1. Suite läser redan
Rätt status, men adaptern kan bevara NetBIOS för att starta om.
2. **Kör inte** `test-dhcp-mode.ps1` när du använder: Deaktiverad
Tillfälliga anti-flyktregler för att mäta DHCP. Det är auto-lt återställd,
Men detta är inte ett produktionsskript. Den slutliga DNS kommer medvetet att ställas in
med `repair-system.ps1 -SetSystemDns`.
3. **Avaktivera inte `AdGuardHome_DNS_Failsafe`** utan en alternativ plan: Det är hans
Det håller DNS på `127.0.0.1` som AdGuard svarar.
4. **Log av AdGuard:** `C:\AdGuardHome\AdGuardHome.log` behåller ingångar
gammal och för närvarande tjänsten inte skriva där Det påverkar inte sviten. Om
kräver servicediagnos, granska `log.file` konfiguration.
5. **GitHub:** publicerad i `main` gren av
`github.com/jpscalero/adguardhome-tor-dns-fortress` med
2.0.4. Ingen tagg skapades eller släpptes automatiskt.

## Repository och publicering

- Pension: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, `main` gren).
- Status: publicerad i `main` med åtagandet av version 2.0.4. inkluderar
tidigare förändringar i fästningen som väntade på trädet.
- Ingen tagg skapades eller släpptes automatiskt. GitHubs release genereras med
arbetsflödet `release.yml` när det skickas till en befintlig tagga.

## Hur man vänder

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Innan du återvänder, exportera en kopia av `AdGuardHome.yaml` och `config\.env`.
manifestet ersätter inte en säkerhetskopia av data.
