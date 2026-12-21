# Roadmap Master: DNS 2.2.10 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principio guida:**Nessuna versione è pubblicata per data o per cosmetici Ogni pietra miliare avanza solo come**tutti** i suoi criteri di uscita hanno automatizzato CI e il controllo effettivo Suite (`scripts/test_fortress.ps1`), senza sacrificare la stabilità o promettere false garanzie a [docs/LIMITS.md](LIMITS.it.md).

## Stato attuale (base di produzione `2.2.10`)

Il nucleo attuale attualmente risolve il piano DNS con garanzie verificate:

-  **DNS corazzato (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 ora RAM, `statistics` 24 (h) collegato al ponte `doh-tor-bridge.js` (`User-Agent` Ritiro *Pavimenti EDNS0* RFC 8467 a 128 B, rotazione RFC 1929 `IsolateSOCKSAuth`, Quad9 principale + backup Cloudflare) o un **Unbound Ritiro** (`127.0.0.1:5335`, anti-denying `private-address:`, `deny-any: yes`, firewall automatico e supporto Linux `--unbound-uid`).
-  **Harden monitoraggio e segreti**: `CookieAuthentication 1` richiesto a Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), crittografia DPAPI `LocalMachine` in `config/.env` (`protect-env-secrets.ps1`), blocco anti-bypass DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IPS DoH in `443`, Chrome / Bordo / Brave / Firefox senza DoH o WebRTC diretto, lanciatori senza guardare al `PATH` e indurito contenitori Docker (`USER tor`, `cap_drop: ALL`, `read_only`).
-  **A e una segnaletica privata**: consultazioni con Gemini sinnelizzate da Tor SOCKS5 (`AI_USE_TOR=1`, Fail-chiuso), HMAC (`data/checked_domains.json`), quarantena temporanea con TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), guaritore elenco esterno (`audit-filter-lists.ps1`) e generatore di esche con CSPRNG (`crypto.randomInt`) e distribuzione triangolare.
- IDS **da host e display** senza attrito: Snort 2.9.x Win64 in modalità passiva (`2.2.3`, 27 regole, servizio `SnortIDS`, avvisi `ntfy` via Tor, rotazione e reversione) e l'installazione con un solo doppio clic (`2.2.10`, `INSTALAR-TODO.cmd`, download ufficiali e assistenza API AdGuard).
- **Supply Chain verificato**: tutti i controlli GitHub Actions stabiliti da SHA immutabile, SLSA Provenance cryptographic atstation Reforms,**CodeQL**JS, AST rilevamento di collisioni `[switch]`, validatore di Mermaid e**Suite 28**.

---

## Architettura evolutiva circa 5.0.0

```mermaid
flowchart LR
    V22["v2.2.10<br/>DNS+Tor+DPAPI+Snort<br/>(Attuale)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>osservabilità loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + build riproducibili +<br/>sandbox CI + fuzzing"]
    V24 --> V30["v3.0.0<br/>Parità Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding multi-DoH +<br/>ODoH + post-quantistico"]
    V35 --> V40["v4.0.0<br/>Killswitch kernel WFP +<br/>ora Tor + anti-forense"]
    V40 --> V50["v5.0.0<br/>Arti in Rust + Vanguards +<br/>gateway Hyper-V Whonix"]
```

---

## Riepilogo delle versioni fino a 5.0.0

| Versione | pilastro principale | Obiettivo chiave |
|---|---|---|
| **2.3.0** | endpoint Windows e visibilità senza telemetro | SMHNR, monitoraggio `hosts` / proxy, Causing Portal, Pannello Loopback, Pester |
| **2.4.0** | Catena di approvvigionamento controllata e test estremi | SBOM CycloneDX, Scherecard, GPG / SHA binari, fuzzy, Sandbox CI |
| **3.0.0** | Linux / Ruster Parity e privilegi minimi | `systemd`, unità VLAN / OpenWrt, account `NT SERVICE`, account `AllSigned`, collettore HMAC |
| **3.5.0** | Crittografia DNS e post-quantum ridistribuita | Sharting multioperativo, ODOH RFC 9230, pinning SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch dal kernel (WFP) e host antiforensico completo | `default-deny` tagliato nel kernel, ora da Tor / NTS, senza `hiberfil.sys` / NCSI, MAC randomizzato |
| **5.0.0**| Massimo scomparti autonomi fortezza |**Arti** (Rust) + `vanguards` motore, isolato tipo di vettore Hyper-V Whonix, RAM-only, eBPF Linux, A 100% locale |

