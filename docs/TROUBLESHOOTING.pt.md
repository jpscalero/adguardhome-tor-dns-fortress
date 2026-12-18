# Solução de problemas

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Sem Internet após a instalação

1. Verifique se o AdGuard responde:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Execute o failsafe com rastreamento:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Se o log disser `EMERGENCY MODE`, o DNS já está em `1.1.1.1` e as
   regras antivazamento estão desativadas: você já tem sua rede de volta. Verifique por que o AdGuard não
   inicia (`AdGuardHome.log`).

## "Port 53 in use" ou o AdGuard não inicia

O `SharedAccess` (ICS) sequestra a porta. O instalador o neutraliza; se algo
o reativar (uma atualização, o hotspot móvel), execute novamente:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Aviso: com o `SharedAccess` desativado, o **hotspot móvel do Windows não
funciona**. O tethering USB funciona.

## O DNS funciona, mas domínios `.onion` não

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Se não houver endpoint, o `torrc` não tem `DNSPort`. Copie
`config/torrc.template` e reinicie o Tor.

## O Tor conecta, mas a latência é muito alta

Isso é esperado: toda consulta fria atravessa três saltos. Verifique se o cache do AdGuard
está ativo e se `MaxCircuitDirtiness` não está muito baixo (1800 s é o
valor recomendado). Se o provedor (ISP) limitar o Tor, habilite bridges no `torrc`.

## O sentinela não inicia ou reinicia em loop

O watchdog não o relança mais quando faltam credenciais. Verifique:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Causas típicas:

| Sintoma no log | Causa | Solução |
|---|---|---|
| `missing ADGUARD_PASSWORD` | `.env` ausente ou vazio | Crie `config/.env` a partir de `.env.example` |
| `AI_MODE=aggregate without GEMINI_API_KEY` | Chave ausente | Defina a chave ou `AI_MODE=off` |
| `No launcher` em `watchdog.log` | Os arquivos `.cmd` não foram copiados | Execute o instalador novamente |

## Muitos processos `wscript.exe` acumulados

Esse era o bug da versão 1.0.0: o watchdog iniciava um novo launcher a cada 30 s sem
verificar se já havia um em execução. A versão 2.0.0 evita isso com detecção de
launcher em andamento e um cooldown de 5 minutos. Para limpar os restantes:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome ou Edge ignoram a filtragem

