# Changelog

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Alle bemerkenswerten Änderungen an diesem Projekt werden in dieser Datei dokumentiert.

Das Format basiert auf [Keep to Changelog](https://keepachangelog.com/es-ES/1.0.0/) und dieses Projekt hält sich an die [Semantic Version](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 2027-01-01

### Version 3.0.0 — DNS-Festung + Lokales Fortress XDR v4.5.2 + Snort 76 Regeln + Rundumerneuerung

- **Integriertes Lokales Fortress XDR (`fortress-xdr/`, v4.5.2):** vollständiger Quellcode ohne schwere Binärdateien/Modelle in Git: Loopback-API `127.0.0.1:18443` mit 256-Bit-Bearer-Token, 4 ONNX-Engines (`dga_cnn`, `tunnel_lgbm`, `pe_lgbm`, `behavior_iforest`) mit Fail-Closed-SHA-256-Prüfung (`xdr_integrity.py`), 400 Sigma-Regeln, Lazy-YARA (120 s TTL), **nativer `wevtapi.dll`-Sysmon-Leser** ohne PowerShell-Subprozesse (`xdr_sysmon.py`), funktionsfähiges `<NetworkConnect onmatch="exclude">` in `sysmon-fortress.xml`, **Streaming-JA4-Sensor** (`tshark`), **DNS-Bypass-Detektor** (Sysmon 3 vs 22 + `Dnscache` + 60 s Deduplizierung), HVCI-kompatibler **RWX-Memscan**, Anti-FP-**Temporal-Graph**, strikter Registry-Persistenzfilter und **On-Demand-8B-LLM** (`Foundation-Sec-8B` + Advocatus Diaboli) mit `_start_lock`, Bereinigung verwaister `llama-server.exe`-Prozesse und **0 MiB VRAM im Leerlauf**.
- **Erweiterter AI DNS Sentinel (`scripts/ai_dns_*.js`):** neue Module `ai_dns_features.js` (18 Signale: DGA, Phishing/Homoglyphen, Tunneling, Fast-Flux, Beaconing), `ai_dns_baseline.js`, `ai_dns_feedback.js` (respektierte Allowlist), `ai_dns_llm.js` und `ai-fortress-triage.ps1`, mit Brücke zu Fortress XDR `:18443` und strikter Schwärzung außerhalb von `AI_MODE=full`.
- **Snort IDS von 56 auf 76 Regeln erweitert (`config/local.rules`, `extras/snort/local.rules` und `threshold.append`):** 20 neue Regeln (`SID 1000114`–`1000133`) validiert mit `snort.exe -T` für TCP/UDP-`443`- und SNI-DoH-Lecks, überdimensionierte UDP-DNS-Anfragen (Tunneling), TCP-DNS-Bursts, `.onion`-Lecks, moderne C2-Ports (Cobalt Strike/Sliver/IRC), Lateral Movement (WinRM `5985/5986`, WMI/RPC `135`, SMB `445`, Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`) und NTP-Bursts.
- **ACL-Härtung und Netzwerkstabilität:** `Grant-Acl` (`scripts/repair-system.ps1`) und `Set-FortressPathAcl` (`scripts/fortress-health.ps1`) entfernen verbliebene explizite ACEs lokaler Konten (`S-1-5-21-...`) automatisch; Verbesserungen aus Phase 4l, gestufter Watchdog v3.1 und reaktive Rotation in `doh-tor-bridge.js`.
- **CI/CD, CodeQL v4, Dokumentation und Roadmap:** Workflows auf per SHA gepinnte Node-24-Actions + **CodeQL v4 (JavaScript + Python)** aktualisiert, **174 automatisierte Tests** (`140` Guard + `11` KI + `3` Admin + `20` XDR-pytest), komplette 12-sprachige Überarbeitung von `README`, `ARCHITECTURE`, `THREAT-MODEL`, `ROADMAP-5.0.0`, `SNORT_WINDOWS_INTEGRATION`, `AUDITORIA`, `RELEASE-NOTES` und GitHub-Wiki sowie **28 RFC-Issues (`#6`–`#33`)**, **5 Milestones** und `tools/sync-github-project.ps1`.

## [2.3.0] - 2026-12-21

### Version 2.3.0 — Gesamtaudit 3–4k

- **Zusammenfassung**: bündelt die Phasen des Gesamtaudits 3, 4 und 4b–4k (mehr als 12 Commits, von `1dba99e` bis `87e2f21`) auf Basis 2.2.10, mit Fail-closed-Datenschutz, Snort-ACL nach Bereichen, globalen Sperren ohne `Users`, IPv6-DoH in nftables und Dokumentation in 12 Sprachen.
- **Behobene Blocker (F-01..F-31, nach Kategorie)**: Sicherheit und Datenschutz (Fail-closed als Standard, HTTP-2xx-Prüfung, Header-Bereinigung, SOCKS-Isolation); Nebenläufigkeit und Sperren (`Global\FortressStateLock`, Watchdog, Analyzer und Failsafe); Berechtigungen und Deployment (verifizierte strikte ACL, `$LASTEXITCODE`-Prüfung, `verify_snort.ps1` und `uninstall_fortress.ps1` bereitgestellt); Snort (Threshold, Mutex, Regeln und Fehlalarme); und Qualität (CI, PSSA, Anti-Stub-i18n und Validatoren).
- **Verhaltensänderungen**: Failsafe ist standardmäßig fail-closed und der Notfall erfordert `FAILSAFE_ALLOW_FAILOPEN=1`; die ACL von `C:\Snort` wird nach Bereichen mit RX auf Skripte angewendet; globale Mutexe entfernen `Users`; `nftables-fortress.sh` blockiert IPv6-DoH auf 443 TCP/UDP; `install_fortress.ps1` und `setup-snort.ps1` stellen `verify_snort.ps1` und `uninstall_fortress.ps1` bereit; PSScriptAnalyzer bleibt bei 0 blockierenden Regeln.
- **Neue Dateien**: `config/public_suffix_list.dat` (echte PSL für den Wächter) und `verify_snort.ps1` bereitgestellt in `C:\AdGuardHome` und `C:\Snort`.
- **Nach dem Release verschoben**: F-25 (Docker-Digests), F-26 (inhärente Risiken), F-36 (Host-Bereinigung) und 4k-mini-3 (4 kleinere Beobachtungen).

## [2.2.10] - 2026-12-18

### Phasen 4–4j — Vollaudit, einsatzbereiter Snort-Watcher und Dokumentation (2026-12-20)

- **Phase 4 (`1dba99e`)**: forensische Korrektur der Mängel aus Audit `e8a597b`: Failsafe pro Profil, strenge ACL in `repair-system.ps1` und `protect-fortress.ps1`, IPv6 im Failsafe, Snort-`event_filter` und Dokumentation der 7 Basisregeln in 12 Sprachen.
- **Phase 4b (`4075f12`)**: gezielte Korrektur: eigenes Schloss `Global\FortressAnalyzer` getrennt vom Watchdog, `fortress-health.ps1` und Pflichtschlösser in `setup-snort.ps1`, sowie bereichsbasierter Snort-ACL-Plan.
- **Phase 4c (`2cb25ea`)**: `protect-fortress.ps1` baut `icacls`-Argumente mit getrennten Berechtigungen und gibt den Exit-Code weiter; `setup-snort.ps1` vermeidet die Selbstkopie von `revert_snort.ps1`.
- **Phase 4d (`bfaf825`)**: Selbstkopie von `watchdog.ps1` über `Copy-SnortRevertIfNeeded -FileName`; `install_fortress.ps1` gibt den Exit-Code von `protect-fortress.ps1` weiter.
- **Phase 4e (`4302a87`)**: `harden-env-acl.ps1` vergibt kein Modify an den Eigentümer, entfernt dessen ACE und prüft `$LASTEXITCODE`; `install_fortress.ps1` gibt den Exit-Code weiter.
- **Phase 4f (`e445c48`)**: `test_fortress.ps1` trennt Fehler und Warnungen, und sein Exit hängt nur von `$failCount` ab; `install_fortress.ps1` prüft den Exit und endet mit explizitem `exit 0`.
- **Phase 4g (`81e22e5`)**: `Assert-SnortScriptNotUserWritable` erlaubt RX und lehnt nur Schreibrechte nicht privilegierter SIDs ab.
- **Phase 4h (`73c30ac`)**: `harden-env-acl.ps1` entfernt ACEs nach privilegiertem SID und ist elevationsunabhängig; `setup-snort.ps1` startet `Snort_Notify_Watcher` nach dem Bereitstellen des aktualisierten Skripts neu.
- **Phase 4i (`7a3744f`)**: `snort-notify.ps1` wendet `icacls` nicht auf `state` oder die Warteschlange als LOCAL SERVICE an; schreibt die Startzeile vor der Queue-Initialisierung und fängt den Fehler mit `WARN` ab.
- **Phase 4j (dieser Zweig)**: P0/P1/P2-Korrekturen (F-02..F-15, F-17, F-18): `alert.ids`-ACL nach der Rotation, `fortress-health.ps1` in der ACL mit RX, atomare Queue mit Modify, CI mit `npm test`, PSSA ohne blockierende Regeln, Schloss in `rotate-upstream.ps1`, Watcher nach der ACL mit Ready/Running und 5-Minuten-Trigger, Überwachung der Snort-Aufgaben, `$LASTEXITCODE` in ACL und Integrität, `InnerException` ohne Geheimnisse, ausgeglichenes `suppressedBySid`, `decoy_dns.js` ohne `ENOTFOUND`/`ENODATA`, Deinstallation der Snort-Aufgaben und kryptografischer RNG; Dokumentation in 12 Sprachen und 109 Tests. Auf 4k verschoben: F-16, F-19, F-20, F-23..F-28 und vollständiges exponentielles Backoff.
- **Phase 4l (dieser Zweig)**: v2.3.1-Korrekturen (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-13, A-14, A-15, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24, B-01 und D-01/D-02): `decoy_dns` ohne Importeffekte, geschlossenes `-RefreshNetwork` mit `snort.exe -T`, IPv6 mit Zuständen und effektivem `::1`, Mutex mit Eigentümerschaft, ACL-Backups und DPAPI-Secrets fail-closed, selektives AdGuard-Home-Manifest mit Backup und Rollback, atomares nftables mit `nft --check`, Windows-CI und 124 Tests. Auf v2.3.2 verschoben: A-08, B-02, A-25, A-26 und Refactorings.
- **Phase 4k (dieser Zweig)**: F-29/F-30/F-31 (Bereitstellung von `verify_snort.ps1` und `uninstall_fortress.ps1`, Fehlalarm `2147946720` nur bei Watcher Running), F-16 (IPv6-DoH in nftables), F-32 (PSSA ohne `Invoke-Expression`-Ausschluss), F-34 (Warnungen beim Schreiben des Zustands), F-10 (exponentielles Backoff 180/360/720 s), F-19 (Verhaltenstests), F-33/F-35/F-20 (Doku 12 Sprachen, 56 Regeln, 29/29, 109 Tests). Verschoben: F-25, F-26, F-28 und F-36.


### Phase 3 — forensische Korrektur und Validierung (2026-12-19)

- **Failsafe und ACL**: Regeln je Profil und Konfiguration geprüft, IPv4/IPv6-DNS mit Erfolgs-, Teil- und Fehlerstatus, Warnungen außerhalb der Sperre, echte Auflösung nach AdGuard-Start, CRLF-Parsing von `.env` und strenge geprüfte ACLs in `repair-system.ps1` für `config`, `data` und `logs`.
- **AI DNS Guard, Snort und Nebenläufigkeit**: Quarantäne nach `set_rules` mit Rollback und atomarem Schreiben, RFC-Validierung und echte PSL, geschwärzte Logs, Snort-Installation in beiden Layouts mit explizitem Fehler ohne Dienst, Pflicht-SHA-256-Sidecar, `Snort_NetRefresh` alle 15 Minuten, Mutex mit expliziter DACL und GoodbyeDPI-Cooldown.
- **Technische Schulden und Tests**: Curl-Quoting korrigiert, leisere Decoy-DNS (90–240 s Standard), dynamische Snort-Netzvariablen und 59 Node-Tests mit Simulationen für AI Guard, Failsafe, Mutex, ACL und Snort-Layouts in `tests/fixtures`.

### Korrigiert (abgeschlossenes Audit)

- **`scripts/asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` Ich schrieb `Password:` leer, weil Zeile 164 immer noch `$Password` verwendete (ausgenommen von der Migration zu `-InputFile`). Verwenden Sie nun `$panelSecret`, löschen Sie die Variable direkt nach dem Schreiben der Datei in den Speicher und überprüfen Sie `$LASTEXITCODE` nach `icacls` (falls die ACL fehlschlägt, löschen Sie die Datei und brechen Sie ab, bevor Sie das Passwort schreiben).
- **`scripts/snort-notify.ps1`**: Ersetzte nicht vorhandene `S-1-5-32-519` SID durch `S-1-5-32-544:F` (Administratoren) an der ACL der `.curlcfg`-Zeitdatei. Die Datei wird leer erstellt, mit `icacls` und nur URL / Token, wenn `$LASTEXITCODE` 0 ist. Andernfalls wird es gelöscht und `acl-failed` zurückgegeben. `Save-NotifyEnv` überprüft auch ACL vor dem Schreiben von `notify.env`.
- **`scripts/instalar-todo.ps1` und `scripts/preparar-config-inicial.ps1`**: Jeder Anruf bei `icacls` über ephemere Dateien oder `.env` überprüft `$LASTEXITCODE`, bevor er Geheimnisse schreibt.
- **`tools/check-ps-syntax.ps1` und `tools/check-ps-param-collisions.ps1`**: Sie schließen `.git`, `node_modules` und `dist` aus, so dass `npm run lint:ps` 0 mit installierten Abhängigkeiten zurückgibt. Der IQ wendet den gleichen Filter auf Parseus, BOM und PSScriptAnalyzer an.
- **`scripts/test_fortress.ps1`**: neuer `-Pause`-Parameter und automatische Endpause bei interaktiven Ausführung (außerhalb von `COMPROBAR.cmd` / npm), um die 28 / 28-Zusammenfassung zu lesen, bevor das erhöhte Fenster geschlossen wird.
- **`tools/check-i18n.py` Anti-Stub**: Verbot von Zusammenfassungszeichen, Erfordert Sektionsparität `##` (≥ 80%), Länge und tatsächliche Absätze im Vergleich zu Spanisch und prüft, ob `README`, `AUDITORIA`, `CHANGELOG` und `RELEASE-NOTES` mit der aktuellen Version in allen 12 Sprachen beworben wurden.
- **Vollständige Übersetzungen**: Ersetzt 36 Abstracts `de` / `el` / `sv` durch vollständige Übersetzungen der 12 Familien und aktuelle Varianten `fr` / `zh` / `ru` / `pt` / `pl` / `it` / `ar` eingefroren bei 2.2.3 `README.en.md` empfiehlt `INSTALAR-TODO.cmd`; `AUDITORIA*.md` aktualisiert auf v2.2.10.
- **Wiki**: 12 vollständige Sprachen für alle technischen Seiten (ohne 22 Zeilen Zusammenfassung) mit ausgewählter Leiste, Mermaid und gültigen internen Links.
- **Parität und Operation**: `.gitattributes` setzt `*.ps1`, `*.cmd` und `*.rules` bei CRLF und `C:\Snort` SHA-256 Hashes stimmen zu 100% mit dem Rep überein. `VER_SNORT.exe` (Visor WinForms von `jpscalero/snort-fortress` v1.1.0, ohne Unterschrift) wurde nach Backstopping und Dokumentierung aus `C:\Snort` zurückgezogen. Reformierte Mannigfaltigkeit mit `C:\AdGuardHome\AdGuardHome.exe` v1.0.2 (gültiges Zeichen von Adcare Software Limited) und dokumentieren den Unterschied mit einem Installer Pin v1.0.0.

## [2.2.9] - 2026-12-18

### Korrigiert (Sicherheit und Privatsphäre)

- **`scripts/snort-notify.ps1` fehlgeschlagen - geschlossen**: mit Active `ViaTor` macht `https-direct` kein stilles Fallback mehr (tatsächliche IP-Adresse, die an `ntfy` leckt). Direktes Senden erfordert explizites `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1` Wenn Tor fehlschlägt, `[WARN]` mit Code und ausstehenden Ereignissen mit begrenztem Wiederversuch (`--max-time 8`), Socken randomisierte Anmeldeinformationen (`IsolateSOCKSAuth`) und 60 g Abklingzeit werden mit einem ausstehenden Code und Ereignis registriert. `config/.env.example` Dokument `SNORT_NTFY_STRICT_TOR=1`.
- **Kryptographisch verifizierter Installer (`scripts/descargar-componentes.ps1`)**: Berichtete Versionen und SHA-256 (AdGuard Home v1.0.0, Tor Expert Bundy 16.0.4, GoodbyeDPI 0.2.2) und Authenticode-Validierung der `AdGuardHome.exe` (`Adguard Software Limited`)-Firma vor dem Abheben oder Bereitstellen von Abweichungen mit Code 1.
- **Zero Hidden online befiehlt**: `instalar-todo.ps1`, `asistente-adguard.ps1` und `preparar-config-inicial.ps1` erhalten ein ephemeres Dateipasswort mit ACL `SYSTEM` / `Administradores` zerstört am `finally`. `PANEL-CREDENCIALES.txt` und `.env` werden mit eingeschränkter ACL geboren. Es entfernt `-SkipEnvAcl`.
- **Stabilität`scripts/failsafe-dns.ps1`)**: UDP DNS mit `TimeoutMs=6500` (größer als) `upstream_timeout`mehrere Runden mit `ProbeAttempts` / `ProbeDelaySeconds` und extra Service Check und SOCKS 9050 vor dem Öffnen von Anti-Escape-Regeln.
- **Snort vereint**: `1000103` (`dsize:>512`) und `1000110` - `1000112` (`pcre` gebunden an tatsächliche Erweiterung) Regeln `snort-logrotate.ps1` purga login NSSM (konserviert 10) und gebrochen `snort-notify.log` mutex `Global\FortressSnortService` zwischen `watchdog.ps1` und `snort-health.ps1` `setup-snort.ps1` Register `Snort_Health` und `AdminOnly=1` an Npcap `extras/snort/*` sind `scripts/` Wrapper `verify_snort.ps1` und `snort-manager.ps1` ausgerichtet mit `jpscalero/snort-fortress` v1.1.0.
- **CI und PSSA**: Universal BOM UTF-8, `PSAvoidUsingPlainTextForPassword` / `PSAvoidAssignmentToAutomaticVariable` / `PSPossibleIncorrectComparisonWithNull` / `PSReviewUnusedParameter` bei 0, `tools/check-version.py`, `tools/check-links.py` und `tools/check-i18n.py` integriert.
- **Dokumentation**: Reacted Links (`ROADMAP`, `LIMITS`), konsistente Version 2.2.9 und**decken 12**-Sprachen in den 21 Dokumentarfamilien und im Wiki ab.

## [2.2.8] - 2026-12-18

### Berichtigung

- **`scripts/test_fortress.ps1` ohne Administrator erzeugte falsche Fehler (Commit `e3487c3`)**: Beim Ausführen von einer nicht erhöhten PowerShell-Konsole konnte die geschützte ACL von `C:\AdGuardHome` nicht lesen und mit "Rejected Access" und der Suite mit 21 / 28 lesen, selbst wenn das Gerät in Ordnung war (AVSO bei Check 14 "Failsecure Task" ohne erkennbare Aufgaben). ERROR bei Check 16 wie `AdGuardHome.exe` ERROR bei Check 20 bei `Get-Acl` / Recovery FAILED bei Check 21 mit "veränderten Gruben" FAILED bei Check 23 mit "Stoppbrücke"). Nun prüft das Skript, ob es als Administrator läuft (`WindowsPrincipal.IsInRole`) und wenn nicht, reagiert es in ein erhöhtes Fenster mit UAC (`Start-Process -Verb RunAs`, `-NoExit`, um die Ausgabe zu erhalten) und endet mit Code 1. Wenn eine Erhöhung abgebrochen wird, wird `COMPROBAR.cmd` oder PowerShell als Administrator angegeben. Check 16 verwendet `$env:FORTRESS_DIR` (standardmäßig `C:\AdGuardHome`) und `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`, um eine Abtreibung mit Erlaubnis zu vermeiden. Keine Änderungen an anderen Prüfungen und `COMPROBAR.cmd`.

