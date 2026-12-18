# Monitoraggio e correzione della fortezza - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

Versione del pacchetto **: `2.0.4`.**

## Risultato

La suite completa è terminata a **23 / 23 test** avanzati dopo la correzione
ACL, Heartbeat, NetBIOS e test DNS robusti.

- **Prima:** 20 / 23.
- **dopo:** 23 / 23.
- Sistema DNS **:** `127.0.0.1` (AdGuard Home).
- Internet **: Funzionamento** tramite AdGuard / Tor `example.com` si risolve.
- Servizi **:** AdGuard Home, Tor SOCKS5 `9050`, DNS nativo di Tor `5350`,
DoH `5336` ponte e cane orologio attivo.
- Manifesto **: File** 38, rigenerati e leggibili.
- **NetBIOS / SMBv1:** disattivato un reset rimane eccezionale per
Il cambiamento NetBIOS rimane pienamente efficace.

> **Nota DNS importante:** all'inizio di questo round l'adattatore
> Ethernet aveva già `127.0.0.1` come DNS. Stava cercando di tornare al DHCP per
> rispettare la condizione di non impostare manualmente DNS ma Failsecure
> (`AdGuardHome_DNS_Failsafe`) riapplicato e, inoltre, regole
> Porta blocco `AdGuard_Block_Outbound_DNS_UDP/TCP` 53 per **qualsiasi**
> programma. con DHCP, il sistema è rimasto senza risoluzione. con `127.0.0.1`
> funziona. `127.0.0.1` è stato conservato per evitare di rompere Internet. Non ha lasciato un
> nuova configurazione: Era lo stato preesistente che Failsecure mantiene.

## Linea di base

Attuazione iniziale:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

L'accesso è stato anche negato mentre leggono `edition-hardening.report.json` e
`fortress.manifest.json` dall'account utente.

## cause e correzioni della radice

### 1. Old Heartbeat (Test 13)

Causa **: Il cane da orologio** è stato eseguito come `SYSTEM`. `permcheck` di AdGuard
Home rimuove l'ingresso di `SYSTEM` dalla directory ACL dopo l'avvio, quindi
Che il processo ha smesso di scrivere `watchdog.heartbeat`. Inoltre, il compito
`AdGuardHome_Fortress_Watchdog` è stato tenuto.

Corrigendum **:**

- Watchdog e Guardian Registri con account `ARCKANGEL\jpsca` con
`LogonType = S4U` e `RunLevel = Highest`, non `SYSTEM`.
- `watchdog.heartbeat` divenne proprietà degli Amministratori di gruppo e
premiato scrivere agli amministratori e leggere agli utenti mantenendo
scrivere per SYSTEM.
- Reinitiated Watchdog Heartbeat controllato a 10 s e poi 3 s nella suite finale.

### 2. Accesso respinto al manifesto e al rapporto (test 21)

Causa **:** La diagnosi JSON aveva un ACL che non includeva la lettura per
`BUILTIN\Usuarios` La suite funziona senza elevazione.

Corrigendum **:**

- `takeown /A` e `icacls` con Sids (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) e `fortress.manifest.json`
`edition-hardening.report.json`, `network-hardening.state.json` e
`watchdog.heartbeat`.
- Recuperare con i file `integrity-check.ps1 -Create` 38.
- Il manifesto e il rapporto possono essere letti senza elevazione.

### 3. NetBIOS eccezionale (test 22)

Causa **:** l'indurimento non era stato in grado di completare perché
`network-hardening.state.json` non ha scritto per gli amministratori.

Corrigendum **:**

