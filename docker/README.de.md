# Docker-Profil (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Der Kern der Festung unter Linux: **AdGuard Home + DoH/HTTP2-Brücke + Tor**, wobei DNS und Panel
**nur von `127.0.0.1` des Hosts** erreichbar sind.

## Start

```bash
cd docker
docker compose up -d --build
```

- Panel: <http://127.0.0.1:3000>.

> **Erstelle den Administrator vor dem ersten Start.** Mit `users: []`
> **deaktiviert**AdGuard Home**die Authentifizierung** (das antwortet
> `--check-config`), also bleibt das Panel ohne Login. Es lauscht nur auf
> `127.0.0.1`, aber schließe es trotzdem:
>
> ```bash
> htpasswd -bnBC 10 "" "dein_passwort" | tr -d ':\n'
> # füge den Hash in docker/AdGuardHome.yaml ein -> users: - name: admin / password: '...'
> ```
>
> Das Repository enthält absichtlich keine Standard-Zugangsdaten.
- DNS: `127.0.0.1:53` (UDP und TCP).

## Warum `0.0.0.0` innen und `127.0.0.1` außen

Das sind zwei verschiedene Schichten, und sie zu verwechseln ist der klassische
Fehler:

| Schicht | Was sie tut | Wert |
|---|---|---|
| Im Container | AdGuard lauscht auf allen Interfaces, damit der veröffentlichte Port ankommt | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| Auf dem Host | Docker veröffentlicht den Port nur auf Loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Würde es innen auf `127.0.0.1` lauschen, käme der von Docker weitergeleitete
Verkehr über das Container-Interface (`eth0`) und niemand würde antworten:
Panel und DNS blieben stumm. Und wäre das Host-Mapping `0.0.0.0:53`, würdest du
ungewollt DNS für das ganze Netz anbieten.

Deshalb nutzt dieses Profil `docker/AdGuardHome.yaml` (mit `0.0.0.0` +
`tor:9050`) und **nicht** `config/AdGuardHome.template.yaml`; das ist die

Daher nutzt dieses Profil `docker/AdGuardHome.yaml` mit gemeinsamem Netzwerk-Namespace (`network_mode: "service:tor"`) mit `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`) und garantiert null DNS-Leaks außerhalb von Tor mit `fallback_dns: []`.
Windows-Datei und lauscht auf Loopback.

## Unterschiede zur Windows-Installation

| Komponente | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH über Tor | Ja | Ja |
| DNSSEC | Ja | Ja |
| `.onion` über DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Selbstheilender Watchdog | Ja | Nein (`restart: unless-stopped`) |
| Netzwerk-Failsafe | Ja | Nein (Healthchecks + `restart`) |
| AI-Wächter / Köder | Ja | Nicht umgesetzt |
| GoodbyeDPI | Ja | Nicht anwendbar |

## Hinweise

- Der Proxy wird mit `http_proxy: socks5://tor:9050` gesetzt; den Namen `tor`
  löst das interne Docker-Netz auf. `127.0.0.1:9050` würde hier **nicht**
  funktionieren: in diesem Container wäre das AdGuard selbst.
- `AdGuardHome.yaml` wird mit Schreibzugriff eingebunden, weil AdGuard
  Konfigurationsänderungen sofort speichert (Filter, Regeln). Die Datei ist im
  Repository versioniert, du kannst den Diff also mit
  `git diff docker/AdGuardHome.yaml` prüfen.
- `tor-data` behält die Guards zwischen Neustarts; wenn du sie erneuern willst:
  `docker compose down -v` (löscht auch den AdGuard-Cache).
- Prüfungen:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
