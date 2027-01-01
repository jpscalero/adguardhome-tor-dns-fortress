# 🔍 Komplett teknisk revision - adguardome-tor-dns-fästning

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Releaseanteckning v3.0.0 (2027-01-01):** live-revision i produktion + full integration av **Fortress XDR Local v4.5.2** (inbyggd Sysmon `wevtapi.dll`, operativ `<NetworkConnect onmatch="exclude">`, JA4-strömning utan timeouts, städning av kvarlämnade `llama-server.exe` med **0 MiB VRAM i viloläge**, `Dnscache` i DNS Bypass, strikt persistensfilter och anti-FP i grafen), utökning av **Snort IDS till 76 regler** validerade med `snort -T`, rensning av kvarvarande ACE:er (`S-1-5-21-...`) i `Grant-Acl` och `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** samt **174 automatiserade tester + 29/29 live-kontroller**.

> **Releaseanteckning v2.3.0 (2026-12-21):** fynden F-01..F-31 från faserna 3–4k ingår i utgåva 2.3.0 med fail-closed failsafe som standard, Snort-ACL per omfång, globala mutex utan `Users`, IPv6-DoH i nftables och PSSA med 0 blockerande regler.

> Datum: 30/09/2026 · Senast reviderad: 18/12/2026 (v2.2.10) · Revisor: Buffy (Codebuff) · Pension: Antigravity DevOps Team · Status: **100% korrigerad och kontrollera**

## Övergripande dom
Alla kritiska fynd (C1 till C7) och förbättring (M1 till M20) har rättats helt. PowerShell-skript har UTF-8 med BOM-kodning och passera syntaxövervakning med 0 fel i PowerShell 5.1 och 7. Master mall bildar 100% av DNS uppströms trafik genom Tors SOCKS5 proxy. Port skiljedom 53 fungerar med strikt vit lista. Node.js kunder implementerar dedikerade HTTP-agenter, signalhantering och backoff; och dokumentation omfattar säkerhetspolicyer, operativa risker och formell förändringslogg.

---

## 🔴 CRITICS (bryter installation eller säkerhet)

### C1. `install_fortress.ps1` kan inte köras - utan BOM, PowerShell 5.1 bryter det - `[CORREGIDO]`
- **-lösning implementerad:**Alla PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) skript konverterades till**UTF-8 med BOM** (`0xEF, 0xBB, 0xBF`). Ett `bom-check` steg lades till i `scripts` GitHub Actions jobb som automatiskt värderar närvaron av rubriken på varje begåvning.
- **-verifiering:** `[System.Management.Automation.Language.Parser]::ParseFile()` körs framgångsrikt under PowerShell 5.1 och PS 7 utan varningar och fel (0 fel).

### C2. Magistermallen lovar Tor men DNS passerar inte genom Tor - `[CORREGIDO]`
- **-lösning implementerad:** Vid `config/AdGuardHome.template.yaml` uppdaterades alla `upstream_dns`-direktiv till explicit proxyformat:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
Rena bokstavliga bilder hölls på `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) och skillnaden mellan `http_proxy` (uppdateringar och listor) och `upstream_dns socks5://` (faktisk DNS-trafik) dokumenterades tydligt i YAMLs kommentarer.

### C3. `docs/WINDOWS_PORT_53_FIX.md` rekommenderar att inaktivera `ServiceDll` från SharedAccess - bryter Windows-funktioner - `[CORREGIDO]`
- **-lösning implementerad:**`ServiceDll = ipnathlp.dll.disabled`-mutationen i `scripts/install_fortress.ps1` eliminerades helt. Vid `docs/WINDOWS_PORT_53_FIX.md` utarbetades avsnittet om destruktiv neutralisering och ett formellt avsnitt av**Reversibility and Restoration**, dokumenterar hur man vänder värden i Windows-registret (`%SystemRoot%\System32\ipnathlp.dll`) och varför `IcsDnsEnabled=0` med tigrar bortskaffande är den tydliga och icke-invasiva metoden.

### C4. `watchdog.ps1` dödar alla portar 53 (förutom AdGuardHome) - `[CORREGIDO]`
- **-lösning implementerad:** I `scripts/watchdog.ps1` (avsnitt 2.5) implementerades en säker vit lista över systemprocesser (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). vakthunden tvingar endast kvarhållande (`Stop-Process -Force`) om det är klart att processen tillhör `SharedAccess` (ICS) eller är kopplad till `ipnathlp.dll`-filen. I alla andra fall utfärdas en post i loggen utan att avbryta systemprocesser.

### C5. `ai_dns_guard.js` stänger inte HTTP-anslutningar om svaret inte når `end` - `[CORREGIDO]`
- **-lösning implementerad:** I `scripts/ai_dns_guard.js` var både `aghRequest` och `askGemini` refactorized för att använda dedikerade `http.Agent` och `https.Agent` agenter med `keepAlive: false` och `maxSockets: 4`. Läsarna lades till i `'aborted'`-händelsen, tvångsförstörelse av uttag med `req.destroy()` på alla fel / timeout-rutter och clear-off-hanterare med `SIGINT` och `SIGTERM`-tecken.

### C6. `ai_dns_guard.js` förblir med AdGuards platta textuppgifter på `.env` - `[CORREGIDO]`
- **-lösning implementerad:** En parser av mer strikta miljövariabler som ignorerar kommentarlinjer (`#` och `;`) och jubel kring matcher genomfördes. De bästa säkerhetspraxisen dokumenterades på `SECURITY.md` och den relaterade varningen lades till på `config/.env.example`.

### C7. `torrc.template` har ett direktiv utan verklig effekt + farliga värden - `[CORREGIDO]`
- **-lösning implementerad:** I `config/torrc.template` uppdaterades `MaxCircuitDirtiness 600` (förhindra massiv krets churn), `ControlPort 127.0.0.1:9051` aktiverades, autentiseringsproceduren dokumenterades med hjälp av `HashedControlPassword`, detaljerade kommentarer lades till för varje parameter och `scripts/watchdog.ps1` (`Invoke-TorNewNym`) stöd lades till för att rotera kretsar med en kontrollerad form om `TOR_CONTROL_PASSWORD` etablerades.

---

## 🟡 IMPORTANTS (kvalitet, tillförlitlighet, underhåll)

### M1. Arbetsflödet CI finns på din skiva men inte på GitHub - `[CORREGIDO]`
- **-lösning implementerad:** Det kompletta arbetsflödet utarbetades och validerades vid `.github/workflows/main.yml`, inklusive korsbekräftelse av PowerShell (5.1 och 7), BOM-kontroll, JavaScript-syntax med `node --check`, statisk säkerhetsanalys och validering av YAML-mallar.

### M2. IQ skannar hemligheter bara på HEAD, inte historisk - `[CORREGIDO]`
- **-lösning implementerad:** Den officiella `gitleaks/gitleaks-action@v2` med `fetch-depth: 0` integrerades i CI-arbetsflödet för att genomföra en revision av den fullständiga historien av åtaganden att söka efter utmaningar eller utmaningar.

