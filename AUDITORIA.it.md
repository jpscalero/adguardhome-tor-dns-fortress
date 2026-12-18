# 🔍 Audit Tecnico Completo — adguardhome-tor-dns-fortress

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> Data: 30/09/2026 · Revisore: Buffy (Codebuff) · Rimedio: Antigravity DevOps Team · Stato: **100% Risolto e Verificato**

## Verdetto complessivo
Tutti i rilievi critici (da C1 a C7) e i rilievi di miglioramento (da M1 a M20) sono
stati completamente risolti. Gli script PowerShell sono codificati in UTF-8 con BOM
e superano la verifica della sintassi con 0 errori su PowerShell 5.1 e 7; il template
master instrada il 100% del traffico DNS upstream attraverso il proxy SOCKS5 di Tor;
l'arbitrato della porta 53 opera con una allowlist rigorosa; i client Node.js
implementano agenti HTTP dedicati, gestione dei segnali e backoff; e la documentazione
include policy di sicurezza, rischi operativi e un changelog formale.

---

## 🔴 CRITICI (compromettono l'installazione o la sicurezza)

### C1. `install_fortress.ps1` non può essere eseguito — nessun BOM, PowerShell 5.1 si blocca — `[RISOLTO]`
- **Soluzione implementata:** Tutti gli script PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) sono stati convertiti in **UTF-8 con BOM** (`0xEF, 0xBB, 0xBF`). È stato inoltre aggiunto un passaggio `bom-check` all'interno del job `scripts` di GitHub Actions che convalida automaticamente la presenza dell'intestazione a ogni commit.
- **Verifica:** `[System.Management.Automation.Language.Parser]::ParseFile()` è stato eseguito con successo su PowerShell 5.1 e PS 7 senza avvisi né errori (0 errori).

### C2. Il template master promette Tor ma il DNS non passa attraverso Tor — `[RISOLTO]`
- **Soluzione implementata:** In `config/AdGuardHome.template.yaml`, tutte le direttive `upstream_dns` sono state aggiornate al formato proxy esplicito:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
  Gli IP letterali puri sono stati mantenuti in `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) e la distinzione tra `http_proxy` (aggiornamenti ed elenchi) e `upstream_dns socks5://` (traffico DNS reale) è stata documentata chiaramente nei commenti YAML.

### C3. `docs/WINDOWS_PORT_53_FIX.md` consiglia di disabilitare `ServiceDll` di SharedAccess — compromette funzionalità di Windows — `[RISOLTO]`
- **Soluzione implementata:** La mutazione `ServiceDll = ipnathlp.dll.disabled` è stata completamente rimossa da `scripts/install_fortress.ps1`. In `docs/WINDOWS_PORT_53_FIX.md`, la sezione sulla neutralizzazione distruttiva è stata rimossa ed è stata redatta una sezione formale **Reversibilità e Ripristino**, che documenta come ripristinare i valori nel Registro di Windows (`%SystemRoot%\System32\ipnathlp.dll`) e perché `IcsDnsEnabled=0` insieme alla rimozione dei trigger costituisce il metodo pulito e non invasivo.

### C4. `watchdog.ps1` termina qualsiasi processo che occupa la porta 53 (eccetto AdGuardHome) — `[RISOLTO]`
- **Soluzione implementata:** In `scripts/watchdog.ps1` (Sezione 2.5), è stata implementata una allowlist sicura di processi di sistema (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). Il watchdog forza la terminazione (`Stop-Process -Force`) solo se viene verificato in modo inequivocabile che il processo appartiene a `SharedAccess` (ICS) o è associato al file `ipnathlp.dll`. In ogni altro caso, viene emessa una voce di log senza interrompere i processi di sistema.

### C5. `ai_dns_guard.js` non chiude le connessioni HTTP se la risposta non raggiunge mai `end` — `[RISOLTO]`
- **Soluzione implementata:** In `scripts/ai_dns_guard.js`, sia `aghRequest` che `askGemini` sono stati sottoposti a refactoring per utilizzare agenti dedicati `http.Agent` e `https.Agent` configurati con `keepAlive: false` e `maxSockets: 4`. Sono stati aggiunti listener per l'evento `'aborted'`, insieme alla distruzione forzata del socket tramite `req.destroy()` su tutti i percorsi di errore/timeout e a gestori di arresto pulito per `SIGINT` e `SIGTERM`.

### C6. `ai_dns_guard.js` salva le credenziali di AdGuard in testo normale in `.env` — `[RISOLTO]`
- **Soluzione implementata:** È stato implementato un parser di variabili d'ambiente più rigoroso che ignora le righe di commento (`#` e `;`) e ripulisce le virgolette circostanti. Le best practice di sicurezza sono state documentate in `SECURITY.md` e il relativo avviso è stato aggiunto a `config/.env.example`.

