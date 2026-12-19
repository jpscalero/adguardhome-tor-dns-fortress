# Profil Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Le dépôt est né pour Windows parce que les problèmes qu'il résout (port 53
détourné par ICS, DoH du navigateur par stratégies, tâches SYSTEM) sont propres
à Windows. Sous Linux, le cœur DNS+Tor fonctionne de la même manière, avec moins de pièces.

## Option rapide : Docker

Voir [`docker/README.md`](../docker/README.md). Démarre AdGuard Home + Tor avec le
panneau et le DNS uniquement en loopback.

## Option native

```bash
# 1. AdGuard Home (installateur officiel)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Configuration durcie
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home pointant vers le SOCKS5 de Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Ce qui change par rapport à Windows

| Sujet | Windows | Linux |
|---|---|---|
| Réservation du port 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS du système | `Set-DnsClientServerAddress` | `/etc/resolv.conf` ou NetworkManager |
| Règles anti-fuite | `New-NetFirewallRule` | `nftables`/`iptables` |
| Services | Planificateur de tâches | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Pas encore portés (voir `ROADMAP-5.0.0.md`, jalon `3.0.0`) |
| GoodbyeDPI | Oui | Non applicable |

## Règles anti-fuite avec `nftables` (`scripts/linux/nftables-fortress.sh`)

Le script [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
génère et gère la table isolée `inet fortress`, équivalent aux règles de
pare-feu Windows (`udp/53`, `tcp/53`, `tcp/853` et `udp/5353` bloqués hors
loopback) en autorisant la sortie vers les relais uniquement à l'UID numérique de Tor :

```bash
# Aperçu sans toucher au système (résout id -u debian-tor ou utilise --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Validation de syntaxe avec nft --check -f sans appliquer les changements
./scripts/linux/nftables-fortress.sh --check

# Appliquer les règles (enregistre /etc/nftables.d/fortress.nft et charge table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Consulter l'état ou supprimer la table
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Options disponibles : `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user UTILISATEUR` (ou variables `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Le script **ne**modifie**pas** `/etc/nftables.conf`
automatiquement ; pour le rendre persistant après redémarrage, ajoutez manuellement
`include "/etc/nftables.d/fortress.nft"` dans `/etc/nftables.conf` et activez le
service avec `sudo systemctl enable --now nftables`.

## Avertissement

Le profil Linux **n'**est**pas** testé avec la même profondeur que celui de Windows.
Si vous l'utilisez en production, ouvrez un issue avec ce qui échoue.
