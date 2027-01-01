# 🔍 Komplettes technisches Audit - adguardome-tor-dns-Festung

[English](AUDITORIA.en.md) · [Español](AUDITORIA.md) · [Français](AUDITORIA.fr.md) · [Deutsch](AUDITORIA.de.md) · [Português](AUDITORIA.pt.md) · [Italiano](AUDITORIA.it.md) · [Polski](AUDITORIA.pl.md) · [Русский](AUDITORIA.ru.md) · [中文](AUDITORIA.zh.md) · [العربية](AUDITORIA.ar.md) · [Ελληνικά](AUDITORIA.el.md) · [Svenska](AUDITORIA.sv.md)

> **Release-Hinweis v3.0.0 (2027-01-01):** Live-Produktionsaudit + vollständige Integration von **Lokales Fortress XDR v4.5.2** (natives `wevtapi.dll`-Sysmon, funktionsfähiges `<NetworkConnect onmatch="exclude">`, Streaming-JA4 ohne Timeouts, Bereinigung verwaister `llama-server.exe`-Prozesse mit **0 MiB VRAM im Leerlauf**, `Dnscache` im DNS-Bypass, echter Registry-Persistenzfilter und Anti-FP-Graph), Erweiterung von **Snort IDS auf 76 Regeln** validiert mit `snort -T`, Entfernung verbliebener ACEs (`S-1-5-21-...`) in `Grant-Acl` und `Set-FortressPathAcl`, **CodeQL v4 (JS + Python)** sowie **174 automatisierte Tests + 29/29 Live-Prüfungen**.

> **Release-Hinweis v2.3.0 (2026-12-21):** Die Befunde F-01..F-31 der Phasen 3–4k sind im Release 2.3.0 enthalten: Failsafe fail-closed als Standard, Snort-ACL nach Bereichen, globale Mutexe ohne `Users`, IPv6-DoH in nftables und PSSA mit 0 blockierenden Regeln.

> Datum: 30 / 09 / 2026 · Zuletzt überarbeitet: 18 / 12 / 2026 (v2.2.10) · Reviser: Buffy (Codebuff) · Ruhestand: Antigravitation DevOps Team · Status: **100% korrigiert und** überprüfen

## Gesamturteil
Alle kritischen Befunde (C1 bis C7) und Verbesserungen (M1 bis M20) wurden vollständig korrigiert. PowerShell-Skripte haben UTF-8 mit BOM-Codierung und übergeben Syntaxüberwachung mit 0 Fehlern in PowerShell 5.1 und 7. Die Mastervorlage bildet 100% des DNS-Upstream-Datenverkehrs über den SOCKS5-Proxy von Tor. Die Hafenschiedsgerichtsbarkeit 53 arbeitet mit einer strikten weißen Liste. Node.js-Kunden implementieren dedizierte HTTP-Agenten, Signalmanagement und Backoff; Die Dokumentation umfasst Sicherheitsrichtlinien, operative Risiken und formales Changelog.

---

## 🔴 KRITIK (Bruchinstallation oder Sicherheit)

