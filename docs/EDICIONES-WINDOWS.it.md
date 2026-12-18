# Compatibilità di editing di Windows e Ethernet

[English](EDICIONES-WINDOWS.en.md) · [Español](EDICIONES-WINDOWS.md) · [Français](EDICIONES-WINDOWS.fr.md) · [Deutsch](EDICIONES-WINDOWS.de.md) · [Português](EDICIONES-WINDOWS.pt.md) · [Italiano](EDICIONES-WINDOWS.it.md) · [Polski](EDICIONES-WINDOWS.pl.md) · [Русский](EDICIONES-WINDOWS.ru.md) · [中文](EDICIONES-WINDOWS.zh.md) · [العربية](EDICIONES-WINDOWS.ar.md) · [Ελληνικά](EDICIONES-WINDOWS.el.md) · [Svenska](EDICIONES-WINDOWS.sv.md)

Questo documento spiega quali moduli della fortezza sono attivati in * Windows Home,
Pro, Istruzione e Impresa
Il computer è collegato dal cavo **Ethernet** invece di WiFi.

> **Riepilogo:** il DNS / Tor / firewall / guasto / orologio nucleo del cane è identico a tutti
> edizioni. Quali cambiamenti è la presa nativa di Windows che può essere
> aggiungere sopra. Home rimane nel profilo di base Pro, Education e Enterprise
> aggiungere moduli di audit e controllo, mai automatici
> applicazioni.

---

## 1. Come rilevare un problema

L'installatore legge il problema effettivo del registro di Windows e calcola un profilo:

```powershell
# Ver el perfil sin cambiar nada
powershell -ExecutionPolicy Bypass -File scripts\windows-edition.ps1
```

Il rilevamento utilizza:

- `HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\EditionID`
- `ProductName`, `DisplayVersion`, `CurrentBuildNumber` e `UBR`
- `[Environment]::Is64BitOperatingSystem`

Pubblicazioni segnalate:

| Edizione di Windows | Modifica regolare | Profilo | Tiro |
|---|---|---|---|
| Home / Core / Lingua singola | `Core`, `CoreN`, `CoreSingleLanguage`, `CoreCountrySpecific` | Home | 1 |
| Pro | `Professional`, `ProfessionalN` | Pro | 2 |
| Pro per le stazioni di lavoro | `ProfessionalWorkstation` | Pro | 2 |
| Pro Educazione | `ProfessionalEducation` | Pro | 2 |
| Istruzione | `Education`, `EducationN` | Istruzione | 3 |
| Imprese | `Enterprise`, `EnterpriseN` | Imprese | 4 |
| Enterprise LTSC | `EnterpriseS`, `EnterpriseSN` | Imprese | 4 |
| IoT Enterprise | `IoTEnterprise`, `IoTEnterpriseS` | Imprese | 4 |
| Server Windows | `ServerStandard`, `ServerDatacenter`, ecc. | Imprese | 4 (non ufficialmente supportato) |
| Edizione sconosciuta | — | Casa (minimo) | 1 |

`Windows 10` e `Windows 11` si distinguono per una costruzione (`22000` o più
Finestre 11). La versione (`22H2`, `23H2`, `24H2`, `26H2`...) è mostrata ma non lo fa
cambiare il profilo: Ciò che comanda è la modifica e le capacità effettive del sistema.

### Costruire un profilo

Un profilo concreto può essere richiesto per testare o per un'installazione controllata:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -EditionProfile Home
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise
```

Forzar **non inventa le capacità**: se una casa di Windows è costretta a Enterprise,
moduli che Home non supporta sono ancora omessi. Il profilo forzato decide solo
quali moduli disponibili sono destinati.

Inoltre, un profilo **richiesto non va mai oltre il vero problema**: efficace `Tier`
tagli al livello rilevato e il profilo appare come' Enterprise (forzato,
limitato a avanzato) '. E' cosi' che ogni computer blocca i suoi profili.
sono stati sostituiti da:

| Edizione reale | Profili che puoi eseguire | Profili che sono tagliati |
|---|---|---|
| Home | Home (Basic) | Pro, Istruzione e Impresa |
| Pro | Casa e Pro (fino a avanzato) | Istruzione e impresa |
| Istruzione | Home, Pro e Istruzione (fino all'Istruzione) | Imprese |
| Imprese | Tutti (fino alla Compagnia) | — |

Controllare senza cambiare nulla:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Enterprise -DryRun
```

