# Realtidsanalysator

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` övervakar DNS-fästningen varje minut och reparerar kända
fel. Den skickar ingen e-post, öppnar inga egna utgående anslutningar och
innehåller inga inloggningsuppgifter.

## Vad den kontrollerar

| Område | Kontroll |
|---|---|
| Tjänster | `AdGuardHome`, `tor` och `GoodbyeDPI` |
| Lokal DNS | Verklig fråga till `127.0.0.1:53` via UDP och TCP |
| Tor | SOCKS `9050` och DNSPort `5350` |
| Brygga 5336 | Endast om `AdGuardHome.yaml` anger den som upstream |
| System | Adapter utanför loopback med `127.0.0.1`, IPv6 och anti-läckageregler |
| Drift | Watchdog-heartbeat, CPU, RAM och ledigt utrymme på `C:` |
| Läckage | AdGuards anslutningar till 53/443/853 utanför loopback |

## Automatiska reparationer

Analysatorn gör bara begränsade ändringar och loggar varje ändring:

- Startar stoppade tjänster.
- Sätter tillbaka `127.0.0.1` på adaptrar som har tappat den.
- Aktiverar brandväggsreglerna `AdGuard_Block_*` igen.
- Om bryggan 5336 är konfigurerad men trasig och `5350` svarar, byter den
  upstream till `127.0.0.1:5350` med säkerhetskopia och `--check-config`.
- Efter två cykler med DNS nere startar den om AdGuard med fem minuters väntetid
  för att undvika en loop.
- Rensar DNS-cachen i slutet.

Den ändrar inte `protection_enabled`, aktiverar inte Safe Browsing, rör inte
filterlistorna och stänger inte av brandväggen.

## Status och körning

```powershell
# En manuell körning
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Bara analys, utan reparation
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

Uppgiften `AdGuardHome_Fortress_Analyzer` körs varje minut med aktuellt konto i
S4U, dolt fönster, en instans och fem minuters tidsgräns. Installationsprogrammet
registrerar den och avinstallationsprogrammet tar bort den.

Filer:

| Sökväg | Innehåll |
|---|---|
| `data/analyzer-state.json` | Senaste status, händelser, mätvärden och reparationer |
| `data/analyzer-events.jsonl` | Historik över larm och reparationer |
| `analyzer.log` | Logg med rotation vid 2 MB |

Statusen innehåller inga lösenord och inget innehåll från DNS-frågor.

## När den skriver ett larm

- Första cykeln efter installation eller efter statusbyte.
- Statusbyte (`healthy`/`degraded`).
- Ändring i listan över händelser eller varningar.
- Påminnelse var 30:e minut om statusen inte ändras.

Larmen stannar i `data/analyzer-events.jsonl`; de levereras inte till någon
brevlåda. Ett fel vid loggning stoppar varken reparationen eller analysen.

## Gränser

- Analysatorn ersätter inte SIEM, EDR eller extern övervakning. Är datorn av
  finns ingen analys.
- Den kan starta om tjänster. Om du felsöker, använd `-NoRepair` för att
  observera utan att ingripa.
- Upstream-ändringar valideras med `AdGuardHome.exe --check-config` och rullas
  tillbaka om YAML inte är giltig.

## Återställning

```powershell
# Stoppa och ta bort analysatorns uppgift
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

Det fullständiga avinstallationsprogrammet tar redan bort uppgiften. Ta inte bort
`AdGuardHome.yaml` eller anti-läckaggreglerna för att ”gå tillbaka”: använd
`scripts\uninstall_fortress.ps1`.
