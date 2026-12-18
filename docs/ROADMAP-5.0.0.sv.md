# Roadmap Master: DNS 2.2.4 → 5.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **vägledande princip:** Ingen version publiceras per dag eller av kosmetika Varje milstolpe framsteg endast som **alla** dess utgångskriterier har automatiserat CI och faktiska Suite (`scripts/test_fortress.ps1`) kontroll, utan att offra stabilitet eller lova falska garantier på [docs/LIMITS.md](LIMITS.sv.md).

## Nuvarande status (`2.2.4` produktionsbas)

Den nuvarande kärnan löser för närvarande DNS-planet med verifierade garantier:

-  **Försedda DNS (DNS) `tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 timme RAM, `statistics` 24 h) ansluten till bron `doh-tor-bridge.js` (`User-Agent` Pensionering *EDNS0 Paving* RFC 8467 vid 128 B, RFC 1929 rotation `IsolateSOCKSAuth` Primär Quad9 + Cloudflare backup) eller en **Unbound Pensionering** (`127.0.0.1:5335` Anti-Denying `private-address:`, `deny-any: yes` automatisk brandvägg och Linux stöd `--unbound-uid`).
-  **Harden övervakning och hemligheter**: `CookieAuthentication 1` krävs vid Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), kryptering DPAPI `LocalMachine` in i `config/.env` (`protect-env-secrets.ps1`), anti-bypass blockad DoT `853/TCP` DoQ `853/UDP`, mDNS `5353` och IPS DoH in i `443` Chrome / Edge / Brave / Firefox utan DoH eller direkt WebRTC, pitchers utan osäker uppblick `PATH` och härdade Docker behållare (`USER tor`, `cap_drop: ALL`, `read_only`).
- **A och en privat skylt**: samråd med Gemini tunelized av Tor SOCKS5 (`AI_USE_TOR=1`, Fail-closed), HMAC (`data/checked_domains.json`), tillfällig karantän med TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), extern lista healer (`audit-filter-lists.ps1`) och lure generator med CSPRNG (`crypto.randomInt`) och triangulär distribution.
- **IDS från värd och friktionsfri** display: Snort 2.9.x Win64 i passivt läge (`2.2.3`, 27 regler, `SnortIDS` service, `ntfy` varningar via Tor, rotation och omvandling) och installation med ett enda dubbelklick (`2.2.4`, `INSTALAR-TODO.cmd`, officiella nedladdningar och API AdGuard assistans).
- **Supply Chain verifierad**: All GitHub Actions etablerad av oföränderliga SHA, SLSA Provenance kryptografiska atstation Reforms, **CodeQL** JS, AST detektering av `[switch]` kollisioner, sjöjungfru validator och **Suite 28** kontroller.

---

## Evolutionär arkitektur ca 5.0.0

```mermaid
flowchart LR
    V22["v2.2.4<br/>DNS+Tor+DPAPI+Snort<br/>(Actual)"] --> V23["v2.3.0<br/>Endpoint Windows +<br/>Observabilidad Loopback"]
    V23 --> V24["v2.4.0<br/>SBOM + Reproducible +<br/>Sandbox CI + Fuzzing"]
    V24 --> V30["v3.0.0<br/>Paridad Linux systemd +<br/>AllSigned + HMAC"]
    V30 --> V35["v3.5.0<br/>Sharding Multi-DoH +<br/>ODoH + Post-Cuántico"]
    V35 --> V40["v4.0.0<br/>WFP Kernel Killswitch +<br/>Hora Tor + Anti-Forense"]
    V40 --> V50["v5.0.0<br/>Arti Rust + Vanguards +<br/>Pasarela Hyper-V Whonix"]