- Lo stato ACL è stato corretto ed eseguito
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` con uscita 0.
- montato LLMNR, WPAD, NetBIOS su TCP / IP (1 adattatore) e server SMBv1.
- Orecchini **:** Reboot per avere NetBIOS e SMBv1 completamente
Personale militare Lo stato della registrazione ha già ragione.

### 4. Test Fragile DNS (test 4, 5, 6 e 18)

Causa **:** La Suite Usava `Resolve-DnsName -QuickTimeout` e
`nslookup -port`, sono inaffidabili in tutte le versioni di Windows e potrebbero
dare falso positivo o blocco.

Corrigendum **:**

- I controlli utilizzano `Test-FortressDnsQuery` `fortress-health.ps1`:
reale consultazione DNS, timeout esplicito, porta esplicita e RCODE.
- Test 5 (`.onion`) e Test 6 (NXDOMAIN) utilizzano la stessa sonda.
- Test 18 utilizza la sonda contro la porta 5335 / 5336, senza contare su `nslookup`.
- Test 17 restituisce **WARN** se DNS sono automatici: E' l'attivazione.
finale eccezionale, non un fallimento di fortezza. con `127.0.0.1` torna OK.
- Recensione di falso positivo: Test 1 / 3 attacchi respinti al di fuori del loopback
La prova 2 richiede di confermare `IsTor` con 3 reattriti e timeout di 15 s (prima
Il circuito di Tor può richiedere un po') Test 14 richiede un test attivo Failsafe 16
notificare se l'Hash manca Test 19 avverte se watchdog / tutore sono
test 21 indica se rimane `integrity-check.ps1`.

### 5. Watchdog e Guardian come SISTEMA

Causa **:** AdGuard ACL rimuove SYSTEM Il Guardian e il Watchdog potrebbero
esaurisce il permesso di scrivere login / Heartbeat.

Corrigendum **:**

- `watchdog.ps1` e `install_fortress.ps1` compiti record con gli utenti
Attualmente (S4U, Più alto) quando non vengono eseguiti come SISTEMA.
- Il Guardian conserva la logica di elevazione ma non costringe più il SISTEMA in un
installazione regolare.
- Heartbeat è scritto all'inizio di ogni ciclo Nessun errore di scrittura
Ferma il cane da guardia.

### 6. `repair-system.ps1` stava cambiando DNS senza preavviso

Causa **: Lo script** ha attaccato `127.0.0.1` a tutti gli adattatori IPv4 ogni volta
E' scappato. Ecco perché Ethernet rimase manuale dopo
Un restauro al DHCP.

Corrigendum **:**

- Nuovo parametro `-SetSystemDns`. Senza di essa, lo script **non riproduce il DNS** e lascia
Un messaggio al registro.
- L'attivazione finale dovrebbe essere esplicita:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- L'installatore continua a impostare `127.0.0.1` come parte dell'installazione. Questo è il suo
La condotta prevista della fortezza.

### 7. DNS automatico non è fattibile con regole anti-escape

**Evidence:** dopo `Set-DnsClientServerAddress -ResetServerAddresses`,
l'interfaccia è rimasta a `192.168.0.1` e DHCP attivati ma:

- `Resolve-DnsName example.com` ha passato il suo tempo di attesa.
- `Resolve-DnsName example.com -Server 192.168.0.1` ha anche trascorso il suo tempo.
- `Resolve-DnsName example.com -Server 9.9.9.9` ha anche trascorso il suo tempo.
- `Resolve-DnsName example.com -Server 127.0.0.1` restituito
  `104.20.23.154`.
- Il registro di Failsafe mostrato alle 17: 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` e
`AdGuard_Block_Outbound_DNS_TCP` ha `Program = Any`, `RemoteAddress = Any`
e `RemotePort = 53` Bloccano tutti i DNS ma il loopback che AdGuard partecipa.
Ecco perché lo stato funzionale è `127.0.0.1`. La Failsafe
`AdGuardHome_DNS_Failsafe` (diversi da `AdGuardHome_Fortress_Failsafe`, che
) Riapplicare ogni pochi minuti.

Decisione **:** non disattiva la Failsafe o la porta aperta 53 senza una recensione
privacy Per farlo lascerebbe il sistema senza risoluzione o consentire perdite.

### 8. Control DHCP Test (17: 48)

`test-dhcp-mode.ps1` è stato eseguito con restauro automatico a `finally`:

