# Roadmap Master: DNS 2.2.4 → 5.0.0

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Leitprinzip:** Keine Version wird nach Datum oder von Kosmetik veröffentlicht Jeder Meilenstein rückt nur als **alle** seine Ausgabekriterien automatisiert CI und tatsächliche Suite (`scripts/test_fortress.ps1`) überprüfen, ohne die Stabilität zu opfern oder falsche Garantien bei [docs/LIMITS.md](LIMITS.de.md) zu versprechen.

## Aktueller Stand (`2.2.4` Produktionsbasis)

Der aktuelle Kern löst derzeit das DNS-Flugzeug mit verifizierten Garantien auf:

-  **gepanzertes DNS () `tor` / `speed` / `censorship` / `privacy`)**: AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, `querylog` 1 Stunde RAM, `statistics` 24 (h) mit der Brücke verbunden `doh-tor-bridge.js` (`User-Agent` Ruhestand *EDNS0 Pflasterung* RFC 8467 bei 128 B, RFC 1929 Rotation `IsolateSOCKSAuth` Primäres Quad9 + Cloudflare-Backup oder **Unbound Ruhestand** (`127.0.0.1:5335`, Anti-Denying `private-address:`, `deny-any: yes` Automatische Firewall und Linux-Unterstützung `--unbound-uid`).
- **Harden Überwachung und Geheimnisse**: `CookieAuthentication 1` erforderlich bei Tor (`ControlPort 9051`, `NumEntryGuards 1`, `MaxCircuitDirtiness 600`), Verschlüsselung DPAPI `LocalMachine` in `config/.env` (`protect-env-secrets.ps1`), Anti-Bypass-Blockade DoT `853/TCP`, DoQ `853/UDP`, mDNS `5353` und IPS DoH in `443`, Chrome / Edge / Brave / Firefox ohne DoH oder direkte WebRTC, Pitcher ohne unsicheren Blick auf `PATH` und gehärtete Docker Container (`USER tor`, `cap_drop: ALL`, `read_only`).
- **A und eine private Beschilderung**: Konsultationen mit Gemini tunelized by Tor SOCKS5 (`AI_USE_TOR=1`, Fail-closed), HMAC (`data/checked_domains.json`), temporäre Quarantäne mit TTL (`data/ai_quarantine.json`, `--list-blocked`, `--unblock`), externer Listenheiler (`audit-filter-lists.ps1`) und Ködergenerator mit CSPRNG (`crypto.randomInt`) und Dreiecksverteilung.
- **IDS vom Host und reibungsloses** Display: Snort 2.9.x Win64 im passiven Modus (`2.2.3`, 27 Rules, `SnortIDS` service, `ntfy` alerts via Tor, rotation and reversion) und Installation mit einem einzigen Doppelklick (`2.2.4`, `INSTALAR-TODO.cmd`, offizielle Downloads und API AdGuard-Unterstützung).
- **Supply Chain verifiziert**: alle GitHub Actions, die durch unveränderliche SHA, SLSA Provenance cryptographic atstation Reforms, **CodeQL** JS, AST-Erkennung von `[switch]`-Kollisionen, Mermaid-Validator und **Suite 28**-Prüfungen erstellt wurden.

---

## Evolutionäre Architektur etwa 5.0.0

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

## Zusammenfassung der Versionen bis 5.0.0

| Fassung | Hauptsäule | Wichtigstes Ziel |
|---|---|---|
| **2.3.0** | Endpunkt Windows und Sichtbarkeit ohne Telemeter | SMHNR, Monitoring `hosts` / Proxy, Causing Portal, Loopback Panel, Pester |
| **2.4.0** | Kontrollierte Lieferkette und Extremtests | SBOM CycloneDX, Scherecard, GPG / SHA Binärdateien, Fuzzy, Sandbox CI |
| **3.0.0** | Linux / Ruster Parity und Minimalprivileg | `systemd`, VLAN / OpenWrt Units, `NT SERVICE`, `AllSigned`-Konten, HMAC-Verteiler |
| **3.5.0** | Redistributed DNS und Post-Quanten-Kryptographie | Multioperatives Scharting, ODOH RFC 9230, SPKI Pinning, `X25519MLKEM768` |
| **4.0.0** | Killswitch vom Kernel (WFP) und kompletter anti-forensischer Host | `default-deny` in Kernel geschnitten, Stunde von Tor / NTS, ohne `hiberfil.sys` / NCSI, MAC randomisiert |
| **5.0.0** | Maximale autonome Fächer Festung | **Arti** (Rust) + `vanguards`-Motor, isolierter Hyper-V-Träger Typ Whonix, RAM-only, eBPF Linux, A 100% lokal |

---

## 2.3.0 - Endpunkt Windows und Sichtbarkeit ohne Telemetrie (klein)

Schließen Sie die nativen Lecks, die Windows selbst über DNS bringt, und geben Sie lokale Sichtbarkeit 100%, ohne Telemetrie von außen zu senden.

- [ ] ***Smart Multi-Homed Name Resolution (SMHNR)* und DNS** zurück bei `scripts/harden-network-protocols.ps1`: `DisableSmartNameResolution = 1` und `UseDomainNameDevolution = 0` mit vollständiger Reversion über `-Undo` zu setzen, um stille parallele Konsultationen außerhalb des primären Pfades zu vermeiden, da sie mit Wi-Fi, Ethernet, VPN oder Hyper-V koexistieren.
- [ ] **Surveillance Anti-`hosts` Hijacking, System-Proxy und Firewall-Ereignisse in Echtzeit**:
  - Um nicht autorisierte Änderungen in `%SystemRoot%\System32\drivers\etc\hosts`, `ProxyEnable`, `AutoConfigURL` (PAC) und `WinHttpSettings` zu erkennen.
  - Ereignisprotokoll-Licht-Subskriptor (IDs `4946` / `4947` / `4948` und Service-Statusänderungen), um Anti-Escape-Regeln in Sekunden wiederherzustellen, anstatt 10 Minuten auf den Guardian zu warten.
- [ ] **Temporärer Modus für Ursachen (`scripts/captive-portal.ps1 -Minutes 5`)**: sichere Pause, um in Netzwerken von Hotels, Flughäfen oder Zügen mit den erforderlichen Zeitpunkten der AutoReaktivierung (unmöglich, die offene Festung zu vergessen) und Purga frei von Steckdosen / Cache zum Abschluss authentifiziert zu werden.
- [ ] **Loopback-Überwachung ohne Telemetrie`127.0.0.1` ausschließlich**:
  - `scripts/fortress-status.ps1` (`npm run status`): Sofortige Zusammenfassung der Latenz `53` / `5336` / `9050`, geheimer Status DPAPI, Profilregeln, letzter Status des AI Sentinel und Filter-Audits.
  - Local Static Panel HTML + JSON und Prometheus Meter Exporter Optional Loopback (`METRICS_PORT` bei `127.0.0.1`, niemals LAN ausgesetzt).
- [ ] **Suite Pester + Überwachung der**-Leistung: Automatische Tests von `failsafe-dns.ps1`, `protect-env-secrets.ps1`, `apply-dns-profile.ps1` (`tor` / `privacy`), `-DryRun` und Dual-Run von `install_fortress.ps1` ohne Duplizierung von Aufgaben und Regeln.

**Outputkriterien (2.3.0):** SMHNR und Proxy / Hosts überwacht bei `test_fortress.ps1` (**32 / 32**), `captive-portal.ps1` getestet mit Auto-Aktual-Schließung, Panel / Prometheus verifiziert nur bei `127.0.0.1` und pester Suite Green in CI (`windows-latest`).

---

## 2.4.0 - Gemeldete Lieferkette, Fuzzy und tatsächliche Integration (geringfügig)

Erweitern Sie das Herkunftsvertrauen von externen Binärdateien auf Reproduktion und kontinuierliche nachteilige Tests.

- [ ] **Unified cryptographic binary (`scripts/bootstrap-binaries.ps1`)** herunterladen und überprüfen: eine offizielle **GPG-Signierungsprüfung bei Tor Project** (Tor Expert Bundle), `SHASUMS256.txt.sig` offizielle **Node.js** und signierte mehrfache Hashes / Signaturen für AdGuard Home, Unbound und GoodbyeDPI (ein Abbruch im Fail-closed-Modus, wenn ein Zeichen fehlschlägt).
- [ ] **SBOM CycloneDX + Reduzierbare Reduzierbare**: `fortress-vX.Y.Z.sbom.json` bei `release.yml` erzeugen, ZIP mit Bestellung und kanonischen Daten (`SOURCE_DATE_EPOCH`) für die Bit-a-Bit-`SHA256`-Überwachung packen und beide Artefakte mit SLSA Provenance Atstation veröffentlichen.
- [ ] **OpenSSF Scherecard + Verpflichtungen und unterzeichnete**-Tags: Integrieren von Scherecard in CI mit `>= 8.5`-Ziel, Dokumentieren von SSH / GPG-Signaturfluss, der für Wartungs- und Schutzregeln bei `main` erforderlich ist.
- [ ] **Fuzing des DNS-Parsers und Pounding RFC 8467**: Automatisierte Batterie (`fuzz-dns.js`) durch die Freigabe von Tausenden von fehlerhaften DNS-Paketen, zyklischen Tablets, Randlängen und beschädigten SOCKS5-Schleifen auf `doh-tor-bridge.js`.
- [ ] **Isolierte Integration in Windows Sandbox (`.wsb`) / VM von CI + STRIDE formal**:
  - Umgebung `.wsb` Reduzierbar, die den vollen Zyklus *installieren → `test_fortress.ps1` → Deinstallieren → Überprüfen Sie den Status*.
  - Aktualisieren von [docs/THREAT-MODEL.md](THREAT-MODEL.de.md) mit der formalen **STRIDE / LINDDUN**-Matrix, indem jede Bedrohung direkt mit der Suite Test ID verknüpft wird.

**Outputkriterien (2.4.0):** Zero Downloads ohne kryptografische Überprüfungen, DIY Reducible Building (`zip1.sha256 == zip2.sha256`), Fusing Without Crashes bei `npm run test:fuzz` und SBOM, die an das Release angehängt sind.

---

## 3.0.0 - Linux reale Parität, Mindestprivileg und Code signiert (major)

Verwandelt die Festung in eine Multi-System-Plattform mit strikter Trennung von Privilegien und nativer Leistungsüberwachung.

- [ ] **Linux native Parität (`systemd` ohne Docker)**:
  - Harden Services (`DynamicUser=yes`, `ProtectSystem=strict`, `ProtectHome=yes`, `PrivateTmp=yes`, `NoNewPrivileges=yes`, `SystemCallFilter=@system-service`) für `fortress-doh-bridge`, `fortress-watchdog`, `fortress-failsafe`, `fortress-ai-guard` und `fortress-decoy`.
  - `systemd-resolved` (`DNSStubListener=no`) native Unterstützung und automatische Integration mit `scripts/linux/nftables-fortress.sh` (`--tor-uid` und `--unbound-uid`).
- [ ] **Profile Gateway LAN / OpenWrit / Raspberry Pi**:
  - Ruhestand als lokale DNS perimetrale Netzwerk-Firewalls: Transparente Erfassung (`DNAT`-Port `53` zu AdGuard Home am Gateway) durch VLAN (Haupt-, Gast-, IoT / Smart TV) verhindert, dass geschlossene Geräte ihr eigenes DNS verwenden.
- [ ] **Virtual Service Accounts in Windows (`NT SERVICE\...`)**: Entfernen von DoH, Decoy und Sentinel AI Bridge vom `SYSTEM` oder interaktiven Benutzer zu Mindestprivileg-Servicekonten mit exklusivem ACL-Zugriff auf `data\` / `logs\`.
- [ ] **Ausführung `AllSigned` + unterzeichnet HMAC-DPAP**:
  - Sichere lokale Signaturzertifikate (`New-FortressSigningCert`) mit privatem Schlüssel, der durch DPAPI / TPM-Nichtexport geschützt ist, um alle `.ps1` im Display zu signieren und `-ExecutionPolicy Bypass` durch `-ExecutionPolicy AllSigned` für alle geplanten Aufgaben zu ersetzen.
  - Ersetzen Sie flache `fortress.manifest.json` durch eine authentifizierte Mannigfaltigkeit mit **HMAC-SHA256**, deren Schlüssel im lokalen Lagerhaus DPAPI / LSA geschützt ist, um zu verhindern, dass eine Malware die Mannigfaltigkeit nach dem Ändern eines Skripts wieder verkörpert.
- [ ] **Unified V3 Vertrag**: `fortress.config.json` Reportable Scheme / Stretched Automatic Migration Scheme zwischen Versionen ohne Verlust von Regeln und Geheimnissen.

**Outputkriterien (3.0.0):** Kein Hilfsprozess läuft als `SYSTEM` ohne Notwendigkeit, null nicht signierte Skripte unter Windows geplante Aufgaben, Funktionsparität verifiziert bei Ubuntu / Debian / OpenWrit und getestete automatische Migration von `2.x`.

---

## 3.5.0 - Redistributed DNS anonimate, ODOH und Post-Quanten-Kryptographie (klein)

Eliminiert den einzigartigen Beobachtungspunkt von stromaufwärts und schützt DoH-Sitzungen vor zukünftiger Quantenerfassung und -entschlüsselung.

- [ ] **Sharing Multideterminist Multi-Resolution**: Jede Domain konsequent durch die Verwendung von HMAC mit Salt in einen Rotationssatz von Abwicklungsagenten in unabhängigen Jurisdiktionen (Quad9, Mullvad, DNS.SB, Wikimedia, AdGuard und LibreDNS) mit Tor-Schaltungen, die nach Lieferanten aufgegliedert sind, so dass **keine eindeutige**-Auflösung hat, um alle Ihre Konsultationen zu gestalten.
- [ ] **Geschlossen DoH (OdoH - RFC 9230) über Tor**: `doh-tor-bridge.js`-Unterstützung für die Ende-zu-Ende-HpKE-Verschlüsselung für das Ziel, das durch ein anderes OdoH-Relais geht (die Relaxe sieht die Ausgangs-Tor-Schaltung, konsultiert sie jedoch nicht) Das Ziel bezeichnet die Konsultation, kennt jedoch das Eingangsrelais und Ihre Schaltung nicht.
- [ ] **Pinning SPKI cryptographic + Post-Quantum TLS (`X25519MLKEM768`)** Verhandlungen:
  - Füllen der SPKI SHA-256 (Primär- und Sicherungsdrucke) jedes DoH / ODOH vorgeschaltet, um fehlerhafte CAs und Knoten zu neutralisieren.
  - Erfordern Sie einen Post-Quanten-Hybrid-Austausch, sobald die Node / OpenSSL-Version ihn unterstützt, um das *-Modell "Jetzt abholen, später entschlüsseln"* zu besiegen.
- [ ] **Rebinding Protection an der DoH + Cache Bridge mit einer Voreinstellung mit** Jitter:
  - Analysieren Sie jede binäre Antwort auf `doh-tor-bridge.js` unter dem `tor`-Profil und schließen Sie private Bilder (`RFC1918`, `127.0.0.0/8`, `169.254.0.0/16`, `::1`, `fc00::/7`) aus, die in öffentliche Domains zurückgegeben werden.
  - Fügen Sie Licht-Cache-Schicht erweicht auf die Brücke, um zu vermeiden, Filterung auf die Upstream-Auflösung die genaue TTL-Kadenz des optimistischen Cache.
- [ ] **Realist DNS DIY der 2. Generation**: Aktivitätsmodelle nach Zeitbereich (Nachtruhe vs.) Day Farms), korrelierte Sequenzen (*-Website + aktuelle CDN +*-Subressourcen) und persistenter kryptographischer Seed zur Entfernung von Drucken, die von Fort-Benutzern geteilt werden.

**Outputkriterien (3.5.0):** Unit Test RFC 9230 (OdoH) + SPKI Pinning Negativ (veränderte Bestätigung Ablehnung), Anti-Reeling verifiziert bei DoH Bridge und Multi-Lieferant ohne eindeutigen Vertrauenspunkt.

---

## 4.0.0 - Isolierung des Netzwerks durch Kernel (WFP), sichere und anti-forensische Stunde (major)

Sichern Sie die gesamte Netzwerkebene um das DNS im Windows-Kernel und entfernen Sie sekundäre undichte und forensische Track-Kanäle.

- [ ] **Killswitch native auf Kernel Windows Filtering Platform (WFP)**:
  - Optionales und reversibles Kernel/WFP-Modul mit Policy **`default-deny` Ausscheiden**: Blockiert den gesamten Datenverkehr aus dem Loopback, aber `tor.exe` (oder `Unbound` explizites `privacy`), Port Loopback `53` und eine strenge Liste von signierten oder autorisierten Anwendungen.
  - Es verhindert, dass Browser, Telemetrie oder Malware buchstäbliche Bilder, eingebettete Proxys oder DoH an nicht standardmäßigen Ports verwenden, ohne den erlaubten Tunnel zu passieren.
- [ ] **Unbekannt Unleaked Stunden (`sdwdate` / NTS über Tor)**:
  - Zurückziehen klarer Konsultationen mit `time.windows.com` und Synchronisieren der Uhr (kritisch für Tor und TLS / DNSSEC) mit Medium `Date` HTTPS-Header-Kryptographie mit unabhängigen Tor-Schaltungen oder mit **NTS (Network Time Security)** durch autorisierte Route.
- [ ] **Network Sound Removal (`NCSI`) und vollständige anti-forensische Straffung**:
  - Übergeben Sie **Windows NCSI** (`msftconnecttest.com` / `dns.msftncsi.com`) an einen passiven oder lokalen Verifier, damit Windows nicht jede Wi-Fi / Kabelverbindung filtert, bevor Sie den Browser hochladen.
  - Deaktivieren Sie den Ruhezustand (`powercfg /hibernate off` -> entfernt `hiberfil.sys`, wo der Speicher mit Abfragelog in RAM umgewandelt wird), aktivieren Sie `ClearPageFileAtShutdown = 1`, die BitLocker-Verschlüsselung, die mit TPM + pIN-Schutz verifiziert wurde, und prüfen Sie die **Mac-Randomisierung durch das Netzwerk Wi-Fi** in Suite.
- [ ] **Granular Control WebRTC / QUIC / HTTp3 und optionale lokale TLS**:
  - STUN / TURN Shortcut und QUIC UDP / 443 können durch Browser / Prozess konfiguriert werden, ohne autorisierte Videoanrufe zu unterbrechen, sowie Endpoint DNS-upper-TLS (`853`) / DNS-upper HTTPS (`443`) mit optionaler lokaler CA für mobile Apps oder LAN-Browser.

**Outputkriterien (4.0.0):**-Erfassung von Paketen im physischen Adapter (`pcap` / Network Monitor) zeigt null klare DNS-, NTP- und NCSI-Outpits mit aktivem WFP. Anti-Forensic-Audit, ohne dass `hiberfil.sys` und RAM auf die Festplatte gelangen.

---

## 5.0.0 - Maximale autonome Festung: Arti (Rust), Vanguards und Hyper-V Passage

Die architektonische Produktion zielte darauf ab, selbst Verpflichtungen im Hostsystem-Benutzerraum mit Speichersicherheit, physischer / virtueller Kompartimentierung und vollständiger Cloud-freier Autonomie zu widerstehen.

- [ ] **Modern Test Engine bei Rust (`Arti`) + `vanguards`** Schutz:
  - Modulare Migration von `tor.exe` (C) zu **Arti** (offizielle Implementierung bei Rust speichersicher aus dem Tor-Projekt) mit nativer Isolation von Fluss- / Anwendungsschaltungen und Schutz der `vanguards`-Schicht vor Überwachung und temporären Sybil-Angriffen.
- [ ] **Compartmentalized Passage Hyper-V / WSL2 Style Whonix (Deutsche Übersetzung)`Fortress-Gateway VM`)**:
  - Automatische Anzeige eines dedizierten Linux-Paddels mit Tor / Arti + `nftables` + AdGuard Home und DoH / OdoH Bridge.
  - Die Windows-Arbeitsmaschine verbindet sich nur mit einem internen virtuellen Switch ohne direkte Linktür zum physischen Router: Obwohl ein engagierter angreifer oder browser lokale regeln bei windows verpassen kann,. **physisch keinen Internetpfad außerhalb des VM Tors hat** Gateway.
- [ ] **Amnesic RAM-Only (`Amnesic Profile`)**-Profil:
  - Möglichkeit, alle Zustandskomponenten (Cachés, `checked_domains`, `ai_quarantine`, lebende Konfiguration, Ephemer-Protokolle) in ein temporäres verschlüsseltes RAM-Volume mit **-Null-Texturen bei SSD / NVMe** und kryptographischer Zerstörung von ephemeren Schlüsseln beim Herunterfahren des Computers zu starten.
- [ ] **Isolation eBPF / LSM bei Linux und lokalen A Rye (Zero-Cloud)**:
  - In Linux verhindert `eBPF` Filter von *cgroup / UID* die verdeckte Exfiltration von dNS / DoH / ICMP auch für manipulierte Binärdateien.
  - DGA und C2 Beacon Detection Engine basierend auf quantifizierter lokaler Inferenz (ONNX / Olama Loopback, < 300 MB RAM) und Entropie / n-Gramm-Verhältnis, ohne Metadaten oder Hashes außerhalb der Maschine zu senden.
- [ ] **Comprehensive Certification v5.0 (60 + Kontrollen und unabhängiges Audit)**:
  - Full Live Monitoring Suite deckt Hyper-V-Isolation, WFP-Richtlinien im Kernel, Arti / Vangardes, OdoH, SPKI-Pinning, MAC-Rotation, anonyme Zeit, Disc und HMAC-AllSigned-Integrität ab.

**Outputkriterien (5.0.0):** Reduzierbare Bypass-Widerstandsdemonstration von nicht-privilegierten Benutzerprozessen und von dediziertem Browser unter Hyper-V + WFP-Fächern Cero-Disc-Speicher im amnesisch getesteten Modus; 0 klare Ausgaben und erforderliche Cloud-Abhängigkeiten Suite **60 / 60** grün mit Windows und Linux.

---

## Ideen bewertet und abgelehnt (oder nach Design aufgelistet)

- **Um QUIC (`443/UDP`) global ohne Unterscheidung von Prozess / IP** zu blockieren: Degradieren Sie YouTube, HTTP / 3 und legitime Videoanrufe. In `2.2.x` Wir blockieren **`443/UDP` nur zu pics DoH öffentliche Informationen** und `853/UDP` (DOQ) wählen Überwachung durch Anwendung kommt bei `4.0.0`.
- **Doppeltes kommerzielles VPN auf Tor ohne**-Abteile: fügt Latenz und zentrale Vertrauensfläche hinzu, ohne die Anonymität der Tor-Schaltung zu verbessern.
- **Griff DLL vom System geschützt ()`ServiceDll` / `ipnathlp.dll.disabled`)**: Es verletzt [SECURITY.md](../SECURITY.de.md)Prinzipien und führt zu Brüchen nach Windows Update. Die `53` Port Arbitrierung erfolgt ausschließlich über native Konfiguration ()`IcsDnsEnabled = 0`) oder WFP / Hyper-V Kompartimentierung.
