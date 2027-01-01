# 🟢 Installazione Super Semplice (Per Principianti — 3 Clic)

[English](INSTALACION-FACIL.en.md) · [Español](INSTALACION-FACIL.md) · [Français](INSTALACION-FACIL.fr.md) · [Deutsch](INSTALACION-FACIL.de.md) · [Português](INSTALACION-FACIL.pt.md) · [Italiano](INSTALACION-FACIL.it.md) · [Polski](INSTALACION-FACIL.pl.md) · [Русский](INSTALACION-FACIL.ru.md) · [中文](INSTALACION-FACIL.zh.md) · [العربية](INSTALACION-FACIL.ar.md) · [Ελληνικά](INSTALACION-FACIL.el.md) · [Svenska](INSTALACION-FACIL.sv.md)

Questa guida è pensata per chi **non ha mai usato GitHub, PowerShell né Tor**.
Non serve scrivere nemmeno un comando né saper programmare: basta **scaricare, estrarre e fare doppio clic**.

> [!TIP]
> **Riepilogo ultrarapido in 3 clic (v3.0.0):**
> 1. Scarica `fortress-v3.0.0.zip` da [Releases](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) (oppure premi il pulsante verde **`Code` → `Download ZIP`**).
> 2. Fai clic con il tasto destro sul file ZIP → **`Estrai tutto...`** → **`Estrai`**.
> 3. Apri la cartella e fai **doppio clic su `INSTALAR-TODO.cmd`** → premi **`Sì`** nell'avviso di Windows e attendi il completamento.
>
> **Come verificare?** Doppio clic su `COMPROBAR.cmd` (deve mostrare `29/29 OK`).  
> **Come rimuovere tutto se non ti convince?** Doppio clic su `DESINSTALAR.cmd` e Windows torna esattamente come prima.

> **Domande frequenti rapide per principianti:**
> - **Rallenterà Internet, YouTube o i giochi?** No. La tua navigazione e i video NON passano attraverso Tor; solo le query DNS (che inoltre vengono salvate nella cache in RAM a **0 ms**).
> - **È normale che Windows mostri l'avviso blu "PC protetto da Windows"?** Sì, succede con qualsiasi progetto gratuito su GitHub privo di firma commerciale a pagamento. Fai clic su **Ulteriori informazioni → Esegui comunque**. Tutti i programmi scaricati vengono verificati automaticamente tramite impronta crittografica **SHA-256**.
> - **Devo installare Snort o l'IA avanzata Fortress XDR?** No, sono **100 % opzionali**. Alla fine l'installer chiede se desideri Snort; premi `N` se vuoi solo la protezione DNS di base.

> Scaricare sempre i file da questo repository ufficiale o da
> pagine ufficiali di AdGuard, Tor e GoodbyeDPI elencate di seguito. Non usare
> copie di terzi.

> Se si sa già come gestire Windows, utilizzare la sezione tecnica di
> [Readme](../README.it.md). Quella guida fa la stessa cosa, ma spiegando ogni clic.

> **Windows Home, Pro, Istruzione o Enterprise:** non hai niente da scegliere. The
> installer rileva la modifica e applica un profilo appropriato. Home soggiorni
> e Enterprise aggiunge più controlli ma il core DNS / Tor è
> lo stesso. Funziona anche tramite cavo Ethernet **Wi-Fi o**. Dettagli
> [EDICIONES-WINDOWS.md](EDICIONES-WINDOWS.it.md).

---

## Cosa installerai

| Ordine del giorno | A che serve? | Obbligatorio? |
|---|---|---|
| **AdGuard Home** | Filtri pubblicitari, malware e telemetria da tutto il computer. E' il centro della fortezza. | Sì. |
| **Torta** | Rende le query DNS escono con tre server crittografati, quindi il tuo operatore non vede per quali domini stai applicando. | Sì. |
| **GoodbyeDPI** | Aiuta il tuo operatore a non bloccare le pagine di controllo del traffico (DPI). | Consigliato |
| **Node.js portatile** | Si alimenta la sentinella che rileva domini sospetti e il generatore di traffico duetto. | Consigliato |

