# Sicherheitsrichtlinie

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Unterstützte Versionen

| Version | Unterstützt |
| ------- | ------------------ |
| 2.x     | :white_check_mark: |
| 1.0.x   | Nur kritische Fehlerbehebungen |
| < 1.0   | :x:                |

## Melden einer Schwachstelle

Das Projekt AdGuard Home DNS Fortress nimmt die Sicherheit seiner Datenschutz- und Anti-Zensur-Pipeline sehr ernst.

Wenn Sie eine Sicherheitslücke, ein DNS-Leck, einen Umgehungsmechanismus oder die Offenlegung von Anmeldedaten entdecken:

1. **Öffnen Sie KEIN** öffentliches Issue auf GitHub.
2. Melden Sie die Schwachstelle privat über [GitHub Security Advisories](https://github.com/jpscalero/adguardhome-tor-dns-fortress/security/advisories/new) oder indem Sie den Repository-Betreuer kontaktieren.
3. Geben Sie detaillierte Schritte zur Reproduktion an, einschließlich PowerShell/Node.js-Version, Windows-Build und relevanter Logauszüge (Anmeldedaten und IPs geschwärzt).

### Prinzipien der Sicherheitsarchitektur

- **Keine unverschlüsselten DNS-Lecks**: Der gesamte ausgehende Upstream-Verkehr muss über Tor SOCKS5 oder verschlüsselte Protokolle (DoH, DoT, DoQ) getunnelt werden.
- **Nicht-destruktive Windows-Integration**: Wir deaktivieren keine zentralen Windows-Dienste und verändern keine geschützten DLL-Zuordnungen des Systems.
- **Keine Geheimnisse im Repository**: Es werden keine Anmeldedaten, privaten Schlüssel oder persönlichen Tokens in die Versionsverwaltung eingecheckt.

## Geltungsbereich

Als Schwachstellen dieses Projekts gelten:

- unerwünschte Codeausführung über die Skripte oder Launcher;
- Offenlegung von Anmeldedaten (`ADGUARD_PASSWORD`, `GEMINI_API_KEY`, Hash-Salz);
- DNS-Lecks, deren Verhinderung die Dokumentation behauptet;
- Rechteausweitung über die geplanten Aufgaben oder die Dienste;
- lokale Dienstverweigerung durch den Watchdog oder den Failsafe.

**Nicht im Geltungsbereich**: Schwachstellen in AdGuard Home, Tor oder GoodbyeDPI (melden Sie diese bei den jeweiligen Projekten) und Konfigurationsentscheidungen, die in `docs/LIMITS.md` dokumentiert sind.

## Unterstützte Versionen

| Version | Unterstützung |
| --- | --- |
| 2.x | Ja |
| 1.0.x | Nur kritische Fehlerbehebungen |

## Verpflichtungen

- Bestätigung innerhalb von 72 Stunden.
- Es wird kein öffentliches Issue eröffnet, bis eine Korrektur oder Minderung vorliegt.
- Der Melder wird genannt, sofern er nichts anderes verlangt.
- Dieses Projekt wird gemeinnützig und ohne Gewährleistung betrieben (siehe `LICENSE`).
