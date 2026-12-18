# Integrazione nativa IDS Snort 2.9.x su Windows 11 ("The Fortress")

[English](SNORT_WINDOWS_INTEGRATION.en.md) · [Español](SNORT_WINDOWS_INTEGRATION.md) · [Français](SNORT_WINDOWS_INTEGRATION.fr.md) · [Deutsch](SNORT_WINDOWS_INTEGRATION.de.md) · [Português](SNORT_WINDOWS_INTEGRATION.pt.md) · [Italiano](SNORT_WINDOWS_INTEGRATION.it.md) · [Polski](SNORT_WINDOWS_INTEGRATION.pl.md) · [Русский](SNORT_WINDOWS_INTEGRATION.ru.md) · [中文](SNORT_WINDOWS_INTEGRATION.zh.md) · [العربية](SNORT_WINDOWS_INTEGRATION.ar.md) · [Ελληνικά](SNORT_WINDOWS_INTEGRATION.el.md) · [Svenska](SNORT_WINDOWS_INTEGRATION.sv.md)

> **Stato:** Integrazione verificata e operativa in modalità IDS passiva su Windows 11 Pro senza interferire con AdGuard Home (`127.0.0.1:53` / `::1:53`), Tor SOCKS5 (`127.0.0.1:9050`) o GoodbyeDPI (`WinDivert64.sys`).

---

## 1. Versioni e componenti distribuiti

