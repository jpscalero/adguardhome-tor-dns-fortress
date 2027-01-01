# fortezza DNS - note di versione

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Questo file alimenta il corpo del rilascio (`body_path` at
> `.github/workflows/release.yml`). **rimane senza numero di versione**: e
> flusso di lavoro calcola `# Fortaleza DNS <tag>` e lo mette prima, quindi un rilascio
> nuovo non eredita mai il numero del precedente.

Base `2.2.2` → `2.3.0` evoluta nella **`3.0.0`** verso una piattaforma unificata di **Privacy DNS, Evasione Anticensura, IA/XDR 100% Locale e NIDS Perimetrale**: `INSTALAR-TODO.cmd` scarica AdGuard Home, Tor e GoodbyeDPI con SHA-256 + Authenticode, configura il pannello via API senza esporre password nella CLI e integra Snort IDS (76 regole) e Fortress XDR Locale v4.5.2.

## 3.0.0 — Fortezza DNS + Fortress XDR Locale v4.5.2 + Snort 76 regole + CI CodeQL v4

- **Fortress XDR Locale v4.5.2 (`fortress-xdr/`):** motore XDR loopback (`127.0.0.1:18443`, Bearer 256-bit) con 4 modelli ONNX (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), verifica SHA-256 fail-closed, 400 regole Sigma, YARA lazy (TTL 120 s), lettore **Sysmon nativo `wevtapi.dll`**, **JA4 in streaming (`tshark`)**, rilevatore **DNS Bypass** (Sysmon 3 vs 22 + cache `Dnscache`), **Memscan RWX** HVCI, **Grafo Temporale** anti-FP e **LLM 8B su richiesta** (`Foundation-Sec-8B` + Avvocato del Diavolo) con pulizia orfani e **0 MiB VRAM a riposo**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 segnali locali (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), allowlist (`ai_dns_feedback.js`), triage (`ai-fortress-triage.ps1`) e ponte verso Fortress XDR con privacy HMAC predefinita.
- **Snort IDS ampliato a 76 regole (`SID 1000001`–`1000133`):** +20 regole ASCII validate con `snort -T` (DoH bypass TCP/UDP/SNI, DNS tunneling, fuga `.onion`, C2 Cobalt Strike/Sliver/IRC, movimento laterale WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI e raffiche NTP) con filtri `event_filter` in `threshold.append`.
- **Hardening ACL e resilienza:** rimozione dei SID espliciti residui (`S-1-5-21-...`) in `Grant-Acl` e `Set-FortressPathAcl`, Watchdog v3.1 scaglionato e rotazione reattiva in `doh-tor-bridge.js`.
- **Qualità, CI e documentazione:** **174 test** (`140` guard + `11` IA + `3` admin + `20` XDR pytest), CI 7/7 su Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, documentazione rinnovata in 12 lingue, Wiki v3.0.0 completa e **28 RFC Issue (`#6`–`#33`)** in 5 Milestone (`v3.1` → `v5.0`).

## 2.3.0 — audit integrale 3–4k: release consolidata

