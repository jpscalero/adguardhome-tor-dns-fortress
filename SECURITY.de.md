# Sicherheitsrichtlinie

[English](SECURITY.en.md) · [Español](SECURITY.md) · [Français](SECURITY.fr.md) · [Deutsch](SECURITY.de.md) · [Português](SECURITY.pt.md) · [Italiano](SECURITY.it.md) · [Polski](SECURITY.pl.md) · [Русский](SECURITY.ru.md) · [中文](SECURITY.zh.md) · [العربية](SECURITY.ar.md) · [Ελληνικά](SECURITY.el.md) · [Svenska](SECURITY.sv.md)

## Unterstützte Versionen

| Version | Unterstützung |
|---|---|
| 2.2.x | Ja (`Latest`) |
| 2.0.x - 2.1.x | Nur kritische Korrekturen |
| 1.x | Nein |

## So melden Sie eine Schwachstelle

Öffnen Sie kein öffentliches Ticket mit ausnutzbaren Details. Nutzen Sie den privaten Hinweis (`Security > Report a vulnerability`) und nennen Sie Reproduktionsschritte, Auswirkung und betroffene Version. Wir antworten in der Regel innerhalb von 72 Arbeitsstunden.

Wenn Sie ein DNS-Leck, eine ACL-Umgehung oder Codeausführung finden, veröffentlichen Sie es nicht vor einem Patch. Wenden Sie sofort diese Maßnahmen an:

1. Deaktivieren Sie die Portweiterleitung des Routers auf diesen Computer.
2. Prüfen Sie, dass `config/.env` nur für Administratoren und SYSTEM lesbar ist.
3. Führen Sie `COMPROBAR.cmd` aus und sichern Sie `logs/` vor Konfigurationsänderungen.

## Designprinzipien

- **Fail-closed als Standard**: Ist Tor nicht verfügbar, nutzt das Profil `tor` kein öffentliches DNS; `fallback_dns: []` und die Auflösung erfolgt über `127.0.0.1:9050` (SOCKS5) durch die lokale DoH-Brücke. Mit `privacy` löst Unbound rekursiv mit `qname-minimisation` auf.
- **Minimale Rechte**: Dienste laufen unter eigenen Konten, SYSTEM-Aufgaben starten nur Skripte mit Administrator-ACL und das Panel lauscht auf `127.0.0.1`.
- **Geheimnisse außerhalb von Git**: `config/.env` speichert Zugangsdaten und Schlüssel und wird nie versioniert. Erneuern Sie `TOR_CONTROL_PASSWORD`, `ADGUARD_PASSWORD` und `GEMINI_API_KEY` bei Verdacht auf Offenlegung.

## Umfang und Grenzen

Dieses Projekt verringert passive Überwachung und DNS-Hijacking, ist aber keine absolute Anonymität. Nicht im Umfang:

- Angreifer mit lokalen Administratorrechten oder physischem Zugang zum Computer.
- Vom Benutzer offengelegte Zugangsdaten (etwa `ADGUARD_PASSWORD`, `GEMINI_API_KEY` oder `TOR_CONTROL_PASSWORD` in einen Chat eingefügt).
- Websites, die Ihre angemeldete Sitzung mit Ihrer Identität verknüpfen.
- Gepackte Apps mit geerbten Zugriffsrechten auf `data/` oder `logs/`.
- Fehler in Router-Firmware, Drittanbieter-VPNs oder Browsern ohne Isolierung.

Ausführliche Grenzen und das Bedrohungsmodell stehen in `docs/LIMITS.de.md` und `docs/THREAT-MODEL.de.md`.

## Zusage zur koordinierten Offenlegung

- Wir bestätigen den Eingang innerhalb von höchstens 3 Arbeitstagen.
- Wir erstellen einen Patch und einen Regressionstest, bevor Details veröffentlicht werden.
- Wir nennen den Forscher auf Wunsch, es sei denn, er bevorzugt Anonymität.
- Wir veröffentlichen Hinweis und Patch unter der Projektlizenz (`LICENSE`).
