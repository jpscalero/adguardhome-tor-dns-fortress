# Problemlösung

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Ohne Internet nach der Installation

1. Überprüfen Sie, ob AdGuard geantwortet hat:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Execut Failsecure mit Zeichen:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Wenn das Protokoll `MODO EMERGENCIA` sagt, ist das DNS bereits bei `1.1.1.1` und Regeln
Anti-Escape ist ausgeschaltet: Du hast das Netzwerk zurückbekommen. Überprüfen Sie, warum AdGuard nicht ist.
Starts (`AdGuardHome.log`).

## "Port 53 in Gebrauch" oder AdGuard startet nicht

`SharedAccess` (ICS) Entführungshafen. Der Installateur neutralisiert es. Wenn überhaupt
Reaktiviert (Update, mobiler Access Point), Wiederholung:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Warnung: mit `SharedAccess` deaktiviert, * * Windows Mobile Shortcut
Werke * *. Das USB-Tipping hat es getan.

## DNS funktioniert, aber `.onion` Domains nicht

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Wenn es keinen Endpunkt gibt, hat `torrc` kein `DNSPort`. Copia `config/torrc.template` und
Tor neu starten.

## Tor verbindet, aber die Latenz ist hoch

Voraussichtlich: Jede kalte Beratung kreuzt drei Sprünge. Überprüfen Sie den Cache von
AdGuard aktiv sein und dass `MaxCircuitDirtiness` ist nicht zu niedrig (1800 s)
den empfohlenen Wert. Wenn IAPA Tor erwürgt, aktiviert Gridges bei `torrc`.

## Das Sentinel startet oder startet nicht mit einer Schleife neu

Der Wachhund gibt ihn nicht zurück, wenn seine Zeugnisse fehlen. Kontrolle:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Typische Ursachen:

| Symptome im Protokoll | Ursache | Resolution |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` abwesend oder leer | Erstellen von `config/.env` aus `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Der Schlüssel fehlt | Legen Sie den Schlüssel oder `AI_MODE=off` |
| `Sin lanzador` bei `watchdog.log` | Keine Kopien von `.cmd` | Führen Sie den Installer erneut aus |

## Viele akkumulierte `wscript.exe` Prozesse

Es war der Bug der Version 1.0.0: Der Watchdog startete alle 30 s einen neuen Pitcher ohne
Überprüfen Sie, ob es einen auf seinem Flug gab. Version 2.0.0 verhindert dies mit Erkennung von
Aktueller Pitcher und Abkühlung von 5 Minuten. Um die verbleibenden zu löschen:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome oder Edge ignorieren Filterung