### Überprüfung

- **Echte Ausrüstung (2026-12-18)**: mit hohem Skript, `test_fortress.ps1`**28 / 28**und `integrity-check.ps1 -Verify`**49 unveränderte Dateien** `integrity-check.ps1 -Create` regeneriert `fortress.manifest.json` und `config\baseline` nach dem Einsatz von `C:\AdGuardHome\test_fortress.ps1`. CI und CodeQL grün bei `main` (`e3487c3`).

## [2.2.7] - 2026-12-18

### Zugesetzt

- **23 neue lokale Regeln (`SID 1000090` – `1000112` Rev (1)**): SSH Bruttokraft (`1000090`) und RDP (`1000091`), Common Port Scanning (`1000092`), SYN (`1000093`) und Flood ICMP (`1000094`) gegen die geschützte Maschine, Fernzugriff von außerhalb des LAN (`1000095`); Internet-Ausgaben von Telnet (`1000096`), FTP (`1000097`), SMB (`1000098`), RDP (`1000099`), SSDP / UPnP (`1000100`) und VNC (`1000104`); Backdoor Port / C2 Outgoing (`1000101`) und Innings (`1000102`); hoch (`1000103`); Nutzer `curl` (`1000105`), `wget` (`1000106`), PowerShell (`1000107`), `python-requests` (`1000108`) und `Go-http-client` (`1000109`); Downloads `.exe` (`1000110`), `.ps1` (`1000111`) und `.bat` (`1000112`) von HTTP. Insgesamt:**55 Regeln** in `config/local.rules` und `extras/snort/local.rules`.
- **Snort IDS Manager`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: Konsolenprogramm mit 12 Optionen (Status, Benachrichtigungen, Regeln und Suche nach SID, Konfiguration, Verifizierung, Service, Rotation), ntfy Benachrichtigungen, Integrität, vollständiger Bericht, Aufgaben und detaillierte Hilfe und `-Opcion N` direkt mit `-Lineas`, `-Sid` und `-VerifyArgs`.
- **Anti-Noise Filter für neue** Regeln: `extras/snort/threshold.append` und `C:\Snort\etc\threshold.conf` begrenzen jeden neuen IAD nach Quelle (60 g für `1000090` - `1000095`, 120 g für `1000096` - `1000112`).
- **Multicast lokal bei `HOME_NET`**: `config/snort.conf.template` verwendet `[__HOME_NET__,127.0.0.1/32,224.0.0.0/4]`, so dass das LAN SSDP / UPnP nicht mit `!$HOME_NET` übereinstimmt und nicht die `1000100`-Regel markiert.

### Berichtigung

- **Falsch positive SSDP / UPnP**: Die `1000100`-Regel markierte den lokalen Verkehr zu `239.255.255.250:1900`. durch die Aufnahme von `224.0.0.0/4` in `HOME_NET` die Warnung der legitimen Multicast zu stoppen.

### Überprüfung

- **Snort 2.9.20 in Produktion (2026-12-18)**: `snort -T` OK mit**55 Regeln**; `SnortIDS` `Running` und Gemeldete tatsächliche Erschießung von `1000090` (SSH Bruttotruppe bei Loopback), `1000101` (Port 4444), `1000105` (User-Agent Curl) und `1000110` (Download) `.exe`; lokale SSDP erzeugt keine Warnungen mehr `1000100`; `verify_snort.ps1`**28 / 28 OK** und direkt getesteter Manager (Optionen 1-4, 10-12) und mit interaktivem Menü.

## [2.2.6] - 2026-12-18

### Berichtigung

- **Snort Monitoring mit Rev 3 (`verify_snort.ps1`)** Regeln: Der HTTP-Test sendet eine Anforderung mit `Host: wpad`, um die `1000071` SID (`content:"wpad"; http_header`) zu aktivieren, überprüft die `1000072` SID (`/wpad.dat` bei `http_uri`) und verschiebt den RDP (`1000040`) Test gegen `$LOCAL_IP:3389`, was das eigentliche Ziel der Regel ist. Zuvor wurde RDP gegen das Gateway und WPAD mit `Host: facebook.com` getestet, so dass beide Überprüfungen AVSO gaben, während die Regeln funktionierten.
- **Unified local rules (`config/local.rules`, `extras/snort/local.rules`)**: Beide Kopien haben die gleichen 32 Rev3 Regeln bei ASCII und verwenden `$GATEWAY_IP` in DNS (`1000050` / `1000051`) Fluchtregeln anstelle einer festen IP. `scripts/setup-snort.ps1` und `scripts/instalar-snort-opcional.ps1` installieren das gleiche Set.

### Überprüfung

- **Snort 2.9.20 Produktion (2026-12-18)**: `SnortIDS` Service (`Automatic`, `Running`), `snort.exe` aktiviert, `alert.ids` wächst, `Snort_Health`, `Snort_LogRotate` und `Snort_Notify_Watcher` Aufgaben korrekt, `integrity-check.ps1 -Verify` OK (49 Dateien) und `verify_snort.ps1`**28 / 28 OK**. Die geerbten Genehmigungen von `C:\Snort\snort-notify.ps1` wurden wiederhergestellt (nur `SERVICIO LOCAL` erlaubt und manueller Push-Test blockiert).

## [2.2.5] - 2026-12-18

### Berichtigung

- **Failsafe DNS mit aktueller Auflösungssonde (`scripts/failsafe-dns.ps1`)**: Neben der Überprüfung, ob AdGuard Home Port 53 (TCP) öffnet, führt eine echte DNS-Abfrage (UDP 53 zu `127.0.0.1`) von bekannten Namen durch. Wenn AdGuard reagiert, aber nicht löst (DoH / Tor Bridge), wechseln Sie zum**-Notfallmodus** (öffentliches DNS `1.1.1.1` / `1.0.0.1` und Anti-Lecking-Regeln), um zu vermeiden, dass Geräte ohne das Internet bleiben. Wiederherstellen Sie erneut nur den Festungsmodus (`127.0.0.1` + Regeln). Zuvor verließ ein fall von tor mit adguard am leben das dns ohne antwort und den computer ohne internet ohne notfall aktiviert.
- **Reinitiation von Tor durch fehlgeschlagene Ausgabe (`scripts/watchdog.ps1`)**: Wenn ein End-to-End-Audit die Ausgabe von Tor bei zwei aufeinanderfolgenden Audits erkennt (obwohl der SOCKS5 9050-Port offen bleibt), setzen Sie den `tor`-Dienst mit einer Wartezeit von 5 Minuten zwischen dem Neustart zurück. Einmal wurde es nur dann wieder gestartet, wenn Port 9050 geschlossen wurde.

### Überprüfung

- **Echte Ausrüstung (2026-12-18)**: Die `scripts/test_fortress.ps1` Suite da**28 / 28**. Umgesetzte Skripte, die früheren Versionen (`install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1`, `integrity-check.ps1`) folgten, wurden aktualisiert, das SHA-256 mit `integrity-check.ps1 -Create` (49 Dateien) wurde regeneriert und `data\adguard-home.sha256` wurde auf das signierte binäre AdGuard Home v1.0.2 aktualisiert. DNS, HTTPS, Tor, DoH Bridge und Watchdog im Betrieb getestet.

## [2.2.4] - 2026-12-14

### Zugesetzt

- **Einstufige Installation (`INSTALAR-TODO.cmd`)**: Für Anfänger. Download
AdGuard Home, Tor und GoodbyeDPI von ihren offiziellen Seiten, komplett
Assistent von AdGuard Home per API (ohne Browser), Festung anwenden,
Installieren Sie die Dienste und überprüfen Sie das Ergebnis. Snort ist optional und
Frage am Ende.
- **`scripts/descargar-componentes.ps1`**: AdGuard Home herunterladen und dekomprimieren,
Tor Expert Bundle und GoodbyeDPI. Unpowerful unterstützt `-SoloLista`.
- **`scripts/asistente-adguard.ps1`**: Erstellt den Benutzer und das Passwort des Panels
mit `/control/install/configure` und hält die Anmeldeinformationen bei
`C:\AdGuardHome\PANEL-CREDENCIALES.txt`.
- **`scripts/instalar-todo.ps1`**: Alle 8 Schritte ausführen und schreiben
`instalar-todo.log`.
- **`scripts/instalar-snort-opcional.ps1`**und**`extras\snort\`**: Integration
Snort nur, wenn es bereits installiert ist. Wenn es fehlt, zeigen sie den Guide und sie verpassen nicht.
- **`LEEME-PRIMERO.txt`**: 4 Schritt kurzes Innenpaket.

### Geändert

- Die hervorragenden Übersetzungen von `SECURITY`, `CONTRIBUTING`, `docs/ROADMAP`,
`docs/THREAT-MODEL` und `docs/LINUX` in 10 Sprachen werden in das Repository integriert.

### Sicherheit

- Das Passwort des **Panels wird nicht mehr in die** Installationsprotokolle geschrieben
(`instalar-todo.log`). Es bleibt nur bei `PANEL-CREDENCIALES.txt` und bei
`config\.env`.

## [2.2.3] - 2026-12-14

### Zugesetzt

-  **Native Integration von Snort 2.9.x Win64 IDS unter Windows 11: `config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Ruhestand im passiven IDS-Modus auf den physischen LAN-Adapter über Npcap (`LoopbackSupport=1`, `checksum_mode: none`), koexistierend mit `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) und `tor` (`127.0.0.1:9050`).
  - 27 lokale Regeln (`SID 1000001` – `1000081`) für überwachte Domains, CMI in LAN, Nmap-Scanner (SYN / FIN / XMas / NULL / Payload), SSH (`:22`), RDP (`:3389`), DNS / DoT außerhalb von AdGuard / Tor, lokale Entdeckung (mDNS / LLMNR / NBT-NS) und Angriffe WPAD.
  - `SnortIDS` persistenter Service mit NSSM, Überwachung und Selbstwiederherstellung bei `scripts/watchdog.ps1`, automatische Log-Rotation (`snort-logrotate.ps1`), 1-Klick-Gutschein (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) und saubere Reversion (`revert_snort.ps1`).
  - Infizierte Push-Benachrichtigungen mit DPAPI (`LocalMachine`) und `ntfy`-Thema mit hoher Entropie durch Tor SOCKS5 (`snort-notify.ps1`) mit *-Rate-Limit* (20 s / 60 s von SID und Verlosung oben) und interne IPv4 / IPv6 IQ-Entsorgung.

## [2.2.2] - 2026-12-02

### Zugesetzt

- **Bootstrap AdGuard Home `v1.0.0` verifiziert durch SHA-256 (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: Laden Sie `AdGuardHome.exe` herunter oder aktualisieren Sie es automatisch auf `v1.0.0`, indem Sie seinen offiziellen SHA-256 Hash validieren, sichern / Rollback und überprüfen Sie `--check-config`, ohne `AdGuardHome.yaml`, `.env` und `data/` zu berühren.

### Geändert

- **Docker aktualisiert AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: aktualisiert das `adguard/adguardhome:v0.107.80`-Label auf `adguard/adguardhome:v1.0.0` und lokales `fortress-tor:2.2.2`-Bild.

### Berichtigung

- **False`AVISO` bei `AdGuardHome_Fortress_Failsafe` 14 Check (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: Zeichnen Sie `-AtStartup` mit 3650 Tagen `-RepetitionDuration` auf, führen Sie `AdGuardHome_Fortress_Failsafe` nach der Installation aus, um den ersten Durchlauf als `SYSTEM` zu validieren, und verwalten Sie `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) bei Überprüfung 14, die den Hexadezimalcode anzeigt, wenn eine tatsächliche Fehlfunktion vorliegt.

