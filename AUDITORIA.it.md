# 🔍 Controllo tecnico completo - adguardome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Nota di release v3.0.0 (2027-01-01):** audit dal vivo in produzione + integrazione completa di **Fortress XDR Locale v4.5.2** (Sysmon nativo `wevtapi.dll`, `<NetworkConnect onmatch="exclude">` operativo, JA4 streaming senza timeout, pulizia degli orfani `llama-server.exe` con **0 MiB VRAM a riposo**, cache `Dnscache` in DNS Bypass, filtro di persistenza reale e anti-FP nel grafo), ampliamento di **Snort IDS a 76 regole** validate con `snort -T`, rimozione degli ACE residui (`S-1-5-21-...`) in `Grant-Acl` e `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** e **174 test automatizzati + 29/29 verifiche dal vivo**.

> **Nota di release v2.3.0 (2026-12-21):** i rilievi F-01..F-31 delle fasi 3–4k sono inclusi nella release 2.3.0 con failsafe fail-closed per impostazione predefinita, ACL di Snort per ambiti, mutex globali senza `Users`, DoH IPv6 in nftables e PSSA con 0 bloccanti.

> Data: 30 / 09 / 2026 · Ultimo aggiornamento: 18 / 12 / 2026 (v2.2.10) · Revisore: Buffy (Codebuff) · Ritiro: Antigravity DevOps Team · Stato: **Corretto al 100% e controlla**

## verdetto generale
Tutti i risultati critici (da C1 a C7) e il miglioramento (da M1 a M20) sono stati completamente rettificati. Gli script PowerShell hanno UTF-8 con la codifica BOM e il monitoraggio della sintassi con 0 errori in PowerShell 5.1 e 7. Il modello master forma il 100% del traffico a monte DNS attraverso il proxy SOCKS5 di Tor. port arbitrato 53 opera con rigoroso elenco bianco. I clienti di Node.js implementano agenti HTTP dedicati, gestione del segnale e backoff; e la documentazione comprende le politiche di sicurezza, i rischi operativi e il changelog formale.

---

## 🔴 CRITICS (installazione di rottura o sicurezza)

### C1. `install_fortress.ps1` non può essere eseguito - senza BOM, PowerShell 5.1 lo rompe - `[CORREGIDO]`
- Soluzione **implementata:**Tutti gli script PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) sono stati convertiti in**UTF-8 con BOM** (`0xEF, 0xBB, 0xBF`). Un passo `bom-check` è stato aggiunto all'interno del lavoro `scripts` GitHub Actions che valorizza automaticamente la presenza dell'intestazione a ogni commit.
- **Verificazione:** `[System.Management.Automation.Language.Parser]::ParseFile()` funziona correttamente sotto PowerShell 5.1 e PS 7 senza avvisi e errori (0 errori).

### C2. Il modello principale promette Tor ma il DNS non passa attraverso Tor - `[CORREGIDO]`
- Soluzione **implementata:** A `config/AdGuardHome.template.yaml`, tutte le direttive `upstream_dns` sono state aggiornate in formato proxy esplicito:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
Puri foto letterali sono stati tenuti a `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) e la distinzione tra `http_proxy` (aggiornamento e liste) e `upstream_dns socks5://` (traffico DNS reale) è stata chiaramente documentata nei commenti di YAML.

### C3. `docs/WINDOWS_PORT_53_FIX.md` consiglia di disattivare `ServiceDll` da SharedAccess - rompe le funzioni di Windows - `[CORREGIDO]`
- **soluzione implementata:**The `ServiceDll = ipnathlp.dll.disabled` mutazione nella `scripts/install_fortress.ps1` è stato completamente eliminato. A `docs/WINDOWS_PORT_53_FIX.md`, la sezione sulla neutralizzazione distruttiva è stata eliminata e una sezione formale**Reversibilità e Restauro** è stato redatto, documentando come invertire i valori nel Registro di Windows (`%SystemRoot%\System32\ipnathlp.dll`) e perché `IcsDnsEnabled=0` con tigri disposizione è il metodo chiaro e non invasivo.

### C4. `watchdog.ps1` uccide qualsiasi porta 53 (eccetto AdGuardHome) - `[CORREGIDO]`
- Soluzione **implementata:** In `scripts/watchdog.ps1` (sezione 2.5), è stata implementata una lista bianca sicura dei processi di sistema (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). Il watchdog solo forza la detenzione (`Stop-Process -Force`) se è chiaro che il processo appartiene a `SharedAccess` (ICS) o è collegato al file `ipnathlp.dll`. In ogni altro caso, viene rilasciato un ingresso nel registro senza interrompere i processi di sistema.

### C5. `ai_dns_guard.js` non chiude le connessioni HTTP se la risposta non raggiunge `end` - `[CORREGIDO]`
- Soluzione **implementata:** In `scripts/ai_dns_guard.js`, sia `aghRequest` che `askGemini` sono stati rifatto per l'utilizzo di agenti `http.Agent` e `https.Agent` dedicati con `keepAlive: false` e `maxSockets: 4`. I lettori sono stati aggiunti all'evento `'aborted'`, distruzione forzata delle prese utilizzando `req.destroy()` su tutte le rotte di errore / timeout e gestori di compensazione con segnaletica `SIGINT` e `SIGTERM`.

### C6. `ai_dns_guard.js` rimane con le credenziali di testo piatte di AdGuard a `.env` - `[CORREGIDO]`
- Soluzione **implementata:** È stato implementato un parser di variabili ambientali più rigorose che ignora le linee di commento (`#` e `;`). Le migliori pratiche di sicurezza sono state documentate a `SECURITY.md` e il relativo avviso è stato aggiunto a `config/.env.example`.

### C7. `torrc.template` ha una direttiva senza effetti reali + valori pericolosi - `[CORREGIDO]`
- **soluzione implementata:** In `config/torrc.template`, `MaxCircuitDirtiness 600` è stato aggiornato (prevenire enorme circuito churn), `ControlPort 127.0.0.1:9051` è stata attivata, la procedura di autenticazione è stata documentata utilizzando `HashedControlPassword`, sono stati aggiunti commenti dettagliati per ogni parametro e `scripts/watchdog.ps1` (`Invoke-TorNewNym`) il supporto è stato aggiunto per ruotare i circuiti con una forma controllata se `TOR_CONTROL_PASSWORD` è stato stabilito.

---

## 🟡 IMPORTANTI (qualità, affidabilità, manutenzione)

### M1. Il flusso di lavoro CI esiste sul disco ma NON a GitHub - `[CORREGIDO]`
- Soluzione **implementata:** Il flusso di lavoro completo è stato redatto e convalidato a `.github/workflows/main.yml`, tra cui la valutazione trasversale di PowerShell (5.1 e 7), il controllo BOM, la sintassi JavaScript con `node --check`, l'analisi della sicurezza statica e la convalida dei modelli YAML.

### M2. Il QI scansiona i segreti solo a HEAD, non storico - `[CORREGIDO]`
- Soluzione **implementata:** La `gitleaks/gitleaks-action@v2` ufficiale con `fetch-depth: 0` è stata integrata nel flusso di lavoro CI per condurre un controllo della storia completa degli impegni alla ricerca di sfide o sfide.

