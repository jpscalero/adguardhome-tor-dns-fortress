# Roadmap principale: DNS Fortress 2.2.1 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Principio guida:** nessuna versione viene rilasciata in base a una data di calendario o per ragioni estetiche; ogni traguardo avanza solo quando **ogni** criterio di uscita dispone di verifica automatizzata in CI e controlli reali in `scripts/test_fortress.ps1`, senza sacrificare la stabilità né sovrastimare le garanzie documentate in [docs/LIMITS.en.md](LIMITS.it.md).

## Stato di riferimento attuale (`2.2.1` in produzione)

Il nucleo attuale protegge già il piano DNS con garanzie verificate:

- **Pipeline DNS rafforzata (`tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` di 1 ora solo in RAM, `statistics` di 24 ore) collegato a `doh-tor-bridge.js` (nessun `User-Agent` statico, padding EDNS0 RFC 8467 da 128 B, rotazione delle credenziali `IsolateSOCKSAuth` RFC 1929, Quad9 primario + fallback Cloudflare) oppure a **Unbound ricorsivo proprio** (`127.0.0.1:5335`, `private-address:` anti-rebinding, `deny-any: yes`, sincronizzazione del firewall in base al profilo e `--unbound-uid` su Linux).
- **Controllo e segreti protetti**: `CookieAuthentication 1` obbligatorio su Tor `ControlPort 9051` (`NumEntryGuards 1`, `MaxCircuitDirtiness 600`), cifratura Windows DPAPI `LocalMachine` per `config/.env` (`protect-env-secrets.ps1`), blocco in uscita per DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` e IP DoH pubblici su `443`, policy anti-DoH e WebRTC per Chrome/Edge/Brave/Firefox, launcher immuni al dirottamento del PATH e container Docker rafforzati (`USER tor`, `cap_drop: ALL`, `read_only`).
- **AI Sentinel e Decoy rispettosi della privacy**: chiamate API Gemini incanalate tramite Tor SOCKS5 (`AI_USE_TOR=1`, fail-closed), cache dei domini solo tramite HMAC (`data/checked_domains.json`), quarantena limitata da TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), auditor di liste di filtri esterne (`audit-filter-lists.ps1`) e generatore di esche con jitter triangolare tramite CSPRNG (`crypto.randomInt`).
- **Supply chain verificata**: tutte le GitHub Actions fissate tramite SHA di commit immutabile, attestazioni crittografiche SLSA Provenance sulle release, scansione JS **CodeQL**, verificatore di collisioni `[switch]` basato su AST, validatore Mermaid in CI e suite da **28 controlli**.

---

## Architettura evolutiva verso la 5.0.0

```mermaid
flowchart LR
    V22["v2.2.1<br/>Nucleo DNS+Tor+DPAPI<br/>(Attuale)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>Osservabilità Loopback"]
    V23 --> V24["v2.4.0<br/>Supply Chain Verificata +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Parità Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Quantistico"]
    V35 --> V40["v4.0.0<br/>Killswitch Kernel WFP +<br/>Ora Tor + Anti-Forensics"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Gateway Hyper-V Whonix"]
```

---

## Riepilogo delle versioni fino alla 5.0.0

| Versione | Pilastro principale | Obiettivo chiave |
|---|---|---|
| **2.3.0** | Rafforzamento endpoint Windows e visibilità senza telemetria | Blocco SMHNR, monitoraggio `hosts`/proxy/eventi firewall, modalità Captive Portal, dashboard loopback, Pester |
| **2.4.0** | Supply chain verificata e test avversariali | SBOM CycloneDX, OpenSSF Scorecard, binari GPG/SHA, fuzzing DNS, Sandbox CI |
| **3.0.0** | Parità nativa Linux/Router e privilegio minimo | Unità `systemd`, gateway OpenWrt/VLAN, account `NT SERVICE`, `AllSigned`, manifesto HMAC |
| **3.5.0** | Anonimato DNS distribuito e crittografia post-quantistica | Sharding multi-resolver, ODoH RFC 9230, pinning SPKI, `X25519MLKEM768` |
| **4.0.0** | Killswitch a livello di kernel (WFP) e anti-forensics completo dell'host | Egress kernel `default-deny`, sincronizzazione oraria Tor/NTS, eliminazione `hiberfil.sys`/NCSI, randomizzazione MAC |
| **5.0.0** | Massima fortezza autonoma compartimentata | **Arti** (Rust) + `vanguards`, VM gateway Tor Hyper-V stile Whonix, modalità amnesica solo RAM, eBPF Linux, IA 100% locale |

---

## 2.3.0 — Rafforzamento dell'endpoint Windows e osservabilità senza telemetria (minor)

Chiude le perdite native di Windows attorno al livello DNS ed espone una visibilità 100% locale senza alcuna telemetria in uscita.

- [ ] **Disabilitare Windows *Smart Multi-Homed Name Resolution (SMHNR)* e la devoluzione DNS** in `scripts/harden-network-protocols.ps1`: imporre `DisableSmartNameResolution = 1` e `UseDomainNameDevolution = 0` con ripristino completo tramite `-Undo`, fermando le query parallele fuori banda sulle interfacce Wi-Fi/Ethernet/VPN/Hyper-V.
- [ ] **Monitoraggio anti-dirottamento per `hosts`, proxy di sistema/PAC ed eventi firewall in tempo reale**:
  - Sorvegliare `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) e `WinHttpSettings` contro manomissioni silenziose al di fuori di AdGuard Home.
  - Sottoscrittore del registro eventi (`4946`/`4947`/`4948` ed eventi di stato dei servizi) per ripristinare i controlli anti-leak in pochi secondi anziché attendere fino a 10 minuti l'attività di guardia.
