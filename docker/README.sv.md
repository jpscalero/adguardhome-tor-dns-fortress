# Docker-profil (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Fästningens kärna på Linux: **AdGuard Home + DoH/HTTP2-brygga + Tor**, där DNS och panelen nås
**endast från `127.0.0.1` på värden**.

## Start

```bash
cd docker
docker compose up -d --build
```

- Panel: <http://127.0.0.1:3000>.

> **Skapa administratören före första starten.**Med `users: []`**stänger**
> AdGuard Home **av autentiseringen** (det är vad `--check-config` svarar), så
> panelen blir utan inloggning. Den lyssnar bara på `127.0.0.1`, men stäng den
> ändå:
>
> ```bash
> htpasswd -bnBC 10 "" "ditt_lösenord" | tr -d ':\n'
> # klistra in hashen i docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> Repot innehåller medvetet inga standarduppgifter.
- DNS: `127.0.0.1:53` (UDP och TCP).

## Varför `0.0.0.0` inuti och `127.0.0.1` utanför

Det är två olika lager, och att blanda ihop dem är det klassiska felet:

| Lager | Vad det gör | Värde |
|---|---|---|
| I containern | AdGuard lyssnar på alla gränssnitt så att den publicerade porten når fram | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| På värden | Docker publicerar porten bara på loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Om den lyssnade på `127.0.0.1` inuti skulle trafiken som Docker vidarebefordrar
komma in via containerns gränssnitt (`eth0`) och ingen skulle svara: panelen och
DNS skulle bli tysta. Och om värdmappningen var `0.0.0.0:53` skulle du ovetande
servera DNS till hela nätet.

Därför använder profilen `docker/AdGuardHome.yaml` (med `0.0.0.0` + `tor:9050`)
och **inte** `config/AdGuardHome.template.yaml`, som är Windows-filen och lyssnar

Därför använder denna profil `docker/AdGuardHome.yaml` med delad nätverksnamnrymd (`network_mode: "service:tor"`) med `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), vilket garanterar noll DNS-läckor utanför Tor och `fallback_dns: []`.
på loopback.

## Skillnader mot Windows-installationen

| Komponent | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH över Tor | Ja | Ja |
| DNSSEC | Ja | Ja |
| `.onion` via DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Självläkande watchdog | Ja | Nej (`restart: unless-stopped`) |
| Nätverks-failsafe | Ja | Nej (healthchecks + `restart`) |
| Sentinel AI / lockbete | Ja | Inte implementerat |
| GoodbyeDPI | Ja | Gäller inte |

## Anteckningar

- Proxyn ställs in med `http_proxy: socks5://tor:9050`; namnet `tor` löses av
  Dockers interna nät. `127.0.0.1:9050` skulle **inte** fungera här: inuti den
  här containern vore det AdGuard själv.
- `AdGuardHome.yaml` monteras med skrivrätt eftersom AdGuard sparar
  konfigurationsändringar direkt (filter, regler). Den versionshanteras i repot,
  så du kan se diffen med `git diff docker/AdGuardHome.yaml`.
- `tor-data` behåller guards mellan omstarter; om du vill förnya dem:
  `docker compose down -v` (raderar även AdGuards cache).
- Kontroller:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