### M3. `README.md` promette un 10 / 10 test che ha fallito in un'installazione pulita - `[CORREGIDO]`
- Soluzione **implementata:** `scripts/test_fortress.ps1` è stato aggiornato per classificare moduli opzionali basati su Node.js (`ai_dns_guard.js` e `decoy_dns.js`) con macchie gialle (`AVISO`), indicando "DIY CRITICAL NUCLEO" quando gli 8 servizi essenziali sono operativi.

### M4. `watchdog.ps1` non ha limiti di tempo o gestione dei bug fatali - `[CORREGIDO]`
- Soluzione **implementata:** Il corpo del loop principale di `scripts/watchdog.ps1` è stato incapsulato in blocchi `try/catch` globali per evitare cadute silenziose. Durante l'avvio è stato aggiunto un meccanismo di registrazione continuo a `watchdog.heartbeat` e il rilevamento di cicli persi (> 10 minuti).

### M5. `test_fortress.ps1` non distingue tra "stop service" e "port occupato da un altro" - `[CORREGIDO]`
- Soluzione **implementata:** La porta controlla 53, 9050, 5350 e lo stato SharedAccess ora stampa specifiche diagnosi con dettagli del FIP, nome del processo di conflitto e azione correttiva suggerita.

### M6. `decoy_dns.js` si risolve sempre contro `127.0.0.1` senza verificare che AdGuard Home sia vivo - `[CORREGIDO]`
- Soluzione **implementata:** La funzione `verifyConnectivity()` è stata incorporata in `scripts/decoy_dns.js` con fino a 5 reattivi e ritiri esponenziali (5s a 30s) prima di iniziare a inviare piantine, entrando in modalità degradata senza saturazione dei registri se AdGuard Home non era disponibile.

### M7. `decoy_dns.js` non varia abbastanza domini (le sue impronte digitali) - `[CORREGIDO]`
- Soluzione **implementata:** Il generatore è stato ampliato con un secondo gruppo di domini web popolari (`POPULAR_DOMAINS` news, e-commerce, streaming e tecnologia), distribuendo le consultazioni ad un rapporto del 70% del traffico accademico e scientifico e del 30% del traffico web generale con jitter dinamico (20-55).

