# Linux profile

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

The repository was born for Windows because the problems it solves (port 53
hijacked by ICS, browser DoH by policy, SYSTEM tasks) are Windows problems. On
Linux the DNS+Tor core works the same, with fewer pieces.

## Quick option: Docker

See [`docker/README.en.md`](../docker/README.en.md). It brings up AdGuard Home +
Tor with the panel and DNS on loopback only.

## Native option

```bash
# 1. AdGuard Home (official installer)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Hardened configuration
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home pointing at Tor's SOCKS5
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## What changes compared to Windows

| Topic | Windows | Linux |
|---|---|---|
| Port 53 reservation | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| System DNS | `Set-DnsClientServerAddress` | `/etc/resolv.conf` or NetworkManager |
| Anti-leak rules | `New-NetFirewallRule` | `nftables`/`iptables` |
| Services | Task Scheduler | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Not ported yet (see [`ROADMAP-5.0.0.en.md`](ROADMAP-5.0.0.en.md), `3.0.0` milestone) |
| GoodbyeDPI | Yes | Not applicable |

## Anti-leak rules with `nftables` (`scripts/linux/nftables-fortress.sh`)

The script [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
builds and manages the isolated `inet fortress` table, equivalent to the Windows
firewall rules (`udp/53`, `tcp/53`, `tcp/853` and `udp/5353` dropped outside
loopback) while allowing relay egress only for Tor's numeric UID:

```bash
# Preview without touching the system (resolves id -u debian-tor or uses --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Syntax check via nft --check -f without loading rules
./scripts/linux/nftables-fortress.sh --check

# Apply rules (writes /etc/nftables.d/fortress.nft and loads table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Check status or remove the table
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Available flags: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user USER` (or `FORTRESS_TOR_UID` / `FORTRESS_TOR_USER`).
The script does **not** edit `/etc/nftables.conf` automatically; for persistence
across reboots manually add `include "/etc/nftables.d/fortress.nft"` to
`/etc/nftables.conf` and enable the service with
`sudo systemctl enable --now nftables`.

## Notice

The Linux profile is **not** tested to the same depth as the Windows one. If you
use it in production, open an issue with whatever fails.