Su un computer Home, Pro o Education l'output visualizzerà 'EnterpriseReport: No.
disponibile in questo numero di Windows ` y ` Tier 'tagliato in cima
profilo.

---

## 2. Matrice del modulo

La leggenda: ✅ viene applicato o controllato; - E' stato omesso.

| Modulo | Home | Pro | Istruzione | Imprese | Che sta facendo? |
|---|:---:|:---:|:---:|:---:|---|
| **DNS / Tor** | ✅ | ✅ | ✅ | ✅ | AdGuard Home, Tor SOCKS5, DoH, DNSPort `.onion`, filtri, cache, firewall anti-escape, Failsafe, cane da orologio, browser DoH e `.env` ACL. |
| **Registrazione Firewall** | — | ✅ | ✅ | ✅ | Attiva la registrazione di pacchetti bloccati nei profili Domain / Private / Public. |
| Registrazione **client DNS** | — | ✅ | ✅ | ✅ | Attiva il canale `Microsoft-Windows-DNS-Client/Operational` per la diagnosi. |
| **Difendi l'audit** | — | ✅ | ✅ | ✅ | ASR, Network Protection e Controlled Folder Access in modalità di audit ****, senza bloccare le applicazioni. |
| **App Control / WDAC** | — | ✅ | ✅ | ✅ | Controllare le politiche `.cip` attive Non cambiarle. |
| **BitLocker** | — | ✅ | ✅ | ✅ | Controllare lo stato cifrario non attiva BitLocker o generare chiavi. |
| **Hyper-V / Sandbox** | — | ✅ | ✅ | ✅ | Controllare se le caratteristiche sono disponibili Non li mettere su. |
| **AppLocker** | — | — | ✅ | ✅ | Controllare il servizio e le politiche non blocca le applicazioni. |
| **Guardia creativa** | — | — | ✅ | ✅ | VBS / Guardia di Creta controlla che non cambia il suo inizio. |
| Protezione dell'applicazione **** | — | — | ✅ | ✅ | Controlla se la funzione è installata Non accenderla. |
| **Enterprise report** | — | — | — | ✅ | Genera `edition-hardening.report.json` con tutti gli stati e l'audit. |

### Perché Home non porta i moduli di Pro

Non è una limitazione artificiale: Windows Home non include l'editor di direttiva
locale (`gpedit.msc`), AppLocker, Guardia Creativa, BitLocker completo, Hyper-V
O Windows Sandbox. Né accetta le regole di difesa dell'ASR con lo stesso
coprire che Pro / Enterprise. Il nucleo della fortezza non dipende da nulla
Questo, così Home funziona perfettamente con il profilo di base.

### Perché Pro non ha un AppLocker e una Guardia di Creta

Microsoft Reserve AppLocker e Creative Guard per **Education e Enterprise**.
Pro ha le regole di controllo dell'app / WDAC, BitLocker, Hyper-V, Sandbox e ASR / NP / CFA
Per questo il suo profilo e' "avanzato", non "compagnia".

L'accesso alla cartella controllata esiste anche a casa ma il modulo di audit
attivato da Pro per evitare di cambiare il profilo di base di Home. Non attivato
modalità di blocco in nessun problema.

### Che cosa realmente si applica

- **Firewall Record**: cambia `LogBlocked` e la dimensione massima del registro. Si
salvare il valore di cui sopra per `-Undo`.
- Registrazione **DNS Client**: attiva un canale di eventi. Sta tenendo il suo posto se era
per `-Undo`.
- **Difendi l'audit**: Se Defender è attivo, aggiungere regole ASR a
`AuditMode`, Protezione della rete attivata in modalità Audit (`2`) e controllata
Accesso alla cartella in modalità Audit (`2`). **No** non mette nulla in blocco.
- * * AppLocker, App Control / WDAC, Creative Guard, BitLocker, Hyper-V, Sandbox e
* *: Sto solo leggendo. E' stato segnalato e il suo stato e' invariato.
- **Enterprise report**: JSON con profilo, moduli applicati, moduli
e avvertimenti.

