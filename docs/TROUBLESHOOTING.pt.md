# Resolução de problemas

[English](TROUBLESHOOTING.en.md) · [Español](TROUBLESHOOTING.md) · [Français](TROUBLESHOOTING.fr.md) · [Deutsch](TROUBLESHOOTING.de.md) · [Português](TROUBLESHOOTING.pt.md) · [Italiano](TROUBLESHOOTING.it.md) · [Polski](TROUBLESHOOTING.pl.md) · [Русский](TROUBLESHOOTING.ru.md) · [中文](TROUBLESHOOTING.zh.md) · [العربية](TROUBLESHOOTING.ar.md) · [Ελληνικά](TROUBLESHOOTING.el.md) · [Svenska](TROUBLESHOOTING.sv.md)

## Sem Internet após a instalação

1. Verifique se o AdGuard respondeu:

   ```powershell
   Test-NetConnection -ComputerName 127.0.0.1 -Port 53
   ```

2. Executar a falha com o sinal:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\failsafe-dns.ps1 -Trace
   Get-Content C:\AdGuardHome\failsafe.log -Tail 10
   ```

3. Se o log diz `MODO EMERGENCIA`, o DNS já está em `1.1.1.1` e regras
A anti- fuga está desligada. Recuperaste a rede. Vê porque é que o AdGuard não está.
Início (`AdGuardHome.log`).

## "porto 53 em uso" ou o AdGuard não inicia

`SharedAccess` (ICS) porta de sequestro. O instalador neutraliza-o. se alguma coisa
Reativado (uma atualização, ponto de acesso móvel), re-execução:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install_fortress.ps1
```

Aviso: com `SharedAccess` desativado, * * atalho móvel Windows
funciona * *. A ponta USB sim.

## DNS funciona, mas os domínios `.onion` não

```powershell
Get-NetUDPEndpoint -LocalPort 5350
```

Se não houver objetivo, `torrc` não tem `DNSPort`. Copia `config/torrc.template` e
Reinicia o Tor.

## Tor conecta mas a latência é alta

Esperado: Cada consulta fria cruza três saltos. Verifique essa 'cache' de
AdGuard ser ativo e que `MaxCircuitDirtiness` não é muito baixo (1800 s)
o valor recomendado). Se a AIPA estrangular o Tor, activa os grelhados no `torrc`.

## O sentinela não inicia ou reinicia com um loop

O cão de guarda não o devolve se as credenciais dele estiverem desaparecidas. Verificar:

```powershell
Get-Content C:\AdGuardHome\logs\ai_guard.log -Tail 20
```

Causas típicas:

| Sintomas no registo | Causa | Resolução |
|---|---|---|
| `falta ADGUARD_PASSWORD` | `.env` ausente ou vazio | Criar `config/.env` a partir de `.env.example` |
| `AI_MODE=aggregate sin GEMINI_API_KEY` | Falta a chave. | Coloque a chave ou `AI_MODE=off` |
| `Sin lanzador` em `watchdog.log` | Não existem cópias de `.cmd` | Executar o instalador novamente |

## Muitos processos `wscript.exe` acumulados

Foi o erro da versão 1.0.0: O cão de guarda lançou um novo jarro a cada 30 s sem
Vê se houve um no voo dele. Versão 2.0.0 impede isso com a detecção de
Lança atual e refrigeração de 5 minutos. Para limpar os restantes:

```powershell
Get-CimInstance Win32_Process |
  Where-Object { $_.Name -eq 'wscript.exe' -and $_.CommandLine -like '*ocultar_*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Chrome ou Edge ignora a filtragem

Eles têm o seu próprio DoH. Aplicar política e verificar em `chrome://policy`:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\harden-browser-doh.ps1
```

## A suite diz AVSO na verificação de iscas

Se a isca foi lançada pelo SYSTEM, sua linha de comando não é legível sem elevação. É...
Um **nota**, não um erro real: execute a suite como administrador.

## Quero desfazer tudo.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File scripts\uninstall_fortress.ps1
```

Mantenha configurações, registros e backups a menos que você adicione `-RemoveData`.

