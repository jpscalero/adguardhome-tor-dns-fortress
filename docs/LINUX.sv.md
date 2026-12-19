# Linux-profil

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Repositoryt föddes för Windows eftersom problemen det löser (port 53
kapad av ICS, webbläsarens DoH via policyer, SYSTEM-uppgifter) är
Windows-problem. På Linux fungerar DNS+Tor-kärnan likadant, med färre delar.

## Snabb option: Docker

Se [`docker/README.md`](../docker/README.md). Startar AdGuard Home + Tor med
panelen och DNS endast på loopback.

## Native option

```bash
# 1. AdGuard Home (officiell installerare)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Härdad konfiguration
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home pekar på Tors SOCKS5
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Vad som ändras jämfört med Windows

| Ämne | Windows | Linux |
|---|---|---|
| Reservering av port 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| Systemets DNS | `Set-DnsClientServerAddress` | `/etc/resolv.conf` eller NetworkManager |
| Anti-läckageregler | `New-NetFirewallRule` | `nftables`/`iptables` |
| Tjänster | Aktivitetshanteraren | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Inte porterade än (se `ROADMAP-5.0.0.md`, milstolpe `3.0.0`) |
| GoodbyeDPI | Ja | Ej tillämpligt |

## Anti-läckageregler med `nftables` (`scripts/linux/nftables-fortress.sh`)

Skriptet [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
skapar och hanterar den isolerade tabellen `inet fortress`, motsvarigheten till
Windows brandväggsregler (`udp/53`, `tcp/53`, `tcp/853` och `udp/5353` blockerade utanför
loopback), och tillåter utgående trafik till relayer endast för Tors numeriska UID:

```bash
# Förhandsvisning utan att ändra systemet (löser id -u debian-tor eller använder --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Syntaxkontroll med nft --check -f utan att tillämpa ändringar
./scripts/linux/nftables-fortress.sh --check

# Tillämpa regler (sparar /etc/nftables.d/fortress.nft och laddar table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Visa status eller ta bort tabellen
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Tillgängliga alternativ: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user ANVÄNDARE` (eller variablerna `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Skriptet redigerar **inte** `/etc/nftables.conf`
automatiskt; för att behålla reglerna efter omstart, lägg manuellt till
`include "/etc/nftables.d/fortress.nft"` i `/etc/nftables.conf` och aktivera
tjänsten med `sudo systemctl enable --now nftables`.

## Varning

Linux-profilen är **inte** testad med samma djup som Windows-profilen.
Om du använder den i produktion, öppna ett ärende med det som misslyckas.
