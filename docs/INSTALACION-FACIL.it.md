# Installazione facile (per principianti)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Questa guida è pensata per chi **non ha mai usato GitHub, PowerShell o Tor**.
Non è necessario saper programmare: basta scaricare, estrarre e fare doppio clic.

> Scarica sempre i file da questo repository ufficiale oppure dalle pagine ufficiali
> di AdGuard, Tor e GoodbyeDPI elencate di seguito. Non usare copie di terze parti.

> Se sai già amministrare Windows, usa la sezione tecnica del
> [README](../README.it.md). Questa guida fa la stessa cosa, ma spiegando ogni clic.

> **Windows Home, Pro, Education o Enterprise:** non devi scegliere
> nulla. Il programma di installazione rileva la tua edizione e applica il profilo
> corrispondente. Home mantiene l'essenziale ed Enterprise aggiunge più controlli, ma il
> nucleo DNS/Tor è lo stesso. Funziona allo stesso modo su **Wi-Fi o cavo Ethernet**.
> Dettagli in [EDICIONES-WINDOWS.it.md](EDICIONES-WINDOWS.it.md).

---

## Cosa stai per installare

| Programma | A cosa serve | Obbligatorio? |
|---|---|---|
| **AdGuard Home** | Filtra pubblicità, malware e telemetria per tutto il computer. È il centro della fortezza. | Sì |
| **Tor** | Fa passare le query DNS attraverso tre server crittografati, così il tuo ISP non può vedere quali domini richiedi. | Sì |
| **GoodbyeDPI** | Aiuta a evitare che il tuo ISP blocchi le pagine tramite ispezione del traffico (DPI). | Consigliato |
| **Node.js portatile** | Alimenta la sentinella che rileva i domini sospetti e il generatore di traffico esca. | Consigliato |

**Importante:** questa fortezza protegge le **query DNS** (la «rubrica» di
Internet), non tutta la tua navigazione. Il tuo normale traffico web e video non passa
attraverso Tor. Ciò che ottieni è che il tuo ISP non può vedere quali domini
risolvi, e che pubblicità e malware vengono bloccati prima della connessione.

---

## Prima di iniziare

Ti serve:

- Un PC con **Windows 10 o 11, 64 bit**.
- Un account Windows con permessi di **amministratore**.
- **Connessione a Internet** (per scaricare i programmi).
- Tra **20 e 40 minuti**.
- La password del tuo utente Windows, nel caso Windows la chieda per elevare
  i permessi.

Non installarlo su un computer aziendale controllato dalla tua azienda: le policy
aziendali potrebbero bloccare la modifica del DNS. Inoltre non è compatibile con l'**hotspot
mobile** di Windows (il programma di installazione disabilita `SharedAccess`, il servizio che
lo gestisce). Il tethering USB invece funziona.

---

## Riepilogo in 6 passaggi

1. Scarica questo repository ed estrailo in `C:\fortaleza`.
2. Installa AdGuard Home e crea il tuo utente nella procedura guidata.
3. Estrai Tor in `C:\Tor`.
4. Estrai GoodbyeDPI in `C:\GoodbyeDPI` (consigliato).
5. Fai doppio clic su `INSTALAR.cmd` e attendi.
6. Verifica che tutto sia verde con `COMPROBAR.cmd`.

---

## Passaggio 1 — Scarica il repository (senza installare git)

1. Apri questo indirizzo nel browser:
   <https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Premi il pulsante verde **`Code`** e scegli **`Download ZIP`**.
3. Apri la cartella **Download**. Vedrai un file chiamato
   `adguardhome-tor-dns-fortress-main.zip`.
4. Fai clic con il tasto destro su di esso e scegli **Estrai tutto…**. Su Windows 11 potrebbe trovarsi sotto
   **Mostra altre opzioni**.
5. Nella finestra che appare, cancella il percorso mostrato e digita esattamente:

   ```text
   C:\fortaleza
   ```