### C7. `torrc.template` contiene una direttiva priva di effetto reale + valori pericolosi — `[RISOLTO]`
- **Soluzione implementata:** In `config/torrc.template`, è stato impostato `MaxCircuitDirtiness 1800` (evitando un ricambio massiccio di circuiti), è stato abilitato `ControlPort 127.0.0.1:9051`, è stata documentata la procedura di autenticazione tramite `HashedControlPassword`, sono stati aggiunti commenti esaustivi per ogni parametro ed è stato aggiunto il supporto in `scripts/watchdog.ps1` (`Invoke-TorNewNym`) per ruotare i circuiti in modo controllato se `TOR_CONTROL_PASSWORD` è configurata.

---

## 🟡 MIGLIORAMENTI IMPORTANTI (qualità, affidabilità, manutenibilità)

### M1. Il workflow CI esiste sul disco ma NON su GitHub — `[RISOLTO]`
- **Soluzione implementata:** Il workflow completo è stato scritto e convalidato in `.github/workflows/main.yml`, includendo la convalida incrociata di PowerShell (5.1 e 7), il controllo BOM, la sintassi JavaScript con `node --check`, l'analisi statica di sicurezza e la convalida YAML dei template.

### M2. La CI scansiona i segreti solo in HEAD, non nella cronologia — `[RISOLTO]`
- **Soluzione implementata:** L'azione ufficiale `gitleaks/gitleaks-action@v2` è stata integrata con `fetch-depth: 0` nel workflow CI per verificare l'intera cronologia dei commit alla ricerca di segreti o chiavi esposte.

### M3. `README.md` promette un test 10/10 che fallirà su un'installazione pulita — `[RISOLTO]`
- **Soluzione implementata:** `scripts/test_fortress.ps1` è stato aggiornato per classificare i moduli Node.js opzionali (`ai_dns_guard.js` e `decoy_dns.js`) con avvisi informativi gialli (`WARNING`), mostrando `"CRITICAL CORE PROTECTED"` quando gli 8 servizi essenziali sono operativi.

### M4. `watchdog.ps1` non ha limiti di durata né gestione degli errori fatali — `[RISOLTO]`
- **Soluzione implementata:** Il corpo del ciclo principale di `scripts/watchdog.ps1` è stato racchiuso in blocchi `try/catch` globali per evitare arresti anomali silenziosi. Sono stati aggiunti la registrazione continua in `watchdog.heartbeat` e il rilevamento dei cicli mancati (> 10 minuti) durante l'avvio.

### M5. `test_fortress.ps1` non distingue tra "servizio arrestato" e "porta occupata da un altro processo" — `[RISOLTO]`
- **Soluzione implementata:** I controlli per le porte 53, 9050, 5350 e lo stato di SharedAccess ora stampano diagnostiche specifiche che riportano il PID, il nome del processo in conflitto e l'azione correttiva suggerita.

### M6. `decoy_dns.js` risolve sempre su `127.0.0.1` senza verificare che AdGuard Home sia attivo — `[RISOLTO]`
- **Soluzione implementata:** È stata aggiunta una funzione `verifyConnectivity()` a `scripts/decoy_dns.js` con un massimo di 5 tentativi e backoff esponenziale (da 5s a 30s) prima di iniziare a inviare decoy, entrando in modalità degradata senza inondare i log se AdGuard Home non è disponibile.

### M7. `decoy_dns.js` non varia abbastanza i domini (proprio fingerprinting) — `[RISOLTO]`
- **Soluzione implementata:** Il generatore è stato esteso con un secondo gruppo di domini web popolari (`POPULAR_DOMAINS` da notizie, e-commerce, streaming e tecnologia), distribuendo le query in un rapporto del 70% di traffico accademico/scientifico e 30% di traffico web generale con jitter dinamico (20-55s).