---

## 2.3.0 - endpoint Windows e visibilità senza telemetrie (minor)

Chiudere le perdite native che Windows stesso porta su DNS e dare visibilità locale al 100% senza inviare la telemetria esterna.

- [ ] ***Smart Multi- Homed Name Resolution (SMHNR)* e DNS** di nuovo a `scripts/harden-network-protocols.ps1`: per impostare `DisableSmartNameResolution = 1` e `UseDomainNameDevolution = 0` con una completa conversione tramite `-Undo`, evitando consultazioni parallele silenziose al di fuori del percorso principale in quanto coesistono con Wi-Fi, Ethernet, VPN o Hyper-V.
- [ ] **Surveillance anti-`hosts` dirottamento, sistema Proxy e Firewall eventi in tempo reale**:
  - Per rilevare modifiche non autorizzate in `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) e `WinHttpSettings`.
  - Sottoscrittore della luce del registro eventi (ID `4946` / `4947` / `4948` e modifiche dello stato di servizio) per ripristinare le regole anti-escape in pochi secondi invece di aspettare 10 minuti per il Guardian.
- [ ] **Modalità provvisoria per cause (`scripts/captive-portal.ps1 -Minutes 5`)**: sicura pausa per essere autenticato in reti di hotel, aeroporti o treni con tempi di autoRiattivazione (impossibile dimenticare la fortezza aperta) e purga libera di prese / cache a chiusura.
- [ ] **Monitoraggio Loopback senza telemetria (solo `127.0.0.1`)**:
  - `scripts/fortress-status.ps1` (`npm run status`): Riepilogo istantaneo della latenza `53` / `5336` / `9050`, stato segreto DPAPI, regole del profilo, ultimo stato dell'IA Sentinel e controllo filtro.
  - Locale Pannello statico HTML + JSON e Prometheus Meter Exporter Loopback opzionale (`METRICS_PORT` a `127.0.0.1`, mai esposto a LAN).
- [ ] **Suite Pester + monitoraggio della potenza**: Test automatici di `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` e dual run di `install_fortress.ps1` senza duplicazione di compiti e regole.

Criteri di uscita **(2.3.0):**SMHNR e proxy / host monitorati a `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` testato con chiusura automatica, Pannello / Prometeo verificato solo a `127.0.0.1` e Pester Suite Green in CI (`windows-latest`).

---

## 2.4.0 - Catena di approvvigionamento, fuzzy e integrazione effettiva (minor)

Espandere la fiducia di origine da binari esterni a riproduzione e test avversi continui.

- [ ] **binario crittografico unificato (`scripts/bootstrap-binaries.ps1`)**scaricare e controllare: un funzionario**Controllo segnale GPG al Tor Project**(Tor Expert Bundle), `SHASUMS256.txt.sig` ufficiale**Node.js** e hash manifold firmati / firme per AdGuard Home, Unbound e GoodbyeDPI (un abortire in modalità Fail chiuso se un segno non riesce).
- [ ] **SBOM CycloneDX + Reducible Reducible**: generare `fortress-vX.Y.Z.sbom.json` a `release.yml`, imballare ZIP con ordine e date canoniche (`SOURCE_DATE_EPOCH`) per il monitoraggio bit-a-bit `SHA256` e pubblicare entrambi gli artefatti con l'atstazione di Provenance SLSA.
- [ ] **OpenSSF Scherecard + impegni e tag** firmati: integrare Scherecard in CI con obiettivo `>= 8.5`, documentare il flusso di firma SSH / GPG richiesto per le regole di manutenzione e protezione a `main`.
- [ ] **Fuzing of the DNS parser and pounding RFC 8467**: Batteria automatizzata (`fuzz-dns.js`) rilasciando migliaia di pacchetti DNS malformati, tavolette cicliche, lunghezze di confine e cappi SOCKS5 corrotti su `doh-tor-bridge.js`.
- [ ] **Integrazione isolata in Windows Sandbox (`.wsb`) / VM da CI + STRIDE formale**:
  - Ambiente `.wsb` Reducible che esegue il ciclo completo *installare → `test_fortress.ps1` → Disinstallare → controllare lo stato chiaro*.
  - Aggiornamento [docs/THREAT-MODEL.md](THREAT-MODEL.it.md) con matrice formale **STRIDE / LINDDUN** collegando ogni minaccia direttamente al Suite Test ID.

Criteri di uscita **(2.4.0):** scarica zero senza controlli crittografici, DIY Reducible Building (`zip1.sha256 == zip2.sha256`), Fusing Without Crashes at `npm run test:fuzz` e SBOM firmati alla Release.

---

## 3.0.0 - parità reale di Linux, privilegio minimo e codice firmato (major)

Trasforma la fortezza in una piattaforma multi-sistema con rigorosa separazione dei privilegi e monitoraggio delle prestazioni nativo.

- [ ] **parità nativa Linux (`systemd` senza Docker)**:
  - Servizi di indurimento (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) per `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` e `fortress-decoy`.
  - `systemd-resolved` (`DNSStubListener=no`) supporto nativo e integrazione automatica con `scripts/linux/nftables-fortress.sh` (`--tor-uid` e `--unbound-uid`).
- [ ] **Profilo Gateway LAN / OpenWrit / Raspberry Pi**:
  - Ritiro come firewall di rete perimetrale DNS locali: cattura trasparente (`DNAT` porta `53` a AdGuard Home al gateway) da VLAN (principio, guest, IoT / Smart TV) impedendo ai dispositivi chiusi di utilizzare il proprio DNS.
- [ ] Account di servizio virtuale **in Windows (`NT SERVICE\...`)**: rimuovere DoH, Decoy e Sentinel AI ponte dal `SYSTEM` o utente interattivo per account di servizio minimo privilegi con accesso esclusivo ACL a `data\` / `logs\`.
- [ ] **Execution `AllSigned` + firmato HMAC-DPAP**:
  - Certificato di firma locale sicuro (`New-FortressSigningCert`) generatore con chiave privata protetta da DPAPI / TPM non-esportazione per firmare tutti `.ps1` in visualizzazione e sostituire `-ExecutionPolicy Bypass` con `-ExecutionPolicy AllSigned` per tutte le attività pianificate.
  - Sostituisci `fortress.manifest.json` piatto con un collettore autenticato con **HMAC-SHA256** la cui chiave vive protetta presso il magazzino locale DPAPI / LSA, impedendo a un malware di ri-corporare il colletto dopo aver cambiato uno script.
- [ ] **Contratto V3 unificato**: `fortress.config.json` Schema segnalabile / Schema di migrazione automatica allungato tra le versioni senza perdita di regole e segreti.

Criteri di uscita **(3.0.0):** Nessun processo ausiliario funziona come `SYSTEM` senza bisogno, zero script non firmati sotto i compiti programmati di Windows, paritÃ funzionale verificata a Ubuntu / Debian / OpenWrit e la migrazione automatica testata da `2.x`.

---

## 3.5.0 - Crittografia anonima, ODOH e post-quantum (minor)

Elimina il punto di osservazione unico da upstream e protegge le sessioni DoH da cattura e decifrazione quantistiche future.

- [ ] **Condivisione Multideterminist Multi- Risoluzione**: Ritirare ogni dominio in modo coerente utilizzando HMAC con sale ad un set rotante di agenti di risoluzione in giurisdizioni indipendenti (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard e LibreDNS) utilizzando circuiti Tor ripartiti dal fornitore in modo che**non avrà una risoluzione** unica per modellare tutte le tue consultazioni.
- [ ] **Chiuso DoH (OdoH - RFC 9230) sopra Tor**: Il supporto `doh-tor-bridge.js` per la crittografia HpKE end-to-end per indirizzare il passaggio attraverso un relè OdoH diverso (il relax vede il circuito di uscita Tor ma non li consulta) L'obiettivo indica la consultazione ma non conosce il relè di ingresso e il circuito).
- [ ] **Pinning SPKI cryptographic + Post- quantum TLS (`X25519MLKEM768`)** negoziati:
  - Riempire le stampe SPKI SHA-256 (principale + backup) di ogni DoH / ODOH a monte per neutralizzare le CA e i nodi malfunzionanti.
  - Richiedere interscambio ibrido post-quantum non appena la versione Node / OpenSSL lo supporta per sconfiggere il modello *"attacca ora, decifra dopo"*.
- [ ] **Protezione di rilegatura al ponte di cache DoH + con un preset con** Jitter:
  - Analizzare ogni risposta binaria a `doh-tor-bridge.js` sotto il profilo `tor` e escludere foto private (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) restituito a domini pubblici.
  - Aggiungere lo strato di cache leggero ammorbidito sul ponte per evitare di filtrare alla risoluzione a monte l'esatta cadenza TTL della cache ottimistica.
- [ ] DIY DNS realista **di seconda generazione**: modelli di attività per gamma di tempo (Night Rest vs. Day Farms), sequenze correlate (*sito web + sottoresources CDN +*) e seme crittografico per macchine persistenti per rimuovere stampe condivise dagli utenti di fort.

Criteri di uscita **(3.5.0):** Test unità RFC 9230 (OdoH) + SPKI pinning negativo (rifiuto di attestazione alterato), anti-reeling verificato al ponte DoH e multi- fornitore senza un unico punto di fiducia.

---

## 4.0.0 - Isolamento della rete da Kernel (WFP), ora sicura e antiforensica (major)

Proteggi l'intero piano di rete intorno al DNS all'interno del kernel di Windows e rimuovi canali di traccia secondaria e forense.

- [ ] **Killswitch nativo della piattaforma di filtraggio di Windows del Kernel (WFP)**:
  - Modulo opzionale e reversibile kernel / WFP con policy **`default-deny` Retiring**: blocca tutto il traffico fuori dal loopback ma `tor.exe` (o `Unbound` esplicito `privacy`), porta loopback `53` e una rigorosa lista di applicazioni firmate o autorizzate.
  - Previene browser, telemetria o malware utilizzando foto letterali, proxy incorporato o DoH in porte non standard senza passare attraverso il tunnel consentito.
- [ ] **Ore sconosciute (`sdwdate` / NTS sopra Tor)**:
  - Ritirando le consultazioni con `time.windows.com` e sincronizzando l'orologio (critico per Tor e TLS / DNSSEC) utilizzando la crittografia media dell'intestazione `Date` HTTPS con circuiti Tor indipendenti o utilizzando **NTS (Network Time Security)** per via autorizzata.
- [ ] **Network Sound Removal (`NCSI`) e serraggio completo antiforensico**:
  - Passare **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) a verifica passiva o locale in modo che Windows non filtra ogni connessione Wi-Fi / cavo prima di caricare il browser.
  - Disattivare l'ibernazione (`powercfg /hibernate off` - > rimuove `hiberfil.sys` dove la memoria con querylog è trasformata in RAM), attivare `ClearPageFileAtShutdown = 1`, crittografia BitLocker verificata con TPM + protettore pIN e verificare la randomizzazione di **Mac tramite rete Wi-Fi** in Suite.
- [ ] **Controllo granulare WebRTC / QUIC / HTTp3 e TLS** locale opzionale:
  - STUN / TURN scorciatoia e QUIC UDP / 443 possono essere configurati dal browser / processo senza interrompere le chiamate video autorizzate e endpoint DNS-upper-TLS (`853`) / DNS-upper HTTPS (`443`) con CA locale opzionale per applicazioni mobili o browser LAN.

Criteri di uscita **(4.0.0):** cattura di pacchetti in adattatore fisico (`pcap` / Monitor di rete) che mostrano zero outpits DNS, NTP e NCSI con WFP attivo. audit anti-forensico senza `hiberfil.sys` e RAM che penetra sul disco.

---

## 5.0.0 - Fortezza massima autonoma: Arti (Rust), Vanguards e Hyper-V Passage

Produzione architettonica finalizzata a resistere anche agli impegni nello spazio utente del sistema host con sicurezza della memoria, scompartimento fisico/virtuale e totale autonomia senza cloud.

- [ ] **Modern Test Engine a Rust (`Arti`) + Protezione `vanguards`**:
  - Migrazione modulare da `tor.exe` (C) a **Arti** (implementazione ufficiale al Rust memory-safe dal Tor Project) con isolamento nativo dei circuiti di flusso / applicazione e protezione dello strato `vanguards` da monitoraggio e attacchi temporanei Sybil.
- [ ] **Passaggio comparato Hyper-V / WSL2 Stile Whonix (`Fortress-Gateway VM`)**:
  - Visualizzazione automatica di una piattaforma Linux dedicata con il ponte Tor / Arti + `nftables` + AdGuard Home e DoH / OdoH.
  - La macchina di lavoro di Windows si collega solo a un interruttore virtuale interno senza porta di collegamento diretta al router fisico: Anche se un aggressore o un browser si impegna a perdere le regole locali a Windows, **fisicamente non ha un percorso Internet al di fuori del gateway VM Tor**.
- [ ] Profilo **Amnesic RAM-Only (`Amnesic Profile`)**:
  - Possibilità di avviare tutti i componenti di stato (caché, `checked_domains`, `ai_quarantine`, configurazione vivente, log di efemeri) in un volume di RAM crittografato temporaneo con texture **zero a SSD / NVMe** e distruzione crittografica di chiavi effimeri durante l'arresto del computer.
- [ ] **Isolation eBPF / LSM a Linux e locale A Rye (Zero-Cloud)**:
  - In Linux, il filtro `eBPF` di *cgroup / UID* impedisce dNS / DoH / l'esfiltrazione segreta di ICMP anche per manipolare i binari.
  - Motore di rilevamento beacon DGA e C2 basato su inferenza locale quantificata (ONNX / Olama loopback, < 300 MB RAM) e rapporto entropia / n-grams senza inviare metadati o hashes al di fuori della macchina.
- [ ] **Certificazione completa v5.0 (60 + controlli e audit indipendente)**:
  - Suite di monitoraggio live completo che copre l'isolamento Hyper-V, le politiche WFP nel kernel, Arti / vangardes, OdoH, pinning SPKI, rotazione MAC, tempo anonimo, disco e HMAC-AllSigned integrità.

Criteri di uscita **(5.0.0):**Reducible Bypass dimostrazione di resistenza dal processo utente non privato e dal browser dedicato sotto Hyper-V + WFP scomparti memoria cero-disc in modalità test amnesic; 0 outlays chiari e dipendenze cloud richieste Suite**60 / 60** verde con Windows e Linux.

---

## Idee valutate e rifiutate (o elencate per design)

- **Per bloccare QUIC (`443/UDP`) globalmente senza distinzione di processo / IP**: Degrade YouTube, HTTP / 3 e chiamate video legittime. In `2.2.x` blocchiamo**`443/UDP` solo per foto DoH informazioni pubbliche** e `853/UDP` (DOQ) selezionare il monitoraggio per applicazione arriva a `4.0.0`.
- **Doppia VPN commerciale su Tor senza scomparti**: aggiunge latenza e la superficie di fiducia centrale senza migliorare l'anonimato al circuito Tor a 3 strati.
- **Handle DLL protetto da sistema (`ServiceDll` / `ipnathlp.dll.disabled`)**: Viola i principi di [SECURITY.md](../SECURITY.it.md) e porta a rotture dopo Windows Update. L'arbitrato della porta `53` viene eseguito esclusivamente attraverso la configurazione nativa (`IcsDnsEnabled = 0`) o la compartimentazione WFP / Hyper-V.
