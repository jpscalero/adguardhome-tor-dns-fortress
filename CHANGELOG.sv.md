# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Alla anmärkningsvärda ändringar av detta projekt kommer att dokumenteras i den här filen.

Formatet är baserat på [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/), och detta projekt följer [Semantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Utgåva 3.0.0 — DNS-fästning + Fortress XDR Local v4.5.2 + Snort 76 regler + Helhetsuppdatering

- **Integrerad Fortress XDR Local (`fortress-xdr/`, v4.5.2):** fullständig källkod utan tunga binärer/modeller i Git: loopback-API `127.0.0.1:18443` med 256-bitars Bearer, 4 ONNX-motorer (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) med fail-closed SHA-256-verifiering (`xdr_integrity.py`), 400 Sigma-regler, YARA lazy (TTL 120 s), inbyggd **Sysmon-läsare `wevtapi.dll`** utan PowerShell-underprocesser (`xdr_sysmon.py`), operativ `<NetworkConnect onmatch="exclude">` i `sysmon-fortress.xml`, **JA4-strömningssensor** (`tshark`), **DNS Bypass**-detektor (Sysmon 3 mot 22 + `Dnscache` + 60 s deduplicering), HVCI-kompatibel **Memscan RWX**, anti-FP **Temporalgraf**, strikt filter för registerpersistens samt **8B LLM vid behov** (`Foundation-Sec-8B` + Djävulens advokat) med `_start_lock`-lås, städning av kvarlämnade `llama-server.exe` och **0 MiB VRAM i viloläge**.
- **Utökad AI DNS Sentinel (`scripts/ai_dns_*.js`):** nya moduler `ai_dns_features.js` (18 signaler: DGA, nätfiske/homoglyfer, tunneling, Fast-Flux, beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (respekterad tillåtelselista), `ai_dns_llm.js` och `ai-fortress-triage.ps1`, med brygga till Fortress XDR `:18443` och strikt maskering utanför `AI_MODE=full`.
- **Snort IDS utökad från 56 till 76 regler (`config/local.rules`, `extras/snort/local.rules` och `threshold.append`):** 20 nya regler (`SID 1000114`–`1000133`) validerade med `snort.exe -T` som täcker DoH-läckor TCP/UDP `443` och SNI, överstora UDP DNS-frågor (tunneling), TCP DNS-skurar, `.onion`-läckor, moderna C2-portar (Cobalt Strike/Sliver/IRC), lateral rörelse (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) och NTP-skurar.
- **ACL-härdning och nätverksstabilitet:** `Grant-Acl` (`scripts/repair-system.ps1`) och `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) rensar automatiskt kvarvarande explicita ACE:er för lokala konton (`S-1-5-21-...`); förbättringar från Fas 4l, stegvis Watchdog v3.1 och reaktiv rotation i `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, dokumentation och Roadmap:** arbetsflöden uppdaterade till SHA-pinnade Node 24-actions + **CodeQL v4 (JavaScript + Python)**, **174 automatiserade tester** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), fullständig uppdatering på 12 språk av `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` och GitHub Wiki, samt **28 RFC-ärenden (`#6`–`#33`)**, **5 Milestones** och `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Utgåva 2.3.0 — integrerad revision 3–4k

- **Sammanfattning**: sammanställer faserna i den integrerade revisionen 3, 4 och 4b–4k (fler än 12 commits, från `1dba99e` till `87e2f21`) på basen 2.2.10, med fail-closed integritetsskydd, Snort-ACL per omfång, globala lås utan `Users`, IPv6-DoH i nftables och dokumentation på 12 språk.
- **Lösta blockerare (F-01..F-31, per kategori)**: säkerhet och integritet (fail-closed som standard, HTTP 2xx-kontroll, header-sanering, SOCKS-isolering); samtidighet och lås (`Global\FortressStateLock`, watchdog, analysator och failsafe); behörigheter och distribution (verifierad strikt ACL, `$LASTEXITCODE`-kontroll, distribuerade `verify_snort.ps1` och `uninstall_fortress.ps1`); Snort (threshold, mutex, regler och falska larm); och kvalitet (CI, PSSA, anti-stub i18n och validatorer).
- **Beteendeändringar**: failsafe är fail-closed som standard och nödläget kräver `FAILSAFE_ALLOW_FAILOPEN=1`; ACL för `C:\Snort` tillämpas per omfång med RX på skript; globala mutex tar bort `Users`; `nftables-fortress.sh` blockerar IPv6-DoH på 443 TCP/UDP; `install_fortress.ps1` och `setup-snort.ps1` distribuerar `verify_snort.ps1` och `uninstall_fortress.ps1`; PSScriptAnalyzer har 0 blockerande regler.
- **Nya filer**: `config/public_suffix_list.dat` (riktig PSL för sentinelen) och `verify_snort.ps1` distribuerad till `C:\AdGuardHome` och `C:\Snort`.
- **Uppskjutna efter release**: F-25 (Docker-digest), F-26 (inneboende risker), F-36 (host-städning) och 4k-mini-3 (4 mindre observationer).

## [2.2.10] - 2026-12-18

### Faser 4–4j — fullständig revision, distribuerbar Snort-watcher och dokumentation (2026-12-20)

- **Fas 4 (`1dba99e`)**: forensisk rättning av defekterna från revisionen `e8a597b`: failsafe per profil, strikt ACL i `repair-system.ps1` och `protect-fortress.ps1`, IPv6 i failsafe, Snort `event_filter` och dokumentation av de 7 basreglerna på 12 språk.
- **Fas 4b (`4075f12`)**: riktad rättning: eget lås `Global\FortressAnalyzer` skilt från watchdog, obligatoriska `fortress-health.ps1` och lås i `setup-snort.ps1`, samt omfångsbaserad Snort ACL-plan.
- **Fas 4c (`2cb25ea`)**: `protect-fortress.ps1` bygger `icacls`-argument med separata behörigheter och sprider exitkoden; `setup-snort.ps1` undviker självkopiering av `revert_snort.ps1`.
- **Fas 4d (`bfaf825`)**: självkopiering av `watchdog.ps1` via `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` sprider exitkoden från `protect-fortress.ps1`.
- **Fas 4e (`4302a87`)**: `harden-env-acl.ps1` ger ingen Modify till ägaren, tar bort dess ACE och kontrollerar `$LASTEXITCODE`; `install_fortress.ps1` sprider exitkoden.
- **Fas 4f (`e445c48`)**: `test_fortress.ps1` skiljer fel och varningar, och dess exit beror endast på `$failCount`; `install_fortress.ps1` kontrollerar exit och avslutar med explicit `exit 0`.
- **Fas 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` tillåter RX och avvisar endast skrivbehörigheter för icke-privilegierade SID.
- **Fas 4h (`73c30ac`)**: `harden-env-acl.ps1` tar bort ACE efter privilegierat SID och är oberoende av upphöjning; `setup-snort.ps1` startar om `Snort_Notify_Watcher` efter att det uppdaterade skriptet distribuerats.
- **Fas 4i (`7a3744f`)**: `snort-notify.ps1` tillämpar inte `icacls` på `state` eller kön som LOCAL SERVICE; skriver startloggen före köinitiering och fångar felet med `WARN`.
- **Fas 4j (denna gren)**: P0/P1/P2-rättningar (F-02..F-15, F-17, F-18): ACL för `alert.ids` efter rotation, `fortress-health.ps1` i ACL med RX, atomisk kö med Modify, CI med `npm test`, PSSA utan blockerande regler, lås i `rotate-upstream.ps1`, watcher startad efter ACL med Ready/Running och 5 min trigger, övervakning av Snort-uppgifter, `$LASTEXITCODE` i ACL och integritet, `InnerException` utan hemligheter, balanserad `suppressedBySid`, `decoy_dns.js` utan att räkna `ENOTFOUND`/`ENODATA`, avinstallation av Snort-uppgifter och kryptografisk RNG; dokumentation på 12 språk och 109 tester. Uppskjutet till 4k: F-16, F-19, F-20, F-23..F-28 och full exponentiell backoff.
- **Fas 4l (denna gren)**: v2.3.1-korrigeringar (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 och D-01/D-02): `decoy_dns` utan importeffekter, stängd `-RefreshNetwork` med `snort.exe -T`, IPv6 med tillstånd och effektiv `::1`, mutex med ägarskap, ACL-backuper och DPAPI-hemligheter fail-closed, selektivt AdGuard Home-manifest med backup och rollback, atomisk nftables med `nft --check`, Windows CI och 124 tester. Uppskjutet till v2.3.2: A-08, B-02, A-25, A-26 och refaktoreringar.
- **Fas 4k (denna gren)**: F-29/F-30/F-31 (distribution av `verify_snort.ps1` och `uninstall_fortress.ps1`, falsk positiv `2147946720` endast med watcher Running), F-16 (IPv6 DoH i nftables), F-32 (PSSA utan `Invoke-Expression`-undantag), F-34 (varningar vid skrivning av tillstånd), F-10 (exponentiell backoff 180/360/720 s), F-19 (beteendetester), F-33/F-35/F-20 (dokumentation 12 språk, 56 regler, 29/29, 109 tester). Uppskjutet: F-25, F-26, F-28 och F-36.


### Fas 3 — forensisk rättelse och validering (2026-12-19)

- **Failsafe och ACL**: regler verifierade per profil och konfiguration, IPv4/IPv6-DNS med status lyckat, delvis och misslyckat, larm utanför låset, verklig upplösning efter start av AdGuard, CRLF-parsning av `.env` och strikta verifierade ACL i `repair-system.ps1` för `config`, `data` och `logs`.
- **AI DNS Guard, Snort och samtidighet**: karantän efter `set_rules` med rollback och atomär skrivning, RFC-validering och riktig PSL, maskerade loggar, Snort-installation i båda layouterna med tydligt fel utan tjänst, obligatorisk SHA-256-sidecar, `Snort_NetRefresh` var 15:e minut, mutex med explicit DACL och GoodbyeDPI-cooldown.
- **Teknisk skuld och tester**: rättad curl-citering, tystare Decoy DNS (90–240 s standard), dynamiska Snort-nätverksvariabler och 59 Node-tester med simuleringar av AI Guard, failsafe, mutex, ACL och Snort-layouter i `tests/fixtures`.

### Korrigerad (stängd revision)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Jag skrev `Password:` tomt eftersom rad 164 fortfarande använde `$Password` (som eliminerades från migration till `-InputFile`). Använd nu `$panelSecret`, rensa variabeln till minnet strax efter att ha skrivit filen och kontrollera `$LASTEXITCODE` efter `icacls` (om ACL misslyckas, ta bort filen och abortera innan du skriver lösenordet).
- **`scripts/snort-notify.ps1`**: Ersatt icke-existerande `S-1-5-32-519` SID av `S-1-5-32-544:F` (administratörer) vid ACL av `.curlcfg` tidsfil. Filen skapas tom, med `icacls` och endast URL / token om `$LASTEXITCODE` är 0. Annars raderas och returneras `acl-failed`. `Save-NotifyEnv` verifierar också ACL innan du skriver `notify.env`.
- **`scripts/instalar-todo.ps1` och `scripts/preparar-config-inicial.ps1`**: Varje samtal till `icacls` om efemära filer eller `.env` kontrollerar `$LASTEXITCODE` innan du skriver hemligheter.
- **`tools/check-ps-syntax.ps1` och `tools/check-ps-param-collisions.ps1`**: De utesluter `.git`, `node_modules` och `dist` och så `npm run lint:ps` returnerar 0 med installerade beroenden. IQ tillämpar samma filter på parseus, BOM och PSScriptAnalyzer.
- **`scripts/test_fortress.ps1`**: ny `-Pause` parameter och automatisk slutlig paus vid interaktiva avrättningar (utanför `COMPROBAR.cmd` / npm) för att läsa 28 / 28 sammanfattning innan det förhöjda fönstret är stängt.
- **`tools/check-i18n.py` anti-stub**: Förbud mot Sammanfattningsmärken, Kräver avsnittsparitet `##` (≥ 80%), längd och faktiska punkter mot spanska och kontrollerar att `README`, `AUDITORIA`, `CHANGELOG` och `RELEASE-NOTES` har annonserats med den aktuella versionen på alla 12 språk.
-  **Full översättning** Från: Ersatt 36 abstrakt `de` / `el` / `sv` genom fullständiga översättningar av 12 familjer och aktuella varianter `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` fryst vid 2.2.3 `README.en.md` rekommendationer `INSTALAR-TODO.cmd`; `AUDITORIA*.md` uppdaterad till v2.2.10.
- **Wiki**: 12 kompletta språk för alla tekniska sidor (utan 22 rads sammanfattning) med valbar, sjöjungfru och giltiga interna länkar.
- **Parity och drift**: `.gitattributes` sätter `*.ps1`, `*.cmd` och `*.rules` på CRLF och `C:\Snort` SHA-256 Hashes matchar 100% med Rep. `VER_SNORT.exe` (Visor WinForms of `jpscalero/snort-fortress` v1.1.0, utan signatur) drogs tillbaka från `C:\Snort` efter backstopping och dokument. Reformerad manifold med `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (giltigt tecken på Adcare Software Limited) och dokumentera skillnaden med en installer pin v1.0.0.

## [2.2.9] - 2026-12-18

### Korrigerad (säkerhet och integritet)

- **`scripts/snort-notify.ps1` misslyckades - stängd**: Med Active `ViaTor` inte längre gör `https-direct` tyst nedgång (faktiskt IP läckage till `ntfy`). Direktsändning kräver explicit `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Om Tor misslyckas, `[WARN]` med kod och enastående händelser med begränsad reattempt (`--max-time 8`), Socks randomized credential (`IsolateSOCKSAuth`) och 60 g nedkylning är registrerade med en enastående kod och händelse. `config/.env.example` dokument `SNORT_NTFY_STRICT_TOR=1`.
- **Cryptographically verified installer (`scripts/descargar-componentes.ps1`)**: Rapporterade versioner och SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) och Authenticode validering av `AdGuardHome.exe` (`Adguard Software Limited`) fastare innan du tar ut eller distribuerar någon diskrepans aborter med kod 1.
- **Zero Dold online kommandon**: `instalar-todo.ps1`, `asistente-adguard.ps1` och `preparar-config-inicial.ps1` ges ett efemärkt fillösenord med ACL `SYSTEM` / `Administradores` förstörd på `finally`. `PANEL-CREDENCIALES.txt` och `.env` föds med begränsad ACL. Den tar bort `-SkipEnvAcl`.
- **Stability (`scripts/failsafe-dns.ps1`)**: faktiska UDP DNS med `TimeoutMs=6500` (tiggare än `upstream_timeout`), flera rundor med `ProbeAttempts` / `ProbeDelaySeconds` och extra servicekontroll och SOCKS 9050 innan du öppnar anti-escape regler.
- **Snort Unified**: `1000103` (`dsize:>512`) och `1000110` - `1000112` (`pcre` bunden till faktiska förlängningsregler) `snort-logrotate.ps1` purga inloggning NSSM (bevarar 10) och bruten `snort-notify.log` mutex `Global\FortressSnortService` mellan `watchdog.ps1` och `snort-health.ps1` `setup-snort.ps1` Register `Snort_Health` och `AdminOnly=1` på Npcap `extras/snort/*` är `scripts/` Wrappers `verify_snort.ps1` och `snort-manager.ps1` i linje med `jpscalero/snort-fortress` v1.1.0.
- **CI och PSSA**Från: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` vid 0, `tools/check-version.py`, `tools/check-links.py` och `tools/check-i18n.py` integrerad.
- **Documentation**: Reagerade länkar (`ROADMAP`, `LIMITS`), konsekvent version 2.2.9 och**täcker 12**-språk i de 21 dokumentärfamiljerna och i Wiki.

## [2.2.8] - 2026-12-18

### Korrigerad

- **`scripts/test_fortress.ps1` utan Administratör producerade falska buggar `e3487c3`)**Från: När du springer från en obefläckad PowerShell konsol, `C:\AdGuardHome`Skyddade ACL misslyckades med att läsa och konsultera med "Rejected Access" och Suite markerade 21/28 även om utrustningen var okej (AVSO vid kontroll 14 "Failsecure uppgift" utan detekterbara uppgifter). ERROR vid kontroll 16 när de kontrollerar `AdGuardHome.exe` ERROR vid kontroll 20 vid `Get-Acl` / återhämtning FAILED vid kontroll 21 med "förändrade gropar" FAILED vid kontroll 23 med "stoppbro"). Nu kontrollerar manuset om det fungerar som administratör (Administratör)`WindowsPrincipal.IsInRole`) och om inte, reagerar på ett förhöjd fönster med UAC (`Start-Process -Verb RunAs`, `-NoExit` för att bevara produktionen) och slutar med kod 1. om en höjd avbryts, indikerar att använda `COMPROBAR.cmd` eller PowerShell Som administratör. Kontrollera 16 användningsområden `$env:FORTRESS_DIR` (som standard) `C:\AdGuardHome`) och `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` För att undvika abort genom tillstånd. Inga ändringar i andra kontroller och `COMPROBAR.cmd`.

### Kolla in

- **Real utrustning (2026-12-18)**: med hög skript, `test_fortress.ps1`**28 / 28**och `integrity-check.ps1 -Verify`**49 oförändrade filer** `integrity-check.ps1 -Create` regenererade `fortress.manifest.json` och `config\baseline` efter att ha distribuerat `C:\AdGuardHome\test_fortress.ps1`. CI och CodeQL grön på `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Tillagd