- **Sintesi**: la release 2.3.0 riunisce le fasi 3, 4 e 4b–4k dell'audit integrale (oltre 12 commit) e pubblica le correzioni F-01..F-31: privacy fail-closed, permessi per ambiti, concorrenza con lock globali, Snort rafforzato, DoH IPv6 in nftables, distribuzione verificata e documentazione in 12 lingue.
- **Bug corretti (raggruppati)**: sicurezza e privacy (nessun fallback silenzioso, validazione HTTP 2xx, sanificazione e isolamento SOCKS); failsafe e lock (fail-closed, mutex globali, watchdog e analizzatore separati); ACL e distribuzione (ACL rigorosa, `$LASTEXITCODE`, `verify_snort.ps1` e `uninstall_fortress.ps1` copiati da `install_fortress.ps1` e `setup-snort.ps1`); Snort (threshold, mutex, regole affinate e falso `2147946720` ignorato solo con il watcher in esecuzione); qualità (CI, PSSA con 0 bloccanti, i18n anti-stub e validatori).
- **Cambi di comportamento rilevanti**: failsafe fail-closed per impostazione predefinita (`FAILSAFE_ALLOW_FAILOPEN=1` per l'emergenza); ACL di `C:\Snort` per ambiti; lock `Global\` senza `Users`; `nftables-fortress.sh` blocca DoH IPv6 su 443 TCP/UDP; la distribuzione copia `verify_snort.ps1` e `uninstall_fortress.ps1`; PSScriptAnalyzer senza bloccanti.
- **Note di aggiornamento**: l'host mantiene la versione 2.2.10 di `integrity-check.ps1` e degli script distribuiti; la prossima distribuzione sincronizza la 2.3.0 e rigenera il manifest. Nuovi file: `config/public_suffix_list.dat` e `verify_snort.ps1` distribuito. Restano rinviati F-25 (digest Docker), F-26 (rischi inerenti), F-36 (pulizia) e 4k-mini-3 (4 osservazioni minori).

## 2.2.10 - chiusura di un audit: Password del pannello, ACL temporaneo e traduzioni complete

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` scrive già la password effettiva (`$panelSecret`), cancella la memoria e scrive solo dopo una `icacls` verificata Se l'ACL fallisce, cancella il file e interrompe.
- **`snort-notify.ps1`**: `.curlcfg` ACL con SID reali (`S-1-5-32-544` invece di `S-1-5-32-519` non esistente), creato vuoto, corazzato e verificato con `$LASTEXITCODE` prima di scrivere credenziali `notify.env` pure.
- **`lint:ps`**: esclude `.git`, `node_modules` e `dist` CI allinea parseus, BOM e PSSA con lo stesso filtro.
- **`test_fortress.ps1`**: pausa finale con esecuzioni interattive e parametro `-Pause`.
- **i18N reale**: `check-i18n.py` blocca i riassunti e richiede la parità di sezioni, lunghezza e versione. 12 famiglie tradotte in 12 lingue e completa Wiki in 12 lingue.
- **Operazione**: Hashes SHA-256 100% identico tra re e `C:\Snort` (`.gitattributes`-set EOL CRLF) Reietto e documentato `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 firmato documentato contro pin v1.0.0 Regrown manifesto.

## 2.2.10 - audit completo: Privacy chiusa, installatore verificato e 12 lingue

- **Snort notifica fallito - chiuso**: con Tor attivo non ci sono fallback silenzioso a `https-direct` Proprio con `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Ripensando con `--max-time 8`, le credenziali rotative Socks, il cooldown degli anni 60 e `[WARN]` hanno sempre disegnato.
- Installatore **controllato**: Set SHA-256 per AdGuard Home v1.0.0, Tor 16.0.4 e GoodbyeDPI 0.2.2 Mandatory Authenticode da `AdGuardHome.exe`'s signatory Fatal fail with code 1.
- Segreti **al di fuori della** CLI: password di file elettronici con ACL esclusivo e distrutto a `finally` Immediatamente restrittivo ACL a `PANEL-CREDENCIALES.txt` e `.env`.
- **tollerante al sicuro**: Sonda DNS UDP reale con 6.5 s di timeout, reattempts e controllo di servizio / SOCKS prima di aprire regole anti-escape.
- **Snort unificato**: 55 regole sintonizzate, NSSM e `snort-notify.log` rotazione del registro, mutex orologio cane / `Snort_Health`, `verify_snort.ps1` e `snort-manager.ps1` allineati con `snort-fortress` v1.1.1.g.
- **Qualità**: CI con BOM universale, blocco PSSA, controllo versione, link e i18N 21 famiglie documentarie in 12 lingue e aggiornato Wiki.

## 2.2.9 - `test_fortress.ps1` si eleva e smette di dare errori falsi

- **Test autoelevazione (`scripts/test_fortress.ps1`)**: se eseguito senza il permesso di un amministratore, controllare il ruolo (`WindowsPrincipal.IsInRole`) e rilanciare in una finestra elevata con UAC (`Start-Process -Verb RunAs`, `-NoExit` per preservare l'output). Se l'UAC viene annullato, indicare utilizzando `COMPROBAR.cmd` o PowerShell come amministratore. Prima, l'ACL di `C:\AdGuardHome` ha provocato "accesso respinto" e falsi errori ai controlli 14, 16, 20, 21 e 23 (21 / 28) anche se l'apparecchiatura era ok.
- **Check 16 più sicuro**: utilizzare `$env:FORTRESS_DIR` (per impostazione predefinita `C:\AdGuardHome`) e `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` per evitare l'aborto con il permesso.
- Audit **e Changelog**: trovato H8 a `AUDITORIA.md` / `AUDITORIA.en.md` e correzione documentata a `CHANGELOG.md` / `CHANGELOG.en.md`.
- **Check**: `test_fortress.ps1`**28 / 28**alto, `integrity-check.ps1 -Verify`**49 invariato** e collettori e copie di base rigenerate `integrity-check.ps1 -Create` CI e CodeQL in verde.

## 2.2.8 - Stronger Snort e direttore completo

-  **55 regole locali (`config/local.rules`, `extras/snort/local.rules`)**: 23 nuove regole (`SID 1000090` – `1000112`) per SSH / RDP forza lorda, scansioni ICMP e inondazione, accesso remoto da fuori della LAN, Telnet / FTP / SMB / RDP / VNC / SSDP a Internet, porte backdoor / C2 (`1337, 4444, 4445, 6667, 31337`), grande esfiltrazione ICMP, user-agents (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) e download `.exe` / `.ps1` / `.bat` da HTTP.
- **meno popolare**: `HOME_NET` include il multicast locale `224.0.0.0/4` e LAN SSDP / UPnP (`239.255.255.250:1900`) che segnano la fermata `1000100`. Nuovi filtri `event_filter` per tutti i DII.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: Menù 12 opzioni (status, avvisi, regole e ricerca da SID, configurazione, verifica, servizio, rotazione, notifiche ntfy, integrità, report completo, attività e assistenza dettagliata) e modalità diretta `-Opcion N`.

## 2.2.7 - Monitoraggio del rumore con le regole Rev 3

- **`verify_snort.ps1`**: Prova RDP su `$LOCAL_IP:3389` a Loopback (`SID 1000040`), invia `Host: wpad` per `SID 1000071` e controlla `SID 1000072` (`/wpad.dat` a `http_uri`).
- **Regole unificate (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 regole a ASCII con `$GATEWAY_IP` invece del router IP fisso.

## 2.2.6 - DNS senza tagli quando Tor non riesce

- **Failsecure con sonda DNS effettiva (`scripts/failsafe-dns.ps1`)**: controllare che AdGuard Home non solo apre la porta 53 ma risolve anche nomi reali (UDP 53 a `127.0.0.1`). Se ha risposto ma non ha risolto (DoH / Tor bridge), modalità di emergenza attivata con DNS pubblico (`1.1.1.1` / `1.0.0.1`) e regole anti-leaking disabilitate. Tornare a `127.0.0.1` da solo e reagire alle regole.
- **Watchdog riavvia Tor se la sua uscita fallisce (`scripts/watchdog.ps1`)**: dopo 2 audit seguiti con l'uscita di Tor Fall (anche se la porta 9050 rimane aperta), resettare il servizio `tor` con un'attesa di 5 minuti tra riavviamento.

## 2.2.5 - Installazione in un passo per principianti

- **Un singolo doppio clic (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: Un lanciatore con UAC esegue 8 passaggi, scaricare AdGuard Home, Tor Expert Bundy e GoodbyeDPI dalle sue pagine ufficiali, applicare la fortezza, installare i servizi e controllare il risultato. Snort e' facoltativo e si chiede alla fine. Se manca, mostrare la guida e non perdere.
- **Componenti e credenziali automatiche (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: download idempotent e l'estrazione di componenti (`-SoloLista`, `-Force`) e la creazione utente e la password del pannello da `/control/install/configure`, senza browser.
- **Password al di fuori dei registri**: `instalar-todo.log` non contiene più la password del pannello. Resta solo a `C:\AdGuardHome\PANEL-CREDENCIALES.txt` e `config\.env`.
- **`LEEME-PRIMERO.txt`** con 4 passaggi di installazione e `scripts/instalar-snort-opcional.ps1` con `extras/snort/`.

## 2.2.4 - Snort 2.9.x Win64 IDS nativo di Windows 11

-  **Distribuzione e regole parametrizzate (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: rilevamento passivo a NIC fisico tramite Npcap coesistere con `WinDivert` (GoodbyeDPI) con 27 regole (`SID 1000001` – `1000081`) per domini monitorati, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS e WPAD.
- **Persistenza, notifiche e funzionamento (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` servizio, `ntfy` informazioni con DPAPI cipher usando Tor SOCKS5 con *tasso-limitazione* e sanitizzazione IP, `alert.ids` rotazione, suite con 1 clic e completa conversione.

## 2.2.3 - AdGuard Home v1.0.0 verificato e Failsafe compito senza preavviso falso

- **Bootstrap ufficiale AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: scaricare o aggiornare automaticamente `AdGuardHome.exe` a `v1.0.0` controllando il suo SHA-256 ufficiale (con rollback e `--check-config` senza toccare `AdGuardHome.yaml` e `.env`) e aggiornare l'immagine Docker a `adguard/adguardhome:v1.0.0`.
- **Check 14 (`AdGuardHome_Fortress_Failsafe`)** correzione: aggiunge il grilletto `-AtStartup` + `-RepetitionDuration`, i fuochi funzionano prima durante l'installazione e gestisce `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) a `scripts/test_fortress.ps1` per raggiungere `28/28` alla prima installazione.

## 2.2.2 - Correzione complessiva di bug e Roadmap 5.0.0

- **Profilo `privacy` operazione firewall non conflitto**: Impostazione automatica del profilo in Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) e supporto `--unbound-uid` in Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-reeling e `deny-any: yes` regole a Unbound, `NumEntryGuards 1` e `MaxCircuitDirtiness 600` a Tor e anti-DoH / WebRTC politiche per**Brave** con Chrome / Edge / Firefox.
- **Sentinel AI e** Seer: `data/checked_domains.json` mantiene HMAC hashes con 24 ore TTL (con domini chiari), quarantena temporanea (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), nuova `scripts/audit-filter-lists.ps1` e `decoy_dns.js` con `crypto.randomInt`.
- Lanciatori **e Docker**: Rifiutato `PATH` ricerca cieca da `.cmd` / `.vbs` contenitori di lanciatore con `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` e `adguard/adguardhome:v0.107.80`.
- **Documentazione e Roadmap**: Unified Spanish `SECURITY.md`, `.gitattributes`, GitHub's Wiki senza `ipnathlp.dll.disabled` e nuovo [ROADMAP-5.0.0.md](ROADMAP-5.0.0.it.md) per sostituire le vecchie roadmap.