---

## 3. Cosa cambia ad ogni problema

### Windows Home - Profilo di base

- Nucleo completo: DNS locale, Tor, DoH, `.onion`, filtri, firewall, guasto,
watch dog, browser DoH e credenziali ACL.
- Nessun modulo di controllo di Windows.
- Questo è il miglior profilo per le attrezzature domestiche: meno area di cambiamento e
le stesse garanzie DNS.

### Windows Pro - Profilo Avanzato

- Tutta la storia della casa.
- Firewall e registrazione client DNS per diagnosticare blocchi.
- Controllo di difesa sbloccato (ASR / NP / CFA).
- Control App / WDAC, BitLocker e Hyper-V / Sandbox controlli.

### Windows Education - Profilo dell'istruzione

- Tutta la storia della Pro.
- Controlli di AppLocker, Creative Guard e Application Guard.
- Utile nelle squadre educative dove esistono già le politiche di esecuzione.

### Windows Enterprise - Profilo aziendale

- Tutta la storia dell'educazione.
- Rapporto consolidato `edition-hardening.report.json`.
- Mostra lo stato di audit avanzato e tutte le funzionalità.
- Non attivare AppLocker / WDAC / Guardia Creativa automaticamente: con una società che
le politiche devono essere implementate con Intune / GPO e testate prima.

### Edizioni speciali

- **Pro per le stazioni di lavoro**: le stesse abilità di Pro per la fortezza.
- **Pro Education**: E' trattato come Pro. AppLocker / Creative Guard manca
garantito.
- **Enterprise LTSC / IoT Enterprise**: Profilo aziendale alcune caratteristiche
Opzionale (Application Guard, Store) non può essere installato. La relazione
Riforme come `no encontrado`.
- **Windows Server**: è stato rilevato come Enterprise, ma il progetto è stato pensato
per Windows 10 / 11 desktop. GoodbyeDPI e i suoi moduli non sono garantiti
scrivania.

---

## 4. Come viene applicato e invertito

L'installatore chiama automaticamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Edition Auto
```

Per vedere cosa farei senza cambiare nulla:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -DryRun
```

Se si preferisce installare solo il nucleo e non toccare l'indurimento nativo, utilizzare
`install_fortress.ps1 -SkipEditionHardening`. L'installatore facile non è
difetto: A casa non ci sono moduli aggiuntivi e a Pro / Enterprise sono applicati a
Audit.

Per invertire le sfide a firewall, client DNS e difendere:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\apply-edition-hardening.ps1 -Undo
```

Lo stato originale viene salvato a:

```text
C:\AdGuardHome\edition-hardening.state.json
```

Il rapporto leggibile dalla macchina viene salvato a:

```text
C:\AdGuardHome\edition-hardening.report.json
```

`DESINSTALAR.cmd` gestisce anche lo `-Undo` automaticamente. Se qualche cambiamento non cambia
Può essere invertito, conserva il file di stato per riprovare e avverte.

---

## 5. Tutto funziona per Ethernet?

 **Si'.** Il nucleo della fortezza funziona anche con cavo Ethernet come con
WiFi. Nessuna funzione dipende dall'adattatore wireless:

| Componenti | Unità Ethernet |
|---|---|
| AdGuard Home | Ascolta `127.0.0.1:53` e `::1:53` Non dipende dall'interfaccia fisica. |
| Torta SOCKS5 | Ascoltare il traffico `127.0.0.1:9050` passa attraverso una connessione attiva, sia esso Ethernet o WiFi. |
| Torta DNSPort | Ascolta `127.0.0.1:5350` Solves `.onion` senza dipendere dall'interfaccia. |
| Firewall anti-escape | Blocca le porte in uscita 53 / UDP, 53 / TCP, 853 / TCP e 5353 / UDP. applicare a tutte le interfacce. |
| Failsafe | Configurare adattatori fisici attivi tra cui Ethernet. |
| Watchdog | Includere `Ethernet` nella sincronizzazione IP locale se il servizio LAN è attivato. |
| GoodbyeDPI | Funziona a livello WinDivert. non distingue Ethernet dal WiFi. |
| browser DoH | E' una direttiva del browser. Non dipende dalla rete. |

### Come configurare l'installatore Ethernet

1. Chiamato con `Get-NetAdapter` con lo stato `Up`.
2. Esclude quelli che sembrano virtuali / Hyper-V.
3. Esso mette `127.0.0.1` come DNS IPv4 in ogni adattatore fisico attivo.
4. Purge DNS cache.
5. Failsafe controlla ogni due minuti e rimette `127.0.0.1` se DHCP o
Una VPN è stata trasformata.

Controllo manuale:

```powershell
Get-NetAdapter | Format-Table Name, Status, InterfaceDescription
Get-DnsClientServerAddress -AddressFamily IPv4 |
  Where-Object { $_.ServerAddresses } |
  Format-Table InterfaceAlias, ServerAddresses
