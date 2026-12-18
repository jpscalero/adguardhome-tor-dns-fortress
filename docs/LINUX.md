# Perfil Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

El repositorio nace para Windows porque los problemas que resuelve (puerto 53
secuestrado por ICS, DoH del navegador por políticas, tareas SYSTEM) son de
Windows. En Linux el núcleo DNS+Tor funciona igual, con menos piezas.

## Opción rápida: Docker

Ver [`docker/README.md`](../docker/README.md). Levanta AdGuard Home + Tor con el
panel y el DNS solo en loopback.

## Opción nativa

```bash
# 1. AdGuard Home (instalador oficial)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Configuración endurecida
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home apuntando al SOCKS5 de Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Qué cambia respecto a Windows

| Tema | Windows | Linux |
|---|---|---|
| Reserva del puerto 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS del sistema | `Set-DnsClientServerAddress` | `/etc/resolv.conf` o NetworkManager |
| Reglas anti-fuga | `New-NetFirewallRule` | `nftables`/`iptables` |
| Servicios | Programador de tareas | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | No portados todavía (ver [`ROADMAP-5.0.0.md`](ROADMAP-5.0.0.md), hito `3.0.0`) |
| GoodbyeDPI | Sí | No aplica |

## Reglas anti-fuga con `nftables` (`scripts/linux/nftables-fortress.sh`)

El script [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
genera y gestiona la tabla aislada `inet fortress`, equivalente a las reglas de
firewall de Windows (`udp/53`, `tcp/53`, `tcp/853` y `udp/5353` bloqueados fuera
de loopback) permitiendo salida a relays solo al UID numérico de Tor:

```bash
# Vista previa sin tocar el sistema (resuelve id -u debian-tor o usa --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Validación de sintaxis con nft --check -f sin aplicar cambios
./scripts/linux/nftables-fortress.sh --check

# Aplicar reglas (guarda /etc/nftables.d/fortress.nft y carga table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Consultar estado o eliminar la tabla
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Opciones disponibles: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user USUARIO` (o variables `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). El script **no** edita `/etc/nftables.conf`
automáticamente; para hacerlo persistente tras reiniciar añade manualmente
`include "/etc/nftables.d/fortress.nft"` en `/etc/nftables.conf` y habilita el
servicio con `sudo systemctl enable --now nftables`.

## Aviso

El perfil Linux **no** está probado con la misma profundidad que el de Windows.
Si lo usas en producción, abre un issue con lo que falle.