## O cão de guarda não atualiza o batimento cardíaco (Teste 13)

Se o `watchdog.heartbeat` tiver horas ou dias, verifique a tarefa e sua identidade:

```powershell
Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog | Format-List State
(Get-ScheduledTask -TaskName AdGuardHome_Fortress_Watchdog).Principal | Format-List UserId,LogonType,RunLevel
Get-Item C:\AdGuardHome\watchdog.heartbeat | Select-Object LastWriteTime
```

O AdGuard executa um `permcheck` que pode remover o SYSTEM do diretório ACL.
É por isso que o watchdog deve ser executado com a conta de usuário gerenciando no S4U:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1
```

Se o arquivo não puder ser lido / escrever, corrija seu ACL com um console elevado:

```powershell
takeown /F C:\AdGuardHome\watchdog.heartbeat /A
icacls C:\AdGuardHome\watchdog.heartbeat /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
```

Não voltes a registar o cão de guarda como SISTEMA. O ACL pode removê-lo em
próximo início do AdGuard.

## WiFi ou IPv6 continuam a usar o roteador

Se uma interface preserva `192.168.0.1` ou um IPv6 `fec0:...` DNS, problema não
Está no AdGuard, mas na configuração do adaptador. Verificar tudo
interfaces, incluindo interfaces virtuais e remotas:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses
```

Em um console **** elevado, novamente aplicar o Failsecure:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
Get-Content C:\AdGuardHome\failsafe.log -Tail 15
```

O status certo é `127.0.0.1` para IPv4 em todas as interfaces
Sem loopback com um endereço IP. Se a pilha IPv6 estiver habilitada, adicione `::1` e
Check 17 faz uma consulta real com IPv6. Se desabilitado por
política (`DisabledComponents=255`), não há endereço IPv6 para configurar e
Suíte aceita IPv4 como status completo. Detalhe:
[docs/DNS-ALL-INTERFACES-2026-11-28.md](DNS-ALL-INTERFACES-2026-11-28.pt.md).

## DNS de volta apenas para 127.0.0.1

É o desempenho esperado de Failsafe `AdGuardHome_DNS_Failsafe`: Sim.
O AdGuard respondeu, adotou o `127.0.0.1` para que o sistema não ficasse sem DNS. Não.
Vazamento ou avaria do teste 17.

`AdGuard_Block_Outbound_DNS_UDP` e
`AdGuard_Block_Outbound_DNS_TCP` porta de bloqueio 53 para **qualquer**
programa (`Program=Any`) incluindo roteador. É por isso que o DHCP (`192.168.0.1`) não
resolve; O único estado funcional é o `127.0.0.1`. Verificar com:

```powershell
Get-DnsClientServerAddress -InterfaceIndex 14 -AddressFamily IPv4
Get-Content C:\AdGuardHome\failsafe.log -Tail 10
```

O script `test-dhcp-mode.ps1` é um diagnóstico: temporariamente desactiva
DNS 53, DHCP medidas e **restaurar apenas** `127.0.0.1`, regras e
tarefas. Não o use como uma configuração permanente. Para corrigir a forma DNS
Utilização deliberada:

```powershell
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\repair-system.ps1 -SetSystemDns
```

Nesta rede o roteador rejeita DNS mesmo com as regras desligadas, então
O DHCP não resolve. Não abra a porta 53 e espere consertá-la.

## NetBIOS permanece em 1 / 2 após endurecimento

O registro já está em `NetbiosOptions=2`, mas o adaptador pode preservar
status anterior até reiniciar. `harden-network-protocols.ps1` e
Reiniciar Windows Não há necessidade de repetir o endurecimento.

## Acesso rejeitado ao fortress.manifest.json (teste 21)

O manifesto não contém segredos e deve ser lido sem elevação. A
console alto:

```powershell
takeown /F C:\AdGuardHome\fortress.manifest.json /A
icacls C:\AdGuardHome\fortress.manifest.json /grant *S-1-5-32-544:F *S-1-5-32-545:R *S-1-5-18:F
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\integrity-check.ps1 -Create -TargetDir C:\AdGuardHome
```

Regenera o manifesto após alterar scripts; Caso contrário, teste 21 também
Falhou por um hash ultrapassado.

## Tor fechado: pontes (`tor-bridges.ps1`)

Se o bootstrap do Tor ficar bloqueado ou a saída falhar persistentemente:

```powershell
# Diagnóstico y validación previa del torrc
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -VerifyConfig