Resolve-DnsName github.com -Server 127.0.0.1
Test-NetConnection 127.0.0.1 -Port 9050
```

Se l'adattatore Ethernet appare con `127.0.0.1`, il DNS passa attraverso
forza.

### Casi speciali che devi conoscere

1. **C'è un solo adattatore** virtuale attivato (Hyper-V, VPN, Docker, WSL): e
installer esclude quelli virtuali. Se non c'è nessun adattatore fisico `Up`, noi non
Configurazione DNS automaticamente. Collegare il cavo o configurare il DNS a mano.
2. Ethernet **con portale in cattività o 802.1X**: DNS può rimanere con `127.0.0.1`
prima di autenticarti. Se il portale non si carica, scollega e ricollega
Failsecure ripristina la configurazione. Puoi anche correre
`COMPROBAR.cmd` per lo stato.
3. **IPv6**: L'installatore imposta DNS IPv4 (`127.0.0.1`). AdGuard ascolta
`::1` ma Windows non ottiene `::1` come IPv6 DNS automaticamente. Una rete
**IPv6 -solo** dovrebbe essere aggiunto a mano:
   ```powershell
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv6 -ServerAddresses "::1"
   ```
Su reti dual-stop regolari, IPv4 funziona e le regole firewall bloccano
DNS IPv6 direttamente in modo che non ci sia alcuna fuga.
4. **Router con il proprio DNS**: L'installatore cambia il DNS * * da questo
PC * *, non il router. Altri dispositivi LAN continueranno a utilizzare DNS
Il router. Per proteggere l'intera LAN, il router dovrebbe mirare a AdGuard Home.
E' fuori da questo repository.
5. **Diverse carte contemporaneamente** (Ethernet + WiFi): DNS sono impostati a tutti
Fisicisti attivi. Nessun conflitto: Tutti puntano alla stessa AdGuard locale.
6. **VPN di terze parti**: Failsafe agisce sugli adattatori fisici. e
Gli adattatori VPN virtuali sono fuori. Se VPN cambia DNS da
Adattatore fisico e AdGuard risponde, Failsafe torna a `127.0.0.1`
Poiché le regole anti-escape bloccano il DNS esterno. Se vuoi che la VPN utilizzi
AdGuard imposta anche il DNS VPN a `127.0.0.1`.

---

## 6. Domande rapide

**Home perde funzioni di privacy?** No. Perdere moduli di indurimento nativo
Windows che Home non ha (AppLocker, Guardia Creativa, BitLocker, Hyper-V,
) ma conserva l'intero DNS / Tor / firewall / fail / watchdog core.

**è più sicuro per il forte?** Aggiungi controllo e visibilità,
Niente più anonimato DNS. L'anonimato dipende da Tor e dalla configurazione di
AdGuard, e' lo stesso in ogni problema.

**è AppLocker attivato presso Enterprise?** No automaticamente. Controllalo.
stato. Attiva AppLocker senza una politica comprovata può impedire loro di aprire programmi.

 **Posso usare Ethernet e WiFi subito?** Si'. Entrambi gli adattatori fisici attivi
punti a `127.0.0.1` locale traffico DNS arriva sempre ad AdGuard.

**Do Watchdog cambia l'IP di `bind_hosts` se la rete cambia?** Solo se aggiunto
una LAN IP a `bind_hosts` a `AdGuardHome.yaml`. Per impostazione predefinita il modello ascolta
solo a loopback e non richiede sincronizzazione IP.
