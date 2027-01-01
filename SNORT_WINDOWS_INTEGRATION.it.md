# Integrazione nativa di Snort 2.9.x ids in Windows 11 ("La fortezza")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Stato:** Integrazione controllata e operativa in modalità IDS passiva su Windows 11 Pro senza interferire con AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) e GoodbyeDPI (`WinDivert64.sys`).

> **Repository e Reissue dedicati a Snort:** [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress) (rilascio `v1.0.0`, pacchetto `snort-fortress-v1.0.0.zip`). Il vostro installatore `INSTALAR_SNORT.cmd` funziona in due modi che sono automaticamente rilevabili:
>
> - **Autonomo (Snort only):** non richiede AdGuard Home, Tor e GoodbyeDPI. Le notifiche ntfy tramite il monitoraggio HTTPS e 23 check (`verify_snort.ps1 -Standalone`).
> - **Joint (con la fortezza):** ntfy by Tor con backup HTTPS diretto, datchdog backup / `C:\AdGuardHome\backup-pre-snort` collettore e 28 controllo di controllo.
>
> Questo documento descrive l'integrazione in The Fortress The Snort Fortress repository contiene la guida completa entrambi i modi.

---

## 1. Visite e componenti

| Componenti | Versione / Costruire il Controllo | Itinerario / Servizio |
| :--- | :--- | :--- |
| Sistema operativo  | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Host Windows |
| **Snort ids** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64 bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Servizio `GoodbyeDPI` (`Running`, coesiste con `npcap`) |
| **AdGuard Home** | Ascolti esclusivamente `127.0.0.1:53` e `::1:53` (TCP / UDP) | Servizio `AdGuardHome` (`Running`) |
| **Torta** | SOCKS5 `127.0.0.1:9050` · `9051` Control · DNSPort `5350` | Servizio `tor` (`Running`) |

---

## 2. Roadmap, servizi e attività pianificate

### File nel repository

- Installatore e integratore **Snort:** `scripts/setup-snort.ps1` (adattatore LAN attivo automatico, subnetwork, IP locale, gateway NPF e percorso) supporta `-DryRun` e `-Undo`).
- **Configure Template:** `config/snort.conf.template` (genera `C:\Snort\etc\snort.conf`).
- **Regole locali versionate:** `config/local.rules` e `extras/snort/local.rules` (stesso set di **76 regole** in ASCII, SID `1000001`–`1000133`, con variabili `$HOME_NET`, `$LOCAL_IP` e `$GATEWAY_IP`; include `1000072` per `/wpad.dat`, `1000113` per DoQ e le 20 regole `v3.0.0` `1000114`–`1000133` contro DoH bypass, DNS tunneling, fuga `.onion`, C2 moderno, movimento laterale e LOLBins).
- **Watcher push safe (`ntfy`):** `scripts/snort-notify.ps1` (deployed at `C:\Snort\snort-notify.ps1`).
- **Rotazione di registro:** `scripts/snort-logrotate.ps1` (destinato a `C:\Snort\snort-logrotate.ps1`).
- **Watchdog della fortezza:** `scripts/watchdog.ps1` (destinato a `C:\AdGuardHome\watchdog.ps1`).
- **1-click:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Snort Manager:** `GESTOR_SNORT.cmd` + `snort-manager.ps1` (12 opzioni: stato, avvisi, regole, configurazione, verifica, servizio, rotazione, notifiche, integrità, report, attività e aiuto).
- **Reversione completa:** `revert_snort.ps1`.

### File in produzione (`C:\Snort` e `C:\AdGuardHome`)