**Importante:** questa fortezza protegge le consultazioni DNS  (il "
), e non tutta la tua navigazione. Il tuo regolare traffico web e
I video non passano attraverso Tor. Ciò che si ottiene è il vostro operatore non vede cosa
i domini risolvono e che la pubblicità e il malware sono bloccati prima
connettersi.

---

## Prima di iniziare

Hai bisogno di:

- Un PC con **Windows 10 o 11 64-bit**.
- Un account Windows con il permesso dell'amministratore .
- **Connessione Internet** (per scaricare programmi).
- Tra **20 e 40 minuti**.
- La password dell'utente di Windows, se Windows lo desidera caricando
permessi.

Non metterlo in una squadra di lavoro controllata dalla tua azienda: politiche politiche
corporate può bloccare il cambiamento DNS. Non è compatibile con
**punto di accesso mobile** Windows (l'installatore disattiva `SharedAccess`,
). La mappatura USB funziona.

---

## Installazione a passo (consigliato)

1. Scarica questo repository e liberalo da qualsiasi punto (ad esempio)
`C:\fortaleza`).
2. Fare doppio clic su **`INSTALAR-TODO.cmd`**.
3. Accetti l'avviso di Windows.
4. Aspetta. Alla fine, `C:\AdGuardHome\PANEL-CREDENCIALES.txt` sarà aperto per vedere il
password utente e pannello.

`INSTALAR-TODO.cmd` scaricare solo da pagine ufficiali:

| Ordine del giorno | Cosa fa l'installatore |
|---|---|
| AdGuard Home | Scarica, decomprime e crea il tuo utente senza aprire il tuo browser |
| Torta | Scaricare e lasciare l'esperto Bundle a `C:\Tor` |
| GoodbyeDPI | Scaricare e lasciare a `C:\GoodbyeDPI` (consigliato) |
| Node.js portatile | Installarli all'interno di `C:\AdGuardHome` (opzionale) |

Quindi applicare la fortezza, installare i servizi e controllare il risultato.
Alla fine chiedere se si desidera **Snort** (opzionale). Se dici di no, non lo so.
Installa qualcosa su Snort.

La password del pannello rimane a `C:\AdGuardHome\PANEL-CREDENCIALES.txt` e
`config\.env`. **non è scritto nei registri di installazione.** Nessun bisogno
utilizzando `C:\fortaleza`: L'installatore funziona da qualsiasi cartella.

## 6 step manuale di revisione (avanzato)

1. Scaricare questo repository e decomprimerlo in `C:\fortaleza`.
2. Installare AdGuard Home e creare l'utente nella procedura guidata.
3. Uncompress Tor a `C:\Tor`.
4. Uncompress GoodbyeDPI a `C:\GoodbyeDPI` (consigliato).
5. Fare doppio clic su `INSTALAR.cmd` e attendere.
6. Controlla che sia tutto verde con `COMPROBAR.cmd`.

---

## Passo 1 - Scarica il repository (senza git)

1. Apri questo indirizzo al tuo browser:
<https://github.com/jpscalero/adguardhome-tor-dns-fortress>
2. Premere il tasto verde **`Code`**e selezionare**`Download ZIP`**.
3. Apri la cartella **Carica**. Vedere un file chiamato
`adguardhome-tor-dns-fortress-main.zip`.
4. Fare clic con il pulsante destro del mouse e scegliere **Per estrarre tutto...**. Su Windows 11 può
essere all'interno **Mostra altre opzioni**.
5. Nella finestra che appare, cancella il percorso che mette e scrive esattamente:

   ```text
   C:\fortaleza
   ```

6. Premere **Extract**.
7. Aprire `C:\fortaleza` e controllare che all'interno siano `INSTALAR.cmd`,
`COMPROBAR.cmd` e la cartella `scripts`.

> Se all'interno `C:\fortaleza` si vede un'altra cartella chiamata
> `adguardhome-tor-dns-fortress-main`, entrare in esso e muoversi *
> contenuto * * un livello superiore, in modo che `C:\fortaleza\INSTALAR.cmd` esiste.
> L'installatore ha bisogno di quel percorso esatto.