```

---

## Sammanfattning av versioner upp till 5.0.0

| Version | Huvudpelare | Nyckelmål |
|---|---|---|
| **2.3.0** | endpoint Windows och synlighet utan telemeter | SMHNR, övervaka `hosts` / proxy, orsaka Portal, Loopback Panel, Pester |
| **2.4.0** | Kontrollerad leveranskedja och extrema tester | SBOM CycloneDX, Scherecard, GPG / SHA binärer, fuzzy, Sandbox CI |
| **3.0.0** | Linux / Ruster Parity och Minsta privilegier | `systemd`, VLAN / OpenWrt Units, `NT SERVICE`, `AllSigned` konton, HMAC manifold |
| **3.5.0** | Redistributed DNS och post-quantum kryptografi | Multioperativ skärning, ODOH RFC 9230, SPKI pinning, `X25519MLKEM768` |
| **4.0.0** | Killswitch från Kernel (WFP) och komplett anti-forensic värd | `default-deny` skär i kärna, timme av Tor / NTS, utan `hiberfil.sys` / NCSI, MAC randomiserade |
| **5.0.0** | Maximal autonoma fackförband fästning | **Arti** (Rust) + `vanguards` motor, isolerad Hyper-V bärare typ Whonix, RAM-bara, eBPF Linux, En 100% lokal |

---

## 2.3.0 - slutpunkt Windows och synlighet utan telemetri (mindre)

Stäng de inhemska läckorna som Windows själv ger om DNS och ger lokal synlighet 100% utan att skicka utanför telemetri.

- [ ] ***Smart Multi Homed Name Resolution (SMHNR)* och DNS** tillbaka på `scripts/harden-network-protocols.ps1`: att ställa in `DisableSmartNameResolution = 1` och `UseDomainNameDevolution = 0` med fullständig omvandling via `-Undo`, undvika tysta parallella konsultationer utanför den primära vägen när de samexisterar med Wi-Fi, Ethernet, VPN eller Hyper-V.
- [ ] **Övervakning anti-`hosts` kapning, system Proxy och brandvägg händelser i realtid**:
  - För att upptäcka obehöriga ändringar i `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) och `WinHttpSettings`.
  - Event Log Light-abonnemang (IDs `4946` / `4947` / `4948` och servicestatusförändringar) för att återställa anti-escape regler på några sekunder istället för att vänta 10 minuter för Guardian.
- [ ] **tillfälligt läge för orsaker (`scripts/captive-portal.ps1 -Minutes 5`)**: säker paus för att autentiseras i nätverk av hotell, flygplatser eller tåg med nödvändiga tidpunkter för autoReactivation (omöjligt att glömma den öppna fästningen) och rensa bort uttag / cache på nära håll.
- [ ] **Loopback utan telemetri (`127.0.0.1`)**:
  - `scripts/fortress-status.ps1` (`npm run status`): Omedelbar sammanfattning av latens `53` / `5336` / `9050`, hemlig status DPAPI, profilregler, sista status för AI Sentinel och filterrevision.
  - Local Static Panel HTML + JSON och Prometheus Meter Exporter Optional Loopback (`METRICS_PORT` på `127.0.0.1`, aldrig utsatt för LAN).
- [ ] **Suite Pester + övervakning av**-kraft: Automatiska tester av `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` och dubbla körning av `install_fortress.ps1` utan dubblering av uppgifter och regler.

**Utgångskriterier (2.3.0):** SMHNR och proxy / värdar övervakas på `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` testade med automatisk faktisk stängning, Panel / Prometheus verifierade endast på `127.0.0.1` och pester Suite Green i CI (`windows-latest`).

---

## 2.4.0 - Rapporterad försörjningskedja, fuzzy och faktisk integration (mindre)

Utöka förtroendet för ursprung från externa binärer till reproduktion och kontinuerlig negativ testning.