Eles têm seu próprio DoH. Aplique a política e verifique em `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## A suíte exibe WARNING na verificação do chamariz (decoy)

Se o chamariz foi iniciado por SYSTEM, sua linha de comando não pode ser lida sem
elevação. É um **aviso**, não uma falha real: execute a suíte como
administrador.

## Quero desfazer tudo

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Ele mantém configuração, logs e backups, a menos que você adicione `-RemoveData`.

## O watchdog não atualiza o heartbeat (teste 13)

Se `watchdog.heartbeat` tiver horas ou dias, verifique a tarefa e sua identidade:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

O AdGuard executa um `permcheck` que pode remover SYSTEM da ACL do diretório. É por
isso que o watchdog deve ser executado com a conta de usuário administrador em S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Se o arquivo não puder ser lido/gravado, repare sua ACL em um console elevado:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Não registre o watchdog como SYSTEM novamente: a ACL pode removê-lo na próxima
inicialização do AdGuard.

## Wi-Fi ou IPv6 ainda usam o roteador

Se uma interface mantiver `192.168.0.1` ou um DNS IPv6 `fec0:...`, o problema não está
no AdGuard, mas na configuração do adaptador. Verifique todas as interfaces, incluindo
as virtuais e desconectadas:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Em um console **elevado**, reaplique o failsafe:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

O estado correto é `127.0.0.1` para IPv4 em toda interface não-loopback com um
endereço IP. Se a pilha IPv6 estiver habilitada, adicione `::1` e a verificação 17 realiza uma consulta
IPv6 real. Se estiver desabilitada por política (`DisabledComponents=255`), não há
endereço IPv6 para configurar e a suíte aceita IPv4 como estado completo.
Detalhe: [docs/DNS-ALL-INTERFACES-2026-11-28.pt.md](DNS-ALL-INTERFACES-2026-11-28.pt.md).

## O DNS volta para 127.0.0.1 sozinho

Esse é o comportamento esperado do failsafe `AdGuardHome_DNS_Failsafe`: se o
AdGuard responder, ele adota `127.0.0.1` para que o sistema nunca fique sem DNS.
Isso não é um vazamento nem uma falha do teste 17.

As regras `AdGuard_Block_Outbound_DNS_UDP` e `AdGuard_Block_Outbound_DNS_TCP`
bloqueiam a porta 53 para **qualquer** programa (`Program=Any`), incluindo o roteador. É por
isso que o DHCP (`192.168.0.1`) não resolve; o único estado funcional é
`127.0.0.1`. Verifique com:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

O script `test-dhcp-mode.ps1` é um diagnóstico: ele desativa temporariamente as regras de DNS
53, mede o DHCP e **restaura apenas** `127.0.0.1`, as regras e as
tarefas. Não o utilize como configuração permanente. Para definir o DNS deliberadamente, use:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

Nesta rede o roteador rejeita DNS mesmo com as regras desativadas, portanto o DHCP não
resolve. Não abra a porta 53 esperando corrigir isso.

## NetBIOS ainda está em 1/2 após o hardening

O registro já está em `NetbiosOptions=2`, mas o adaptador pode manter o
estado anterior até reiniciar. Execute `harden-network-protocols.ps1` e reinicie
o Windows; não há necessidade de executar o hardening novamente.

## Acesso negado a fortress.manifest.json (teste 21)

O manifesto não contém segredos e deve ser legível sem elevação. Em um
console elevado:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenere o manifesto após alterar scripts; caso contrário, o teste 21 também falhará
com um hash desatualizado.

## Tor bloqueado: bridges (`tor-bridges.ps1`)

Se o bootstrap do Tor travar ou as sondagens de saída falharem persistentemente:

```powershell
# Diagnostics and torrc validation
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Ensure ControlPort 9051 if missing from torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Dry-run and apply snowflake (or obfs4 with -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revert bridges
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alertas não chegam (`fortress-alerts.ps1`)

1. Verifique o status atual (os tokens permanecem mascarados):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Confirme que `ALERTS_ENABLED=1` está definido em `config\.env`.
3. `NTFY_URL` só aceita `https://` ou `http://127.0.0.1` / `http://localhost`
   (URLs HTTP simples externas são rejeitadas para que metadados do host nunca sejam enviados em
   texto claro).
4. Se um alerta foi ignorado como `rate-limited`, ele ainda está dentro de
   `ALERT_MIN_INTERVAL` (padrão de 300 s por código).

## Rotação revertida (`rotate-upstream.ps1`)

Se `rotate-upstream.ps1` reverter (`rolledBack=true` em
`data\upstream-rotation.state.json`), o backup `.bak-rotation-*` foi restaurado
automaticamente porque `--check-config`, uma invariante YAML ou a sondagem pós-troca em
`127.0.0.1:53` falhou. Inspecione os candidatos e execute um dry-run sem gravar:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Um site legítimo exibe `ERR_ADDRESS_INVALID` (ex.: `netflix.com`)

O Snort opera em modo IDS passivo e **não** descarta tráfego. Se o navegador exibir `ERR_ADDRESS_INVALID`, o AdGuard Home está retornando `0.0.0.0` porque esse serviço está habilitado em `filtering.blocked_services.ids` ou corresponde a uma regra de bloqueio em `C:\AdGuardHome\AdGuardHome.yaml`.

1. Inspecione o motivo do bloqueio no painel web (`http://127.0.0.1:3000` -> *Filters -> Blocked services* ou *Query log*).
2. Desbloqueie o serviço se necessário, limpe o cache DNS do Windows (`Clear-DnsClientCache`) e faça uma recarga forçada (`Ctrl+F5`).

## `snort.exe -V` ou `SnortIDS` falha devido a DLLs de 32 bits ou `Npcap`

O instalador oficial do Snort 2.9.20 Win64 instala DLLs WinPcap de 32 bits (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) dentro de `C:\Snort\bin\`. Execute `scripts\setup-snort.ps1` (ou mova-as para `C:\Snort\bin\legacy-x86-winpcap-bak\` e adicione `C:\Windows\System32\Npcap` ao início do `PATH` da máquina) sem tocar no `WinDivert`.

Para verificar toda a pilha IDS + Fortress em 1 clique, dê um duplo clique em `COMPROBAR_SNORT.cmd` (ou execute `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Usando The Fortress em universidades, locais de trabalho e com VPN

Conectar um host **The Fortress** em uma rede institucional (campus universitário, *eduroam*, hospital, escritório corporativo) ou combiná-lo com uma **VPN** (institucional ou comercial) cria interações específicas entre as regras locais da Windows Filtering Platform (WFP), túneis Tor/`WinDivert` e adaptadores de rede virtuais. Abaixo está o detalhamento exato camada por camada quando o acesso à Internet cai nesses ambientes.

```mermaid
flowchart TD
    Net["🏫 Rede universitária / corporativa ou VPN"] --> Gate{"Portal cativo ou bloqueio de Tor/53?"}
    Gate -->|"Portal cativo / Sem Internet antes do login"| Fail1["⚠️ Failsafe vê 127.0.0.1:53 TCP ativo<br/>NÃO ativa EMERGENCY; Firewall bloqueia :53 DHCP"]
    Gate -->|"Firewall NGFW bloqueia Tor ou UDP :53"| Fail2["⚠️ Tor 9050 ou Unbound 5335 bloqueados<br/>Bridge 5336 retorna SERVFAIL"]
    Gate -->|"VPN Split-DNS ou Kill-Switch ativo"| Fail3["⚠️ failsafe/analyzer forçam 127.0.0.1 na NIC VPN<br/>Bloqueio :53/NRPT quebra intranet ou Kill-Switch"]
    Gate -->|"Filtro HaGeZi + MTU do GoodbyeDPI"| Fail4["⚠️ filter_52 bloqueia host VPN ou WinDivert<br/>fragmenta pacotes VPN de MTU baixo"]
```

### Cenário 1: Queda de Internet em uma universidade / instituição usando apenas o DNS do Fortress

Mesmo quando **nenhuma VPN** ainda está ativa, o acesso à Internet pode cair no Wi-Fi de um campus ou em uma porta cabeada por cinco motivos técnicos específicos:

1. **Impasse em malha fechada por portal cativo (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` verifica a integridade do AdGuard por meio de uma checagem de socket TCP em `127.0.0.1:53` (`Test-AdGuard53`), e não resolvendo domínios externos (especificamente para evitar falsos positivos quando um único upstream trava).
   - Como `AdGuardHome.exe` permanece ativo localmente, o failsafe **NÃO entra em `EMERGENCY MODE`**: ele mantém `127.0.0.1` no adaptador Wi-Fi e mantém `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) habilitado.
   - O gateway do campus intercepta ou exige seu DNS DHCP interno (`10.x.x.x` / `172.16.x.x`) para resolver o portal de login antes de liberar o tráfego de saída. Enquanto isso, o Tor (`9050`) não consegue fazer bootstrap -> `doh-tor-bridge.js` (`5336`) retorna `SERVFAIL`, e o Windows não consegue resolver o portal via UDP `:53` simples porque o firewall o bloqueia.
2. **Firewall do campus bloqueando nós Tor diretos ou IPs DoH públicos**:
   - NGFWs/IPS institucionais frequentemente bloqueiam portas de diretório/OR do Tor (`9001`, `9030`, assinaturas TLS do Tor) e endereços IP DoH conhecidos.
   - Sintoma: o Windows exibe conexão limitada ou *Sem Internet*; `127.0.0.1:53` responde localmente, mas consultas não em cache expiram (`upstream_timeout: 5s` em `AdGuardHome.yaml` expira antes mesmo do timeout de `12s` de `doh-tor-bridge.js`).
   - Correção: habilite **bridges do Tor (`snowflake` ou `obfs4`)** via `scripts\tor-bridges.ps1` e mude para o perfil **`censorship`** (`upstream_timeout: 10s`).
3. **Inspeção TLS institucional (proxy MITM) ou proxy WPAD/PAC obrigatório**:
   - `doh-tor-bridge.js` valida estritamente o certificado TLS contra `dns.quad9.net` / `cloudflare-dns.com` em IPs fixos via SOCKS5. Se o campus impuser um proxy MITM HTTPS antes do acesso externo, a validação TLS estrita falha de forma fechada (fail-closed), a menos que bridges do Tor contornem o proxy.
   - Além disso, `scripts/harden-network-protocols.ps1` define `AutoDetect = 0` e `DisableWpad = 1`: se a instituição exigir autodescoberta WPAD/PAC para acesso web, os navegadores travarão mesmo quando o DNS estiver funcionando.
4. **Uso do perfil `privacy` (Unbound recursivo `:5335`)**:
   - `privacy` envia consultas `53/UDP` diretas em texto claro do Unbound para servidores raiz/TLD/autoritativos. Praticamente todas as redes de campus e públicas bloqueiam `53/UDP` de saída direto fora de seus próprios resolvedores DNS DHCP, causando `SERVFAIL` total imediato até voltar para `tor`.
5. **`GoodbyeDPI` (`WinDivert64.sys`) conflitando com NAC 802.1X ou middleboxes rígidos**:
   - Redes que usam agentes NAC ou middleboxes DPI que rejeitam divisão de `ClientHello` TCP ou truques de TTL podem descartar conexões HTTPS silenciosamente (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) logo após a resolução de DNS ter sucesso.

### Cenário 2: Queda de Internet ao combinar uma VPN + The Fortress DNS

Ativar uma **VPN** (institucional como *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *WireGuard*; ou comercial como *Mullvad*, *ProtonVPN*, *Tailscale*) sobre o **The Fortress** pode acionar **sete mecanismos de falha em colisão** que interrompem tanto a intranet do campus quanto a Internet pública:

1. **Adaptador VPN virtual sobrescrito de volta para `127.0.0.1` por `failsafe-dns.ps1` e `fortress-analyzer.ps1`**:
   - Tanto `Get-TargetAdapters` (`failsafe-dns.ps1`) quanto `Get-FortressAdapters` (`fortress-analyzer.ps1`) selecionam todos os adaptadores (`Get-NetAdapter -IncludeHidden`) que possuem um IP e não se chamam `*Loopback*` — o que **captura toda NIC VPN virtual** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - A cada `1–2 minutos` eles reescrevem o DNS do adaptador VPN de volta para `127.0.0.1` (`::1`) e reabilitam `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Quebra de Split-DNS, Intranet do Campus e NRPT do Windows**:
   - VPNs universitárias/corporativas empurram servidores DNS privados (`10.x.x.x` / `172.16.x.x`) e regras **NRPT** (*Name Resolution Policy Table*) do Windows para sufixos internos (`*.uni.local`, portais do campus).
   - Uma vez que o adaptador VPN é forçado para `127.0.0.1`, o AdGuard encaminha esses hostnames internos via Tor para Quad9/Cloudflare (`NXDOMAIN`). Se o Windows os rotear via NRPT diretamente para o DNS `53/UDP/TCP` da VPN, `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) os descarta silenciosamente. Muitos clientes VPN detectam falha de DNS ou adulteração de política e **derrubam o túnel ou bloqueiam todo o tráfego**.