- [ ] **Modalità Captive Portal temporizzata (`scripts/captive-portal.ps1 -Minutes 5`)**: bypass temporaneo sicuro per accedere al Wi-Fi di hotel o aeroporti con timer rigido obbligatorio di riblocco automatico (impossibile da dimenticare aperto) più svuotamento pulito di socket/cache al riarmo.
- [ ] **Osservabilità esclusivamente su loopback (`127.0.0.1` in modo rigoroso)**:
  - `scripts/fortress-status.ps1` (`npm run status`): vista istantanea della latenza `53`/`5336`/`9050`, stato dei segreti DPAPI, stato del firewall per profilo, riepilogo della quarantena IA e audit delle liste di filtri.
  - Dashboard statica HTML+JSON ed esportatore Prometheus loopback opt-in (`METRICS_PORT` associato rigorosamente a `127.0.0.1`).
- [ ] **Suite di test Pester e idempotenza dell'installer**: test CI automatizzati per `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor`/`privacy`), `-DryRun` ed esecuzioni consecutive di `install_fortress.ps1` verificando zero attività o regole duplicate.

**Criteri di uscita (2.3.0):** SMHNR e proxy/hosts verificati in `test_fortress.ps1` (**32/32**), riarmo automatico di `captive-portal.ps1` testato, dashboard e metriche associati esclusivamente a `127.0.0.1`, e suite Pester verde in CI (`windows-latest`).

---

## 2.4.0 — Supply chain verificata, fuzzing e integrazione Sandbox (minor)

Estende l'affidabilità dell'origine dai binari di terze parti fino al packaging deterministico e al fuzzing avversariale continuo.

