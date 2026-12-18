# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Tutte le modifiche rilevanti a questo progetto saranno documentate in questo file.

Il formato è basato su [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
e questo progetto aderisce al [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.2.3] - 2026-12-14

### Aggiunto

- **Integrazione nativa IDS Snort 2.9.x Win64 su Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Cattura IDS passiva sulla scheda di rete LAN fisica tramite Npcap (`LoopbackSupport=1`, `checksum_mode: none`), in coesistenza con `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) e `tor` (`127.0.0.1:9050`).
  - 27 regole locali (`SID 1000001`–`1000081`) che coprono domini monitorati, ping ICMP LAN, scansioni Nmap (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`), RDP (`:3389`), leak DNS/DoT in uscita al di fuori di AdGuard/Tor, protocolli di rilevamento locale (mDNS/LLMNR/NBT-NS) e attacchi WPAD.
  - Servizio Windows persistente `SnortIDS` tramite NSSM, monitoraggio autoriparante in `scripts/watchdog.ps1`, rotazione automatica dei log (`snort-logrotate.ps1`), verifica in 1 clic (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) e rollback pulito (`revert_snort.ps1`).
  - Watcher push `ntfy` ad alta entropia protetto da DPAPI (`LocalMachine`) instradato su Tor SOCKS5 (`snort-notify.ps1`) con rate-limiting per SID, raggruppamento dei burst e sanitizzazione degli endpoint IPv4/IPv6.

## [2.2.2] - 2026-12-02

### Aggiunto

- **Bootstrap di AdGuard Home `v1.0.0` verificato con SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: installa o aggiorna automaticamente `AdGuardHome.exe` alla versione `v1.0.0` dopo aver verificato il checksum SHA-256 ufficiale della release, mantenendo intatti `AdGuardHome.yaml`, `.env` e `data/` con validazione `--check-config` e rollback.

### Modificato

- **Stack Docker aggiornato ad AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: aggiorna la versione fissata `adguard/adguardhome:v0.107.80` a `adguard/adguardhome:v1.0.0` e `fortress-tor:2.2.2`.

### Risolto