Sie haben ihren eigenen DoH. Wenden Sie Politik an und überprüfen Sie bei `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## Die Suite sagt AVSO beim Lockvogel-Check

Wenn der Lockvogel von SYSTEM gestartet wurde, ist seine Befehlszeile ohne Höhe nicht lesbar. Es ist
Ein **Hinweis**, kein echter Bug: Führen Sie die Suite als Administrator.

## Ich will alles rückgängig machen

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Bewahren Sie Konfiguration, Protokolle und Backups auf, es sei denn, Sie fügen `-RemoveData` hinzu.

## Der Wachhund aktualisiert den Herzschlag nicht (Test 13)

Wenn `watchdog.heartbeat` Stunden oder Tage hat, überprüfen Sie die Aufgabe und ihre Identität:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

AdGuard führt ein `permcheck` aus, das SYSTEM aus dem ACL-Verzeichnis entfernen kann.
Deshalb sollte der Watchdog mit dem verwaltenden Benutzerkonto bei S4U ausgeführt werden:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Wenn die Datei nicht gelesen / geschrieben werden kann, beheben Sie Ihre ACL mit einer erhöhten Konsole:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Registrieren Sie den Wachhund nicht erneut als SYSTEM: Die ACL kann es bei
Nächster Start von AdGuard.

## WiFi oder IPv6 verwenden weiterhin den Router

Wenn eine Schnittstelle `192.168.0.1` oder ein IPv6 `fec0:...` DNS beibehält, besteht kein Problem
Es ist bei AdGuard, aber in der Konfiguration des Adapters. Überprüfen Sie alle
Schnittstellen, einschließlich virtueller und entfernter Schnittstellen:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

In einer erhöhten **-Konsole** wenden Sie erneut die Failsecure an:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

Der richtige Status ist `127.0.0.1` für IPv4 an allen Schnittstellen
No-Loopback mit IP-Adresse. Wenn der IPv6-Pack aktiviert ist, fügen Sie `::1` und
Check 17 führt eine tatsächliche Konsultation mit IPv6 durch. Wenn behindert durch
Policy (`DisabledComponents=255`), keine IPv6-Adresse zum Konfigurieren und
Suite akzeptiert IPv4 als vollständigen Status. Einzelheit:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.de.md).

## DNS zurück nur auf 127.0.0.1

Es ist die erwartete Leistung von Failsafe `AdGuardHome_DNS_Failsafe`: Ja.
AdGuard antwortete, nahm `127.0.0.1` an, so dass das System nicht aus DNS lief. Nein.
Eine Leckage oder eine Fehlfunktion von Test 17.

Das `AdGuard_Block_Outbound_DNS_UDP` und
`AdGuard_Block_Outbound_DNS_TCP`-Blockport 53 für **beliebige**
Programm (`Program=Any`) inklusive Router. Deshalb ist DHCP (`192.168.0.1`) nicht
löst; Der einzige Funktionsstatus ist `127.0.0.1`. Überprüfen Sie mit:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

Das `test-dhcp-mode.ps1` Skript ist eine Diagnose: vorübergehend deaktiviert
DNS 53, DHCP-Maßnahmen und **stellen nur** `127.0.0.1`, Regeln und
Aufgaben. Verwenden Sie es nicht als permanente Konfiguration. Beheben der DNS-Form
absichtlich verwendet:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

In diesem netzwerk lehnt der router dns auch mit den regeln ab.
DHCP löst nicht. Öffnen Sie nicht Port 53 und hoffen, es zu beheben.

## NetBIOS bleibt bei 1 / 2 nach dem Härten

Das Register ist bereits bei `NetbiosOptions=2`, aber der Adapter kann die
vorheriger Status bis zum Neustart. `harden-network-protocols.ps1` und
Neustart von Windows Keine Notwendigkeit zum erneuten Ausführen des Härtens.

## Verweigerter Zugang zu fortress.manifest.json (test 21)

Das Manifest enthält keine Geheimnisse und sollte ohne Erhöhung gelesen werden. A
Hochkonsole:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regeneriert das Manifest nach Änderung der Skripte; Ansonsten auch Test 21
Fehlgeschlagen durch einen veralteten Hash.

## Geschlossener Tor: Brücken (`tor-bridges.ps1`)

Wenn Tors Bootstrap blockiert wird oder die Ausgabe dauerhaft ausfällt:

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

## Warnmeldungen (`fortress-alerts.ps1`)

1. Überprüfen Sie den aktuellen Status (ohne Anzeige von Token):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Überprüfen Sie, ob sich `ALERTS_ENABLED=1` bei `config\.env` befindet.
3. `NTFY_URL` akzeptiert nur `https://` oder `http://127.0.0.1` / `http://localhost`
(Äußere HTTP-URLs werden abgelehnt, um zu vermeiden, dass der Name des Geräts in
Natürlich.
4. Wenn eine Warnung mit `rate-limited` ausgelassen wurde, befindet sie sich im Fenster
`ALERT_MIN_INTERVAL` (standardmäßig 300 s pro Code).

## Umkehrdrehung (`rotate-upstream.ps1`)

Wenn `rotate-upstream.ps1` Herausforderungen ändern (`rolledBack=true` bei)
`data\upstream-rotation.state.json`), Backup wurde automatisch wiederhergestellt
`.bak-rotation-*`, weil `--check-config`, einige YAML oder
DNS prüft später bei `127.0.0.1:53`. Kandidaten prüfen und simulieren ohne
schreiben:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Eine legitime Website zeigt `ERR_ADDRESS_INVALID` (S. 1). 3) e. g `netflix.com`

