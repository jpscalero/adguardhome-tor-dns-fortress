# 🛡️ AdGuard Home + Tor DNS Privacy Fortress

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

> **beginnt mit:**, wenn Sie das erste Mal [`INSTALAR-TODO.cmd`](INSTALAR-TODO.cmd) verwenden: Laden Sie AdGuard Home, Tor und GoodbyeDPI mit SHA-256-Check herunter, erstellen Sie Ihren Panel-Benutzer, ohne Passwörter in der Befehlszeile anzuzeigen, und wenden Sie die Festung in einem einzigen Schritt an. Leitfaden: [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.de.md).

> **Aktuelle Version: 2.2.10**- Abschluss des Audits: fix `asistente-adguard.ps1` (Panel-Passwort wurde bei `PANEL-CREDENCIALES.txt` leer geschrieben und ist jetzt nach einer `icacls` verifizierten Version aus dem Speicher klar), gültig die ACL der Zeitdatei `.curlcfg` von `snort-notify.ps1` mit aktuellen ASIs (`S-1-5-32-544` und `S-1-5-18` / `S-1-5-19`) und schließt `node_modules` / `dist` in `lint:ps` und PSSA aus, fügt interaktive Pause zu `test_fortress.ps1` Harden hinzu. `check-i18n.py` und vollständige Übersetzung der Dokumentation und des Wikis in**12 Sprachen**. Behält 2.2.9 (benachrichtigt fehlgeschlagen, Installer SHA-256 / Authenticode, Toleranz, 55 Regeln und Mutex Snort).