6. Premi **Estrai**.
7. Apri `C:\fortaleza` e verifica che all'interno ci siano `INSTALAR.cmd`, `COMPROBAR.cmd` e la
   cartella `scripts`.

> Se dentro `C:\fortaleza` vedi un'altra cartella chiamata
> `adguardhome-tor-dns-fortress-main`, entraci e sposta **tutto il suo contenuto**
> di un livello sopra, in modo che esista `C:\fortaleza\INSTALAR.cmd`. Il programma di installazione richiede
> quel percorso esatto.

Non hai bisogno di un account GitHub né di installare altro per questo passaggio.

---

## Passaggio 2 — Installa AdGuard Home e crea il tuo utente

AdGuard Home è il programma che filtra il DNS. Lo installiamo per primo perché la sua
procedura guidata crea la password del pannello; il programma di installazione della fortezza la riutilizza.

> Se preferisci non scaricarlo manualmente, `INSTALAR.cmd` può anche scaricare o
> aggiornare automaticamente `AdGuardHome.exe` (`v1.0.0`, verificato con SHA-256) in
> `C:\AdGuardHome` e chiederti di eseguire la procedura guidata.

1. Apri <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. Nella sezione **Assets**, scarica il file
   **`AdGuardHome_windows_amd64.zip`** (quello a 64 bit).
3. Apri la cartella Download, fai clic con il tasto destro sullo ZIP e scegli **Estrai tutto…**.
4. Digita questo come destinazione:

   ```text
   C:\AdGuardHome
   ```

5. Premi **Estrai**. Verifica che esista `C:\AdGuardHome\AdGuardHome.exe`.
6. Fai **clic con il tasto destro** su `AdGuardHome.exe` e scegli
   **Esegui come amministratore**.
7. Se appare l'avviso blu **"Windows ha protetto il PC"**, premi
   **Ulteriori informazioni → Esegui comunque**. È normale per i programmi scaricati da GitHub
   senza una firma commerciale.
8. Si aprirà una finestra nera e, dopo qualche secondo, il tuo browser su
   `http://127.0.0.1:3000`. Se non si apre da solo, digita quell'indirizzo nel
   browser.
9. Completa la procedura guidata:
   - Crea un **utente** (per esempio `admin`).
   - Crea una **password** e **annotatela**. Ti servirà altre due volte.
   - Lascia le opzioni predefinite.
   - Se chiede informazioni sulla porta DNS e dice che la 53 è occupata, scegli **5353** e
     continua. Il programma di installazione la sistemerà in seguito.
10. Al termine, vedrai il pannello di AdGuard Home. **Chiudi la finestra nera**
    (quella del programma, non del browser) con `Ctrl+C` o con la `X`. Se chiede
    se interrompere il processo batch, rispondi di sì.
11. Verifica che sia stato creato il file `C:\AdGuardHome\AdGuardHome.yaml`. Se non
    esiste, ripeti la procedura guidata.

> **Non installare ancora AdGuard Home come servizio.** Se ne occupa `INSTALAR.cmd`
> alla fine, una volta pronta la configurazione.

---

## Passaggio 3 — Estrai Tor in `C:\Tor`

1. Apri <https://www.torproject.org/download/tor/>.
2. Nella sezione **Expert Bundle**, scarica la versione per **Windows**. Non
   scaricare Tor Browser: per questa guida serve l'*Expert Bundle*, che
   include `tor.exe`.
3. Estrai lo ZIP.
4. Crea la cartella `C:\Tor` e sposta lì il contenuto, in modo che esista
   esattamente:

   ```text
   C:\Tor\tor.exe
   ```

   Se lo ZIP crea una sottocartella con un nome lungo, entraci e sposta
   **tutto** in `C:\Tor`.

Non è necessario eseguire `tor.exe` manualmente: il programma di installazione lo registra come
servizio e lo avvia.

---

## Passaggio 4 — GoodbyeDPI (consigliato, non obbligatorio)