| Componente | Versione / Build verificata | Percorso / Servizio |
| :--- | :--- | :--- |
| **Sistema operativo** | Microsoft Windows 11 Pro `10.0.26300` (64-bit) | Host Windows |
| **Snort IDS** | `2.9.20-WIN64 GRE (Build 82)` (`PCRE 8.10`, `ZLIB 1.2.11`) | `C:\Snort\bin\snort.exe` |
| **Npcap** | `1.89` (`npcap.sys 1.89`, `wpcap.dll 1.10.7`) | `C:\Windows\System32\Npcap\` · `LoopbackSupport=1`, `WinPcapCompatible=0` |
| **NSSM** | `2.24-101-g897c7ad` (64-bit) | `C:\Snort\tools\nssm.exe` |
| **WinDivert / GoodbyeDPI** | `WinDivert64.sys 2.2` · `goodbyedpi.exe` | Servizio `GoodbyeDPI` (`Running`, coesiste con `npcap`) |
| **AdGuard Home** | Si associa esclusivamente a `127.0.0.1:53` e `::1:53` (TCP/UDP) | Servizio `AdGuardHome` (`Running`) |
| **Tor** | SOCKS5 `127.0.0.1:9050` · Control `9051` · DNSPort `5350` | Servizio `tor` (`Running`) |

---

## 2. Mappa di percorsi, servizi e attività pianificate

### File del repository

- **Programma di installazione e integrazione Snort:** `scripts/setup-snort.ps1` (rileva automaticamente la scheda LAN attiva, la subnet, l'IP locale, il gateway e il percorso NPF; supporta `-DryRun` e `-Undo`).
- **Modello di configurazione:** `config/snort.conf.template` (genera `C:\Snort\etc\snort.conf`).
- **Regole locali versionate:** `config/local.rules` (27 regole attive su singola riga, SID `1000001`–`1000081`, con le variabili `$HOME_NET`, `$LOCAL_IP` e `$GATEWAY_IP`).
- **Watcher push sicuro (`ntfy`):** `scripts/snort-notify.ps1` (distribuito in `C:\Snort\snort-notify.ps1`).
- **Rotazione dei log:** `scripts/snort-logrotate.ps1` (distribuito in `C:\Snort\snort-logrotate.ps1`).
- **Watchdog di The Fortress:** `scripts/watchdog.ps1` (distribuito in `C:\AdGuardHome\watchdog.ps1`).
- **Verifica con 1 clic:** `COMPROBAR_SNORT.cmd` + `verify_snort.ps1`.
- **Ripristino completo:** `revert_snort.ps1`.

### File di produzione (`C:\Snort` e `C:\AdGuardHome`)

- **Binario di Snort:** `C:\Snort\bin\snort.exe` (le DLL WinPcap a 32 bit incluse nel programma di installazione di Snort sono state spostate in `C:\Snort\bin\legacy-x86-winpcap-bak\` in modo che vengano caricate invece le DLL Npcap x64).
- **Configurazione:** `C:\Snort\etc\snort.conf` (backup originale in `C:\Snort\etc\snort.conf.orig`).
- **Regole locali:** `C:\Snort\rules\local.rules`.
- **Preprocessori:** `C:\Snort\lib\snort_dynamicengine\sf_engine.dll` e `C:\Snort\lib\snort_dynamicpreprocessor\sf_*.dll`.
- **Log degli avvisi (fonte di verità):** `C:\Snort\log\alert.ids`.
- **Archivi ruotati:** `C:\Snort\log\archive\alert-*.ids.zip`.
- **Configurazione ntfy crittografata con DPAPI:** `C:\Snort\etc\notify.env` (ACL limitata in sola lettura a `SYSTEM`, `Administrators` e `LOCAL SERVICE` / `S-1-5-19`).
- **Log del watcher:** `C:\Snort\log\notify\snort-notify.log`.
- **Backup pre-Snort e manifest:** `C:\AdGuardHome\backup-pre-snort\` e `C:\AdGuardHome\fortress.manifest.json`.

### Servizi e attività pianificate

- **Servizio Windows `SnortIDS`** (NSSM, `Automatic`, dipendenza `npcap`, `AppDirectory=C:\Snort\bin`):

  ```text
  "C:\Snort\bin\snort.exe" -c C:\Snort\etc\snort.conf -A fast -i \Device\NPF_{<INTERFACE_GUID>} -l C:\Snort\log
  ```

- **Attività `Snort_Notify_Watcher`**: esegue `C:\Snort\snort-notify.ps1` all'avvio con l'account a privilegi minimi `S-1-5-19` (`LOCAL SERVICE`, riavvio automatico in caso di errore, legge tramite `FileShare.ReadWrite | Delete`, deduplicazione generale `20 s` / discovery `60 s`, limite di burst di 6 notifiche push ogni `15 s` con raggruppamento degli eventi).
- **Attività `Snort_LogRotate`**: esegue `C:\Snort\snort-logrotate.ps1` ogni giorno alle `03:30` e ogni `6 h` (ruota e comprime `alert.ids` quando `> 10 MB` o con `-Force`, mantiene 14 archivi `.zip`, elimina le catture di pacchetti `snort.log.*` `> 24 h`).
- **Attività `AdGuardHome_Fortress_Watchdog`**: monitora `SnortIDS`, il processo `snort.exe`, l'esistenza/crescita di `C:\Snort\log\alert.ids` e il processo `snort-notify.ps1` (`Snort_Notify_Watcher`).

---

## 3. Distribuzione su una nuova macchina

1. Installa **Npcap** (con *Loopback Support* abilitato, lasciando `WinDivert` invariato) e **Snort 2.9.x Win64** in `C:\Snort` (puoi passare i percorsi dei programmi di installazione locali tramite parametri se non sono già presenti).
2. Esegui come Amministratore:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
   powershell.exe -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifica tutto facendo doppio clic su **`COMPROBAR_SNORT.cmd`** (oppure eseguendo `verify_snort.ps1`).

---

## 4. Interfacce NPF e limitazioni di Windows 11

Output pertinente di `snort -W` (richiede `C:\Windows\System32\Npcap` e `C:\Snort\bin` nel `PATH` di sistema):

| Ruolo | Interfaccia tipica | Percorso NPF | Scopo |
| :---: | :--- | :--- | :--- |
| **Primaria** | Scheda fisica attiva (`Wi-Fi` / `Ethernet`) | `\Device\NPF_{<INTERFACE_GUID>}` | **Servizio `SnortIDS`**: subnet `<SUBRED_LAN>`, traffico in uscita, fughe DNS/DoT, LAN discovery |
| **Opzionale** | `Adapter for loopback traffic capture` | `\Device\NPF_Loopback` | **Su richiesta**: traffico `127.0.0.1` (AdGuard `127.0.0.1:53`, Tor `9050`, test locali verso `<IP_LOCAL>`) |

### Note tecniche e limitazioni documentate

1. **DLL a 32 bit nel programma di installazione ufficiale Snort 2.9.20 Win64:** `Snort_2_9_20_Installer.x64.exe` installa `snort.exe` e `lib\` a 64 bit, ma rilascia `wpcap.dll`, `Packet.dll`, `WanPacket.dll` e `npptools.dll` a 32 bit dentro `C:\Snort\bin\`. Spostarle in `legacy-x86-winpcap-bak\` e anteporre `C:\Windows\System32\Npcap` in `PATH` e `AppEnvironmentExtra` garantisce che Snort carichi le DLL autentiche di Npcap x64 (`1.89`) senza toccare `WinDivert`.
2. **Checksum offload sulle NIC di Windows:** `snort.conf.template` imposta `config checksum_mode: none` in modo che i pacchetti in uscita catturati da Npcap prima dell'offload hardware del checksum non vengano scartati silenziosamente da Snort.
3. **Traffico loopback (`127.0.0.1`) e autoconnessioni verso `<IP_LOCAL>`:** su Windows, le connessioni dall'host stesso verso `127.0.0.1` o il proprio IP attraversano `\Device\NPF_Loopback` anziché la NIC fisica. Il servizio persistente osserva la scheda fisica per evitare rumore costante da `decoy_dns.js` / `doh-tor-bridge.js` e contesa su `alert.ids`. Per ispezionare il loopback su richiesta:

   ```powershell
   Push-Location C:\Snort\bin
   .\snort.exe -c C:\Snort\etc\snort.conf -A console -i \Device\NPF_Loopback
   Pop-Location
   ```

4. **Modalità promiscua su Wi-Fi (802.11 Managed Mode):** con Npcap su Wi-Fi (`Dot11Support=0`), Snort cattura passivamente il traffico reale di terze parti **multicast/broadcast/Layer-2** sulla LAN (verificato tramite frame mDNS IPv4/IPv6 di terze parti verso `224.0.0.251:5353` / `ff02::fb:5353`). In modalità infrastruttura 802.11 senza Monitor Mode o Ethernet cablata, il firmware Wi-Fi scarta il traffico unicast indirizzato esclusivamente ad altri MAC della LAN.
5. **Interazione con Windows Firewall (WFP) e AdGuard Home:**
   - Le regole `AdGuard_Block_Outbound_DNS_UDP/TCP` bloccano il DNS in uscita a livello WFP prima che raggiunga il driver LWF di Npcap; Snort funge da secondo livello di rilevamento qualora il firewall venga disabilitato o aggirato.
   - AdGuard Home blocca i domini configurati restituendo `0.0.0.0` al livello DNS (`127.0.0.1:53`); se un client tenta connessioni HTTP/HTTPS dirette tramite IP con un header `Host` o SNI monitorato, Snort lo rileva comunque anche con `GoodbyeDPI` attivo.

---

## 5. Riepilogo delle regole in `config/local.rules`

| SID | Protocollo / Flusso | Descrizione / Messaggio |
| :--- | :--- | :--- |
| `1000001`–`1000005` | TCP/UDP (`any`, `53`, `80,443,8080`) | Accesso a `facebook` (HTTP/SNI/DNS) e domini monitorati (`instagram`, `tiktok`, `pastebin.com`) |
| `1000010`–`1000011` | ICMP (`itype:8`) | `"Haciendo ping entre equipos de la red"` (`$HOME_NET -> $HOME_NET`) e ping esterni |
| `1000020`–`1000028` | TCP -> `[$LOCAL_IP,127.0.0.1] [53,80]` / `$HOME_NET` | `"Escaneo Nmap detectado contra el servidor DNS"` (SYN, FIN, XMAS, NULL, payload `Nmap`) e scansioni LAN |
| `1000030` | TCP -> `[$LOCAL_IP,127.0.0.1] 22` | `"Intento de conexión SSH a máquina protegida"` |
| `1000040` | TCP -> `$HOME_NET 3389` | `"Intento de conexión RDP"` |
| `1000050`–`1000051` | UDP/TCP `$HOME_NET -> ![127.0.0.1,$GATEWAY_IP,$LOCAL_IP] 53` | `"Posible fuga DNS fuera de AdGuard"` |
| `1000060`–`1000062` | UDP `5353`, `5355`, `[137,138]` | `"Tráfico de descubrimiento local detectado"` (mDNS, LLMNR, NBT-NS) |
| `1000070`–`1000071` | UDP `[53,5353,5355,137]` / TCP `[53,80,8080]` | `"Posible ataque WPAD"` (`content:"wpad"; nocase;`) |
| `1000080`–`1000081` | TCP | Fughe DoT (`853`) fuori da Tor e sonde esterne verso le porte interne di Fortress (`3000,5335,5336,5350,9050,9051`) |

---

## 6. Risultati della validazione

| # | Verifica obbligatoria | Risultato | Evidenza osservata |
| :-: | :--- | :---: | :--- |
| 1 | `snort -V` e `snort -W` | **PASS** | `Version 2.9.20-WIN64 GRE (Build 82)` · 10 interfacce NPF elencate (scheda fisica + `NPF_Loopback`) |
| 2 | `snort -T -c C:\Snort\etc\snort.conf` | **PASS** | `27 Snort rules read` · `Snort successfully validated the configuration!` (`ExitCode: 0`) |
| 3a | Regola ICMP (`ping` verso il gateway) | **PASS** | `SID 1000010`: `"Haciendo ping entre equipos de la red"` registrato in `C:\Snort\log\alert.ids` |
| 3b | Regole Nmap (SYN, FIN, XMAS, NULL, Payload) & SSH `:22` | **PASS** | `SID 1000020`, `1000030` attivati tramite socket TCP su `\Device\NPF_Loopback`; `SID 1000020`–`1000027`, `1000030`, `1000081` attivati sulla scheda fisica (`alert.ids`) tramite frame L2 `wpcap.dll` |
| 3c | Regola RDP (`:3389`) | **PASS** | `SID 1000040`: `"Intento de conexión RDP"` attivato tramite socket TCP su scheda fisica e Loopback |
| 3d | Domini monitorati (`facebook`, `instagram`, `tiktok`, `pastebin.com`) | **PASS** | `SID 1000001`, `1000003`, `1000004`, `1000005` attivati tramite HTTP TCP `:80` e `SID 1000002` (DNS UDP `:53`) su Loopback |
| 3e | Fughe DNS (`:53`) & DoT (`:853`) | **PASS** | Il firewall WFP blocca il socket UDP `:53` in uscita prima che raggiunga la scheda fisica; `SID 1000050`, `1000051` e `1000080` verificati in `alert.ids` tramite `wpcap.dll` |
| 3f | Local discovery & WPAD | **PASS** | `SID 1000060` (mDNS LAN passivo), `SID 1000061` (LLMNR `:5355`), `SID 1000062` (NBT-NS `:137`), `SID 1000070` e `SID 1000071` (WPAD UDP/TCP) registrati in `alert.ids` |
| 4 | Modalità promiscua / traffico LAN di terze parti | **PASS (limite 802.11)** | Frame multicast mDNS IPv4/IPv6 di terze parti catturati passivamente; unicast 802.11 di terze parti limitato dal firmware Wi-Fi senza Monitor Mode |
| 5 | `C:\Snort\log\alert.ids` & rotazione | **PASS** | `alert.ids` attivo e in crescita durante i test; `snort-logrotate.ps1` (`ExitCode: 0`) e archivio zip `C:\Snort\log\archive\alert-*.ids.zip` verificati |
| 6 | Servizio Windows persistente & Watchdog | **PASS** | `SnortIDS` (`Automatic`, `Running`); dopo `Stop-Service SnortIDS -Force`, `watchdog.ps1` lo ha ripristinato in **4 s** e registrato `SNORT_RESTART`; `integrity-check.ps1 -Verify` OK (`49` file) |
| 7 | Notifiche push sicure (`ntfy`) | **PASS** | Test manuale (`snort-notify.ps1 -Test`) e avvisi reali consegnati tramite `tor-socks5` (con fallback HTTPS diretto); limite di burst a 6 invii/`15 s` e `20 s`/`60 s` per SID; IP interni sanitizzati (`LAN(.xxx)`, `LAN-IPv6`) |
| 8 | Coesistenza con The Fortress & latenza | **PASS** | `test_fortress.ps1` **28/28 OK** e `verify_snort.ps1` **28/28 OK**; `AdGuardHome`, `tor`, `GoodbyeDPI`, `npcap`, `WinDivert` `Running`; DNS locale `40 ms` (senza cache) / `1 ms` (in cache); uscita Tor `223 ms` |

---

## 7. Gestione del canale ntfy sicuro e rotazione del topic

Il topic casuale ad alta entropia (`fortress-snort-<32 hex>`) è crittografato tramite **DPAPI (`LocalMachine`)** all'interno di `C:\Snort\etc\notify.env` e non viene mai scritto nei log o nel codice sorgente.

- **Visualizzare l'URL di sottoscrizione corrente** (solo Amministratore, per iscriversi nell'app mobile `ntfy`):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -ShowTopic
  ```

- **Ruotare crittograficamente il topic** (genera un nuovo topic a 128 bit, crittografa nuovamente `notify.env` e riavvia il watcher):

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -RotateTopic
  Stop-ScheduledTask -TaskName Snort_Notify_Watcher
  Start-ScheduledTask -TaskName Snort_Notify_Watcher
  ```

- **Inviare una notifica push di test manuale:**

  ```powershell
  powershell.exe -ExecutionPolicy Bypass -File C:\Snort\snort-notify.ps1 -Test
  ```

---

## 8. Ripristino completo

Per rimuovere in modo pulito l'integrazione di Snort (servizi, attività pianificate, processo watcher, voci aggiunte a `PATH`, cartella `C:\Snort` e ripristino degli originali `watchdog.ps1` + `fortress.manifest.json`) senza toccare `AdGuardHome`, `tor`, `GoodbyeDPI`, `WinDivert` o `Npcap`:

```powershell
powershell.exe -ExecutionPolicy Bypass -File .\revert_snort.ps1
```

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