Snort arbeitet im passiven IDS und **nicht** Webseiten blockieren. Wenn der Browser angezeigt wird `ERR_ADDRESS_INVALID`, AdGuard Home reagiert `0.0.0.0` weil der Dienst in `filtering.blocked_services.ids` oder eine `C:\AdGuardHome\AdGuardHome.yaml` Sperrregel.

1. Überprüfen Sie, welche Regel sie im Web-Panel blockiert (`http://127.0.0.1:3000` - > *Filter - >* oder  Consultation Record).
2. Ziehen Sie den entsprechenden Dienst von  Closed Services ab und bereinigen Sie den Windows DNS-Cache (`Clear-DnsClientCache`) und laden Sie mit `Ctrl+F5` neu.

## `snort.exe -V` oder `SnortIDS` schlägt mit DLs x86 oder `Npcap` fehl

Der offizielle Snort 2.9.20 Win64-Installer enthält 32-Bit-Winpchap-DLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) innerhalb von `C:\Snort\bin\`. Führen Sie `scripts\setup-snort.ps1` aus (oder verschieben Sie sie zu `C:\Snort\bin\legacy-x86-winpcap-bak\` und fügen Sie `C:\Windows\System32\Npcap` zum System `PATH` hinzu), ohne `WinDivert` zu berühren.

Um den gesamten Stapel mit 1 Klick zu überprüfen, doppelklicken Sie auf `COMPROBAR_SNORT.cmd` (oder `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Nutzung an Universitäten, Büroumgebungen und mit VPN

Verbinden einer geschützten Ausrüstung mit **Die Festung** in ein institutionelles Netzwerk (Universitätscampus), *Eduroam*, Krankenhaus, Büro oder Kombination mit einem **VPN** (institutionelle oder kommerzielle) führt spezifische Interaktionen zwischen lokaler WFP-Firewall, Tor / WinDivert Tunnel und virtuelle Adapter. Wenn Sie in diesen Szenarien das Internet verlieren, finden Sie hier eine genaue Diagnoseschicht nach Umhang.

```mermaid
flowchart TD
    Red["🏫 Universitätsnetzwerk / VPN"] --> Gate{"Captive Portal oder Tor/53-Sperre?"}
    Gate -->|"Captive Portal / kein vorheriges Internet"| Fail1["⚠️ Failsafe sieht 127.0.0.1:53 TCP aktiv<br/>Kein Wechsel in den NOTFALL; Firewall blockiert :53 DHCP"]
    Gate -->|"NGFW-Firewall blockiert Tor oder UDP :53"| Fail2["⚠️ Tor 9050 oder Unbound 5335 blockiert<br/>Brücke 5336 liefert SERVFAIL"]
    Gate -->|"Split-DNS-VPN oder Kill-Switch aktiv"| Fail3["⚠️ failsafe/analyzer erzwingen 127.0.0.1 auf der VPN-NIC<br/>:53/NRPT-Sperre bricht Intranet oder Kill-Switch"]
    Gate -->|"HaGeZi-Filter + GoodbyeDPI-MTU"| Fail4["⚠️ filter_52 blockiert VPN-Host oder WinDivert fragmentiert Pakete bei niedriger MTU"]
```

### Szenario 1: Internetschnitt an der Universität / im Zentrum nur mit dem DNS der Festung

Obwohl **und** noch ohne VPN aktiviert wurden, ist es aus fünf konkreten technischen Gründen üblich, die Verbindung durch die Verbindung mit dem WLAN oder dem Kabel eines Zentrums zu verlieren:

1. **Captive Portal Attachmented To Closed Loop (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` prüft, ob AdGuard am Leben ist, indem ein TCP-Socket zu `127.0.0.1:53` (`Test-AdGuard53`) geöffnet wird, und löst keine tatsächlichen Domänen (genau um falsches Positiv zu vermeiden, wenn nur ein Upstream ausfällt).
   - Da `AdGuardHome.exe` lokal aktiv bleibt, gibt der **Failsecure nicht `MODO EMERGENCIA`** ein: hält `127.0.0.1` im Wi-Fi-Adapter und hält `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) aktiviert.
   - Der Campus-Router fängt ab oder benötigt die Verwendung seines internen DNS DHCP (`10.x.x.x` / `172.16.x.x`), um zum Login-Webportal umzuleiten und den Datenverkehr im Internet bis zur Authentifizierung zu reduzieren. Ergebnis: Tor (`9050`) kann *Bootstrap* nicht abschließen, `doh-tor-bridge.js` (`5336`) gibt `SERVFAIL` zurück und Windows kann das Portal nicht durch UDP `:53` lösen, während es von der Firewall blockiert wird.
