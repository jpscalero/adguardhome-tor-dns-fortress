# Monitoramento e correção da fortaleza - 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

Versão do pacote **: `2.0.4`.**

## Resultado

A suíte completa terminou em **23 / 23 testes avançados** após correção
Falha ACL, Heartbeat, NetBIOS e testes DNS robustos.

- **Antes:** 20 / 23.
- **após:** 23 / 23.
- Sistema **DNS:** `127.0.0.1` (AdGuard Home).
- **Internet: Operando** através de AdGuard / Tor `example.com` resolve.
- Serviços **:** AdGuard Home, Tor SOCKS5 `9050`, DNS nativo de Tor `5350`,
DoH `5336` ponte e cão de guarda ativo.
- Manifesto de **: Arquivos** 38, regenerados e legíveis.
- **NetBIOS / SMBv1:** desactivado uma redefinição permanece pendente para
A alteração NetBIOS continua a ser totalmente eficaz.

> Nota importante do **DNS:** no início desta rodada o adaptador
> Ethernet já tinha `127.0.0.1` como DNS. Ele estava a tentar voltar para o DHCP.
> respeitar a condição de não definir manualmente DNS mas Failsecure
> (`AdGuardHome_DNS_Failsafe`) re-aplicado e, além disso, regras
> Porta de bloqueio `AdGuard_Block_Outbound_DNS_UDP/TCP` 53 para **qualquer**
> programa. com DHCP, o sistema permaneceu sem resolução. com `127.0.0.1`
> funciona. O `127.0.0.1` foi preservado para evitar a quebra da Internet. Ele não deixou um
> nova configuração: Era o estado pré-existente que o Failsecure mantém.

## Linha de base

Implementação inicial:

```text
[13] Heartbeat del watchdog reciente ... (20654s) FAILED
[21] Integridad de scripts y puertos sensibles ... Acceso denegado a
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... (pendiente: NetBIOS (1/2)) AVISO
20 de 23 pruebas superadas
```

O acesso também foi negado ao lerem `edition-hardening.report.json` e
`fortress.manifest.json` da conta de usuário.

## causas de raiz e correções

### 1. Batimentos cardíacos antigos (Teste 13)

Causa do **: O cão de guarda do** foi executado como `SYSTEM`. `permcheck` do AdGuard
Home remove a entrada do `SYSTEM` do diretório ACL após iniciar, então
Que o processo parou de escrever `watchdog.heartbeat`. Além disso, a tarefa
`AdGuardHome_Fortress_Watchdog` foi realizada.

Corrigenda **:**

- Watchdog e Guardian reregistados com conta `ARCKANGEL\jpsca` com
`LogonType = S4U` e `RunLevel = Highest`, não como `SYSTEM`.
- `watchdog.heartbeat` tornou-se propriedade do grupo Administradores e
premiado escrever para Administradores e ler para os usuários, mantendo
escrever para SISTEMA.
- Reiniciated Watchdog Heartbeat verificado em 10 s e depois 3 s na suite final.

### 2. Acesso rejeitado ao manifesto e relatório (teste 21)

Causa do **:** O diagnóstico de JSON teve um LCA que não incluiu leitura para
`BUILTIN\Usuarios` A suite funciona sem elevação.

Corrigenda **:**

- `takeown /A` e `icacls` com Sids (`*S-1-5-32-545:R`,
`*S-1-5-32-544:F`, `*S-1-5-18:F`) e `fortress.manifest.json`,
`edition-hardening.report.json`, `network-hardening.state.json` e
`watchdog.heartbeat`.
- Recriado com arquivos `integrity-check.ps1 -Create` 38.
- O manifesto e o relatório podem ser lidos sem elevação.

### 3. NetBIOS pendentes (teste 22)

Causa do **:** o endurecimento tinha sido incapaz de completar porque
O `network-hardening.state.json` não tinha escrita para Administradores.

Corrigenda **:**

- O status ACL foi corrigido e executado
`harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` com saída 0.
- Adaptado LLMNR, WPAD, NetBIOS em TCP / IP (1 adaptador) e servidor SMBv1.
- Brincos **: Reboot** para ter NetBIOS e SMBv1 completamente
Militares O status de registro já está certo.

### 4. Ensaios de DNS frágeis (ensaios 4, 5, 6 e 18)

Causa do **:** A Suite Usada `Resolve-DnsName -QuickTimeout` e
`nslookup -port`, eles não são confiáveis em todas as versões do Windows e poderia
dar falso positivo ou bloqueio.

Corrigenda **:**

