# Analizzatore in tempo reale

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` osserva la fortezza DNS ogni minuto e ripara i guasti
noti. Non invia email, non apre connessioni in uscita proprie e non contiene
credenziali.

## Cosa controlla

| Area | Controllo |
|---|---|
| Servizi | `AdGuardHome`, `tor` e `GoodbyeDPI` |
| DNS locale | Richiesta reale a `127.0.0.1:53` in UDP e TCP |
| Tor | SOCKS `9050` e DNSPort `5350` |
| Ponte 5336 | Solo se `AdGuardHome.yaml` lo dichiara come upstream |
| Sistema | Adattatori non-loopback con `127.0.0.1`, IPv6 e regole anti-fuga |
| Funzionamento | Heartbeat del watchdog, CPU, RAM e spazio libero su `C:` |
| Fughe | Connessioni di AdGuard a 53/443/853 fuori dal loopback |

## Riparazioni automatiche

L'analizzatore applica solo modifiche limitate e registra ognuna di esse:

- Avvia i servizi fermi.
- Rimette `127.0.0.1` sugli adattatori che l'hanno perso.
- Riattiva le regole del firewall `AdGuard_Block_*`.
- Se il ponte 5336 è configurato ma rotto e `5350` risponde, cambia l'upstream in
  `127.0.0.1:5350` con backup e validazione `--check-config`.
- Dopo due cicli con il DNS caduto, riavvia AdGuard con un'attesa di cinque
  minuti per non entrare in un ciclo.
- Svuota la cache DNS alla fine.

Non cambia `protection_enabled`, non attiva Safe Browsing, non tocca le liste dei
filtri e non disattiva il firewall.

## Stato ed esecuzione

```powershell
# Un passaggio manuale
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Solo analisi, senza riparare
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

L'attività `AdGuardHome_Fortress_Analyzer` viene eseguita ogni minuto con
l'account attuale in S4U, finestra nascosta, istanza unica e limite di cinque
minuti. L'installer la registra e il disinstallatore la rimuove.

File:

| Percorso | Contenuto |
|---|---|
| `data/analyzer-state.json` | Ultimo stato, problemi, metriche e riparazioni |
| `data/analyzer-events.jsonl` | Storico di avvisi e riparazioni |
| `analyzer.log` | Log con rotazione a 2 MB |

Lo stato non contiene password né il contenuto delle richieste DNS.

## Quando registra un avviso

- Primo ciclo dopo l'installazione o dopo un cambio di stato.
- Cambio di stato (`healthy`/`degraded`).
- Cambio nell'elenco dei problemi o degli avvisi.
- Promemoria ogni 30 minuti se lo stato non cambia.

Gli avvisi restano in `data/analyzer-events.jsonl`; non vengono consegnati a
nessuna casella. Un errore nel registrare l'evento non ferma la riparazione né
l'analisi.

## Limiti

- L'analizzatore non sostituisce un SIEM, un EDR né un monitoraggio esterno. Se
  il computer è spento, non c'è analisi.
- Può riavviare servizi. Se stai diagnosticando un guasto, usa `-NoRepair` per
  osservare senza intervenire.
- I cambi di upstream vengono validati con `AdGuardHome.exe --check-config` e
  annullati se lo YAML non è valido.

## Ripristino

```powershell
# Fermare e rimuovere l'attività dell'analizzatore
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

Il disinstallatore completo rimuove già l'attività. Non cancellare
`AdGuardHome.yaml` né le regole anti-fuga per "tornare indietro": usa
`scripts\uninstall_fortress.ps1`.
