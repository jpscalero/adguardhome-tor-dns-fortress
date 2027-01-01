# DNS fästning - version anteckningar

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Den här filen matar utgåvans brödtext (`body_path` i
> `.github/workflows/release.yml`). Den hålls **utan versionsnummer**:
> arbetsflödet beräknar `# Fortaleza DNS <tag>` och lägger till det överst, så
> att en ny utgåva aldrig ärver föregående versionsnummer.

Bas `2.2.2` → `2.3.0` vidareutvecklad i **`3.0.0`** till en enhetlig plattform för **DNS-integritet, Censurkringgående, 100 % Lokal AI/XDR och Perimetral NIDS**: `INSTALAR-TODO.cmd` laddar ner AdGuard Home, Tor och GoodbyeDPI med SHA-256 + Authenticode, konfigurerar panelen via API utan att exponera lösenord i CLI och integrerar Snort IDS (76 regler) samt Fortress XDR Local v4.5.2.

## 3.0.0 — DNS-fästning + Fortress XDR Local v4.5.2 + Snort 76 regler + CI CodeQL v4

- **Fortress XDR Local v4.5.2 (`fortress-xdr/`):** lokal loopback-XDR-motor (`127.0.0.1:18443`, 256-bitars Bearer) med 4 ONNX-modeller (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), fail-closed SHA-256-verifiering, 400 Sigma-regler, YARA lazy (TTL 120 s), inbyggd **Sysmon-läsare `wevtapi.dll`**, **JA4-strömning (`tshark`)**, **DNS Bypass**-detektor (Sysmon 3 mot 22 + `Dnscache`), HVCI-kompatibel **Memscan RWX**, anti-FP **Temporalgraf** och **8B LLM vid behov** (`Foundation-Sec-8B` + Djävulens advokat) med städning av kvarlämnade processer och **0 MiB VRAM i viloläge**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 lokala signaler (`ai_dns_features.js`), baseline (`ai_dns_baseline.js`), tillåtelselista (`ai_dns_feedback.js`), triage (`ai-fortress-triage.ps1`) och brygga till Fortress XDR med HMAC-integritet som standard.
- **Snort IDS utökad till 76 regler (`SID 1000001`–`1000133`):** +20 ASCII-regler validerade med `snort -T` (DoH-bypass TCP/UDP/SNI, DNS-tunneling, `.onion`-läckor, C2 Cobalt Strike/Sliver/IRC, lateral rörelse WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI och NTP-skurar) med `event_filter` i `threshold.append`.
- **ACL-härdning och motståndskraft:** rensning av kvarvarande explicita SID:er (`S-1-5-21-...`) i `Grant-Acl` och `Set-FortressPathAcl`, stegvis Watchdog v3.1 samt reaktiv rotation i `doh-tor-bridge.js`.
- **Kvalitet, CI och dokumentation:** **174 tester** (`140` guard + `11` AI + `3` admin + `20` XDR pytest), CI 7/7 på Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, uppdaterad dokumentation på 12 språk, komplett v3.0.0-Wiki och **28 RFC-ärenden (`#6`–`#33`)** i 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — integrerad revision 3–4k: konsoliderad utgåva