- Os controlos utilizam `Test-FortressDnsQuery` `fortress-health.ps1`:
Consulta DNS, tempo limite explícito, porto explícito e RCODE.
- O teste 5 (`.onion`) e o teste 6 (NXDOMAIN) utilizam a mesma sonda.
- O teste 18 utiliza a sonda contra a porta 5335/5336, sem depender do `nslookup`.
- O teste 17 devolve o **WARN** se o DNS for automático: É a activação.
final excepcional, não um fracasso da fortaleza. com `127.0.0.1` retorna OK.
- Revisão do falso positivo: Teste 1 / 3 ligações rejeitadas fora do loopback
O teste 2 requer confirmar `IsTor` com 3 tentativas de repetição e tempo- limite de 15 s (primeiro
O circuito de tor pode demorar um pouco) Teste 14 requer um teste de falha ativa 16
notificar se o Hash falta Teste 19 adverte se cão de guarda / guardião são
O teste 21 deficiente indica se o `integrity-check.ps1` permanece.

### 5. Cão de guarda e Guardião como SISTEMA

Causa do **:** AdGuard ACL remove SISTEMA O Guardião e o cão de guarda poderiam
ficar sem permissão para escrever login / Heartbeat.

Corrigenda **:**

- `watchdog.ps1` e `install_fortress.ps1` registram tarefas com usuários
atualmente (S4U, Highest) quando não são executados como SISTEMA.
- O Guardião preserva a lógica de elevação, mas não força mais o SISTEMA em uma
Instalação regular.
- Batimento cardíaco é escrito no início de cada ciclo Nenhuma falha de escrita
Pára o cão de guarda.

### 6. O `repair-system.ps1` estava a mudar o DNS sem aviso prévio

Causa do **: O script** anexou `127.0.0.1` a todos os adaptadores IPv4 sempre
Foi corrido. Foi por isso que Ethernet permaneceu manual depois
Uma restauração do DHCP.

Corrigenda **:**

- Novo parâmetro `-SetSystemDns`. Sem ele, o script **não joga o** DNS e sai
Uma mensagem no registo.
- A ativação final deve ser explícita:
`powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- O instalador continua configurando `127.0.0.1` como parte da instalação. É dele.
A conduta esperada da fortaleza.

### 7. DNS automático não é viável com regras anti- fuga

**Evidência:** após `Set-DnsClientServerAddress -ResetServerAddresses`,
A interface permaneceu ativada em `192.168.0.1` e DHCP, mas:

- `Resolve-DnsName example.com` passou o seu tempo de espera.
- `Resolve-DnsName example.com -Server 192.168.0.1` também passou seu tempo.
- `Resolve-DnsName example.com -Server 9.9.9.9` também passou seu tempo.
- `Resolve-DnsName example.com -Server 127.0.0.1` retornado
  `104.20.23.154`.
- O registo do Failsafe mostrado às 17h. 40:
`Ethernet: DNS 192.168.0.1 ajeno; AdGuard responde, adoptando 127.0.0.1`.

`AdGuard_Block_Outbound_DNS_UDP` e
`AdGuard_Block_Outbound_DNS_TCP` tem `Program = Any`, `RemoteAddress = Any`
e `RemotePort = 53` Eles bloqueiam todos os DNS, mas o loopback que o AdGuard atende.
É por isso que o estado funcional é `127.0.0.1`. O Failsafe
`AdGuardHome_DNS_Failsafe` (excepto `AdGuardHome_Fortress_Failsafe`, que
) Reaplicar a cada poucos minutos.

Decisão **:** não desactiva essa porta Failsafe ou aberta 53 sem revisão
privacidade Para fazer isso iria deixar o sistema sem resolução ou permitir vazamentos.

### 8. Ensaio DHCP de controlo (17: 48)

`test-dhcp-mode.ps1` foi executado com restauração automática em `finally`:

- `AdGuardHome_DNS_Failsafe`, o Guardião e o Cão de Guarda foram pausados.
- O `AdGuard_Block_Outbound_DNS_UDP/TCP` foi temporariamente desativado.
- Ethernet permaneceu em DHCP com DNS `192.168.0.1`.
- O TCP 53 de Roulter respondeu `True` mas as consultas DNS foram
**rejeitou** (`REFUSED`).
- O sistema e HTTPS falharam. o script restaurado regras, tarefas e
`127.0.0.1` imediatamente.
- O usuário aprovou explicitamente o status final `127.0.0.1`.

Conclusão: O roteador não oferece um DNS utilizável; O DHCP não pode resolver em
esta rede sem alterar o roteador ou permitir DNS público direto. O estado
`127.0.0.1` é o aprovado e apenas funcional.

## Alterações no repositório

| Ficero | Alterar |
|---|---|
| `scripts/test_fortress.ps1` | DNS real em 4 / 5 / 6 / 18 testes Teste 1 / 2 / 3 / 16 / 19 / 21 sem falso positivo WRNA honesto no Teste 17 |
| `scripts/watchdog.ps1` | Guardian com usuário S4U quando não é verificado o sistema Heartbeat existente |
| `scripts/install_fortress.ps1` | Relógio Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` e `set-adguard-upstreams.js` com o usuário S4U |
| `scripts/repair-system.ps1` | Consolidada: ACL, regras de entrada 3000 / 9050, tarefas S4U, endurecimento, DNS e variedade. `-SetSystemDns` fixo `127.0.0.1` Sem a bandeira não toca no DNS |
| `scripts/test-dhcp-mode.ps1` | DHCP diagnóstico com restauração automática não é uma corrida regular |
| `docs/VERIFICACION-2026-11-28.md` | Esse documento |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Referências e diagnóstico |