- **Snort binario:** `C:\Snort\bin\snort.exe` (Il Winpchap x86 DLS incluso nel pacchetto Snort è stato spostato a `C:\Snort\bin\legacy-x86-winpcap-bak\` per caricare il DLS x64 di Npcap).
- **Configurazione:** `C:\Snort\etc\snort.conf` (ritorno originale a `C:\Snort\etc\snort.conf.orig`).
- **Regole locali:** `C:\Snort\rules\local.rules`.
- **Preprocessori:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` e `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log of alerts (fonte di verità):** `C:\Snort\log\alert.ids`.
- **Compressed Rotation File:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Crittografia DPAPI di ntfy:** `C:\Snort\etc\notify.env` (ACL limitato a `SYSTEM`, `Administradores` e `SERVICIO LOCAL` / `S-1-5-19`).
- **Log from the watcher:** `C:\Snort\log\notify\snort-notify.log`.
- **Ritiro e collettore:** `C:\AdGuardHome\backup-pre-snort\` e `C:\AdGuardHome\fortress.manifest.json`.

### Servizi e attività programmate

- **Servizio Windows `SnortIDS`** (NSSM, `Automatic`, `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

-  **Attività `Snort_Notify_Watcher`**: correre `C:\Snort\snort-notify.ps1` all'avvio con privilegi minimi `S-1-5-19` (`LOCAL SERVICE` / `SERVICIO LOCAL`, reset automatico con malfunzionamento, lettura con `FileShare.ReadWrite | Delete`, duplicazione `20 s` Generale `60 s` 6 spedizioni a `15 s` con raggruppamento di eventi).
- **Test `Snort_LogRotate`**: correre `C:\Snort\snort-logrotate.ps1` ogni giorno `03:30` e ogni `6 h` (rotto e compresso `alert.ids` come supera `10 MB` o con `-Force`, conserva 14 `.zip` file e purghe `snort.log.*` > `24 h` catture).
- **Test `AdGuardHome_Fortress_Watchdog`**: monitoraggio `SnortIDS`, processo `snort.exe`, `C:\Snort\log\alert.ids` esistenza / crescita e processo `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Distribuzione in una nuova squadra

1. Installare **Npcap** (con *Loopback Support* attivato senza `WinDivert`) e **Snort 2.9.x Win64** a `C:\Snort` (è possibile passare installatori locali per parametro se sono attualmente assenti).
2. È amministratore:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Controllare tutti con doppio clic **`COMPROBAR_SNORT.cmd`** (o eseguire `verify_snort.ps1`).

---

## 4. Interfacce e vincoli NPF su Windows 11

Importante elenco di `snort -W` (richiede `C:\Windows\System32\Npcap` e `C:\Snort\bin` al sistema `PATH`):

| Role | Interfaccia tipica | Itinerario NPF | Uso |
| :---: | :--- | :--- | :--- |
| **Principale**| Adattatore fisico attivo (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` |**Servizio `SnortIDS`**: Sottorete `<SUBRED_LAN>`, traffico outsourced, perdite DNS / DoT, scoperta LAN |
| **Facoltativo**| `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` |**Sotto domanda**: Traffico `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, test locali contro `<IP_LOCAL>`) |

### Note tecniche e vincoli documentati

1. Le DLL **a 32 bit dell'installatore ufficiale Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` instala `snort.exe` e `lib\` 64 bit, ma include `wpcap.dll`, `Packet.dll`, `WanPacket.dll` e `npptools.dll` a 32 bit all'interno di `C:\Snort\bin\`. Per rimetterli a `legacy-x86-winpcap-bak\` e mettere prima `C:\Windows\System32\Npcap` in `PATH` e `AppEnvironmentExtra`, Snort carica il vero dls x64 da Npcap (`1.89`) invariato `WinDivert`.
2. **Checksum offload a NIC Windows:** In `snort.conf.template` figura `config checksum_mode: none` in modo che i pacchetti in uscita catturati da Npcap prima di scaricare di checksum da hardware non siano esclusi da Snort.
3. **Traffico Loopback (`127.0.0.1`) e connessioni auto a `<IP_LOCAL>`:** Su Windows, le connessioni dal suo host a `127.0.0.1` o il suo circolo IP attraverso `\Device\NPF_Loopback` e non passano attraverso NIC fisico. L'adattatore fisico è priorità in servizio continuo per evitare rumore costante da `decoy_dns.js` / `doh-tor-bridge.js` e per evitare il contenimento da `alert.ids`. Per ispezionare il loopback subito:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. Modalità Promiscuo **al WiFi (modalità gestita 802.11):**con Npcap su Wi-Fi (`Dot11Support=0`), Snort cattura il traffico effettivo da terzi a**multicast / Roadcast / cape 2** della LAN (controllato con i modelli) mDNS IPv4 / IPv6 da altre apparecchiature di rete locali a `224.0.0.251:5353` / `ff02::fb:5353`). Al Wi-Fi in modalità infrastruttura senza *Mode Monitor* o cavo Ethernet, firmware 802.11 scarto unicast destinato esclusivamente ad altri MAC LAN.
5. Interazione **con Windows Firewall (WFP) e AdGuard Home:**
   - Le regole `AdGuard_Block_Outbound_DNS_UDP/TCP` bloccano le consultazioni DNS del WFP in uscita prima di raggiungere il driver Npcap LWF. Snort agisce come un secondo rivelatore se il firewall è stato disabilitato o eludeto.
   - AdGuard Home blocca i domini stabiliti ritornando `0.0.0.0` a DNS (`127.0.0.1:53`); Se un client prova HTTP / HTTPS IP direttamente con il monitoraggio `Host` o SNI, Snort lo rileva anche con `GoodbyeDPI` attivo.


6. **Multicast locale a `HOME_NET` (2.2.7):** `HOME_NET` include `224.0.0.0/4` e LAN e `127.0.0.1/32`. Così i SSDP / UPnP e mDNS della LAN non coincidono con `!$HOME_NET` e smettere di marcare avvisi "a Internet" (regola `1000100`). traffico multicast sospetto rimane coperto da regole specifiche.

---

## 5. Riepilogo delle Regole in `config/local.rules` (76 regole)

| SID | Protocollo / Flusso | Descrizione / messaggio |
| :--- | :--- | :--- |
| `1000001`–`1000009` | TCP `[80,8080]` (`http_header`), UDP `53` e TLS SNI `443` (`1000006` - `1000009`) | Accesso a `facebook` (HTTP / SNI / DNS) e domini di monitoraggio (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) e ping esterno |
| `1000020`–`1000028` | TCP - > `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, Payload `Nmap`) e spazzamento LAN |
| `1000030` | TCP - > `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP - > `$LOCAL_IP 3389` | `"Intento de conexión RDP"` (solo per la macchina protetta) |
| `1000050`–`1000051` | UDP / TCP `$HOME_NET ->![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000072` | UDP `[53,5353,5355,137]` / TCP `[80,8080]` | `"Posible ataque WPAD"`: `1000070` `content:"wpad"` (UDP), `1000071` `content:"wpad"; http_header` (TCP) e `1000072` `content:"/wpad.dat"; http_uri` (TCP) |
| `1000080`–`1000081` | TCP | Fuga DoT (`853`) fuori Tor e un tentativo esterno a porte interne Fortress (`3000,5335,5336,5350,9050,9051`) |
| `1000090`–`1000094` | TCP / ICMP - > `$LOCAL_IP` | Gist force SSH (`22`) e RDP (`3389`) con 6 SYN / 60 s, scansione comune della porta (8 / 5 s), SYN spazzare (25 / 10 s) e ICMP flood (20 / 5 s) con `detection_filter` |
| `1000095`–`1000099`, `1000104` | TCP `!$HOME_NET -> $LOCAL_IP` e `$HOME_NET ->!$HOME_NET` | Accesso remoto da fuori della LAN (`21,22,23,445,3389`) e Telnet (`23`), FTP (`21`), SMB (`445`), RDP (`3389`) e VNC (`5900`) a Internet |
| `1000100`–`1000103` | UDP `1900`, backdoor TCP, ICMP | SSDP / UPnP a Internet (esclusi i multicast locali), connessioni a porte posteriori / porte C2 (`1337,4444,4445,6667,31337`), accesso a Internet a queste porte e ICMP exfiltrazione (`dsize:>100`) |
| `1000105`–`1000112` | TCP `[80,8080]` (`http_header` / `http_uri`) | Download `curl`, `wget`, PowerShell, `python-requests` e `Go-http-client` `.exe`, `.ps1` e `.bat` tramite HTTP |
| `1000113` | UDP `$HOME_NET -> !$HOME_NET 853` | Possibile fuga DNS-over-QUIC (`853/UDP`) fuori da Tor |
| `1000114`–`1000117` | TCP/UDP `443` verso IP DoH e SNI TLS | Fuga DoH diretta TCP/UDP `443` (Cloudflare/Google/Quad9/OpenDNS) e via SNI (`dns.google`, `cloudflare-dns.com`, NextDNS, AdGuard, OpenDNS) |
| `1000118`–`1000120` | UDP/TCP `53` | Query DNS UDP sovradimensionata (`dsize:>200`, tunneling), raffica DNS TCP esterna (10/30 s) e possibile fuga `.onion` fuori da Tor |
| `1000121`–`1000123` | TCP C2 / IRC | Connessioni in uscita/ingresso verso porte C2 comuni (`50050,50051,4443,8444,9999` — Cobalt Strike/Sliver) e canale IRC C2 (`NICK`/`JOIN`/`PRIVMSG`) |
| `1000124`–`1000127` | TCP LAN/Esterno | Movimento laterale WinRM (`5985/5986`), WMI/RPC (`135`), scansione/forza bruta SMB (`445`, 6/30 s) e accesso esterno a Kerberos/LDAP (`88,389,636`) |
| `1000128`–`1000133` | TCP `[80,8080]` / UDP `123` | LOLBins HTTP (`CertUtil`, `Microsoft BITS`, stager `.hta`/`.vbs`/`.vbe`/`.jse`/`.wsf`), download `.dll`/`.msi` via HTTP e raffica NTP (`15/60 s`) |

---

## 6. Risultati di convalida

| # | Test obbligatorio | Risultato | Prove |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` e `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfacce NPF elencate (adattatore fisico + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `76 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Regola ICMP (`ping` a porta) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registrato con `C:\Snort\log\alert.ids` |
| 3 | Regole Nmap (SYN, FIN, XMAS, NULL, Payload) e SSH `:22` | **PASS** | `SID 1000020`, `1000030` licenziato da socket TCP a `\Device\NPF_Loopback` `SID 1000020` - `1000027`, `1000030`, `1000081` sparato nell'adattatore fisico (`alert.ids`) utilizzando L2 con `wpcap.dll` |
| 3 | Regola RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` licenziato da socket TCP a `$LOCAL_IP:3389` catturato a `\Device\NPF_Loopback` (le connessioni all'host stesso non attraversano NIC fisico) |
| 3 | Domini di monitoraggio (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` licenziato utilizzando HTTP TCP `:80` e `SID 1000002` (DNS UDP `:53`) a Loopback |
| 3e | Fuga DNS (`:53`) e DoT (`:853`) | **PASS** | Firewall WFP blocca la presa UDP `:53` chiara prima di raggiungere l'adattatore fisico. `SID 1000050`, `1000051` e `1000080` verificati a `alert.ids` utilizzando `wpcap.dll` |
| 3 | La scoperta locale e WPAD | **PASS** |  `SID 1000060` (mDNS responsabilità), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` (WPAD UDP), `SID 1000071` (WPAD `Host: wpad` in `http_header`) e `SID 1000072` (WPAD `/wpad.dat` in `http_uri`) registrato con `alert.ids`  |
| 4 | Promiscuo modo / traffico diverso da LAN | **PASS (limite 802.11)** | Piccole multicast mDNS IPv4 / IPv6 da terze parti catturate passivamente Unicast 802.11 tra terze parti limitate dal firmware autoFi senza modalità Monitor |
| 5 | `C:\Snort\log\alert.ids` e rotazione | **PASS** | `alert.ids` attivato e in crescita durante il test `snort-logrotate.ps1` (`ExitCode: 0`) e file compresso verificato `C:\Snort\log\archive\alert-*.ids.zip` |
| 6 | Servizio Windows persistente e Watchdog | **PASS**| `SnortIDS` (`Automatic`, `Running`) dopo `Stop-Service SnortIDS -Force`, `watchdog.ps1` ha ripreso a**4 s** e ha registrato `SNORT_RESTART`. `integrity-check.ps1 -Verify` OK (file `49`) |
| 7 | Notifiche di spinta sicure (`ntfy`) | **PASS** | Test manuale (`snort-notify.ps1 -Test`) e avvisi reali forniti utilizzando `tor-socks5` (con backup HTTPS diretto) Farms limitata a 6 spedizioni / `15 s` e `20 s` / `60 s` da SID; Foto interne ottimizzate (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coesistenza con la fortezza e la latenza | **PASS**| `test_fortress.ps1`**28 / 28 OK**e `verify_snort.ps1`**28 / 28 OK** `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running` DNS locale `40 ms` (senza cache) / `1 ms` Tor `223 ms` uscita |

> **Nota di ripetizione:** `C:\Snort\etc\threshold.conf` (`extras/snort/threshold.append`) limita ogni SID per origine da 60 a 300 g. Se `verify_snort.ps1` viene eseguito di nuovo dentro quella finestra, alcuni SID non sono registrati e il controllo mostra AVSO. Attendere 5 minuti o ripristinare `SnortIDS` per un passaggio chiaro.

---

## 7. ntfy Gestione sicura del canale e Rotazione epica

L'alto argomento randomizzato entropia (`fortress-snort-<32 hex>`) è crittografato con **DPAPI (`LocalMachine`)** a `C:\Snort\etc\notify.env` e non è mai scritto in login o codice sorgente.

- **Controlla l'attuale URL di abbonamento** (solo amministratore, per aggiungere il canale all'app mobile `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Ruota l'argomento cripticamente** (genera una nuova configurazione a 128 bit `notify.env` e riavvia l'osservatore):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Invia prova manuale:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Snort Manager (`GESTOR_SNORT.cmd` / `snort-manager.ps1`)

