# Native integrering av Snort 2.9.x-ids i Windows 11 ("Fästningen")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Status:** Kontrollerad och operativ integration i passiv IDS-läge på Windows 11 Pro utan att störa AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) och GoodbyeDPI (`WinDivert64.sys`).

> **Repository och Reissue tillägnad Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (släpp `v1.0.0`, `snort-fortress-v1.0.0.zip`-paket). Din `INSTALAR_SNORT.cmd`-installatör fungerar på två sätt som automatiskt kan upptäckas:
>
> - **Autonomous (endast Snort):** kräver inte AdGuard Home, Tor och GoodbyeDPI. ntfy-meddelanden av HTTPS och 23 kontroll (`verify_snort.ps1 -Standalone`) övervakning.
> - **Joint (med fästningen):** ntfy av Tor med direkt HTTPS-backup, datchdog backup / `C:\AdGuardHome\backup-pre-snort` manifold och 28 kontrollkontroll.
>
> Detta dokument beskriver integrationen i Fästningen Snort Fortress-förvaret innehåller den kompletta guiden på båda sätten.

---

## 1. Besök och komponenter utvecklade

| Komponent | Version / Build Check | Route / Service |
| :--- | :--- | :--- |
| **operativsystem** | Microsoft Windows 11 Pro `10.0.26300` (64-bitars) | Värd Windows |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI` service (`Running`, samexisterar med `npcap`) |
| **AdGuard Home** | Lyssna uteslutande på `127.0.0.1:53` och `::1:53` (TCP / UDP) | `AdGuardHome` service (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · `9051` kontroll · DNSPort `5350` | `tor` service (`Running`) |

---

## 2. Roadmap, Services och schemalagda uppgifter

### Filer i förvaret

- **Snort installer och integrator:** `scripts/setup-snort.ps1` (autodetect aktiv LAN adapter, subnetwork, lokal IP, NPF gateway och path) stöder `-DryRun` och `-Undo`).
- **Konfigurera mall:** `config/snort.conf.template` (genererar `C:\Snort\etc\snort.conf`).
- **Versionshanterade lokala regler:** `config/local.rules` och `extras/snort/local.rules` (samma uppsättning om **76 regler** i ASCII, SID `1000001`–`1000133`, med variablerna `$HOME_NET`, `$LOCAL_IP` och `$GATEWAY_IP`; inkluderar `1000072` för `/wpad.dat`, `1000113` för DoQ samt de 20 `v3.0.0`-reglerna `1000114`–`1000133` mot DoH-bypass, DNS-tunneling, `.onion`-läckor, modern C2, lateral rörelse och LOLBins).
- **Watcher tryck säkert (`ntfy`):** `scripts/snort-notify.ps1` (utplacerad på `C:\Snort\snort-notify.ps1`).
- **Log Rotation:** `scripts/snort-logrotate.ps1` (utplacerad på `C:\Snort\snort-logrotate.ps1`).
- **Watchdog från fästningen:** `scripts/watchdog.ps1` (utplacerad på `C:\AdGuardHome\watchdog.ps1`).
- **1-klickschema:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Snort Manager:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 alternativ: status, varningar, regler, konfiguration, verifiering, service, rotation, meddelanden, integritet, rapport, uppgifter och hjälp).
- **fullständig återgång:** `revert_snort.ps1`.

### Filer i produktion (`C:\Snort` och `C:\AdGuardHome`)

- **binär Snort:** `C:\Snort\bin\snort.exe` (The Winpchap x86 DLS ingår i Snort-paketet har flyttats till `C:\Snort\bin\legacy-x86-winpcap-bak\` för att ladda Npcaps DLS x64).
- **Configure:** `C:\Snort\etc\snort.conf` (ursprunglig ryggstöd vid `C:\Snort\etc\snort.conf.orig`).
- **Lokala regler:** `C:\Snort\rules\local.rules`.
- **Preprocessorer:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` och `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log of alerts (källa till sanning):** `C:\Snort\log\alert.ids`.
- **komprimerad rotationsfil:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **kryptering DPAPI av ntfy:** `C:\Snort\etc\notify.env` (ACL begränsad till `SYSTEM`, `Administradores` och `SERVICIO LOCAL` / `S-1-5-19`).
- **Log från väktaren:** `C:\Snort\log\notify\snort-notify.log`.
- **Retirement och manifold:** `C:\AdGuardHome\backup-pre-snort\` och `C:\AdGuardHome\fortress.manifest.json`.

### Schemalagda tjänster och uppgifter

- **Windows Service `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Task `Snort_Notify_Watcher`**: köra `C:\Snort\snort-notify.ps1` vid start med minsta privilegier `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, automatisk återställning med funktionsfel, läsning med `FileShare.ReadWrite | Delete`, duplicering `20 s` General `60 s` 6 transporter på `15 s` med gruppering av händelser).
- **Test `Snort_LogRotate`**: kör `C:\Snort\snort-logrotate.ps1` dagligen till `03:30` och varje `6 h` (bruten och komprimera `alert.ids` när den överträffar `10 MB` eller med `-Force`, bevarar 14 `.zip`-filer och renar `snort.log.*` > `24 h`-fångar).
- **Test `AdGuardHome_Fortress_Watchdog`**: övervaka `SnortIDS`, `snort.exe` process, `C:\Snort\log\alert.ids` existens / tillväxt och `snort-notify.ps1` (`Snort_Notify_Watcher`) process.

---

## 3. Utplacering i ett nytt team

1. Installera **Npcap** (med *Loopback Support* aktiverad utan `WinDivert`) och **Snort 2.9.x Win64** på `C:\Snort` (du kan passera lokala installatörer med parameter om de är närvarande frånvarande).
2. Han springer som administratör:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Kontrollera alla med dubbelklicka på **`COMPROBAR_SNORT.cmd`** (eller kör `verify_snort.ps1`).

---

## 4. NPF-gränssnitt och begränsningar på Windows 11

Viktig lista över `snort -W` (kräver `C:\Windows\System32\Npcap` och `C:\Snort\bin` vid system `PATH`):

| Rollen | Typiskt gränssnitt | NPF-rutten | Användning |
| :---: | :--- | :--- | :--- |
| **Main**| Aktiv fysisk adapter (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Service `SnortIDS`**: `<SUBRED_LAN>` subnetwork, outsourcad trafik, DNS / DoT läckor, LAN upptäckt |
| **valfria**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Under efterfrågan**: `127.0.0.1`-trafik (AdGuard `127.0.0.1:53`, Tor `9050`, lokala tester mot `<IP_LOCAL>`) |

### Dokumenterade tekniska anteckningar och begränsningar

1.  **32-bitars DLLs på den officiella Snort installer 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` Instala `snort.exe` och `lib\` 64 bitar men inkluderar `wpcap.dll`, `Packet.dll`, `WanPacket.dll` och `npptools.dll` 32 bitar inuti `C:\Snort\bin\`. För att sätta dem tillbaka på `legacy-x86-winpcap-bak\` och sätta före `C:\Windows\System32\Npcap` in i `PATH` och `AppEnvironmentExtra` Snort laddar de sanna dls x64 från Npcap (`1.89`) oförändrad `WinDivert`.
2. **Checksum offload på NIC Windows:** I `snort.conf.template` siffra `config checksum_mode: none` så att utgående paket som fångats av Npcap innan nedladdning av kontrollsumman av hårdvara inte utesluts av Snort.
3. **Loopback Traffic (`127.0.0.1`) och auto-anslutningar till `<IP_LOCAL>`:** På Windows, anslutningar från sin egen värd till `127.0.0.1` eller hans egen IP cirkulerar genom `\Device\NPF_Loopback` och passerar inte genom fysisk NIC. Den fysiska adaptern prioriteras i kontinuerlig service för att undvika konstant ljud från `decoy_dns.js` / `doh-tor-bridge.js` och för att undvika inneslutning från `alert.ids`. Att inspektera loopback på en gång:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Promiscuo Mode på WiFi (802.11 Managed Mode):**med Npcap om Wi-Fi (`Dot11Support=0`), Snort fångar faktisk trafik från tredje part på**multicast / Roadcast / cape 2** av LAN (kontrollerad med modeller) mDNS IPv4 / IPv6 från annan lokal nätverksutrustning till `224.0.0.251:5353` / `ff02::fb:5353`). På Wi-Fi i infrastrukturläge utan *Mode Monitor* eller Ethernet-kabel, kabel med firmware 802.11 kassera unicast avsedd uteslutande för andra LAN MAC.
5. **Interaction med Windows Firewall (WFP) och AdGuard Home:**
   - `AdGuard_Block_Outbound_DNS_UDP/TCP`-reglerna blockerar utgående WFP DNS-konsultationer innan de når Npcap LWF-föraren. Snort fungerar som en andra detektorer om brandväggen var inaktiverad eller eluded.
   - AdGuard Home blockerar etablerade domäner genom att returnera `0.0.0.0` till DNS (`127.0.0.1:53`); Om en klient försöker IP-direkt HTTP / HTTPS med övervakning av `Host` eller SNI upptäcker Snort det även med aktiv `GoodbyeDPI`.


6. **Multicast lokalt på `HOME_NET` (2.2.7):** `HOME_NET` inkluderar `224.0.0.0/4` samt LAN och `127.0.0.1/32`. Således sammanfaller SSDP / UPnP och mDNS av LAN inte med `!$HOME_NET` och slutar markera varningar "till Internet" (`1000100` regel). Misstänkt multicast-trafik omfattas fortfarande av särskilda regler.

---

## 5. Sammanfattning av regler i `config/local.rules` (76 regler)

| SID | Protokoll/flöde | Beskrivning / meddelande |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` och TLS SNI `443` (`1000006` - `1000009`) | Tillgång till `facebook` (HTTP / SNI / DNS) och övervakningsdomäner (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) och utanför ping |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) och LAN sweeping |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (endast den skyddade maskinen) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) och `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) utanför Tor och ett externt försök till interna hamnar Fästning (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Gist force SSH (`22`) och RDP (`3389`) med 6 SYN / 60 s, vanlig port skanning (8 / 5 s), SYN svep (25 / 10 s) och ICMP översvämning (20 / 5 s) med `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` och `$HOME_NET ->!$HOME_NET` | Fjärråtkomst från utanför LAN (`21,22,23,445,3389`) och Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) och VNC (`5900`) till Internet |
| `1000100`–`1000103` | UDP `1900`, TCP bakdörr, ICMP | SSDP / UPnP till Internet (exklusive lokal multicast), anslutningar till bakdörr / C2-portar (`1337,4444,4445,6667,31337`), Internetinmatning till dessa portar och ICMP-exfiltration (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | Användaragenter `curl`, `wget`, PowerShell, `python-requests` och `Go-http-client` `.exe`, `.ps1` och `.bat` nedladdningar av HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Möjlig DNS-over-QUIC-läcka (`853/UDP`) utanför Tor |
| `1000114`–`1000117` | TCP/UDP `443` mot DoH-IP och TLS SNI | Direkt DoH-läcka TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) och via SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Överstor UDP DNS-fråga (`dsize:>200`, tunneling), extern TCP DNS-skur (10/30 s) och möjlig `.onion`-läcka utanför Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Utgående/inkommande anslutningar till vanliga C2-portar (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) och IRC C2-kanal (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Externt | Lateral rörelse via WinRM (`5985/5986`), WMI/RPC (`135`), SMB-skanning/brute force (`445`, 6/30 s) och extern åtkomst till Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | HTTP LOLBins (`CertUtil`, `Microsoft BITS`, stagers `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), nedladdningar av `.dll`/`.msi` över HTTP och NTP-skur (`15/60 s`) |