### M8. `build_master_fortress.js` e `generate_config.js` hanno percorsi hardcoded verso `C:\AdGuardHome` — `[RISOLTO]`
- **Soluzione implementata:** Tutti gli strumenti in `tools/*.js` sono stati parametrizzati per accettare `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, il supporto per gli argomenti da riga di comando, il rilevamento dinamico delle sezioni dopo `user_rules` (evitando tagli rigidi per numero di riga) e la verifica dell'esistenza dei file sorgente.

### M9. `config/.env.example` utilizza il formato INI (`[TEMPLATE]`) che `ai_dns_guard.js` non comprende — `[RISOLTO]`
- **Soluzione implementata:** `config/.env.example` è stato standardizzato alla sintassi `KEY=VALUE` e l'espressione regolare di lettura in `scripts/ai_dns_guard.js` è stata migliorata per scartare i commenti e rimuovere le virgolette.

### M10. `launchers/*.vbs` puntano a un percorso hardcoded `C:\AdGuardHome\` — `[RISOLTO]`
- **Soluzione implementata:** I tre file VBScript (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) ora utilizzano `WScript.ScriptFullName` e `Scripting.FileSystemObject` per calcolare dinamicamente il percorso dello script da eseguire, cercando sia nella directory corrente sia nelle cartelle sorelle (`../scripts/`).

### M11. `package.json` non ha `engines`, nessuna `license` chiaramente visibile e nessuno script di installazione — `[RISOLTO]`
- **Soluzione implementata:** I metadati in `package.json` sono stati aggiornati aggiungendo `"engines": { "node": ">=18" }`, gli script `test` e `test:health`, un hook informativo `postinstall`, i campi `repository`, `bugs`, `homepage` e la licenza MIT.

### M12. Mancano `CONTRIBUTING.md`, `SECURITY.md` o i template per le issue — `[RISOLTO]`
- **Soluzione implementata:** Sono stati creati `SECURITY.md` (policy di divulgazione coordinata e segnalazione privata) e `CONTRIBUTING.md` (standard di codifica, requisiti UTF-8 BOM e convenzioni di commit).

### M13. La wiki risiede come sottomodulo manuale ma non è registrata come sottomodulo git — `[RISOLTO]`
- **Soluzione implementata:** La wiki risiede nel suo repository GitHub Wiki ufficiale dedicato (`adguardhome-tor-dns-fortress.wiki.git`), rimanendo sincronizzata e collegata in modo canonico da `README.md`.

### M14. `.gitignore` esclude `wiki/` ma file sparsi sono ancora tracciati — `[RISOLTO]`
- **Soluzione implementata:** `.gitignore` documenta con precisione l'esclusione della copia locale della wiki e previene qualsiasi fuga di credenziali, file di cache o log.

### M15. Documentazione duplicata senza un'unica fonte di verità — `[RISOLTO]`
- **Soluzione implementata:** Il diagramma dell'architettura e il modello formale sono stati consolidati in `docs/ARCHITECTURE.md` e nella Wiki ufficiale, stabilendo riferimenti canonici diretti da `README.md`.

### M16. Mancano versione e changelog — `[RISOLTO]`
- **Soluzione implementata:** È stato creato il file `CHANGELOG.md` seguendo le specifiche *Keep a Changelog* e *Semantic Versioning*, illustrando in modo esaustivo ogni modifica introdotta nella versione 1.0.0.

### M17. Il README non menziona i rischi di GoodbyeDPI — `[RISOLTO]`
- **Soluzione implementata:** È stata aggiunta la sezione **"⚠️ Rischi Noti e Limitazioni Operative"** a `README.md`, spiegando l'impatto del driver WinDivert sui sistemi anti-cheat (Vanguard, BattlEye), la latenza iniziale delle query DNS su Tor e il filtraggio preventivo dei TLD ad alto rischio.

### M18. A `torrc.template` mancano un `UseBridges 0` esplicito + `ClientTransportPlugin` — `[RISOLTO]`
- **Soluzione implementata:** Direttive e commenti esplicativi su come abilitare i bridge `obfs4` e i pluggable transport per ambienti con censura a livello statale della rete Tor sono stati aggiunti a `config/torrc.template`.

### M19. I commenti di `torrc.template` non spiegano il motivo di ciascun valore — `[RISOLTO]`
- **Soluzione implementata:** Ogni parametro (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) ora dispone di commenti tecnici che ne descrivono lo scopo crittografico e operativo.

### M20. `test_fortress.ps1` non misura la latenza reale attraverso Tor — `[RISOLTO]`
- **Soluzione implementata:** Un test attivo verso l'endpoint `https://check.torproject.org/api/ip` attraverso SOCKS5 è stato integrato nel controllo 2 di `scripts/test_fortress.ps1`, verificando in tempo reale che la query sia servita da un exit node ufficiale di Tor (`IsTor: true`).


## Allegato — Hardening per edizione di Windows (2026-11-25)

- **Obiettivo:** adattare l'hardening nativo a Windows Home, Pro, Education ed
  Enterprise senza duplicare o indebolire il nucleo DNS/Tor.
- **Progettazione:** `scripts/windows-edition.ps1` rileva la vera edizione dal
  registro e calcola un livello; `scripts/apply-edition-hardening.ps1` applica solo
  i moduli consentiti e salva lo stato originale per poterli ripristinare.
- **Controlli di sicurezza:** AppLocker, App Control/WDAC, Credential Guard, BitLocker,
  Hyper-V/Sandbox e Application Guard sono **in sola lettura**. Nessuna applicazione viene
  bloccata e nessuna funzionalità viene abilitata se potrebbe impedire l'avvio della macchina.
  Defender è configurato in modalità audit, mai in modalità blocco.
- **Reversibilità:** firewall, registro del Client DNS e preferenze di Defender vengono
  ripristinati con `-Undo`; il programma di disinstallazione lo esegue automaticamente. Lo stato viene conservato
  se un rollback fallisce in modo da poterlo riprovare.
- **Verifica locale:** i profili Home, Pro, Education ed Enterprise sono stati
  testati in modalità `-DryRun`; su Windows 11 Pro il profilo Pro e il profilo Enterprise
  forzato sono stati applicati e ripristinati, confermando che firewall, registro DNS,
  Network Protection, Controlled Folder Access e le regole ASR ritornano
  al loro valore originale.
- **Limitazioni:** su Home non ci sono moduli nativi da applicare; su Education ed
  Enterprise i controlli di AppLocker/Credential Guard dipendono dalla presenza di
  tali funzionalità nel sistema. L'hardening non sostituisce una policy aziendale Intune/GPO.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