GoodbyeDPI impedisce ad alcuni operatori di bloccare le pagine tramite DPI. Se la tua connessione
funziona bene e non subisci censure, puoi saltare questo passaggio; DNS e Tor
funzioneranno comunque allo stesso modo, ma la verifica finale mostrerà un `FAILED` al punto 7. È
previsto e non influisce sulla privacy del DNS.

1. Apri <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Scarica il file `.zip` della release (non il codice sorgente).
3. Estrai il contenuto in:

   ```text
   C:\GoodbyeDPI
   ```

4. Verifica che all'interno ci siano `goodbyedpi.exe` e un file chiamato `service_install....cmd`.
5. Alcuni antivirus segnalano GoodbyeDPI o il suo driver `WinDivert` come
   sospetti. È un falso positivo noto per il tipo di tecnica utilizzata. Se
   il tuo antivirus lo blocca, puoi saltare questo passaggio.
6. Se giochi a titoli con anti-cheat (Valorant/Vanguard, Easy Anti-Cheat,
   BattlEye), GoodbyeDPI potrebbe interferire. In quel caso saltalo: DNS e Tor continuano comunque
   a proteggerti.

---

## Passaggio 5 — Esegui il programma di installazione

1. Apri `C:\fortaleza`.
2. Fai **doppio clic** su **`INSTALAR.cmd`**.
3. Se Windows mostra **"Windows ha protetto il PC"**, premi
   **Ulteriori informazioni → Esegui comunque**. Poi apparirà l'avviso di **Controllo dell'account utente**:
   premi **Sì**. Se l'avviso non appare, fai clic con il tasto destro su
   `INSTALAR.cmd` e scegli **Esegui come amministratore**.
4. Si aprirà una finestra blu. Vedrai qualcosa di simile a:

   ```text
   [1/5] Preparing the panel user and password...
   [*] Reading the user created by AdGuard Home...
   Enter the panel password for 'admin':
   ```

5. Digita **la stessa password che hai creato nella procedura guidata di AdGuard Home** e premi
   `Invio`. Te la chiederà due volte per evitare errori di battitura. Mentre digiti non verrà mostrato nulla sullo schermo:
   è normale, è così che vengono protette le password. Se `config\.env`
   esisteva già, non la chiederà di nuovo.
6. Il programma di installazione farà il resto da solo:
   - scarica o aggiorna AdGuard Home (`v1.0.0`, verificato con SHA-256) se mancante o obsoleto;
   - copia il tuo utente nella configurazione protetta (hardened);
   - crea `config\.env` con le tue credenziali;
   - scarica Node portatile se mancante;
   - neutralizza il dirottamento della porta 53;
   - imposta il DNS del computer su `127.0.0.1`;
   - crea le regole firewall anti-leak;
   - registra il watchdog, il failsafe, l'analizzatore e la rotazione verificata (opt-in);
   - garantisce `ControlPort 9051` in Tor per la diagnostica dei bridge;
   - aggiunge le chiavi opt-in 2.1.0 mancanti a `config\.env` senza toccare le tue credenziali;
   - installa e avvia i servizi AdGuard Home e Tor;
   - esegue la verifica finale (28 punti).

7. Al termine, il pannello di AdGuard Home si aprirà nel browser. Accedi con
   l'utente e la password che hai creato.

La prima volta potrebbe richiedere diversi minuti perché AdGuard scarica le
liste di blocco attraverso Tor. È normale che la verifica finale impieghi un po' o che
qualche voce risulti gialla/rossa: attendi due minuti ed esegui `COMPROBAR.cmd`.

### Cosa significa ogni risultato

- **`OK` in verde**: quella voce funziona.
- **`WARNING` in giallo**: un modulo opzionale non è attivo (per esempio, la
  sentinella se non hai installato Node). Il DNS è comunque protetto.