## 2.2.1 - Rivestimento crittografico, DoH / Tor privacy e supply chain

- **Bridge DoH / Tor (`scripts/doh-tor-bridge.js`)**: Senza intestazione `User-Agent`,
*EDNS0 pavimentazione* in blocchi a 128 byte (`--padding-block`, RFC 8467) e
rotazione periodica RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * `ControlPort 9051` protetto (`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1`: `CookieAuthentication 1` per impostazione predefinita con supporto
Cookie automatico / password utilizzando `Get-FortressTorAuthCommand`.
- * * blocco anti-bypass DoQ / IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh` `853/UDP` e
`443` TCP / UDP direttamente alla nota risoluzione DoH pubblica.
- * * Segreti `.env` con DPAPI (`scripts/protect-env-secrets.ps1`) e Gemini via
Tor (`scripts/ai_dns_guard.js`) *: Protezione del riposo con `DPAPI:<base64>`
(`LocalMachine`) e `AI_USE_TOR=1` *non sono riusciti a chiudere* per le chiamate API Gemini.
- **Integrity Authenticode (`scripts/integrity-check.ps1`) e catena di fornitura CI**:
SHA-256 collettore esteso a binari critici con controllo
Authenticode, GitHub Actions impostata da SHA immutabile, analisi **CodeQL**,
**SLSA Provenance** atstation in releases and Mermaid validator in CI.
- Suite **con 28 controlli**: aggiunge il controllo 28 (`ControlPort` autenticato e
`DOQ_853` / regole `DOH_IPs`).

## 2.2.0 - Network e Tor Linkage

- **Puente Tor assistito (`scripts/tor-bridges.ps1`)**: lettura bootstrap
di `ControlPort 9051` (`-EnsureControl`) e di persistenza `firstFailureAt`
applicare `snowflake` o `obfs4` convalidando in precedenza con `tor.exe --verify-config` e
con Reversion `-Undo`.
- **Ritiro a monte (`scripts/rotate-upstream.ps1`)** verificato: opt-in
(`UPSTREAM_ROTATION=1`, compito quotidiano `AdGuardHome_Fortress_UpstreamRotate` a
04: 00), DNSSEC (`AD`), rigidi invarianti YAML, `--check-config`
e rollback automatico al porto 53.
- **Exterior opt-in (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` o loopback) e Telegram (TLS 1.2 +) solo attrezzature / livello / codice / ora
UTC senza query e dati di raffreddamento `ALERT_MIN_INTERVAL`.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`)** leak: tavolo
fortezza ` por UID numérico de Tor (` --tor-uid N `), ` --regata ` y ` --check '.
- Suite **con 27 controlli**: aggiunge 24-27 controlli (`privacy`, avvisi opt-in,
ponte / uscita Tor e rotazione non azionata).

## Plate 2.1.0 - L'email esce dal server DNS

- **Retirement Mail Canal:** vengono eliminati `alert-email.ps1`, configurazione
Messaggi SMTP e `.eml`. La posta e' una questione separata. L'analizzatore
registrare i suoi avvisi a `data/analyzer-events.jsonl` e `analyzer.log`.
- **Analizzatore:** scompare `-NoEmail` e
Lo stato di JSON e' ancora lo stesso.
- **Suite:** rimane a 23 assegni.

## Parch 2.0.6 - analizzatore e posta privata

- **Analizzatore in tempo reale:** compito `AdGuardHome_Fortress_Analyzer` ogni
minuto stato `data/analyzer-state.json`, eventi `data/analyzer-events.jsonl`
e registrare `analyzer.log`. Servizi di riforma, DNS, firewall e upstream Reboot
AdGuard dopo due malfunzionamenti e lascia traccia di ogni riparazione.
- Ponte opzionale **5336:** è richiesto solo se YAML lo dichiara. Il profilo
attualmente utilizzando Tor DNSPort `127.0.0.1:5350` Un ponte legacy rotto non blocca più
Watchdog e controllare 23.
- **posta privata:** SMTP TLS con DPAPI e `.eml` locale con ACL
Privato. `config/alert-email.json` è fuori Git senza server SMTP,
Mittente e destinatario non hanno consegna esterna, solo messaggio locale. Non lo so.
non include credito o account nel pacchetto.
- **Suite:** rimane 23 controlli. Il 23 accetta 5350 o il ponte
Secondo l'impostazione a monte.

## Piatto 2.0.5 - verifica e chiusura

La suite completa è tornata a **23 / 23** su Windows 11. Il battito cardiaco è stato corretto
e ACL di watchdog, accesso a manifesto, NetBIOS eccezionale e test
Che possano dare falsi positivi. Tutte le prove sono a
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.it.md).

- **Finale DNS:** `127.0.0.1`. DHCP è stato testato con regole anti fuga aperte e
Il router `192.168.0.1` ha respinto le consultazioni. Failsecure mantiene `127.0.0.1`
in modo da non rompere Internet.
- Script **: Le patch monouso** sono state consolidate in
`repair-system.ps1` `test-dhcp-mode.ps1` rimane come una diagnosi con
restauro automatico.
- **Test:** Suite Riforma Esibizioni 1 con qualsiasi lino o avviso t
serrare i controlli di legature esterne, Tor output, Failsafe attivato,
e manifesta.

## La cosa più importante

- **(Unbound)**: Profilo `privacy` che si risolve da
La radice con DNSSEC locale senza Quad9 o Cloudflare. Nessun terzo vede il modello
Consultazione. Richiede di scaricare Unbound ufficiale di ZIP e verificarne
SHA256 L'installatore non scarica binario con una faccia cieca.
- **Bridge DoH / Tor**: AdGuard Home parla con `127.0.0.1:5336` il ponte
(`doh-tor-bridge.js`) sale da `127.0.0.1:9050` a Quad9 DoH. Riforme
produzione di `http_proxy`, che non copre dnsproxy DNS. Senza
fallback diretto Se il ponte scende, il DNS è chiuso.
- **Profili DNS commutabili**: `tor` (per impostazione predefinita), `speed`, `censorship` e
`privacy`. Il blocco `FORTRESS-UPSTREAM` è riscritto con schienale,
`--check-config` e validazione automatica del rollback. Il vecchio YAML senza
i marcatori sono migrati mantenendo filtri, utenti e altre chiavi.
- **piastra anti-handling**: ACL non letto, recupero automatico da
servizi, guarda cane con ripetizione ogni 5 minuti, guardia ogni 10 minuti,
Regole in arrivo per pannello / SOCKS / Control / DNSPort / Unbound e SHA256 colletto
con restauro di script.
- **privacy browser**: Firefox con un'impronta digitale uniforme (zona temporale)
UTC, lingua in -US), cookie isolati e disabilitati WebRTC Chrome / Edge senza
cookie di terze parti e WebRTC diretto. Reversibile.
- **Harden protocolli locali**: LLMNR, NetBIOS su TCP / IP, WPAD e
SMBv1 (server e client) disabilitato con stato reversibile e `-Undo`.
Chiudere il nome avvelenamento e NTLM indietro sulla LAN.
- **Rilasciare 2.0.2 Affidabile**: `workflow_dispatch` richiede un tag esistente, fa
checkout esatto, rifiuta rami, calcola il titolo e verifica che ZIP
contiene tutti i file versioned. Un lavoro CI ripete quel confronto
Ad ogni spinta.
- Suite **con 23 controlli**: comprende ponte e assenza di
Collegamenti diretti AdGuard DNS.

## Installazione

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Profilo attuativo (opzionale, consigliato se la vostra priorità è la privacy):

```powershell
# 1. Descarga el ZIP oficial de Unbound para Windows y calcula su hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Despliega el resolutor (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Activa el perfil y reinicia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Per tornare al profilo DoH di Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Aggiornamento da 2.0.4 / 2.0.2 / 2.0.3

