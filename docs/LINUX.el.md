# Προφίλ Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Το αποθετήριο γεννήθηκε για Windows επειδή τα προβλήματα που λύνει (θύρα 53
κλεμμένη από το ICS, DoH του browser μέσω πολιτικών, εργασίες SYSTEM) είναι
προβλήματα Windows. Στο Linux ο πυρήνας DNS+Tor λειτουργεί το ίδιο, με λιγότερα μέρη.

## Γρήγορη επιλογή: Docker

Βλ. [`docker/README.md`](../docker/README.md). Ξεκινά AdGuard Home + Tor με
το πάνελ και το DNS μόνο σε loopback.

## Εγγενής επιλογή

```bash
# 1. AdGuard Home (επίσημος installer)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Σκληρυμένη διαμόρφωση
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home δείχνει στο SOCKS5 του Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Τι αλλάζει σε σχέση με τα Windows

| Θέμα | Windows | Linux |
|---|---|---|
| Δέσμευση θύρας 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS συστήματος | `Set-DnsClientServerAddress` | `/etc/resolv.conf` ή NetworkManager |
| Κανόνες κατά διαρροών | `New-NetFirewallRule` | `nftables`/`iptables` |
| Υπηρεσίες | Χρονοδιάγραμμα εργασιών | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Δεν έχουν μεταφερθεί ακόμη (βλ. `ROADMAP-5.0.0.md`, ορόσημο `3.0.0`) |
| GoodbyeDPI | Ναι | Δεν εφαρμόζεται |

## Κανόνες κατά διαρροών με `nftables` (`scripts/linux/nftables-fortress.sh`)

Το σενάριο [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
δημιουργεί και διαχειρίζεται τον απομονωμένο πίνακα `inet fortress`, ισοδύναμο με τους
κανόνες τείχους των Windows (`udp/53`, `tcp/53`, `tcp/853` και `udp/5353` μπλοκαρισμένα εκτός
loopback), επιτρέποντας έξοδο προς relays μόνο στο αριθμητικό UID του Tor:

```bash
# Προεπισκόπηση χωρίς αλλαγή συστήματος (λύει id -u debian-tor ή χρησιμοποιεί --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Έλεγχος σύνταξης με nft --check -f χωρίς εφαρμογή αλλαγών
./scripts/linux/nftables-fortress.sh --check

# Εφαρμογή κανόνων (αποθηκεύει /etc/nftables.d/fortress.nft και φορτώνει table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Προβολή κατάστασης ή αφαίρεση πίνακα
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Διαθέσιμες επιλογές: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user ΧΡΗΣΤΗΣ` (ή μεταβλητές `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Το σενάριο **δεν** επεξεργάζεται αυτόματα το `/etc/nftables.conf`·
για να παραμείνει μετά την επανεκκίνηση, προσθέστε χειροκίνητα
`include "/etc/nftables.d/fortress.nft"` στο `/etc/nftables.conf` και ενεργοποιήστε
την υπηρεσία με `sudo systemctl enable --now nftables`.

## Προειδοποίηση

Το προφίλ Linux **δεν** έχει δοκιμαστεί με το ίδιο βάθος όπως του Windows.
Αν το χρησιμοποιείτε σε παραγωγή, ανοίξτε issue με ό,τι αποτυγχάνει.
