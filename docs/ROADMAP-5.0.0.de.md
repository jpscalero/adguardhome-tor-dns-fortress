# 🗺️ Master-Roadmap & Tiefenforschung: DNS-Festung + XDR (`v3.0.0 → v5.0.0`)

[English](ROADMAP-5.0.0.en.md) · [Español](ROADMAP-5.0.0.md) · [Français](ROADMAP-5.0.0.fr.md) · [Deutsch](ROADMAP-5.0.0.de.md) · [Português](ROADMAP-5.0.0.pt.md) · [Italiano](ROADMAP-5.0.0.it.md) · [Polski](ROADMAP-5.0.0.pl.md) · [Русский](ROADMAP-5.0.0.ru.md) · [中文](ROADMAP-5.0.0.zh.md) · [العربية](ROADMAP-5.0.0.ar.md) · [Ελληνικά](ROADMAP-5.0.0.el.md) · [Svenska](ROADMAP-5.0.0.sv.md)

> **Leitprinzip:** Keine Version rückt aus Kosmetik oder wegen leerer Versprechungen vor. Jeder Meilenstein wird erst ausgeliefert, wenn seine Abnahmekriterien durch automatisierte CI-Prüfungen, Regressionstests und reale Live-Validierung (`scripts/test_fortress.ps1`) belegt sind — ohne falsche Garantien außerhalb von [docs/LIMITS.de.md](LIMITS.de.md).

## Aktuell ausgelieferter Stand (`v3.0.0` auf der Entwicklung `2.2.10 → 2.3.0 → 3.0.0`)

Aufbauend auf der gehärteten Grundlage von `2.2.10` und `2.3.0` konsolidiert Release **`v3.0.0`** eine einheitliche 6-Schichten-Architektur, die im Produktivbetrieb läuft und verifiziert ist:

- **DNS-Kern, Tor, Unbound & Leckschutz:** AdGuard Home (`hostsfile_enabled: false`, `handle_ddr: false`, 1 h RAM-`querylog`, echte PSL), Brücke `doh-tor-bridge.js` (*EDNS0 Padding* 128 B RFC 8467, `IsolateSOCKSAuth`, reaktive Rotation), **rekursiver Unbound** (`privacy`, Anti-Rebinding), standardmäßig *Fail-Closed*-Failsafe, gestufter Watchdog v3.1, `ControlPort` mit `CookieAuthentication 1`, DPAPI-geschützte `.env` und automatische Bereinigung verbliebener ACEs (`S-1-5-21-...`).
- **AI DNS Sentinel + Lokales Fortress XDR v4.5.2:** 18 lokale DNS-Signale (`ai_dns_features.js`, Baseline, Allowlist), Loopback-API `127.0.0.1:18443` mit 256-Bit-Bearer-Token, **4 ONNX-Modelle**, **400 Sigma-Regeln**, **Lazy-YARA**, **natives `wevtapi.dll`-Sysmon**, **Streaming-JA4 (`tshark`)**, **DNS-Bypass (Sysmon 3 vs 22 + `Dnscache`)**, **HVCI-RWX-Memscan**, **Anti-FP-Temporal-Graph** und **On-Demand-8B-LLM** (`Foundation-Sec-8B` + **Advocatus Diaboli**, Bereinigung verwaister Prozesse und **0 MiB VRAM im Leerlauf**).
- **Snort 2.9.20 Win64 IDS auf 76 Regeln erweitert:** passive Npcap-Erkennung in Koexistenz mit WinDivert für DNS/DoT/DoQ/DoH-Lecks, DNS-Tunneling, `.onion`-Lecks, modernes C2 (Cobalt Strike/Sliver/IRC), Lateral Movement (WinRM/WMI/SMB/Kerberos/LDAP), LOLBins (`CertUtil`, `BITS`, `HTA`/`VBS`, `.dll`/`.msi`), Fail-Closed-DPAPI-`ntfy`-Meldungen über Tor und direkte Anbindung ans XDR.
- **Qualität & Supply Chain:** **174 automatisierte Tests** (`140` Guard + `11` KI + `3` Admin + `20` XDR-pytest), 7/7 CI unter Windows + Ubuntu, **CodeQL v4 (JavaScript + Python)**, `gitleaks` über die komplette Historie, Dokumentation in 12 Sprachen und SLSA Provenance in Releases.

---

## Evolutionäre Architektur (`v3.0.0 → v5.0.0`)

