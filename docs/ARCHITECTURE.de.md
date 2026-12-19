# 🏛️ Mehrschichtige Sicherheits- und Datenschutzarchitektur

[English](ARCHITECTURE.en.md) · [Español](ARCHITECTURE.md) · [Français](ARCHITECTURE.fr.md) · [Deutsch](ARCHITECTURE.de.md) · [Português](ARCHITECTURE.pt.md) · [Italiano](ARCHITECTURE.it.md) · [Polski](ARCHITECTURE.pl.md) · [Русский](ARCHITECTURE.ru.md) · [中文](ARCHITECTURE.zh.md) · [العربية](ARCHITECTURE.ar.md) · [Ελληνικά](ARCHITECTURE.el.md) · [Svenska](ARCHITECTURE.sv.md)

## Datenflussdiagramm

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

## Grundlegende Designprinzipien

### 1. Leckfestigkeit (Zero-Leak-Policy)
* **EDNS Client Subnet (ECS) deaktiviert**: Weder Ihre öffentliche IP noch das Subnetz Ihres ISP werden in den DNS-Headern an die Zielserver übertragen.
* **Erzwungenes AAAA-Blocking**: In Umgebungen, in denen Anbieter oder VPN keinen vollständigen IPv6-Tunnel haben, werden IPv6-Anfragen sofort abgebrochen, um ein Umgehen nicht gerouteter DNS-Anfragen zu verhindern.
* **Refuse ANY**: Anfragen vom Typ `ANY` werden automatisch abgelehnt, um DNS-Amplification und Infrastruktur-Erkundung zu verhindern.

### 2. Anonymisierung über mehrere Sprünge
* Kein Upstream-DNS-Resolver kennt die echte IP des Nutzers. Alle DoH-Pakete laufen über den Tor-Kreis (3 Sprünge: Entry Guard -> Middle Relay -> Exit Relay).
* Anfragen an Schweizer und österreichische Server laufen im Modus **Wettbewerbs-Parallel** (`parallel`) und nehmen die schnellste kryptografisch geprüfte Antwort (DNSSEC).

### 3. Umgehung tiefer Inspektion (Anti-DPI)
* **GoodbyeDPI** arbeitet auf Paketebene im Windows-Kernel über `WinDivert`. Es fragmentiert den ersten TLS-Handshake und fügt versetzte SNI-Pakete ein, um jede staatliche, betriebliche oder ISP-Firewall zu neutralisieren, die Anfragen protokollieren oder Websites sperren will.

### 4. Wächter-KI und Täuschungsverkehr
* **`ai_dns_guard.js`**: prüft laufend das Abfrageprotokoll im Speicher. Es berechnet die Shannon-Entropie, um DGA-Domains (typisch für Malware) zu finden, und analysiert die Standardabweichung der Zeitabstände, um periodische C2-Trojaner-Beacons zu neutralisieren.
* **`decoy_dns.js`**: sendet regelmäßig Anfragen an akademische, kulturelle und Open-Source-Domains mit zufälligem Jitter, um Profilanalyse und zeitliche Verkehrskorrelation zu vereiteln.

---

## Eigenes rekursives Profil (Phase 5)

Das Standardprofil (`tor`) nutzt eine lokale Brücke, damit AdGuard Home keine
direkten DNS-Verbindungen öffnet:

```text
Anwendung -> 127.0.0.1:53 (AdGuard Home)
          -> 127.0.0.1:5336 (doh-tor-bridge.js)
          -> 127.0.0.1:9050 (Tor SOCKS5)
          -> 9.9.9.9:443 (Quad9 DoH primär) / 1.1.1.1:443 (Ausweichweg)
```

* `http_proxy` deckt nur den HTTP-Client von AdGuard ab (Listen, Updates);
  `dnsproxy` unterstützt kein `socks5://` in Upstreams. Die Brücke spricht mit
  Tor; AdGuard nutzt nur Loopback.
* Die Brücke prüft das TLS-Zertifikat (`dns.quad9.net` / `cloudflare-dns.com`),
  leitet das DO-Bit weiter, fügt *EDNS0 Padding* nach RFC 8467 hinzu und löst
  keine Namen außerhalb von Tor. `.onion` bleibt auf `127.0.0.1:5350`.
* Kein direkter Ausweichweg: fällt die Brücke, schlägt DNS geschlossen fehl.
  Watchdog und Aufgabe `AdGuardHome_Fortress_DoHBridge` starten sie neu.

Das Profil `privacy` beendet die Abhängigkeit von Quad9:

```text
Anwendung -> 127.0.0.1:53 (AdGuard Home)
          -> 127.0.0.1:5335 (rekursives Unbound)
          -> DNS-Wurzel -> TLD -> autoritativ
```

* **Unbound** lauscht nur auf Loopback, prüft DNSSEC von der Wurzel, nutzt
  qname minimisation und schreibt kein Abfrageprotokoll.
* **Ohne Dritte**: kein Zwischenresolver sieht das Muster; nur die autoritativen
  Server jeder Domain, was zur normalen Internetauflösung gehört.
* **Kosten**: mehr Latenz bei kalter Abfrage (mehrere Anfragen pro neuem Namen)
  und Abhängigkeit vom Ausgang 53/UDP. Der Cache von AdGuard Home fängt
  wiederholte Anfragen weiter ab.
