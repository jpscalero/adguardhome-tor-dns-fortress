# Profilo Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Nucleo della fortezza su Linux: **AdGuard Home + ponte DoH/HTTP2 + Tor**, con DNS e pannello
accessibili **solo da `127.0.0.1` dell'host**.

## Avvio

```bash
cd docker
docker compose up -d --build
```

- Pannello: <http://127.0.0.1:3000>.

> **Prima del primo avvio, crea l'amministratore.** Con `users: []` AdGuard Home
> **disattiva l'autenticazione** (è ciò che risponde `--check-config`), quindi il
> pannello resta senza login. Ascolta solo su `127.0.0.1`, ma chiudilo comunque:
>
> ```bash
> htpasswd -bnBC 10 "" "tua_password" | tr -d ':\n'
> # incolla l'hash in docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> Il repository non include credenziali predefinite, di proposito.
- DNS: `127.0.0.1:53` (UDP e TCP).

## Perché `0.0.0.0` dentro e `127.0.0.1` fuori

Sono due livelli diversi e confonderli è l'errore classico:

| Livello | Cosa fa | Valore |
|---|---|---|
| Dentro il container | AdGuard ascolta su tutte le interfacce così la porta pubblicata arriva | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| Sull'host | Docker pubblica la porta solo su loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Se ascoltasse su `127.0.0.1` all'interno, il traffico inoltrato da Docker
entrerebbe dall'interfaccia del container (`eth0`) e nessuno risponderebbe:
pannello e DNS resterebbero muti. E se il mapping dell'host fosse `0.0.0.0:53`,
serviresti DNS a tutta la rete senza volerlo.

Per questo il profilo usa `docker/AdGuardHome.yaml` (con `0.0.0.0` + `tor:9050`)
e **non** `config/AdGuardHome.template.yaml`, che è quello di Windows e ascolta

Per questo il profilo usa `docker/AdGuardHome.yaml` condividendo il namespace di rete (`network_mode: "service:tor"`) con `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`), garantendo zero perdite DNS fuori da Tor e `fallback_dns: []`.
su loopback.

## Differenze con l'installazione Windows

| Componente | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH su Tor | Sì | Sì |
| DNSSEC | Sì | Sì |
| `.onion` via DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Watchdog autoriparante | Sì | No (`restart: unless-stopped`) |
| Failsafe di rete | Sì | No (healthchecks + `restart`) |
| Sentinella AI / esca | Sì | Non implementato |
| GoodbyeDPI | Sì | Non si applica |

## Note

- Il proxy si configura con `http_proxy: socks5://tor:9050`; il nome `tor` lo
  risolve la rete interna di Docker. `127.0.0.1:9050` **non** funzionerebbe qui:
  dentro questo container sarebbe AdGuard stesso.
- `AdGuardHome.yaml` è montato in scrittura perché AdGuard salva subito le
  modifiche di configurazione (filtri, regole). È versionato nel repository,
  quindi puoi vedere il diff con `git diff docker/AdGuardHome.yaml`.
- `tor-data` conserva le guard tra i riavvii; se vuoi rinnovarle:
  `docker compose down -v` (cancella anche la cache di AdGuard).
- Verifiche:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