- **Sammanfattning**: utgåva 2.3.0 samlar faserna 3, 4 och 4b–4k i den integrerade revisionen (fler än 12 commits) och publicerar rättningarna F-01..F-31: fail-closed integritetsskydd, behörigheter per omfång, samtidighet med globala lås, härdad Snort, IPv6-DoH i nftables, verifierad distribution och dokumentation på 12 språk.
- **Rättade fel (grupperade)**: säkerhet och integritet (inget tyst fallback, HTTP 2xx-validering, sanering och SOCKS-isolering); failsafe och lås (fail-closed, globala mutex, separata watchdog och analysator); ACL och distribution (strikt ACL, `$LASTEXITCODE`, `verify_snort.ps1` och `uninstall_fortress.ps1` kopieras av `install_fortress.ps1` och `setup-snort.ps1`); Snort (threshold, mutex, justerade regler och falsk `2147946720` ignoreras endast med watcher igång); kvalitet (CI, PSSA med 0 blockerande regler, anti-stub i18n och validatorer).
- **Viktiga beteendeändringar**: failsafe fail-closed som standard (`FAILSAFE_ALLOW_FAILOPEN=1` för nödläge); ACL för `C:\Snort` per omfång; `Global\`-lås utan `Users`; `nftables-fortress.sh` blockerar IPv6-DoH på 443 TCP/UDP; distributionen kopierar `verify_snort.ps1` och `uninstall_fortress.ps1`; PSScriptAnalyzer utan blockerande regler.
- **Uppgraderingsanteckningar**: hosten behåller version 2.2.10 av `integrity-check.ps1` och de distribuerade skripten; nästa distribution synkar 2.3.0 och återskapar manifestet. Nya filer: `config/public_suffix_list.dat` och distribuerad `verify_snort.ps1`. Fortfarande uppskjutna: F-25 (Docker-digest), F-26 (inneboende risker), F-36 (städning) och 4k-mini-3 (4 mindre observationer).

## 2.2.10 Stängning av en revision: Panellösenord, tillfällig ACL och kompletta översättningar

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` skriver redan det faktiska lösenordet (`$panelSecret`), rensar minnet och skriver bara efter en verifierad `icacls` Om ACL misslyckas, rensar filen och abort.
- **`snort-notify.ps1`**: `.curlcfg` ACL med faktiska SIDs (`S-1-5-32-544` istället för obefintlig `S-1-5-32-519`), skapade tomma, bepansrade och verifierade med `$LASTEXITCODE` innan du skriver referenser `notify.env` också.
- **`lint:ps`**: exkluderar `.git`, `node_modules` och `dist` CI anpassar parseus, BOM och PSSA med samma filter.
- **`test_fortress.ps1`**: slutlig paus med interaktiva avrättningar och `-Pause` parameter.
- **i18N verkliga**: `check-i18n.py` blockerar sammanfattningar och kräver paritet av sektioner, längd och version. 12 familjer översattes till 12 språk och fullbordade Wiki till 12 språk.
- **Operation**: Hashes SHA-256 100% identisk mellan re och `C:\Snort` (`.gitattributes`-set EOL CRLF) Avvisad och dokumenterad `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 signerad dokumenterad mot pin v1.0.0.0 Regrown manifest.

## 2.2.10 - fullständig revision: Misslyckad integritet, verifierad installatör och 12 språk

- **Snort meddela misslyckad - stängt**: med Tor aktiv finns det ingen tyst nedgång till `https-direct` Just med `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Försöker med `--max-time 8`, roterande Socks credential, 60-talet nedkylning och `[WARN]` alltid dragits.
- **Kontrollerad** installatör: SHA-256 för AdGuard Home v1.0.0, Tor 16.0.4 och GoodbyeDPI 0.2.2 Obligatorisk Authenticode från `AdGuardHome.exe`s signatoriska Fatal-svikt med kod 1.
- **Hemligheter utanför** CLI: elektroniska fillösenord med exklusiva och förstörda ACL på `finally` Immediate restriktiv ACL på `PANEL-CREDENCIALES.txt` och `.env`.
- **Failsafe tolerant**: faktisk UDP DNS-sond med 6,5 s timeout, reattempts och service check / SOCKS innan du öppnar anti-escape regler.
- **Snort enat**: 55 anpassade regler, NSSM och `snort-notify.log` log rotation, mutex klocka hund / `Snort_Health`, `verify_snort.ps1` och `snort-manager.ps1` i linje med `snort-fortress` v1.1.1.g.
- **kvalitet**: CI med universell BOM, PSSA blockering, versionskontroll, länkar och i18N 21 dokumentärfamiljer på 12 språk och uppdaterad Wiki.

## 2.2.9 `test_fortress.ps1` höjer sig och slutar ge felaktiga misstag

