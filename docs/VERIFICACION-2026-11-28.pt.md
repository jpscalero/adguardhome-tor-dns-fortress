# Verificação e correções da fortaleza — 2026-11-28

[English](VERIFICACION-2026-11-28.en.md) · [Español](VERIFICACION-2026-11-28.md) · [Français](VERIFICACION-2026-11-28.fr.md) · [Deutsch](VERIFICACION-2026-11-28.de.md) · [Português](VERIFICACION-2026-11-28.pt.md) · [Italiano](VERIFICACION-2026-11-28.it.md) · [Polski](VERIFICACION-2026-11-28.pl.md) · [Русский](VERIFICACION-2026-11-28.ru.md) · [中文](VERIFICACION-2026-11-28.zh.md) · [العربية](VERIFICACION-2026-11-28.ar.md) · [Ελληνικά](VERIFICACION-2026-11-28.el.md) · [Svenska](VERIFICACION-2026-11-28.sv.md)

**Versão do pacote: `2.0.4`.**

## Resultado

A suíte completa foi concluída com **23/23 testes aprovados** após corrigir as falhas de ACL,
heartbeat, NetBIOS e robustez dos testes de DNS.

- **Antes:** 20/23.
- **Depois:** 23/23.
- **DNS do sistema:** `127.0.0.1` (AdGuard Home).
- **Internet:** funcionando através do AdGuard/Tor; `example.com` resolve.
- **Serviços:** AdGuard Home, Tor SOCKS5 `9050`, DNS nativo do Tor `5350`, ponte DoH
  `5336` e watchdog ativos.
- **Manifesto:** 38 arquivos, regenerado e legível.
- **NetBIOS/SMBv1:** desativados; uma reinicialização está pendente para que a alteração do NetBIOS
  entre totalmente em vigor.

> **Nota importante sobre o DNS:** no início desta rodada, o adaptador Ethernet
> já tinha `127.0.0.1` como DNS. Foi feita uma tentativa de retorná-lo ao DHCP para
> respeitar a condição de não definir o DNS manualmente, mas o failsafe
> (`AdGuardHome_DNS_Failsafe`) o aplicou novamente e, além disso, as regras
> `AdGuard_Block_Outbound_DNS_UDP/TCP` bloqueiam a porta 53 para **qualquer** programa.
> Com DHCP, o sistema ficava sem resolução; com `127.0.0.1`, funciona.
> `127.0.0.1` foi mantido para não interromper a Internet. Nenhuma configuração nova foi deixada:
> era o estado pré-existente que o failsafe mantém.

## Linha de base

Execução inicial:

```text
[13] Recent watchdog heartbeat ... (20654s) FAILED
[21] Script integrity and sensitive ports ... Access denied to
     fortress.manifest.json ... FAILED
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... (pending: NetBIOS (1/2)) WARNING
20 of 23 tests passed
```

Erros de acesso negado também apareceram ao ler `edition-hardening.report.json`
e `fortress.manifest.json` a partir da conta de usuário.

## Causas raiz e correções

### 1. Heartbeat desatualizado (teste 13)

**Causa:** o watchdog era executado como `SYSTEM`. O `permcheck` do AdGuard Home remove a
entrada `SYSTEM` da ACL do diretório na inicialização, portanto o processo não conseguia mais
gravar `watchdog.heartbeat`. Além disso, a tarefa `AdGuardHome_Fortress_Watchdog`
estava parada.

**Correção:**

- Watchdog e guard registrados novamente com a conta `ARCKANGEL\jpsca` usando
  `LogonType = S4U` e `RunLevel = Highest`, e não como `SYSTEM`.
- `watchdog.heartbeat` passou a pertencer ao grupo Administradores, com gravação para
  Administradores e leitura para Usuários, mantendo gravação para SYSTEM.
- Watchdog reiniciado; heartbeat verificado aos 10 s e depois aos 3 s na suíte
  final.

### 2. Acesso negado ao manifesto e ao relatório (teste 21)

