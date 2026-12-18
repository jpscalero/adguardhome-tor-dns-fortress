# DNS em todas as interfaces (IPv4 / IPv6)

[English](DNS-ALL-INTERFACES-2026-11-28.en.md) · [Español](DNS-ALL-INTERFACES-2026-11-28.md) · [Français](DNS-ALL-INTERFACES-2026-11-28.fr.md) · [Deutsch](DNS-ALL-INTERFACES-2026-11-28.de.md) · [Português](DNS-ALL-INTERFACES-2026-11-28.pt.md) · [Italiano](DNS-ALL-INTERFACES-2026-11-28.it.md) · [Polski](DNS-ALL-INTERFACES-2026-11-28.pl.md) · [Русский](DNS-ALL-INTERFACES-2026-11-28.ru.md) · [中文](DNS-ALL-INTERFACES-2026-11-28.zh.md) · [العربية](DNS-ALL-INTERFACES-2026-11-28.ar.md) · [Ελληνικά](DNS-ALL-INTERFACES-2026-11-28.el.md) · [Svenska](DNS-ALL-INTERFACES-2026-11-28.sv.md)

Data de **:** 2026-11-28
Actualização do **:** 2026-11-30
**Âmbito de aplicação:** Windows 11, AdGuard Home + Tor + DoH / Ponte Tor

> **Situação actual:** este computador tem IPv6 desativado por política
> (`DisabledComponents=255`) e não há endereços IPv6 nas interfaces. Para
> que a configuração ativa é IPv4 `127.0.0.1`; as instruções IPv6 de
> este documento só se aplica se a pilha IPv6 estiver habilitada.

## Problema

A fortaleza só estabeleceu o IPv4 `127.0.0.1`. O WIFI preservou o DNS de
router (`192.168.0.1`) e várias interfaces, incluindo o WiFi virtual,
Bluetooth, adaptadores desconectados e adaptador único do VirtualBox,
Realizaram o Ipv6 `fec0:0:0:ffff::1/2/3` DNS. Isso deixa um caminho
Uma ligação pode resolver fora do AdGuard.

## Âmbito de aplicação

* * todas as interfaces com pelo menos uma
ou endereço IPv6 * *, mesmo que estejam desconectados. Tal inclui:

- Ethernet e WiFi.
- Adaptadores virtuais e ocultos, como interfaces WiFi virtuais.
- Bluetooth.
- Adaptadores conectados com direção Link-local.

Cada interface recebe:

- IPv4: `127.0.0.1` (sempre).
- IPv6: `::1` somente se a pilha IPv6 estiver habilitada. com
`DisabledComponents=255` não toca em IPv6 porque não há endereço para usar.

O loopback pseudo-interface é excluído porque não é uma saída de rede. A
interfaces sem endereço IP (WAN Miniport, Teredo, etc.) não são tocadas.

## Alterações

| Ficero | Alterar |
|---|---|
| `scripts/failsafe-dns.ps1` | Mantém IPv4 em todas as interfaces sem loopback com IP e adiciona IPv6 `::1` se habilitado inclui Wi-Fi gratuito. |
| `scripts/install_fortress.ps1` | Aplicar o `127.0.0.1` e, se o IPv6 estiver activo, o `::1`. |
| `scripts/repair-system.ps1` | `-SetSystemDns` aplica IPv4 e, conforme apropriado, IPv6 às interfaces IP. |
| `scripts/test_fortress.ps1` | O teste 17 requer IPv4 `127.0.0.1` com IPv6 ativado também requer `::1`, ouvir `::1:53` e consulta real. |

## Aplicação manual

Em uma consola **alta**:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
```

Failsafe só muda o DNS se o AdGuard responder. Se o AdGuard não responder,
entrar em modo de emergência para evitar deixar o equipamento sem rede.

## Verificação

### 1. Configuração da interface

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Resultado esperado: Cada interface sem loopback com telas IP `127.0.0.1` para
IPv4 e, se IPv6 estiver habilitado, `::1`. `192.168.0.1` e
`fec0:...` em uma interface IP. Neste computador IPv6 está desativado também
Que só é necessário IPv4.

### 2. O AdGuard ouve no IPv6

```powershell
Get-NetUDPEndpoint -LocalPort 53 |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

`127.0.0.1` deve aparecer e se IPv6 foi ativado, `::1` também deve aparecer. o processo
O proprietário deve ser `AdGuardHome`.

### 3. Consulta real com ambos os protocolos

```powershell
Resolve-DnsName example.com -Server 127.0.0.1 -Type A
Resolve-DnsName example.com -Server ::1 -Type A
```

A consulta IPv4 deve retornar uma resposta A sem deixar o equipamento. A
A verificação IPv6 só se aplica se a pilha IPv6 estiver habilitada.

### 4. Suíte Completa

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Verificar 17 deve exibir IPv4 como certo e se IPv6 está habilitado,
Também `::1`:

```text
[17] DNS real de Windows apunta a la fortaleza en IPv4/IPv6 (127.0.0.1/::1)... OK
```

## Resultados dos ensaios

Verifique 2026-11-30: as 6 interfaces no-loopback com uso IP
`127.0.0.1` IPv6 é desativado pela política e não existem endereços IPv6
A equipa. A suite completa passa 23 / 23 com cheque 17 adaptado a isso
Situação.

## Limites

- **Loopback:** está excluído da configuração. Isso não é uma rota de saída.
- Interfaces **sem IP: O** não pode ser tocado porque não pode ser resolvido.
- VPN **:** uma VPN pode impor seu próprio DNS conectando-se. Se isso acontecer, temos de
reveja suas configurações ou adicione uma exclusão explícita.
- Modo de emergência **:** se o AdGuard parar de responder, Failsecure coloca IPv4
público para recuperar a rede e desativar regras anti-escape. É uma maneira.
recuperação, não estado normal.
- Redes **IPv6 apenas:** requer IPv6 ativado e um IPv6 acessível a montante
O perfil atual usa a ponte DoH / Tor local ou Tor DNSPort para IPv4.
- **IPv6 desabilitado:** não está configurado `::1` porque não há nenhuma direção
IPv6 utilizável Não há escapatória desse protocolo.

## Reversão

Para devolver os adaptadores ao DNS automático:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore
```

Então, se você quiser manter a fortaleza, aplicar novamente o failsafe e
Para regenerar o manifesto de integridade:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```