# Asegurar ControlPort 9051 si el torrc no lo tiene
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -EnsureControl -Restart

# Simular y aplicar snowflake (o obfs4 con -BridgeLine)
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -DryRun
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart

# Revertir puentes
powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Undo -Restart
```

## Alertas não recebidos (`fortress-alerts.ps1`)

1. Verificar o estado actual (sem mostrar os tokens):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Status
   powershell -ExecutionPolicy Bypass -File scripts\fortress-alerts.ps1 -Test
   ```

2. Verifica se o `ALERTS_ENABLED=1` está no `config\.env`.
3. `NTFY_URL` só aceita `https://` ou `http://127.0.0.1` / `http://localhost`
(URLs HTTP exteriores são rejeitadas para evitar filtrar o nome do equipamento em
Claro).
4. Se um alerta foi omitido com `rate-limited`, está dentro da janela
`ALERT_MIN_INTERVAL` (por padrão 300 s por código).

## Rotação inversa (`rotate-upstream.ps1`)

Se os desafios do `rotate-upstream.ps1` mudarem (`rolledBack=true` em
`data\upstream-rotation.state.json`), backup foi automaticamente restaurado
`.bak-rotation-*` porque `--check-config`, alguns YAML ou
DNS mais tarde sonda em `127.0.0.1:53`. Verificar candidatos e simular sem
escrever:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\rotate-upstream.ps1 -DryRun -Rotate -Force
Get-Content C:\AdGuardHome\data\upstream-rotation.state.json
```

## Um site legítimo mostra `ERR_ADDRESS_INVALID` (p. 3) e. g `netflix.com`)

O Snort funciona em IDS passivo e o **não bloqueia as páginas web do**. Se o navegador exibe `ERR_ADDRESS_INVALID`, AdGuard Home está respondendo `0.0.0.0` porque o serviço aparece em `filtering.blocked_services.ids` ou uma regra de bloqueio `C:\AdGuardHome\AdGuardHome.yaml`.

1. Verifique qual regra os bloqueia no painel web (`http://127.0.0.1:3000` - > Filtros *- > Registro de Consulta* ou **).
2. Retire o serviço correspondente do ** Serviços fechados e purgue o cache de DNS do Windows (`Clear-DnsClientCache`) e recarregue com o `Ctrl+F5`.

## `snort.exe -V` ou `SnortIDS` falha com DLs x86 ou `Npcap`

O Snort oficial 2.9.20 Win64 O instalador do programa inclui 32-bit Winpchap DLs (`wpcap.dll`, `Packet.dll`, `WanPacket.dll`, `npptools.dll`) no interior `C:\Snort\bin\`. Executar `scripts\setup-snort.ps1` (ou movê-los para `C:\Snort\bin\legacy-x86-winpcap-bak\` e adicionar `C:\Windows\System32\Npcap` ao sistema `PATH`) sem tocar `WinDivert`.

Para verificar toda a pilha em 1 clique, clique duas vezes em `COMPROBAR_SNORT.cmd` (ou `powershell -ExecutionPolicy Bypass -File verify_snort.ps1`).

---

## Uso em universidades, locais de trabalho e com VPN

Conectando um equipamento protegido com **A Fortaleza** em uma rede institucional (campus universitário, *eduroam*, hospital, escritório) ou combinando com um **VPN** (institucional ou comercial) introduz interações específicas entre firewall WFP local, túneis Tor / WinDivert e adaptadores virtuais. Se você perder a Internet nestes cenários, aqui está uma camada de diagnóstico exato por capa.

```mermaid
flowchart TD
    Red["🏫 Red Universitaria / VPN"] --> Gate{"¿Portal cautivo o bloqueo Tor/53?"}
    Gate -->|"Portal cautivo / Sin internet previo"| Fail1["⚠️ Failsafe ve 127.0.0.1:53 TCP vivo<br/>No pasa a EMERGENCIA; Firewall bloquea :53 DHCP"]
    Gate -->|"Firewall NGFW bloquea Tor o UDP :53"| Fail2["⚠️ Tor 9050 o Unbound 5335 bloqueados<br/>Puente 5336 devuelve SERVFAIL"]
    Gate -->|"VPN Split-DNS o Kill-Switch activa"| Fail3["⚠️ failsafe/analyzer fuerzan 127.0.0.1 en NIC VPN<br/>Bloqueo :53/NRPT rompe intranet o Kill-Switch"]
    Gate -->|"Filtro HaGeZi + GoodbyeDPI MTU"| Fail4["⚠️ filter_52 bloquea host VPN o WinDivert<br/>fragmenta paquetes con MTU bajo"]
