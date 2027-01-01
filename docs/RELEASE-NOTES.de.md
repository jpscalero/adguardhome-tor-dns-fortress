# DNS Festung - Versionsnotizen

[English](RELEASE-NOTES.en.md) · [Español](RELEASE-NOTES.md) · [Français](RELEASE-NOTES.fr.md) · [Deutsch](RELEASE-NOTES.de.md) · [Português](RELEASE-NOTES.pt.md) · [Italiano](RELEASE-NOTES.it.md) · [Polski](RELEASE-NOTES.pl.md) · [Русский](RELEASE-NOTES.ru.md) · [中文](RELEASE-NOTES.zh.md) · [العربية](RELEASE-NOTES.ar.md) · [Ελληνικά](RELEASE-NOTES.el.md) · [Svenska](RELEASE-NOTES.sv.md)

> Diese Datei füttert den Text des Releases (`body_path` at)
> `.github/workflows/release.yml`. **bleibt ohne** Versionsnummer: und
> Workflow berechnet `# Fortaleza DNS <tag>` und setzt es früher, also ein Release
> neu erbt niemals die Nummer der vorherigen.

Basis `2.2.2` → `2.3.0` weiterentwickelt in **`3.0.0`** zu einer einheitlichen Plattform für **DNS-Datenschutz, Anti-Zensur-Umgehung, 100 % lokale KI/XDR-Erkennung und Perimeter-NIDS**: `INSTALAR-TODO.cmd` lädt AdGuard Home, Tor und GoodbyeDPI mit SHA-256- + Authenticode-Prüfung herunter, konfiguriert das Panel per API ohne Passwörter in der CLI und integriert Snort IDS (76 Regeln) sowie Lokales Fortress XDR v4.5.2.

## 3.0.0 — DNS-Festung + Lokales Fortress XDR v4.5.2 + Snort 76 Regeln + CI CodeQL v4