consolle programma con menu per operare Snort senza richiamare comandi. Il lanciatore `GESTOR_SNORT.cmd` ordina elevazione (UAC) e apre `snort-manager.ps1`. Supporta anche la modalità di automazione diretta:

```powershell
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 1
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 2 -Lineas 30
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 3 -Sid 1000090
powershell -ExecutionPolicy Bypass -File .\snort-manager.ps1 -Opcion 10
```

| Opzione | Funzione | Dettaglio |
| :---: | :--- | :--- |
| 1 | Generale | Servizi, processo `snort.exe` (pID, uptime, CPU, memoria), `alert.ids`, avvisi 24 ore, attività, cane da guardia, notifiche, rotazione e configurazione |
| 2 | avvisi | SID (top 15) e avvisi N finali con ora, SID, protocollo e origine → filtro di destinazione `-Sid` e `-Lineas` |
| 3 | Regole e filtri | Le 76 regole (SID, revisione, protocollo, messaggio), gli `event_filter` in `threshold.conf` e la ricerca di una regola per SID |
| 4 | Configurazione | Le variabili di rete, `checksum_mode`, `logdir`, `detection`, include 17 preprocessori, servizio e file chiave |
| 5 | Verifica | Eseguire `verify_snort.ps1` (completo, senza ntfy, senza Loopback o con `-TestRecovery`) |
| 6 | Servizio | Vedi stato, inizio, stop o reset `SnortIDS` |
| 7 | Rotazione | `alert.ids` status, archivi `log\archive` e `snort.log.*` cattura funziona `snort-logrotate.ps1 -Force` |
| 8 | Notifica | Stato dell'osservatore, ultime righe di registrazione, test push, vedere argomento o ruotare argomento |
| 9 | Integrità | `integrity-check.ps1 -Verify` e/o `test_fortress.ps1` |
| 10 | Relazione | Genera `C:\Snort\log\informe-snort-<fecha>.txt` con stato, avvisi, regole, filtri, configurazione, attività e notifiche |
| 11 | Compiti | `Snort_*` e `AdGuardHome_Fortress_*` con stato, prestazioni finali, risultato e prestazioni successive |
| 12 | Aiuto | Guida dettagliata a opzioni, file, regole, filtri e problem solving |