- **Test autoelevation (`scripts/test_fortress.ps1`)**: Om du kör utan administratörens tillstånd, kontrollera rollen (`WindowsPrincipal.IsInRole`) och starta om i ett förhöjd fönster med UAC (`Start-Process -Verb RunAs`, `-NoExit` för att bevara produktionen). Om UAC annulleras, ange att du använder `COMPROBAR.cmd` eller PowerShell som administratör. Innan `C:\AdGuardHome` ACL provocerade "Rejected Access" och falska fel vid kontroller 14, 16, 20, 21 och 23 (21 / 28) även om utrustningen var okej.
- **Kontroll 16 säkrare**: Använd `$env:FORTRESS_DIR` (som standard `C:\AdGuardHome`) och `Test-Path -LiteralPath... -ErrorAction SilentlyContinue` för att undvika abort genom tillstånd.
- **Audit and Changelog**: Hittade H8 på `AUDITORIA.md` / `AUDITORIA.en.md` och dokumenterad korrigering på `CHANGELOG.md` / `CHANGELOG.en.md`.
- **Check**: `test_fortress.ps1`**28 / 28**hög, `integrity-check.ps1 -Verify`**49 oförändrade** och manifold och baskopior regenererade med `integrity-check.ps1 -Create` CI och CodeQL i grönt.

## 2.2.8 - Starkare Snort och komplett chef