```

### Cenário 1: Corte de Internet na universidade / centro usando apenas o DNS da fortaleza

Embora **e** ainda tenham sido ativados sem VPN, é comum perder a conexão conectando-se ao WiFi ou cabo de um centro por cinco razões técnicas de concreto:

1. **portal cativo ligado ao circuito fechado (`Test-AdGuard53`)**:
   - `scripts/failsafe-dns.ps1` verifica se o AdGuard está vivo abrindo um socket TCP para o `127.0.0.1:53` (`Test-AdGuard53`), e não resolve domínios reais (precisamente para evitar falsos positivos se apenas um upstream falhar).
   - Uma vez que o `AdGuardHome.exe` permanece activo localmente, o **Failsecure não entra no `MODO EMERGENCIA`**: mantém `127.0.0.1` no adaptador Wi-Fi e mantém `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) ativado.
   - O roteador do campus intercepta ou requer usar seu DNS DHCP interno (`10.x.x.x` / `172.16.x.x`) para redirecionar para o portal web de login e cortar o tráfego para a Internet até autenticação. Resultado: Tor (`9050`) não pode completar *bootstrap*, `doh-tor-bridge.js` (`5336`) retorna `SERVFAIL` e Windows não pode resolver o portal por UDP `:53` ao ser bloqueado pelo Firewall.
2. Firewalls da Universidade **que bloqueiam nós diretos ou públicos** Tor DoH:
   - Muitos campus usam firewalls NFW / IPS que bloqueiam as portas ou impressões TLS de Tor (`9001`, `9030`, diretórios Tor) e bloqueiam fotos públicas DoH.
   - Sintomas: Windows indica acesso limitado ou *sem* Acesso à Internet `127.0.0.1:53` escuta, mas consultas não-caked expiram (`upstream_timeout: 5s` no `AdGuardHome.yaml` expira mesmo antes `12s` da ponte `doh-tor-bridge.js`).
   - solução: **(`snowflake` ou `obfs4`)** com `scripts\tor-bridges.ps1` e usar o perfil **`censorship`** (`upstream_timeout: 10s`).
3. Inspeção **TLS (proxy institucional MITM) ou WPAD / PAC**:
   - `doh-tor-bridge.js` estritamente válido com o servidor TLS certificado DoH remoto (`dns.quad9.net`, `cloudflare-dns.com`) por DoH a Fixed pics on SOCKS5. Se o centro forçar um proxy HTTPS com seu próprio certificado antes de sair ou intercetar SSL sem a ponte Tor funcional, a conexão TLS falha fechada.
   - Além disso, `scripts/harden-network-protocols.ps1` define `AutoDetect = 0` e `DisableWpad = 1`: se o centro requer autodescoberta WPAD / PAC para dar saída HTTP / HTTPS aos navegadores, a navegação web será bloqueada mesmo se o DNS respondeu.