> Il gestore legge solo lo stato e gli avvisi nelle opzioni di informazione. Opzioni 5-10 eseguire azioni reali (controllo, servizio, rotazione, spinta ntfy, integrità e rapporto). Se si ripete il controllo entro 5 minuti, `event_filter` può dare AVIDOS.

---

## 9. Reversione completa

Per disinstallare l'integrazione di Snort in modo pulito (servizi, attività, processo di orologiera, ingressi `PATH` aggiunti, cartella `C:\Snort` e ripristinare `watchdog.ps1` + `fortress.manifest.json`) senza toccare `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` e `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

## Aggiornamento v2.2.9

- `scripts/snort-notify.ps1` è Fail-chiuso con `SNORT_NTFY_VIA_TOR=1` (senza ricaduta diretta ma `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`) con retard di Tor, SOCKS rotante e backoff di 60 s.
- `scripts/snort-logrotate.ps1` purga login NSSM (conserve 10) e `snort-notify.log` `scripts/snort-health.ps1` rotto e `scripts/watchdog.ps1` condividono il mutex `Global\FortressSnortService`.
- `1000103` (`dsize:>512`) e `1000110` - `1000112` (`pcre` allegata alle attuali estensioni) standard convalidati con `snort -T`; `extras/snort/*.ps1` sono wrapper `scripts/` `verify_snort.ps1` e `snort-manager.ps1` match `jpscalero/snort-fortress` v1.1.1.0.