## [2.2.1] - 2026-12-01

### Berichtigung

-  **Firewall mit Profil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: Behebt den Ausgabeblock `53/UDP+TCP` über `unbound.exe` während das rekursive Profil aktiviert oder überprüft wird `privacy` durch Anpassung der Regeln nach Profil () `AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` und `--unbound-uid` in `nftables`).
- **Anti-DoH Richtlinien und Privatsphäre für Brave ()`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: Expansion `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` und `WebRtcIPHandlingPolicy` Mutig (zu)`HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`).
- **Ausfüllen von Vorlagen AdGuard Home und Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: `hostsfile_enabled` und `handle_ddr` deaktiviert, `statistics.interval` ein `24h` und fügt Anti-Denying (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` und `harden-short-bufsize: yes` in Unbound hinzu.
- **Tor `torrc` wie angegeben`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Vorschlag 236), `MaxCircuitDirtiness 600` (10 min mit `IsolateSOCKSAuth`) und Rückzug aus `CircuitBuildTimeout 10` ignoriert von `LearnCircuitBuildTimeout`.
- **Sentinel AI mit klarem und unter Quarantäne gestelltem TTL (`scripts/ai_dns_guard.js`)**: `data/checked_domains.json` speichert nur `hmac:`-Gruben mit Salz und TTL 24 h (Migration geerbter Dateien) und `blockDomain()` verwaltet versiegelte Quarantäne mit Ablauf (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **External List Auditor (`scripts/audit-filter-lists.ps1`)**: Inspizierte Filter-Caches bei `data/filters`, um `$dnsrewrite`-Injektionen oder unerwartete `@@`-Ausnahmen zu erkennen.
- **Seer CSPRNG (`scripts/decoy_dns.js`)**: Ersetzt `Math.random()` durch `crypto.randomInt` mit Dreiecksverteilung, die an den Jitter angeschlossen ist.
- **Kein Risiko `PATH` Entführungskrug`launchers/*.cmd`, `launchers/*.vbs`)**: Entfernen Sie den unsicheren Fallback `node` bei `PATH` und sucht nur nach absoluten vertrauenswegen (fair geschlossen).
- **Docker-Kipping`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: Zusätze `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, `adguard/adguardhome:v0.107.80` und `fortress-tor:2.2.1`.
- **Dokumentation Kohärenz und Zeilenendungen (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` für LF / CRLF-Deterministen, `SECURITY.md` vollständig auf Spanisch, ehrliche Dokumentation von `privacy` (Root Traffic) `53/UDP` und `Quad9 + Cloudflare` (konfigurierbar durch `DOH_UPSTREAMS`) und Synchronisation von GitHubs Wiki durch Eliminierung der Mutation `ServiceDll`.

### Geändert

-  **Neuer Fahrplan Unified to `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: Ersatz und entfernt alte `docs/ROADMAP*.md` und `docs/ROADMAP-3.0.0*.md`, Stärkung aller Meilensteine und Ausstiegskriterien (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Zugesetzt

- **Erweiterte Privatsphäre von DoH / Tor (`scripts/doh-tor-bridge.js`)** Brücke:
Ruhestand von `User-Agent` Identification Header, hinzugefügt *EDNS0 pflastert*
(RFC 8467 bei 128 Bytes mit `--padding-block`) zu mildern
TLS / HTTP2-Paketgrößenanalyse und regelmäßige Anmeldeinformationen Rotation
SOCKS5 RFC 1929 (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, 10 min).
- * * Obligatorische Authentifizierung in `ControlPort 9051` (`config/torrc.template`),
`scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`
`scripts/watchdog.ps1` * *: `CookieAuthentication 1` standardmäßig und Helfer
`Get-FortressTorAuthCommand` share (Passwort oder hexadezimales Cookie) mit
starke Migration durch `-EnsureControl`.
- * * Public -Bypass LoQ und DoH (`scripts/install_fortress.ps1`),
`scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`
`scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`
`scripts/linux/nftables-fortress.sh` * *: gibt einen klaren Block von
DNS-over-QUIC (`853/UDP`) und Port `443` TCP / UDP direkt zu DoH Auflösung
öffentliche Informationen über Windows Firewall und `nftables`.
- * * DPAPI Figur der Geheimnisse bei `config/.env` (`scripts/protect-env-secrets.ps1`),
`scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js` * *: Figur im Ruhezustand
sensible Schlüssel (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, Alarm-Token und)
`TOR_CONTROL_PASSWORD`) mit `DPAPI:<base64>` (`LocalMachine`), entschlüsselbar zu
Flug mit PowerShell und Node.js.
- **Anruf von Rye AI zu Gemini von Tor (`scripts/ai_dns_guard.js`)**:
`AI_USE_TOR=1` standardmäßig auf `generativelanguage.googleapis.com:443` auf
SOCKS5 `127.0.0.1:9050` im *Fail-closed*-Modus (ohne direktes Leckagen).
- **Verifikation Authenticode in Binärdateien (`scripts/integrity-check.ps1`)**:
Das SHA-256 Manifest überwacht derzeit `AdGuardHome.exe`, `node.exe`,
`unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` und `tor.exe` mit ihren
Status und Unterschrift Fingerabdruck Authenticode.
- * * Supply Chain Security bei GitHub (`.github/workflows/*.yml`),
`tools/check-mermaid.js` * *: alle GitHub Actions gesetzt durch Commit SHA
unveränderlich, SLSA Provenance kryptographische Station in Releases
(`actions/attest-build-provenance`), statische Analyse **CodeQL** für
JavaScript und Auto Diagram Valtifier Mermaid in CI.
- **Suite erweitert auf 28 Checks ()`scripts/test_fortress.ps1`)**: Zusätze
Check 28 (`ControlPort` authentifiziert + `DOQ_853` / `DOH_IPs`-Regeln).

## [2.1.0] - 2026-12-01

### Zugesetzt

- **vollständige zweisprachige Dokumentation**: Spiegel (`*.en.md`) aus
Dokumentation mit `[English](X.en.md) · [Español](X.md)`-Selektor unter Beibehaltung
Spanisch als Hauptsprache.
- **Puente Tor assistiert (`scripts/tor-bridges.ps1`)**: Tor-Block entdeckt
Lesen von `status/bootstrap-phase` von `ControlPort 9051` (idempowerful Migration)
mit `-EnsureControl`) oder persistenter Fehlfunktion (`firstFailureAt`) und
Anwendung von `snowflake` oder `obfs4` nach `tor.exe --verify-config`, Kopien
`.bak-bridges-*` und Reversion mit `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verifiziert: Test
Auflösung und DNSSEC (bit `AD`) bei `5336` / `5350` / `5335` (`UPSTREAM_CANDIDATES`)
`.env` in `privacy` beschränkt auf `5335`. Opt-in (`UPSTREAM_ROTATION=1`),
tägliche Aufgabe `AdGuardHome_Fortress_UpstreamRotate` (04): 00, SYSTEM
strenge YAML-Invarianten, `--check-config` und automatisches Rollback.
- * * opt-in (`scripts/fortress-alerts.ps1`),
`scripts/fortress-health.ps1` * *: `ntfy` (`https://`) oder
`http://127.0.0.1` / `localhost`) und Telegramm (TLS 1.2 +) als die Pipeline fällt,
Tor gebrochenen Stromkreis oder Failsafe geht in den Notfall. Senden Sie einfach Ausrüstung, Ebene,
Code, Set Message und Time UTC (niemals Abfragen) mit Rate-Limit
`ALERT_MIN_INTERVAL`.
- **Linux Anti-Escape Regeln (`scripts/linux/nftables-fortress.sh`)**: Tabelle
Isoliertes `inet fortress` durch Tor Numeric UID (`id -u` oder `--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` und `--status`.
- **Suite erweitert auf 27 Checks ()`scripts/test_fortress.ps1`)**: Zusätze
24-27 Prüfungen (`privacy` ohne Dritte, Opt-in-Benachrichtigungen ohne Anfragen, Ausfahrt / Brücken)
Tor und Rotation ohne Drift.
- * * Präventivkontrollen bei CI (`tools/check-ps-param-collisions.ps1`),
`.github/workflows/main.yml` * *: AST-Erkennung von Parameterkollisionen
`[switch]`, `$scriptsToCopy`, `bash -n` / `shellcheck`
in Linux-Skripten und Versionskonsistenz (`package.json` / `CHANGELOG` / `README`).

### Berichtigung

- Komplette Integration von `2.1.0` auf `2.0.7` Stabilitätspatches
(DoH / HTTP2-Bridge, Ein Sentinel, Decoy, Analysator, Arzt, YAML-Generatoren)
und Docker) mehr `Get-FortressEnvValue` Korrektur in leeren `.env` Schlüsseln,
`$check` Kollision bei `tor-bridges.ps1` und einzelnes Passieren
`rotate-upstream.ps1`.

## [2.0.7] - 2026-12-01

### Berichtigung

- **Multiplexation und Stabilität von HTTP/2 Bridge bei `scripts/doh-tor-bridge.js`**:
Verwendet `ClientHttp2Session`-Sitzungen, die durch Auflösung aktiviert wurden
Concurrent Handshakes (`connectingPromise`), neutralisiert verspätete Ablehnungen bei
Hintergrund nach `withCallerTimeout`, um einen Sturz zu vermeiden
`unhandledRejection` normalisiert Transaktions-ID-DNS in DoH-Antworten
vergießt (RFC 8484), unterstützt die Rohrleitung von TCP, ohne die Steckdose vor einem
`SERVFAIL` individuell und schreibt `doh-bridge-status.json` mit sicherer Rückenlehne
vor Dateiblöcken unter Windows.
- **Netzwerkschutz, Modell und Panel bei `scripts/ai_dns_guard.js`**:
Laden von `.env` vor der Übertragung von `AGH_PORT` (standardmäßig `3000`), verwenden Sie Header
`x-goog-api-key`, gelten immer `heuristicVerdict` auf Fehler oder Timeouts von
Netzwerk zu Gemini (durch Schließen des `'SAFE'`-Bypass), wechseln Sie automatisch zu
Modell (`gemini-2.5-flash-lite` <-> `gemini-3.5-flash-lite`), wenn
API gibt `HTTP 404` zurück, Pause Scannen 31 Minuten an `HTTP 401/403/429` und
Reduziert die Zeitmarken von `querylog`, um falsches C2-Positiv zu vermeiden.
- **Anti-Kaskaden- und Schleifenschutz am `scripts/decoy_dns.js`**: Grenzen
interne Auflösung zu `tries: 1`, hält die Schleife aktiv mit Leistungsschalter
von 5 Minuten als AdGuard / Tor sind langsam, behebt `BASE_DIR` eingesetzt und
schützt die Atomschrift von `decoy-status.json` unter Windows.
- **`.cmd` und `.vbs` (`launchers/*`)** Pitcher: behebt das Überschreiben von
`FORTRESS_DIR` im Repository-Modus normalisiert CRLF-Zeilenenden und vereinheitlicht
Die VBScript-Delegation zum `.cmd` mit portablem `node\node.exe` unter `SYSTEM`.
- * * Freier Cache und falsch positive Autoheilung bei `scripts/watchdog.ps1`,
`scripts/fortress-analyzer.ps1`, `scripts/fortress-health.ps1` und `scripts/failsafe-dns.ps1` * *:
Entfernt bedingungslose `Clear-DnsClientCache` alle 60 / 120 s, wenn es keine
Reparaturen, `5350` mit `.onion` als `5336` Brücke aktiviert
(Verhinderung des falschen Abbaus und Erhaltung von `5336` mit Ausnahme von `-AllowUpstreamFallback`),
Erweitern Sie Timeouts über Tor auf 12 s mit Ausgabeprüfung bei `443`, wenn ein
Node lehnt `80` ab und erwartet effektives Stoppen von `AdGuardHome` vor
schreiben `AdGuardHome.yaml`.
- * * Kohärenz mit ACLs, Wächter und Installateur (`protect-fortress.ps1`),
`watchdog-guard.ps1`, `install_fortress.ps1`, `integrity-check.ps1`
`repair-system.ps1`, `uninstall_fortress.ps1` * *: Aktualisieren Sie das Manifest
wie es bereits existiert, obwohl `-SkipProtection` (Vermeidung von Reversionen von)
), weiterlesen S4U bei `data` / `logs`, erstellt Sperrregeln
direkt `443` für `AdGuardHome.exe`, entfernt doppelte und nur geerbte Aufgaben
startet `unbound` im `privacy`-Profil.
- * * Gefälschte positive Diagnose (`scripts/fortress-doctor.ps1`),
`scripts/fortress-health.ps1` * *: `Get-FortressProcessList` immer zurück
ein Array (bei PowerShell 5.1 wurde ein einzelner Prozess undupiert und `.Count`)
Wert `$null`), und der Arzt analysiert nur die letzten 15 Minuten des Logs
(und vom aktuellen Brückenstart) anstelle von Fehlern des vorherigen Tages.
- * * Laden des neuen Codes (`install_fortress.ps1`),
`protect-fortress.ps1` * *: Stoppen Sie die Brücke vor dem Relaunch
(`-MultipleInstances IgnoreNew` ignoriert Startup), rezitiert Wachhund,
Sentinel- und Lock- und Fix-Wurzelelemente mit leerer ACL.
- **Gemini-Modell standardmäßig**: `gemini-3.5-flash-lite` (mit Rückenlehne)
automatisch auf `gemini-2.5-flash-lite` vor `HTTP 404`.
- **Docker Profile und YAML Generatoren (`docker/*`, `tools/*.js`)**: Zusätze
`healthcheck` am `doh-bridge` Beiwagen vor dem Start von `adguardhome`, Reparaturen
die obere Ebene YAML-Abschnitt-Partitionierung bei `tools/generate_config.js`
und `tools/build_master_fortress.js` (ohne Doppelschlüssel) und verhindert
`tools/apply_*.js` und `tools/update_adguard_settings.js` injizieren Bootstraps oder
öffentlich vor Tor.

## [2.0.6] - 2026-11-30

### Ausgeschieden

- **Private Mail Canal**: `scripts/alert-email.ps1`
SMTP und `.eml` Generation. E-Mail ist eine separate Angelegenheit
DNS-Server Der Analysator hinterlässt die Warnungen bei
`data/analyzer-events.jsonl` und `analyzer.log`.

### Geändert

- **Analysator (`scripts/fortress-analyzer.ps1`)**: Entfernt Parameter
`-NoEmail` und alle Abhängigkeiten des Postkanals. Reparationen, Status
Und die Ereignisse ändern sich nicht.
- **Paket Version**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Zugesetzt

- **Echtzeitanalysator (`scripts/fortress-analyzer.ps1`)**: jeweils
Minuten mit JSON-Status, JSONL-Ereignissen und Drehprotokoll. Kontrolldienste,
DNS UDP / TCP, Tor Socks / DNSPort, Adapter, Anti-Lecking-Regeln, Heartbeat,
CPU, RAM, Disc, IPv6 und AdGuards direkte Verbindungen. Reformdienstleistungen,
DNS, Firewall und Upgrade; Starten Sie AdGuard nach zwei kalten Fehlfunktionen neu.
- **Private Mail (`scripts/alert-email.ps1`)**: SMTP mit TLS und Passwort
DPAPI, lokale `.eml` Nachricht mit privater ACL und kostenloser Git Konfiguration
`config/alert-email.json`. Ohne SMTP / Empfänger wird ein Konto nicht erfunden:
Der Kanal ist bereit und lokale `.eml` verfügbar Lieferung.
- **Dokumentation ()`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: Betrieb,
Status, Reparaturen, SMTP-Konfiguration, Grenzen und Datenschutzmodell.

### Geändert

- **Optionale Brücke 5336**: der Watchdog, `fortress-health.ps1` und
Check 23 nur verlangen, wenn `AdGuardHome.yaml` erklärt, wie
Upstream. Das aktuelle Profil (`127.0.0.1:5350`) erzeugt keinen Bug mehr
Auch die Validierung einer defekten Legacy-Bridge durch AdGuard wird nicht blockiert.
- **Test `AdGuardHome_Fortress_Analyzer`**: Registrierung jede Minute bei S4U,
versteckt mit einer einzigartigen Instanz und einem Fünf-Minuten-Limit. Es wird eliminiert bei
Deinstallieren.
- **Paket Version**: `2.0.5`.

### Berichtigung

- **DNS IPv4 / IPv6 an allen** Schnittstellen: Failsafe, Installateur und
`repair-system.ps1` fix `127.0.0.1` in allen Nicht-Loopback-Adaptern mit
IP, einschließlich WiFi, virtuell und offline. `::1` nur hinzufügen, wenn der Stapel
IPv6 wurde aktiviert; mit `DisabledComponents=255` berühren Sie nicht IPv6 und es gibt
Das ist ein Protokoll. IPv6 `fec0:...` DNS, das bei
Versteckte Schnittstellen.
- **Erweiterter** Test 17: demand IPv4 `127.0.0.1`, IPv6 `::1`, hören Sie zu
AdGuard bei `::1:53` und eine aktuelle Beratung durch IPv6. bleibt eine Suite von
23 Kontrollen.

### Dokumentation

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: Range, Kommandos
Überprüfen, Grenzen und Überarbeitung von DNS nach Schnittstelle.
- Readme und Troubleshooting up to date für Wi-Fi und IPv6.

## [2.0.4] - 2026-11-28

Umfassende Überwachung von Fort unter Windows 11 und Korrektur von Fehlfunktionen
Das verhinderte die 23 / 23.

### Zugesetzt

- **Dokumentierte Überprüfung (`docs/VERIFICACION-2026-11-28.md`)**: Basislinie
20 / 23, Ursachen, Veränderungen, endgültige Beweise 23 / 23 und bekannte Grenzen.
- **DNS klingt robust mit der** Suite: Prüfung 4, 5, 6 und 18
`Test-FortressDnsQuery` mit explizitem Timeout, Port und RCODE statt
`Resolve-DnsName -QuickTimeout` / `nslookup -port`.
- **Konsolidierte Reparatur (`repair-system.ps1`)**: ACL, Inbound-Regeln
3000 / 9050, Aufgaben S4U, Härten, ein aktives DNS und Mannigfaltigkeit.
- **DHCP Diagnose (`test-dhcp-mode.ps1`)**: DHCP mit den Regeln
Vorübergehend deaktiviert und stellen Sie immer `127.0.0.1` wieder her.
- **Härtetest**: Test 1/3 abgelehnte Bindungen außerhalb von Loopback Test 2
`IsTor` Test 14 erfordert einen aktiven Failsafe Test 16 warnt, wenn
Hash fehlt Test 19 warnt, wenn Wachhund / Wächter deaktiviert sind Test
21 benachrichtigen, wenn `integrity-check.ps1` bleibt. Die Suite Reforms Exlt 1 mit
Jede FAILED / WARN `repair-system.ps1` Reformen Exits 1 wenn DNS-Nr.
Das ist es.

### Geändert

- **Watchdog und** Guardian sind beim heutigen Benutzer unter S4U / Höchst registriert und
als SYSTEM, weil AdGuards `permcheck` SYSTEM aus ACL entfernt.
- **`repair-system.ps1`** ändert nur System-DNS mit `-SetSystemDns`
Früher setzte er ihn bei jedem Lauf auf `127.0.0.1`.
-  **Installateur** Kopien `fortress-health.ps1`, `fortress-doctor.ps1`,
`dns-probe.js` und `set-adguard-upstreams.js` und registrieren Sie die Uhr mit
Leistungsbilanz.
- **Test 17** gibt WRNA zurück, wenn DNS automatisch ist: Das ist die Aktivierung.
Endgültig ausstehend, kein Versagen der Festung.

### Berichtigung

- **Heartbeat alt (Test 13)**: `watchdog.heartbeat` ACL und
Active Watch Dog Frisches Herz schlägt um 22-22 Uhr
- * * Zugang verweigert `fortress.manifest.json` und
`edition-hardening.report.json` (Test 21) * *: User Reading ACL und
Regrown Manifest (38 Dateien).
- **NetBIOS ausstehend (Test 22)**: `network-hardening.state.json` mit Schreiben
für Administratoren `harden-network-protocols.ps1` EXIT 0. Erforderlich
Reboot für totale Effektivität.

### Anmerkungen

- Automatisches DNS (DHCP) löst nicht, während die Regeln aktiviert sind
`AdGuard_Block_Outbound_DNS_UDP/TCP` (Programm = Any, RemotePort = 53) Status
Funktional ist `127.0.0.1` und `AdGuardHome_DNS_Failsafe` hält es. Nicht sein
Deaktivieren ohne einen alternativen Plan.
- Der kontrollierte DHCP-Test bestätigte, dass der `192.168.0.1`-Router ablehnt
DNS auch mit einem offenen Firewall-Benutzer genehmigt Status
final `127.0.0.1`.
- **Paket Version**: `2.0.4`.
- Final Suite: **23 / 23**. Veröffentlicht im `main` Zweig von
`github.com/jpscalero/adguardhome-tor-dns-fortress` mit dem
2.0.4. Kein Tag wurde automatisch erstellt oder freigegeben.

## [2.0.3] - 2026-11-26

Sicherheitsschild: schließen Sie die Entdeckung von Namen und SMBv1, die Alleen
Klassen von Vergiftungen und Freigabe von Anmeldeinformationen in lokalen Netzwerken.

### Zugesetzt

- * * Lokale Protokolle laden
(`scripts/harden-network-protocols.ps1`) * *: LLMNR behindert
(`EnableMulticast=0`), TCP / IP NetBIOS für alle Adapter
SMBv1 (`NetbiosOptions=2`), WPAD (`AutoDetect=0` und `DisableWpad=1`)
(Server und Client `mrxsmb10`). Speichern Sie den Originalstatus bei
`network-hardening.state.json` und mit `-Undo` `-DryRun` Probe weiterverkauft
Der Staat, ohne etwas zu berühren.
- **Beginner Installation (`docs/INSTALACION-FACIL.md`)**: Schritt einer Führung
Schritt für diejenigen, die noch nie GitHub, PowerShell und Tor mit Links zu
Download, SmartScreen Warnungen und grundlegende Problemlösung.
- **Doppelklickinstallateur (`INSTALAR.cmd`)**: steht allein auf, bereitet die
Benutzer, der am Assistenten von AdGuard Home erstellt wurde, erzeugt `config\.env`,
Laden Sie Node portable, wenn fehlt, gelten die Konfiguration und starten Sie die
Dienstleistungen. Es umfasst `COMPROBAR.cmd` und `DESINSTALAR.cmd` für die tägliche Pflege.
- **Suite 22 check**: überprüft LLMNR, WPAD NetBIOS und SMBv1.
-  **DoH-Over-Tor Brücke `scripts/doh-tor-bridge.js`)**: DNS hören bei
`127.0.0.1:5336` (UDP / TCP) und senden Sie es an Quad9 von DoH durch
`127.0.0.1:9050`, TLS validieren und das DO-Bit senden.
AdGuard Home öffnet DNS nicht mehr direkt im Internet.
- **Suite Test 23**: die Brücke und ihre Zuhörer überprüft und
AdGuard hat keine direkten Verbindungen unter 53 / 443 / 853.

### Geändert

- **Installateur:** `-SkipNetworkHardening` Modifier Härten
Das Netzwerk wird nach der Privatsphäre des Browsers angewendet. Das DNS-Profil von
Defekt geht an `tor` über und protokolliert `AdGuardHome_Fortress_DoHBridge`-Task
mit Wiederholung alle 5 Minuten. `-SkipUnbound` lässt derzeit nur Unbound aus, nicht die
DNS-Profil.
- **Uninstaller:** verehren Netzwerk Straffung und löschen ihren Status mit
`-RemoveData`.
- **Test Suite**: von 21 bis 23 Checks (22 lokales Netzwerk, 23)
DoH / Tor Bridge und direkte Lecks.
- **Paket Version**: `2.0.3`.

### Berichtigung

- **Fanga DNS von `http_proxy`**: AdGuard Home wendet `http_proxy` nur auf seine
HTTP-Client. `dnsproxy` unterstützt `socks5://` im Upstream nicht, also
DoH ging direkt zu Quad9 / Cloudfrare. Jetzt die `tor`, `speed` und
`censorship` Ziel lokale Brücke `127.0.0.1:5336` Die Brücke ist die einzige
Er spricht mit `127.0.0.1:9050`. Kein direktes Fallback: Wenn die Brücke fällt,
DNS ist geschlossen. DNSSEC bleibt gültig bei Quad9 und `.onion` bei 5350.
- **Bug `Resolve-DnsName -Port`**: PowerShell 5.1 hat diesen Parameter nicht. Die
Unbound (`setup-unbound.ps1`) und Suite Checks jetzt
`nslookup -port=...`, das auch die tatsächliche Antwort vom Server unterscheidet.

### Migrationsangaben

- Der erste Lauf über einen früheren `AdGuardHome.yaml` migriert den Block
DNS: behält Filter, Benutzer und andere Schlüssel, erstellt Backup und gültig mit
`--check-config`. Wenn die Brücke bei 5336 nicht hört, gilt das Profil nicht.
- NetBIOS und SMBv1 erfordern möglicherweise eine Neuinitiierung, um die Änderung abzuschließen.
Die Aktivierung von SMBv1 bricht sehr alte Geräte (Windows XP / 2003 und einige NAS):
Verwenden Sie `harden-network-protocols.ps1 -Undo`, um zurückzukommen.

## [2.0.2] - 2026-11-25

Operating Debt Closing von 2.0.1 und Phase 5 Sprung: die Festung und
Es hängt nicht von einem Drittanbieter-Resolver ab und widersteht besser lokaler Manipulation.

### Zugesetzt

- * * Repetitive Lösung selbst (`config/unbound.conf.template`),
`scripts/setup-unbound.ps1` * *: Unbound hört nur bei `127.0.0.1:5335`,
von der Wurzel, gültiges DNSSEC mit Konfidenzanker RFC 5011 und
Schreibe Log of Queries. Der Installateur überprüft den SHA256 des offiziellen ZIP und
Aufzeichnung von Dienst oder Aufgabe; Mr. `-Undo` hat sich zurückgezogen.
- **DNS-Profile (`scripts/apply-dns-profile.ps1`)**: `privacy` (rekursiv)
), `speed` (DoH) und `censorship` (DoH mit Timeouts
für feindliche Netzwerke. Nur `FORTRESS-UPSTREAM`-Block umschreiben,
Erstellen Sie ein Backup, das mit `--check-config` gültig ist, und verehren Sie, wenn Sie es verpassen. Neu
`DNS_PROFILE` bei `config/.env`.
- **Antihandling Cape (`scripts/protect-fortress.ps1`)**: Solo ACL
Benutzer lesen bei Skripten / Pitcher und exklusiven Zugang zu
SYSTEM / Administratoren `config`, `data` und `logs` automatische Wiederherstellung von
AdGuardHome, tor, GoodbyeDPI und Unbound watchdog mit Wiederholung alle 5 Minuten;
Eingabe-Firewall-Regeln für 3000, 9050, 9051, 5350 und 5335.
- **Watchdog Guardian (`scripts/watchdog-guard.ps1`)**: alle 10 Minuten
Überprüfen Sie Heartbeat, rezitieren Sie die Aufgabe des Wachhundes, wenn er verloren geht, beginnt
Dienste, reaktiviert Anti-Escape-Regeln und stellt veränderte Skripte wieder her.
- **SHA256 (`scripts/integrity-check.ps1`)** Integrität: Sammel- und Basiskopien
aus Scripts und binären `-Create`, `-Verify` und `-Restore`. Die Suite scheitert, wenn ein
Das ist eine Veränderung.
- **Browser Privacy (`scripts/harden-browser-privacy.ps1`)**: Firefox
mit `privacy.resistFingerprinting` (UTC-Zeitzone, Sprache in -US),
Isolierung von Cookies und Deaktivierung von WERTC; Chrome / Edge ohne Cookies von
und mit DoH Expand. Reversibel mit `-Undo`.
- **Suite mit 21** Checks: rekursives Profil, verstärkte Aufgaben, ACL und
Wiederherstellung von Diensten, Integrität und Regeln.
- **CI-Paket**: Job, der `git archive` mit `git ls-files` vergleicht, so dass
ein unvollständiges ZIP wird nie wieder veröffentlicht.

### Geändert

- **Release (`release.yml`)**: `workflow_dispatch` benötigt ein `vX.Y.Z`-Tag
eine bestehende, macht genaue Check-out, lehnt Zweige, berechnet den Titel
`# Fortaleza DNS <tag>` und überprüft die ZIP-Inhalte vor der Veröffentlichung.
- **Installateur:** neue `-Profile`, `-SkipUnbound`-Modifikatoren,
`-SkipProtection` und `-SkipBrowserPrivacy` Der Wachhund ist bei
Ruhestand und der Wächter gehen mit dem Display.
- **Uninstaller:** Revere Protection, Browser Privacy und Unbound und
Streichung neuer Einreiseregeln.
- **Paketversion:** `2.0.2`.

### Berichtigung

- **Release Schulden 2.0.1**: Die manuelle Freigabe kann nicht mehr packen
`main` Zweig oder erbt den Titel aus der vorherigen Version Der Körper erzeugt
von `docs/RELEASE-NOTES.md` mit aktuellem Tag.

### Migrationsangaben

- Nichts wurde veröffentlicht. Das Standardprofil bleibt `speed` und
Ruhestand: `scripts\setup-unbound.ps1 -PackagePath <zip>` und danach
`scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- Das Release `v2.0.0` sollte manuell bei GitHub (`gh release delete v2.0.0`) gelöscht werden.
Repository-Genehmigungen sind erforderlich und werden nicht vom Workflow automatisiert.


- **Credentials Vorbereitung (`scripts/preparar-config-inicial.ps1`)**: Nehmen
der bcrypt-Hash, der den Assistenten von AdGuard Home erstellt und injiziert
Härten Sie die Vorlage, ohne den Benutzer zu bitten, YAML zu bearbeiten oder Hashes zu generieren.
- **Automatische Dienste (`scripts/instalar-servicios.ps1`)**: und
Start AdGuard Home, Tor und, falls verfügbar, GoodbyeDPI. Wenn GoodbyeDPI
Das ist schlecht.
- **Windows Edit Profiles (`scripts/windows-edition.ps1`)**: erkennt
Home, Pro, Pro für Workstations, Pro Education, Education, Enterprise, LTSC,
IoT und Server weisen eine Ebene zu und entscheiden, welche Härtemodule angewendet werden.
- **Härtung durch Emission (`scripts/apply-edition-hardening.ps1`)**: Antrag
Firewall-Registrierung, DNS-Kundenregistrierung und Defender-Audit (ASR / NP / CFA)
in Pro oder mehr Check AppLocker, App Control, Creative Guard,
BitLocker, Hyper-V / Sandbox und Application Guard ohne Aktivierung; erzeugt
`edition-hardening.report.json` und behält den reversiblen Status bei
`edition-hardening.state.json`. Zugeben `-DryRun`, `-Undo` und `-Edition`.
- **Issue Documentation (`docs/EDICIONES-WINDOWS.md`)**: Vollständige Matrix
durch Bearbeitung, Erläuterungen von Ethernet und Sonderfälle (nur IPv6, Portale)
Fesselt, vpn, virtuelle adaptoren.

### Geändert

- **`install_fortress.ps1`**: neue `-EditionProfile` und
`-SkipEditionHardening` Der Installer zeigt das gefundene Profil, kopiert die
Bearbeiten von Skripten und Anwenden von Matching Hardening nach DoH von
Browser.
- **`install_fortress.ps1`**: `-SkipDiagnostics` Modifier für
easy Installer führt Endkontrolle nach dem Start durch
Dienstleistungen statt früher.
- **Probe Suite (`scripts/test_fortress.ps1`)**: zeigt, wie
Windows und Bearbeiten der Härtezusammenfassung ohne Änderung der Prüfungen
vorhanden addiert Check 17, der überprüft, dass der tatsächliche IPv4-DNS
Windows zeigt auf `127.0.0.1` in aktiven physischen Adaptern.
- **Deinstallierer ()`scripts/uninstall_fortress.ps1`)**: Die Verhärtung der
Bearbeiten mit `apply-edition-hardening.ps1 -Undo` vor dem Löschen von Daten.

### Berichtigung

- **Module Fage durch Erzwingen eines Bearbeitungsprofils**: `-Edition Enterprise` bei
Ein Pro-Team aktivierte den Enterprise-Bericht und konnte zu Hause die
Firewall-registrierung, dns-client und der gleiche bericht, weil diese.
Module erklärten `Available = $true` und betrachteten nur die angeforderte Ebene.
Jetzt schneidet die eigentliche Edition immer das angeforderte Profil (`Tier` übertrifft nie)
`DetectedTier`) und jedes Modul überprüft auch die gefundene Ebene, so dass ein
Home Team führt nichts Pro, Pro alles über Bildung und keiner von ihnen
Zwei Enterprise-Bericht. Das erzwungene Profil über der Edition
zeigt als `(forzado, limitado a …)` mit einer sichtbaren Anzeige.
- **Korrupte Akzente und Symbole auf der**-Konsole: Windows PowerShell 5.1
Er schrieb mit der OEM-Codeseite und der angezeigten Suite `T?nel`,
`Resoluci?n` und `???` im Header. Der neue Helfer
`scripts/console-utf8.ps1` fixiert den UTF-8-Ausgang des Prozesses und wird von
alle Skripte, also `COMPROBAR.cmd` und direkte Ausführung jetzt
Akzente und Schild richtig anzeigen, ohne die Konfiguration von
System.
- **Management Check bei `.cmd`**: `fltmc filters` wird verwendet mit
Ort von `net session`, das ist unzuverlässig bei Windows Home.
- **BOM UTF-8 in PowerShell** Skripten: den Header zu den 5
Skripte, die sie nicht hatten und die CI überprüft sie jetzt bei jedem Lauf.
- Firefox **DoH (`harden-browser-doh.ps1`)**: Das `policies.json` wird geschrieben
ohne Stückliste werden eine `.fortress-bak`-Kopie vor dem Wechsel und `-Undo` aufbewahrt
Diese Kopie wiederherstellen oder nur `DNSOverHTTPS` entfernen, ohne andere Richtlinien zu löschen.
- **Services (`instalar-servicios.ps1`)**: AdGuard Home installiert von seinem
eigener Ordner und Skript nicht mehr ausfällt, wenn Tor, AdGuard oder GoodbyeDPI
und kann mit Sicherheit wiederholt werden.
- **Dokumentation**: Readme Modell Output reflektieren 16
tatsächliche Überprüfungen, die Beschreibung der Resolver stimmt mit
Vorlage und Hinweis des Lockvogels werden als `AVISO` und nicht als `FAILED` dokumentiert.

## [2.0.1] - 2026-11-24

### Berichtigung

- **Unvollständiges Releasepaket**: Der Workflow kopiert Ordner mit einem
manuelle Liste und ZIP 2.0.0 kamen ohne `docker/` und `.github/` heraus
(50 Einträge von 62). Jetzt verwenden wir `git archive`, das genau die Gruben
versierte Dateien und kann nichts vergessen werden.

## [2.0.0] - 2026-11-24

Konsolidierung der Produktion und verbesserte Produktion und Produktionskorrekturen
Privatsphäre noch ausstehen. Nichts wird gestrichen: Das ganze 1.0.0 Ding funktioniert immer noch.

### Zugesetzt

- **Failsecure Network (`scripts/failsafe-dns.ps1`)**: Alle zwei Minuten überprüfen
mit TCP-Sonde an Port 53. `127.0.0.1` und Anti-Escape-Regeln wiederherstellen
AdGuard reagierte und wechselte sonst in den Notfall (öffentliches DNS und Off-Regeln).
Treten Sie niemals auf ein fremdes DNS zur Festung und unterstützen Sie `-DryRun`, `-Trace` und `-Restore`.
- **Ruhestand von Geheimnissen (`scripts/harden-env-acl.ps1`)**: Entfernen der Erbschaft
von `config/.env` lassen Sie nur SYSTEM, Administratoren und den Eigentümer und speichern
Die ursprüngliche ACL mit `-Restore`.
- **Node portable verified (`scripts/bootstrap-node-portable.ps1`)**: Download
der offizielle ZIP, prüft SHA256 im Vergleich zu `SHASUMS256.txt` und lässt es bei
`<fortress>\node` ohne das Register zu berühren (verhindert den Fehler 1603 von MSI).
- **Robuster Pitcher**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`
`ocultar_guardia.vbs` und `ocultar_decoy.vbs` lösen Routen und `node.exe`
tragbar, auch wenn der Wachhund sie als SYSTEM betreibt.
- **DoH des deaktivierten Browsers (`scripts/harden-browser-doh.ps1`)**: Politik
von Chrome, Edge und Firefox, so dass AdGuard Home mit `-Undo` nicht springen.
- **`AI_MODE` bei** Absender: `off`, `local` (Olama) `aggregate` (Hash mit)
Salz standardmäßig) und `full`. Bei `aggregate` kommt die Domain nie aus dem Team.
- **Erweitern Anti-Leckage-Regeln**: 853/TCP (DoT) und 5353/UDP
(mDNS) sowie 53 / UDP und 53 / TCP.
- **Suite mit 16** Checks: `.env` ACL, Regeln 853 / mDNS, Frische von
Heartbeat, Failsecure Task, DoH Richtlinien und binäre Integrität.
- **Deinstallierer ()`scripts/uninstall_fortress.ps1`)**: Undo Hausaufgaben, Regeln,
DNS, Richtlinien und ACL mit `-DryRun` und `-RemoveData` optional.
- **Unitary ohne Netzwerktests (`tests/*.test.js`)**: Entropie, Spitze, Leuchtfeuer,
lokale Handschrift und Heuristik mit `node --test`.
- **CI real**: PowerShell Workflow (Syntax + PSScriptAnalyzer), Node
(Syntax + Tests), Konfigurationsinvarianten, gitleaks, Actionlint und
Markdownlint. Automatisches Release per Tag mit `SHA256SUMS`.
- **Meldebögen**: Bug- und Upgrade-Probleme, PR-Vorlage, `CODEOWNERS`,
`dependabot.yml`, Dritte `NOTICE` und `docs/LIMITS.md`.
- **Profil Docker / Linux** in `docker/` (AdGuard Home + Tor) und `docs/LINUX.md`.

### Geändert

- **Watchdog ohne** Relaunch Loops: prüft Anmeldeinformationen und `AI_MODE`
Bevor Sie den Sentinel starten, erkennen Sie den fliegenden Krug und wenden Sie einen
5 Minuten Abkühlung. Beseitigen Sie Leckagen aus `wscript`-Prozessen, die bei
Produktion (188 Prozesse).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, Kopien
von neuen Skripten, Registrierung von Failsecure und ACL von `.env` zu
Ende der Installation.
- **`torrc.template`**: `IsolateSOCKSAuth` bei `SocksPort` und `ClientUseIPv6 0`
um stille Schaltkreis-Timeouts zu vermeiden.
- **Suite**: 10 bis 16 Checks und aktuelle Header.

### Berichtigung

- **Geheimlesefloh**: Die von `config/.env` geerbte ACL enthielt eine
Applikationscontainer SID (`S-1-15-3-...`) und erlaubt, den
Zwillinge und das Passwort des Panels für gepackte Anwendungen.
- **Sentinel ohne** Anmeldeinformationen: nicht mehr in eine Endlosschleife verbannt benachrichtigen
Und warten Sie fünf Minuten.
- **`AI_MODE=aggregate` ohne**-Code: fällt auf lokale Heuristiken statt
Fehlgeschlagen.

## [1.0.0] - 2026-09-30

### Zugesetzt
- **Tunnel Tor SOCKS5 von Upstream (`AdGuardHome.template.yaml`)**: Strenge Weiterleitung aller DNS-Upstream-Anforderungen an Tors lokalen SOCKS5-Proxy (`[https://...] socks5://127.0.0.1:9050`), um sicherzustellen, dass DoH die tatsächliche IP-Adresse niemals beachtet.
- **Erweiterte Diagnose-Suite auf 10 Tests ()`scripts/test_fortress.ps1`)**: Automatisierte Portüberwachung 53 UDP, Proxy SOCKS5 Tor (9050), Tor native DNS (5350), lokale Auflösung, `.onion` virtuelles IP-Mapping, dGA / Telemetrieblock, GoodbyeDPI Treiber, Ein Sentinel, Lockvogelgenerator und SharedAccess-Status.
- **Heartbeat und Resilienz bei Watchdog (`scripts/watchdog.ps1`)**: Zentrale Schleife, die vor nicht kontrollierten Ausnahmen mit der `watchdog.heartbeat`-Datei geschützt ist, um verlorene Zyklen und Tor-Schaltkreis-Rotationsunterstützung zu überwachen (`SIGNAL NEWNYM` am Port 9051 über `TOR_CONTROL_PASSWORD`).
- **Initial Verification und Joint Seat Pool (`scripts/decoy_dns.js`)**: Erste Überwachung der `127.0.0.1`-Konnektivität mit exponentieller Backoff- und Traffic-Diversifizierung mit einem gemischten Pool (70% akademischer / 30% beliebter Web-Traffic), um die Fingerabdrücke zu mildern.
- **Repository Policies**: Addendum `SECURITY.md` mit einem verantwortlichen Offenlegungsverfahren und `CONTRIBUTING.md` mit UTF-8 Kodierungsstandards mit BOM und TypeScript / JavaScript stdlib.
- **Reversibilität Dokumentation**: Neuer `docs/WINDOWS_PORT_53_FIX.md`-Abschnitt, der die Schritte zum Wiederherstellen der ursprünglichen Windows-Konfiguration und des `SharedAccess`-Dienstes beschreibt.

### Geändert
- **Tragbarer Parameter`tools/*.js` und `launchers/*.vbs`)**: Ersatz von `C:\AdGuardHome` Hardcoded Roads von `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` Dynamic Roads Resolution von `FileSystemObject` Bei allen VBScript Silent Pitchern.
- **Toroptimierung (`config/torrc.template`)**: `MaxCircuitDirtiness 1800`-Einstellung (30 Minuten, um übermäßige Schaltkreisabwanderung zu vermeiden), `ControlPort 127.0.0.1:9051`-Aktivierung, `HashedControlPassword`-Verschlüsselungsanweisungen, Anti-Zensur (`UseBridges`) und Dokumentation aller Direktiven.
- **Package Methodates (`package.json`)**: Definition von `"engines": { "node": ">=18" }`, Check-Scripts, Informationshinweis bei `postinstall`, Links zu Repository, Bugs und Autopage.
- **Secure Port Arbitration 53 (`scripts/watchdog.ps1`)**: Weiße Liste der autorisierten Prozesse (`dnscache`, `svchost`, `wslhost`, `wslrelay` und `AdGuardHome`), um versehentliche Beendigungen wesentlicher Betriebssystemdienste zu vermeiden.
- **Gestohlener HTTP-Client`scripts/ai_dns_guard.js`)**: dedizierte HTTP / HTTPS-Agenten ()`keepAlive: false`, `maxSockets: 4`), erzwungene Zerstörung von Steckdosen mit Verbindung oder Timeouts Fehlgeburten und Erfassung von `SIGINT` / `SIGTERM` Beschilderung für gekippte Abschaltung.

### Berichtigung
- **UTF-8 Codifizierung mit Stücklisten in PowerShell** Skripten: Konvertieren von `install_fortress.ps1`, `watchdog.ps1` und `test_fortress.ps1` in UTF-8 mit dem Format BOM (`0xEF, 0xBB, 0xBF`), um den blockierenden synthetischen Fehler bei Windows PowerShell 5.1 zu lösen.
- **Eliminierung der zerstörenden Mutation von `ServiceDll`**: Die Modifikation von `ServiceDll = ipnathlp.dll.disabled` an den Installateur wurde durch die Annahme einer klaren `IcsDnsEnabled=0`-basierten Lösung und die Entsorgung von ungradierten Tigern eliminiert.
- **Verarbeitung von `.env`**: Verbesserter Parser von regulären Ausdrücken von Umgebungsvariablen, um Kommentare und klare Anführungszeichen in Werten wegzulassen.