**Causa:** os arquivos JSON de diagnóstico tinham uma ACL que não incluía leitura para
`BUILTIN\Users`; a suíte é executada sem elevação.

**Correção:**

- `takeown /A` e `icacls` com SIDs (`*S-1-5-32-545:R`, `*S-1-5-32-544:F`,
  `*S-1-5-18:F`) em `fortress.manifest.json`, `edition-hardening.report.json`,
  `network-hardening.state.json` e `watchdog.heartbeat`.
- Manifesto regenerado com `integrity-check.ps1 -Create`; 38 arquivos.
- O manifesto e o relatório podem ser lidos sem elevação.

### 3. NetBIOS pendente (teste 22)

**Causa:** o hardening não havia conseguido ser concluído porque
`network-hardening.state.json` não tinha acesso de gravação para Administradores.

**Correção:**

- A ACL do estado foi corrigida e
  `harden-network-protocols.ps1 -TargetDir C:\AdGuardHome` foi executado com saída 0.
- LLMNR, WPAD, NetBIOS sobre TCP/IP (1 adaptador) e servidor SMBv1 desativados.
- **Pendente:** reiniciar para que o NetBIOS e o SMBv1 entrem totalmente em vigor; o estado do
  registro já está correto.

### 4. Testes de DNS frágeis (testes 4, 5, 6 e 18)

**Causa:** a suíte usava `Resolve-DnsName -QuickTimeout` e `nslookup -port`,
que são pouco confiáveis entre versões do Windows e podiam gerar falsos positivos ou
travamentos.

**Correção:**

- As verificações usam `Test-FortressDnsQuery` de `fortress-health.ps1`: consulta DNS
  real, tempo limite explícito, porta explícita e RCODE.
- O teste 5 (`.onion`) e o teste 6 (NXDOMAIN) usam a mesma sonda.
- O teste 18 usa a sonda na porta 5335/5336, sem depender do `nslookup`.
- O teste 17 retorna **WARN** se o DNS for automático: essa é a ativação final
  pendente, não uma falha da fortaleza. Com `127.0.0.1`, retorna OK.
- Revisão de falsos positivos: os testes 1/3 rejeitam associações fora de loopback; o teste 2
  exige confirmar `IsTor` com 3 tentativas e tempo limite de 15 s (o primeiro circuito Tor
  pode demorar um pouco); o teste 14 exige um failsafe ativo; o teste 16 emite aviso
  se o hash estiver ausente; o teste 19 emite aviso se watchdog/guard estiverem desativados; o teste 21
  emite aviso se `integrity-check.ps1` estiver ausente.

### 5. Watchdog e guard como SYSTEM

**Causa:** a ACL do AdGuard remove SYSTEM; o guard e o watchdog podiam ficar
sem permissão para gravar logs/heartbeat.

**Correção:**

- `watchdog.ps1` e `install_fortress.ps1` registram as tarefas com o usuário
  atual (S4U, Highest) quando não estiverem em execução como SYSTEM.
- O guard mantém a lógica de elevação, mas não força mais SYSTEM em uma instalação
  normal.
- O heartbeat é gravado no início de cada ciclo; uma falha de gravação não
  interrompe o watchdog.

### 6. `repair-system.ps1` alterava o DNS sem aviso

**Causa:** o script fixava `127.0.0.1` em cada adaptador IPv4 toda vez que era executado.
Era por isso que a Ethernet permanecia manual após uma restauração para DHCP.

**Correção:**

- Novo parâmetro `-SetSystemDns`. Sem ele, o script **não toca no DNS** e
  registra uma mensagem no log.
- A ativação final deve ser explícita:
  `powershell -File scripts\repair-system.ps1 -SetSystemDns`.
- O instalador continua fixando `127.0.0.1` como parte da instalação; esse é o
  comportamento esperado da fortaleza.

### 7. DNS automático não é viável com as regras antivazamento

