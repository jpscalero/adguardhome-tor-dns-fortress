# Native Integration von Snort 2.9.x-IDs in Windows 11 ("Die Festung")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Status:** Kontrollierte und operative Integration im passiven IDS-Modus auf Windows 11 Pro ohne Eingriffe in AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) und GoodbyeDPI (`WinDivert64.sys`).

> **Repository und Reissue für Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (release `v1.0.0`, `snort-fortress-v1.0.0.zip` package). Ihr `INSTALAR_SNORT.cmd`-Installationsprogramm funktioniert auf zwei Arten, die automatisch erkannt werden können:
>
> - **Autonomous (nur Schnupfen):** benötigt keine AdGuard Home, Tor und GoodbyeDPI. ntfy Benachrichtigungen durch HTTPS und 23 Check (`verify_snort.ps1 -Standalone`) Überwachung.
> - **Joint (mit der Festung):** ntfy von Tor mit direktem HTTPS-Backup, datchdog-Backup / `C:\AdGuardHome\backup-pre-snort`-Vielfach und 28 Check-Check.
>
> Dieses Dokument beschreibt die Integration in The Fortress Das Snort Fortress-Repository enthält die vollständige Anleitung in beide Richtungen.

---

## 1. Besuche und Komponenten Unfolded

| Komponente | Version / Build Check | Strecke/Service |
| :--- | :--- | :--- |
| **Betriebssystem** | Microsoft Windows 11 Pro `10.0.26300` (64-Bit) | Host Windows |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap**Z | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | `GoodbyeDPI` Service (`Running`, koexistiert mit `npcap`) |
| **AdGuard Home**Z | Hören Sie ausschließlich `127.0.0.1:53` und `::1:53` (TCP / UDP) | `AdGuardHome` Service (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · `9051` Control · DNSPort `5350` | `tor` Service (`Running`) |

---

## 2. Roadmap, Services und geplante Aufgaben

### Dateien im Repository

- **Snort Installateur und Integrator:** `scripts/setup-snort.ps1` (autodetect active LAN adapter, subnetwork, local IP, NPF gateway and path) unterstützt `-DryRun` und `-Undo`.
- **Configure Template:** `config/snort.conf.template` (erzeugt `C:\Snort\etc\snort.conf`).
- **Versionierte lokale Regeln:** `config/local.rules` und `extras/snort/local.rules` (derselbe Satz von **76 Regeln** in ASCII, SID `1000001`–`1000133`, mit den Variablen `$HOME_NET`, `$LOCAL_IP` und `$GATEWAY_IP`; umfasst `1000072` für `/wpad.dat`, `1000113` für DoQ sowie die 20 `v3.0.0`-Regeln `1000114`–`1000133` gegen DoH-Bypass, DNS-Tunneling, `.onion`-Lecks, modernes C2, Lateral Movement und LOLBins).
- **Watcher push secure (`ntfy`):** `scripts/snort-notify.ps1` (im Einsatz bei `C:\Snort\snort-notify.ps1`).
- **Log Rotation:** `scripts/snort-logrotate.ps1` (im Einsatz bei `C:\Snort\snort-logrotate.ps1`).
- **Watchdog von der Festung:** `scripts/watchdog.ps1` (im Einsatz bei `C:\AdGuardHome\watchdog.ps1`).
- **1-Klick-Check:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Snort Manager:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 Optionen): Status, Warnungen, Regeln, Konfiguration, Überprüfung, Dienst, Rotation, Benachrichtigungen, Integrität, Bericht, Aufgaben und Hilfe.
- **komplette Reversion:** `revert_snort.ps1`.

### Dateien in Produktion (`C:\Snort` und `C:\AdGuardHome`)

