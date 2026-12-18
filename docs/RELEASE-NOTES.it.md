# Fortress DNS — note di rilascio

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Questo file alimenta il corpo della release (`body_path` in
> `.github/workflows/release.yml`). Viene mantenuto **senza numero di versione**:
> il workflow calcola `# Fortress DNS <tag>` e lo antepone, così una nuova
> release non eredita mai il numero precedente.

Base `2.2.2` più patch **`2.2.3`**: integrazione nativa passiva **Snort 2.9.x Win64 IDS** (`scripts/setup-snort.ps1`, 27 regole in `config/local.rules`, watcher push DPAPI/Tor `snort-notify.ps1`, rotazione dei log `snort-logrotate.ps1`, monitoraggio `watchdog.ps1`, `COMPROBAR_SNORT.cmd` in 1 clic e ripristino `revert_snort.ps1`).

## 2.2.3 — Snort 2.9.x Win64 IDS nativo su Windows 11

- **Configurazione automatizzata e regole parametrizzate (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: cattura passiva sull'adattatore LAN fisico tramite Npcap in coesistenza con `WinDivert` (GoodbyeDPI), con 27 regole (`SID 1000001`–`1000081`) che coprono domini monitorati, ICMP, scansioni Nmap (SYN/FIN/XMAS/NULL/Payload), SSH/RDP, perdite DNS/DoT, mDNS/LLMNR/NBT-NS e WPAD.
- **Persistenza, avvisi e operazioni (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: servizio NSSM `SnortIDS`, notifiche push `ntfy` cifrate con DPAPI instradate su Tor SOCKS5 con rate-limiting e sanitizzazione degli IP, rotazione automatizzata di `alert.ids`, verifica in 1 clic e rollback pulito.

## 2.2.2 — AdGuard Home v1.0.0 verificato e controllo Failsafe pulito

- **Bootstrap ufficiale di AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: installa o aggiorna automaticamente `AdGuardHome.exe` alla `v1.0.0` con verifica SHA-256, convalida `--check-config` e rollback senza toccare `AdGuardHome.yaml` o `.env`, e aggiorna Docker a `adguard/adguardhome:v1.0.0`.
- **Correzione del controllo 14 dell'attività pianificata Failsafe**: registra `-AtStartup` + `-RepetitionDuration`, esegue `AdGuardHome_Fortress_Failsafe` durante l'installazione e gestisce `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) in `scripts/test_fortress.ps1` così che le installazioni pulite superino `28/28`.

## 2.2.1 — Correzioni complete di bug e Roadmap 5.0.0

- **Profilo `privacy` / Unbound funzionante**: coordinamento automatico del firewall per profilo negli script Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) e supporto `--unbound-uid` su Linux (`nftables-fortress.sh`).
- **Rafforzamento di AdGuard / Unbound / Tor / Brave**: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, Unbound `private-address:` anti-rebinding + `deny-any: yes`, Tor `NumEntryGuards 1` + `MaxCircuitDirtiness 600` e criteri aziendali DoH/WebRTC per **Brave**.
- **Sentinella IA e Decoy**: `checked_domains.json` solo HMAC con TTL di 24 ore (zero cronologia di domini in chiaro), quarantena con scadenza (`ai_quarantine.json`, `--list-blocked`, `--unblock`), `scripts/audit-filter-lists.ps1` e temporizzazione decoy con `crypto.randomInt`.
- **Launcher e Docker**: rimosso il fallback insicuro su `PATH` nudo dai launcher `.cmd`/`.vbs`; Docker viene eseguito come `USER tor` con `cap_drop: ALL`, `read_only`, `no-new-privileges` e `adguard/adguardhome:v0.107.80` fissato.
- **Documentazione e Roadmap**: `SECURITY.md` interamente in spagnolo, `.gitattributes`, Wiki GitHub ripulita senza `ipnathlp.dll.disabled` e nuovo [ROADMAP-5.0.0.it.md](ROADMAP-5.0.0.it.md) in sostituzione dei vecchi file di roadmap.

## 2.2.0 — Rafforzamento crittografico, privacy DoH/Tor e supply chain

- **Bridge DoH/Tor (`scripts/doh-tor-bridge.js`)**: rimuove lo `User-Agent`
  statico, aggiunge padding EDNS0 RFC 8467 da 128 byte (`--padding-block`) e
  ruota le credenziali RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- **`ControlPort 9051` protetta (`config/torrc.template`, `tor-bridges.ps1`,
  `watchdog.ps1`)**: `CookieAuthentication 1` abilitato per impostazione
  predefinita con autenticazione automatica tramite cookie/password via
  `Get-FortressTorAuthCommand`.
- **Blocco anti-aggiramento DoQ / IP DoH (`install_fortress.ps1`,
  `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
  `uninstall_fortress.ps1`, `nftables-fortress.sh`)**: blocca `853/UDP` e il
  traffico diretto TCP/UDP `443` verso IP noti di resolver DoH pubblici.
- **Segreti `.env` DPAPI (`scripts/protect-env-secrets.ps1`) e IA instradata via Tor
  (`scripts/ai_dns_guard.js`)**: protezione a riposo tramite `DPAPI:<base64>`
  (`LocalMachine`) e tunneling fail-closed `AI_USE_TOR=1` per le chiamate
  all'API Gemini.
- **Integrità Authenticode (`scripts/integrity-check.ps1`) e supply chain CI**:
  verifiche SHA-256 + Authenticode sui binari critici, GitHub Actions fissate per
  SHA, analisi JS **CodeQL**, attestazioni di rilascio **SLSA Provenance** e
  convalida Mermaid in CI.
- **Suite da 28 controlli**: aggiunge il controllo 28 (autenticazione
  `ControlPort` e regole `DOQ_853` / `DOH_IPs`).

## 2.1.0 — Rafforzamento della rete e di Tor

- **Bridge Tor assistiti (`scripts/tor-bridges.ps1`)**: ispezione del bootstrap
  tramite `ControlPort 9051` (`-EnsureControl`) e persistenza `firstFailureAt`;
  applica `snowflake` o `obfs4` solo dopo `tor.exe --verify-config` con
  rollback `-Undo`.
- **Rotazione verificata dell'upstream (`scripts/rotate-upstream.ps1`)**:
  opt-in (`UPSTREAM_ROTATION=1`, attività giornaliera
  `AdGuardHome_Fortress_UpstreamRotate` alle 04:00), sondaggio DNSSEC (`AD`),
  invarianti YAML rigorosi, `--check-config` e rollback automatico in caso di
  errore sulla porta 53.
- **Avvisi esterni opt-in (`scripts/fortress-alerts.ps1`)**: `ntfy` (`https://`
  o loopback) e Telegram (TLS 1.2+), inviando solo host/livello/codice/ora UTC,
  nessun dato delle query e rate-limiting `ALERT_MIN_INTERVAL`.
- **Anti-leak Linux (`scripts/linux/nftables-fortress.sh`)**: tabella isolata
  `inet fortress` che usa l'UID numerico di Tor (`--tor-uid N`), `--dry-run` e
  `--check`.
- **Suite da 27 controlli**: aggiunge i controlli 24–27 (`privacy`, avvisi
  opt-in, bridge/exit Tor e rotazione senza deriva).

## Patch 2.0.6 — l'email lascia il server DNS

- **Canale email ritirato:** `alert-email.ps1`, la configurazione SMTP e i
  messaggi `.eml` vengono rimossi. La posta elettronica è una questione separata;
  l'analizzatore registra i propri avvisi in `data/analyzer-events.jsonl` e
  `analyzer.log`.
- **Analizzatore:** `-NoEmail` scompare; i controlli, le riparazioni e lo stato
  JSON rimangono invariati.
- **Suite:** ancora 23 controlli.

## Patch 2.0.5 — analizzatore ed email privata

- **Analizzatore in tempo reale:** attività `AdGuardHome_Fortress_Analyzer` ogni
  minuto; stato `data/analyzer-state.json`, eventi `data/analyzer-events.jsonl`
  e log `analyzer.log`. Ripara servizi, DNS, firewall e upstream; riavvia AdGuard
  dopo due errori e lascia traccia di ogni riparazione.
- **Bridge 5336 opzionale:** richiesto solo se lo YAML lo dichiara. Il profilo
  attuale usa Tor DNSPort `127.0.0.1:5350`; un vecchio bridge guasto non blocca
  più il watchdog né il controllo 23.
- **Email privata:** SMTP TLS con password DPAPI e un `.eml` locale con ACL
  privata. `config/alert-email.json` è fuori da Git; senza un server SMTP,
  mittente e destinatario non c'è invio esterno, solo il messaggio locale. Nessuna
  credenziale né account è incluso nel pacchetto.
- **Suite:** ancora 23 controlli; il controllo 23 accetta 5350 o il bridge a
  seconda dell'upstream configurato.

## Patch 2.0.4 — verifica e chiusura

La suite completa è tornata a **23/23** su Windows 11. Sono stati risolti
l'heartbeat e l'ACL del watchdog, l'accesso al manifest, la voce NetBIOS in
sospeso e i test che potevano dare falsi positivi. Tutte le prove sono in
[`docs/VERIFICACION-2026-11-28.it.md`](VERIFICACION-2026-11-28.it.md).

- **DNS finale:** `127.0.0.1`. Il DHCP è stato testato con le regole anti-leak
  aperte e il router `192.168.0.1` ha rifiutato le query; il failsafe mantiene
  `127.0.0.1` per non interrompere Internet.
- **Script:** le patch una tantum sono state consolidate in `repair-system.ps1`;
  `test-dhcp-mode.ps1` rimane come strumento diagnostico con ripristino
  automatico.
- **Test:** la suite restituisce exit 1 in caso di qualsiasi errore o avviso; i
  controlli per bind esterni, uscita Tor, failsafe attivo, hash e manifest sono
  stati rafforzati.

## Punti salienti

- **Proprio resolver ricorsivo (Unbound)**: profilo `privacy` che risolve dalla
  root con DNSSEC locale, senza Quad9 o Cloudflare. Nessuna terza parte vede il
  pattern delle query. Richiede il download dello ZIP ufficiale di Unbound e la
  verifica del suo SHA256; l'installer non scarica binari alla cieca.
- **Bridge DoH/Tor**: AdGuard Home comunica con `127.0.0.1:5336`; il bridge
  (`doh-tor-bridge.js`) esce attraverso `127.0.0.1:9050` verso Quad9 DoH. Risolve
  la perdita prodotta da `http_proxy`, che non copre il DNS di dnsproxy. Nessun
  fallback diretto; se il bridge cade, il DNS fallisce in modo chiuso
  (*fail-closed*).
- **Profili DNS commutabili**: `tor` (predefinito), `speed`, `censorship` e
  `privacy`. Il blocco `FORTRESS-UPSTREAM` viene riscritto con un backup,
  convalida `--check-config` e rollback automatico. I vecchi file YAML privi di
  marcatori vengono migrati preservando filtri, utenti e le chiavi rimanenti.
- **Livello anti-manomissione**: ACL di sola lettura, ripristino automatico del
  servizio, watchdog ripetuto ogni 5 minuti, guardia ogni 10 minuti, regole in
  ingresso per pannello/SOCKS/controllo/DNSPort/Unbound e un manifest SHA256 con
  ripristino degli script.
- **Privacy del browser**: Firefox con impronta uniforme (fuso orario UTC,
  locale `en-US`), cookie isolati e WebRTC disabilitato; Chrome/Edge senza cookie
  di terze parti né WebRTC diretto. Reversibile.
- **Protocolli locali rafforzati**: LLMNR, NetBIOS su TCP/IP, WPAD e SMBv1
  (server e client) disabilitati, con stato reversibile e `-Undo`. Chiude
  l'avvelenamento dei nomi e il relay NTLM sulla LAN.
- **Rilascio 2.0.2 affidabile**: `workflow_dispatch` richiede un tag esistente,
  esegue il checkout esattamente di quel tag, rifiuta i branch, calcola il titolo
  e verifica che lo ZIP contenga ogni file versionato. Un job CI ripete questo
  confronto a ogni push.
- **Suite da 23 controlli**: include il bridge e l'assenza di connessioni DNS
  dirette da AdGuard.

## Installazione

```powershell
# Da una finestra PowerShell come amministratore
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Profilo ricorsivo (opzionale, consigliato se la privacy è la tua priorità):

```powershell
# 1. Scarica lo ZIP ufficiale di Unbound per Windows e calcola il suo hash
Get-FileHash .\unbound-X.Y.Z.zip -Algorithm SHA256

# 2. Distribuisci il resolver (solo loopback, DNSSEC)
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 `
    -PackagePath .\unbound-X.Y.Z.zip

# 3. Abilita il profilo e riavvia AdGuard
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 `
    -Profile privacy -Restart
```

Per tornare al profilo DoH-su-Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Aggiornamento da 2.0.1 / 2.0.2 / 2.0.3

1. Copia `config/.env` (non perderlo).
2. Esegui l'installer; mantiene il file `AdGuardHome.yaml` esistente a meno
   che non sia specificato `-Force`.
3. Aggiungi `DNS_PROFILE=tor` al tuo `.env` (o lascia che il profilo lo scriva).
   L'installer migra il blocco DNS e registra automaticamente il bridge.
4. Esegui `scripts\protect-fortress.ps1` per applicare l'ACL, la guardia e il
   manifest di integrità.
5. Riavvia e verifica con la suite da 23 punti.
6. Se aggiorni dalla 2.0.2 o 2.0.3, esegui
   `scripts\harden-network-protocols.ps1` e `scripts\repair-system.ps1`
   (l'installer copia e applica già il rafforzamento).
7. Riavvia per completare NetBIOS/SMBv1; esegui di nuovo la suite e verifica
   exit 0 con 23/23.

## Verifica del pacchetto

Lo ZIP viene generato con `git archive` e il workflow lo confronta con
`git ls-tree -r --name-only <tag>`: se manca un file o ce n'è uno in più, la
release fallisce. Verifica la sua integrità:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Cronologia di impacchettamento

- **2.0.6** — email privata ritirata dal progetto DNS; analizzatore e suite
  23/23 senza modifiche funzionali.
- **2.0.5** — analizzatore in tempo reale, email privata SMTP/DPAPI con un
  `.eml` locale, bridge 5336 opzionale e controllo 23 adattato all'upstream 5350.
- **2.0.4** — verifica completa 23/23, ACL/heartbeat, manifest, NetBIOS e test
  rigorosi; riparazione consolidata. DNS finale `127.0.0.1` approvato dopo aver
  confermato che il router rifiuta DHCP-DNS.
- **2.0.3** — patch di sicurezza per i protocolli locali (LLMNR, NetBIOS, WPAD
  e SMBv1) e il bridge DoH/Tor per chiudere la perdita DNS di dnsproxy, con i
  controlli 22 e 23 della suite.
- **2.0.2** — release manuale convalidata per tag, corpo calcolato, ZIP
  confrontato con l'albero versionato e debito 2.0.1 chiuso (tranne
  l'eliminazione di `v2.0.0`, che richiede permessi sul repository).
- **2.0.1** — lo ZIP della 2.0.0 risultò incompleto (50 file su 62) perché il
  workflow copiava le cartelle da un elenco manuale. Ora usa `git archive`.
- **2.0.0** — prima release con failsafe, `AI_MODE` e profilo Docker.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