- **Falso `WARNING` nel controllo 14 dell'attività pianificata Failsafe (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: aggiunge `-AtStartup` e un `-RepetitionDuration` di 3650 giorni ad `AdGuardHome_Fortress_Failsafe`, ne avvia la prima esecuzione durante l'installazione e gestisce esplicitamente `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) nel controllo 14 segnalando i codici di uscita esadecimali sui guasti reali.

## [2.2.1] - 2026-12-01

### Risolto

- **Compatibilità del firewall per il profilo `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: impedisce alle regole globali in uscita sulla porta 53 di bloccare `unbound.exe` in modalità ricorsiva, attivando/disattivando regole specifiche del profilo (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` e `--unbound-uid` su Linux).
- **Criteri del browser Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: impone `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` e `WebRtcIPHandlingPolicy` sotto `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`.
- **Hardening dei template di AdGuard Home e Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: disabilita `hostsfile_enabled` e `handle_ddr`, riduce `statistics.interval` a `24h` e aggiunge a Unbound la protezione dal DNS rebinding (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` e `harden-short-bufsize: yes`.
- **Allineamento dei valori predefiniti di Tor (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min allineati a `IsolateSOCKSAuth`), rimuovendo la sovrascrittura ignorata `CircuitBuildTimeout 10`.
- **Cache solo HMAC e quarantena con TTL in AI Sentinel (`scripts/ai_dns_guard.js`)**: archivia digest HMAC con salt e scadenza a 24 ore in `data/checked_domains.json` (migrando automaticamente gli array in chiaro legacy) e applica blocchi limitati con scadenza (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Auditor delle liste di filtri esterne (`scripts/audit-filter-lists.ps1`)**: ispeziona le liste di terze parti memorizzate nella cache in `data/filters` alla ricerca di inserimenti `$dnsrewrite` imprevisti o sovrascritture nella lista consentita `@@`.
- **Jitter decoy con CSPRNG (`scripts/decoy_dns.js`)**: sostituisce `Math.random()` con temporizzazione a distribuzione triangolare tramite `crypto.randomInt`.
- **Launcher protetti da dirottamento del PATH (`launchers/*.cmd`, `launchers/*.vbs`)**: abbandona la ricerca semplice di `node` / `node.exe` nel PATH a favore di percorsi di installazione assoluti affidabili (fail-closed).
- **Stack Docker rafforzato (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: aggiunge `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, la versione fissata `adguard/adguardhome:v0.107.80` e `fortress-tor:2.2.1`.
- **Trasparenza della documentazione, EOL e sincronizzazione Wiki GitHub (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` deterministico per LF/CRLF, `SECURITY.md` interamente in spagnolo, documentazione esplicita dell'esposizione verso l'ISP del profilo `privacy` (`53/UDP`) e degli upstream `Quad9 + Cloudflare` (`DOH_UPSTREAMS`), oltre alla sincronizzazione della Wiki che rimuove le modifiche non sicure a `ServiceDll`.

### Modificato

- **Nuova Roadmap unificata fino alla `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: rimuove i file obsoleti `docs/ROADMAP*.md` e `docs/ROADMAP-3.0.0*.md` e pianifica ogni livello di sicurezza con criteri di uscita verificabili (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Aggiunto

- **Privacy rafforzata del bridge DoH/Tor (`scripts/doh-tor-bridge.js`)**: rimossa
  l'impronta univoca `User-Agent`, aggiunto il padding EDNS0 RFC 8467 in blocchi
  da 128 byte (`--padding-block`) per offuscare la lunghezza delle query dentro TLS/HTTP2
  e aggiunta la rotazione periodica delle credenziali SOCKS5 RFC 1929 (`IsolateSOCKSAuth`,
  `--circuit-rotation-ms`, predefinito 10 min).
- **Autenticazione obbligatoria su `ControlPort 9051` di Tor (`config/torrc.template`,
  `scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
  `scripts/watchdog.ps1`)**: `CookieAuthentication 1` abilitato per impostazione predefinita più
  l'helper condiviso `Get-FortressTorAuthCommand` (password o cookie esadecimale) e
  migrazione idempotente tramite `-EnsureControl`.
- **Blocco anti-bypass per DoQ e IP DoH pubblici (`scripts/install_fortress.ps1`,
  `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
  `scripts/linux/nftables-fortress.sh`)**: blocca il traffico DNS-over-QUIC in uscita
  (`853/UDP`) e il traffico diretto TCP/UDP `443` verso gli IP noti dei resolver DoH pubblici
  sia su Windows Firewall sia su `nftables`.
- **Crittografia DPAPI per i segreti in `config/.env` (`scripts/protect-env-secrets.ps1`,
  `scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`)**: protegge
  `ADGUARD_PASSWORD`, `GEMINI_API_KEY`, i token di avviso e `TOR_CONTROL_PASSWORD`
  a riposo utilizzando `DPAPI:<base64>` (`LocalMachine`), decifrati in modo trasparente da
  PowerShell e Node.js.
- **Chiamate Gemini instradate su Tor in AI Sentinel (`scripts/ai_dns_guard.js`)**:
  `AI_USE_TOR=1` abilitato per impostazione predefinita instrada `generativelanguage.googleapis.com:443`
  attraverso Tor SOCKS5 (`127.0.0.1:9050`) in modalità fail-closed (nessun fallback su clearnet).
- **Verifica della firma Authenticode (`scripts/integrity-check.ps1`)**: il
  manifest di integrità SHA-256 ora copre `AdGuardHome.exe`, `node.exe`,
  `unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` e `tor.exe` insieme allo
  stato Authenticode e alle impronte digitali dei firmatari.
- **Sicurezza della supply chain su GitHub (`.github/workflows/*.yml`,
  `tools/check-mermaid.js`)**: ogni GitHub Action è stata fissata a SHA di commit
  immutabili, aggiunte le attestazioni di provenienza della build SLSA alle release
  (`actions/attest-build-provenance`), abilitata la scansione JavaScript **CodeQL**
  e aggiunta la validazione automatica della sintassi Mermaid in CI.
- **Suite da 28 controlli (`scripts/test_fortress.ps1`)**: aggiunge il controllo 28 che verifica
  l'autenticazione di `ControlPort` e le regole anti-bypass `DOQ_853` / `DOH_IPs`.

## [2.1.0] - 2026-12-01

### Aggiunto

- **Bridge Tor assistiti (`scripts/tor-bridges.ps1`)**: rileva il blocco di Tor
  leggendo `status/bootstrap-phase` tramite `ControlPort 9051` (migrazione
  idempotente con `-EnsureControl`) o errori persistenti in uscita
  (`firstFailureAt`), e applica `snowflake` o `obfs4` dopo aver eseguito
  `tor.exe --verify-config`, salvando un backup `.bak-bridges-*` e supportando
  `-Undo`. Aggiunge `-TorrcPath` per il test su copie temporanee e la validazione
  rigorosa della riga `obfs4` (`cert=`).
- **Rotazione verificata degli upstream (`scripts/rotate-upstream.ps1`)**: sonda
  la risoluzione e DNSSEC (bit `AD`) prima di commutare tra i candidati di loopback
  (`5336`, `5350`, `5335` o `UPSTREAM_CANDIDATES` in `.env`; limitato a
  `5335` sotto `privacy`). Opt-in (`UPSTREAM_ROTATION=1`), attività pianificata giornaliera
  `AdGuardHome_Fortress_UpstreamRotate` (04:00, SYSTEM), invarianti YAML pre-scrittura,
  `--check-config` e rollback automatico se il sondaggio della porta 53 dopo la commutazione
  fallisce.
- **Avvisi esterni opt-in (`scripts/fortress-alerts.ps1`,
  `scripts/fortress-health.ps1`)**: notifiche tramite `ntfy` (solo `https://` o
  `http://127.0.0.1`/`localhost`) e Telegram (TLS 1.2+ imposto su
  PowerShell 5.1) quando la pipeline fallisce o il failsafe entra in modalità di emergenza.
  Invia solo host, livello, codice, messaggio fisso e timestamp UTC (mai le query),
  con rate-limit tramite `ALERT_MIN_INTERVAL`.
- **Regole anti-leak per Linux (`scripts/linux/nftables-fortress.sh`)**: tabella
  isolata `inet fortress` che usa l'UID numerico di Tor (`id -u` o `--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove`, `--status`
  e guida alla persistenza senza modificare automaticamente `/etc/nftables.conf`.
- **Suite estesa a 27 controlli (`scripts/test_fortress.ps1`)**: aggiunge i controlli
  24–27 (`privacy` senza terze parti, avvisi opt-in senza dati di query, uscita Tor
  diretta o tramite bridge e rotazione upstream senza deriva).
- **Controlli preventivi in CI (`tools/check-ps-param-collisions.ps1` e
  `.github/workflows/main.yml`)**: rilevamento tramite AST delle collisioni tra
  variabili e parametri switch, `bash -n`/`shellcheck` sugli script shell Linux, coerenza
  della versione (`package.json` / `CHANGELOG.md` / `README*.md`) e copertura degli
  script di distribuzione in `$scriptsToCopy`.

### Risolto

- **`scripts/tor-bridges.ps1`**: risolta la collisione locale di `$check` con `[switch]$Check`
  (`$configCheck`), la validazione mancante del percorso in `-Undo`/`-Apply`, i controlli
  reali dello stato del servizio in `-Restart` e l'avviso non bloccante in `-Apply ... -DryRun`
  quando il binario del trasporto è assente.
- **`scripts/rotate-upstream.ps1`**: riscritta `Set-DnsListKey` in un unico passaggio
  (risolve la duplicazione `dns:`/`upstream_dns:`), diff `-DryRun` compatto (max 40
  righe), rinominato `$profile` -> `$dnsProfile` e reso persistente lo stato diagnostico di
  rollback (`verified=false`).
- **`scripts/watchdog.ps1`, `scripts/install_fortress.ps1`,
  `scripts/uninstall_fortress.ps1`**: periodo di cooldown per la registrazione dell'evento
  `TOR_PORT_DOWN`, migrazione idempotente delle 7 chiavi opt-in in `config/.env` preservando
  ACL e valori esistenti, e rimozione di `AdGuardHome_Fortress_UpstreamRotate`
  più i file di stato della 2.1.0 alla disinstallazione.

### Migrazione e verifica

- **Aggiornamento dalla 2.0.x**: rieseguire `scripts/install_fortress.ps1` come
  Amministratore (oppure copiare i nuovi script, registrare
  `AdGuardHome_Fortress_UpstreamRotate` e rigenerare il manifest con
  `integrity-check.ps1 -Create`); le chiavi opt-in mancanti vengono aggiunte a
  `config/.env` senza alterare le credenziali esistenti.
- **Test eseguiti**: suite da 27 controlli, rotazione su copia temporanea (YAML con marcatori
  e senza marcatori + rifiuto del candidato non valido `127.0.0.1:59999`), listener HTTP locale per
  `ntfy` + mock Telegram locale (verifica di `ALERTS_ENABLED=0`, rifiuto HTTP esterno in chiaro
  e `ALERT_MIN_INTERVAL`), `tor-bridges.ps1` (`-VerifyConfig`,
  `-EnsureControl`, `-Apply`, `-Undo -DryRun`), `bash -n`, `node --test tests/`,
  `validate_fortress_config.py` e `markdownlint-cli2`.
- **Limiti noti**: l'invio dal vivo verso server Telegram esterni non è stato testato
  (validato rispetto a un mock HTTP locale); il profilo `privacy` dal vivo non è stato testato
  perché Unbound non è installato sull'host locale.

## [2.0.6] - 2026-11-30

### Aggiunto

- **Documentazione bilingue**: un mirror in inglese dell'intera documentazione
  (`README.en.md`, `SECURITY.en.md`, `CONTRIBUTING.en.md`, `AUDITORIA.en.md`,
  `PROMPT-ANTIGRAVITY.en.md`, `CHANGELOG.en.md`, `docker/README.en.md` e i file
  `docs/*.en.md`), con un selettore di lingua in cima a ogni documento.
  Lo spagnolo rimane la lingua principale; nessun file è stato rimosso o rinominato.

### Rimosso

- **Canale email privato**: `scripts/alert-email.ps1`, la configurazione SMTP
  e la generazione `.eml` sono stati ritirati. L'email è una questione separata dal server
  DNS; l'analizzatore lascia i suoi avvisi in `data/analyzer-events.jsonl` e in
  `analyzer.log`.

### Modificato

- **Analizzatore (`scripts/fortress-analyzer.ps1`)**: rimossi il parametro `-NoEmail` e
  ogni dipendenza dal canale email. Riparazioni, stato ed eventi non
  cambiano.
- **Versione del pacchetto**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Aggiunto

- **Analizzatore in tempo reale (`scripts/fortress-analyzer.ps1`)**: un ciclo ogni minuto
  con stato JSON, eventi JSONL e un log con rotazione. Controlla servizi, DNS UDP/TCP,
  Tor SOCKS/DNSPort, schede di rete, regole anti-leak, heartbeat, CPU, RAM, disco,
  IPv6 e connessioni dirette di AdGuard. Ripara servizi, DNS, firewall e
  upstream; riavvia AdGuard dopo due guasti con un cooldown.
- **Email privata (`scripts/alert-email.ps1`)**: SMTP con TLS e password
  DPAPI, un messaggio `.eml` locale con ACL privata e configurazione fuori da
  Git in `config/alert-email.json`. Senza SMTP/destinatario nessun account viene inventato:
  il canale è pronto e il file `.eml` locale è il metodo di consegna disponibile.
- **Documentazione (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: funzionamento, stato,
  riparazioni, configurazione SMTP, limiti e modello di privacy.

### Modificato

- **Bridge 5336 opzionale**: il watchdog, `fortress-health.ps1` e il controllo 23 lo
  richiedono solo se `AdGuardHome.yaml` lo dichiara come upstream. Con il profilo
  attuale (`127.0.0.1:5350`) un bridge legacy guasto non genera più un errore
  né blocca la validazione di AdGuard.
- **Attività `AdGuardHome_Fortress_Analyzer`**: registrata ogni minuto in S4U,
  nascosta, con istanza singola e limite di cinque minuti. Viene rimossa dal
  programma di disinstallazione.
- **Versione del pacchetto**: `2.0.5`.

### Risolto

- **DNS IPv4/IPv6 su tutte le interfacce**: il failsafe, il programma di installazione e
  `repair-system.ps1` impostano `127.0.0.1` su ogni scheda non loopback con un IP,
  incluse quelle Wi-Fi, virtuali e disconnesse. Aggiungono `::1` solo se lo stack IPv6
  è abilitato; con `DisabledComponents=255` IPv6 non viene toccato e non c'è
  alcun leak tramite quel protocollo. I server DNS IPv6 `fec0:...` lasciati sulle
  interfacce nascoste vengono rimossi.
- **Controllo 17 esteso**: richiede IPv4 `127.0.0.1`, IPv6 `::1`, AdGuard in ascolto
  su `::1:53` e una query IPv6 reale. Rimane una suite da 23 controlli.

### Documentazione

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: ambito, comandi di verifica,
  limiti e rollback della modifica DNS per interfaccia.
- README e risoluzione dei problemi aggiornati per Wi-Fi e IPv6.

## [2.0.4] - 2026-11-28

Verifica completa della fortezza su Windows 11 e risoluzione dei guasti che
impedivano il raggiungimento di 23/23.

### Aggiunto

- **Verifica documentata (`docs/VERIFICACION-2026-11-28.md`)**: baseline 20/23,
  cause principali, modifiche, evidenza finale 23/23 e limiti noti.
- **Sonda DNS robusta nella suite**: i test 4, 5, 6 e 18 utilizzano
  `Test-FortressDnsQuery` con timeout, porta e RCODE espliciti, invece di
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Riparazione consolidata (`repair-system.ps1`)**: ACL, regole in ingresso 3000/9050, attività
  S4U, hardening, attesa DNS attivo e manifest.
- **Diagnostica DHCP (`test-dhcp-mode.ps1`)**: misura il DHCP con le regole
  temporaneamente disabilitate e ripristina sempre `127.0.0.1`.
- **Test rafforzati**: i test 1/3 rifiutano binding al di fuori del loopback; il test 2 richiede
  la conferma di `IsTor`; il test 14 richiede un failsafe attivo; il test 16 avvisa se
  l'hash è mancante; il test 19 avvisa se watchdog/guard sono disabilitati; il test 21 avvisa se
  `integrity-check.ps1` è mancante. La suite restituisce exit 1 su qualsiasi FAILED/WARN;
  `repair-system.ps1` restituisce exit 1 se il DNS non è pronto.

### Modificato

- **Watchdog e guard** vengono registrati con l'utente corrente in S4U/Highest, non
  come SYSTEM, perché `permcheck` di AdGuard rimuove SYSTEM dall'ACL.
- **`repair-system.ps1`** modifica il DNS di sistema solo con `-SetSystemDns`; prima,
  lo fissava a `127.0.0.1` a ogni esecuzione.
- **Programma di installazione**: copia `fortress-health.ps1`, `fortress-doctor.ps1`, `dns-probe.js`
  e `set-adguard-upstreams.js` e registra il watchdog con l'account
  corrente.
- **Test 17**: restituisce WARN se il DNS è automatico: quella è l'attivazione finale
  in sospeso, non un guasto della fortezza.

### Risolto

- **Heartbeat obsoleto (test 13)**: ACL di `watchdog.heartbeat` e attività watchdog attiva;
  heartbeat aggiornato in 10-22 s.
- **Accesso negato a `fortress.manifest.json` ed `edition-hardening.report.json`
  (test 21)**: ACL di lettura per Users e manifest rigenerato (38 file).
- **NetBIOS in sospeso (test 22)**: `network-hardening.state.json` con scrittura per
  Administrators; `harden-network-protocols.ps1` esce con 0. Richiede un riavvio per la piena
  efficacia.

### Note

- Il DNS automatico (DHCP) non risolve finché le regole
  `AdGuard_Block_Outbound_DNS_UDP/TCP` sono attive (Program=Any,
  RemotePort=53); lo stato funzionale è `127.0.0.1` e `AdGuardHome_DNS_Failsafe`
  lo mantiene tale. Non deve essere disabilitato senza un piano alternativo.
- Il test DHCP controllato ha confermato che il router `192.168.0.1` rifiuta le query
  DNS anche con il firewall aperto; l'utente ha approvato lo stato finale `127.0.0.1`.
- **Versione del pacchetto**: `2.0.4`.
- Suite finale: **23/23**. Pubblicata sul ramo `main` di
  `github.com/jpscalero/adguardhome-tor-dns-fortress` con il commit della versione 2.0.4.
  Nessun tag o release è stato creato automaticamente.

## [2.0.3] - 2026-11-26

Patch di sicurezza: chiude la risoluzione dei nomi locali e SMBv1, i classici vettori per
avvelenamento e relay delle credenziali sulle reti locali.

### Aggiunto

- **Hardening dei protocolli locali (`scripts/harden-network-protocols.ps1`)**: disabilita
  LLMNR (`EnableMulticast=0`), NetBIOS su TCP/IP su tutte le schede
  (`NetbiosOptions=2`), WPAD (`AutoDetect=0` e `DisableWpad=1`) e SMBv1
  (server e client `mrxsmb10`). Salva lo stato originale in
  `network-hardening.state.json` e si annulla con `-Undo`; `-DryRun` mostra lo
  stato senza toccare nulla.
- **Installazione per principianti (`docs/INSTALACION-FACIL.md`)**: una guida passo passo per
  chi non ha mai usato GitHub, PowerShell o Tor, con link per il download,
  avvisi di SmartScreen e risoluzione dei problemi di base.
- **Programma di installazione con doppio clic (`INSTALAR.cmd`)**: acquisisce i privilegi elevati, prepara
  l'utente creato nella procedura guidata di AdGuard Home, genera `config\.env`, scarica
  Node portatile se mancante, applica la configurazione e avvia i servizi. Include
  `COMPROBAR.cmd` e `DESINSTALAR.cmd` per l'uso quotidiano.
- **Controllo 22 della suite**: verifica LLMNR, WPAD, NetBIOS e SMBv1.
- **Bridge DoH-over-Tor (`scripts/doh-tor-bridge.js`)**: rimane in ascolto per il DNS su
  `127.0.0.1:5336` (UDP/TCP) e lo invia a Quad9 su DoH attraverso
  `127.0.0.1:9050`, convalidando il certificato TLS e inoltrando il bit DO.
  AdGuard Home non apre più connessioni DNS dirette verso Internet.
- **Controllo 23 della suite**: verifica il bridge, i relativi listener e che AdGuard non abbia
  connessioni dirette stabilite verso 53/443/853.

### Modificato

- **Programma di installazione**: nuovo switch `-SkipNetworkHardening`; l'hardening di rete viene applicato
  dopo la privacy del browser. Il profilo DNS predefinito diventa `tor` e registra l'attività
  `AdGuardHome_Fortress_DoHBridge` con ripetizione ogni 5 minuti.
  `-SkipUnbound` ora salta solo Unbound, non il profilo DNS.
- **Programma di disinstallazione**: annulla l'hardening di rete ed elimina il relativo stato con
  `-RemoveData`.
- **Suite di test**: passa da 21 a 23 controlli (22 rete locale, 23 bridge DoH/Tor
  e leak diretti).
- **Versione del pacchetto**: `2.0.3`.

### Risolto

- **Leak DNS tramite `http_proxy`**: AdGuard Home applica `http_proxy` solo al suo
  client HTTP. `dnsproxy` non supporta `socks5://` negli upstream, quindi le query DoH
  andavano direttamente a Quad9/Cloudflare. Ora i profili `tor`, `speed` e
  `censorship` puntano al bridge locale `127.0.0.1:5336`; il bridge è
  l'unico componente che comunica con `127.0.0.1:9050`. Nessun fallback diretto: se il bridge
  cade, il DNS va in fail-closed. DNSSEC è ancora validato su Quad9 e `.onion` su 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 non dispone di quel parametro. I
  controlli di Unbound (`setup-unbound.ps1`) e la suite ora usano `nslookup -port=...`,
  che distingue anche la risposta reale del server.

### Note di migrazione

- La prima esecuzione su un precedente `AdGuardHome.yaml` migra il blocco DNS: mantiene
  filtri, utenti e le chiavi rimanenti, crea un backup e valida con
  `--check-config`. Se il bridge non è in ascolto su 5336, il profilo non viene
  applicato.
- NetBIOS e SMBv1 potrebbero richiedere un riavvio affinché la modifica sia completa. La disabilitazione
  di SMBv1 interrompe macchine molto vecchie (Windows XP/2003 e alcuni NAS): usare
  `harden-network-protocols.ps1 -Undo` per tornare indietro.

## [2.0.2] - 2026-11-25

Chiusura del debito operativo della 2.0.1 e salto alla Fase 5: la fortezza non
dipende più da un resolver di terze parti e resiste meglio alle manomissioni locali.

### Aggiunto

- **Proprio resolver ricorsivo (`config/unbound.conf.template`,
  `scripts/setup-unbound.ps1`)**: Unbound ascolta solo su `127.0.0.1:5335`,
  risolve dalla radice, valida DNSSEC con un trust anchor RFC 5011 e non scrive
  alcun log delle query. Il programma di installazione verifica lo SHA256 dello ZIP ufficiale e registra
  un servizio o un'attività; `-Undo` lo rimuove.
- **Profili DNS (`scripts/apply-dns-profile.ps1`)**: `privacy` (ricorsivo proprio),
  `speed` (DoH parallelo su Tor) e `censorship` (DoH con timeout lunghi per
  reti ostili). Riscrive solo il blocco `FORTRESS-UPSTREAM`, crea un
  backup, valida con `--check-config` ed esegue il rollback in caso di errore. Nuova
  chiave `DNS_PROFILE` in `config/.env`.
- **Livello anti-manomissione (`scripts/protect-fortress.ps1`)**: ACL di sola lettura per
  Users su script/launcher e accesso esclusivo SYSTEM/Administrators a
  `config`, `data` e `logs`; ripristino automatico di AdGuardHome, tor, GoodbyeDPI
  e unbound; watchdog con ripetizione ogni 5 minuti; regole firewall in ingresso per
  3000, 9050, 9051, 5350 e 5335.
- **Guardia del watchdog (`scripts/watchdog-guard.ps1`)**: ogni 10 minuti controlla
  l'heartbeat, ricrea l'attività watchdog se scompare, avvia i servizi,
  riabilita le regole anti-leak e ripristina gli script alterati.
- **Integrità SHA256 (`scripts/integrity-check.ps1`)**: manifest e copia di base
  di script e binari; `-Create`, `-Verify` e `-Restore`. La suite fallisce se un
  hash è cambiato.
- **Privacy del browser (`scripts/harden-browser-privacy.ps1`)**: Firefox con
  `privacy.resistFingerprinting` (fuso orario UTC, locale en-US), isolamento dei cookie
  e WebRTC disabilitato; Chrome/Edge senza cookie di terze parti, senza WebRTC
  diretto e con DoH disattivato. Reversibile con `-Undo`.
- **Suite da 21 controlli**: profilo ricorsivo, attività rinforzate, ACL e ripristino dei
  servizi, integrità e regole in ingresso.
- **CI dei pacchetti**: un job che confronta `git archive` con `git ls-files` in modo che uno
  ZIP incompleto non possa mai più essere pubblicato.

### Modificato

- **Release (`release.yml`)**: `workflow_dispatch` richiede un tag `vX.Y.Z`
  esistente, esegue il checkout esatto, rifiuta i rami, calcola il titolo
  `# Fortress DNS <tag>` e verifica il contenuto dello ZIP prima della pubblicazione.
- **Programma di installazione**: nuovi switch `-Profile`, `-SkipUnbound`, `-SkipProtection` e
  `-SkipBrowserPrivacy`; il watchdog viene registrato con una ripetizione e la
  guardia viene aggiunta alla distribuzione.
- **Programma di disinstallazione**: annulla protezione, privacy del browser e Unbound ed elimina le
  nuove regole in ingresso.
- **Versione del pacchetto**: `2.0.2`.

### Risolto

- **Debito di release della 2.0.1**: la release manuale non può più impacchettare il ramo `main`
  né ereditare il titolo della versione precedente; il corpo viene generato da
  `docs/RELEASE-NOTES.md` con il tag reale.

### Note di migrazione

- Nulla viene rimosso. Il profilo predefinito è ancora `speed`; per passare al
  ricorsivo: `scripts\setup-unbound.ps1 -PackagePath <zip>` e poi
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- La release `v2.0.0` deve essere eliminata manualmente su GitHub
  (`gh release delete v2.0.0`); richiede i permessi sul repository e non viene
  automatizzata dal workflow.


- **Preparazione delle credenziali (`scripts/preparar-config-inicial.ps1`)**: acquisisce l'hash
  bcrypt creato dalla procedura guidata di AdGuard Home e lo inserisce nel template
  rafforzato, senza chiedere all'utente di modificare YAML o generare hash.
- **Servizi automatici (`scripts/instalar-servicios.ps1`)**: registra e avvia
  AdGuard Home, Tor e, se disponibile, GoodbyeDPI. Se GoodbyeDPI manca,
  avvisa e continua.
- **Profili per edizione di Windows (`scripts/windows-edition.ps1`)**: rileva Home,
  Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC, IoT e
  Server; assegna un livello e decide quali moduli di hardening vengono applicati.
- **Hardening per edizione (`scripts/apply-edition-hardening.ps1`)**: applica la
  registrazione del firewall, la registrazione del Client DNS e l'audit di Defender (ASR/NP/CFA) su Pro o
  superiore; controlla AppLocker, App Control, Credential Guard, BitLocker,
  Hyper-V/Sandbox e Application Guard senza abilitarli; genera
  `edition-hardening.report.json` e salva lo stato reversibile in
  `edition-hardening.state.json`. Supporta `-DryRun`, `-Undo` ed `-Edition`.
- **Documentazione delle edizioni (`docs/EDICIONES-WINDOWS.md`)**: matrice completa per edizione,
  spiegazione di Ethernet e casi speciali (solo IPv6, captive portal, VPN,
  schede virtuali).

### Modificato

- **`install_fortress.ps1`**: nuovi switch `-EditionProfile` e `-SkipEditionHardening`;
  il programma di installazione mostra il profilo rilevato, copia gli script delle edizioni
  e applica l'hardening corrispondente dopo il DoH dei browser.
- **`install_fortress.ps1`**: nuovo switch `-SkipDiagnostics` affinché il programma di installazione facile
  esegua il controllo finale dopo l'avvio dei servizi, anziché prima.
- **Suite diagnostica (`scripts/test_fortress.ps1`)**: mostra il profilo Windows e
  il riepilogo dell'hardening per edizione senza alterare i controlli esistenti; aggiunge il controllo
  17, che verifica che il DNS IPv4 reale di Windows punti a `127.0.0.1` sulle
  schede fisiche attive.
- **Programma di disinstallazione (`scripts/uninstall_fortress.ps1`)**: annulla l'hardening per edizione
  con `apply-edition-hardening.ps1 -Undo` prima di eliminare i dati.

### Risolto

- **Leak dei moduli forzando un profilo di edizione**: `-Edition Enterprise` su una macchina Pro
  abilitava il report Enterprise, e su Home poteva abilitare la registrazione del
  firewall, la registrazione del Client DNS e lo stesso report, perché quei moduli dichiaravano
  `Available = $true` e guardavano solo al livello richiesto. Ora l'edizione reale
  limita sempre il profilo richiesto (`Tier` non supera mai `DetectedTier`) e ogni
  modulo controlla anche il livello rilevato, così una macchina Home non esegue nulla di Pro, Pro
  nulla di Education e nessuna delle due il report Enterprise. Un profilo forzato
  oltre l'edizione viene mostrato come `(forced, limited to …)` con un avviso visibile.
- **Accenti e simboli corrotti nella console**: Windows PowerShell 5.1 scriveva
  con la code page OEM e la suite mostrava `T?nel`, `Resoluci?n` e `???` nell'intestazione.
  Il nuovo helper `scripts/console-utf8.ps1` imposta l'output UTF-8 del processo
  e viene caricato da ogni script, quindi `COMPROBAR.cmd` e le esecuzioni dirette ora mostrano
  correttamente gli accenti e lo scudo, senza toccare la configurazione di sistema.
- **Controllo amministratore nei file `.cmd`**: viene usato `fltmc filters` invece di
  `net session`, che non è affidabile su Windows Home.
- **UTF-8 BOM negli script PowerShell**: l'intestazione è stata aggiunta ai cinque script
  che ne erano sprovvisti e la CI ora lo verifica a ogni esecuzione.
- **DoH su Firefox (`harden-browser-doh.ps1`)**: `policies.json` viene scritto senza
  BOM, viene mantenuta una copia `.fortress-bak` prima di modificarlo e `-Undo` ripristina quella
  copia o elimina solo `DNSOverHTTPS`, senza eliminare altri criteri.
- **Servizi (`instalar-servicios.ps1`)**: AdGuard Home viene installato dalla propria
  cartella e lo script non fallisce più se Tor, AdGuard o GoodbyeDPI erano già in
  esecuzione; può essere ripetuto in sicurezza.
- **Documentazione**: l'output di esempio del README riflette i 16 controlli reali, la
  descrizione del resolver corrisponde al template e l'avviso decoy è documentato come
  `WARNING`, non come `FAILED`.

## [2.0.1] - 2026-11-24

### Risolto

- **Pacchetto di release incompleto**: il workflow copiava le cartelle da un elenco manuale e
  lo ZIP della 2.0.0 usciva senza `docker/` o `.github/` (50 voci su 62). Ora
  usa `git archive`, che impacchetta esattamente i file versionati e non può
  dimenticare nulla.

## [2.0.0] - 2026-11-24

Consolidamento delle correzioni dimostrate in produzione e dei miglioramenti della privacy
in sospeso. Nulla viene rimosso: tutto ciò che appartiene alla 1.0.0 continua a funzionare.

### Aggiunto

- **Failsafe di rete (`scripts/failsafe-dns.ps1`)**: un controllo ogni due minuti con
  una sonda TCP alla porta 53. Ripristina `127.0.0.1` e le regole anti-leak se AdGuard
  risponde, e passa alla modalità di emergenza (DNS pubblico e regole disattivate) se non risponde.
  Non sovrascrive mai un DNS estraneo alla fortezza e supporta `-DryRun`, `-Trace`
  e `-Restore`.
- **Hardening dei segreti (`scripts/harden-env-acl.ps1`)**: rimuove l'ereditarietà da
  `config/.env`, lascia solo SYSTEM, Administrators e il proprietario, e salva
  l'ACL originale per il ripristino con `-Restore`.
- **Node portatile verificato (`scripts/bootstrap-node-portable.ps1`)**: scarica lo
  ZIP ufficiale, verifica lo SHA256 rispetto a `SHASUMS256.txt` e lo lascia in
  `<fortress>\node` senza toccare il registro (evita l'errore MSI 1603).
- **Launcher robusti**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
  `ocultar_guardia.vbs` e `ocultar_decoy.vbs` risolvono i percorsi e `node.exe`
  portatile, anche quando il watchdog li esegue come SYSTEM.
- **DoH del browser disabilitato (`scripts/harden-browser-doh.ps1`)**: criteri per Chrome, Edge e
  Firefox affinché non aggirino AdGuard Home, con `-Undo`.
- **`AI_MODE` nella sentinella**: `off`, `local` (Ollama), `aggregate` (hash con salt,
  predefinito) e `full`. In `aggregate` il dominio non lascia mai la macchina.
- **Regole anti-leak estese**: blocco in uscita di 853/TCP (DoT) e 5353/UDP
  (mDNS), oltre a 53/UDP e 53/TCP.
- **Suite da 16 controlli**: ACL di `.env`, regole 853/mDNS, freschezza dell'heartbeat, attività
  failsafe, criteri DoH e integrità dei binari.
- **Programma di disinstallazione (`scripts/uninstall_fortress.ps1`)**: annulla attività, regole, DNS,
  criteri e ACL, con `-DryRun` e `-RemoveData` opzionale.
- **Test unitari senza rete (`tests/*.test.js`)**: entropia, apex, beaconing,
  oscuramento ed euristiche locali con `node --test`.
- **CI reale**: workflow PowerShell (sintassi + PSScriptAnalyzer), Node (sintassi +
  test), invarianti di configurazione, gitleaks, actionlint e markdownlint. Release
  automatica per tag con `SHA256SUMS`.
- **Template**: issue di bug e miglioramento, template di PR, `CODEOWNERS`,
  `dependabot.yml`, `NOTICE` di terze parti e `docs/LIMITS.md`.
- **Profilo Docker/Linux** in `docker/` (AdGuard Home + Tor) e `docs/LINUX.md`.

### Modificato

- **Watchdog senza cicli di riavvio**: controlla le credenziali e `AI_MODE` prima di
  avviare la sentinella, rileva i launcher in esecuzione e applica un cooldown di 5 minuti.
  Rimuove il leak di processi `wscript` osservato in produzione (188
  processi).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, copia dei
  nuovi script, registrazione dell'attività failsafe e ACL di `.env` alla fine
  dell'installazione.
- **`torrc.template`**: `IsolateSOCKSAuth` sulla `SocksPort` e `ClientUseIPv6 0`
  per evitare timeout silenziosi dei circuiti.
- **Suite**: da 10 a 16 controlli e intestazione aggiornata.

### Risolto

- **Leak di lettura dei segreti**: l'ACL ereditata di `config/.env` includeva un SID
  di container applicativo (`S-1-15-3-...`) e consentiva alle app in pacchetto di leggere la
  chiave Gemini e la password del pannello.
- **Sentinella senza credenziali**: non viene più rilanciata in un ciclo infinito;
  avvisa una volta e attende cinque minuti.
- **`AI_MODE=aggregate` senza chiave**: ripiega sulle euristiche locali invece di
  fallire.

## [1.0.0] - 2026-09-30

### Aggiunto
- **Tunnel Tor SOCKS5 per upstream (`AdGuardHome.template.yaml`)**: instradamento rigoroso di tutte le richieste DNS upstream verso il proxy SOCKS5 locale di Tor (`[https://...] socks5://127.0.0.1:9050`), garantendo che i resolver DoH non osservino mai il reale indirizzo IP sorgente.
- **Suite diagnostica estesa a 10 test (`scripts/test_fortress.ps1`)**: verifica automatizzata della porta 53 UDP, proxy SOCKS5 Tor (9050), DNS nativo Tor (5350), risoluzione locale, mappatura IP virtuale `.onion`, blocco telemetria/DGA, driver GoodbyeDPI, sentinella AI, generatore decoy e stato di SharedAccess.
- **Heartbeat e resilienza nel watchdog (`scripts/watchdog.ps1`)**: ciclo centrale protetto contro eccezioni non gestite con un file `watchdog.heartbeat` per verificare i cicli mancati e supporto per la rotazione dei circuiti Tor (`SIGNAL NEWNYM` sulla porta 9051 tramite `TOR_CONTROL_PASSWORD`).
- **Verifica iniziale e pool misto nei decoy (`scripts/decoy_dns.js`)**: controllo iniziale della connettività verso `127.0.0.1` con backoff esponenziale e diversificazione del traffico con un pool misto (70% traffico accademico / 30% traffico web popolare) per mitigare il fingerprinting.
- **Policy del repository**: aggiunta di `SECURITY.md` con una procedura di divulgazione responsabile e di `CONTRIBUTING.md` con gli standard di codifica UTF-8 con BOM e stdlib TypeScript/JavaScript.
- **Documentazione sulla reversibilità**: nuova sezione in `docs/WINDOWS_PORT_53_FIX.md` che illustra i passaggi per ripristinare la configurazione originale di Windows e il servizio `SharedAccess`.

### Modificato
- **Parametrizzazione portatile (`tools/*.js` e `launchers/*.vbs`)**: sostituzione dei percorsi hardcoded `C:\AdGuardHome` con `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` e risoluzione dinamica del percorso tramite `FileSystemObject` in tutti i launcher VBScript silenziosi.
- **Ottimizzazione di Tor (`config/torrc.template`)**: regolazione di `MaxCircuitDirtiness 1800` (30 minuti per evitare un ricambio eccessivo dei circuiti), abilitazione di `ControlPort 127.0.0.1:9051`, istruzioni per la crittografia `HashedControlPassword`, configurazione dei bridge anti-censura (`UseBridges`) e documentazione di ogni direttiva.
- **Metadati del pacchetto (`package.json`)**: definizione di `"engines": { "node": ">=18" }`, script di controllo, avviso informativo `postinstall`, link al repository, ai bug e alla homepage.
- **Arbitrato sicuro della porta 53 (`scripts/watchdog.ps1`)**: lista consentita di processi autorizzati (`dnscache`, `svchost`, `wslhost`, `wslrelay`, `AdGuardHome`) per evitare la terminazione accidentale di servizi essenziali del sistema operativo.
- **Client HTTP robusto (`scripts/ai_dns_guard.js`)**: agent HTTP/HTTPS dedicati (`keepAlive: false`, `maxSockets: 4`), distruzione forzata dei socket in caso di interruzione o timeout della connessione e cattura dei segnali `SIGINT`/`SIGTERM` per un arresto ordinato.

### Risolto
- **Codifica UTF-8 con BOM negli script PowerShell**: conversione di `install_fortress.ps1`, `watchdog.ps1` e `test_fortress.ps1` in UTF-8 con BOM (`0xEF, 0xBB, 0xBF`), risolvendo l'errore di sintassi bloccante su Windows PowerShell 5.1.
- **Rimozione della mutazione distruttiva `ServiceDll`**: la modifica `ServiceDll = ipnathlp.dll.disabled` è stata rimossa dal programma di installazione, adottando la soluzione pulita basata su `IcsDnsEnabled=0` e sulla rimozione dei trigger senza degradare i componenti di sistema.
- **Elaborazione di `.env`**: miglioramento nel parser con espressioni regolari per le variabili d'ambiente per saltare i commenti e pulire le virgolette nei valori.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