> [!IMPORTANT]
> **Zwei unabhängige Releases.**Das DNS (AdGuard Home + Tor + Unbound + GoodbyeDPI) wird in diesem Repository veröffentlicht.**Snort ids**hat ein eigenes Repository und Release: [jpscalero/snort-fortress](https://github.com/jpscalero/snort-fortress). Snort betreibt**nur**(autonom, ohne AdGuard / Tor / GoodbyeDPI) oder**mit The Fortress** (gemeinsam mit ntfy via Tor). Der Modus wird automatisch erkannt. Hier bleibt Snort in `INSTALAR-TODO.cmd` und mit der Veröffentlichung von Fortaleza DNS integriert.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform: Windows 11 / 10](https://img.shields.io/badge/Platform-Windows%2011%20%2F%2010-0078D6.svg)]()
[![DNS: DoH + Tor + Unbound + DNSSEC](https://img.shields.io/badge/DNS-DoH%20%2B%20Tor%20%2B%20Unbound%20%2B%20DNSSEC-brightgreen.svg)]()
[![Evasion: GoodbyeDPI](https://img.shields.io/badge/Evasion-GoodbyeDPI-orange.svg)]()
[![Defense: AI Sentinel](https://img.shields.io/badge/Defense-AI%20Sentinel%20%2B%20Decoy-purple.svg)]()
[![CI / Security Audit](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml/badge.svg)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/actions/workflows/main.yml)

> **Maximale Datenschutz- und Antizensurarchitektur für Windows 11 / 10:**
> Lokaler DNS-Server **AdGuard Home**Ultra gepanzert, 100% gechannelt durch**Tor SOCKS5**mit Ausweichen**GoodbyeDPI**, Sentinel**A in Echtzeit**,**Tor**und**autoreparierbarer Wachhund**.

> [!TIP]
> 🔰 **haben Sie GitHub noch nie benutzt oder PowerShell?**
>
> Folgen Sie dem **[Easy Installation Guide für Anfänger](docs/INSTALACION-FACIL.de.md)**.
> Laden Sie das ZIP herunter, entpacken Sie es und doppelklicken
> `INSTALAR-TODO.cmd`. Laden Sie AdGuard Home, Tor und GoodbyeDPI herunter und erstellen Sie Ihren Benutzer
> aus dem Panel und alles funktionieren lassen. Snort ist optional. Keine Notwendigkeit zu wissen
> Programm.

---

## 🏛️ Architekturdiagramm

> 📖 *Für detaillierte Bedrohungsmodell und formale Sicherheitsdesign, überprüfen Sie mit [docs/ARCHITECTURE.md](docs/ARCHITECTURE.de.md) und [Wiki Offizieller](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos).*

```mermaid
flowchart TD
    subgraph Host ["💻 Lokaler Host (Windows 11)"]
        Browser["🌐 Browser (Brave / Chrome / Firefox)"]
        Decoy["🎲 Decoy-DNS-Rauschen (decoy_dns.js)"]
        Apps["📦 Systemanwendungen"]

        Browser -->|UDP/TCP-Anfrage 0 ms| AGH["🛡️ AdGuard Home (127.0.0.1:53)"]
        Decoy -->|Jitter des Decoy-Datenverkehrs 20-55 s| AGH
        Apps -->|UDP/TCP-Anfrage 0 ms| AGH

        subgraph LocalDefense ["🧠 Lokale Verteidigungsmodule"]
            Centinela["🤖 KI-Wächter (ai_dns_guard.js)<br/>• Shannon-DGA-Entropie<br/>• C2-Beacon-Erkennung<br/>• NXDOMAIN-Regelinjektion"]
            Snort["🔎 Snort 2.9.x IDS (Npcap)<br/>• Nmap-, SSH-, RDP-Scans<br/>• DNS/DoT-Leaks, WPAD, mDNS"]
            Watchdog["🐕 Selbstheilender Watchdog (watchdog.ps1)<br/>• Dienstüberwachung (Tor, AGH, GDPI, SnortIDS)<br/>• Port-53-Arbitrierung"]
            Cache["⚡ Optimistischer RAM-Cache<br/>• 32 MB RAM (~100k Einträge)<br/>• Optimistisches TTL 1 min - 24 h"]
        end

        AGH <--> Centinela
        AGH <--> Cache
        Watchdog -.->|Überwacht und repariert automatisch| AGH
        Watchdog -.->|Überwacht und repariert automatisch| TorProxy
        Watchdog -.->|Überwacht und repariert automatisch| GDPI
        Watchdog -.->|Überwacht und repariert automatisch| Snort
        Snort -->|DPAPI-Warnmeldungen über SOCKS5| TorProxy
    end

    subgraph EvasionLayer ["🛡️ Anti-Inspektionsschicht (Kernel Space)"]
        GDPI["⚡ GoodbyeDPI (WinDivert64.sys)<br/>• TCP-Segmentierung von SNI-Paketen<br/>• Gefälschter Host-Header<br/>• SNI-Verschleierung"]
    end

    subgraph AnonymityLayer ["🧅 Anonymisierungsschicht (Tor-Netzwerk)"]
        DoHBridge["🔌 DoH/Tor-Brücke (127.0.0.1:5336)"]
        TorProxy["🧅 Tor-SOCKS5-Gateway (127.0.0.1:9050)"]
        OnionDNS["🧅 Nativer Tor-DNS-Resolver (127.0.0.1:5350)"]
    end

    subgraph Internet ["🌍 Externes Netzwerk (DNS-over-HTTPS)"]
        Resolvers["🔒 Quad9 primär + Cloudflare-Ersatz über Tor<br/>• 9.9.9.9 / 149.112.112.112 (Quad9)<br/>• 1.1.1.1 / 1.0.0.1 (Cloudflare)<br/>• EDNS0 Padding + validiertes DNSSEC"]
        OnionNet["🧅 Tor-Netzwerk (.onion-Hidden-Services)"]
    end

    AGH -->|DNS-Loopback 5336| DoHBridge
    DoHBridge -->|SOCKS5 9050| TorProxy
    AGH -->|.onion-Abfragen| OnionDNS
    TorProxy -->|Verschlüsselter 3-Hop-Tunnel| Resolvers
    OnionDNS --> OnionNet
```

---

## ✨ Hauptmerkmale

| Modul | Funktion und Nutzen |
| :--- | :--- |
| **🧅 Tunnel Tor SOCKS5 Integral** | AdGuard Home spricht nicht mit dem Internet: Verwenden Sie den DNSPort von Tor `127.0.0.1:5350` (empfohlen) oder die lokale `127.0.0.1:5336`-Brücke als Upstream. Ihr IPA sieht die Domains oder den Resolver nicht. |
| **📈 Echtzeit-Analysator** | `fortress-analyzer.ps1` überprüft jede Minute Dienste, DNS UDP / TCP, Tor, Adapter, Anti-Escape-Regeln, CPU / RAM / Disc und direkte Lecks. Reformiert Dienste, DNS, Firewall und Upstream nach zwei Bugs Reboot AdGuard. Status bei `data/analyzer-state.json` und Veranstaltungen bei `data/analyzer-events.jsonl`. |
| **🌍 DoH Quad9 + Cloudfrare mit Tor** | Die Bridge verwendet Primary Quad9 (`9.9.9.9` / `149.112.112.112`) mit Cloudflare-Rückenlehne (`1.1.1.1` / `1.0.0.1`), mit einem gültigen TLS-Zertifikat, fügt *EDNS0 hinzu, das* RFC 8467 pflastert und sendet das DO-Bit (konfigurierbar mit `DOH_UPSTREAMS`). |
| **⚡ High Speed Optimist Caché** | 32 MB RAM für mehr als 100.000 Domains. Sofortige Antworten in 0 ms für wiederkehrende Domains, die im Hintergrund ohne Benutzerlatenz aktualisiert werden. |
| **🛡️ DPIGoodbyeDPI)** | Segmentierung von TCP-Paketen auf Sicherheitsebene und Auslöschung von SNI, um staatliche Firewalls, eine gründliche Überwachung von IPS und Zensur zu vermeiden. |
| **🛠️ nativer Lösungsanschluss 53 Windows 11** | Es enthält ein Arbitrierungsskript, das die Entführung von `0.0.0.0:53 UDP` durch den `SharedAccess`-Dienst (ICS / Hyper-V Default Switch) neutralisiert. |
| **🤖 Sentinel AI in Echtzeit** | Node.js Skript, das das Live-Abfrageprotokoll analysiert, Shannons Entropie (DGA Malware Detection) berechnet und regelmäßige C2-Beacons überwacht. |
| **🎲 Seat Traffic Generator (Decoy)** | Injizieren Sie statistisches Rauschen und zufällige Jitter-Konsultationen an neutrale und akademische Websites, um das Profil der Browsergewohnheiten zu durchbrechen. |
| **🐕 Watchdog Meldepflichtig** | Ein Hintergrundüberwachungsdienst, der den Status von Tor, AdGuard Home und GoodbyeDPI überwacht und diese bei Ausfall automatisch neu initiiert. |
| **🌱 Solicitor (Unbound)** | `privacy`-Profil: löst sich von der Wurzel mit lokaler DNSSEC-Validierung auf, ohne zu Quad9 / Cloudflare zu delegieren. Kein Dritter sieht das Konsultationsmuster. |
| **🔐 Antihandhabungsplatte** | Eine schreibgeschützte ACL, automatische Servicewiederherstellung, Watch Dog mit Wiederholung alle 5 min, Watch alle 10 min und SHA256 Zeichen der Skripte. |
| **🕵️ Browser Datenschutz** | Firefox mit einheitlichem Fingerabdruck (UTC-Zeitzone, en-US-Sprache) und isolierten Cookies Chrome / Edge ohne Cookies von Drittanbietern oder direkte WebRTC. |
| **🔗 Lokale** Protokolle | Deaktiviert LLMNR, NetBIOS über TCP / IP, WPAD und SMBv1 (Server und Client), schließt Namensvergiftung und NTLM-Weiterleitung am LAN. Reversibel mit `-Undo`. |
| **🪟 Windows** Profile bearbeiten | Es erkennt Home, Pro, Education oder Enterprise und wendet nur die Härte an, die diese Edition unterstützt, ohne den DNS / Tor-Kern zu brechen. |
| **🔎 Snort 2.9.x Win64 IDS (fakultativ)**| Passive Netzwerküberwachung `C:\Snort` verfolgen Npcap koexistierend mit WinDivert (`scripts/setup-snort.ps1`),**55 lokale Regeln** (`config/local.rules`), drücken `ntfy` gekippt mit Tor (`scripts/snort-notify.ps1`), Konsolenmanager (`GESTOR_SNORT.cmd`), 1 Klick (`COMPROBAR_SNORT.cmd`) und Reversion (`revert_snort.ps1`). Auch als eigenständiges Projekt und Release: [Snort Fortress](https://github.com/jpscalero/snort-fortress) (autonom und gemeinsam). |

---

## 🪟 Bearbeiten Kompatibilität von Windows und Ethernet

Der Installateur erkennt die tatsächliche Systembearbeitung und passt die Härtung an:

| Edit | Profil | Was zum Kern hinzufügen |
|---|---|---|
| **Home** | Grundlegend | Nur DNS / Tor / Firewall / Ausfall / Watch Dog Core. |
| **Pro** | Fortgeschritten | Firewall Registry, DNS Customer Registry, Defer Audit (ASR / NP / CFA), App Control, BitLocker und Hyper-V / Sandbox beim Lesen. |
| **Bildung** | Bildung | Alles über Pro plus AppLocker, Creative Guard und Application Guard im Lesen. |
| **Unternehmen** | Unternehmen | Alles über Bildung und den `edition-hardening.report.json` Consolidated Report. |

Die eigentliche Edition Befehle: Ein Heimcomputer kann keine Pro-Module ausführen,
Education oder Enterprise und Pro können die von Education / Enterprise nicht ausführen, oder
`-Edition` sogar von Hand erzwingen (Profilschnitte und Warnungen).

**Arbeiten Sie für Ethernet und WiFi?** Ja. Installer und Failsecure Fix
IPv4 `127.0.0.1` für alle Nonloopback-Adapter mit IP, einschließlich WiFi,
Virtuell und unverbunden. IPv6 `::1` gilt auch, wenn der IPv6 Stapel
autorisiert in diesem Team ist von der Politik behindert
(`DisabledComponents=255`), also gibt es keine IPv6-Adresse zu konfigurieren und keine
Dieses Protokoll ist durchgesickert. Die Firewall sperrt nach Port (nicht nach Interface) und
AdGuard / Tor hören bei Loopback. Sonderfälle prüfen
Als vpn, die ihr dns, ipv6-netze oder captive-portale auferlegen. Die Matrix
vollständige, prüfbefehle und diese fälle sind in.
**[docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.de.md)** und DNS Änderung
IPv4 / IPv6 bei **[docs/DNS-ALL-INTERFACES-2026-11-28.md](docs/DNS-ALL-INTERFACES-2026-11-28.de.md)**.

---

## 🚀 Rapid Deployment (1-Klick)

> 🔰 **Ist dies Ihr erstes Mal?**Verwenden**[Easy Installation Guide](docs/INSTALACION-FACIL.de.md)**.
> Laden Sie das ZIP herunter, entpacken Sie es und doppelklicken
> `INSTALAR-TODO.cmd`. Der Installer lädt AdGuard Home, Tor und GoodbyeDPI herunter,
> Erstellen Sie Ihren Panel-Benutzer und lassen Sie alles funktionieren. Snort ist optional.

### Installation in einem Schritt (empfohlen, Windows)

1. Laden Sie das Repository mit **Code → Download ZIP** herunter und entpacken Sie es.
2. Doppelklicken Sie auf `INSTALAR-TODO.cmd` und akzeptieren Sie den Hinweis von Windows.
3. Warten Sie. Am Ende sehen Sie das Panel, `admin` Benutzer und Dateipfad
mit dem Passwort (`C:\AdGuardHome\PANEL-CREDENCIALES.txt`).

Der Installateur lädt Programme von seinen offiziellen Seiten herunter, vervollständigt seine
AdGuard Home Assistant für API (ohne Browser) und fragen Sie, ob Sie Snort wollen.
Das Passwort wird niemals in die Installationsprotokolle geschrieben.

### Manuelle Installation (fortgeschritten)

1. Installieren Sie AdGuard Home bei `C:\AdGuardHome` und erstellen Sie Ihren Benutzer als Ihren Assistenten.
2. Unzip Tor bei `C:\Tor` und optional GoodbyeDPI bei `C:\GoodbyeDPI`.
3. Doppelklicken Sie auf `INSTALAR.cmd` und folgen Sie den Anweisungen.

Um den Status jederzeit zu überprüfen, doppelklicken Sie auf `COMPROBAR.cmd`.
Um Änderungen rückgängig zu machen, doppelklicken Sie auf `DESINSTALAR.cmd`.

### Anforderungen
1. **Windows 11 oder 10 (64-Bit)** mit PowerShell 5.1 oder PowerShell 7 +.
2. [AdGuard Home](https://github.com/AdguardTeam/AdguardHome/releases) installiert oder deaktiviert am `C:\AdGuardHome`.
3. [Tor Expert Bundle](https://www.torproject.org/download/tor/) als Service installiert (`tor.exe --service install`).
4. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) installiert als Dienst (`service_install_russia_blacklist.cmd` oder ähnlich).
5. [Node.js](https://nodejs.org/) (optional, aber empfohlen für AI Sentinel und Fancy Traffic).

### Automatische Installation

> **Verwenden Sie auf einem neuen**-Computer `INSTALAR.cmd` (oder einfache Anleitung): Dieser Installateur
> Advanced geht davon aus, dass AdGuard Home bereits einen Administrator erstellt hat
> Assistent und generiert den Passwort-Hash nicht selbst.

Öffnen Sie eine PowerShell-Konsole als **Administrator** und starten Sie:

```powershell
# Clonar o descargar el repositorio
git clone https://github.com/jpscalero/adguardhome-tor-dns-fortress.git
cd adguardhome-tor-dns-fortress

# Ejecutar el instalador automatizado
powershell.exe -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Der Installateur
* Neutralisiert Port 53-Hijacking unter Windows 11.
* AdGuard Home ausschließlich `127.0.0.1:53` zuweisen (und `::1:53`, wenn IPv6 aktiviert ist).
* Kopieren Sie die `AdGuardHome.template.yaml` geschirmte Konfigurationsvorlage, wenn keine vorherige Konfiguration vorhanden ist.
* Konfigurieren Sie alle Nicht-Loopback-Adapter mit IP für `127.0.0.1` und fügen Sie `::1` nur hinzu, wenn der IPv6-Stack aktiviert ist.
* Erkennt Windows Home / Pro / Education / Enterprise und wendet die Härte an, die jedes Problem ermöglicht.
* Das gewählte DNS-Profil (`-Profile tor|speed|censorship|privacy`) `tor` durchsucht die DoH / Tor-Brücke und `privacy` stellt wiederkehrende Unbound bereit.
* Vereinheitlichen Sie den Fingerabdruck des Browsers und isolieren Sie Cookies (`harden-browser-privacy.ps1`).
* Passt LLMNR, NetBIOS auf TCP / IP, WPAD und SMBv1 (`harden-network-protocols.ps1`).
* Blinda-Skripte, Dienste und Anti-Handling-Aufgaben (`protect-fortress.ps1`).
* Er durchsucht den Watchdog alle 5 Minuten mit einer Wiederholung, seinen Analysator jede Minute und seinen Vormund alle 10 Minuten.
* Es betreibt die 28 Check-Monitoring-Suite (und integriert optional Snort-IDs mit `-IncludeSnort` oder `scripts\setup-snort.ps1`).

Eigenes rekursives Profil (optional, empfohlen für maximale Privatsphäre):

```powershell
# El ZIP oficial de Unbound se descarga aparte y se verifica su SHA256
powershell -ExecutionPolicy Bypass -File scripts\setup-unbound.ps1 -PackagePath .\unbound-X.Y.Z.zip
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile privacy -Restart

# Volver al perfil DoH sobre Tor (puente local 5336 -> 9050)
powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart
```

Der Installer akzeptiert auch `-Profile tor|speed|privacy|censorship`, wenn Sie wählen
`privacy` ohne Unbound, `tor` benachrichtigen und verwenden.

---

## 🧪 Überwachung und Diagnose

Um jederzeit zu überprüfen, ob die Festung zu 100% funktioniert:

```powershell
powershell.exe -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

Erwartete Leistung:
```text
==========================================================
   🛡️ FORTRESS HEALTH & SECURITY DIAGNOSTIC SUITE        
==========================================================

   Windows: Windows 11 Pro 24H2 (build 26100) | Professional | Tier 2 - Avanzado
   Hardening de edicion: 7 modulo(s), 0 aviso(s)

[1] Puerto 53 UDP vinculado exclusivamente a AdGuard Home... OK
[2] Túnel Tor SOCKS5 en escucha y salida anónima (127.0.0.1:9050)... OK
[3] Puerto DNS nativo de Tor en escucha (UDP 127.0.0.1:5350)... OK
[4] Resolución DNS local en 127.0.0.1:53 (github.com)... (159ms) OK
[5] Resolución nativa de dominios Tor .onion (Virtual IP 10.x.x.x)... OK
[6] Bloqueo activo de telemetría y dominios de riesgo (NXDOMAIN)... OK
[7] Servicio GoodbyeDPI (Anti-DPI / WinDivert)... OK
[8] Centinela AI de detección DGA/C2 (ai_dns_guard.js)... OK
[9] Generador de tráfico señuelo anti-fingerprinting (decoy_dns.js)... OK
[10] Neutralización de secuestro de puerto 53 (SharedAccess/ICS)... OK
[11] Permisos de config\.env restringidos (sin Usuarios/AppContainer)... OK
[12] Reglas anti-fuga DoT 853 y mDNS 5353 activas... OK
[13] Heartbeat del watchdog reciente (< 120 s)... OK
[14] Tarea programada del failsafe registrada... OK
[15] DoH del navegador desactivado por politica (Chrome/Edge)... OK
[16] Integridad del binario de AdGuardHome (hash registrado)... OK
[17] DNS real de Windows apunta a la fortaleza en IPv4 (IPv6 ::1 si está habilitado)... OK
[18] Perfil DNS activo (puente DoH/Tor o Unbound)... OK
[19] Watchdog con repeticion y guardian anti-manipulacion registrados... OK
[20] Directorio protegido y servicios con recuperacion automatica... OK
[21] Integridad de scripts y puertos sensibles cerrados al exterior... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 desactivados (red local)... OK
[23] Upstream DNS seguro y AdGuard sin conexiones DNS directas... OK
[24] Perfil privacy sin resolutor de terceros en la ruta... OK
[25] Alertas externas opt-in (ntfy/Telegram) sin datos de consultas... OK
[26] Tor con salida directa o puentes obfs4/snowflake... OK
[27] Rotacion de upstreams verificada sin deriva... OK
[28] Endurecimiento v2.2 (ControlPort con auth, DoQ 853/UDP, IPs DoH)... OK

==========================================================
   ✅ TODAS LAS PRUEBAS SUPERADAS (28/28): FORTALEZA 100% ACTIVA
==========================================================
```

Um auch **Snort IDS** mit 1 Klick zu überprüfen: Doppelklick auf `COMPROBAR_SNORT.cmd` (oder `powershell -ExecutionPolicy Bypass -File verify_snort.ps1 -TestRecovery`).

Um Snort mit einem geführten Menü zu verwalten (Status, Warnungen, Regeln, Konfiguration, Verifizierung, Service, Rotation, Benachrichtigungen, Integrität, Bericht und Aufgaben): Doppelklick auf `GESTOR_SNORT.cmd` (oder `powershell -ExecutionPolicy Bypass -File snort-manager.ps1 -Opcion 1`).

Um unabhängig zu überprüfen (ohne sich nur auf ihre eigenen Skripte zu verlassen), dass es keine Lecks, simulierte Blöcke oder Irreführung gibt - negative Tests gegen `8.8.8.8` / `853`, DNSSEC gebrochen `dnssec-failed.org`, tatsächliche IP-Ausgabe Tor, `alert.ids` live und SHA-256 Integrität - überprüfen Sie [docs/VERIFICACION-CERO-CONFIANZA.md](docs/VERIFICACION-CERO-CONFIANZA.de.md).

---

## 📈 Echtzeit-Analysator

Der Installateur registriert `AdGuardHome_Fortress_Analyzer`, das einen Zyklus ausführt
jede Minute. Der Analysator überprüft die Dienste `AdGuardHome`, `tor` und
`GoodbyeDPI`, eigentlicher DNS von UDP und TCP, DNSPort 5350, nur Bridge 5336
Wenn YAML sie verwendet, Adapter, Anti-Leck-Regeln, Heartbeat, CPU,
RAM und Disc. Wenn etwas fehlschlägt, starten Sie Dienste, wenden Sie `127.0.0.1` erneut an,
Reaktiviert Regeln und, wenn die eingestellte Brücke nicht antwortet, aber 5350, ändert die
vor dem `127.0.0.1:5350`. Nach zwei DNS-Störungen startet AdGuard erneut mit
Kühlung.

```powershell
# Una pasada manual (la tarea ya lo hace cada minuto)
powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once

# Estado, eventos y log
Get-Content C:\AdGuardHome\data\analyzer-state.json
Get-Content C:\AdGuardHome\data\analyzer-events.jsonl -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
```

Die Warnungen werden unter `data/analyzer-events.jsonl` und `analyzer.log` registriert.
optional (Opt-in) können Sie externe Warnungen durch `ntfy` oder Telegram aktivieren.
Details und Grenzen bei [docs/ANALYZER.md](docs/ANALYZER.de.md).

## 🔎 News von 2.2.4 - Installation im Schritt für Anfänger

- **`INSTALAR-TODO.cmd` (`scripts/instalar-todo.ps1`)**: durch einen Doppelklick AdGuard Home, Tor Expert Bundle und GoodbyeDPI von ihren offiziellen Seiten herunterladen, den API-Assistenten von AdGuard Home vervollständigen, die Festung anwenden, die Dienste installieren und das Ergebnis überprüfen. Snort ist optional und sie fragt sich am ende.
- **Automatische Downloads und Credentials (`scripts/descargar-componentes.ps1`, `scripts/asistente-adguard.ps1`)**: Laden und entfernen Sie die Komponenten aus einem idempowerful Formular (`-SoloLista`, `-Force`) und erstellen Sie den Benutzer und das Passwort des Panels durch `/control/install/configure`, ohne Browser.
- **Passwort außerhalb von** Logs: `instalar-todo.log` enthält nicht mehr das Passwort des Panels. Es wird nur bei `C:\AdGuardHome\PANEL-CREDENCIALES.txt` und `config\.env` gespeichert.
- **`LEEME-PRIMERO.txt`** mit 4 Installationsschritten innerhalb des Pakets.

## 🔎 News von 2.2.8 - `test_fortress.ps1` ohne Administrator

- **Testautoelevation (`scripts/test_fortress.ps1`)**: Wenn es nicht als Administrator ausgeführt wird, wird es mit UAC erneut in ein erhöhtes Fenster freigegeben (`-NoExit`, um das Ergebnis zu erhalten) und endet mit Code 1. Wenn das UAC abgebrochen wird, erklären Sie, wie es ausgeführt wird (`COMPROBAR.cmd` oder PowerShell als Administrator).
- **Ohne falsche**-Erlaubnis: Zuvor hatte die ACL von `C:\AdGuardHome` bei den Kontrollen 14, 16, 20, 21 und 23 (21 / 28) einen "Abgelehnten Zugang" provoziert, selbst wenn das Gerät korrekt war. Check 16 verwendet `$env:FORTRESS_DIR` (standardmäßig `C:\AdGuardHome`) und `Test-Path -LiteralPath... -ErrorAction SilentlyContinue`.
- **Check**: `test_fortress.ps1` 28 / 28 in der Höhe, `integrity-check.ps1 -Verify` 49 unveränderte Dateien und regenerierte Mannigfaltigkeit (`-Create`). Detail in `CHANGELOG.md` und `AUDITORIA.md` H8.

## 🔎 News von 2.2.7 - Stärkerer Snort und kompletter Manager

-  **55 lokale Regeln () `config/local.rules`, `extras/snort/local.rules`)**: 23 neue Regeln () `SID 1000090` – `1000112`) gegen SSH / RDP Bruttokraft, ICMP Scanner und Flut, fern von außerhalb des LAN, Telnet / FTP / SMB / RDP / VNC / SSDP zum Internet, Backdoor / C2 Ports (`1337, 4444, 4445, 6667, 31337`), hohe ICMP-Exfiltration, User-Agenten (`curl`, `wget`, PowerShell, `python-requests`, `Go-http-client`) und Downloads `.exe` / `.ps1` / `.bat` von HTTP.
- **Weniger Fake Positive**: `HOME_NET` beinhaltet lokales Multicast `224.0.0.0/4` Das LAN SSDP / UPnP (`239.255.255.250:1900`) stoppt die Markierung von `1000100`. Alle neuen DIIs haben `event_filter` nach Herkunft (60 oder 120 s).
- **Snort Manager (`GESTOR_SNORT.cmd`, `snort-manager.ps1`)**: Konsolenprogramm mit 12 Optionen (Status, Warnungen, Regeln und Suche nach SID, Konfiguration, Verifizierung, Service, Rotation, ntfy-Benachrichtigungen, Integrität, vollständiger Bericht, Aufgaben und detaillierte Hilfe) und `-Opcion N`-Direktmodus für die Automatisierung.
- **heiß geprüft**: `snort -T` mit 55 Regeln, tatsächliche Aufnahme von `1000090`, `1000101`, `1000105` und `1000110`, getesteter Manager und `verify_snort.ps1` 28 / 28.

## 🔎 News von 2.2.3 - Snort 2.9.x Win64 IDS native

-  **Automatisch () `scripts/setup-snort.ps1`, `config/snort.conf.template`, `config/local.rules`)**: Snort 2.9.x konfigurieren Win64 im passiven Modus auf den physischen LAN-Adapter über**Npcap** (`LoopbackSupport=1`, `checksum_mode: none`), koexistierend mit `WinDivert` (GoodbyeDPI) ohne den Port zu stören `53`.
-  **27 lokale Regeln () `SID 1000001` – `1000081`)**: Sie erkennen überwachte Domänen, CRI-Pings am LAN, Nmap-Scans (SYN / FIN / XMas / NULL / Payload), SSH (`:22`) und RDP `:3389`), DNS / DoT außerhalb von AdGuard / Tor Traffic mDNS / LLMNR / NBT-NS und Angriffe WPAD.
- **persistent service, push DPAPI / Tor und Rotation (`scripts/watchdog.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`)**: NSSM `SnortIDS`-Service, automatische Überwachung bei Watchdog, `alert.ids`-Rotation und `ntfy`-Informationen mit DPAPI-Chiffre über Tor SOCKS5 (`127.0.0.1:9050`) mit *-Ratenbegrenzung* und interner IP-Entsorgung.
- **1-Klick-Check und Clear Version**: `COMPROBAR_SNORT.cmd` (`verify_snort.ps1`) und `revert_snort.ps1`. Eine vollständige Anleitung zu [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.de.md).

```powershell
# Simular e instalar Snort IDS integrado con The Fortress (Administrador)
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\setup-snort.ps1

# Comprobar Snort + The Fortress o revertir solo Snort
.\COMPROBAR_SNORT.cmd
powershell -ExecutionPolicy Bypass -File revert_snort.ps1
```

## 🛡️ New 2.2.0 - Kryptographie und Lieferkette

- **Brücke DoH / Tor ohne Druck + *EDNS0 Pflasterung* (`scripts/doh-tor-bridge.js`)**: Entfernt das eindeutige `User-Agent`, füllt DNS-Pakete mit 128 Bytes (RFC 8467) und dreht SOCKS5-Schaltungen alle 10 Minuten mit `IsolateSOCKSAuth`.
- **Control `9051` authenticated (`CookieAuthentication 1`)**: Blockieren Sie lokale nichtprivilegierte Anfragen an Tor, während `watchdog.ps1` und `tor-bridges.ps1` sich automatisch durch Cookie / Passwort authentifizieren.
- **Anti-Bypass DoQ (`853/UDP`) und öffentliche DoH (`443`)**: koordinierte Regeln bei Windows Firewall und `nftables` (und vorübergehend von `failsafe-dns.ps1` im Notfall deaktiviert).
- **`.env` Secrets mit Windows DPAPI (`scripts/protect-env-secrets.ps1`)** und `ai_dns_guard.js` zu Gemini-Konsultationen, die von Tor SOCKS5 (`AI_USE_TOR=1`, *failed-closed*) geleitet werden.
- **Integrität Authenticode + CI /**gepanzertes Release: Signaturvalidierung bei kritischen Binärdateien, Aktionen, die durch unveränderliche SHA,**CodeQL**JS und**SLSA Provenance** in Releases festgelegt werden.

```powershell
# Ver estado o cifrar secretos de config\.env con Windows DPAPI (como Administrador)
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1 -StatusOnly
powershell -ExecutionPolicy Bypass -File scripts\protect-env-secrets.ps1
```

## 🛡️ News von 2.1.0 - Netzwerk und Tor Loading

- **Puente Tor assistiert (`scripts/tor-bridges.ps1`)**: Tor-Block entdeckt
`ControlPort 9051` (idempowerful Migration mit `-EnsureControl`) oder Fehlfunktionen
und Anwendung von `snowflake` oder `obfs4` nach Validierung mit
`tor.exe --verify-config` und `.bak-bridges-*` Kopien. Reversibel mit `-Undo`.
- **Upstream Retirement (`scripts/rotate-upstream.ps1`)** verifiziert: Test
Auflösung und DNSSEC (bit) `AD`, `127.0.0.1:5336`, `127.0.0.1:5350` und
`127.0.0.1:5335` vor Änderung der Nachfrage `UPSTREAM_ROTATION=1` bei
`config/.env` (tägliche Aufgabe `AdGuardHome_Fortress_UpstreamRotate` bei 04): 00,
Gültig unverändert YAML + `--check-config` und automatisch zurückgesetzt, wenn fehlgeschlagen
nach Überprüfung von Port 53.
- **Exterior Opt-in (`scripts/fortress-alerts.ps1`)**: Benachrichtigung über `ntfy`
(`https://` oder `http://127.0.0.1` / `localhost`) oder Telegramm (TLS 1.2 +), wenn
Pipeline geht unter oder Failsafe geht in den Notfall. Senden Sie einfach Ausrüstung, Ebene,
Code, eingestellte Nachricht und Zeit UTC (nie Domains oder Anfragen) mit einem
`ALERT_MIN_INTERVAL`-Frequenz.
- **Anti-Linux Leck mit `nftables` (`scripts/linux/nftables-fortress.sh`)**:
`inet fortress` mit Tor Numeric UID (`--tor-uid N`),
`--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove` und `--status`.

Optionale Schlüssel zu `config/.env` hinzugefügt (migriert automatisch von)
Installateur ohne Überschreiben vorhandener Werte: `UPSTREAM_ROTATION`
`UPSTREAM_CANDIDATES`, `ALERTS_ENABLED`, `NTFY_URL`, `NTFY_TOKEN`
`TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID` und `ALERT_MIN_INTERVAL`.

```powershell
# Diagnóstico de puentes Tor y validación del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Verificación / simulación de rotación de upstreams (opt-in)
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force

# Estado de alertas externas opt-in
powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
```

## ⚠️ Bekannte Risiken und Betriebsgrenzen

Vor dem Einsatz der Festung in Produktionsumgebungen oder täglichen Playstations sind folgende technische Aspekte zu berücksichtigen:

1. **Auswirkungen von GoodbyeDPI / WinDivert auf Anticheats und EDRs**:
   - GoodbyeDPI verwendet den [WinDivert](https://reqrypt.org/windivert.html) Paketfiltertreiber auf Kernelebene.
   - Einige moderne Videospiel-Anti-Falle-Systeme (z.B.) *Vandard*, *Einfache Anti-Cheat*, *BattlEye*EDR-Lösungen von Unternehmen können das Vorhandensein oder die Injektion von WinDivert Pakete als abnormale Aktivität oder Hooks-Konflikt. Wenn Inkompatibilitäten auftreten, können Sie die GoodbyeDPI Service, ohne die lokale dns-auflösung von tor zu beeinflussen.
2. **Initial DNS Resolution Latency von Tor**:
   - Die DNS-Konsultationen, die die drei Sprünge des Tor-Netzwerks durchlaufen, erfahren bei der ersten Konsultation (Cache-Miss) eine typische Latenz zwischen **200 ms und 800 ms**.
   - Mit dem **Caché Optimist am RAM**(32 MB / 100.000 + Protokolle) werden die nachgängigen Domain-Konsultationen jedoch sofort am**0 ms** gelöst und im Hintergrund aktualisiert, ohne das Browsererlebnis des Benutzers zu beeinträchtigen.
3. **High Risk TLDS (`.zip`, `.mov`, etc.)** präventive Blockade:
   - Die Standardkonfiguration blockiert Domänen, die TLDS verwenden, die häufig mit Phying- und Dateierweiterungs-Suplantierungskampagnen verknüpft sind (`.zip`, `.mov`, `.country`, `.kim`, `.gdn`, `.stream` usw.). Wenn Sie unter diesen TLDs Zugriff auf eine legitime Unternehmensseite haben müssen, können Sie auf dem AdGuard Home eine Ausnahmeregel zu `Filtros -> Reglas personalizadas` hinzufügen (ej: `@@||ejemplo.zip^`.
4. **Universität und Unternehmensnetzwerke, Captive Portale und VPNs**:
   - Auf dem Campus oder Unternehmen sieht der Failsecure den lokalen Port `127.0.0.1:53` am Leben und hält einen externen `53`-Port gesperrt, während ein *Split-DNS* oder ein *Kill-Switch* mit WFP und mit `failsafe-dns.ps1` / `fortress-analyzer.ps1`. Siehe detaillierte Diagnose und wie man mit [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.de.md#nutzung-an-universitäten-büroumgebungen-und-mit-vpn) sauber lebt oder pausiert.

---

## 📁 Repository Struktur

```text
adguardhome-tor-dns-fortress/
├── config/
│   ├── AdGuardHome.template.yaml    # Configuración maestra blindada de AdGuard Home
│   ├── torrc.template                # Configuración endurecida del servicio Tor
│   ├── unbound.conf.template         # Resolutor recursivo: solo loopback + DNSSEC
│   ├── snort.conf.template           # Plantilla pasiva Snort 2.9.x Win64 (checksum_mode: none)
│   ├── local.rules                   # 55 reglas locales IDS (fuerza bruta, escaneos, fugas DNS, WPAD, descargas)
│   └── .env.example                 # Variables de entorno y credenciales de ejemplo
├── scripts/
│   ├── install_fortress.ps1         # Instalador automatizado para Windows 11/10
│   ├── test_fortress.ps1            # Suite de comprobación de salud y diagnósticos
│   ├── watchdog.ps1                 # Watchdog de supervisión y autorrecuperación (incluye SnortIDS)
│   ├── setup-snort.ps1              # Integración pasiva de Snort 2.9.x Win64 + Npcap + NSSM
│   ├── snort-notify.ps1             # Watcher push ntfy cifrado con DPAPI vía Tor SOCKS5
│   ├── snort-logrotate.ps1          # Rotación y archivado de C:\Snort\log\alert.ids
│   ├── fortress-analyzer.ps1        # Analizador en tiempo real, estado y reparaciones
│   ├── windows-edition.ps1          # Detección de Home/Pro/Education/Enterprise
│   ├── apply-edition-hardening.ps1  # Hardening reversible según la edición
│   ├── ai_dns_guard.js              # Centinela AI de detección de amenazas y DGA
│   ├── decoy_dns.js                 # Generador de tráfico señuelo y ofuscación
│   ├── setup-unbound.ps1            # Instala el resolutor recursivo (hash verificado)
│   ├── apply-dns-profile.ps1        # Perfiles tor / speed / censorship / privacy
│   ├── rotate-upstream.ps1          # Rotación verificada de upstreams con DNSSEC y rollback
│   ├── tor-bridges.ps1              # Puentes obfs4/snowflake con --verify-config y ControlPort
│   ├── fortress-alerts.ps1          # Alertas externas opt-in por ntfy/Telegram (sin consultas)
│   ├── doh-tor-bridge.js            # Puente DNS-over-HTTPS sobre SOCKS5/Tor
│   ├── protect-fortress.ps1         # ACL, servicios, watchdog, firewall, integridad
│   ├── watchdog-guard.ps1           # Resucita el watchdog y repara reglas/servicios
│   ├── integrity-check.ps1          # Manifiesto SHA256 y restauración
│   ├── harden-browser-privacy.ps1   # Fingerprint uniforme y cookies aisladas
│   ├── harden-network-protocols.ps1 # LLMNR/NetBIOS/WPAD/SMBv1 desactivados
│   └── linux/nftables-fortress.sh   # Reglas anti-fuga nftables para Linux (--dry-run/--check)
├── launchers/
│   ├── start_watchdog.vbs           # Lanzador silencioso en segundo plano para Watchdog
│   ├── start_ai_guard.vbs           # Lanzador silencioso para Centinela AI
│   └── start_decoy.vbs              # Lanzador silencioso para Tráfico Señuelo
├── docs/
│   ├── ARCHITECTURE.md              # Documentación técnica y modelo de amenazas
│   ├── EDICIONES-WINDOWS.md         # Matriz por edición y funcionamiento por Ethernet
│   └── WINDOWS_PORT_53_FIX.md       # Explicación a fondo del fix para SharedAccess
├── tools/                           # Scripts utilitarios para migración y hardening avanzado
│   ├── build_master_fortress.js     # Constructor de configuración unificada
│   ├── apply_full_frontier_hardening.js # Optimizador TLS local y amnesic logs
│   ├── apply_maximum_hardening.js   # Inyector de protección Bogus NXDOMAIN y TTL
│   ├── apply_server_security_privacy.js # Restricciones de red privada y rate limiting
│   └── update_adguard_settings.js   # Actualizador selectivo de reglas y bootstraps
├── COMPROBAR_SNORT.cmd              # Comprobación en 1 clic de Snort IDS + The Fortress
├── GESTOR_SNORT.cmd                 # Menú de gestión de Snort IDS (12 opciones)
├── snort-manager.ps1                # Programa de gestión de Snort IDS (estado, alertas, reglas, servicio...)
├── verify_snort.ps1                 # Suite de verificación integral de Snort IDS
├── revert_snort.ps1                 # Reversión limpia de Snort sin tocar AdGuard/Tor/GoodbyeDPI
├── SNORT_WINDOWS_INTEGRATION.md     # Guía técnica completa de Snort 2.9.x en Windows 11
├── CHANGELOG.md                     # Registro detallado de versiones y correcciones
├── CONTRIBUTING.md                  # Guía de contribución y estándares del código
├── SECURITY.md                      # Política de seguridad y reporte de vulnerabilidades
├── .gitignore                       # Protección estricta de credenciales, logs y claves
├── LICENSE                          # Licencia MIT
└── package.json                     # Metadatos del proyecto
```

---

## 📚 Wiki Offiziell und vollständige Dokumentation

Die vollständige technische Dokumentation ist im **[Wiki GitHub](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki) Officer** verfügbar:

* 📖 **[Comprehensive Master Manual of Fortaleza (wiki-adcare)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/wiki-adguard)**: Philosophie, Bedrohungsmodell, Diagramme und vollständige Konfiguration.
* 🏛️ **[Architektur und Datenfluss](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Arquitectura-y-Flujo-de-Datos)**: Temporäres Sequenzdiagramm, RAM-optimistischer Cache und Paketzyklus.
* 🔒 **[Kryptographie DNSSEC & Bogus NXDOMAIN](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Criptografia-DNSSEC-y-Seguridad-Criptografica)**: Vertrauenskette (KSK / ZSK / RSIG) und Neutralisierung der Entführung durch ISPs.
* 🛠️ **[Final Port 53 Lösung unter Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Solucion-Puerto-53-Windows-11)**: `ipnathlp.dll` Inverse Engineering, `IcsDnsEnabled` Nutzung und Socket Arbitrierung.
* 🤖 **[Sentinel AI und Sitzverkehr](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Centinela-AI-y-Trafico-Senuelo)**: Shannons Entropy-Algorithmus für DGA, C2-Beacons und Random Jitter (20-55s).
* 🎯 **[Immobilienlisten und Feds](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Listas-Negras-y-Feeds-de-Ciberinteligencia)**: Verzeichnis von aktiven Listen, erweiterter Syntax und dynamischen Feeds (URLhaus / ThreatFox).
* 🌐 **[Navigation und](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Hardening-Navegadores-y-Sistemas)**: Encrypled Customer Hello (ECH), Deaktivierung von LLMNR, NetBIOS und WPAD unter Windows.
* 🔎 **[Snort 2.9.x IDS Native to Windows 11](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Snort-IDS-Nativo-Windows-11)**: Passive Integration mit Npcap und WinDivert, 55 lokale Regeln, Konsolenmanager, `ntfy`-Warnungen mit Tor und Reversion.
* 📡 **[Integration in Router und Mobilgeräte](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Integracion-en-Router-y-Dispositivos-Moviles)**: Schutz für das gesamte LAN (Smart TVs, Mobile, Konsolen) und mobile VPN (WireGuard / Tailscale).
* ⚡ **[Benchmarks und Leistungstests](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Benchmarks-y-Pruebas-de-Rendimiento)**: Darlehen in 0 ms mit optimistischem Cache, Memory Impact (< 180 MB) und Testskripten.
* 🚨 **[Betrieb und Disaster Recovery](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Runbook-de-Operaciones-y-Disaster-Recovery)**: Wartungsverfahren, Tor-Rotation und Playbooks mit Vorfall.
* 🏫 **[University Networks, VPN und](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Redes-Universitarias-VPN-y-Cortes-de-Red)** Connecting Cortes: Eine vollständige Campus-Diagnose (*eduroam*), Captive-Portale, VPN + DNS und andere Netzwerkschnitte.
* 🔍 **[Test Zero Trust (Zero Faith)](https://github.com/jpscalero/adguardhome-tor-dns-fortress/wiki/Verificacion-Cero-Confianza-y-Auditorias)**: 8 unabhängige und destruktive Tests, um zu beweisen, dass jeder Schutz wirklich wirkt.

---

## 💚 Support Project (Revolution)

Das Projekt ist und bleibt Open Source unter MIT-Lizenz. Wenn es an dir liegt
nützlich, können Sie direkt auf mein Revolut-Konto geben, ohne Shops, Lizenzen
und Befehle durch:

**https://revolut.me/jpscalero**Z

GitHubs **Sponsor** Button verwendet den unter
[`.github/FUNDING.yml`](.github/FUNDING.yml). Kein Laufsteg, kein Wagen,
oder Kundeninformationen: Die Spende erfolgt bei Revolut und dieses Repository ist nicht
Er bekommt nichts.

## 🧭 Offizielle Kanäle (alle bei GitHub)

| Was? | Wobei |
|---|---|
| Code und Dokumentation | Dieses Repository und [`docs/`](docs/) |
| Lasten | [Reaktionen](https://github.com/jpscalero/adguardhome-tor-dns-fortress/releases) |
| Unterstützung der Gemeinschaft | [Probleme](https://github.com/jpscalero/adguardhome-tor-dns-fortress/issues) |
| Zuschüsse | [Revolut](https://revolut.me/jpscalero) |

Keine externe Website: Abdeckung, technische Dokumentation und Entwicklungen
Sie leben bei Readme, `docs/` und GitHubs Veröffentlichungen.

## 👤 Autor
* **Jpscalero** — [GitHub](https://github.com/jpscalero)

## 📄 Lizenz und Richtlinien
* **Lizenz:** MIT-Lizenz. Siehe die [LICENSE](LICENSE)-Datei für weitere Details.
* **Geschichte der** Änderungen: [CHANGELOG.md](CHANGELOG.de.md) überprüfen.
* **Security und** Reporting: [SECURITY.md](SECURITY.de.md) überprüfen.
* **Contribution Guide**: [CONTRIBUTING.md](CONTRIBUTING.de.md) überprüfen.

---

## 🧭 Projektstatus und Phasen

| Phase | Inhalt | Staat |
|---|---|---|
| 1. Professionalisierung | Reactual CI (PowerShell, Node, config, secrets, docs), Issues und PR Templates, `NOTICE`, `docs/LIMITS.md` | ✅ |
| 2. Produktionskorrekturen | Netzwerk Failsecure, `config/.env` ACL, SHA256 portable Node, `.cmd` / `.vbs` Pitcher und ohne Schleifen | ✅ |
| 3. Privatsphäre und Hardening | `AI_MODE`, Tor Circuit Isolation, Firewall 853 / mDNS, DoH Browser, Suite von 27 Tests | ✅ |
| 4. Betrieb | Uninstaller mit Rollback, Nicht-Netzwerk-Tests, `-DryRun` beim Installer, Docker / Linux-Profil + `nftables` | ✅ |
| 5. Unabhängigkeit und Schutz | Unbound rekursiv, DNS-Profile, geprüfte Rotation, Tor-Bridges, Opt-in-Benachrichtigungen, Anti-Handling-Schicht und SHA256-Integrität | ✅ |

## 🔒 Sentinel Privatsphäre: AI   Modus

Der Sentinel muss Domains sehen, um DGA und Beatoning zu erkennen, und das ist schlecht mit
Das Versprechen der Privatsphäre. `AI_MODE` verpflichtet sich ausdrücklich:

| Modus | Was ist mit der Ausrüstung | Detektion | Empfohlene Verwendung |
|---|---|---|---|
| `off` | Nichts. | Lokale Heuristiken | Maximale Privatsphäre |
| `local` | Nichts (Modell bei `127.0.0.1:11434`) | Lokales Modell | mit ausreichend GpU / RAM |
| `aggregate` *(Standard)* | Hash mit Salz + Entropie, Länge und TLD | Durchschnitt | Tägliche Verwendung |
| `full` | Volle Domain zu Gemini | hoch | Ausscheidung |

## 🧪 Verifizierung

```powershell
# Suite completa (requiere administrador)
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1

# Tests unitarios del centinela (sin red, sin admin, sin credenciales)
node --test tests/

# Invariantes de configuración (YAML + garantías de privacidad)
python tools/validate_fortress_config.py
```

> **Verifikation 2026-11-28:** haben den Herzschlag / ACL des Wachhundes korrigiert,
> Zugang zu vielfältigen, herausragenden NetBIOS und Stärkung von DNS-Tests.
> Endergebnis: **23 / 23**. Vollständiger Bericht, Ursachen und DNS-Grenzen
> [docs/VERIFICACION-2026-11-28.md](docs/VERIFICACION-2026-11-28.de.md).
>
> Mit den heutigen Anti-Escape-Regeln löst DNS nicht und
> Funktionsstatus ist `127.0.0.1` und der Failsecure behält ihn. Nicht deaktivieren
> Failsecure oder Open Port 53 ohne Überarbeitung des Bedrohungsmodells.

## 🆘 Wenn etwas scheitert

1. **Ohne Internet nach einem** Änderung: `powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace`
2. **ohne allgemeine Auflösung**: Überprüfen Sie den `failsafe.log`-Notfallmodus und lassen Sie DNS öffentlich.
3. **Zurück zu**: `scripts\uninstall_fortress.ps1` (bewahrt Daten außer `-RemoveData`).
4. Eine vollständige Anleitung zu [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.de.md).

## 📚 Dokumentation

| Dokument | Inhalt |
|---|---|
| [docs/INSTALACION-FACIL.md](docs/INSTALACION-FACIL.de.md) | Installation von Null für Anfänger |
| [docs/EDICIONES-WINDOWS.md](docs/EDICIONES-WINDOWS.de.md) | Home / Pro / Education / Enterprise, Module und Ethernet |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.de.md) | Datendesign und Datenfluss |
| [docs/LIMITS.md](docs/LIMITS.de.md) | Was die Festung nicht schützt |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.de.md) | Bedrohungsmodell |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.de.md) | Typische Herausforderungen und Lösungen |
| [docs/ANALYZER.md](docs/ANALYZER.de.md) | Echtzeit-Analysator und Reparaturen |
| [docs/ROADMAP-5.0.0.md](docs/ROADMAP-5.0.0.de.md) | Vollständige Architektur-Roadmap (`2.2.1 → 5.0.0`) mit Ausgabekriterien |
| [docs/LINUX.md](docs/LINUX.de.md) | Linux / Docker Profil |
| [SNORT_WINDOWS_INTEGRATION.md](SNORT_WINDOWS_INTEGRATION.de.md) | Natürliche Integration von Snort 2.9.x Win64 IDS, lokale Regeln, Tor / `ntfy` Alerts, 1-Klick-Check und Resversion |