```mermaid
flowchart LR
    V30["v3.0.0 Aktuell<br/>DNS+Tor+Unbound<br/>XDR v4.5.2 + Snort 76"] --> V31["v3.1.0<br/>GNN ONNX + 4 QLoRA<br/>Snort-XDR + SMHNR + Panel"]
    V31 --> V35["v3.5.0<br/>Multi-DoH-Sharding<br/>ODoH + SPKI + PQ + ECH"]
    V35 --> V40["v4.0.0<br/>WFP-Killswitch + Snort 3<br/>Suricata JA4 + Anti-Forensik"]
    V40 --> V45["v4.5.0<br/>AllSigned + HMAC-DPAPI<br/>SBOM + Fuzzing + Linux/VLAN"]
    V45 --> V50["v5.0.0<br/>Arti Rust + Vanguards<br/>Hyper-V Whonix + Lokales SOC"]
```

---

## Übersicht der Milestones und 28 GitHub-RFC-Issues

Alle Forschungspfade sind als **28 RFC-Issues (`#6`–`#33`)** in **5 Milestones** erfasst und über `tools/sync-github-project.ps1` mit GitHub Projects v2 synchronisierbar:

| Milestone | Hauptfokus | Enthaltene RFC-Issues |
| :--- | :--- | :--- |
| **`v3.1.0`** | Next-Gen-KI/XDR, Snort↔XDR-Pipeline, SMHNR und Loopback-Observability | `#6`–`#9`, `#16`–`#17`, `#20`, `#23`–`#24`, `#32` |
| **`v3.5.0`** | Verteilte DNS-Anonymität, ODoH RFC 9230, Post-Quanten-TLS und ECH | `#12`–`#15`, `#18`–`#19` |
| **`v4.0.0`** | Kernel-WFP-Killswitch, Snort 3 / Suricata 7–8 JA4 und Anti-Forensik | `#21`–`#22`, `#25`, `#27` |
| **`v4.5.0`** | Minimalrechte (`AllSigned` / `NT SERVICE`), SLSA/SBOM-Supply-Chain und Linux/VLAN | `#29`–`#31`, `#33` |
| **`v5.0.0`** | Arti Rust + Vanguards, Hyper-V Whonix, Amnesie-Modus, ETW-TI und Auto-Response | `#10`–`#11`, `#26`, `#28` |

---

## 1. Track KI, Machine Learning & Lokales Fortress XDR (`area:ai-xdr`)

- [ ] **(`#6` · v3.1.0) Graph Neural Network (GraphSAGE ONNX) auf dem temporalen Graphen:** heterogene Teilgraphen `Process -> Domain -> IP -> ASN -> JA4 -> Registry` auf der CPU bewerten (< 8 ms, < 15 MB), um langsame Kampagnen und koordinierte DGAs vor ihrer Ausnutzung zu erkennen.
- [ ] **(`#7` · v3.1.0) Bau und Signatur von 4 echten QLoRA-GGUF-Adaptern:** `lora-dns-net`, `lora-win-dfir`, `lora-malware-re` und `lora-devil-advocate`, im laufenden Betrieb umschaltbar über `POST /lora-adapters` bei 0 MiB Idle-VRAM und >= 99 % JSON-Determinismus.
- [ ] **(`#8` · v3.1.0) Adversarial Training & Conformal Calibration:** alle 4 ONNX-Modelle gegen adversarielle Wörterbuch-/Markov-DGAs härten und nur innerhalb des kalibrierten Unsicherheitsbands ans LLM eskalieren (ECE < 0.03).
- [ ] **(`#9` · v3.1.0) Geschlossenes Active Learning + Hybrides RAG (BM25 + ONNX-Embeddings):** menschliche Triage (`ai-fortress-triage.ps1`) mit HMAC-Salt und lokaler semantischer Suche in `rag.db` nutzen (< 15 ms).
- [ ] **(`#10` · v5.0.0) ETW-TI-/AMSI-Korrelation & Erkennung evasiver Injektionen:** ungesicherten `MEM_PRIVATE`-RX-Speicher (*Sleep Mask*) aufspüren, lesende Integritätsprüfung von `ntdll.dll` und Sysmon-ID-7-Ereignisse ohne Bruch von HVCI.
- [ ] **(`#11` · v5.0.0) Reversible gestufte Auto-Response-Engine (`XDR_RESPONSE_LEVEL=0..3`):** temporäre AdGuard-DNS-Quarantäne, WFP-IP-Sperre und reversible Prozess-Suspendierung mit unantastbarer Allowlist kritischer Systemprozesse und Notfallbefehl `xdr-unblock-all`.