Cópias utilizadas na `C:\AdGuardHome`: `test_fortress.ps1`,
`fortress-health.ps1`, `watchdog.ps1` e `repair-system.ps1`. Os sistemas de
Só foi eliminada a utilização; DHCP diagnóstico vive apenas no repositório e não
Entendido.

## Provas finais

```text
[1] Puerto 53 UDP ... OK
[2] Túnel Tor SOCKS5 ... (Exit IP confirmada) OK
[3] DNS nativo de Tor ... OK
[4] Resolución DNS local ... (1892ms) OK
[5] Dominios .onion ... OK
[6] Bloqueo de telemetría ... OK
[7] GoodbyeDPI ... OK
[8] Centinela AI ... OK
[9] Decoy DNS ... OK
[10] Puerto 53 / ICS ... OK
[11] config\.env restringido ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe activo ... (activa: AdGuardHome_DNS_Failsafe) OK
[15] DoH del navegador ... OK
[16] Integridad del binario ... OK
[17] DNS real de Windows ... (Ethernet) OK
[18] Perfil DNS activo ... (puente DoH/Tor 127.0.0.1:5336) OK
[19] Watchdog y guardián ... OK
[20] Directorio protegido y recuperación ... OK
[21] Integridad de scripts y puertos ... OK
[22] LLMNR, NetBIOS, WPAD y SMBv1 ... OK
[23] Puente DoH/Tor ... (puente PID 15556) OK

TODAS LAS PRUEBAS SUPERADAS (23/23): FORTALEZA 100% ACTIVA
```

O Suite agora retorna o exame **0 somente se `$passed -eq $total`**. Qualquer
`FAILED` ou `WARN` produção **EXIT 1** de modo que CI ou um script não podem
jogar como sucesso uma suíte incompleta. `repair-system.ps1` também sai
com **EXIT 1** se o AdGuard não resolver após a reparação.

Comando reproduzido:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Partida salva em [test-final-20261128.txt](test-final-20261128.txt) e em
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limites e próximos passos

1. **Reinicie o Windows** para completar NetBIOS / SMBv1. O Suite já lê
status certo, mas o adaptador pode preservar NetBIOS até reiniciar.
2. **Não execute** `test-dhcp-mode.ps1` enquanto utiliza: desactivado
Regras temporárias anti-fuga para medir o DHCP. É auto-recuperado.
Mas isto não é um guião de produção. O DNS final será definido deliberadamente
com `repair-system.ps1 -SetSystemDns`.
3. **Não desactivar `AdGuardHome_DNS_Failsafe`** sem um plano alternativo: É dele.
Isso mantém o DNS no `127.0.0.1` como o AdGuard responde.
4. **Log by AdGuard:** `C:\AdGuardHome\AdGuardHome.log` retém entradas
serviço antigo e atualmente não escreve lá Não afeta a suíte. Se
Rever a configuração do `log.file`.
5. **GitHub:** publicado no ramo `main` de
`github.com/jpscalero/adguardhome-tor-dns-fortress` com
2.0.4. Nenhuma tag foi criada ou liberada automaticamente.

## Repositório e publicação

- Aposentadoria: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
(`origin`, ramo `main`).
- Estado: publicado na `main` com o compromisso da versão 2.0.4. inclui
mudanças anteriores para a fortaleza que estavam pendentes na árvore.
- Nenhuma tag foi criada ou liberada automaticamente. A versão do GitHub é gerada com
o fluxo de trabalho `release.yml` quando enviado para uma tag existente.

## Como Inverter

```powershell
# Revertir el hardening de red
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Volver a DHCP (solo si se acepta que el DNS automático puede no resolver)
# Diagnóstico DHCP (auto-restaura 127.0.0.1; no usar en producción)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restaurar el estado de la fortaleza desde el manifiesto
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Antes de reverter, exporte uma cópia de `AdGuardHome.yaml` e `config\.env`.
O manifesto não substitui um backup dos dados.
