# Perfil Docker (Linux)

[English](README.en.md) · [Español](README.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Português](README.pt.md) · [Italiano](README.it.md) · [Polski](README.pl.md) · [Русский](README.ru.md) · [中文](README.zh.md) · [العربية](README.ar.md) · [Ελληνικά](README.el.md) · [Svenska](README.sv.md)

Núcleo de la fortaleza en Linux: **AdGuard Home + puente DoH/HTTP2 + Tor**, con el DNS y el panel
accesibles **solo desde `127.0.0.1` del host**.

## Arranque

```bash
cd docker
docker compose up -d --build
```

- Panel: <http://127.0.0.1:3000>.

> **Antes del primer arranque, crea el administrador.** Con `users: []` AdGuard
> Home **desactiva la autenticación** (es lo que responde `--check-config`), así
> que el panel queda sin login. Solo escucha en `127.0.0.1`, pero ciérralo:
>
> ```bash
> htpasswd -bnBC 10 "" "tu_contrasena" | tr -d ':
'
> # pega el hash en docker/AdGuardHome.yaml -> users: - name: admin / password: '...'
> ```
>
> El repositorio no incluye credenciales por defecto a propósito.
- DNS: `127.0.0.1:53` (UDP y TCP).

## Por qué `0.0.0.0` dentro y `127.0.0.1` fuera

Son dos capas distintas y confundirlas es el error clásico:

| Capa | Qué hace | Valor |
|---|---|---|
| Dentro del contenedor | AdGuard escucha en todas sus interfaces para que el puerto publicado llegue | `http.address: 0.0.0.0:3000`, `bind_hosts: [0.0.0.0]` |
| En el host | Docker publica el puerto solo en loopback | `127.0.0.1:3000:3000`, `127.0.0.1:53:53/udp` |

Si dentro escuchara en `127.0.0.1`, el tráfico reenviado por Docker entraría por
la interfaz del contenedor (`eth0`) y nadie respondería: el panel y el DNS
quedarían mudos. Y si el mapeo del host fuera `0.0.0.0:53`, estarías sirviendo
DNS a toda la red sin querer.

Por eso este perfil usa `docker/AdGuardHome.yaml` compartiendo namespace de red
(`network_mode: "service:tor"`) con `doh-bridge` (`127.0.0.1:5336` -> `127.0.0.1:9050`),
garantizando cero fugas DNS fuera de Tor y `fallback_dns: []`.

## Diferencias con la instalación de Windows

| Componente | Windows | Docker/Linux |
|---|---|---|
| AdGuard Home + DoH sobre Tor | Sí (`doh-tor-bridge.js`) | Sí (`doh-bridge` sidecar) |
| DNSSEC | Sí | Sí |
| `.onion` vía DNSPort | `127.0.0.1:5350` | `127.0.0.1:5350` (red compartida con `tor`) |
| Watchdog autorreparable | Sí | No (`restart: unless-stopped`) |
| Failsafe de red | Sí | No (healthchecks + `restart`) |
| Centinela AI / señuelo | Sí | No implementado |
| GoodbyeDPI | Sí | No aplica |

## Notas

- Los tres contenedores (`tor`, `doh-bridge` y `adguardhome`) comparten el mismo
  namespace de red (`network_mode: "service:tor"`), por lo que el puente DoH/HTTP2
  escucha exclusivamente en `127.0.0.1:5336` y encamina todo el DNS por `127.0.0.1:9050`.
- `AdGuardHome.yaml` se monta con escritura porque AdGuard guarda cambios de
  configuración al vuelo (filtros, reglas). Está versionado en el repo, así que
  puedes revisar el diff con `git diff docker/AdGuardHome.yaml`.
- `tor-data` conserva los guards entre reinicios; si quieres rotarlos:
  `docker compose down -v` (borra también la caché de AdGuard).
- Comprobaciones:

  ```bash
  docker compose ps
  docker compose logs tor --tail 20
  docker compose exec adguardhome wget -q -O- http://127.0.0.1:3000/ | head -3
  dig @127.0.0.1 github.com +short
  ```