**Evidência:** após `Set-DnsClientServerAddress -ResetServerAddresses`, a
interface ficou em `192.168.0.1` com DHCP ativo, mas:

- `Resolve-DnsName example.com` atingiu o tempo limite.
- `Resolve-DnsName example.com -Server 192.168.0.1` também atingiu o tempo limite.
- `Resolve-DnsName example.com -Server 9.9.9.9` também atingiu o tempo limite.
- `Resolve-DnsName example.com -Server 127.0.0.1` retornou `104.20.23.154`.
- O log do failsafe mostrou às 17:40:
  `Ethernet: foreign DNS 192.168.0.1; AdGuard answers, adopting 127.0.0.1`.

As regras `AdGuard_Block_Outbound_DNS_UDP` e `AdGuard_Block_Outbound_DNS_TCP`
têm `Program = Any`, `RemoteAddress = Any` e `RemotePort = 53`; elas bloqueiam todo o
DNS, exceto o loopback onde o AdGuard escuta. É por isso que o estado funcional
é `127.0.0.1`. O failsafe `AdGuardHome_DNS_Failsafe` (diferente de
`AdGuardHome_Fortress_Failsafe`, que está desativado) o reaplica a cada poucos
minutos.

**Decisão:** não desativar esse failsafe nem abrir a porta 53 sem uma revisão de
privacidade; fazer isso deixaria o sistema sem resolução ou permitiria vazamentos.

### 8. Teste controlado de DHCP (17:48)

`test-dhcp-mode.ps1` foi executado com restauração automática em `finally`:

- `AdGuardHome_DNS_Failsafe`, o guard e o watchdog foram pausados.
- `AdGuard_Block_Outbound_DNS_UDP/TCP` foram temporariamente desativadas.
- A Ethernet foi deixada em DHCP com DNS `192.168.0.1`.
- A porta TCP 53 do roteador respondeu `True`, mas as consultas DNS foram **rejeitadas**
  (`REFUSED`).
- O sistema e o HTTPS falharam; o script restaurou as regras, as tarefas e
  `127.0.0.1` imediatamente.
- O usuário aprovou explicitamente o estado final `127.0.0.1`.

Conclusão: o roteador não oferece um DNS utilizável; o DHCP não consegue resolver nesta
rede sem alterar o roteador ou permitir DNS público direto. O estado
`127.0.0.1` é o aprovado e o único funcional.

## Alterações no repositório

| Arquivo | Alteração |
|---|---|
| `scripts/test_fortress.ps1` | Sonda DNS real nos testes 4/5/6/18; testes 1/2/3/14/16/19/21 sem falsos positivos; WARN honesto no teste 17 |
| `scripts/watchdog.ps1` | Guard com o usuário S4U quando não for SYSTEM; heartbeat existente verificado |
| `scripts/install_fortress.ps1` | Copia `fortress-health.ps1`, `fortress-doctor.ps1`, `repair-system.ps1`, `dns-probe.js` e `set-adguard-upstreams.js`; watchdog com o usuário S4U |
| `scripts/repair-system.ps1` | Consolidado: ACL, regras de entrada 3000/9050, tarefas S4U, hardening, espera de DNS e manifesto. `-SetSystemDns` fixa `127.0.0.1`; sem a flag não toca no DNS |
| `scripts/test-dhcp-mode.ps1` | Diagnóstico de DHCP com restauração automática; não faz parte do runtime normal |
| `docs/VERIFICACION-2026-11-28.md` | Este documento |
| `README.md`, `CHANGELOG.md`, `docs/TROUBLESHOOTING.md` | Referências e diagnósticos |

Cópias implantadas em `C:\AdGuardHome`: `test_fortress.ps1`, `fortress-health.ps1`,
`watchdog.ps1` e `repair-system.ps1`. Os patches pontuais foram removidos; o diagnóstico
de DHCP vive apenas no repositório e não é copiado para o runtime.

## Evidência final