2. **University Firewalls, die direkte Knoten oder öffentliche** Tor DoH blockieren:
   - Viele Campusse verwenden NFW / IPS-Firewalls, die Tors TLS-Ports oder Drucke (`9001`, `9030`, Tor-Verzeichnisse) blockieren und DoH öffentliche Bilder blockieren.
   - Symptome: Windows zeigt einen eingeschränkten Zugriff an oder *ohne* Internetzugang `127.0.0.1:53` hört zu, aber nicht gecaked Konsultationen verfallen (`upstream_timeout: 5s` bei `AdGuardHome.yaml` läuft noch vor `12s` von `doh-tor-bridge.js` Bridge ab).
   - Lösung: aktivierte **-Brücken (`snowflake` oder `obfs4`)**mit `scripts\tor-bridges.ps1` und verwenden das Profil**`censorship`** (`upstream_timeout: 10s`).
3. **Inspection TLS (institutioneller Proxy MITM) oder WPAD / PAC**:
   - `doh-tor-bridge.js` streng gültig mit dem Server TLS Zertifikat DoH remote (`dns.quad9.net`, `cloudflare-dns.com`) von DoH a Fixed pics auf SOCKS5. Wenn das Zentrum einen HTTPS-Proxy mit seinem eigenen Zertifikat erzwingt, bevor es SSL ohne funktionale Tor-Bridge verlässt oder intercetes, schlägt die TLS-Verbindung aus.
   - Außerdem setzt `scripts/harden-network-protocols.ps1` `AutoDetect = 0` und `DisableWpad = 1`: Wenn das Zentrum WPAD / PAC-Autodiscovery benötigt, um HTTP / HTTPS-Ausgaben an Browser zu geben, wird die Webnavigation blockiert, selbst wenn das DNS geantwortet hat.
4. **Verwenden `privacy` (Unbound rekursives `:5335`)** Profil:
   - Das `privacy`-Profil löscht direkte DNS-Konsultationen (`53/UDP`) von Unbound zu Root / TLD / autoritativen Servern. Fast alle öffentlichen und Universitätsnetzwerke blockieren den Datenverkehr zum `53/UDP`-Port, der nicht zu ihrem eigenen internen DNS-Server führt, was zu `SERVFAIL` und zurück zum `tor`-Profil führt.
5. **`GoodbyeDPI` (`WinDivert64.sys`) Interferenz mit NAC 802.1X oder ÜNB streng**:
   - Wenn das Zentrum Netzwerkzugriffsüberwachung (*Nac*), 802.1X-Portale oder *Middlebox* verwendet, die für `ClientHello` TLS-Fragmentierung / TTL-Handling empfindlich sind, kann `GoodbyeDPI` alle HTTPS-Verbindungen hängen lassen (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`), auch wenn DNS funktioniert.

### Szenario 2: Internet geschnitten mit einem VPN + Festung DNS

Wenn aktiviert a **VPN** (Universität als) *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard* und/oder kommerziell als *Mullvad*, *PrononVPN*, *Schwanzwaden*) oben **Die Festung**Sie können kollidieren**Sieben Mechanismen auf einmal** und schneiden Sie sowohl das Intranet des Zentrums als auch das Internet:

1. **VPN virtuelle Adapter-Hijacking von `failsafe-dns.ps1` und `fortress-analyzer.ps1`**:
   - Sowohl `Get-TargetAdapters` (`failsafe-dns.ps1`) als `Get-FortressAdapters` (`fortress-analyzer.ps1`) listen alle Adapter (`Get-NetAdapter -IncludeHidden`) mit IP und ohne Namen `*Loopback*` auf, was **die virtuelle VPN-Karte** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`) enthält.
   - Jedes `1–2 minutos` schreibt das DNS von der virtuellen VPN-Schnittstelle um, indem es es an `127.0.0.1` (und `::1`) zurückgibt und `AdGuard_Block_Outbound_DNS_UDP/TCP` reaktiviert.