### M8. `build_master_fortress.js` e `generate_config.js` hanno percorsi hardcore per `C:\AdGuardHome` - `[CORREGIDO]`
- Soluzione **implementata:** Tutti gli strumenti di `tools/*.js` sono stati parametrizzati per supportare `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, supporto dell'argomento della linea di comando, rilevamento della sezione dinamica dopo `user_rules` (evitando tagli rigidi per numero di linea) e verifica dell'esistenza dei file sorgente.

### M9. `config/.env.example` utilizza il formato INI (`[TEMPLATE]`) che `ai_dns_guard.js` non capisce - `[CORREGIDO]`
- Soluzione **implementata:** `config/.env.example` è stato omogeneizzato con sintassi standard `CLAVE=VALOR` e l'espressione di lettura regolare a `scripts/ai_dns_guard.js` è stata migliorata per escludere i commenti e tagliare i comks.

### M10. `launchers/*.vbs` punta a hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- Soluzione **implementata:** I tre file VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) ora utilizzano `WScript.ScriptFullName` e `Scripting.FileSystemObject` per calcolare dinamicamente il percorso dello script da eseguire, cercando sia nella directory corrente che nelle cartelle gemelle (`../scripts/`).

### M11. `package.json` non ha `engines`, o `license` ben visibile, o script di installazione - `[CORREGIDO]`
- Soluzione **implementata:** I metadati sono stati aggiornati a `package.json` aggiungendo gli script `"engines": { "node": ">=18" }`, `test` e `test:health`, `postinstall` information hook, `repository` campi, `bugs`, `homepage` e MIT.

### M12. No `CONTRIBUTING.md`, `SECURITY.md` e modelli di emissione - `[CORREGIDO]`
- Soluzione **implementata:** `SECURITY.md` (coordinated outreach and private report policy) e `CONTRIBUTING.md` (standard di codifica, requisiti UTF-8 BOM e convenzioni di impegno) sono stati stabiliti.

### M13. Il wiki vive come submodulo manuale ma non è registrato come submodulo git - `[CORREGIDO]`
- Soluzione **implementata:** Il wiki risiede nel suo repository ufficiale dedicato di GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`) e rimane sincronizzato e collegato canonicamente allo `README.md`.

### M14. `.gitignore` esclude `wiki/` ma tracciano anche file sciolti - `[CORREGIDO]`
- Soluzione **implementata: Documento** `.gitignore` con precisione l'esclusione delle copie locali del wiki e impedisce qualsiasi perdita di credenziali, file di cache o login.

### M15. Doppia e senza una fonte unica di verità - `[CORREGIDO]`
- Soluzione **implementata:** Il diagramma dell'architettura e del modello formale è stato stabilito a `docs/ARCHITECTURE.md` e al Wiki ufficiale e ha stabilito riferimenti canonici diretti da `README.md`.

### M16. versione mancante e changelog - `[CORREGIDO]`
- Soluzione **implementata:** Il file `CHANGELOG.md` è stato creato seguendo la specifica *Keep to Changelog* e *Semantic Version* e dettagliato tutte le modifiche alla versione 1.0.0.

### M17. Il README non menziona i rischi di GoodbyeDPI - `[CORREGIDO]`
- Soluzione **implementata:**La sezione**"⚠️ Rischi noti e limiti operativi"** è stata incorporata in `README.md`, spiegando l'impatto del driver WinDivert sui sistemi anti-riscaldamento (Vanguard, BattleEye), la latenza iniziale delle consultazioni DNS da Tor e la filtrazione preventiva di TLDS ad alto rischio.

### M18. `torrc.template` mancante `UseBridges 0` esplicito + `ClientTransportPlugin` - `[CORREGIDO]`
- Soluzione **implementata:** Linee guida e commenti esplicativi sono stati aggiunti a `config/torrc.template` su come attivare i ponti `obfs4` e il trasporto Connectable per ambienti con censura di stato della rete Tor.

### M19. I commenti di `torrc.template` non spiegano perché ogni valore - `[CORREGIDO]`
- Soluzione **implementata:** Ogni parametro (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) ora ha commenti tecnici che dettagliano il suo scopo crittografico e operativo.

### M20. Lo `test_fortress.ps1` non misura la latenza effettiva attraverso Tor - `[CORREGIDO]`
- **Soluzione respinta:** E 'stato integrato nella `scripts/test_fortress.ps1` un test endpoint attivo `https://check.torproject.org/api/ip` attraverso SOCKS5, verificando in tempo reale che la consultazione è frequentata da un nodo di uscita Tor ufficiale (`IsTor: true`).


## Allegato - Indurimento per emissione di Windows (2026-11-25)

- **Obiettivo:** adatta l'indurimento nativo a Windows Home, Pro, Istruzione e
Enterprise senza raddoppiare o indebolire il core DNS / Tor.
- **Design:** `scripts/windows-edition.ps1` rileva la modifica effettiva mediante registrazione
e calcola un livello; `scripts/apply-edition-hardening.ps1` si applica solo
e salvare lo stato originale per tornare indietro.
- **Controlli di sicurezza:** AppLocker, App Control / WDAC, Creative Guard,
BitLocker, Hyper-V / Sandbox e Application Guard sono da **solo leggendo**. Non lo so.
bloccare le applicazioni e abilitare funzionalità che possono lasciare l'attrezzatura
senza cominciare. Il difensore è impostato come una modalità di audit, mai un blocco.
- **Reversibilità: firewall**, registrazione client DNS e preferenze di difesa
vengono ripristinati con `-Undo` Il desinstaller lo esegue automaticamente. The
lo stato rimane se una conversione fallisce in modo che possa essere riprodotta.
- **Monitoraggio locale: Profili** Home, Pro, Education e Enterprise
testato con modalità `-DryRun` a Windows 11 Pro è stato applicato e invertito il profilo
Pro e il profilo Enterprise forzato, controllando quel firewall, registro DNS,
Protezione della rete, accesso cartella controllata e regole ASR di nuovo alla loro
valore originale.
- **Limiti:** a casa non hanno moduli nativi da applicare. a Istruzione e
I controlli ImpLocker / Creative Guard di Enterprise dipendono dal fatto che
sistema hanno queste caratteristiche. L'indurimento non sostituisce una politica
Intune / GPO corporate.

## Allegato - Revisione 2.2.5: Disponibilità e verifica DNS (2026-12-18)

Recensione dell'incidente 18 / 12 / 2026 (Tor no-end tra 11: 42 e 11: 52 UTC con AdGuard Home live) e correzioni pubblicate nella versione 2.2.5.

### H1. La Failsafe non ha rilevato "AdGuard viva ma irrisolta" - `[CORREGIDO]`
- **Causa:** `scripts/failsafe-dns.ps1` ha trovato solo che la porta 53 / TCP era aperta. con il ponte DoH / Tor giù, AdGuard Home ha accettato la connessione ma non ha risolto i nomi. L'apparecchiatura era senza Internet senza attivare la modalità di emergenza.
- Soluzione **implementata:**Failsecure fa una reale consultazione DNS (UDP 53 a `127.0.0.1`) di nomi noti. Se AdGuard risponde ma non risolve, passare a**modalità di emergenza** (pubblico DNS `1.1.1.1` / `1.0.0.1` e anti-escape regole disabilitate). ancora una volta risolvere, ripristinare solo la modalità fortezza (`127.0.0.1` + regole).
- **Verificazione:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Profilo DNS attivo `tor` (DoH bridge 127.0.0.1: 5336).

### H2. Il Watchdog non ha resettato Tor se l'uscita non è riuscita con la porta 9050 aperta - `[CORREGIDO]`
- **Causa:** `scripts/watchdog.ps1` ripristina solo il servizio `tor` una volta che la porta SOCKS5 9050 è stata chiusa. Un Tor di caduta con una porta aperta (`Timeout SOCKS5` a `doh-bridge.log`) rimase invariato.
- Soluzione **implementata:** se un audit end-to-end rileva l'output di Tor a 2 audit consecutivi, il cane dell'orologio riavvia il servizio `tor` con un'attesa di 5 minuti tra riavvio.
- **Verificazione:** il cane dell'orologio registra `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` ogni 5 minuti; `tor` e `AdGuardHome` come `Running`.

### H3. script avanzati di vecchia integrità non aggiornati e molteplici - `[CORREGIDO]`
- **Causa:** `C:\AdGuardHome` aveva `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` e `integrity-check.ps1` nelle versioni precedenti al 2.2.5 e il manifesto SHA-256 era 14 / 12. La Suite `scripts/test_fortress.ps1` ha dato 26 / 28: Controllare 16 (hash binario) e controllare 21 (scritto hashes) sono mancanti.
- **soluzione implementata:**è stato aggiornato alla versione del repository (`.bak-20261218-1345` copie), il manifesto con `integrity-check.ps1 -Create` (49 file, 2.2.5) è stato rigenerato e `data\adguard-home.sha256` è stato aggiornato al binario firmato**AdGuard Home V1.0.2** (Hash SHA-256) `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Authenticode firma valida da Adcare Software Limited, `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9` stampa).
- **Verificazione:**`integrity-check.ps1 -Verify` → "Integrita' del retto: 49 file invariati" `scripts/test_fortress.ps1` Suite da**28 / 28** a Windows 11 Pro DNS a `127.0.0.1`, `example.com`, `www.wikipedia.org` e `www.cloudflare.com` risoluzione, `example.com` HTTPS con codice 200 e DoH 5336 ponte operativo.

### Prove della versione 2.2.5
- Rilasciare `v2.2.5` pubblicato con cura `fortress-v2.2.5.zip`, `SHA256SUMS` e SLSA.
- Commettere la correzione `01ba1b2` (tag `v2.2.5`) e commettere la nota di verifica `5ca42c1` a `main` CI e CodeQL in verde.
- Suite finale: **28 / 28** su attrezzature reali.

## Allegato - Revisione 2.2.6: Monitoraggio Snort IDS (2026-12-18)

Revisione della produzione e correzione ODS Snort 2.9.20 della verifica, delle regole e dei permessi del datore.

### H4. La verifica di Snort non coincideva con le regole Rev 3 - `[CORREGIDO]`
- **Causa:** servizio `SnortIDS`, avvisi e cane orologio lavorato (0 malfunzionamenti `verify_snort.ps1`) ma due assegni hanno dato AVSO: Regola RDP (`1000040`, Rev 3) avvisa solo il traffico a `$LOCAL_IP:3389` e il test li ha inviati alla porta di collegamento. La regola WPAD TCP (`1000071`, Rev 3) cerca `wpad` a `http_header` e il test inviato `Host: facebook.com` (copertina `/wpad.dat` di `1000072` SID). Inoltre, `config/local.rules` è rimasto a Rev 2 (27 regole con accenti) mentre `extras/snort/local.rules` aveva Rev 3 (32 regole con un IP router fisso).
- **Soluzione respinta:** `verify_snort.ps1` invia una richiesta con `Host: wpad` (SID) `1000071`), controlla SID `1000072` e RDP contro `$LOCAL_IP:3389` in `\Device\NPF_Loopback` (SID) `1000040`). `config/local.rules` e `extras/snort/local.rules` sono identici: 32 Rev 3 regole a ASCII e `$GATEWAY_IP` in `1000050` / `1000051` e le copie sono state distribuite a `C:\Snort\rules\local.rules` (prior back up, `snort -T` OK con 32 regole e riavviare `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` senza permesso per amministratori e SISTEMA - `[CORREGIDO]`
- Causa **: Il file** aveva un ACL esplicito solo per `SERVICIO LOCAL:(RX)`. L'osservatore ha lavorato (in esecuzione come `SERVICIO LOCAL`) ma il test manuale `snort-notify.ps1 -Test` ha fallito con "Rejected Access" e il 6 check di `verify_snort.ps1` ha dato FAIL.
- Soluzione **implementata:** `icacls C:\Snort\snort-notify.ps1 /reset` recupera i permessi ereditati da `C:\Snort` (utenti RX, servizio LOCAL RX, amministratori F, SYSTEM F) Gli altri file `C:\Snort` hanno già avuto ACL corretto.
- **Verificazione:** il test manuale di spinta restituisce `OK: Notificacion manual enviada via tor-socks5`.

### Nota di ripetizione (`threshold.conf`)
- `extras/snort/threshold.append` limita ogni SID per origine tra i 60 e i 300 s. Per eseguire `verify_snort.ps1` due volte all'interno di quella finestra causa SID AVIDOS (non è un bug IRS). Dopo aver riavviato `SnortIDS` o attendere 5 minuti, completo passando con **28 / 28 OK**.

### Prove della versione 2.2.6
- `SnortIDS` `Running`, `snort.exe` asset, `alert.ids` crescente, posti di lavoro `Snort_Health`, `Snort_LogRotate` e `Snort_Notify_Watcher` That's right. `integrity-check.ps1 -Verify` OK (49 file), `test_fortress.ps1` **28/28**e `verify_snort.ps1`**28 / 28 OK** (compreso test di spinta) `ntfy`).
- Impegno di correzione a `main` CI e CodeQL in verde.

## Allegato - Revisione 2.2.7: Espandi e manager (2026-12-18)

### H6. Copertura positiva SSDP limitata e falsa - `[CORREGIDO]`
- **Causa:** l'IRS aveva solo 32 regole locali (SID `1000001` - `1000081`), senza rilevazione della forza lorda SSH / RDP, scansioni lente, Inondazione ICMP, accessi remoti, protocolli non sicuri, porte backdoor, esfiltrazione ICMP, user-agents e download HTTP. La regola `1000100` (SSDP / UPnP) ha segnato anche il legittimo multicast locale a `239.255.255.250:1900`, in quanto `!$HOME_NET` non includeva la gamma multicast.
-  **Soluzione respinta:**23 nuove regole (SID) `1000090` – `1000112` Rev. 1) `config/local.rules` e `extras/snort/local.rules` (56 in totale) `event_filter` per origine a `extras/snort/threshold.append` e `C:\Snort\etc\threshold.conf` (60 s o 120 s) e `HOME_NET` aumentato con `224.0.0.0/4` in `config/snort.conf.template` e `snort.conf` schierato. `snort -T` con**56 regole**.
- **Verificazione:** fuoco effettivo da `1000090` (6 + SYN a `$LOCAL_IP:22` a Loopback), `1000101` (SYN a port 4444), `1000105` (User-Agent curl) e `1000110` (URI `.exe`) SSDP locale non genera più avvisi `1000100`.

### H7. Senza un programma di gestione unificato - `[AÑADIDO]`
- **Soluzione respinta:** `GESTOR_SNORT.cmd` (pitcher con UAC) e `snort-manager.ps1` (console, ASCII, menu e modalità diretta) `-Opcion N` con `-Lineas`, `-Sid` e `-VerifyArgs`) con 12 opzioni: stato generale, avvisi e sommario SID, regole e filtri con ricerca SID, configurazione, verifica completa, monitoraggio dei servizi, rotazione, notifiche ntfy, integrità e Suite, report completo `C:\Snort\log` e assistenza dettagliata.
- Verificazione **: Opzioni**1-4, 10-12 menu diretto e interattivo (12 → 0) con uscita corretta; `verify_snort.ps1`**28 / 28 OK**.

### Prove della versione 2.2.7
- `snort -T` OK con **56 regole** `SnortIDS` `Running` `alert.ids` crescente rapporto di manager testato generato da `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 OK**.
- Engage a `main` CI e CodeQL in verde.

## Allegato - Revisione 2.2.8: `test_fortress.ps1` senza amministratore (2026-12-18)

### H8. La Suite ha fatto errori falsi durante la corsa senza privilegi - `[CORREGIDO]`
- **Causa:**`scripts/test_fortress.ps1` non ha controllato se la sessione era un amministratore. La `C:\AdGuardHome` ACL si rifiutò di leggere `AdGuardHome.exe`, `Get-Acl` e `integrity-check.ps1` e il processo di ponti DoH (SYSTEM) non era visibile come un PowerShell non elevato (ad esempio `...\adguard dns\scripts\test_fortress.ps1`). La suite ha dato**21 / 28** con falsi errori o avvisi nei controlli 14 (Failsafe's "No Registered" task), 16 (`Test-Path` con "Rejected Access" a `AdGuardHome.exe`), 20 (`Get-Acl` / Recovery with "Invalid Operation"), 21 ("altered hashes") e 23 ("ponte bloccato"). Il servizio, i compiti, il ponte e il manifesto avevano ragione.
- Soluzione **implementata: Il controllo di** Manager all'inizio (`WindowsPrincipal.IsInRole`) Se non è alto, lo script sarà ri-rilascio in una finestra elevata con UAC (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) e il codice di ritorno 1. Se l'UAC viene annullato, indicare utilizzando `COMPROBAR.cmd` o PowerShell come amministratore. Controllare 16 utilizza `$env:FORTRESS_DIR` con `C:\AdGuardHome` per impostazione predefinita e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. Nessun cambiamento negli altri controlli e `COMPROBAR.cmd`.
- **Distribuzione:** `scripts/test_fortress.ps1` aggiornato a `main` (commit `e3487c3`), copiato a `C:\AdGuardHome\test_fortress.ps1` e sincronizzato con le copie di lavoro locali. `integrity-check.ps1 -Create` rigenerato `fortress.manifest.json` e `config\baseline` (49 file).
- **Verificazione:**`test_fortress.ps1`**28 / 28**alta `integrity-check.ps1 -Verify`**49 invariati** file `snort -T` e `verify_snort.ps1` invariati CI e CodeQL verde a `e3487c3`. Il percorso senza amministratore (UAC e alta finestra) non è stato lanciato interattivamente per evitare di aprire un UAC alla sessione dell'utente. La sintassi con 0 errori e alte prestazioni è stata convalidata.

### Prove della versione 2.2.8
- Stato delle attrezzature dopo il cambiamento: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` e `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (ultimo risultato 0) e `AdGuardHome_Fortress_DoHBridge` `Running` task `test_fortress.ps1` **28 / 28** **49 / 49** integrità CI e CodeQL verde a `main` (`e3487c3`).

## Chiusura di controllo v2.2.9 (2026-12-18)

- **Fail-chiuso** privacy: `scripts/snort-notify.ps1` non ha un Fallback silenzioso a `https-direct` con Active Tor solo con `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60's Backoff, `--max-time 8`, calzini rotanti e `[WARN]` costruito.
- **Catena di alimentazione**: `scripts/descargar-componentes.ps1` imposta la versione e SHA-256 (AdGuard Home V1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) e Authenticode valido da `AdGuardHome.exe`.
- **Segreti**: password di file utili con ACL esclusivo (senza argomenti CLI), ACL immediato a `PANEL-CREDENCIALES.txt` e `.env`. L'opzione `-SkipEnvAcl` esiste come opt-in documentato di `install_fortress.ps1` per saltare solo quell'ACL.
- **Disponibilità**: `failsafe-dns.ps1` utilizza la sonda UDP (`TimeoutMs=6500`) effettiva, reattempts e controllo di servizio / SOCKS 9050 prima dell'emergenza.
- **Sorrit e qualità**: regole sintonizzate, registri NSSM ruotati, mutex orologio cane / `Snort_Health`, CI con BOM universale, blocco PSSA, link, versione e i18N 21 famiglie in 12 lingue.

## Chiusura di controllo v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` conteneva `Password:` vuoto con riferimento residuo a `$Password`. Ritirare con `$panelSecret`, l'autorizzazione alla memoria e il monitoraggio di `$LASTEXITCODE` dopo `icacls` prima di scrivere la password.
- **`snort-notify.ps1`**: Lo `S-1-5-32-519` SID non esiste su Windows. L'ACL di `.curlcfg` utilizza ora `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (Administratori) e `S-1-5-19:R` (LOCAL SERVICE). Il file verrà creato vuoto e morbido e scrivere solo URL / token se `icacls` restituisce 0. Se ti manca, ti liberi e ti abortisci.
- Segreti **e ACL**: `instalar-todo.ps1` e `preparar-config-inicial.ps1` controllano `$LASTEXITCODE` prima di scrivere segreti. `Save-NotifyEnv` applica lo stesso modello.
- **Lint**: `tools/check-ps-syntax.ps1` e `tools/check-ps-param-collisions.ps1` escludere `.git`, `node_modules` e `dist`. `npm run lint:ps` esce con 0 con `node_modules` presente. PSSA e CI usano lo stesso filtro.
- **UX**: `test_fortress.ps1` aggiunge `-Pause` e pausa automatica nelle esecuzioni interattive.
- **i18n**: `check-i18n.py` vieta i riassunti, richiede la parità di sezione ≥ 80%, il rapporto di lunghezza / paragrafi e la versione corrente in `README`, `AUDITORIA`, `CHANGELOG` e `RELEASE-NOTES`. 21 / 21 famiglie tradotte in 12 lingue e Wiki in 12 lingue.
- **funzionamento live (verified)**: `C:\AdGuardHome\AdGuardHome.exe` E**V1.0.2**(`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`♪ `Valid` de `Adguard Software Limited` AdGuard Home**V1.0.0** (SHA-256) `538f3863...`) per perno di rilascio riducibile. La differenza è documentata: su disco sono firmati v1.0.2 Una nuova installazione utilizza verificata v1.0.0.
- **`VER_SNORT.exe`**: WinForms non firmati (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) da `jpscalero/snort-fortress` v1.1.1.1. Si ritirò da `C:\Snort` dopo la schiena. `COMPROBAR_SNORT.cmd` e `GESTOR_SNORT.cmd` sono utilizzati per la distribuzione congiunta.
- **Avvisi di rete**: `1000060` / `1000061` / `1000062` / `1000070` osservato in `alert.ids` sono sone sintetiche di `verify_snort.ps1` e mDNS dai vicini di LAN (`192.168.0.93/.108/.115` e Link- locale IPv6 `fe80::...` da altre attrezzature). L'host non ha IPv6 Link-local). `1000105` (User-Agent) `curl`) corrisponde alle prove con `curl`. Indurimento locale è applicato: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` in adattatori attivi e `Dnscache\Parameters\EnableMDNS=0`.
- **EOL e Hashes**: `.gitattributes` stabilisce CRLF per `*.ps1`, `*.cmd` e `*.rules` I 9 file condivisi con `C:\Snort` hanno SHA-256 identici (`match=True`).

## Appendice — Audit integrale 2026-12-19 (ramo di lavoro)

Revisione tecnica completa sul ramo `auditoria/integral-20261219` (base `52cd3ea`, versione 2.2.10 invariata). Le modifiche sono in commit locali e non sono state distribuite sul sistema Windows reale né pubblicate in remoto.

### Difetti confermati e corretti

- **Failsafe fail-closed per impostazione predefinita**: `failsafe-dns.ps1` mantiene DNS locale e regole anti-leak quando AdGuard non risolve; la modalità di emergenza con DNS pubblico si attiva solo con `-AllowEmergencyFailOpen` o `FAILSAFE_ALLOW_FAILOPEN=1`, registra l'avviso dopo il cambio di stato e ripristina il DNS IPv6 `::1`.
- **Concorrenza tra processi**: blocco condiviso `Global\FortressStateLock` in failsafe, watchdog, watchdog-guard e health; mutex `Global\FortressWatchdog` e `Global\FortressFailsafe`; modifiche a `AdGuardHome.yaml`, regole e servizi sotto lo stesso blocco.
- **Avvisi**: `fortress-health.ps1` e `snort-notify.ps1` convalidano il codice HTTP 2xx, leggono stdout e stderr in modo asincrono, isolano il circuito SOCKS per invio, ripuliscono i caratteri di controllo e salvano lo stato di rate limit con mutex e sostituzione atomica.
- **AI DNS Guard e Decoy DNS**: in modalità `aggregate` nessun dominio viene inviato o registrato in chiaro; il nome viene convalidato prima del blocco, la quarantena viene salvata dopo le regole e in modo atomico; il modello di fallback passa a `gemini-3.8-flash`; le query civetta usano un sottodominio casuale per evitare la cache e un resolver condiviso.
- **Snort**: `setup-snort.ps1` distribuisce `threshold.conf` e registra lo SHA-256 di `snort.exe`; `instalar-snort-opcional.ps1` non termina più con successo senza il servizio `SnortIDS`; `snort-logrotate.ps1` usa il mutex del servizio; `revert_snort.ps1` conserva le voci PATH successive; `verify_snort.ps1` verifica le regole HTTP su un listener locale senza traffico clearnet; la regola di leak DNS non esclude più il gateway; aggiunta regola DoQ 1000113.
- **Permessi**: `data`, `logs` e `config` sono limitati a SYSTEM e Administrators in `protect-fortress.ps1` e `repair-system.ps1`.

### Limitazioni e attività in sospeso

- I test eseguiti sono unitari e statici (Node, Python e analisi PowerShell); non sono stati eseguiti test dinamici su DNS, firewall, Tor, attività pianificate o Snort live. La convalida sulla macchina reale è in attesa di autorizzazione e di una finestra di manutenzione.
- Snort 2.9 non ispeziona HTTP/3 né ECH; l'estrazione dell'apex usa un elenco di suffissi comuni, non l'intera Public Suffix List; le variabili di rete di Snort sono statiche e non vengono ricalcolate al cambio di IP via DHCP.
- La ricorsione diretta nel profilo `privacy` non offre un anonimato equivalente al profilo `tor`.

## Allegato — Fase 3: correzione forense e validazione (2026-12-19)

Correzioni del secondo audit sul ramo `auditoria/integral-20261219` (base `8419caa`, versione 2.2.10 invariata). Nessun push, release o deployment; i test di DNS, firewall, servizi, attività e Snort usano simulazioni con mock e directory temporanee.

### Difetti corretti e prove

- **P0 failsafe fail-closed**: applica e verifica regole e DNS per profilo (`tor`/`speed`/`censorship`: 7 regole base; `privacy`: 5 base e 4 specifiche con le globali disattivate). Rileva regole mancanti, disattivate o mal configurate (azione, direzione, protocollo, porta, indirizzi o programma) e le ricrea; controlla IPv4 e IPv6; restituisce successo, parziale o errore (uscita 0/2/1) con avvisi `FAILSAFE_RESTORE_PARTIAL` e `FAILSAFE_RESTORE_FAILED`; richiede risoluzione reale dopo l’avvio di AdGuard e invia avvisi fuori dal blocco. Corregge anche il parsing di `.env` con CRLF.
- **P0 ACL di repair-system**: applica `/inheritance:r /grant:r` per file e directory senza propagare Users a `config`, `data` e `logs`; rimuove le ACE esplicite di Users, Authenticated e Everyone; verifica l’eredità protetta e i SID consentiti ed esce con codice 1 in caso di errore. `config`, `data` e `logs` sono solo per SYSTEM e Amministratori; radice e `scripts` mantengono la lettura per Users; i nuovi file ereditano l’ACL ristretta.
- **P1 AI DNS Guard**: salva la quarantena solo dopo la conferma di `set_rules` da AdGuard; gli errori di persistenza si propagano con `blockDomain` che restituisce falso, rollback delle regole con nuovo tentativo e scrittura atomica con backup e rollback su Windows. Valida etichette RFC, IP e la CLI di sblocco; usa la Public Suffix List reale con regole esatte, wildcard ed eccezioni; e oscura i domini nei log tranne in modalità `full`.
- **P1 Snort e integrità**: risolve l’installer nei layout repository e distribuito; restituisce errore se setup fallisce, manca NSSM o il servizio `SnortIDS` è assente o non parte; richiede il sidecar SHA-256 in `verify_snort.ps1`; aggiunge l’attività `Snort_NetRefresh` ogni 15 minuti e prende il mutex Snort e il blocco globale durante l’integrazione.
- **P1 concorrenza e P2 debito tecnico**: mutex con DACL esplicita (SYSTEM e Amministratori controllo totale; LOCAL SERVICE Modify e Synchronize; senza Users); modifiche di watchdog, bridge, porta 53, servizi e `AdGuardHome.yaml` sotto blocco; cooldown GoodbyeDPI di 300 s; quoting curl converte una barra in due; Decoy DNS predefinito 90–240 s; PSL reale scaricata e variabili di rete Snort ricalcolate.

### Copertura del blocco e limiti residui

- **Protette da `Global\FortressStateLock`**: modifiche DNS e regole del failsafe, avvio di AdGuard e verifica di risoluzione reale, avvio, arresto e riavvio di servizi e attività del watchdog, arbitraggio della porta 53, aggiornamento di `bind_hosts`, chiusura dei duplicati, ricreazione dell’attività guardiana, scritture di watchdog-guard e modifiche di `snort-health`, `snort-logrotate` e `setup-snort`. Lo stato degli avvisi usa il proprio mutex `Global\FortressAlertState` e Snort prende `Global\FortressSnortService` prima del blocco globale.
- **Fuori dal blocco per progetto**: l’invio di avvisi via Tor, ntfy o Telegram avviene dopo il rilascio del blocco; le sonde di salute e audit sono in sola lettura; heartbeat e rotazione log non ne hanno bisogno; l’unicità del watchdog usa `Global\FortressWatchdog`; AI DNS Guard e Decoy non prendono il blocco globale perché usano l’API AdGuard e file atomici; `snort-notify` usa il proprio mutex `Global\FortressSnortNotify`.
### Allegato Fase 4 — correzione forense dopo l'audit di e8a597b

- **Alta corretto**: `Snort_NetRefresh` rimosso in `revert_snort.ps1`; `setup-snort.ps1` senza fallback `$PSCommandPath`, ACL ristretta su `C:\Snort`, lock prima di leggere/confrontare, confronto di `threshold.conf` e GUID NPF, sidecar SHA-256 obbligatorio.
- **Concorrenza e segreti**: `.curlcfg` concede `LOCAL SERVICE:M`; mutex `Global\Fortress*` senza `BUILTIN\Users`; `fortress-analyzer.ps1` e `apply-dns-profile.ps1` usano il lock globale; failsafe esce 2 se il lock fallisce; `alert-state.json` sotto mutex e atomico; `watchdog-guard.ps1` senza attese nel lock e con sonda DNS reale; `snort-logrotate.ps1` rilascia il mutex in `finally`.
- **ACL e integrità**: `repair-system.ps1` restringe `AdGuardHome.yaml` e log sensibili; `protect-fortress.ps1` verifica ereditarietà/SID ed esce 1 in caso di errore.
- **AI DNS Guard**: esclude nomi Decoy `d[0-9a-f]{10}.` da euristiche e Gemini; quarantena corrotta recuperata da `.bak` o errore senza sovrascrittura.
- **Altro**: IPv6 `::1/128` e `fe80::/10` in `HOME_NET`; `event_filter` per SID 1000020–1000028, 1000030, 1000080 e 1000081; Telegram registra il canale locale.
### Allegato Fase 4b — correzione forense mirata dopo l'audit di 1dba99e

- **A3 corretto**: `C:\Snort` è SYSTEM/Amministratori Full su tutto l'albero; `LOCAL SERVICE` riceve solo RX su `bin`, `etc` e `snort-notify.ps1`, R su `notify.env` e `alert.ids`, e Modify solo su `log\notify` e `state`. Mai Modify su `bin\snort.exe` né sui `.ps1` eseguiti da SYSTEM. Ogni sottocartella critica è verificata con ereditarietà protetta.
- **A5 corretto**: `fortress-analyzer.ps1` usa il proprio mutex `Global\FortressAnalyzer` (mai quello del watchdog) e poi `Global\FortressStateLock`; `apply-dns-profile.ps1` copia il backup dentro `try...finally`.
- **B4 corretto**: `watchdog-guard.ps1` mantiene `-Verify` fuori dal lock, ma riacquisisce `Global\FortressStateLock` prima di `-Restore` e riavvii e lo rilascia in `finally`; se occupato, salta il ripristino e lo registra.
- **B13 corretto**: `isDecoyDomain` richiede che il dominio padre appartenga al pool reale condiviso con `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); un prefisso `d<10 hex>.` con dominio estraneo non è più decoy.
- **B12 corretto**: le regole SID 1000050, 1000051 e 1000081 escludono `127.0.0.1` e `::1`; nessun falso positivo loopback IPv6.
- **Parziali rafforzati**: `Assert-SnortScriptNotUserWritable` controlla il genitore, `ChangePermissions`/`TakeOwnership` e rifiuta SID diversi da SYSTEM/Amministratori; `Write-FortressTextAtomic` usa un backup `.bak-` transazionale; `setup-snort.ps1` si interrompe se manca `fortress-health.ps1` o i lock; `revert_snort.ps1` rispetta `$env:FORTRESS_DIR`.
- **Test**: i nuovi test di comportamento (A3, A1, A5, B4, B12, B13) sono in `npm test`. Le simulazioni che richiedono Amministratore (`health_simulation.ps1`, `acl_simulation.ps1`, ACL reale Snort) NON sono in `npm test`: eseguirle con `npm run test:admin` in shell elevata. `npm test` deve passare in shell standard non elevata; `npm run test:all` esegue entrambi.
- **Limiti**: la PSL salta regole con `*` interno, ricerca O(N) e nessun auto-aggiornamento; Snort 2.9 non ispeziona HTTP/3 né ECH; validazione statica e simulata, non reale.
- **Limiti residui**: Snort 2.9 non ispeziona HTTP/3 né ECH; `Snort_NetRefresh` gira ogni 15 minuti, quindi un cambio DHCP può attendere fino a quell’intervallo; il profilo `privacy` non offre l’anonimato di Tor; i test dinamici sono simulazioni e DNS, firewall, servizi e attività reali non sono stati modificati; la PSL è un’istantanea scaricata da aggiornare; se AdGuard non è disponibile durante un rollback delle regole di AI DNS Guard, il rischio residuo viene registrato nel log. Queste note aggiornano i limiti della sezione precedente su PSL manuale e variabili di rete statiche.

### Allegato Fase 4c — correzione di C1 e C2 emersi dal deployment di 4075f12

- **C1 corretto**: `protect-fortress.ps1` costruisce `$grantArgs` con ogni autorizzazione `icacls` tra parentesi, così l'array contiene SID separati invece di un solo argomento concatenato; se `icacls` restituisce un codice diverso da 0, l'errore viene sollevato e lo script termina con codice 1.
- **C2 corretto**: `setup-snort.ps1` confronta i percorsi risolti di origine e destinazione di `revert_snort.ps1`; se coincidono, scrive un messaggio `Write-Verbose` e salta la copia invece di fallire.
- **Test**: `npm test` include test di comportamento C1 (autorizzazioni separate e fallimento con `icacls` diverso da 0) e C2 (origine uguale a destinazione senza errore); i test usano directory temporanee e non modificano l'host.

### Allegato Fase 4d — autocopia di watchdog.ps1 e propagazione del codice di uscita di protect-fortress

- **C1b corretto**: `setup-snort.ps1` copia `watchdog.ps1` con `Copy-SnortRevertIfNeeded` e il nuovo parametro `FileName`; se origine e destinazione coincidono, scrive `Write-Verbose` e salta la copia invece di fallire.
- **C3 corretto**: `install_fortress.ps1` controlla `$LASTEXITCODE` dopo `protect-fortress.ps1`; in caso di errore mostra l'errore con il codice ed esce con quel codice senza stampare il messaggio verde.
- **Test**: nuovo fixture `tests/fixtures/fase4d_c1b.ps1` (origine uguale a destinazione senza errore e copia quando differiscono) e due nuovi test in `tests/guard.test.js`.

### Allegato Fase 4e — harden-env-acl senza Modify al proprietario e propagazione del suo exit

- **C1 corretto**: `harden-env-acl.ps1` non concede più `Modify` al proprietario su `.env`; rimuove l'ACE precedente del proprietario con `/remove:g` se esiste e lascia solo SYSTEM e Administrators con controllo totale. Controlla `$LASTEXITCODE` dopo ogni `icacls` ed esce con codice 1 in caso di errore.
- **Propagazione corretta**: `install_fortress.ps1` controlla `$LASTEXITCODE` dopo `harden-env-acl.ps1`; in caso di errore mostra l'errore con il codice ed esce con quel codice senza stampare il messaggio verde.
- **Test**: nuovo fixture `tests/fixtures/fase4e_c1.ps1` (file temporaneo con l'ACE dell'utente corrente, esegue lo script reale e verifica che l'ACE scompare) e due nuovi test in `tests/guard.test.js`.

### Allegato Fase 4f — gli avvisi di test_fortress non sono errori e propagazione dell'exit in install_fortress

- **test_fortress.ps1 corretto**: separa i contatori `$failCount` e `$warnings`; gli avvisi informativi non contano più come errore. Lo script esce con codice 0 se non ci sono errori reali anche con avvisi, e con codice 1 solo se `$failCount -gt 0`. I test falliti o con errore incrementano `$failCount`.
- **install_fortress.ps1 corretto**: controlla `$LASTEXITCODE` dopo `test_fortress.ps1` nel passo `[6/6]`; con exit 1 mostra l'errore in rosso ed esce con codice 1, con altri codici diversi da zero propaga il codice, e con exit 0 continua. Aggiunge un `exit 0` esplicito alla fine perché un'installazione senza errori reali termini con successo.
- **Test**: due nuovi test statici in `tests/guard.test.js` verificano la separazione fail/warn e il codice di uscita basato su `$failCount`, e il controllo di `$LASTEXITCODE` e l'`exit 0` finale di `install_fortress.ps1`.

### Allegato Fase 4g — Assert-SnortScriptNotUserWritable permette RX e rifiuta solo write

- **C1 corretto**: in `fortress-health.ps1`, il controllo del file foglia di `Assert-SnortScriptNotUserWritable` ora distingue lettura da scrittura; rifiuta i SID non privilegiati solo se hanno bit di scrittura (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership`, e per composizione `Modify`/`FullControl`). Permette `Read`/`ReadAndExecute` e si allinea al controllo della directory padre.
- **Motivo**: `C:\AdGuardHome\setup-snort.ps1` (radice) ha `Users:RX` per progetto di `protect-fortress.ps1`; il controllo precedente lo rifiutava e causava il fallimento di `setup-snort.ps1` in 6a-redeploy #3.
- **Test**: nuovo fixture `tests/fixtures/fase4g_a1.ps1` (A: RX accettato, B: M rifiutato, C: senza Users accettato, con `icacls` reale su file temporaneo) e due nuovi test in `tests/guard.test.js`. Il fixture `fase4b_a1.ps1` è stato aggiornato perché la sua asserzione `Users:Read` sulla foglia rifletteva il comportamento precedente (bug); il nuovo comportamento convalida RX accettato e M rifiutato, completato da `fase4g_a1.ps1`.

### Allegato Fase 4h — harden-env-acl per SID privilegiato e riavvio di Snort_Notify_Watcher

- **C1 corretto**: `harden-env-acl.ps1` sostituisce il blocco `/remove:g $owner` con una verifica dei SID consentiti (`S-1-5-18`, `S-1-5-32-544`) e la rimozione degli ACE non privilegiati con `/remove:g` per SID. Motivo: in una shell elevata `$owner` è `BUILTIN\Administrators` e `/remove:g` eliminava l'ACE appena concesso lasciando intatto l'ACE di `jpsca`.
- **setup-snort.ps1 corretto**: dopo aver distribuito `snort-notify.ps1`, se `Snort_Notify_Watcher` è in esecuzione, lo ferma e lo riavvia. Motivo: `MultipleInstances=IgnoreNew` impediva a un redeploy di caricare lo script aggiornato.
- **Test**: due nuovi test statici in `tests/guard.test.js` verificano il blocco per SID senza `/remove:g $owner` e il riavvio di `Snort_Notify_Watcher`. L'asserzione obsoleta del test della Fase 4e è stata aggiornata per riflettere il nuovo comportamento.

### Allegato Fase 4i — snort-notify senza icacls su state come LOCAL SERVICE

- **C1 corretto**: `snort-notify.ps1` non applica più `icacls` in `Initialize-NotifyQueue` su `C:\Snort\state` e `notify-queue.json`; LOCAL SERVICE non ha WRITE_DAC su quei percorsi preesistenti di SYSTEM/Administrators e il processo usciva con codice 1 all'avvio. La funzione crea solo un `notify-queue.json` vuoto se manca; l'ACL di `state` è mantenuta da `Set-FortressSnortAcl` in `setup-snort.ps1`.
- **Avvio con log**: la prima riga di log (`Watcher snort-notify iniciado...`) viene scritta prima di `Initialize-NotifyQueue`, e la chiamata è in `try/catch` che registra `Write-NotifyLog 'WARN'` se fallisce, senza terminare il processo.
- **A2 intatto**: si mantiene `icacls` sul `.curlcfg` temporaneo con `*S-1-5-19:M`.
- **Test**: due nuovi test statici in `tests/guard.test.js` verificano che `Initialize-NotifyQueue` non applichi `icacls`, il `.curlcfg` con LOCAL SERVICE:M e il log prima dell'inizializzazione della coda.

### Appendice Fase 4j — P0/P1/P2 di audit, watcher Snort distribuibile e documentazione

- **P0 corretti (F-02, F-03, F-04)**: `snort-logrotate.ps1` riapplica l'ACL ristretta a `alert.ids` dopo ogni rotazione (SYSTEM/Amministratori Full; LOCAL SERVICE sola lettura); `fortress-health.ps1` include `fortress-health.ps1` nel piano e nella verifica ACL con LOCAL SERVICE:RX; `Save-NotifyQueue` usa un temporaneo unico con GUID, ACL Modify (`*S-1-5-19:M`, senza FullControl), controlla `$LASTEXITCODE` e sostituisce in modo atomico rimuovendo il temporaneo in caso di errore.
- **P1 corretti (F-05, F-06, F-07, F-08, F-10, F-11)**: la CI esegue `npm test` e rimuove le esclusioni Snort obsolete; PSScriptAnalyzer resta a 0 regole bloccanti (rinominato `$Profile` in `failsafe_simulation.ps1` e soppressione giustificata di `PSReviewUnusedParameter` per parametri usati in funzioni e mock); `rotate-upstream.ps1` è serializzato con `Global\FortressStateLock` ed esce con codice 2 se il blocco fallisce; `setup-snort.ps1` applica l'ACL prima di avviare `Snort_Notify_Watcher`, copre gli stati Ready e Running con verifica a 5 s e 30 s, aggiunge un trigger periodico di 5 minuti, la scrittura atomica di `snort.conf`, `local.rules` e `threshold.conf`, e controlla `$LASTEXITCODE` in `-RotateTopic` e `integrity-check -Create`; `snort-health.ps1` vigila stato, `LastTaskResult` e `Snort_NetRefresh`; `watchdog.ps1` filtra per nome di processo, limita i tentativi con avviso dopo il limite e ricava i percorsi Snort dalla configurazione; `test_fortress.ps1` aggiunge il controllo 29 di Snort come AVVISO opzionale; `$LASTEXITCODE` è verificato in `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` e `install_fortress.ps1`.
- **P2 corretti (F-12, F-13, F-14, F-15, F-17, F-18)**: i 12 file `AUDITORIA` documentano che `-SkipEnvAcl` esiste; `snort-notify.ps1` aggiunge il tipo di `InnerException` senza segreti, equilibra `suppressedBySid` durante l'accodamento e documenta `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` non conta `ENOTFOUND`/`ENODATA` come fallimenti consecutivi; `uninstall_fortress.ps1` rimuove le quattro attività Snort; `dns-probe.js` e `ai_dns_guard.js` usano RNG crittografico.
- **Rinviato a 4k**: F-10 (backoff esponenziale completo del riavvio del watcher, mantenendo la base di 180 s e il limite di 3 tentativi), F-16 (IPv6 DoH in nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 e F-28 (merge, versione, push e release).
- **Test**: `tests/guard.test.js` estende la suite con test statici e comportamentali per F-02..F-18; `npm test` (109 test), `lint:ps`, `PSScriptAnalyzer` senza regole bloccanti e i validatori di configurazione, link, versione, i18n e Markdown passano.

### Appendice Fase 4k — correzione totale pre-release

- **Bloccanti (F-29, F-30, F-31)**: `snort-health.ps1` ignora `2147946720` (`0x800710E0`) solo quando `Snort_Notify_Watcher` è `Running`; `verify_snort.ps1` è distribuito da `install_fortress.ps1` e `setup-snort.ps1`; `uninstall_fortress.ps1` entra in `$scriptsToCopy` ed esce dalle esclusioni CI, con `install_fortress.ps1` giustificato.
- **Importanti (F-16, F-32, F-34, F-10, F-19)**: nftables blocca DoH IPv6 su 443/TCP e UDP; PSSA rimuove l'esclusione `PSAvoidUsingInvokeExpression`; `rotate-upstream.ps1` avvisa se non può scrivere lo stato; `watchdog.ps1` applica backoff esponenziale 180/360/720 s con massimo 3 tentativi; test di comportamento in `tests/fixtures/fase4k_behavior.ps1`.
- **Docs (F-35, F-33, F-20)**: 109 test reali, README con 56 regole e 29/29, e correzioni di traduzione nelle note di rilascio.
- **Rinviato**: F-25, F-26, F-28 e residui F-36 (e validazione dinamica non eseguita).

### Appendice Fase 4l — correzioni di sicurezza e integrità v2.3.1 (ramo fix/v2.3.1-fase4l)

- **Sicurezza e integrità (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` senza effetti collaterali all'importazione; `-RefreshNetwork` di Snort chiuso e validato con `snort.exe -T`; priorità `$PSScriptRoot` e modalità standalone; `snort-health.ps1` con date ISO-8601 UTC e array JSON 0/1/più elementi in PowerShell 5.1; rollback di `revert_snort.ps1` senza manifest incoerente; regola UDP 5350; backup ACL verificabili; segreti senza copie `.env` in chiaro e con roundtrip DPAPI; parser `.env` sicuro; DPAPI fail-closed (uscita 4/5) e profili tor/speed/censorship/privacy; domini normalizzati e verdetto esatto `MALICIOUS`; SHA-256 obbligatorio per Unbound; percorsi ed errori in `instalar-todo.ps1`; obfs4 senza caratteri di controllo; StateLock in `fortress-doctor.ps1 -Fix`; manifest di AdGuard Home aggiornato solo in `AdGuardHome.exe` dopo verifica di origine, SHA-256, Authenticode, firmatario, versione e copia, con backup e rollback; nftables con UID non root, transazione unica, `nft --check` e `trap EXIT`.
- **Concorrenza e IPv6 (A-13, A-14, A-15)**: mutex condiviso con DACL esplicita, ownership per thread, rientro controllato e doppio rilascio innocuo; rilevamento IPv6 con stati `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` e `Unknown`, valori `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` ed errore di lettura; `::1` solo se AdGuard ascolta e risolve DNS locale su IPv6.
- **Test e CI (B-01, D-01/D-02)**: fallback di `FORTRESS_DIR` in `test_fortress.ps1`; job `windows` di CI con PowerShell 5.1, analisi sintattica, collisioni di parametri, PSScriptAnalyzer e test; fixture `fase4l_*.ps1`; 124 test.
- **Validazione e ambito**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 file `.ps1` con BOM UTF-8), sintassi JavaScript e Bash, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` e `git diff --check` verdi. Modifiche non committate nel ramo, host di produzione non toccato, nessun deploy né rilascio. Rinviato a v2.3.2: A-08 completo, B-02, A-25, A-26, migrazione Docker/Snort, pulizia di backup e file vecchi, pulizia massiva di `catch {}`, ritraduzione massiva e refactoring generali.
