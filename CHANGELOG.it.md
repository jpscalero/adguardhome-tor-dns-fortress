# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Tutti i cambiamenti notevoli a questo progetto saranno documentati in questo file.

Il formato si basa su [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/), e questo progetto aderisce alla versione semantica [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Release 3.0.0 — Fortezza DNS + Fortress XDR Locale v4.5.2 + Snort 76 regole + Rinnovamento Integrale

- **Fortress XDR Locale integrato (`fortress-xdr/`, v4.5.2):** codice sorgente completo senza binari/modelli pesanti in Git: API loopback `127.0.0.1:18443` con Bearer 256-bit, 4 motori ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) con verifica SHA-256 fail-closed (`xdr_integrity.py`), 400 regole Sigma, YARA lazy (TTL 120 s), lettore **Sysmon nativo `wevtapi.dll`** senza sottoprocessi PowerShell (`xdr_sysmon.py`), `<NetworkConnect onmatch="exclude">` operativo in `sysmon-fortress.xml`, sensore **JA4 in streaming** (`tshark`), rilevatore **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache` + deduplicazione 60 s), **Memscan RWX** compatibile HVCI, **Grafo Temporale** anti-FP, filtro rigoroso di persistenza nel registro e **LLM 8B su richiesta** (`Foundation-Sec-8B` + Avvocato del Diavolo) con lock `_start_lock`, pulizia orfani `llama-server.exe` e **0 MiB VRAM a riposo**.
- **AI DNS Sentinel ampliato (`scripts/ai_dns_*.js`):** nuovi moduli `ai_dns_features.js` (18 segnali: DGA, phishing/omoglifi, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (allowlist rispettata), `ai_dns_llm.js` e `ai-fortress-triage.ps1`, con ponte verso Fortress XDR `:18443` e oscuramento rigoroso fuori da `AI_MODE=full`.
- **Snort IDS ampliato da 56 a 76 regole (`config/local.rules`, `extras/snort/local.rules` e `threshold.append`):** 20 nuove regole (`SID 1000114`–`1000133`) validate con `snort.exe -T` a copertura di fughe DoH TCP/UDP `443` e SNI, query DNS UDP sovradimensionate (tunneling), raffiche DNS TCP, fuga `.onion`, porte C2 moderne (Cobalt Strike/Sliver/IRC), movimento laterale (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) e raffiche NTP.
- **Hardening ACL e stabilità di rete:** `Grant-Acl` (`scripts/repair-system.ps1`) e `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) rimuovono automaticamente gli ACE espliciti residui di account locali (`S-1-5-21-...`); miglioramenti di Fase 4l, Watchdog v3.1 scaglionato e rotazione reattiva in `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, documentazione e Roadmap:** workflow aggiornati ad azioni Node 24 fissate per SHA + **CodeQL v4 (JavaScript + Python)**, **174 test automatizzati** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), rinnovamento completo in 12 lingue di `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` e Wiki di GitHub, più **28 RFC Issue (`#6`–`#33`)**, **5 Milestone** e `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Versione 2.3.0 — audit integrale 3–4k