---

## 2. Track Sicherheit & Datenschutz des DNS-Servers (`area:dns-privacy`)

- [ ] **(`#16` · v3.1.0) SMHNR-Sperre, DNS-Devolution & Event-Log-Überwachung 4946–4948:** `DisableSmartNameResolution=1` und `UseDomainNameDevolution=0` setzen (reversibel per `-Undo`) sowie Manipulationen an `hosts`, Proxy/PAC oder Firewall in < 5 s reparieren.
- [ ] **(`#17` · v3.1.0) Temporärer Captive-Portal-Modus (`captive-portal.ps1`):** kontrollierte Öffnung zum DHCP-Gateway mit verpflichtendem hartem Auto-Close-Timer und Cache-/Socket-Bereinigung.
- [ ] **(`#12` · v3.5.0) Deterministisches Multi-Resolver-Sharding (HMAC + Disjunkte Tor-Circuits):** `eTLD+1`-Domains über unabhängige Tor-Circuits auf Quad9, Mullvad, DNS.SB, Wikimedia und LibreDNS verteilen, um jeden zentralen Beobachtungspunkt zu eliminieren.
- [ ] **(`#13` · v3.5.0) Oblivious DoH (ODoH — RFC 9230) & ODoQ-Evaluation über Tor:** HPKE-Verschlüsselung mit strikter Trennung von Relay und Target plus adaptives Padding gegen *Website Fingerprinting*.
- [ ] **(`#14` · v3.5.0) SPKI-Pinning + Post-Quanten-TLS-Aushandlung (`X25519MLKEM768` / RFC 10024):** Fail-Closed-Ablehnung nicht gepinnter CA-Zertifikate und hybrider ML-KEM-768-Schlüsselaustausch gegen *„harvest now, decrypt later“*.
- [ ] **(`#15` · v3.5.0) DNS-Anti-Rebinding & geglätteter Cache in `doh-tor-bridge.js`:** binäre Antworten mit privaten IPs für öffentliche Domains im Profil `tor` blockieren und TTL-Kadenzen glätten.
- [ ] **(`#18` · v3.5.0) End-to-End Encrypted Client Hello (ECH) & dynamische DoH/DoQ-Liste:** vollständige Weitergabe von `HTTPS/SVCB`-Records und verifizierte Aktualisierung gesperrter IPv4/IPv6-DoH-Endpunkte.
- [ ] **(`#19` · v3.5.0) Decoy-DNS der 2. Generation:** korrelierte Web- + CDN-Sitzungen, zirkadianes Tag/Nacht-Profil und eindeutiger CSPRNG-Seed pro Host.

---

## 3. Track Snort IDS & NIDS der nächsten Generation (`area:snort-ids`)

- [ ] **(`#20` · v3.1.0) Regelerweiterung + Offline-PCAP-Suite in CI:** Profile (`strict`/`balanced`/`soc-hunt`), ARP/DHCP-Spoofing-Erkennung und 100 % automatisierte Auslöseprüfung per Test-PCAPs ohne Berührung des Live-Netzes.
- [ ] **(`#23` · v3.1.0) Bidirektionale Pipeline Snort ↔ Fortress XDR ↔ AdGuard:** jeden `alert.ids`-Eintrag über Sysmon ID 3 seinem `PID` + Prozess + DNS-Verlauf zuordnen und das XDR-Urteil direkt an `ntfy`-Meldungen anhängen.
- [ ] **(`#24` · v3.1.0) Updater für Community-Regeln (ET Open / Community) über Tor:** SOCKS5-verifizierter Download, verbindliche `snort.exe -T`-Prüfung auf einer Arbeitskopie und automatisches Rollback bei jeder Anomalie.
- [ ] **(`#21` · v4.0.0) Migration/Koexistenz mit Snort 3 (Win64 Npcap):** Multi-Thread-Engine, moderne DNS/TLS-Inspektoren, Lua-Scripting und direkte `alert_json`-Ausgabe ins XDR.
- [ ] **(`#22` · v4.0.0) Suricata 7/8 (Linux / Gateway / Hyper-V) mit nativem JA4 & EVE JSON → XDR:** `AF_PACKET`-Capture, `ja4-fingerprints: yes`, SNI-lose TLS-Regeln und Konnektor `xdr_suricata_eve.py`.