- **`FAILED` in rosso**: quella voce non funziona. Consulta la sezione
  [Se qualcosa non funziona](#se-qualcosa-non-funziona).

---

## Passaggio 6 — Verifica quando vuoi

1. Apri `C:\fortaleza`.
2. Fai doppio clic su **`COMPROBAR.cmd`**.
3. Accetta l'avviso di amministratore.
4. Alla fine vedrai un riepilogo:

   ```text
   ✅ ALL TESTS PASSED (27/27): FORTRESS 100% ACTIVE
   ```

   oppure

   ```text
   ✅ CRITICAL CORE PROTECTED (25/27 services OK, 2 warnings...)
   ```

La seconda frase non è un errore: significa che DNS e Tor funzionano e manca solo un
modulo opzionale.

### Verifiche manuali rapide

Apri il pannello su <http://127.0.0.1:3000>. Sotto **Filtri** dovrebbero apparire le liste
attive. Sotto **Impostazioni → DNS** la modalità dovrebbe essere `parallel` e gli
upstream dovrebbero iniziare con `https://`.

Se vuoi vedere il blocco in azione, apri una console ed esegui:

```powershell
nslookup doubleclick.net 127.0.0.1
```

La risposta dovrebbe essere `0.0.0.0` o un errore di dominio inesistente. Se restituisce un
IP pubblico, le liste non sono ancora state caricate oppure AdGuard non sta usando la
configurazione corretta.

---

## Se qualcosa non funziona

### "Windows ha protetto il PC" o "Windows ha bloccato questa app"

Premi **Ulteriori informazioni → Esegui comunque**. Succede perché i file sono scaricati
da GitHub e non hanno una firma commerciale a pagamento.

### "Impossibile caricare il file … perché l'esecuzione di script è disabilitata"

Non eseguire i file `.ps1` con un doppio clic. Usa sempre `INSTALAR.cmd`,
`COMPROBAR.cmd` o `DESINSTALAR.cmd`: gestiscono i criteri di esecuzione senza
modificare la configurazione di sistema.

### Il programma di installazione dice che manca `C:\AdGuardHome\AdGuardHome.yaml`

Non hai ancora completato la procedura guidata di AdGuard Home. Torna al
[Passaggio 2](#passaggio-2-installa-adguard-home-e-crea-il-tuo-utente), crea l'utente e
chiudi la finestra nera. Poi esegui di nuovo `INSTALAR.cmd`.

### "La porta 53 è in uso" o AdGuard non si avvia

`SharedAccess` (ICS) di Windows riserva la porta 53. `INSTALAR.cmd` lo disabilita, ma se
qualcosa lo riabilita (un aggiornamento, l'hotspot mobile), esegui di nuovo `INSTALAR.cmd`.
È sicuro ripeterlo.

### Sono rimasto senza Internet dopo l'installazione

1. Attendi 30 secondi: i servizi potrebbero essere in fase di avvio.
2. Esegui `COMPROBAR.cmd` e controlla se AdGuard Home e Tor sono verdi.
3. Se continua a non funzionare, apri `C:\fortaleza` ed esegui questo comando in una
   console PowerShell **come amministratore**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

   Questo riporta il DNS su automatico e disabilita le regole anti-leak. È la
   rete di sicurezza: non elimina nulla.

### Il pannello non si apre su `http://127.0.0.1:3000`

Apri una console PowerShell **come amministratore** e controlla il servizio:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Se il servizio non esiste, esegui di nuovo `INSTALAR.cmd`.

### La sentinella mostra un WARNING e il pannello funziona

Molto probabilmente la password salvata in `config\.env` non corrisponde a quella del pannello. Apri
`C:\AdGuardHome\config\.env` con il **Blocco note**, correggi la riga
`ADGUARD_PASSWORD=` e salva. Poi riavvia il computer in modo che il watchdog avvii la
sentinella con la password corretta.

### GoodbyeDPI non si installa o l'antivirus lo blocca

È opzionale. Puoi saltarlo: DNS e Tor continueranno a funzionare. Se la verifica segna
il punto 7 in rosso, è previsto.

### L'hotspot mobile di Windows non funziona più

È una conseguenza nota della disabilitazione di `SharedAccess`. Il tethering USB funziona. Se
hai bisogno dell'hotspot mobile, esegui `DESINSTALAR.cmd` e riabilita il servizio con:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Voglio tornare indietro

1. Apri `C:\fortaleza`.
2. Fai doppio clic su **`DESINSTALAR.cmd`**.
3. Accetta l'avviso di amministratore e conferma.

Annulla le attività pianificate, le regole del firewall, il DNS e le policy del browser. **Non
disinstalla** AdGuard Home, Tor o GoodbyeDPI, e mantiene i tuoi dati e i tuoi log.
Se vuoi eliminare anche quelli, esegui da PowerShell **come amministratore**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## Domande frequenti

### Tutto il mio traffico di navigazione passa attraverso Tor?

No. Tor viene usato per le query DNS e affinché AdGuard scarichi le sue liste di blocco. Il tuo
browser continua a connettersi direttamente ai siti web. Per navigare su Tor ti serve Tor
Browser, che è un altro programma.

### Perché la prima pagina impiega un po' più di tempo?

Ogni query che non è in cache attraversa tre nodi Tor (tra 200 e 800 ms).
In seguito, la cache di AdGuard risponde in 0 ms per i domini frequenti.

### Posso usare il mio telefono o la mia smart TV con questa protezione?

Sì, ma questa guida configura solo il computer su cui viene installata. Per l'intera
rete devi esporre il DNS sull'IP locale e modificare il DHCP del router;
è un passaggio avanzato ed esula da questa guida.

### Cos'è `config\.env` e perché non devo condividerlo?

È il file in cui viene salvata la password del pannello e, se la configuri, la
chiave Gemini. Chiunque lo legga può controllare il tuo DNS. Il programma di installazione rimuove i
permessi generici, ma non caricarlo su GitHub né incollarlo in una chat.

### Quale modalità IA viene installata?

Su una nuova installazione, l'installatore facile usa `AI_MODE=off`: la sentinella applica solo
le regole locali e **non invia alcun dominio su Internet**. Se avevi già un file
`config\.env`, la tua modalità viene mantenuta. Se vuoi l'analisi IA, modifica
`C:\AdGuardHome\config\.env` e scegli `aggregate` (esce solo un hash con salt) oppure
`full` (esce il dominio completo, solo per debug). Poi riavvia il computer: il
watchdog avvia la sentinella da solo all'avvio di Windows.

### Posso aggiornare il repository senza perdere la configurazione?

Sì. Scarica il nuovo ZIP, estrailo in un'altra cartella e copia solo i
file del repository che vuoi aggiornare (`scripts`, `launchers`, `docs`). Non sovrascrivere
`C:\AdGuardHome\AdGuardHome.yaml` né `C:\AdGuardHome\config\.env`: i tuoi dati
e le tue credenziali si trovano lì. Poi esegui di nuovo `INSTALAR.cmd`; mantiene ciò che
esiste già.

---

## File creati dal programma di installazione

| Percorso | Cos'è |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Configurazione protetta (hardened) di AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Credenziali del pannello e modalità della sentinella. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Backup della tua configurazione precedente. |
| `C:\AdGuardHome\watchdog.heartbeat` | Segnale di vita del watchdog. |
| `C:\AdGuardHome\failsafe.log` | Log della rete di sicurezza DNS. |
| `C:\AdGuardHome\logs\` | Log della sentinella e del traffico esca. |

Non eliminare `config\.env` né `AdGuardHome.yaml` se vuoi mantenere
l'installazione.

---

## Livello opzionale: Snort 2.9.x IDS su Windows 11

Se desideri anche il rilevamento passivo delle intrusioni di rete (scansioni Nmap, SSH, RDP, leak DNS/DoT, WPAD, mDNS/LLMNR) con avvisi `ntfy` instradati via Tor:

1. Installa **Npcap** (con *Loopback Support*) e **Snort 2.9.x Win64** in `C:\Snort`.
2. Esegui come amministratore:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Verifica tutto con un clic tramite **`COMPROBAR_SNORT.cmd`**. Per rimuovere solo Snort senza toccare AdGuard/Tor/GoodbyeDPI, esegui `revert_snort.ps1` (vedi [SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.it.md)).

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