- `AdGuardHome_DNS_Failsafe`, Guardian e Watchdog sono stati sospesi.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` è stato temporaneamente disattivato.
- Ethernet rimase al DHCP con DNS `192.168.0.1`.
- Il TCP 53 di Roulter ha risposto `True` ma le consultazioni DNS erano
**ha respinto** (`REFUSED`).
- Il sistema e HTTPS hanno fallito. lo script ripristinato regole, compiti e
`127.0.0.1` immediatamente.
- L'utente ha esplicitamente approvato lo stato finale `127.0.0.1`.

Conclusione: il router non offre un DNS utilizzabile; DHCP non può risolvere a
questa rete senza cambiare il router o consentire il DNS pubblico diretto. Lo stato
`127.0.0.1` è il approvato e solo funzionale.

## Cambiamenti di repository

| Ficero | Cambiamento |
|---|---|
| `scripts/test_fortress.ps1` | DNS reattivo in 4 / 5 / 6 / 18 test Test 1 / 2 / 3 / 14 / 16 / 19 / 21 senza falso positivo Honest WRNA alla prova 17 |
| `scripts/watchdog.ps1` | Guardian con utente S4U quando non è SYSTEM verificato Heartbeat esistente |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` e `set-adguard-upstreams.js` orologio con utente S4U |
| `scripts/repair-system.ps1` | Consolidato: ACL, regole in entrata 3000 / 9050, compiti S4U, indurimento, DNS e collettore. `-SetSystemDns` fisso `127.0.0.1` Senza la bandiera non tocca il DNS |
| `scripts/test-dhcp-mode.ps1` | Diagnosi DHCP con restauro automatico non è un regolare funzionamento |
| `docs/VERIFICACION-2026-11-28.md` | Questo documento |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Riferimenti e diagnosi |

Copie schierate a `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` e `repair-system.ps1`. Le macchie di un
solo l'uso è stato eliminato; La diagnosi DHCP vive solo nel repository e non
copie in esecuzione.

## Prove finali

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

La Suite ora restituisce l'esame **0 solo se `$passed -eq $total`**. Qualsiasi
`FAILED` o `WARN` produzione **EXIT 1** in modo che CI o uno script non possano
giocare come successo una suite incompleta. `repair-system.ps1` viene anche fuori
con **EXIT 1** se AdGuard non risolve dopo la riparazione.

Comando riprodotto:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Partenza salvata a [test-final-20261128.txt](test-final-20261128.txt) e a
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limiti e passi successivi

1. **Riavviare Windows** per completare NetBIOS / SMBv1. La Suite già legge
stato giusto, ma l'adattatore può preservare NetBIOS fino a riavviare.
2. **Non eseguire** `test-dhcp-mode.ps1` durante l'utilizzo: disattivato
Regole di fuga temporanea per misurare DHCP. E' auto- e' restaurata,
Ma questo non è uno script di produzione. Il DNS finale sarà impostato deliberatamente
con `repair-system.ps1 -SetSystemDns`.
3. **Non disattivare `AdGuardHome_DNS_Failsafe`** senza un piano alternativo: Questo è il suo
Questo mantiene DNS a `127.0.0.1` come risponde AdGuard.
4. **Log by AdGuard:** `C:\AdGuardHome\AdGuardHome.log` mantiene ingressi
vecchio e attualmente il servizio non scrive lì Non influisce sulla suite. Se
richiedono la diagnosi di servizio, rivedere la configurazione `log.file`.
5. **GitHub:** pubblicato nel ramo `main`
`github.com/jpscalero/adguardhome-tor-dns-fortress` con il
2.0.4. Nessun tag è stato creato o rilasciato automaticamente.

## Deposito e pubblicazione

- Ritiro: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, ramo `main`).
- Stato: pubblicato in `main` con l'impegno della versione 2.0.4. incluso
precedenti modifiche alla fortezza che erano pendenti all'albero.
- Nessun tag è stato creato o rilasciato automaticamente. Il rilascio di GitHub viene generato con
il flusso di lavoro `release.yml` quando spedito su un tag esistente.

## Come Invertire

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Prima di ripristinare, esportare una copia di `AdGuardHome.yaml` e `config\.env`.
Il manifesto non sostituisce un backup dei dati.