### M3. `README.md` lovar ett 10 / 10-test som misslyckades i en ren installation - `[CORREGIDO]`
- **-lösning implementerad:** `scripts/test_fortress.ps1` uppdaterades för att klassificera valfria Node.js-baserade moduler (`ai_dns_guard.js` och `decoy_dns.js`) med informationsgula fläckar (`AVISO`), som anger "DIY CRITICAL NUCLEO" när de 8 viktiga tjänsterna är operativa.

### M4. `watchdog.ps1` har ingen tidsgräns eller dödlig felhantering - `[CORREGIDO]`
- **-lösning implementerad:** Kroppen av `scripts/watchdog.ps1` huvudslinga var inkapslad i globala `try/catch` block för att undvika tysta fall. En kontinuerlig registreringsmekanism vid `watchdog.heartbeat` och upptäckt av förlorade cykler (> 10 minuter) lades till under start.

### M5. `test_fortress.ps1` skiljer inte mellan "stop service" och "port ockuperad av en annan" - `[CORREGIDO]`
- **lösning implementerad:** Hamnen kontrollerar 53, 9050, 5350 och SharedAccess status trycker nu specifika diagnoser med detaljer om FIP, namnet på konfliktprocessen och föreslog korrigerande åtgärder.

### M6. `decoy_dns.js` löser alltid mot `127.0.0.1` utan att verifiera att AdGuard Home lever - `[CORREGIDO]`
- **-lösning implementerad:** Funktionen `verifyConnectivity()` införlivades i `scripts/decoy_dns.js` med upp till 5 återförsök och exponentiella retreationer (5s till 30s) innan du börjar skicka plantor, in i försämrat läge utan mättnad av loggar om AdGuard Home var otillgänglig.

### M7. `decoy_dns.js` varierar inte domäner tillräckligt (hans egen fingeravtryck) - `[CORREGIDO]`
- **-lösning implementerad:** Generatorn utökades med en andra grupp populära webbdomäner (`POPULAR_DOMAINS` nyheter, e-handel, streaming och teknik), fördela konsultationerna till ett förhållande av 70% akademisk och vetenskaplig trafik och 30% allmän webbtrafik med dynamisk jitter (20-55).