---

## 6. Validering resultat

| # | Obligatoriskt test | Outcome | Bevis |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` och `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 listade NPF-gränssnitt (fysisk adapter + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | ICMP regel (`ping` vid dörr) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registrerad hos `C:\Snort\log\alert.ids` |
| 3b | Nmap regler (SYN, FIN, XMAS, NULL, Payload) och SSH `:22` | **PASS** | `SID 1000020`, `1000030` avfyrades av TCP-uttag på `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` avfyrades i den fysiska adaptern (`alert.ids`) med hjälp av L2 med `wpcap.dll` |
| 3c | RDP regel (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` avfyrades av TCP-uttag till `$LOCAL_IP:3389` fångad på `\Device\NPF_Loopback` (anslutningar till värden själv inte korsar fysisk NIC) |
| 3d | Övervaka domäner (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` sköt med HTTP TCP `:80` och `SID 1000002` (DNS UDP `:53`) på Loopback |
| 3e | Fuga DNS (`:53`) och DoT (`:853`) | **PASS** | Brandvägg WFP blockerar klar UDP `:53`-uttag innan den når den fysiska adaptern. `SID 1000050`, `1000051` och `1000080` verifierad på `alert.ids` med `wpcap.dll` |
| 3f | Lokal upptäckt och WPAD | **PASS** |  `SID 1000060` (mDNS ansvar), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` in i `http_header`) och `SID 1000072` (WPAD `/wpad.dat` in i `http_uri`) registrerad hos `alert.ids`  |
| 4 | Promiskuös läge / annan trafik än LAN | **PASS (gräns 802.11)** | Multicast gropar mDNS IPv4 / IPv6 från passivt fångade tredje parter Unicast 802.11 bland tredje parter begränsade av autoFi firmware utan Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` och rotation | **PASS** | `alert.ids` aktiveras och växer under testning `snort-logrotate.ps1` (`ExitCode: 0`) och verifierad `C:\Snort\log\archive\alert-*.ids.zip` komprimerad fil |
| 6 | Windows-tjänsten ihållande och Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`) efter `Stop-Service SnortIDS -Force`, `watchdog.ps1` återfick det på**4** och registrerade `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (`49` filer) |
| 7 | Säkra push-meddelanden (`ntfy`) | **PASS** | Manuellt test (`snort-notify.ps1 -Test`) och faktiska varningar som levereras med hjälp av `tor-socks5` (med direkt HTTPS-backup) Farmer begränsade till 6 transporter / `15 s` och `20 s` / `60 s` av SID; Retiered interna bilder (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | samexistens med fästningen och latensen | **PASS**| `test_fortress.ps1`**28 / 28 OK**och `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS lokal `40 ms` (utan cache) / `1 ms` (cache) Tor `223 ms` |

> **Repetition:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) begränsar varje SID med ursprung från 60 till 300 g. Om `verify_snort.ps1` körs igen i det fönstret, är vissa SID inte registrerade och checken visar AVSO. Vänta 5 minuter eller återställ `SnortIDS` för en klar passering.

---

## 7. ntfy Secure Channel Management och Topic Rotation

Den höga entropi randomized ämne (`fortress-snort-<32 hex>`) krypteras med **DPAPI (`LocalMachine`)** på `C:\Snort\etc\notify.env` och skrivs aldrig i inloggning eller källkod.

- **Kontrollera den aktuella**-abonnemangsadressen (endast administratören, för att lägga till kanalen i `ntfy`-mobilappen):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Rotera ämnet kryptiskt** (genererar en ny 128-bitars omfigur `notify.env` och startar om väktaren):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Skicka manuellt test:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Snort Manager (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

konsolprogram med meny för att driva Snort utan att återkalla kommandon. `GESTOR_SNORT.cmd` pitcher order höjd (UAC) och öppnar `snort-manager.ps1`. Den stöder också direktautomatiseringsläge:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Alternativ | Funktion | Detalj |
| :---: | :--- | :--- |
| 1 | General general | Tjänster, `snort.exe` process (pID, uptime, CPU, minne), `alert.ids`, 24 timmars varningar, uppgifter, titta på hund, meddelanden, rotation och konfiguration |
| 2 | Varningar | SID (topp 15) och slutliga N-varningar med timme, SID, protokoll och ursprung → destination filter `-Sid` och `-Lineas` |
| 3 | Regler och filter | De 76 reglerna (SID, granskning, protokoll, meddelande), `event_filter` i `threshold.conf` och sökning efter en regel per SID |
| 4 | Konfigurera | Nätverksvariabler, `checksum_mode`, `logdir`, `detection`, inkluderar, 17 preprocessorer, service och nyckelfiler |
| 5 | Verifiering | Kör `verify_snort.ps1` (fullständig, utan ntfy, utan Loopback eller med `-TestRecovery`) |
| 6 | Serviceservice | Se status, starta, stoppa eller återställa `SnortIDS` |
| 7 | Rotation | `alert.ids` status, `log\archive` arkiv och `snort.log.*` fångar kör `snort-logrotate.ps1 -Force` |
| 8 | Meddelanden | Watcher status, sista rader av registrering, test push, se ämne eller rotera ämne |
| 9 | Integritet | `integrity-check.ps1 -Verify` och/eller `test_fortress.ps1` |
| 10 | Rapport | Genera `C:\Snort\log\informe-snort-<fecha>.txt` med status, varningar, regler, filter, konfiguration, uppgifter och meddelanden |
| 11 | Uppgifter | `Snort_*` och `AdGuardHome_Fortress_*` med status, slutresultat, resultat och nästa prestanda |
| 12 | Hjälp Hjälp | Detaljerad guide till alternativ, filer, regler, filter och problemlösning |

> Chefen läser bara status och varningar i informationsalternativ. Alternativ 5-10 kör faktiska åtgärder (kontroll, service, rotation, tryck ntfy, integritet och rapport). Om du upprepar kontrollen inom 5 minuter kan `event_filter` ge AVIDOS.

---

## 9. Full Reversion

För att avinstallera Snorts integration rent (tjänster, uppgifter, väktarprocess, tillsatt `PATH`-ingångar, `C:\Snort`-mapp och återställa `watchdog.ps1` + `fortress.manifest.json`) utan att röra `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` och `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Uppdatering v2.2.9

- `scripts/snort-notify.ps1` är felsluten med `SNORT_NTFY_VIA_TOR=1` (med ingen direkt nedgång men `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) med retard av Tor, roterande SOCKS och backoff på 60 s.
- `scripts/snort-logrotate.ps1` purga inloggning NSSM (bevarar 10) och bruten `snort-notify.log` `scripts/snort-health.ps1` och `scripts/watchdog.ps1` dela `Global\FortressSnortService` mutex.
- `1000103` (`dsize:>512`) och `1000110` - `1000112` (`pcre` bifogad till faktisk förlängning) standarder validerade med `snort -T`; `extras/snort/*.ps1` är `scripts/` wrappers `verify_snort.ps1` och `snort-manager.ps1` match `jpscalero/snort-fortress` v1.1.1.0.

## Uppdatering v2.2.10

- **`snort-notify.ps1`**: ACL av `.curlcfg` tillfällig fil med giltiga ASIs (`S-1-5-18`, `S-1-5-32-544` och `S-1-5-19`) Det skapas tomt och renas med `icacls` verifierad av `$LASTEXITCODE` och endast då är URL / token skriven. Filen raderas från `finally`.
- **`VER_SNORT.exe`**: WINforms Visor från `jpscalero/snort-fortress` v1.1.0 (utan Authenticode och `FileVersion 0.0.0.0`) används inte gemensamt i `C:\Snort`. Pension och retention med en extern ryggstöd. Använd `COMPROBAR_SNORT.cmd` eller `GESTOR_SNORT.cmd` Om du vill få Visor, få det från `snort-fortress` release.
-  **Legitima varningar**: `1000060` (mDNS Irev4 / Irev6 från grannar `.93`, `.108`, `.115` eller lokal `fe80::...`), `1000061` / `1000062` / `1000070` under `verify_snort.ps1` (testsonder från `.247`) och `1000105` (User-Agent) `curl` i tester) förväntas detektioner och icke-missbruk av IRS. Värden avger inte LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` i aktiv och `Dnscache\Parameters\EnableMDNS=0`.
-  **Paritet**: `.gitattributes` Fast `*.ps1`, `*.cmd` och `*.rules` i CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` och `rules\local.rules` ha SHA-256 identisk med förvaret.

## Uppdatering v3.0.0 — 76 Regler, XDR-korrelation och Roadmap för Snort 3 / Suricata

- **+20 nya regler (`SID 1000114`–`1000133`) validerade med `snort -T`:** passiv detektion av DoH-bypass TCP/UDP `443` och SNI, DNS-tunneling över UDP/TCP, `.onion`-läckor, moderna C2-portar (Cobalt Strike/Sliver/IRC), lateral rörelse via WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) samt NTP-skurar, med dedikerade `event_filter` i `extras/snort/threshold.append`.
- **Integration med Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` läser in `C:\Snort\log\alert.ids` i realtid och korrelerar NIDS-larm med Sysmon-, JA4- och DNS-händelser i Kill-Chain-grafen.
- **Rensning av kvarvarande ACE:er i omfångsbaserad ACL:** `Set-FortressPathAcl` i `scripts/fortress-health.ps1` tar även bort eventuella kvarvarande explicita SID:er (`S-1-5-21-...`) innan `Assert-FortressSnortAcl` körs.
- **Dokumenterad vidareutveckling (Issues `#20`–`#24`):** offline PCAP-testsvit i CI, dubbelriktad pipeline Snort ↔ XDR ↔ AdGuard, uppdaterare för community-regler via Tor, samexistens med **Snort 3 Win64 Npcap** samt **Suricata 7/8 (Linux/Gateway) med inbyggd JA4 + EVE JSON**.