## Aggiornamento v2.2.10

- **`snort-notify.ps1`**: ACL del file temporaneo `.curlcfg` con ASI valide (`S-1-5-18`, `S-1-5-32-544` e `S-1-5-19`) È creato vuoto e purificato con `icacls` verificato da `$LASTEXITCODE` e solo allora sono URL / token scritti. Il file viene cancellato da `finally`.
- **`VER_SNORT.exe`**: Il Visore WINforms di `jpscalero/snort-fortress` v1.1.0 (senza Authenticode e con `FileVersion 0.0.0.0`) non viene distribuito congiuntamente in `C:\Snort`. Ritiro e ritenzione con uno schienale esterno. Utilizzare `COMPROBAR_SNORT.cmd` o `GESTOR_SNORT.cmd` Se si desidera ottenere il Visor, ottenere dal rilascio `snort-fortress`.
-  **Avvisi legittimi**: `1000060` (mDNS Irev4 / Irev6 dai vicini come `.93`, `.108`, `.115` o locale `fe80::...`), `1000061` / `1000062` / `1000070` durante `verify_snort.ps1` (sonde di prova da `.247`) e `1000105` (User-Agent) `curl` nei test) sono attesi rilevamenti e non-malfunzionamenti dell'IRS. L'ospite non emette LLMNR / NBT-NS / mDNS: `EnableMulticast=0`, `AutoDetect=0`, `NetbiosOptions=2` in attivo e `Dnscache\Parameters\EnableMDNS=0`.
- **Parity**: `.gitattributes` fisso `*.ps1`, `*.cmd` e `*.rules` in CRLF, `snort-notify.ps1`, `snort-health.ps1`, `snort-logrotate.ps1`, `snort-manager.ps1`, `verify_snort.ps1`, `revert_snort.ps1`, `COMPROBAR_SNORT.cmd`, `GESTOR_SNORT.cmd` e `rules\local.rules` hanno lo stesso SHA-256 del repository.