- **binary Snort:** `C:\Snort\bin\snort.exe` (Das im Snort-Paket enthaltene Winpchap x86 DLS wurde in `C:\Snort\bin\legacy-x86-winpcap-bak\` verschoben, um Npcaps DLS x64 zu laden).
- **Konfigurieren:** `C:\Snort\etc\snort.conf` (Originallehne bei `C:\Snort\etc\snort.conf.orig`).
- **Lokale Regeln:** `C:\Snort\rules\local.rules`.
- **-Vorprozessoren:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` und `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Protokoll der Warnungen (Quelle der Wahrheit):** `C:\Snort\log\alert.ids`.
- **Komprimierte Rotationsdatei:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Verschlüsselung DPAPI von ntfy:** `C:\Snort\etc\notify.env` (ACL beschränkt auf `SYSTEM`, `Administradores` und `SERVICIO LOCAL` / `S-1-5-19`).
- **Log vom Beobachter:** `C:\Snort\log\notify\snort-notify.log`.
- **Ruhestand und Mannigfaltigkeit:** `C:\AdGuardHome\backup-pre-snort\` und `C:\AdGuardHome\fortress.manifest.json`.

### Geplante Dienste und Aufgaben

- **Windows Service `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Aufgabe `Snort_Notify_Watcher`**: `C:\Snort\snort-notify.ps1` beim Start mit minimalen Privilegien `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, automatisches Zurücksetzen mit Fehlfunktion, Lesen mit `FileShare.ReadWrite | Delete`, Vervielfältigung `20 s` General `60 s` 6 Sendungen bei `15 s` mit Gruppierung von Ereignissen).
- **Test `Snort_LogRotate`**: `C:\Snort\snort-logrotate.ps1` täglich zu `03:30` und jedem `6 h` ausführen (`alert.ids` gebrochen und komprimiert, da es `10 MB` oder mit `-Force` übertrifft, bewahrt 14 `.zip`-Dateien und bereinigt `snort.log.*` > `24 h`-Fänge).
- **Test `AdGuardHome_Fortress_Watchdog`**: Überwachung von `SnortIDS`, `snort.exe` Prozess, `C:\Snort\log\alert.ids` Existenz / Wachstum und `snort-notify.ps1` (`Snort_Notify_Watcher`) Prozess.

---

## 3. Einsatz in ein neues Team

1. Installieren Sie **Npcap** (mit *Loopback Support* aktiviert ohne `WinDivert`) und **Snort 2.9.x Win64** bei `C:\Snort` (Sie können lokale Installateure nach Parametern übergeben, wenn sie derzeit nicht vorhanden sind).
2. Er läuft als Administrator:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Überprüfen Sie alle mit einem Doppelklick auf **`COMPROBAR_SNORT.cmd`** (oder führen Sie `verify_snort.ps1` aus).

---

## 4. NPF-Schnittstellen und Einschränkungen unter Windows 11

Wichtige Liste von `snort -W` (erfordert `C:\Windows\System32\Npcap` und `C:\Snort\bin` im System `PATH`):

| Rolle | Typische Schnittstelle | NPF-Route | Verwendung |
| :---: | :--- | :--- | :--- |
| **Haupt-**| Aktiver physischer Adapter (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Service `SnortIDS`**: `<SUBRED_LAN>` Subnetzwerk, ausgelagerter Traffic, DNS / DoT Leaks, LAN Discovery |
| **Optional**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Unter Nachfrage**: `127.0.0.1`-Verkehr (AdGuard `127.0.0.1:53`, Tor `9050`, lokale Tests gegen `<IP_LOCAL>`) |

### Dokumentierte technische Anmerkungen und Einschränkungen

1. **32-Bit-DLLs beim offiziellen Snort-Installer 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` und `lib\` 64 Bits, aber umfasst `wpcap.dll`, `Packet.dll`, `WanPacket.dll` und `npptools.dll` bei 32 Bits innerhalb von `C:\Snort\bin\`. Um sie wieder auf `legacy-x86-winpcap-bak\` zu setzen und vor `C:\Windows\System32\Npcap` in `PATH` und `AppEnvironmentExtra` zu setzen, lädt Snort die wahre dls x64 von Npcap (`1.89`) unverändert `WinDivert`.
2. **Checksum Offload bei NIC Windows:** In `snort.conf.template` Figur `config checksum_mode: none`, so dass ausgehende Pakete, die von Npcap vor dem Herunterladen der Prüfsumme durch Hardware erfasst wurden, von Snort nicht ausgeschlossen werden.
3. **Loopback Traffic (`127.0.0.1`) und Autoverbindungen zu `<IP_LOCAL>`:** Unter Windows zirkulieren Verbindungen von seinem eigenen Host zu `127.0.0.1` oder seiner eigenen IP über `\Device\NPF_Loopback` und passieren kein physisches NIC. Der physische Adapter wird im Dauerbetrieb priorisiert, um konstantes Rauschen von `decoy_dns.js` / `doh-tor-bridge.js` und Containment von `alert.ids` zu vermeiden. Um Loopback sofort zu überprüfen:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Promiscuo Mode bei WiFi (802.11 Managed Mode):**mit Npcap über Wi-Fi (`Dot11Support=0`), Snort fängt den tatsächlichen Datenverkehr von Dritten bei**Multicast / Roadcast / Cape 2** des LAN (überprüft mit Modellen) mDNS IPv4 / IPv6 von anderen lokalen Netzwerkgeräten zu `224.0.0.251:5353` / `ff02::fb:5353`. Bei Wi-Fi im Infrastrukturmodus ohne *Mode Monitor* oder Ethernet-Kabel verwirft die Firmware 802.11 Unicast, die ausschließlich für andere LAN-MACs gedacht ist.
5. **Interaktion mit Windows Firewall (WFP) und AdGuard Home:**
   - Die `AdGuard_Block_Outbound_DNS_UDP/TCP`-Regeln blockieren ausgehende WFP-DNS-Konsultationen, bevor sie den Npcap-LWF-Treiber erreichen. Snort fungiert als zweiter Detektor, wenn die Firewall deaktiviert oder ausgeblendet wurde.
   - AdGuard Home blockiert etablierte Domains durch Rückgabe von `0.0.0.0` an DNS (`127.0.0.1:53`); Wenn ein Client IP-direkt HTTP / HTTPS mit der Überwachung von `Host` oder SNI versucht, erkennt Snort dies auch bei aktivem `GoodbyeDPI`.


6. **Multicast lokal bei `HOME_NET` (2.2.7):** `HOME_NET` umfasst `224.0.0.0/4` sowie das LAN und `127.0.0.1/32`. So stimmen die SSDP / UPnP und mDNS des LAN nicht mit `!$HOME_NET` überein und stoppen die Markierung von Warnungen "zum Internet" (`1000100`-Regel). Verdächtiger multicast-verkehr bleibt durch spezifische regeln abgedeckt.

---

## 5. Übersicht der Regeln in `config/local.rules` (76 Regeln)

| SID | Protokoll / Fluss | Beschreibung/Nachricht |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` und TLS SNI `443` (`1000006` - `1000009`) | Zugriff auf `facebook` (HTTP / SNI / DNS) und Überwachungsdomänen (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) und externer Ping |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) und LAN sweeping |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (nur zur geschützten Maschine) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) und `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) außerhalb von Tor und ein Außenversuch bei internen Ports Festung (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Gistforce SSH (`22`) und RDP (`3389`) mit 6 SYN / 60 s, Common Port Scanning (8 / 5 s), SYN Sweep (25 / 10 s) und ICMP Flut (20 / 5 s) mit `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` und `$HOME_NET ->!$HOME_NET` | Fernzugriff von außerhalb des LAN (`21,22,23,445,3389`) und Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) und VNC (`5900`) zum Internet |
| `1000100`–`1000103` | UDP `1900`, TCP Backdoor, ICMP | SSDP / UPnP zum Internet (ohne lokale Multicasts), Verbindungen zu Backdoor / C2-Ports (`1337,4444,4445,6667,31337`), Internetzugang zu diesen Ports und ICMP-Exfiltration (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | User-Agents `curl`, `wget`, PowerShell, `python-requests` und `Go-http-client` `.exe`, `.ps1` und `.bat` Downloads durch HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Mögliches DNS-over-QUIC-Leck (`853/UDP`) außerhalb von Tor |
| `1000114`–`1000117` | TCP/UDP `443` zu DoH-IPs & TLS-SNI | Direktes TCP/UDP-`443`-DoH-Leck (Cloudflare/Google/Quad9/OpenDNS) und SNI-basiertes DoH (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Überdimensionierte UDP-DNS-Anfrage (`dsize:>200`, Tunneling), externer TCP-DNS-Burst (10/30 s) und mögliches `.onion`-Leck außerhalb von Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Ausgehende/eingehende Verbindungen zu gängigen C2-Ports (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) und IRC-C2-Kanal (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Extern | Lateral Movement über WinRM (`5985/5986`), WMI/RPC (`135`), SMB-Scan/Brute-Force (`445`, 6/30 s) und externer Zugriff auf Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | HTTP-LOLBins (`CertUtil`, `Microsoft BITS`, Stager `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), `.dll`/`.msi`-Downloads über HTTP und NTP-Burst (`15/60 s`) |

