# Profil Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Repozytorium powstało dla Windows, ponieważ problemy, które rozwiązuje (port 53
przechwytywany przez ICS, DoH przeglądarki przez polityki, zadania SYSTEM), są
problemami Windows. W Linuksie rdzeń DNS+Tor działa tak samo, z mniejszą liczbą elementów.

## Szybka opcja: Docker

Zob. [`docker/README.md`](../docker/README.md). Uruchamia AdGuard Home + Tor z
panelem i DNS tylko na loopback.

## Opcja natywna

```bash
# 1. AdGuard Home (oficjalny instalator)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Utwardzona konfiguracja
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home wskazujący na SOCKS5 Tora
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Co się zmienia względem Windows

| Temat | Windows | Linux |
|---|---|---|
| Rezerwacja portu 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS systemu | `Set-DnsClientServerAddress` | `/etc/resolv.conf` lub NetworkManager |
| Reguły antywyciekowe | `New-NetFirewallRule` | `nftables`/`iptables` |
| Usługi | Harmonogram zadań | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Jeszcze nie przeniesione (zob. `ROADMAP-5.0.0.md`, kamień milowy `3.0.0`) |
| GoodbyeDPI | Tak | Nie dotyczy |

## Reguły antywyciekowe z `nftables` (`scripts/linux/nftables-fortress.sh`)

Skrypt [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
tworzy i zarządza izolowaną tabelą `inet fortress`, odpowiednikiem reguł
zapory Windows (`udp/53`, `tcp/53`, `tcp/853` i `udp/5353` blokowane poza
loopback), zezwalając na wyjście do relayów tylko numerycznemu UID Tora:

```bash
# Podgląd bez zmiany systemu (rozwiązuje id -u debian-tor lub używa --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Sprawdzenie składni przez nft --check -f bez stosowania zmian
./scripts/linux/nftables-fortress.sh --check

# Zastosowanie reguł (zapisuje /etc/nftables.d/fortress.nft i ładuje table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Sprawdzenie stanu lub usunięcie tabeli
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Dostępne opcje: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user UŻYTKOWNIK` (lub zmienne `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Skrypt **nie** edytuje `/etc/nftables.conf`
automatycznie; aby zachować reguły po restarcie, dodaj ręcznie
`include "/etc/nftables.d/fortress.nft"` w `/etc/nftables.conf` i włącz
usługę przez `sudo systemctl enable --now nftables`.

## Uwaga

Profil Linux **nie** jest testowany z taką samą głębokością jak profil Windows.
Jeśli używasz go produkcyjnie, otwórz issue z tym, co zawodzi.