- **Sintesi esecutiva**: consolida le fasi di audit integrale 3, 4 e 4b–4k (oltre 12 commit, da `1dba99e` a `87e2f21`) sulla base 2.2.10, con privacy fail-closed, ACL di Snort per ambiti, lock globali senza `Users`, DoH IPv6 in nftables e documentazione in 12 lingue.
- **Bloccanti risolti (F-01..F-31, per categoria)**: sicurezza e privacy (fail-closed per impostazione predefinita, verifica HTTP 2xx, sanificazione delle intestazioni, isolamento SOCKS); concorrenza e lock (`Global\FortressStateLock`, watchdog, analizzatore e failsafe); permessi e distribuzione (ACL rigorosa verificata, `$LASTEXITCODE` controllato, `verify_snort.ps1` e `uninstall_fortress.ps1` distribuiti); Snort (threshold, mutex, regole e falsi positivi); e qualità (CI, PSSA, i18n anti-stub e validatori).
- **Cambi di comportamento**: il failsafe è fail-closed per impostazione predefinita e l'emergenza richiede `FAILSAFE_ALLOW_FAILOPEN=1`; l'ACL di `C:\Snort` si applica per ambiti con RX sugli script; i mutex globali rimuovono `Users`; `nftables-fortress.sh` blocca DoH IPv6 su 443 TCP/UDP; `install_fortress.ps1` e `setup-snort.ps1` distribuiscono `verify_snort.ps1` e `uninstall_fortress.ps1`; PSScriptAnalyzer resta a 0 bloccanti.
- **Nuovi file**: `config/public_suffix_list.dat` (PSL reale per la sentinella) e `verify_snort.ps1` distribuito in `C:\AdGuardHome` e `C:\Snort`.
- **Rinviati post-release**: F-25 (digest Docker), F-26 (rischi inerenti), F-36 (pulizia dell'host) e 4k-mini-3 (4 osservazioni minori).

## [2.2.10] - 2026-12-18

### Fasi 4–4j — audit integrale, watcher Snort distribuibile e documentazione (2026-12-20)

- **Fase 4 (`1dba99e`)**: correzione forense dei difetti dell'audit `e8a597b`: failsafe per profilo, ACL rigorosa in `repair-system.ps1` e `protect-fortress.ps1`, IPv6 nel failsafe, `event_filter` Snort e documentazione delle 7 regole base in 12 lingue.
- **Fase 4b (`4075f12`)**: correzione mirata: blocco dedicato `Global\FortressAnalyzer` separato dal watchdog, `fortress-health.ps1` e blocchi obbligatori in `setup-snort.ps1`, e piano ACL Snort per ambiti.
- **Fase 4c (`2cb25ea`)**: `protect-fortress.ps1` costruisce gli argomenti `icacls` con permessi separati e propaga il codice di uscita; `setup-snort.ps1` evita l'autocopia di `revert_snort.ps1`.
- **Fase 4d (`bfaf825`)**: autocopia di `watchdog.ps1` tramite `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` propaga il codice di uscita di `protect-fortress.ps1`.
- **Fase 4e (`4302a87`)**: `harden-env-acl.ps1` non concede Modify al proprietario, rimuove il suo ACE e controlla `$LASTEXITCODE`; `install_fortress.ps1` propaga il codice di uscita.
- **Fase 4f (`e445c48`)**: `test_fortress.ps1` separa errori e avvisi, e la sua uscita dipende solo da `$failCount`; `install_fortress.ps1` controlla l'uscita e termina con `exit 0` esplicito.
- **Fase 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` consente RX e rifiuta solo permessi di scrittura di SID non privilegiati.
- **Fase 4h (`73c30ac`)**: `harden-env-acl.ps1` rimuove gli ACE per SID privilegiato ed è indipendente dall'elevazione; `setup-snort.ps1` riavvia `Snort_Notify_Watcher` dopo il rilascio dello script aggiornato.
- **Fase 4i (`7a3744f`)**: `snort-notify.ps1` non applica `icacls` su `state` o sulla coda come LOCAL SERVICE; scrive il log di avvio prima dell'inizializzazione della coda e cattura l'errore con `WARN`.
- **Fase 4j (questo ramo)**: correzioni P0/P1/P2 (F-02..F-15, F-17, F-18): ACL di `alert.ids` dopo la rotazione, `fortress-health.ps1` nell'ACL con RX, coda atomica con Modify, CI con `npm test`, PSSA senza regole bloccanti, blocco in `rotate-upstream.ps1`, watcher avviato dopo l'ACL con Ready/Running e trigger di 5 min, sorveglianza delle attività Snort, `$LASTEXITCODE` in ACL e integrità, `InnerException` senza segreti, contatore `suppressedBySid` equilibrato, `decoy_dns.js` senza contare `ENOTFOUND`/`ENODATA`, disinstallazione delle attività Snort e RNG crittografico; documentazione in 12 lingue e 109 test. Rinviato a 4k: F-16, F-19, F-20, F-23..F-28 e backoff esponenziale completo.
- **Fase 4l (questo ramo)**: correzioni v2.3.1 (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 e D-01/D-02): `decoy_dns` senza effetti all'importazione, `-RefreshNetwork` chiuso con `snort.exe -T`, IPv6 con stati e `::1` effettivo, mutex con ownership, backup ACL e segreti DPAPI fail-closed, manifest selettivo di AdGuard Home con backup e rollback, nftables atomico con `nft --check`, CI Windows e 124 test. Rinviato a v2.3.2: A-08, B-02, A-25, A-26 e refactoring.
- **Fase 4k (questo ramo)**: F-29/F-30/F-31 (distribuzione di `verify_snort.ps1` e `uninstall_fortress.ps1`, falso positivo `2147946720` solo con watcher Running), F-16 (DoH IPv6 in nftables), F-32 (PSSA senza esclusione `Invoke-Expression`), F-34 (avvisi durante la scrittura dello stato), F-10 (backoff esponenziale 180/360/720 s), F-19 (test di comportamento), F-33/F-35/F-20 (docs 12 lingue, 56 regole, 29/29, 109 test). Rinviato: F-25, F-26, F-28 e F-36.


### Fase 3 — correzione forense e validazione (2026-12-19)

- **Failsafe e ACL**: regole verificate per profilo e configurazione, DNS IPv4/IPv6 con stati successo, parziale ed errore, avvisi fuori dal blocco, risoluzione reale dopo l’avvio di AdGuard, parsing CRLF di `.env` e ACL rigorose verificate in `repair-system.ps1` per `config`, `data` e `logs`.
- **AI DNS Guard, Snort e concorrenza**: quarantena dopo `set_rules` con rollback e scrittura atomica, validazione RFC e PSL reale, log oscurati, installazione Snort in entrambi i layout con errore esplicito senza servizio, sidecar SHA-256 obbligatorio, `Snort_NetRefresh` ogni 15 minuti, mutex con DACL esplicita e cooldown GoodbyeDPI.
- **Debito tecnico e test**: quoting curl corretto, Decoy DNS meno rumoroso (90–240 s predefiniti), variabili di rete Snort dinamiche e 59 test Node con simulazioni AI Guard, failsafe, mutex, ACL e layout Snort in `tests/fixtures`.

### Corretto (audit chiuso)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Ho scritto `Password:` vuoto perché la linea 164 stava ancora usando `$Password` (eliminato dalla migrazione a `-InputFile`). Ora utilizzare `$panelSecret`, cancellare la variabile in memoria solo dopo aver scritto il file e controllare `$LASTEXITCODE` dopo `icacls` (se l'ACL non riesce, eliminare il file e interrompere prima di scrivere la password).
- **`scripts/snort-notify.ps1`**: Sostituito `S-1-5-32-519` SID non esistente da `S-1-5-32-544:F` (Administratori) al file di tempo `.curlcfg`. Il file viene creato vuoto, con `icacls` e solo URL / token se `$LASTEXITCODE` è 0. Altrimenti, viene cancellato e restituito `acl-failed`. `Save-NotifyEnv` verifica anche ACL prima di scrivere `notify.env`.
- **`scripts/instalar-todo.ps1` e `scripts/preparar-config-inicial.ps1`**: Qualsiasi chiamata a `icacls` su file effimeri o `.env` controlla `$LASTEXITCODE` prima di scrivere segreti.
- **`tools/check-ps-syntax.ps1` e `tools/check-ps-param-collisions.ps1`**: escludono `.git`, `node_modules` e `dist` e così `npm run lint:ps` restituisce 0 con dipendenze installate. Il QI applica lo stesso filtro a parseus, BOM e PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: nuovo parametro `-Pause` e pausa finale automatica a esecuzioni interattive (fuori `COMPROBAR.cmd` / npm) per leggere il sommario 28 / 28 prima che la finestra elevata sia chiusa.
- **`tools/check-i18n.py` antistub**: Proibizione di Riepilogo Marks, Requires Sezione Parity `##` (≥ 80%), lunghezza e paragrafi effettivi rispetto allo spagnolo e verifica che `README`, `AUDITORIA`, `CHANGELOG` e `RELEASE-NOTES` sono stati pubblicizzati con la versione attuale in tutte le 12 lingue.
-  **Traduzioni complete**: Sostituito 36 astratti `de` / `el` / `sv` da traduzioni complete delle 12 famiglie e varianti aggiornate `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` congelati a 2.2.3 `README.en.md` raccomanda `INSTALAR-TODO.cmd`; `AUDITORIA*.md` aggiornato a v2.2.10.
- **Wiki**: 12 lingue complete per tutte le pagine tecniche (senza copertura sommaria 22 linee) con barra selezionata, Mermaid e link interni validi.
- **Parità e funzionamento**: `.gitattributes` imposta `*.ps1`, `*.cmd` e `*.rules` a CRLF e `C:\Snort` SHA-256 Hashes match 100% con il Rep. `VER_SNORT.exe` (Visor WinForms di `jpscalero/snort-fortress` v1.1.0, senza firma) è stato ritirato da `C:\Snort` dopo il backup e il documento. Il collettore riformato con `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (segnale di Adcare Software Limited) e documenta la differenza con un perno di installazione v1.0.0.

## [2.2.9] - 2026-12-18

### Corretto (sicurezza e privacy)

- **`scripts/snort-notify.ps1` fallito - chiuso**: con Active `ViaTor` non fa più `https-direct` fallback silenzioso (effettiva perdita di IP a `ntfy`). L'invio diretto richiede esplicitamente `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Se Tor fallisce, `[WARN]` con il codice e gli eventi eccezionali con limitato reattempt (`--max-time 8`), le credenziali randomizzate (`IsolateSOCKSAuth`) e 60 g di cooldown sono registrate con un codice e un evento eccezionali. Documento `config/.env.example` `SNORT_NTFY_STRICT_TOR=1`.
- **installatore criptograficamente verificato (`scripts/descargar-componentes.ps1`)**: Versioni segnalate e SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) e Authenticode validazione della `AdGuardHome.exe` (`Adguard Software Limited`) più solida prima di ritirare o distribuire eventuali aborti discrepanza con il codice 1.
- **Zero Hidden Comandi online**: `instalar-todo.ps1`, `asistente-adguard.ps1` e `preparar-config-inicial.ps1` sono date una password di file effimeri con ACL `SYSTEM` / `Administradores` distrutta a `finally`. `PANEL-CREDENCIALES.txt` e `.env` nascono con ACL limitato. Rimuove `-SkipEnvAcl`.
- **Stabilità (`scripts/failsafe-dns.ps1`)**: DNS UDP effettivo con `TimeoutMs=6500` (più grande di `upstream_timeout`), diversi giri con `ProbeAttempts` / `ProbeDelaySeconds` e controllo servizio extra e SOCKS 9050 prima di aprire regole anti-escape.
- **Snort unificato**: `1000103` (`dsize:>512`) e `1000110` - `1000112` (`pcre` limite alle regole di estensione effettiva) `snort-logrotate.ps1` purga login NSSM (conserva 10) e rotto `snort-notify.log` Mutex `Global\FortressSnortService` tra `watchdog.ps1` e `snort-health.ps1` `setup-snort.ps1` registri `Snort_Health` e `AdminOnly=1` a Npcap `extras/snort/*` sono `scripts/` wrapper `verify_snort.ps1` e `snort-manager.ps1` allineato con `jpscalero/snort-fortress` v1.1.0.
- **CI e PSSA**: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` a 0, `tools/check-version.py`, `tools/check-links.py` e `tools/check-i18n.py` integrato.
- **Documentazione**: Link reatti (`ROADMAP`, `LIMITS`), versione coerente 2.2.9 e**coprono 12 lingue** nelle 21 famiglie documentarie e nel Wiki.

## [2.2.8] - 2026-12-18

### Corretto

- **`scripts/test_fortress.ps1` senza amministratore ha prodotto falsi bug (commettere `e3487c3`)**: Quando viene eseguito da una console PowerShell inelevata, la ACL protetta di `C:\AdGuardHome` non ha letto e consultato "Accesso Rifiuto" e la Suite ha segnato 21 / 28 anche se l'apparecchiatura era ok (AVSO al check 14 "Failsecure task" senza compiti rilevabili). ERROR al check 16 mentre controllano `AdGuardHome.exe` ERROR al check 20 presso `Get-Acl` / recupero FAILED al check 21 con "pozzi alterati" FAILED al check 23 con "stop bridge". Ora lo script controlla se viene eseguito come amministratore (`WindowsPrincipal.IsInRole`) e se non, ri-reagisce in una finestra elevata con UAC (`Start-Process -Verb RunAs`, `-NoExit` per preservare l'output) e termina con il codice 1. se un'elevazione viene annullata, indica l'utilizzo di `COMPROBAR.cmd` o PowerShell come amministratore. Controllare 16 utilizza `$env:FORTRESS_DIR` (per impostazione predefinita `C:\AdGuardHome`) e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` per evitare l'aborto per permesso. Nessun cambiamento ad altri controlli e `COMPROBAR.cmd`.

