# DNS em todas as interfaces (IPv4/IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

**Data:** 2026-11-28
**Atualização:** 2026-11-30
**Âmbito:** Windows 11, AdGuard Home + Tor + ponte DoH/Tor

> **Estado atual:** esta máquina tem o IPv6 desativado por política
> (`DisabledComponents=255`) e não existem endereços IPv6 nas interfaces.
> É por isso que a configuração ativa é IPv4 `127.0.0.1`; as instruções
> de IPv6 neste documento aplicam-se apenas se a pilha IPv6 estiver ativada.

## Problema

A fortaleza apenas fixava IPv4 `127.0.0.1`. O Wi-Fi mantinha o DNS do router
(`192.168.0.1`) e várias interfaces, incluindo Wi-Fi virtual, Bluetooth,
adaptadores desligados e o adaptador host-only do VirtualBox, mantinham os servidores
DNS IPv6 `fec0:0:0:ffff::1/2/3`. Isso deixava um caminho pelo qual uma ligação podia
resolver fora do AdGuard.

## Âmbito aplicado

**Cada interface não-loopback com pelo menos um endereço IPv4 ou IPv6** é
configurada, mesmo que esteja desligada. Isto inclui:

- Ethernet e Wi-Fi.
- Adaptadores virtuais e ocultos, como as interfaces Wi-Fi virtuais.
- Bluetooth.
- Adaptadores desligados com um endereço link-local.

Cada interface recebe:

- IPv4: `127.0.0.1` (sempre).
- IPv6: `::1` apenas se a pilha IPv6 estiver ativada. Com `DisabledComponents=255`
  o IPv6 é deixado intacto porque não existe endereço para usar.

A pseudo-interface de loopback é excluída porque não é uma saída de rede.
Interfaces sem endereço IP (WAN Miniport, Teredo, etc.) não são alteradas.

## Alterações

| Ficheiro | Alteração |
|---|---|
| `scripts/failsafe-dns.ps1` | Mantém IPv4 em cada interface não-loopback com um IP e adiciona IPv6 `::1` se ativado; inclui Wi-Fi desligado. |
| `scripts/install_fortress.ps1` | Aplica `127.0.0.1` e, se o IPv6 estiver ativado, `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` aplica IPv4 e, quando aplicável, IPv6 às interfaces com um IP. |
| `scripts/test_fortress.ps1` | A verificação 17 exige IPv4 `127.0.0.1`; com IPv6 ativado também exige `::1`, escuta em `::1:53` e uma consulta real. |

## Aplicação manual

Numa consola **elevada**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

O failsafe só altera o DNS se o AdGuard responder. Se o AdGuard não responder,
entra em modo de emergência para não deixar a máquina sem rede.

## Verificação

### 1. Configuração por interface

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Resultado esperado: cada interface não-loopback com um IP mostra `127.0.0.1` para
IPv4 e, se o IPv6 estiver ativado, `::1`. Nenhum `192.168.0.1` ou `fec0:...` deve permanecer
numa interface com um IP. Nesta máquina o IPv6 está desativado, pelo que apenas o IPv4 é
obrigatório.

### 2. O AdGuard escuta em IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` deve aparecer e, se o IPv6 estiver ativado, `::1` também; o processo proprietário
deve ser `AdGuardHome`.

### 3. Consulta real em ambos os protocolos

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

A consulta IPv4 deve devolver uma resposta A sem sair da máquina. A consulta IPv6
aplica-se apenas se a pilha IPv6 estiver ativada.

### 4. Suite completa

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

A verificação 17 deve mostrar o IPv4 como correto e, se o IPv6 estiver ativado, `::1` também:

```text
[17] Real Windows DNS points to the fortress over IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Resultado da verificação

Verificado em 2026-11-30: as seis interfaces não-loopback com um IP utilizam
`127.0.0.1`; o IPv6 está desativado por política e não existem endereços IPv6 na
máquina. A suite completa passa 23/23 com a verificação 17 adaptada a esse estado.

## Limites

- **Loopback:** excluído da configuração; não é uma rota de saída.
- **Interfaces sem IP:** não são alteradas porque não conseguem resolver.
- **VPN:** uma VPN pode impor o seu próprio DNS ao ligar. Se isso acontecer, reveja a sua
  configuração ou adicione uma exclusão explícita.
- **Modo de emergência:** se o AdGuard deixar de responder, o failsafe define IPv4 público
  para recuperar a rede e desativa as regras antifuga. É um modo de recuperação,
  não o estado normal.
- **Redes apenas IPv6:** exigem IPv6 ativado e um upstream IPv6
  alcançável; o perfil atual utiliza a ponte local DoH/Tor ou o Tor DNSPort sobre
  IPv4.
- **IPv6 desativado:** `::1` não é configurado porque não existe endereço IPv6
  utilizável; não há fuga através desse protocolo.

## Reversão

Para devolver os adaptadores ao DNS automático:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Posteriormente, se quiser manter a fortaleza, aplique o failsafe novamente e
regenere o manifesto de integridade:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