---

## 6. Validierungsergebnisse

| # | Obligatorische Prüfung | Ergebnis | Nachweise |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` und `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 aufgelistete NPF-Schnittstellen (physischer Adapter + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | ICMP-Regel (`ping` an der Tür) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registriert bei `C:\Snort\log\alert.ids` |
| 3b | Nmap-Regeln (SYN, FIN, XMAS, NULL, Payload) und SSH `:22` | **PASS** | `SID 1000020`, `1000030` gefeuert durch TCP-Socket an `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` gefeuert in den physischen Adapter (`alert.ids`) mit L2 mit `wpcap.dll` |
| 3c | RDP-Regel (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` wird über den TCP-Sockel an `$LOCAL_IP:3389` gefeuert, das am `\Device\NPF_Loopback` erfasst wird (Verbindungen zum Host selbst kreuzen nicht den physischen NIC) |
| 3d | Überwachungsbereiche (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` gefeuert mit HTTP TCP `:80` und `SID 1000002` (DNS UDP `:53`) bei Loopback |
| 3e | Fuga DNS (`:53`) und DoT (`:853`) | **PASS** | Firewall WFP blockiert klares UDP `:53` vor Erreichen des physischen Adapters. `SID 1000050`, `1000051` und `1000080` geprüft bei `alert.ids` Verwendung `wpcap.dll` |
| 3f | Lokale Entdeckung und WPAD | **PASS** | `SID 1000060` (mDNS-Haftung), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` in `http_header`) und `SID 1000072` (WPAD `/wpad.dat` in `http_uri`) registriert bei `alert.ids` |
| 4 | Promiscuous Mode / Traffic außer LAN | **PASS (Grenze 802.11)** | Multicast-Pits mDNS IPv4 / IPv6 von passiv gefangenen Dritten Unicast 802.11 unter Dritten, die durch AutoFi-Firmware ohne Monitor-Modus eingeschränkt sind |
| 5 | `C:\Snort\log\alert.ids` und Rotation | **PASS** | `alert.ids` aktiviert und wächst während des Tests von `snort-logrotate.ps1` (`ExitCode: 0`) und verifiziert `C:\Snort\log\archive\alert-*.ids.zip` komprimierte Datei |
| 6 | Windows-Dienst persistent und Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`) nach `Stop-Service SnortIDS -Force`, `watchdog.ps1` gewann es an**4 s** zurück und registrierte `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (`49` Dateien) |
| 7 | Sichere Push-Benachrichtigungen (`ntfy`) | **PASS** | Manueller Test (`snort-notify.ps1 -Test`) und tatsächliche Warnungen, die mit `tor-socks5` (mit direktem HTTPS-Backup) geliefert werden Farmen, die auf 6 Sendungen / `15 s` und `20 s` / `60 s` durch SID begrenzt sind; Retiered interne Bilder (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Koexistenz mit der Festung und Latenz | **PASS**| `test_fortress.ps1`**28 / 28 OK**und `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS local `40 ms` (ohne Cache) / `1 ms` (Cache) Tor `223 ms` output |