### Check

- **Attrezzatura reale (2026-12-18)**: con alto script, `test_fortress.ps1`**28 / 28**e `integrity-check.ps1 -Verify`**49 file invariati** `integrity-check.ps1 -Create` rigenerati `fortress.manifest.json` e `config\baseline` dopo aver implementato `C:\AdGuardHome\test_fortress.ps1`. CI e CodeQL verde a `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Aggiunto

-  **23 nuove regole locali (`SID 1000090` – `1000112` Reverendo (1)**: SSH forza lorda (`1000090`) e RDP (`1000091`), scansione della porta comune (`1000092`), SYN (`1000093`) e ICMP di inondazione (`1000094`) contro la macchina protetta, accesso remoto dall'esterno della LAN (`1000095`); Internet outlays di Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP / UPnP (`1000100`) e VNC (`1000104`); porta posteriore / C2 in uscita (`1000101`) e inning (`1000102`); alto (`1000103`); utenti `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) e `Go-http-client` (`1000109`); download `.exe` (`1000110`), `.ps1` (`1000111`) e `.bat` (`1000112`) da HTTP. Totale:**55 regole** in `config/local.rules` e `extras/snort/local.rules`.
- **Snort IDS Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: consolle programma con 12 opzioni (status, avvisi, regole e ricerca da SID, configurazione, verifica, servizio, rotazione, notifiche ntfy, integrità, report completo, compiti e assistenza dettagliata) e `-Opcion N` direttamente con `-Lineas`, `-Sid` e `-VerifyArgs`.
- Filtri antirumore **per nuove regole**: `extras/snort/threshold.append` e `C:\Snort\etc\threshold.conf` limitano ogni nuovo IAD per sorgente (60 g per `1000090` - `1000095`, 120 g per `1000096` - `1000112`).
- **Multicast locale a `HOME_NET`**: `config/snort.conf.template` utilizza `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` in modo che la LAN SSDP / UPnP non coincida con `!$HOME_NET` e non segni la regola `1000100`.

### Corretto

- **Falso SSDP positivo / UPnP**: La regola `1000100` ha segnato il traffico locale a `239.255.255.250:1900`. includendo `224.0.0.0/4` in `HOME_NET` smettere di allertare il multicast legittimo.

### Check