4. **Usando o perfil `privacy` (Unbound recursivo `:5335`)**:
   - O perfil `privacy` esclarece consultas diretas de DNS (`53/UDP`) de Unbound para root / TLD / servidores autorizados. Quase todas as redes públicas e universitárias bloqueiam o tráfego para a porta `53/UDP` que não vai para seu próprio servidor interno de DNS, levando ao total de `SERVFAIL` e de volta para o perfil `tor`.
5. **`GoodbyeDPI` (`WinDivert64.sys`) Interferência com NAC 802.1X ou** restrito ao ORT:
   - Se o centro usa monitoramento de acesso de rede (*Nac*), portais 802.1X ou *middlebox* sensível à fragmentação `ClientHello` TLS / manipulação de TTL, `GoodbyeDPI` pode pendurar todas as conexões HTTPS (`ERR_CONNECTION_TIMED_OUT` / `ERR_CONNECTION_RESET`) mesmo quando o DNS funciona.

### Cenário 2: Corte de Internet usando um VPN + fortaleza DNS

Quando activa uma **VPN** (universidade como *Cisco AnyConnect*, *Palo Alto GlobalProtect*, *FortiClient*, *OpenVPN*, *Guarda- Fios* e ou comercial como *Mullvad*, *PrononVPN*, *Escala de caudas*) acima **A Fortaleza** podem colidir **sete mecanismos de uma só vez** e cortar tanto a intranet do centro como a Internet:

1. **VPN adaptador virtual sequestro por `failsafe-dns.ps1` e `fortress-analyzer.ps1`**:
   - Ambos `Get-TargetAdapters` (`failsafe-dns.ps1`) como `Get-FortressAdapters` (`fortress-analyzer.ps1`) listam todos os adaptadores (`Get-NetAdapter -IncludeHidden`) com um IP e sem nome `*Loopback*`, o que **inclui cartão virtual de VPN** (`Wintun`, `TAP-Windows`, `WireGuard`, `AnyConnect`, `FortiSSL`, `Tailscale`).
   - Cada `1–2 minutos` reescreve o DNS da interface virtual VPN devolvendo-o ao `127.0.0.1` (e `::1`) e reativa o `AdGuard_Block_Outbound_DNS_UDP/TCP`.
2. **Split-DNS Rupture, regras da Universidade Intranet e do Windows NRPT**:
   - A Universidade VPN geralmente injeta um DNS privado interno (`10.x.x.x` / `172.16.x.x`) e **NRPT** (*Name Resolution Policy Table*) para resolver domínios internos (`*.uni.local`, bibliotecas, campus) através do túnel.
   - Ao forçar o `127.0.0.1` no adaptador VPN, o AdGuard envia esses nomes internos por Tor para o Quad9 / Cloudflare, retornando o `NXDOMAIN`. E se o Windows tentar usar a tabela NRPT para o IP VPN DNS por UDP / TCP `:53`, a regra `AdGuard_Block_Outbound_DNS_UDP/TCP` (`Program=Any`) os bloqueia silenciosamente. Muitos clientes VPN corporativos detectam o manuseio de DNS e **fecham o túnel ou bloqueiam toda a rede para a segurança do**.
3. **Conflito frontal com *comercial Kill-Switch* / WFP VPN (Mull-Tunnel)**:
   - Os clientes VPN com proteção *anti-DNS-leak* por firewall qualquer tráfego para `127.0.0.1:53` ou fora do túnel enquanto as regras da Fortaleza (`AdGuard_Block_Outbound_DNS_*`, `DOT_853`, `DOQ_853`, `DOH_IPs_*`) bloqueiam qualquer tentativa de usar DNS do provedor VPN. Ambas as baterias não passam em consultas DNS: perda total de conectividade (`DNS_PROBE_FINISHED_NO_INTERNET`).
4. **Fechado pela lista `HaGeZi filter_52`**:
   - A lista `config/AdGuardHome.template.yaml` **`HaGeZi Encrypted DNS/VPN/TOR/Proxy Bypass` (`filter_52`)** foi ativada por padrão. Se VPN tentar resolver o domínio de sua passarela (`vpn.universidad.edu` ou servidores comerciais) através do AdGuard Home, essa lista pode retornar `0.0.0.0` / `NXDOMAIN` e impedir que o túnel se conecte ou reconecte.