> **Wiederholungshinweis:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) begrenzt jede SID nach Herkunft von 60 bis 300 g. Wenn `verify_snort.ps1` innerhalb dieses Fensters erneut ausgeführt wird, werden einige SID nicht registriert und der Check zeigt AVSO an. Warten Sie 5 Minuten oder setzen Sie `SnortIDS` für einen klaren Pass zurück.

---

## 7. ntfy Secure Channel Management und Topic Rotation

Das randomisierte Thema mit hoher Entropie (`fortress-snort-<32 hex>`) ist mit **DPAPI (`LocalMachine`)** bei `C:\Snort\etc\notify.env` verschlüsselt und wird niemals in Login oder Quellcode geschrieben.

- **Überprüfen Sie die aktuelle** Subscription URL (nur Administrator, um den Kanal zur `ntfy` Mobile App hinzuzufügen):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Drehen Sie das Thema kryptisch** (erzeugt eine neue 128-Bit-Re-Figure `notify.env` und startet den Watcher neu):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Manuelle Prüfung senden:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Snort Manager (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

Konsolenprogramm mit Menü, um Snort zu bedienen, ohne Befehle abzurufen. Der `GESTOR_SNORT.cmd` Pitcher ordnet Elevation (UAC) an und öffnet `snort-manager.ps1`. Es unterstützt auch den direkten Automatisierungsmodus:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Option | Funktion | Einzelheiten |
| :---: | :--- | :--- |
| 1 | Generalmajor | Dienste, `snort.exe`-Prozess (PID, Uptime, CPU, Speicher), `alert.ids`, 24-Stunden-Benachrichtigungen, Aufgaben, Watch Dog, Benachrichtigungen, Rotation und Konfiguration |
| 2 | Warnungen | SID (Top 15) und letzte N-Warnungen mit Stunde, SID, Protokoll und Ursprung → Zielfilter `-Sid` und `-Lineas` |
| 3 | Regeln und Filter | Die 76 Regeln (SID, Revision, Protokoll, Nachricht), die `event_filter`-Einträge in `threshold.conf` und die Suche nach einer Regel per SID |
| 4 | Konfigurieren | Netzwerkvariablen, `checksum_mode`, `logdir`, `detection`, umfasst 17 Präprozessoren, Dienst- und Schlüsseldateien |
| 5 | Überprüfung | `verify_snort.ps1` ausführen (vollständig, ohne ntfy, ohne Loopback oder mit `-TestRecovery`) |
| 6 | Dienst | Status anzeigen, `SnortIDS` starten, stoppen oder zurücksetzen |
| 7 | Rotation | `alert.ids` Status, `log\archive` Archive und `snort.log.*` catches läuft `snort-logrotate.ps1 -Force` |
| 8 | Meldungen | Watcher-Status, letzte Registrierungszeilen, Test-Push, siehe Thema oder Rotationsthema |
| 9 | Integrität | `integrity-check.ps1 -Verify` und/oder `test_fortress.ps1` |
| 10 | Bericht | Genera `C:\Snort\log\informe-snort-<fecha>.txt` mit Status, Warnungen, Regeln, Filtern, Konfiguration, Aufgaben und Benachrichtigungen |
| 11 | Aufgaben | `Snort_*` und `AdGuardHome_Fortress_*` mit Status, Endleistung, Ergebnis und nächster Leistung |
| 12 | Hilfe | Detaillierte Anleitung zu Optionen, Dateien, Regeln, Filtern und Problemlösung |

> Der Manager liest nur Status und Warnungen in den Informationsoptionen. Optionen 5-10 führen tatsächliche Aktionen aus (Prüfen, Service, Rotation, Push ntfy, Integrität und Bericht). Wenn Sie den Check innerhalb von 5 Minuten wiederholen, kann `event_filter` AVIDOS geben.

---

## 9. Vollständige Reversion

Um die Integration von Snort sauber zu deinstallieren (Dienste, Aufgaben, Watcher-Prozess, hinzugefügte `PATH`-Eingaben, `C:\Snort`-Ordner und Wiederherstellung von `watchdog.ps1` + `fortress.manifest.json`), ohne `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` und `Npcap` zu berühren:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Aktualisierung von v2.2.9

- `scripts/snort-notify.ps1` ist Fail-closed mit `SNORT_NTFY_VIA_TOR=1` (ohne direktes Fallback aber `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) mit Retard durch Tor, Dreh-SOCKS und Backoff von 60 s.
- `scripts/snort-logrotate.ps1` purga login NSSM (konserviert 10) und gebrochen `snort-notify.log` `scripts/snort-health.ps1` und `scripts/watchdog.ps1` teilen sich den `Global\FortressSnortService` mutex.
- `1000103` (`dsize:>512`) und `1000110` - `1000112` (`pcre` an die tatsächliche Erweiterung angehängt) mit `snort -T` validierte Standards; `extras/snort/*.ps1` sind `scripts/` Wrapper `verify_snort.ps1` und `snort-manager.ps1` passen `jpscalero/snort-fortress` v1.1.1.0.

## Aktualisierung von v2.2.10

- **`snort-notify.ps1`**: ACL der temporären `.curlcfg`-Datei mit gültigen ASIs (`S-1-5-18`, `S-1-5-32-544` und `S-1-5-19`) Es wird leer erstellt und mit `icacls` durch `$LASTEXITCODE` verifiziert und erst dann werden URL / Token geschrieben. Die Datei wird aus `finally` gelöscht.
- **`VER_SNORT.exe`**: Der WINforms Visor von `jpscalero/snort-fortress` v1.1.0 (ohne Authenticode und mit `FileVersion 0.0.0.0`) wird nicht gemeinsam in `C:\Snort` eingesetzt. Ruhestand und Aufbewahrung mit einer äußeren Rückenlehne. Verwenden Sie `COMPROBAR_SNORT.cmd` oder `GESTOR_SNORT.cmd` Wenn Sie den Visor erhalten möchten, erhalten Sie ihn aus der `snort-fortress`-Version.
- **Legitime Warnungen**: `1000060` (mDNS Irev4 / Irev6 von Nachbarn wie `.93`, `.108`, `.115` oder lokales `fe80::...`), `1000061` / `1000062` / `1000070` während `verify_snort.ps1` (Testsonden von `.247`) und `1000105` (User-Agent) `curl` in Tests) werden erwartet Erkennungen und Nicht-Fehlfunktionen des IRS. Der Host sendet keine LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` in aktiv und `Dnscache\Parameters\EnableMDNS=0`.
- **Parität**: `.gitattributes` Fixed `*.ps1`, `*.cmd` und `*.rules` in CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` und `rules\local.rules` haben SHA-256 identisch mit dem Repository.

## Aktualisierung v3.0.0 — 76 Regeln, XDR-Korrelation und Snort-3-/Suricata-Roadmap

- **+20 neue Regeln (`SID 1000114`–`1000133`) validiert mit `snort -T`:** passive Erkennung von TCP/UDP-`443`- und SNI-DoH-Bypass, UDP/TCP-DNS-Tunneling, `.onion`-Lecks, modernen C2-Ports (Cobalt Strike/Sliver/IRC), Lateral Movement über WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) sowie NTP-Bursts, mit dedizierten `event_filter`-Einträgen in `extras/snort/threshold.append`.
- **Integration mit Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` liest `C:\Snort\log\alert.ids` in Echtzeit ein und korreliert NIDS-Meldungen mit Sysmon-, JA4- und DNS-Ereignissen im Kill-Chain-Graphen.
- **Bereinigung verbliebener ACEs in bereichsbasierten ACLs:** `Set-FortressPathAcl` in `scripts/fortress-health.ps1` entfernt vor dem Aufruf von `Assert-FortressSnortAcl` ebenfalls jede verbliebene explizite SID (`S-1-5-21-...`).
- **Dokumentierte Weiterentwicklung (Issues `#20`–`#24`):** Offline-PCAP-Testsuite in CI, bidirektionale Pipeline Snort ↔ XDR ↔ AdGuard, Community-Feed-Updater über Tor, Koexistenz mit **Snort 3 Win64 Npcap** sowie **Suricata 7/8 (Linux/Gateway) mit nativem JA4 + EVE JSON**.