Nessun account GitHub o installare altro per questo passaggio.

---

## Passo 2 - Installare AdGuard Home e creare l'utente

AdGuard Home è il programma che filtra DNS. Li mettiamo prima perché loro
Wizard crea la password del pannello L'installatore del forte
Riuso.

> Se si preferisce non scaricare a mano, `INSTALAR.cmd` può anche scaricare o
> aggiornare `AdGuardHome.exe` (`v1.0.2`, controllato da SHA-256) automaticamente
> a `C:\AdGuardHome` e farti sapere come aprire il tuo assistente.

1. Apri <https://github.com/AdguardTeam/AdGuardHome/releases/latest>.
2. Nella sezione **Assets**, scarica il file
**`AdGuardHome_windows_amd64.zip`** (64 bit).
3. Aprire la cartella di download, fare clic con il pulsante destro del mouse su ZIP e selezionare
**Estrarre tutto...**.
4. Scrive come destinazione:

   ```text
   C:\AdGuardHome
   ```

5. Premere **Extract**. Controlla che sia vero.
`C:\AdGuardHome\AdGuardHome.exe`.
6. Fare **fare clic destro** in `AdGuardHome.exe` e scegliere
**Eseguire come manager**.
7. Se l'avviso blu **appare "Windows protetto il PC"**, premere
**Maggiori informazioni → Eseguire comunque**. E' normale con i programmi.
Scarico da GitHub senza firma commerciale.
8. Una finestra nera si aprirà e, entro pochi secondi, il tuo browser sarà
`http://127.0.0.1:3000`. Se non si apre, scrivi quell'indirizzo al
browser.
9. Completa un assistente:
   - Crea un utente  (ad es. `admin`).
   - Creare una password  e **registrarsi per**. Ti servira' il doppio di lei.
   - Lasciare le opzioni che vengono per impostazione predefinita.
   - Se chiedi della porta DNS e dici 53's occupato, scegli
**5353** e continua. L'installatore li risolve più tardi.
10. Alla fine, vedrai il pannello AdGuard Home. **Chiudi la finestra nera**
(programma, ma non browser) con `Ctrl+C` o con `X`. Si'.
Chiedi se vuoi finire il lavoro per lotto, di sì.
11. Controllare che il file sia stato creato
`C:\AdGuardHome\AdGuardHome.yaml`. Se non esiste, ripeti il suo assistente.

> **Non installare attualmente AdGuard Home come servizio. Ecco cosa sta combinando**.
> `INSTALAR.cmd` alla fine, quando la configurazione è pronta.

---

## Passo 3 - Uncompress Tor a `C:\Tor`

1. Apri <https://www.torproject.org/download/tor/>.
2. Nella sezione **Expert Bundy**, scarica la versione**Windows**. No.
Scarica il Browser Tor: per questa guida è necessario il *Expert Bundle*, che
include `tor.exe`.
3. Sblocca lo ZIP.
4. Creare la cartella `C:\Tor` e spostare il contenuto lì in modo che esistano
esattamente:

   ```text
   C:\Tor\tor.exe
   ```

Se lo ZIP crea una sottocartella con un nome lungo, entra e sposta
**tutti** a `C:\Tor`.

Non c'è bisogno di eseguire `tor.exe` a mano: L'installatore registra come
Servizio e strappalo.

---

## Passo 4 - GoodbyeDPI (consigliato, non richiesto)

GoodbyeDPI impedisce ad alcuni operatori di bloccare le pagine DPI. Se la connessione
Funziona bene e non essere censurati, si può perdere questo passaggio. DNS e Tor
Essi funzioneranno lo stesso, ma il controllo finale visualizzerà uno `FAILED` alla Sezione 7.
È previsto e non influisce sulla privacy DNS.

1. Apri <https://github.com/ValdikSS/GoodbyeDPI/releases/latest>.
2. Scarica il file `.zip` dal rilascio (non il codice sorgente).
3. Disattivare il contenuto in:

   ```text
   C:\GoodbyeDPI
   ```

