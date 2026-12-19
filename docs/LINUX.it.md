# Profilo Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

Il repository nasce per Windows perché i problemi che risolve (porta 53
dirottata da ICS, DoH del browser tramite criteri, attività SYSTEM) sono di
Windows. Su Linux il nucleo DNS+Tor funziona allo stesso modo, con meno pezzi.

## Opzione rapida: Docker

Vedi [`docker/README.md`](../docker/README.md). Avvia AdGuard Home + Tor con
pannello e DNS solo in loopback.

## Opzione nativa

```bash
# 1. AdGuard Home (installer ufficiale)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Configurazione rafforzata
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home punta al SOCKS5 di Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## Cosa cambia rispetto a Windows

| Tema | Windows | Linux |
|---|---|---|
| Riserva della porta 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS di sistema | `Set-DnsClientServerAddress` | `/etc/resolv.conf` o NetworkManager |
| Regole anti-fuga | `New-NetFirewallRule` | `nftables`/`iptables` |
| Servizi | Utilità di pianificazione | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Non ancora portati (vedi `ROADMAP-5.0.0.md`, traguardo `3.0.0`) |
| GoodbyeDPI | Sì | Non applicabile |

## Regole anti-fuga con `nftables` (`scripts/linux/nftables-fortress.sh`)

Lo script [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
genera e gestisce la tabella isolata `inet fortress`, equivalente alle regole
firewall di Windows (`udp/53`, `tcp/53`, `tcp/853` e `udp/5353` bloccati fuori
dal loopback) consentendo l'uscita verso i relay solo all'UID numerico di Tor:

```bash
# Anteprima senza toccare il sistema (risolve id -u debian-tor o usa --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Validazione della sintassi con nft --check -f senza applicare modifiche
./scripts/linux/nftables-fortress.sh --check

# Applicare le regole (salva /etc/nftables.d/fortress.nft e carica table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Consultare lo stato o rimuovere la tabella
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Opzioni disponibili: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user UTENTE` (o variabili `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). Lo script **non** modifica `/etc/nftables.conf`
automaticamente; per renderlo persistente dopo il riavvio aggiungi manualmente
`include "/etc/nftables.d/fortress.nft"` in `/etc/nftables.conf` e abilita il
servizio con `sudo systemctl enable --now nftables`.

## Avviso

Il profilo Linux **non** è testato con la stessa profondità di quello Windows.
Se lo usi in produzione, apri una issue con ciò che fallisce.
