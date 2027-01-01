# 🔐 Bedrohungsmodell und STRIDE- / LINDDUN-Matrix (v3.0.0)

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Kritische geschützte Schutzgüter

| Schutzgut | Speicherort | Angewendeter Schutz | Auswirkung bei Kompromittierung |
| :--- | :--- | :--- | :--- |
| **AdGuard-Panel-Zugangsdaten** | `C:\AdGuardHome\config\.env` | Windows-**DPAPI-`LocalMachine`**-Verschlüsselung + `SYSTEM`/`Administrators`-ACL ohne `Users`/AppContainer | Vollständige Kontrolle über DNS-Filterung und Upstreams |
| **Fortress-XDR-API-Bearer-Token** | `C:\FortressXDR\config\api.token` | 256-Bit-CSPRNG, nur `127.0.0.1:18443`, zeitkonstanter Vergleich (`hmac.compare_digest`) | Lokaler Zugriff auf Telemetrie oder Einschleusung gefälschter Abfragen |
| **HMAC-Salts (DNS Guard & XDR)** | `data/ai_salt.txt`, `C:\FortressXDR\config\hmac.salt` | 256-Bit-flüchtige/lokale Salts; keine Klartext-Domain wird im Cache oder in Vorfällen gespeichert | Wörterbuch-Umkehrung gespeicherter Domain-Hashes |
| **ONNX- und GGUF-Modelle (XDR)** | `C:\FortressXDR\models\` | Obligatorisches Fail-Closed-SHA-256-Manifest (`xdr_integrity.py`) | Vergiftung von Urteilen oder bösartige Ausführung |
| **Geheimes Snort-`ntfy`-Topic** | `C:\Snort\etc\notify.env` | DPAPI `LocalMachine` + bereichsbasierte ACL (`SYSTEM`, `Administrators`, `S-1-5-19:R`) | Unbefugter Empfang von IDS-Alarm-Metadaten |
| **Querylog und Live-Status** | RAM (`AdGuardHome`), `data/` | 1 h `querylog` im RAM, 24 h `statistics`, restriktive ACL auf `data/` und `logs/` | Profilbildung des Surfverhaltens |
| **Netzwerkidentität (öffentliche IP)** | Außerhalb des Hosts | 3-Hop-Tor-Tunnel + `IsolateSOCKSAuth` + Blockierung von direktem DoT/DoQ/DoH | Direkte Identitätskorrelation durch ISP oder Resolver |

---

## Angreiferprofile und reale Gegenmaßnahmen

| Angreifer | Fähigkeiten | Aktive Abwehrmechanismen in v3.0.0 |
| :--- | :--- | :--- |
| **ISP mit DPI / Zensur** | DNS-`:53`-Inspektion, SNI/IP-Sperren, NXDOMAIN-Hijacking | DoH über Tor (`5336 -> 9050`), 128 B *EDNS0 Padding*, DNSSEC, GoodbyeDPI und `obfs4`/`snowflake`-Bridges (`tor-bridges.ps1`) |
| **Drittanbieter-DNS-Resolver** | Protokollierung und Profilierung von Anfragen | Profil `tor` verbirgt Client-IP (Circuit-Rotation); Profil `privacy` nutzt **rekursiven Unbound** ohne Dritte |
| **Unprivilegierte lokale Malware** | Dateilesen, Literal-IP-DNS-Bypass, DGA, Beaconing, RWX-Injektion | ACLs ohne `Users`/`S-1-5-21-...`, WFP-Sperre für `:53`/`:853`/DoH-IPs, AI DNS Sentinel (18 Merkmale), Fortress XDR (4 ONNX + Sysmon + DNS-Bypass + JA4 + Memscan) und Snort (76 Regeln) |
| **Angreifer im LAN** | Nmap-Scans, SSH/RDP/SMB-Brute-Force, WinRM/WMI, WPAD, LLMNR/NBT-NS | LLMNR/NetBIOS/WPAD/SMBv1 deaktiviert, eingehende Firewall für interne Ports und Snort IDS mit 76 Regeln samt Alarmierung über Tor |
| **Prompt Injection über Domains/Logs** | Manipulierte DNS-Namen, `cmdline` oder User-Agents zur Täuschung des 8B-LLMs | Strikte `<<< >>>`-Isolation in `xdr_llm_orchestrator.py`, erzwungenes JSON-Schema, **Advocatus-Diaboli**-Konsens und `DRY_RUN=1` als Standard |
| **Malware mit Administratorrechten** | Änderung von Skripten, Stoppen von Diensten oder Regeln | `sc failure`-Wiederherstellung, Watchdog + Wächter + Analyzer, SHA-256- + Authenticode-Manifest. **Nicht unverwundbar** (siehe [LIMITS.de.md](LIMITS.de.md) und Roadmap v4.0–v5.0) |

---

## Zusammenfassende STRIDE- / LINDDUN-Matrix

| Kategorie | Konkrete Bedrohung | Implementierte Gegenmaßnahme | Verifizierung |
| :--- | :--- | :--- | :--- |
| **Spoofing** | DNS/WPAD/LLMNR-Hijacking im LAN oder gefälschte DNS-Antworten | DNSSEC, `harden-network-protocols.ps1`, Snort `1000060`–`1000072` | `test_fortress.ps1` (#6, #22, #29) |
| **Tampering** | Manipulation von `.ps1`-Skripten, ONNX/GGUF-Modellen oder `AdGuardHome.exe` | ACLs ohne `Users` oder verbliebene SIDs, `integrity-check.ps1` (SHA-256 + Authenticode), `xdr_integrity.py` | `integrity-check -Verify`, `test_v45.py` |
| **Repudiation** | Stilles Löschen von Logs oder Abschalten von Sensoren | Sysmon + Security ID `1102`, `watchdog-guard.ps1`, `analyzer-events.jsonl`, rotiertes `alert.ids` | `test_fortress.ps1` (#13, #19, #29) |
| **Information Disclosure / Linkability** | Leck von DNS-Anfragen, `.onion`, CLI-Geheimnissen oder echter IP in `ntfy` | Fail-Closed-Failsafe, DPAPI, flüchtige Dateien ohne CLI-Geheimnisse, Fail-Closed-`snort-notify.ps1` über Tor, gesalzene HMAC-Hashes | `guard.test.js`, `test:ai`, `gitleaks` |
| **Denial of Service** | Übernahme von Port 53 (`SharedAccess`), Ausfall von Tor-Circuits oder VRAM-Leck | `IcsDnsEnabled=0`, gestufter Watchdog v3.1, begrenzter Cooldown in `doh-tor-bridge.js`, Bereinigung verwaister `llama-server.exe`-Prozesse | `guard.test.js` (#131–#140), `test_v45.py` |
| **Elevation of Privilege** | Schreibzugriff auf Skripte, die von `SYSTEM`- oder `LOCAL SERVICE`-Aufgaben ausgeführt werden | `Assert-SnortScriptNotUserWritable`, Bereinigung verbliebener ACEs in `Grant-Acl` und `Set-FortressPathAcl`, `ControlPort` mit `CookieAuthentication 1` | `npm run test:admin` (3/3), `test_fortress.ps1` (#20, #28) |

---

## Eigene Angriffsfläche des Projekts

1. **Geplante Aufgaben unter `SYSTEM`:** erfordern absolute Integrität des Installationsverzeichnisses; abgesichert durch geschützte ACLs ohne Vererbung, Entfernung unprivilegierter SIDs und geplante Migration zu `AllSigned` + `NT SERVICE`-Konten (Issue `#29`).
2. **Loopback-Ports (`53`, `3000`, `5335`, `5336`, `5350`, `9050`, `9051`, `18443`):** ausschließlich lokal auf `127.0.0.1` erreichbar und durch eingehende Firewall-Regeln gesperrt; die XDR-API (`18443`) erfordert ein 256-Bit-Bearer-Token und `ControlPort` (`9051`) ein Cookie.
3. **Abhängigkeit von externen Binärdateien:** `descargar-componentes.ps1` pinnt SHA-256-Hashes und prüft Authenticode; `fortress-xdr` validiert den SHA-256-Hash jedes `.onnx`- und `.gguf`-Modells vor der Inferenz.

---

## Annahmen und außerhalb des Geltungsbereichs

- **Annahmen:** Der Host ist bei der Installation nicht bereits auf Kernel-/UEFI-Ebene kompromittiert, das Administratorkonto gehört ausschließlich dem Eigentümer und die Systemuhr ist für DNSSEC/TLS vertrauenswürdig.
- **Außerhalb des Geltungsbereichs in v3.0.0:** Anonymität gegenüber Websites mit persönlichem Login, ein globaler passiver Angreifer mit Ende-zu-Ende-Korrelation über das gesamte Tor-Netzwerk oder Malware mit Kernel-Privilegien (teilweise adressiert in Roadmap v4.0 WFP und v5.0 Hyper-V Whonix; siehe [LIMITS.de.md](LIMITS.de.md)).