- [ ] **Unified kryptografisk binär (`scripts/bootstrap-binaries.ps1`)** nedladdning och kontroll: en officiell **GPG-teckenkontroll på Tor Project** (Tor Expert Bundle), `SHASUMS256.txt.sig` officiell **Node.js** och undertecknade manifold hashes / signaturer för AdGuard Home, Unbound och GoodbyeDPI (en abort i felslutet om något tecken misslyckas).
- [ ] **SBOM CycloneDX + Reducibles**: generera `fortress-vX.Y.Z.sbom.json` på `release.yml`, packa ZIP med order och kanoniska datum (`SOURCE_DATE_EPOCH`) för bit-a-bit `SHA256` övervakning och publicera båda artefakter med SLSA Provenance atstation.
- [ ] **OpenSSF Scherecard + åtaganden och undertecknade**-taggar: integrera Scherecard i CI med `>= 8.5`-mål, dokument SSH / GPG-signaturflöde som krävs för underhålls- och skyddsregler vid `main`.
- [ ] **Fuzing av DNS-parsern och pounding RFC 8467**: Automatiserat batteri (`fuzz-dns.js`) genom att släppa tusentals missbildade DNS-paket, cykliska tabletter, gränslängder och korrupta SOCKS5-loopar på `doh-tor-bridge.js`.
- [ ] **Isolerad integration i Windows Sandbox (`.wsb`) / VM från CI + STRIDE formell**:
  - Miljö `.wsb` Reducible som kör full cykel *installera → `test_fortress.ps1` → Avinstallera → kontrollera klar status*.
  - Uppdatering av [docs/THREAT-MODEL.md](THREAT-MODEL.sv.md) med formell **STRIDE / LINDDUN** matris genom att länka varje hot direkt till Suite Test ID.

**Utgångskriterier (2.4.0):** noll nedladdningar utan kryptografiska kontroller, DIY Reducible Building (`zip1.sha256 == zip2.sha256`), Fusing utan kraschar på `npm run test:fuzz` och SBOM undertecknad bifogad till Release.

---

## 3.0.0 - Linux riktig paritet, lägsta privilegier och kod signerad (större)

Omformar fästningen till en multi-systemplattform med strikt åtskillnad av privilegier och inbyggd prestandaövervakning.

- [ ] **Linux infödda paritet (`systemd` utan Docker)**:
  - Harden tjänster (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) för `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` och `fortress-decoy`.
  - `systemd-resolved` (`DNSStubListener=no`) infödd stöd och automatisk integration med `scripts/linux/nftables-fortress.sh` (`--tor-uid` och `--unbound-uid`).
- [ ] **Profil Gateway LAN / OpenWrit / Raspberry Pi**:
  - Pensionering som lokala DNS perimetrala nätbrandväggar: transparent fångst (`DNAT` port `53` till AdGuard Home på porten) av VLAN (huvud, gäst, IoT / Smart TV) hindrar slutna enheter från att använda sin egen DNS.