2. **Split-DNS Rupture, University Intranet und Windows NRPT regeln**:
   - Universitäts-VPN injiziert normalerweise ein internes privates DNS (`10.x.x.x` / `172.16.x.x`) und **NRPT** (*Name Resolution Policy Table*), um interne Domains (`*.uni.local`, Bibliotheken, Campus) durch den Tunnel zu lösen.
   - Indem er `127.0.0.1` in den VPN-Adapter zwingt, sendet AdGuard diese internen Namen per Tor an Quad9 / Cloudflare und gibt `NXDOMAIN` zurück. Und wenn Windows versucht, die NRPT-Tabelle für die DNS VPN IP von UDP / TCP `:53` zu verwenden, blockiert die `AdGuard_Block_Outbound_DNS_UDP/TCP`-Regel (`Program=Any`) sie leise. Viele Unternehmens-VPN-Kunden erkennen, dass DNS und **den Tunnel schließen oder das gesamte Netzwerk für die Sicherheit von** blockieren.
3. **Front Konflikt mit kommerziellen *Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - VPN-Clients mit Schutz *Anti-DNS-Leck* durch Firewall jeden Datenverkehr zu `127.0.0.1:53` oder aus dem Tunnel, während die Regeln der Festung (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) jeden Versuch blockieren, das DNS des VPN-Anbieters zu verwenden. Beide Batterien bestehen keine DNS-Konsultationen: Totalverlust der Konnektivität (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Geschlossen durch die Liste `HaGeZi filter_52`**:
   - Die `config/AdGuardHome.template.yaml` Liste **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** standardmäßig aktiviert wurde. Wenn vpn versucht, die domain seines laufstegs zu lösen.`vpn.universidad.edu` oder kommerzielle Server durch AdGuard HomeDiese Liste kann zurückkehren `0.0.0.0` / `NXDOMAIN` und verhindern, dass sich der Tunnel verbindet oder wieder verbindet.
5. **Wiederaufbau von Tor-Schaltungen über VPN und Timeouts `5s` vs. `12s`)**:
   - Wenn Sie aufstehen oder fallen, ändert das VPN die Windows-Standardpfadtabelle. Die aktiven Schaltkreise von `tor.exe` (`9050`) verlieren ihren physischen Pfad und müssen 3 *-Sprünge aus dem VPN-Tunnel in* neu verhandeln. Während dieser 10-30 Sekunden - oder wenn das VPN eine hohe Latenz hat - reduziert der `5s`-Timeout bei AdGuard (`upstream_timeout: 5s`) die Nachfrage, bevor `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) endet und mit `SERVFAIL` überflutet wird.
6. **Doppelte Fragmentierung durch `GoodbyeDPI` + MTU reduziert von VPN**:
   - Tunes wie WireGuard (`MTU ~1420`) oder OpenVPN / IPsec (`MTU 1280–1380`) reduzieren die IP-Nutzlast. Wenn `GoodbyeDPI` (`WinDivert`) den TCP- oder TTL-Header auf einen bereits gekapselten Datenverkehr oder eine Schnittstellenumschaltung fragmentiert, werden HTTPS-Sitzungen nach der DNS-Lösung eingefroren.
7. **Ein privates Sortiment mit `VirtualAddrNetworkIPv4 10.192.0.0/10` von Tor**:
   - Bei `config/torrc.template`, Tor mapia `.onion` bei `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Wenn das universitätsnetzwerk oder der dhcp-pool des vpn bilder in demselben segment zuweisen, kommt es zu einem routing-konflikt mit dem lokalen verkehr vpn.

### Spezifische Diagnose im universitären Umfeld oder mit VPN

Führen Sie diese Befehle bei **PowerShell als** Administrator aus, um genau zu sehen, was das Netzwerk unterbricht:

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

### So lösen und arbeiten Sie sicher an der Universität / VPN

#### Option A: Leben mit AdGuard + Tor (VPN University Split-DNS oder Netzwerk mit Zensur)