- **Lokales Fortress XDR v4.5.2 (`fortress-xdr/`):** Loopback-XDR-Engine (`127.0.0.1:18443`, 256-Bit-Bearer) mit 4 ONNX-Modellen (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`), Fail-Closed-SHA-256-Prüfung, 400 Sigma-Regeln, Lazy-YARA (120 s TTL), **nativem `wevtapi.dll`-Sysmon-Leser**, **Streaming-JA4 (`tshark`)**, **DNS-Bypass-Detektor** (Sysmon 3 vs 22 + `Dnscache`), HVCI-**RWX-Memscan**, Anti-FP-**Temporal-Graph** und **On-Demand-8B-LLM** (`Foundation-Sec-8B` + Advocatus Diaboli) mit Bereinigung verwaister Prozesse und **0 MiB VRAM im Leerlauf**.
- **AI DNS Sentinel (`scripts/ai_dns_*.js`):** 18 lokale Signale (`ai_dns_features.js`), Baseline (`ai_dns_baseline.js`), Allowlist (`ai_dns_feedback.js`), Triage (`ai-fortress-triage.ps1`) und Brücke zu Fortress XDR mit standardmäßigem HMAC-Datenschutz.
- **Snort IDS auf 76 Regeln erweitert (`SID 1000001`–`1000133`):** +20 ASCII-Regeln validiert mit `snort -T` (TCP/UDP/SNI-DoH-Bypass, DNS-Tunneling, `.onion`-Leck, Cobalt Strike/Sliver/IRC-C2, Lateral Movement WinRM/WMI/SMB/Kerberos, LOLBins CertUtil/BITS/HTA/DLL/MSI und NTP-Bursts) mit `event_filter`-Einträgen in `threshold.append`.
- **ACL-Härtung und Resilienz:** Entfernung verbliebener expliziter SIDs (`S-1-5-21-...`) in `Grant-Acl` und `Set-FortressPathAcl`, gestufter Watchdog v3.1 und reaktive Rotation in `doh-tor-bridge.js`.
- **Qualität, CI und Dokumentation:** **174 Tests** (`140` Guard + `11` KI + `3` Admin + `20` XDR-pytest), 7/7 CI unter Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, erneuerte Dokumentation in 12 Sprachen, vollständiges v3.0.0-Wiki und **28 RFC-Issues (`#6`–`#33`)** in 5 Milestones (`v3.1` → `v5.0`).

## 2.3.0 — Gesamtaudit 3–4k: konsolidiertes Release

- **Zusammenfassung**: Release 2.3.0 vereint die Phasen 3, 4 und 4b–4k des Gesamtaudits (mehr als 12 Commits) und veröffentlicht die Korrekturen F-01..F-31: Fail-closed-Datenschutz, bereichsbasierte Berechtigungen, Nebenläufigkeit mit globalen Sperren, gehärtetes Snort, IPv6-DoH in nftables, verifiziertes Deployment und Dokumentation in 12 Sprachen.
- **Behobene Fehler (gruppiert)**: Sicherheit und Datenschutz (kein stiller Fallback, HTTP-2xx-Prüfung, Bereinigung und SOCKS-Isolation); Failsafe und Sperren (Fail-closed, globale Mutexe, getrennter Watchdog und Analyzer); ACL und Deployment (strikte ACL, `$LASTEXITCODE`, `verify_snort.ps1` und `uninstall_fortress.ps1` durch `install_fortress.ps1` und `setup-snort.ps1` kopiert); Snort (Threshold, Mutex, abgestimmte Regeln und Fehlalarm `2147946720` nur bei laufendem Watcher ignoriert); Qualität (CI, PSSA mit 0 blockierenden Regeln, Anti-Stub-i18n und Validatoren).
- **Relevante Verhaltensänderungen**: Failsafe fail-closed als Standard (`FAILSAFE_ALLOW_FAILOPEN=1` für den Notfall); ACL von `C:\Snort` nach Bereichen; `Global\`-Sperren ohne `Users`; `nftables-fortress.sh` blockiert IPv6-DoH auf 443 TCP/UDP; das Deployment legt `verify_snort.ps1` und `uninstall_fortress.ps1` ab; PSScriptAnalyzer ohne blockierende Regeln.
- **Aktualisierungshinweise**: Der Host behält Version 2.2.10 von `integrity-check.ps1` und der bereitgestellten Skripte; das nächste Deployment synchronisiert 2.3.0 und erzeugt das Manifest neu. Neue Dateien: `config/public_suffix_list.dat` und bereitgestelltes `verify_snort.ps1`. Weiterhin verschoben: F-25 (Docker-Digests), F-26 (inhärente Risiken), F-36 (Bereinigung) und 4k-mini-3 (4 kleinere Beobachtungen).

## 2.2.10 - Abschluss eines Audits: Panel-Passwort, temporäre ACL und vollständige Übersetzungen

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` schreibt bereits das eigentliche Passwort (`$panelSecret`), löscht den Speicher und schreibt erst nach einem verifizierten `icacls` Wenn die ACL ausfällt, löschen Sie die Datei und abbrechen.
- **`snort-notify.ps1`**: `.curlcfg` ACL mit tatsächlichen SIDs (`S-1-5-32-544` anstelle von nicht vorhandenen `S-1-5-32-519`), erstellt leer, gepanzert und verifiziert mit `$LASTEXITCODE`, bevor auch `notify.env` Anmeldeinformationen schreibt.
- **`lint:ps`**: schließt `.git`, `node_modules` und `dist` CI Parseus, Stückliste und PSSA mit demselben Filter aus.
- **`test_fortress.ps1`**: Endpause mit interaktiven Ausführung und `-Pause`-Parameter.
- **i18N real**: `check-i18n.py` blockiert Zusammenfassungen und erfordert Parität von Abschnitten, Länge und Version. 12 Familien vollständig in 12 Sprachen übersetzt und komplettes Wiki in 12 Sprachen.
- **Operation**: Hashes SHA-256 100% identisch zwischen re und `C:\Snort` (`.gitattributes`-set EOL CRLF) Abgelehnt und dokumentiert `C:\Snort` `VER_SNORT.exe` `AdGuardHome.exe` v1.0.2 signiert dokumentiert gegen Pin v1.0.0 Regrown Manifest.

## 2.2.10 - vollständiges Audit: Nicht geschlossene Privatsphäre, verifizierter Installer und 12 Sprachen

- **Snort meldet fehlgeschlagenes -geschlossenes**: Mit Tor active gibt es keinen stillen Fallback zu `https-direct` Just with `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. Wiederholen mit `--max-time 8`, Dreh Socken Credential, 60er Abklingzeit und `[WARN]` immer gezeichnet.
- **Controlled** Installer: SHA-256 für AdGuard Home v1.0.0, Tor 16.0.4 und GoodbyeDPI 0.2.2 Mandatory Authenticode von `AdGuardHome.exe` Unterzeichner Fatal Failure mit Code 1.
- **Secrets außerhalb des** CLI: elektronische Dateipasswörter mit exklusiver und zerstörter ACL bei `finally` Sofortige restriktive ACL bei `PANEL-CREDENCIALES.txt` und `.env`.
- **Failsafe tolerant**: tatsächliche UDP DNS-Sonde mit 6,5 s Timeout, Reattempts und Service Check / SOCKS vor dem Öffnen von Anti-Escape-Regeln.
- **Snort vereint**: 55 abgestimmte Regeln, NSSM und `snort-notify.log` Log Rotation, Mutex Watch Dog / `Snort_Health`, `verify_snort.ps1` und `snort-manager.ps1` ausgerichtet auf `snort-fortress` v1.1.1.g.
- **Qualität**: CI mit universeller Stückliste, PSSA-Blockierung, Versionsprüfung, Links und i18N 21 Dokumentationsfamilien in 12 Sprachen und aktualisiertem Wiki.

## 2.2.9 - `test_fortress.ps1` erhöht sich und hört auf, falsche Fehler zu machen

- **Testautoelevation (`scripts/test_fortress.ps1`)**: Wenn Sie ohne die Berechtigung eines Administrators ausgeführt werden, überprüfen Sie die Rolle (`WindowsPrincipal.IsInRole`) und starten Sie mit UAC erneut in ein erhöhtes Fenster (`Start-Process -Verb RunAs`, `-NoExit`, um die Ausgabe zu erhalten). Wenn das UAC storniert wird, verwenden Sie `COMPROBAR.cmd` oder PowerShell als Administrator. Zuvor provozierte die ACL von `C:\AdGuardHome` "Rejected Access" und falsche Fehler bei den Kontrollen 14, 16, 20, 21 und 23 (21 / 28), auch wenn das Gerät in Ordnung war.
- **Check 16 sicherer**: Verwenden Sie `$env:FORTRESS_DIR` (standardmäßig `C:\AdGuardHome`) und `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`, um eine Abtreibung mit Erlaubnis zu vermeiden.
- **Audit und Changelog**: H8 bei `AUDITORIA.md` / `AUDITORIA.en.md` gefunden und die Korrektur bei `CHANGELOG.md` / `CHANGELOG.en.md` dokumentiert.
- **Check**: `test_fortress.ps1`**28 / 28**hoch, `integrity-check.ps1 -Verify`**49 unverändert** und mannigfaltige und Basiskopien regeneriert mit `integrity-check.ps1 -Create` CI und CodeQL in Grün.

## 2.2.8 - Stärkerer Snort und kompletter Manager

-  **55 lokale Regeln () `config/local.rules`, `extras/snort/local.rules`)**: 23 neue Regeln () `SID 1000090` – `1000112`) für SSH / RDP Bruttokraft, ICMP Scans und Flut, Fernzugriff von außerhalb des LAN, Telnet / FTP / SMB / RDP / VNC / SSDP zum Internet, Backdoor-Ports / C2 (`1337, 4444, 4445, 6667, 31337`), große ICMP-Exfiltration, User-Agenten (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) und Downloads `.exe` / `.ps1` / `.bat` von HTTP.
- **Weniger Fake Positive**: `HOME_NET` enthält lokale Multicast-`224.0.0.0/4` und LAN SSDP / UPnP (`239.255.255.250:1900`) Stop-Markierung `1000100`. Neue `event_filter` Filter für alle DIIs.
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: 12 Optionen Menü (Status, Warnungen, Regeln und Suche nach SID, Konfiguration, Verifizierung, Service, Rotation, ntfy-Benachrichtigungen, Integrität, vollständiger Bericht, Aufgaben und detaillierte Hilfe) und Direktmodus `-Opcion N`.

## 2.2.7 Snort Monitoring mit Rev 3 Regeln

- **`verify_snort.ps1`**: Testen Sie RDP auf `$LOCAL_IP:3389` bei Loopback (`SID 1000040`), senden Sie `Host: wpad` für `SID 1000071` und überprüfen Sie `SID 1000072` (`/wpad.dat` bei `http_uri`).
- **Unified rules (`config/local.rules`, `extras/snort/local.rules`)**: 32 Rev 3 Regeln bei ASCII mit `$GATEWAY_IP` anstelle des festen Routers IP.

## 2.2.6 - DNS ohne Einschnitte, wenn Tor ausfällt

- **Failsecure mit aktueller DNS-Sonde (`scripts/failsafe-dns.ps1`)**: Prüfen Sie, ob AdGuard Home nicht nur Port 53 öffnet, sondern auch echte Namen auflöst (UDP 53 bis `127.0.0.1`). Wenn reagiert, aber nicht gelöst wurde (DoH / Tor Bridge), aktivierter Notfallmodus mit öffentlichem DNS (`1.1.1.1` / `1.0.0.1`) und Anti-Lecking-Regeln deaktiviert. Sich allein auf `127.0.0.1` zurückzuziehen und die Regeln zu reaktivieren.
- **Watchdog startet Tor neu, wenn seine Ausgabe fehlschlägt (`scripts/watchdog.ps1`)**: Nach 2 Audits, die mit dem Ausstieg des Tor-Falls folgten (auch wenn Port 9050 offen bleibt), setzen Sie den `tor`-Dienst mit einer Wartezeit von 5 Minuten zwischen den Neustarts zurück.

## 2.2.5 - Installation in einem Schritt für Anfänger

- **Ein einzelner Doppelklick (`INSTALAR-TODO.cmd`, `scripts/instalar-todo.ps1`)**: Ein Pitcher mit UAC läuft 8 Schritte, lädt AdGuard Home, Tor Expert Bundy und GoodbyeDPI von seinen offiziellen Seiten herunter, wendet die Festung an, installiert die Dienste und überprüft das Ergebnis. Snort ist optional und sie fragt sich am ende. Wenn es fehlt, zeigen Sie den Guide und verpassen Sie nicht.
- **Automatische Komponenten und Anmeldeinformationen (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: idempotentes Herunterladen und Extrahieren von Komponenten (`-SoloLista`, `-Force`) und Benutzererstellung und Panel-Passwort durch `/control/install/configure`, ohne Browser.
- **Passwort außerhalb von** Logs: `instalar-todo.log` enthält nicht mehr das Passwort des Panels. Es bleibt nur bei `C:\AdGuardHome\PANEL-CREDENCIALES.txt` und `config\.env`.
- **`LEEME-PRIMERO.txt`** mit 4 Installationsschritten und `scripts/instalar-snort-opcional.ps1` mit `extras/snort/`.

## 2.2.4 - Snort 2.9.x Win64 IDS nativ für Windows 11

-  **Parametrierte Bereitstellung und Regeln () `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: passive Detektion bei physikalischem NIC über Npcap koexistieren mit `WinDivert` (GoodbyeDPI mit 27 Regeln () `SID 1000001` – `1000081`) für überwachte Domänen, ICMP, Nmap (SYN / FIN / XMas / NULL / Payload), SSH / RDP, DNS / DoT, mDNS / LLMNR / NBT-NS und WPAD.
- **Beständigkeit, Benachrichtigungen und Betrieb (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`)**: NSSM `SnortIDS`-Service, `ntfy`-Informationen mit DPAPI-Chiffre mit Tor SOCKS5 mit *-Ratenbegrenzung* und IP-Entsorgung, `alert.ids`-Rotation, 1-Klick-Suite und vollständige Reversion.

## 2.2.3 - AdGuard Home v1.0.0 verifiziert und Failsafe Task ohne falsche Ankündigung

- **Bootstrap offiziell AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `docker/docker-compose.yml`)**: Automatisches Herunterladen oder Aktualisieren von `AdGuardHome.exe` auf `v1.0.0` durch Überprüfen seines offiziellen SHA-256 (mit Rollback und `--check-config` ohne `AdGuardHome.yaml` und `.env` zu berühren) und Aktualisieren des Docker-Images auf `adguard/adguardhome:v1.0.0`.
- **Check 14 (`AdGuardHome_Fortress_Failsafe`)** Korrektur: fügt `-AtStartup` + `-RepetitionDuration` Trigger hinzu, feuert zuerst während der Installation und verwaltet `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) bei `scripts/test_fortress.ps1`, um `28/28` bei der ersten Installation zu erreichen.

## 2.2.2 - Gesamtkorrektur von Bugs und Roadmap 5.0.0

- **Profile `privacy` nonconflict Firewall Operation**: Automatische Profileinstellung in Windows (`setup-unbound.ps1`, `apply-dns-profile.ps1`, `failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`) und Unterstützung von `--unbound-uid` in Linux (`nftables-fortress.sh`).
- **AdGuard / Unbound / Tor /**Blaze: `hostsfile_enabled: false`, `handle_ddr: false`, `statistics.interval: 24h`, `private-address:` Anti-Reeling und `deny-any: yes` Regeln bei Unbound, `NumEntryGuards 1` und `MaxCircuitDirtiness 600` bei Tor und Anti-DoH / WebRTC Richtlinien für**Brave** mit Chrome / Edge / Firefox.
- **Sentinel AI und** Seer: `data/checked_domains.json` hält HMAC-Hashes mit 24 Stunden TTL (mit klaren Domänen), vorübergehender Quarantäne (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), neue `scripts/audit-filter-lists.ps1` und `decoy_dns.js` mit `crypto.randomInt`.
- **Launcher und Docker**: Abgelehnt `PATH` Blindsuche durch `.cmd` / `.vbs` Pitcher Container mit `USER tor`, `cap_drop: ALL`, `read_only`, `no-new-privileges` und `adguard/adguardhome:v0.107.80`.
- **Dokumentation und Roadmap**: Einheitliches spanisches `SECURITY.md`, `.gitattributes`, GitHubs Wiki ohne `ipnathlp.dll.disabled` und neues [ROADMAP-5.0.0.md](ROADMAP-5.0.0.de.md), um alte Roadmaps zu ersetzen.

## 2.2.1 - Kryptografische Beschichtung, DoH / Tor Privatsphäre und Lieferkette

- **Brücke DoH / Tor (`scripts/doh-tor-bridge.js`)**: Ohne `User-Agent` Header,
*EDNS0 pflastert* in 128 Byte Blöcken (`--padding-block`, RFC 8467) und
RFC 1929 periodische Rotation (`IsolateSOCKSAuth`, `--circuit-rotation-ms`).
- * * `ControlPort 9051` geschützt (`config/torrc.template`, `tor-bridges.ps1`),
`watchdog.ps1` * *: `CookieAuthentication 1` standardmäßig mit Unterstützung
Automatisches Cookie / Passwort mit `Get-FortressTorAuthCommand`.
- * * Anti-Bypass-Blockade DoQ / IPS DoH (`install_fortress.ps1`),
`failsafe-dns.ps1`, `watchdog-guard.ps1`, `fortress-analyzer.ps1`
`uninstall_fortress.ps1`, `nftables-fortress.sh` * *: `853/UDP` und
`443` TCP / UDP direkt zur bekannten öffentlichen DoH-Auflösung.
- * * `.env` Secrets mit DPAPI (`scripts/protect-env-secrets.ps1`) und Gemini via
Tor (`scripts/ai_dns_guard.js`) * *: Ruheschutz mit `DPAPI:<base64>`
(`LocalMachine`) und `AI_USE_TOR=1` *konnten* für Gemini-API-Aufrufe nicht schließen.
- **Integrität Authenticode (`scripts/integrity-check.ps1`) und Lieferkette CI**:
SHA-256 Mannigfaltigkeit erweitert auf kritische Binärdateien mit Check
Authenticode, GitHub Actions gesetzt durch unveränderliche SHA, **CodeQL** Analyse,
**SLSA Provenance** Atstation in Releases und Mermaid Validator in CI.
- **Suite mit 28** Checks: Check 28 (`ControlPort` authentifiziert und)
`DOQ_853` / `DOH_IPs` Regeln.

## 2.2.0 - Netzwerk und Tor-Verbindung

- **Puente Tor assistiert (`scripts/tor-bridges.ps1`)**: Bootstrap-Lesung
von `ControlPort 9051` (`-EnsureControl`) und von `firstFailureAt` Persistenz
Anwenden von `snowflake` oder `obfs4` durch frühere Validierung mit `tor.exe --verify-config` und
mit Reversion `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verifiziert: Opt-in
(`UPSTREAM_ROTATION=1`, tägliche Aufgabe `AdGuardHome_Fortress_UpstreamRotate` zu
04: 00), DNSSEC (`AD`), strenge YAML-Invarianten, `--check-config`
und automatisches Rollback am Port 53.
- **Opt-in im Außenbereich`scripts/fortress-alerts.ps1`)**: `ntfy`
(`https://` oder Loopback) und Telegram (TLS 1.2 +) nur Ausrüstung / Level / Code / Stunde
UTC ohne Abfrage und `ALERT_MIN_INTERVAL` Kühldaten.
- **AntiLinux (`scripts/linux/nftables-fortress.sh`)** Leck: Tisch
Festung ` por UID numérico de Tor (` --tor-uid N `), ` --dry-run ` y ` --check '.
- **Suite mit 27** Checks: 24-27 Prüfungen (`privacy`, Opt-in-Benachrichtigungen),
Bridge / Output Tor und Nondrift-Rotation.

## Plate 2.1.0 - Die E-Mail verlässt den DNS-Server

- **Retirement Mail Kanal:** werden gelöscht `alert-email.ps1`, Konfiguration
SMTP und `.eml` Nachrichten. Mail ist eine separate Angelegenheit. Analysator
seine Warnungen bei `data/analyzer-events.jsonl` und `analyzer.log` aufzuzeichnen.
- **Analysator:** verschwindet `-NoEmail` und
JSON Status ist immer noch derselbe.
- **Suite:** bleibt bei 23 Kontrollen.

## Parch 2.0.6 - Analysator und private Post

- **Echtzeit-Analysator:** Aufgabe `AdGuardHome_Fortress_Analyzer` jede
Minute `data/analyzer-state.json` Status, `data/analyzer-events.jsonl` Events
und log `analyzer.log`. Reformdienste, DNS, Firewall und Upstream Reboot
AdGuard nach zwei Fehlfunktionen und hinterlässt jede Reparatur.
- Optionale **Bridge 5336:** ist nur erforderlich, wenn YAML es erklärt. Das Profil
derzeit mit Tor DNSPort `127.0.0.1:5350` Eine defekte Legacy-Bridge blockiert nicht mehr
Watchdog und Check 23.
- **Private Mail:** SMTP TLS mit DPAPI und lokales `.eml` mit ACL
Privat. `config/alert-email.json`s externer Git ohne SMTP-Server,
Absender und Empfänger haben keine externe Zustellung, nur lokale Nachricht. Ich weiß nicht
enthält kein Guthaben oder Konto im Paket.
- **Suite:** bleibt 23 Kontrollen. Die 23 akzeptiert 5350 oder die Brücke
Gemäß der Einrichtung stromaufwärts.

## Platte 2.0.5 - Verifikation und Schließung

Die komplette Suite kehrte zu **23 / 23** unter Windows 11 zurück. Der Heartbeat wurde korrigiert
und ACL von watchdog, Zugang zum Manifest, hervorragende NetBIOS und Tests
Dass sie falsch positiv geben könnten. Der ganze Beweis ist bei
[`docs/VERIFICACION-2026-11-28.md`](VERIFICACION-2026-11-28.de.md).

- **DNS final:** `127.0.0.1`. DHCP wurde mit offenen Anti-Escape-Regeln getestet und
Der `192.168.0.1`-Router lehnte die Konsultationen ab. Failsecure hält `127.0.0.1`
Um das Internet nicht zu zerstören.
- **Skripte:** Single-Use-Patches wurden in
`repair-system.ps1` `test-dhcp-mode.ps1` bleibt als Diagnose mit
automatische Wiederherstellung.
- **Tests:** Suite Reforms Exits 1 mit jedem Fehler oder Warnung t
Verschärfung der Prüfungen externer Bindungen, Tor-Ausgabe, Failsafe aktiviert;
und manifestieren.

## Das Wichtigste

- **eigener Rekursor (Unbound)**: `privacy`-Profil, das von
Die Wurzel mit lokalem DNSSEC ohne Quad9 oder Cloudflare. Kein Drittel sieht das Muster
Konsultation. Erfordert, das offizielle Unbound von ZIP herunterzuladen und seine
SHA256 Der Installer lädt keine Binärdatei mit einem blinden Gesicht herunter.
- **Brücke DoH / Tor**: AdGuard Home spricht mit `127.0.0.1:5336` die Brücke
(`doh-tor-bridge.js`) steigt `127.0.0.1:9050` auf Quad9 DoH. Reformen
Produktion von `http_proxy`, die nicht dnsproxy DNS umfasst. ohne
Direct Fallback Wenn die Brücke ausfällt, ist der DNS geschlossen.
- **Switchable DNS Profile**: `tor` (standardmäßig), `speed`, `censorship` und
`privacy`. Der `FORTRESS-UPSTREAM`-Block wird mit der Rückenlehne umgeschrieben,
`--check-config` und automatische Rollback Validierung. Die alte YAML ohne
Marker werden migriert, indem Filter, Benutzer und andere Schlüssel beibehalten werden.
- **Antihandhabungsplatte**: Ungelesene ACL, automatische Wiederherstellung von
Dienstleistungen, Watch Dog mit Wiederholung alle 5 Minuten, Wache alle 10 Minuten,
Eingehende Regeln für Panel / SOCKS / Control / DNSPort / Unbound und SHA256
mit Skriptwiederherstellung.
- **Browser Privatsphäre**: Firefox mit einheitlichem Fingerabdruck (Zeitzone)
UTC, Sprache in -US), isolierte Cookies und deaktivierte WebRTC Chrome / Edge ohne
Cookies von Drittanbietern und direkte WebRTC. Reversibel.
- **Härten Sie lokale Protokolle**: LLMNR, NetBIOS über TCP / IP, WPAD und
SMBv1 (Server und Client) mit reversiblem Status und `-Undo` deaktiviert.
Schließen Sie die Namensvergiftung und NTLM zurück auf das LAN.
- **Release 2.0.2 Zuverlässiges**: `workflow_dispatch` benötigt einen vorhandenen Tag, tut
Exakter Checkout, lehnt Zweige ab, berechnet den Titel und überprüft, ob ZIP
enthält alle versionierten Dateien. Ein CI-Job wiederholt diesen Vergleich
Bei jedem Push.
- **Suite mit 23** Checks: Einschließlich Brücke und Abwesenheit von
AdGuard DNS Direktverbindungen.

## Installation

```powershell
# Desde una PowerShell de administrador
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Aktives Profil (optional, empfohlen, wenn Ihre Priorität die Privatsphäre ist):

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

Um auf das DoH-Profil von Tor zurückzukommen: `apply-dns-profile.ps1 -Profile tor -Restart`.

## Aktualisierung von 2.0.4 / 2.0.2 / 2.0.3

1. Kopieren Sie `config/.env` (nicht verlieren).
2. Ausschneiden des Installateurs; behält bestehendes `AdGuardHome.yaml` aber `-Force` bei.
3. Füge `DNS_PROFILE=tor` zu deinem `.env` hinzu (oder lass das Profil schreiben). Die
Installer migriert den DNS-Block und protokolliert automatisch die Bridge.
4. Führen Sie `scripts\protect-fortress.ps1` aus, um ACL, Guardian und
Ein Manifest der Integrität.
5. Starten und überprüfen Sie mit der 23-Punkte-Suite.
6. Wenn Sie ein Upgrade von 2.0.2 oder 2.0.3 durchführen
`scripts\harden-network-protocols.ps1` und `scripts\repair-system.ps1`
(Der Installateur kopiert derzeit und verwendet die Härtung).
7. Neustart zur vollständigen NetBIOS / SMBv1 Rerun Suite und Nachfrage
Ausfahrt 0 mit 23 / 23.

## Paketprüfung

Der ZIP wird mit `git archive` generiert und der Workflow vergleicht sich mit
`git ls-tree -r --name-only <tag>`: Wenn eine Datei fehlt oder bleibt, Release
Fehlgeschlagen. Überprüfen Sie Ihre Integrität:

```powershell
Get-FileHash .\fortress-<version>.zip -Algorithm SHA256
Get-Content .\SHA256SUMS
```

## Verpackungsgeschichte

- **2.0.6** - Rücknahme privater Post von DNS Projektanalysator und Suite
Keine funktionalen Änderungen.
- **2.0.5** - Echtzeit-Analysator, SMTP / DPAPI private Mail mit `.eml`
lokale, optionale 5336-Brücke und 23-Kontrolle, angepasst an 5350 stromaufwärts.
- **2.0.4** - vollständige Überprüfung 23 / 23, ACL / Heartbeat, Mannigfaltigkeit, NetBIOS und
strenge Tests Ruhestand. DNS final `127.0.0.1` genehmigt nach
Überprüfen Sie, ob der Router DHCP-DNS ablehnt.
- **2.0.3** - Sicherheitspatch für lokale Protokolle (LLMNR, NetBIOS, WPAD)
und SMBv1 und DoH / Tor Bridge, um dnsproxy DNS-Leck mit
Checks 22 und 23 der Suite.
- **2.0.2** - Release-Handbuch validiert nach Tag, Computed Body, ZIP im Vergleich
mit einem versionierten Baum und geschlossenen Schulden von 2,0.1 (außer zum Clearing von `v2.0.0`),
Repository Permissions erfordern.
- **2.0.1** - das 2.0.0 ZIP war unvollständig (50 von 62 Dateien), weil die
Workflow kopierte Ordner mit einer manuellen Liste. Verwenden Sie jetzt `git archive`.
- **2.0.0** - erste Version mit Failsecure, `AI_MODE` und Docker-Profil.
