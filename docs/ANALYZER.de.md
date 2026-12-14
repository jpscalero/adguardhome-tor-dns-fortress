# Echtzeit-Analysator

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` beobachtet die DNS-Festung jede Minute und repariert
bekannte Fehler. Er sendet keine E-Mail, öffnet keine eigenen ausgehenden
Verbindungen und enthält keine Zugangsdaten.

## Was er prüft

| Bereich | Prüfung |
|---|---|
| Dienste | `AdGuardHome`, `tor` und `GoodbyeDPI` |
| Lokales DNS | Echte Abfrage an `127.0.0.1:53` per UDP und TCP |
| Tor | SOCKS `9050` und DNSPort `5350` |
| Brücke 5336 | Nur wenn `AdGuardHome.yaml` sie als Upstream nennt |
| System | Nicht-Loopback-Adapter mit `127.0.0.1`, IPv6 und Anti-Leak-Regeln |
| Betrieb | Heartbeat des Watchdogs, CPU, RAM und freier Platz auf `C:` |
| Lecks | Verbindungen von AdGuard zu 53/443/853 außerhalb von Loopback |

## Automatische Reparaturen

Der Analysator führt nur begrenzte Änderungen aus und protokolliert jede davon:

- Startet gestoppte Dienste.
- Setzt `127.0.0.1` auf Adaptern wieder, die es verloren haben.
- Aktiviert die Firewall-Regeln `AdGuard_Block_*` wieder.
- Wenn die Brücke 5336 konfiguriert, aber defekt ist und `5350` antwortet,
  wechselt er den Upstream auf `127.0.0.1:5350` mit Sicherung und Prüfung
  `--check-config`.
- Nach zwei Zyklen mit ausgefallenem DNS startet er AdGuard mit fünf Minuten
  Abkühlzeit neu, um keine Schleife zu erzeugen.
- Leert am Ende den DNS-Cache.

Er ändert `protection_enabled` nicht, aktiviert kein Safe Browsing, berührt keine
Filterlisten und deaktiviert die Firewall nicht.

## Status und Ausführung

```powershell
# Ein manueller Durchlauf
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Nur analysieren, nicht reparieren
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

Die Aufgabe `AdGuardHome_Fortress_Analyzer` läuft jede Minute mit dem aktuellen
Konto in S4U, verstecktem Fenster, nur einer Instanz und einem Zeitlimit von fünf
Minuten. Der Installer richtet sie ein, der Deinstaller entfernt sie.

Dateien:

| Pfad | Inhalt |
|---|---|
| `data/analyzer-state.json` | Letzter Status, Vorfälle, Messwerte und Reparaturen |
| `data/analyzer-events.jsonl` | Verlauf der Warnungen und Reparaturen |
| `analyzer.log` | Protokoll mit Rotation bei 2 MB |

Der Status enthält keine Passwörter und keine Inhalte der DNS-Abfragen.

## Wann er eine Warnung schreibt

- Erster Zyklus nach der Installation oder nach einem Statuswechsel.
- Wechsel des Status (`healthy`/`degraded`).
- Änderung in der Liste der Vorfälle oder Hinweise.
- Erinnerung alle 30 Minuten, wenn sich der Status nicht ändert.

Die Warnungen bleiben in `data/analyzer-events.jsonl`; sie gehen an kein
Postfach. Ein Fehler beim Schreiben des Ereignisses stoppt weder die Reparatur
noch die Analyse.

## Grenzen

- Der Analysator ersetzt kein SIEM, kein EDR und keine externe Überwachung. Ist
  der Computer aus, gibt es keine Analyse.
- Er kann Dienste neu starten. Wenn Sie einen Fehler untersuchen, nutzen Sie
  `-NoRepair`, um ohne Eingriff zu beobachten.
- Änderungen am Upstream werden mit `AdGuardHome.exe --check-config` geprüft und
  zurückgenommen, wenn die YAML ungültig ist.

## Rücknahme

```powershell
# Aufgabe des Analysators stoppen und löschen
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

Der vollständige Deinstaller entfernt die Aufgabe bereits. Löschen Sie weder
`AdGuardHome.yaml` noch die Anti-Leak-Regeln, um „zurückzugehen“: nutzen Sie
`scripts\uninstall_fortress.ps1`.