### M8. `build_master_fortress.js` och `generate_config.js` har hardcore vägar till `C:\AdGuardHome` - `[CORREGIDO]`
- **-lösning implementerad:** Alla verktyg på `tools/*.js` parameteriserades för att stödja `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, kommandorad argument stöd, dynamisk sektion detektering efter `user_rules` (undvika styva nedskärningar av radnummer) och verifiering av existensen av källfiler.

### M9. `config/.env.example` använder INI (`[TEMPLATE]`) format som `ai_dns_guard.js` inte förstår - `[CORREGIDO]`
- **-lösning implementerad:** `config/.env.example` homogeniserades med `CLAVE=VALOR` standard syntax och regelbunden läsning uttryck vid `scripts/ai_dns_guard.js` förbättrades för att utesluta kommentarer och skära komposter.

### M10. `launchers/*.vbs` syftar till hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- **-lösning implementerad:** De tre VBScript-filerna (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) använder nu `WScript.ScriptFullName` och `Scripting.FileSystemObject` för att dynamiskt beräkna skriptets väg att köras, söker både i den aktuella katalogen och systermappar (`../scripts/`).

### M11. `package.json` har inte `engines`, eller väl synliga `license`, eller installationsskript - `[CORREGIDO]`
- **-lösning implementerad:** Metadata uppdaterades på `package.json` genom att lägga till `"engines": { "node": ">=18" }`, `test` och `test:health` skript, `postinstall` information krok, `repository` fält, `bugs`, `homepage` och MIT licens.

### M12. Ingen `CONTRIBUTING.md`, `SECURITY.md` och utfärda mallar - `[CORREGIDO]`
- **-lösning implementerad:** `SECURITY.md` (koordinerad utåtriktad och privat rapportpolitik) och `CONTRIBUTING.md` (kodningsstandarder, UTF-8 BOM-krav och åtagandekonventioner) har fastställts.

### M13. Wiki lever som en manuell submodul men är inte registrerad som en git submodul - `[CORREGIDO]`
- **-lösning implementerad:** Wiki ligger i sitt dedikerade officiella förvar av GitHub Wiki (`adguardhome-tor-dns-fortress.wiki.git`) och förblir synkroniserad och kanoniskt kopplad från `README.md`.

### M14. `.gitignore` exkluderar `wiki/` men de spårar också lösa filer - `[CORREGIDO]`
- **-lösning implementerad:** `.gitignore` dokument med precision uteslutning av lokala kopior av wiki och förhindrar läkning av referenser, cachefiler eller inloggning.

### M15. Dubbel och utan en unik källa till sanning - `[CORREGIDO]`
- **-lösning implementerad:** Arkitekturen och formella modelldiagrammet grundades på `docs/ARCHITECTURE.md` och på den officiella Wiki och etablerade direkta kanoniska referenser från `README.md`.

### M16. Saknar version och changelog - `[CORREGIDO]`
- **-lösning implementerad:** filen `CHANGELOG.md` skapades efter *Keep to Changelog* och *Semantic Version* specifikation och detaljerade alla ändringar i version 1.0.0.0.

### M17. README nämner inte riskerna med GoodbyeDPI - `[CORREGIDO]`
- **lösning implementerad:**och**Avsnitt "⚠️ Kända risker och operativa gränser** Införlivades `README.md`förklara effekterna av WinDivert förare på anti-värmesystem (Vanguard, BattleEye), initial latens av DNS-konsultationer av Tor och förebyggande filtrering av högrisk TLDS.

### M18. `torrc.template` saknas `UseBridges 0` explicit + `ClientTransportPlugin` - `[CORREGIDO]`
- **-lösning implementerad:**-riktlinjer och förklarande kommentarer lades till på `config/torrc.template` om hur man aktiverar `obfs4`-broar och Anslutbar transport för miljöer med statlig censur i Tor-nätverket.

### M19. `torrc.template` kommentarer förklarar inte varför varje värde - `[CORREGIDO]`
- **-lösning implementerad:** Varje parameter (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) har nu tekniska kommentarer som beskriver dess kryptografiska och operativa syfte.

### M20. `test_fortress.ps1` mäter inte faktisk latens genom Tor - `[CORREGIDO]`
- **Avvisad lösning:** Det integrerades i `scripts/test_fortress.ps1` ett aktivt slutpunktstest `https://check.torproject.org/api/ip` genom SOCKS5, kontrollerar i realtid att samrådet deltar av en officiell Tor utgångsnod (`IsTor: true`).


## Bilaga - härdning per fråga av Windows (2026-11-25)

- **-objektiv:** anpassar inhemsk härdning till Windows Home, Pro, Education och
Företag utan att fördubbla eller försvaga DNS / Tor kärna.
- **Design:** `scripts/windows-edition.ps1` upptäcker faktisk redigering genom registrering
och beräknar en nivå; `scripts/apply-edition-hardening.ps1` gäller endast
och spara den ursprungliga statusen för att vända tillbaka dem.
- **säkerhetskontroller:** AppLocker, App Control / WDAC, Creative Guard,
BitLocker, Hyper-V / Sandbox och Application Guard är från **som bara läser**. Jag vet inte
blockera applikationer och aktivera funktioner som kan lämna utrustning
utan att börja. Defends uppsättning som ett revisionsläge, aldrig en blockad.
- **reversibilitet:** brandvägg, DNS kundregistrering och försvarspreferenser
återställs med `-Undo` Desinstaller kör den automatiskt. och
status kvarstår om en omvandling misslyckas så att den kan omprövas.
- **Lokal övervakning:** profiler Hem, Pro, Utbildning och Företag
Testad med `-DryRun`-läge på Windows 11 Pro applicerades och omvände profilen
Pro och den påtvingade Enterprise-profilen, kontrollera brandväggen, DNS-registret,
Nätverksskydd, kontrollerad mappåtkomst och ASR reglerar tillbaka till deras
originalvärde.
- **Limits:** hemma har inga inhemska moduler att tillämpa. på utbildning och
Enterprises ImpLocker / Creative Guard-kontroller beror på att
systemet har dessa egenskaper. Hardening ersätter inte en policy
Intune / GPO företag.

## Bilaga - Revidering 2.2.5: DNS tillgänglighet och verifiering (2026-12-18)

Översyn av 18/12/2026-incidenten (Tor no-end mellan 11: 42 och 11: 52 UTC med live AdGuard Home) och korrigeringar som publiceras i version 2.2.5.

### H1. Failsafe upptäckte inte "AdGuard levande men olöst" - `[CORREGIDO]`
- **Orsak:** `scripts/failsafe-dns.ps1` fann bara att port 53 / TCP var öppen. med DoH / Tor bro ner, AdGuard Home accepterade anslutningen men löste inte namn. Utrustningen var utan Internet utan att aktivera nödläge.
- **-lösning implementerad:**Failsecure gör en riktig DNS (UDP 53 till `127.0.0.1`) konsultation av kända namn. Om AdGuard svarar men inte löser, passera till**nödläge** (offentlig DNS `1.1.1.1` / `1.0.0.1` och anti-escape regler inaktiverade). Återigen lösa, återställa endast fästningsläget (`127.0.0.1` + regler).
- **-verifiering:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Aktiv DNS-profil `tor` (DoH bridge 127.0.0.1: 5336).

### H2. The Watchdog återställde inte Tor om utgången misslyckades med port 9050 öppen `[CORREGIDO]` 
- **Orsak:** `scripts/watchdog.ps1` återställer endast `tor`-tjänsten när SOCKS5 9050-porten stängdes. En fall Tor med en öppen port (`Timeout SOCKS5` på `doh-bridge.log`) förblev oförändrad.
- **-lösning implementerad:** om en end-to-end-revision upptäcker Tors utgång vid 2 på varandra följande revisioner, startar klockan hunden `tor`-tjänsten med en 5-minuters väntan mellan omstart.
- **-verifiering:** klockhunden registrerar `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` var 5: e minut; `tor` och `AdGuardHome` som `Running`.

### H3. Unupdated och manifold gammal integritet avancerade skript - `[CORREGIDO]`
- **Orsak:** `C:\AdGuardHome` hade `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` och `integrity-check.ps1` i versioner före 2.2.5 och SHA-256 manifestet var 14/12. `scripts/test_fortress.ps1` Suite gav 26/28: Kontrollera 16 (binär hash) och kontrollera 21 (script hashes) saknades.
- **-lösning implementerad:**uppdaterades till lagerversionen (`.bak-20261218-1345`-kopior), manifestet med `integrity-check.ps1 -Create` (49 filer, 2.2.5) regenererades och `data\adguard-home.sha256` uppdaterades till den signerade binära**AdGuard Home v1.0.2** (Hash SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Authenticode signatur giltig från Adcare Software Limited, `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9` print).
- **-verifiering:**`integrity-check.ps1 -Verify` → "Smart integritet: 49 oförändrade filer `scripts/test_fortress.ps1` Suite da**28 / 28** på Windows 11 Pro DNS på `127.0.0.1`, `example.com`, `www.wikipedia.org` och `www.cloudflare.com` upplösning, `example.com` HTTPS med kod 200 och DoH 5336 operativ bro.

### Bevis på version 2.2.5
- Släpp `v2.2.5` publicerad med `fortress-v2.2.5.zip`, `SHA256SUMS` och SLSA vård.
- Begå `01ba1b2`-korrigering (tag `v2.2.5`) och begå `5ca42c1`-verifieringsanmärkning till `main` CI och CodeQL i grönt.
- Final Suite: **28/28** på faktisk utrustning.

## Bilaga - Revidering 2.2.6: Snort IDS övervakning (2026-12-18)

Översyn av ODS Snort 2.9.20 produktion och korrigering av datorns verifiering, regler och tillstånd.

### H4. Snorts verifiering sammanfaller inte med Rev 3-regler - `[CORREGIDO]`
- **Orsak:** service `SnortIDS`, varningar och vakthund arbetade (0 `verify_snort.ps1` fel) men två kontroller gav AVSO: RDP-regeln (`1000040`, Rev 3) varnar bara trafik till `$LOCAL_IP:3389` och testet skickade dem till länkdörren. WPAD TCP (`1000071`, Rev 3) regel letar efter `wpad` på `http_header` och testet skickade `Host: facebook.com` (`/wpad.dat` cover av `1000072` SID). `config/local.rules` förblev på Rev 2 (27 regler med accenter) medan `extras/snort/local.rules` hade Rev 3 (32 regler med en fast router IP).
-  **Avvisad lösning:** `verify_snort.ps1` skicka en förfrågan med `Host: wpad` (SID) `1000071`), kontrollerar SID `1000072` och RDP kontra `$LOCAL_IP:3389` in i `\Device\NPF_Loopback` (SID) `1000040`). `config/local.rules` och `extras/snort/local.rules` är identiska: 32 Rev 3 regler på ASCII och `$GATEWAY_IP` in i `1000050` / `1000051` kopior har distribuerats på `C:\Snort\rules\local.rules` (före back up, `snort -T` OK med 32 regler och omstart `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` utan tillstånd för administratörer och SYSTEM - `[CORREGIDO]`
- **Orsak:**-filen hade en explicit ACL endast för `SERVICIO LOCAL:(RX)`. Tittaren arbetade (körs som `SERVICIO LOCAL`) men `snort-notify.ps1 -Test` manuella test misslyckades med "Rejected Access" och `verify_snort.ps1` 6 check gav FAIL.
- **-lösning implementerad:** `icacls C:\Snort\snort-notify.ps1 /reset` återfår ärftliga tillstånd från `C:\Snort` (RX-användare, LOCAL RX-tjänst, F-administratörer, SYSTEM F) De andra `C:\Snort`-filerna har redan haft rätt ACL.
- **-verifiering:** manuell push test returnerar `OK: Notificacion manual enviada via tor-socks5`.

### Repetition Note (`threshold.conf`)
- `extras/snort/threshold.append` begränsar varje SID med ursprung mellan 60 och 300 s. För att köra `verify_snort.ps1` två gånger inuti det fönstret orsakar osynlig SID AVIDOS (är inte en IRS bugg). Efter omstart `SnortIDS` eller vänta 5 minuter, komplett passerar med **28 / 28 OK**.

### Bevis på version 2.2.6
- `SnortIDS` `Running`, `snort.exe` tillgångar, `alert.ids` växande, jobb `Snort_Health`, `Snort_LogRotate` och `Snort_Notify_Watcher` Det är rätt. `integrity-check.ps1 -Verify` OK (49 filer), `test_fortress.ps1` **28/28**och `verify_snort.ps1`**28/28 OK** (inklusive push test) `ntfy`).
- Tillstånd för korrigering på `main` CI och CodeQL i grönt.

## Bilaga - Revidering 2.2.7: Expand and manager (2026-12-18)

### H6. Begränsad och falsk SSDP positiv täckning - `[CORREGIDO]`
- **Orsak:** IRS hade endast 32 lokala regler (SID `1000001` - `1000081`), utan att upptäcka SSH / RDP bruttokraft, långsamma skanningar, Flood ICMP, fjärråtkomster, osäkra protokoll, bakdörrportar, ICMP exfiltration, användaragenter och HTTP nedladdningar. Regeln `1000100` (SSDP / UPnP) markerade också den legitima lokala multicasten till `239.255.255.250:1900`, eftersom `!$HOME_NET` inte inkluderade multicastområdet.
- **Avvisad lösning:**23 nya regler (SID) `1000090` - `1000112` Rev 1) på `config/local.rules` och `extras/snort/local.rules` (56 totalt) `event_filter` med ursprung på `extras/snort/threshold.append` och `C:\Snort\etc\threshold.conf` (60 s eller 120 s) och `HOME_NET` ökade med `224.0.0.0/4` i `config/snort.conf.template` och `snort.conf` distribuerade. `snort -T` med**56 regler**.
- **-verifiering:** faktiska eld från `1000090` (6 + SYN till `$LOCAL_IP:22` vid Loopback), `1000101` (SYN till port 4444), `1000105` (användar-agent curl) och `1000110` (URI `.exe`) lokal SSDP genererar inte längre `1000100`-varningar.

### H7. Utan enhetligt förvaltningsprogram - `[AÑADIDO]`
- **Avvisad lösning:** `GESTOR_SNORT.cmd` (bänk med UAC) och `snort-manager.ps1` (konsol, ASCII, meny och direktläge) `-Opcion N` med `-Lineas`, `-Sid` och `-VerifyArgs`) med 12 alternativ: allmän status, varningar och SID-sammanfattning, regler och filter med SID-sökning, konfiguration, fullständig verifiering, serviceövervakning, rotation, meddelanden ntfy, integritet och Suite, fullständig rapport `C:\Snort\log` och detaljerad hjälp.
- **-verifiering:**alternativ 1-4, 10-12 direkt och interaktiv meny (12 → 0) med korrekt utgång; `verify_snort.ps1`**28/28 OK**.

### Bevis på version 2.2.7
- `snort -T` OK med **56 regler** `SnortIDS` `Running` `alert.ids` växande testade chefsrapport som genereras av `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 OK**.
- Engagera på `main` CI och CodeQL i grönt.

## Bilaga - Revidering 2.2.8: `test_fortress.ps1` utan administratör (2026-12-18)

### H8. Suite gav falska misstag medan han körde utan privilegier - `[CORREGIDO]`
- **Orsak:**`scripts/test_fortress.ps1` kontrollerade inte om sessionen var administratör. `C:\AdGuardHome` ACL vägrade att läsa `AdGuardHome.exe`, `Get-Acl` och `integrity-check.ps1` och DoH (SYSTEM) bryggprocessen var inte synlig som en ojämn PowerShell (till exempel `...\adguard dns\scripts\test_fortress.ps1`). Sviten gav**21 / 28** med falska fel eller varningar i kontroller 14 (Failsafes "No Registered" uppgift), 16 (`Test-Path` med "Rejected Access" på `AdGuardHome.exe`), 20 (`Get-Acl` / Recovery med "Invalid Operation"), 21 ("förändrade hash") och 23 ("stoppade bro"). Tjänsten, uppgifterna, broen och manifestet var faktiskt rätt.
- **lösning implementerad:** Förvaltarens check i början (`WindowsPrincipal.IsInRole`Om det inte är högt kommer manuset att släppas in i ett förhöjd fönster med UAC (UAC).`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) och returnerad kod 1. Om UAC annulleras, ange att använda `COMPROBAR.cmd` eller PowerShell Som administratör. Kontrollera 16 användningsområden `$env:FORTRESS_DIR` med `C:\AdGuardHome` som standard och `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. Inga ändringar i andra kontroller och `COMPROBAR.cmd`.
- **Utplacering:** `scripts/test_fortress.ps1` uppdaterad till `main` (beslut `e3487c3`), kopierade till `C:\AdGuardHome\test_fortress.ps1` och synkroniserade till lokala arbetskopior. `integrity-check.ps1 -Create` regenererade `fortress.manifest.json` och `config\baseline` (49 filer).
- **-verifiering:**`test_fortress.ps1`**28 / 28**hög `integrity-check.ps1 -Verify`**49 oförändrade** filer `snort -T` och `verify_snort.ps1` oförändrad CI och CodeQL grön på `e3487c3`. Vägen utan administratör (UAC och högfönster) lanserades inte interaktivt för att undvika att öppna en UAC vid användarens session. Syntaxen med 0 fel och hög prestanda validerades.

### Bevis på version 2.2.8
- Status för utrustning efter förändring: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` och `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (sista resultat 0) och `AdGuardHome_Fortress_DoHBridge` `Running` uppgift `test_fortress.ps1` **28 / 28** **49 / 49** integritet CI och CodeQL grönt på `main` (`e3487c3`).

## Revisionsavslutning v2.2.9 (2026-12-18)

- **Fail-closed** sekretess: `scripts/snort-notify.ps1` har inte en tyst Fallback till `https-direct` med Active Tor endast med `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60-talet Backoff, `--max-time 8`, roterande strumpor och byggde `[WARN]`.
- **Supply Chain**: `scripts/descargar-componentes.ps1` sätter version och SHA-256 (AdGuard Home v1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) och Authenticode giltig från `AdGuardHome.exe`.
- **Hemligheter**: lösenord via en tillfällig fil med exklusiv ACL (utan CLI-argument), omedelbar ACL på `PANEL-CREDENCIALES.txt` och `.env`. Växeln `-SkipEnvAcl` finns som dokumenterat opt-in i `install_fortress.ps1` för att hoppa över endast den ACL:en.
- **Tillgänglighet**: `failsafe-dns.ps1` använder faktiska UDP (`TimeoutMs=6500`) sond, reattempts och service check / SOCKS 9050 före nödsituation.
- **Sorrit och kvalitet**: inställda regler, roterade NSSM-loggar, mutex klockhund / `Snort_Health`, CI med universell BOM, PSSA-blockerare, länkar, version och i18N 21 familjer på 12 språk.

## Revisionsavslutning v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` innehöll `Password:` tomt med restreferens till `$Password`. Avgår med `$panelSecret`, minnesclearance och övervakning av `$LASTEXITCODE` efter `icacls` innan du skriver lösenordet.
- **`snort-notify.ps1`**: `S-1-5-32-519` SID finns inte på Windows. `.curlcfg` ACL använder nu `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (administratörer) och `S-1-5-19:R` (LOCAL SERVICE). Filen kommer att skapas tom och mjuk och bara skriva URL / token om `icacls` returnerar 0. Om du missar, blir du av och du får en abort.
- **Secrets och ACL**: `instalar-todo.ps1` och `preparar-config-inicial.ps1` kontrollera `$LASTEXITCODE` innan du skriver hemligheter. `Save-NotifyEnv` tillämpar samma mönster.
- **Lint**: `tools/check-ps-syntax.ps1` och `tools/check-ps-param-collisions.ps1` utesluter `.git`, `node_modules` och `dist`. `npm run lint:ps` kommer ut med 0 med `node_modules` närvarande. PSSA och CI använder samma filter.
- **UX**: `test_fortress.ps1` lägger till `-Pause` och automatisk paus i interaktiva avrättningar.
- **i18n**: `check-i18n.py` förbjuder sammanfattningar, kräver avsnittsparitet ≥ 80%, längdförhållande / stycken och aktuell version i `README`, `AUDITORIA`, `CHANGELOG` och `RELEASE-NOTES`. 21 / 21 familjer översatt till 12 språk och Wiki till 12 språk.
- **live operation (verifierad)**: `C:\AdGuardHome\AdGuardHome.exe` es**v1.0.2**(`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, firma `Valid` de `Adguard Software Limited` AdGuard Home**v1.0.0** (SHA-256 `538f3863...`) för reducible release pin. Skillnaden dokumenteras: på skivan finns signerade v1.0.2 En ny installation använder verifierad v1.0.0.0.
- **`VER_SNORT.exe`**: Unsigned WinForms (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) från `jpscalero/snort-fortress` v1.1.1.1. Han drog sig tillbaka från `C:\Snort` efter hans rygg. `COMPROBAR_SNORT.cmd` och `GESTOR_SNORT.cmd` används för gemensam utplacering.
- **Network varnar**: `1000060` / `1000061` / `1000062` / `1000070` observerad i `alert.ids` är syntetiska söner `verify_snort.ps1` och mDNS från LAN grannar (`192.168.0.93/.108/.115` och Link- lokal IPv6 `fe80::...` från annan utrustning). Värden har ingen IPv6 Link-lokal). `1000105` (Aser-Agent `curl`) motsvarar tester med `curl`. Lokal härdning tillämpas: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` i aktiva adaptrar och `Dnscache\Parameters\EnableMDNS=0`.
- **EOL och Hashes**: `.gitattributes` lägger ner CRLF för `*.ps1`, `*.cmd` och `*.rules` De 9 filerna som delas med `C:\Snort` har identiska SHA-256 (`match=True`).

## Bilaga — Integrerad revision 2026-12-19 (arbetsgren)

Fullständig teknisk granskning på grenen `auditoria/integral-20261219` (bas `52cd3ea`, version 2.2.10 oförändrad). Ändringarna ligger i lokala commits och har inte distribuerats till det verkliga Windows-systemet eller publicerats fjärran.

### Bekräftade och åtgärdade defekter

- **Failsafe fail-closed som standard**: `failsafe-dns.ps1` behåller lokal DNS och anti-läckageregler när AdGuard inte löser upp; nödläget med offentlig DNS startar bara med `-AllowEmergencyFailOpen` eller `FAILSAFE_ALLOW_FAILOPEN=1`, loggar larmet efter tillståndsändringen och återställer IPv6-DNS `::1`.
- **Sammansatt samtidighet**: delad lås `Global\FortressStateLock` i failsafe, watchdog, watchdog-guard och health; mutex `Global\FortressWatchdog` och `Global\FortressFailsafe`; ändringar av `AdGuardHome.yaml`, regler och tjänster under samma lås.
- **Larm**: `fortress-health.ps1` och `snort-notify.ps1` validerar HTTP 2xx-koden, läser stdout och stderr asynkront, isolerar SOCKS-kretsen per sändning, sanerar styrtecken och sparar rate limit-tillståndet med mutex och atomisk ersättning.
- **AI DNS Guard och Decoy DNS**: i läget `aggregate` skickas eller loggas inga domäner i klartext; namnet valideras före blockering, karantänen sparas efter reglerna och atomiskt; reservmodellen är `gemini-3.8-flash`; decoy-frågor använder en slumpmässig subdomän mot cachen och en delad resolver.
- **Snort**: `setup-snort.ps1` distribuerar `threshold.conf` och registrerar SHA-256 för `snort.exe`; `instalar-snort-opcional.ps1` avslutas inte längre med framgång utan tjänsten `SnortIDS`; `snort-logrotate.ps1` använder tjänstens mutex; `revert_snort.ps1` bevarar senare PATH-poster; `verify_snort.ps1` testar HTTP-regler mot en lokal lyssnare utan clearnet-trafik; DNS-läckageregeln utesluter inte längre gatewayen; DoQ-regel 1000113 tillagd.
- **Behörigheter**: `data`, `logs` och `config` är begränsade till SYSTEM och Administrators i `protect-fortress.ps1` och `repair-system.ps1`.

### Begränsningar och kvarstående arbete

- Testen som körts är enhets- och statiska tester (Node, Python och PowerShell-analys); inga dynamiska tester kördes på DNS, brandvägg, Tor, schemalagda uppgifter eller live Snort. Validering på den verkliga datorn väntar på godkännande och ett underhållsfönster.
- Snort 2.9 granskar inte HTTP/3 eller ECH; apex-extraktionen använder en lista över vanliga suffix, inte hela Public Suffix List; Snorts nätverksvariabler är statiska och räknas inte om när IP ändras via DHCP.
- Direkt rekursion i profilen `privacy` ger inte anonymitet motsvarande profilen `tor`.

## Bilaga — Fas 3: forensisk rättelse och validering (2026-12-19)

Rättelser från den andra revisionen på grenen `auditoria/integral-20261219` (bas `8419caa`, version 2.2.10 oförändrad). Ingen push, release eller driftsättning gjordes; tester för DNS, brandvägg, tjänster, uppgifter och Snort använder simulering med mocks och temporära kataloger.

### Åtgärdade defekter och bevis

- **P0 failsafe fail-closed**: tillämpar och verifierar regler och DNS per profil (`tor`/`speed`/`censorship`: 7 basregler; `privacy`: 5 basregler och 4 specifika med globala regler avstängda). Upptäcker saknade, inaktiverade eller felkonfigurerade regler (åtgärd, riktning, protokoll, port, adresser eller program) och återskapar dem; kontrollerar IPv4 och IPv6; returnerar lyckat, delvis eller misslyckat (utgång 0/2/1) med larmen `FAILSAFE_RESTORE_PARTIAL` och `FAILSAFE_RESTORE_FAILED`; kräver verklig upplösning efter start av AdGuard och skickar larm utanför låset. Rättar också parsning av `.env` med CRLF.
- **P0 ACL i repair-system**: tillämpar `/inheritance:r /grant:r` per fil och katalog utan att sprida Users till `config`, `data` och `logs`; tar bort explicita ACE för Users, Authenticated och Everyone; verifierar skyddat arv och tillåtna SID och avslutar med kod 1 vid fel. `config`, `data` och `logs` är endast för SYSTEM och Administratörer; rot och `scripts` behåller läsning för Users; nya filer ärver den begränsade ACL.
- **P1 AI DNS Guard**: sparar karantän först efter att AdGuard bekräftat `set_rules`; sparfel fortplantas med `blockDomain` som returnerar falskt, regelåterställning med nytt försök och atomär skrivning med säkerhetskopia och rollback i Windows. Validerar RFC-etiketter, IP och CLI för upplåsning; använder riktiga Public Suffix List med exakta, jokertecken och undantagsregler; maskerar domäner i loggar utom i läget `full`.
- **P1 Snort och integritet**: hittar installationsprogrammet i både arkiv- och driftsättningslayout; returnerar fel om setup misslyckas, NSSM saknas eller tjänsten `SnortIDS` saknas eller inte startar; kräver SHA-256-sidecar i `verify_snort.ps1`; lägger till uppgiften `Snort_NetRefresh` var 15:e minut och tar Snort-mutexen och det globala låset under integrationen.
- **P1 samtidighet och P2 teknisk skuld**: mutex med explicit DACL (SYSTEM och Administratörer full kontroll; LOCAL SERVICE Modify och Synchronize; utan Users); ändringar av watchdog, brygga, port 53, tjänster och `AdGuardHome.yaml` under lås; 300 s GoodbyeDPI-cooldown; curl-citering gör ett snedstreck till två; Decoy DNS standard 90–240 s; riktig PSL nedladdad och Snorts nätverksvariabler räknas om.

### Låstäckning och kvarstående begränsningar

- **Skyddade av `Global\FortressStateLock`**: DNS- och regeländringar i failsafe, start av AdGuard och kontroll av verklig upplösning, start, stopp och omstart av watchdog-tjänster och -uppgifter, port 53-arbitrage, uppdatering av `bind_hosts`, avslutning av dubbletter, återskapande av vaktuppgiften, skrivningar från watchdog-guard samt ändringar i `snort-health`, `snort-logrotate` och `setup-snort`. Larmtillståndet använder sin egen mutex `Global\FortressAlertState` och Snort tar `Global\FortressSnortService` före det globala låset.
- **Utanför låset enligt design**: larm via Tor, ntfy eller Telegram skickas efter att låset släppts; hälso- och revisionsprober är skrivskyddade; heartbeat och loggrotation behöver det inte; watchdogs unikhet säkras av `Global\FortressWatchdog`; AI DNS Guard och Decoy tar inte det globala låset eftersom de använder AdGuards API och atomära filer; `snort-notify` använder sin egen mutex `Global\FortressSnortNotify`.
### Bilaga fas 4 — forensisk korrigering efter revisionen av e8a597b

- **Hög åtgärdad**: `Snort_NetRefresh` tas bort i `revert_snort.ps1`; `setup-snort.ps1` utan `$PSCommandPath`-fallback, begränsad ACL på `C:\Snort`, lås före läsning/jämförelse, jämförelse av `threshold.conf` och NPF-GUID, obligatorisk SHA-256-sidecar.
- **Samtidighet och hemligheter**: `.curlcfg` ger `LOCAL SERVICE:M`; mutexar `Global\Fortress*` utan `BUILTIN\Users`; `fortress-analyzer.ps1` och `apply-dns-profile.ps1` använder det globala låset; failsafe avslutar med 2 vid låsfel; `alert-state.json` skrivs under mutex och atomiskt; `watchdog-guard.ps1` utan väntan i låset och med verklig DNS-probe; `snort-logrotate.ps1` släpper mutex i `finally`.
- **ACL och integritet**: `repair-system.ps1` begränsar `AdGuardHome.yaml` och känsliga loggar; `protect-fortress.ps1` verifierar arv/SID och avslutar med 1 vid fel.
- **AI DNS Guard**: utesluter Decoy-namn `d[0-9a-f]{10}.` från heuristik och Gemini; korrupt karantän återställs från `.bak` eller kastar fel utan att skriva över.
- **Övrigt**: IPv6 `::1/128` och `fe80::/10` i `HOME_NET`; `event_filter` för SID 1000020–1000028, 1000030, 1000080 och 1000081; Telegram registrerar den lokala kanalen.
### Bilaga fas 4b — fokuserad forensisk korrigering efter revisionen av 1dba99e

- **A3 åtgärdad**: `C:\Snort` är SYSTEM/Administratörer Full i hela trädet; `LOCAL SERVICE` får endast RX på `bin`, `etc` och `snort-notify.ps1`, R på `notify.env` och `alert.ids`, och Modify endast på `log\notify` och `state`. Aldrig Modify på `bin\snort.exe` eller `.ps1` som körs av SYSTEM. Varje kritisk undermapp verifieras med skyddat arv.
- **A5 åtgärdad**: `fortress-analyzer.ps1` använder sin egen mutex `Global\FortressAnalyzer` (aldrig watchdogens) och därefter `Global\FortressStateLock`; `apply-dns-profile.ps1` kopierar backupen inom `try...finally`.
- **B4 åtgärdad**: `watchdog-guard.ps1` håller `-Verify` utanför låset, men återtar `Global\FortressStateLock` före `-Restore` och omstarter och släpper i `finally`; om upptaget hoppas återställningen över och loggas.
- **B13 åtgärdad**: `isDecoyDomain` kräver att föräldradomänen tillhör den riktiga poolen som delas med `decoy_dns.js` (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); prefixet `d<10 hex>.` med främmande domän är inte längre decoy.
- **B12 åtgärdad**: regler SID 1000050, 1000051 och 1000081 utesluter `127.0.0.1` och `::1`; inga falska IPv6-loopbackträffar.
- **Delvis härdade**: `Assert-SnortScriptNotUserWritable` kontrollerar förälder, `ChangePermissions`/`TakeOwnership` och avvisar SID utanför SYSTEM/Admins; `Write-FortressTextAtomic` använder transaktionell `.bak-`-backup; `setup-snort.ps1` avbryter om `fortress-health.ps1` eller lås saknas; `revert_snort.ps1` respekterar `$env:FORTRESS_DIR`.
- **Tester**: nya beteendetester (A3, A1, A5, B4, B12, B13) körs i `npm test`. Simuleringar som kräver Administratör (`health_simulation.ps1`, `acl_simulation.ps1`, verklig Snort-ACL) körs INTE i `npm test`: använd `npm run test:admin` i förhöjd shell. `npm test` ska klara en vanlig icke-förhöjd shell; `npm run test:all` kör båda.
- **Begränsningar**: PSL hoppar över interna `*`-regler, söker i O(N) och uppdateras inte automatiskt; Snort 2.9 inspekterar inte HTTP/3 eller ECH; validering statisk och simulerad, inte verklig.
- **Kvarstående begränsningar**: Snort 2.9 inspekterar inte HTTP/3 eller ECH; `Snort_NetRefresh` körs var 15:e minut, så en DHCP-ändring kan vänta upp till det intervallet; profilen `privacy` ger inte Tor-anonymitet; dynamiska tester är simulering och verklig DNS, brandvägg, tjänster eller uppgifter ändrades inte; PSL är en nedladdad ögonblicksbild som måste uppdateras; om AdGuard är otillgänglig under en regelrollback i AI DNS Guard loggas en kvarstående risk. Dessa anteckningar uppdaterar föregående avsnitts begränsningar om manuell PSL och statiska nätverksvariabler.

### Bilaga fas 4c — rättning av C1 och C2 som avslöjades av distributionen av 4075f12

- **C1 rättad**: `protect-fortress.ps1` bygger `$grantArgs` med varje `icacls`-behörighet inom parentes, så arrayen innehåller separata SID:er i stället för ett sammanfogat argument; om `icacls` returnerar en kod som inte är 0 kastas felet och skriptet avslutas med kod 1.
- **C2 rättad**: `setup-snort.ps1` jämför de upplösta käll- och målvägarna för `revert_snort.ps1`; om de är lika skriver den `Write-Verbose` och hoppar över kopian i stället för att misslyckas.
- **Tester**: `npm test` innehåller beteendetester för C1 (separata behörigheter och fel när `icacls` inte är 0) och C2 (källa lika med mål utan fel); testerna använder tillfälliga kataloger och ändrar inte värden.

### Bilaga fas 4d — självkopiering av watchdog.ps1 och vidarebefordran av slutkoden från protect-fortress

- **C1b rättad**: `setup-snort.ps1` kopierar `watchdog.ps1` med `Copy-SnortRevertIfNeeded` och den nya parametern `FileName`; om källa och mål är lika skriver den `Write-Verbose` och hoppar över kopian i stället för att misslyckas.
- **C3 rättad**: `install_fortress.ps1` kontrollerar `$LASTEXITCODE` efter `protect-fortress.ps1`; vid fel visar den felet med koden och avslutas med den koden utan att skriva det gröna meddelandet.
- **Tester**: ny fixture `tests/fixtures/fase4d_c1b.ps1` (källa lika med mål utan fel och kopiering när de skiljer sig) och två nya tester i `tests/guard.test.js`.

### Bilaga fas 4e — harden-env-acl utan Modify för ägaren och vidarebefordran av dess slutkod

- **C1 rättad**: `harden-env-acl.ps1` ger inte längre ägaren `Modify` på `.env`; den tar bort ägarens tidigare ACE med `/remove:g` om den finns och lämnar bara SYSTEM och Administrators med full kontroll. Kontrollerar `$LASTEXITCODE` efter varje `icacls` och avslutas med kod 1 vid fel.
- **Vidarebefordran rättad**: `install_fortress.ps1` kontrollerar `$LASTEXITCODE` efter `harden-env-acl.ps1`; vid fel visar den felet med koden och avslutas med den koden utan att skriva det gröna meddelandet.
- **Tester**: ny fixture `tests/fixtures/fase4e_c1.ps1` (temporär fil med den aktuella användarens ACE, kör det riktiga skriptet och kontrollerar att ACE försvinner) och två nya tester i `tests/guard.test.js`.

### Bilaga fas 4f — varningar från test_fortress är inte fel och exit-vidarebefordran i install_fortress

- **test_fortress.ps1 rättad**: skiljer på räknarna `$failCount` och `$warnings`; informativa varningar räknas inte längre som fel. Skriptet avslutas med kod 0 om det inte finns riktiga fel även med varningar, och med kod 1 endast om `$failCount -gt 0`. Misslyckade eller felaktiga tester ökar `$failCount`.
- **install_fortress.ps1 rättad**: kontrollerar `$LASTEXITCODE` efter `test_fortress.ps1` i steg `[6/6]`; vid exit 1 visar den felet i rött och avslutas med kod 1, vid andra koder skilda från 0 för den vidare koden, och vid exit 0 fortsätter den. Den lägger till ett explicit `exit 0` i slutet så att en installation utan riktiga fel lyckas.
- **Tester**: två nya statiska tester i `tests/guard.test.js` kontrollerar fail/warn-uppdelningen och exit-koden baserad på `$failCount`, samt `$LASTEXITCODE`-kontrollen och det sista `exit 0` i `install_fortress.ps1`.

### Bilaga fas 4g — Assert-SnortScriptNotUserWritable tillåter RX och avvisar endast write

- **C1 rättad**: i `fortress-health.ps1` skiljer nu lövfilkontrollen i `Assert-SnortScriptNotUserWritable` mellan läsning och skrivning; den avvisar icke-privilegierade SID:er endast om de har skrivbitar (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership` och genom sammansättning `Modify`/`FullControl`). Den tillåter `Read`/`ReadAndExecute` och följer kontrollen av överordnad katalog.
- **Orsak**: `C:\AdGuardHome\setup-snort.ps1` (rot) har `Users:RX` enligt designen av `protect-fortress.ps1`; den tidigare kontrollen avvisade den och orsakade felet i `setup-snort.ps1` i 6a-redeploy #3.
- **Tester**: ny fixture `tests/fixtures/fase4g_a1.ps1` (A: RX accepteras, B: M avvisas, C: utan Users accepteras, med riktig `icacls` på temporär fil) och två nya tester i `tests/guard.test.js`. Fixturen `fase4b_a1.ps1` uppdaterades eftersom dess `Users:Read`-kontroll på lövfilen speglade tidigare beteende (bugg); det nya beteendet validerar RX accepteras och M avvisas, kompletterat av `fase4g_a1.ps1`.

### Bilaga fas 4h — harden-env-acl per privilegierat SID och omstart av Snort_Notify_Watcher

- **C1 rättad**: `harden-env-acl.ps1` ersätter blocket `/remove:g $owner` med en kontroll av tillåtna SID:er (`S-1-5-18`, `S-1-5-32-544`) och borttagning av icke-privilegierade ACE med `/remove:g` per SID. Orsak: i ett förhöjt skal är `$owner` `BUILTIN\Administratörer` och `/remove:g` raderade den nybeviljade ACE:n och lämnade ACE:n för `jpsca` orörd.
- **setup-snort.ps1 rättad**: efter att ha distribuerat `snort-notify.ps1` stoppar och startar det `Snort_Notify_Watcher` igen om uppgiften körs. Orsak: `MultipleInstances=IgnoreNew` hindrade en redeploy från att läsa in det uppdaterade skriptet.
- **Tester**: två nya statiska tester i `tests/guard.test.js` kontrollerar SID-blocket utan `/remove:g $owner` och omstarten av `Snort_Notify_Watcher`. Den föråldrade assertionen i testet för fas 4e uppdaterades för att spegla det nya beteendet.

### Bilaga fas 4i — snort-notify utan icacls på state som LOCAL SERVICE

- **C1 rättad**: `snort-notify.ps1` slutar tillämpa `icacls` i `Initialize-NotifyQueue` på `C:\Snort\state` och `notify-queue.json`; LOCAL SERVICE saknar WRITE_DAC på dessa befintliga SYSTEM/Administratörer-sökvägar och processen avslutades med kod 1 vid start. Funktionen skapar bara en tom `notify-queue.json` om den saknas; ACL för `state` upprätthålls av `Set-FortressSnortAcl` i `setup-snort.ps1`.
- **Start med logg**: den första loggrader (`Watcher snort-notify iniciado...`) skrivs före `Initialize-NotifyQueue`, och anropet ligger i `try/catch` som loggar `Write-NotifyLog 'WARN'` vid fel, utan att avsluta processen.
- **A2 intakt**: `icacls` på den temporära `.curlcfg` behålls med `*S-1-5-19:M`.
- **Tester**: två nya statiska tester i `tests/guard.test.js` kontrollerar att `Initialize-NotifyQueue` inte tillämpar `icacls`, `.curlcfg` med LOCAL SERVICE:M och loggen före köinitieringen.

### Bilaga fas 4j — P0/P1/P2 för revision, distribuerbar Snort-watcher och dokumentation

- **P0 åtgärdade (F-02, F-03, F-04)**: `snort-logrotate.ps1` återställer den begränsade ACL:en på `alert.ids` efter varje rotation (SYSTEM/Administratörer Full; LOCAL SERVICE endast läsning); `fortress-health.ps1` inkluderar `fortress-health.ps1` i ACL-planen och verifieringen med LOCAL SERVICE:RX; `Save-NotifyQueue` använder en unik temporär fil med GUID, ACL Modify (`*S-1-5-19:M`, utan FullControl), kontrollerar `$LASTEXITCODE` och ersätter atomiskt med städning av tempfilen vid fel.
- **P1 åtgärdade (F-05, F-06, F-07, F-08, F-10, F-11)**: CI kör `npm test` och tar bort föråldrade Snort-undantag; PSScriptAnalyzer har 0 blockerande regler (omdöpt `$Profile` i `failsafe_simulation.ps1` och motiverad undertryckning av `PSReviewUnusedParameter` för parametrar som används i funktioner och mockar); `rotate-upstream.ps1` serialiseras med `Global\FortressStateLock` och avslutar med kod 2 om låset misslyckas; `setup-snort.ps1` tillämpar ACL före start av `Snort_Notify_Watcher`, täcker Ready och Running med kontroll efter 5 s och 30 s, lägger till en periodisk trigger var 5:e minut, atomisk skrivning av `snort.conf`, `local.rules` och `threshold.conf`, och kontrollerar `$LASTEXITCODE` i `-RotateTopic` och `integrity-check -Create`; `snort-health.ps1` övervakar status, `LastTaskResult` och `Snort_NetRefresh`; `watchdog.ps1` filtrerar efter processnamn, begränsar försök med larm efter taket och härleder Snort-sökvägar från konfigurationen; `test_fortress.ps1` lägger till kontroll 29 för Snort som valfritt VARNING; `$LASTEXITCODE` kontrolleras i `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` och `install_fortress.ps1`.
- **P2 åtgärdade (F-12, F-13, F-14, F-15, F-17, F-18)**: de 12 `AUDITORIA`-filerna dokumenterar att `-SkipEnvAcl` finns; `snort-notify.ps1` lägger till typen av `InnerException` utan hemligheter, balanserar `suppressedBySid` vid köning och dokumenterar `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` räknar inte `ENOTFOUND`/`ENODATA` som följdmisslyckanden; `uninstall_fortress.ps1` tar bort de fyra Snort-uppgifterna; `dns-probe.js` och `ai_dns_guard.js` använder kryptografisk RNG.
- **Uppskjutet till 4k**: F-10 (full exponentiell backoff för omstart av watchern, med 180 s bas och taket 3 försök), F-16 (IPv6 DoH i nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 och F-28 (merge, version, push och release).
- **Tester**: `tests/guard.test.js` utökar sviten med statiska test och beteendetest för F-02..F-18; `npm test` (109 test), `lint:ps`, `PSScriptAnalyzer` utan blockerande regler samt validatorerna för konfiguration, länkar, version, i18n och Markdown passerar.

### Bilaga fas 4k — fullständig rättelse före release

- **Blockerare (F-29, F-30, F-31)**: `snort-health.ps1` ignorerar `2147946720` (`0x800710E0`) bara när `Snort_Notify_Watcher` är `Running`; `verify_snort.ps1` distribueras av `install_fortress.ps1` och `setup-snort.ps1`; `uninstall_fortress.ps1` går in i `$scriptsToCopy` och lämnar CI-undantagen, med motiverad `install_fortress.ps1`.
- **Viktigt (F-16, F-32, F-34, F-10, F-19)**: nftables blockerar IPv6 DoH på 443/TCP och UDP; PSSA tar bort undantaget `PSAvoidUsingInvokeExpression`; `rotate-upstream.ps1` varnar om den inte kan skriva tillståndet; `watchdog.ps1` använder exponentiell backoff 180/360/720 s med max 3 försök; beteendetester i `tests/fixtures/fase4k_behavior.ps1`.
- **Dokumentation (F-35, F-33, F-20)**: 109 riktiga tester, README med 56 regler och 29/29, samt översättningsrättelser i versionsanteckningarna.
- **Uppskjutet**: F-25, F-26, F-28 och F-36-rester (och dynamisk validering som inte kördes).

### Bilaga Fas 4l — säkerhets- och integritetskorrigeringar v2.3.1 (gren fix/v2.3.1-fase4l)

- **Säkerhet och integritet (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` utan biverkningar vid import; Snorts `-RefreshNetwork` stängd och validerad med `snort.exe -T`; prioritet för `$PSScriptRoot` och standalone-läge; `snort-health.ps1` med ISO-8601 UTC-datum och JSON-arrayer med 0/1/flera element i PowerShell 5.1; rollback av `revert_snort.ps1` utan inkonsekvent manifest; UDP 5350-regel; verifierbara ACL-backuper; hemligheter utan klartext-`.env`-kopior och med DPAPI-roundtrip; säker `.env`-parser; DPAPI fail-closed (utgång 4/5) och profiler tor/speed/censorship/privacy; normaliserade domäner och exakt `MALICIOUS`-bedömning; obligatorisk SHA-256 för Unbound; sökvägar och fel i `instalar-todo.ps1`; obfs4 utan kontrolltecken; StateLock i `fortress-doctor.ps1 -Fix`; AdGuard Home-manifest uppdateras endast för `AdGuardHome.exe` efter kontroll av källa, SHA-256, Authenticode, signerare, version och kopia, med backup och rollback; nftables med icke-root-UID, en transaktion, `nft --check` och `trap EXIT`.
- **Samtidighet och IPv6 (A-13, A-14, A-15)**: delad mutex med explicit DACL, trådägarskap, kontrollerad återinträde och ofarlig dubbel frigöring; IPv6-detektering med tillstånden `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` och `Unknown`, värden `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` och läsfel; `::1` endast om AdGuard lyssnar och löser lokal DNS över IPv6.
- **Tester och CI (B-01, D-01/D-02)**: `FORTRESS_DIR`-fallback i `test_fortress.ps1`; CI-jobb `windows` med PowerShell 5.1, syntaxkontroll, parameterkollisioner, PSScriptAnalyzer och tester; fixtures `fase4l_*.ps1`; 124 tester.
- **Validering och omfattning**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 `.ps1`-filer med UTF-8 BOM), JavaScript- och Bash-syntax, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` och `git diff --check` gröna. Ändringar ej committade på grenen, produktionsvärden orörd, inget distribuerat eller publicerat. Uppskjutet till v2.3.2: fullständigt A-08, B-02, A-25, A-26, Docker/Snort-migrering, städning av backuper och gamla filer, massiv `catch {}`-städning, massiv översättning och allmänna refaktoreringar.