- [ ] **Virtual Service-konton i Windows (`NT SERVICE\...`)**: Ta bort DoH, Decoy och Sentinel AI-bron från `SYSTEM` eller interaktiv användare till minsta privilegieringstjänstkonton med exklusiv ACL-åtkomst till `data\` / `logs\`.
- [ ] **Execution `AllSigned` + signerade HMAC-DPAP**:
  - Säkra lokal signatur certifikat (`New-FortressSigningCert`) generator med privat nyckel skyddad av DPAPI / TPM icke-export för att underteckna alla `.ps1` i displayen och ersätta `-ExecutionPolicy Bypass` med `-ExecutionPolicy AllSigned` för alla schemalagda uppgifter.
  - Ersätt platt `fortress.manifest.json` med en autentiserad manifold med **HMAC-SHA256** vars nyckel liv skyddas på lokal lager DPAPI / LSA, förhindrar en skadlig kod från att förkroppsliga manifold efter att ha ändrat ett manus.
- [ ] **Unified V3 kontrakt**: `fortress.config.json` Rapporterbart schema / Stretched Automatic Migration Scheme mellan versioner utan förlust av regler och hemligheter.

**Utgångskriterier (3.0.0):** Ingen hjälpprocess körs som `SYSTEM` utan behov, noll icke-signerade skript under Windows schemalagda uppgifter, funktionell paritet verifierad vid Ubuntu / Debian / OpenWrit och testad automatisk migration från `2.x`.

---

## 3.5.0 - Redistributed DNS anonimate, ODOH och post-quantum kryptografi (mindre)

Eliminerar den unika observationspunkten från uppströms och skyddar DoH-sessioner från framtida kvantfångst och dechiffer.

- [ ] **dela multideterministisk multi-resolution**: Avgår varje domän konsekvent genom att använda HMAC med salt till en roterande uppsättning resolutionsagenter i oberoende jurisdiktioner (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard och LibreDNS) med hjälp av Tor-kretsar som bryts ner av leverantören så att **inte kommer att ha någon unik**-upplösning för att forma alla dina konsultationer.
- [ ] **Stängt DoH (OdoH - RFC 9230) ovanför Tor**: `doh-tor-bridge.js` stöd för end-to-end HpKE-kryptering för att rikta sig genom ett annat OdoH-relä (avslappningen ser utgången Tor-kretsen men konsulterar inte dem) Målet betecknar konsultationen men vet inte ingångsreläet och din krets).
- [ ] **Pinning SPKI kryptografiska + Post- kvant TLS (`X25519MLKEM768`)** förhandlingar:
  - Fyllning av SPKI SHA-256 (primär + backup) utskrifter av varje DoH / ODOH uppströms för att neutralisera funktionsfel CA och noder.
  - Kräver post-quantum hybrid utbyte så snart Node / OpenSSL-versionen stöder den för att besegra *-modellen "harvel now, decrypt later"*.
- [ ] **Rebinding skydd vid DoH + cache bron med en förinställning med** Jitter:
  - Analysera varje binär respons på `doh-tor-bridge.js` under `tor`-profilen och utesluta privata bilder (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) återvände till offentliga domäner.
  - Lägg till ljus cache skikt mjukas på bron för att undvika filtrering till uppströms upplösning den exakta TTL-kadensen av den optimistiska cache.
- [ ] **Realist DNS DIY från andra generationens**: aktivitetsmodeller efter tidsintervall (Night Rest vs. Day Farms), korrelerade sekvenser (*webbplats + faktiska CDN +* subresources) och ihållande maskin kryptografiska frö för att ta bort utskrifter som delas av fort användare.

**Utgångskriterier (3.5.0):** Unit Test RFC 9230 (OdoH) + SPKI pinning negativ (förändrad intygsavslag), anti-reeling verifierad vid DoH bro och multi-leverantör utan unikt förtroende.

---

## 4.0.0 - Isolering av nätverk av Kernel (WFP), säker och anti-forensisk timme (större)

Säkra hela nätverksplanet runt DNS inuti Windows-kärnan och ta bort sekundära läckande och rättsmedicinska spårkanaler.

- [ ] **Killswitch infödd till Kernel Windows Filtering Platform (WFP)**:
  - Valfri och reversibel kärna / WFP-modul med policy **`default-deny` pension**: blockerar all trafik ur loopback men `tor.exe` (eller `Unbound` explicit `privacy`), port loopback `53` och en strikt lista över signerade eller godkända applikationer.
  - Det förhindrar webbläsare, telemetri eller skadlig kod från att använda bokstavliga bilder, inbäddad proxy eller DoH vid icke-standardportar utan att passera genom den tillåtna tunneln.
- [ ] **Unknown Unleaked Hours (`sdwdate` / NTS ovanför Tor)**:
  - Avgå tydliga konsultationer med `time.windows.com` och synkronisera klockan (kritisk för Tor och TLS / DNSSEC) med hjälp av medel `Date` HTTPS-huvud kryptografi med oberoende Tor-kretsar eller med hjälp av **NTS (Network Time Security)** med auktoriserad rutt.
- [ ] **Network Sound Removal (`NCSI`) och fullständig anti-forensisk skärpning**:
  - Passera **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) till passiv eller lokal verifier så att Windows inte filtrerar varje Wi-Fi / kabelanslutning innan du laddar upp webbläsaren.
  - Deaktivera hibernation (`powercfg /hibernate off` -> tar bort `hiberfil.sys` där minne med querylog förvandlas till RAM), aktivera `ClearPageFileAtShutdown = 1`, BitLocker kryptering verifierad med TPM + pIN-skydd och kontrollera för **Mac randomization genom nätverk Wi-Fi** i Suite.
- [ ] **Granular Control WebRTC / QUIC / HTTp3 och valfria lokala TLS**:
  - STUN / TURN-genväg och QUIC UDP / 443 kan konfigureras av webbläsare / process utan att bryta auktoriserade videosamtal samt endpoint DNS-upper-TLS (`853`) / DNS-upper HTTPS (`443`) med valfri lokal CA för mobilappar eller LAN-webbläsare.

**Utgångskriterier (4.0.0):**-fångst av paket i fysisk adapter (`pcap` / Network Monitor) som visar noll klara DNS, NTP och NCSI-utbyten med aktiv WFP. anti-forensisk revision utan `hiberfil.sys` och RAM läcker på skivan.

---

## 5.0.0 - Maximal autonom fästning: Arti (Rust), Vanguards och Hyper-V Passage

Arkitekturproduktion som syftar till att motstå även åtaganden i värdsystemens användarutrymme med minnessäkerhet, fysisk / virtuell kompartmentalisering och total molnfri autonomi.

- [ ] **Modern Test Engine på Rust (`Arti`) + `vanguards`** skydd:
  - Modulär migrering från `tor.exe` (C) till **Arti** (officiellt genomförande vid Rust minnessäkra från Tor-projektet) med inbyggd isolering av flöde / applikationskretsar och `vanguards` lagerskydd från övervakning och tillfälliga Sybil attacker.
- [ ] **Compartmentalised Passage Hyper-V / WSL2 Style Whonix (`Fortress-Gateway VM`)**:
  - Automatisk visning av en dedikerad Linux-paddel med Tor / Arti + `nftables` + AdGuard Home och DoH / OdoH-bro.
  - Windows-arbetsmaskinen ansluter bara till en intern virtuell switch utan direktlänk till den fysiska routern: Även om en engagerad angripare eller webbläsare får missa lokala regler på Windows, har **fysiskt inte en internetväg utanför VM Tor**-gateway.
- [ ] **Amnesic RAM-Only (`Amnesic Profile`)**-profil:
  - Förmåga att starta alla statliga komponenter (cachés, `checked_domains`, `ai_quarantine`, levande konfiguration, ephemer-loggar) i en tillfällig krypterad RAM-volym med **noll texturer på SSD / NVMe** och kryptografisk förstörelse av efemära nycklar medan du stänger ner datorn.
- [ ] **Isolation eBPF / LSM på Linux och lokal A Rye (Zero-Cloud)**:
  - I Linux, `eBPF` filter av *cgroup / UID* förhindra dNS / DoH / ICMPs hemliga exfiltration även för manipulerade binärer.
  - DGA och C2 beacon detection motor baserad på kvantifierad lokal inferens (ONNX / Olama loopback, < 300 MB RAM) och entropi / n-gram förhållande utan att skicka några metadata eller hashes utanför maskinen.
- [ ] **Comprehensive Certification v5.0 (60 + kontroller och oberoende revision)**:
  - Full levande övervakning Suite täcker Hyper-V isolering, WFP politik i kärna, Arti / vangardes, OdoH, SPKI pinning, MAC rotation, anonym tid, disc och HMAC-AllSigned integritet.

**Utgångskriterier (5.0.0):** Reducible Bypass motstånd demonstration från icke-privilegierad användarprocess och från dedikerad webbläsare under Hyper-V + WFP-fack cero-disc minne i amnesisk testade läge; 0 tydliga utlägg och nödvändiga molnberoende Suite **60 / 60** grönt med Windows och Linux.

---

## Idéer som utvärderas och avvisas (eller listas efter design)

- **För att blockera QUIC (`443/UDP`) globalt utan åtskillnad av process / IP**: Degradera YouTube, HTTP / 3 och legitima videosamtal. I `2.2.x` Vi blockerar **`443/UDP` bara för att ta del av DoH offentlig information** och `853/UDP` (DOQ) välj övervakning via app anländer till `4.0.0`.
- **Dubbel kommersiell VPN till Tor utan**-fack: lägger till latens och central självförtroende yta utan att förbättra anonymiteten till 3-leapt Tor-krets.
- **Handle DLL skyddad från system (`ServiceDll` / `ipnathlp.dll.disabled`)**: Det bryter mot [SECURITY.md](../SECURITY.sv.md)s principer och leder till brott efter Windows Update. `53`-portarbitrationen utförs uteslutande genom inhemsk konfiguration (`IcsDnsEnabled = 0`) eller WFP / Hyper-V-kompartmentalisering.
