# Docker Profile (Linux)

[English](README.en.md) · [Español](README.md)

The core of the fortress on Linux: **AdGuard Home + Tor**, with DNS and the panel
reachable **only from the host's `127.0.0.1`**.

## Start

```bash
cd docker
docker compose up -d --build
```

- Panel: <http://127.0.0.1:3000>.

> **Create the administrator before the first start.** With `users: []` AdGuard
> Home **disables authentication** (that is what `--check-config` reports), so
> the panel is left without a login. It only listens on `127.0.0.1`, but close it
> anyway:
>
> ```bash
> htpasswd -bnBC 10 "" "your_password" | tr -d ':\n'
> # paste the hash into docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> The repository intentionally ships no default credentials.
- DNS: `127.0.0.1:53` (UDP and TCP).

## Why `0.0.0.0` inside and `127.0.0.1` outside

These are two different layers, and confusing them is the classic mistake:

| Layer | What it does | Value |
|---|---|---|
| Inside the container | AdGuard listens on all its interfaces so the published port reaches it | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| On the host | Docker publishes the port on loopback only | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

If it listened on `127.0.0.1` inside, traffic forwarded by Docker would arrive on
the container interface (`eth0`) and nobody would answer: the panel and DNS would
be mute. And if the host mapping were `0.0.0.0:53`, you would be serving DNS to
the whole network by accident.

That is why this profile uses `docker/AdGuardHome.yaml` (with `0.0.0.0` +
`tor:9050`) and **not** `config/AdGuardHome.template.yaml`, which is the Windows
one and listens on loopback.

## Differences from the Windows installation

| Component | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH over Tor | Yes | Yes |
| DNSSEC | Yes | Yes |
| `.onion` via DNSPort | `127.0.0.1:5350` | `tor:5350` |
| Self-healing watchdog | Yes | No (`restart: unless-stopped`) |
| Network failsafe | Yes | No (healthchecks + `restart`) |
| AI Sentinel / decoy | Yes | Not implemented |
| GoodbyeDPI | Yes | Not applicable |

## Notes

- The proxy is configured with `http_proxy: socks5://tor:9050`; the name `tor` is
  resolved by Docker's internal network. `127.0.0.1:9050` would **not** work
  here: inside this container it would be AdGuard itself.
- `AdGuardHome.yaml` is mounted read-write because AdGuard saves configuration
  changes on the fly (filters, rules). It is versioned in the repo, so you can
  review the diff with `git diff docker/AdGuardHome.yaml`.
- `tor-data` keeps the guards across restarts; if you want to rotate them:
  `docker compose down -v` (this also deletes AdGuard's cache).
- Checks:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