5. **Reconstruindo circuitos Tor sobre VPN e timeouts (`5s` vs. `12s`)**:
   - Quando você se levantar ou cair, a VPN altera a tabela de caminho padrão do Windows. Os circuitos ativos de `tor.exe` (`9050`) perdem seu caminho físico e têm que renegociar 3 *salta para* do túnel VPN. Durante esses 10-30 segundos - ou se a VPN tem alta latência - o tempo limite `5s` no AdGuard (`upstream_timeout: 5s`) reduz a demanda antes de `doh-tor-bridge.js` (`TIMEOUT_MS = 12000`) terminar, inundando com `SERVFAIL`.
6. **Fragmentação dupla por `GoodbyeDPI` + MTU reduzida de VPN**:
   - Tunes como WireGuard (`MTU ~1420`) ou OpenVPN / IPsec (`MTU 1280–1380`) reduzem a carga útil IP. Se o `GoodbyeDPI` (`WinDivert`) fragmentar o cabeçalho TCP ou TTL em um tráfego ou interface já encapsulado, as sessões HTTPS são congeladas após a solução DNS.
7. **Uma gama privada com `VirtualAddrNetworkIPv4 10.192.0.0/10` de Tor**:
   - Na `config/torrc.template`, Tor mapia `.onion` na `10.192.0.0/10` (`10.192.0.0` - `10.255.255.255`). Se a rede universitária ou o pool DHCP da VPN atribuir fotos nesse mesmo segmento, haverá conflito de roteamento com tráfego local / VPN.

### Diagnóstico específico em ambiente universitário ou com VPN

Execute esses comandos no **PowerShell como Administrador** para ver exatamente o que está cortando a rede:

```powershell
# 1. Ver DNS asignado en cada interfaz (incluidas interfaces VPN y ocultas)
Get-DnsClientServerAddress -AddressFamily IPv4,IPv6 |
  Where-Object { $_.ServerAddresses } |
  Select-Object InterfaceAlias, AddressFamily, ServerAddresses

# 2. Comprobar reglas NRPT corporativas/universitarias y rutas VPN
Get-DnsClientNrptPolicy -ErrorAction SilentlyContinue
Get-NetRoute -AddressFamily IPv4 | Where-Object { $_.DestinationPrefix -eq '0.0.0.0/0' } |
  Select-Object InterfaceAlias, NextHop, RouteMetric

# 3. Revisar estado del puente DoH/Tor, timeouts y acciones del failsafe/analyzer
Get-Content C:\AdGuardHome\failsafe.log -Tail 20
Get-Content C:\AdGuardHome\analyzer.log -Tail 20
Get-Content C:\AdGuardHome\doh-bridge.log -Tail 20

# 4. Probar si el problema es resolución DNS, Tor o tráfico TLS/GoodbyeDPI
Resolve-DnsName example.com -Server 127.0.0.1 -DnsOnly
curl.exe --socks5-hostname 127.0.0.1:9050 -I --max-time 12 https://check.torproject.org/
```

### Como resolver e operar com segurança na universidade / VPN

#### Opção A: Vivendo com AdGuard + Tor (VPN University Split-DNS ou rede com censura)

1. Se a VPN não se conectar, verifique o Registro de Consulta (`http://127.0.0.1:3000`) e adicione a *Custom Rules* uma exceção prioritária para seu domínio VPN se `HaGeZi filter_52` o bloquear:
   ```adblock
   @@||vpn.tu-universidad.edu^$important
   ```