1. Copia `config/.env` (non perdere).
2. Esegui il programma di installazione; mantiene `AdGuardHome.yaml` esistente ma `-Force`.
3. Aggiungi `DNS_PROFILE=tor` al tuo `.env` (o lascia scrivere il profilo). The
installer migra il blocco DNS e registra automaticamente il ponte.
4. Eseguire `scripts\protect-fortress.ps1` per applicare ACL, Guardian e
Un manifesto di integrità.
5. Riavviare e controllare con la suite a 23 punti.
6. Se si aggiorna da 2.0.2 o 2.0.3, eseguire
`scripts\harden-network-protocols.ps1` e `scripts\repair-system.ps1`
(L'installatore attualmente copia e applica l'indurimento).
7. Riavviare per completare NetBIOS / SMBv1 Rerun Suite e la domanda
Uscita 0 con 23 / 23.

## Verifica del pacchetto

Lo ZIP viene generato con `git archive` e il flusso di lavoro si confronta con
`git ls-tree -r --name-only <tag>`: se un file manca o rimane, rilascio
Non sono riuscito. Controlla la sua integrità:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Storia dell'imballaggio

- **2.0.6** - Ritiro di posta privata da analizzatore di progetto DNS e Suite
Nessun cambiamento funzionale.
- **2.0.5** - analizzatore in tempo reale, SMTP / DPAPI posta privata con `.eml`
ponte locale, opzionale 5336 e 23 controlli adattati a 5350 a monte.
- **2.0.4** - verifica completa 23 / 23, ACL / Heartbeat, collettore, NetBIOS e
test rigorosi Ritiro. DNS finale `127.0.0.1` approvato dopo
controllare che il router rifiuta DHCP-DNS.
- **2.0.3** - patch di sicurezza dei protocolli locali (LLMNR, NetBIOS, WPAD
e SMBv1) e DoH / Tor bridge per chiudere la perdita DNS dnsproxy con
controlli 22 e 23 della suite.
- **2.0.2** - manuale di rilascio validato per tag, corpo calcolato, ZIP confrontato
con un albero versioned e debito chiuso di 2.0.1 (escluso `v2.0.0`,
richiedono autorizzazioni di deposito).
- **2.0.1** - il 2.0.0 ZIP era incompleto (50 di 62 file) perché il
cartelle copiate del flusso di lavoro con un elenco manuale. Ora usare `git archive`.
- **2.0.0** - prima versione con profilo Failsecure, `AI_MODE` e Docker.