* **Umschaltung**: `scripts/apply-dns-profile.ps1` schreibt nur den Block
  `FORTRESS-UPSTREAM`, prüft mit `AdGuardHome.exe --check-config` und nimmt bei
  Fehlern zurück. `-Profile tor` kehrt zur DoH-Brücke zurück; `-Profile privacy`
  nutzt Unbound auf 5335.

## Anti-Manipulations-Schicht

Die Festung geht davon aus, dass der Rechner durch opportunistische Malware
kompromittiert werden kann, nicht durch einen Angreifer mit voller Kernel-Kontrolle:

| Kontrolle | Skript | Wirkung |
|---|---|---|
| Schreibgeschützte ACL | `protect-fortress.ps1` | Benutzer schreiben weder Skripte noch Launcher oder Konfiguration |
| Dienstwiederherstellung | `protect-fortress.ps1` | `sc failure` startet AdGuardHome, tor, GoodbyeDPI und unbound neu |
| Watchdog mit Wiederholung | `install_fortress.ps1` | Wird er beendet, startet der Planer ihn in ≤ 5 min neu |
| Wächter | `watchdog-guard.ps1` | Repariert alle 10 min Heartbeat, Dienste, Regeln und Hashes |
| Integrität | `integrity-check.ps1` | SHA256-Manifest und wiederherstellbare Basiskopie |
| Eingehende Firewall | `protect-fortress.ps1` | Panel, SOCKS, Control, DNSPort und Unbound nach außen geschlossen |

Keine lokale Kontrolle stoppt einen böswilligen Administrator mit physischem
Zugriff; sie entfernen triviale Wege und hinterlassen Spuren in `guard.log`.


## Netz- und Tor-Härtung (2.1.0)

| Komponente | Skript | Funktion und Schutzmaßnahmen |
|---|---|---|
| Unterstützte Tor-Brücken | `scripts/tor-bridges.ps1` | Liest `ControlPort 9051` (migrierbar mit `-EnsureControl`) oder dauerhafte Ausgangsfehler (`firstFailureAt`); setzt `snowflake`/`obfs4` erst nach `tor.exe --verify-config` und Sicherung `.bak-bridges-*`. |
| Geprüfte Rotation | `scripts/rotate-upstream.ps1` | Testet Auflösung und DNSSEC-Bit `AD` auf `5336`/`5350`/`5335` (in `privacy` auf `5335` beschränkt), prüft YAML-Invarianten + `--check-config` und nimmt zurück, wenn Port `53` scheitert. Opt-in (`UPSTREAM_ROTATION=1`). |
| Opt-in externe Warnungen | `scripts/fortress-alerts.ps1` | Sendet nur Rechner, Stufe, Code, festen Text und UTC-Zeit per `ntfy` (`https://` oder Loopback) oder Telegram (TLS 1.2+), mit Rate-Limit `ALERT_MIN_INTERVAL`. Ohne DNS-Abfragen. |
| Linux-Anti-Leak | `scripts/linux/nftables-fortress.sh` | Isolierte Tabelle `inet fortress` mit numerischer Tor-UID (`--tor-uid N`), `--dry-run` und `--check` (`nft --check -f`), ohne `/etc/nftables.conf` automatisch zu ändern. |

## Passives Netz-IDS (Snort 2.9.x Win64)

Als optionale Schicht für periphere Sichtbarkeit unter Windows 11
(`scripts/setup-snort.ps1`) erfasst **Snort 2.9.x Win64** passiv auf der
physischen LAN-Schnittstelle über **Npcap** (`LoopbackSupport=1`), ohne Konflikt
mit `WinDivert` (GoodbyeDPI) und ohne Port `53` zu berühren:

- **Lokale Regeln (`config/local.rules`, 27 Regeln `SID 1000001`–`1000081`)**:
  erkennen Zugriff auf überwachte Domains, ICMP-Pings im LAN, Nmap-Scans
  (SYN/FIN/XMAS/NULL/Payload), SSH- (`:22`) und RDP-Versuche (`:3389`),
  DNS- (`:53`) oder DoT-Lecks (`:853`) außerhalb von AdGuard/Tor, lokalen
  Discovery-Verkehr (mDNS/LLMNR/NBT-NS) und WPAD-Angriffe.
- **Persistenz und Rotation**: Dienst `SnortIDS` über NSSM
  (`AppDirectory=C:\Snort\bin`, Abhängigkeit `npcap`), überwacht von
  `watchdog.ps1` und automatisch rotiert mit `scripts/snort-logrotate.ps1`.
- **Private Push-Benachrichtigungen (`scripts/snort-notify.ps1`)**: überwacht
  `C:\Snort\log\alert.ids` als Konto mit minimalen Rechten (`S-1-5-19`), schützt
  die `ntfy`-URL/Token mit hoher Entropie über Windows **DPAPI**
  (`C:\Snort\etc\notify.env`), bereinigt interne IPv4/IPv6-Adressen, nutzt
  *Rate-Limit* mit Burst-Gruppierung und sendet bevorzugt über Tor SOCKS5
  (`127.0.0.1:9050`).
- **Prüfung und Rücknahme**: `COMPROBAR_SNORT.cmd` / `verify_snort.ps1` und
  `revert_snort.ps1` (Details in
  [SNORT_WINDOWS_INTEGRATION.de.md](../SNORT_WINDOWS_INTEGRATION.de.md)).