4. Controllare che all'interno siano `goodbyedpi.exe` e un file chiamato
`service_install....cmd`.
5. Alcuni antivirus segnano GoodbyeDPI o il suo driver `WinDivert` come sospettato.
E' un falso positivo conosciuto per il suo tipo di tecnica. Se il tuo antivirus
Lo blocca, puoi omettere questo passo.
6. Se si gioca anti-riscaldamento (Valore / Vanguard, Facile AntiCheat,
BattlEye), GoodbyeDPI può interferire. E' cosi' che pensi: DNS e Tor
Continua a proteggerti.

---

## Passo 5 - Eseguire il programma di installazione

1. Apri `C:\fortaleza`.
2. Do **doppio clic**in**`INSTALAR.cmd`**.
3. Se Windows mostra **"Windows protetto il PC"**, premere
**Maggiori informazioni → Eseguire comunque**. L'avviso apparirà dopo
**Controllo account utente**: premere**Si**. Se l'avviso non appare,
fare clic con il pulsante destro del mouse su `INSTALAR.cmd` e selezionare **per eseguire come manager**.
4. Una finestra blu si aprirà. Si tratta di qualcosa:

   ```text
   [1/5] Preparando el usuario y la contrasena del panel...
   [*] Leyendo el usuario creado por AdGuard Home...
   Escribe la contrasena del panel para 'admin':
   ```

5. Scrivi * * * la stessa password che hai creato all'assistente di AdGuard
Home * * e premere `Enter`. Dovrà chiedere due volte per evitare errori. mentre
scrivere e non avrai nulla sullo schermo: Ecco come proteggerli.
password. Se `config\.env` esistesse già, non chiederà mai più.
6. L'installatore farà solo il resto:
   - per scaricare o aggiornare AdGuard Home (`v1.0.2`, controllato da SHA-256) se mancante o attualmente obsoleto;
   - copia l'utente alla configurazione blindata;
   - creare `config\.env` con le tue credenziali
   - Scarica Node portatile se manca
   - neutralizza il dirottamento del porto 53
   - Configurare il DNS dell'apparecchiatura a `127.0.0.1`
   - crea regole firewall anti-escape;
   - registrare il cane da guardia, Failsecure, Analyzer e rotazione verificata (opt-in);
   - sicuro `ControlPort 9051` a Tor per diagnosi di ponte
   - aggiunge i tasti opt-in 2.1.0 mancanti a `config\.env` senza toccare le credenziali.
   - installare e avviare i servizi di AdGuard Home e Tor.
   - eseguire il controllo finale (28 punti).

7. Alla fine, il pannello AdGuard Home sarà aperto nel browser. Inserisci con
L'utente e la password che hai creato.

La prima volta può richiedere diversi minuti perché AdGuard scarica le liste
Per bloccare Tor. E' normale che l'ultimo assegno sia in ritardo o che
qualche punto va in giallo / rosso: Attendere due minuti e correre
`COMPROBAR.cmd`.

### Che cosa significa ogni risultato