- **Snort 2.9.20 in produzione (2026-12-18)**: `snort -T` OK con**55 regole**; `SnortIDS` `Running` e riprese effettive segnalate di `1000090` (forza lorda di SSH a Loopback), `1000101` (porto 4444), `1000105` (curl dell'utente) e `1000110` (download) `.exe`); SSDP locale non genera più avvisi `1000100`; `verify_snort.ps1`**28 / 28 OK** e direttore direttamente testato (opzioni 1-4, 10-12) e con menu interattivo.

## [2.2.6] - 2026-12-18

### Corretto

- **Snort monitoraggio con Rev 3 (`verify_snort.ps1`) regole**: Il test HTTP invia una richiesta con `Host: wpad` per attivare il `1000071` SID (`content:"wpad"; http_header`), controlla il `1000072` SID (`/wpad.dat` a `http_uri`) e sposta il test RDP (`1000040`) a Loopback contro `$LOCAL_IP:3389`, che è la destinazione effettiva della regola. Prima, RDP è stato testato contro il gateway e WPAD con `Host: facebook.com`, così entrambi i controlli hanno dato AVSO mentre le regole funzionavano.
- **Regole locali unificate (`config/local.rules`, `extras/snort/local.rules`)**: entrambe le copie hanno le stesse regole di 32 rev3 a ASCII e utilizzano `$GATEWAY_IP` in DNS (`1000050` / `1000051`) regole di fuga invece di un IP fisso. `scripts/setup-snort.ps1` e `scripts/instalar-snort-opcional.ps1` installano lo stesso set.

### Check

- **Snort 2.9.20 produzione (2026-12-18)**: `SnortIDS` servizio (`Automatic`, `Running`), `snort.exe` attivato, `alert.ids` crescendo, `Snort_Health`, `Snort_LogRotate` e `Snort_Notify_Watcher` attività corrette, `integrity-check.ps1 -Verify` OK (49 file) e `verify_snort.ps1`**28 / 28 OK**. I permessi ereditati di `C:\Snort\snort-notify.ps1` sono stati restaurati (solo consentito `SERVICIO LOCAL` e bloccati test di spinta manuale).

## [2.2.5] - 2026-12-18

### Corretto

- **DNS Failsafe con sonda di risoluzione effettiva (`scripts/failsafe-dns.ps1`)**: così come il controllo che AdGuard Home apre la porta 53 (TCP), fa una reale consultazione DNS (UDP 53 a `127.0.0.1`) di nomi noti. Se AdGuard risponde ma non risolve (DoH / Tor bridge), passare a**modalità di emergenza** (pubblico DNS `1.1.1.1` / `1.0.0.1` e regole anti-leaking) in modo da evitare di lasciare l'attrezzatura senza Internet. ancora una volta, ripristinare solo la modalità fortezza (`127.0.0.1` + regole). Prima, una caduta di Tor con AdGuard ha lasciato vivo il DNS senza risposta e il computer senza Internet senza alcuna emergenza attivata.
- **Riavvio del Tor da uscita non riuscita (`scripts/watchdog.ps1`)**: se un audit end-to-end rileva l'output di Tor a 2 audit consecutivi (anche se la porta SOCKS5 9050 rimane aperta), reimpostare il servizio `tor` con un'attesa di 5 minuti tra riavvio. Una volta riavviata solo se la porta 9050 era chiusa.

### Check

- **Attrezzatura reale (2026-12-18)**: `scripts/test_fortress.ps1` Suite da**28 / 28**. Gli script Redeployed che seguirono le versioni precedenti (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) sono stati aggiornati, lo SHA-256 con `integrity-check.ps1 -Create` (49 file) è stato rigenerato e `data\adguard-home.sha256` è stato aggiornato al binario firmato AdGuard Home v1.0.2. DNS, HTTPS, Tor, DoH bridge e watchdog testati in funzione.

## [2.2.4] - 2026-12-14

### Aggiunto

- **Installazione di un passo (`INSTALAR-TODO.cmd`)**: per principianti. Scarica
AdGuard Home, Tor e GoodbyeDPI dalle loro pagine ufficiali, completa
Assistente di AdGuard Home da API (senza browser), applicare la fortezza,
installare i servizi e verificare il risultato. Snort è opzionale e
Domanda alla fine.
- **`scripts/descargar-componentes.ps1`**: scaricare e decomprimere AdGuard Home,
Tor Expert Bundle e GoodbyeDPI. Unpowerful supporta `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: crea l'utente e la password del pannello
con `/control/install/configure` e mantiene le credenziali
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: eseguire tutti i 8 passi e scrivere
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**e**`extras\snort\`**: integrare
Snort solo se è già installato. Se manca, mostrano la guida e non si perdono.
- **`LEEME-PRIMERO.txt`**: 4 step breve pacchetto interno.

### Variazione

- Traduzioni eccezionali di `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` e `docs/LINUX` in 10 lingue sono incorporati nel repository.

### Sicurezza

- La password del pannello **non è più scritta nei registri di installazione**
(`instalar-todo.log`). Resta solo a `PANEL-CREDENCIALES.txt` e a
`config\.env`.

## [2.2.3] - 2026-12-14

### Aggiunto

-  **Integrazione nativa di Snort 2.9.x Win64 IDS a Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Ritiro in modalità IDS passiva sull'adattatore fisico LAN tramite Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coesistenza con `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) e `tor` (`127.0.0.1:9050`).
  - 27 regole locali (`SID 1000001` – `1000081`) per domini monitorati, CMI in LAN, scanner Nmap (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT fuori AdGuard / Tor, scoperta locale (mDNS / LLMNR / NBT-NS) e attacchi WPAD.
  - Servizio persistente `SnortIDS` con NSSM, monitoraggio e auto-recupero a `scripts/watchdog.ps1`, rotazione automatica del registro (`snort-logrotate.ps1`), voucher 1-click (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) e reversione pulita (`revert_snort.ps1`).
  - Notifiche di spinta incrementate con DPAPI (`LocalMachine`) e alto argomento entropia `ntfy` attraverso Tor SOCKS5 (`snort-notify.ps1`) con *tasso-limit* (20 s / 60 s da SID e raffle top) e IPv4 interno / IQ sanitization IPv6.

## [2.2.2] - 2026-12-02

### Aggiunto

- **Bootstrap AdGuard Home `v1.0.0` verificato da SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: scaricare o aggiornare automaticamente `AdGuardHome.exe` a `v1.0.0` convalidando il suo hash ufficiale SHA-256, eseguire il backup / rollback e controllare `--check-config` senza toccare `AdGuardHome.yaml`, `.env` e `data/`.

### Variazione

- **Docker aggiornato a AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: aggiorna l'etichetta `adguard/adguardhome:v0.107.80` a `adguard/adguardhome:v1.0.0` e l'immagine locale `fortress-tor:2.2.2`.

### Corretto

- **False`AVISO` al 14 check `AdGuardHome_Fortress_Failsafe` (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Registrare `-AtStartup` con 3650 giorni `-RepetitionDuration`, eseguire `AdGuardHome_Fortress_Failsafe` dopo l'installazione per convalidare il primo eseguire come `SYSTEM`, e gestire `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) al controllo 14 mostrando il codice esadecimale se c'era un malfunzionamento effettivo.

## [2.2.1] - 2026-12-01

### Corretto

-  **Firewall con profilo `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: corregge il blocco di uscita `53/UDP+TCP` circa `unbound.exe` mentre attiva o controlla il profilo ricorrente `privacy`, regolando le regole per profilo (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` e `--unbound-uid` in `nftables`).
- **Anti-DoH politiche e privacy per Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Espandi `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` e `WebRtcIPHandlingPolicy` a Brave (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **Riempimento di modelli AdGuard Home e Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: disattivato `hostsfile_enabled` e `handle_ddr`, `statistics.interval` a `24h` e aggiunge anti-denying (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` e `harden-short-bufsize: yes` in Unbound.
- **Tor `torrc` come specificato (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min con `IsolateSOCKSAuth`) e il ritiro da `CircuitBuildTimeout 10` ignorato da `LearnCircuitBuildTimeout`.
- **Sentinel AI con TTL chiaro e in quarantena (`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` memorizza solo pit `hmac:` con sale e TTL 24 h (migrazione di file ereditati) e `blockDomain()` gestisce la quarantena sigillata con scadenza (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- Auditore dell'elenco esterno **(`scripts/audit-filter-lists.ps1`)**: cache di filtro ispezionato a `data/filters` per rilevare iniezioni `$dnsrewrite` o inaspettate eccezioni `@@`.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: sostituito `Math.random()` con `crypto.randomInt` con distribuzione triangolare collegata al jitter.
- **No-risk `PATH` lanciatore di dirottatura (`launchers/*.cmd`, `launchers/*.vbs`)**: rimuove l'inconveniente non sicuro a `node` a `PATH` e cerca solo per percorsi di assoluta fiducia (chiusi).
- **Docker ribaltamento (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: aggiunge `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` e `fortress-tor:2.2.1`.
- **Coerenza documentale e terminazioni di linea (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` per deterministi LF / CRLF, `SECURITY.md` completamente in spagnolo, documentazione onesta di `privacy` (trasporto di base) `53/UDP` e `Quad9 + Cloudflare` (configurabile da `DOH_UPSTREAMS`) e sincronizzazione di GitHub's Wiki eliminando la mutazione `ServiceDll`.

### Variazione

-  **Nuova roadmap Unified to `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: sostituisce e rimuove vecchi `docs/ROADMAP*.md` e `docs/ROADMAP-3.0.0*.md`, rafforzare tutte le pietre miliari e i criteri di uscita (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Aggiunto

- **privacy avanzata del ponte DoH / Tor (`scripts/doh-tor-bridge.js`)**:
Ritiro della testata di identificazione `User-Agent`, aggiunto *EDNS0 pavimentazione*
(RFC 8467 a 128 byte con `--padding-block`) per mitigare
Analisi delle dimensioni del pacchetto TLS / HTTP2 e rotazione delle credenziali regolari
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * * Autenticazione obbligatoria in `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`: `CookieAuthentication 1` per impostazione predefinita e helper
Condividi `Get-FortressTorAuthCommand` (password o cookie esadecimale) con
potente migrazione attraverso `-EnsureControl`.
- * Public -Bypass LoQ e DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`: aggiunge blocco chiaro di
DNS-over-QUIC (`853/UDP`) e porta `443` TCP / UDP direttamente alla risoluzione DoH
informazioni pubbliche su Windows Firewall e `nftables`.
- * * DPAPI figura di segreti a `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js` figura a riposo
tasti sensibili (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, token di avviso e
`TOR_CONTROL_PASSWORD`) con `DPAPI:<base64>` (`LocalMachine`), decifrabile a
volo per PowerShell e Node.js.
- **chiama da Rye AI a Gemini di Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` per impostazione predefinita su `generativelanguage.googleapis.com:443`
SOCKS5 `127.0.0.1:9050` nella modalità *Fail-closed* (senza perdite dirette per cancellare).
- **Verifica Authenticode in binari (`scripts/integrity-check.ps1`)**:
Il manifesto SHA-256 monitora attualmente `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` e `tor.exe` con i loro
stato e firma impronte Authenticode.
- * * Sicurezza della catena di fornitura a GitHub (`.github/workflows/*.yml`,
`tools/check-mermaid.js`: tutto GitHub Actions impostato da commit SHA
Immutable, SLSA Provenance cryptographic atstation in releases
(`actions/attest-build-provenance`), analisi statica **CodeQL** per
Sirena del valtifier di JavaScript e del diagramma automatico in CI.
- **Suite ampliato a 28 controlli (`scripts/test_fortress.ps1`)**: aggiunge
controllare 28 (`ControlPort` autenticato + regole `DOQ_853` / `DOH_IPs`).

## [2.1.0] - 2026-12-01

### Aggiunto

- **documentazione bilingue completa**: specchio (`*.en.md`) da
documentazione con selettore `[English](X.en.md) · [Español](X.md)` pur mantenendo
Spagnolo come lingua principale.
- **Puente Tor assistito (`scripts/tor-bridges.ps1`)**: rileva il blocco Tor
lettura `status/bootstrap-phase` di `ControlPort 9051` (migrazione potente
con `-EnsureControl`) o malfunzionamento persistente (`firstFailureAt`), e
applicare `snowflake` o `obfs4` dopo `tor.exe --verify-config`, copie
`.bak-bridges-*` e conversione con `-Undo`.
- **Ritiro a monte (`scripts/rotate-upstream.ps1`)** verificato: Test
Risoluzione e DNSSEC (bit `AD`) a `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
a `.env` in `privacy` limitato a `5335`). opt-in (`UPSTREAM_ROTATION=1`),
attività quotidiana `AdGuardHome_Fortress_UpstreamRotate` (04: 00, SISTEMA),
rigidi invarianti YAML, `--check-config` e rollback automatico.
- * * opt-in (`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`: `ntfy` (`https://` o
`http://127.0.0.1` / `localhost`) e Telegram (TLS 1.2 +) come la pipeline scende,
Tor circuito rotto o Failsafe entra in emergenza. Basta inviare attrezzature, livello,
codice, messaggio impostato e tempo UTC (mai query) con tasso-limit
`ALERT_MIN_INTERVAL`.
- **regole anti-escape Linux (`scripts/linux/nftables-fortress.sh`)**: Tabella
`inet fortress` isolato da Tor Numeric UID (`id -u` o `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` e `--status`.
- **Suite ampliato a 27 controlli (`scripts/test_fortress.ps1`)**: aggiunge
24-27 controlli (`privacy` senza terze parti, avvisi opt-in senza richieste, uscita / ponti
Torta e rotazione senza deriva).
- * Controlli preventivi al CI (`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`: Rilevamento AST delle collisioni dei parametri
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
in script Linux e coerenza della versione (`package.json` / `CHANGELOG` / `README`).

### Corretto

- Integrazione completa di `2.1.0` sulle patch di stabilità `2.0.7`
(DoH / HTTP2 bridge, A sentinel, Decoy, analizzatore, medico, generatori YAML)
e Docker) più correzione `Get-FortressEnvValue` nelle chiavi `.env` vuote,
collisione `$check` a `tor-bridges.ps1` e scrittura a singolo passaggio
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Corretto

- **Multiplexation e stabilità del ponte HTTP / 2 a `scripts/doh-tor-bridge.js`**:
Riutilizza le sessioni `ClientHttp2Session` attivate con risoluzione
concurrent handshakes (`connectingPromise`), neutralizza i rifiuti in ritardo
sfondo dopo `withCallerTimeout` per evitare la caduta
`unhandledRejection`, normalizza Transaction ID DNS nelle risposte DoH
cackled (RFC 8484), supporta il pipeling TCP senza chiudere la presa prima di un
`SERVFAIL` individuale e scrive `doh-bridge-status.json` con schienale sicuro
prima di blocchi di file su Windows.
- **Protezione della rete, modello e pannello `scripts/ai_dns_guard.js`**:
Caricamento `.env` prima di trasferire `AGH_PORT` (`3000` per impostazione predefinita), utilizzare l'intestazione
`x-goog-api-key`, applica sempre `heuristicVerdict` a errori o timeout di
rete a Gemini (chiudendo il bypass `'SAFE'`), passare automaticamente a
modello (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) se
API restituisce `HTTP 404`, la scansione di pausa 31 minuti a `HTTP 401/403/429` e
Reducia i marchi di tempo di `querylog` per evitare falsi C2 positivi.
- **Anticascade e protezione a ciclo `scripts/decoy_dns.js`**: limiti
risoluzione interna a `tries: 1`, mantiene il loop attivo con l'interruttore
di 5 minuti come AdGuard / Tor sono lenti, corregge `BASE_DIR` schierato e
protegge la scrittura atomica di `decoy-status.json` su Windows.
- **`.cmd` e `.vbs` (`launchers/*`) pitcher**: corregge la sovrascrittura di
`FORTRESS_DIR` in modalità repository, normalizza le finali della linea CRLF e unifica
La delegazione VBScript a `.cmd` con `node\node.exe` portatile sotto `SYSTEM`.
- * * cache non svuotata e false autohealing positive a `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` e `scripts/failsafe-dns.ps1` *:
rimuove `Clear-DnsClientCache` incondizionato ogni 60 / 120 s se non c'era
Riparazioni, `5350` con `.onion` come ponte `5336` è attivato
(prevenire la falsa degradazione e preservare `5336` eccetto `-AllowUpstreamFallback`),
Espandere timeout su Tor a 12 s con controllo di uscita a `443` se un
nodo rifiuta `80` e si aspetta un arresto efficace di `AdGuardHome` prima
scrivere `AdGuardHome.yaml`.
- * * coerenza con ACL, tutore e installatore (`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1` aggiornare il manifesto
come già esiste, anche se `-SkipProtection` (evitare le reversioni di
), continua a leggere S4U a `data` / `logs`, crea regole di blocco
direttamente `443` per `AdGuardHome.exe`, rimuove i compiti dual e ereditati
inizia `unbound` al profilo `privacy`.
- * * Faked diagnosi positiva (`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`: `Get-FortressProcessList` ritorna sempre
un array (a PowerShell 5.1 un singolo processo è stato svincolato e `.Count`
Valore `$null`), e il medico analizza solo gli ultimi 15 minuti di log
(e dall'inizio del ponte corrente) invece di errori del giorno precedente.
- * * Ricaricare il nuovo codice (`install_fortress.ps1`,
`protect-fortress.ps1`: fermare il ponte prima di rilanciare
(`-MultipleInstances IgnoreNew` ignorato avvio), recite cane orologio,
senel e attirare e fissare elementi di radice con ACL vuoto.
- **Gemini modello per impostazione predefinita**: `gemini-3.5-flash-lite` (con schienale)
automatico a `gemini-2.5-flash-lite` prima di `HTTP 404`).
- **Docker Profile e generatori YAML (`docker/*`, `tools/*.js`)**: aggiunge
`healthcheck` al sidecar `doh-bridge` prima di iniziare `adguardhome`, riparazioni
il livello superiore sezione YAML partizionamento a `tools/generate_config.js`
e `tools/build_master_fortress.js` (senza doppie chiavi) e previene
`tools/apply_*.js` e `tools/update_adguard_settings.js` iniettano bootstraps o
pubblico a monte fuori Tor.

## [2.0.6] - 2026-11-30

### Eliminato

- **canale postale privato**: `scripts/alert-email.ps1`,
Generazione SMTP e `.eml`. E-mail è una questione separata
Server DNS L'analizzatore lascia gli avvisi in
`data/analyzer-events.jsonl` e `analyzer.log`.

### Variazione

- Analizzatore **(`scripts/fortress-analyzer.ps1`)**: rimuove il parametro
`-NoEmail` e tutte le dipendenze del canale di posta. Riparazioni, stato
e gli eventi non cambiano.
- **versione del pacchetto**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Aggiunto

- **Analizzatore in tempo reale (`scripts/fortress-analyzer.ps1`)**: ciascuno
minuti con lo stato JSON, eventi JSONL e registro rotante. Servizi di controllo,
DNS UDP / TCP, Tor Socks / DNSPort, adattatori, regole anti-leaking, Heartbeat,
connessioni dirette di CPU, RAM, disco, IPv6 e AdGuard. Servizi di riforma,
DNS, firewall e aggiornamento; Riavviare AdGuard dopo due malfunzionamenti freddi.
- **posta privata (`scripts/alert-email.ps1`)**: SMTP con TLS e password
DPAPI, messaggio locale `.eml` con ACL privato e configurazione Git gratuita
`config/alert-email.json`. Senza SMTP / destinatario un account non è inventato:
Il canale è pronto e locale `.eml` consegna disponibile.
- Documentazione **(`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: operazione,
stato, riparazioni, configurazione SMTP, confini e modello di privacy.

### Variazione

- **Ponte opzionale 5336**: il cane da guardia, `fortress-health.ps1` e
controllare 23 richiede solo se `AdGuardHome.yaml` dichiara come
A monte. Il profilo corrente (`127.0.0.1:5350`) non genera più un bug
nè la convalida di AdGuard di un ponte legacy rotto è bloccata.
- **Test `AdGuardHome_Fortress_Analyzer`**: registrazione ogni minuto a S4U,
nascosto con un'istanza unica e un limite di cinque minuti. E' eliminato a
Disinstalla.
- **versione del pacchetto**: `2.0.5`.

### Corretto

- **DNS IPv4 / IPv6 a tutte le interfacce**: Failsafe, installatore e
`repair-system.ps1` fissa `127.0.0.1` in tutti gli adattatori non-loopback con
IP, incluso WiFi, virtuale e offline. Aggiungere `::1` solo se la pila
IPv6 è stato attivato; con `DisabledComponents=255` non si tocca IPv6 e ci sono
E' un protocollo. IPv6 `fec0:...` DNS che è rimasto a
Interfaccia nascosta.
- **Extended** Test 17: domanda IPv4 `127.0.0.1`, IPv6 `::1`, ascolta
AdGuard presso `::1:53` e una consultazione effettiva da IPv6. rimane una suite
23 assegni.

### Documentazione

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: intervallo, comandi
controllo, confini e rivamp di DNS per interfaccia.
- Readme e troublehooting fino ad oggi per Wi-Fi e IPv6.

## [2.0.4]

Monitoraggio completo del forte a Windows 11 e correzione di malfunzionamenti
Questo ha impedito il 23 / 23.

### Aggiunto

- **Verifica documentata (`docs/VERIFICACION-2026-11-28.md`)**: linea di base
20 / 23, cause radice, cambiamenti, prove finali 23 / 23 e confini noti.
- Suono DNS **robusto con** Suite: Test 4, 5, 6 e 18 uso
`Test-FortressDnsQuery` con timeout esplicito, porto e RCODE, invece di
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Riparazione consolidata (`repair-system.ps1`)**: ACL, regole in entrata
3000 / 9050, attività S4U, indurimento, un DNS attivo e collettore.
- La diagnosi **DHCP (`test-dhcp-mode.ps1`)**: DHCP con le regole
Temporaneo disattivato e ripristinare sempre `127.0.0.1`.
- **Harden Test**: Test 1 / 3 attacchi respinti al di fuori del loopback Test 2
richiede di confermare `IsTor` Test 14 richiede un attivo Failsafe Test 16 avverte se
Hash mancante Test 19 avverte se cane orologio / guardiano sono disabilitati Test
21 avvisare se rimane `integrity-check.ps1`. La Suite Riforma Exlt 1 con
Qualsiasi FAILED / ATTENZIONE `repair-system.ps1` Reforms Exits 1 se DNS No
Tutto qui.

### Variazione

- **Watchdog e** Guardian sono registrati con l'utente di oggi a S4U / Più alto, e
come SISTEMA, perché la `permcheck` di AdGuard rimuove il SISTEMA da ACL.
- **`repair-system.ps1`** cambia solo il sistema DNS con `-SetSystemDns`
prima lo mise a `127.0.0.1` ad ogni corsa.
- L'installatore  copia `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` e `set-adguard-upstreams.js`, e registrare l'orologio con
Conto corrente.
- **Test 17** restituisce WRNA se DNS sono automatici: E' l'attivazione.
finale eccezionale, non un fallimento di fortezza.

### Corretto

- **Battito cardiaco vecchio (Test 13)**: `watchdog.heartbeat` ACL e
orologio attivo cane fresco cuore battere a 10-22 p.m.
- * * Accesso negato a `fortress.manifest.json` e
`edition-hardening.report.json` (Test 21) *: Lettura utente ACL e
Regrown manifesto (38 file).
- **NetBIOS in attesa (test 22)**: `network-hardening.state.json` con scrittura
per gli amministratori `harden-network-protocols.ps1` EXIT 0. Richiesta
Riavviare per l'efficacia totale.

### Note

- DNS automatico (DHCP) non risolve mentre le regole vengono attivate
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Programma = Qualsiasi, RemotePort = 53) stato
funzionale è `127.0.0.1` e `AdGuardHome_DNS_Failsafe` lo mantiene. Non essere
disattivare senza un piano alternativo.
- Il test DHCP controllato ha confermato che il router `192.168.0.1` rifiuta
DNS anche con uno stato approvato da un utente firewall aperto
`127.0.0.1` finale.
- **versione del pacchetto**: `2.0.4`.
- Suite finale: **23 / 23**. Pubblicato nel ramo `main` di
`github.com/jpscalero/adguardhome-tor-dns-fortress` con il
2.0.4. Nessun tag è stato creato o rilasciato automaticamente.

## [2.0.3]

Piastra di sicurezza: chiudere la scoperta di nomi e SMBv1, i viali
Classi di avvelenamento e di clearance delle credenziali sulle reti locali.

### Aggiunto

- * * Caricamento dei protocolli locali
(`scripts/harden-network-protocols.ps1`) * *: LLMNR disabili
(`EnableMulticast=0`), TCP / IP NetBIOS per tutti gli adattatori
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` e `DisableWpad=1`) e SMBv1
(server e client `mrxsmb10`). Salvare lo stato originale a
`network-hardening.state.json` e risolti con il campione `-Undo` `-DryRun`
Lo stato senza toccare niente.
- Installazione di avviamento **(`docs/INSTALACION-FACIL.md`)**: passo una guida
passo per coloro che non hanno mai usato GitHub, PowerShell e Tor con link a
download, avvisi di SmartScreen e risoluzione dei problemi di base.
- **Installatore doppio clic (`INSTALAR.cmd`)**: si alza da solo, prepara il
utente creato all'assistente di AdGuard Home, genera `config\.env`,
Scaricare Node portatile se mancante, applicare la configurazione e avviare il
servizi. Include `COMPROBAR.cmd` e `DESINSTALAR.cmd` per la cura quotidiana.
- **Suite 22 controllo**: verifica LLMNR, WPAD NetBIOS e SMBv1.
- **DoH-Over-Tor Bridge (`scripts/doh-tor-bridge.js`)**: Ascolta DNS a
`127.0.0.1:5336` (UDP / TCP) e inviarlo a Quad9 tramite DoH
`127.0.0.1:9050`, convalida TLS e invia il bit DO.
AdGuard Home non apre più il DNS direttamente su Internet.
- **Suite Test 23**: verifica il ponte e i suoi ascoltatori e che
AdGuard non ha collegamenti diretti stabiliti a 53 / 443 / 853.

### Variazione

- **Installatore:** nuovo modificatore `-SkipNetworkHardening` Hardening
la rete è applicata dopo la privacy del browser. Il profilo DNS di
il difetto passa a `tor` e registra l'attività `AdGuardHome_Fortress_DoHBridge`
con ripetizione ogni 5 minuti. `-SkipUnbound` attualmente omette solo Unbound, non il
Profilo DNS.
- **Disinstallatore:** revere rete stringere e cancellare il loro stato con
`-RemoveData`.
- **Test Suite**: da 21 a 23 assegni (22 rete locale, 23
Ponte DoH / Tor e perdite dirette).
- **versione del pacchetto**: `2.0.3`.

### Corretto

- **Fanga DNS di `http_proxy`**: AdGuard Home applica solo `http_proxy` alla sua
Client HTTP. `dnsproxy` non supporta `socks5://` a monte, quindi
DoH è andato dritto a Quad9 / Cloudfrare. Ora `tor`, `speed` e
`censorship` target bridge locale `127.0.0.1:5336` Il ponte è l'unico
Sta parlando con `127.0.0.1:9050`. Nessun ritorno diretto: se il ponte cade,
DNS e' chiuso. DNSSEC rimane valida a Quad9 e `.onion` al 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 non ha quel parametro. The
Unbound (`setup-unbound.ps1`) e i controlli Suite ora utilizzano
`nslookup -port=...`, che distingue anche la risposta reale dal server.

### Note di migrazione

- La prima corsa su un precedente `AdGuardHome.yaml` migra il blocco
DNS: mantiene filtri, utenti e altre chiavi, crea backup e valida con
`--check-config`. Se il ponte non ascolta al 5336, il profilo non si applica.
- NetBIOS e SMBv1 possono richiedere la riavvio per completare la modifica.
L'attivazione di SMBv1 rompe attrezzature molto vecchie (Windows XP / 2003 e alcuni NAS):
usare `harden-network-protocols.ps1 -Undo` per tornare indietro.

## [2.0.2] - 2026-11-25

Chiusura del debito operativo di 2.0.1 e fase 5 salto: la fortezza e
Non dipende da un risolutore di terze parti e resiste meglio alla manipolazione locale.

### Aggiunto

- * * Soluzione ripetitiva stessa (`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`: Unbound sente solo `127.0.0.1:5335`,
si risolve dalla radice, valida DNSSEC con fiducia ancorare RFC 5011 e
scrivi Log of query. L'installatore verifica lo SHA256 dello ZIP ufficiale e
servizio di registrazione o compito; Signor. `-Undo` ritirato.
- Profili DNS **(`scripts/apply-dns-profile.ps1`)**: `privacy` (recursive)
), `speed` (DoH) e `censorship` (DoH con timeout
per reti ostili). Riscrivere solo il blocco `FORTRESS-UPSTREAM`,
creare backup, valido con `--check-config` e riverire se si perde. Nuovo
`DNS_PROFILE` a `config/.env`.
- **Cape anti-handling (`scripts/protect-fortress.ps1`)**: ACL Solo
lettura utente in script / pitcher e accesso esclusivo a
SYSTEM / Amministratori a `config`, `data` e `logs` recupero automatico da
AdGuardHome, tor, GoodbyeDPI e Unbound watchdog con ripetizione ogni 5 minuti;
Regole firewall di ingresso per 3000, 9050, 9051, 5350 e 5335.
- **Watchdog Guardian (`scripts/watchdog-guard.ps1`)**: ogni 10 minuti
Controllare Heartbeat, recitare il compito di guardare il cane se scompare, inizia
servizi, reagisce regole anti-escape e ripristina gli script alterati.
- **SHA256 (`scripts/integrity-check.ps1`) integrità**: manifold e copie di base
da script e binari `-Create`, `-Verify` e `-Restore`. La suite fallisce se una
E' un cambiamento.
- **privacy del browser (`scripts/harden-browser-privacy.ps1`)**: Firefox
con `privacy.resistFingerprinting` (UTC fuso orario, lingua in -US),
isolamento dei cookie e disabilitati WERTC; Chrome / Bordo senza cookie
e con DoH Expand. Reversibile con `-Undo`.
- Suite **con 21 controlli**: profilo ricorrente, attività rinforzate, ACL e
Recupero di servizi, integrità e regole.
- **CI pacchetto**: lavoro che confronta `git archive` con `git ls-files` in modo che
un ZIP incompleto non sarà mai più pubblicato.

### Variazione

- **Release (`release.yml`)**: `workflow_dispatch` richiede un tag `vX.Y.Z`
un esistente, fa check out esatto, rifiuta rami, calcola il titolo
`# Fortaleza DNS <tag>` e verifica i contenuti ZIP prima di pubblicare.
- **Installatore:** nuovi modificatori `-Profile`, `-SkipUnbound`,
`-SkipProtection` e `-SkipBrowserPrivacy` Il cane da guardia è registrato con
Il pensionamento e il tutore vanno con il display.
- **Disinstallatore:** protezione dei dati, privacy del browser e Unbound, e
rimuove nuove regole di entrata.
- **Versione del pacchetto:** `2.0.2`.

### Corretto

- debito di rilascio di **2.0.1**: il rilascio manuale non può più imballare il
ramo `main` o per ereditare il titolo dalla versione precedente
da `docs/RELEASE-NOTES.md` con tag reale.

### Note di migrazione

- Non e' stato messo fuori niente. Il profilo predefinito rimane `speed` e
Ritiro: `scripts\setup-unbound.ps1 -PackagePath <zip>` e dopo
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Il rilascio `v2.0.0` dovrebbe essere eliminato manualmente a GitHub (`gh release delete v2.0.0`).
I permessi di deposito sono necessari e non sono automatizzati dal flusso di lavoro.


- Preparazione Credenziali **(`scripts/preparar-config-inicial.ps1`)**: Prendi.
l'hash bcrypt che crea e inietta l'assistente di AdGuard Home
Harden modello senza chiedere all'utente di modificare YAML o generare hashes.
- **Servizi automatici (`scripts/instalar-servicios.ps1`)**: e
avviare AdGuard Home, Tor e, se disponibile, GoodbyeDPI. Se GoodbyeDPI
Non va bene.
- **Modifica profili (`scripts/windows-edition.ps1`)**: rileva
Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC,
IoT e Server assegnano un livello e decidono quali moduli di indurimento sono applicati.
- **Indurimento per emissione (`scripts/apply-edition-hardening.ps1`)**: domanda
Registro Firewall, registro clienti DNS e audit di Defender (ASR / NP / CFA)
in Pro o più Controlla AppLocker, App Control, Creative Guard,
BitLocker, Hyper-V / Sandbox e Application Guard senza abilitarli; genera
`edition-hardening.report.json` e mantiene lo stato reversibile
`edition-hardening.state.json`. Ammetti `-DryRun`, `-Undo` e `-Edition`.
- Documentazione di rilascio **(`docs/EDICIONES-WINDOWS.md`)**: matrice completa
modificando, la spiegazione di Ethernet e casi speciali (solo IPv6, portali)
Cattivi, VPN, adattatori virtuali).

### Variazione

- **`install_fortress.ps1`**: nuovo `-EditionProfile` e
`-SkipEditionHardening` L'installatore mostra il profilo trovato, copia il
Modifica script e applica l'indurimento corrispondente dopo DoH da
browser.
- **`install_fortress.ps1`**: nuovo modificatore `-SkipDiagnostics` per
facile installazione eseguire il controllo finale dopo l'inizio
servizi, piuttosto che prima.
- Suite di sonda **(`scripts/test_fortress.ps1`)**: mostra come
Riepilogo di indurimento di Windows e editing senza alterare i controlli
esistente aggiunge controllo 17, che controlla che l'attuale IPv4 DNS
Punti di Windows a `127.0.0.1` in adattatori fisici attivi.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: riverire l'indurimento
modifica con `apply-edition-hardening.ps1 -Undo` prima di cancellare i dati.

### Corretto

- **Modulo Fage forzando un profilo di editing**: `-Edition Enterprise` a
Un team Pro ha attivato il rapporto Enterprise e a Home potrebbe attivare
registrazione firewall, client DNS e lo stesso rapporto, perché quelli
moduli dichiarati `Available = $true` e solo guardato il livello richiesto.
Ora l'edizione reale taglia sempre il profilo richiesto (`Tier` non supera mai
`DetectedTier`) e ogni modulo controlla anche il livello trovato, quindi un
Home Team non gestisce niente Pro, Pro niente sull'Educazione e nessuno di loro
Due relazioni Enterprise. Il profilo forzato sopra l'edizione
mostra come `(forzado, limitado a …)` con un avviso visibile.
- **accenti e simboli corrotti nella console**: Windows PowerShell 5.1
Ha scritto con la pagina del codice OEM e la Suite mostrata `T?nel`,
`Resoluci?n` e `???` in testa. Il nuovo aiutante
`scripts/console-utf8.ps1` fissa l'uscita UTF-8 del processo e caricata da
tutti gli script, così `COMPROBAR.cmd` e le esecuzioni dirette ora
display accenti e scudo correttamente senza toccare la configurazione di
sistema.
- Controllo di gestione **a `.cmd`**: `fltmc filters` è utilizzato con
il luogo di `net session`, questo è inaffidabile a Windows Home.
- **BOM UTF-8 negli script PowerShell**: aggiunto l'intestazione ai cinque
Gli script che non li hanno e il CI ora li verifica ad ogni corsa.
- Firefox **DoH (`harden-browser-doh.ps1`)**: lo `policies.json` è scritto
senza BOM, le copie `.fortress-bak` sono conservate prima di cambiare e `-Undo`
ripristinare quella copia o rimuovere solo `DNSOverHTTPS` senza eliminare altre politiche.
- Servizi **(`instalar-servicios.ps1`)**: AdGuard Home installa dal suo
propria cartella e script non manca più se Tor, AdGuard o GoodbyeDPI erano
e può essere ripetuto con certezza.
- **Documentazione**: L'output del modello di Readme riflette 16
controlli effettivi, la descrizione dei risolutori coincide con
modello e avviso del decoy sono documentati come `AVISO`, e non come `FAILED`.

## [2.0.1] - 2026-11-24

### Corretto

- **pacchetto di rilascio completo**: Il flusso di lavoro ha copiato cartelle con un
elenco manuale e ZIP 2.0.0 è uscito senza `docker/` e `.github/`
(50 voci di 62). Ora usiamo `git archive`, che esattamente blocca il
file versi e non può essere dimenticato nulla.

## [2.0.0] - 2026-11-24

Consolidamento della produzione e migliori correzioni di produzione e produzione
privacy eccezionale. Nulla viene cancellato: La storia dell'1,0 funziona ancora.

### Aggiunto

- **Failsecure Network (`scripts/failsafe-dns.ps1`)**: controllare ogni due minuti
con sonda TCP alla porta 53. Reinstate `127.0.0.1` e regole anti-escape se
AdGuard ha risposto e si è trasferito in emergenza (pubblico DNS e off Rules) altrimenti.
Non passare mai su un DNS alieno alla fortezza e sostenere `-DryRun`, `-Trace` e `-Restore`.
- **Ritiro dei segreti (`scripts/harden-env-acl.ps1`)**: rimuove l'eredità
da `config/.env`, lasciare solo SISTEMA, Amministratori e il proprietario, e salvare
L'ACL originale con `-Restore`.
- **Nodo portatile verificato (`scripts/bootstrap-node-portable.ps1`)**: scaricare
lo ZIP ufficiale, controlla SHA256 contro `SHASUMS256.txt` e lo lascia a
`<fortress>\node` senza toccare il registro (previene l'errore 1603 di MSI).
- **Robuster pitcher**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` e `ocultar_decoy.vbs` risolvono le rotte e `node.exe`
portatile, anche quando il cane dell'orologio li gestisce come SISTEMA.
- **DoH del browser disabilitato (`scripts/harden-browser-doh.ps1`)**: politiche politiche
da Chrome, Edge e Firefox in modo che AdGuard Home con `-Undo` non saltare.
- **`AI_MODE` alla sentinella**: `off`, `local` (Olama), `aggregate` (hash con
sale per impostazione predefinita) e `full`. A `aggregate` il dominio non esce mai dalla squadra.
- **Expand anti-leakage regole**: 853 / TCP (DoT) e 5353 / UDP
(mDNS) così come 53 / UDP e 53 / TCP.
- Suite **con 16 controlli**: `.env` ACL, regole 853 / mDNS, freschezza
Battito cardiaco, task Failsecure, politiche DoH e integrità binaria.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: Undo compiti, regole,
DNS, policy e ACL con `-DryRun` e `-RemoveData` opzionale.
- **Unitary senza test di rete (`tests/*.test.js`)**: entropia, apex, beaconing,
scrittura locale e euristica con `node --test`.
- **CI reale**: Flusso di lavoro PowerShell (syntax + PSScriptAnalyzer), Node
(syntax + test), invarianti di configurazione, gitleaks, actionlint e
Markdownlint. Uscita automatica per tag con `SHA256SUMS`.
- **Template**: problemi di bug e aggiornamento, modello PR, `CODEOWNERS`,
`dependabot.yml`, `NOTICE` di terze parti e `docs/LIMITS.md`.
- **Profilo Docker / Linux** in `docker/` (AdGuard Home + Tor) e `docs/LINUX.md`.

### Variazione

- **Watchdog senza loop di rilancio**: controlla le credenziali e `AI_MODE`
prima di iniziare il sentinel, rilevare lanciatore volante e applicare un
5 minuti di raffreddamento. Elimina le perdite dai processi `wscript` osservati
produzione (188 processi).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copie
di nuovi script, registrazione di Failsecure e ACL di `.env` a
fine di installazione.
- **`torrc.template`**: `IsolateSOCKSAuth` a `SocksPort` e `ClientUseIPv6 0`
per evitare interruzioni di circuito silenziose.
- **Suite**: da 10 a 16 assegni e fino ad oggi intestazione.

### Corretto

- **pulce di lettura segreta**: L'ACL ereditato da `config/.env` incluso un
Applicazione contenitore SID (`S-1-15-3-...`) e permesso di leggere il
Gemini e la password del pannello per le applicazioni imballate.
- **Sentinel senza credenziali**: non più relega in un loop infinito notificare a
e aspettare cinque minuti.
- **`AI_MODE=aggregate` senza codice**: cade a euristica locale invece di
Non sono riuscito.

## [1.0.0] - 2026-09-30

### Aggiunto
- **Tunnel Tor SOCKS5 by Upstream (`AdGuardHome.template.yaml`)**: Routing rigorosamente tutte le richieste a monte DNS al proxy SOCKS5 locale di Tor (`[https://...] socks5://127.0.0.1:9050`), assicurando che DoH risolva mai l'indirizzo IP effettivo.
- Suite diagnostica estesa **a 10 test (`scripts/test_fortress.ps1`)**: Monitoraggio automatico della porta 53 UDP, proxy SOCKS5 Tor (9050), Tor nativo DNS (5350), risoluzione locale, mappatura IP virtuale `.onion`, blocco dGA / telemetria, driver GoodbyeDPI, A sentinel, generatore di decoy e stato SharedAccess.
- **Heartbeat and Resilience at Watchdog (`scripts/watchdog.ps1`)**: loop centrale protetto da eccezioni non controllate con file `watchdog.heartbeat` per l'audit dei cicli persi e supporto di rotazione del circuito Tor (`SIGNAL NEWNYM` alla porta 9051 via `TOR_CONTROL_PASSWORD`).
- **Verificazione iniziale e piscina comune del sedile (`scripts/decoy_dns.js`)**: Monitoraggio iniziale della connettività `127.0.0.1` con backoff esponenziale e diversificazione del traffico con un pool misto (70% accademico / 30% traffico web popolare) per mitigare l'impronta digitale.
- **Politica di repository**: Addendum `SECURITY.md` con una procedura di divulgazione responsabile e `CONTRIBUTING.md` con standard di codifica UTF-8 con BOM e TypeScript / JavaScript stdlib.
- **Documentazione di reversibilità**: Nuova sezione `docs/WINDOWS_PORT_53_FIX.md` che dettaglia i passaggi per ripristinare la configurazione originale di Windows e il servizio `SharedAccess`.

### Variazione
- Parametro portatile **(`tools/*.js` e `launchers/*.vbs`)**: Sostituzione di `C:\AdGuardHome` Hardcoded Roads di `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` e Dynamic Roads Resolution di `FileSystemObject` a tutti i lanciatori silenziosi VBScript.
- ottimizzazione **Tor (`config/torrc.template`)**: Impostazione `MaxCircuitDirtiness 1800` (30 minuti per evitare l'eccessiva scarica del circuito), abilitazione `ControlPort 127.0.0.1:9051`, istruzioni di crittografia `HashedControlPassword`, anti-censorship (`UseBridges`) e documentazione di tutte le direttive.
- Metodi del pacchetto **(`package.json`)**: Definizione di `"engines": { "node": ">=18" }`, controllare gli script, avviso di informazioni a `postinstall`, link a repository, bug e autopage.
- **arbitrato di porto sicuro 53 (`scripts/watchdog.ps1`)**: Elenco bianco dei processi autorizzati (`dnscache`, `svchost`, `wslhost`, `wslrelay` e `AdGuardHome`) per evitare terminazioni accidentali di servizi di sistema operativo essenziali.
- **client HTTP Stolen (`scripts/ai_dns_guard.js`)**: agenti HTTP / HTTPS dedicati (`keepAlive: false`, `maxSockets: 4`), distruzione forzata di prese con connessione o timeouts miscarriages e cattura di `SIGINT` / `SIGTERM` segnaletica per l'arresto ribaltato.

### Corretto
- Codificazione **UTF-8 con BOM negli script PowerShell**: Conversione di `install_fortress.ps1`, `watchdog.ps1` e `test_fortress.ps1` a UTF-8 con il formato BOM (`0xEF, 0xBB, 0xBF`), risolvendo l'errore sintetico di blocco a Windows PowerShell 5.1.
- **Eliminazione della Mutazione Distrusore di `ServiceDll`**: La modifica di `ServiceDll = ipnathlp.dll.disabled` all'installatore è stata eliminata adottando una chiara soluzione basata su `IcsDnsEnabled=0` e lo smaltimento delle tigri non degradate.
- Lavorazione **di `.env`**: Parser migliorato di espressioni regolari di variabili ambientali per omettere commenti e citazioni chiare nei valori.