### C1. `install_fortress.ps1` kann nicht ausgeführt werden - ohne BOM, PowerShell 5.1 bricht es - `[CORREGIDO]`
- **implementierte Lösung:**alle PowerShell (`scripts/install_fortress.ps1`, `scripts/watchdog.ps1`, `scripts/test_fortress.ps1`) Skripte wurden konvertiert**UTF-8 mit BOM** (`0xEF, 0xBB, 0xBF`. A `bom-check` Schritt wurde innerhalb von `scripts`s GitHub Actions Job, der automatisch die Anwesenheit des Headers bei jedem Commit bewertet.
- **Verifizierung:** `[System.Management.Automation.Language.Parser]::ParseFile()` läuft erfolgreich unter PowerShell 5.1 und PS 7 ohne Warnungen und Fehler (0 Fehler).

### C2. Die Master-Vorlage verspricht Tor, aber das DNS geht nicht durch Tor - `[CORREGIDO]`
- **Lösung implementiert:** Bei `config/AdGuardHome.template.yaml` wurden alle `upstream_dns`-Direktiven auf ein explizites Proxy-Format aktualisiert:
  ```yaml
  upstream_dns:
    - '[https://dns.digitale-gesellschaft.ch/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.applied-privacy.net/query] socks5://127.0.0.1:9050'
    - '[https://base.dns.mullvad.net/dns-query] socks5://127.0.0.1:9050'
    - '[https://doh.dns.sb/dns-query] socks5://127.0.0.1:9050'
    - '[https://dns.quad9.net/dns-query] socks5://127.0.0.1:9050'
    - '[/onion/]127.0.0.1:5350'
  ```
Reine wörtliche Bilder wurden bei `bootstrap_dns` (`9.9.9.9`, `1.1.1.2`, `149.112.112.112`) gehalten und die Unterscheidung zwischen `http_proxy` (Updates und Listen) und `upstream_dns socks5://` (tatsächlicher DNS-Verkehr) wurde in den Kommentaren von YAML deutlich dokumentiert.

### C3. `docs/WINDOWS_PORT_53_FIX.md` empfiehlt, `ServiceDll` aus SharedAccess zu deaktivieren - unterbricht Windows-Funktionen - `[CORREGIDO]`
- **Lösung implementiert:**Die `ServiceDll = ipnathlp.dll.disabled`-Mutation in `scripts/install_fortress.ps1` wurde vollständig eliminiert. Bei `docs/WINDOWS_PORT_53_FIX.md` wurde der Abschnitt über die destruktive Neutralisierung gestrichen und ein formeller Abschnitt von**Reversibilität und Restaurierung** erstellt, der dokumentiert, wie Werte in der Windows-Registrierung (`%SystemRoot%\System32\ipnathlp.dll`) rückgängig gemacht werden können und warum `IcsDnsEnabled=0` mit Tigerentsorgung die klare und nicht-invasive Methode ist.

### C4. `watchdog.ps1` Tötet jeden Port 53 (außer) AdGuardHome) - `[CORREGIDO]`
- **Lösung implementiert:** In `scripts/watchdog.ps1` (Abschnitt 2.5) wurde eine sichere weiße Liste von Systemprozessen implementiert (`AdGuardHome`, `dnscache`, `dnsched`, `wslhost`, `wslrelay`). Der Watchdog erzwingt nur eine Festnahme (`Stop-Process -Force`), wenn klar ist, dass der Prozess zu `SharedAccess` (ICS) gehört oder mit der `ipnathlp.dll`-Datei verknüpft ist. In jedem anderen Fall wird ein Eintrag in das Protokoll ohne Unterbrechung der Systemprozesse ausgegeben.

### C5. `ai_dns_guard.js` schließt keine HTTP-Verbindungen, wenn die Antwort `end` - `[CORREGIDO]` nicht erreicht
- **Lösung implementiert:** In `scripts/ai_dns_guard.js` wurden sowohl `aghRequest` als auch `askGemini` refactorisiert, um dedizierte `http.Agent` und `https.Agent`-Agenten mit `keepAlive: false` und `maxSockets: 4` zu verwenden. Reader wurden dem `'aborted'`-Ereignis hinzugefügt, die Zwangszerstörung von Sockets mit `req.destroy()` auf allen Fehler- / Timeout-Routen und Clear-Off-Handlern mit `SIGINT` und `SIGTERM` Signage.

### C6. `ai_dns_guard.js` bleibt bei AdGuards flachen Textanmeldeinformationen bei `.env` - `[CORREGIDO]`
- **Lösung implementiert:** Ein Parser von strengeren Umgebungsvariablen, der Kommentarzeilen (`#` und `;`) und Jubel umliegende Matches ignoriert, wurde implementiert. Die besten Sicherheitspraktiken wurden bei `SECURITY.md` dokumentiert und die entsprechende Warnung wurde bei `config/.env.example` hinzugefügt.

### C7. `torrc.template` hat eine Direktive ohne wirkliche Wirkung + gefährliche Werte - `[CORREGIDO]`
- **Lösung implementiert:** In `config/torrc.template` wurde `MaxCircuitDirtiness 600` aktualisiert (Verhinderung massiver Schaltungsabwanderung), `ControlPort 127.0.0.1:9051` wurde aktiviert, das Authentifizierungsverfahren wurde mit `HashedControlPassword` dokumentiert, detaillierte Kommentare für jeden Parameter hinzugefügt und `scripts/watchdog.ps1` (`Invoke-TorNewNym`) Unterstützung wurde hinzugefügt, um Schaltkreise mit einer kontrollierten Form zu drehen, wenn `TOR_CONTROL_PASSWORD` eingerichtet wurde.

---

## 🟡 WICHTIG (Qualität, Zuverlässigkeit, Wartung)

### M1. Die Workflow-CI existiert auf Ihrer Disc, aber NICHT bei GitHub - `[CORREGIDO]`
- **Lösung implementiert:** Der komplette Workflow wurde bei `.github/workflows/main.yml` entworfen und validiert, einschließlich Cross-Validierung von PowerShell (5.1 und 7), BOM-Check, JavaScript-Syntax mit `node --check`, statische Sicherheitsanalyse und Validierung von YAML-Vorlagen.

### M2. Der IQ scannt Geheimnisse nur bei HEAD, nicht historisch - `[CORREGIDO]`
- **Lösung implementiert:** Das offizielle `gitleaks/gitleaks-action@v2` mit `fetch-depth: 0` wurde in den CI-Workflow integriert, um eine Überprüfung der gesamten Historie der Verpflichtungen zur Suche nach Herausforderungen oder Herausforderungen durchzuführen.

### M3. `README.md` verspricht einen 10 / 10-Test, der in einer sauberen Installation fehlgeschlagen ist - `[CORREGIDO]`
- **Lösung implementiert:** `scripts/test_fortress.ps1` wurde aktualisiert, um optionale Node.js-basierte Module (`ai_dns_guard.js` und `decoy_dns.js`) mit gelben Informationspunkten (`AVISO`) zu klassifizieren, die "DIY CRITICAL NUCLEO" anzeigen, wenn die 8 wesentlichen Dienste in Betrieb sind.

### M4. `watchdog.ps1` hat kein Zeitlimit oder fatales Bug-Management - `[CORREGIDO]`
- **implementierte Lösung:** Der Körper von `scripts/watchdog.ps1`Die Hauptschleife wurde in globale `try/catch` Blöcke, um stille Stürze zu vermeiden. Ein kontinuierlicher Registrierungsmechanismus bei `watchdog.heartbeat` und Erkennung von verlorenen Zyklen (> 10 Minuten) wurde während des Starts hinzugefügt.

### M5. `test_fortress.ps1` unterscheidet nicht zwischen "Stop-Service" und "Port von einem anderen besetzt" - `[CORREGIDO]`
- **Lösung implementiert:** Der Port prüft 53, 9050, 5350 und den SharedAccess-Status drucken nun spezifische Diagnosen mit Details zum FIP, dem Namen des Konfliktprozesses und vorgeschlagenen Korrekturmaßnahmen.

### M6. `decoy_dns.js` löst sich immer gegen `127.0.0.1` auf, ohne zu überprüfen, ob AdGuard Home lebt - `[CORREGIDO]`
- **Lösung implementiert:** Die `verifyConnectivity()`-Funktion wurde mit bis zu 5 Wiederholungsversuchen und exponentiellen Retreats (5s bis 30s) in `scripts/decoy_dns.js` integriert, bevor sie mit dem Senden von Sämlingen begann und in den degradierten Modus ohne Sättigung der Protokolle überging, wenn AdGuard Home nicht verfügbar war.

### M7. `decoy_dns.js` variiert Domains nicht ausreichend (sein eigener Fingerabdruck) - `[CORREGIDO]`
- **implementierte Lösung:** Der Generator wurde um eine zweite Gruppe beliebter Web-Domains erweitert (`POPULAR_DOMAINS` Nachrichten, E-Commerce, Streaming und Technologie), Verteilung der Konsultationen zu einem Verhältnis von 70% akademischen und wissenschaftlichen Traffic und 30% allgemeinen Web-Traffic mit dynamischem Jitter (20-55s).

### M8. `build_master_fortress.js` und `generate_config.js` haben Hardcore-Routen nach `C:\AdGuardHome` - `[CORREGIDO]`
- **implementierte Lösung:** Alle Werkzeuge bei `tools/*.js` wurden parametrisiert zur Unterstützung `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'`, Kommandozeilenargumentunterstützung, dynamische Abschnittserkennung nach `user_rules` (Vermeidung starrer Schnitte nach Zeilennummern) und Überprüfung der Existenz von Quelldateien.

### M9. `config/.env.example` verwendet das Format INI (`[TEMPLATE]`), das `ai_dns_guard.js` nicht versteht - `[CORREGIDO]`
- **Lösung implementiert:** `config/.env.example` wurde mit `CLAVE=VALOR`-Standardsyntax homogenisiert und der reguläre Leseausdruck bei `scripts/ai_dns_guard.js` wurde verbessert, um Kommentare auszuschließen und Comks zu schneiden.

### M10. `launchers/*.vbs` zielen auf hardcore `C:\AdGuardHome\` - `[CORREGIDO]`
- **Lösung implementiert:** Die drei VBScript-Dateien (`start_ai_guard.vbs`, `start_decoy.vbs`, `start_watchdog.vbs`) verwenden nun `WScript.ScriptFullName` und `Scripting.FileSystemObject`, um den auszuführenden Pfad des Skripts dynamisch zu berechnen und sowohl im aktuellen Verzeichnis als auch in den Schwesterordnern (`../scripts/`) zu suchen.

### M11. `package.json` verfügt nicht über `engines` oder gut sichtbares `license` oder Installationsskripte - `[CORREGIDO]`
- **Lösung implementiert:** Die Metadaten wurden bei `package.json` aktualisiert, indem `"engines": { "node": ">=18" }`, `test` und `test:health` Skripte, `postinstall` Informationshaken, `repository` Felder, `bugs`, `homepage` und MIT Lizenz hinzugefügt wurden.

### M12. Keine `CONTRIBUTING.md`, `SECURITY.md` und Ausgabevorlagen - `[CORREGIDO]`
- **Lösung implementiert:** `SECURITY.md` (koordinierte Outreach- und Private Report Policy) und `CONTRIBUTING.md` (Coding Standards, UTF-8 BOM Requirements und Commitment Conventions) wurden etabliert.

### M13. Das Wiki lebt als manuelles Submodul, ist aber nicht als Git-Submodul registriert - `[CORREGIDO]`
- **implementierte Lösung:** Das Wiki befindet sich in seinem dedizierten offiziellen Repository von GitHub Wiki.`adguardhome-tor-dns-fortress.wiki.git`) und bleibt synchronisiert und kanonisch vom `README.md`.

### M14. `.gitignore` schließt `wiki/` aus, aber sie verfolgen auch lose Dateien - `[CORREGIDO]`
- **Lösung implementiert:** `.gitignore` dokumentiert mit Präzision den Ausschluss lokaler Kopien des Wikis und verhindert das Austreten von Anmeldeinformationen, Cache-Dateien oder Login.

### M15. Doppelt und ohne eine einzigartige Quelle der Wahrheit - `[CORREGIDO]`
- **implementierte Lösung:** Die Architektur und das formale Modelldiagramm wurden am `docs/ARCHITECTURE.md` und beim offiziellen Wiki und etablierte direkte kanonische Referenzen von `README.md`.

### M16. fehlende Version und Changelog - `[CORREGIDO]`
- **Lösung implementiert:** Die `CHANGELOG.md`-Datei wurde nach der *Keep to Changelog* und *Semantic Version*-Spezifikation erstellt und detailliert alle Änderungen an Version 1.0.0.

### M17. Die README erwähnt nicht die Risiken von GoodbyeDPI - `[CORREGIDO]`
- **Lösung implementiert:**Der**-Abschnitt "⚠️ Known Risks and Operating Limits"** wurde in `README.md` integriert und erläuterte die Auswirkungen des WinDivert-Treibers auf Anti-Hitze-Systeme (Vanguard, BattleEye), die anfängliche Latenz von DNS-Konsultationen durch Tor und die vorbeugende Filterung von TLDs mit hohem Risiko.

### M18. `torrc.template` fehlt `UseBridges 0` explizit + `ClientTransportPlugin` - `[CORREGIDO]`
- **Lösung implementiert:**-Richtlinien und erläuternde Kommentare wurden bei `config/torrc.template` hinzugefügt, wie `obfs4`-Brücken und Connectable Transport für Umgebungen mit staatlicher Zensur des Tor-Netzwerks aktiviert werden können.

### M19. `torrc.template` Kommentare erklären nicht, warum jeder Wert - `[CORREGIDO]`
- **Lösung implementiert:** Jeder Parameter (`NumEntryGuards`, `ConnectionPadding`, `EnforceDistinctSubnets`, `AvoidDiskWrites`, `SafeLogging`) hat jetzt technische Kommentare zu seinem kryptographischen und operativen Zweck.