- **`OK` Green**: Questo punto funziona.
- **`AVISO` in** giallo: un modulo opzionale non è attivo (ad esempio,
sentinel se non hai installato Node). Il DNS rimane protetto.
- **`FAILED` in** rosso: E' un brutto punto. Guarda la sezione.
[Se qualcosa non funziona](#se-qualcosa-non-va).

---

## Passo 6 - Controllare ogni volta che vuoi

1. Apri `C:\fortaleza`.
2. Fare doppio clic su **`COMPROBAR.cmd`**.
3. Accetta l'avviso di un amministratore.
4. Alla fine avrai una panoramica:

   ```text
   ✅ TODAS LAS PRUEBAS SUPERADAS (27/27): FORTALEZA 100% ACTIVA
   ```

o

   ```text
   ✅ NÚCLEO CRÍTICO PROTEGIDO (25/27 servicios OK, 2 avisos...)
   ```

La seconda frase non è un errore: significa che DNS e Tor funzionano e che
Solo un modulo opzionale.

### Controllo manuale rapido

Aprire il pannello a <http://127.0.0.1:3000>. I filtri  dovrebbero apparire al
Liste attive. Nella configurazione **→ DNS** la modalità dovrebbe essere `parallel` e
upstream dovrebbe iniziare con `https://`.

Se vuoi vedere il blocco in azione, apri una console ed esegui:

```powershell
nslookup doubleclick.net 127.0.0.1
```

La risposta dovrebbe essere `0.0.0.0` o un errore di dominio non esistente. Se torni
Un IP pubblico, le liste devono ancora essere caricate o AdGuard non sta usando
Esatto.

---

## Se qualcosa non va

### "Windows ha protetto il PC" o "Windows ha bloccato questa app"

Premere **Maggiori informazioni → Eseguire comunque**. Succede perché
i file sono scaricati da GitHub e non hanno alcun segno commerciale di pagamento.

### "Impossibile caricare il file... perché l'esecuzione degli script è disabilitata"

Non eseguire `.ps1` facendo doppio clic. Usa sempre `INSTALAR.cmd`,
`COMPROBAR.cmd` o `DESINSTALAR.cmd`: loro condurre la politica di
eseguire senza modificare la configurazione del sistema.

### L'installatore dice che manca `C:\AdGuardHome\AdGuardHome.yaml`

Non hai ancora completato l'assistente di AdGuard Home. Torna indietro a
[step 2](#passo-2---installare-adguard-home-e-creare-lutente), creare utente e
Chiudi la finestra nera. Ha poi ripetuto `INSTALAR.cmd`.

### "porta 53's occupato" o AdGuard non inizia

Windows `SharedAccess` (ICS) si riserva la porta 53. `INSTALAR.cmd`
ma se qualcosa reagisce (un aggiornamento, un punto di accesso)
mobile), re-run `INSTALAR.cmd`. E' sicuro dirlo di nuovo.

### Ho esaurito internet dopo l'installazione

1. Attendere 30 secondi: I servizi possono iniziare.
2. Eseguire `COMPROBAR.cmd` e vedere se AdGuard Home e Tor sono verdi.
3. Se manca ancora, aprire `C:\fortaleza` ed eseguire questo comando in un
Console PowerShell **come manager**:

   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\failsafe-dns.ps1 -Restore
   ```

Questo restituisce il DNS in automatico e disattiva le regole anti-escape. Questo è il
Rete di sicurezza: Non cancellare niente.

### Il pannello non si apre a `http://127.0.0.1:3000`

Aprire una console PowerShell **come manager** e controllare il servizio:

```powershell
Get-Service AdGuardHome
Start-Service AdGuardHome
```

Se non esiste un servizio, eseguire di nuovo `INSTALAR.cmd`.

### Il sentinel esce a AVISO e il pannello funziona

Molto probabilmente la password salvata a `config\.env` non corrisponde
Il pannello. Aprire `C:\AdGuardHome\config\.env` con blocco note ,
fissa e mantiene la linea `ADGUARD_PASSWORD=`. Quindi ripristinare l'apparecchiatura per
Che il cane da guardia inizia il sentinel con la password giusta.

### GoodbyeDPI non è installato o l'antivirus lo blocca

E' facoltativo. Potete ometterlo: DNS e Tor continueranno a lavorare. Se
punto di spunta 7 in rosso, previsto.

### Il punto di accesso mobile di Windows non funziona più

E' un risultato noto per aver disabilitato `SharedAccess`. La mappa USB
Bene. Se hai bisogno di un punto di accesso mobile, esegui
`DESINSTALAR.cmd` e riattivare il servizio con:

```powershell
Set-Service SharedAccess -StartupType Manual
Start-Service SharedAccess
```

### Voglio tornare.

1. Apri `C:\fortaleza`.
2. Fare doppio clic su **`DESINSTALAR.cmd`**.
3. Accetti l'avviso di un amministratore e confermi.

Annulla attività, regole firewall, DNS e politiche
browser. **Non disinstallare** AdGuard Home Tor ni GoodbyeDPI e preservare il
dati e registrazioni. Se si desidera cancellare anche loro, eseguire da PowerShell **come direttore**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\fortaleza\scripts\uninstall_fortress.ps1 -RemoveData
```

---

## FAQ

### Questo fa passare tutta la mia navigazione attraverso Tor?

No. Tor viene utilizzato per DNS e per AdGuard per scaricare le loro liste
dal blocco. Il browser continua a connettersi direttamente ai siti web. A
navigazione Tor hai bisogno di Tor Browser, questo è un altro programma.

### Perché la prima pagina ci vuole un po' di più?

Ogni ufficio che non è cache attraversa tre salti Tor (tra 200 e 800)
). Quindi la cache di AdGuard ha risposto con 0 altri domini
comune.

### Posso usare la TV mobile o Smart con questa protezione?

Si', ma questa guida crea solo l'attrezzatura che e' stata creata. Per l'intera rete
Il DNS dovrebbe essere aperto all'IP locale e il DHCP del router dovrebbe essere modificato. E' un passo.
avanzato e rimane fuori da questa guida.

### Cos'è `config\.env` e perché non dovrei condividerlo?

Questo è il file in cui si salva la password dal pannello e, se si imposta,
La chiave di Gemini. Chiunque lo legga può controllare il vostro DNS. L'installatore
Prenda i permessi generici, ma non li metta a GitHub e li colpisca in una chat.

### Che modo di IA è messo in atto?

In una nuova installazione, l'installatore facile utilizza `AI_MODE=off`: il sentimento
applica solo le regole locali e **non invia alcun dominio su Internet**. Esatto.
Avevi una `config\.env`, la tua strada rimane. Se hai un'analisi IA, modifica
`C:\AdGuardHome\config\.env` e selezionare `aggregate` (solo un hash sale esce) o
`full` (dominio completo solo per la purificazione). Quindi ripristinare l'apparecchiatura:
Il watchdog inizia il sentinel solo avviando Windows.

### Posso aggiornare il repository senza perdere la configurazione?

Si'. Scarica il nuovo ZIP, scompiglialo in un'altra cartella e copia solo il
File di repository che si desidera aggiornare (`scripts`, `launchers`,
`docs`). Non copiare su `C:\AdGuardHome\AdGuardHome.yaml` o
`C:\AdGuardHome\config\.env`: Sono le tue informazioni e le tue credenziali. Più tardi.
Riforme `INSTALAR.cmd` conserva ancora ciò che esiste già.

---

## File che creano l'installatore

| Itinerario | Cos'e'? |
|---|---|
| `C:\AdGuardHome\AdGuardHome.yaml` | Configurazione armata AdGuard Home. |
| `C:\AdGuardHome\config\.env` | Credenziali e modalità Sentinel. |
| `C:\AdGuardHome\AdGuardHome.yaml.bak-...` | Eseguire il backup della configurazione precedente. |
| `C:\AdGuardHome\watchdog.heartbeat` | Il segno della vita del cane da guardia. |
| `C:\AdGuardHome\failsafe.log` | Registrazione DNS Security Network. |
| `C:\AdGuardHome\logs\` | I registri di sentinella e decoy. |

Non eliminare `config\.env` e `AdGuardHome.yaml` se si desidera preservare il
installazione.

---

## Tappo opzionale: Snort 2.9.x ids a Windows 11

Se si desidera anche il monitoraggio passivo della rete (Nmap scans, SSH, RDP, DNS / DoT, WPAD, mDNS / LLMNR) con gli avvisi `ntfy` di Tor:

1. Installare **Npcap** (con *Loopback Support*) e **Snort 2.9.x Win64** a `C:\Snort`.
2. È amministratore:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1
   ```

3. Controlla tutto con doppio clic **`COMPROBAR_SNORT.cmd`**. Per rimuovere solo Snort senza toccare AdGuard / Tor / GoodbyeDPI, eseguire `revert_snort.ps1` ([SNORT_WINDOWS_INTEGRATION.md](../SNORT_WINDOWS_INTEGRATION.it.md)).