---

## 4. Track Kernel, Anti-Forensik & Maximale Kompartimentierung (`area:kernel-hardening`)

- [ ] **(`#25` · v4.0.0) Nativer Kernel-Killswitch über Windows Filtering Platform (WFP `default-deny`):** reversibler Sublayer, der ausschließlich Loopback `:53`/`:18443`, `tor.exe`/`unbound.exe` und eine signierte Prozess-Allowlist zulässt.
- [ ] **(`#27` · v4.0.0) Anonyme Zeit (NTS / `sdwdate` über Tor), passives NCSI & Anti-Forensik:** Klartext-NTP (`time.windows.com`) und NCSI-Probes abschalten, `hiberfil.sys` deaktivieren, `ClearPageFileAtShutdown` aktivieren und WLAN-MAC-Randomisierung prüfen.
- [ ] **(`#26` · v5.0.0) Tor-Engine in Rust (`Arti` 2.x) + natives `Vanguards` + CGO-Verschlüsselung:** speichersicheres Backend `-TorEngine arti` mit nativem Schutz gegen Entry-Guard-Discovery-Angriffe.
- [ ] **(`#28` · v5.0.0) Kompartimentiertes Hyper-V-Gateway im Whonix-Stil + Amnesisches RAM-Only-Profil:** isolierte Gateway-Micro-VM ohne direkte physische Route aus Windows sowie verschlüsseltes RAM-Volume ohne Schreibvorgänge auf SSD/NVMe.

---

## 5. Track Supply Chain, Minimalrechte & Observability (`area:supply-chain`, `area:observability`)

- [ ] **(`#32` · v3.1.0) Lokales Zero-Telemetry-Web-Dashboard (`127.0.0.1`) + Prometheus + `fortress-status.ps1`:** Bearer-authentifizierte visuelle Konsole (DNS/Tor-Latenzen, ONNX/LLM/VRAM, Kill-Chain-Graph und Snort-Meldungen) mit 0 externen Verbindungen.
- [ ] **(`#29` · v4.5.0) Virtuelle `NT SERVICE`-Konten, `AllSigned`-Skripte (TPM/DPAPI) & HMAC-SHA256-Manifest:** `-ExecutionPolicy Bypass` aus geplanten Aufgaben entfernen und das Manifest gegen böswillige Neuerzeugung absichern.
- [ ] **(`#30` · v4.5.0) Tor-GPG-Prüfung + Node SHASUMS + CycloneDX-SBOM + Reproduzierbare Builds + OpenSSF Scorecard ≥ 9.0:** bitgenau deterministische Pakete mit SLSA-Attestierung und angehängter SBOM in jedem Release.
- [ ] **(`#31` · v4.5.0) Kontinuierliches Fuzzing (DNS / SOCKS5 / XDR-API) & End-to-End-CI in Windows Sandbox (`.wsb`):** 10.000+ fehlgeformte Pakete und sauberer Zyklus Installieren → Verifizieren → Deinstallieren.
- [ ] **(`#33` · v4.5.0) Native Linux-Parität (gehärtetes `systemd` + eBPF/LSM) & OpenWrt/VLAN-Gateway:** transparente `DNAT :53`-Erfassung pro VLAN (Hauptnetz, Gäste, IoT/Smart TV) und Isolation per `cgroup`/`UID`.

---

## Bewusst verworfene oder eingegrenzte Designentscheidungen

- **Pauschales blindes Blockieren von QUIC `443/UDP`:** stört HTTP/3 und legitime Videokonferenzen; blockiert werden gezielt `443/UDP` zu bekannten öffentlichen DoH-IPs und `853/UDP` (DoQ), während granulare Prozesskontrolle WFP (`#25`) vorbehalten bleibt.
- **Kommerzielles Doppel-VPN über Tor ohne Kompartimentierung:** führt einen zentralisierten Drittanbieter und zusätzliche Latenz ein, ohne einen 3-Hop-Tor-Circuit + Sharding/ODoH zu übertreffen.
- **Manipulation signierter Windows-DLLs (`ServiceDll` / `ipnathlp.dll.disabled`):** dauerhaft aus Sicherheits- und Stabilitätsgründen nach Windows Updates verworfen.
