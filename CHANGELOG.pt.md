# Histórico de alterações

[English](CHANGELOG.en.md) · [Español](CHANGELOG.md) · [Français](CHANGELOG.fr.md) · [Deutsch](CHANGELOG.de.md) · [Português](CHANGELOG.pt.md) · [Italiano](CHANGELOG.it.md) · [Polski](CHANGELOG.pl.md) · [Русский](CHANGELOG.ru.md) · [中文](CHANGELOG.zh.md) · [العربية](CHANGELOG.ar.md) · [Ελληνικά](CHANGELOG.el.md) · [Svenska](CHANGELOG.sv.md)

Todas as alterações notáveis deste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
e este projeto segue o [Versionamento Semântico](https://semver.org/spec/v2.0.0.html).

## [2.2.3] - 2026-12-14

### Adicionado

- **Integração nativa de IDS Snort 2.9.x Win64 no Windows 11 (`config/snort.conf.template`, `config/local.rules`, `scripts/setup-snort.ps1`, `scripts/snort-notify.ps1`, `scripts/snort-logrotate.ps1`, `scripts/watchdog.ps1`, `COMPROBAR_SNORT.cmd`, `verify_snort.ps1`, `revert_snort.ps1`, `SNORT_WINDOWS_INTEGRATION.md`, `tests/guard.test.js`)**:
  - Captura passiva de IDS no adaptador LAN físico via Npcap (`LoopbackSupport=1`, `checksum_mode: none`), coexistindo com `WinDivert` (GoodbyeDPI), `AdGuardHome` (`127.0.0.1:53`) e `tor` (`127.0.0.1:9050`).
  - 27 regras locais (`SID 1000001`–`1000081`) cobrindo domínios monitorados, pings ICMP na LAN, varreduras Nmap (SYN/FIN/XMAS/NULL/Payload), SSH (`:22`), RDP (`:3389`), vazamentos DNS/DoT de saída fora do AdGuard/Tor, protocolos de descoberta local (mDNS/LLMNR/NBT-NS) e ataques WPAD.
  - Serviço persistente `SnortIDS` do Windows via NSSM, monitoramento com autorrecuperação em `scripts/watchdog.ps1`, rotação automatizada de logs (`snort-logrotate.ps1`), verificação em 1 clique (`COMPROBAR_SNORT.cmd` / `verify_snort.ps1`) e reversão limpa (`revert_snort.ps1`).
  - Observador de notificações push `ntfy` de alta entropia protegido por DPAPI (`LocalMachine`) roteado via Tor SOCKS5 (`snort-notify.ps1`) com limitação de taxa por SID, agrupamento de rajadas e sanitização de endpoints IPv4/IPv6.

## [2.2.2] - 2026-12-02

### Adicionado

- **Inicialização verificada por SHA-256 do AdGuard Home `v1.0.0` (`scripts/bootstrap-adguard-home.ps1`, `INSTALAR.cmd`, `.github/workflows/main.yml`, `docs/INSTALACION-FACIL*.md`, `tests/guard.test.js`)**: instala ou atualiza automaticamente `AdGuardHome.exe` para `v1.0.0` após verificar a soma de verificação SHA-256 oficial da versão, mantendo `AdGuardHome.yaml`, `.env` e `data/` intactos com validação `--check-config` e reversão.

### Alterado

- **Stack Docker atualizada para AdGuard Home `v1.0.0` (`docker/docker-compose.yml`)**: atualiza a imagem fixada `adguard/adguardhome:v0.107.80` para `adguard/adguardhome:v1.0.0` e `fortress-tor:2.2.2`.

### Corrigido

- **Falso `WARNING` na verificação 14 da tarefa agendada Failsafe (`scripts/install_fortress.ps1`, `INSTALAR.cmd`, `scripts/test_fortress.ps1`)**: adiciona `-AtStartup` e `-RepetitionDuration` de 3650 dias a `AdGuardHome_Fortress_Failsafe`, dispara sua execução inicial durante a instalação e trata explicitamente `267011` (`SCHED_S_TASK_HAS_NOT_RUN`) na verificação 14, reportando códigos de saída hexadecimais em falhas reais.

## [2.2.1] - 2026-12-01

### Corrigido

- **Compatibilidade de firewall para o perfil `privacy` / Unbound (`scripts/fortress-health.ps1`, `scripts/apply-dns-profile.ps1`, `scripts/setup-unbound.ps1`, `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`, `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`, `scripts/test_fortress.ps1`, `scripts/linux/nftables-fortress.sh`)**: evita que regras globais de saída na porta 53 bloqueiem `unbound.exe` em modo recursivo, alternando regras sensíveis ao perfil (`AdGuard_Allow_Unbound_DNS_*`, `AdGuard_Block_AdGuard_Direct_DNS_*` e `--unbound-uid` no Linux).
- **Políticas do navegador Brave (`scripts/harden-browser-doh.ps1`, `scripts/harden-browser-privacy.ps1`, `scripts/test_fortress.ps1`)**: impõe `DnsOverHttpsMode=off`, `BlockThirdPartyCookies=1` e `WebRtcIPHandlingPolicy` em `HKLM:\SOFTWARE\Policies\BraveSoftware\Brave`.
- **Endurecimento dos modelos do AdGuard Home e Unbound (`config/AdGuardHome.template.yaml`, `config/unbound.conf.template`, `tools/generate_config.js`, `tools/build_master_fortress.js`, `tools/validate_fortress_config.py`)**: desativa `hostsfile_enabled` e `handle_ddr`, reduz `statistics.interval` para `24h` e adiciona proteção contra DNS rebinding (`private-address:`), `deny-any: yes`, `harden-large-queries: yes` e `harden-short-bufsize: yes` ao Unbound.
- **Alinhamento dos padrões do Tor (`config/torrc.template`, `docker/torrc`)**: `NumEntryGuards 1` (Proposal 236), `MaxCircuitDirtiness 600` (10 min alinhado com `IsolateSOCKSAuth`), removendo a substituição ignorada `CircuitBuildTimeout 10`.
- **Cache exclusivo por HMAC e quarentena com TTL no AI Sentinel (`scripts/ai_dns_guard.js`)**: armazena resumos HMAC com sal e expiração de 24 h em `data/checked_domains.json` (migrando automaticamente arrays legados em texto simples) e aplica bloqueios limitados com expiração (`data/ai_quarantine.json`, `AI_BLOCK_TTL_HOURS=168`, `AI_MAX_BLOCK_RULES=500`, `--list-blocked`, `--unblock`).
- **Auditor de listas de filtros externas (`scripts/audit-filter-lists.ps1`)**: inspeciona listas de terceiros em cache sob `data/filters` para detectar injeções `$dnsrewrite` inesperadas ou substituições de permissão `@@`.
- **Jitter de chamariz via CSPRNG (`scripts/decoy_dns.js`)**: substitui `Math.random()` por temporização com distribuição triangular via `crypto.randomInt`.
- **Iniciadores à prova de sequestro de PATH (`launchers/*.cmd`, `launchers/*.vbs`)**: remove a busca simples por `node` / `node.exe` no PATH em favor de caminhos absolutos confiáveis de instalação (fail-closed).
- **Stack Docker endurecida (`docker/Dockerfile.tor`, `docker/docker-compose.yml`, `docker/AdGuardHome.yaml`, `docker/README.en.md`)**: adiciona `USER tor`, `cap_drop: ALL`, `no-new-privileges:true`, `read_only: true`, imagem fixada `adguard/adguardhome:v0.107.80` e `fortress-tor:2.2.1`.
- **Transparência da documentação, EOL e sincronização com a Wiki do GitHub (`.gitattributes`, `SECURITY.md`, `docs/LIMITS*.md`, `docs/ARCHITECTURE*.md`, `README*.md`)**: `.gitattributes` determinístico para LF/CRLF, `SECURITY.md` puramente em espanhol, documentação explícita da exposição ao ISP no modo `privacy` (`53/UDP`) e dos upstreams `Quad9 + Cloudflare` (`DOH_UPSTREAMS`), além da sincronização da Wiki removendo edições inseguras de `ServiceDll`.

### Alterado

- **Novo Roteiro unificado até `5.0.0` (`docs/ROADMAP-5.0.0.md`, `docs/ROADMAP-5.0.0.en.md`)**: remove os arquivos obsoletos `docs/ROADMAP*.md` e `docs/ROADMAP-3.0.0*.md` e planeja cada nível de segurança com critérios de saída verificáveis (`2.3.0` → `2.4.0` → `3.0.0` → `3.5.0` → `4.0.0` → `5.0.0`).

## [2.2.0] - 2026-12-01

### Adicionado

- **Privacidade endurecida na ponte DoH/Tor (`scripts/doh-tor-bridge.js`)**: removeu a
  impressão digital única de `User-Agent`, adicionou preenchimento EDNS0 RFC 8467 em
  blocos de 128 bytes (`--padding-block`) para ocultar o tamanho das consultas dentro
  de TLS/HTTP2 e adicionou rotação periódica de credenciais SOCKS5 RFC 1929
  (`IsolateSOCKSAuth`, `--circuit-rotation-ms`, padrão de 10 min).
- **Autenticação obrigatória no `ControlPort 9051` do Tor (`config/torrc.template`,
  `scripts/fortress-health.ps1`, `scripts/tor-bridges.ps1`,
  `scripts/watchdog.ps1`)**: `CookieAuthentication 1` ativado por padrão mais o
  auxiliar compartilhado `Get-FortressTorAuthCommand` (senha ou cookie hexadecimal) e
  migração idempotente via `-EnsureControl`.
- **Bloqueio antievasão para DoQ e IPs públicos de DoH (`scripts/install_fortress.ps1`,
  `scripts/failsafe-dns.ps1`, `scripts/watchdog-guard.ps1`,
  `scripts/fortress-analyzer.ps1`, `scripts/uninstall_fortress.ps1`,
  `scripts/linux/nftables-fortress.sh`)**: bloqueia DNS-over-QUIC de saída
  (`853/UDP`) e tráfego direto TCP/UDP `443` para IPs conhecidos de resolvedores DoH
  públicos tanto no Firewall do Windows quanto no `nftables`.
- **Criptografia DPAPI para segredos de `config/.env` (`scripts/protect-env-secrets.ps1`,
  `scripts/fortress-health.ps1`, `scripts/ai_dns_guard.js`)**: protege
  `ADGUARD_PASSWORD`, `GEMINI_API_KEY`, tokens de alerta e `TOR_CONTROL_PASSWORD`
  em repouso usando `DPAPI:<base64>` (`LocalMachine`), desencapsulados de forma
  transparente pelo PowerShell e pelo Node.js.
- **Chamadas ao Gemini roteadas pelo Tor no AI Sentinel (`scripts/ai_dns_guard.js`)**:
  `AI_USE_TOR=1` ativado por padrão tunela `generativelanguage.googleapis.com:443`
  através do Tor SOCKS5 (`127.0.0.1:9050`) em modo fail-closed (zero fallback para clearnet).
- **Verificação de assinatura Authenticode (`scripts/integrity-check.ps1`)**: o
  manifesto de integridade SHA-256 agora cobre `AdGuardHome.exe`, `node.exe`,
  `unbound.exe`, `goodbyedpi.exe`, `WinDivert64.sys` e `tor.exe`, juntamente com o
  status Authenticode e as impressões digitais dos signatários.
- **Segurança da cadeia de suprimentos no GitHub (`.github/workflows/*.yml`,
  `tools/check-mermaid.js`)**: fixou todas as GitHub Actions em SHAs de commit
  imutáveis, adicionou atestados de proveniência de compilação SLSA aos lançamentos
  (`actions/attest-build-provenance`), ativou a análise JavaScript do **CodeQL**
  e adicionou validação automatizada de sintaxe Mermaid na CI.
- **Suíte de 28 verificações (`scripts/test_fortress.ps1`)**: adiciona a verificação 28
  validando a autenticação do `ControlPort` e as regras antievasão `DOQ_853` / `DOH_IPs`.

## [2.1.0] - 2026-12-01

### Adicionado

- **Pontes assistidas do Tor (`scripts/tor-bridges.ps1`)**: detecta bloqueio do Tor
  lendo `status/bootstrap-phase` pelo `ControlPort 9051` (migração idempotente com
  `-EnsureControl`) ou falhas persistentes de saída (`firstFailureAt`), e aplica
  `snowflake` ou `obfs4` após executar `tor.exe --verify-config`, salvando um backup
  `.bak-bridges-*` e suportando `-Undo`. Adiciona `-TorrcPath` para testes com cópia
  temporária e validação estrita de linhas `obfs4` (`cert=`).
- **Rotação verificada de upstream (`scripts/rotate-upstream.ps1`)**: testa a
  resolução e o DNSSEC (bit `AD`) antes de alternar entre candidatos em loopback
  (`5336`, `5350`, `5335` ou `UPSTREAM_CANDIDATES` em `.env`; restrito a `5335` em
  `privacy`). Opcional (`UPSTREAM_ROTATION=1`), tarefa agendada diária
  `AdGuardHome_Fortress_UpstreamRotate` (04:00, SYSTEM), invariantes de YAML antes da
  gravação, `--check-config` e reversão automática se a sonda na porta 53 após a troca
  falhar.
- **Alertas externos opcionais (`scripts/fortress-alerts.ps1`,
  `scripts/fortress-health.ps1`)**: notificações via `ntfy` (somente `https://` ou
  `http://127.0.0.1`/`localhost`) e Telegram (TLS 1.2+ imposto no PowerShell 5.1)
  quando o pipeline falha ou o failsafe entra em modo de emergência. Envia apenas
  host, nível, código, mensagem fixa e carimbo de data/hora UTC (nunca consultas),
  com limitação de taxa via `ALERT_MIN_INTERVAL`.
- **Regras antivazamento no Linux (`scripts/linux/nftables-fortress.sh`)**: tabela
  isolada `inet fortress` usando o UID numérico do Tor (`id -u` ou `--tor-uid N`),
  `--dry-run`, `--check` (`nft --check -f`), `--apply`, `--remove`, `--status` e
  orientações de persistência sem editar `/etc/nftables.conf` automaticamente.
- **Suíte expandida para 27 verificações (`scripts/test_fortress.ps1`)**: adiciona as
  verificações 24–27 (`privacy` sem terceiros, alertas opcionais sem dados de consulta,
  saída do Tor direta ou com pontes e rotação de upstream sem desvios).
- **Verificações preventivas na CI (`tools/check-ps-param-collisions.ps1` e
  `.github/workflows/main.yml`)**: detecção por AST de colisões entre variáveis e
  parâmetros switch, `bash -n`/`shellcheck` nos scripts shell do Linux, consistência de
  versão (`package.json` / `CHANGELOG.md` / `README*.md`) e cobertura de scripts de
  implantação em `$scriptsToCopy`.

### Corrigido

- **`scripts/tor-bridges.ps1`**: corrigida a colisão local de `$check` com
  `[switch]$Check` (`$configCheck`), validação de caminho ausente em `-Undo`/`-Apply`,
  verificações reais de estado do serviço em `-Restart` e aviso não abortivo em
  `-Apply ... -DryRun` quando o binário de transporte estiver ausente.
- **`scripts/rotate-upstream.ps1`**: reescreveu `Set-DnsListKey` em uma única passagem
  (corrige duplicação de `dns:`/`upstream_dns:`), diff compacto em `-DryRun` (máx. 40
  linhas), renomeou `$profile` -> `$dnsProfile` e persistiu o estado de reversão de
  diagnóstico (`verified=false`).
- **`scripts/watchdog.ps1`, `scripts/install_fortress.ps1`,
  `scripts/uninstall_fortress.ps1`**: tempo de espera (cooldown) para registro de
  eventos `TOR_PORT_DOWN`, migração idempotente das 7 chaves opcionais em `config/.env`
  preservando ACL e valores existentes, e remoção de `AdGuardHome_Fortress_UpstreamRotate`
  mais arquivos de estado da 2.1.0 na desinstalação.

### Migração e verificação

- **Atualizando a partir de 2.0.x**: execute novamente `scripts/install_fortress.ps1`
  como Administrador (ou copie os novos scripts, registre
  `AdGuardHome_Fortress_UpstreamRotate` e regenere o manifesto com
  `integrity-check.ps1 -Create`); as chaves opcionais ausentes são anexadas a
  `config/.env` sem alterar as credenciais existentes.
- **Testes executados**: suíte de 27 verificações, rotação em cópia temporária (YAML
  com e sem marcadores + rejeição do candidato inválido `127.0.0.1:59999`), ouvinte
  HTTP local para `ntfy` + mock local do Telegram (verificando `ALERTS_ENABLED=0`,
  rejeição de HTTP externo simples e `ALERT_MIN_INTERVAL`), `tor-bridges.ps1`
  (`-VerifyConfig`, `-EnsureControl`, `-Apply`, `-Undo -DryRun`), `bash -n`,
  `node --test tests/`, `validate_fortress_config.py` e `markdownlint-cli2`.
- **Limites conhecidos**: a entrega ao vivo para servidores externos do Telegram não foi
  testada (validada contra um mock HTTP local); o perfil `privacy` ao vivo não foi
  testado porque o Unbound não está instalado no host local.

## [2.0.6] - 2026-11-30

### Adicionado

- **Documentação bilíngue**: um espelho em inglês de toda a documentação
  (`README.en.md`, `SECURITY.en.md`, `CONTRIBUTING.en.md`, `AUDITORIA.en.md`,
  `PROMPT-ANTIGRAVITY.en.md`, `CHANGELOG.en.md`, `docker/README.en.md` e os
  arquivos `docs/*.en.md`), com um seletor de idioma no topo de cada documento.
  O espanhol continua sendo o idioma principal; nenhum arquivo foi removido ou renomeado.

### Removido

- **Canal de e-mail privado**: `scripts/alert-email.ps1`, a configuração SMTP e a
  geração de `.eml` foram retirados. E-mail é um assunto separado do servidor DNS;
  o analisador deixa seus alertas em `data/analyzer-events.jsonl` e em
  `analyzer.log`.

### Alterado

- **Analisador (`scripts/fortress-analyzer.ps1`)**: o parâmetro `-NoEmail` e toda
  dependência do canal de e-mail foram removidos. Reparos, estado e eventos não mudam.
- **Versão do pacote**: `2.0.6`.

## [2.0.5] - 2026-11-30

### Adicionado

- **Analisador em tempo real (`scripts/fortress-analyzer.ps1`)**: um ciclo por minuto
  com estado JSON, eventos JSONL e um log rotacionado. Ele verifica serviços, DNS
  UDP/TCP, Tor SOCKS/DNSPort, adaptadores, regras antivazamento, heartbeat, CPU, RAM,
  disco, IPv6 e conexões diretas do AdGuard. Repara serviços, DNS, firewall e
  upstream; reinicia o AdGuard após duas falhas com um tempo de espera (cooldown).
- **E-mail privado (`scripts/alert-email.ps1`)**: SMTP com TLS e senha DPAPI, uma
  mensagem `.eml` local com ACL privada e configuração fora do Git em
  `config/alert-email.json`. Sem SMTP/destinatário nenhuma conta é inventada:
  o canal fica pronto e o `.eml` local é a entrega disponível.
- **Documentação (`docs/ANALYZER-AND-PRIVATE-MAIL.md`)**: operação, estado, reparos,
  configuração SMTP, limites e modelo de privacidade.

### Alterado

- **Ponte opcional 5336**: o watchdog, `fortress-health.ps1` e a verificação 23 só
  a exigem se `AdGuardHome.yaml` a declarar como upstream. Com o perfil atual
  (`127.0.0.1:5350`), uma ponte legada quebrada não gera mais falha nem bloqueia a
  validação do AdGuard.
- **Tarefa `AdGuardHome_Fortress_Analyzer`**: registrada a cada minuto em S4U,
  oculta, com instância única e limite de cinco minutos. É removida pelo
  desinstalador.
- **Versão do pacote**: `2.0.5`.

### Corrigido

- **DNS IPv4/IPv6 em todas as interfaces**: o failsafe, o instalador e
  `repair-system.ps1` definem `127.0.0.1` em todos os adaptadores não-loopback com um
  IP, incluindo Wi-Fi, virtuais e desconectados. Adicionam `::1` apenas se a pilha
  IPv6 estiver ativada; com `DisabledComponents=255` o IPv6 não é tocado e não há
  vazamento por esse protocolo. Os servidores DNS IPv6 `fec0:...` deixados em
  interfaces ocultas são removidos.
- **Verificação 17 estendida**: exige IPv4 `127.0.0.1`, IPv6 `::1`, AdGuard escutando
  em `::1:53` e uma consulta IPv6 real. Continua sendo uma suíte de 23 verificações.

### Documentação

- **`docs/DNS-ALL-INTERFACES-2026-11-28.md`**: escopo, comandos de verificação,
  limites e reversão da alteração de DNS por interface.
- README e guia de solução de problemas atualizados para Wi-Fi e IPv6.

## [2.0.4] - 2026-11-28

Verificação completa da fortaleza no Windows 11 e correção das falhas que
impediam 23/23.

### Adicionado

- **Verificação documentada (`docs/VERIFICACION-2026-11-28.md`)**: linha de base 20/23,
  causas raiz, alterações, evidências finais de 23/23 e limites conhecidos.
- **Sonda DNS robusta na suíte**: os testes 4, 5, 6 e 18 usam
  `Test-FortressDnsQuery` com timeout, porta e RCODE explícitos, em vez de
  `Resolve-DnsName -QuickTimeout`/`nslookup -port`.
- **Reparo consolidado (`repair-system.ps1`)**: ACL, regras de entrada 3000/9050,
  tarefas S4U, endurecimento, espera ativa de DNS e manifesto.
- **Diagnóstico de DHCP (`test-dhcp-mode.ps1`)**: mede o DHCP com as regras
  temporariamente desativadas e sempre restaura `127.0.0.1`.
- **Testes endurecidos**: os testes 1/3 rejeitam vínculos fora do loopback; o teste 2
  exige confirmação de `IsTor`; o teste 14 exige um failsafe ativo; o teste 16 avisa se
  o hash estiver ausente; o teste 19 avisa se watchdog/guard estiverem desativados; o
  teste 21 avisa se `integrity-check.ps1` estiver ausente. A suíte retorna saída 1 em
  qualquer FAILED/WARN; `repair-system.ps1` retorna saída 1 se o DNS não estiver pronto.

### Alterado

- **Watchdog e guard** são registrados com o usuário atual em S4U/Highest, não como
  SYSTEM, porque o `permcheck` do AdGuard remove SYSTEM da ACL.
- **`repair-system.ps1`** só altera o DNS do sistema com `-SetSystemDns`; antes, ele
  o fixava em `127.0.0.1` a cada execução.
- **Instalador** copia `fortress-health.ps1`, `fortress-doctor.ps1`, `dns-probe.js` e
  `set-adguard-upstreams.js`, e registra o watchdog com a conta atual.
- **Teste 17** retorna WARN se o DNS estiver automático: essa é a ativação final
  pendente, não uma falha da fortaleza.

### Corrigido

- **Heartbeat obsoleto (teste 13)**: ACL de `watchdog.heartbeat` e tarefa watchdog
  ativa; heartbeat atualizado em 10-22 s.
- **Acesso negado a `fortress.manifest.json` e `edition-hardening.report.json`
  (teste 21)**: ACL de leitura para Usuários e manifesto regenerado (38 arquivos).
- **NetBIOS pendente (teste 22)**: `network-hardening.state.json` com gravação para
  Administradores; `harden-network-protocols.ps1` saída 0. Requer reinicialização para
  eficácia total.

### Notas

- O DNS automático (DHCP) não resolve enquanto as regras
  `AdGuard_Block_Outbound_DNS_UDP/TCP` estiverem ativas (Program=Any, RemotePort=53);
  o estado funcional é `127.0.0.1` e `AdGuardHome_DNS_Failsafe` o mantém lá. Não deve
  ser desativado sem um plano alternativo.
- O teste controlado de DHCP confirmou que o roteador `192.168.0.1` rejeita consultas
  DNS mesmo com o firewall aberto; o usuário aprovou o estado final `127.0.0.1`.
- **Versão do pacote**: `2.0.4`.
- Suíte final: **23/23**. Publicada no branch `main` de
  `github.com/jpscalero/adguardhome-tor-dns-fortress` com o commit da versão 2.0.4.
  Nenhuma tag ou release foi criada automaticamente.

## [2.0.3] - 2026-11-26

Patch de segurança: fecha a descoberta de nomes e o SMBv1, os caminhos clássicos para
envenenamento e retransmissão de credenciais em redes locais.

### Adicionado

- **Endurecimento de protocolos locais (`scripts/harden-network-protocols.ps1`)**:
  desativa LLMNR (`EnableMulticast=0`), NetBIOS sobre TCP/IP em todos os adaptadores
  (`NetbiosOptions=2`), WPAD (`AutoDetect=0` e `DisableWpad=1`) e SMBv1 (servidor e
  cliente `mrxsmb10`). Salva o estado original em `network-hardening.state.json` e é
  revertido com `-Undo`; `-DryRun` mostra o estado sem tocar em nada.
- **Instalação para iniciantes (`docs/INSTALACION-FACIL.md`)**: um guia passo a passo
  para quem nunca usou GitHub, PowerShell ou Tor, com links de download, avisos do
  SmartScreen e solução básica de problemas.
- **Instalador de duplo clique (`INSTALAR.cmd`)**: eleva a si mesmo, prepara o usuário
  criado no assistente do AdGuard Home, gera `config\.env`, baixa o Node portátil se
  estiver ausente, aplica a configuração e inicia os serviços. Inclui `COMPROBAR.cmd`
  e `DESINSTALAR.cmd` para o uso diário.
- **Verificação 22 da suíte**: verifica LLMNR, WPAD, NetBIOS e SMBv1.
- **Ponte DoH-over-Tor (`scripts/doh-tor-bridge.js`)**: escuta DNS em `127.0.0.1:5336`
  (UDP/TCP) e envia para o Quad9 sobre DoH através de `127.0.0.1:9050`, validando o
  certificado TLS e encaminhando o bit DO. O AdGuard Home não abre mais conexões DNS
  diretas para a Internet.
- **Verificação 23 da suíte**: verifica a ponte, seus ouvintes e que o AdGuard não
  possui conexões diretas estabelecidas para 53/443/853.

### Alterado

- **Instalador**: novo parâmetro `-SkipNetworkHardening`; o endurecimento de rede é
  aplicado após a privacidade do navegador. O perfil DNS padrão passa a ser `tor` e
  registra a tarefa `AdGuardHome_Fortress_DoHBridge` com repetição a cada 5 minutos.
  `-SkipUnbound` agora ignora apenas o Unbound, não o perfil DNS.
- **Desinstalador**: reverte o endurecimento de rede e exclui seu estado com
  `-RemoveData`.
- **Suíte de testes**: passa de 21 para 23 verificações (22 rede local, 23 ponte
  DoH/Tor e vazamentos diretos).
- **Versão do pacote**: `2.0.3`.

### Corrigido

- **Vazamento de DNS através de `http_proxy`**: o AdGuard Home aplica `http_proxy` apenas
  ao seu cliente HTTP. O `dnsproxy` não suporta `socks5://` nos upstreams, então as
  consultas DoH iam diretamente para Quad9/Cloudflare. Agora os perfis `tor`, `speed` e
  `censorship` apontam para a ponte local `127.0.0.1:5336`; a ponte é a única que
  conversa com `127.0.0.1:9050`. Sem fallback direto: se a ponte cair, o DNS falha em
  modo fechado (fail closed). O DNSSEC continua validado no Quad9 e `.onion` na 5350.
- **Bug de `Resolve-DnsName -Port`**: o PowerShell 5.1 não possui esse parâmetro. As
  verificações do Unbound (`setup-unbound.ps1`) e a suíte agora usam `nslookup -port=...`,
  que também distingue a resposta real do servidor.

### Notas de migração

- A primeira execução sobre um `AdGuardHome.yaml` anterior migra o bloco DNS: mantém
  filtros, usuários e as chaves restantes, cria um backup e valida com
  `--check-config`. Se a ponte não estiver escutando na 5336, o perfil não é aplicado.
- NetBIOS e SMBv1 podem exigir uma reinicialização para que a alteração seja concluída.
  Desativar o SMBv1 interrompe o funcionamento com máquinas muito antigas (Windows
  XP/2003 e alguns NAS): use `harden-network-protocols.ps1 -Undo` para reverter.

## [2.0.2] - 2026-11-25

Encerramento da dívida operacional da 2.0.1 e o salto para a Fase 5: a fortaleza não
depende mais de um resolvedor de terceiros e resiste melhor à adulteração local.

### Adicionado

- **Resolvedor recursivo próprio (`config/unbound.conf.template`,
  `scripts/setup-unbound.ps1`)**: o Unbound escuta apenas em `127.0.0.1:5335`, resolve
  a partir da raiz, valida DNSSEC com uma âncora de confiança RFC 5011 e não grava
  nenhum log de consultas. O instalador verifica o SHA256 do ZIP oficial e registra um
  serviço ou tarefa; `-Undo` o remove.
- **Perfis de DNS (`scripts/apply-dns-profile.ps1`)**: `privacy` (recursivo próprio),
  `speed` (DoH paralelo sobre Tor) e `censorship` (DoH com timeouts longos para redes
  hostis). Reescreve apenas o bloco `FORTRESS-UPSTREAM`, cria um backup, valida com
  `--check-config` e reverte em caso de falha. Nova chave `DNS_PROFILE` em `config/.env`.
- **Camada antiadulteração (`scripts/protect-fortress.ps1`)**: ACL somente leitura para
  Usuários em scripts/iniciadores e acesso exclusivo SYSTEM/Administradores a `config`,
  `data` e `logs`; recuperação automática de AdGuardHome, tor, GoodbyeDPI e unbound;
  watchdog com repetição a cada 5 minutos; regras de firewall de entrada para 3000,
  9050, 9051, 5350 e 5335.
- **Guarda do watchdog (`scripts/watchdog-guard.ps1`)**: a cada 10 minutos verifica o
  heartbeat, recria a tarefa do watchdog se ela desaparecer, inicia serviços, reativa
  regras antivazamento e restaura scripts alterados.
- **Integridade SHA256 (`scripts/integrity-check.ps1`)**: manifesto e cópia de linha de
  base de scripts e binários; `-Create`, `-Verify` e `-Restore`. A suíte falha se um
  hash mudar.
- **Privacidade do navegador (`scripts/harden-browser-privacy.ps1`)**: Firefox com
  `privacy.resistFingerprinting` (fuso horário UTC, localidade en-US), isolamento de
  cookies e WebRTC desativado; Chrome/Edge sem cookies de terceiros, sem WebRTC direto
  e com DoH desativado. Reversível com `-Undo`.
- **Suíte de 21 verificações**: perfil recursivo, tarefas reforçadas, ACL e
  recuperação de serviços, integridade e regras de entrada.
- **CI de pacotes**: um trabalho que compara `git archive` com `git ls-files` para que
  um ZIP incompleto nunca mais seja publicado.

### Alterado

- **Lançamento (`release.yml`)**: `workflow_dispatch` exige uma tag `vX.Y.Z` existente,
  faz checkout exato, rejeita branches, calcula o título `# Fortress DNS <tag>` e
  verifica o conteúdo do ZIP antes de publicar.
- **Instalador**: novos parâmetros `-Profile`, `-SkipUnbound`, `-SkipProtection` e
  `-SkipBrowserPrivacy`; o watchdog é registrado com repetição e o guarda é adicionado
  à implantação.
- **Desinstalador**: reverte a proteção, a privacidade do navegador e o Unbound, e
  exclui as novas regras de entrada.
- **Versão do pacote**: `2.0.2`.

### Corrigido

- **Dívida de lançamento da 2.0.1**: o lançamento manual não pode mais empacotar o
  branch `main` nem herdar o título da versão anterior; o corpo é gerado a partir de
  `docs/RELEASE-NOTES.md` com a tag real.

### Notas de migração

- Nada é removido. O perfil padrão continua sendo `speed`; para mudar para recursivo:
  `scripts\setup-unbound.ps1 -PackagePath <zip>` e depois
  `scripts\apply-dns-profile.ps1 -Profile privacy -Restart`.
- A release `v2.0.0` deve ser excluída manualmente no GitHub
  (`gh release delete v2.0.0`); exige permissões de repositório e não é automatizada a
  partir do workflow.


- **Preparação de credenciais (`scripts/preparar-config-inicial.ps1`)**: obtém o hash
  bcrypt que o assistente do AdGuard Home cria e o injeta no modelo endurecido, sem
  pedir ao usuário para editar YAML ou gerar hashes.
- **Serviços automáticos (`scripts/instalar-servicios.ps1`)**: registra e inicia o
  AdGuard Home, o Tor e, se disponível, o GoodbyeDPI. Se o GoodbyeDPI estiver ausente,
  emite um aviso e continua.
- **Perfis por edição do Windows (`scripts/windows-edition.ps1`)**: detecta Home, Pro,
  Pro for Workstations, Pro Education, Education, Enterprise, LTSC, IoT e Server;
  atribui um nível e decide quais módulos de endurecimento são aplicados.
- **Endurecimento por edição (`scripts/apply-edition-hardening.ps1`)**: aplica registro
  de log do firewall, registro de log do Cliente DNS e auditoria do Defender
  (ASR/NP/CFA) no Pro ou superior; verifica AppLocker, App Control, Credential Guard,
  BitLocker, Hyper-V/Sandbox e Application Guard sem ativá-los; gera
  `edition-hardening.report.json` e salva o estado reversível em
  `edition-hardening.state.json`. Suporta `-DryRun`, `-Undo` e `-Edition`.
- **Documentação de edições (`docs/EDICIONES-WINDOWS.md`)**: matriz completa por edição,
  explicação da Ethernet e casos especiais (somente IPv6, portais cativos, VPN,
  adaptadores virtuais).

### Alterado

- **`install_fortress.ps1`**: novos parâmetros `-EditionProfile` e
  `-SkipEditionHardening`; o instalador exibe o perfil detectado, copia os scripts de
  edição e aplica o endurecimento correspondente após o DoH dos navegadores.
- **`install_fortress.ps1`**: novo parâmetro `-SkipDiagnostics` para que o instalador
  fácil execute a verificação final após iniciar os serviços, em vez de antes.
- **Suíte de diagnóstico (`scripts/test_fortress.ps1`)**: exibe o perfil do Windows e o
  resumo de endurecimento por edição sem alterar as verificações existentes; adiciona a
  verificação 17, que verifica se o DNS IPv4 real do Windows aponta para `127.0.0.1`
  nos adaptadores físicos ativos.
- **Desinstalador (`scripts/uninstall_fortress.ps1`)**: reverte o endurecimento por
  edição com `apply-edition-hardening.ps1 -Undo` antes de excluir os dados.

### Corrigido

- **Vazamento de módulo ao forçar um perfil de edição**: `-Edition Enterprise` em uma
  máquina Pro ativava o relatório Enterprise, e no Home podia ativar o registro de log
  do firewall, o registro de log do Cliente DNS e esse mesmo relatório, porque esses
  módulos declaravam `Available = $true` e olhavam apenas para o nível solicitado.
  Agora a edição real sempre limita o perfil solicitado (`Tier` nunca excede
  `DetectedTier`) e cada módulo também verifica o nível detectado, de modo que uma
  máquina Home não executa nada do Pro, a Pro nada do Education e nenhuma delas o
  relatório Enterprise. Um perfil forçado acima da edição aparece como
  `(forced, limited to …)` com um aviso visível.
- **Acentos e símbolos corrompidos no console**: o Windows PowerShell 5.1 escrevia com
  a página de código OEM e a suíte mostrava `T?nel`, `Resoluci?n` e `???` no cabeçalho.
  O novo auxiliar `scripts/console-utf8.ps1` define a saída UTF-8 do processo e é
  carregado a partir de cada script, de modo que `COMPROBAR.cmd` e execuções diretas
  agora exibem acentos e o escudo corretamente, sem tocar na configuração do sistema.
- **Verificação de Administrador nos arquivos `.cmd`**: usa-se `fltmc filters` em vez
  de `net session`, que não é confiável no Windows Home.
- **BOM UTF-8 nos scripts do PowerShell**: o cabeçalho foi adicionado aos cinco scripts
  que não o tinham e a CI agora o verifica a cada execução.
- **DoH do Firefox (`harden-browser-doh.ps1`)**: `policies.json` é gravado sem BOM,
  uma cópia `.fortress-bak` é mantida antes de modificá-lo e `-Undo` restaura essa cópia
  ou exclui apenas `DNSOverHTTPS`, sem excluir outras políticas.
- **Serviços (`instalar-servicios.ps1`)**: o AdGuard Home é instalado a partir de sua
  própria pasta e o script não falha mais se o Tor, o AdGuard ou o GoodbyeDPI já
  estiverem em execução; pode ser repetido com segurança.
- **Documentação**: a saída de exemplo do README reflete as 16 verificações reais, a
  descrição do resolvedor corresponde ao modelo e o aviso de chamariz é documentado
  como `WARNING`, não como `FAILED`.

## [2.0.1] - 2026-11-24

### Corrigido

- **Pacote de lançamento incompleto**: o workflow copiava pastas de uma lista manual e
  o ZIP da 2.0.0 saiu sem `docker/` nem `.github/` (50 entradas de 62). Agora usa
  `git archive`, que empacota exatamente os arquivos versionados e não pode esquecer
  nada.

## [2.0.0] - 2026-11-24

Consolidação das correções comprovadas em produção e das melhorias de privacidade
pendentes. Nada é removido: tudo da 1.0.0 continua funcionando.

### Adicionado

- **Failsafe de rede (`scripts/failsafe-dns.ps1`)**: uma verificação a cada dois minutos
  com uma sonda TCP na porta 53. Restaura `127.0.0.1` e as regras antivazamento se o
  AdGuard responder, e muda para o modo de emergência (DNS público e regras
  desativadas) caso contrário. Nunca substitui um DNS estranho à fortaleza e suporta
  `-DryRun`, `-Trace` e `-Restore`.
- **Endurecimento de segredos (`scripts/harden-env-acl.ps1`)**: remove a herança de
  `config/.env`, deixa apenas SYSTEM, Administradores e o proprietário, e salva a ACL
  original para reverter com `-Restore`.
- **Node portátil verificado (`scripts/bootstrap-node-portable.ps1`)**: baixa o ZIP
  oficial, verifica o SHA256 contra `SHASUMS256.txt` e o deixa em `<fortress>\node` sem
  tocar no registro (evita o erro 1603 do MSI).
- **Iniciadores robustos**: `launchers/start_ai_guard.cmd`, `start_decoy.cmd`,
  `ocultar_guardia.vbs` e `ocultar_decoy.vbs` resolvem caminhos e `node.exe` portátil,
  também quando o watchdog os executa como SYSTEM.
- **DoH do navegador desativado (`scripts/harden-browser-doh.ps1`)**: políticas para
  Chrome, Edge e Firefox para que não ignorem o AdGuard Home, com `-Undo`.
- **`AI_MODE` no sentinela**: `off`, `local` (Ollama), `aggregate` (hash com sal,
  padrão) e `full`. Em `aggregate`, o domínio nunca sai da máquina.
- **Regras antivazamento estendidas**: bloqueio de saída de 853/TCP (DoT) e 5353/UDP
  (mDNS), além de 53/UDP e 53/TCP.
- **Suíte de 16 verificações**: ACL de `.env`, regras 853/mDNS, atualização do
  heartbeat, tarefa failsafe, políticas de DoH e integridade binária.
- **Desinstalador (`scripts/uninstall_fortress.ps1`)**: desfaz tarefas, regras, DNS,
  políticas e ACL, com `-DryRun` e `-RemoveData` opcional.
- **Testes unitários sem rede (`tests/*.test.js`)**: entropia, apex, beaconing,
  ocultação de dados sensíveis e heurísticas locais com `node --test`.
- **CI real**: workflow PowerShell (sintaxe + PSScriptAnalyzer), Node (sintaxe +
  testes), invariantes de configuração, gitleaks, actionlint e markdownlint. Lançamento
  automático por tag com `SHA256SUMS`.
- **Modelos**: issues de bug e melhoria, modelo de PR, `CODEOWNERS`, `dependabot.yml`,
  `NOTICE` de terceiros e `docs/LIMITS.md`.
- **Perfil Docker/Linux** em `docker/` (AdGuard Home + Tor) e `docs/LINUX.md`.

### Alterado

- **Watchdog sem loops de reinicialização**: verifica credenciais e `AI_MODE` antes de
  iniciar o sentinela, detecta iniciadores em execução e aplica um tempo de espera
  (cooldown) de 5 minutos. Elimina o vazamento de processos `wscript` observado em
  produção (188 processos).
- **`install_fortress.ps1`**: `-DryRun`, `-SkipEnvAcl`, `-SkipBrowserDoh`, cópia dos
  novos scripts, registro da tarefa failsafe e ACL de `.env` ao final da instalação.
- **`torrc.template`**: `IsolateSOCKSAuth` em `SocksPort` e `ClientUseIPv6 0` para
  evitar timeouts silenciosos de circuitos.
- **Suíte**: de 10 para 16 verificações e cabeçalho atualizado.

### Corrigido

- **Vazamento de leitura de segredos**: a ACL herdada de `config/.env` incluía um SID de
  contêiner de aplicativo (`S-1-15-3-...`) e permitia que aplicativos empacotados lessem
  a chave do Gemini e a senha do painel.
- **Sentinela sem credenciais**: não é mais reiniciado em loop infinito; avisa uma vez e
  aguarda cinco minutos.
- **`AI_MODE=aggregate` sem chave**: recorre a heurísticas locais em vez de falhar.

## [1.0.0] - 2026-09-30

### Adicionado
- **Túnel Tor SOCKS5 por upstream (`AdGuardHome.template.yaml`)**: roteamento estrito de todas as solicitações DNS de upstream para o proxy SOCKS5 local do Tor (`[https://...] socks5://127.0.0.1:9050`), garantindo que os resolvedores DoH nunca observem o endereço IP de origem real.
- **Suíte de diagnóstico expandida para 10 testes (`scripts/test_fortress.ps1`)**: verificação automatizada da porta 53 UDP, proxy Tor SOCKS5 (9050), DNS nativo do Tor (5350), resolução local, mapeamento de IP virtual `.onion`, bloqueio de telemetria/DGA, driver GoodbyeDPI, sentinela de IA, gerador de chamariz e estado do SharedAccess.
- **Heartbeat e resiliência no watchdog (`scripts/watchdog.ps1`)**: loop central protegido contra exceções não tratadas com um arquivo `watchdog.heartbeat` para auditar ciclos perdidos e suporte à rotação de circuitos Tor (`SIGNAL NEWNYM` na porta 9051 via `TOR_CONTROL_PASSWORD`).
- **Verificação inicial e pool misto nos chamarizes (`scripts/decoy_dns.js`)**: verificação inicial de conectividade contra `127.0.0.1` com backoff exponencial e diversificação de tráfego com um pool misto (70% acadêmico / 30% tráfego web popular) para mitigar impressão digital.
- **Políticas do repositório**: adição de `SECURITY.md` com um procedimento de divulgação responsável e `CONTRIBUTING.md` com padrões de codificação UTF-8 com BOM e TypeScript/JavaScript com stdlib.
- **Documentação de reversibilidade**: nova seção em `docs/WINDOWS_PORT_53_FIX.md` detalhando as etapas para restaurar a configuração original do Windows e o serviço `SharedAccess`.

### Alterado
- **Parametrização portátil (`tools/*.js` e `launchers/*.vbs`)**: substituição de caminhos fixos `C:\AdGuardHome` por `process.env.FORTRESS_DIR || 'C:\\AdGuardHome'` e resolução dinâmica de caminhos através de `FileSystemObject` em todos os iniciadores VBScript silenciosos.
- **Otimização do Tor (`config/torrc.template`)**: ajuste de `MaxCircuitDirtiness 1800` (30 minutos para evitar troca excessiva de circuitos), ativação de `ControlPort 127.0.0.1:9051`, instruções de criptografia `HashedControlPassword`, configuração de pontes anticensura (`UseBridges`) e documentação de cada diretiva.
- **Metadados do pacote (`package.json`)**: definição de `"engines": { "node": ">=18" }`, scripts de verificação, aviso informativo `postinstall`, links de repositório, bugs e página inicial.
- **Arbitragem segura da porta 53 (`scripts/watchdog.ps1`)**: lista de permissões de processos autorizados (`dnscache`, `svchost`, `wslhost`, `wslrelay`, `AdGuardHome`) para evitar o encerramento acidental de serviços essenciais do sistema operacional.
- **Cliente HTTP robusto (`scripts/ai_dns_guard.js`)**: agentes HTTP/HTTPS dedicados (`keepAlive: false`, `maxSockets: 4`), destruição forçada de sockets em abortos ou timeouts de conexão e captura de sinais `SIGINT`/`SIGTERM` para encerramento ordenado.

### Corrigido
- **Codificação UTF-8 com BOM em scripts do PowerShell**: conversão de `install_fortress.ps1`, `watchdog.ps1` e `test_fortress.ps1` para UTF-8 com BOM (`0xEF, 0xBB, 0xBF`), corrigindo o erro de sintaxe bloqueante no Windows PowerShell 5.1.
- **Remoção da mutação destrutiva `ServiceDll`**: a modificação `ServiceDll = ipnathlp.dll.disabled` foi removida do instalador, adotando a solução limpa baseada em `IcsDnsEnabled=0` e remoção de gatilhos sem degradar os componentes do sistema.
- **Processamento de `.env`**: melhoria no analisador de expressões regulares de variáveis de ambiente para ignorar comentários e limpar aspas nos valores.

---

## Atualização v2.2.9

Esta tradução é baseada na versão 2.2.3 guardada no backup local. As novidades 2.2.4–2.2.9 (instalador verificado por SHA-256/Authenticode, notificações Snort fail-closed via Tor, failsafe DNS tolerante, 55 regras Snort e 12 idiomas) estão em [CHANGELOG.en.md](CHANGELOG.en.md) / [CHANGELOG.md](CHANGELOG.md).
