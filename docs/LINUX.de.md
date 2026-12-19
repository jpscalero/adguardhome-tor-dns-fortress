# Linux-Profil

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Das Repository entstand für Windows, weil die Probleme, die es löst (Port 53
von ICS entführt, Browser-DoH über Richtlinien, SYSTEM-Aufgaben), Windows-Probleme
sind. Unter Linux funktioniert der DNS+Tor-Kern genauso, mit weniger Teilen.

## Schnelle Option: Docker

Siehe [`docker/README.md`](../docker/README.md). Startet AdGuard Home + Tor mit dem
Panel und DNS nur auf Loopback.

## Native Option

```bash
# 1. AdGuard Home (offizieller Installer)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Gehärtete Konfiguration
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home zeigt auf den SOCKS5 von Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Was sich gegenüber Windows ändert

| Thema | Windows | Linux |
|---|---|---|
| Reservierung von Port 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| System-DNS | `Set-DnsClientServerAddress` | `/etc/resolv.conf` oder NetworkManager |
| Anti-Leak-Regeln | `New-NetFirewallRule` | `nftables`/`iptables` |
| Dienste | Aufgabenplanung | `systemd` (`Restart=always`) |
| Watchdog/Failsafe | PowerShell | Noch nicht portiert (siehe `ROADMAP-5.0.0.md`, Meilenstein `3.0.0`) |
| GoodbyeDPI | Ja | Nicht anwendbar |

## Anti-Leak-Regeln mit `nftables` (`scripts/linux/nftables-fortress.sh`)

Das Skript [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
erzeugt und verwaltet die isolierte Tabelle `inet fortress`, das Äquivalent zu den
Windows-Firewallregeln (`udp/53`, `tcp/53`, `tcp/853` und `udp/5353` außerhalb
von Loopback blockiert), und erlaubt ausgehenden Verkehr zu Relays nur für die numerische UID von Tor:

```bash
# Vorschau ohne Systemänderung (löst id -u debian-tor auf oder nutzt --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Syntaxprüfung mit nft --check -f ohne Änderungen anzuwenden
./scripts/linux/nftables-fortress.sh --check

# Regeln anwenden (speichert /etc/nftables.d/fortress.nft und lädt table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Status abfragen oder Tabelle entfernen
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Verfügbare Optionen: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user BENUTZER` (oder Variablen `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Das Skript bearbeitet `/etc/nftables.conf` **nicht**
automatisch; für Persistenz nach dem Neustart fügen Sie manuell
`include "/etc/nftables.d/fortress.nft"` in `/etc/nftables.conf` hinzu und aktivieren den
Dienst mit `sudo systemctl enable --now nftables`.

## Hinweis

Das Linux-Profil ist **nicht** mit derselben Tiefe getestet wie das Windows-Profil.
Wenn Sie es in Produktion einsetzen, öffnen Sie ein Issue mit dem, was fehlschlägt.