## Aggiornamento v3.0.0 — 76 Regole, Correlazione XDR e Roadmap Snort 3 / Suricata

- **+20 nuove regole (`SID 1000114`–`1000133`) validate con `snort -T`:** rilevamento passivo di bypass DoH TCP/UDP `443` e SNI, DNS tunneling UDP/TCP, fuga `.onion`, porte C2 moderne (Cobalt Strike/Sliver/IRC), movimento laterale WinRM/WMI/SMB/Kerberos, LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) e raffiche NTP, con `event_filter` dedicati in `extras/snort/threshold.append`.
- **Integrazione con Fortress XDR v4.5.2:** `fortress-xdr/src/xdr_snort.py` acquisisce `C:\Snort\log\alert.ids` in tempo reale e correla gli avvisi NIDS con eventi Sysmon, JA4 e DNS nel grafo delle Kill Chain.
- **Pulizia degli ACE residui nell'ACL per ambiti:** `Set-FortressPathAcl` in `scripts/fortress-health.ps1` rimuove anche qualsiasi SID esplicito residuo (`S-1-5-21-...`) prima di eseguire `Assert-FortressSnortAcl`.
- **Evoluzione documentata (Issue `#20`–`#24`):** batteria PCAP offline in CI, pipeline bidirezionale Snort ↔ XDR ↔ AdGuard, aggiornatore comunitario via Tor, coesistenza **Snort 3 Win64 Npcap** e **Suricata 7/8 (Linux/Gateway) con JA4 nativo + EVE JSON**.