-  **23 nya lokala regler (`SID 1000090` – `1000112` Rev (1)**Från: SSH grov kraft (`1000090` och RDP (`1000091`), vanlig port skanning (`1000092` SYN (SYN) `1000093` och Flood ICMP (`1000094` mot den skyddade maskinen, fjärråtkomst utanför LAN (LAN) `1000095`); Internet utlägg av Telnet (Telnet) `1000096` FTP (FTP) `1000097` SMB (SMB) `1000098` RDP (RDP) `1000099` SSDP / UPnP (`1000100` och VNC (`1000104`); bakdörr port / C2 utgående (`1000101` och innings () `1000102`); hög (hög) `1000103`); användare `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) och `Go-http-client` (`1000109`); nedladdningar `.exe` (`1000110`), `.ps1` (`1000111`) och `.bat` (`1000112` av HTTP. Totalt:**55 regler** in i `config/local.rules` och `extras/snort/local.rules`.
- **Snort IDS Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: konsolprogram med 12 alternativ (status, varningar, regler och sökningar av SID, konfiguration, verifiering, service, rotation, ntfy-meddelanden, integritet, fullständig rapport, uppgifter och detaljerad hjälp) och `-Opcion N` direkt med `-Lineas`, `-Sid` och `-VerifyArgs`.
- **Anti-noise filter för nya** regler: `extras/snort/threshold.append` och `C:\Snort\etc\threshold.conf` begränsar varje ny IAD efter källa (60 g för `1000090` - `1000095`, 120 g för `1000096` - `1000112`).
- **Multicast lokalt på `HOME_NET`**: `config/snort.conf.template` använder `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]` så att LAN SSDP / UPnP inte sammanfaller med `!$HOME_NET` och inte markerar `1000100`-regeln.

### Korrigerad

- **False positiv SSDP / UPnP**: `1000100`-regeln markerade lokaltrafik till `239.255.255.250:1900`. genom att inkludera `224.0.0.0/4` i `HOME_NET` sluta varna den legitima multicasten.

### Kolla in

- **Snort 2.9.20 i produktion (2026-12-18)**: `snort -T` OK med**55 regler**; `SnortIDS` `Running` och rapporterade faktisk skjutning av `1000090` (SSH bruttokraft vid Loopback), `1000101` (port 4444), `1000105` (användar-agent curl) och `1000110` (nedladdning) `.exe`). lokal SSDP genererar inte längre varningar `1000100` `verify_snort.ps1`**28 / 28 OK** och direkt testad chef (alternativ 1-4, 10-12) och med interaktiv meny.

## [2.2.6] - 2026-12-18

### Korrigerad

- **Snort övervakning med Rev 3 (`verify_snort.ps1`)** regler: HTTP-testet skickar en begäran med `Host: wpad` för att aktivera `1000071` SID (`content:"wpad"; http_header`), kontrollerar `1000072` SID (`/wpad.dat` på `http_uri`) och flyttar RDP (`1000040`) Test till Loopback mot `$LOCAL_IP:3389`, vilket är den faktiska destinationen för regeln. Innan testades RDP mot gateway och WPAD med `Host: facebook.com`, så båda kontrollerna gav AVSO medan reglerna fungerade.
- **Enade lokala regler (`config/local.rules`, `extras/snort/local.rules`)**: båda kopiorna har samma 32 rev3-regler på ASCII och använder `$GATEWAY_IP` i DNS (`1000050` / `1000051`) flyktregler istället för en fast IP. `scripts/setup-snort.ps1` och `scripts/instalar-snort-opcional.ps1` installerar samma uppsättning.

### Kolla in

- **Snort 2.9.20 produktion (2026-12-18)**: `SnortIDS` service (`Automatic`, `Running`), `snort.exe` aktiverad, `alert.ids` växande, `Snort_Health`, `Snort_LogRotate` och `Snort_Notify_Watcher` uppgifter korrekt, `integrity-check.ps1 -Verify` OK (49 filer) och `verify_snort.ps1`**28 / 28 OK**. De ärvda tillstånden i `C:\Snort\snort-notify.ps1` återställdes (endast tillåtet `SERVICIO LOCAL` och blockerat manuellt tryckprov).

## [2.2.5] - 2026-12-18

### Korrigerad

- **Failsafe DNS med faktisk upplösning sond (`scripts/failsafe-dns.ps1`)**: samt kontrollera att AdGuard Home öppnar port 53 (TCP), gör en verklig DNS (UDP 53 till `127.0.0.1`) konsultation av kända namn. Om AdGuard svarar men inte löser (DoH / Tor bridge), flytta till**nödläge** (offentlig DNS `1.1.1.1` / `1.0.0.1` och anti-läcker regler) för att undvika att lämna utrustning utan Internet. Återigen återställa endast fästningsläget (`127.0.0.1` + regler). Innan en fall av Tor med AdGuard levande lämnade DNS utan svar och datorn utan Internet utan nöd aktiveras.
- **Reinitiation av Tor av misslyckad produktion (`scripts/watchdog.ps1`)**: Om en end-to-end-revision upptäcker Tors utgång vid 2 på varandra följande revisioner (även om SOCKS5 9050-porten är öppen), återställ `tor`-tjänsten med en 5-minuters väntan mellan omstart. När den återinitierades endast om port 9050 stängdes.

### Kolla in

- **Real utrustning (2026-12-18)**: `scripts/test_fortress.ps1` Suite da**28 / 28**. Redeployed scripts som följde tidigare versioner (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) uppdaterades, SHA-256 med `integrity-check.ps1 -Create` (49 filer) regenererades och `data\adguard-home.sha256` uppdaterades till den signerade binära AdGuard Home v1.0.2. DNS, HTTPS, Tor, DoH bro och vakthund testas i drift.

## [2.2.4] - 2026-12-14

### Tillagd

- **Ett steg installation (`INSTALAR-TODO.cmd`)**: för nybörjare. Ladda ner
AdGuard Home, Tor och GoodbyeDPI från sina officiella sidor, komplett
Assistent mot AdGuard Home av API (utan webbläsare), tillämpa fästning,
installera tjänsterna och kontrollera resultatet. Snort är valfri och
Fråga i slutet.
- **`scripts/descargar-componentes.ps1`**: nedladdning och dekomprimera AdGuard Home,
Tor Expert Bundle och GoodbyeDPI. Oförmåga stöder `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: skapar användaren och lösenordet för panelen
med `/control/install/configure` och håller referenserna på
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: köra alla 8 steg och skriva
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**och**`extras\snort\`**: Integrera
Snort endast om det redan är installerat. Om det saknas visar de guiden och de saknar inte.
- **`LEEME-PRIMERO.txt`**: 4 steg kort inuti paketet.

### Ändrad

- De enastående översättningarna av `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` och `docs/LINUX` på 10 språk ingår i förvaret.

### Säkerhet

- Lösenordet för **-panelen är inte längre skrivet i**-installationsloggarna
(`instalar-todo.log`). Det är bara kvar på `PANEL-CREDENCIALES.txt` och på
`config\.env`.

## [2.2.3] - 2026-12-14

### Tillagd

-  **Native integration av Snort 2.9.x Win64 IDS på Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Pensionering i passiv IDS läge på LAN fysiska adapter via Npcap (`LoopbackSupport=1`, `checksum_mode: none`), samexisterar med `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) och `tor` (`127.0.0.1:9050`).
  - 27 lokala regler (`SID 1000001` - `1000081`) för övervakade domäner, CMI i LAN, Nmap scanners (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT utanför AdGuard / Tor, lokal upptäckt (mDNS / LLMNR / NBT-NS) och attacker WPAD.
  - `SnortIDS` ihållande service med NSSM, övervakning och självåterhämtning vid `scripts/watchdog.ps1`, automatisk log rotation (`snort-logrotate.ps1`), 1-klick kupong (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) och ren omvandling (`revert_snort.ps1`).
  - Inkluderade push-meddelanden med DPAPI (`LocalMachine`) och hög entropi `ntfy`-ämne genom Tor SOCKS5 (`snort-notify.ps1`) med *-räntebegränsning* (20 s / 60 s av SID och raffle top) och intern IPv4 / IPv6 IQ-sateisering.

## [2.2.2] - 2026-12-02

### Tillagd

- **Bootstrap AdGuard Home `v1.0.0` verifierad av SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: ladda ner eller automatiskt uppdatera `AdGuardHome.exe` till `v1.0.0` genom att validera hans officiella SHA-256 hash, säkerhetskopiera / rullning och kontrollera `--check-config` utan att röra `AdGuardHome.yaml`, `.env` och `data/`.

### Ändrad

- **Docker uppdaterad till AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: uppdaterar `adguard/adguardhome:v0.107.80`-etiketten till `adguard/adguardhome:v1.0.0` och lokal `fortress-tor:2.2.2`-bild.

### Korrigerad

- **False`AVISO` vid `AdGuardHome_Fortress_Failsafe`s 14 kontroll (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Record `-AtStartup` med 3650 dag `-RepetitionDuration`, kör `AdGuardHome_Fortress_Failsafe` efter att ha installerat för att validera den första körningen som `SYSTEM`, och hantera `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) vid kontroll 14 som visar den hexadecimala koden om det fanns en faktisk funktionsfel.

## [2.2.1] - 2026-12-01

### Korrigerad

-  **Brandvägg med profil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)** Från: fixar output block `53/UDP+TCP` Om `unbound.exe` aktiverar eller kontrollerar återkommande profil `privacy` genom att anpassa reglerna efter profil (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` och `--unbound-uid` in i `nftables`).
- **Anti-DoH politik och integritet för Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Utöka `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` och `WebRtcIPHandlingPolicy` till Brave (`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
-  **Fyllning av mallar AdGuard Home och Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)** Från: Deaktiverad `hostsfile_enabled` och `handle_ddr`, `statistics.interval` en `24h` och lägger till anti-förnekelse (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` och `harden-short-bufsize: yes` in i Unbound.
- **Tor `torrc` som specificerat (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min med `IsolateSOCKSAuth`) och uttag från `CircuitBuildTimeout 10` ignoreras av `LearnCircuitBuildTimeout`.
- **Sentinel AI med klar och karantän TTL (`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` lagrar endast `hmac:` gropar med salt och TTL 24 h (migrerande ärftliga filer) och `blockDomain()` hanterar förseglad karantän med utgång (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Extern List Auditor (`scripts/audit-filter-lists.ps1`)**: inspekterade filterkakor vid `data/filters` för att upptäcka `$dnsrewrite`-injektioner eller oväntade undantag från `@@`.
- **Seer CSPRNG (seer CSPRNG)`scripts/decoy_dns.js`)**Från: Ersatt `Math.random()` med `crypto.randomInt` med triangulär distribution kopplad till jitter.
- **No-risk `PATH` kapare (`launchers/*.cmd`, `launchers/*.vbs`)**: tar bort den osäkra nedgången till `node` på `PATH` och ser bara för absolut förtroende (fair-closed) rutter.
- **Docker tipping (på engelska)`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**Från: tillägg `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` och `fortress-tor:2.2.1`.
- **Dokumentär koherens och linjeändringar (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` för LF / CRLF-determinister, `SECURITY.md` helt på spanska, ärlig dokumentation av `privacy` (rottrafik) `53/UDP` och `Quad9 + Cloudflare` (konfigurerbar av `DOH_UPSTREAMS`) och synkronisering av GitHubs Wiki genom att eliminera mutation `ServiceDll`.

### Ändrad

-  **Ny färdplan förenas till `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)** Från: ersättare och avlägsnar gamla `docs/ROADMAP*.md` och `docs/ROADMAP-3.0.0*.md` stärker alla milstolpar och exitkriterier (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Tillagd

- **Avancerad integritet DoH / Tor (`scripts/doh-tor-bridge.js`)** brygga:
Pensionering av `User-Agent` Identification Header, tillförde *EDNS0 beläggning*
(RFC 8467 vid 128 byte med `--padding-block`) för att mildra
TLS / HTTP2 paketstorlek analys och regelbundna referenser rotation
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * Obligatorisk autentisering i `ControlPort 9051` (`config/torrc.template`,
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
`scripts/watchdog.ps1`) *: `CookieAuthentication 1` som standard och hjälpare
`Get-FortressTorAuthCommand` aktie (lösenord eller hexadecimal cookie) med
kraftfull migration genom `-EnsureControl`.
- * Public -Bypass LoQ och DoH (`scripts/install_fortress.ps1`,
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
`scripts/linux/nftables-fortress.sh`) *: lägger till klart block av
DNS-over-QUIC (`853/UDP`) och port `443` TCP / UDP direkt till DoH resolution
Allmän information om både Windows Firewall och `nftables`.
- * DPAPI-siffrorna på `config/.env` (`scripts/protect-env-secrets.ps1`,
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`) *: Siffra på vila
känsliga nycklar (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, alert tokens och
`TOR_CONTROL_PASSWORD`) med `DPAPI:<base64>` (`LocalMachine`), dechiffrerbar för
flygning av PowerShell och Node.js.
- **ring från Rye AI till Gemini av Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` som standard på `generativelanguage.googleapis.com:443` på
SOCKS5 `127.0.0.1:9050` i *Fail-closed* läge (med ingen direkt läckage för att rensa).
- **Verification Authenticode i binärer (`scripts/integrity-check.ps1`)**:
SHA-256 manifestet övervakar för närvarande `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` och `tor.exe` med deras
status och signatur fingeravtryck Authenticode.
- * Supply Chain Security på GitHub (`.github/workflows/*.yml`,
`tools/check-mermaid.js`) *: Alla GitHub Actions inställda av SHA
oföränderlig, SLSA Provenance kryptografisk atstation i utgåvor
(`actions/attest-build-provenance`), statisk analys **CodeQL** för
JavaScript och Auto Diagram Valtifier Mermaid i CI.
- **Suite förstoras till 28 kontroller (`scripts/test_fortress.ps1`)**: tillägg
Kontrollera 28 (`ControlPort` autentiserade + `DOQ_853` / `DOH_IPs` regler).

## [2.1.0] - 2026-12-01

### Tillagd

- **komplett tvåspråkig dokumentation**: spegel (`*.en.md`) från
dokumentation med `[English](X.en.md) · [Español](X.md)`-väljaren samtidigt som du underhåller
Spanska som huvudspråk.
- **Puente Tor assisterad `scripts/tor-bridges.ps1`**: Detekterar Tor block
Läs `status/bootstrap-phase` av `ControlPort 9051` (medveten migration
med `-EnsureControl` eller ihållande funktionsfel (`firstFailureAt`), och
tillämpa `snowflake` eller `obfs4` efter `tor.exe --verify-config`, kopior
`.bak-bridges-*` och reversion med `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verifierad: Testa test
Resolution och DNSSEC (bit `AD`) på `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
på `.env` i `privacy` begränsad till `5335`). opt-in (`UPSTREAM_ROTATION=1`),
Daglig uppgift `AdGuardHome_Fortress_UpstreamRotate` (04: 00, SYSTEM),
strikta YAML-invarianter, `--check-config` och automatisk återgång.
- * opt-in (`scripts/fortress-alerts.ps1`,
`scripts/fortress-health.ps1`) *: `ntfy` (`https://` eller
`http://127.0.0.1` / `localhost`) och Telegram (TLS 1.2 +) när rörledningen sjunker,
Tor bruten krets eller Failsafe går i nödsituationer. Skicka bara utrustning, nivå,
kod, ange meddelande och tid UTC (aldrig frågor) med räntebegränsning
`ALERT_MIN_INTERVAL`.
- **Linux anti-escape regler (`scripts/linux/nftables-fortress.sh`)**: Bord
Isolerad `inet fortress` av Tor Numeric UID (`id -u` eller `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` och `--status`.
- **Suite förstoras till 27 kontroller (`scripts/test_fortress.ps1`)**: tillägg
24-27 kontroller (`privacy` utan tredje part, opt-in varningar utan förfrågningar, exit / broar
Tor och rotation utan drift).
- * Förebyggande kontroller på CI (`tools/check-ps-param-collisions.ps1`,
`.github/workflows/main.yml`) *: AST upptäckt av parametrar kollisioner
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
i Linux skript och version konsistens (`package.json` / `CHANGELOG` / `README`).

### Korrigerad

- Fullständig integration av `2.1.0` på `2.0.7` stabilitetsfläckar
(DoH / HTTP2 bron, En sentinel, Decoy, analysator, läkare, YAML generatorer)
och Docker) mer `Get-FortressEnvValue`-korrigering i tomma `.env`-nycklar,
`$check` kollision på `tor-bridges.ps1` och engångsskrivning
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Korrigerad

- **Multiplexation och stabilitet av HTTP / 2 bro på `scripts/doh-tor-bridge.js`**:
Återanvänder `ClientHttp2Session`-sessioner aktiverade genom upplösning med
samtidiga handslag (`connectingPromise`), neutraliserar sen avslag på
bakgrund efter `withCallerTimeout` för att undvika fall
`unhandledRejection`, normaliserar transaktion ID DNS i DoH svar
cackled (RFC 8484), stöder pipeling TCP utan att stänga uttaget före en
`SERVFAIL` individ och skriver `doh-bridge-status.json` med säker ryggstöd
innan filblock på Windows.
- **Network skydd, modell och panel vid `scripts/ai_dns_guard.js`**:
Ladda `.env` innan du överför `AGH_PORT` (`3000` som standard), använd header
`x-goog-api-key`, tillämpa alltid `heuristicVerdict` på fel eller timeouts
nätverk till Gemini (genom att stänga `'SAFE'` bypass), växla automatiskt till
modell (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`) om
API returnerar `HTTP 404`, paus skanning 31 minuter till `HTTP 401/403/429` och
Minskar `querylog`s tidsvarumärken för att undvika falsk C2-positiv.
- **Anti-cascade och loop skydd vid `scripts/decoy_dns.js`**: gränser
intern resolution till `tries: 1`, håller slingan aktiv med kretsbrytare
5 minuter som AdGuard / Tor är långsamma, fixar `BASE_DIR` utplacerad och
skyddar `decoy-status.json`s atomskrivning på Windows.
- **`.cmd` och `.vbs` (`launchers/*`)** pitcher: fixar överskrivningen av
`FORTRESS_DIR` i förvarsläge, normaliserar CRLF linjeändringar och enar
VBScript-delegationen till `.cmd` med portabel `node\node.exe` under `SYSTEM`.
- *Obefriad cache och falsk positiv autohealing på `scripts/watchdog.ps1`
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` och `scripts/failsafe-dns.ps1` *:
tar bort ovillkorlig `Clear-DnsClientCache` var 60/120 om det inte fanns någon
Reparationer, `5350` med `.onion` som `5336` bro aktiveras
(förhindra falsk nedbrytning och bevara `5336` utom `-AllowUpstreamFallback`),
Utöka timeouts om Tor till 12 s med utgångskontroll på `443` om en
nod avvisar `80` och förväntar sig ett effektivt stopp för `AdGuardHome` innan
Skriv `AdGuardHome.yaml`.
- * Samstämmighet med ACL: er, väktare och installatör (`protect-fortress.ps1`,
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`,
`repair-system.ps1`, `uninstall_fortress.ps1`) *: uppdatera manifestet
som det redan finns, även om `-SkipProtection` (undviker omvandlingar av
), fortsätter att läsa S4U på `data` / `logs`, skapar blockerande regler
direkt `443` för `AdGuardHome.exe`, tar bort dubbla och endast ärftliga uppgifter
startar `unbound` på `privacy`-profilen.
- * Faked positiv diagnos (`scripts/fortress-doctor.ps1`,
`scripts/fortress-health.ps1`) *: `Get-FortressProcessList` återvänder alltid
en array (vid PowerShell 5.1 en enda process var unduped och `.Count`
Värde `$null`), och läkaren analyserar bara de sista 15 minuterna av logg
(och från nuvarande brostart) istället för tidigare misstag.
- * laddning av den nya koden (`install_fortress.ps1`,
`protect-fortress.ps1`) *: stoppa bron innan återlansering
(`-MultipleInstances IgnoreNew` ignorerade start), reciterar vakthund,
sentinel och lure och fixa rotlement med tomt ACL.
- **Gemini modell som standard**: `gemini-3.5-flash-lite` (med ryggstöd)
automatisk till `gemini-2.5-flash-lite` före `HTTP 404`).
- **Docker Profile och YAML generatorer (`docker/*`, `tools/*.js`)**: tillägg
`healthcheck` på `doh-bridge` sidovagn innan `adguardhome`, reparerar
Den övre nivån YAML sektion partitionering på `tools/generate_config.js`
`tools/build_master_fortress.js` (utan dubbla nycklar) och förhindrar
`tools/apply_*.js` och `tools/update_adguard_settings.js` injicerar bootstraps eller
offentlig uppströms utanför Tor.

## [2.0.6] - 2026-11-30

### Eliminerad

- **Private Mail Canal**: `scripts/alert-email.ps1`,
SMTP och `.eml` generation. Email är en separat fråga
DNS-server Analysatorn lämnar varningarna på
`data/analyzer-events.jsonl` och `analyzer.log`.

### Ändrad

- **Analyzer (`scripts/fortress-analyzer.ps1`)**: tar bort parameter
`-NoEmail` och alla beroenden av postkanalen. Reparationer, status
och händelser förändras inte.
- **Package Version**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Tillagd

- **Realtidsanalysator (`scripts/fortress-analyzer.ps1`)**Från: var och en
minuter med JSON status, JSONL händelser och roterande logg. Kontrolltjänster,
DNS UDP / TCP, Tor Socks / DNSPort, adaptrar, anti-läcka regler, Heartbeat,
CPU, RAM, disc, IPv6 och AdGuards direkta anslutningar. Reformer tjänster,
DNS, brandvägg och uppgradering; Starta om AdGuard efter två kalla fel.
- **Private mail (`scripts/alert-email.ps1`)**: SMTP med TLS och lösenord
DPAPI, lokal `.eml`-meddelande med privat ACL och gratis Git-konfiguration
`config/alert-email.json`. Utan SMTP/mottagare uppfinns inte ett konto:
Kanalens färdiga och lokala `.eml`s tillgängliga leverans.
- **Documentation (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: drift,
status, reparationer, SMTP-konfiguration, gränser och sekretessmodell.

### Ändrad

- **Valfri bro 5336**: vakthunden, `fortress-health.ps1` och
kontrollera 23 endast om `AdGuardHome.yaml` förklarar
Upstream. Den nuvarande profilen (`127.0.0.1:5350`) genererar inte längre en bugg
AdGuards validering av en trasig arvsbro blockeras inte.
- **Test `AdGuardHome_Fortress_Analyzer`**: Registrera varje minut på S4U,
gömd med en unik instans och en fem minuters gräns. Det elimineras vid
Avinstallera.
- **Package Version**: `2.0.5`.

### Korrigerad

- **DNS IPv4 / IPv6 på alla**-gränssnitt: Failsafe, installer och
`repair-system.ps1` fixa `127.0.0.1` i alla icke-loopback adaptrar med
IP, inklusive WiFi, virtuell och offline. Lägg till `::1` endast om högen
IPv6 har aktiverats; med `DisabledComponents=255` du inte rör IPv6 och det finns
Det är ett protokoll. IPv6 `fec0:...` DNS som stannade kvar
Dolda gränssnitt.
- **Extended** Test 17: kräva IPv4 `127.0.0.1`, IPv6 `::1`, lyssna på
AdGuard på `::1:53` och ett konsultation av IPv6. förblir en svit av
23 kontroller.

### Dokumentation

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: utbud, kommandon
Kontrollera, gränser och revamp av DNS som gränssnitt.
- Läs och felsökning uppdaterad för Wi-Fi och IPv6.

## [2.0.4] - 2026-11-28

Omfattande övervakning av fortet vid Windows 11 och korrigering av fel
Detta förhindrade 23/23.

### Tillagd

- **Dokumenterad verifiering (`docs/VERIFICACION-2026-11-28.md`)**: Baslinje
20/23, grundorsaker, förändringar, slutliga bevis 23/23 och kända gränser.
- **DNS låter robust med** Suite: Test 4, 5, 6 och 18 användning
`Test-FortressDnsQuery` med explicit timeout, port och RCODE, istället för
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Consolidated Reparation (`repair-system.ps1`)**: ACL, inkommande regler
3000 / 9050, uppgifter S4U, härdning, en aktiv DNS och manifold.
- **DHCP diagnos (`test-dhcp-mode.ps1`)**: DHCP med reglerna
Tillfälliga inaktiverade och återställ alltid `127.0.0.1`.
- **Harden Test**: Test 1 / 3 avvisade bindningar utanför loopback Test 2
Krav på att bekräfta `IsTor` Test 14 kräver ett aktivt Failsafe Test 16 varnar om
Hash försvunna Test 19 varnar om vakthund / vårdnadshavare är funktionshindrade Test
21 meddela om `integrity-check.ps1` förblir. Suite Reforms Exlt 1 med
Alla FAILED / WARN `repair-system.ps1` Reforms lämnar 1 om DNS No
Det är det.

### Ändrad

- **Watchdog och** Guardian är registrerade hos dagens användare på S4U / Högsta, och
Som SYSTEM, eftersom AdGuards `permcheck` tar bort SYSTEM från ACL.
- **`repair-system.ps1`** ändrar endast system DNS med `-SetSystemDns`
Tidigare satte han på `127.0.0.1` på varje körning.
-  **installer** kopierar `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` och `set-adguard-upstreams.js` och registrera klockan med
Nuvarande konto.
- **Test 17** returnerar WRNA om DNS är automatiska: Det är aktiveringen.
slutgiltigt utestående, inte ett misslyckande av fästning.

### Korrigerad

- **Heartbeat gammal (Test 13)**: `watchdog.heartbeat` ACL och
aktiv klocka hund färskt hjärta slår vid 10-22 pm.
- * Tillgång nekad till `fortress.manifest.json` och
`edition-hardening.report.json` (Test 21) *: Användare som läser ACL och
Regrown manifest (38 filer).
- **NetBIOS i väntan (test 22)**: `network-hardening.state.json` med att skriva
För administratörer `harden-network-protocols.ps1` EXIT 0. Krav
Starta om för total effektivitet.

### Anteckningar

- Automatisk DNS (DHCP) löser inte medan reglerna aktiveras
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Program = Any, RemotePort = 53) status
funktionell är `127.0.0.1` och `AdGuardHome_DNS_Failsafe` håller den. Inte att vara
avaktivera utan en alternativ plan.
- Det kontrollerade DHCP-testet bekräftade att `192.168.0.1`-router avvisar
DNS även med en öppen brandväggsanvändare godkänd status
Slutligen `127.0.0.1`.
- **Package Version**: `2.0.4`.
- Final Suite: **23/23**. Publicerad i `main` gren av
`github.com/jpscalero/adguardhome-tor-dns-fortress` med
2.0.4. Ingen tagg skapades eller släpptes automatiskt.

## [2.0.3] - 2026-11-26

Säkerhetsplatta: stänga upptäckten av namn och SMBv1, vägarna
Klasser av förgiftning och clearance av referenser på lokala nätverk.

### Tillagd

- * Loading lokala protokoll
(`scripts/harden-network-protocols.ps1`) *: LLMNR inaktiverad
(`EnableMulticast=0`), TCP / IP NetBIOS för alla adaptrar
(`NetbiosOptions=2`), WPAD (`AutoDetect=0` och `DisableWpad=1`) och SMBv1
(Server och klient `mrxsmb10`). Spara originalstatus på
`network-hardening.state.json` och återförsäljs med `-Undo` `-DryRun` prov
Staten utan att röra någonting.
- **Nybörjare Installation (`docs/INSTALACION-FACIL.md`)**: Steg en guide
steg för dem som aldrig har använt GitHub, PowerShell och Tor med länkar till
Ladda ner, SmartScreens varningar och grundläggande problemlösning.
- **Dubbelklicksinstallatör (`INSTALAR.cmd`)**: går upp ensam, förbereder
användaren skapad på AdGuard Homes assistent, genererar `config\.env`
Ladda ner Node portabel om det saknas, tillämpa konfigurationen och starta
tjänster. Det inkluderar `COMPROBAR.cmd` och `DESINSTALAR.cmd` för daglig vård.
- **Suite 22 kontrollera**: verifierar LLMNR, WPAD NetBIOS och SMBv1.
- **DoH-Over-Tor Bridge (`scripts/doh-tor-bridge.js`)**: Lyssna DNS på
`127.0.0.1:5336` (UDP / TCP) och skicka den till Quad9 av DoH genom
`127.0.0.1:9050`, validera TLS och skicka DO bit.
AdGuard Home öppnar inte längre DNS direkt till Internet.
- **Suite Test 23**: verifierar bron och dess lyssnare och
AdGuard har inga direkta etablerade kontakter vid 53/443/853.

### Ändrad

- **installer:** Ny `-SkipNetworkHardening`-modifierare Hardening
nätverket tillämpas efter webbläsarens integritet. DNS-profilen
defekt passerar till `tor` och loggar `AdGuardHome_Fortress_DoHBridge` uppgift
med upprepning var 5: e minut. `-SkipUnbound` utelämnar för närvarande endast Unbound, inte
DNS-profil.
- **Uninstaller:** revere network tightening och radera deras status med
`-RemoveData`.
- **Test Suite**: från 21 till 23 kontroller (22 lokala nätverk, 23
DoH / Tor bridge och direkta läckor).
- **Package Version**: `2.0.3`.

### Korrigerad

- **Fanga DNS av `http_proxy`**: AdGuard Home tillämpar endast `http_proxy` på sin
HTTP-klient. `dnsproxy` stöder inte `socks5://` i uppströms, så
DoH gick direkt till Quad9 / Cloudfrare. Nu `tor`, `speed` och
`censorship` riktar sig till den lokala broen `127.0.0.1:5336` Bron är den enda
Han pratar med `127.0.0.1:9050`. Ingen direkt nedgång: om bron faller,
DNS är stängd. DNSSEC är fortfarande giltig på Quad9 och `.onion` vid 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 har inte den parametern. och
Unbound (`setup-unbound.ps1`) och Suite-kontroller använder nu
`nslookup -port=...`, som också skiljer det faktiska svaret från servern.

### Migrationsanteckningar

- Den första körningen om en tidigare `AdGuardHome.yaml` migrerar blocket
DNS: håller filter, användare och andra nycklar, skapar backup och giltigt med
`--check-config`. Om bron inte lyssnar på 5336 gäller inte profilen.
- NetBIOS och SMBv1 kan kräva återinitiering för att slutföra förändringen.
Unabling SMBv1 bryter mycket gammal utrustning (Windows XP / 2003 och vissa NAS):
Använd `harden-network-protocols.ps1 -Undo` för att komma tillbaka.

## [2.0.2] - 2026-11-25

Stängning av skulder på 2,0,1 och fas 5: fästningen och
Det beror inte på en tredje part beslutsfattare och bättre motstår lokal manipulation.

### Tillagd

- Repetitiv lösning själv (`config/unbound.conf.template`,
`scripts/setup-unbound.ps1`) *: Unbound hör endast på `127.0.0.1:5335`,
Lösningar från roten, giltig DNSSEC med förtroendeankar RFC 5011 och
Skriv Log of queries. Installationsprogrammet verifierar SHA256 av den officiella ZIP och
rekordtjänst eller uppgift; Herr. `-Undo` drog sig tillbaka.
- **DNS Profiles (`scripts/apply-dns-profile.ps1`)**: `privacy` (återkommande)
), `speed` (DoH) och `censorship` (DoH med timeouts
för fientliga nätverk). Skriv bara `FORTRESS-UPSTREAM` block,
skapa backup, giltig med `--check-config` och vörda om du missar. Nytt nytt
`DNS_PROFILE` på `config/.env`.
- **Anti-handling cape (`scripts/protect-fortress.ps1`)**: Solo ACL
användarläsning på skript / pitcher och exklusiv tillgång till
SYSTEM / Administratörer till `config`, `data` och `logs` automatisk återhämtning från
AdGuardHome, tor, GoodbyeDPI och Unbound vakthund med upprepa var 5: e minut;
Input brandvägg regler för 3000, 9050, 9051, 5350 och 5335.
- **Watchdog Guardian `scripts/watchdog-guard.ps1`**: Var 10:e minut
Kontrollera Heartbeat, recitera uppgiften att titta på hund om det försvinner, börjar
tjänster, återaktiverar anti-escape regler och återställer ändrade skript.
- **SHA256 (`scripts/integrity-check.ps1`)** integritet: Manifold och base copies
från Scripts och binära `-Create`, `-Verify` och `-Restore`. Sviten misslyckas om en
Det är en förändring.
- **webbläsare integritet (`scripts/harden-browser-privacy.ps1`)**: Firefox
med `privacy.resistFingerprinting` (UTC tidszon, språk i -US),
isolering av cookies och WERTC inaktiverad; Chrome / Edge utan cookies från
och med DoH Expand. Reversibel med `-Undo`.
- **Suite med 21**-kontroller: återkommande profil, förstärkta uppgifter, ACL och
Återhämtning av tjänster, integritet och regler.
- **CI-paketet**: jobb som jämför `git archive` med `git ls-files` så att
En ofullständig ZIP kommer aldrig att publiceras igen.

### Ändrad

- **Släpp (`release.yml`)**: `workflow_dispatch` kräver en `vX.Y.Z`-tagg
en befintlig, gör exakt check ut, avvisar grenar, beräknar titeln
`# Fortaleza DNS <tag>` och verifierar ZIP-innehåll innan du publicerar.
- **installer:** nya `-Profile`, `-SkipUnbound`-modifierare,
`-SkipProtection` och `-SkipBrowserPrivacy` Klockhunden är registrerad hos
Pensionering och väktare går med displayen.
- **Uninstaller:** vördnadsskydd, webbläsarens integritet och Unbound, och
tar bort nya inträdesregler.
- **paketversion:** `2.0.2`.

### Korrigerad

- **Släpp skuld 2.0.1**: Manuell utgåva kan inte längre packa
`main` filial eller att ärva titeln från den tidigare versionen Kroppens genererade
från `docs/RELEASE-NOTES.md` med faktisk tag.

### Migrationsanteckningar

- Inget har lagts ut. Standardprofilen är fortfarande `speed` och
Pension: `scripts\setup-unbound.ps1 -PackagePath <zip>` och efter
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Utgåvan `v2.0.0` bör raderas manuellt på GitHub (`gh release delete v2.0.0`).
Förvaringstillstånd krävs och automatiseras inte från arbetsflödet.


- **Credentials Preparation (`scripts/preparar-config-inicial.ps1`)**: Ta
bcrypt hash som skapar och injicerar AdGuard Homes assistent
Harden mall utan att fråga användaren att redigera YAML eller generera hashes.
- **Automatic-tjänster (`scripts/instalar-servicios.ps1`)**: och
starta AdGuard Home, Tor och, om det finns, GoodbyeDPI. Om GoodbyeDPI
Det är dåligt.
- **Windows Edit Profiles (`scripts/windows-edition.ps1`)**: Detekterar
Home, Pro, Pro for Workstations, Pro Education, Education, Enterprise, LTSC,
IoT och Server tilldela en nivå och bestämma vilka härdningsmoduler som tillämpas.
- **Hardening i fråga (`scripts/apply-edition-hardening.ps1`)**: Ansökan
Brandväggsregister, DNS-kundregistret och Defenders revision (ASR/NP/CFA)
i Pro eller mer Check AppLocker, App Control, Creative Guard,
BitLocker, Hyper-V / Sandbox och Application Guard utan att aktivera dem; genererar
`edition-hardening.report.json` och håller reversibel status på
`edition-hardening.state.json`. Tillåt `-DryRun`, `-Undo` och `-Edition`.
- **utfärda dokumentation (`docs/EDICIONES-WINDOWS.md`)**: komplett matrix
genom redigering, Ethernets förklaring och särskilda fall (IPv6-bara portaler)
Fångar, VPN, virtuella adaptrar).

### Ändrad

- **`install_fortress.ps1`**: ny `-EditionProfile` och
`-SkipEditionHardening` Installationsprogrammet visar profilen som finns, kopierar
Redigera skript och tillämpa matchande härdning efter DoH från
webbläsare.
- **`install_fortress.ps1`**: ny `-SkipDiagnostics`-modifierare för
Easy installer run final check efter start
tjänster snarare än tidigare.
- **Probe Suite `scripts/test_fortress.ps1`**: visar hur
Windows och redigera härdning sammanfattning utan att ändra kontroller
Befintliga tillägg check 17, som kontrollerar att den faktiska IPv4 DNS
Windows pekar på `127.0.0.1` i aktiva fysiska adaptrar.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: vördar härdningen av
redigering med `apply-edition-hardening.ps1 -Undo` innan du raderar data.

### Korrigerad

- **Module Fage genom att tvinga en redigeringsprofil**: `-Edition Enterprise` vid
Ett Pro-team aktiverade Enterprise-rapporten och hemma kunde aktivera
brandväggsregistrering, DNS-klient och samma rapport, eftersom de
moduler förklarade `Available = $true` och tittade bara på den begärda nivån.
Nu skär den faktiska utgåvan alltid den begärda profilen (`Tier` överträffar aldrig
`DetectedTier` och varje modul kontrollerar också nivån som finns, så en
Home Team driver inget Pro, Pro någonting om utbildning och ingen av dem
Två Enterprise rapport. Den påtvingade profilen ovanför upplagan
visas som `(forzado, limitado a …)` med ett synligt meddelande.
- **Corrupt accenter och symboler på** konsol: Windows PowerShell 5.1
Han skrev med OEM-kodsidan och Suite visade `T?nel`.
`Resoluci?n` och `???` i huvudet. Den nya hjälparen
`scripts/console-utf8.ps1` fixar UTF-8-utgången av processen och laddas från
alla skript, så `COMPROBAR.cmd` och direkta avrättningar nu
visa accenter och sköld korrekt utan att röra konfigurationen av
system.
- **Management check på `.cmd`**: `fltmc filters` används med
plats för `net session`, det är opålitligt på Windows Home.
- **BOM UTF-8 i PowerShell** skript: lägg till rubriken till de fem
Skript som inte hade dem och CI nu verifierar dem på varje körning.
- Firefox **DoH (`harden-browser-doh.ps1`)**Från: och `policies.json` är skrivet
utan BOM, en `.fortress-bak` kopior bevaras innan byte och `-Undo`
återställa kopieringen eller ta bort endast `DNSOverHTTPS` utan att ta bort andra policyer.
- **Services (`instalar-servicios.ps1`)**: AdGuard Home installerar från sin
egen mapp och manus misslyckas inte längre om Tor, AdGuard eller GoodbyeDPI
och kan upprepas med säkerhet.
- **Documentation**: Readmes modellutgång reflekterar 16
faktiska kontroller, beskrivningen av beslutsfattare sammanfaller med
mall och meddelande om decoy dokumenteras som `AVISO`, och inte som `FAILED`.

## [2.0.1] - 2026-11-24

### Korrigerad

- **Incomplete releasepaket**: Arbetsflödet kopierade mappar med en
manuell lista och ZIP 2.0.0 kom ut utan `docker/` och `.github/`
(50 poster på 62). Nu använder vi `git archive`, som exakt ställer in
Verserade filer och kan inte glömma någonting.

## [2.0.0] - 2026-11-24

Konsolidering av produktion och förbättrade produktions- och produktionskorrigeringar
sekretess utestående. Inget raderas: Hela 1.0.0-grejen fungerar fortfarande.

### Tillagd

- **Failsecure Network `scripts/failsafe-dns.ps1`**: kontrollera vartannat minut
med TCP-sond till port 53. Reinstates `127.0.0.1` och anti-escape regler om
AdGuard svarade och flyttade till akut (offentlig DNS och av regler) på annat sätt.
Kliv aldrig på en främmande DNS till fästningen och stöd `-DryRun`, `-Trace` och `-Restore`.
- **Pensionering av hemligheter (`scripts/harden-env-acl.ps1`)**: avlägsnar arv
från `config/.env`, lämna endast SYSTEM, Administratörer och ägaren, och spara
Den ursprungliga ACL med `-Restore`.
- **Node Portable Verified (`scripts/bootstrap-node-portable.ps1`)**: nedladdning
Den officiella ZIP, kontrollerar SHA256 mot `SHASUMS256.txt` och lämnar den på
`<fortress>\node` utan att röra registret (förhindrar MSI:s 1603-fel).
- **Robuster pitcher**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
`ocultar_guardia.vbs` och `ocultar_decoy.vbs` löser rutter och `node.exe`
portabel, även när klockhunden kör dem som SYSTEM.
- **DoH av den funktionshindrade webbläsaren (`scripts/harden-browser-doh.ps1`)**: politik
från Chrome, Edge och Firefox så att AdGuard Home med `-Undo` inte hoppar.
- **`AI_MODE` vid**-sändning: `off`, `local` (Olama), `aggregate` (hash med
salt som standard) och `full`. på At at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at at `aggregate` domänen kommer aldrig ur laget.
- **Utöka anti-läckage regler**: 853 / TCP (DoT) och 5353 / UDP
(mDNS) samt 53/UDP och 53/TCP.
- **Suite med 16**-kontroller: `.env` ACL, regler 853 / mDNS, friskhet
Heartbeat, Failsecure uppgift, DoH politik och binär integritet.
- **Uninstaller (`scripts/uninstall_fortress.ps1`)**: Undo läxor, regler,
DNS, policy och ACL med `-DryRun` och `-RemoveData` valfritt.
- **Unitary utan nätverkstest (`tests/*.test.js`)**: Entropi, apex, beaconing,
lokal handstil och heuristik med `node --test`.
- **CI verklig**: PowerShell arbetsflöde (syntax + PSScriptAnalyzer), Nod
(syntax + tester), konfigurationsinvarianter, gitleaks, actionlint och
Markdownlint. Automatisk release med tag med `SHA256SUMS`.
- **Mallar**: bugg och uppgradera problem, PR mall, `CODEOWNERS`,
`dependabot.yml`, tredje part `NOTICE` och `docs/LIMITS.md`.
- **Profile Docker / Linux** i `docker/` (AdGuard Home + Tor) och `docs/LINUX.md`.

### Ändrad

- **Watchdog utan** återlanserar slingor: kontrollerar referenser och `AI_MODE`
Innan du börjar sentinel, upptäcka flygande kruka och tillämpa en
5 minuter kylning. Eliminerar läckage från `wscript`-processer som observerats vid
produktion (188 processer).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, kopior
nya skript, registrering av Failsecure och ACL av `.env` till
slutet av installationen.
- **`torrc.template`**: `IsolateSOCKSAuth` på `SocksPort` och `ClientUseIPv6 0`
För att undvika tysta krets timeouts.
- **Suite**: från 10 till 16 kontroller och uppdaterad rubrik.

### Korrigerad

- **Hemlig läsning lopp**: ACL ärvt från `config/.env` inkluderade en
Tillämpningsbehållare SID (`S-1-15-3-...`) och tillåts läsa
Gemini och panelens lösenord till packade applikationer.
- **Sentinel utan**-uppgifter: inte längre förvandlas till en oändlig loop meddelar en
och vänta fem minuter.
- **`AI_MODE=aggregate` utan**-kod: faller till lokal heuristik istället för
Misslyckades.

## [1.0.0] - 2026-09-30

### Tillagd
- **Tunnel Tor SOCKS5 by Upstream (`AdGuardHome.template.yaml`)**: Strikt routing alla DNS uppströms förfrågningar till Tors lokala SOCKS5 proxy (`[https://...] socks5://127.0.0.1:9050`), se till att DoH löser aldrig den faktiska IP-adressen.
- **Extended Diagnostic Suite till 10 tester (`scripts/test_fortress.ps1`)**: Automatiserad portövervakning 53 UDP, proxy SOCKS5 Tor (9050), Tor infödd DNS (5350), lokal upplösning, `.onion` virtuell IP-kartläggning, dGA / telemetri block, GoodbyeDPI förare, en sentinel, decoy generator och SharedAccess status.
- **Heartbeat och Resilience på Watchdog (`scripts/watchdog.ps1`)**: Central loop skyddad från icke-kontrollerade undantag med `watchdog.heartbeat`-fil för att granska förlorade cykler och Tor-kretsrotationsstöd (`SIGNAL NEWNYM` vid port 9051 via `TOR_CONTROL_PASSWORD`).
- **Initial Verification and Joint Seat Pool `scripts/decoy_dns.js`**: Inledande övervakning av `127.0.0.1`-anslutning med exponentiell backoff och trafikdiversifiering med en blandad pool (70% akademisk / 30% populär webbtrafik) för att mildra fingeravtryck.
- **Repository policy**: Addendum `SECURITY.md` med ett ansvarsfullt avslöjandeförfarande och `CONTRIBUTING.md` med UTF-8 kodningsstandarder med BOM och TypeScript / JavaScript stdlib.
- **Reversibility Documentation**: Ny `docs/WINDOWS_PORT_53_FIX.md`-sektion som beskriver stegen för att återställa Windows ursprungliga konfiguration och `SharedAccess`-tjänst.

### Ändrad
- **Portable Parameter (`tools/*.js` och `launchers/*.vbs`)**: Ersättning av `C:\AdGuardHome` Hardcoded Roads av `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` och dynamiska vägar Resolution av `FileSystemObject` på alla VBScript tysta krukor.
- **Tor optimering (`config/torrc.template`)**: `MaxCircuitDirtiness 1800` inställning (30 minuter för att undvika överdriven krets churn), `ControlPort 127.0.0.1:9051` möjliggör, `HashedControlPassword` kryptering instruktioner, anti-censur (`UseBridges`) och dokumentation av alla direktiv.
- **Package Methodates (`package.json`)**: Definition av `"engines": { "node": ">=18" }`, kontrollera skript, informationsmeddelande på `postinstall`, länkar till förvar, buggar och autopage.
- **Secure Port Arbitration 53`scripts/watchdog.ps1`)**Från: Vit lista över godkända processer (`dnscache`, `svchost`, `wslhost`, `wslrelay` och `AdGuardHome`) undvika oavsiktliga slut på viktiga operativsystemtjänster.
- **Stolen HTTP-klient (`scripts/ai_dns_guard.js`)**: dedikerade HTTP / HTTPS-agenter (`keepAlive: false`, `maxSockets: 4`), tvångsförstörelse av uttag med anslutning eller timeouts missfall och fånga av `SIGINT` / `SIGTERM` skyltning för tippad avstängning.

### Korrigerad
- **UTF-8 kodifiering med BOM i PowerShell** Scripts: Omvandling av `install_fortress.ps1`, `watchdog.ps1` och `test_fortress.ps1` till UTF-8 med BOM (`0xEF, 0xBB, 0xBF`) format, lösa blockerande syntetiska fel på Windows PowerShell 5.1.
- **Eliminering av förstörande mutation av `ServiceDll`**: Ändringen av `ServiceDll = ipnathlp.dll.disabled` till installatören eliminerades genom att anta en tydlig `IcsDnsEnabled=0`-baserad lösning och bortskaffande av odegraderade tigrar.
- **Bearbetning av `.env`**: Förbättrad parser av regelbundna uttryck för miljövariabler för att utelämna kommentarer och tydliga citat i värden.
