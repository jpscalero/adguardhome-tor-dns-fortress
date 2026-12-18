# Verifica e correzioni della fortezza — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Versione del pacchetto: `2.0.4`.**

## Risultato

La suite completa si è conclusa con **23/23 test superati** dopo aver risolto i
problemi relativi a ACL, heartbeat, NetBIOS e robustezza dei test DNS.

- **Prima:** 20/23.
- **Dopo:** 23/23.
- **DNS di sistema:** `127.0.0.1` (AdGuard Home).
- **Internet:** funzionante tramite AdGuard/Tor; `example.com` risolve.
- **Servizi:** AdGuard Home, Tor SOCKS5 `9050`, DNS nativo di Tor `5350`, bridge DoH
  `5336` e watchdog attivi.
- **Manifest:** 38 file, rigenerato e leggibile.
- **NetBIOS/SMBv1:** disabilitato; è necessario un riavvio affinché la modifica a
  NetBIOS diventi pienamente effettiva.

> **Nota importante sul DNS:** all'inizio di questo ciclo la scheda Ethernet aveva
> già `127.0.0.1` come DNS. Si è tentato di riportarla a DHCP per
> rispettare la condizione di non impostare il DNS manualmente, ma il failsafe
> (`AdGuardHome_DNS_Failsafe`) lo ha riapplicato e, inoltre, le regole
> `AdGuard_Block_Outbound_DNS_UDP/TCP` bloccano la porta 53 per **qualsiasi** programma.
> Con DHCP il sistema rimaneva senza risoluzione; con `127.0.0.1` funziona.
> `127.0.0.1` è stato mantenuto per non interrompere Internet. Non è stata lasciata alcuna nuova configurazione:
> era lo stato preesistente che il failsafe mantiene.

## Stato iniziale

Esecuzione iniziale:

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

Si sono verificati anche errori di accesso negato durante la lettura di
`edition-hardening.report.json` e `fortress.manifest.json` dall'account utente.

## Cause principali e correzioni

### 1. Heartbeat obsoleto (test 13)

**Causa:** il watchdog veniva eseguito come `SYSTEM`. Il controllo `permcheck` di
AdGuard Home rimuove la voce `SYSTEM` dall'ACL della directory all'avvio, quindi il
processo non riusciva più a scrivere `watchdog.heartbeat`. Inoltre, l'attività
`AdGuardHome_Fortress_Watchdog` era arrestata.

**Correzione:**

- Watchdog e guard registrati nuovamente con l'account `ARCKANGEL\jpsca` con
  `LogonType = S4U` e `RunLevel = Highest`, non come `SYSTEM`.
- `watchdog.heartbeat` è passato sotto la proprietà del gruppo Administrators, con
  permesso di scrittura per Administrators e di lettura per Users, mantenendo la
  scrittura per SYSTEM.
- Watchdog riavviato; heartbeat verificato a 10 s e poi a 3 s nella suite finale.

### 2. Accesso negato al manifest e al report (test 21)

**Causa:** i file JSON diagnostici avevano un'ACL che non includeva l'accesso in
lettura per `BUILTIN\Users`; la suite viene eseguita senza privilegi elevati.

**Correzione:**

- `takeown /A` e `icacls` con SID (`*S-1-5-32-545:R`, `*S-1-5-32-544:F`,
  `*S-1-5-18:F`) su `fortress.manifest.json`, `edition-hardening.report.json`,
  `network-hardening.state.json` e `watchdog.heartbeat`.
- Manifest rigenerato con `integrity-check.ps1 -Create`; 38 file.
- Il manifest e il report possono essere letti senza privilegi elevati.

### 3. NetBIOS in sospeso (test 22)

**Causa:** l'hardening non aveva potuto completarsi perché
`network-hardening.state.json` non aveva accesso in scrittura per Administrators.

**Correzione:**

- L'ACL dello stato è stata corretta ed è stato eseguito
  `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` con codice di uscita 0.
- LLMNR, WPAD, NetBIOS su TCP/IP (1 scheda) e server SMBv1 disabilitati.
- **In sospeso:** riavvio affinché NetBIOS e SMBv1 diventino pienamente effettivi;
  lo stato del registro è già corretto.

### 4. Test DNS fragili (test 4, 5, 6 e 18)