### M20. Der `test_fortress.ps1` misst keine tatsächliche Latenz durch Tor - `[CORREGIDO]`
- **abgelehnte Lösung:** Es wurde in das `scripts/test_fortress.ps1` ein aktiver Endpunkttest `https://check.torproject.org/api/ip` durch SOCKS5 integriert, wobei in Echtzeit überprüft wurde, ob die Konsultation von einem offiziellen Tor-Ausgabeknoten (`IsTor: true`) besucht wird.


## Anhang - Härtung durch Ausgabe von Windows (2026-11-25)

- **Ziel:** passt natives Härten an Windows Home, Pro, Education und
Enterprise ohne Verdopplung oder Schwächung von DNS / Tor Core.
- **Design:** `scripts/windows-edition.ps1` erkennt tatsächliche Bearbeitung durch Registrierung
und berechnet eine Ebene; `scripts/apply-edition-hardening.ps1` gilt nur
und speichern Sie den ursprünglichen Status, um sie zurückzudrehen.
- **Sicherheitskontrollen:** AppLocker, App Control / WDAC, Creative Guard,
BitLocker, Hyper-V / Sandbox und Application Guard sind von **nur lesen**. Ich weiß nicht
Anwendungen blockieren und Funktionen aktivieren, die Geräte verlassen können
ohne zu starten. Defend ist als Audit-Modus eingerichtet, niemals als Blockade.
- **Reversibilität:**-Firewall, DNS-Kundenregistrierung und Defend-Präferenzen
werden mit `-Undo` wiederhergestellt Der Desinstaller führt es automatisch aus. Die
Status bleibt, wenn eine Reversion fehlschlägt, damit sie erneut getestet werden kann.
- **Lokale Überwachung:** Profile Home, Pro, Education und Enterprise
getestet mit `-DryRun`-Modus bei Windows 11 Pro wurde angewendet und das Profil umgekehrt
Pro und das erzwungene Enterprise-Profil, Überprüfung dieser Firewall, DNS-Registrierung,
Network Protection, Controlled Folder Access und ASR Regeln zurück zu ihren
Originalwert.
- **Grenzwerte:** at Home hat keine nativen Module zur Anwendung. bei Bildung und
Enterprise's ImpLocker / Creative Guard überprüft, dass die
Das System hat diese Eigenschaften. Hardening ersetzt keine Politik
Intune / GPO Corporate.

## Anhang - Revision 2.2.5: DNS Verfügbarkeit und Verifizierung (2026-12-18)

Überprüfung des 18 / 12 / 2026 Vorfalls (Tor No-End zwischen 11: 42 und 11: 52 UTC mit Live-AdGuard Home) und Korrekturen in Version 2.2.5 veröffentlicht.

### H1. Der Failsafe hat "AdGuard lebendig, aber ungelöst" nicht erkannt - `[CORREGIDO]`
- **Ursache:** `scripts/failsafe-dns.ps1` fand nur, dass Port 53 / TCP offen war. Mit der DoH / Tor-Brücke nach unten akzeptierte AdGuard Home die Verbindung, löste jedoch keine Namen. Das Gerät war ohne Internet, ohne den Notfallmodus zu aktivieren.
- **Lösung implementiert:**Failsecure führt eine echte DNS-Konsultation (UDP 53 bis `127.0.0.1`) von bekannten Namen durch. Wenn AdGuard reagiert, aber nicht löst, gehen Sie zum**-Notfallmodus** (öffentliches DNS `1.1.1.1` / `1.0.0.1` und Anti-Escape-Regeln deaktiviert). noch einmal lösen, nur den Festungsmodus wiederherstellen (`127.0.0.1` + Regeln).
- **Verifizierung:** `traza: adguard_53=True adguard_resuelve=True reglas=on servicio=Running` Aktives DNS-Profil `tor` (DoH Bridge 127.0.0.1): 5336.

### H2. Der Watchdog hat Tor nicht zurückgesetzt, wenn der Ausgang mit geöffnetem Port 9050 fehlgeschlagen ist - `[CORREGIDO]`
- **Ursache:** `scripts/watchdog.ps1` setzt den `tor`-Dienst erst zurück, wenn der SOCKS5 9050-Port geschlossen wurde. Ein Falltor mit offenem Port (`Timeout SOCKS5` bei `doh-bridge.log`) blieb unverändert.
- **Lösung implementiert:**, wenn ein End-to-End-Audit die Ausgabe von Tor bei zwei aufeinanderfolgenden Audits erkennt, startet der Wachhund den `tor`-Dienst mit einer Wartezeit von 5 Minuten zwischen den Neustarts neu.
- **Verifizierung:** der Wachhund zeichnet `[PIPELINE HEALTHY] Tor exit + puente + AdGuard + DNS OK` alle 5 Minuten auf; `tor` und `AdGuardHome` als `Running`.