3. **Colisão direta com Kill-Switches / regras WFP de VPN comercial Full-Tunnel**:
   - Regras antivazamento de VPNs comerciais frequentemente bloqueiam DNS loopback local `127.0.0.1:53` ou pacotes fora do túnel, enquanto as regras WFP do Fortress (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloqueiam os servidores DNS do provedor de VPN. Ambos os firewalls descartam o DNS um do outro (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Endpoint VPN bloqueado por `HaGeZi filter_52`**:
   - `config/AdGuardHome.template.yaml` habilita **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** por padrão. Quando um cliente VPN resolve o hostname do seu gateway (`vpn.university.edu` ou relays comerciais) via AdGuard Home, essa lista pode retornar `0.0.0.0` / `NXDOMAIN` e impedir o túnel de conectar ou reconectar.
5. **Reconstrução de circuito Tor-sobre-VPN e incompatibilidade de timeout (`5s` vs `12s`)**:
   - Alternar uma VPN altera a rota padrão do Windows enquanto `tor.exe` (`9050`) mantém sockets vinculados ao enlace anterior -> o Tor precisa reconstruir circuitos de 3 saltos *dentro* do túnel VPN (10–30 s). O `upstream_timeout: 5s` do AdGuard expira antes que `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) retorne uma resposta, inundando as consultas com `SERVFAIL`.
6. **Segmentação dupla (`GoodbyeDPI` + MTU menor da VPN)**:
   - WireGuard (`MTU ~1420`) e OpenVPN/IPsec (`MTU 1280–1380`) reduzem os tamanhos de payload. Combinar isso com a divisão de cabeçalho TCP / manipulação de janela do `WinDivert` causa handshakes TLS travados (`ERR_CONNECTION_TIMED_OUT`).
7. **Colisão de sub-rede com `VirtualAddrNetworkIPv4 10.192.0.0/10` do Tor**:
   - Em `config/torrc.template`, o Tor mapeia serviços `.onion` dentro de `10.192.0.0/10` (`10.192.0.0`–`10.255.255.255`). Se a rede do campus ou o pool da VPN alocar endereços dentro dessa faixa, o roteamento colide com a sub-rede virtual do Tor.

### Diagnósticos em ambientes universitários ou de VPN

Execute estes comandos no **PowerShell elevado (Administrador)**:

```powershell
# 1. Inspect DNS assigned to every interface (including hidden/VPN adapters)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Inspect institutional NRPT rules and default routes
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Inspect DoH/Tor bridge, analyzer and failsafe logs
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Isolate whether the failure is DNS, Tor exit or TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Operação segura e procedimentos de remediação

#### Opção A: Coexistência mantendo AdGuard + Tor ativos (VPN de campus Split-DNS ou Wi-Fi censurado)

1. Libere o gateway VPN institucional nas *Custom filtering rules* do AdGuard (`http://127.0.0.1:3000`) para que `HaGeZi filter_52` nunca o bloqueie:
   ```adblock
   @@||vpn.your-university.edu^$important
   ```
2. Mude para o perfil `censorship` (`upstream_timeout: 10s`) e habilite bridges `snowflake` se relays Tor estiverem bloqueados:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Se páginas HTTPS travarem no Wi-Fi do campus ou na VPN enquanto o DNS funciona, pause apenas o `GoodbyeDPI` (o DNS sobre Tor permanece ativo):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Se a LAN/VPN institucional usar `10.192.0.0/10`, altere `VirtualAddrNetworkIPv4` em `%APPDATA%\tor\torrc` (ou `C:\AdGuardHome\tor\torrc`) para `172.16.0.0/12` e reinicie `tor`.

#### Opção B: Pausa temporária limpa (portais cativos, WPAD/PAC obrigatório ou VPN com Kill-Switch incompatível)

> **Importante:** Executar apenas `failsafe-dns.ps1 -Restore` não é suficiente, pois `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) e `AdGuardHome_Fortress_Guard` (10 min) restaurarão automaticamente `127.0.0.1` e as regras de firewall em poucos minutos.

**1. Pause o The Fortress de forma limpa enquanto autentica ou usa uma VPN incompatível:**
```powershell
$fortressTasks = @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)
foreach ($t in $fortressTasks) {
  Stop-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
  Disable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*watchdog.ps1*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

# Reset adapters to automatic DHCP DNS and disable WFP anti-leak rules
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Only if the campus mandates WPAD / PAC proxy autodiscovery:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Rearme o The Fortress após concluir (depois do login no portal cativo ou após desconectar a VPN):**
```powershell
foreach ($t in @(
  'AdGuardHome_Fortress_Watchdog',
  'AdGuardHome_Fortress_Guard',
  'AdGuardHome_Fortress_Failsafe',
  'AdGuardHome_Fortress_Analyzer'
)) {
  Enable-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue | Out-Null
  Start-ScheduledTask -TaskName $t -ErrorAction SilentlyContinue
}
# If you ran network -Undo earlier:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catálogo estendido de causas de queda da Internet

Além de ambientes universitários e de VPN, a matriz abaixo cobre todas as outras causas conhecidas de perda total ou parcial de Internet no Windows 11/10 com esta pilha:

| Causa da queda | Sintoma típico | Diagnóstico exato | Resolução |
|---|---|---|---|
| **Portal cativo (hotel, aeroporto, trem, hospital)** | O Wi-Fi mostra "Conectado, sem Internet"; o portal de login nunca abre. | `failsafe-dns.ps1` vê TCP `127.0.0.1:53` aberto e mantém `:53/UDP` bloqueado para o DHCP do roteador. | Use a **Opção B (Pausa temporária limpa)** acima para fazer login e depois rearme. |
| **Desvio do relógio do sistema (NTP bloqueado / CMOS morta / dual-boot)** | Quase **todos** os domínios retornam `SERVFAIL` e o Tor recusa o bootstrap apesar do link funcionando. | Verifique `Get-Date` e `w32tm /query /status`. O Tor rejeita timestamps de consenso defasados e o DNSSEC (`enable_dnssec: true`) trata assinaturas `RRSIG` válidas como expiradas. | Force a sincronização do relógio (`w32tm /resync /force` ou configurações de Data e Hora do Windows) e reinicie `tor` e `AdGuardHome`. |
| **Perfil `privacy` (Unbound `5335`) bloqueado por filtro `:53` do ISP/público** | A Internet cai imediatamente após alternar para `-Profile privacy`, mas funciona em `tor`. | `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` dá timeout porque a porta `53/UDP` direta de saída está bloqueada. | Volte para `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Redes somente IPv6 ou RDNSS invasor (`fec0:...`) vs `aaaa_disabled: true`** | Tethering móvel ou campus somente IPv6 fornece apenas conectividade IPv6 ou força DNS IPv6 do provedor. | `Get-DnsClientServerAddress -AddressFamily IPv6` mostra DNS estrangeiro ou a rota padrão IPv4 está ausente em `Get-NetRoute`. | Revise `ClientUseIPv6` no `torrc` e `aaaa_disabled` em `AdGuardHome.yaml`, ou pause temporariamente via Opção B. |
| **Suspensão/hibernação ou troca Wi-Fi <-> Dock USB/Tether (`Wi-Fi 2`, `Ethernet 2`)** | Após despertar ou trocar de NIC, as consultas travam por 30–90 s ou falham continuamente. | `watchdog.ps1` só sincroniza `bind_hosts` para os aliases literais `Wi-Fi` e `Ethernet`, e sockets TCP/HTTP2 obsoletos permanecem abertos dentro do Tor e `doh-tor-bridge.js`. | `Restart-Service tor -Force`, reinicie `AdGuardHome_Fortress_DoHBridge`, execute `Clear-DnsClientCache` e `brave://restart` / `chrome://restart`. |
| **Bridge DoH/Tor `5336` fora do ar ou com fila esgotada** | `AdGuardHome` responde `:53` TCP, mas todos os domínios fora do cache retornam `SERVFAIL`. | `Test-NetConnection 127.0.0.1 -Port 5336` falha ou `C:\AdGuardHome\doh-bridge.log` mostra erros repetidos de SOCKS5/TLS. | Execute `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` ou reinicie `AdGuardHome_Fortress_DoHBridge`. |
| **Queda manual/inesperada de `AdGuardHome` dentro da janela de 2 min do failsafe** | A navegação para logo após o AdGuard parar até o próximo ciclo do failsafe executar. | `Get-Service AdGuardHome` está `Stopped` enquanto `AdGuard_Block_Outbound_DNS_UDP/TCP` permanecem habilitadas. | Execute `Start-Service AdGuardHome` ou acione `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace`. |
| **`GoodbyeDPI` incompatível com EDR, anti-cheat ou DPI rígido do ISP** | `Resolve-DnsName github.com -Server 127.0.0.1` tem sucesso, mas os navegadores travam (`ERR_CONNECTION_RESET`). | Parar o `GoodbyeDPI` restaura imediatamente o carregamento das páginas. | `Stop-Service GoodbyeDPI -Force` (mantém ativa a proteção completa de DNS sobre Tor). |
| **Bloqueios seletivos falsos (`ERR_ADDRESS_INVALID` / HaGeZi / AI Sentinel)** | Serviços legítimos específicos ou CDNs falham ao carregar enquanto outros funcionam. | Verifique *Query log* em `http://127.0.0.1:3000` para `0.0.0.0` (`blocked_services`) ou regras dinâmicas de quarentena de `ai_dns_guard.js`. | Desbloqueie o serviço ou adicione `@@||domain^$important`, depois execute `Clear-DnsClientCache` e `Ctrl+F5`. |
| **Entry Guard do Tor inativo ou limitação (throttling) do ISP** | `tor` está `Running` em `9050`, mas `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` falha repetidamente. | `scripts\tor-bridges.ps1 -Check` relata falhas persistentes de saída. | Rotacione os circuitos (`SIGNAL NEWNYM`) ou habilite `snowflake`/`obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Verificação Zero-Trust (provando que nada é simulado)

Para verificar de forma empírica e independente (além de `test_fortress.ps1` e `verify_snort.ps1`) que o firewall bloqueia vazamentos reais em `8.8.8.8`/`853`, que o DNSSEC rejeita `dnssec-failed.org`, que o Tor realmente tunela o tráfego fora do seu ISP, que `alert.ids` cresce byte a byte em quadros reais e que o Watchdog revive serviços encerrados em `< 40 s`, siga os 8 testes em **[VERIFICACION-CERO-CONFIANZA.pt.md](VERIFICACION-CERO-CONFIANZA.pt.md)**.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](../CHANGELOG.en.md) / [CHANGELOG.md](../CHANGELOG.md).