1. Wenn das VPN keine Verbindung herstellen kann, überprüfen Sie den Konsultationsprotokoll (`http://127.0.0.1:3000`) und fügen Sie *Custom Rules* eine Prioritätsausnahme für Ihre VPN-Domain hinzu, wenn `HaGeZi filter_52` sie blockiert:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. Der Timeout-Bereich wird erhöht, indem er in das `censorship`-Profil (`upstream_timeout: 10s`) wechselt und, wenn der Campus Tor direkt blockiert, `snowflake`-Brücken aktiviert:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Wenn https-websites mit aktiviertem oder eduroan vpn aufgehängt werden, während sie dns lösen, stoppen sie vorübergehend nur. `GoodbyeDPI` (DNS-Tunnel um Tor bleibt intakt):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Wenn Intranet oder VPN Bereich `10.192.0.0/10`, `VirtualAddrNetworkIPv4` in `%APPDATA%\tor\torrc` (oder `C:\AdGuardHome\tor\torrc`) ein `172.16.0.0/12` verwendet und `tor` neu startet.

#### Option B: Clean Time (Captive Portale, WPAD)

> **Wichtiges:** Es reicht nicht, `failsafe-dns.ps1 -Restore` auszuführen, da `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) und `AdGuardHome_Fortress_Guard` (10 min) Aufgaben `127.0.0.1` und Firewall-Regeln nach wenigen Minuten automatisch wiederherstellen würden.

**1. Leihen Sie die Festung, um das Captive-Portal zu authentifizieren, oder verwenden Sie ein inkompatibles Unternehmens-VPN:**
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

**2. Reaktivieren Sie die gesamte Festung nach Fertigstellung (nach dem Passieren des Captive-Portals oder dem Trennen des VPN):**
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

## Zusätzlicher Katalog potenzieller Kürzungen der Internetverbindung

Neben Universitäts- und VPN-Szenarien umfasst die folgende Tabelle alle anderen bekannten Ausfälle, die Geräte ganz oder teilweise ohne Internetzugang verlassen können:

| Gerichtsverfahren | Typische Symptome | Umfangsdiagnose | Resolution |
|---|---|---|---|
| **Hotel / Flughafen / Zuggefangenschaftsportal**| Wi-Fi sagt "Ohne Internet verbunden" Der Browser öffnet nicht die HTTPS-Zugangsseite oder Websites. | `failsafe-dns.ps1` sieht `127.0.0.1:53` lebendig und blockiert UDP `:53` auf die DHCP des Routers. | Um das**Option B (Clean Template)** aus dem vorherigen Abschnitt vorübergehend auszuführen, um das Portal zu authentifizieren und später wieder zu aktivieren. |
| **Fold System Watch (NTP / CMOS / Dual-Boot)**| Fast**alle** Domains scheitern `SERVFAIL`) und Tor beendet den Bootstrap nicht, selbst wenn das physische Netzwerk einen Ausgang hat. | Überprüfen Sie die Zeit mit `Get-Date` und `w32tm /query /status`. Tor lehnt den Konsens außerhalb des Fensters ab und DNSSEC (`enable_dnssec: true`) ungültig gültige `RRSIG`-Signaturen. | Synchronisieren Sie manuell (`w32tm /resync /force` oder Windows Time Einstellungen) und setzen Sie `tor` und `AdGuardHome` zurück. |
| **Profile `privacy` (Unbound `5335`) bei ISP / Router Filterung `:53` Outbound** | Beim Übergang zum `-Profile privacy` geht alle Navigation auf einmal verloren. `tor` kommen zurück. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` beendet die Zeit: Das UDP / TCP `:53` Shortcut-Netzwerk direkt von Unbound. | Zurück zum `tor`-Profil: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Network IPv6-only oder RDNSS `fec0:...` mit `aaaa_disabled: true`** | Mobilfunknetze oder Dual-Stop-Campus weisen nur funktionale IPv6 oder andere DHCPv6-Server zu. | `Get-DnsClientServerAddress -AddressFamily IPv6` zeigt Operator DNS- oder IPv4-Pfadfehler bei `Get-NetRoute` an. | In Netzwerken mit einem tatsächlichen nativen und nicht operativen IPv6-Stack überprüfen Sie `ClientUseIPv6` bei `torrc` und `aaaa_disabled` bei `AdGuardHome.yaml` oder halten Sie mit Option B an. |
| **Fast Switch WiFi ↔ Ethernet / USB Dock oder** Hibernation Awaking | Nach der Wiederaufnahme des Laptops oder der Übernahme eines Ethernet-USB-C-Adapters (`Ethernet 2`) gibt alles einen Timeout für 30-90 s oder löst sich nicht auf. | `watchdog.ps1` synchronisiert nur `bind_hosts` für `Wi-Fi` und `Ethernet` verbatim alias und vorherige TCP / TLS-Sitzungen von Tor und `doh-tor-bridge.js` sind aufgehängt. | `Restart-Service tor -Force`, zurücksetzen `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` und `brave://restart` / `chrome://restart` Aufgabe. |
| **Brücke DoH / Tor `5336` gestoppt oder gesättigt** | `AdGuardHome` reagiert auf `:53` TCP, aber jede nicht gecaked Abfrage gibt `SERVFAIL` zurück. | `Test-NetConnection 127.0.0.1 -Port 5336` schlägt fehl oder `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` zeigt aufeinanderfolgende TLS / SOCKS5-Fehler. | Führen Sie `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` aus oder setzen Sie `AdGuardHome_Fortress_DoHBridge` manuell zurück. |
| **Manuelle Schließung / Crash von `AdGuardHome` vor dem Ausführen von Failsecure (2 min Fenster)** | Navigation plötzlich nach dem Stopp AdGuard von Hand geschnitten. | `Get-Service AdGuardHome` ist `Stopped`, während `AdGuard_Block_Outbound_DNS_UDP/TCP` bei `Enabled=True` bleibt. | Starten Sie `Start-Service AdGuardHome` oder starten Sie `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` sofort. |
| **Inkompatibilität mit `GoodbyeDPI` mit EDR, Anticheats oder IPS** | `Resolve-DnsName github.com -Server 127.0.0.1` funktioniert, aber der Browser versagt mit `ERR_CONNECTION_RESET` oder Infinite Load. | Durch das Stoppen des Dienstes `GoodbyeDPI` wird die Seite sofort geladen. | `Stop-Service GoodbyeDPI -Force` (wenn der Schnitt beim Zurücksetzen fortbesteht, den Modus im Dienst einstellen oder DNS / Tor ohne `WinDivert` beibehalten). |
| **Falschselektivblock `ERR_ADDRESS_INVALID` / HaGeZi / Sentinel AI Listen** | Eine oder mehrere konkrete legitime Websites hören mit einem teilweisen Fall auf zu öffnen. | In `http://127.0.0.1:3000` (*Record of consultations*) wurde die Domain gesperrt (`0.0.0.0` by `blocked_services` oder Rule `ai_dns_guard.js`). | Entsperren Sie den Dienst oder fügen Sie die Ausnahme `@@||dominio^$important` hinzu und führen Sie `Clear-DnsClientCache` + `Ctrl+F5` aus. |
| **Tor ' s entry guard fallen oder erdrosselt durch** | Tors `Running` und `9050` hören zu, aber `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` ist schlecht und schlecht. | `scripts\tor-bridges.ps1 -Check` meldet anhaltenden Ausgabeausfall oder stagnierten Bootstrap. | Schaltkreis drehen oder `snowflake` / `obfs4`-Brücke aktivieren: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Zero Trust Check (überprüfen Sie, ob nichts falsch ist)

Wenn Sie empirisch und unabhängig (über `test_fortress.ps1` und `verify_snort.ps1`) überprüfen möchten, dass die Firewall tatsächliche Lecks an `8.8.8.8` / `853` blockiert, dass DNSSEC `dnssec-failed.org` abgelehnt hat, dass der Tor Ihre Ausgangs-IP ohne Verwendung Ihres IPS ändert, dass `alert.ids` und dass der Watchdog Dienste wiederbelebt, die bei weniger als `40 s` verloren gegangen sind, nach den 8 Tests von **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.de.md)**.