- [ ] **Bootstrapper crittografico dei binari (`scripts/bootstrap-binaries.ps1`)**: verifica automatizzata della **firma GPG di Tor Project** (Tor Expert Bundle), verifica di **`SHASUMS256.txt.sig` di Node.js** e digest firmati fissati per AdGuard Home, Unbound e GoodbyeDPI (fail-closed a qualsiasi discrepanza).
- [ ] **SBOM CycloneDX + Build riproducibili deterministiche**: emettere `fortress-vX.Y.Z.sbom.json` in `release.yml`, generare archivi ZIP deterministici con timestamp normalizzati (`SOURCE_DATE_EPOCH`) e ordinamento canonico, e pubblicare con attestazioni SLSA Provenance.
- [ ] **OpenSSF Scorecard + commit/tag firmati**: integrare Scorecard in CI (obiettivo `>= 8.5`), imporre un workflow di tag/commit Git firmati e regole di protezione del ramo `main`.
- [ ] **Fuzzer del parser DNS e del padding RFC 8467**: suite di fuzzing continua (`fuzz-dns.js`) che sottopone `doh-tor-bridge.js` a intestazioni DNS malformate, puntatori di compressione ciclici, lunghezze limite e frame SOCKS5 corrotti.
- [ ] **Integrazione end-to-end Windows Sandbox (`.wsb`) / VM CI + STRIDE/LINDDUN formale**:
  - Sandbox `.wsb` riproducibile che esegue *installazione → `test_fortress.ps1` → disinstallazione → verifica dello stato pulito*.
  - Aggiornare [docs/THREAT-MODEL.en.md](THREAT-MODEL.it.md) con una matrice formale **STRIDE / LINDDUN** che colleghi ogni minaccia al relativo ID di controllo automatizzato.

**Criteri di uscita (2.4.0):** zero download di binari non verificati, ZIP riproducibile verificato in CI (`zip1.sha256 == zip2.sha256`), `npm run test:fuzz` privo di crash e SBOM firmato allegato alle Release.

---

## 3.0.0 — Parità nativa Linux, privilegio minimo e firma del codice (major)

Fa evolvere la fortezza in una piattaforma multi-SO con rigorosa separazione dei privilegi e firma obbligatoria per l'esecuzione degli script.

- [ ] **Parità nativa Linux (`systemd`, zero Docker richiesto)**:
  - Unità in sandbox (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) per `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` e `fortress-decoy`.
  - Arbitrato nativo di `systemd-resolved` (`DNSStubListener=no`) e stretta integrazione con `scripts/linux/nftables-fortress.sh` (`--tor-uid` e `--unbound-uid`).
- [ ] **Profilo Gateway LAN / OpenWrt / Raspberry Pi**:
  - Distribuzione del firewall DNS perimetrale per reti domestiche/ufficio: `DNAT` trasparente sulla porta `53` tra VLAN ospiti/IoT/principale in modo che i dispositivi chiusi (Smart TV, telefoni, console) non possano aggirare il filtraggio.