2. O intervalo de tempo limite sobe mudando para o perfil `censorship` (`upstream_timeout: 10s`) e, se o campus bloqueia Tor diretamente, ativa pontes `snowflake`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile censorship -Restart
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Check
   powershell -ExecutionPolicy Bypass -File scripts\tor-bridges.ps1 -Apply snowflake -Restart
   ```
3. Se os sites HTTPS são pendurados com VPN ativada ou eduroan ao resolver DNS, pare temporariamente apenas `GoodbyeDPI` (túnel DNS sobre Tor permanece intacto):
   ```powershell
   Stop-Service GoodbyeDPI -Force
   ```
4. Se a intranet ou VPN utiliza o intervalo `10.192.0.0/10`, `VirtualAddrNetworkIPv4` em `%APPDATA%\tor\torrc` (ou `C:\AdGuardHome\tor\torrc`) um `172.16.0.0/12` e reinicia o `tor`.

#### Opção B: Tempo limpo (portais cativos, WPAD)

> Importante **:** Não é suficiente executar `failsafe-dns.ps1 -Restore`, porque `AdGuardHome_Fortress_Analyzer` (1 min), `AdGuardHome_Fortress_Failsafe` (2 min), `AdGuardHome_Fortress_Watchdog` (5 min) e `AdGuardHome_Fortress_Guard` (10 min) tarefas iria restaurar `127.0.0.1` e regras de firewall automaticamente após alguns minutos.

**1. Emprestar a fortaleza para autenticar o portal cativo ou usar VPN corporativa incompatível:**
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

# Devolver adaptadores a DHCP automatico y apagar reglas anti-fuga WFP
powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Restore

# Solo si el centro exige WPAD / PAC proxy obligatorio:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -Undo
```

**2. Reativar toda a fortaleza após a conclusão (após passar pelo portal cativo ou desconectar a VPN):**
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
# Si hiciste -Undo de red antes:
# powershell -ExecutionPolicy Bypass -File scripts\harden-network-protocols.ps1 -TargetDir C:\AdGuardHome

powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace
powershell -ExecutionPolicy Bypass -File scripts\test_fortress.ps1
```

---

## Catálogo adicional de possíveis cortes na ligação à Internet

Além de cenários universitários e VPN, a tabela a seguir abrange todas as outras falhas conhecidas capazes de deixar o equipamento total ou parcialmente sem acesso à Internet:

| Causa do Tribunal de Justiça | Sintomas típicos | Diagnóstico de amplitude | Resolução |
|---|---|---|---|
| **Hotel / aeroporto / trem portal cativo** | Wi-Fi diz "Conectado sem Internet" O navegador não abre a página de acesso HTTPS ou sites. | `failsafe-dns.ps1` vê `127.0.0.1:53` vivo e bloqueia UDP `:53` ao DHCP do roteador. | Para executar temporariamente a Opção **B (Template Limpo)** da seção anterior para autenticar o portal e reativar mais tarde. |
| **Fold System Watch (NTP / CMOS / dual-boot)** | Quase **todos os domínios** falham (`SERVFAIL`) e Tor não termina o bootstrap mesmo se a rede física tem uma saída. | Verifique a hora com `Get-Date` e `w32tm /query /status`. Tor rejeita consenso fora da janela e DNSSEC (`enable_dnssec: true`) invalida assinaturas válidas `RRSIG`. | Sincronizar manualmente (`w32tm /resync /force` ou Ajustes de Tempo do Windows) e reiniciar `tor` e `AdGuardHome`. |
| **Perfil `privacy` (Unbound `5335`) em ISP / filtro de roteador `:53` saída** | Ao passar para `-Profile privacy` toda a navegação é perdida ao mesmo tempo. Em `tor` voltar. | O `Resolve-DnsName example.com -Server 127.0.0.1 -Port 5335` termina o tempo: A rede de atalhos UDP / TCP `:53` diretamente do Unbound. | De volta ao perfil `tor`: `powershell -ExecutionPolicy Bypass -File scripts\apply-dns-profile.ps1 -Profile tor -Restart`. |
| **Network IPv6 only ou RDNSS `fec0:...` com `aaaa_disabled: true`** | Redes móveis ou campus dual-stop atribuem apenas IPv6 funcional ou outro servidor DHCPv6. | `Get-DnsClientServerAddress -AddressFamily IPv6` exibe erros de caminho do operador DNS ou IPv4 no `Get-NetRoute`. | Em redes com uma pilha IPv6 nativa e não operacional, verifique `ClientUseIPv6` em `torrc` e `aaaa_disabled` em `AdGuardHome.yaml`, ou faça uma pausa com a Opção B. |
| **Fast Switch WiFi ↔ Ethernet / USB Dock ou** Hibernation Awaking | Após retomar o laptop ou apreender um adaptador Ethernet USB-C (`Ethernet 2`), tudo dá tempo para 30-90 s ou não resolve. | `watchdog.ps1` apenas sincroniza `bind_hosts` para `Wi-Fi` e `Ethernet` alias verbatim e sessões anteriores TCP / TLS de Tor e `doh-tor-bridge.js` são pendurados. | `Restart-Service tor -Force`, repor a tarefa `AdGuardHome_Fortress_DoHBridge`, `Clear-DnsClientCache` e `brave://restart` / `chrome://restart`. |
| **Bridge DoH / Tor `5336` parado ou saturado** | O `AdGuardHome` responde ao `:53` TCP, mas cada consulta não-cakeada devolve o `SERVFAIL`. | O `Test-NetConnection 127.0.0.1 -Port 5336` falha ou o `Get-Content C:\AdGuardHome\doh-bridge.log -Tail 30` mostra erros consecutivos do TLS / SOCKS5. | Executar `powershell -ExecutionPolicy Bypass -File scripts\fortress-analyzer.ps1 -Once` ou repor manualmente `AdGuardHome_Fortress_DoHBridge`. |
| **Fechamento manual / quebra de `AdGuardHome` antes de executar Failsecure (2 minutos de janela)** | Navegação de repente cortar após parar AdGuard à mão. | `Get-Service AdGuardHome` é `Stopped` enquanto `AdGuard_Block_Outbound_DNS_UDP/TCP` permanece em `Enabled=True`. | Iniciar `Start-Service AdGuardHome` ou executar `powershell -ExecutionPolicy Bypass -File C:\AdGuardHome\failsafe-dns.ps1 -Trace` imediatamente. |
| **Incompatibilidade com `GoodbyeDPI` com EDR, anticheats ou IPS** | `Resolve-DnsName github.com -Server 127.0.0.1` funciona mas o navegador falha com `ERR_CONNECTION_RESET` ou carga infinita. | Parando o serviço `GoodbyeDPI` a página carrega imediatamente. | `Stop-Service GoodbyeDPI -Force` (se o corte persistir com reset, definir o modo em serviço ou manter DNS / Tor sem `WinDivert`). |
| **Falso bloco seletivo (`ERR_ADDRESS_INVALID` / HaGeZi / Listas de IA Sentinel)** | Um ou mais locais legítimos concretos param de abrir com uma queda parcial. | No domínio `http://127.0.0.1:3000` (*Registro de consultas*) foi bloqueado (`0.0.0.0` por `blocked_services` ou regra `ai_dns_guard.js`). | Desbloquear serviço ou adicionar exceção `@@||dominio^$important` e executar `Clear-DnsClientCache` + `Ctrl+F5`. |
| **Tor está a cair ou estrangulado por** | O `Running` do Tor e o `9050` estão a ouvir, mas o `curl.exe --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/` é mau e mau. | `scripts\tor-bridges.ps1 -Check` relata falha de saída persistente ou bootstrap estagnado. | Rodar o circuito ou ativar a ponte `snowflake` / `obfs4`: `scripts\tor-bridges.ps1 -Apply snowflake -Restart`. |

---

## Verificação de Confiança Zero (verifique se não há nada falso)

Se você quiser verificar empiricamente e de forma independente (além de `test_fortress.ps1` e `verify_snort.ps1`) que o firewall bloqueia vazamentos reais para `8.8.8.8` / `853` que DNSSEC Rejeitou `dnssec-failed.org` Que Tor muda seu IP de saída sem usar seu IPS, que `alert.ids` e que o cão de guarda ressuscitar serviços que foram perdidos em menos de `40 s`, após os 8 testes de **[VERIFICACION-CERO-CONFIANZA.md](VERIFICACION-CERO-CONFIANZA.pt.md)**.
