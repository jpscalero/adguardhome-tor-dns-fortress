# Perfil Linux

[English](LINUX.en.md) · [Español](LINUX.md) · [Français](LINUX.fr.md) · [Deutsch](LINUX.de.md) · [Português](LINUX.pt.md) · [Italiano](LINUX.it.md) · [Polski](LINUX.pl.md) · [Русский](LINUX.ru.md) · [中文](LINUX.zh.md) · [العربية](LINUX.ar.md) · [Ελληνικά](LINUX.el.md) · [Svenska](LINUX.sv.md)

O repositório nasceu para Windows porque os problemas que resolve (porta 53
sequestrada pelo ICS, DoH do navegador por políticas, tarefas SYSTEM) são do
Windows. No Linux, o núcleo DNS+Tor funciona igual, com menos peças.

## Opção rápida: Docker

Ver [`docker/README.md`](../docker/README.md). Inicia o AdGuard Home + Tor com o
painel e o DNS apenas em loopback.

## Opção nativa

```bash
# 1. AdGuard Home (instalador oficial)
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v

# 2. Tor
sudo apt install tor

# 3. Configuração endurecida
sudo cp config/torrc.template /etc/tor/torrc
sudo systemctl restart tor

# 4. AdGuard Home a apontar para o SOCKS5 do Tor
sudo cp config/AdGuardHome.template.yaml /opt/AdGuardHome/AdGuardHome.yaml
sudo systemctl restart AdGuardHome
```

## O que muda em relação ao Windows

| Tema | Windows | Linux |
|---|---|---|
| Reserva da porta 53 | `SharedAccess`/ICS | `systemd-resolved` (`DNSStubListener=no`) |
| DNS do sistema | `Set-DnsClientServerAddress` | `/etc/resolv.conf` ou NetworkManager |
| Regras anti-fuga | `New-NetFirewallRule` | `nftables`/`iptables` |
| Serviços | Agendador de tarefas | `systemd` (`Restart=always`) |
| Watchdog/failsafe | PowerShell | Ainda não portados (ver `ROADMAP-5.0.0.md`, marco `3.0.0`) |
| GoodbyeDPI | Sim | Não aplicável |

## Regras anti-fuga com `nftables` (`scripts/linux/nftables-fortress.sh`)

O script [`scripts/linux/nftables-fortress.sh`](../scripts/linux/nftables-fortress.sh)
gera e gere a tabela isolada `inet fortress`, equivalente às regras de
firewall do Windows (`udp/53`, `tcp/53`, `tcp/853` e `udp/5353` bloqueados fora
do loopback), permitindo saída para relays apenas ao UID numérico do Tor:

```bash
# Pré-visualização sem tocar no sistema (resolve id -u debian-tor ou usa --tor-uid N)
./scripts/linux/nftables-fortress.sh --dry-run --tor-uid "$(id -u debian-tor)"

# Validação de sintaxe com nft --check -f sem aplicar alterações
./scripts/linux/nftables-fortress.sh --check

# Aplicar regras (guarda /etc/nftables.d/fortress.nft e carrega table inet fortress)
sudo ./scripts/linux/nftables-fortress.sh --apply

# Consultar estado ou remover a tabela
sudo ./scripts/linux/nftables-fortress.sh --status
sudo ./scripts/linux/nftables-fortress.sh --remove
```

Opções disponíveis: `--dry-run`, `--check`, `--apply`, `--remove`, `--status`,
`--tor-uid N`, `--tor-user UTILIZADOR` (ou variáveis `FORTRESS_TOR_UID` /
`FORTRESS_TOR_USER`). O script **não** edita `/etc/nftables.conf`
automaticamente; para o tornar persistente após reiniciar, adicione manualmente
`include "/etc/nftables.d/fortress.nft"` em `/etc/nftables.conf` e ative o
serviço com `sudo systemctl enable --now nftables`.

## Aviso

O perfil Linux **não** está testado com a mesma profundidade que o de Windows.
Se o usar em produção, abra um issue com o que falhar.