### H3. Unaktualisierte und vielfältige alte Integrität erweiterte Skripte - `[CORREGIDO]`
- **Ursache:** `C:\AdGuardHome` hatte `install_fortress.ps1`, `test_fortress.ps1`, `uninstall_fortress.ps1` und `integrity-check.ps1` in Versionen vor 2.2.5 und das SHA-256 Manifest war 14 / 12. Die `scripts/test_fortress.ps1` Suite gab 26 / 28: Check 16 (binärer Hash) und Check 21 (Script-Hashes) fehlten.
- **Lösung implementiert:**wurde auf die Repository-Version aktualisiert (`.bak-20261218-1345`-Kopien), das Manifest mit `integrity-check.ps1 -Create` (49 Dateien, 2.2.5) wurde regeneriert und `data\adguard-home.sha256` wurde auf das signierte binäre**AdGuard Home v1.0.2** aktualisiert (Hash SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`). Authenticode-Signatur gültig von Adcare Software Limited, `32C54BF90362116E5EFE7219DABD1A5FCA64C7B9` print.
- **Verifizierung:**`integrity-check.ps1 -Verify` → „Korrekte Integrität: 49 unveränderte Dateien" `scripts/test_fortress.ps1` Suite da**28 / 28** bei Windows 11 Pro DNS bei `127.0.0.1`, `example.com`, `www.wikipedia.org` und `www.cloudflare.com` Auflösung, `example.com` HTTPS mit Code 200 und DoH 5336 operative Brücke.

### Nachweis der Version 2.2.5
- Release `v2.2.5` veröffentlicht mit `fortress-v2.2.5.zip`, `SHA256SUMS` und SLSA care.
- `01ba1b2`-Korrektur (Tag `v2.2.5`) und `5ca42c1`-Verifizierungshinweis an `main` CI und CodeQL in grün.
- Final Suite: **28 / 28** auf der tatsächlichen Ausrüstung.

## Anhang - Revision 2.2.6: Snort IDS Überwachung (2026-12-18)

Überprüfung der ODS Snort 2.9.20 Produktion und Korrektur der Überprüfung des Dators, Regeln und Genehmigungen.

### H4. Snorts Überprüfung stimmte nicht mit den Regeln von Rev 3 überein - `[CORREGIDO]`
- **Ursache:**-Service `SnortIDS`, Warnungen und Wachhund arbeiteten (0 `verify_snort.ps1`-Störungen), aber zwei Überprüfungen gaben AVSO: RDP-Regel (`1000040`, Rev 3) alarmiert nur den Verkehr an `$LOCAL_IP:3389` und der Test schickte sie an die Linktür. Die WPAD TCP-Regel (`1000071`, Rev 3) sucht nach `wpad` bei `http_header` und der Test wird `Host: facebook.com` gesendet (`/wpad.dat`-Cover von `1000072` SID). Außerdem blieb `config/local.rules` bei Rev 2 (27 Regeln mit Akzenten), während `extras/snort/local.rules` Rev 3 hatte (32 Regeln mit einer festen Router-IP).
- **abgelehnte Lösung:** `verify_snort.ps1` senden Sie eine Anfrage mit `Host: wpad` (SID) `1000071`, prüft die SID `1000072` und RDP im Vergleich zu `$LOCAL_IP:3389` in `\Device\NPF_Loopback` (SID) `1000040`. `config/local.rules` und `extras/snort/local.rules` sind identisch: 32 Rev 3-Regeln bei ASCII und `$GATEWAY_IP` in `1000050` / `1000051` und Kopien wurden bei `C:\Snort\rules\local.rules` bereitgestellt (vorher Backup, `snort -T` OK mit 32 Regeln und Neustart von `SnortIDS`).

### H5. `C:\Snort\snort-notify.ps1` ohne Erlaubnis für Administratoren und SYSTEM - `[CORREGIDO]`
- **Ursache:**-Datei hatte eine explizite ACL nur für `SERVICIO LOCAL:(RX)`. Der Beobachter arbeitete (laufen als `SERVICIO LOCAL`), aber der `snort-notify.ps1 -Test` manuelle Test scheiterte mit "Rejected Access" und `verify_snort.ps1`s 6-Check gab FAIL.
- **Lösung implementiert:** `icacls C:\Snort\snort-notify.ps1 /reset` erhält geerbte Genehmigungen von `C:\Snort` zurück (RX-Benutzer, LOCAL RX-Service, F-Administratoren, SYSTEM F) Die anderen `C:\Snort`-Dateien hatten bereits korrekte ACL.
- **Verifizierung:** der manuelle Push-Test gibt `OK: Notificacion manual enviada via tor-socks5` zurück.

### Wiederholungshinweis (`threshold.conf`)
- `extras/snort/threshold.append` begrenzt jede SID nach Herkunft zwischen 60 und 300 s. Das zweimalige Ausführen von `verify_snort.ps1` innerhalb dieses Fensters verursacht ungesehene SID AVIDOS (kein IRS-Bug). Nach dem Neustart von `SnortIDS` oder 5 Minuten warten, vollständiges Passieren mit **28 / 28 OK**.

### Nachweis der Version 2.2.6
- `SnortIDS` `Running`, `snort.exe` Prozesse, `alert.ids` wächst, Aufgaben `Snort_Health`, `Snort_LogRotate` und `Snort_Notify_Watcher` Das ist richtig. `integrity-check.ps1 -Verify` OK (49 Dateien), `test_fortress.ps1` **28/28**und `verify_snort.ps1`**28 / 28 OK** (einschließlich Push-Test) `ntfy`.
- Korrekturverpflichtung bei `main` CI und CodeQL in grün.

## Anhang - Revision 2.2.7: Erweitern und Verwalten (2026-12-18)

### H6. Begrenzte und falsche SSDP-positive Abdeckung - `[CORREGIDO]`
- **Ursache:** der IRS hatte nur 32 lokale Regeln (SID `1000001` - `1000081`), ohne Erkennung von SSH / RDP Bruttokraft, langsame Scans, Flood ICMP, Fernzugriffe, unsichere Protokolle, Backdoor-Ports, ICMP-Exfiltration, Benutzer-Agenten und HTTP-Downloads. Die `1000100`-Regel (SSDP / UPnP) markierte auch den legitimen lokalen Multicast für `239.255.255.250:1900`, da `!$HOME_NET` den Multicast-Bereich nicht enthielt.
- **abgelehnte Lösung:**23 neue Regeln (SID) `1000090` – `1000112` Rev 1 bei `config/local.rules` und `extras/snort/local.rules` (insgesamt 56) `event_filter` nach Ursprung bei `extras/snort/threshold.append` und `C:\Snort\etc\threshold.conf` (60 s oder 120 s) und `HOME_NET` erhöht mit `224.0.0.0/4` in `config/snort.conf.template` und `snort.conf` eingesetzt. `snort -T` mit**56 Regeln**.
- **Verifizierung:** tatsächliches Feuer von `1000090` (6 + SYN zu `$LOCAL_IP:22` bei Loopback), `1000101` (SYN zu Port 4444), `1000105` (User-Agent curl) und `1000110` (URI `.exe`) lokale SSDP erzeugt keine `1000100`-Warnungen mehr.

### H7. Ohne einheitliches Managementprogramm - `[AÑADIDO]`
- **abgelehnte Lösung:** `GESTOR_SNORT.cmd` (Pitcher mit UAC) und `snort-manager.ps1` (Konsole, ASCII, Menü und Direktmodus) `-Opcion N` mit `-Lineas`, `-Sid` und `-VerifyArgs` mit 12 Optionen: allgemeinen Status, Warnungen und SID-Zusammenfassung, Regeln und Filter mit SID-Suche, Konfiguration, vollständige Überprüfung, Serviceüberwachung, Rotation, Benachrichtigungen ntfy, Integrität und Suite, vollständiger Bericht `C:\Snort\log` und detaillierte Unterstützung.
- **Verifizierung:**Optionen 1-4, 10-12 direkt und interaktives Menü (12 → 0) mit korrekter Ausgabe; `verify_snort.ps1`**28 / 28 OK**.

### Nachweis der Version 2.2.7
- `snort -T` OK mit **56 Regeln** `SnortIDS` `Running` `alert.ids` wachsender getesteter Managerbericht generiert von `C:\Snort\log\informe-snort-*.txt` `verify_snort.ps1` **28 / 28 OK**.
- Engagieren Sie sich bei `main` CI und CodeQL in grün.

## Anhang - Revision 2.2.8: `test_fortress.ps1` ohne Administrator (2026-12-18)

### H8. Die Suite gab falsche Fehler beim Laufen ohne Privilegien - `[CORREGIDO]`
- **Ursache:**`scripts/test_fortress.ps1` hat nicht überprüft, ob die Sitzung ein Administrator war. Die `C:\AdGuardHome` ACL weigerte sich, `AdGuardHome.exe`, `Get-Acl` und `integrity-check.ps1` zu lesen, und der DoH (SYSTEM) -Brückenprozess war nicht als unerhöhtes PowerShell (z. B. `...\adguard dns\scripts\test_fortress.ps1`) sichtbar. Die Suite gab**21 / 28** falsche Fehler oder Warnungen in den Prüfungen 14 (Failsafes "No Registriert" -Aufgabe), 16 (`Test-Path` mit "Rejected Access" bei `AdGuardHome.exe`), 20 (`Get-Acl` / Recovery mit "Invalid Operation"), 21 ("veränderte Hashes") und 23 ("gestoppte Brücke"). Der Service, die Aufgaben, Bridge und das Manifest waren eigentlich richtig.
- **Lösung implementiert:** Manager Check zuerst (`WindowsPrincipal.IsInRole`) Wenn es nicht hoch ist, wird das Skript in einem erhöhten Fenster mit UAC (`Start-Process -Verb RunAs`, `-NoExit`, `-File $PSCommandPath`) erneut freigegeben und Code 1 zurückgegeben. Wenn das UAC storniert wird, verwenden Sie `COMPROBAR.cmd` oder PowerShell als Administrator. Check 16 verwendet `$env:FORTRESS_DIR` mit `C:\AdGuardHome` standardmäßig und `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`. Keine Änderungen an den anderen Prüfungen und `COMPROBAR.cmd`.
- **Einsatz:** `scripts/test_fortress.ps1` aktualisiert auf `main` (Commit `e3487c3`), kopiert auf `C:\AdGuardHome\test_fortress.ps1` und synchronisiert auf lokale Arbeitskopien. `integrity-check.ps1 -Create` regenerierte `fortress.manifest.json` und `config\baseline` (49 Dateien).
- **Verifizierung:**`test_fortress.ps1`**28 / 28**hoch `integrity-check.ps1 -Verify`**49 unverändert** Dateien `snort -T` und `verify_snort.ps1` unverändert CI und CodeQL grün bei `e3487c3`. Der Pfad ohne Administrator (UAC und hohes Fenster) wurde nicht interaktiv gestartet, um das Öffnen eines UAC bei der Sitzung des Benutzers zu vermeiden. Die Syntax mit 0 Fehlern und hoher Leistung wurde validiert.

### Nachweis der Version 2.2.8
- Status der Ausrüstung nach dem Wechsel: `SnortIDS`, `AdGuardHome`, `tor`, `GoodbyeDPI` und `npcap` `Running` `AdGuardHome_Fortress_Failsafe` `Ready` (letztes Ergebnis 0) und `AdGuardHome_Fortress_DoHBridge` `Running` Task `test_fortress.ps1` **28 / 28** **49 / 49** Integrität CI und CodeQL grün bei `main` (`e3487c3`).

## Abschluss des Audits v2.2.9 (2026-12-18)

- **Fail-closed** Privatsphäre: `scripts/snort-notify.ps1` hat keinen stillen Fallback zu `https-direct` mit Active Tor nur mit `SNORT_NTFY_ALLOW_DIRECT_FALLBACK=1`. 60er Backoff, `--max-time 8`, Drehsocken und gebaut `[WARN]`.
- **Supply Chain**: `scripts/descargar-componentes.ps1` setzt Version und SHA-256 (AdGuard Home v1.0.0, Tor 16.0.4, GoodbyeDPI 0.2.2) und Authenticode gültig von `AdGuardHome.exe`.
- **Secrets**: Nützliche Dateipasswörter mit exklusiver ACL (ohne CLI-Argumente), sofortiger ACL bei `PANEL-CREDENCIALES.txt` und `.env`. Der Schalter `-SkipEnvAcl` existiert als dokumentierte Opt-in-Option von `install_fortress.ps1`, um nur diese ACL auszulassen.
- **Verfügbarkeit**: `failsafe-dns.ps1` verwendet die aktuelle UDP-Sonde (`TimeoutMs=6500`), erneute Versuche und Service-Check / SOCKS 9050 vor dem Notfall.
- **Sorrit und Qualität**: abgestimmte Regeln, gedrehte NSSM-Protokolle, Mutex Watch Dog / `Snort_Health`, CI mit universeller Stückliste, PSSA-Blocker, Links, Version und i18N 21-Familien in 12 Sprachen.

## Abschluss des Audits v2.2.10 (2026-12-18)

- **`asistente-adguard.ps1`**: `PANEL-CREDENCIALES.txt` enthielt `Password:` leer durch Restreferenz auf `$Password`. Zurückziehen mit `$panelSecret`, Speicherfreigabe und Überwachung von `$LASTEXITCODE` nach `icacls` vor dem Schreiben des Passworts.
- **`snort-notify.ps1`**: Die `S-1-5-32-519` SID existiert unter Windows nicht. Die ACL von `.curlcfg` verwendet jetzt `S-1-5-18:F` (SYSTEM), `S-1-5-32-544:F` (Administratoren) und `S-1-5-19:R` (LOCAL SERVICE). Die Datei wird leer und weich erstellt und schreibt URL / Token nur, wenn `icacls` 0 zurückgibt. Wenn Sie vermissen, werden Sie los und Sie bekommen eine Abtreibung.
- **Secrets und ACL**: `instalar-todo.ps1` und `preparar-config-inicial.ps1` überprüfen `$LASTEXITCODE`, bevor sie Geheimnisse schreiben. `Save-NotifyEnv` verwendet das gleiche Muster.
- **Lint**: `tools/check-ps-syntax.ps1` und `tools/check-ps-param-collisions.ps1` schließen `.git`, `node_modules` und `dist` aus. `npm run lint:ps` kommt mit 0 mit `node_modules` vorhanden. PSSA und CI verwenden den gleichen Filter.
- **UX**: `test_fortress.ps1` fügt `-Pause` und automatische Pause in interaktiven Ausführung hinzu.
- **i18n**: `check-i18n.py` verbietet Zusammenfassungen, erfordert Abschnittsparität ≥ 80%, Längenverhältnis / Absätze und aktuelle Version in `README`, `AUDITORIA`, `CHANGELOG` und `RELEASE-NOTES`. 21 / 21 Familien vollständig in 12 Sprachen und Wiki in 12 Sprachen übersetzt.
- **Live-Operation (verifiziert)**: `C:\AdGuardHome\AdGuardHome.exe` es**v1.0.2**(`--version`), SHA-256 `6AB511496F43E7E0F12598F8AF16B2B6356334F4A67F49E90FC849DE198AA028`, firma `Valid` de `Adguard Software Limited` AdGuard Home**v1.0.0** (SHA-256 `538f3863...`) für reduzierbare Releasepin. Der Unterschied ist dokumentiert: auf der Disc ist v1.0.2 signiert Eine neue Installation verwendet verifiziertes v1.0.0.
- **`VER_SNORT.exe`**: Unsigned WinForms (`FileVersion 0.0.0.0`, SHA-256 `5CFD443D2A83D0A350C22A8C32FA273CB6F094C005F2E196D7679EABAE73D102`) von `jpscalero/snort-fortress` v1.1.1.1.. Er zog sich von `C:\Snort` nach seinem Rücken nach oben. `COMPROBAR_SNORT.cmd` und `GESTOR_SNORT.cmd` werden für den gemeinsamen Einsatz verwendet.
- **Network alarmiert**: `1000060` / `1000061` / `1000062` / `1000070`, die in `alert.ids` beobachtet wurden, sind synthetische Sone von `verify_snort.ps1` und mDNS von LAN-Nachbarn (`192.168.0.93/.108/.115` und Link- lokales IPv6 `fe80::...` von anderen Geräten). Der Host hat keinen IPv6 Link-local. `1000105` (User-Agent `curl`) entspricht Tests mit `curl`. Lokale Härtung wird angewendet: `EnableMulticast=0` (LLMNR), `AutoDetect=0` (WPAD), `NetbiosOptions=2` in aktiven Adaptern und `Dnscache\Parameters\EnableMDNS=0`.
- **EOL und Hashes**: `.gitattributes` legt CRLF für `*.ps1`, `*.cmd` und `*.rules` fest Die 9 Dateien, die mit `C:\Snort` geteilt werden, haben identische SHA-256 (`match=True`).

## Anhang — Integrale Audit 2026-12-19 (Arbeitszweig)

Vollständige technische Prüfung auf dem Zweig `auditoria/integral-20261219` (Basis `52cd3ea`, Version 2.2.10 unverändert). Die Änderungen liegen in lokalen Commits und wurden weder auf dem realen Windows-System bereitgestellt noch remote veröffentlicht.

### Bestätigte und behobene Defekte

- **Failsafe standardmäßig fail-closed**: `failsafe-dns.ps1` behält lokales DNS und Anti-Leak-Regeln, wenn AdGuard nicht auflöst; der Notfallmodus mit öffentlichem DNS startet nur mit `-AllowEmergencyFailOpen` oder `FAILSAFE_ALLOW_FAILOPEN=1`, protokolliert die Warnung nach der Zustandsänderung und setzt IPv6-DNS `::1` zurück.
- **Prozessübergreifende Nebenläufigkeit**: gemeinsames `Global\FortressStateLock` in Failsafe, Watchdog, Watchdog-Guard und Health; Mutexe `Global\FortressWatchdog` und `Global\FortressFailsafe`; Änderungen an `AdGuardHome.yaml`, Regeln und Diensten unter demselben Schloss.
- **Warnmeldungen**: `fortress-health.ps1` und `snort-notify.ps1` prüfen den HTTP-2xx-Code, lesen stdout und stderr asynchron, isolieren den SOCKS-Kreis pro Warnung, bereinigen Steuerzeichen und speichern den Rate-Limit-Zustand mit Mutex und atomarem Ersatz.
- **AI DNS Guard und Decoy DNS**: im Modus `aggregate` werden keine Domains im Klartext gesendet oder protokolliert; der Name wird vor dem Blockieren validiert, die Quarantäne nach den Regeln atomar gespeichert; das Fallback-Modell ist `gemini-3.8-flash`; Decoy-Abfragen nutzen eine zufällige Subdomain gegen den Cache und einen gemeinsamen Resolver.
- **Snort**: `setup-snort.ps1` stellt `threshold.conf` bereit und speichert den SHA-256 von `snort.exe`; `instalar-snort-opcional.ps1` endet ohne `SnortIDS`-Dienst nicht mehr erfolgreich; `snort-logrotate.ps1` nutzt den Dienst-Mutex; `revert_snort.ps1` erhält spätere PATH-Einträge; `verify_snort.ps1` prüft HTTP-Regeln gegen einen lokalen Listener ohne Clearnet-Verkehr; die DNS-Leak-Regel schließt das Gateway nicht mehr aus; DoQ-Regel 1000113 ergänzt.
- **Berechtigungen**: `data`, `logs` und `config` sind in `protect-fortress.ps1` und `repair-system.ps1` auf SYSTEM und Administratoren beschränkt.

### Einschränkungen und offene Punkte

- Die ausgeführten Tests sind Unit- und Statiktests (Node, Python und PowerShell-Analyse); dynamische Tests auf DNS, Firewall, Tor, geplanten Aufgaben oder live Snort wurden nicht ausgeführt. Die Prüfung auf dem realen Gerät wartet auf Freigabe und ein Wartungsfenster.
- Snort 2.9 prüft HTTP/3 und ECH nicht; die Apex-Extraktion nutzt eine Liste häufiger Endungen, nicht die vollständige Public Suffix List; die Snort-Netzvariablen sind statisch und werden bei DHCP-IP-Wechsel nicht neu berechnet.
- Direkte Rekursion im Profil `privacy` bietet keine gleichwertige Anonymität wie das Profil `tor`.

## Anhang — Phase 3: forensische Korrektur und Validierung (2026-12-19)

Korrekturen des zweiten Audits auf dem Zweig `auditoria/integral-20261219` (Basis `8419caa`, Version 2.2.10 unverändert). Kein Push, Release oder Deployment; DNS-, Firewall-, Dienst-, Aufgaben- und Snort-Tests nutzen Simulationen mit Mocks und temporären Verzeichnissen.

### Behobene Defekte und Nachweise

- **P0 Failsafe fail-closed**: wendet Regeln und DNS je Profil an und prüft sie (`tor`/`speed`/`censorship`: 7 Basisregeln; `privacy`: 5 Basis- und 4 spezifische Regeln mit deaktivierten globalen Regeln). Erkennt fehlende, deaktivierte oder falsch konfigurierte Regeln (Aktion, Richtung, Protokoll, Port, Adressen oder Programm) und legt sie neu an; prüft IPv4 und IPv6; liefert Erfolg, Teil- oder Fehlerstatus (Exit 0/2/1) mit `FAILSAFE_RESTORE_PARTIAL` und `FAILSAFE_RESTORE_FAILED`; verlangt echte Auflösung nach dem Start von AdGuard und sendet Warnungen außerhalb der Sperre. Behebt außerdem `.env`-Parsing mit CRLF.
- **P0 ACL von repair-system**: setzt `/inheritance:r /grant:r` pro Datei und Verzeichnis ohne Users auf `config`, `data` und `logs` zu übertragen; entfernt explizite ACEs von Users, Authenticated und Everyone; prüft geschützte Vererbung und erlaubte SIDs und beendet mit Code 1 bei Fehlern. `config`, `data` und `logs` gehören nur SYSTEM und Administratoren; Wurzel und `scripts` behalten Leserechte für Users; neue Dateien erben die eingeschränkte ACL.
- **P1 AI DNS Guard**: speichert die Quarantäne erst nach bestätigtem `set_rules` durch AdGuard; Persistenzfehler werden mit `blockDomain` gleich false, Regel-Rollback mit Wiederholung und atomarem Schreiben mit Backup und Rollback unter Windows behandelt. Validiert RFC-Labels, IPs und die Unblock-CLI; nutzt die echte Public Suffix List mit exakten, Wildcard- und Ausnahmeregeln und schwärzt Domains in Logs außer im Modus `full`.
- **P1 Snort und Integrität**: findet den Installer in Repository- und Deployment-Layout; liefert einen Fehler, wenn Setup scheitert, NSSM fehlt oder der Dienst `SnortIDS` fehlt oder nicht startet; verlangt die SHA-256-Sidecar in `verify_snort.ps1`; ergänzt die Aufgabe `Snort_NetRefresh` alle 15 Minuten und nimmt während der Integration den Snort-Mutex und die globale Sperre.
- **P1 Nebenläufigkeit und P2 Schulden**: Mutex mit expliziter DACL (SYSTEM und Administratoren Vollzugriff; LOCAL SERVICE Modify und Synchronize; ohne Users); Watchdog-, Bridge-, Port-53-, Dienst- und `AdGuardHome.yaml`-Änderungen unter Sperre; 300 s GoodbyeDPI-Cooldown; Curl-Quoting verdoppelt einen Backslash; Decoy DNS standardmäßig 90–240 s; echte PSL geladen und Snort-Netzvariablen neu berechnet.

### Sperrabdeckung und verbleibende Grenzen

- **Geschützt durch `Global\FortressStateLock`**: DNS- und Regeländerungen des Failsafe, AdGuard-Start und echte Auflösungsprüfung, Start, Stopp und Neustart von Watchdog-Diensten und -Aufgaben, Port-53-Abgleich, `bind_hosts`-Aktualisierung, Beenden von Duplikaten, Neuanlage der Guard-Aufgabe, watchdog-guard-Schreibvorgänge sowie Änderungen von `snort-health`, `snort-logrotate` und `setup-snort`. Der Warnstatus nutzt seinen eigenen Mutex `Global\FortressAlertState`, Snort nimmt `Global\FortressSnortService` vor der globalen Sperre.
- **Bewusst außerhalb der Sperre**: Warnungen über Tor, ntfy oder Telegram laufen nach Freigabe der Sperre; Gesundheits- und Auditproben sind lesend; Heartbeat und Logrotation brauchen sie nicht; Watchdog-Eindeutigkeit nutzt `Global\FortressWatchdog`; AI DNS Guard und Decoy nehmen die globale Sperre nicht, da sie die AdGuard-API und atomare Dateien nutzen; `snort-notify` nutzt seinen eigenen Mutex `Global\FortressSnortNotify`.
### Anhang Phase 4 — forensische Korrektur nach dem Audit von e8a597b

- **Hoch behoben**: `Snort_NetRefresh` wird in `revert_snort.ps1` entfernt; `setup-snort.ps1` ohne `$PSCommandPath`-Fallback, eingeschränkte ACL auf `C:\Snort`, Sperren vor Lesen/Vergleich, Vergleich von `threshold.conf` und NPF-GUID, SHA-256-Sidecar obligatorisch.
- **Nebenläufigkeit und Geheimnisse**: `.curlcfg` gewährt `LOCAL SERVICE:M`; Mutexe `Global\Fortress*` ohne `BUILTIN\Users`; `fortress-analyzer.ps1` und `apply-dns-profile.ps1` nutzen die globale Sperre; Failsafe endet mit 2 bei Sperrfehler; `alert-state.json` unter Mutex und atomar; `watchdog-guard.ps1` ohne Warten in der Sperre und mit echter DNS-Probe; `snort-logrotate.ps1` gibt den Mutex in `finally` frei.
- **ACL und Integrität**: `repair-system.ps1` beschränkt `AdGuardHome.yaml` und sensible Logs; `protect-fortress.ps1` prüft Vererbung/SIDs und endet bei Fehlern mit 1.
- **AI DNS Guard**: schließt Decoy-Namen `d[0-9a-f]{10}.` von Heuristik und Gemini aus; korrupte Quarantäne wird aus `.bak` wiederhergestellt oder wirft einen Fehler ohne Überschreiben.
- **Sonstiges**: IPv6 `::1/128` und `fe80::/10` in `HOME_NET`; `event_filter` für SIDs 1000020–1000028, 1000030, 1000080 und 1000081; Telegram erfasst den lokalen Kanal.
### Anhang Phase 4b — gezielte forensische Korrektur nach dem Audit von 1dba99e

- **A3 behoben**: `C:\Snort` ist SYSTEM/Administratoren Full im gesamten Baum; `LOCAL SERVICE` erhält nur RX auf `bin`, `etc` und `snort-notify.ps1`, R auf `notify.env` und `alert.ids` sowie Modify nur auf `log\notify` und `state`. Niemals Modify auf `bin\snort.exe` oder auf von SYSTEM ausgeführte `.ps1`. Jeder kritische Unterordner wird mit geschützter Vererbung geprüft.
- **A5 behoben**: `fortress-analyzer.ps1` nutzt seinen eigenen Mutex `Global\FortressAnalyzer` (niemals den des Watchdogs) und danach `Global\FortressStateLock`; `apply-dns-profile.ps1` kopiert das Backup innerhalb von `try...finally`.
- **B4 behoben**: `watchdog-guard.ps1` lässt `-Verify` außerhalb der Sperre, erwirbt aber `Global\FortressStateLock` vor `-Restore` und Neustarts neu und gibt sie in `finally` frei; ist sie belegt, wird die Wiederherstellung übersprungen und protokolliert.
- **B13 behoben**: `isDecoyDomain` verlangt, dass die Eltern-Domain zum echten, mit `decoy_dns.js` geteilten Pool gehört (`DECOY_BASE_DOMAINS`/`isKnownDecoyBase`); ein Präfix `d<10 hex>.` mit fremder Domain ist kein Decoy mehr.
- **B12 behoben**: Die Regeln SID 1000050, 1000051 und 1000081 schließen `127.0.0.1` und `::1` aus; keine IPv6-Loopback-Fehltreffer.
- **Teilweise gehärtet**: `Assert-SnortScriptNotUserWritable` prüft Parent und `ChangePermissions`/`TakeOwnership` und lehnt SIDs außerhalb SYSTEM/Admins ab; `Write-FortressTextAtomic` nutzt transaktionales `.bak-`-Backup; `setup-snort.ps1` bricht ab, wenn `fortress-health.ps1` oder Sperren fehlen; `revert_snort.ps1` beachtet `$env:FORTRESS_DIR`.
- **Tests**: neue Verhaltenstests (A3, A1, A5, B4, B12, B13) laufen in `npm test`. Simulationen mit Administratorbedarf (`health_simulation.ps1`, `acl_simulation.ps1`, echte Snort-ACL) laufen NICHT in `npm test`: dafür `npm run test:admin` in erhöhter Shell nutzen. `npm test` muss in einer normalen, nicht erhöhten Shell bestehen; `npm run test:all` führt beide aus.
- **Grenzen**: die PSL ignoriert interne `*`-Regeln, sucht in O(N) und aktualisiert sich nicht automatisch; Snort 2.9 prüft HTTP/3 und ECH nicht; Validierung statisch und simuliert, nicht real.
- **Verbleibende Grenzen**: Snort 2.9 prüft HTTP/3 und ECH nicht; `Snort_NetRefresh` läuft alle 15 Minuten, daher kann eine DHCP-Änderung bis zu dieses Intervall dauern; das Profil `privacy` bietet keine Tor-Anonymität; dynamische Tests sind Simulationen und echte DNS-, Firewall-, Dienst- und Aufgabenänderungen wurden nicht vorgenommen; die PSL ist ein geladener Schnappschuss und muss aktualisiert werden; ist AdGuard während eines Regel-Rollbacks von AI DNS Guard nicht erreichbar, wird ein Restrisiko protokolliert. Diese Hinweise aktualisieren die früheren Grenzen zu manueller PSL und statischen Netzvariablen.

### Anhang Phase 4c — Korrektur von C1 und C2 aus dem Deployment von 4075f12

- **C1 korrigiert**: `protect-fortress.ps1` erstellt `$grantArgs` mit jeder `icacls`-Berechtigung in Klammern; das Array enthält getrennte SIDs statt eines verketteten Arguments. Bei einem `icacls`-Rückgabewert ungleich 0 wird der Fehler ausgelöst und das Skript endet mit Code 1.
- **C2 korrigiert**: `setup-snort.ps1` vergleicht die aufgelösten Pfade von Quelle und Ziel für `revert_snort.ps1`; sind sie gleich, schreibt es `Write-Verbose` und überspringt die Kopie, statt zu scheitern.
- **Tests**: `npm test` enthält Verhaltenstests für C1 (getrennte Berechtigungen und Fehler bei `icacls` ungleich 0) und C2 (Quelle = Ziel ohne Fehler); die Tests nutzen temporäre Verzeichnisse und ändern den Host nicht.

### Anhang Phase 4d — Selbstkopie von watchdog.ps1 und Weitergabe des Exit-Codes von protect-fortress

- **C1b korrigiert**: `setup-snort.ps1` kopiert `watchdog.ps1` mit `Copy-SnortRevertIfNeeded` und dem neuen Parameter `FileName`; sind Quelle und Ziel gleich, schreibt es `Write-Verbose` und überspringt die Kopie, statt zu scheitern.
- **C3 korrigiert**: `install_fortress.ps1` prüft `$LASTEXITCODE` nach `protect-fortress.ps1`; bei einem Fehler zeigt es den Fehler mit dem Code und endet mit diesem Code, ohne die grüne Meldung auszugeben.
- **Tests**: neues Fixture `tests/fixtures/fase4d_c1b.ps1` (Quelle = Ziel ohne Fehler und Kopie bei unterschiedlichen Pfaden) und zwei neue Tests in `tests/guard.test.js`.

### Anhang Phase 4e — harden-env-acl ohne Modify für den Eigentümer und Weitergabe seines Exit-Codes

- **C1 korrigiert**: `harden-env-acl.ps1` erteilt dem Eigentümer beim `.env` kein `Modify` mehr; es entfernt den vorhandenen ACE des Eigentümers mit `/remove:g` und lässt nur SYSTEM und Administratoren mit Vollzugriff. Prüft `$LASTEXITCODE` nach jedem `icacls` und endet bei einem Fehler mit Code 1.
- **Weitergabe korrigiert**: `install_fortress.ps1` prüft `$LASTEXITCODE` nach `harden-env-acl.ps1`; bei einem Fehler zeigt es den Fehler mit dem Code und endet mit diesem Code, ohne die grüne Meldung auszugeben.
- **Tests**: neues Fixture `tests/fixtures/fase4e_c1.ps1` (temporäre Datei mit dem ACE des aktuellen Benutzers, führt das echte Skript aus und prüft, dass der ACE verschwindet) und zwei neue Tests in `tests/guard.test.js`.

### Anhang Phase 4f — Warnungen von test_fortress sind kein Fehler und Exit-Weitergabe in install_fortress

- **test_fortress.ps1 korrigiert**: trennt die Zähler `$failCount` und `$warnings`; informative Warnungen zählen nicht mehr als Fehler. Das Skript endet mit Code 0, wenn keine echten Fehler vorliegen, auch bei Warnungen, und mit Code 1 nur wenn `$failCount -gt 0`. Fehlgeschlagene oder fehlerhafte Tests erhöhen `$failCount`.
- **install_fortress.ps1 korrigiert**: prüft `$LASTEXITCODE` nach `test_fortress.ps1` in Schritt `[6/6]`; bei Exit 1 zeigt es den Fehler rot an und endet mit Code 1, bei anderen Codes ungleich 0 gibt es den Code weiter, und bei Exit 0 fährt es fort. Es fügt am Ende ein explizites `exit 0` hinzu, damit eine Installation ohne echte Fehler erfolgreich endet.
- **Tests**: zwei neue statische Tests in `tests/guard.test.js` prüfen die Trennung fail/warn und den auf `$failCount` basierenden Exit-Code sowie die `$LASTEXITCODE`-Prüfung und das abschließende `exit 0` von `install_fortress.ps1`.

### Anhang Phase 4g — Assert-SnortScriptNotUserWritable erlaubt RX und lehnt nur write ab

- **C1 korrigiert**: in `fortress-health.ps1` unterscheidet die Blattdatei-Prüfung von `Assert-SnortScriptNotUserWritable` jetzt Lesen und Schreiben; sie lehnt nicht privilegierte SIDs nur ab, wenn sie Schreibbits haben (`Write`, `Delete`, `DeleteSubdirectoriesAndFiles`, `ChangePermissions`, `TakeOwnership` und durch Zusammensetzung `Modify`/`FullControl`). Sie erlaubt `Read`/`ReadAndExecute` und entspricht der Prüfung des übergeordneten Verzeichnisses.
- **Grund**: `C:\AdGuardHome\setup-snort.ps1` (Wurzel) hat `Users:RX` durch das Design von `protect-fortress.ps1`; die frühere Prüfung lehnte es ab und verursachte den Fehler von `setup-snort.ps1` in 6a-redeploy #3.
- **Tests**: neues Fixture `tests/fixtures/fase4g_a1.ps1` (A: RX akzeptiert, B: M abgelehnt, C: ohne Users akzeptiert, mit echtem `icacls` auf temporärer Datei) und zwei neue Tests in `tests/guard.test.js`. Das Fixture `fase4b_a1.ps1` wurde aktualisiert, weil seine `Users:Read`-Assertion auf der Blattdatei das frühere Verhalten (Bug) widerspiegelte; das neue Verhalten prüft RX akzeptiert und M abgelehnt, ergänzt durch `fase4g_a1.ps1`.

### Anhang Phase 4h — harden-env-acl nach privilegierten SIDs und Neustart von Snort_Notify_Watcher

- **C1 korrigiert**: `harden-env-acl.ps1` ersetzt den Block `/remove:g $owner` durch eine Prüfung der erlaubten SIDs (`S-1-5-18`, `S-1-5-32-544`) und das Entfernen nicht privilegierter ACEs mit `/remove:g` pro SID. Grund: in einer erhöhten Shell ist `$owner` `BUILTIN\Administratoren` und `/remove:g` löschte das neu gewährte ACE und ließ das ACE von `jpsca` unverändert.
- **setup-snort.ps1 korrigiert**: nach dem Bereitstellen von `snort-notify.ps1` beendet und startet es `Snort_Notify_Watcher` neu, wenn die Aufgabe läuft. Grund: `MultipleInstances=IgnoreNew` verhinderte, dass ein Redeploy das aktualisierte Skript lädt.
- **Tests**: zwei neue statische Tests in `tests/guard.test.js` prüfen den SID-Block ohne `/remove:g $owner` und den Neustart von `Snort_Notify_Watcher`. Die veraltete Assertion des Tests aus Phase 4e wurde aktualisiert, um das neue Verhalten abzubilden.

### Anhang Phase 4i — snort-notify ohne icacls auf state als LOCAL SERVICE

- **C1 korrigiert**: `snort-notify.ps1` wendet in `Initialize-NotifyQueue` kein `icacls` mehr auf `C:\Snort\state` und `notify-queue.json` an; LOCAL SERVICE hat kein WRITE_DAC auf diesen bestehenden SYSTEM/Administratoren-Pfaden und der Prozess beendete sich beim Start mit Code 1. Die Funktion erstellt nur eine leere `notify-queue.json`, wenn sie fehlt; die ACL von `state` pflegt `Set-FortressSnortAcl` in `setup-snort.ps1`.
- **Start mit Log**: die erste Log-Zeile (`Watcher snort-notify iniciado...`) wird vor `Initialize-NotifyQueue` geschrieben, und der Aufruf steht in `try/catch`, das bei Fehler `Write-NotifyLog 'WARN'` schreibt, ohne den Prozess zu beenden.
- **A2 unverändert**: `icacls` auf der temporären `.curlcfg` bleibt mit `*S-1-5-19:M` erhalten.
- **Tests**: zwei neue statische Tests in `tests/guard.test.js` prüfen, dass `Initialize-NotifyQueue` kein `icacls` anwendet, die `.curlcfg` mit LOCAL SERVICE:M und das Log vor der Queue-Initialisierung.

### Anhang Phase 4j — Audit-P0/P1/P2, einsatzbereiter Snort-Watcher und Dokumentation

- **P0 korrigiert (F-02, F-03, F-04)**: `snort-logrotate.ps1` setzt die eingeschränkte ACL auf `alert.ids` nach jeder Rotation erneut (SYSTEM/Administratoren Full; LOCAL SERVICE nur Lesen); `fortress-health.ps1` nimmt `fortress-health.ps1` in den ACL-Plan und die Prüfung mit LOCAL SERVICE:RX auf; `Save-NotifyQueue` nutzt eine eindeutige temporäre Datei mit GUID, Modify-ACL (`*S-1-5-19:M`, kein FullControl), prüft `$LASTEXITCODE` und ersetzt atomar mit Bereinigung der temporären Datei bei Fehler.
- **P1 korrigiert (F-05, F-06, F-07, F-08, F-10, F-11)**: die CI führt `npm test` aus und entfernt veraltete Snort-Ausschlüsse; PSScriptAnalyzer hat 0 blockierende Regeln (Umbenennung von `$Profile` in `failsafe_simulation.ps1` und begründete Unterdrückung von `PSReviewUnusedParameter` für Parameter in Funktionen und Mocks); `rotate-upstream.ps1` wird mit `Global\FortressStateLock` serialisiert und beendet sich mit Code 2, wenn die Sperre scheitert; `setup-snort.ps1` setzt die ACL vor dem Start von `Snort_Notify_Watcher`, deckt die Zustände Ready und Running mit Prüfung nach 5 s und 30 s ab, fügt einen periodischen Trigger von 5 Minuten hinzu, schreibt `snort.conf`, `local.rules` und `threshold.conf` atomar und prüft `$LASTEXITCODE` in `-RotateTopic` und `integrity-check -Create`; `snort-health.ps1` überwacht Zustand, `LastTaskResult` und `Snort_NetRefresh`; `watchdog.ps1` filtert nach Prozessname, begrenzt Wiederholungen mit Alarm nach dem Limit und leitet die Snort-Pfade aus der Konfiguration ab; `test_fortress.ps1` ergänzt Prüfung 29 für Snort als optionales AVISO; `$LASTEXITCODE` wird in `setup-unbound.ps1`, `protect-fortress.ps1`, `protect-env-secrets.ps1` und `install_fortress.ps1` geprüft.
- **P2 korrigiert (F-12, F-13, F-14, F-15, F-17, F-18)**: die 12 `AUDITORIA`-Dateien dokumentieren, dass `-SkipEnvAcl` existiert; `snort-notify.ps1` ergänzt den Typ der `InnerException` ohne Geheimnisse, gleicht `suppressedBySid` beim Einreihen aus und dokumentiert `SNORT_NTFY_STRICT_TOR`; `decoy_dns.js` zählt `ENOTFOUND`/`ENODATA` nicht als aufeinanderfolgende Fehler; `uninstall_fortress.ps1` entfernt die vier Snort-Aufgaben; `dns-probe.js` und `ai_dns_guard.js` nutzen kryptografischen RNG.
- **Auf 4k verschoben**: F-10 (vollständiges exponentielles Backoff beim Neustart des Watchers, mit Basis 180 s und Limit von 3 Versuchen), F-16 (IPv6 DoH in nftables), F-19, F-20, F-23, F-24, F-25, F-26, F-27 und F-28 (Merge, Version, Push und Release).
- **Tests**: `tests/guard.test.js` erweitert die Suite um statische und Verhaltenstests für F-02..F-18; `npm test` (109 Tests), `lint:ps`, `PSScriptAnalyzer` ohne blockierende Regeln sowie die Prüfer für Konfiguration, Links, Version, i18n und Markdown bestehen.

### Anhang Phase 4k — vollständige Korrektur vor dem Release

- **Blocker (F-29, F-30, F-31)**: `snort-health.ps1` ignoriert `2147946720` (`0x800710E0`) nur wenn `Snort_Notify_Watcher` `Running` ist; `verify_snort.ps1` wird von `install_fortress.ps1` und `setup-snort.ps1` bereitgestellt; `uninstall_fortress.ps1` kommt in `$scriptsToCopy` und verlässt die CI-Ausschlüsse, mit begründetem `install_fortress.ps1`.
- **Wichtig (F-16, F-32, F-34, F-10, F-19)**: nftables blockiert IPv6-DoH auf 443/TCP und UDP; PSSA entfernt den Ausschluss `PSAvoidUsingInvokeExpression`; `rotate-upstream.ps1` warnt, wenn der Zustand nicht schreibbar ist; `watchdog.ps1` nutzt exponentielles Backoff 180/360/720 s mit höchstens 3 Versuchen; Verhaltenstests in `tests/fixtures/fase4k_behavior.ps1`.
- **Docs (F-35, F-33, F-20)**: 109 echte Tests, README mit 56 Regeln und 29/29 sowie Übersetzungskorrekturen in den Versionshinweisen.
- **Verschoben**: F-25, F-26, F-28 und F-36-Reste (und nicht ausgeführte dynamische Validierung).

### Anhang Phase 4l — Sicherheits- und Integritätskorrekturen v2.3.1 (Zweig fix/v2.3.1-fase4l)

- **Sicherheit und Integrität (A-01, A-02, A-04, A-05, A-06, A-07, A-09, A-10, A-11, A-17, A-18, A-19, A-20, A-21, A-22, A-23, A-24)**: `decoy_dns.js` ohne Seiteneffekte beim Import; Snort `-RefreshNetwork` geschlossen und mit `snort.exe -T` validiert; Priorität von `$PSScriptRoot` und Standalone-Modus; `snort-health.ps1` mit ISO-8601-UTC-Daten und JSON-Arrays mit 0/1/mehreren Elementen unter PowerShell 5.1; Rollback von `revert_snort.ps1` ohne inkohärentes Manifest; UDP-5350-Regel; prüfbare ACL-Backups; Geheimnisse ohne Klartext-`.env`-Kopien und mit DPAPI-Roundtrip; sicherer `.env`-Parser; DPAPI fail-closed (Exit 4/5) und Profile tor/speed/censorship/privacy; normalisierte Domänen und exaktes `MALICIOUS`-Urteil; Pflicht-SHA-256 für Unbound; Pfade und Fehler in `instalar-todo.ps1`; obfs4 ohne Steuerzeichen; StateLock in `fortress-doctor.ps1 -Fix`; AdGuard-Home-Manifest aktualisiert nur `AdGuardHome.exe` nach Prüfung von Quelle, SHA-256, Authenticode, Signierer, Version und Kopie, mit Backup und Rollback; nftables mit Nicht-Root-UID, einzelner Transaktion, `nft --check` und `trap EXIT`.
- **Nebenläufigkeit und IPv6 (A-13, A-14, A-15)**: gemeinsamer Mutex mit expliziter DACL, Thread-Eigentümerschaft, kontrolliertem Wiedereintritt und harmloser doppelter Freigabe; IPv6-Erkennung mit Zuständen `Disabled`, `EnabledNoConnectivity`, `Operational`, `Partial` und `Unknown`, Werten `0`, `0x20`, `255`, `-1`, `0xFFFFFFFF`, `null` und Lesefehler; `::1` nur wenn AdGuard lauscht und lokales DNS über IPv6 auflöst.
- **Tests und CI (B-01, D-01/D-02)**: `FORTRESS_DIR`-Fallback in `test_fortress.ps1`; CI-Job `windows` mit PowerShell 5.1, Syntaxprüfung, Parameterkollisionen, PSScriptAnalyzer und Tests; Fixtures `fase4l_*.ps1`; 124 Tests.
- **Validierung und Umfang**: `npm test` (124/124), `npm run test:admin`, `npm run lint:ps` (66 `.ps1`-Dateien mit UTF-8-BOM), JavaScript- und Bash-Syntax, `validate:config`, `check:version`, `check:i18n`, `check:md`, `check:links` und `git diff --check` grün. Änderungen nicht committet im Zweig, Produktionshost nicht berührt, nichts bereitgestellt oder veröffentlicht. Auf v2.3.2 verschoben: vollständiges A-08, B-02, A-25, A-26, Docker/Snort-Migration, Bereinigung von Backups und alten Dateien, massenhafte `catch {}`-Bereinigung, massenhafte Neuübersetzung und allgemeine Refactorings.