-  **55 lokala regler (`config/local.rules`, `extras/snort/local.rules`)** Från: 23 nya regler (`SID 1000090` – `1000112`) för SSH / RDP bruttokraft, ICMP skannar och översvämning, fjärråtkomst utanför LAN, Telnet / FTP / SMB / RDP / VNC / SSDP till Internet, bakdörr portar / C2 (`1337, 4444, 4445, 6667, 31337` stora ICMP exfiltration, användaragenter (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) och nedladdningar `.exe` / `.ps1` / `.bat` av HTTP.
- **mindre fejkade positiva**: `HOME_NET` inkluderar lokal multicast `224.0.0.0/4` och LAN SSDP / UPnP (`239.255.255.250:1900`) sluta markera `1000100`. Nya `event_filter`-filter för alla DII.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: 12 alternativmeny (status, varningar, regler och sökningar av SID, konfiguration, verifiering, service, rotation, ntfy-meddelanden, integritet, fullständig rapport, uppgifter och detaljerad hjälp) och direktläge `-Opcion N`.

## 2.2.7 Snortövervakning med Rev 3 regler

- **`verify_snort.ps1`**: Test RDP på `$LOCAL_IP:3389` på Loopback (`SID 1000040`), skicka `Host: wpad` för `SID 1000071` och kontrollera `SID 1000072` (`/wpad.dat` på `http_uri`).
- **Enade regler (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 regler på ASCII med `$GATEWAY_IP` istället för den fasta routern IP.

## 2.2.6 DNS utan nedskärningar när Tor misslyckas

- **Failsecure med faktisk DNS-sond (`scripts/failsafe-dns.ps1`)**: kontrollera att AdGuard Home inte bara öppnar port 53 utan också löser riktiga namn (UDP 53 till `127.0.0.1`). Om du svarade men inte löste (DoH / Tor bridge), aktiverat nödläge med offentliga DNS (`1.1.1.1` / `1.0.0.1`) och anti-läcka regler inaktiverade. Gå tillbaka till `127.0.0.1` ensam och aktivera reglerna.
- **Watchdog Restarts Tor om dess utgång misslyckas (`scripts/watchdog.ps1`)**: Efter 2 revisioner följt med utgången av Tor fall (även om port 9050 förblir öppen), återställa `tor` service med en 5 minuters väntan mellan omstart.

## 2.2.5 - Installation i ett steg för nybörjare

- **Ett dubbelklick (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: En kruka med UAC kör 8 steg, ladda ner AdGuard Home, Tor Expert Bundy och GoodbyeDPI från sina officiella sidor, tillämpa fästningen, installera tjänsterna och kontrollera resultatet. Snorts valfria och hon undrar i slutet. Om du saknas, visa guiden och missa inte.
- **Automatiska komponenter och referenser (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: Idempotent nedladdning och extraktion av komponenter (`-SoloLista`, `-Force`) och användarskapande och panellösenord av `/control/install/configure`, utan webbläsare.
- **lösenord utanför** loggar: `instalar-todo.log` innehåller inte längre Panelens lösenord. Det är bara kvar på `C:\AdGuardHome\PANEL-CREDENCIALES.txt` och `config\.env`.
- **`LEEME-PRIMERO.txt`** med 4 installationssteg och `scripts/instalar-snort-opcional.ps1` med `extras/snort/`.

## 2.2.4 - Snort 2.9.x Win64 IDS infödd till Windows 11

- **Parametered Deployment and Rules (`scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: passiv upptäckt på fysisk NIC via Npcap samexisterar med `WinDivert` (GoodbyeDPI) med 27 regler (`SID 1000001` - `1000081`) för övervakade domäner, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS och WPAD.
- **Persistence, meddelanden och drift (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS` service, `ntfy` information med DPAPI chiffer med Tor SOCKS5 med *hastighetsbegränsning* och IP sanitet, `alert.ids` rotation, 1-klick svit och fullständig omvandling.

## 2.2.3 - AdGuard Home v1.0.0 verifierad och Failsafe-uppgift utan falskt meddelande

- **Bootstrap officiella AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: automatiskt ladda ner eller uppdatera `AdGuardHome.exe` till `v1.0.0` genom att kontrollera hans officiella SHA-256 (med återgång och `--check-config` utan att röra `AdGuardHome.yaml` och `.env`) och uppdatera Docker-bilden till `adguard/adguardhome:v1.0.0`.
- **Check 14 (`AdGuardHome_Fortress_Failsafe`)**-korrigering: lägger till `-AtStartup` + `-RepetitionDuration` trigger, bränder första körningen under installationen och hanterar `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) vid `scripts/test_fortress.ps1` för att uppnå `28/28` vid första installationen.

## 2.2.2 - Total korrigering av buggar och färdplan 5.0.0

- **Profil `privacy` nonconflict brandväggsdrift**: Automatisk profilinställning i Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) och stödja `--unbound-uid` i Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` anti-reeling och `deny-any: yes` regler på Unbound, `NumEntryGuards 1` och `MaxCircuitDirtiness 600` på Tor och anti-DoH / WebRTC politik för**Brave** med Chrome / Edge / Firefox.
- **Sentinel AI och** Seer: `data/checked_domains.json` håller HMAC hashes med 24 timmars TTL (med tydliga domäner), tillfällig karantän (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), ny `scripts/audit-filter-lists.ps1` och `decoy_dns.js` med `crypto.randomInt`.
- **Launchers och Docker**: Avvisad `PATH` blind sökning av `.cmd` / `.vbs` pitcher behållare med `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` och `adguard/adguardhome:v0.107.80`.
- **Dokumentation och färdplan**: Unified Spanish `SECURITY.md`, `.gitattributes`, GitHubs Wiki utan `ipnathlp.dll.disabled` och nya [ROADMAP-5.0.0.md](ROADMAP-5.0.0.sv.md) för att ersätta gamla färdplaner.

## 2.2.1 - Kryptografisk beläggning, DoH / Tors integritet och leveranskedja

- **Bridge DoH / Tor (`scripts/doh-tor-bridge.js`)**: Utan `User-Agent`-rubrik,
*EDNS0 beläggning* i 128 byte block (`--padding-block`, RFC 8467) och
RFC 1929 periodisk rotation (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * `ControlPort 9051` skyddad (`config/torrc.template`, `tor-bridges.ps1`,
`watchdog.ps1`) *: `CookieAuthentication 1` som standard med stöd
Automatisk cookie / lösenord med `Get-FortressTorAuthCommand`.
- * Anti-bypass blockad DoQ / IPS DoH (`install_fortress.ps1`,
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`,
`uninstall_fortress.ps1`, `nftables-fortress.sh`) *: `853/UDP` och
`443` TCP / UDP direkt till kända offentliga DoH resolution.
- * `.env` hemligheter med DPAPI (`scripts/protect-env-secrets.ps1`) och Gemini via
Tor (`scripts/ai_dns_guard.js`) *: Vila skydd med `DPAPI:<base64>`
(`LocalMachine`) och `AI_USE_TOR=1` *misslyckades med att stänga* för Gemini API-samtal.
- **Integrity Authenticode (`scripts/integrity-check.ps1`) och supply chain CI**:
SHA-256 manifold sträckte sig till kritiska binärer med kontroll
Authenticode, GitHub Actions inställd av oföränderlig SHA, **CodeQL** analys,
**SLSA Provenance** atstation i utgåvor och Mermaid validator i CI.
- **Suite med 28**-kontroller: lägger till check 28 (`ControlPort` autentiserad och
`DOQ_853` / `DOH_IPs` regler).

## 2.2.0 - Nätverk och Tor Linkage

- **Puente Tor assisterad `scripts/tor-bridges.ps1`**: Bootstrap reading
av `ControlPort 9051` (`-EnsureControl`) och `firstFailureAt` persistens
tillämpa `snowflake` eller `obfs4` genom att validera tidigare med `tor.exe --verify-config` och
med Reversion `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verifierad: opt-in
(`UPSTREAM_ROTATION=1`, daglig uppgift `AdGuardHome_Fortress_UpstreamRotate` till
04: 00), DNSSEC (`AD`), strikta YAML-invarianter, `--check-config`
automatisk återgång i port 53.
- **Exteriör opt-in (`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` eller loopback) och Telegram (TLS 1.2 +) endast utrustning/nivå/kod/timme
UTC utan fråga och `ALERT_MIN_INTERVAL` kyldata.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`)** läcka: Tabellbord
Fästning ` por UID numérico de Tor (` -tor-uid N `), ` - torr-run ` y ` - check ".
- **Suite med 27**-kontroller: lägger till 24-27 kontroller (`privacy`, opt-in varningar,
bridge / output Tor och nondrift rotation).

## Plate 2.1.0 - E-postmeddelandet kommer ut från DNS-servern

- **Retirement Mail Canal:** raderas `alert-email.ps1`, konfiguration
SMTP och `.eml` meddelanden. Mail är en separat fråga. Analysatorn
spela in sina varningar på `data/analyzer-events.jsonl` och `analyzer.log`.
- **Analysator:** försvinner `-NoEmail` och
JSON status är fortfarande densamma.
- **Suite:** förblir vid 23 kontroller.

## Parch 2.0.6 - analyzer och privat post

- **Realtidsanalysator:** uppgift `AdGuardHome_Fortress_Analyzer` varje
minute `data/analyzer-state.json` status, `data/analyzer-events.jsonl` händelser
och logga `analyzer.log`. Reformer tjänster, DNS, brandvägg och uppströms Reboot
AdGuard efter två fel och lämnar spår av varje reparation.
- Valfritt **Bridge 5336:** krävs endast om YAML förklarar det. Profilen
för närvarande använder Tor DNSPort `127.0.0.1:5350` En trasig arvsbro inte längre block
Watchdog och kolla 23.
- **Privat mail:** SMTP TLS med DPAPI och lokal `.eml` med ACL
Privat. `config/alert-email.json` utanför Git utan SMTP-server,
Skicka och mottagare har ingen extern leverans, bara lokalt meddelande. Jag vet inte
Innehåller ingen kredit eller konto i paketet.
- **Suite:** är fortfarande 23 kontroller. 23 accepterar 5350 eller bron
Enligt set upstream.

## Plate 2.0.5 - verifiering och stängning

Den kompletta sviten återvände till **23 / 23** på Windows 11. Heartbeat korrigerades
ACL av vakthund, tillgång till manifest, enastående NetBIOS och tester
Att de kunde ge falskt positivt. Hela bevisen är på
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.sv.md).

- **DNS final:** `127.0.0.1`. DHCP testades med anti-flyktingregler öppna och
`192.168.0.1`-routern avvisade konsultationerna. Misslyckande håller `127.0.0.1`
för att inte bryta Internet.
- **Skrifter:** engångsplåster har konsoliderats till
`repair-system.ps1` `test-dhcp-mode.ps1` är fortfarande en diagnos med
automatisk restaurering.
- **-test:** Suite Reforms Exits 1 med någon fel eller varning
skärpa kontroller av externa bindningar, Tor-utgång, Failsafe aktiverad,
och uppenbara.

## Det viktigaste

- **egen rekursor (Unbound)**: `privacy`-profil som löser sig från
Roten med lokal DNSSEC utan Quad9 eller Cloudflare. Ingen tredje ser mönstret
Samråd. Kräver att ladda ner ZIP: s officiella Unbound och verifiera dess
SHA256 Installationsprogrammet laddar inte ner binärt med ett blindt ansikte.
- **Bridge DoH / Tor**: AdGuard Home pratar med `127.0.0.1:5336` bron
(`doh-tor-bridge.js`) går upp `127.0.0.1:9050` till Quad9 DoH. Reformer
produktion av `http_proxy`, som inte täcker dnsproxy DNS. Utan utan utan
direkt nedgång Om bron går ner, DNS stängd.
- **Switchable DNS Profiles**: `tor` (som standard), `speed`, `censorship` och
`privacy`. `FORTRESS-UPSTREAM` blocket skrivs om med ryggstöd,
`--check-config` och automatisk rullning validering. Den gamla YAML utan
markörer migreras genom att hålla filter, användare och andra nycklar.
- **Anti-handling platta**: Unread ACL, automatisk återhämtning från
Tjänster, titta på hund med upprepa var 5: e minut, vakta var 10:e minut.
Inkommande regler för panel / SOCKS / Kontroll / DNSPort / Unbound och SHA256 manifold
med skript restaurering.
- **webbläsare integritet**: Firefox med ett enhetligt fingeravtryck (tidzon)
UTC, språk i USA), isolerade cookies och funktionshindrade WebRTC Chrome / Edge utan
tredjepartscookies och direkt WebRTC. Reversibel.
- **Harden lokala protokoll**: LLMNR, NetBIOS om TCP / IP, WPAD och
SMBv1 (server och klient) inaktiverad med reversibel status och `-Undo`.
Stäng namnet förgiftning och NTLM tillbaka på LAN.
- **Släpp 2.0.2 Tillförlitlig**: `workflow_dispatch` kräver en befintlig tag, gör
exakt kassa, avvisar grenar, beräknar titel och verifierar att ZIP
innehåller alla versionerade filer. Ett CI-jobb upprepar den jämförelsen
Vid varje push.
- **Suite med 23**-kontroller: inkluderar bro och frånvaro av
AdGuard DNS direkta anslutningar.

## Installation

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Aktiv profil (tillval, rekommenderas om din prioritet är integritet):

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

För att komma tillbaka till DoH-profilen av Tor: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Uppdatering från 2.0.4 / 2.0.2 / 2.0.3

1. Kopiera `config/.env` (förlora inte).
2. avrättar installatören; behåller befintlig `AdGuardHome.yaml` men `-Force`.
3. Lägg till `DNS_PROFILE=tor` till din `.env` (eller låt profilen skriva). och
installatören migrerar DNS-blocket och loggar automatiskt bron.
4. Kör `scripts\protect-fortress.ps1` för att tillämpa ACL, Guardian och
Ett manifest av integritet.
5. Starta om och kolla med 23-punktspaketet.
6. Om du uppgraderar från 2.0.2 eller 2.0.3, kör
`scripts\harden-network-protocols.ps1` och `scripts\repair-system.ps1`
(Planteraren kopierar för närvarande och tillämpar härdningen).
7. Omstart för att slutföra NetBIOS / SMBv1 Rerun Suite och efterfrågan
Avsluta 0 med 23/23.

## Förpackningsverifiering

ZIP genereras med `git archive` och arbetsflödet jämförs med
`git ls-tree -r --name-only <tag>`: om en fil saknar eller förblir, släpp
Misslyckades. Kontrollera hans integritet:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Förpackningshistoria

- **2.0.6** - Uttag av privat post från DNS-projektanalysator och Suite
Inga funktionella förändringar.
- **2.0.5** - realtidsanalysator, SMTP / DPAPI privat post med `.eml`
lokal, valfri 5336 bro och 23 kontroll anpassad till 5350 uppströms.
- **2.0.4** - fullständig verifiering 23 / 23, ACL / Heartbeat, manifold, NetBIOS och
strikta tester pensionering. DNS slutlig `127.0.0.1` godkänd efter
kontrollera att routern avvisar DHCP-DNS.
- **2.0.3** - lokala protokoll säkerhets patch (LLMNR, NetBIOS, WPAD
och SMBv1) och DoH / Tor bro för att stänga dnsproxy DNS läcka med
checkar 22 och 23 av sviten.
- **2.0.2** - frigör manuell validerad med tag, dator, ZIP jämfört med
med en version av träd och stängd skuld på 2.0.1 (förutom att rensa `v2.0.0`,
kräva Repository behörigheter).
- **2.0.1** - 2.0.0 ZIP var ofullständig (50 av 62 filer) eftersom
arbetsflöde kopierade mappar med en manuell lista. Använd nu `git archive`.
- **2.0.0** - första utgåvan med Failsecure, `AI_MODE` och Docker-profil.
