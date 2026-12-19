# Profil Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Rdzeń twierdzy w systemie Linux: **AdGuard Home + most DoH/HTTP2 + Tor**, z DNS i panelem
dostępnymi **tylko z `127.0.0.1` hosta**.

## Uruchomienie

```bash
cd docker
docker compose up -d --build
```

- Panel: <http://127.0.0.1:3000>.

> **Przed pierwszym uruchomieniem utwórz administratora.** Przy `users: []`
> AdGuard Home **wyłącza uwierzytelnianie** (to odpowiada `--check-config`),
> więc panel zostaje bez logowania. Nasłuchuje tylko na `127.0.0.1`, ale i tak
> go zamknij:
>
> ```bash
> htpasswd -bnBC 10 "" "twoje_haslo" | tr -d ':\n'
> # wklej hash do docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> Repozytorium celowo nie zawiera domyślnych danych logowania.
- DNS: `127.0.0.1:53` (UDP i TCP).

## Dlaczego `0.0.0.0` wewnątrz, a `127.0.0.1` na zewnątrz

To dwie różne warstwy, a ich mieszanie to klasyczny błąd:

| Warstwa | Co robi | Wartość |
|---|---|---|
| W kontenerze | AdGuard nasłuchuje na wszystkich interfejsach, żeby publikowany port docierał | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| Na hoście | Docker publikuje port tylko na loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Gdyby wewnątrz nasłuchiwał na `127.0.0.1`, ruch przekazywany przez Dockera
wchodziłby przez interfejs kontenera (`eth0`) i nikt by nie odpowiedział: panel
i DNS byłyby głuche. A gdyby mapowanie hosta było `0.0.0.0:53`, serwowałbyś DNS
całej sieci bez potrzeby.

Dlatego ten profil używa `docker/AdGuardHome.yaml` (z `0.0.0.0` + `tor:9050`),
a **nie** `config/AdGuardHome.template.yaml`, który jest dla Windows i nasłuchuje

Dlatego ten profil używa `docker/AdGuardHome.yaml`, współdzieląc przestrzeń nazw sieci (`network_mode: "service:tor"`) z `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), zapewniając brak wycieków DNS poza Tor i `fallback_dns: []`.
na loopback.

## Różnice względem instalacji w Windows

| Komponent | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH przez Tor | Tak | Tak |
| DNSSEC | Tak | Tak |
| `.onion` przez DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Samonaprawiający watchdog | Tak | Nie (`restart: unless-stopped`) |
| Failsafe sieci | Tak | Nie (healthchecks + `restart`) |
| Sentinel AI / wabik | Tak | Nie zaimplementowano |
| GoodbyeDPI | Tak | Nie dotyczy |

## Uwagi

- Proxy ustawia się przez `http_proxy: socks5://tor:9050`; nazwę `tor` rozwiązuje
  wewnętrzna sieć Dockera. `127.0.0.1:9050` **nie** zadziała tutaj: w tym
  kontenerze to byłby sam AdGuard.
- `AdGuardHome.yaml` jest montowany z zapisem, bo AdGuard od razu zapisuje zmiany
  konfiguracji (filtry, reguły). Jest wersjonowany w repozytorium, więc możesz
  sprawdzić diff przez `git diff docker/AdGuardHome.yaml`.
- `tor-data` zachowuje guardy między restartami; jeśli chcesz je odnowić:
  `docker compose down -v` (usuwa też cache AdGuarda).
- Sprawdzenia:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
