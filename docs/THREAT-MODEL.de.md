# Bedrohungsmodell

[English](THREAT-MODEL.en.md) · [Español](THREAT-MODEL.md) · [Français](THREAT-MODEL.fr.md) · [Deutsch](THREAT-MODEL.de.md) · [Português](THREAT-MODEL.pt.md) · [Italiano](THREAT-MODEL.it.md) · [Polski](THREAT-MODEL.pl.md) · [Русский](THREAT-MODEL.ru.md) · [中文](THREAT-MODEL.zh.md) · [العربية](THREAT-MODEL.ar.md) · [Ελληνικά](THREAT-MODEL.el.md) · [Svenska](THREAT-MODEL.sv.md)

## Zu schützende Werte

| Wert | Speicherort | Auswirkung bei Offenlegung |
|---|---|---|
| Passwort des AdGuard-Panels | `config/.env` | Vollständige Kontrolle über das DNS des Netzwerks |
| Gemini-API-Schlüssel | `config/.env` | Ausgaben und Anfragen in Ihrem Namen |
| Salz der Domain-Hashes | `data/ai_salt.txt` | Wörterbuch-Rückführung der gesendeten Hashes |
| Abfrageverlauf | `data/`, `logs/` | Vollständiges Surfprofil |
| Öffentliche IP | Außerhalb des Geräts | Identitätskorrelation |

## Gegner

| Gegner | Fähigkeit | Was die Fortress tut |
|---|---|---|
| ISP mit DPI | Sieht Metadaten, kann per SNI/DNS blockieren | DoH über Tor + GoodbyeDPI |
| Drittanbieter-Resolver | Sieht Abfragen, wenn er im Klartext genutzt wird | Profil `tor`: Quad9 DoH über die lokale Brücke und SOCKS5 (ohne Direktverbindung); Profil `privacy`: eigener rekursiver Unbound |
| Lokale Malware ohne Rechte | Liest Benutzerdateien, startet Prozesse | ACL der `.env`, Firewall-Regeln, Sentinel |
| Lokale Malware mit Administratorrechten | Alles | ACL, Dienstwiederherstellung, Watchdog mit Wiederholung, Wächter, SHA256-Integrität und eingehende Firewall. **Nicht unbesiegbar**: siehe `LIMITS.md` |
| Besuchte Website | Sieht Sitzung, Cookies, Fingerprint | Einheitlicher Fingerprint (RFP), isolierte Cookies und WebRTC aus; eine angemeldete Sitzung identifiziert weiterhin |
| Gepackte System-App | Liest Dateien mit geerbter ACL | Die SID `S-1-15-3-...` wird aus der `.env` entfernt |
| LAN-Aufklärung oder DNS-Leaks | Nmap-Scan, SSH/RDP, WPAD, mDNS/LLMNR oder `:53`/`:853`-Leak | LLMNR/NBT-NS/WPAD-Härtung + passive Snort-IDS-Erkennung (`config/local.rules`) mit gedrosselter Warnung über Tor |
| Netzwerkbeobachter im Gebäude | Verkehrsmuster | Tor-Padding; Latenz nicht verbergbar |

## Angriffsfläche des Projekts selbst

1. **Geplante Aufgaben mit SYSTEM**: Sie führen PowerShell von einem festen Pfad aus. Wenn
   ein Benutzer ohne Rechte in `C:\AdGuardHome` schreiben kann, kann er Rechte ausweiten.
   Minderung: Installation in einem Pfad mit Administrator-ACL.
2. **`.vbs`/`.cmd`-Launcher**: Sie lösen relative Pfade auf; eine neben dem Launcher
   platzierte `.cmd` würde ausgeführt. Minderung: Vorrang für absolute Pfade und
   Existenzprüfung vor der Ausführung.
3. **Lokale API von AdGuard Home**: hört auf `127.0.0.1` mit Basic Auth. Jeder
   lokale Prozess, der die `.env` liest, kontrolliert das DNS. Minderung: eingeschränkte ACL.
4. **Sentinel**: die einzige Komponente, die außerhalb von Tor mit dem Internet spricht.
   Minderung: `AI_MODE=aggregate` als Standard, `off` für null Ausgaben und `local`
   für Ollama.
5. **`icacls /restore`**: Wird die ACL-Sicherung manipuliert, kann der Zugriff erweitert werden.
   Minderung: Die Sicherung liegt in `C:\AdGuardHome\config` mit demselben
   Ordnerschutz.

## Annahmen

- Das Gerät ist nicht mit Administratorrechten kompromittiert.
- Der Benutzer installiert von einem Administratorkonto und teilt dieses Konto nicht.
- Die Binärdateien von AdGuard Home und Tor stammen aus ihren offiziellen Quellen.
- Die Systemuhr ist korrekt (DNSSEC und TLS hängen davon ab).

## Nicht im Geltungsbereich

- Anonymität gegenüber der besuchten Website.
- Schutz vor einem globalen Gegner, der den Verkehr an den Enden des Tor-Netzwerks
  korreliert (Ende-zu-Ende-Angriff).
- Zensur, die Tor, DoH und GoodbyeDPI gleichzeitig blockiert: In diesem Szenario müssen
  Bridges genutzt werden (`config/torrc.template`).