**Causa:** la suite utilizzava `Resolve-DnsName -QuickTimeout` e `nslookup -port`,
che risultano inaffidabili tra diverse versioni di Windows e potevano generare
falsi positivi o blocchi.

**Correzione:**

- Le verifiche utilizzano `Test-FortressDnsQuery` da `fortress-health.ps1`: query DNS
  reale, timeout esplicito, porta esplicita e RCODE.
- Il test 5 (`.onion`) e il test 6 (NXDOMAIN) utilizzano la stessa sonda.
- Il test 18 utilizza la sonda sulla porta 5335/5336, senza dipendere da `nslookup`.
- Il test 17 restituisce **WARN** se il DNS è automatico: si tratta dell'attivazione
  finale in sospeso, non di un guasto della fortezza. Con `127.0.0.1` restituisce OK.
- Revisione dei falsi positivi: i test 1/3 rifiutano binding al di fuori del loopback;
  il test 2 richiede la conferma di `IsTor` con 3 tentativi e un timeout di 15 s (il
  primo circuito Tor può richiedere del tempo); il test 14 richiede un failsafe attivo;
  il test 16 emette un avviso se l'hash è mancante; il test 19 emette un avviso se
  watchdog/guard sono disabilitati; il test 21 emette un avviso se `integrity-check.ps1`
  è mancante.

### 5. Watchdog e guard come SYSTEM

**Causa:** l'ACL di AdGuard rimuove SYSTEM; guard e watchdog rischiavano di rimanere
senza permessi per scrivere log/heartbeat.

**Correzione:**

- `watchdog.ps1` e `install_fortress.ps1` registrano le attività con l'utente
  corrente (S4U, Highest) quando non vengono eseguiti come SYSTEM.
- Il guard mantiene la logica di elevazione, ma non forza più SYSTEM su una normale
  installazione.
- L'heartbeat viene scritto all'inizio di ogni ciclo; un errore di scrittura non
  arresta il watchdog.

### 6. `repair-system.ps1` modificava il DNS senza preavviso

**Causa:** lo script fissava `127.0.0.1` su ogni scheda IPv4 a ogni esecuzione.
È per questo che Ethernet rimaneva su configurazione manuale dopo un ripristino a DHCP.

**Correzione:**

- Nuovo parametro `-SetSystemDns`. Senza di esso, lo script **non tocca il DNS** e
  lascia un messaggio nel log.
- L'attivazione finale deve essere esplicita:
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- L'installer continua a fissare `127.0.0.1` come parte dell'installazione; questo è
  il comportamento previsto della fortezza.

### 7. Il DNS automatico non è praticabile con le regole anti-leak

**Evidenza:** dopo `Set-DnsClientServerAddress -ResetServerAddresses`,
l'interfaccia è rimasta su `192.168.0.1` con DHCP attivo, ma:

- `Resolve-DnsName example.com` è andato in timeout.
- `Resolve-DnsName example.com -Server 192.168.0.1` è andato anch'esso in timeout.
- `Resolve-DnsName example.com -Server 9.9.9.9` è andato anch'esso in timeout.
- `Resolve-DnsName example.com -Server 127.0.0.1` ha restituito `104.20.23.154`.
- Il log del failsafe mostrava alle 17:40:
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

Le regole `AdGuard_Block_Outbound_DNS_UDP` e `AdGuard_Block_Outbound_DNS_TCP`
hanno `Program = Any`, `RemoteAddress = Any` e `RemotePort = 53`; bloccano tutto il
DNS tranne il loopback su cui è in ascolto AdGuard. Ecco perché lo stato funzionale
è `127.0.0.1`. Il failsafe `AdGuardHome_DNS_Failsafe` (diverso da
`AdGuardHome_Fortress_Failsafe`, che è disabilitato) lo riapplica ogni pochi
minuti.

**Decisione:** non disabilitare quel failsafe né aprire la porta 53 senza una revisione
della privacy; farlo lascerebbe il sistema senza risoluzione o consentirebbe leak.

### 8. Test DHCP controllato (17:48)

`test-dhcp-mode.ps1` è stato eseguito con ripristino automatico in `finally`:

- `AdGuardHome_DNS_Failsafe`, il guard e il watchdog sono stati messi in pausa.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` sono state temporaneamente disabilitate.
- Ethernet è stato lasciato su DHCP con DNS `192.168.0.1`.
- La porta TCP 53 del router ha risposto `True`, ma le query DNS sono state
  **rifiutate** (`REFUSED`).
- Il sistema e HTTPS hanno fallito; lo script ha ripristinato immediatamente le
  regole, le attività e `127.0.0.1`.
- L'utente ha approvato esplicitamente lo stato finale `127.0.0.1`.

Conclusione: il router non offre un DNS utilizzabile; il DHCP non riesce a risolvere
su questa rete senza cambiare router o consentire un DNS pubblico diretto. Lo stato
`127.0.0.1` è quello approvato e l'unico funzionante.

## Modifiche al repository

| File | Modifica |
|---|---|
| `scripts/test_fortress.ps1` | Sonda DNS reale nei test 4/5/6/18; test 1/2/3/14/16/19/21 senza falsi positivi; WARN onesto nel test 17 |
| `scripts/watchdog.ps1` | Guard con utente S4U quando non è SYSTEM; verifica dell'heartbeat esistente |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` e `set-adguard-upstreams.js`; watchdog con utente S4U |
| `scripts/repair-system.ps1` | Consolidato: ACL, regole in ingresso 3000/9050, attività S4U, hardening, attesa DNS e manifest. `-SetSystemDns` fissa `127.0.0.1`; senza il flag non tocca il DNS |
| `scripts/test-dhcp-mode.ps1` | Diagnostica DHCP con ripristino automatico; non fa parte del runtime normale |
| `docs/VERIFICACION-2026-11-28.md` | Questo documento |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Riferimenti e diagnostica |

Copie distribuite in `C:\AdGuardHome`: `test_fortress.ps1`, `fortress-health.ps1`,
`watchdog.ps1` e `repair-system.ps1`. Le patch una tantum sono state rimosse; la
diagnostica DHCP risiede solo nel repository e non viene copiata nel runtime.

## Evidenza finale

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

La suite ora restituisce **exit 0 solo se `$passed -eq $total`**. Qualsiasi
`FAILED` o `WARN` produce **exit 1**, in modo che la CI o uno script non possano
interpretare una suite incompleta come un successo. Anche `repair-system.ps1`
termina con **exit 1** se AdGuard non risolve dopo la riparazione.

Comando riprodotto:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Output salvato in [test-final-20261128.txt](test-final-20261128.txt) e in
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limitazioni e prossimi passi

1. **Riavviare Windows** per completare NetBIOS/SMBv1. La suite legge già lo
   stato corretto, ma la scheda potrebbe mantenere NetBIOS fino al riavvio.
2. **Non eseguire** `test-dhcp-mode.ps1` durante l'orario di lavoro: disabilita
   temporaneamente le regole anti-leak per misurare il DHCP. Si auto-ripristina,
   ma non è uno script di produzione. Il DNS finale viene impostato
   deliberatamente con `repair-system.ps1 -SetSystemDns`.
3. **Non disabilitare `AdGuardHome_DNS_Failsafe`** senza un piano alternativo:
   è ciò che mantiene il DNS su `127.0.0.1` mentre AdGuard risponde.
4. **Log di AdGuard:** `C:\AdGuardHome\AdGuardHome.log` conserva vecchie voci e
   il servizio attuale non vi scrive; ciò non influisce sulla suite. Se si
   necessita di diagnostica del servizio, verificare la configurazione `log.file`.
5. **GitHub:** pubblicato sul ramo `main` di
   `github.com/jpscalero/adguardhome-tor-dns-fortress` con il commit della
   versione 2.0.4. Nessun tag o release è stato creato automaticamente.

## Repository e pubblicazione

- Remoto: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
  (`origin`, ramo `main`).
- Stato: pubblicato su `main` con il commit della versione 2.0.4; include le
  precedenti modifiche alla fortezza che erano in sospeso nell'albero.
- Nessun tag o release è stato creato automaticamente. La release GitHub viene
  generata dal workflow `release.yml` quando viene avviato su un tag esistente.

## Come ripristinare

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Prima di eseguire il ripristino, esportare una copia di `AdGuardHome.yaml` e
`config\.env`; il manifest non sostituisce un backup dei dati.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