- [ ] **Account di servizio virtuali Windows (`NT SERVICE\...`)**: spostare DoH bridge, Decoy e AI Sentinel fuori dai token `SYSTEM`/utente interattivo verso SID di servizio strettamente delimitati con ACL a privilegio minimo su `data\` e `logs\`.
- [ ] **Esecuzione `AllSigned` + manifesto firmato HMAC-DPAPI**:
  - Provisioning del certificato locale di firma del codice (`New-FortressSigningCert` con chiave privata DPAPI/TPM non esportabile) per firmare i file `.ps1` distribuiti e sostituire `-ExecutionPolicy Bypass` con `-ExecutionPolicy AllSigned` in tutte le attività pianificate.
  - Autenticare `fortress.manifest.json` con una chiave **HMAC-SHA256 protetta da DPAPI** in modo che nemmeno un processo amministratore opportunistico possa ricalcolare di nascosto gli hash di script manomessi.
- [ ] **Schema dichiarativo unificato v3**: contratto versionato `fortress.config.json` che consente aggiornamenti senza perdite tra Windows e Linux.

**Criteri di uscita (3.0.0):** i demoni ausiliari non vengono mai eseguiti inutilmente come `SYSTEM`, zero attività `.ps1` non firmate nell'Utilità di pianificazione di Windows, distribuzioni Linux/OpenWrt verificate e migrazione senza perdite da `2.x`.

---

## 3.5.0 — Anonimato DNS distribuito, ODoH e crittografia post-quantistica (minor)

Elimina qualsiasi singolo osservatore upstream e protegge le sessioni DoH da future decifrazioni quantistiche.

- [ ] **Sharding deterministico multi-resolver**: partizionare i domini in modo coerente tramite HMAC con salt su più giurisdizioni indipendenti (Quad9 Svizzera, Mullvad Svezia, DNS.SB Germania, Wikimedia, AdGuard, LibreDNS) su circuiti Tor disgiunti, in modo che **nessun singolo provider DoH** veda mai il profilo di navigazione completo.
- [ ] **Oblivious DoH (ODoH — RFC 9230) su Tor**: query DNS cifrate end-to-end con HPKE all'interno di `doh-tor-bridge.js` instradate tramite server relay e target ODoH separati (il relay vede solo l'uscita Tor senza la query; il target vede solo la query senza collegamento all'origine o al circuito).
- [ ] **Pinning crittografico SPKI + TLS ibrido post-quantistico (`X25519MLKEM768`)**:
  - Fissare gli hash SPKI SHA-256 primari e di backup per ogni upstream per bloccare CA malevole o nodi di uscita Tor compromessi.
  - Preferire lo scambio di chiavi ibrido post-quantistico ovunque supportato da Node/OpenSSL contro attacchi *"harvest now, decrypt later"*.
- [ ] **Anti-rebinding a livello di bridge + cache TTL disaccoppiata con jitter**: scartare gli IP privati RFC1918/ULA restituiti per domini pubblici anche in modalità `tor`, e uniformare i tempi di aggiornamento ottimistico della cache a livello di bridge.
- [ ] **Decoy realistico di 2ª generazione**: curve di attività diurne, raffiche realistiche (*dominio della pagina + sottorisorse CDN reali*) e seeding PRNG crittografico per singola installazione affinché ogni nodo della fortezza emetta una firma di traffico distinta.

**Criteri di uscita (3.5.0):** test automatizzati ODoH RFC 9230 e test negativi di pinning SPKI, anti-rebinding del bridge verificato e sharding multi-provider con visibilità nulla per ogni singolo provider.

---

## 4.0.0 — Isolamento di rete nel kernel (WFP), ora Tor e anti-forensics (major)

Blinda l'intero stack di rete all'interno del kernel Windows e chiude i vettori di canali laterali e di persistenza forense.

- [ ] **Killswitch Windows Filtering Platform (WFP) a livello di kernel**:
  - Policy in uscita WFP opt-in reversibile **`default-deny`**: scarta tutto il traffico in uscita non-loopback eccetto `tor.exe` (o `Unbound` esplicitamente delimitato in `privacy`), DNS loopback (`53`) e una allowlist esplicita di applicazioni firmate.
  - Impedisce a browser, telemetria o malware di eludere i controlli tramite IP letterali, proxy incorporati o porte DoH non standard.
- [ ] **Sincronizzazione anonima dell'orologio senza perdite (`sdwdate` / NTS su Tor)**:
  - Disabilitare la sincronizzazione in chiaro `time.windows.com` e derivare l'ora attendibile (critica per Tor/TLS/DNSSEC) dalla mediana delle intestazioni HTTPS `Date` su circuiti Tor disgiunti oppure tramite **Network Time Security (NTS)** autenticato.
- [ ] **Soppressione telemetria NCSI e anti-forensics completo dell'host**:
  - Commutare le sonde **NCSI** di Windows (`msftconnecttest.com`) in modalità passiva/locale affinché le schede di rete non inviino beacon alla connessione.
  - Disabilitare l'ibernazione (`hiberfil.sys` contiene snapshot della RAM inclusa la querylog in memoria), abilitare `ClearPageFileAtShutdown = 1`, verificare lo stato BitLocker TPM+PIN e verificare la **randomizzazione MAC Wi-Fi** per SSID nella suite di test.
- [ ] **Controllo WebRTC / QUIC per processo e server DoT/DoH interno opzionale**: protezioni granulari anti-leak WebRTC/QUIC più endpoint locale opzionale DoT (`853`) / DoH (`443`) firmato da CA locale per i client mobili moderni in LAN.

**Criteri di uscita (4.0.0):** la cattura pacchetti sulla NIC fisica dimostra zero frame DNS, NTP o NCSI in chiaro al di fuori di Tor con WFP abilitato; assenza verificata di `hiberfil.sys` e di artefatti forensi su disco.

---

## 5.0.0 — Massima fortezza autonoma: Arti (Rust), Vanguards e Gateway Hyper-V stile Whonix (major)

Culmine architetturale progettato per resistere anche alla compromissione dello spazio utente sulla workstation host, combinando sicurezza della memoria, compartimentazione fisica/virtuale e autonomia zero-cloud.

- [ ] **Motore Tor Rust di nuova generazione (`Arti`) + `vanguards`**:
  - Migrazione modulare da `tor.exe` in C al demone Rust **Arti** memory-safe del Tor Project con isolamento nativo degli stream e difesa a livello di circuito `vanguards` contro la scoperta delle guardie e gli attacchi Sybil temporali.
- [ ] **Gateway Tor compartimentato Hyper-V / WSL2 (`Fortress-Gateway VM`, modello Whonix)**:
  - Micro-VM Linux automatizzata che funge da gateway isolando Tor/Arti + `nftables` + AdGuard Home + bridge DoH/ODoH.
  - La workstation Windows si collega esclusivamente a uno switch virtuale interno **senza alcuna rotta NIC fisica verso Internet**: anche se un malware o un browser compromesso aggirasse i controlli locali di Windows, mancherebbe fisicamente di qualsiasi percorso di rete per aggirare la VM Tor Gateway.
- [ ] **Profilo amnesico effimero solo in RAM (`Amnesic Profile`)**:
  - Esegue cache, `checked_domains`, `ai_quarantine`, configurazione runtime e log interamente all'interno di un volume RAMDisk cifrato con **zero scritture su SSD/NVMe** e azzeramento crittografico delle chiavi allo spegnimento.
- [ ] **Applicazione Linux eBPF / LSM + AI Sentinel locale zero-cloud**:
  - Filtri kernel `eBPF` per cgroup/UID che bloccano l'esfiltrazione occulta via DNS/DoH/ICMP su Linux anche da binari utente compromessi.
  - Motore DGA e beacon C2 completamente offline con inferenza locale quantizzata (ONNX / Ollama loopback < 300 MB di RAM) e zero trasmissioni esterne di metadati o hash.
- [ ] **Suite completa di certificazione v5.0 (60+ controlli + audit esterno)**:
  - Audit end-to-end dal vivo su isolamento Hyper-V, policy kernel WFP, Arti/vanguards, ODoH, pinning SPKI, randomizzazione MAC, sincronizzazione oraria Tor, zero scritture su disco e integrità `AllSigned` + HMAC.

**Criteri di uscita (5.0.0):** resistenza riproducibile al bypass contro processi host non privilegiati e browser compromessi sotto isolamento Hyper-V + WFP; verifica di zero scritture su disco in modalità amnesica; zero chiamate esterne in chiaro o chiamate cloud obbligatorie; suite **60/60** verde su Windows e Linux.

---

## Idee valutate e scartate (o strettamente delimitate)

- **Blocco globale incondizionato della `443/UDP` (tutto QUIC)**: interrompe YouTube, HTTP/3 e le videoconferenze legittime. Dalla `2.2.x`, la **`443/UDP` è bloccata rigorosamente per gli IP DoH pubblici noti** insieme alla `853/UDP` (DoQ); la policy QUIC per singola applicazione arriverà nella `4.0.0`.
- **Doppio VPN commerciale su Tor senza compartimentazione**: aumenta la latenza e introduce un punto di fiducia centralizzato senza migliorare l'anonimato rispetto ai circuiti Tor a 3 hop.
- **Mutazione delle mappature delle DLL di sistema Windows protette (`ServiceDll` / `ipnathlp.dll.disabled`)**: viola [SECURITY.en.md](../SECURITY.en.md) e si rompe con gli aggiornamenti di Windows. L'arbitrato della porta `53` utilizza rigorosamente le impostazioni DNS native di `SharedAccess` (`IcsDnsEnabled = 0`) oppure la compartimentazione WFP/Hyper-V.

---

## Aggiornamento v2.2.9

Questa traduzione si basa sulla versione 2.2.3 conservata nel backup locale. Le novità 2.2.4–2.2.9 (installer verificato SHA-256/Authenticode, notifiche Snort fail-closed via Tor, failsafe DNS tollerante, 55 regole Snort e 12 lingue) sono in [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
