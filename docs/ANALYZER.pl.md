# Analizator w czasie rzeczywistym

[English](ANALYZER.en.md) · [Español](ANALYZER.md) · [Français](ANALYZER.fr.md) · [Deutsch](ANALYZER.de.md) · [Português](ANALYZER.pt.md) · [Italiano](ANALYZER.it.md) · [Polski](ANALYZER.pl.md) · [Русский](ANALYZER.ru.md) · [中文](ANALYZER.zh.md) · [العربية](ANALYZER.ar.md) · [Ελληνικά](ANALYZER.el.md) · [Svenska](ANALYZER.sv.md)

`fortress-analyzer.ps1` obserwuje fortecę DNS co minutę i naprawia znane awarie.
Nie wysyła poczty, nie otwiera własnych połączeń wychodzących i nie zawiera
danych logowania.

## Co sprawdza

| Obszar | Sprawdzenie |
|---|---|
| Usługi | `AdGuardHome`, `tor` i `GoodbyeDPI` |
| Lokalny DNS | Rzeczywiste zapytanie do `127.0.0.1:53` przez UDP i TCP |
| Tor | SOCKS `9050` i DNSPort `5350` |
| Most 5336 | Tylko jeśli `AdGuardHome.yaml` wskazuje go jako upstream |
| System | Adaptery inne niż loopback z `127.0.0.1`, IPv6 i reguły anti-leak |
| Działanie | Heartbeat watchdoga, CPU, RAM i wolne miejsce na `C:` |
| Wycieki | Połączenia AdGuarda do 53/443/853 poza loopback |

## Automatyczne naprawy

Analizator stosuje tylko ograniczone zmiany i zapisuje każdą z nich:

- Uruchamia zatrzymane usługi.
- Przywraca `127.0.0.1` na adapterach, które go utraciły.
- Włącza ponownie reguły zapory `AdGuard_Block_*`.
- Jeśli most 5336 jest skonfigurowany, ale uszkodzony, a `5350` odpowiada,
  zmienia upstream na `127.0.0.1:5350` z kopią zapasową i walidacją
  `--check-config`.
- Po dwóch cyklach z niedziałającym DNS restartuje AdGuarda z pięciominutowym
  odstępem, aby nie wejść w pętlę.
- Na końcu czyści pamięć podręczną DNS.

Nie zmienia `protection_enabled`, nie włącza Safe Browsing, nie dotyka list
filtrów i nie wyłącza zapory.

## Stan i uruchamianie

```powershell
# Jedno ręczne uruchomienie
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once

# Tylko analiza, bez naprawy
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\fortress-analyzer.ps1 -Once -NoRepair
```

Zadanie `AdGuardHome_Fortress_Analyzer` uruchamia się co minutę na bieżącym
koncie w S4U, w ukrytym oknie, jako jedna instancja i z limitem pięciu minut.
Instalator je rejestruje, a deinstalator usuwa.

Pliki:

| Ścieżka | Zawartość |
|---|---|
| `data/analyzer-state.json` | Ostatni stan, zdarzenia, metryki i naprawy |
| `data/analyzer-events.jsonl` | Historia alertów i napraw |
| `analyzer.log` | Log z rotacją przy 2 MB |

Stan nie zawiera haseł ani treści zapytań DNS.

## Kiedy zapisuje alert

- Pierwszy cykl po instalacji lub po zmianie stanu.
- Zmiana stanu (`healthy`/`degraded`).
- Zmiana na liście zdarzeń lub ostrzeżeń.
- Przypomnienie co 30 minut, jeśli stan się nie zmienia.

Alerty zostają w `data/analyzer-events.jsonl`; nie są wysyłane do żadnej
skrzynki. Błąd zapisu zdarzenia nie zatrzymuje naprawy ani analizy.

## Ograniczenia

- Analizator nie zastępuje SIEM, EDR ani monitoringu zewnętrznego. Jeśli komputer
  jest wyłączony, nie ma analizy.
- Może restartować usługi. Jeśli diagnozujesz awarię, użyj `-NoRepair`, aby
  obserwować bez ingerencji.
- Zmiany upstream są sprawdzane przez `AdGuardHome.exe --check-config` i
  wycofywane, jeśli YAML jest nieprawidłowy.

## Wycofanie

```powershell
# Zatrzymanie i usunięcie zadania analizatora
Stop-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -ErrorAction SilentlyContinue
Unregister-ScheduledTask -TaskName AdGuardHome_Fortress_Analyzer -Confirm:$false
```

Pełny deinstalator usuwa zadanie. Nie usuwaj `AdGuardHome.yaml` ani reguł
anti-leak, aby „wrócić”: użyj `scripts\uninstall_fortress.ps1`.