```text
[1] Port 53 UDP ... OK
[2] Tor SOCKS5 tunnel ... (Exit IP confirmed) OK
[3] Tor native DNS ... OK
[4] Local DNS resolution ... (1892ms) OK
[5] .onion domains ... OK
[6] Telemetry blocking ... OK
[7] GoodbyeDPI ... OK
[8] AI Sentinel ... OK
[9] Decoy DNS ... OK
[10] Port 53 / ICS ... OK
[11] config\.env restricted ... OK
[12] DoT 853 / mDNS 5353 ... OK
[13] Heartbeat ... (19s) OK
[14] Failsafe active ... (active: AdGuardHome_DNS_Failsafe) OK
[15] Browser DoH ... OK
[16] Binary integrity ... OK
[17] Real Windows DNS ... (Ethernet) OK
[18] Active DNS profile ... (DoH/Tor bridge 127.0.0.1:5336) OK
[19] Watchdog and guard ... OK
[20] Protected directory and recovery ... OK
[21] Script integrity and ports ... OK
[22] LLMNR, NetBIOS, WPAD and SMBv1 ... OK
[23] DoH/Tor bridge ... (bridge PID 15556) OK

ALL TESTS PASSED (23/23): FORTRESS 100% ACTIVE
```

A suíte agora retorna **exit 0 apenas se `$passed -eq $total`**. Qualquer `FAILED` ou
`WARN` produz **exit 1**, para que o CI ou um script não possa interpretar uma suíte
incompleta como sucesso. `repair-system.ps1` também encerra com **exit 1** se o AdGuard não
resolver após o reparo.

Comando reproduzido:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\test_fortress.ps1
```

Saída salva em [test-final-20261128.txt](test-final-20261128.txt) e em
`C:\AdGuardHome\data\test-final-20261128.txt`.

## Limitações e próximos passos

1. **Reiniciar o Windows** para concluir NetBIOS/SMBv1. A suíte já lê o
   estado correto, mas o adaptador pode manter o NetBIOS até a reinicialização.
2. **Não executar** `test-dhcp-mode.ps1` durante o horário de trabalho: ele desativa
   temporariamente as regras antivazamento para medir o DHCP. Ele se autorrestaura, mas não é um
   script de produção. O DNS final é definido deliberadamente com
   `repair-system.ps1 -SetSystemDns`.
3. **Não desativar `AdGuardHome_DNS_Failsafe`** sem um plano alternativo: ele
   é o que mantém o DNS em `127.0.0.1` enquanto o AdGuard responde.
4. **Log do AdGuard:** `C:\AdGuardHome\AdGuardHome.log` mantém entradas antigas e o
   serviço atual não grava lá; isso não afeta a suíte. Se você
   precisar de diagnósticos do serviço, revise a configuração de `log.file`.
5. **GitHub:** publicado no branch `main` de
   `github.com/jpscalero/adguardhome-tor-dns-fortress` com o commit da versão
   2.0.4. Nenhuma tag ou release foi criada automaticamente.

## Repositório e publicação

- Remoto: `https://github.com/jpscalero/adguardhome-tor-dns-fortress.git`
  (`origin`, branch `main`).
- Status: publicado em `main` com o commit da versão 2.0.4; inclui as
  alterações anteriores da fortaleza que estavam pendentes na árvore.
- Nenhuma tag ou release foi criada automaticamente. A release do GitHub é gerada pelo
  workflow `release.yml` quando acionado sobre uma tag existente.

## Como reverter

```powershell
# Revert the network hardening
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\harden-network-protocols.ps1 -Undo

# Back to DHCP (only if you accept that automatic DNS may not resolve)
# DHCP diagnostic (self-restores 127.0.0.1; do not use in production)
powershell -ExecutionPolicy Bypass -File scripts\test-dhcp-mode.ps1

# Restore the fortress state from the manifest
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Restore -TargetDir C:\AdGuardHome
```

Antes de reverter, exporte uma cópia de `AdGuardHome.yaml` e `config\.env`; o
manifesto não substitui um backup de dados.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
